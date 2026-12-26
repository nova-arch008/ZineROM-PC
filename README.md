# ZineROM PC — Ultra Stable Edition

A native, bare-metal x86_64 Android PC operating system for the
**Lenovo IdeaPad 330-15IKB (Machine Type 81DE)**.

ZineROM PC is **not** an emulator, **not** a virtual machine and **not** a
USB-only live system. The goal is a permanent Android installation on the
laptop's internal HDD, in a dedicated **90 GB** partition, with Windows 10
still intact and selectable at every startup.

> **Current status: pre-release. No one has booted this image on the Lenovo
> laptop yet, and the installer has not been run on a real or virtual disk by
> ZineROM yet.** QEMU diagnostic runs are not hardware evidence. Do not install
> this on a daily-use machine before you test the live ISO and back up your
> data. Exact evidence is in [TESTING.md](TESTING.md) and
> [BUILD_STATUS.md](BUILD_STATUS.md).

## What ZineROM PC is

- **Native Android PC OS.** UEFI firmware starts shim, GRUB and the Linux
  kernel. The kernel starts Android 17 userspace directly on the laptop.
- **Permanent internal HDD installation.** The upstream installer copies the
  system into a folder `lineage/` on a chosen Linux partition of the internal
  HDD.
- **Windows 10 + Android dual boot.** The upstream installer keeps Windows
  partitions, the EFI System Partition (ESP) and recovery partitions. It adds
  `EFI/LineageOS` boot files, a UEFI boot entry and a Windows chainload entry.
  Android and Windows stay independently bootable.
- **Dedicated 90 GB Android partition.** This is a project requirement. You
  must prepare and select the 90 GB partition yourself; the upstream installer
  does not enforce 90 GB.
- **Remaster, not a fork.** ZineROM does not rebuild Android or the kernel. It
  pins one verified upstream ISO by size and SHA-256 and changes only the boot
  menu, the readme and the Secure Boot note.

ZineROM PC is not Samsung One UI. No Samsung framework, services, logos or
binaries are used.

## Target hardware

| Item | Target |
|---|---|
| Laptop | Lenovo IdeaPad 330-15IKB, Machine Type 81DE |
| CPU | Intel Core i5-8250U (4 cores / 8 threads, Kaby Lake Refresh) |
| GPU 1 | Intel UHD Graphics 620 |
| GPU 2 | AMD Radeon 530 |
| RAM | 8 GB DDR4 |
| Storage | Internal HDD |
| Architecture | x86_64 |
| Existing OS | Windows 10 |
| Android install target | Dedicated 90 GB partition |
| Boot | UEFI (BIOS boot files are present, but the target flow is UEFI) |

This project targets this laptop only. Static modules and firmware do not prove
that a driver works on the laptop.

## Android base

**Selected base: CapivaOS / LineageOS 24.0 for x86_64 PCs (Android 17).**
Android 16 was evaluated; no maintained, installable Android 16 x86_64 PC image
with the needed graphics, audio, Wi-Fi, installer and UEFI stack was found.
See [docs/STABLE_BASE_SELECTION.md](docs/STABLE_BASE_SELECTION.md).

- Upstream build: `lineage-pc-combined-20261223-0927.iso` (2026-12-23)
- Android 17 (API 37), security patch 2026-12-01
- Kernel: Linux `7.2.15-lineage-pc`
- Graphics: Mesa 26 (`iris` for Intel, `radeon`/`radeonsi`/`radv` for AMD),
  minigbm, drm_hwcomposer
- Boot: UEFI shim -> GRUB -> signed kernel; BIOS El Torito also present;
  hybrid MBR/GPT ISO
- Upstream ISO size: 2,872,739,840 bytes
- Upstream ISO SHA-256:
  `d71adf7cd67b90939984bf305477c568cea490c138b4c493253e4c611f3df9fd`
- Pin file: [config/base-stable.env](config/base-stable.env)

The pinned snapshot includes upstream stability fixes from the 2026-12-23
build: startup fix for PCs without Intel HWP, faster internal storage access,
Bluetooth reconnect after sleep, and Intel HD Audio speaker fixes. These are
upstream changes, not ZineROM patches.

## Installation and dual-boot behavior

ZineROM uses the **upstream installer** (`PcInstaller` app and `pc-installd`
service) from the pinned base. It does not invent a second installer.

From static inspection of the pinned image, the upstream installer:

1. Reads the GPT disk layout and the UEFI firmware boot entries.
2. Detects the existing ESP and Windows Boot Manager
   (`EFI/Microsoft/Boot/bootmgfw.efi`).
3. Lists Linux partitions (ext4, F2FS, Btrfs) and unallocated space so you can
   choose the target partition.
4. Checks filesystem type and free space, and refuses BitLocker, LUKS/encrypted,
   LVM, RAID, ISO and live-USB targets.
