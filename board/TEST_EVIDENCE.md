# AiraOS-Octave Test Evidence

**Updated:** 2026-11-27  
**Current HEAD:** `d7863b330` (main) — pending final aggregate confirmation on this commit

## Aggregate gate

| Run | Command | Result | Exit | Suites | Log |
|---|---|---:|---:|---:|---|
| Prior green baseline | `bash scripts/test-all.sh` | PASS | 0 | 32/32 | `/home/manan/Aira-Octave/logs/final-completion/summary/test-all-20261123-120117.log` |
| Baseline reconfirmation | `bash scripts/test-all.sh` | PASS | 0 | 32/32 | `/home/manan/Aira-Octave/logs/final-completion/summary/test-all-20261125-090618.log` |
| Assist integrated | `bash scripts/test-all.sh` | PASS | 0 | 33/33 | `/home/manan/Aira-Octave/logs/final-completion/summary/test-all-20261125-092953.log` |
| After help/menu assist updates (before classic fix) | `bash scripts/test-all.sh` | **FAIL** | 1 | 33 (1 FAIL) | `/home/manan/Aira-Octave/logs/final-completion/summary/test-all-20261127-111559.log` |
| After classic fallback restore | `bash scripts/test-all.sh` | **PASS** | 0 | 33/33 | `/tmp/test-all-20261127-r2.log`, summary `/home/manan/Aira-Octave/logs/final-completion/summary/test-all-20261127-120715.log` |

### Failure detail (resolved)
- **Suite:** `shell` — `FAIL: classic matches v1.5.0` because `gui/aira-jwmrc.classic` was intentionally modified to include Aira Assist. Fix: restored `gui/aira-jwmrc.classic` from `v1.5.0:gui/aira-jwmrc` (commit `d7863b330`). `scripts/test-shell.sh` then PASS 107/0.

## Targeted evidence

| Command | Result | Notes | Log |
|---|---|---|---|
| `bash scripts/test-assist.sh` | PASS 16/0 | Host-only regression; also in aggregate | `/tmp/test-assist-20261125.log` |
| `bash scripts/test-login.sh` | PASS 9/0 | Password prompt race hardening | `/tmp/test-login-fix.log` |
| `bash scripts/test-shell.sh` | PASS 107/0 | After classic restore | `/tmp/test-shell-fix.log` |
| `sha256sum -c release/aira-octave-1.5.0.sha256` | PASS (expected) | Existing 1.5.0 release preserved | see command output |

## Caveats
- QEMU/host-scoped validation; physical hardware not validated.
- GUI audio explicitly unavailable in QEMU when ALSA userspace tools missing; no real playback claim.
- Final RC evidence must be regenerated from exact RC commit and fresh RC artifacts.