# AiraOS-Octave Known Limitations

**Draft — update before board release candidate.**  
**Source checkpoint:** `bc5ebd5b5` (main)

## Verified but limited
- **QEMU-focused validation:** Most passing evidence is from QEMU/host-only automated tests. Physical hardware behavior is unverified.
- **Audio:** Real ALSA playback not demonstrated in this environment; GUI/audio tests report unavailability honestly when required userspace tools are missing. No playback claim.
- **Networking:** QEMU user-mode networking tested; real Wi-Fi, Bluetooth, external NICs, captive portals, VPNs, and hardware-specific drivers not verified.
- **Updates:** Signed update verification and safety checks exist, but a complete signed remote update feed and transactional end-to-end OS update/rollback flow are not available/claimed.
- **Desktop completeness:** Core apps exist and smoke tests pass, but full daily-use Ubuntu-class workflow parity is not achieved.

## Not implemented / not claimed
- Secure Boot.
- Full-disk encryption.
- Complete per-application firewall egress/allow policy.
- Complete service least-privilege sandboxing across all services.
- Production readiness / primary-OS suitability.
- Universal hardware compatibility (GPU acceleration, suspend/resume, printers, USB peripherals, external displays) without evidence.
- Bundled verified local LLM inference runtime/model. Aira Assist is local-first rule-based guidance with optional user-configured local model extension.

## Release/process limitations
- Remote publication was previously blocked by fetch timeout; push only after confirmed safe fast-forward.
- Release 1.5.0 must be preserved; any new RC must be freshly built, manifest/checksum verified, ISO booted, and desktop journey tested.