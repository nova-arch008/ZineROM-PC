# Changelog

All notable changes to ZineROM PC are recorded here.
Format follows Keep a Changelog. Dates are UTC.

## [Unreleased] - Ultra Stable Edition (Android 17)

### Ultra Stable Edition base selection, ISO build, safety tests and docs (2026-12-23)

#### Added
- Branch `development/stable-edition` (from `development/experimental`).
- `config/base-stable.env`: pinned upstream build
  `lineage-pc-combined-20261223-0927.iso` (2,872,739,840 bytes, SHA-256
  `d71adf7c...fdf9fd`), Android 17 / API 37, security patch 2026-12-01.
- `overlay/stable/grub.cfg`: Ultra Stable menu with exact upstream default
  command line, Installer hint, persistent live, Intel UHD 620 only
  (`amdgpu.modeset=0`), safe graphics (`nomodeset`), diagnostics, recovery
  and Windows chainload, UEFI firmware settings, help.
- `overlay/stable/ZINEROM_README.TXT`, `SECURE_BOOT.txt`.
- `scripts/build-iso-stable.sh`, `scripts/validate-iso-stable.sh` (61 checks,
  including `fsck.erofs`), `scripts/test-stable-static.sh`.
- `.github/workflows/stable-edition-iso.yml`: cache/verify base, build,
  validation, static audit, 15-minute advisory QEMU UEFI test, artifacts,
  and guarded `stable-v*` release job.
- `INSTALLATION.md`, `TESTING.md`, `docs/STABLE_BASE_SELECTION.md`.
- `docs/ARCHITECTURE.md` updated for Ultra Stable Edition.

#### Changed
- Project direction: Samsung One UI objective cancelled. Ultra Stable Edition
  targets reliability for the Lenovo IdeaPad 330-15IKB (81DE).
- README rewritten as a public project README with verified / partial /
  untested / unsupported status.
- BUILD_STATUS, HARDWARE_COMPATIBILITY, KNOWN_ISSUES, NEXT_TASK updated for
  the Ultra Stable A-J verification model and 90 GB target partition.
- `docs/INSTALLATION.md` and `docs/TESTING.md` now point to the root current
  guides; earlier Experimental versions stay in git history.

#### Verified
- Selected base: no ready maintained Android 16 x86_64 PC image found;
  maintained Android 17 CapivaOS selected on technical evidence.
- New base inspected: 4,808 kernel modules, 4,178 firmware files;
  `system/build.prop` Android 17, SDK 37, fingerprint
  `.../202612230927:userdebug/test-keys`.
- Built `out/ZineROM-PC-UltraStable-x86_64.iso`: 2,872,836,096 bytes,
  SHA-256 `2a8a9f17071b870a3e245b571d210f2cc47448471ff831c3028567c33cd20948`.
- Validation: 61/61 passed locally and in CI (A-C). Static safety/tuning/
  hardware-path audit: 48/48 passed (static evidence only).
- CI run `51431175572` success (commit `cb9480f`): base verify, build,
  validation, static audit, 15-minute advisory QEMU UEFI test, artifact upload.
  ISO artifact `ZineROM-PC-UltraStable-x86_64` (2,542,047,367 bytes); evidence
  artifact `zinerom-ultrastable-evidence` (11,245 bytes). Release job skipped
  (no `stable-v*` tag).
- QEMU UEFI diagnostic: ZineROM menu -> kernel/initrd -> pc-init -> Android
  init -> boot animation (15 screenshots, 12 distinct frames, 900 s, TCG, no
  kernel panic). Desktop not observed in 900 s. Details in
  `docs/qemu-stable-result.txt`.
- No physical laptop boot, desktop, driver, installation, reboot, shutdown or
  stability test yet.

#### Not changed
- Kernel, initrd, `system.img`, shim, GRUB, `efi.img` and boot records stay
  byte-identical to the pinned upstream ISO. No extra kernel tuning. No
  Samsung binary included.

## [Unreleased] - Experimental (Android 17)

### Experimental ISO, recovery/diagnostics menu, new pinned base (2026-12-23)

