# ZineROM PC - Testing Report

Last updated: 2026-12-23 (Experimental / Android 17 branch)

## Verification levels (A-K)

| Level | Meaning | Experimental status |
|---|---|---|
| A | Source verified | **PASS** - pinned ISO SHA-256 and build.prop checked |
| B | Build completed | **PASS** - xorriso remaster completed locally |
| C | ISO generated | **PASS** - `out/ZineROM-PC-Experimental-x86_64.iso` + `.sha256` |
| D | ISO structure validated | **PASS** - 55/55 checks |
| E | UEFI boot verified | **PARTIAL** - QEMU OVMF UEFI boot verified for this ISO (GRUB -> kernel -> Android init); laptop UEFI not tested |
| F | Android userspace started | **PARTIAL** - QEMU TCG reached Android init and zygote preload; desktop not reached |
| G | Desktop successfully displayed | **NOT TESTED** - not reached in 600 s TCG QEMU run |
| H | Physical laptop boot verified | **NOT TESTED** - needs the IdeaPad |
| I | Hardware acceleration verified | **NOT TESTED** - needs the IdeaPad |
| J | Installation verified | **NOT TESTED** - needs real/virtual disk |
| K | Installed system reboot verified | **NOT TESTED** - needs install test |

QEMU is diagnostic only. QEMU results are never physical laptop evidence.
The CI workflow runs a 10-minute advisory QEMU UEFI test; see the CI section
below and `docs/qemu-experimental-result.txt`.

## Experimental - Android 17 base verification (level A), 2026-12-23

- Upstream `lineageos-pc-latest.iso` changed on 2026-12-23. Old Alpha 2
  image: 2,871,074,816 bytes, SHA-256 `2209ed28...1992c7`. New Experimental
  image: 2,872,686,592 bytes, SHA-256
  `cf382f1663ecb2fb4ab7200537f5b6672917cdf3b2b7689b0f601f4533598d4c`.
- Extracted `lineage/system.img` (EROFS, 2,810,707,968 bytes) and read
  `system/build.prop`:
  - `ro.build.version.release=17`, `ro.build.version.sdk=37`
  - `ro.build.version.security_patch=2026-12-01`
  - `ro.build.display.id=CP2A.260605.016 test-keys`
  - `ro.build.fingerprint=LineageOS/lineage_pc_x86_64/pc_x86_64:17/CP2A.260605.016/202612221705:userdebug/test-keys`
  - `ro.product.cpu.abilist=x86_64,x86,arm64-v8a,armeabi-v7a,armeabi`
- Kernel bzImage 20,170,320 bytes; initrd 21,544,458 bytes (microcode cpio +
  gzip cpio with `/init` and static `pc-init`).
- ISO layout: BIOS El Torito `eltorito.img`, UEFI El Torito `efi.img`,
  hybrid MBR + GPT, volume id `LINEAGE_PC`.

## Experimental - ISO build and validation (levels B, C, D)

- `CACHE=/tmp/work/dl bash scripts/build-iso-experimental.sh`:
  - output `out/ZineROM-PC-Experimental-x86_64.iso`
  - size 2,872,770,560 bytes
  - SHA-256 `56f8ff8243ff95c311847271edbc1bbf677eeffe2c5884b3afc3be4c8338d5b4`
- `SYS_ROOT=<extracted new system root> bash scripts/validate-iso-experimental.sh`:
  **55/55 passed**. First run had a validator bug (`${iso_path}` expanded
  under `set -u` in the loopback check and the cleanup trap could not remove
  read-only extracted files). The validator was fixed and re-run; the ISO
  was not changed.
- Checks cover: ISO size and SHA-256; BIOS/UEFI El Torito; hybrid MBR/GPT;
  volume id; required files; Experimental menu entries (Live, Installer,
  persistent, safe graphics, Intel-only fallback, Diagnostics, Recovery,
  Help); installed-system chainload; shim chainload; Windows chainload;
  firmware settings; serial/ADB/KernelSU-off diagnostics; no Auto Install;
  no upstream LineageOS menuentry; every Linux line keeps the upstream
  command line; loopback `iso-scan/filename`; readme/Secure Boot note;
  kernel/initrd/system sizes; x86 bzImage magic; `pc-init` in initrd; EROFS
  magic; build.prop release 17, SDK 37 and pinned fingerprint.

## Experimental - static inspection (not hardware tests)

- `system.img` extracted root size about 4.8 GB; 4,808 kernel modules and
  4,177 firmware files.
- Target-relevant modules found: `i915.ko`, `amdgpu.ko`, `radeon.ko`,
  `snd-hda-intel.ko`, `iwlwifi.ko`, `iwlmvm.ko`, `ath10k_pci.ko`,
  `rtw88_8821ce.ko`, `rtw88_pci.ko`, `r8169.ko`, `elan_i2c.ko`,
  `i2c-hid-acpi.ko`, `btusb.ko`, `bluetooth.ko`.
