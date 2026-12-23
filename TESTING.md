# ZineROM PC Ultra Stable Edition — Testing Report

Last updated: 2026-12-23  
Branch: `development/stable-edition`  
ISO: `out/ZineROM-PC-UltraStable-x86_64.iso` (local)  
Base: CapivaOS / LineageOS 24.0 PC, `lineage-pc-combined-20261223-0927.iso`

## Verification levels

| Level | Meaning | Status | Evidence |
|---|---|---|---|
| A | Build successful | **PASS** (local + CI) | Base size + SHA-256 verified; xorriso remaster completed in run `51431175572` |
| B | ISO generated | **PASS** (local + CI) | Local ISO 2,872,836,096 bytes; `.sha256` matches; CI artifact uploaded |
| C | ISO validated | **PASS** (local + CI) | 61/61 checks; static audit 48/48; `fsck.erofs` passed |
| D | UEFI boot verified | **PASS (QEMU diagnostic only)** | CI QEMU OVMF: ZineROM menu -> kernel -> Android init -> boot animation; **laptop UEFI not tested** |
| E | Android userspace verified | **PARTIAL (QEMU diagnostic only)** | Android boot animation reached; desktop not observed in 900 s TCG; **laptop untested** |
| F | Desktop verified | **NOT VERIFIED** | Not reached in the 900 s TCG QEMU run |
| G | Hardware drivers verified | **NOT TESTED** | Needs physical laptop |
| H | Installation verified | **NOT TESTED** | Needs real or virtual disk test |
| I | Installed system boot verified | **NOT TESTED** | Needs installed-system test |
| J | Stability testing completed | **NOT TESTED** | Needs long-run laptop testing |

QEMU is diagnostic only. QEMU results are never physical laptop evidence.
The CI QEMU run uses software emulation (TCG) because the runner has no KVM.

## Local build and validation (2026-12-23)

Base verification:

- Upstream ISO: `lineage-pc-combined-20261223-0927.iso`
- Size: 2,872,739,840 bytes
- SHA-256: `d71adf7cd67b90939984bf305477c568cea490c138b4c493253e4c611f3df9fd`
- `system/build.prop`:
  - `ro.build.version.release=17`, `ro.build.version.sdk=37`
  - `ro.build.version.security_patch=2026-12-01`
  - `ro.build.fingerprint=LineageOS/lineage_pc_x86_64/pc_x86_64:17/CP2A.260605.016/202612230927:userdebug/test-keys`
  - `ro.build.date.utc=1798039653`
- Kernel `7.2.15-lineage-pc`, bzImage 20,170,320 bytes
- initrd 21,544,460 bytes
- `system.img` EROFS 2,810,761,216 bytes; 4,808 kernel modules; 4,178 firmware files

Build output:

- ISO: `out/ZineROM-PC-UltraStable-x86_64.iso`
- Size: 2,872,836,096 bytes
- SHA-256: `2a8a9f17071b870a3e245b571d210f2cc47448471ff831c3028567c33cd20948`
- Build command: `CACHE=/tmp/work/dl XORRISO=/tmp/tools/xorriso bash scripts/build-iso-stable.sh`

Validation (`scripts/validate-iso-stable.sh`): **61 passed, 0 failed**

Checks include:

- ISO size, SHA-256 file, hash match
- El Torito BIOS and UEFI boot images, hybrid protective MBR + GPT, volume ID
- Required files: GRUB configs, kernels, initrd, `system.img`, shim, GRUB,
  MokManager, Secure Boot key, readme
- Menu entries: default Live, Installer, persistent, Intel UHD 620 only
  (`amdgpu.modeset=0`), safe graphics (`nomodeset`), Diagnostics, Recovery,
  Help, installed-system chainload, shim chainload, Windows chainload,
  firmware settings, serial, ADB, KernelSU-off
- No Auto Install entry; no upstream `LineageOS` menu title; every Linux line
  keeps `pc.src=lineage pc.live=1 pc.id=live`; default entry keeps the exact
  upstream command line
- Loopback config has `iso-scan/filename=${iso_path}` on every Linux line
- Kernel and initrd pinned sizes; x86 bzImage magic; `pc-init` inside initrd
- `system.img` pinned size, EROFS magic, and **`fsck.erofs` integrity check**
- `build.prop` release 17, SDK 37, security patch 2026-12-01, pinned
  fingerprint; PcInstaller APK and `pc-installd` present

## Static audit (`scripts/test-stable-static.sh`)

Static evidence only. Run with `SYS_ROOT=work/sysroot`. Local and CI result:
**48 passed, 0 failed**. Report is recorded in `out/stable-static-report.txt`.

| Test area | Result | Notes |
|---|---|---|
| Installer safety (static) | **PASS (static)** | Strings in `PcInstaller.apk` and `pc-installd`: BitLocker, LUKS/encrypted, LVM, RAID refusal; confirmation before write; files not erased; Windows/EFI boot handling; live-USB target refusal. Not executed on disk. |
| 90 GB target rule | **PASS (documentation)** | README and INSTALLATION.md require a dedicated 90 GB partition; upstream installer does not enforce it. |
| Memory / zram (static) | **PASS (static)** | `init.pc.tuning.rc`: zram auto = half RAM, zstd; `fstab.zram.auto/25/50`; no swap read-ahead; BFQ on rotational HDD; no overclock/undervolt settings. Memory use not measured. |
| Kernel modules (static) | **PASS (static)** | `i915`, `amdgpu`, `radeon`, `snd-hda-intel`, `iwlwifi`, `iwlmvm`, `ath10k_pci`, `rtw88_8821ce`, `r8169`, `elan_i2c`, `i2c-hid-acpi`, `btusb` present |
| Firmware (static) | **PASS (static)** | Kaby Lake i915 DMC/GuC/HuC, Polaris 12 amdgpu, Intel 7265D/3160 Wi-Fi, QCA9377, RTL8821C present |
| Graphics stack (static) | **PASS (static)** | drm_hwcomposer init, minigbm Mesa allocator init, `libGLESv2_mesa.so`, Mesa EGL libs present. Not initialized on laptop. |

