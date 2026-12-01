# AiraOS-Octave Release Notes — Board Review Candidate

**Candidate:** `1.5.1-rc1`  
**Built from commit:** `55d5d17c2399a7eb23825c684b334b6a87594687` (`main`)  
**Build time:** 2026-11-30 09:04 UTC  
**Previous release preserved:** `1.5.0` (checksums verified OK; artifacts untouched)

## Changes included since 1.5.0
- Authenticated login/first-boot flow and account durability (commit lineage `a4e591162`).
- Firewall baseline, signed-update safety checks, login-first ISO flow, installer guards, docs/CI (`1ef8b3e34`, `76096653e`).
- Boot resilience for non-interactive shell and firewall service (`bf5b1ff11`).
- GUI/netman/audio honesty fixes; ISO test uses `snapshot` for companion rootfs (`c53719dc1`, `28c45d7c9`).
- Expanded Settings UI with explicit unavailable-capability reporting; local-first Aira Assist foundation; launcher/JWM/help integration (`dc1b6c709`, `19c0b8a71`).
- Login password-prompt race hardening; Assist regression tests integrated into aggregate (`bc5ebd5b5`, `19c0b8a71`).
- Classic JWM fallback restored to v1.5.0 content after intentional menu edit (`d7863b330`).

## Verification on this candidate
- `bash scripts/test-all.sh` — **PASS, exit 0, 33/33 suites** on `55d5d17c2` (`logs/final-completion/summary/test-all-20261130-091515.log`), including `iso` booting this RC ISO.
- RC SHA-256 manifest verified 5/5 (`release/aira-octave-1.5.1-rc1.sha256`).
- RC GUI smoke PASS (`logs/final-completion/release/rc-gui.log`).
- RC safe-mode recovery PASS (`logs/final-completion/release/rc-safe-mode.log`).
- RC persistence across reboot PASS (`logs/final-completion/release/rc-persist-boot1.log`, `rc-persist-boot2.log`).

## Artifacts and checksums
```
2ba093335bf523769c620981ece9c8ba41b6e0d2182c2c2d22f0d651d385c747  aira-octave-1.5.1-rc1.tar.gz
e1e01834bc4800265f78e390057176c6190a5f5f2aafb9c673cf67cfdfe529c2  aira-octave-1.5.1-rc1.iso
d39a298da9a88f5ec0df901092c9a17518abdb9ea4cacc06541f3e215f46132b  aira-octave-1.5.1-rc1/boot/bzImage
166ae68e1a1cbca0a617b832234e352743612393ef259e49c40302371609ea6f  aira-octave-1.5.1-rc1/boot/initramfs.cpio
aaa202a06cf4a96b6b4a6883bb7682b213e40fa88db919fdd732bfc3cc77b33f  aira-octave-1.5.1-rc1/aira-rootfs.img
```

## Boot (QEMU)
- ISO + desktop/persistence:
  `qemu-system-x86_64 -cdrom release/aira-octave-1.5.1-rc1.iso -drive file=release/aira-octave-1.5.1-rc1/aira-rootfs.img,if=virtio,format=raw -m 1024M -nographic -no-reboot`
- Direct kernel/initramfs:
  `qemu-system-x86_64 -kernel release/aira-octave-1.5.1-rc1/boot/bzImage -initrd release/aira-octave-1.5.1-rc1/boot/initramfs.cpio -append "console=ttyS0 rdinit=/init loglevel=7" -m 512M -nographic -no-reboot`

## Not claimed
Physical hardware readiness, real audio playback, Secure Boot, full-disk encryption, complete per-app firewall egress, complete service least-privilege hardening, Ubuntu equivalence, production/primary-OS suitability, or bundled/verified LLM inference. See `KNOWN_LIMITATIONS.md` and `SECURITY_POSTURE.md`.
