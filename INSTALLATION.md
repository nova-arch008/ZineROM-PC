# ZineROM PC Ultra Stable Edition — Installation Guide

Last updated: 2026-12-23

Target: **Lenovo IdeaPad 330-15IKB (Machine Type 81DE)**  
CPU: Intel Core i5-8250U · GPU: Intel UHD Graphics 620 + AMD Radeon 530 · RAM: 8 GB · Storage: HDD  
Target install partition: **dedicated 90 GB HDD partition**  
ISO: `ZineROM-PC-UltraStable-x86_64.iso`  
Base: LineageOS 24.0 for x86_64 PCs (CapivaOS, Android 17), upstream build
`lineage-pc-combined-20261223-0927.iso`

> This guide was written from static inspection and upstream documentation.
> The installer has **not** been run on a real or virtual disk by ZineROM yet
> (levels H and I untested). The live ISO has **not** been tested on the
> laptop yet. Back up your data first.

## 1. Before you start

1. Back up important files. Create a Windows recovery drive.
2. Keep Windows recovery and BitLocker recovery keys available.
3. Check free space on the HDD. Leave enough space for Windows and your files.
   You need **90 GB** for the dedicated ZineROM partition.
4. Prepare an 8 GB or larger USB stick. Writing the ISO erases the stick.
5. Verify the ISO checksum before you write the stick:

```bash
sha256sum -c ZineROM-PC-UltraStable-x86_64.iso.sha256
```

Local build SHA-256:
`2a8a9f17071b870a3e245b571d210f2cc47448471ff831c3028567c33cd20948`

## 2. Prepare the dedicated 90 GB partition

Use one of these methods:

- **Windows Disk Management:** shrink Windows to leave **90 GB of unallocated
  space** on the HDD. Do not delete the EFI System Partition (ESP), Windows
  partitions, or recovery partitions.
- **Linux tool on a separate live system:** create one ext4 partition of
  **90 GB** in unallocated space. Keep the partition table intact.

Rules:

- Do not delete or format the ESP.
- Do not delete or format Windows, recovery, or personal partitions.
- Do not convert the disk to another partition style.
- The upstream installer **does not enforce 90 GB**. It accepts a Linux
  partition with enough free space. Selecting the correct 90 GB target is your
  responsibility.
- The installer can create a partition from free space. Confirm only if the
  size and disk match your planned 90 GB space.

## 3. UEFI setup and USB boot

1. Write the ISO to the USB stick in **DD disk-image mode** (Rufus DD mode,
   balenaEtcher, `dd`) or use Ventoy.
2. Start the laptop and press **F2** for Lenovo UEFI setup.
3. Set boot mode to **UEFI**. Keep the existing boot entries.
4. **Secure Boot:** either turn Secure Boot **off**, or keep it on and enroll
   the upstream key with MokManager:
   - Blue MokManager screen -> Enter -> any key.
   - `Enroll key from disk` -> `LINEAGE_PC` ->
     `ENROLL_THIS_KEY_IN_MOKMANAGER.der`.
   - `Continue` -> `Yes` -> `Reboot`.
   - The ISO uses the upstream signing key. ZineROM does not own that key.
5. Boot the USB stick in UEFI mode (F12 boot menu on Lenovo).

## 4. Boot menu

The ZineROM Ultra Stable menu has a 10-second timeout:

- **ZineROM PC Ultra Stable Live (Android 17)** — recommended default. Keeps
  the exact upstream kernel command line.
- **ZineROM PC Ultra Stable Installer** — same live system; open the Installer
  app on the desktop.
- **persistent on USB** — keeps data on the USB stick (`pc.persist=1`).
- **Intel UHD 620 only (Radeon off: amdgpu.modeset=0)** — use only if the
  normal hybrid graphics path shows a black screen or instability.
- **safe graphics (nomodeset)** — basic display fallback.
- **Diagnostics and hardware probes** — serial console, ADB over network,
  verbose logs, live without KernelSU, firmware settings, reboot, power off.
- **Recovery and rescue** — boot installed system, boot installed system with
  shim, Windows Boot Manager, firmware settings, reboot, power off.
- **Help** — readme and Secure Boot note.

First start on the laptop:

1. Select the default Live entry.
2. Check that the desktop appears, the keyboard works and the mouse/touchpad
   works.
