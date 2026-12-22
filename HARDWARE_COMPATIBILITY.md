# Hardware Compatibility - Lenovo IdeaPad 330-15IKB (81DE)

Last updated: 2026-12-22 (Alpha 2 / Android 17 base)

> **No hardware has been tested yet.** All status entries below are
> "expected" or "to verify". Physical laptop results will replace them only
> after real tests. QEMU results are not hardware results.

## Target machine

| Item | Value | Source |
|---|---|---|
| Model | Lenovo IdeaPad 330-15IKB, Machine Type 81DE | User requirement |
| Board | LENOVO LNVNB161216 | Community reports for 81DE units |
| BIOS | Lenovo UEFI (e.g. 8TCN61WW / 8TCN58WW reported) | Community reports |
| CPU | Intel Core i5-8250U, 4 cores / 8 threads, Kaby Lake Refresh (SSE4.2) | User requirement |
| iGPU | Intel UHD Graphics 620, PCI `8086:5917` at `00:02.0` | Community reports |
| dGPU | AMD Radeon 530 (2 or 4 GB GDDR5) | User requirement |
| RAM | 8 GB DDR4 | User requirement |
| Storage | Internal HDD, capacity to be detected on device | User requirement |
| Display | 15.6" internal panel, 1366x768 or 1920x1080 depending on unit | Community reports |
| Audio | Intel Sunrise Point-LP HD Audio, PCI `8086:9d71`; Realtek ALC230 / ALC3240 codec | Community reports |
| Ethernet | Realtek RTL8111/8168/8411 | Community reports for 81DE |
| Wi-Fi + Bluetooth | Varies by unit: Intel Dual Band Wireless-AC 3165 + BT, Qualcomm QCA9377, or Realtek RTL8821CE + BT | Lenovo hardware maintenance manual and community reports |
| Keyboard | PS/2 | Community reports |
| Touchpad | Elan I2C precision touchpad or ALPS; varies by unit | Community reports |

PCI IDs and card models marked "community reports" must be confirmed with
`lspci -nn`, `lsusb`, and `cat /proc/bus/input/devices` on the actual laptop.

## Alpha 2 (Android 17 base) - expected vs verified

Base: LineageOS 24.0 for x86_64 PCs, Linux `7.2.15-lineage-pc`, Mesa 26
(`iris`, `radeon`, `radv`, `anv`), minigbm, drm_hwcomposer, AIDL audio over
ALSA, Wi-Fi over nl80211, PC Bluetooth profiles, Power HAL.

| Component | Expected kernel / Android path | Alpha 2 status | Upstream evidence |
|---|---|---|---|
| CPU i5-8250U (SSE4.2, POPCNT) | x86_64 Android 17 | To verify | Required CPU features met; upstream confirms Kaby/Coffee Lake laptops |
| UEFI boot | shim -> GRUB -> signed kernel; ZineROM menu | To verify on laptop (QEMU OVMF: menu + kernel + Android init) | Upstream tested in QEMU and many UEFI laptops |
| Legacy BIOS boot | El Torito GRUB + hybrid MBR | To verify | Upstream supports |
| Intel UHD 620 display | `i915` + Mesa `iris` + minigbm/drm_hwcomposer | To verify | Dell Latitude 7490 and HP Pavilion x360 (UHD 620): boot, display confirmed |
| AMD Radeon 530 | `amdgpu` (GCN) + Mesa `radeon`/`radv` | To verify; internal panel expected on Intel iGPU | Upstream recommends AMD GCN (HD 7000+); hybrid not guaranteed |
| ACPI / power / battery | Linux ACPI + upstream Power/Health HAL | To verify | Upstream reports battery and power generally working |
| Suspend / resume | S3 or s2idle | To verify | Upstream: varies by laptop |
| Audio (ALC230/3240) | `snd_hda_intel`, AIDL audio over ALSA | To verify | Upstream: sound works on several Intel laptops |
| Wi-Fi | `iwlwifi` (3165), `ath10k` (QCA9377) or `rtw88` (RTL8821CE) | To verify after card is identified | Upstream: varies; some laptops fail |
| Bluetooth | `btusb` / card-specific | To verify | Upstream: varies |
| Ethernet | `r8169` | To verify | Upstream: works on Realtek laptops |
| Internal keyboard | `atkbd` / i8042 | To verify | Upstream: works |
| Touchpad | `elan_i2c` or `psmouse` (ALPS) | To verify | Upstream: varies; Elan I2C reported working on several laptops |
| Display brightness | DRM backlight | To verify | Upstream: supported |
| Card reader / webcam | `rtsx_pci` / `uvcvideo` | To verify | Upstream: USB cameras supported |

Alpha 1 (Bliss OS / Android 13) matrix is kept in git history; that base is
no longer the primary target.

## Compatibility rules for this project

1. Use existing Linux kernel drivers and Android HALs from the upstream base.
   ZineROM PC does not invent drivers.
2. Do not claim a device works until it is tested on the physical laptop.
3. Add a compatibility patch only when a concrete failure is observed and the
   fix is technically justified.
4. Record every hardware test result here with date, BIOS version, kernel
   command line and observed output. Check `metadata/pc-logs/boot-1/` in the
   install folder and the diagnostic entries in the ZineROM boot menu.

## Diagnostic plan for the first laptop boot

1. UEFI setup (F2): Secure Boot off, boot the USB stick (DD mode) in UEFI.
2. Choose `ZineROM PC Alpha 2 Live (Android 17)`. If the screen stays black,
   reboot and choose `ZineROM PC Live - safe graphics (nomodeset)`.
3. In the live system run as root (adb or Terminal):
   `lspci -nn`, `lsusb`, `cat /proc/bus/input/devices`,
   `dmesg | grep -iE "i915|amdgpu|iwlwifi|ath10k|rtw88|snd_hda|elan"`.
4. Record results in this file.
