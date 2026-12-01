# AiraOS-Octave Test Evidence

**Updated:** 2026-11-30  
**RC commit:** `55d5d17c2399a7eb23825c684b334b6a87594687` (main)  
**RC version:** `1.5.1-rc1`  
**Previous release preserved:** `1.5.0` (checksums re-verified OK)

## Aggregate gate (exact RC commit)

| Run | Command | Result | Exit | Suites | Log |
|---|---|---:|---:|---:|---|
| Prior green baseline | `bash scripts/test-all.sh` | PASS | 0 | 32/32 | `logs/final-completion/summary/test-all-20261123-120117.log` |
| Baseline reconfirmation | `bash scripts/test-all.sh` | PASS | 0 | 32/32 | `logs/final-completion/summary/test-all-20261125-090618.log` |
| Assist integrated | `bash scripts/test-all.sh` | PASS | 0 | 33/33 | `logs/final-completion/summary/test-all-20261125-092953.log` |
| After help/menu assist updates (before classic fix) | `bash scripts/test-all.sh` | FAIL | 1 | 33 (1 FAIL) | `logs/final-completion/summary/test-all-20261127-111559.log` |
| After classic fallback restore | `bash scripts/test-all.sh` | PASS | 0 | 33/33 | `logs/final-completion/summary/test-all-20261127-120715.log` |
| **RC commit `55d5d17c2` (with RC ISO present)** | `bash scripts/test-all.sh` | **PASS** | **0** | **33/33** | `/tmp/test-all-20261130-rc.log`, summary `logs/final-completion/summary/test-all-20261130-091515.log` |

The RC aggregate's `iso` suite booted the **new RC ISO**: `release/aira-octave-1.5.1-rc1.iso` with companion `release/aira-octave-1.5.1-rc1/aira-rootfs.img` (`snapshot`), PASS. Log: `logs/final-completion/release/iso-boot-1.5.1-rc1-20261130-092704.log`.

### Resolved failure detail
- `shell` suite `FAIL: classic matches v1.5.0` — caused by an intentional edit to `gui/aira-jwmrc.classic`. Fix: restored classic from `v1.5.0` (commit `d7863b330`), keeping the main JWM menu/help Assist entries. `test-shell.sh` PASS 107/0.

## RC artifact verification

| Check | Result | Evidence |
|---|---|---|
| RC build from exact commit | PASS | `release/aira-octave-1.5.1-rc1/RELEASE_NOTES.txt` build stamp; `git rev-parse HEAD` = `55d5d17c2` |
| RC SHA-256 manifest | PASS 5/5 | `release/aira-octave-1.5.1-rc1.sha256` verified from `release/` |
| 1.5.0 preserved + checksums | PASS 5/5 | `release/aira-octave-1.5.0.sha256` verified from `release/` |
| RC initramfs content | PASS | `usr/bin/aira-assist`, `usr/bin/aira-help` present in RC initramfs |
| RC rootfs content | PASS | `/etc/jwm/aira-jwmrc` contains `Aira Assist`; `/usr/bin/aira-assist` mode 0755; `aira-help` mentions Assist (debugfs read-only inspection) |
| RC ISO boot/login gate | PASS | `iso-boot-1.5.1-rc1-20261130-092704.log` |
| RC desktop GUI smoke | PASS | `logs/final-completion/release/rc-gui.log` (`GUI TEST PASS`, no `GUI-TEST FAIL`) |
| RC safe-mode recovery | PASS | `logs/final-completion/release/rc-safe-mode.log` (safe markers present; services/desktop absent) |
| RC persistence across reboot | PASS | `rc-persist-boot1.log` (seed) + `rc-persist-boot2.log` (`persist-exists`, `HOME PERSIST OWNER PASS`, `HOME PERSIST TEST PASS`) on a copy of the RC rootfs |

Audio note: RC GUI run did not request `aira_audiotest=1`, so no audio marker appears; **no playback is claimed**. The aggregate `gui`/`audio` suites continue to report explicit audio unavailability when ALSA userspace tools are missing.

## RC checksums (from `release/aira-octave-1.5.1-rc1.sha256`)
```
2ba093335bf523769c620981ece9c8ba41b6e0d2182c2c2d22f0d651d385c747  aira-octave-1.5.1-rc1.tar.gz
e1e01834bc4800265f78e390057176c6190a5f5f2aafb9c673cf67cfdfe529c2  aira-octave-1.5.1-rc1.iso
d39a298da9a88f5ec0df901092c9a17518abdb9ea4cacc06541f3e215f46132b  aira-octave-1.5.1-rc1/boot/bzImage
166ae68e1a1cbca0a617b832234e352743612393ef259e49c40302371609ea6f  aira-octave-1.5.1-rc1/boot/initramfs.cpio
aaa202a06cf4a96b6b4a6883bb7682b213e40fa88db919fdd732bfc3cc77b33f  aira-octave-1.5.1-rc1/aira-rootfs.img
```

## Remote publication status
- Local `origin/main` ref: `f1adc06d2`; local `main` is 12 commits ahead.
- Bounded remote check with `GIT_SSH_COMMAND='ssh -o ConnectTimeout=10 -o BatchMode=yes' git ls-remote` returned **Permission denied (publickey)**. Remote compatibility cannot be confirmed and no push was attempted.

## Caveats
- QEMU/host-scoped validation; physical hardware not validated.
- No real audio playback claim.
- RC is a board-review candidate, not a production/primary-OS release.
