# Hardware Compatibility — Lenovo IdeaPad 330-15IKB (81DE)

Last updated: 2026-12-23 (Ultra Stable Edition, Android 17 base)

> **No hardware has been tested on the laptop yet.** Everything below is
> static evidence from the pinned image or upstream general reports. Status
> values are **Untested** until a real laptop run records evidence. QEMU is
> not hardware evidence.

## Target machine

| Item | Value |
|---|---|
| Model | Lenovo IdeaPad 330-15IKB, Machine Type 81DE |
| CPU | Intel Core i5-8250U, 4 cores / 8 threads, Kaby Lake Refresh, x86_64 |
| iGPU | Intel UHD Graphics 620 |
| dGPU | AMD Radeon 530 (chip variant must be confirmed on the unit; some are Polaris 12, some GCN 3.0) |
| RAM | 8 GB DDR4 |
| Storage | Internal HDD |
| Display | 15.6-inch internal panel (resolution depends on unit) |
| Audio | Intel HD Audio with Realtek codec |
| Ethernet | Realtek RTL8111/8168/8411 |
| Wi-Fi / Bluetooth | Varies by unit: Intel 3165, Qualcomm QCA9377, or Realtek RTL8821CE |
| Keyboard / touchpad | PS/2 keyboard; Elan I2C, I2C HID, or PS/2 touchpad |
| Firmware | Lenovo UEFI; Secure Boot supported |

Confirm PCI IDs on the laptop with `lspci -nn`, `lsusb`, and
`cat /proc/bus/input/devices`.

## Base under test

**CapivaOS / LineageOS 24.0 for x86_64 PCs**, upstream build
`lineage-pc-combined-20261223-0927.iso` (2026-12-23), Android 17, Linux
`7.2.15-lineage-pc`, Mesa 26, minigbm, drm_hwcomposer.

Static image contents: 4,808 kernel modules and 4,178 firmware files.
Presence of a module or firmware is **not** proof that the device works.

## Component status

| Component | Static evidence in the pinned image | Laptop status |
|---|---|---|
| CPU i5-8250U | x86_64, SSE4.2/POPCNT supported; Android 17 build | **Untested** |
| UEFI boot | shim + GRUB + signed kernel; UEFI and BIOS El Torito; hybrid MBR/GPT | **Untested on laptop**; QEMU only (see TESTING.md) |
| Intel UHD 620 display | `i915.ko`; Kaby Lake DMC/GuC/HuC firmware; Mesa `iris`; drm_hwcomposer; minigbm Mesa | **Untested** |
| Brightness | DRM backlight path | **Untested** |
| Video decoding | Mesa VA-API / upstream hardware video path | **Untested** |
| AMD Radeon 530 | `amdgpu.ko`, `radeon.ko`; Polaris 12 firmware; Mesa `radeonsi` / `radv` | **Untested**; acceleration and chip variant not confirmed |
| Hybrid graphics | Upstream picks the GPU that drives the screen; idle AMD dGPU may sleep; Intel-only fallback (`amdgpu.modeset=0`) | **Untested** |
| ACPI / power | Linux ACPI, PC Power/Health HAL, `pc-gpu-power.sh` | **Untested** |
| Suspend / resume | `pc-wakeup.sh`, Power HAL, upstream wakeup fixes | **Untested** |
| Thermal safety | Upstream CPU thermal and power handling unchanged | **Untested** |
| Audio | `snd-hda-intel.ko`, HDA codec modules, AIDL audio over ALSA, `pc-audio.sh` | **Untested** |
| Wi-Fi Intel 3165 | `iwlwifi.ko`, `iwlmvm.ko`; `iwlwifi-7265D-29.ucode.xz`, `iwlwifi-3160-17.ucode.xz` | **Untested**; confirm card |
| Wi-Fi QCA9377 | `ath10k_pci.ko`; QCA9377 firmware | **Untested**; confirm card |
| Wi-Fi RTL8821CE | `rtw88_8821ce.ko`, `rtw88_pci.ko`; RTL8821C firmware | **Untested**; confirm card |
| Bluetooth | `btusb.ko`, `bluetooth.ko`, `pc-bt-firmware.sh` | **Untested** |
| Ethernet | `r8169.ko`, `rtl_nic` firmware | **Untested** |
| Keyboard | PS/2 / ACPI input path (PS/2 modules expected built in) | **Untested** |
| Touchpad | `elan_i2c.ko`, `i2c-hid-acpi.ko`; PS/2 `psmouse` expected built in | **Untested** |
| HDD storage | Linux block layer; BFQ scheduler on rotational disks; upstream ext4/F2FS/Btrfs support | **Untested** |
| Noise / lag / stability | Requires real measurement; zram auto (half RAM, zstd) configured | **Untested** |

## Verified / Partial / Untested / Unsupported

**Verified on laptop:** none.

**Partially tested (QEMU only, not laptop):** UEFI boot path (OVMF -> ZineROM
menu -> kernel -> Android init) and Android boot animation in CI run
`51431175572`. Desktop not seen; no laptop hardware tested. See
[TESTING.md](TESTING.md).

**Untested on laptop:** every component in the table above, including
display, GPU acceleration, hybrid GPU behavior, audio, Wi-Fi, Bluetooth,
keyboard, touchpad, HDD, brightness, suspend/resume, thermal behavior, reboot,
shutdown, installation, and 90 GB partition install.

**Unsupported / not guaranteed:**

- Genuine Samsung One UI, Samsung framework, Samsung apps.
- Guaranteed AMD Radeon 530 acceleration or simultaneous dual-GPU use.
- Guaranteed suspend/resume, audio, Wi-Fi, or Bluetooth on this exact unit.
- Automatic 90 GB partition enforcement.
- ZineROM branding in the installed GRUB menu (upstream writes `LineageOS`).

## First laptop test plan

1. Back up data. Create a Windows recovery drive.
2. Prepare **90 GB** unallocated space or a dedicated ext4 partition. Keep
   Windows, recovery partitions and the ESP intact.
3. Write the ISO to USB in DD mode. Verify SHA-256 first.
4. UEFI setup (F2): Secure Boot off, or enroll the upstream key. Boot USB in
   UEFI mode.
5. Boot `ZineROM PC Ultra Stable Live (Android 17)`. If display fails, try
   `Intel UHD 620 only (amdgpu.modeset=0)`, then `safe graphics (nomodeset)`.
6. In live Android (use PcTerminal or ADB):
   `lspci -nn`, `lsusb`, `cat /proc/bus/input/devices`,
   `dmesg | grep -iE "i915|amdgpu|iwlwifi|ath10k|rtw88|snd_hda|elan"`,
   `cat /proc/swaps`, `cat /sys/block/sda/queue/scheduler`.
7. Record results here with date, BIOS version, boot entry and logs. Change a
   status to **Verified** only after a real observation.
8. Test suspend/resume, reboot, shutdown, audio, Wi-Fi, touchpad and video
   playback for level J stability evidence.
