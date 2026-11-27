# AiraOS-Octave Demo Script (5–10 min)

**Target:** QEMU VM demonstration on verified release candidate  
**Prerequisite:** Use exact RC artifact paths and checksums from `RELEASE_NOTES.md` / `TEST_EVIDENCE.md`.

## 1. Boot (1 min)
- Boot RC ISO with companion persistent rootfs:
  `qemu-system-x86_64 -cdrom <RC.iso> -drive file=<RC-rootfs.img>,if=virtio,format=raw -m 1024M -enable-kvm -device virtio-vga -display gtk`
- Show login prompt / first-boot setup as applicable.

## 2. Login and desktop (1 min)
- Log in with demo/user credentials established by the controlled demo image.
- Show JWM desktop, menu, launcher, quick settings.

## 3. Core apps (2 min)
- Open Terminal; run `aira info`, `aira doctor`.
- Open File Manager and Text Editor; create/save a file on persistent storage.
- Open Settings; show honest capability reporting (unavailable hardware reported explicitly).

## 4. System/network/packages (2 min)
- Open System Monitor / Network Manager / Package Center.
- Show `aira-netman --once` or network status; do not claim external connectivity beyond observed VM behavior.
- Show package manager list/search in local repo context.

## 5. Assist and recovery (1-2 min)
- Open Aira Assist; run `status` and `ask how do I check network?`; point out local-guidance/no-model-configured reporting.
- Reboot and show persistence of saved file.
- Boot with safe mode/recovery path as documented and return to normal boot.

## Evidence to capture
- Screen recording/screenshots, exact command output, artifact checksums, test logs, commit SHA.