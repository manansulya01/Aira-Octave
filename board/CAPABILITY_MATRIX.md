# AiraOS-Octave Capability Matrix

**RC commit:** `55d5d17c2399a7eb23825c684b334b6a87594687` (main)  
**Candidate:** `1.5.1-rc1`  
**Assessment date:** 2026-11-30  
**Evidence basis:** full aggregate PASS 33/33 on the RC commit, RC ISO boot/login, RC GUI smoke, RC persistence, RC safe-mode, SHA-256 manifest verification 5/5.

| Capability | Status | Evidence | Notes |
|---|---|---|---|
| Linux kernel boot (x86_64, QEMU) | Tested | `scripts/test-all.sh` kernel/userspace/boot suites PASS on prior green runs; ISO boot PASS | Physical hardware not tested |
| Initramfs/build pipeline | Tested | build-initramfs/build-rootfs/build-gui scripts present; aggregate suites PASS | Rebuild required for new RC |
| Authenticated local login | Tested | `scripts/test-login.sh` 9/0 PASS; desktop-login 9/9 PASS in aggregate | ttyS1 pty/QEMU validation |
| First-boot account setup | Implemented/Tested | auth/desktop-login suites in aggregate; scripts present | Fresh VM journey needs explicit RC demo evidence |
| JWM desktop session | Tested (QEMU) | `scripts/test-gui.sh` PASS, GUI markers OK | Visual polish/workflow completeness partial |
| Terminal, file manager, text editor | Implemented/Tested (smoke) | GUI smoke/integration suite; app binaries present | End-to-end usability needs board-demo validation |
| Settings app | Tested | `scripts/test-settings.sh` 55/0 PASS; gui/aira-settings present | Some controls hardware-dependent/unavailable |
| Aira Assist (local-first) | Tested (aggregate+host) | `scripts/test-assist.sh` 16/0 PASS; integrated into `scripts/test-all.sh` (33/33 PASS run 20261125-092953) | Rule-based guidance only; no verified LLM inference |
| Networking (QEMU user-net) | Tested | network/legacy-network suites PASS (115/0 net) | Real Wi-Fi/Bluetooth/physical NIC not verified |
| Package management (airapkg) | Tested | packages suite 63/0 PASS | Signed remote feed/real repo ecosystem limited |
| Signed update verification | Tested | update/update-safety suites PASS | Transactional remote update feed unavailable; do not claim OS updates work end-to-end |
| Firewall baseline | Tested | firewall suite PASS | Complete per-app egress policy not implemented |
| Persistent storage | Tested (QEMU) | storage suite PASS | Physical disk/install behavior not fully validated |
| Safe mode/recovery | Tested | safe-mode/recovery-related suites PASS | Physical recovery scenarios not validated |
| ISO boot (RC) | Tested (QEMU) | `1.5.1-rc1` ISO boot/login PASS with snapshot companion rootfs (`iso-boot-1.5.1-rc1-20261130-092704.log`) | Slower physical/optical boot not tested |
| Board RC artifact set | Built + verified | RC built from `55d5d17c2`; SHA-256 5/5 verified; 1.5.0 preserved 5/5 | Not published (SSH credentials blocked) |
| Real audio playback | Blocked/Unverified | gui/audio reports `AUDIO TEST UNAVAILABLE` when ALSA tools missing; no playback claimed | APT 403/no local ALSA userspace packages in environment |
| Wi-Fi/Bluetooth | Not verified/partial | capability reporting exists; no physical hardware validation | Do not claim working |
| Secure Boot | Not implemented | docs/security posture | No claim |
| Full-disk encryption | Not implemented | docs/security posture | No claim |
| Physical hardware install/compatibility | Not tested | install guards in VM only | Owner disks must not be used |