#### Added
- `config/base-experimental.env`: pinned new upstream snapshot (2026-12-22,
  2,872,686,592 bytes, SHA-256 `cf382f16...984c`).
- `overlay/experimental/grub.cfg`: Experimental menu with Live, Installer,
  persistent live, safe graphics, Intel-only fallback (`amdgpu.modeset=0`),
  diagnostics/hardware probes, recovery/rescue (installed system chainload,
  shim, Windows Boot Manager, firmware settings), help submenu.
- `overlay/experimental/ZINEROM_README.TXT`, `SECURE_BOOT.txt`.
- `scripts/build-iso-experimental.sh`, `scripts/validate-iso-experimental.sh`
  (55 checks).
- `.github/workflows/experimental-a17-iso.yml`.
- `NEXT_TASK.md`, `docs/ARCHITECTURE.md`, `docs/qemu-experimental-result.txt`.

#### Changed
- Moved primary development to branch `development/experimental`; Alpha 1 and
  Alpha 2 stay preserved on `development/alpha-1`.
- Updated `README.md`, `BUILD_STATUS.md`, `KNOWN_ISSUES.md`,
  `HARDWARE_COMPATIBILITY.md`, `docs/BASE_SELECTION.md`,
  `docs/INSTALLATION.md`, `docs/TESTING.md` to the A-K verification model
  and the Experimental ISO.
- `HARDWARE_COMPATIBILITY.md`: added static module/firmware evidence for the
  IdeaPad hardware; still no physical test claims.

#### Verified
- Built `out/ZineROM-PC-Experimental-x86_64.iso`: 2,872,770,560 bytes,
  SHA-256 `56f8ff8243ff95c311847271edbc1bbf677eeffe2c5884b3afc3be4c8338d5b4`.
- Structure validation: 55/55 passed locally (levels A-D); CI passed 52/52
  structure checks (build.prop checks need `SYS_ROOT`).
- New upstream snapshot build.prop checked: Android 17, SDK 37, fingerprint
  `.../202612221705:userdebug/test-keys`.
- CI run `51342185211` success (commit `e728d67`), ISO artifact
  `ZineROM-PC-Experimental-x86_64` (2,542,037,193 bytes) and QEMU evidence
  artifact uploaded.
- Advisory QEMU UEFI run: ZineROM Experimental menu -> kernel/initrd ->
  pc-init -> Android init -> zygote preload at 586.43 s under TCG; desktop
  not reached in 600 s; no kernel panic. Details in
  `docs/qemu-experimental-result.txt`.
- Upstream installer behavior inspected statically; not run on disk yet.

#### Not changed
- Kernel, initrd, `system.img`, shim, GRUB, `efi.img` and boot records stay
  byte-identical to the pinned upstream ISO. No Samsung binary included.

## [Unreleased] - Alpha 2

### One UI 7/8/9 native port feasibility (2026-12-22)

#### Changed
- `docs/ONEUI9_PORT_FEASIBILITY.md`: expanded to compare One UI 7, 8 and 9
  for native bare-metal x86_64. Verdict: none can be built; One UI 8 is the
  most viable hypothetical candidate but still blocked by ARM64-only binaries,
  closed Samsung framework, Samsung HALs/kernel/TrustZone and licensing.
- `docs/SAMSUNG_DONOR_RESEARCH.md`: added version/donor choice (One UI 8,
  Galaxy S23/S22 firmware) beside the One UI 9 donor reference.
- `README.md`, `BUILD_STATUS.md`, `KNOWN_ISSUES.md`,
  `docs/ONE_UI_9_A17_COMPATIBILITY.md`: aligned with the genuine One UI
  objective; no emulator is a final solution and no theme is labelled One UI.

#### Not changed
- No build script, base image, overlay or installer change. Alpha 1 and
  Alpha 2 work is preserved. No Samsung binary is included.

## [Unreleased] - Alpha 1

### Day 2 - Build pipeline, installer safety, first ISO, QEMU test (2026-12-21)

