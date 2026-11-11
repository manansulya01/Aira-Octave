#!/usr/bin/env bash
# Signed-update verification: boots with the updatetest hook and verifies the
# verifier rejects tampered/unsigned/downgraded updates and accepts+applies
# a correctly signed one.
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT" || exit 1
OUTDIR="$ROOT/logs/final-completion/update"
mkdir -p "$OUTDIR" || exit 1
TS="$(date -u +%Y%m%d-%H%M%S)"
SUMMARY="$OUTDIR/update-$TS.log"
IMG="$ROOT/aira-rootfs.img"

{
  echo "TS=$TS"
  echo "GIT_HEAD=$(git rev-parse HEAD 2>/dev/null || echo unknown)"
} | tee "$SUMMARY"

[ -f linux-7.2.2/arch/x86/boot/bzImage ] || { echo "ERROR: kernel missing" | tee -a "$SUMMARY"; exit 2; }
[ -s initramfs.cpio ] || { echo "ERROR: initramfs missing" | tee -a "$SUMMARY"; exit 2; }
[ -s "$IMG" ] || { echo "ERROR: rootfs image missing ($IMG)" | tee -a "$SUMMARY"; exit 2; }

bash "$ROOT/scripts/boot-qemu.sh" --timeout 300 --log "$OUTDIR/qemu-$TS.log" \
  --drive "$IMG" --mem 1G --append "aira_updatetest=1" 2>&1 | tee -a "$SUMMARY"
LOG="$OUTDIR/qemu-$TS.log"

PASS=1
grep -q "UPDATE TEST PASS" "$LOG" || { echo "MISS UPDATE TEST PASS"; PASS=0; }
grep -q "UP-TEST OK: valid signed update verifies" "$LOG" || { echo "MISS valid verify"; PASS=0; }
grep -q "UP-TEST OK: valid update installs" "$LOG" || { echo "MISS install"; PASS=0; }
grep -q "UP-TEST OK: tampered payload rejected" "$LOG" || { echo "MISS tamper"; PASS=0; }
grep -q "UP-TEST OK: bad signature rejected" "$LOG" || { echo "MISS badsig"; PASS=0; }
grep -q "UP-TEST OK: unsigned update rejected" "$LOG" || { echo "MISS unsigned"; PASS=0; }
grep -q "UP-TEST OK: downgrade rejected" "$LOG" || { echo "MISS downgrade"; PASS=0; }
if grep -qi "Kernel panic" "$LOG"; then PASS=0; fi
cp -f "$LOG" "$OUTDIR/last.log" 2>/dev/null || true

case "$PASS" in
  1) echo "UPDATE TEST PASS" | tee -a "$SUMMARY"; exit 0 ;;
  *) echo "UPDATE TEST FAIL (see $SUMMARY)" | tee -a "$SUMMARY"; exit 1 ;;
esac
