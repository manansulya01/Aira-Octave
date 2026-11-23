#!/usr/bin/env bash
# aira-assist regression tests (host-only, no QEMU).
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT" || exit 1
PASS=0; FAIL=0
ok() { PASS=$((PASS+1)); echo "  PASS: $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL: $1"; }

ASSIST="$ROOT/initramfs/usr/bin/aira-assist"
[ -x "$ASSIST" ] || { echo "FAIL: $ASSIST missing or not executable"; exit 1; }

echo "--- syntax ---"
if sh -n "$ASSIST"; then ok "syntax"; else bad "syntax"; fi

echo "--- status/help ---"
out="$(sh "$ASSIST" status 2>&1)"; rc=$?
[ $rc -eq 0 ] && ok "status exit 0" || bad "status exit 0 (rc=$rc)"
echo "$out" | grep -q "assistant_mode: local-guidance-only" && ok "reports local-guidance-only by default" || bad "reports local-guidance-only by default"
echo "$out" | grep -q "model: not configured" && ok "reports model not configured" || bad "reports model not configured"

help="$(sh "$ASSIST" help 2>&1)"; rc=$?
[ $rc -eq 0 ] && ok "help exit 0" || bad "help exit 0 (rc=$rc)"
echo "$help" | grep -q "No models are downloaded automatically" && ok "states no auto-download" || bad "states no auto-download"
echo "$help" | grep -q "AIRA_AI_MODEL_PATH" && ok "documents model path env" || bad "documents model path env"

echo "--- search/ask ---"
sout="$(sh "$ASSIST" search network 2>&1)"; rc=$?
[ $rc -eq 0 ] && ok "search exit 0" || bad "search exit 0 (rc=$rc)"
echo "$sout" | grep -q "=== Search: network ===" && ok "search header" || bad "search header"

aout="$(sh "$ASSIST" ask "how do I check network?" 2>&1)"; rc=$?
[ $rc -eq 0 ] && ok "ask exit 0" || bad "ask exit 0 (rc=$rc)"
echo "$aout" | grep -q "local rule-based guidance (no AI model configured)" && ok "ask reports rule-based mode" || bad "ask reports rule-based mode"
echo "$aout" | grep -q "not AI model inference" && ok "ask states not AI inference" || bad "ask states not AI inference"

echo "--- missing/bad model config ---"
out="$(AIRA_AI_MODEL_PATH=/tmp/no-such-model AIRA_AI_RUNTIME=/no/such/runtime sh "$ASSIST" status 2>&1)"; rc=$?
[ $rc -eq 0 ] && ok "bad model config falls back cleanly" || bad "bad model config falls back cleanly (rc=$rc)"
echo "$out" | grep -q "assistant_mode: local-guidance-only" && ok "bad model config reports local-guidance-only" || bad "bad model config reports local-guidance-only"

echo "--- unknown subcommand ---"
if sh "$ASSIST" bogus-subcommand >/tmp/aira-assist-bogus.out 2>&1; then bad "unknown subcommand rejected"; else ok "unknown subcommand rejected"; fi
grep -q "unknown subcommand" /tmp/aira-assist-bogus.out && ok "unknown subcommand message" || bad "unknown subcommand message"

echo
echo "ASSIST TEST: PASS=$PASS FAIL=$FAIL"
[ "$FAIL" -eq 0 ] || exit 1
