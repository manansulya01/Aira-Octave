# Security posture and known limitations

This document describes the current AiraOS-Octave implementation. A passing
QEMU test suite is not a security certification and does not establish safety
on arbitrary physical hardware.

## Verified controls

- Separate `root` and `aira` accounts exist; `aira` uses UID/GID 1000.
- Guest permission tests verify that `aira` cannot write to `/root` and can
  write to its own home.
- Desktop window management and GUI applications run as unprivileged `aira`.
- Init assigns restrictive ownership/modes to `/etc/shadow` and
  `/etc/gshadow`.
- The initramfs is checked for unexpected setuid binaries.
- Audio device nodes are assigned to `root:audio` mode `0660`; `aira` is
  a member of the audio group.
- Normal boot does not intentionally start remote login daemons or an inbound
  web server; network configuration uses a DHCP client.
- Normal boot ends at an authenticated console login gate (getty -> login via
  the `aira-loginmgr` supervisor); no unauthenticated shell is exposed on the
  normal path. The desktop (X + window manager) is started by the authenticated
  user's shell (`aira-shell`) when `aira_gui=1` is set, and torn down on logout.
- First-boot setup runs once on a fresh account database and installs initial
  credentials through the standard SHA-512 crypt path; later changes are synced
  to the persistent copy.
- The shipped firewall baseline (default-deny inbound; allow loopback,
  established/related, limited ICMP; rate-limited drops logged) is applied,
  persisted, and enforced/verified in QEMU (`scripts/test-firewall.sh`).
- The signed update verifier is fail-closed (RSA-SHA256 manifest signature,
  payload SHA-256 verification, downgrade refusal, unsigned/tampered rejection)
  and its machinery is verified in QEMU (`scripts/test-update.sh`).
- Safe mode skips persistent-disk mounting and normal service/desktop startup,
  leaving a serial recovery shell (or use the explicit `aira_rescue=1` flag).

## Release-blocking security gaps

- **No Secure Boot integration or full-disk encryption is provided.**
- **Physical hardware behavior is not certified.** QEMU does not prove laptop
  firmware, Wi-Fi, GPU, audio, suspend/resume, or storage behavior.
- The service supervisor still runs core services with elevated privileges;
  least-privilege review remains necessary.
- The default-deny firewall is a baseline, not a per-application allow policy,
  and outbound policy is permissive by design; rule review for the target
  network is still required.

## Daily-use status

AiraOS-Octave is experimental and is not currently recommended as a primary
or security-sensitive daily-use operating system. Keep important data backed
up and test only in a disposable VM until Secure Boot, full-disk encryption,
installation/recovery validation, and target hardware support have been
verified.
