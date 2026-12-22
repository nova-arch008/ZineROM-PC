ZineROM PC Alpha 2 - Android 17 x86_64 (remastered live ISO)

Base: LineageOS 24.0 for x86_64 PCs (CapivaOS / device/pc/pc_x86_64),
upstream ISO lineage-pc-combined-20261221-1630.iso, Android 17 (API 37),
Linux 7.2 kernel, Mesa 26 with iris (Intel) and radeon/radv (AMD) drivers.
Upstream ISO SHA-256:
2209ed2820ae0262796259a2e3fcce809b87f3b7c34e57f11a9d7237251992c7

What ZineROM changed in this image:
- ZineROM PC boot menu (GRUB, /boot/grub/grub.cfg): Live, Installer hint,
  persistent live, safe graphics, diagnostics submenu, Windows chainload,
  Secure Boot help.
- ZineROM readme and Secure Boot notes.
- Nothing else. The kernel, initrd, system image, shim and GRUB stay
  byte-identical to the verified upstream ISO.

Install:
1. Boot the image (USB stick, DD mode; or Ventoy).
2. Open the Installer app in the live desktop.
3. Pick a dedicated ext4 partition of 80-90 GB (minimum 32 GB) that you made
   for ZineROM, or the free space tile (the installer makes an ext4 partition
   labeled lineage there after you confirm).
4. The installer keeps Windows partitions and the EFI System Partition, and
   adds a UEFI boot entry. It never erases other partitions automatically.

Target laptop: Lenovo IdeaPad 330-15IKB (81DE), i5-8250U, UHD 620 +
Radeon 530, 8 GB RAM. Physical laptop test: NOT DONE YET.
