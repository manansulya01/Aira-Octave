#!/usr/bin/env python3
"""Boot AiraOS-Octave in QEMU and drive real getty+login authentication over
a second serial line exposed as a host pty.

This is the automated equivalent of typing at the console: wrong user, wrong
password, locked account must all be rejected without leaking the typed
password, and correct credentials must yield a real session with the right
uid. Positive and negative evidence comes from actual login(1) behavior.

Exit codes: 0 PASS, 1 FAIL, 2 infrastructure error.
"""

import argparse
import os
import re
import select
import signal
import subprocess
import sys
import termios
import time

PASS = 0
FAIL = 1
INFRA = 2

# Overridden in main() from --host; see there for the rationale.
PROMPT = r"aira-octave login:\s*$"


class Pty:
    def __init__(self, path):
        self.fd = os.open(path, os.O_RDWR | os.O_NOCTTY | os.O_NONBLOCK)
        # Raw mode: no line-discipline translation or echo from the HOST side.
        attrs = termios.tcgetattr(self.fd)
        attrs[0] = 0  # iflag
        attrs[1] = 0  # oflag
        attrs[2] = 0  # cflag
        attrs[3] = 0  # lflag
        attrs[6][termios.VMIN] = 0
        attrs[6][termios.VTIME] = 0
        termios.tcsetattr(self.fd, termios.TCSANOW, attrs)

    def send(self, data):
        if isinstance(data, str):
            data = data.encode()
        sent = 0
        while sent < len(data):
            _, w, _ = select.select([], [self.fd], [], 5)
            if not w:
                raise TimeoutError("pty write stalled")
            sent += os.write(self.fd, data[sent:])

    def read_some(self, timeout=1.0):
        r, _, _ = select.select([self.fd], [], [], timeout)
        if not r:
            return b""
        try:
            return os.read(self.fd, 65536)
        except OSError:
            return b""

    def expect(self, pattern, timeout, log):
        rx = re.compile(pattern.encode() if isinstance(pattern, str) else pattern)
        buf = b""
        end = time.monotonic() + timeout
        while time.monotonic() < end:
            chunk = self.read_some(0.5)
            if chunk:
                buf += chunk
                log.write(chunk)
                log.flush()
                if rx.search(buf):
                    return buf
            else:
                if rx.search(buf):
                    return buf
        raise TimeoutError(f"timeout waiting for {pattern!r}; got tail: {buf[-200:]!r}")

    def drain(self, seconds):
        end = time.monotonic() + seconds
        out = b""
        while time.monotonic() < end:
            chunk = self.read_some(0.2)
            out += chunk
        return out

    def close(self):
        try:
            os.close(self.fd)
        except OSError:
            pass


