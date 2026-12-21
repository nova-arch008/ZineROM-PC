# Base System Selection

Date: 2026-12-21
Decision: **Bliss OS 16.9.7 FOSS Generic (x86_64, Android 13, kernel
6.1.112-gloria-xanmod1)**

## Candidates evaluated

| Project | Latest state found | Android / kernel | Assessment |
|---|---|---|---|
| **Bliss OS** | Public images paused since August 2026. Last public stable generic ISOs: 14.10.3 (Android 11), 15.9.2 (Android 12L), 16.9.7 (Android 13), all October 2024. Bliss OS 20.2 DesktopAlpha appeared December 2026. | 16.9.7: Android 13, kernel 6.1.112 | Best fit: kernel 6.1, UEFI + BIOS boot, installer, EROFS system image. |
| **Android-x86** | 9.0-r2, released 2020-03-25. No newer release found. | Android 9, kernel 4.19 | Too old for UHD 620 / Radeon 530 era laptops. |
| **AOSP x86_64 ports** | No maintained general-purpose PC port with installer found. | Varies | Not a maintained platform. |
| **Bliss OS 20.2 DesktopAlpha** | Published on SourceForge in December 2026. | alpha | Alpha quality, tablet focus, same platform family. |

Sources:

- Bliss OS downloads: <https://blissos.org/download>
- SourceForge Bliss OS files: <https://sourceforge.net/projects/blissos-x86/files/Official/>
- Android-x86 9.0-r2 note: <https://www.android-x86.org/releases/releasenote-9-0-r2.html>
- Bliss OS documentation: <https://blissos.github.io/Documentation/>

## Why Bliss OS 16.9.7 FOSS Generic

1. Kernel 6.1 fits the target: `i915` (UHD 620), `amdgpu` (Radeon 530), `iwlwifi`, `ath10k`, `rtw88`, `r8169`, `snd_hda_intel`, `elan_i2c`/`psmouse`.
2. The ISO boots on x86_64 UEFI (GRUB2 `BOOTx64.EFI`, El Torito UEFI) and legacy BIOS (isolinux), and has a text installer that writes a persistent install to a dedicated partition and adds a UEFI entry with `efibootmgr`.
3. FOSS variant: no Google apps.
4. Verifiable download: SHA-256 `735cb962ec6bd92b62eb82a812831a38d79a0dfdf12b7973d2d0f7ab001ba68e` (2,342,518,784 bytes) matched.
5. Open, patchable structure: separate kernel, gzip initrd, gzip `install.img` (shell installer) and EROFS `system.efs` holding ext4 `system.img`.

## Risks and mitigations

| Risk | Mitigation |
|---|---|
| Bliss OS public images paused | Pin the exact ISO and SHA-256; document the snapshot status. |
| No newer security patches | Document clearly. |
| Secure Boot unsupported | Document: Secure Boot must be disabled. |
| `AUTO_INSTALL` can wipe a disk | Remove Auto Install entries and refuse `AUTO_INSTALL` in the installer. |
| Installer allows NTFS targets | Add partition safety guard and typed `INSTALL` confirmation. |
| Not Samsung One UI 9 | Use an original ZineROM interface; see `ONE_UI_9_ANALYSIS.md`. |

## Build resource decision

A full AOSP build needs far more than the target laptop (8 GB RAM, HDD) or this sandbox. ZineROM PC remasters the checksum-verified upstream ISO. CI builds run on GitHub Actions.