- Target-relevant firmware found: `i915/kbl_dmc_*`, `i915/kbl_guc_*`,
  `i915/kbl_huc_*`; `amdgpu/polaris12_*`; `intel/iwlwifi/iwlwifi-7265D-29.ucode.xz`,
  `iwlwifi-3160-17.ucode.xz`; `ath10k/QCA9377/hw1.0/firmware-5.bin.xz`;
  `rtw88/rtw8821c_fw.bin.xz`; `rtl_nic/*`; `snd-hda` codec modules.
- `i915`/`amdgpu`/`radeon`/Mesa `iris`/`radeonsi`/minigbm/drm_hwcomposer
  services present. No PS/2 `atkbd`/`psmouse` separate module found
  (expected built-in; verify).
- Upstream installer strings: refuses BitLocker/LUKS/LVM/RAID/encrypted/
  live-USB; confirmation before write; adds partition from free space only
  after confirmation; keeps other partitions and files; boots via
  `EFI/LineageOS`; Windows chainload entry. Data space minimum message: 2 GB.
  No 80-90 GB enforcement found; that is a project rule for the user.
- These are static facts only. They do not prove any driver works on the
  IdeaPad. See `HARDWARE_COMPATIBILITY.md`.

## CI

Workflow `.github/workflows/experimental-a17-iso.yml` ran on
`development/experimental`: **run `51342185211`** (commit `e728d67`, job
`experimental-a17`) completed **success**:

- Download + SHA-256 check of pinned base: success.
- Build remaster: success.
- Structure validation: success (52/52 without `SYS_ROOT`; build.prop checks
  are skipped in CI, so local run with `SYS_ROOT` was 55/55).
- Advisory QEMU UEFI test (600 s, TCG, no KVM): success / BOOT-SIGNAL.
  10 screenshots, 5 distinct frames, serial log contains `ZineROM` 9 times
  and `Booting` 2 times. The serial shows the Experimental GRUB menu and
  `Booting 'ZineROM PC Experimental Live (Android 17)'`.
- `latest.png` (1280x800) shows the Android userspace boot log screen
  `LineageOS for PCs :: booting` at `586.43s` with zygote `preloading` log
  lines. TCG also logs missing activity service registration, audio HAL
  errors and OverlayConfig lines. No kernel panic; desktop not reached.
- Artifacts uploaded: `ZineROM-PC-Experimental-x86_64` (2,542,037,193 bytes)
  and `zinerom-experimental-qemu-evidence` (223,520 bytes).

This confirms the UEFI boot path only in QEMU. It does not verify laptop
boot, GPU acceleration, Wi-Fi, audio, touchpad, suspend or installation.
Details: `docs/qemu-experimental-result.txt`.

## Alpha 2 - archived test record (Android 17, old snapshot)

- Base: 2026-12-21 image, 2,871,074,816 bytes, SHA-256
  `2209ed2820ae0262796259a2e3fcce809b87f3b7c34e57f11a9d7237251992c7`.
- ISO: `ZineROM-PC-Alpha2-A17-x86_64.iso`, 2,871,197,696 bytes, SHA-256
  `9fb72b950c68c112d0ecc8005b05d76e2510d8a71e883ed793c6a32abc184c9a`,
  validation 43/43.
- CI run `51035825100` success (commit `69bec00`), artifact and QEMU
  evidence uploaded.
- QEMU UEFI OVMF (TCG, no KVM) reached GRUB -> Linux 7.2 -> pc-init ->
  Android init -> zygote resource preload in 12 min. Desktop not reached.
  Direct-kernel serial run started Android init, no kernel panic. This is
  QEMU diagnostic only, not laptop evidence.

## Alpha 1 - archived test record (Android 13, Bliss OS)

- ISO 2,344,222,720 bytes, SHA-256
  `c554556511f2ad64e5421f2a59ecfb78c35db58d0c04651e84d0e415f78ee843`,
  validation 39/39, installer tests 40/40 and 53/53, CI run `50912938985`
  success.
- QEMU TCG reached initrd console only; desktop not reached.

## How to reproduce (Experimental)

```bash
source config/base-experimental.env
CACHE=/tmp/work/dl bash scripts/build-iso-experimental.sh
bash scripts/validate-iso-experimental.sh out/ZineROM-PC-Experimental-x86_64.iso
QTIME=600 OUTDIR=out/qemu-experimental \
  bash scripts/test-qemu-a17.sh out/ZineROM-PC-Experimental-x86_64.iso
# direct-kernel diagnostic (needs extracted kernel/initrd in KERNEL/INITRD):
MODE=direct QTIME=360 OUTDIR=out/qemu-experimental \
  bash scripts/test-qemu-a17.sh out/ZineROM-PC-Experimental-x86_64.iso
```
