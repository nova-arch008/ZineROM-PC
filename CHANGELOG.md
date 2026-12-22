# Changelog

All notable changes to ZineROM PC are recorded here.
Format follows Keep a Changelog. Dates are UTC.

## [Unreleased] - Alpha 2 (Android 17 migration, 2026-12-22)

### Added
- `config/base-a17.env`: pinned Android 17 x86_64 base (LineageOS 24.0 for
  PCs / CapivaOS), ISO URL, size, SHA-256 and verified build fingerprint.
- `overlay/a17/grub.cfg`: ZineROM PC Alpha 2 GRUB menu (Live, Installer
  hint, persistent live, safe graphics, Diagnostics submenu, Windows
  chainload, Secure Boot help). Kernel command lines unchanged upstream.
- `overlay/a17/SECURE_BOOT.txt`, `overlay/a17/ZINEROM_README.TXT`.
- `scripts/build-iso-a17.sh`: verify base ISO, remaster with xorriso
  (`-boot_image any replay`), generate loopback.cfg, SHA-256.
- `scripts/validate-iso-a17.sh`: 43 structural and content checks.
- `scripts/test-qemu-a17.sh`: QEMU UEFI (OVMF) and direct-kernel serial
  test with frame analysis.
- `.github/workflows/alpha2-a17-iso.yml`: download + verify base, remaster,
  validate, advisory QEMU test, ISO and QEMU artifacts.
- `docs/ANDROID_17_BASE_RESEARCH.md`, `docs/SAMSUNG_DONOR_RESEARCH.md`,
  `docs/ONE_UI_9_A17_COMPATIBILITY.md`, `docs/ALPHA2_MIGRATION_PLAN.md`.

### Verified
- Base ISO (`lineageos-pc-latest.iso`, 2,871,074,816 bytes) SHA-256
  `2209ed2820ae0262796259a2e3fcce809b87f3b7c34e57f11a9d7237251992c7`.
- `system.img` build.prop: `ro.build.version.release=17`, `sdk=37`,
  fingerprint `LineageOS/lineage_pc_x86_64/pc_x86_64:17/CP2A.260605.016/202612211630:userdebug/test-keys`.
- Alpha 2 ISO built locally: 2,871,197,696 bytes, SHA-256
  `9fb72b950c68c112d0ecc8005b05d76e2510d8a71e883ed793c6a32abc184c9a`.
- ISO validation: 43/43 passed.
- QEMU TCG (no KVM): kernel 7.2.15-lineage-pc boots, pc-init finds the live
  folder on the ISO, Android init starts; UEFI OVMF -> GRUB ZineROM menu ->
  Live entry boot observed. Full desktop UI not confirmed. See
  `docs/TESTING.md`.

### Not done
- ZineROM Home APK for Android 17 (system shows the LineageOS PC desktop).
- Physical laptop test (level E), installation test (F/G), hardware
  driver verification (H).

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
- CI run `50912938985` success: build, tests, validation, ISO artifact.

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
