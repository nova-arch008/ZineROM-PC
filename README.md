# ZineROM PC — Ultra Stable Edition

A native, bare-metal x86_64 Android PC operating system for the
**Lenovo IdeaPad 330-15IKB (Machine Type 81DE)**.

> **Current status: pre-release, build and QEMU diagnostic validated, laptop hardware not tested.**
> The local ISO passed 61/61 validation checks. CI run `51431175572` passed:
> build, 61 checks, 48 static checks, and a 15-minute QEMU UEFI boot that reached
> Android init and the boot animation (no desktop under TCG). Details are in
> [TESTING.md](TESTING.md) and [BUILD_STATUS.md](BUILD_STATUS.md).
> **No one has booted this image on the Lenovo laptop yet.** No hardware driver
> is claimed as verified. Do not install it on a daily-use machine until you
> have tested the live ISO and backed up your data.

## Target device

| Item | Target |
|---|---|
| Laptop | Lenovo IdeaPad 330-15IKB, Machine Type 81DE |
| CPU | Intel Core i5-8250U (4 cores / 8 threads, Kaby Lake Refresh) |
| GPU 1 | Intel UHD Graphics 620 |
| GPU 2 | AMD Radeon 530 |
| RAM | 8 GB DDR4 |
| Storage | Internal HDD |
| Architecture | x86_64 |
| Installation target | Dedicated 90 GB partition |
| Boot | UEFI (BIOS boot files are present but the target flow is UEFI) |

This project targets this laptop only.

## What ZineROM PC is

ZineROM PC is a native Android PC operating system. It boots directly on the
laptop hardware through UEFI, GRUB, a Linux kernel and Android userspace. It is
**not** an emulator and **not** a virtual machine.

The Ultra Stable Edition focuses on reliability, not new features. It keeps the
upstream kernel, kernel command line, zram setup, CPU power handling, thermal
handling and security settings unchanged. The ZineROM remaster changes only the
boot menu, the readme and the Secure Boot note.

**ZineROM PC is not Samsung One UI.** The previous One UI port objective is
cancelled. No Samsung framework, services, logos or binaries are used. Genuine
One UI 7/8/9 is not technically possible on this x86_64 laptop with public
firmware and tools; see [docs/ONEUI9_PORT_FEASIBILITY.md](docs/ONEUI9_PORT_FEASIBILITY.md)
for the archived technical report.

## Android version selection

The project compared Android 16 and Android 17 bases in December 2026.

| Candidate | Android | State | Result |
|---|---|---|---|
| CapivaOS / LineageOS 24 PC | 17 | Active maintained x86_64 PC port. Public ISO builds. Linux 7.2, Mesa 26, UEFI + BIOS, shim/MOK, PC audio/Wi-Fi/Bluetooth/power HALs, installer with Windows chainload. | **Selected** |
| CapivaOS / LineageOS 23 PC | 16 | No published Android 16 ISO or download folder found. The LineageOS 23.2 `pc_basic_x86_64` tree is a minimal manual build target, not a ready PC distribution. | Not available |
| AOSP 16 x86_64 (CathodeOS bring-up) | 16 | Public bring-up project; graphics, audio, Wi-Fi and suspend are incomplete. No reproducible release ISO. | Not usable |
| Bliss OS | 16 or older | Public images paused. Last official generic image is old and gets no updates. | Archived / not maintained |
| Android-x86 | 9 | Dormant since 2021. | Too old |
| PrimeOS | older | Discontinued for general PCs. | Rejected |

**Decision: Android 17 (CapivaOS / LineageOS 24.0 for x86_64 PCs).** Android 17
was not selected because it is newer. It was selected because **no maintained,
installable Android 16 x86_64 PC image exists** that meets the GPU, audio,
Wi-Fi, installer, UEFI and maintenance requirements. A stable Android 16 build
would be preferred if one existed. See
[docs/STABLE_BASE_SELECTION.md](docs/STABLE_BASE_SELECTION.md) for the full
comparison and sources.

### Selected base

