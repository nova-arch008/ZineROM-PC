# ZineROM PC

ZineROM PC is a bare-metal x86_64 Android PC operating system for the
**Lenovo IdeaPad 330-15IKB (Machine Type 81DE)**. It is not an emulator and it
is not a Windows application.

> Status: **Alpha 2, Android 17 migration**. The Android 17 (LineageOS 24.0
> for PCs / CapivaOS) ISO is remastered with the ZineROM boot menu, built and
> structurally validated (43/43). QEMU test is partial; physical laptop boot
> is NOT tested yet. Read [BUILD_STATUS.md](BUILD_STATUS.md) first.

## Repository

- GitHub: <https://github.com/nova-arch008/ZineROM-PC> (public)
- Development branch: `development/alpha-1` (stable seed on `main`)
- CI: `Alpha 2 - Android 17 ISO` (download + verify base, remaster, validate,
  advisory QEMU test, ISO artifact) and `Build ZineROM PC Alpha 1 ISO`.

Note: the GitHub app is connected as `nova-arch008`, so the repository lives
under that account, not under `ZineFather`. See `BUILD_STATUS.md`.

## Honest position on Samsung One UI 9

ZineROM PC is **not** a Samsung One UI 9 port. Genuine Samsung One UI 9
components (Samsung SystemUI, One UI Home, Samsung Settings, Samsung framework
services, Knox, DeX) cannot run on a generic x86_64 Android build for
technical and legal reasons, even on Android 17. See
[docs/ONE_UI_9_ANALYSIS.md](docs/ONE_UI_9_ANALYSIS.md) (Android 13 analysis)
and [docs/ONE_UI_9_A17_COMPATIBILITY.md](docs/ONE_UI_9_A17_COMPATIBILITY.md)
(Android 17 analysis; donor device in [docs/SAMSUNG_DONOR_RESEARCH.md](docs/SAMSUNG_DONOR_RESEARCH.md)).

The **original ZineROM Home interface** (inspired by One UI 9) is not built
yet; the Alpha 2 ISO runs the LineageOS PC desktop.

## Base system

- Alpha 2 (primary): **LineageOS 24.0 for x86_64 PCs** (project "CapivaOS",
  device tree `device/pc/pc_x86_64`, Apache-2.0 device tree). Android 17
  (API 37), Linux 7.2 (`7.2.15-lineage-pc`), Mesa 26 (iris, radeon, radv,
  anv), minigbm, drm_hwcomposer, UEFI + BIOS + Secure Boot (shim + MOK).
  Pinned in `config/base-a17.env`. See
  [docs/ANDROID_17_BASE_RESEARCH.md](docs/ANDROID_17_BASE_RESEARCH.md).
- Alpha 1 (archived): Bliss OS 16.9.7 FOSS Generic (Android 13, kernel
  6.1.112). Files stay in the repo: [docs/BASE_SELECTION.md](docs/BASE_SELECTION.md).

## What the ZineROM Alpha 2 build changes

- ZineROM PC GRUB menu (UEFI and BIOS): Live, Installer hint, persistent
  live, safe graphics, Diagnostics submenu (serial debug, ADB over network,
  no KernelSU, Intel GPU with NVIDIA off, UEFI firmware settings, reboot,
  power off), Windows Boot Manager chainload, Secure Boot help.
- ZineROM Secure Boot note and readme inside the image.
- Nothing else: kernel, initrd, `system.img`, shim, GRUB and boot records
  stay byte-identical to the verified upstream ISO.
- Installer: upstream `PcInstaller` app in the live desktop. It installs
  into a folder on a dedicated ext4 partition (80-90 GB recommended, 32 GB
  minimum), keeps Windows partitions and the ESP, refuses BitLocker/LUKS/
  LVM/RAID/swap/ISO targets, and asks before it creates a partition.

## Repository layout

```
config/base.env              Alpha 1 base (Bliss OS 16.9.7, archived)
config/base-a17.env          Alpha 2 base (Android 17 x86_64, pinned SHA-256)
overlay/a17/                 Alpha 2 GRUB menu, Secure Boot note, readme
scripts/build-iso-a17.sh     Verify base, remaster with xorriso, SHA-256
scripts/validate-iso-a17.sh  43 checks (level C)
scripts/test-qemu-a17.sh     QEMU UEFI / direct-kernel test and frame analysis
scripts/build-iso.sh         Alpha 1 build (archived)
scripts/validate-iso.sh      Alpha 1 validation (archived)
scripts/test-installer.sh    Alpha 1 installer safety tests (archived)
scripts/test-qemu.sh         Alpha 1 QEMU test (archived)
scripts/patch-installer.py   Alpha 1 installer patcher (archived)
overlay/                     Alpha 1 boot menus and installer guard (archived)
.github/workflows/alpha2-a17-iso.yml   Alpha 2 CI
.github/workflows/build-iso.yml        Alpha 1 CI (archived)
docs/                        Research, migration plan, testing, installation
```

## Main documents

- [BUILD_STATUS.md](BUILD_STATUS.md) - current state, blockers, next steps
- [CHANGELOG.md](CHANGELOG.md) - project history
- [docs/ALPHA2_MIGRATION_PLAN.md](docs/ALPHA2_MIGRATION_PLAN.md) - audit and migration strategy
- [docs/ANDROID_17_BASE_RESEARCH.md](docs/ANDROID_17_BASE_RESEARCH.md) - base selection
- [docs/SAMSUNG_DONOR_RESEARCH.md](docs/SAMSUNG_DONOR_RESEARCH.md) - One UI 9 donor device
- [docs/ONE_UI_9_A17_COMPATIBILITY.md](docs/ONE_UI_9_A17_COMPATIBILITY.md) - Samsung components on Android 17 x86_64
- [HARDWARE_COMPATIBILITY.md](HARDWARE_COMPATIBILITY.md) - target laptop matrix
- [KNOWN_ISSUES.md](KNOWN_ISSUES.md) - blockers and limits
- [docs/TESTING.md](docs/TESTING.md) - test report (levels A-H)
- [docs/INSTALLATION.md](docs/INSTALLATION.md) - installation guide

## License and legal notes

ZineROM PC original code and patches are provided under GPL-2.0-only unless a
file says otherwise. Upstream components keep their own licenses (LineageOS
and Android: Apache-2.0 and others; CapivaOS device tree: Apache-2.0; Bliss OS
and Android-x86: GPL, Apache-2.0 and others). ISOs are assembled at build time
from checksum-verified upstream ISOs. No proprietary firmware, Samsung files
or vendor binaries are stored in this repository.
