# Installation Guide - ZineROM PC

Last updated: 2026-12-23 (Experimental / Android 17 branch)

## Experimental ISO: `ZineROM-PC-Experimental-x86_64.iso`

Base: LineageOS 24.0 for x86_64 PCs (CapivaOS, Android 17), snapshot
2026-12-22. Installer: upstream `PcInstaller` app plus root service
`pc-installd`. The installer puts the system in a folder `lineage/` on a
partition you choose (existing or new from free space).

### Before you start

1. Back up important data. Create a Windows recovery drive first.
2. In Windows Disk Management, shrink Windows to leave **80-90 GB
   unallocated** for ZineROM (minimum 32 GB in project rules; the upstream
   installer does not enforce 80-90 GB). Do not delete the EFI System
   Partition (ESP).
3. In Lenovo UEFI setup (F2): turn **Secure Boot off** (or enroll the
   upstream key in MokManager, see `SECURE_BOOT.txt`). Keep UEFI mode.
4. Write `ZineROM-PC-Experimental-x86_64.iso` to an 8 GB or larger USB stick
   as a disk image (Rufus DD mode, balenaEtcher, `dd`). Ventoy also works.
   Verify SHA-256 first (`.sha256` file next to the ISO).
5. Verify the ISO hash matches `56f8ff8243ff95c311847271edbc1bbf677eeffe2c5884b3afc3be4c8338d5b4`.

### Boot and install

1. Boot the stick in UEFI mode. GRUB shows the ZineROM Experimental menu
   (10 s timeout). Choose **ZineROM PC Experimental Live (Android 17)** or
   the Installer entry.
   If the display is black, reboot and choose **safe graphics (nomodeset)**.
   If the Radeon 530 causes trouble, choose **Intel UHD 620 only
   (amdgpu.modeset=0)**.
2. In the live desktop, open the **Installer** app.
3. Choose the dedicated partition or the **Free space** tile:
   - The installer can create a partition for LineageOS from free space. It
     asks first and shows the size and disk. Confirm only if it is the
     dedicated 80-90 GB space on the HDD.
   - It refuses BitLocker, LUKS, LVM, RAID, swap, ISO, encrypted and
     live-USB partitions.
   - It shows what will happen. Nothing is written until you press Install.
   - For an empty disk it asks to erase the whole disk; do **not** confirm
     this on the Windows disk.
4. Press Install and confirm. The app shows progress (prepare, system,
   data, boot, finish). The system image is about 2.8 GB; leave about 10 GB
   free on the partition.
5. On UEFI the installer writes shim, MokManager and GRUB into
   `EFI/LineageOS` on the existing ESP, adds a UEFI boot entry (title
   `LineageOS`), and writes GRUB for BIOS. It keeps Windows partitions and
   Windows boot entries; it does not format the ESP. The installed GRUB menu
   has a Windows chainload entry.
6. Reboot and pick the new UEFI entry, or boot this ISO again and use
   **Recovery and rescue -> Boot installed system (EFI/LineageOS)**.

### Recovery and diagnostics on the ISO

- **Recovery and rescue:** boot installed system (`EFI/LineageOS/grubx64.efi`),
  boot installed system with shim, Windows Boot Manager, UEFI firmware
  settings, reboot, power off.
- **Diagnostics and hardware probes:** serial console + kernel log (ttyS0),
  ADB over network (TCP 5555), verbose kernel log + ADB, live without
  KernelSU, verbose screen log.
- **Help:** read `ZINEROM_README.TXT` and `SECURE_BOOT.txt`.

### What the installer does not do

- It does not delete, shrink or move Windows or recovery partitions.
- It does not format the ESP.
- It does not change or enforce an 80-90 GB partition size; prepare it.
- It does not brand the installed GRUB menu: the installed menu title is
  upstream `LineageOS` (written by `pc-installd`).
- It does not add Samsung One UI components. This is not One UI.

Status: the installer is tested by upstream, but ZineROM has **not** run it
on a real or virtual disk yet (levels J and K untested). Physical laptop
boot is also untested (levels H and I).

---

## Alpha 2 (Android 17, old snapshot) - archived

Alpha 2 is preserved on `development/alpha-1` with `config/base-a17.env`.
It uses the 2026-12-21 upstream snapshot (SHA-256 `2209ed28...1992c7`). The
upstream `latest` URL now serves a newer image, so exact Alpha 2 rebuilds
need an archived copy of the old ISO. Alpha 2 docs remain in git history.

## Alpha 1 (Android 13, Bliss OS) - archived

The Alpha 1 installer is the patched upstream `1-install` shell script in the
Alpha 1 ISO. Its docs and safety rules stay in git history and in
`overlay/installer/zinerom-lib.sh`, `scripts/patch-installer.py` and
`scripts/test-installer.sh`.