- Upstream: **CapivaOS / LineageOS 24.0 for x86_64 PCs** (`device/pc/pc_x86_64`)
- Upstream build: `lineage-pc-combined-20261223-0927.iso` (2026-12-23)
- Android 17, API 37, security patch 2026-12-01
- Kernel: Linux `7.2.15-lineage-pc` (upstream Fedora-based PC config + Android)
- Graphics: Mesa 26 (`iris` for Intel, `radeon`/`radeonsi`/`radv` for AMD),
  minigbm, drm_hwcomposer
- Boot: UEFI shim -> GRUB -> signed kernel; BIOS El Torito also present;
  hybrid MBR/GPT ISO
- Upstream ISO size: 2,872,739,840 bytes
- Upstream ISO SHA-256:
  `d71adf7cd67b90939984bf305477c568cea490c138b4c493253e4c611f3df9fd`
- Pin file: [config/base-stable.env](config/base-stable.env)

This snapshot includes upstream stability fixes from the 2026-12-23 build:
startup fix for PCs without Intel HWP, faster internal storage access, Bluetooth
reconnect after sleep, and Intel HD Audio speaker fixes. These are upstream
changes, not ZineROM patches.

## Main features

- Native UEFI boot with a ZineROM Ultra Stable boot menu.
- Live environment on USB (DD mode or Ventoy), with optional persistent live
  mode that keeps data on the USB stick.
- Native Android userspace and desktop (from the upstream base).
- Installer app (`PcInstaller` + `pc-installd`) that installs to a folder
  `lineage/` on a chosen partition and keeps Windows and the ESP.
- Dedicated **90 GB** partition target with explicit confirmation before any
  write.
- Recovery and rescue menu: boot the installed system, shim chainload, Windows
  Boot Manager chainload, UEFI firmware settings, reboot, power off.
- Diagnostics menu: serial console, ADB over network, verbose kernel log, live
  without KernelSU.
- Stability fallback entries: **Intel UHD 620 only** (`amdgpu.modeset=0`) and
  **safe graphics** (`nomodeset`).
- No extra kernel tuning, overclocking, undervolting or security disabling.

## Hardware compatibility

**No hardware item has been verified on the actual Lenovo laptop yet.** The
table below separates static evidence from real tests.

| Component | Static evidence in the pinned image | Laptop status |
|---|---|---|
| CPU i5-8250U | x86_64 Android 17; SSE4.2 supported by Kaby Lake R | Untested |
| UEFI boot | shim + GRUB + signed kernel; UEFI and BIOS El Torito | Partially tested in QEMU only: boot menu -> kernel -> Android init -> boot animation (see TESTING.md) |
| Intel UHD 620 | `i915.ko`; Kaby Lake DMC/GuC/HuC firmware; Mesa `iris`; drm_hwcomposer | Untested |
| AMD Radeon 530 | `amdgpu.ko`, `radeon.ko`; Polaris 12 firmware; Mesa `radeonsi`/`radv` | Untested; chip variant must be confirmed on laptop; acceleration not guaranteed |
| Hybrid graphics | Upstream selects the GPU that drives the screen and lets idle AMD dGPUs sleep; Intel-only fallback entry | Untested |
| Audio | `snd-hda-intel.ko`, HDA codec modules, AIDL audio over ALSA, `pc-audio.sh` | Untested |
| Wi-Fi | `iwlwifi`/`iwlmvm` (Intel 3165), `ath10k_pci` (QCA9377), `rtw88_8821ce` (RTL8821CE) + firmware | Untested; card variant must be confirmed |
| Bluetooth | `btusb.ko`, `bluetooth.ko`, `pc-bt-firmware.sh` | Untested |
| Keyboard / touchpad | ACPI/PS2 input; `elan_i2c.ko`, `i2c-hid-acpi.ko`; PS/2 modules expected built in | Untested |
| HDD storage | Linux block layer; BFQ scheduler on rotational disks; upstream ext4/F2FS/Btrfs support | Untested |
| Suspend / resume | Upstream `pc-wakeup.sh`, Power HAL, wakeup handling | Untested |
| Display brightness | DRM backlight | Untested |
| Ethernet | `r8169.ko` + `rtl_nic` firmware | Untested |

### Unsupported or not guaranteed

