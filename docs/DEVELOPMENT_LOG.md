# AiraOS-Octave Development Log — Autonomous Engineering & Polish Mission

## 2026-10-13 — Phase 1: Baseline
- Verified root `/home/manan/Aira-Octave`, branch `main` @ `84b0a05`, +52 ahead origin. No pushes made.
- Recorded 10 modified + 20 untracked paths; preserved all (no reset/clean/restore).
- Wrote `reports/baseline-20261013-0925.md`.
- Host pre-fix results: kernel PASS, userspace PASS, shell 107/0, features 52/0,
  files 56/0, settings 55/0, terms 37/0, sysstat 31/0, net 115/0, pkg 39/0,
  doctor 36/0, manifest 32/0, user 72/1 FAIL (shadow 644), services FAIL (guest IPC).

## 2026-10-13/14 — Phase 2: Build & test infra
- `chmod +x` 6 scripts that were 0644: build-initramfs, build-gui,
  check-gui-libs, test-full, pull-screenshots, test-user.
- Confirmed `scripts/test-all.sh` already propagates `PIPESTATUS` and reports
  SKIP vs FAIL separately (pre-existing user rewrite preserved, not redone).

## 2026-10-14 — Phase 4F fix: user/security
- Root cause: `aira-user _commit()` ran `chmod MODE TMP` then `cat TMP > TARGET`.
  Redirection preserves the target's mode, so shadow stayed 0644 world-readable.
- Fix: chmod the TARGET after the copy. Host `test-user.sh`: 72/1 → 73/0 PASS.
- Guest `guest-usertest.sh` accepted any mode starting with 6/4/2/0 (so 644
  passed as "safe"). Replaced with others-bit test `8#MODE & 0004 == 0`.
  Guest USERTEST: PASS (incl. `shadow mode 640 not world-readable`).

## 2026-10-14 — Phase 4B fix: IPC bus (critical)
- Symptom: fresh-image guest autotest showed every `aira-ipc` call returning
  empty; early rejects (bad-version/malformed) still worked.
- Root cause: new `audit_log()` references `$5` under `set -u`, but the
  success path calls it with 4 args → unbound-variable abort before `respond`.
- Fix: `${5:-}`. Rebuilt initramfs; guest autotest went FAIL → PASS, zero FAIL
  lines. `test-services.sh`: FAIL → PASS. DEVPERM: PASS (incl. unprivileged bus
  use, shadow/token denial).

## 2026-10-14 — Phase 5: GUI polish (JWM + xmessage + text console)
- `gui/aira-welcome`: dropped emoji (no font coverage on console/minimal X),
  fixed `airapk`→`airapkg` typos, corrected Alt+F4 (Close, not Editor) and
  Editor launch path per `aira-jwmrc`, stopped forcing `DISPLAY` (headless stays
  text), made stdin-closed runs non-hanging, replaced invented NET/DSK tour
  values with live-or-generic text.
- `gui/aira-help`: corrected shortcut table, listed all 11 real IPC services,
  added `-h/--help`, fixed `grep "$TOPIC"` option-injection with `--`, made
  HELP_DIR fall back to TMPDIR when /usr unwritable (host-testable).
- `gui/aira-about`: storage line now checks `/persist` mount instead of
  trusting `df /persist`; no invented values (host shows host, guest shows guest).
- Verified: `sh -n` all three, `--help`/dash-topic/about/welcome headless runs,
  skip-flag behavior. Guest autotest help/docs block still PASS after rebuild.

## 2026-10-14 — Phase 6: Regression
- Rebuilt initramfs (final `765d1d79…`, 2631168 B); `boot-qemu` + kernel PASS.
- Host re-runs: shell 107/0, settings 55/0, terms 37/0, sysstat 31/0,
  net 115/0, pkg 39/0, doctor 36/0, manifest 32/0, features 52/0, files 56/0,
  user 73/0, userspace PASS, demo PASS.
- Guest: AUTOTEST PASS (no FAIL), USERTEST PASS, DEVPERM PASS,
  `test-services.sh` PASS, single-boot persist verify PASS (incl.
  cross-boot `persist-exists` marker).
- Regenerated `release/MANIFEST.txt` (0 missing, hashes current).
- Skipped, not claimed: full 2×220s `test-storage.sh`, 280s `test-gui.sh`
  (Xvfb), `test-iso.sh` (prebuilt ISO predates commit) — documented below.
- Preserved unknown artifact `"$_gtmp"|` untouched; pre-existing `init`,
  `guest-autotest.sh`, `test-all.sh` user rewrites untouched.

## 2026-10-15 — Release verification & completion
- Phase A: baseline `reports/baseline-20261015-0900.md`; `git diff --check` clean;
  artifacts present; prior fixes confirmed in checkout; `"$_gtmp"|` preserved;
  new log dir `logs/verify-20261015-0900/`; rootfs backed up to
  `/tmp/aira-rootfs-backup-20261015.img` (536870912 B).
- Phase B: full `scripts/test-storage.sh` PASS across both 220s boots
  (`storage-boot1/2-20261015-112738.log`, `persist-exists` marker in boot2).
- Phase C: full `scripts/test-gui.sh` PASS (280s, 1G, drive). Guest GUI markers
  all OK incl. 8 client windows, sysinfo/about content, 4 workspaces (EWMH),
  6 themes, 6 wallpapers, indicators, notify drain, WM-restart survival,
  `screenshot 3148907 bytes`. Screenshot extracted from the image via debugfs
  (`screenshots/aira-gui-shot.xwd`), converted XWD→PNG with a stdlib-only
  script (1024x768 TrueColor verified), visually inspected: JWM desktop, Editor
  + System Information (real os-release/IPC/memory/persist/kernel/CPU data) +
  notify dialog readable, no clipping of dialog content, taskbar intact.
  Saved as `logs/verify-20261015-0900/desktop-20261015.{png,xwd}`.
  Observation (not a defect): IPC-sourced lines in sysinfo render spaces as
  underscores (pre-existing C0 payload encoding); direct sections unaffected.
- Phase D: `scripts/test-network.sh` (guest, `--net user`, virtio NIC) PASS.
- Phase E: old 1.5.0 ISO/tarball backed up to /tmp; `build-release.sh` rebuilt
  from current source (ISO 567660544 B, tarball 117535314 B); packaged
  initramfs hash equals live `initramfs.cpio`; `release-manifest.sh` clean.
- Phase F: `test-iso.sh 1.5.0` on the fresh ISO: ISO BOOT TEST PASS.
- Phase G: regression — kernel PASS, userspace PASS, user 73/0, manifest 32/0,
  guest AUTOTEST PASS (zero FAIL) after cleanup changes; `git diff --check` clean.
- Phase H: help fallback cache now trap-cleaned (only our own TMPDIR dir, never
  the system path; verified no `/tmp/aira-help-*` litter); welcome gained
  explicit `--force`/`--tour`/`--help` parsing with `show_tour_text()` shared by
  dialog and headless paths (verified `--help`, `--tour` live output, skip
  behavior, `sh -n`). Rebuilt initramfs + release + ISO + manifest afterwards
  so artifacts match source; re-ran autotest/ISO/manifest/userspace.
