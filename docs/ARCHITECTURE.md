# ZineROM PC - Architecture

Last updated: 2026-12-23 (Experimental Android 17 branch)

## Goal

ZineROM PC is a native, bare-metal x86_64 Android PC system for one laptop:
Lenovo IdeaPad 330-15IKB (81DE), Intel Core i5-8250U, Intel UHD Graphics
620, AMD Radeon 530, 8 GB RAM, internal HDD. The final system must boot and
run directly on the laptop. No emulator or VM is the final system.

## Base choice

Current experimental base: **LineageOS 24.0 for x86_64 PCs** (project
CapivaOS, device `pc_x86_64`), Android 17 (API 37), Linux 7.2 kernel,
Mesa 26.3.6 (Intel iris, AMD radeonsi/radv), minigbm, drm_hwcomposer,
UEFI + BIOS + Secure Boot (shim + MOK). Pinned in
`config/base-experimental.env`.

Reasons: it is the only active public Android 17 x86_64 PC image found with
a working PC driver stack, UEFI boot, and a partition-folder installer.
AOSP x86_64 Android 16 has no maintained public PC port with installer and
full laptop driver stack. Bliss OS and Android-x86 are older or paused.
Details: `docs/BASE_SELECTION.md` and `docs/ANDROID_17_BASE_RESEARCH.md`.

## Build model

ZineROM does not fork or rebuild Android in this phase. It pins one verified
upstream ISO by size and SHA-256, then remasters it with xorriso
(`-boot_image any replay`):

- Replaced: `/boot/grub/grub.cfg`, `/boot/grub/loopback.cfg`,
  `/lineage/SECURE_BOOT.txt`, `/SECURE_BOOT.txt`,
  `/ZINEROM_README.TXT`.
- Unchanged: `/lineage/kernel`, `/lineage/initrd.img`,
  `/lineage/system.img`, `/lineage/shimx64.efi`, `/lineage/grubx64.efi`,
  `/lineage/mmx64.efi`, `/efi.img`, BIOS El Torito image, MBR/GPT.

The volume id `LINEAGE_PC`, folder `lineage`, and `pc.src=lineage` are kept
because the signed shim/GRUB, `pc-init`, and the installer look for them.

## Boot chain

1. UEFI firmware -> `/EFI/BOOT/BOOTX64.EFI` (shim) from `efi.img` or after
   install from ESP `EFI/LineageOS`.
2. shim -> GRUB (`grubx64.efi`) -> signed kernel `/lineage/kernel`
   + `/lineage/initrd.img`.
3. Kernel mounts initrd. `/init` runs `/pc-init` (static binary).
4. `pc-init` finds the live folder `lineage` on the ISO or a disk, mounts
   `system.img` (EROFS), sets up data/metadata, optional persistence
   (`pc.persist=1`), optional KernelSU off (`pc.ksu=0`), boot logs in
   metadata, then starts Android init.
5. Android userspace: LineageOS PC desktop, SystemUI, PcInstaller,
   PcDiagnostics, PcTerminal, Settings, PC HALs (hwcomposer DRM, minigbm
   allocator, audio over ALSA, Wi-Fi over nl80211, Bluetooth, power).

## Experimental boot menu

`overlay/experimental/grub.cfg`:

- Live, Installer hint, persistent live, safe graphics (`nomodeset`), Intel
  UHD 620 only (`amdgpu.modeset=0`).
- Diagnostics: serial console, ADB over network, verbose kernel + ADB,
  live without KernelSU, verbose screen log, UEFI firmware settings.
- Recovery: chainload installed system (`EFI/LineageOS/grubx64.efi`), shim
  chainload, Windows Boot Manager, firmware settings, reboot, power off.
- Help: readme and Secure Boot note.

All Linux entries keep the upstream kernel command line
`androidboot.hardware=pc androidboot.selinux=permissive
firmware_class.path=/vendor/firmware console=tty0 loglevel=4
printk.devkmsg=on pc.src=lineage pc.live=1 pc.id=live`.

## Installer and storage model