- Genuine Samsung One UI, Samsung apps and Samsung framework features.
- Simultaneous use of both GPUs for acceleration on this laptop.
- Radeon 530 acceleration, video decoding or power management.
- Stable suspend/resume, audio, Wi-Fi or Bluetooth on this exact unit.
- Automatic enforcement of the 90 GB partition size (prepare it yourself).
- A ZineROM-branded installed boot menu (the installed title is upstream
  `LineageOS`).

## Installation requirements

- Lenovo IdeaPad 330-15IKB (81DE) with UEFI and at least 8 GB RAM.
- An 8 GB or larger USB stick (data will be erased when you write the ISO).
- A **dedicated 90 GB partition** or 90 GB unallocated space on the HDD.
- Windows recovery drive and a backup of important files.
- Secure Boot OFF, or enroll the upstream key in MokManager
  (`ENROLL_THIS_KEY_IN_MOKMANAGER.der`).

### Dual-boot behavior

The installer must preserve Windows and your personal files:

- It installs into a folder `lineage/` on the partition you choose.
- It keeps Windows partitions, the EFI System Partition (ESP) and recovery
  partitions. It does **not** format the ESP or the whole disk.
- It adds boot files in `EFI/LineageOS` and adds a Windows chainload entry.
- It refuses BitLocker, LUKS, LVM, RAID, encrypted and live-USB targets.
- It shows what will happen and **nothing is written until you press Install**.
- **It does not enforce 90 GB.** You must create and select the dedicated
  90 GB partition yourself. Do not confirm a whole-disk erase on the Windows
  disk.
- The installed GRUB menu title is upstream `LineageOS` (written by
  `pc-installd`). Windows remains in its own partition and boot entry.

Read the full guide: [INSTALLATION.md](INSTALLATION.md).

## Download and SHA-256 verification

- ISO filename: `ZineROM-PC-UltraStable-x86_64.iso`
- Local validated build size: **2,872,836,096 bytes**
- Local validated build SHA-256:
  `2a8a9f17071b870a3e245b571d210f2cc47448471ff831c3028567c33cd20948`