No physical device was tested. Module/firmware presence does not prove a
driver works.

## Required test items

| # | Test | How tested | Result |
|---|---|---|---|
| 1 | ISO integrity | Size + SHA-256 + xorriso layout | **PASS** |
| 2 | UEFI boot structure | El Torito UEFI/BIOS, hybrid MBR/GPT, shim/GRUB files, QEMU OVMF UEFI boot in CI run `51431175572` | **PASS (QEMU only)**; laptop untested |
| 3 | Kernel and initramfs | Pinned sizes, bzImage magic, `pc-init` in initrd | **PASS** |
| 4 | Android system image | EROFS magic, `fsck.erofs`, build.prop identity | **PASS** |
| 5 | Installer safety | Static strings of PcInstaller/pc-installd; menu has no Auto Install | **PASS (static)**; runtime untested |
| 6 | Partition detection | Static installer strings only; no disk test yet | **NOT TESTED** (runtime) |
| 7 | Filesystem integrity | `fsck.erofs` on extracted `system.img` | **PASS** |
| 8 | Boot reliability | QEMU UEFI reached Android boot animation in 900 s TCG, no panic; no laptop boot | **PARTIAL (QEMU only)** |
| 9 | Memory consumption | zram configuration checked; no runtime measurement | **NOT TESTED** (runtime) |
| 10 | Graphics initialization | Static modules/firmware/Mesa/drm_hwcomposer checks only | **NOT TESTED** (runtime) |
| 11 | Android userspace | QEMU reached Android init and boot animation; no laptop test | **PARTIAL (QEMU only)** |
| 12 | Desktop startup | QEMU boot animation seen; desktop not reached in 900 s TCG; no laptop test | **NOT TESTED** |
| 13 | Reboot | No runtime test yet | **NOT TESTED** |
| 14 | Shutdown | No runtime test yet | **NOT TESTED** |

## CI workflow

Workflow: `.github/workflows/stable-edition-iso.yml`  
Triggers: push to `development/stable-edition` for build files, manual
dispatch, and `stable-v*` tags for release.

Steps: cache/verify pinned base, build, validate (with extracted `SYS_ROOT` and
`fsck.erofs`), static audit, 15-minute advisory QEMU UEFI test (TCG), upload
ISO and evidence. Release job runs only after the build job passes and only on
a `stable-v*` tag.

### CI run `51431175572` (success)

- Trigger: `workflow_dispatch` on commit `cb9480f` (`development/stable-edition`).
- Base download + SHA-256 check: success.
- Build remaster: success.
- Validation with extracted `SYS_ROOT` and `fsck.erofs`: success.
- Static audit: **48 passed, 0 failed**.
- QEMU UEFI test (900 s, TCG, no KVM): success / `BOOT-SIGNAL`.
  - 15 screenshots, **12 distinct frames**; serial contains `ZineROM` 9 times,
    `Booting` 2 times.
  - Serial shows the ZineROM Ultra Stable GRUB menu and
    `Booting 'ZineROM PC Ultra Stable Live (Android 17)'`.
  - Final 1280x800 frame is the Android boot animation (three white dots on
    black). No kernel panic. Desktop not observed in 900 s.
- Artifacts uploaded:
  - `ZineROM-PC-UltraStable-x86_64` (2,542,047,367 bytes, includes `.sha256`)
  - `zinerom-ultrastable-evidence` (11,245 bytes)
- Release job skipped (no `stable-v*` tag; expected).

This confirms the UEFI boot path and Android init/boot animation in QEMU only.
It does not verify laptop boot, GPU acceleration, Wi-Fi, audio, touchpad,
suspend, installation, desktop, reboot or shutdown. Details:
`docs/qemu-stable-result.txt`.

## Reproduce locally

```bash
source config/base-stable.env
CACHE=/tmp/work/dl bash scripts/build-iso-stable.sh

# Optional: extract system.img for SYS_ROOT checks
mkdir -p work/sysroot /tmp/work/inspect
xorriso -indev out/ZineROM-PC-UltraStable-x86_64.iso -osirrox on \
  -extract /lineage/system.img /tmp/work/inspect/system.img
fsck.erofs --extract=work/sysroot /tmp/work/inspect/system.img

SYS_ROOT=$PWD/work/sysroot bash scripts/validate-iso-stable.sh \
  out/ZineROM-PC-UltraStable-x86_64.iso
SYS_ROOT=$PWD/work/sysroot bash scripts/test-stable-static.sh

# Advisory QEMU UEFI boot test (needs qemu-system-x86_64 and OVMF)
QTIME=900 SHOT_EVERY=60 OUTDIR=out/qemu-stable \
  bash scripts/test-qemu-a17.sh out/ZineROM-PC-UltraStable-x86_64.iso
```

## Archived test records

- Experimental Android 17 (2026-12-23): `docs/qemu-experimental-result.txt`;
  details in git history (`development/experimental`).
- Alpha 2 and Alpha 1: preserved on `development/alpha-1` and in git history.
