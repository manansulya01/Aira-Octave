# AiraOS-Octave Security Posture

**Draft — evidence-based, update before board release candidate.**  
**Source checkpoint:** `bc5ebd5b5` (main)

## Verified controls (existing evidence)
- **Authenticated login:** real getty+login flow; login and desktop-login regression suites passed in prior aggregate runs.
- **Account management:** local user/account tooling with SHA-512 shadow hashes; first-boot/setup flows present.
- **Signed update safety checks:** update/update-safety suites pass; tamper/fail-closed behavior covered by existing tests. No claim of complete remote transactional update service.
- **Firewall baseline:** firewall test suite passes; baseline service/config present.
- **Safe mode/recovery:** safe-mode suite passes; recovery paths present.
- **Installer safeguards:** install-guard/guest-installer-guard suites pass; destructive operations intended for disposable virtual disks only.
- **Support bundle privacy:** support-bundle suite passes (per prior aggregate).

## Known gaps / risks
- **Secure Boot:** not implemented.
- **Full-disk encryption:** not implemented.
- **Per-app firewall egress policy:** incomplete; baseline firewall is not full application-level egress control.
- **Service privilege separation:** partial; complete least-privilege/cgroup/seccomp hardening not verified across all services.
- **IPC authorization/audit:** present in parts but not comprehensively hardened/audited for all attack paths.
- **Physical-hardware attack surface:** untested.
- **AI/model runtime:** optional local model extension is user-configured; no model sandboxing/runtime policy is claimed complete.

## Release-blocker guidance
For daily-use claims, missing authentication, missing firewall defaults, insecure privilege boundaries, or unsafe installer behavior are treated as blockers. Current evidence supports VM-tested baseline controls, not production-grade security completeness.