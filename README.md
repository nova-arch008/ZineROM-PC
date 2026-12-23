# ZineROM PC

ZineROM PC is a native, bare-metal x86_64 Android PC operating system for the
**Lenovo IdeaPad 330-15IKB (Machine Type 81DE)**. It is not an emulator and it
is not a Windows application.

> Status: **Experimental, Android 17 x86_64**. The Experimental ISO is built
> locally (55/55 structure checks) and in CI (run `51342185211`, success).
> CI QEMU UEFI reached Android init and zygote preload (no desktop under TCG).
> Physical laptop boot, installation and hardware driver tests are NOT done
> yet. Read [BUILD_STATUS.md](BUILD_STATUS.md) and [NEXT_TASK.md](NEXT_TASK.md)
> first.

## Repository and branches

- GitHub: <https://github.com/nova-arch008/ZineROM-PC> (public)
- `development/experimental` - current Android 17 experimental work.
- `development/alpha-1` - Alpha 1 (Android 13) and Alpha 2 (Android 17),
  preserved.
- `main` - Day 1 seed.

Note: the GitHub app is connected as `nova-arch008`. The repository is
`nova-arch008/ZineROM-PC`, not `ZineFather/ZineROM-PC`.

## Honest position on Samsung One UI

ZineROM PC is **not** a Samsung One UI port. Genuine Samsung One UI 7, 8 or 9
cannot be built as a native x86_64 system for this laptop with public firmware
and tools. All three are ARM64-only and depend on closed Samsung framework
code, Samsung HALs, Samsung kernel/TrustZone features and Samsung signing.
Samsung firmware is proprietary and cannot be redistributed. One UI 8 is the
most viable hypothetical candidate, but it is still blocked on x86_64. See
[docs/ONEUI9_PORT_FEASIBILITY.md](docs/ONEUI9_PORT_FEASIBILITY.md).

The system is a clearly labelled, general Android PC system. It is not fake
Samsung software and does not use Samsung names, logos or binaries.

## Base system

- Experimental base: **LineageOS 24.0 for x86_64 PCs** (CapivaOS / device
  `pc_x86_64`), Android 17 (API 37), Linux 7.2, Mesa 26.3.6 (iris, radeon/
  radeonsi, radv), minigbm, drm_hwcomposer, UEFI + BIOS + Secure Boot
  (shim + MOK).
- Pinned snapshot: 2026-12-22, size 2,872,686,592 bytes, SHA-256
  `cf382f1663ecb2fb4ab7200537f5b6672917cdf3b2b7689b0f601f4533598d4c`.
  See `config/base-experimental.env`.
- Upstream download URL is a moving `latest` file. It changed on 2026-12-23.
  Alpha 2 keeps its old pin; Experimental pins the new image. Keep an archive
  copy for exact rebuilds.
- Base research: [docs/ANDROID_17_BASE_RESEARCH.md](docs/ANDROID_17_BASE_RESEARCH.md)
  and [docs/BASE_SELECTION.md](docs/BASE_SELECTION.md).

## What the Experimental build changes

- Boot menu in `/boot/grub/grub.cfg` and `loopback.cfg`:
  - Live, Installer hint, persistent live on USB, safe graphics (`nomodeset`),
    Intel UHD 620 only (`amdgpu.modeset=0`).
  - Diagnostics and hardware probes: serial console, ADB over network,
    verbose logs, live without KernelSU.
  - Recovery and rescue: chainload installed system (`EFI/LineageOS`),
    shim chainload, Windows Boot Manager, UEFI firmware settings.
  - Help: readme and Secure Boot note.
- ZineROM Experimental readme and Secure Boot note.
- Kernel, initrd, `system.img`, shim, GRUB, `efi.img` and boot records stay
  byte-identical to the verified upstream ISO.

The upstream installer (`PcInstaller` app + `pc-installd`) installs to a
folder `lineage/` on a chosen Linux partition, refuses BitLocker/LUKS/LVM/
RAID/encrypted/live-USB targets, confirms before writing, keeps Windows and
the ESP, and adds boot files in `EFI/LineageOS`. It does not enforce the
project's 80-90 GB size target; prepare that partition first.

## Build and validate

```bash
# Experimental (needs xorriso, curl, ~6 GB free)
CACHE=/tmp/work/dl bash scripts/build-iso-experimental.sh
bash scripts/validate-iso-experimental.sh out/ZineROM-PC-Experimental-x86_64.iso
# Optional build.prop checks with an extracted system root:
SYS_ROOT=/path/to/extracted-sysroot bash scripts/validate-iso-experimental.sh \
  out/ZineROM-PC-Experimental-x86_64.iso
```

The built ISO is `out/ZineROM-PC-Experimental-x86_64.iso` with `.sha256`.
CI: `.github/workflows/experimental-a17-iso.yml` (download, verify, build,
validate, advisory QEMU UEFI test, artifact and evidence upload).

## Repository layout

```
config/base-experimental.env    Experimental base URL, size, SHA-256
config/base-a17.env             Alpha 2 base pin (archived)
overlay/experimental/           Experimental GRUB menu, readme, Secure Boot note
overlay/a17/                    Alpha 2 menu and notes
scripts/build-iso-experimental.sh   Verified remaster for Experimental ISO
scripts/validate-iso-experimental.sh 55 structure/content checks
scripts/test-qemu-a17.sh        QEMU UEFI / direct diagnostic test
.github/workflows/experimental-a17-iso.yml  Experimental CI
docs/                           Research, architecture, installation, testing
```

## Main documents

- [BUILD_STATUS.md](BUILD_STATUS.md) - current state, verification, blockers
- [NEXT_TASK.md](NEXT_TASK.md) - checkpoint and remaining tasks
- [CHANGELOG.md](CHANGELOG.md) - project history by stage
- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) - boot chain, installer, hardware path
- [HARDWARE_COMPATIBILITY.md](HARDWARE_COMPATIBILITY.md) - target laptop matrix
- [KNOWN_ISSUES.md](KNOWN_ISSUES.md) - blockers and limits
- [docs/TESTING.md](docs/TESTING.md) - test report and evidence
- [docs/INSTALLATION.md](docs/INSTALLATION.md) - installation flow and safety
- [docs/ONEUI9_PORT_FEASIBILITY.md](docs/ONEUI9_PORT_FEASIBILITY.md) - One UI 7/8/9 verdict
- [docs/BASE_SELECTION.md](docs/BASE_SELECTION.md) - base choice and risks

## License and legal notes

ZineROM PC original code and patches are provided under GPL-2.0-only unless a
file says otherwise. Upstream LineageOS, CapivaOS and Android components keep
their own licenses. The ISO is assembled at build time from an unmodified,
checksum-verified upstream ISO. No proprietary firmware, Samsung files or
vendor binaries are stored in this repository.
