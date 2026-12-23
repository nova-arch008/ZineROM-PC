# Ultra Stable Edition — Android Version and Base Selection

Date: 2026-12-23  
Target: Lenovo IdeaPad 330-15IKB (81DE), i5-8250U, Intel UHD 620 +
AMD Radeon 530, 8 GB RAM, HDD, UEFI

## Decision

**Selected base: CapivaOS / LineageOS 24.0 for x86_64 PCs (Android 17),
upstream build `lineage-pc-combined-20261223-0927.iso` (2026-12-23).**

Android 16 was the preferred version if a stable, maintained, installable PC
image existed. The investigation found **no ready maintained Android 16
x86_64 PC image** with the required GPU, audio, Wi-Fi, installer and UEFI
stack. Android 17 was selected on technical evidence, not because the version
number is higher.

## Android 16 vs Android 17 evidence

| Candidate | Android | Maintained? | Kernel / graphics | Installer / UEFI | Stability evidence | Verdict |
|---|---|---|---|---|---|---|
| **CapivaOS / LineageOS 24 PC** | 17 | Yes, active builds in Dec 2026 | Linux 7.2.15, Mesa 26 (`iris`, `radeon`, `radeonsi`, `radv`), minigbm, drm_hwcomposer | UEFI + BIOS + shim/MOK; `PcInstaller` folder install with partition safety and Windows chainload | Upstream changelog shows frequent fixes; 2026-12-23 build fixes startup loop (HWP off), internal storage speed, Bluetooth reconnect, Intel HDA speakers. Upstream testers report UHD 620 laptop display/video/sound. No IdeaPad 330-15IKB report. | **Selected** |
| **CapivaOS / LineageOS 23 PC** | 16 | No published Android 16 ISO found | LineageOS 23.2 `pc_basic_x86_64` is a minimal device tree for manual builds | Manual partition/GRUB steps; no ready installer | No public PC release or hardware test record found | Not available |
| **CathodeOS (AOSP 16 bring-up)** | 16 | Bring-up project | AOSP 16 Release 4; graphics, audio, Wi-Fi, suspend tuning incomplete | No reproducible release artifacts | Incomplete bring-up | Not usable |
| **Bliss OS 20 "DesktopAlpha"** | not a stable release | New tree images paused; SourceForge has an alpha artifact | Not verified | Not a supported installer flow | Alpha; archived images get no updates | Not selected |
| **Bliss OS 16.9.7** | 13 | Archived, no updates | Linux 6.1-era | Old installer | Old base, two generations behind | Preserved as Alpha 1 |
| **Android-x86 9.0** | 9 | Dormant since 2021 | Linux 4.19 | Old installer | Too old for UHD 620 / Radeon 530 era | Rejected |
| **PrimeOS** | older | Discontinued for general PCs | Proprietary | Proprietary | No updates | Rejected |

Sources:

- CapivaOS device tree:
  <https://github.com/mateusseiboth/android_device_pc_x86_64>
- CapivaOS downloads: <https://sourceforge.net/projects/capivaos/files/>
  (only `android-17`, `OTA`, `addon`, `a11y`, `patches`, `tmp` folders)
- CapivaOS changelog: <https://github.com/mateusseiboth/lineage-pc-updates>
- LineageOS 23.2 basic PC tree:
  <https://github.com/LineageOS/android_device_pc_basic_x86_64_pc>
- CathodeOS: <https://github.com/Jackson4Rocks/CathodeROM>
- Bliss OS status/download: <https://blissos.org/status.html>,
  <https://blissos.org/download.html>
- Android-x86 releases: <https://www.android-x86.org/releases.html>
- Lenovo PSREF IdeaPad 330-15IKB:
  <https://psref.lenovo.com/Detail/IdeaPad/ideapad_33015IKB?M=81DE0088IN>

## Why this base fits the IdeaPad

- **GPU:** `i915` + Kaby Lake firmware + Mesa `iris` for UHD 620;
  `amdgpu`/`radeon` + Polaris 12 firmware + Mesa `radeonsi` for Radeon 530.
- **Hybrid graphics:** upstream selects the GPU that drives the screen and
  lets idle AMD discrete GPUs sleep. No forced dual-GPU setup. ZineROM adds only
  an optional Intel-only fallback boot entry (`amdgpu.modeset=0`).
- **Native UEFI:** shim -> GRUB -> signed kernel; BIOS El Torito present.
- **Storage / HDD:** BFQ scheduler on rotational disks; upstream 2026-12-23
  storage access fix. Installer supports ext4, F2FS, Btrfs.
- **Memory on 8 GB RAM:** upstream zram auto = half of RAM, zstd compression;
  no swap read-ahead; upstream LMKD and memory tuning kept.
- **CPU / thermal:** upstream power and thermal handling unchanged. No
  overclocking, undervolting or aggressive patches.
- **Installer safety:** refuses BitLocker, LUKS/encrypted, LVM, RAID and
  live-USB targets; confirmation before writing; keeps other partitions and
  the ESP; writes `EFI/LineageOS`; adds Windows chainload.
- **Security updates:** Android security patch 2026-12-01 in the pinned build.
- **Maintainability:** active public upstream builds; ZineROM pins one build
  by size and SHA-256 and changes only the boot menu and notes.

## Selected snapshot

- Upstream file: `lineage-pc-combined-20261223-0927.iso`
- Size: 2,872,739,840 bytes
- SHA-256:
  `d71adf7cd67b90939984bf305477c568cea490c138b4c493253e4c611f3df9fd`
- `ro.build.fingerprint`:
  `LineageOS/lineage_pc_x86_64/pc_x86_64:17/CP2A.260605.016/202612230927:userdebug/test-keys`
- Android 17 (API 37), security patch 2026-12-01
- Kernel `7.2.15-lineage-pc`; initrd 21,544,460 bytes; `system.img`
  2,810,761,216 bytes (EROFS); 4,808 modules; 4,178 firmware files.
- Pinned in `config/base-stable.env`.

## Risks

| Risk | Handling |
|---|---|
| URL `lineageos-pc-latest.iso` moves | Pin size + SHA-256; archive the exact ISO. Current pin is 2026-12-23 09:27. |
| No IdeaPad 330-15IKB test report | Physical laptop test required before hardware claims. |
| Radeon 530 variant (Polaris 12 vs GCN 3.0) | Confirm on unit; both driver paths present; Intel-only fallback entry. |
| Upstream key signs kernel/GRUB | Enroll upstream key in MokManager or turn Secure Boot off. |
| Upstream installer accepts partitions smaller than 90 GB | Document and require user-prepared 90 GB partition; guard is future work. |
| Installed menu says `LineageOS` | Documented; rebranding needs rebuilt system image. |
| No Android 16 base | Re-evaluate only if a maintained Android 16 PC image is published. |

## What changed on 2026-12-23

The upstream URL changed from the 2026-12-22 Experimental snapshot to build
`20261223-0927`. The new upstream changelog lists:

- Install ISO `lineage-pc-combined-20261223-0927.iso`
- Startup fix for PCs without Intel hardware frequency control (HWP off)
- Faster internal storage file access
- Google apps add-on removal fix

The Ultra Stable Edition pins this newer snapshot because the fixes are
directly relevant to reliability on a laptop. The pinned file was verified
byte-for-byte by SHA-256 before use.
