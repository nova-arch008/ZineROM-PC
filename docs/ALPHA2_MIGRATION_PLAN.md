# ZineROM PC Alpha 2 - Migration Plan (Android 13 -> Android 17)

Date: 2026-12-22
Status: executed in this session; results in `BUILD_STATUS.md`, `docs/TESTING.md`.

## Audit of the existing project (before changes)

- Repo: `nova-arch008/ZineROM-PC`, branch `development/alpha-1`, latest
  commit before Alpha 2: `60161fd` (docs), local `8cef542`.
- Alpha 1 base: Bliss OS 16.9.7 FOSS Generic, **Android 13**, kernel
  6.1.112, ISO 2,344,222,720 bytes, remastered with a patched
  `1-install` shell installer and GRUB/isolinux menus.
- Alpha 1 verification: A/B/C passed (local and CI), D partial (QEMU TCG
  reached only the initrd console), E not tested.
- Existing components that keep working: the Alpha 1 scripts, workflow,
  installer patches, docs and branch history. None are deleted.

## Decision

Migrate the primary base to **LineageOS 24.0 for x86_64 PCs**
(device tree `device/pc/pc_x86_64`, project "CapivaOS" by Mateus Seiboth),
which is **Android 17 (API 37)**, Linux 7.2, Mesa 26 (iris, radeon/radv,
anv), minigbm + drm_hwcomposer, UEFI + BIOS + Secure Boot (shim + MOK),
with an in-system installer (`PcInstaller` + `pc-installd`).

Reasons:

1. It is the only public, active, installable **Android 17 x86_64** build
   found in December 2026. Bliss OS public ISOs are paused; Android-x86
   stopped at Android 9; Bliss OS 20 "DesktopAlpha" is not Android 17 and
   has no current public ISO.
2. A device that matches the target CPU/GPU family is reported working:
   Dell Latitude 7490 (i7-8650U, **Intel UHD 620**) boots, displays and
   has sound; Lenovo IdeaPad (Ryzen) boots and displays.
3. Its installer already meets most ZineROM safety rules: it never
   repartitions a disk that has data, refuses BitLocker/LUKS/LVM/RAID/
   swap/ISO partitions and the live stick, keeps the ESP, keeps Windows
   boot entries, and asks for confirmation before it creates a partition.
4. Its sources are public (Apache-2.0 device tree, LineageOS 24.0) and the
   ISO is not modified internally: ZineROM only replaces the GRUB menu,
   notes and readme. Signatures and build key stay upstream.

## What ZineROM changes in the Android 17 ISO

- `/boot/grub/grub.cfg` and `/boot/grub/loopback.cfg`: ZineROM menu
  (Live, Installer hint, persistent live, safe graphics, diagnostics,
  Windows chainload, Secure Boot help). Kernel lines are unchanged
  upstream command lines.
- `/lineage/SECURE_BOOT.txt`, `/SECURE_BOOT.txt`, `/ZINEROM_README.TXT`.
- Nothing else. `kernel`, `initrd.img`, `system.img`, `shimx64.efi`,
  `grubx64.efi`, `efi.img` and boot records stay byte-identical.

## What is honestly not achieved

- **Original ZineROM Home interface** is not built for Android 17 yet. The
  system runs the LineageOS desktop UI.
- **Physical laptop test (level E)** is not possible in the build sandbox.
- **Full QEMU boot** depends on KVM; the sandbox has no `/dev/kvm` and the
  upstream project documents that TCG or a CPU without SSE4.2 panics at
  the start of Android. QEMU results are reported separately in
  `docs/TESTING.md`.
- **Secure Boot key**: the signed kernel/GRUB are signed with the upstream
  builder key. Enrolling it is required (or turn Secure Boot off).

## Next steps (priority order)

1. Boot the Alpha 2 ISO on the Lenovo IdeaPad 330-15IKB (UEFI, Secure
   Boot off first). Record display, keyboard, touchpad, Wi-Fi, sound.
2. Install to a dedicated 80-90 GB ext4 partition with the Installer app.
3. Build an original ZineROM Home launcher APK (plain Java, no Gradle)
   against Android 17 `android.jar`, add it to the system image with a
   `WITH_UI=1` remaster step, and label it clearly as the ZineROM
   interface.
4. Add a CI build of the kernel / system from the upstream device tree
   when a runner with enough disk and time is available.