#### Added
- Public repository `nova-arch008/ZineROM-PC`; branch `development/alpha-1`.
- `overlay/efi/boot/android.cfg`: ZineROM GRUB2 menu (Live, Live PC Mode,
  Live No Setup Wizard, Installer, Diagnostics; no Auto Install entries;
  Windows/UEFI chainload kept).
- `overlay/isolinux/isolinux.cfg`: ZineROM isolinux menu (same policy).
- `overlay/installer/zinerom-lib.sh`: target safety rules (refuse NTFS/FAT/
  exFAT/BitLocker/LUKS/LVM/swap/ESP, minimum 32 GB, warn above 128 GB,
  exact typed `INSTALL`).
- `scripts/patch-installer.py`: patches the upstream `1-install` installer
  and installed GRUB template; fails if upstream anchors are missing.
- `scripts/build-iso.sh`: verified download, extract, overlay, initrd/installer
  repack, optional APK injection (`WITH_UI=1`), hybrid BIOS+UEFI ISO, SHA-256.
- `scripts/validate-iso.sh`: 39 structural and content checks.
- `scripts/test-installer.sh`: fixture and static tests (40 checks; 53 with
  the patched installer tree).
- `scripts/test-qemu.sh`: QEMU UEFI boot test with OVMF, screendumps and log.
- `.github/workflows/build-iso.yml`: build, test, validate, QEMU (advisory),
  artifact upload, release on version tags.
- `docs/TESTING.md`: test report.

#### Changed
- Installer branding: `OS_TITLE=ZineROM PC`, `EFI_LABEL=ZineROM-PC`,
  `INSTALL_LABEL=ZineROM`, directory `android-alpha1`.
- Installer `format_fs` and `make_userdata_part`: only "Do not re-format" and
  "ext4"; every target passes the safety guard.
- Installer `make_esp`: existing ESP is used but never formatted.
- Installer `do_install` / `auto_partition`: refuse `AUTO_INSTALL`.
- Upstream ISO `.disk/info` and volume ID replaced with ZineROM values.

#### Verified
- Installer tests: 40/40 (lib) and 53/53 (patched installer tree).
- ISO built locally: 2,344,222,720 bytes, SHA-256
  `c554556511f2ad64e5421f2a59ecfb78c35db58d0c04651e84d0e415f78ee843`.
- ISO structural validation: 39/39 passed.
- QEMU UEFI boot (TCG): OVMF -> GRUB -> kernel -> initrd console observed.
  Android UI not observed within the 12-minute run. Physical laptop: not
  tested.

#### Fixed
- CI: removed `firmware-ovmf`, which is not an Ubuntu 24.04 package.
- Validation script: relative ISO path and quoted xorriso path handling.
- Build script: upstream `install.img` cpio archive has no clean trailer;
  extraction now accepts that case after checking the extracted files.

#### Not done yet
- ZineROM Home APK (original interface) - not built.
- Physical laptop test (level E).
- Persistent installation test.

### Day 1 - Research and repository setup (2026-12-21)

#### Added
- Project documents: `README.md`, `BUILD_STATUS.md`, `HARDWARE_COMPATIBILITY.md`,
  `KNOWN_ISSUES.md`.
- `config/base.env` with the selected upstream base, verified SHA-256 and
  installer size limits.
- `docs/BASE_SELECTION.md`: comparison of Bliss OS, Android-x86 and other
  Android PC projects; decision to use Bliss OS 16.9.7 FOSS Generic.
- `docs/ONE_UI_9_ANALYSIS.md`: technical and legal analysis of Samsung
  One UI 9 components (SystemUI, One UI Home, Settings, framework, Knox,
  DeX) on x86_64.
- `docs/INSTALLATION.md`: ZineROM installer flow and safety rules.

#### Verified
- Upstream Bliss OS 16.9.7 FOSS Generic ISO downloaded (2,342,518,784 bytes)
  and SHA-256 matched the published value
  `735cb962ec6bd92b62eb82a812831a38d79a0dfdf12b7973d2d0f7ab001ba68e`.
- ISO structure inspected (bootloaders, kernel 6.1.112-gloria-xanmod1,
  initrd, install.img, system.efs, menu configs).
