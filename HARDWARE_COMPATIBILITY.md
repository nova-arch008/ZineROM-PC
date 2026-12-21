# Hardware Compatibility - Lenovo IdeaPad 330-15IKB (81DE)

Last updated: 2026-12-21

> **No physical hardware has been tested yet.** All status entries below are
> "expected" or "to verify". Physical laptop results will replace them only
> after real tests. QEMU results are not hardware results.

## Target machine

| Item | Value | Source |
|---|---|---|
| Model | Lenovo IdeaPad 330-15IKB, Machine Type 81DE | User requirement |
| Board | LENOVO LNVNB161216 | Community reports for 81DE units |
| BIOS | Lenovo UEFI (e.g. 8TCN61WW / 8TCN58WW reported) | Community reports |
| CPU | Intel Core i5-8250U, 4 cores / 8 threads, Kaby Lake Refresh | User requirement |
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

## Compatibility matrix (expected vs verified)

| Component | Expected kernel / Android path | Alpha 1 status |
|---|---|---|
| CPU (i5-8250U) | Linux x86_64 scheduler, intel_pstate, acpi-cpufreq | To verify |
| UEFI boot | Upstream GRUB2 EFI (`BOOTx64.EFI`) + ZineROM boot menu | To verify on laptop. QEMU OVMF reached GRUB + kernel + initrd (not hardware) |
| Legacy BIOS boot | Upstream isolinux | To verify |
| Intel UHD 620 | `i915` kernel driver, Mesa `iris`, minigbm gralloc / drm composer | To verify |
| AMD Radeon 530 | `amdgpu` kernel driver, Mesa RADV (hybrid graphics) | To verify; may stay unused for internal display |
| ACPI / power | Linux ACPI, `acpi-cpufreq`/`intel_pstate`, battery ACPI | To verify |
| Suspend / resume | Linux `s2idle` / ACPI S3 | To verify; often incomplete on Android-x86 |
| Audio | `snd_hda_intel`, Android x86 audio HAL | To verify; may need `snd-intel-dspcfg.dsp_driver=1` or `AUDIO_PRIMARY=x86` |
| Wi-Fi | Upstream `iwlwifi` (Intel 3165), `ath10k` (QCA9377), or `rtw88` (RTL8821CE) | To verify after card is identified |
| Bluetooth | `btusb` / `btintel` / `rtw88_bt` depending on card | To verify |
| Ethernet | `r8169` | To verify |
| Internal keyboard | `atkbd` / i8042 | To verify |
| Touchpad | `elan_i2c` or `psmouse` (ALPS) | To verify |
| Display resolution | DRM/KMS native panel resolution | To verify |
| Card reader | `rtsx_pci` | To verify |
| Webcam | `uvcvideo` | To verify |

## Compatibility rules for this project

1. Use existing Linux kernel drivers and existing Android HALs from the
   upstream base. ZineROM PC does not invent drivers.
2. Do not claim a device works until it is tested on the physical laptop.
3. Add a compatibility patch only when a concrete failure is observed and the
   fix is technically justified.
4. Record every hardware test result in this file with date, BIOS version,
   kernel command line and observed output.

## Known upstream kernel details

- Bliss OS 16.9.7 ships Linux `6.1.112-gloria-xanmod1`.
- The upstream initrd loads modules through its `0-auto-detect` script and
  `modules.alias`.
- Upstream Bliss documentation lists Intel iGPUs (Mesa iris / minigbm) and
  AMD GPUs (amdgpu / RADV) as generally working with default settings. See
  <https://blissos.github.io/Documentation/configuration/display-graphics/intel/>
  and <https://blissos.github.io/Documentation/configuration/display-graphics/amd-radeon/>.
