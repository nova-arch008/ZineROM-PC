# ZineROM PC

ZineROM PC is a bare-metal x86_64 Android PC operating system for the
**Lenovo IdeaPad 330-15IKB (Machine Type 81DE)**. It is not an emulator and it
is not a Windows application.

> Status: **Alpha 1, in development**. No public ISO exists yet.
> Read [BUILD_STATUS.md](BUILD_STATUS.md) first.

## Honest position on Samsung One UI 9

ZineROM PC is **not** a Samsung One UI 9 port. Genuine Samsung One UI 9
components (Samsung SystemUI, One UI Home, Samsung Settings, Samsung framework
services, Knox, DeX) cannot be copied onto a generic x86_64 Android build for
technical and legal reasons. See
[docs/ONE_UI_9_ANALYSIS.md](docs/ONE_UI_9_ANALYSIS.md).

ZineROM PC uses an upstream Android PC base and an **original ZineROM PC
interface** that draws visual and interaction inspiration from One UI 9.
Nothing in this project contains Samsung firmware, Samsung APKs, or Samsung
proprietary binaries.

## Base system

- Base: Bliss OS 16.9.7 FOSS Generic (x86_64, Android 13, kernel
  6.1.112-gloria-xanmod1).
- Upstream ISO SHA-256 was verified locally on 2026-12-21.
- Decision record: [docs/BASE_SELECTION.md](docs/BASE_SELECTION.md).

## Repository layout

```
config/base.env          Upstream base URL, checksum and installer limits
docs/                    Research, installation, testing and compatibility notes
scripts/                 ISO build, validation, QEMU test and installer tests
overlay/                 ZineROM boot menus, installer patches and UI sources
.github/workflows/       Automated ISO build and release workflow
```

## Main documents

- [BUILD_STATUS.md](BUILD_STATUS.md) - current state, blockers, next steps
- [CHANGELOG.md](CHANGELOG.md) - project history by stage
- [HARDWARE_COMPATIBILITY.md](HARDWARE_COMPATIBILITY.md) - target laptop hardware matrix
- [KNOWN_ISSUES.md](KNOWN_ISSUES.md) - blockers and limits
- [docs/BASE_SELECTION.md](docs/BASE_SELECTION.md) - why Bliss OS 16.9.7
- [docs/ONE_UI_9_ANALYSIS.md](docs/ONE_UI_9_ANALYSIS.md) - Samsung component analysis
- [docs/INSTALLATION.md](docs/INSTALLATION.md) - planned installation flow

## License and legal notes

ZineROM PC original code and patches are provided under GPL-2.0-only unless a
file says otherwise. Upstream Bliss OS and Android-x86 components keep their
own licenses (GPL, Apache-2.0 and others). The ISO is assembled at build time
from an unmodified, checksum-verified upstream ISO. No proprietary firmware or
vendor binaries are stored in this repository.