5. Shows what will happen. **Nothing is written until you press Install.**
6. Copies Android into a folder `lineage/` on the chosen partition and keeps
   your existing files on that partition.
7. Creates persistent user data (data image on the target or a data partition).
8. Writes boot files to `EFI/LineageOS` on the existing ESP and adds a UEFI
   boot entry. It keeps Windows Boot Manager and the other ESP files.
9. Writes a startup menu with Android, safe graphics, the previous system and
   a Windows chainload entry.
10. Provides fallback after a failed start: GRUB tries the previous system and
    the live ISO has a **Recovery and rescue** menu that can boot the installed
    system, chainload the Windows Boot Manager or open the UEFI firmware
    settings.

What the upstream installer does **not** do:

- It does **not** enforce the 90 GB size. It accepts smaller Linux partitions.
  You must create and select the dedicated 90 GB partition yourself.
- It writes the installed menu title `LineageOS`, not `ZineROM`.
- It has not been run by ZineROM on a real or virtual disk yet. Installer
  preservation of Windows and the ESP is checked by static strings and
  upstream behavior only; levels H and I are still untested.

Read the full guide: [INSTALLATION.md](INSTALLATION.md).

## Installation requirements

- Lenovo IdeaPad 330-15IKB (81DE) with UEFI and 8 GB RAM.
- An 8 GB or larger USB stick (data is erased when you write the ISO), in DD
  mode or Ventoy.
- A **dedicated 90 GB partition** or 90 GB unallocated space on the HDD.
- Windows recovery drive and a backup of important files.
- Secure Boot OFF, or enroll the upstream key in MokManager
  (`ENROLL_THIS_KEY_IN_MOKMANAGER.der`; see the Secure Boot note in the ISO).

## Main features

- Native UEFI boot with a ZineROM Ultra Stable boot menu.
- Live USB environment with an optional persistent live mode (`pc.persist=1`).
- Upstream Android 17 PC desktop and apps. In the QEMU diagnostic VM the
  Android launcher desktop, Settings app and return to home are verified.
  Physical laptop use is not verified yet.
- Upstream installer with partition safety and Windows/ESP preservation.
- Recovery and rescue menu: boot installed system, boot installed system with
  shim, chainload Windows Boot Manager, UEFI firmware settings, reboot, power
  off.
- Diagnostics menu: serial console, ADB over network, verbose kernel log, live
  without KernelSU.
- Stability fallback entries: **Intel UHD 620 only** (`amdgpu.modeset=0`) and
  **safe graphics** (`nomodeset`).
- No extra kernel tuning, overclocking, undervolting or security disabling.

## Supported hardware and compatibility

**No hardware item has been verified on the actual Lenovo laptop yet.** The
table separates static evidence from real tests.

| Component | Static evidence in the pinned image | Laptop status |
|---|---|---|
| CPU i5-8250U | x86_64 Android 17; Kaby Lake Refresh | Untested |
| UEFI boot | shim + GRUB + signed kernel; UEFI and BIOS El Torito | QEMU diagnostic only |
| Intel UHD 620 | `i915.ko`; Kaby Lake DMC/GuC/HuC firmware; Mesa `iris`; drm_hwcomposer | Untested |
| AMD Radeon 530 | `amdgpu.ko`, `radeon.ko`; Polaris 12 firmware; Mesa `radeonsi`/`radv` | Untested; chip variant must be confirmed; acceleration not guaranteed |
| Hybrid graphics | Upstream selects the GPU that drives the screen; Intel-only fallback entry | Untested |
| Audio | `snd-hda-intel.ko`, HDA codec modules, AIDL audio over ALSA, `pc-audio.sh` | Untested |
| Wi-Fi | `iwlwifi`/`iwlmvm` (Intel 3165), `ath10k_pci` (QCA9377), `rtw88_8821ce` (RTL8821CE) + firmware | Untested; card variant must be confirmed |
| Bluetooth | `btusb.ko`, `bluetooth.ko`, `pc-bt-firmware.sh` | Untested |
| Keyboard / touchpad | ACPI/PS2 input; `elan_i2c.ko`, `i2c-hid-acpi.ko` | Untested |
| HDD storage | Linux block layer; BFQ scheduler on rotational disks; ext4/F2FS/Btrfs support | Untested |
| Suspend / resume | Upstream `pc-wakeup.sh`, Power HAL, wakeup handling | Untested |
| Display brightness | DRM backlight | Untested |
| Ethernet | `r8169.ko` + `rtl_nic` firmware | Untested |

### Not supported or not guaranteed

- Simultaneous use of both GPUs for acceleration on this laptop.
- Radeon 530 acceleration, video decoding or power management.
- Stable suspend/resume, audio, Wi-Fi or Bluetooth on this exact unit.
- Automatic enforcement of the 90 GB partition size.
- A ZineROM-branded installed boot menu (the installed title is upstream
  `LineageOS`).