3. Do **not** open the installer until you have checked the desktop and backed
   up data.
4. If the screen is black, reboot and try the **Intel UHD 620 only** entry,
   then **safe graphics**.

## 5. Install to the dedicated 90 GB partition

1. On the live desktop, open the **Installer** app.
2. Select the dedicated **90 GB partition** or the **free space** tile:
   - The installer lists partitions, types and free space.
   - It refuses BitLocker, LUKS, LVM, RAID, encrypted, ISO and live-USB
     targets.
   - If you choose free space, it asks before creating a partition. Confirm
     only for the planned 90 GB space on the HDD.
   - Do **not** confirm whole-disk erase. If the installer says the disk is
     empty and offers to format it, stop and check you selected the right
     disk.
3. Read the confirmation screen. **Nothing is written until you press
   Install.** Check the disk, partition and size.
4. Press Install. Keep the laptop connected to power. Do not remove the USB
   stick while the installer runs.
5. The installer copies the system into a folder `lineage/` on the chosen
   partition. It writes boot files to `EFI/LineageOS` on the existing ESP and
   adds a UEFI boot entry and a Windows chainload entry.
6. Wait for the "Installed. Restart to start using it." message.

What the installer does:

- Keeps Windows partitions and files.
- Keeps the ESP and does not format it.
- Adds UEFI boot files in `EFI/LineageOS` and a BIOS GRUB entry if applicable.
- Adds a Windows chainload entry to the installed GRUB menu.
- Keeps other partitions.

What the installer does **not** do:

- It does not delete, shrink, or move Windows or recovery partitions.
- It does not format the whole HDD when you choose a partition.
- It does not enforce the 90 GB size.
- It does not replace the installed menu title: it writes upstream
  `LineageOS`, not ZineROM.
- It does not add Samsung One UI components.

## 6. First boot of the installed system

1. Remove the USB stick.
2. Reboot and select the new UEFI boot entry (title `LineageOS`) or leave the
   boot order unchanged if it is first.
3. If needed, boot the ISO again and use **Recovery and rescue -> Boot
   installed system (EFI/LineageOS)** or **with shim**.
4. Check Android setup, desktop, keyboard, touchpad, display, audio, Wi-Fi and
   sleep/wake. Record real results in [HARDWARE_COMPATIBILITY.md](HARDWARE_COMPATIBILITY.md)
   and [TESTING.md](TESTING.md).

## 7. Reboot, shutdown, recovery

- Installed GRUB menu: upstream entries include the installed system, safe
  graphics, previous system fallback, Windows, and UEFI firmware settings.
- ISO Recovery menu: chainloads the installed system, shim, Windows Boot
  Manager, or UEFI firmware settings.
- Windows remains available from the Windows Boot Manager entry. If the
  boot order changes, use F12 to select Windows Boot Manager.
- Do not use "erase disk" options to fix boot problems. Repair the boot entry
  instead.

## 8. After installation: what to test

On the laptop, collect evidence:

```bash
lspci -nn
lsusb
cat /proc/bus/input/devices
dmesg | grep -iE "i915|amdgpu|iwlwifi|ath10k|rtw88|snd_hda|elan"
cat /proc/swaps
cat /sys/block/sda/queue/scheduler
```

Check and record:

- UHD 620 display, brightness, video playback.
- Radeon 530 behavior (normal entry and `amdgpu.modeset=0` entry).
- Audio speakers and headphones.
- Wi-Fi card model and connection; Bluetooth.
- Keyboard, touchpad, external mouse.
- Suspend/resume, reboot, shutdown.
- zram swap active (about half of RAM by default).
- HDD scheduler is BFQ.

## 9. Current installation verification status

| Level | Item | Status |
|---|---|---|
| H | Installation verified | **NOT TESTED** — no real/virtual disk run yet |
| I | Installed system boot verified | **NOT TESTED** |
| J | Stability testing completed | **NOT TESTED** |

The installer behavior above comes from static inspection of `PcInstaller`,
`pc-installd` and upstream documentation. Static inspection is not a runtime
test.

## 10. Archived guides

- Experimental Android 17 guide: preserved in git history on branch
  `development/experimental` (file `docs/INSTALLATION.md`).
- Alpha 2 / Alpha 1 guides: preserved on branch `development/alpha-1`.
