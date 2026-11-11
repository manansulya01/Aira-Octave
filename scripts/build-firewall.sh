#!/usr/bin/env bash
# Stage iptables (netfilter userspace) into rootfs/ via apt-get download.
# Requires the kernel firewall config (CONFIG_IP_NF_FILTER etc.) to be enabled.
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT" || exit 1
OUTDIR="$ROOT/logs/final-completion/build"
mkdir -p "$OUTDIR"
TS="$(date -u +%Y%m%d-%H%M%S)"
LOG="$OUTDIR/firewall-build-$TS.log"
STAGE="$ROOT/rootfs"
DLDIR="$OUTDIR/fwdebs-$TS"
mkdir -p "$STAGE" "$DLDIR"
echo "LOG=$LOG STAGE=$STAGE"
{
  echo "TS=$TS"
  git rev-parse HEAD
} | tee "$LOG"

PKGS="iptables libip4tc2 libip6tc2 libiptc0 libxtables12 libnetfilter-conntrack3 libnfnetlink0 libmnl0 kmod"
VALID_PKGS=""
MISSING_PKGS=""
for pkg in $PKGS; do
  case "$pkg" in
    libip4tc2) alternatives="libip4tc0 libip4tc1" ;;
    libip6tc2) alternatives="libip6tc0 libip6tc1" ;;
    libiptc0) alternatives="libiptc0" ;;
    libxtables12) alternatives="libxtables12" ;;
    *) alternatives="" ;;
  esac
  selected=""
  for candidate in "$pkg" $alternatives; do
    if apt-cache show "$candidate" >/dev/null 2>&1; then
      selected="$candidate"
      break
    fi
  done
  if [ -n "$selected" ]; then
    VALID_PKGS="$VALID_PKGS $selected"
  else
    MISSING_PKGS="$MISSING_PKGS $pkg"
  fi
done
echo "AVAILABLE:$VALID_PKGS" | tee -a "$LOG"
[ -n "$VALID_PKGS" ] || { echo "ERROR: no firewall package resolves" | tee -a "$LOG"; exit 1; }
if [ -n "$MISSING_PKGS" ]; then
  echo "MISSING:$MISSING_PKGS" | tee -a "$LOG"
fi

cd "$DLDIR" || exit 1
if ! apt-get download $VALID_PKGS >>"$LOG" 2>&1; then
  echo "ERROR: apt-get download failed" | tee -a "$LOG"
  tail -n 40 "$LOG"
  exit 1
fi
COUNT=$(find "$DLDIR" -maxdepth 1 -type f -name '*.deb' | wc -l)
echo "DEBS=$COUNT" | tee -a "$LOG"
[ "$COUNT" -ge 1 ] || { echo "ERROR: no debs" | tee -a "$LOG"; exit 1; }

for d in "$DLDIR"/*.deb; do
  if ! dpkg-deb -x "$d" "$STAGE" >>"$LOG" 2>&1; then
    echo "ERROR: extraction failed for $d" | tee -a "$LOG"
    exit 1
  fi
done

# Verify iptables binary staged.
IPT_BIN=""
for c in "$STAGE/sbin/iptables" "$STAGE/usr/sbin/iptables" "$STAGE/sbin/iptables-legacy" "$STAGE/usr/sbin/iptables-legacy"; do
  if [ -x "$c" ]; then IPT_BIN="$c"; break; fi
done
if [ -z "$IPT_BIN" ]; then
  echo "ERROR: iptables binary missing after staging" | tee -a "$LOG"
  exit 1
fi
# Normalize: ensure /sbin/iptables exists in staging (rootfs -> /persist) and
# points at the legacy backend, which matches the kernel's xtables interface.
mkdir -p "$STAGE/sbin" "$STAGE/usr/sbin"
if [ ! -x "$STAGE/sbin/iptables" ]; then
  if [ -x "$STAGE/sbin/iptables-legacy" ]; then
    ln -sf iptables-legacy "$STAGE/sbin/iptables"
  elif [ -x "$STAGE/usr/sbin/iptables-legacy" ]; then
    ln -sf ../usr/sbin/iptables-legacy "$STAGE/sbin/iptables"
  fi
fi
if [ ! -x "$STAGE/usr/sbin/iptables" ] && [ -x "$STAGE/usr/sbin/iptables-legacy" ]; then
  ln -sf iptables-legacy "$STAGE/usr/sbin/iptables"
fi
echo "FIREWALL STAGE PASS: $(ls -l $STAGE/sbin/iptables 2>/dev/null)"
echo "Now run scripts/build-rootfs.sh to refresh aira-rootfs.img (or use build-rootfs.sh directly)."