- The GitHub Actions workflow `stable-edition-iso.yml` builds, validates and
  uploads the ISO artifact and `.sha256` file for the branch
  `development/stable-edition`. Run
  [`51431175572`](https://github.com/nova-arch008/ZineROM-PC/actions/runs/51431175572)
  succeeded and uploaded artifact `ZineROM-PC-UltraStable-x86_64`
  (2,542,047,367 bytes) with a 14-day retention. Download it from the
  [Actions](https://github.com/nova-arch008/ZineROM-PC/actions) tab.
- A file named `stable-v*` tag publishes a GitHub Release only after the build
  and test job passes. **No stable release tag will be made before physical
  laptop testing.** Failed builds are never published as releases.

Verify before writing the USB stick:

```bash
sha256sum -c ZineROM-PC-UltraStable-x86_64.iso.sha256
```

On Windows PowerShell:

```powershell
Get-FileHash .\ZineROM-PC-UltraStable-x86_64.iso -Algorithm SHA256
```

Compare the result with the `.sha256` file or the value above.

## Build from source

The build downloads the pinned upstream ISO, verifies size and SHA-256, then
remasters the boot menu and notes with `xorriso`. It needs `xorriso`, `curl`
and about 6 GB free disk space.

```bash
source config/base-stable.env
CACHE=/tmp/work/dl bash scripts/build-iso-stable.sh
SYS_ROOT=/path/to/extracted-sysroot bash scripts/validate-iso-stable.sh \
  out/ZineROM-PC-UltraStable-x86_64.iso
SYS_ROOT=/path/to/extracted-sysroot bash scripts/test-stable-static.sh
```

The ISO is written to `out/ZineROM-PC-UltraStable-x86_64.iso` with a `.sha256`
file. Full test instructions: [TESTING.md](TESTING.md).

## Automated testing and CI

CI workflow: [.github/workflows/stable-edition-iso.yml](.github/workflows/stable-edition-iso.yml)

It runs on `development/stable-edition`:

1. Installs tools (`xorriso`, `erofs-utils`, QEMU, OVMF).
2. Caches and verifies the pinned base ISO (size + SHA-256).
3. Builds the ISO.
4. Extracts `system.img` and runs the 61-check structural validation, including
   `fsck.erofs` integrity.
5. Runs the static installer-safety, tuning and hardware-path audit.
6. Runs a 15-minute advisory QEMU UEFI test under software emulation (TCG).
7. Uploads the ISO, checksum and test evidence.
8. On a `stable-v*` tag, publishes a release only if the build job passed.

QEMU is a diagnostic tool only. It is not proof that the laptop hardware works.

## Current development status

| Level | Meaning | Status |
|---|---|---|
| A | Build successful | **PASS** (local + CI run `51431175572`) |
| B | ISO generated | **PASS** (local + CI artifact) |
| C | ISO validated | **PASS** (61/61 local + CI; static audit 48/48) |
| D | UEFI boot verified | **PASS, QEMU diagnostic only** (OVMF -> menu -> kernel -> Android init -> boot animation; laptop untested) |
| E | Android userspace verified | **PARTIAL, QEMU only** (boot animation; desktop not seen in 900 s TCG; laptop untested) |
| F | Desktop verified | **NOT VERIFIED** |
| G | Hardware drivers verified | **NOT TESTED** |
| H | Installation verified | **NOT TESTED** |
| I | Installed system boot verified | **NOT TESTED** |
| J | Stability testing completed | **NOT TESTED** |

Do not read "build passed" as "the laptop works". The laptop must still be
tested. Final acceptance requires real results for levels D-J.

## Known issues

See [KNOWN_ISSUES.md](KNOWN_ISSUES.md). Main limits:

- No physical laptop test yet.
- Installer has not been run on a real or virtual disk by this project.
- 90 GB partition size is not enforced by the upstream installer.
- Installed menu title is upstream `LineageOS`.
- Secure Boot needs the upstream key or Secure Boot off.
- Upstream URL is a moving `latest` file; exact rebuilds need an archived copy.
- QEMU in this environment has no KVM; TCG is slow. The 15-minute CI run
  reached the Android boot animation but not the desktop.

## Project documents

- [BUILD_STATUS.md](BUILD_STATUS.md) — build state and verification levels
- [NEXT_TASK.md](NEXT_TASK.md) — current checkpoint and remaining tasks
- [INSTALLATION.md](INSTALLATION.md) — installation and dual-boot guide
- [TESTING.md](TESTING.md) — test plan, results and evidence
- [HARDWARE_COMPATIBILITY.md](HARDWARE_COMPATIBILITY.md) — laptop hardware matrix
- [KNOWN_ISSUES.md](KNOWN_ISSUES.md) — open blockers and limits
- [CHANGELOG.md](CHANGELOG.md) — project history
- [docs/STABLE_BASE_SELECTION.md](docs/STABLE_BASE_SELECTION.md) — Android 16 vs 17 decision
- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) — boot chain, installer, hardware path
- `docs/` — archived research and earlier Alpha/Experimental reports

## Repository layout

```
config/base-stable.env          Pinned Ultra Stable base URL, size, SHA-256
overlay/stable/                 Ultra Stable GRUB menu, readme, Secure Boot note
scripts/build-iso-stable.sh     Verified remaster build for Ultra Stable Edition
scripts/validate-iso-stable.sh  61 structural and identity checks
scripts/test-stable-static.sh   Static installer safety and tuning audit
scripts/test-qemu-a17.sh        Advisory QEMU UEFI diagnostic test
.github/workflows/stable-edition-iso.yml  CI and guarded release workflow
```

Preserved branches: `main`, `development/alpha-1` (Alpha 1 + Alpha 2),
`development/experimental` (Android 17 experimental work).

## License and legal notes

ZineROM PC original scripts, menu files and documentation are provided under
GPL-2.0-only unless a file says otherwise. Upstream LineageOS, CapivaOS and
Android components keep their own licenses. The ISO is assembled at build time
from an unmodified, checksum-verified upstream ISO. No proprietary firmware,
Samsung files, or vendor binaries are stored in this repository.
