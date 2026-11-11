#!/usr/bin/env bash
# Login verification: boots the OS with a second serial line exposed as a host
# pty and performs real authenticated/unauthenticated login attempts through
# getty+login (scripts/login-driver.py).
# PASS = unknown user rejected, wrong password rejected (not echoed), locked
#        account rejected, correct aira credential reaches a uid-1000 session,
#        logout returns to the prompt, correct root credential reaches uid 0.
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT" || exit 1

OUTDIR="$ROOT/logs/final-completion/login"
mkdir -p "$OUTDIR" || exit 1
TS="$(date -u +%Y%m%d-%H%M%S)"
SUMMARY="$OUTDIR/login-test-$TS.log"
console_log="$OUTDIR/console-$TS.log"
qemu_err_log="$OUTDIR/qemu-stderr-$TS.log"

{
  echo "TS=$TS"
  echo "GIT_HEAD=$(git rev-parse HEAD 2>/dev/null || echo unknown)"
} | tee "$SUMMARY"

[ -f linux-7.2.2/arch/x86/boot/bzImage ] || { echo "ERROR: kernel missing" | tee -a "$SUMMARY"; exit 2; }
[ -s initramfs.cpio ] || { echo "ERROR: initramfs missing" | tee -a "$SUMMARY"; exit 2; }
command -v qemu-system-x86_64 >/dev/null 2>&1 || { echo "ERROR: qemu missing" | tee -a "$SUMMARY"; exit 2; }
command -v python3 >/dev/null 2>&1 || { echo "ERROR: python3 missing" | tee -a "$SUMMARY"; exit 2; }

echo "Driving real login attempts over QEMU pty serial (ttyS1)..." | tee -a "$SUMMARY"
timeout 900 python3 "$ROOT/scripts/login-driver.py" \
  --kernel "$ROOT/linux-7.2.2/arch/x86/boot/bzImage" \
  --initrd "$ROOT/initramfs.cpio" \
  --append "console=ttyS0 rdinit=/init aira_logintest=1" \
  --mem 512M \
  --out "$OUTDIR/run-$TS" 2>&1 | tee -a "$SUMMARY"
DRIVER_RC=${PIPESTATUS[0]}

# Guest-side setup markers (console/ttyS0 log written by QEMU's file backend).
CONSOLE="$OUTDIR/run-$TS/console.log"
[ -f "$CONSOLE" ] || CONSOLE="$console_log"
if [ -f "$CONSOLE" ]; then
  if grep -q "LOGINTEST OK: aira credential set via aira-user passwd" "$CONSOLE"; then
    echo "MARKER: guest credential setup OK" | tee -a "$SUMMARY"
  else
    echo "MARKER: guest credential setup MISSING" | tee -a "$SUMMARY"
    DRIVER_RC=1
  fi
  if grep -q "LOGINTEST OK: aira shadow entry is SHA-512 crypt" "$CONSOLE"; then
    echo "MARKER: shadow hash format OK" | tee -a "$SUMMARY"
  else
    echo "MARKER: shadow hash format MISSING" | tee -a "$SUMMARY"
    DRIVER_RC=1
  fi
  if grep -q "LOGINTEST OK: getty running on ttyS1" "$CONSOLE"; then
    echo "MARKER: getty on ttyS1 OK" | tee -a "$SUMMARY"
  else
    echo "MARKER: getty on ttyS1 MISSING" | tee -a "$SUMMARY"
    DRIVER_RC=1
  fi
  if grep -qi "Kernel panic" "$CONSOLE"; then
    echo "MARKER: kernel panic detected" | tee -a "$SUMMARY"
    DRIVER_RC=1
  fi
  cp -f "$CONSOLE" "$OUTDIR/last-console.log" 2>/dev/null || true
fi

case "$DRIVER_RC" in
  0) echo "LOGIN TEST PASS" | tee -a "$SUMMARY"; exit 0 ;;
  1) echo "LOGIN TEST FAIL (see $SUMMARY)" | tee -a "$SUMMARY"; exit 1 ;;
  *) echo "LOGIN TEST INFRA ERROR (see $SUMMARY)" | tee -a "$SUMMARY"; exit 2 ;;
esac
