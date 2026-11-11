#!/usr/bin/env bash
# Firewall verification: boots kernel+initramfs+rootfs with the firewalltest
# hook and verifies the default-deny inbound policy is enforced.
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT" || exit 1
OUTDIR="$ROOT/logs/final-completion/firewall"
mkdir -p "$OUTDIR" || exit 1
TS="$(date -u +%Y%m%d-%H%M%S)"
SUMMARY="$OUTDIR/firewall-$TS.log"
IMG="$ROOT/aira-rootfs.img"

{
  echo "TS=$TS"
  echo "GIT_HEAD=$(git rev-parse HEAD 2>/dev/null || echo unknown)"
} | tee "$SUMMARY"

[ -f linux-7.2.2/arch/x86/boot/bzImage ] || { echo "ERROR: kernel missing" | tee -a "$SUMMARY"; exit 2; }
[ -s initramfs.cpio ] || { echo "ERROR: initramfs missing" | tee -a "$SUMMARY"; exit 2; }
[ -s "$IMG" ] || { echo "ERROR: rootfs image missing ($IMG)" | tee -a "$SUMMARY"; exit 2; }

bash "$ROOT/scripts/boot-qemu.sh" --timeout 300 --log "$OUTDIR/qemu-$TS.log" \
  --drive "$IMG" --mem 1G --append "aira_firewalltest=1" 2>&1 | tee -a "$SUMMARY"
LOG="$OUTDIR/qemu-$TS.log"

PASS=1
grep -q "FIREWALL TEST PASS" "$LOG" || { echo "MISS FIREWALL TEST PASS"; PASS=0; }
grep -q "FW-TEST OK: filter table usable" "$LOG" || { echo "MISS filter table"; PASS=0; }
grep -q "FW-TEST OK: loopback traffic allowed" "$LOG" || { echo "MISS loopback allow"; PASS=0; }
grep -q "FW-TEST OK: dropped inbound port unreachable" "$LOG" || { echo "MISS drop enforcement"; PASS=0; }
grep -q "FW-TEST OK: re-applied INPUT policy DROP" "$LOG" || { echo "MISS re-apply"; PASS=0; }
if grep -qi "Kernel panic" "$LOG"; then PASS=0; fi
cp -f "$LOG" "$OUTDIR/last.log" 2>/dev/null || true

case "$PASS" in
  1) echo "FIREWALL TEST PASS" | tee -a "$SUMMARY"; exit 0 ;;
  *) echo "FIREWALL TEST FAIL (see $SUMMARY)" | tee -a "$SUMMARY"; exit 1 ;;
esac
