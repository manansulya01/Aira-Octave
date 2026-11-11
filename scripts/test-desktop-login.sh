#!/usr/bin/env bash
# Authenticated desktop-session verification.
# Boots kernel+initramfs+persistent rootfs with aira_gui=1, completes the
# one-time first-boot credential setup on the console, authenticates as the
# desktop user, and verifies the graphical session (X server + window
# manager) actually runs INSIDE that authenticated, unprivileged session —
# then verifies logout tears it down and root can shut down cleanly.
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT" || exit 1

OUTDIR="$ROOT/logs/final-completion/desktop-login"
mkdir -p "$OUTDIR" || exit 1
TS="$(date -u +%Y%m%d-%H%M%S)"
SUMMARY="$OUTDIR/desktop-login-$TS.log"
IMG="$ROOT/aira-rootfs.img"
WORK_IMG="$OUTDIR/aira-desktop-test-$TS.img"

{
  echo "TS=$TS"
  echo "GIT_HEAD=$(git rev-parse HEAD 2>/dev/null || echo unknown)"
} | tee "$SUMMARY"

[ -f linux-7.2.2/arch/x86/boot/bzImage ] || { echo "ERROR: kernel missing" | tee -a "$SUMMARY"; exit 2; }
[ -s initramfs.cpio ] || { echo "ERROR: initramfs missing" | tee -a "$SUMMARY"; exit 2; }
[ -s "$IMG" ] || { echo "ERROR: rootfs image missing ($IMG); run scripts/build-gui.sh + build-rootfs.sh" | tee -a "$SUMMARY"; exit 2; }
command -v python3 >/dev/null 2>&1 || { echo "ERROR: python3 missing" | tee -a "$SUMMARY"; exit 2; }

# Fresh-install scenario on a disposable copy: reset the first-boot marker and
# the persisted account database so first-boot setup runs every time, without
# mutating the real image.
echo "Preparing disposable rootfs copy..." | tee -a "$SUMMARY"
cp -f "$IMG" "$WORK_IMG" || { echo "ERROR: cannot copy rootfs image" | tee -a "$SUMMARY"; exit 2; }
if command -v debugfs >/dev/null 2>&1; then
    debugfs -w "$WORK_IMG" -R "rm /.aira-firstboot-done" >/dev/null 2>&1 || true
    debugfs -w "$WORK_IMG" -R "rm /etc/shadow" >/dev/null 2>&1 || true
    debugfs -w "$WORK_IMG" -R "rm /etc/passwd" >/dev/null 2>&1 || true
    debugfs -w "$WORK_IMG" -R "rm /etc/group" >/dev/null 2>&1 || true
fi

timeout 900 python3 "$ROOT/scripts/desktop-login-driver.py" \
  --kernel "$ROOT/linux-7.2.2/arch/x86/boot/bzImage" \
  --initrd "$ROOT/initramfs.cpio" \
  --drive "$WORK_IMG" \
  --append "console=ttyS0 rdinit=/init aira_gui=1" \
  --mem 1G \
  --out "$OUTDIR/run-$TS" 2>&1 | tee -a "$SUMMARY"
RC=${PIPESTATUS[0]}

CONSOLE="$OUTDIR/run-$TS/console.log"
if [ -f "$CONSOLE" ]; then
  if grep -qi "Kernel panic" "$CONSOLE"; then
    echo "MARKER: kernel panic detected" | tee -a "$SUMMARY"
    RC=1
  fi
  cp -f "$CONSOLE" "$OUTDIR/last-console.log" 2>/dev/null || true
fi

rm -f "$WORK_IMG" 2>/dev/null || true

case "$RC" in
  0) echo "DESKTOP LOGIN TEST PASS" | tee -a "$SUMMARY"; exit 0 ;;
  1) echo "DESKTOP LOGIN TEST FAIL (see $SUMMARY)" | tee -a "$SUMMARY"; exit 1 ;;
  *) echo "DESKTOP LOGIN TEST INFRA ERROR (see $SUMMARY)" | tee -a "$SUMMARY"; exit 2 ;;
esac
