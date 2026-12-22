# Installation Guide - ZineROM PC

Last updated: 2026-12-22 (Alpha 2 / Android 17 base)

## Alpha 2 (Android 17) - install with the Installer app

Alpha 2 is built on LineageOS 24.0 for x86_64 PCs (Android 17). The installer
is the upstream `PcInstaller` app inside the live desktop plus the
`pc-installd` root service. It installs into a folder `lineage/` on a
partition that already exists (or on free space after you confirm).

### Prepare the laptop (Lenovo IdeaPad 330-15IKB, 81DE)

1. Back up important data; create a Windows recovery drive first.
2. In Windows Disk Management, shrink Windows to leave **80-90 GB
   unallocated** (minimum 32 GB). Do not delete the EFI System Partition.
3. In the Lenovo UEFI setup (F2): turn **Secure Boot off** (or plan to
   enroll the upstream key in MokManager, see `SECURE_BOOT.txt`), keep UEFI
   mode. Save and exit.
4. Write `ZineROM-PC-Alpha2-A17-x86_64.iso` to an 8 GB or larger USB stick as
   a disk image (Rufus DD mode, balenaEtcher, `dd`). Ventoy also works.
   Verify SHA-256 first (`.sha256` file next to the ISO).

### Install

1. Boot the stick. GRUB shows the ZineROM menu (8 s timeout). Choose
   **ZineROM PC Alpha 2 Live (Android 17)**.
2. In the live desktop, open the **Installer** app.
3. Choose the dedicated partition or the **Free space** tile:
   - the installer asks "Create a partition for LineageOS?" and names the
     size and disk; it then creates an ext4 partition labeled `lineage`.
   - It refuses BitLocker, LUKS, LVM, RAID, swap, ISO 9660, unknown
     partitions and the live stick itself.
   - It never repartitions a disk that has data; an empty disk is offered
     only after a named confirmation.
4. Confirm the install. The app shows progress (prepare, kernel, system,
   data, boot, finish). The system image is about 2.8 GB; leave at least
   about 10 GB free.
5. On UEFI the installer writes shim, MokManager and GRUB into
   `EFI/LineageOS` on the existing ESP, adds a UEFI boot entry (title
   `LineageOS`), and writes GRUB for BIOS too. It keeps Windows partitions
   and Windows boot entries. `EFI/BOOT` is touched only when it is empty or
   already ours.
6. Reboot and pick the new UEFI entry. The installed system boots from
   `<partition>/lineage/`.

### What the installer does NOT do

- It does not delete, shrink or move Windows or recovery partitions.
- It does not format the EFI System Partition.
- It does not erase the whole disk without a separate, named confirmation
  for an empty disk.
- It installs its own GRUB menu titled `LineageOS` (upstream). ZineROM boot
  branding is in the live ISO menu.

Status: the installer is tested by the upstream project (unit tests, QEMU
GRUB tests, user reports on real laptops). ZineROM has **not** run it on a
real or virtual disk yet (levels F and G are untested).

---

## Alpha 1 (Android 13, Bliss OS) - archived

The Alpha 1 installer is the patched upstream `1-install` shell script in the
Alpha 1 ISO; its docs and safety rules are kept in git history and in
`overlay/installer/zinerom-lib.sh`, `scripts/patch-installer.py` and
`scripts/test-installer.sh`. Alpha 1 is no longer the primary target.
