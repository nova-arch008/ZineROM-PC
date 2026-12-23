ZineROM PC Experimental - Android 17 x86_64 (remastered live ISO)

Base: LineageOS 24.0 for x86_64 PCs (CapivaOS / device/pc/pc_x86_64),
upstream snapshot 2026-12-22, Android 17 (API 37), Linux 7.2 kernel,
Mesa 26.3.6 with iris (Intel) and radeon/radeonsi (AMD) drivers.
Verified upstream ISO SHA-256:
cf382f1663ecb2fb4ab7200537f5b6672917cdf3b2b7689b0f601f4533598d4c

This is a native bare-metal Android PC image. It is not an emulator and it
is not Samsung One UI.

What ZineROM changed in this image:
- ZineROM PC Experimental boot menu (/boot/grub/grub.cfg and loopback.cfg):
  Live, Installer hint, persistent live, safe graphics, Intel-only fallback,
  diagnostics and hardware probes, recovery and rescue, Windows chainload,
  UEFI firmware settings, Secure Boot help.
- ZineROM Experimental readme and Secure Boot note.
- Nothing else. The kernel, initrd, system image, shim and GRUB stay
  byte-identical to the verified upstream ISO.

Target laptop: Lenovo IdeaPad 330-15IKB (81DE), i5-8250U, UHD 620 +
Radeon 530, 8 GB RAM, internal HDD. Physical laptop test: NOT DONE YET.
No hardware driver is claimed as verified on this laptop.

Install (dedicated partition):
1. In Windows Disk Management, shrink Windows to leave 80-90 GB unallocated
   (dedicated partition for ZineROM). Do not delete the EFI System Partition.
2. Boot this image in UEFI mode (USB stick, DD mode; or Ventoy).
3. Choose "ZineROM PC Experimental Live (Android 17)" or the Installer entry.
4. Open the Installer app. Choose a dedicated Linux partition of 80-90 GB
   (ext4 recommended; an existing ext4/F2FS/Btrfs partition or free space).
   The upstream installer refuses BitLocker, LUKS, LVM, RAID, encrypted and
   live-USB partitions. It shows a confirmation before writing. It installs
   into a folder "lineage" on the chosen partition and keeps Windows files and
   the EFI System Partition. The installed menu title is upstream LineageOS.
5. Reboot and pick the new UEFI entry (or use this ISO's Recovery menu).

Recovery and diagnostics:
- Recovery menu: chainload the installed system (EFI/LineageOS), Windows
  Boot Manager, or open UEFI firmware settings.
- Diagnostics menu: serial console, ADB over network, verbose logs, live
  without KernelSU.
- Installed system: PcDiagnostics app and pc-logs in the install folder.

More documents: README.md, BUILD_STATUS.md, NEXT_TASK.md,
docs/INSTALLATION.md, docs/TESTING.md, HARDWARE_COMPATIBILITY.md,
KNOWN_ISSUES.md, docs/ARCHITECTURE.md.
