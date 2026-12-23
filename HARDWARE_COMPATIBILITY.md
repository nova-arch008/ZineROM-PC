# Hardware Compatibility - Lenovo IdeaPad 330-15IKB (81DE)

Last updated: 2026-12-23 (Experimental Android 17 base)

> **No hardware has been tested yet.** All status entries below are static
> evidence, "expected" or "to verify". Only physical laptop results can
> change them to "verified". QEMU is not hardware evidence.

## Target machine

| Item | Value | Source |
|---|---|---|
| Model | Lenovo IdeaPad 330-15IKB, Machine Type 81DE | User requirement |
| Board | LENOVO LNVNB161216 | Community reports for 81DE units |
| BIOS | Lenovo UEFI (e.g. 8TCN61WW / 8TCN58WW reported) | Community reports |
| CPU | Intel Core i5-8250U, 4 cores / 8 threads, Kaby Lake Refresh (SSE4.2) | User requirement |
| iGPU | Intel UHD Graphics 620, PCI `8086:5917` at `00:02.0` | Community reports |
| dGPU | AMD Radeon 530 (Polaris 12, 2 or 4 GB GDDR5) | User requirement / community reports |
| RAM | 8 GB DDR4 | User requirement |
| Storage | Internal HDD, capacity to be detected on device | User requirement |
| Display | 15.6" internal panel, 1366x768 or 1920x1080 depending on unit | Community reports |
| Audio | Intel Sunrise Point-LP HD Audio, PCI `8086:9d71`; Realtek ALC230 / ALC3240 codec | Community reports |
| Ethernet | Realtek RTL8111/8168/8411 | Community reports for 81DE |
| Wi-Fi + Bluetooth | Varies by unit: Intel Dual Band Wireless-AC 3165 + BT, Qualcomm QCA9377, or Realtek RTL8821CE + BT | Lenovo hardware maintenance manual and community reports |
| Keyboard | PS/2 | Community reports |
| Touchpad | Elan I2C precision touchpad or ALPS; varies by unit | Community reports |

Confirm PCI IDs and input devices on the laptop with `lspci -nn`, `lsusb`
and `cat /proc/bus/input/devices`.

## Experimental base (Android 17) - static evidence and status

Base: LineageOS 24.0 for x86_64 PCs snapshot 2026-12-22, Linux 7.2 kernel,
Mesa 26.3.6 (iris, radeon/radeonsi, radv), minigbm, drm_hwcomposer.
Inspected files in `system.img`: 4,808 kernel modules, 4,177 firmware files.
Presence of a module or firmware is **not** proof that the device works.

| Component | Static evidence in the pinned image | Laptop status |
|---|---|---|
| CPU i5-8250U | x86_64 Android 17; base requires SSE4.2/POPCNT | To verify on laptop |
| UEFI boot | shim + GRUB + signed kernel; El Torito UEFI + BIOS | To verify (QEMU advisory only) |
| Intel UHD 620 display | `i915.ko`; `i915/kbl_guc_*`, `i915/kbl_huc_*`, `i915/kbl_dmc_*` firmware; Mesa `iris`; `drm_hwcomposer` | To verify |
| AMD Radeon 530 | `amdgpu.ko`, `radeon.ko`; `amdgpu/polaris12_*` firmware; Mesa `radeonsi`/`radv` | To verify; Intel iGPU is expected to drive the internal panel |
| Hybrid GPU / power | `pc-gpu-power.sh` in `init.pc.rc`; `amdgpu.modeset=0` boot fallback | To verify |
| ACPI / battery / power | Linux ACPI + PC Power/Health HAL; `pc-wakeup.sh` | To verify |
| Suspend / resume | `pc-wakeup.sh`, `mem_sleep` property | To verify |
| Audio | `snd-hda-intel.ko`, HDA codec modules; `pc-audio.sh`; AIDL audio over ALSA | To verify |
| Wi-Fi (Intel 3165) | `iwlwifi.ko`, `iwlmvm.ko`; `intel/iwlwifi/iwlwifi-7265D-29.ucode.xz`, `iwlwifi-3160-17.ucode.xz` | To verify after card identification |
| Wi-Fi (QCA9377) | `ath10k_pci.ko`; `ath10k/QCA9377/hw1.0/firmware-5.bin.xz`, `board.bin.xz` | To verify after card identification |
| Wi-Fi (RTL8821CE) | `rtw88_8821ce.ko`, `rtw88_pci.ko`; `rtw88/rtw8821c_fw.bin.xz` | To verify after card identification |
| Bluetooth | `btusb.ko`, `bluetooth.ko`; `pc-bt-firmware.sh` | To verify |
| Ethernet | `r8169.ko`; `rtl_nic/*` firmware | To verify |
| Keyboard | ACPI / PS/2 input path; no separate `atkbd.ko` found in modules (expected built-in) | To verify |
| Touchpad | `elan_i2c.ko`, `i2c-hid-acpi.ko`; PS/2 `psmouse` not a separate module (expected built-in) | To verify |
| HDD storage | Linux block layer; upstream installer supports ext4/F2FS/Btrfs partitions | To verify |
| Card reader / webcam | `rtsx_pci` / `uvcvideo` expected by upstream | To verify |
| Display brightness | DRM backlight | To verify |

Alpha 2 (old snapshot) and Alpha 1 (Bliss OS) compatibility records are kept
in git history. Alpha 2 had the same "no laptop test" status.

## First laptop test plan

1. Back up data. In Windows Disk Management, create 80-90 GB unallocated
   space or a dedicated ext4 partition. Do not delete the ESP.
2. UEFI setup (F2): Secure Boot off first (or enroll the upstream key), boot
   the USB stick in UEFI mode (DD mode).
3. Choose `ZineROM PC Experimental Live (Android 17)`.
   If display fails, reboot and choose `safe graphics (nomodeset)` or
   `Intel UHD 620 only (amdgpu.modeset=0)`.
4. In the live system, run as root (adb or PcTerminal):
   `lspci -nn`, `lsusb`, `cat /proc/bus/input/devices`,
   `dmesg | grep -iE "i915|amdgpu|iwlwifi|ath10k|rtw88|snd_hda|elan"`.
5. Record results here with date, BIOS version, kernel command line and
   observed output. Check `metadata/pc-logs/` in the install folder or
   PcDiagnostics > Logs.
6. Only after real results, change status from "To verify" to "Verified".
