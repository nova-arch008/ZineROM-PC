# ZineROM PC

ZineROM PC is a bare-metal x86_64 Android PC operating system for the
**Lenovo IdeaPad 330-15IKB (Machine Type 81DE)**. It is not an emulator and it
is not a Windows application.

> Status: **Alpha 2, Android 17 x86_64, in development**. The Alpha 2 ISO is
> built and structurally validated (43/43); QEMU boot is partial; physical
> laptop boot is NOT tested yet. Alpha 1 (Android 13) is archived. Read
> [BUILD_STATUS.md](BUILD_STATUS.md) first.

## Repository

- GitHub: <https://github.com/nova-arch008/ZineROM-PC> (public)
- Development branch: `development/alpha-1` (stable seed on `main`)
- CI: GitHub Actions workflow `Build ZineROM PC Alpha 1 ISO`
  (build, installer tests, ISO validation, QEMU test, ISO artifact, release on
  `v*` tags).

Note: the GitHub app is connected as `nova-arch008`, so the repository lives
under that account, not under `ZineFather`. See `BUILD_STATUS.md`.

## Honest position on Samsung One UI (7, 8 and 9)

ZineROM PC is **not** a Samsung One UI port. Genuine Samsung One UI 7, 8 or 9
cannot be built as a native x86_64 system for this laptop with public firmware
and tools. All three are ARM64-only and depend on closed Samsung framework
code, Samsung HALs, Samsung kernel/TrustZone features and Samsung signing.
Samsung firmware is proprietary and cannot be redistributed. See
[docs/ONEUI9_PORT_FEASIBILITY.md](docs/ONEUI9_PORT_FEASIBILITY.md).

One UI 8 (Android 16) is the most viable of the three for a hypothetical future
port, because it has the most documented non-Samsung port tooling. It is still
blocked on x86_64. No emulator is a final solution.

The current native Alpha 2 baseline is Android 17 x86_64 with ZineROM boot
menus, branding and a hardened installer. It is not genuine One UI and must
not be called One UI. The earlier "original interface inspired by One UI" idea
is not built and is not a substitute for the owner's genuine One UI objective.

## Base system

- Current base (Alpha 2): LineageOS 24.0 for x86_64 PCs (CapivaOS), Android
  17, API 37, kernel 7.2.15-lineage-pc. Pinned in `config/base-a17.env`.
- Archived base (Alpha 1): Bliss OS 16.9.7 FOSS Generic (x86_64, Android 13,
  kernel 6.1.112-gloria-xanmod1).
- Decision records: [docs/ANDROID_17_BASE_RESEARCH.md](docs/ANDROID_17_BASE_RESEARCH.md),
  [docs/BASE_SELECTION.md](docs/BASE_SELECTION.md).

## What the ZineROM build changes

- Boot menus (GRUB2 UEFI and isolinux BIOS): Live, Live PC Mode, Live No
  Setup Wizard, Installer, Diagnostics and troubleshooting, existing
  Windows/UEFI chainload. No Auto Install or Auto Update entries.
- Installer safety guard: installs only to a dedicated ext4/ext3/ext2/empty
  Linux partition of at least 32 GB (80-90 GB recommended). Refuses
  NTFS/FAT/exFAT/BitLocker/LUKS/LVM/swap and EFI System Partitions, never
  formats the ESP, refuses `AUTO_INSTALL`, and requires typing `INSTALL`.
- Branding: ZineROM PC title, UEFI boot entry `ZineROM-PC`, install folder
  `android-alpha1`.

## Repository layout

```
config/base.env          Upstream base URL, checksum and installer limits
docs/                    Research, installation, testing and compatibility notes
scripts/build-iso.sh     Verified download, overlay, repack, hybrid ISO, SHA-256
scripts/validate-iso.sh  39 structural and content checks (level C)
scripts/test-installer.sh Installer safety tests (fixtures + patched tree)
scripts/test-qemu.sh     QEMU UEFI boot test with OVMF (level D evidence)
scripts/patch-installer.py Patches the upstream text installer
overlay/efi/boot/android.cfg   ZineROM GRUB2 menu
overlay/isolinux/isolinux.cfg  ZineROM isolinux menu
overlay/installer/zinerom-lib.sh  Target safety rules
.github/workflows/build-iso.yml   CI: build, test, validate, artifact, release
```

## Main documents

- [BUILD_STATUS.md](BUILD_STATUS.md) - current state, blockers, next steps
- [CHANGELOG.md](CHANGELOG.md) - project history by stage
- [HARDWARE_COMPATIBILITY.md](HARDWARE_COMPATIBILITY.md) - target laptop hardware matrix
- [KNOWN_ISSUES.md](KNOWN_ISSUES.md) - blockers and limits
- [docs/TESTING.md](docs/TESTING.md) - test report (levels A-E)
- [docs/BASE_SELECTION.md](docs/BASE_SELECTION.md) - why Bliss OS 16.9.7
- [docs/ONEUI9_PORT_FEASIBILITY.md](docs/ONEUI9_PORT_FEASIBILITY.md) - One UI 7/8/9 native port feasibility and blockers
- [docs/ONE_UI_9_ANALYSIS.md](docs/ONE_UI_9_ANALYSIS.md) - Samsung component analysis
- [docs/INSTALLATION.md](docs/INSTALLATION.md) - installation flow and safety rules

## License and legal notes

ZineROM PC original code and patches are provided under GPL-2.0-only unless a
file says otherwise. Upstream Bliss OS and Android-x86 components keep their
own licenses (GPL, Apache-2.0 and others). The ISO is assembled at build time
from an unmodified, checksum-verified upstream ISO. No proprietary firmware or
vendor binaries are stored in this repository.
