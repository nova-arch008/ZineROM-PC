# Installation Guide and Design (Alpha 1)

Status: patched installer sources in `overlay/installer/` and
`scripts/patch-installer.py`; safety rules tested with fixtures and static
checks. A complete installation has not been run on real or virtual hardware
yet.

## Target partition rule

ZineROM PC installs only to a **dedicated Linux partition** (ext2/ext3/ext4 or
empty), recommended **80-90 GB**, minimum 32 GB. Windows partitions, EFI System
Partitions and other filesystems are refused.

## Boot menu (GRUB2 UEFI and isolinux BIOS)

1. **ZineROM PC Alpha 1 Live** (default): runs Android from the ISO with a
   RAM-backed data area.
2. **Live (PC Mode)**: adds `PC_MODE=1`.
3. **Live (No Setup Wizard)**: adds `SETUPWIZARD=0`.
4. **Installer (dedicated ext4 partition)**: `INSTALL=1`.
5. **Diagnostics and troubleshooting**: Debug (`DEBUG=2`), `nomodeset`,
   `GRALLOC=gbm`, `drm_minigbm + minigbm`, `drmfb-composer`,
   `hwcomposer.intel`; on GRUB also Reboot, Poweroff, UEFI firmware settings.
6. Existing UEFI OS / Windows chainload entries (GRUB `add_os_if_exists`,
   installer `add_winboot_entry`).

The upstream **Auto Install** and **Auto Update** entries are removed from both
ISO menus and from the installed GRUB template. The installer refuses
`AUTO_INSTALL`.

## Installer flow

1. **UEFI only:** choose the existing ESP. The patched `make_esp` shows its
   details, never formats it, and continues with a warning that only
   `/EFI/ZineROM-PC` and a UEFI boot entry are added.
2. **Choose Partition:** list shows partition, filesystem, label, size and
   disk model. After a choice, `zinerom_guard_device` checks the partition:
   - refuses NTFS, vfat/FAT, exFAT, BitLocker, LUKS, LVM, swap, iso9660 and
     other non-ext filesystems;
   - refuses EFI System Partitions (GPT `C12A7328-...`, MBR `ef`/`EF00`) and
     Microsoft basic data / reserved / recovery types (MBR `07`, `0b`, `0c`,
     `27`; GPT `EBD0A0A2-...`, `DE94BBA4-...`, `E3C9E316-...`);
   - refuses partitions smaller than 32 GB;
   - warns above 128 GB.
   A refused partition is never changed; the menu is shown again.
3. **Typed confirmation:** shows partition, disk, label, type, size and
   requires the exact text `INSTALL` (capital letters). Anything else cancels
   with no change.
4. **Choose filesystem:** only "Do not re-format" and "ext4" are offered. An
   empty partition is formatted ext4. Formatting asks a second time with a
   default-No question.
5. **Install:** copies `kernel`, `initrd.img` and `system.img` (from
   `system.efs`) into `<partition>/android-alpha1/`, creates `data/` or
   `data.img`, installs GRUB2 EFI into `/EFI/ZineROM-PC` on the ESP and adds a
   UEFI boot entry named `ZineROM-PC` with `efibootmgr`. The installed GRUB
   menu keeps Windows chainload entries and has no Auto Install entries.

The userdata partition helper (`make_userdata_part`) uses the same guard and
the same two filesystem choices.

Manual partition creation ("Create/Modify partitions") stays available for
advanced users; it starts `cfdisk`/`cgdisk`. ZineROM does not partition disks
automatically.

## Prepare the laptop (Lenovo IdeaPad 330-15IKB, 81DE)

1. Back up important data. Create a full Windows recovery drive/image first.
2. In Windows Disk Management, shrink the Windows partition to free 80-90 GB
   (not less than 32 GB). Leave the space unallocated; ZineROM does not create
   partitions for you (use a Linux live USB with GParted if you need an ext4
   partition created first).
3. In the Lenovo UEFI setup (F2):
   - disable **Secure Boot** (not supported by the upstream bootloader chain);
   - keep UEFI boot mode;
   - boot the USB drive (created from the ISO with Rufus/Etcher/dd in DD mode).
4. Boot the USB drive, select **ZineROM PC Alpha 1 Live** to check graphics,
   keyboard, touchpad and Wi-Fi before installing.
5. Reboot, select **Installer**, pick the dedicated partition, type `INSTALL`,
   choose ext4 (or "Do not re-format" if it is already ext4), and complete the
   install.
6. On the next boot, choose the `ZineROM-PC` UEFI entry. Windows remains in
   its own partition and UEFI entry.

## Warnings

- The installer erases the selected partition only. Confirm the partition
  size and label in the typed-confirmation screen.
- This is Alpha 1 software. Physical laptop behavior is untested; see
  `HARDWARE_COMPATIBILITY.md` and `KNOWN_ISSUES.md`.

## Tests

`scripts/test-installer.sh` runs fixture tests (40 checks; 53 with
`PATCHED_INSTALL_DIR` against the patched installer extracted from the ISO):
NTFS/FAT/exFAT/BitLocker/LUKS/swap/ESP refused, 20 GB and 31 GB refused,
32/80/85 GB ext4 accepted, 200 GB warning, typed `INSTALL` only, format menus
free of NTFS/FAT/exFAT/f2fs, ESP never formatted, userdata guard, installed
GRUB template cleaned, `EFI_LABEL=ZineROM-PC`.
