# Android 17 x86_64 Base Research

Date: 2026-12-22

## Candidates evaluated

| Candidate | Android | State (Dec 2026) | Usable as ZineROM base? |
|---|---|---|---|
| Bliss OS 16.9.7 (current project base) | 13 | Old, active archive | No: two generations behind |
| Bliss OS 20 "DesktopAlpha" | not 17 (Bliss 20.x line) | SourceForge folder updated 2026-12-03; blissos.org says no current official ISO for the new tree | No |
| Bliss OS 17 folder | - | Empty/old listing (2024) | No |
| Android-x86 | 9 (last 2021) | Dormant | No |
| WayDroid (LineageOS 24, Android 17) | 17 | Container image, needs Linux host | No: not bare metal |
| **LineageOS 24.0 for x86_64 PCs (CapivaOS)** | **17 (API 37)** | Active, public ISO 2026-12-21 | **Yes** |

Sources:
- Bliss OS downloads: <https://blissos.org/download.html>
- Bliss OS SourceForge listing: <https://sourceforge.net/projects/blissos-x86/files/Official>
- LineageOS 24 for PCs (device tree):
  <https://github.com/mateusseiboth/android_device_pc_x86_64>
- ISOs: <https://sourceforge.net/projects/capivaos/files/android-17/> and
  <https://download.capivapp.com.br/ISO/lineageos-pc-latest.iso>
- Update changelog: <https://github.com/mateusseiboth/lineageos-pc-updates>
- Coverage: heise <https://www.heise.de/en/news/CapivaOS-LineageOS-24-as-an-experimental-desktop-OS-for-x86-PCs-11542413.html>,
  androidlab <https://androidlab.it/en/lineageos-24-pc-port-android-17-x86-laptops>

## Snapshot change on 2026-12-23 (Experimental)

The upstream `lineageos-pc-latest.iso` URL moved again on 2026-12-23. The
current Experimental base snapshot is the 2026-12-22 image:

- Size 2,872,686,592 bytes; SHA-256
  `cf382f1663ecb2fb4ab7200537f5b6672917cdf3b2b7689b0f601f4533598d4c`.
- `lineage/system.img` EROFS 2,810,707,968 bytes; kernel 20,170,320 bytes;
  initrd 21,544,458 bytes.
- build.prop: Android 17, SDK 37, security patch 2026-12-01, fingerprint
  `LineageOS/lineage_pc_x86_64/pc_x86_64:17/CP2A.260605.016/202612221705:userdebug/test-keys`.
- Pinned in `config/base-experimental.env`; Alpha 2 keeps the old pin in
  `config/base-a17.env`.

## Alpha 2 selected base and verified facts (archived)

- Upstream ISO: `lineage-pc-combined-20261221-1630.iso` (single ISO, microG
  build; Google apps optional add-on), 2,871,074,816 bytes, SHA-256
  `2209ed2820ae0262796259a2e3fcce809b87f3b7c34e57f11a9d7237251992c7`,
  volume id `LINEAGE_PC`, modification time 2026-12-21 22:07:03 UTC.
- Verified from `lineage/system.img` (EROFS, 2,809,098,240 bytes) build.prop:
  - `ro.build.version.release=17`
  - `ro.build.version.sdk=37`
  - `ro.build.version.security_patch=2026-12-01`
  - `ro.build.fingerprint=LineageOS/lineage_pc_x86_64/pc_x86_64:17/CP2A.260605.016/202612211630:userdebug/test-keys`
  - `ro.product.cpu.abilist=x86_64,x86,arm64-v8a,armeabi-v7a,armeabi`
    (ARM translation libraries are present in this build; they are
    proprietary Google code and are not added by ZineROM).
- Kernel: upstream Linux 7.2 (`7.2.15-lineage-pc`), Fedora base config +
  Android requirements; bzImage 20,170,320 bytes; signed by the upstream
  builder key.
- initrd: 21,541,433 bytes, early CPU microcode cpio + gzip cpio with
  `pc-init` and `/init`.
- Graphics: Mesa 26 (iris / radeon / radv / anv / crocus / r600 / nouveau /
  virgl / swrast), minigbm, drm_hwcomposer.
- Boot: shim (Microsoft-signed) -> GRUB (builder key) -> kernel (builder
  key); BIOS El Torito + hybrid MBR; UEFI ESP image `efi.img`.
- Installer: `PcInstaller` app + root service `pc-installd` (C). Installs
  to `<partition>/lineage/` (folder), writes shim/GRUB to the ESP in
  `EFI/LineageOS`, adds a UEFI entry "LineageOS", writes BIOS GRUB too.
  Refuses BitLocker/LUKS/LVM/RAID/swap/ISO and live-stick partitions.
  Supports ext4, F2FS, Btrfs (system.img + data.img on NTFS/exFAT/FAT).
  Creates a partition from free space only after a confirmation prompt.
- Desktop: `vendor/pc/ui` + `pc` branches of frameworks/base and Launcher3
  (taskbar, free windows, desktop UI). Not Samsung software.

## Hardware fit for the IdeaPad 330-15IKB (81DE)

| Item | Upstream mechanism | Evidence |
|---|---|---|
| CPU i5-8250U (Kaby Lake R, SSE4.2) | x86_64 Android 17 needs SSE4.1/SSE4.2/POPCNT | Supported (README "Processor") |
| Intel UHD 620 | `i915` + Mesa `iris` + ANV | Dell Latitude 7490 (UHD 620): boot, display, video, sound confirmed by upstream testers |
| AMD Radeon 530 | `amdgpu` (GCN) + Mesa `radeon`/`radv` | Upstream says AMD GCN (HD 7000+) is recommended; internal display stays on Intel iGPU |
| 8 GB RAM | needs >= 4 GB, 8 GB comfortable | Upstream |
| HDD, UEFI | shim/GRUB UEFI; BIOS also supported | Upstream |
| Intel HD Audio | AIDL audio over ALSA | Upstream reports sound working on many laptops |

No Lenovo IdeaPad 330-15IKB report exists upstream. All hardware claims
for this laptop remain "to verify" until a physical test.

## Maintainability

ZineROM does not fork LineageOS here. It pins one verified upstream ISO,
verifies its SHA-256, and applies a small, reviewable remaster (menu, notes).
A full Android 17 source build (repo sync + Soong + kernel) needs a large
builder (the upstream project advises 32 GB RAM and substantial disk) and is
out of scope for the 8 GB target laptop; GitHub Actions can host it later
with a dedicated workflow and cache.