- No commits, no pushes, no resets; `"$_gtmp"|` still preserved.


## 2026-10-21 — Full-build CI failure analysis and correction
- Inspected full OS workflow run 39247102383 at commit
  `6a514432b650c2bb437a88b4e45371da4847badd`.
- Evidence: Linux 7.2.2 kernel build PASS; initramfs build PASS; rootfs step
  failed with `ERROR: rootfs staging directory is missing: .../rootfs`.
  All downstream guest/recovery/persistence/release/ISO checks were skipped.
- Root cause in workflow ordering: it invoked `scripts/build-rootfs.sh 256`
  without first running the existing `scripts/build-gui.sh`, which stages
  desktop packages into `rootfs/`. The repository's `.gitignore` excludes
  `rootfs/`, so a clean CI checkout does not contain that generated staging tree.
- Correction committed to `main` as
  `ff03d0c84bc8751959af35ad11376890f377e014`: stage GUI before rootfs, use
  the documented 512 MiB desktop image size, and explicitly install curl.
- Verification status at log time: correction committed; follow-up full workflow
  has not yet been confirmed green. Do not claim release/boot success until
  the new run completes and its logs are inspected.

- Follow-up coverage improvement committed as
  `16d39563f8792a9ffae9bf9da27b4036d8b6ac65`: the full CI workflow now also
  runs the existing `test-gui.sh` (guest desktop/apps under QEMU) and
  `test-network.sh` (QEMU NIC/loopback checks). These checks were absent from
  the first full-build workflow; release verification should exercise the
  actual desktop and network path, not only kernel/initramfs startup.
- The latest workflow run and its results still need to be inspected before
  marking these checks or the release as passing.

## 2026-10-21 — CI build hardening follow-up
- Updated `scripts/build-gui.sh` in commit
  `d506b9202e97e59b7d1c65b1d7e6a9254da2909b`:
  - records GUI package names unavailable in the runner's configured APT
    repositories instead of letting one absent name silently invalidate the
    entire URI-generation command;
  - fails on unresolved URI generation, failed/empty downloads, and failed
    package extraction instead of continuing with a partial desktop tree;
  - keeps the minimum-package guard and emits counts for diagnosis.
- Updated `.github/workflows/full-os-build-and-qemu.yml` in commit
  `5be7d70cf01627b851a0927b2e51cac8ff1a0f3e` so changes to GUI/network tests
  and build-safety regression scripts trigger full verification.
- These are source/configuration changes only. This environment has not
  executed the repository's WSL build or QEMU tests, and no passing Actions run
  has yet been confirmed. The next gate is inspecting the triggered run and
  correcting any actual failing step; do not mark the release verified yet.

- Additional portability fix committed as
  `fcd36956eba1530ca280fd69afe8b56b106449f5`: the GUI package resolver now
  tries known Ubuntu package-name transitions for GLib, ext2fs, nettle, PNG,
  OpenSSL, libxml2, and LLVM before declaring a package unavailable. Selected
  fallback names are logged explicitly.
- This is still awaiting the triggered clean-runner build. Package availability
  checks are not a substitute for actually booting and testing the resulting
  desktop in QEMU.

## 2026-10-21 — Release directory failure-safety fix
- Audit found `scripts/build-release.sh` previously wrote files directly into
  the existing `release/aira-octave-$VER/` directory before ISO generation.
  A simulated ISO failure could therefore preserve the old ISO/tar/checksum
  while leaving the versioned directory partly overwritten.
- Commit `91b8343d4ad0ad2c97615bea774683d213dbb82a` stages the versioned
  release directory under the private temporary workspace, builds ISO/tar/
  checksums from that staged content, and only swaps the directory after all
  generated artifacts pass basic non-empty checks. If the directory rename
  fails, it attempts to restore the previous directory.
- Commit `63d7677b9a031e2bba78f4222e7b137861eafe95` extends
  `scripts/test-build-release-guards.sh` to assert that a failed ISO build
  preserves a marker in the previous versioned directory and that a successful
  mocked build publishes the new directory content.
- Regression test execution and clean-runner QEMU verification remain pending;
  this entry records code changes, not a passing test result.

- Follow-up transaction audit found that rollback itself must not delete an
  original artifact if making its backup fails. Commit
  `231980fce028346cf84340aa8b4f9a4771de9da3` now copies backups without moving
  the originals, and only enters publication after all backup copies succeed.
  If any publish rename fails, it attempts to restore the old directory and
  top-level artifacts.
- Commit `d6c3c12d17e38c782447692b672ade1b7ce87dbd` adds a simulated tarball
  failure case and asserts that the previous release directory, ISO, tarball,
  and checksum manifest remain unchanged.
- These edits trigger the full workflow through the configured build/test path
  filters. The mocked test and full QEMU suite still need an observed run result;
  source inspection alone is not a test pass.

- The GUI package audit also found that the resolver could omit an unavailable
  core desktop component while still passing the broad minimum-package-count
  check. Commit `1f659b07d1986a18839531b0f5a4d4c7204c23e8` now makes the core
  JWM/X11/session packages mandatory and reports a specific missing package.
  This prevents a partially downloaded package set from being presented as a
  valid desktop stage. Clean-runner verification is still required.

## 2026-10-21 — CI-discovered release directory replacement bug
- The actual GitHub Actions run `39576094421` ran the mocked rootfs and release
  regressions. Rootfs atomic tests passed; the release test caught a real defect:
  POSIX `mv staged-directory existing-nonempty-directory` nests the staged
  directory rather than replacing the old release directory.
- Fixed in `0f9d6a798daf2501894afb5d31e2872f2d83b958`: after successful backups,
  release publication removes the existing directory and moves the staged
  directory into place; on any subsequent publish failure, the rollback routine
  restores the previous copy.
- The failing CI run was a valid red result, not ignored. The new commit triggers
  another syntax + full-build run. Await its regression result before treating
  the release fix as verified.

## 2026-10-21 — Update subsystem fail-closed correction
- Source audit found `initramfs/sbin/aira-update` was not a functioning updater:
  it wrote a hard-coded version, created an empty fake package, ignored package
  installation failure, and could still report success/change the OS version.
  Its snapshot/rollback path also did not validate snapshot completeness.
- Commit `4fa7dd5d1bdf6050a07fac44af185a2a2989f0b4` removes simulated download,
  install, and rollback behavior. Until a trusted feed, cryptographic signature
  verification, and transactional restore are implemented, those operations
  now fail closed and explicitly report that no data was changed. Status reports
  legacy candidates as unverified instead of implying rollback is available.
- Added `scripts/test-update-safety.sh` in commit
  `17260357bd23ef85a333bfd7bd96d68ec4e224fd`; it asserts check/download/install/
  rollback cannot claim success or modify version/legacy package state without
  a trusted backend. Added it to full-build regression gates in
  `fe554d4c7f009cbbf649b70b55d21604927411c6`.
- This is a correctness/security fix, not a claim that OTA updates are complete.
  A real signed update system remains an unfinished OS capability.

