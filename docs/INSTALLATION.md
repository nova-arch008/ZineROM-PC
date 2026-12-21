# Installation Design (Alpha 1)

Status: design plus patched installer sources in `overlay/installer/`.

## Target partition rule

ZineROM PC installs only to a **dedicated Linux partition** (ext4) on the target disk, recommended **80-90 GB**, minimum 32 GB. Windows partitions and boot files are never formatted automatically.

## Boot menu (GRUB2 UEFI and isolinux BIOS)

1. **ZineROM PC - Live** (default): runs Android from the ISO with a RAM-backed data area.
2. **ZineROM PC - Live (PC Mode)**: adds `PC_MODE=1`.
3. **ZineROM PC - Installer**: `INSTALL=1`, starts the patched text installer.
4. **ZineROM PC - Diagnostics**: `DEBUG=2` plus a ZineROM diagnostic script.
5. **Graphics troubleshooting submenu**: upstream fallback entries.
6. **Boot existing OS (Windows/UEFI)** chainload entries.
7. Reboot, poweroff, UEFI firmware settings.

The upstream **Auto Install** and **Auto Update** entries are removed. The installer refuses `AUTO_INSTALL`.

## Installer safety guard

Before any format or install, the patched installer:

1. Prints disk model, partition name, size, filesystem and label.
2. **Refuses** NTFS, FAT/FAT32/FAT16, exFAT, BitLocker, LUKS, LVM, ESP (type EF00 / C12A7328-...) and non-Linux filesystems.
3. **Refuses** partitions smaller than 32 GB. Warns outside 80-90 GB.
4. Shows that only the chosen partition is affected and all data on it is lost.
5. Requires typing `INSTALL` exactly.
6. Offers only "Do not re-format" or "ext4".
7. Keeps the "Create/Modify partitions" path (manual, for example in GParted or a Linux live USB), with an explicit warning.
8. For UEFI installs, keeps the existing ESP and does not format it.
9. Adds a UEFI boot entry named `ZineROM-PC`.
10. Keeps existing Windows chainload entries in the installed GRUB menu.

## Persistent installation layout

The installer writes `<partition>/android-alpha1/` with `kernel`, `initrd.img`, `system.img` (from `system.efs`), `data/` or `data.img`, and installs GRUB2 EFI to the ESP under `/EFI/ZineROM-PC`.

## Tests

`scripts/test-installer.sh` runs fixture tests for the guard (NTFS refused, ESP refused, small partition refused, ext4 target accepted only after typing `INSTALL`).
