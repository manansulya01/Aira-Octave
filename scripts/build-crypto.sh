#!/usr/bin/env bash
# Stage openssl into rootfs/ (needed for signed-update verification tests).
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT" || exit 1
OUTDIR="$ROOT/logs/final-completion/build"
mkdir -p "$OUTDIR"
TS="$(date -u +%Y%m%d-%H%M%S)"
LOG="$OUTDIR/crypto-build-$TS.log"
STAGE="$ROOT/rootfs"
DLDIR="$OUTDIR/cryptodebs-$TS"
mkdir -p "$STAGE" "$DLDIR"
{
  echo "TS=$TS"
  git rev-parse HEAD
} | tee "$LOG"

cd "$DLDIR" || exit 1
if ! apt-get download openssl >>"$LOG" 2>&1; then
  echo "ERROR: apt-get download openssl failed" | tee -a "$LOG"
  exit 1
fi
COUNT=$(find "$DLDIR" -maxdepth 1 -type f -name '*.deb' | wc -l)
echo "DEBS=$COUNT" | tee -a "$LOG"
[ "$COUNT" -ge 1 ] || { echo "ERROR: no debs" | tee -a "$LOG"; exit 1; }
for d in "$DLDIR"/*.deb; do
  dpkg-deb -x "$d" "$STAGE" >>"$LOG" 2>&1 || { echo "ERROR extracting $d" | tee -a "$LOG"; exit 1; }
done
if [ ! -x "$STAGE/usr/bin/openssl" ]; then
  echo "ERROR: openssl binary missing" | tee -a "$LOG"
  exit 1
fi
# Normalize path into /sbin and /usr/bin (already /usr/bin).
echo "CRYPTO STAGE PASS: $(ls -l $STAGE/usr/bin/openssl)"