- Battery life, thermal behavior or long-run stability claims.

## Verification status

| Level | Meaning | Status |
|---|---|---|
| A | Build successful | **PASS** (local + CI) |
| B | ISO generated | **PASS** (local + CI artifact) |
| C | ISO validated | **PASS** (61/61 validation checks, 63/63 static audit, `fsck.erofs`) |
| D | UEFI boot verified | **PASS in QEMU only** (OVMF -> ZineROM menu -> kernel -> Android init); laptop untested |
| E | Android first boot | **PASS in QEMU only** (`boot_completed=1`, setup complete, no Watchdog block); laptop untested |
| F | Android desktop / launcher | **PASS in QEMU only** (CI run `52009982275`: launcher foreground, Settings opened as a desktop window, returned home; desktop-like frame); **NOT VERIFIED ON LAPTOP** |
| G | Hardware driver compatibility | **NOT TESTED** — needs physical laptop |
| H | Installation and Windows preservation | **NOT TESTED** — needs real or virtual disk |
| I | Installed system boot / dual-boot selection | **NOT TESTED** |
| J | Reboot, shutdown, stability | **NOT TESTED** |
| K | Recovery after failed Android boot | Documented live-ISO rescue menu; runtime recovery not tested |

QEMU is a diagnostic tool only. It does not prove laptop hardware, drivers,
installation, Windows preservation or stability. Full evidence, commands and
CI run records: [TESTING.md](TESTING.md).

## Known issues and limitations

See [KNOWN_ISSUES.md](KNOWN_ISSUES.md). Main limits:

- No physical laptop test yet.
- Installer not yet run on a real or virtual disk by ZineROM.
- 90 GB partition size is not enforced by the upstream installer.
- Installed menu title is upstream `LineageOS`.
- Secure Boot needs the upstream key enrolled in MokManager, or Secure Boot
  off.
- The upstream URL is a moving `latest` file; exact rebuilds need an archived
  copy of the pinned ISO.
- QEMU CI has no KVM. TCG is slow; the diagnostic harness uses
  `virtio-vga-gl` with host Mesa GL on Xvfb.
- The CI QEMU run drives Android over ADB and checks the launcher and Settings.
  That is virtual-machine evidence, not laptop evidence.

## Download, build and test

The GitHub Actions workflow builds, validates and uploads the ISO artifact and
`.sha256` file for `development/stable-edition`. Download artifacts from the
[Actions](https://github.com/nova-arch008/ZineROM-PC/actions) tab. A
`stable-v*` tag publishes a release only after the build job passes. **No
stable release tag is created before physical laptop testing.**

Build from source:

```bash
source config/base-stable.env
CACHE=/tmp/work/dl bash scripts/build-iso-stable.sh
SYS_ROOT=/path/to/extracted-sysroot bash scripts/validate-iso-stable.sh \
  out/ZineROM-PC-UltraStable-x86_64.iso
SYS_ROOT=/path/to/extracted-sysroot bash scripts/test-stable-static.sh
```

QEMU diagnostic (TCG + `virtio-vga-gl` on Xvfb):

```bash
QTIME=1800 SHOT_EVERY=60 CPUS=4 MEM=6144 OUTDIR=out/qemu-stable \
  bash scripts/test-qemu-a17.sh out/ZineROM-PC-UltraStable-x86_64.iso
```

The QEMU script boots the GRUB diagnostics entry "Debug: ADB over the network",
then `scripts/qemu-desktop-drive.py` approves ADB on screen, requires the
launcher to be in the foreground with setup complete, opens Settings as an app
check and returns home, and saves screenshots and `desktop-state.txt`. A run
that does not show the launcher and Settings fails.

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

## Repository layout

```
config/base-stable.env          Pinned Ultra Stable base URL, size, SHA-256
overlay/stable/                 Ultra Stable GRUB menu, readme, Secure Boot note
scripts/build-iso-stable.sh     Verified remaster build for Ultra Stable Edition
scripts/validate-iso-stable.sh  61 structural and identity checks
scripts/test-stable-static.sh   Static installer safety and tuning audit
scripts/test-qemu-a17.sh        Diagnostic QEMU UEFI + desktop automation test
scripts/qemu-desktop-drive.py   ADB Setup Wizard / launcher / app check
scripts/xwd2png.py              XWD frame converter for GL scanouts
.github/workflows/stable-edition-iso.yml  CI and guarded release workflow
```

Preserved branches: `main`, `development/alpha-1` (Alpha 1 + Alpha 2),
`development/experimental` (Android 17 experimental work).

## License and legal notes

ZineROM PC original scripts, menu files and documentation are provided under
GPL-2.0-only unless a file says otherwise. Upstream LineageOS, CapivaOS and
Android components keep their own licenses. The ISO is assembled at build time
from an unmodified, checksum-verified upstream ISO. No proprietary firmware,
Samsung files or vendor binaries are stored in this repository.
