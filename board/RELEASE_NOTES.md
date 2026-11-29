# AiraOS-Octave Release Notes (Draft RC)

**Status:** Draft - not a verified release candidate  
**Target commit:** TBD (must be exact RC commit; final aggregate green required)  
**Proposed RC version:** `1.5.1-rc1` (does not overwrite 1.5.0)  
**Previous preserved release:** 1.5.0 (`release/aira-octave-1.5.0*`, checksums re-verified OK 2026-11-27 from `release/`)

## Intended changes since 1.5.0 (to be confirmed by final RC diff)
- Auth/login-first flow and desktop-login reliability improvements (local commits a4e591162..bc5ebd5b5 lineage).
- Firewall baseline, signed update safety checks, safe mode/recovery, installer guards.
- GUI/netman/audio honesty fixes; ISO test snapshot protection for companion rootfs.
- Settings UI expanded with honest capability reporting.
- Aira Assist local-first foundation (rule-based guidance, optional local model extension, no auto-download).
- Login driver race hardening; assist regression integrated into aggregate test runner (pending final commit).

## Verification required before release
- Full `scripts/test-all.sh` PASS on exact RC commit.
- Fresh build: kernel/initramfs/gui/rootfs/ISO.
- Manifest and SHA-256 checksums generated and verified.
- ISO boot, desktop/login journey, persistence reboot, safe-mode recovery verified in QEMU.
- No 1.5.0 artifact overwritten.

## Known limitations
See `KNOWN_LIMITATIONS.md` and `SECURITY_POSTURE.md`. No real audio playback, physical hardware, Secure Boot/FDE, complete per-app egress, or LLM inference runtime claimed.