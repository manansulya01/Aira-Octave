#!/usr/bin/env python3
"""Drive an authenticated AiraOS desktop session end-to-end.

Boot kernel+initramfs+persistent rootfs with aira_gui=1 on a pty serial
console, complete the one-time first-boot credential setup, authenticate as
the desktop user, verify the graphical session (X server + window manager)
is running inside THAT authenticated session, log out, verify the session is
torn down, then authenticate as root and shut down cleanly.

Exit codes: 0 PASS, 1 FAIL, 2 infrastructure error.
"""

import argparse
import os
import re
import signal
import subprocess
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
import importlib.util

_spec = importlib.util.spec_from_file_location("login_driver", os.path.join(HERE, "login-driver.py"))
ld = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(ld)

PASS, FAIL, INFRA = 0, 1, 2


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--kernel", required=True)
    ap.add_argument("--initrd", required=True)
    ap.add_argument("--drive", required=True)
    ap.add_argument("--append", default="console=ttyS0 rdinit=/init aira_gui=1")
    ap.add_argument("--mem", default="1G")
    ap.add_argument("--out", required=True)
    ap.add_argument("--host", default="aira-octave")
    args = ap.parse_args()

    os.makedirs(args.out, exist_ok=True)
    console_log = os.path.join(args.out, "console.log")
    qemu_err_log = os.path.join(args.out, "qemu-stderr.log")
    transcript_path = os.path.join(args.out, "desktop-transcript.log")

    cmd = [
        "qemu-system-x86_64",
        "-kernel", args.kernel,
        "-initrd", args.initrd,
        "-append", args.append,
        "-m", args.mem,
        "-display", "none",
        "-no-reboot",
        "-drive", f"file={args.drive},if=virtio,format=raw",
        "-serial", "pty",
    ]
    errf = open(qemu_err_log, "wb")
    outf = open(qemu_err_log + ".stdout", "wb")
    qemu = subprocess.Popen(cmd, stdout=outf, stderr=errf)
    transcript = open(transcript_path, "wb")

    pts = None
    end = time.monotonic() + 20
    while time.monotonic() < end and qemu.poll() is None:
        try:
            with open(qemu_err_log + ".stdout", "rb") as f:
                text = f.read().decode(errors="replace")
            m = re.findall(r"char device redirected to (/dev/pts/\d+) \(label serial0\)", text)
            if m:
                pts = m[-1]
                break
        except OSError:
            pass
        time.sleep(0.2)

    if pts is None:
        print("DESKTOP LOGIN TEST INFRA ERROR: no pty serial", flush=True)
        errf.close(); outf.close(); transcript.close()
        qemu.kill()
        return INFRA

    print(f"DESKTOP LOGIN TEST: console pty at {pts}", flush=True)
    pty = None
    results = []

    def note(ok, what, detail=""):
        results.append((ok, what, detail))
        print(f"{'OK ' if ok else 'FAIL'} {what}" + (f" — {detail}" if detail else ""), flush=True)

    try:
        pty = ld.Pty(pts)
        # 1. First-boot credential setup (runs because no account can log in).
        pty.expect(r"New password for aira:", 240, transcript)
        note(True, "first-boot setup reached on the console")
        pty.send("DesktopPass1\n")
        pty.expect(r"Retype password for aira:", 60, transcript)
        pty.send("DesktopPass1\n")
        pty.expect(r"administrative\) account\? \[y/N\]:", 60, transcript)
        pty.send("y\n")
        pty.expect(r"New password for root:", 60, transcript)
        pty.send("RootPass99\n")
        pty.expect(r"Retype password for root:", 60, transcript)
        pty.send("RootPass99\n")
        pty.expect(r"First-boot setup complete", 60, transcript)
        note(True, "initial credentials installed via first-boot setup")

        # 2. Authenticate as the desktop user.
        pty.expect(r"aira-octave login:\s*$", 120, transcript)
        pty.send("aira\n")
        pty.expect(r"Password:", 60, transcript)
        pty.send("DesktopPass1\n")
        pty.send("echo DESKTOP_LOGIN_OK\n")
        pty.expect(r"DESKTOP_LOGIN_OK", 90, transcript)
        note(True, "authenticated as aira into a login shell")

        # 3. The user's own session starts the desktop (aira_gui=1).
        # (The "[aira-shell] starting..." message may appear before the login
        # echo, so poll the actual session state instead of racing markers.)
        pty.send("for i in $(seq 1 60); do test -S /tmp/.X11-unix/X0 && break; sleep 2; done; test -S /tmp/.X11-unix/X0 && echo DESKTOP_X_READY\n")
        pty.expect(r"DESKTOP_X_READY", 180, transcript)
        note(True, "X server socket present in the user session")
        pty.send("for i in $(seq 1 30); do pidof jwm >/dev/null && break; sleep 2; done; pidof jwm >/dev/null && echo DESKTOP_WM_READY\n")
        pty.expect(r"DESKTOP_WM_READY", 120, transcript)
        note(True, "window manager running in the user session")
        pty.send("id -u\n")
        pty.expect(r"1000", 60, transcript)
        note(True, "desktop session belongs to uid 1000")

        # 4. Logout must tear the graphical session down.
        pty.send("exit\n")
        pty.expect(r"aira-octave login:\s*$", 120, transcript)
        note(True, "logout returned to the login prompt")
        pty.send("aira\n")
        pty.expect(r"Password:", 60, transcript)
        pty.send("DesktopPass1\n")
        pty.send("pidof Xvfb >/dev/null || pidof Xorg >/dev/null || echo DESKTOP_X_GONE_OK\n")
        pty.expect(r"DESKTOP_X_GONE_OK", 120, transcript)
        note(True, "graphical session torn down after logout")
        pty.send("exit\n")
        pty.expect(r"aira-octave login:\s*$", 120, transcript)

        # 5. Administrative session + clean shutdown.
        pty.send("root\n")
        pty.expect(r"Password:", 60, transcript)
        pty.send("RootPass99\n")
        pty.send("echo ROOT_SESSION_OK\n")
        pty.expect(r"ROOT_SESSION_OK", 90, transcript)
        note(True, "root administrative session reachable after first-boot setup")
        pty.send("poweroff -f\n")
    except TimeoutError as e:
        note(False, "desktop login sequence", str(e))
    except Exception as e:  # noqa: BLE001 — report any driver failure as FAIL
        note(False, "driver error", repr(e))
    finally:
        try:
            if pty:
                pty.close()
        except OSError:
            pass
        try:
            qemu.wait(timeout=60)
        except subprocess.TimeoutExpired:
            qemu.kill()
            try:
                qemu.wait(timeout=15)
            except subprocess.TimeoutExpired:
                pass
        errf.close(); outf.close(); transcript.close()

    passed = sum(1 for ok, _, _ in results if ok)
    failed = sum(1 for ok, _, _ in results if not ok)
    print(f"DESKTOP LOGIN TEST SUMMARY: pass={passed} fail={failed}", flush=True)
    return FAIL if failed else PASS


def _sigterm(signum, frame):
    sys.exit(INFRA)


signal.signal(signal.SIGTERM, _sigterm)

if __name__ == "__main__":
    try:
        sys.exit(main())
    except KeyboardInterrupt:
        sys.exit(INFRA)