def start_qemu(args, console_log, qemu_err_log):
    cmd = [
        "qemu-system-x86_64",
        "-kernel", args.kernel,
        "-initrd", args.initrd,
        "-append", args.append,
        "-m", args.mem,
        "-display", "none",
        "-no-reboot",
        "-serial", f"file:{console_log}",
        "-serial", "pty",
    ]
    errf = open(qemu_err_log, "wb")
    outf = open(qemu_err_log + ".stdout", "wb")
    proc = subprocess.Popen(cmd, stdout=outf, stderr=errf)
    # QEMU announces the pty path on stdout: 'char device redirected to
    # /dev/pts/N (label serial1)'. serial0/1 map to ttyS0/ttyS1 in declaration
    # order; we need the SECOND serial (ttyS1).
    pts = None
    end = time.monotonic() + 20
    while time.monotonic() < end and proc.poll() is None:
        try:
            with open(qemu_err_log + ".stdout", "rb") as f:
                text = f.read().decode(errors="replace")
            matches = re.findall(r"char device redirected to (/dev/pts/\d+) \(label serial1\)", text)
            if matches:
                pts = matches[-1]
                break
        except OSError:
            pass
        time.sleep(0.2)
    if pts is None:
        errf.close()
        outf.close()
        try:
            proc.kill()
        except OSError:
            pass
        return None, None, None, None
    return proc, pts, errf, outf


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--kernel", required=True)
    ap.add_argument("--initrd", required=True)
    ap.add_argument("--append", default="console=ttyS0 rdinit=/init aira_logintest=1")
    ap.add_argument("--mem", default="512M")
    ap.add_argument("--out", required=True, help="artifact directory")
    ap.add_argument("--host", default="aira-octave", help="guest hostname as shown in the getty prompt")
    args = ap.parse_args()

    # The getty prompt is "<hostname> login: " and is the LAST thing on the
    # wire. Anchoring to the hostname prefix keeps a chunk-boundary fragment
    # of busybox login's "login: bad salt" error line from matching.
    global PROMPT
    PROMPT = re.escape(args.host) + r" login:\s*$"

    os.makedirs(args.out, exist_ok=True)
    console_log = os.path.join(args.out, "console.log")
    qemu_err_log = os.path.join(args.out, "qemu-stderr.log")
    transcript = open(os.path.join(args.out, "login-transcript.log"), "wb")

    qemu, pts, errf, outf = start_qemu(args, console_log, qemu_err_log)
    if not qemu:
        print("LOGIN TEST INFRA ERROR: QEMU did not expose a pty serial", flush=True)
        return INFRA
    print(f"LOGIN TEST: ttyS1 pty at {pts}", flush=True)
    pty = None
    results = []
    fail_reason = ""

    def note(ok, what, detail=""):
        results.append((ok, what, detail))
        print(f"{'OK ' if ok else 'FAIL'} {what}" + (f" — {detail}" if detail else ""), flush=True)

    try:
        pty = Pty(pts)
        # The guest getty announces itself on the pty once it is up.
        pty.expect(PROMPT, 240, transcript)
        note(True, "getty login prompt reached on ttyS1")

        # --- negative 1: unknown user ------------------------------------
        pty.send("nosuchuserzz\n")
        pty.expect(r"Password:", 60, transcript)
        time.sleep(0.3)
        pty.send("whatever123\n")
        pty.expect(PROMPT, 90, transcript)
        note(True, "unknown username rejected (returned to prompt)")

        # --- negative 2: wrong password; also prove it is not echoed ------
        pty.send("aira\n")
        pty.expect(r"Password:", 60, transcript)
        time.sleep(0.3)
        wrong_start = transcript.tell()
        pty.send("WrongPass11\n")
        pty.expect(PROMPT, 90, transcript)
        wrong_end = transcript.tell()
        with open(transcript.name, "rb") as f:
            f.seek(wrong_start)
            echoed = f.read(wrong_end - wrong_start)
        if b"WrongPass11" in echoed:
            note(False, "wrong password rejected", "typed password ECHOED to terminal")
            fail_reason = "password echo leak"
        else:
            note(True, "wrong password rejected, password not echoed")

        # --- negative 3: locked account ----------------------------------
        pty.send("lockeduser\n")
        pty.expect(r"Password:", 60, transcript)
        time.sleep(0.3)
        pty.send("whatever123\n")
        pty.expect(PROMPT, 90, transcript)
        note(True, "locked account rejected (returned to prompt)")

        # --- positive 1: aira with correct password ----------------------
        pty.send("aira\n")
        pty.expect(r"Password:", 60, transcript)
        time.sleep(0.3)
        pty.send("TestPass99\n")
        pty.send("echo AIRA_LOGIN_OK\n")
        pty.expect(r"AIRA_LOGIN_OK", 90, transcript)
        note(True, "authenticated login as aira reached a shell")
        pty.send("id -u\n")
        pty.expect(r"1000", 60, transcript)
        note(True, "session runs as uid 1000 (privilege separation)")

        # --- logout must end the session ---------------------------------
        pty.send("exit\n")
        pty.expect(PROMPT, 120, transcript)
        note(True, "logout returned to the login prompt")

        # --- positive 2: root with correct password ----------------------
        pty.send("root\n")
        pty.expect(r"Password:", 60, transcript)
        time.sleep(0.3)
        pty.send("RootPass99\n")
        pty.send("echo ROOT_LOGIN_OK\n")
        pty.expect(r"ROOT_LOGIN_OK", 90, transcript)
        note(True, "authenticated login as root reached an administrative shell")
        pty.send("id -u\n")
        pty.expect(r"\b0\b", 60, transcript)
        note(True, "root session runs as uid 0")

        pty.send("poweroff -f\n")
    except TimeoutError as e:
        fail_reason = str(e)
        note(False, "login sequence", fail_reason)
    finally:
        try:
            if pty:
                pty.close()
        except OSError:
            pass
        try:
            qemu.wait(timeout=45)
        except subprocess.TimeoutExpired:
            qemu.kill()
            try:
                qemu.wait(timeout=15)
            except subprocess.TimeoutExpired:
                pass
        if errf:
            errf.close()
        if outf:
            outf.close()
        transcript.close()

    passed = sum(1 for ok, _, _ in results if ok)
    failed = sum(1 for ok, _, _ in results if not ok)
    print(f"LOGIN TEST SUMMARY: pass={passed} fail={failed}", flush=True)
    if failed or fail_reason:
        return FAIL
    return PASS


if __name__ == "__main__":
    try:
        sys.exit(main())
    except KeyboardInterrupt:
        sys.exit(INFRA)
