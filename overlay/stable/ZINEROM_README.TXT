ZineROM PC - Ultra Stable Edition (Android 17 x86_64, remastered live ISO)

Target laptop: Lenovo IdeaPad 330-15IKB (81DE)
  Intel Core i5-8250U, Intel UHD Graphics 620, AMD Radeon 530,
  8 GB DDR4 RAM, internal HDD. Installation target: dedicated 90 GB partition.

Base: LineageOS 24.0 for x86_64 PCs (CapivaOS / device/pc/pc_x86_64),
upstream build lineage-pc-combined-20261223-0927.iso, Android 17 (API 37),
security patch 2026-12-01, Linux 7.2.15-lineage-pc, Mesa 26 with iris
(Intel) and radeon/radeonsi (AMD) drivers.
Verified upstream ISO SHA-256:
d71adf7cd67b90939984bf305477c568cea490c138b4c493253e4c611f3df9fd

Android 16 was evaluated. No ready, maintained Android 16 x86_64 PC image
with the required GPU, audio, Wi-Fi, installer and UEFI stack was found.
The maintained Android 17 CapivaOS base was selected instead. It is not a
Samsung One UI port. It is not an emulator or a virtual machine.

What ZineROM changed in this image:
- ZineROM PC Ultra Stable Edition boot menu (/boot/grub/grub.cfg and
  loopback.cfg): Live, Installer hint, persistent live, Intel UHD 620 only
  fallback, safe graphics, diagnostics and hardware probes, recovery and
  rescue, Windows chainload, UEFI firmware settings, Secure Boot help.
- ZineROM Ultra Stable readme and Secure Boot note.
- Nothing else. The kernel, initrd, system image, shim and GRUB stay
  byte-identical to the verified upstream ISO. No extra kernel tuning,
  overclocking, undervolting or security disable is added.

Stability defaults from the pinned upstream snapshot (not ZineROM patches):
- Intel UHD 620 drives the internal panel on hybrid Intel+AMD laptops.
  Idle AMD discrete GPUs can sleep. Use the Intel-only boot entry only if
  the hybrid path causes problems on the laptop.
- zram swap: half of RAM, zstd compression (Settings > System > Power >
  Memory can change it).
- BFQ scheduler on rotational hard disks.
- No swap read-ahead (page-cluster 0).
- Upstream CPU power, thermal and suspend handling is kept unchanged.

Install (dedicated 90 GB partition, Windows preserved):
1. Back up important files. Create a Windows recovery drive first.
2. In Windows Disk Management, shrink Windows to leave 90 GB unallocated
   (or create a dedicated ext4 partition with a Linux tool). Do not delete
   the EFI System Partition, Windows, or recovery partitions.
3. Boot this image in UEFI mode from an 8 GB or larger USB stick (DD mode
   or Ventoy). Verify the ISO SHA-256 before writing.
4. Choose "ZineROM PC Ultra Stable Live (Android 17)" or the Installer entry.
5. Open the Installer app. Select the dedicated 90 GB partition or the
   free-space tile. Read the confirmation. Nothing is written until you
   press Install. The installer refuses BitLocker, LUKS, LVM, RAID,
   encrypted and live-USB targets. It installs into a folder "lineage" on
   the chosen partition, keeps Windows files, keeps the ESP, and adds
   EFI/LineageOS boot files plus a Windows chainload entry.
6. Reboot and pick the new UEFI entry, or use this ISO's Recovery menu.

Limits:
- Physical laptop test: NOT DONE YET. No hardware driver is claimed as
  verified on this laptop. QEMU is diagnostic only.
- The installer does not enforce the 90 GB size. Prepare the partition.
- The installed menu title is upstream "LineageOS" (written by pc-installd).
- Secure Boot needs the upstream key enrolled in MokManager, or Secure
  Boot must be off in the Lenovo UEFI setup (F2).

More documents: README.md, BUILD_STATUS.md, NEXT_TASK.md, INSTALLATION.md,
TESTING.md, HARDWARE_COMPATIBILITY.md, KNOWN_ISSUES.md, docs/ARCHITECTURE.md.
