# AiraOS-Octave Test Evidence

**Source checkpoint:** `bc5ebd5b5` (baseline) + pending commit for assist-in-aggregate integration  
**Updated:** 2026-11-25

## Aggregate gate

| Run | Command | Result | Exit | Suites | Log |
|---|---|---:|---:|---:|---|
| Prior green baseline | `bash scripts/test-all.sh` | PASS | 0 | 32/32 | `/home/manan/Aira-Octave/logs/final-completion/summary/test-all-20261123-120117.log` |
| Baseline reconfirmation | `bash scripts/test-all.sh` | PASS | 0 | 32/32 | `/home/manan/Aira-Octave/logs/final-completion/summary/test-all-20261125-090618.log` |
| With assist integrated | `bash scripts/test-all.sh` | PASS | 0 | 33/33 | `/home/manan/Aira-Octave/logs/final-completion/summary/test-all-20261125-092953.log` |

## Separate/targeted evidence

| Command | Result | Notes | Log |
|---|---|---|---|
| `bash scripts/test-assist.sh` | PASS 16/0 | Host-only regression; now also integrated into aggregate | `/tmp/test-assist-20261125.log` |
| `bash scripts/test-login.sh` | PASS 9/0 | After password prompt race hardening | `/tmp/test-login-fix.log` |

## Notable suite evidence from aggregate
- `login`: PASS 9/0
- `desktop-login`: PASS
- `settings`: PASS 55/0
- `network`: PASS 115/0
- `user`: PASS 90/0
- `packages`: PASS 63/0
- `audio`: PASS 24/0 (mocked/availability-aware as designed)
- `gui`: PASS; audio explicitly unavailable, no playback claimed (`logs/final-completion/gui/gui-20261125-12xxxx` see aggregate log)
- `iso`: PASS (`logs/final-completion/release/iso-boot-1.5.0-20261125-121002.log`)

## Caveats
- Aggregate includes mocked/VM-scoped tests; physical hardware not validated.
- GUI audio reports unavailability when ALSA userspace tools are missing; no real playback claim.
- Final RC evidence must be regenerated from the exact release-candidate commit and new release artifacts.