## 2026-10-21 — Installation path audit and guarded host installer
- Auditing `initramfs/sbin/aira-install` exposed several false-success/data-safety
  risks: it could partition before checking boot artifacts/tools, silently ignore
  copy/GRUB errors, use a raw SHA-256 digest as a password hash, and used Bash-only
  brace expansion in a BusyBox `sh` script. Commits
  `cd16d148290c4341f84d9edc6cf8731e83ff24f7` and
  `bfe345c80e80317489359875ed25430f282801fe` add preflight checks before disk
  changes, explicit unattended erase acknowledgement, mounted-device refusal,
  checked copies/boot payload, POSIX directory creation, and real SHA-512 crypt
  password hashing. The in-guest installer still depends on a live environment
  that actually provides the required tools and boot files; it is not a universal
  installer yet.
- Added host-side BIOS/MBR installer `scripts/install-to-disk.sh` in
  `894cc1e8748936f3baf2ec2a60fa590cd1412dce`. It validates the release inputs,
  whole-disk target, mount state, and required tools before formatting; requires
  an exact interactive erase confirmation by default; and installs the built
  rootfs, kernel, initramfs, and GRUB configuration. UEFI is explicitly out of
  scope for this script.
- Added non-destructive acknowledgement tests in
  `scripts/test-install-guard.sh` (`82d17399bdcf60f258f56033d94fab46e5091068`),
  wired them into full-build CI in `3670ddfc0458816fdcfbb741b5de637a6af40aed`,
  and documented the actual install path/limitations in
  `docs/INSTALL.md` (`9cac1df64651507866193327b032e2ad25a89506`).
- Updated initramfs persistence discovery in
  `2fda6dc32524957fccca670128b25a9a06f2980d` to handle both the development
  raw-ext4 disk image (`/dev/vda`) and a partitioned installed disk
  (`/dev/vda1`, plus common SATA/NVMe/eMMC names), preferring the AIRA_ROOT
  label when `blkid` is available.
- These installation changes are source changes only. The full build/QEMU and
  safety tests must pass before the installer is considered verified; no
  physical disk was formatted by this work.

- README audit found the quick-start instructions pointed QEMU at a nonexistent
  root-level `bzImage` and suggested creating a blank disk image that could not
  mount as the persistent ext4 filesystem. Commit
  `c01460389f09c29f1d020922a927707521d49f43` now uses release artifact paths,
  builds the real persistent image before boot, and corrects installer/updater
  status claims. This documentation correction does not itself verify a boot.

