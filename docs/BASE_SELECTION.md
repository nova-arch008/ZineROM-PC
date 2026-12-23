# Base System Selection

Last updated: 2026-12-23 (Experimental Android 17 branch)

Decision: **LineageOS 24.0 for x86_64 PCs (CapivaOS, device `pc_x86_64`)**,
Android 17 (API 37), Linux 7.2, Mesa 26. This base is selected for the
Lenovo IdeaPad 330-15IKB (81DE).

## Candidates compared (December 2026)

| Candidate | Android / kernel | State | Fit for the IdeaPad |
|---|---|---|---|
| **CapivaOS / LineageOS 24 PC** | Android 17 / Linux 7.2 | Active; public ISO snapshots 2026-12-21 and 2026-12-22 | **Selected.** Native x86_64 PC port, UEFI + BIOS + shim/MOK, Mesa iris/radeon/radv, minigbm, drm_hwcomposer, PC audio/Wi-Fi/Bluetooth/power HALs, installer with partition safety and Windows chainload. |
| AOSP x86_64 Android 16 | Android 16 / Linux 6.x | Source build possible; no maintained public PC port with installer and full laptop driver stack | Not selected now. A full build needs a large builder and months of driver/installer work. Revisit only if CapivaOS stops. |
| Bliss OS 16.9.7 | Android 13 / Linux 6.1 | Public images paused since Aug 2026; last generic ISO Oct 2024 | Archived as Alpha 1. Too old for the current target. |
| Bliss OS 20 "DesktopAlpha" | not Android 17 | Alpha source; no current official generic ISO found | Not selected. Alpha quality, no installer path. |
| Android-x86 | Android 9 / Linux 4.19 | Dormant since 2021 | Too old for UHD 620 / Radeon 530 era laptops. |
| WayDroid (LineageOS 24 container) | Android 17 | Runs in a Linux container | Rejected: not bare-metal; needs a Linux host. |

Sources: `docs/ANDROID_17_BASE_RESEARCH.md`, upstream links there, and direct
inspection of the pinned ISO on 2026-12-23.

## Why CapivaOS / LineageOS 24 PC

1. **Hardware fit:** Linux 7.2 with `i915` (UHD 620), `amdgpu`/`radeon`
   (Radeon 530), `snd-hda-intel`, `iwlwifi`, `ath10k_pci`, `rtw88_8821ce`,
   `r8169`, `elan_i2c`, `i2c-hid-acpi`, `btusb`; Mesa 26 iris/radeonsi;
   minigbm + drm_hwcomposer. Upstream testers report UHD 620 laptops
   booting, displaying and playing sound.
2. **Native UEFI boot:** shim -> GRUB -> signed kernel; BIOS El Torito also
   present; hybrid MBR/GPT ISO.
3. **Storage and installer:** `PcInstaller` + root `pc-installd`; installs
   into `<partition>/lineage/`, refuses BitLocker/LUKS/LVM/RAID/encrypted/
   live-USB targets, asks before writing, keeps other partitions and the
   ESP, adds `EFI/LineageOS` boot files and a Windows chainload entry.
4. **Modern framework:** Android 17 (API 37), matching the newest One UI
   generation for comparison research.
5. **Maintainability:** ZineROM does not fork the OS. It pins the ISO by
   size and SHA-256 and remasters only the boot menu and notes. The upstream
   device tree is public (Apache-2.0).

## Risks and limits

| Risk | Handling |
|---|---|
| Upstream URL `lineageos-pc-latest.iso` moves | Pin size + SHA-256 in `config/base-experimental.env`; archive the exact ISO. Alpha 2 pin is separate. |
| Upstream key signs kernel/GRUB | Enroll upstream key in MokManager or turn Secure Boot off. |
| Upstream installer accepts partitions smaller than 80-90 GB | Document the dedicated 80-90 GB preparation rule; add a guard later only if needed. |
| Installed menu says LineageOS | Upstream `pc-installd` writes the title; documented. Rebranding needs a rebuilt system image. |
| No IdeaPad 330-15IKB test report | Physical test required; all hardware claims stay "to verify". |
| Full AOSP build unavailable in this sandbox | Remaster model is reproducible; large source builds are future work. |

## Build resource decision

Full Android 17 source builds need far more RAM/disk than the target laptop
or this sandbox. ZineROM remasters the verified upstream ISO. CI runs on
GitHub Actions. A future source-build workflow can be added when a runner
with enough disk/time is available.