Upstream `PcInstaller` app (system_ext priv-app) talks to root service
`/system_ext/bin/pc-installd` through the `pc_installd` socket.

- Installs to a folder `lineage/` on a chosen Linux partition (ext4
  recommended; upstream also supports F2FS/Btrfs and data on FAT/NTFS).
- Refuses BitLocker, LUKS, LVM, RAID, encrypted, ISO, and live-USB
  partitions. Never formats an arbitrary partition with data.
- Adds a partition from free space only after explicit confirmation; warns
  that everything on an empty disk will be erased only when the disk is
  empty and the user confirms.
- Writes boot files to ESP `EFI/LineageOS` (shim, GRUB, key) and adds a
  UEFI boot entry; updates GRUB menu and adds a Windows chainload entry.
  Keeps the existing ESP and Windows partitions.
- Installed system boot has `pc-installd` boot counters and fallback menu
  entries for updates (upstream design).

ZineROM target: dedicated 80-90 GB partition (minimum 32 GB in project
rules). Upstream installer does **not** enforce the 80-90 GB size; it
checks free space and needs about 10 GB. The user must prepare the partition
as documented in `docs/INSTALLATION.md`.

## Hardware path for the IdeaPad 330-15IKB (81DE)

Static evidence from the pinned `system.img`/kernel only (not hardware tests):

- Display: `i915.ko`, Kaby Lake `i915/kbl_*` firmware, Mesa `iris`;
  `amdgpu.ko`, `radeon.ko`, Polaris 12 firmware, Mesa `radeonsi`; minigbm
  and drm_hwcomposer HAL services.
- Audio: `snd-hda-intel.ko`, Realtek HDA codec modules, AIDL audio over
  ALSA scripts (`pc-audio.sh`).
- Wi-Fi: `iwlwifi.ko`/`iwlmvm.ko` (Intel 3165 path), `ath10k_pci.ko`
  (QCA9377 path), `rtw88_8821ce.ko` (RTL8821CE path) + firmware.
- Bluetooth: `btusb.ko`, `bluetooth.ko`, `pc-bt-firmware.sh`.
- Input: `elan_i2c.ko`, `i2c-hid-acpi.ko`, ACPI PC input stack; PS/2
  keyboard/touchpad modules are not separate `.ko` files (expected built-in;
  verify on laptop).
- Ethernet: `r8169.ko`, `rtl_nic` firmware.
- Power/ACPI: kernel ACPI, `pc-gpu-power.sh`, `pc-wakeup.sh`, Power HAL.
- Storage: UEFI/BIOS + Linux block layer, HDD supported by upstream.

## Verification levels (A-K)

- A: source verified (pinned ISO hash, build.prop checked).
- B: build completed. C: ISO generated. D: ISO structure validated.
- E: UEFI boot verified. F: Android userspace started. G: desktop shown.
- H: physical laptop boot. I: hardware acceleration.
- J: installation. K: installed system reboot.

Current status: A-D passed for the Experimental ISO. E-K not yet verified
for the Experimental image; QEMU and physical laptop tests remain.
QEMU results are diagnostic only.

## Security and legal

- Secure Boot: kernel/GRUB signed by upstream builder key. User enrolls the
  upstream key in MokManager or turns Secure Boot off. ZineROM cannot
  re-sign.
- ZineROM does not hold Samsung firmware, framework, or keys. Genuine
  Samsung One UI 7/8/9 is not feasible on this x86_64 laptop; see
  `docs/ONEUI9_PORT_FEASIBILITY.md`.
- No Samsung binaries and no proprietary vendor files are committed.
  Upstream ISO is downloaded at build time and verified by SHA-256.

## Branch and CI model

- `main`: initial seed. `development/alpha-1`: Alpha 1 + Alpha 2, preserved.
- `development/experimental`: new Android 17 experimental work.
- CI `.github/workflows/experimental-a17-iso.yml` downloads the pinned base,
  verifies SHA-256, builds, validates structure, runs an advisory QEMU UEFI
  test, and uploads the ISO, checksum and evidence artifacts.