- Follow-up result: Core shell workflow run
  [`39576931985`](https://github.com/manansulya01/Aira-Octave/actions/runs/39576931985)
  passed at commit `3670ddfc0458816fdcfbb741b5de637a6af40aed`. It parsed 48
  shell scripts and passed the mocked rootfs atomic and release guard suites,
  including successful replacement of the old versioned release directory.
  The full kernel/QEMU run `39576932208` is separate and still in progress;
  core checks are not a substitute for the end-to-end boot.

## 2026-10-21 — End-to-end build failure and follow-up fixes
- Full workflow run
  [`39576932208`](https://github.com/manansulya01/Aira-Octave/actions/runs/39576932208)
  successfully compiled Linux 7.2.2 and built the initramfs, then failed in GUI
  staging. The uploaded log showed 154 available package names, two Ubuntu
  package-name fallbacks, and `PACKAGE_URL_COUNT=0`: `apt-get download
  --print-uris` was being treated as a URI-printing command even though the
  stage needs actual package archives.
- Branch commit `fb92cff1c637b162315534d5a0432ad1c1324395` changes GUI staging to
  download the resolved packages directly with `apt-get download`, then count
  and validate the resulting `.deb` files. This fix has not yet passed a
  complete clean-runner build.
- Package-manager audit found that partial rollback ignored `AIRA_PKG_ROOT`,
  backups could fail silently, a DB commit failure left payload changes behind,
  and stale-file removal ignored the configured root. Commits
  `862c5bf31aacbf44c0cf172f6eef8a3ef4a6ecb0` and
  `834085c6745d0f5a0403deafe23be67a7f59855b` address rollback paths, preserve
  recovery data on incomplete rollback, and use unique previous-DB names.
  Regression coverage is in `a2df79195a50e0c8d1060e5fe88eae41f7a7a605` and
  `692306e3d66677b0218efcd36f2f74c43b790adb`.
- The new BusyBox-shell CI check exposed malformed syntax in the in-guest
  installer after an earlier edit. Rather than leave a broken disk-writing
  script, commit `2b9a5ebcf04a63d426bb49bd0374a0da55af24ea` makes the live-image
  command fail closed and points users to the host-side installer. The host
  installer now verifies the release checksum manifest, target capacity, and
  BIOS GRUB modules before formatting (`9a6f9c341082122545c98f4dbeddf165128c2579`).
- Pull request #11 runs shell validation and package/update/installer safety
  regressions before merge. Its checks are still in progress; no install to a
  physical disk was performed.

- PR #11 merged as `80ef22aed613f888579c9a00b8b276dfc46cc98d` after its core CI
  passed at `f5669c5709fd6ea5796a827b974a58bf6d7a7dcd`. The run parsed 49 shell
  scripts, passed all selected initramfs `sh -n` checks, and passed rootfs/release
  atomicity, updater fail-closed, installer guard, guest-installer guard, and
  package transaction tests. Package suite result: `PASS=43 FAIL=0`, including
  injected partial-copy failure and restoration of the overwritten file.
- New full build run
  [`39579206079`](https://github.com/manansulya01/Aira-Octave/actions/runs/39579206079)
  is queued for the direct-APT GUI fix and merged safety changes. End-to-end
  release status remains unverified until this run reaches QEMU and ISO boot.

## 2026-10-21 — Clean-runner GUI dependency resolution
- Inspection of the current `scripts/build-gui.sh` found the download command
  used `$VALID_PKGS` without defining it. This would stop a clean runner at
  the GUI staging stage under `set -u`; this was a concrete defect, not a
  speculative roadmap item.
- Commit `63b34a268e8eb5fc57d0234a04fffcb75e46d858` adds a repository-aware
  package resolver before the download step, logs package-name fallbacks and
  unavailable manifest entries, and ensures the download command receives
  the resolved list.
- Follow-up source inspection confirms the resolver is present in the current
  file. It has not yet been validated by a successful Ubuntu runner or by
  building and booting the resulting desktop; the full CI run remains the
  required acceptance gate.

- GitHub Actions run `39591931672` (commit `63b34a268e8eb5fc57d0234a04fffcb75e46d858`)
  completed successfully for shell syntax checks and mocked build-safety
  regressions, including core initramfs entrypoints. This is verified CI
  evidence; it does not replace QEMU boot testing.
- Full build/QEMU run `39591931946` for the same source was observed progressing
  through dependency installation and into the Linux 7.2.2 kernel build. Its
  final result has not yet been confirmed.
- Architecture documentation was corrected in commit
  `a3d7130c6256d5f7af411558df514869414facb0` to distinguish the implemented
  host-side BIOS/MBR installer from the deliberately disabled in-guest
  installer and remote OS updater. This prevents documentation from claiming
  end-to-end update/install features that are not yet implemented.

- Updated `docs/architecture/AIRAOS-COMPLETE-CAPABILITY-MATRIX.md` in commit
  `5a7c9c4af715898534e7a2ec79d04cea03b94880` to mark the GRUB/ISO path and
  safe-mode tests as present, and to distinguish the host-side BIOS installer
  from the blocked in-guest installer and the unimplemented signed OS updater.
  The matrix explicitly warns that historical evidence is not a fresh run of
  the current full-build workflow.

## 2026-10-21 — Clean-runner QEMU exposed two desktop integration defects
- Full build run `39591931946` verified the Linux 7.2.2 kernel build, initramfs
  build, desktop package staging, rootfs image creation, static userspace checks,
  and the baseline kernel/userspace boot. It then failed in GUI QEMU validation.
- The captured guest log identified:
  1. Xvfb could not execute `/usr/bin/xkbcomp` because the desktop lives under
     `/persist`, while Xorg/Xvfb resolve XKB tools/data using absolute paths
     in the initramfs root.
  2. JWM could not load `libicuuc.so.74`; the manual GUI runtime package list
     omitted the ICU package required by the Ubuntu Noble JWM binary.
  3. The guest autotest invoked `aira-help doctor` after its deliberate service
     shutdown check but before restoring the IPC daemon, so the test failed on
     service state rather than the help/doctor command integration.
- Fixes committed to `main`:
  - `9a8a320d14e7aa3d831ecebfae02586816987394`: add ICU package resolution
    (with version-name fallbacks) to GUI staging.
  - `b31b7ac6da1eedce8ba070b38cd8afa5e9484591`: expose the mounted persistent
    XKB compiler and X11 data directory at the absolute paths used by Xorg/Xvfb.
  - `8ff81b9a30ed6c2e409cfc1ed254cd94eb42d989`: restart and probe IPC before
    the help-doctor integration test after the intentional shutdown test.
  - `95f49a60aa128fd16908470be80c082ccadb0011`: fail GUI staging early if
    `xkbcomp` or an ICU runtime library is absent, instead of deferring this
    dependency error until boot.
- The previous run's kernel and base userspace boot passed; the GUI gate failed,
  so networking, persistence, recovery, release creation, and ISO boot were
  correctly skipped. The next full workflow run must prove these fixes before
  any release claim is made.

## 2026-10-21 — Release ISO build dependency failure and correction
- Full QEMU run `39594203443` passed kernel/initramfs build, GUI staging,
  rootfs creation, userspace boot, GUI QEMU, network QEMU, recovery boot,
  persistence across reboots, support-bundle integration, and mocked safety
  regressions. Release generation then failed with `grub-mkrescue: error:
  mformat invocation failed`; ISO boot was correctly skipped.
- Root cause: the CI dependency list installed GRUB and xorriso but omitted
  `mtools`, which provides `mformat` for GRUB's ISO-generation path.
- Fixes pushed to `main`:
  - `a518d1c710ee3c1fe1571aa90910a1958d23476b`: install `mtools` in the
    clean-runner workflow.
  - `11b85b308d7c899a9f32157acc1ad80d5f1410a1`: make release preflight check
    for `mformat` and `xorriso`, so missing ISO-generation tools fail early
    with an explicit diagnostic.
  - `95c531555d331f69a71363866ad5b1af1cd6af21`: update the mocked release
    guard test to provide those preflight tools.
- A new full workflow run must pass release generation and ISO boot before
  release 1.5.0 can be considered verified.

## 2026-10-21 — Package manager security follow-up (review branch)
- Auditing `initramfs/usr/bin/airapkg` found concrete integrity problems:
  package names were used as database path components without one strict
  validation rule, and `sign`/`verify-sig` reported checksum generation as
  signing even though no cryptographic signature was produced.
- Branch `fix/pkg-manager-path-safety` adds conservative package-name and
  version validation, validates names on query/verify/rollback/remove, refuses
  unimplemented signing and signature verification with explicit errors, and
  makes rollback/remove fail closed when package DB paths are unsafe or file
  operations fail.
- Regression coverage was added for traversal names, fake signing claims, and
  malicious recorded paths attempting to escape the package root. The changes
  are not merged; automated checks must pass before merging.

## 2026-10-21 — User home path safety (review branch)
- Source audit found `aira-user adduser --home /` could pass the existing
  absolute-path/character allowlist and then attempt `chown`/ `chmod` on the
  filesystem root. Existing system directories such as `/etc` were also
  accepted as home paths. `usermod --home` could similarly accept an unsafe
  destination.
- Branch `fix/user-home-path-safety` restricts home paths to descendants of
  configured home roots, rejects the root/home-root paths themselves, refuses
  to take ownership of an already-existing destination, and validates changed
  `usermod` destinations before moving a home directory.
- `scripts/test-user.sh` now covers `/`, `/etc`, a home root itself,
  pre-existing home content, and rejected usermod home changes. CI must pass
  before this fix is merged. The tests use sandbox credential files and do not
  intentionally alter host system directories.

- CI coverage was also corrected in commits
  `3130f55facd046a222b981a1d9a93a72d18dada5` and
  `dd0a8eaa08c0857f2f8a39135736456870cdbd4c`: the core shell workflow and
  full-build release gate now execute `scripts/test-user.sh`, and the full
  workflow path filter includes that test. Previously, the full release gate
  did not run the account-management regression suite.

## 2026-10-21 — User home-path hardening merged and verified
- PR #18 merged as `b4b77c2857e82f2ecbcb13c54f89f95e4c696b48`.
- Core shell workflow run
  [`39599199079`](https://github.com/manansulya01/Aira-Octave/actions/runs/39599199079)
  passed on the final tested code. It parsed the scripts, validated core
  initramfs entrypoints, and passed the mocked safety suites:
  `scripts/test-user.sh` reported `PASS=84 FAIL=0`, and
  `scripts/test-pkg.sh` reported `PASS=56 FAIL=0`.
- New checks specifically reject `/`, `/etc`, an approved home-root itself,
  an existing destination, and a symlinked parent; the tests confirm no
  account entry or redirected destination is created for rejected paths.
- Package-manager hardening PR #17 was merged as
  `b8381dd20cef6cc254171e8b9102ad3b95e84856`; its core CI passed before merge
  with the same `PASS=56 FAIL=0` package suite. Package signing and signature
  verification now fail closed until real cryptographic verification exists.
- Full build/QEMU verification for the new main head
  `b4b77c2857e82f2ecbcb13c54f89f95e4c696b48` has been queued. The earlier
  full run at `b8381dd20cef6cc254171e8b9102ad3b95e84856` was still building the
  Linux kernel when last inspected. Neither run is a verified release yet;
  wait for the latest run to complete all QEMU and ISO boot gates.

## 2026-10-21 — Account database atomic-write fix (merged)
- Audit found \`_commit()\` truncated live credential files with \`cat > target\`,
  ignored \`chmod\` failures, and multi-file adduser/deluser changes could leave
  group, shadow, and passwd inconsistent after a mid-commit failure.
- PR #20 merged after core CI passed: user tests 90/0 and package tests 56/0.
  The implementation stages each replacement in the target directory and
  restores passwd/shadow/group if a later replacement fails. Full combined
  release verification is tracked separately.

## 2026-10-21 — ALSA audio implementation (merged)
- Audit found the advertised \`aira-audio\` controls were not backed by staged
  ALSA userspace tools, and start/volume/mute/test commands could print success
  after the underlying mixer or playback command failed.
- PR #19 merged after core CI passed, including the mocked ALSA suite (17/0).
  The implementation stages ALSA tools/libraries, enables common kernel sound
  drivers, detects common mixer controls, and adds a QEMU guest audio smoke test.
- The full clean-runner QEMU guest audio smoke test is pending; do not claim
  guest/hardware audio verified until the combined full workflow passes.

## 2026-10-21 — Installer rootfs preflight (merged)
- Audit found that the installer checked the rootfs image's file signature and
  checksum, but only attempted to mount it after repartitioning and formatting
  the target disk.
- PR #21 merged after core CI passed, including the static install guard. The
  installer now mounts the image read-only with journal replay disabled and
  validates required desktop payload before confirmation or disk modification.
- The guard verifies ordering only; a disposable-disk install-and-boot test
  remains outstanding.

## 2026-10-21 — Baseline clean-runner release verification
- Full workflow run \`39599465206\` passed on baseline revision
  \`b4b77c2857e82f2ecbcb13c54f89f95e4c696b48\`: kernel and initramfs build,
  desktop/rootfs staging, userspace and kernel boot, GUI/QEMU, networking,
  safe recovery, persistence across reboots, support bundle, mocked build
  safety regressions, release artifact generation, and ISO boot.
- That run predates the merged ALSA and installer preflight changes. The full
  workflow for combined revision \`9336a185020e1bf1d944dc57cc8278742485fe82\`
  is running; its result is the release gate for the combined revision.

## 2026-10-23 — QEMU audio startup failure isolated; fix merged, full gate running
- Inspected the uploaded artifact from failed full workflow run
  [`39604381767`](https://github.com/manansulya01/Aira-Octave/actions/runs/39604381767).
  Kernel/userspace boot, the GUI checks, and the GUI app tests passed; the guest
  audio phase failed because QEMU's detected HDA card exposed no supported ALSA
  mixer control. The failure propagated to the guest autotest marker and stopped
  the release workflow before network/recovery/persistence/ISO gates.
- PR #22 merged as
  [`d6dc4f5383808547014c8e2bd2b356bafc68b3f2`](https://github.com/manansulya01/Aira-Octave/pull/22).
  `aira-audio start` now reports an explicit degraded playback-only mode only
  when ALSA lists a real playback device; it does not claim mixer volume/mute
  support. The test suite adds playback-only and no-device cases.
- Core shell workflow
  [`39948516183`](https://github.com/manansulya01/Aira-Octave/actions/runs/39948516183)
  passed. Full build/QEMU/release workflow
  [`39948516174`](https://github.com/manansulya01/Aira-Octave/actions/runs/39948516174)
  is running; do not claim guest audio or full release verification until every
  QEMU and generated-ISO gate passes.
- The full OS workflow now also declares a pull-request trigger for changes to
  kernel, initramfs, GUI, build, installer, and test paths, so relevant changes
  can be verified before merge.

## 2026-10-23 — Release safety, package payload correctness, service hardening, audio diagnosis
- PR #23 merged as `1ab8fdd930d8377f4c3d5150764e311a5ca1ac88`: release publication now preserves its recovery workspace from the first destructive publication operation through completion or rollback, including signal interruption. Core shell CI passed; the separate full QEMU workflow remains required for the combined release.
- PR #24 merged as `1ef3841c6309be65b8ff1a4ebdbb4cc5662e4bc0`: package validation scratch files now live outside extracted package payloads, and only root `./PKGINFO` is treated as package metadata. Regression tests cover payload files named `seen.txt`, `members.txt`, `list.txt`, and nested `PKGINFO`. Core package suite passed `PASS=56 FAIL=0`; Core shell workflow on main passed as run `39952252677`.
- Audio QEMU failure was inspected from artifact `aira-octave-build-40.zip`, run `39949301502`. The serial log proves the kernel enumerates `HDA Intel` but the guest audio startup cannot find a mixer or playback through the existing userspace probe. PR #25 uses `/proc/asound/pcm` as an additional kernel-backed playback-PCM detection path, while keeping actual test-tone submission mandatory. Core CI passed (`39951931643`); full QEMU run `39951931650` is still in progress.
- PR #26 ports service-manager hardening onto current main: validates service names before path construction; validates resource limits, nice, and umask; applies those limits to the launched child; and adds isolated traversal/resource-limit regressions. Core CI passed, including `SERVICE GUARD TEST PASS`, malformed-limit rejection, and child-limit enforcement (`39952199037`). Full QEMU run `39952199040` remains in progress; do not merge until its guest integration outcome is inspected.
- Main full QEMU run after package/release changes is `39952253007` and is still running. No current release/ISO pass is claimed. PR #14 and #16 are older conflicting branches superseded by the current-main service/release fixes; they still need closure or explicit follow-up once the current branches are verified.


## 2026-10-28 — Audio playback and full QEMU release pipeline

- Merged PR #27 as commit `81019de8b87e41c5a2dbd2a4ffcc865ca0843a92`. The audio service now resolves ALSA configuration/plugins from the persistent desktop filesystem when running from initramfs, and playback detection has a kernel PCM inventory fallback. Failure diagnostics report ALSA cards, PCMs, device nodes, and configuration paths rather than silently claiming success.
- Full GitHub Actions run [40682206328](https://github.com/manansulya01/Aira-Octave/actions/runs/40682206328) passed on `main`. The recorded gates include GUI, network, safe recovery, storage persistence, support-bundle integration, audio regression `PASS=22 FAIL=0`, and release ISO boot.
- Scope: this verifies the repository's QEMU/CI hardware profile, not physical hardware or every sound device. The release still needs a stronger ISO test that attaches the companion persistent rootfs, and home-directory persistence is under separate verification.
- Daily-use blockers found during follow-up audit: the normal GUI startup launches `aira-session` directly from PID 1 (therefore the desktop session runs as root), and `/home/aira` was not bound to persistent storage. These must be resolved and tested before calling the system daily-use ready.


## 2026-10-28 — Persistent user home verified across reboot

- Merged PR #31 as commit `2fa257f68b232b81426b409c0122eb7d1aeea2a6`.
- The rootfs builder now sets and verifies `/home/aira` as UID/GID 1000 with mode 0700 in the generated ext4 image. Init binds `/persist/home/aira` to `/home/aira` only after the persistent filesystem is mounted, refusing symlink/non-directory paths on the writable data disk.
- Full QEMU workflow run [40684589522](https://github.com/manansulya01/Aira-Octave/actions/runs/40684589522) passed, including the two-boot storage test that writes a marker as the unprivileged `aira` account and verifies it on the next boot.
- PR #30 separately passed the stronger ISO boot test with the companion persistent rootfs attached in run [40682408887](https://github.com/manansulya01/Aira-Octave/actions/runs/40682408887).
- Remaining daily-use blocker: desktop application privilege separation is still under verification in PR #33. The X server remains privileged in that proposed change; do not describe it as fully rootless graphics or as certified for physical hardware.

## 2026-11-03 — Default desktop boot merged; security posture re-audited

- Merged PR #36 (`7ad20c0`): the default release ISO entry requests the desktop;
  the autotest entry remains separate and serial recovery remains available.
- The PR's full QEMU workflow passed: kernel/initramfs build, desktop and GUI
  checks, network/loopback, safe recovery, persistence, support bundle,
  release artifact creation, and generated ISO boot. Core shell checks passed.
- Re-audited `docs/SECURITY.md` against the current account files, init path,
  and desktop privilege model. The prior document was stale: it still claimed
  the GUI ran as root after the unprivileged desktop change.
- Documented remaining release blockers explicitly: locked account passwords,
  no end-to-end authenticated login, no firewall baseline, no trusted signed
  update chain, no Secure Boot/full-disk encryption, and incomplete physical
  hardware validation.
- These documentation corrections do not close those security gaps or make
  the OS daily-use ready. Fresh main-branch workflows triggered by the merge
  are still required before treating the merged revision as verified.
## 2026-11-11 — Authenticated login, firewall baseline, signed updates, ISO boot (verified)

- Normal boot now ends at an authenticated console login gate: `/init` execs
  `/sbin/aira-loginmgr`, which supervises `getty` -> busybox `login` on the
  console tty and respawns the prompt after each session ends. Safe mode and
  the explicit `aira_rescue=1` flag remain the documented recovery paths to the
  serial recovery shell. The authenticated user's shell (`/usr/bin/aira-shell`)
  starts the desktop (X + JWM) when `aira_gui=1` and tears it down on logout.
- Password storage migrated to the standard SHA-512 crypt format (`$6$salt$hash`,
  produced by busybox `mkpasswd -m sha512 -P 0`), the format busybox `login`
  verifies via `crypt(3)`. First-boot setup (`aira-firstboot`) installs initial
  credentials once; committed account changes are synced to `/persist/etc`.
- Init restores the persistent account database before the login gate; safe
  mode never touches persistent data.
- Firewall baseline shipped and verified: default-deny inbound policy with
  loopback/established/related and limited ICMP allowed, persisted to
  `/etc/aira/firewall.rules`; enforcement verified in QEMU via
  `scripts/test-firewall.sh` (with kernel netfilter filter-table options enabled
  for the legacy iptables backend).
- Signed update machinery shipped and verified: fail-closed RSA-SHA256 manifest
  verification, payload SHA-256 checks, downgrade refusal, unsigned/tampered
  rejection; verified in QEMU via `scripts/test-update.sh`.
- Release ISO boot test updated for the login-first flow (`scripts/test-iso.sh`)
  and now PASSES against the 1.5.0 release ISO with the companion rootfs attached.
- Verification this session (all real runs with exit statuses checked):
  userspace static PASS, kernel PASS, safe mode PASS, login 9/9 PASS,
  desktop login 9/9 PASS, user 90/90 PASS, firewall PASS, update PASS,
  release build PASS, ISO boot PASS.
- Remaining blockers: Secure Boot/full-disk encryption, physical hardware
  validation, per-application firewall allow policy, service-supervisor least
  privilege, physical installer hardware validation.


## 2026-11-17 — GUI netman contract, audio environment reporting, release gate (verified)

### WHAT FOUND
- `scripts/test-gui.sh` failed with `GUI-TEST FAIL: netman`: in a no-NIC QEMU boot
  where the IPC/network control plane was reachable, `gui/aira-netman --once` took
  the bus path and printed routes/DNS but no interface/address inspection output,
  so the gui check (`grep -qi "interface\|address"`) failed despite loopback being
  present and inspectable.
- Combined GUI/audio in-guest autotest failed audio because ALSA userspace tools
  (`amixer`, `aplay`, `speaker-test`, etc.) were not staged in the rootfs image;
  `aira-audio start/test` correctly refused to claim playback without required tools.
  APT package retrieval was unavailable in this environment (403), so staging from
  repositories could not be completed here.
- `rootfs/` staging contained stale GUI apps (notably `aira-session` without
  unprivileged-desktop confirmation), causing `GUI-TEST FAIL: window manager did not
  confirm unprivileged execution` until synced from `gui/` (repo source of truth).
- Full aggregate run (`scripts/test-all.sh`, 20261117-092245) initially reported
  `iso FAIL` because rebuilt release artifacts were root-owned/unreadable to the
  test user (`Could not open .../aira-rootfs.img: Permission denied`); after
  `chown -R manan:manan release`, `scripts/test-iso.sh 1.5.0` passed.

### WHAT CHANGED
- `gui/aira-netman` / `rootfs/usr/bin/aira-netman`: `--once` now reports interface
  and address inspection in the bus/control-plane path (formatted from `aira-net list`
  plus address/route/DNS facts), so inspection is explicit whether or not an external
  NIC exists; fallback path unchanged in intent.
- `gui/aira-gui-test` / `rootfs/usr/bin/aira-gui-test`: netman check verifies correct
  no-external-NIC contract (inspection succeeds and reports interface/address with
  loopback present) instead of a loose substring-only assumption.
- `scripts/test-net.sh`: netman migration check verifies `--once` reports
  interface/address inspection (loopback) — correct contract, not `^lo|` pipe format.
- `initramfs/sbin/guest-nettest.sh`: when a virtual NIC is present and `aira-netman`
  is installed (e.g. `/persist/usr/bin/aira-netman` with rootfs drive), verifies
  `aira-netman --once` reports real interface/address for the discovered NIC; if
  netman is not installed in-image, logs an explicit INFO skip (no false pass/fail).
- `initramfs/sbin/guest-autotest.sh` + `scripts/test-gui.sh`: when `aira_audiotest=1`
  and ALSA userspace tools are genuinely unavailable, report `AUDIO TEST UNAVAILABLE`
  / `AUDIO USER TEST UNAVAILABLE` with diagnostics and no playback claimed (not a
  pass, not a spurious fail of playback logic); real playback still yields
  `AUDIO TEST PASS`. Preserved `scripts/test-audio.sh` mocked ALSA regression.
- Synced GUI apps from `gui/` into `rootfs/usr/bin` (incl. `aira-session` with
  unprivileged WM confirmation) and rebuilt rootfs/initramfs/release 1.5.0.

### WHY
- Netman must distinguish: inspection working with interfaces/addresses present (incl.
  loopback-only), inspection working with no external interface, vs broken inspection.
  The previous bus-path output hid interface/address facts, causing a false-negative
  test in a valid no-NIC environment.
- Audio cannot claim successful hardware playback without required tools/device path;
  explicit unavailability reporting is honest and avoids faking success. Mocked control
  logic remains regression-tested separately.

### EXACT TEST COMMANDS, EXIT STATUS, LOG PATHS (this session, real runs)
- `bash gui/aira-netman --once` (host) — exit 0; output includes interface/address and loopback.
- `bash scripts/test-net.sh` — **PASS (115/0, exit 0)**; log stdout `/tmp/test-net.log`.
- `bash scripts/test-audio.sh` — **PASS (24/0, exit 0)**; stdout `/tmp/test-audio.log`.
- `bash scripts/build-gui.sh` — **FAIL (exit 1)** apt 403 prevented full package staging; log `/tmp/build-gui.log`.
  ALSA binaries could not be fetched from repos in this environment (documented limitation).
- `bash scripts/build-rootfs.sh 512` — **PASS (exit 0)**; `/tmp/build-rootfs.log`, `/tmp/build-rootfs2.log`.
- `bash scripts/build-initramfs.sh` — **PASS (exit 0)**; multiple rebuilds (`/tmp/build-initramfs*.log`).
- `bash scripts/test-gui.sh` — **PASS (exit 0)** (GUI markers OK; audio explicitly
  unavailable/no playback claimed); `/tmp/test-gui2.log`,
  log `/home/manan/Aira-Octave/logs/final-completion/gui/gui-20261116-114705.log`.
- `bash scripts/test-login.sh` — **PASS (9/9, exit 0)**; `/tmp/test-login.log`.
- `bash scripts/test-desktop-login.sh` — **PASS (9/9, exit 0)**; `/tmp/test-desktop-login.log`.
- `bash scripts/test-update.sh` — **PASS (exit 0)**; `/tmp/test-update.log`,
  `/home/manan/Aira-Octave/logs/final-completion/update/qemu-20261116-115332.log`.
- `bash scripts/test-firewall.sh` — **FAIL (exit 1)** first attempt due to QEMU write-lock
  contention on shared `aira-rootfs.img` (`/tmp/test-firewall.log`,
  `/home/manan/Aira-Octave/logs/final-completion/firewall/qemu-20261116-115332.log`);
  rerun **PASS (exit 0)** (`/tmp/test-firewall2.log`,
  `/home/manan/Aira-Octave/logs/final-completion/firewall/qemu-20261116-120158.log`).
- `bash scripts/test-services.sh` — **PASS (exit 0)**; `/tmp/test-services.log`.
- `bash scripts/test-network.sh` — **PASS (exit 0)**; `/tmp/test-network.log`.
- `bash scripts/test-storage.sh` — **PASS (exit 0)**; `/tmp/test-storage.log`.
- Ad-hoc nettest (virtual NIC): `bash scripts/boot-qemu.sh --timeout 360 --log /tmp/nettest-drive3.log --net user --drive aira-rootfs.img --append 'aira_nettest=1'` — **exit 0**,
  `NETTEST OK: netman reports real interface/address for eth0`, `===== NETTEST PASS =====`.
- `wsl -d Ubuntu -u root -- bash scripts/build-release.sh 1.5.0` — **PASS (exit 0)**; `/tmp/build-release4.log`.
- `bash scripts/test-all.sh` (full aggregate) — **exit 1** overall (`/tmp/test-all-full.log`,
  summary `/home/manan/Aira-Octave/logs/final-completion/summary/test-all-20261117-092245.log`);
  per-suite results recorded below (all PASS except iso in-run failure explained):
  kernel PASS, userspace-static PASS, shell PASS, rootfs-atomic PASS, features PASS,
  release-guards PASS, files PASS, login PASS, desktop-login PASS, firewall PASS,
  update PASS, safe-mode PASS, settings PASS, terms PASS, sysstat PASS, network PASS,
  user PASS, packages PASS, audio PASS, update-safety PASS, install-guard PASS,
  guest-installer-guard PASS, support-bundle PASS, doctor PASS, manifest PASS,
  services PASS, services-guards PASS, storage PASS, legacy-network PASS, gui PASS,
  demo PASS, iso FAIL rc=1 (QEMU `Permission denied` opening root-owned
  `release/aira-octave-1.5.0/aira-rootfs.img`; log
  `/home/manan/Aira-Octave/logs/final-completion/release/iso-boot-1.5.0-20261117-093550.log`).
- After `chown -R manan:manan release`: `bash scripts/test-iso.sh 1.5.0` — **PASS (exit 0)**;
  `/tmp/test-iso-rerun.log`,
  `/home/manan/Aira-Octave/logs/final-completion/release/iso-boot-1.5.0-20261117-112812.log`.

### RELEASE ARTIFACTS
- Rebuilt 1.5.0 (`/home/manan/Aira-Octave/release/aira-octave-1.5.0`, tarball, ISO,
  checksums `/home/manan/Aira-Octave/release/aira-octave-1.5.0.sha256`) from current
  kernel/initramfs/rootfs; ISO boot/login-gate verified PASS post-permission-fix.
- Initramfs/rootfs now include corrected netman/gui-test/nettest behavior and synced
  GUI session; ALSA userspace binaries remain absent from rootfs image in this build
  environment (APT 403), with explicit in-guest unavailability reporting.

### REMAINING PROBLEMS / NEXT PRIORITIES
- ALSA userspace tools (`alsa-utils`: `amixer/aplay/arecord/speaker-test/alsactl`)
  not staged in rootfs due to package-fetch unavailability here; in-guest audio is
  honestly reported unavailable (no playback claimed). Stage tools/libs when package
  access is available and re-verify real HDA playback in QEMU (`AUDIO TEST PASS`).
- Full aggregate suite’s iso step failed in-run only due to release-file ownership;
  rerun `scripts/test-all.sh` (or at minimum iso) in a clean-permission environment
  to obtain a single fully-green aggregate log.
- `test-nettest` (virtual-NIC deep suite) netman check now passes with drive; ensure a
  dedicated host runner/CI wiring covers it as required.
- Broader blockers unchanged: Secure Boot/full-disk encryption, physical-hardware
  validation, per-application firewall egress/allow policy, service-supervisor least
  privilege, real-hardware installer validation.

## 2026-11-19 — Aggregate verification green, ISO test snapshot fix, release checksum consistency (verified)

### WHAT FOUND
- `scripts/test-iso.sh` attached the companion release rootfs read-write; booting (journal replay/guest writes) mutated `release/aira-octave-1.5.0/aira-rootfs.img`, causing it to diverge from `release/aira-octave-1.5.0.sha256` after verification runs. The published tarball/ISO/boot artifacts still matched their checksums.
- `release/MANIFEST.txt` is regenerated by `scripts/release-manifest.sh`/`scripts/test-manifest.sh` to record local build outputs at generation time; it was refreshed during aggregate verification to current HEAD/local artifact hashes.
- Real guest ALSA playback remains blocked in this environment: `apt-get update`/package fetch returns 403 from configured Ubuntu repositories; no cached `alsa-utils`/`amixer`/`aplay`/`arecord`/`speaker-test`/`alsactl` binaries or debs found locally outside rootfs/build context. `aira-audio` correctly reports required tools missing.

### WHAT CHANGED
- `scripts/test-iso.sh`: boot the companion release rootfs with `snapshot=on` so published release images are not mutated by verification boots, while still verifying boot/login-gate markers against the release content.
- `release/MANIFEST.txt`: refreshed via `scripts/release-manifest.sh` to reflect current HEAD (`c53719dc1`) and current local build artifact hashes (local `aira-rootfs.img` is mutated by read-write QEMU test boots; this manifest tracks local build outputs per its note).
- `release/aira-octave-1.5.0/aira-rootfs.img`: restored from `release/aira-octave-1.5.0.tar.gz` to match the published checksum in `release/aira-octave-1.5.0.sha256` (release directory consistency restored).

### WHY
- Verification must not silently mutate published release artifacts; snapshot-backed ISO boot preserves checksum/manifest consistency of the published release.
- Aggregate release-gate evidence must be a single complete, captured run with explicit per-suite results.

### EXACT TEST COMMANDS, EXIT STATUS, LOG PATHS (real runs)
- `cd release && sha256sum -c aira-octave-1.5.0.sha256` — **PASS** after restoring rootfs from tarball (all 5 artifacts OK: tar.gz, iso, bzImage, initramfs.cpio, aira-rootfs.img). Pre-restore state showed rootfs checksum mismatch due to prior read-write verification boot mutation.
- `bash scripts/test-all.sh > /tmp/test-all-20261118.log 2>&1` — **PASS (exit 0)**, single complete aggregate run.
  - Summary: `/home/manan/Aira-Octave/logs/final-completion/summary/test-all-20261118-114720.log`
  - Full output: `/tmp/test-all-20261118.log`
  - Suite results (all PASS): `kernel`, `userspace-static`, `shell`, `rootfs-atomic`, `features`, `release-guards`, `files`, `login`, `desktop-login`, `firewall`, `update`, `safe-mode`, `settings`, `terms`, `sysstat`, `network`, `user`, `packages`, `audio`, `update-safety`, `install-guard`, `guest-installer-guard`, `support-bundle`, `doctor`, `manifest`, `services`, `services-guards`, `storage`, `legacy-network`, `gui`, `demo`, `iso`.
  - ISO within aggregate: `scripts/test-iso.sh release/aira-octave-1.5.0.iso` **PASS** (snapshot companion rootfs) — log `/home/manan/Aira-Octave/logs/final-completion/release/iso-boot-1.5.0-20261118-120138.log`.
  - GUI within aggregate: **PASS** with audio explicitly unavailable/no playback claimed (`AUDIO TEST UNAVAILABLE`, required ALSA tool `amixer` not installed) — log `/home/manan/Aira-Octave/logs/final-completion/gui/gui-20261118-115735.log`.
- `bash scripts/release-manifest.sh` — **PASS** (manifest written; 0 missing artifacts).

### RELEASE ARTIFACTS / INTEGRITY
- Published 1.5.0 checksums in `release/aira-octave-1.5.0.sha256` verified against `release/` contents (including restored `release/aira-octave-1.5.0/aira-rootfs.img`).
- `scripts/test-iso.sh` now uses snapshot to avoid mutating the published companion rootfs during future verification runs.

### REMAINING PROBLEMS / NEXT PRIORITIES (honest)
- **Real guest ALSA playback not verified (environment-blocked):** ALSA userspace tools/deps (`alsa-utils`, `amixer`, `aplay`, `arecord`, `speaker-test`, `alsactl`, `libatopology2t64`, etc.) cannot be fetched from configured repos (HTTP 403) and are not available locally as packages/binaries in this environment. Audio remains explicitly reported unavailable in in-guest combined tests; mocked audio suite passes. Stage tools from a trustworthy source when available and re-verify genuine `AUDIO TEST PASS` in QEMU with duplex HDA hardware path.
- **Broader mission blockers unchanged:** Secure Boot/full-disk encryption not implemented/tested; physical-hardware validation not performed; per-application firewall egress/allow policy incomplete; service-supervisor least-privilege hardening incomplete; real-hardware installer validation pending (disposable-VM installer tests covered by existing suites).
- **Ubuntu-class desktop/app ecosystem:** many requested capabilities (full hardware driver breadth, browser/app packaging ecosystem, suspend/resume/printing across real hardware, comprehensive native app suite, FDE/Secure Boot, AI foundation) require substantial additional implementation and/or physical hardware/external dependencies beyond this verified pass.

## 2026-11-21 — Desktop settings completeness pass and local AI assistant foundation (verified)

### WHAT CHANGED
- `gui/aira-settings` (and synced to `rootfs/usr/bin/aira-settings`): expanded into a clearer, more complete settings view covering About/System, Managed Settings, Appearance & Display, Network, Sound & Bluetooth, Keyboard & Mouse, Users & Accounts/Privacy, Security, Storage & Power, and Applications & Updates. All unavailable capabilities (brightness/backlight, Wi-Fi/Bluetooth hardware/stack, mixer/audio hardware, Secure Boot/FDE not implemented) are reported explicitly; no fake controls added. Existing managed-store actions preserved (hostname/theme/night/opacity/DHCP/diagnostics/update check).
- Added `aira-assist` (`initramfs/usr/bin/aira-assist`, `gui/aira-assist`, `rootfs/usr/bin/aira-assist`): honest local-first assistant foundation. Provides system status summaries, help/docs search, and rule-based local guidance; clearly reports when no local AI model/runtime is configured. Optional local model integration is an extension point via `AIRA_AI_MODEL_PATH`/`AIRA_AI_RUNTIME`; no models downloaded automatically; core OS remains fully functional without AI.
- `gui/aira-launcher` + rootfs copy: added "Aira Assist" discoverable entry (System category).
- `scripts/build-gui.sh`: include `aira-assist` in GUI staging copy list.
- Rebuilt `initramfs.cpio` and `aira-rootfs.img` (local build outputs) with the above changes.

### WHY
- Improves everyday settings usability and transparency while preserving existing tested contracts and honest capability reporting.
- Establishes a safe, modular AI-native foundation without making core OS behavior depend on AI services or claiming unverified inference.

### EXACT TEST COMMANDS, EXIT STATUS, LOG PATHS (real runs)
- `bash scripts/test-settings.sh` — **PASS (55/0, exit 0)**; `/tmp/test-settings-ai.log`.
- `bash scripts/test-features.sh` — **PASS (52/0, exit 0)**; `/tmp/test-features-ai.log`.
- `bash scripts/test-shell.sh` — **PASS (107/0, exit 0)**; `/tmp/test-shell-ai.log`.
- `bash scripts/test-gui.sh` — **PASS (exit 0)**; GUI markers OK; audio explicitly unavailable/no playback claimed (`AUDIO TEST UNAVAILABLE`, missing `amixer`); `/tmp/test-gui-ai.log`; `logs/final-completion/gui/gui-20261121-111216.log`.
- `bash scripts/build-initramfs.sh` — **PASS (exit 0)**; `/tmp/build-initramfs-ai.log`.
- `bash scripts/build-rootfs.sh 512` — **PASS (exit 0)**; `/tmp/build-rootfs-ai.log`.
- `sh -n initramfs/usr/bin/aira-assist gui/aira-settings gui/aira-launcher` — syntax OK.

### REMAINING PROBLEMS / NEXT PRIORITIES (honest)
- Full `scripts/test-all.sh` not re-run after these targeted-verified changes in this session; a fresh single aggregate green run is still required before claiming full regression coverage for this revision.
- Real guest ALSA playback remains environment-blocked (APT 403/no local ALSA userspace tools); audio reported unavailable honestly, no playback claimed.
- Remote publication not performed: unable to verify remote had no unexpected changes in this environment (git remote/network operations timed out/hung); local branch remains ahead. Do not force push.
- Broader mission blockers remain: Secure Boot/FDE, physical hardware validation, complete per-app firewall egress policy, service-supervisor least-privilege hardening, real-hardware installer validation, full Ubuntu-class app/hardware/AI ecosystem scope.
