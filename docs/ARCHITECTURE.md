# ZineROM PC — Architecture (Ultra Stable Edition)

Last updated: 2026-12-23

## Goal

ZineROM PC is a native, bare-metal x86_64 Android PC system for one laptop:
Lenovo IdeaPad 330-15IKB (81DE), Intel Core i5-8250U, Intel UHD Graphics 620,
AMD Radeon 530, 8 GB RAM, internal HDD. The final system must boot and run
directly on the laptop. No emulator or VM is the final system.

## Ultra Stable base

**CapivaOS / LineageOS 24.0 for x86_64 PCs** (project CapivaOS, device
`pc_x86_64`), Android 17 (API 37), upstream build
`lineage-pc-combined-20261223-0927.iso`, Linux `7.2.15-lineage-pc`, Mesa 26
(Intel `iris`, AMD `radeon`/`radeonsi`/`radv`), minigbm, drm_hwcomposer,
UEFI + BIOS + Secure Boot (shim + MOK).

Pinned in `config/base-stable.env`:

- 2,872,739,840 bytes
- SHA-256 `d71adf7cd67b90939984bf305477c568cea490c138b4c493253e4c611f3df9fd`

Android 16 was evaluated and rejected because no ready maintained Android 16
x86_64 PC image exists. See `docs/STABLE_BASE_SELECTION.md`.

## Build model

ZineROM does not fork or rebuild Android. It pins one verified upstream ISO
by size and SHA-256, then remasters it with xorriso (`-boot_image any replay`):

- Replaced: `/boot/grub/grub.cfg`, `/boot/grub/loopback.cfg`,
  `/lineage/SECURE_BOOT.txt`, `/SECURE_BOOT.txt`, `/ZINEROM_README.TXT`.
- Unchanged byte-for-byte: `/lineage/kernel`, `/lineage/initrd.img`,
  `/lineage/system.img`, `/lineage/shimx64.efi`, `/lineage/grubx64.efi`,
  `/lineage/mmx64.efi`, `/efi.img`, BIOS El Torito image, MBR/GPT, volume id
  `LINEAGE_PC`.

The volume id, `lineage/` folder and `pc.src=lineage` are kept because the
signed shim/GRUB, `pc-init` and the installer look for them.

## Boot chain

1. UEFI firmware -> `/EFI/BOOT/BOOTX64.EFI` (shim) from `efi.img`, or after
   install from ESP `EFI/LineageOS`.
2. shim -> GRUB (`grubx64.efi`) -> signed kernel `/lineage/kernel` +
   `/lineage/initrd.img`.
3. Kernel mounts initrd. `/init` runs static `pc-init`.
4. `pc-init` finds the live/installed folder `lineage`, mounts `system.img`
   (EROFS), sets up data/metadata, optional persistence (`pc.persist=1`),
   optional KernelSU off (`pc.ksu=0`), boot logs in metadata, then starts
   Android init.
5. Android userspace: LineageOS PC desktop, SystemUI, PcInstaller,
   PcDiagnostics, PcTerminal, Settings, PC HALs (hwcomposer DRM, minigbm
   allocator, audio over ALSA, Wi-Fi over nl80211, Bluetooth, power).

## Ultra Stable boot menu

`overlay/stable/grub.cfg`:

- Default Live: exact upstream kernel command line, no extra tuning.
- Installer hint; persistent live on USB.
- Intel UHD 620 only fallback (`amdgpu.modeset=0`).
- Safe graphics fallback (`nomodeset`).
- Diagnostics: serial console, ADB over network, verbose kernel + ADB, live
  without KernelSU, verbose screen log, UEFI firmware settings, reboot, power
  off.
- Recovery: chainload installed system (`EFI/LineageOS/grubx64.efi`), shim
  chainload, Windows Boot Manager, firmware settings, reboot, power off.
- Help: readme and Secure Boot note.

All Linux entries keep `androidboot.hardware=pc androidboot.selinux=permissive
firmware_class.path=/vendor/firmware console=tty0 loglevel=4
printk.devkmsg=on pc.src=lineage pc.live=1 pc.id=live`. No entry adds
overclock, undervolt, thermal override or security-disable options.

## Stability configuration (upstream, unchanged)

From `system/vendor/etc/init/init.pc.tuning.rc` and `pc-drivers.sh`:

- zram0 compressed swap: `auto` = half of RAM, zstd. Settings > System >
  Power > Memory can set auto, 25, 50, off or custom.
- `page-cluster 0` (no swap read-ahead).
- BFQ I/O scheduler on rotational HDDs.
- Upstream NMI watchdog, scheduler stats and autogroup defaults.
- Upstream CPU power, thermal and suspend handling unchanged.
- Upstream hybrid GPU behavior: pick the GPU that drives the screen; idle AMD
  dGPU can sleep.

ZineROM adds no kernel patches and no system image edits.

## Installer and storage model

Upstream `PcInstaller` app talks to root service
`/system_ext/bin/pc-installd` through the `pc_installd` socket.

- Installs to a folder `lineage/` on a chosen Linux partition (ext4
  recommended; F2FS/Btrfs also supported; data on FAT/NTFS is upstream too).
- Refuses BitLocker, LUKS, LVM, RAID, encrypted, ISO and live-USB targets.
- Adds a partition from free space only after explicit confirmation; asks
  before formatting an empty disk.
- Writes boot files to ESP `EFI/LineageOS` (shim, GRUB, key) and adds a UEFI
  boot entry; updates GRUB and adds a Windows chainload entry. Keeps the ESP
  and other partitions.
- Installed system boot has `pc-installd` boot counters and fallback menu
  entries for updates (upstream design).

ZineROM target: **dedicated 90 GB partition**. Upstream installer does **not**
enforce 90 GB; the user must prepare and select that partition. See
`INSTALLATION.md`.

## Hardware path for the IdeaPad 330-15IKB (81DE)

Static evidence from the pinned `system.img` only (not hardware tests):

- Display: `i915.ko`, Kaby Lake DMC/GuC/HuC firmware, Mesa `iris`;
  `amdgpu.ko`, `radeon.ko`, Polaris 12 firmware, Mesa `radeonsi`; minigbm and
  drm_hwcomposer HAL services.
- Audio: `snd-hda-intel.ko`, HDA codec modules, AIDL audio over ALSA
  (`pc-audio.sh`).
- Wi-Fi: `iwlwifi.ko`/`iwlmvm.ko` (Intel 3165 path), `ath10k_pci.ko`
  (QCA9377 path), `rtw88_8821ce.ko` (RTL8821CE path) + firmware.
- Bluetooth: `btusb.ko`, `bluetooth.ko`, `pc-bt-firmware.sh`.
- Input: `elan_i2c.ko`, `i2c-hid-acpi.ko`, ACPI PC input stack; PS/2
  keyboard/touchpad modules expected built in.
- Ethernet: `r8169.ko`, `rtl_nic` firmware.
- Power/ACPI: kernel ACPI, `pc-gpu-power.sh`, `pc-wakeup.sh`, Power HAL.
- Storage: UEFI/BIOS + Linux block layer; BFQ on rotational disk.

## Verification levels (Ultra Stable Edition)

- A: build successful.
- B: ISO generated.
- C: ISO validated (structure, filesystem, identity).
- D: UEFI boot verified.
- E: Android userspace verified.
- F: desktop verified.
- G: hardware drivers verified.
- H: installation verified.
- I: installed system boot verified.
- J: stability testing completed.

Status: A-C pass locally and in CI run `51431175572`. D passes in QEMU
only (OVMF -> ZineROM menu -> kernel -> Android init -> boot animation).
E is partial in QEMU (boot animation reached, desktop not seen in 900 s TCG).
F-J still need real evidence. QEMU is diagnostic only.

## Security and legal

- Secure Boot: kernel/GRUB signed by upstream builder key. User enrolls the
  upstream key in MokManager or turns Secure Boot off. ZineROM cannot re-sign.
- ZineROM does not hold Samsung firmware, framework, or keys. Samsung One UI
  is cancelled and unsupported.
- No Samsung binaries and no proprietary vendor files are committed. Upstream
  ISO is downloaded at build time and verified by SHA-256.

## Branch and CI model

- `main`: initial seed.
- `development/alpha-1`: Alpha 1 + Alpha 2, preserved.
- `development/experimental`: Experimental Android 17 work, preserved.
- `development/stable-edition`: current Ultra Stable Edition.
- CI `.github/workflows/stable-edition-iso.yml` downloads and verifies the
  pinned base, builds, validates with `fsck.erofs`, runs the static audit and
  advisory QEMU UEFI test, and uploads artifacts. A `stable-v*` tag runs a
  release job only after the build job passes.
