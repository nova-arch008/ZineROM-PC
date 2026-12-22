# ZineROM PC - Testing Report

Last updated: 2026-12-22 (Alpha 2 / Android 17)

## Verification labels (Alpha 2, Android 17)

| Level | Meaning | Status |
|---|---|---|
| A | Source integration (verified upstream base obtained, checked) | PASS (local, 2026-12-22) |
| B | Build / ISO generation | PASS (local remaster) |
| C | ISO structurally validated | PASS, 43/43 checks (local) |
| D | QEMU boot | PARTIAL - see "Alpha 2 QEMU" below |
| E | Physical laptop boot (IdeaPad 330-15IKB) | **NOT TESTED** |
| F | Installation | NOT TESTED |
| G | Installed system boots independently | NOT TESTED |
| H | Hardware drivers verified | NOT TESTED |

QEMU is software emulation (TCG, no KVM in the build sandbox). A QEMU result
is not hardware validation. Level E requires a real test on the laptop.

## Alpha 2 - Android 17 base verification (level A), 2026-12-22

- Upstream ISO `lineageos-pc-latest.iso` (= `lineage-pc-combined-20261221-1630.iso`),
  2,871,074,816 bytes, SHA-256
  `2209ed2820ae0262796259a2e3fcce809b87f3b7c34e57f11a9d7237251992c7`.
- Extracted `lineage/system.img` (EROFS, 2,809,098,240 bytes) and read
  `system/build.prop`:
  - `ro.build.version.release=17`, `ro.build.version.sdk=37`,
    `ro.build.version.security_patch=2026-12-01`
  - `ro.build.fingerprint=LineageOS/lineage_pc_x86_64/pc_x86_64:17/CP2A.260605.016/202612211630:userdebug/test-keys`
  - `ro.product.cpu.abilist=x86_64,x86,arm64-v8a,armeabi-v7a,armeabi`
- Kernel string in serial log: `Linux version 7.2.15-lineage-pc ... clang version 22.0.2`.
- Kernel command line in serial log matches the pinned live line
  (`pc.src=lineage pc.live=1 pc.id=live`).

## Alpha 2 - ISO build and validation (levels B, C)

- `bash scripts/build-iso-a17.sh`: remaster with xorriso
  (`-boot_image any replay`). Output `out/ZineROM-PC-Alpha2-A17-x86_64.iso`,
  2,871,197,696 bytes, SHA-256
  `9fb72b950c68c112d0ecc8005b05d76e2510d8a71e883ed793c6a32abc184c9a`.
- `bash scripts/validate-iso-a17.sh`: **43/43 passed**. A first run was
  42/43; the failure was a validator bug (it looked for `pc-init` in the
  compressed initrd without unpacking the gzip member). The validator was
  fixed, not weakened, and the re-run passed.
- Checks include: size, SHA-256, El Torito BIOS (`eltorito.img`) + UEFI
  (`efi.img`) boot images, protective MBR + GPT, volume id `LINEAGE_PC`,
  required files, ZineROM menu entries and unchanged kernel lines, no Auto
  Install, loopback `iso-scan/filename`, kernel bzImage magic and size,
  initrd size and `pc-init` present, `system.img` EROFS magic and size.

## Alpha 2 - QEMU tests (level D), 2026-12-22

Environment: QEMU 8.2.2, q35, `-cpu max` (SSE4.2 for Android 17), TCG (no
`/dev/kvm`), 4096 MB RAM, 2 vCPU, `-vga std`, OVMF 4M firmware, no disk.

### Run 1: direct kernel load + serial log (diagnostic mode)

`MODE=direct bash scripts/test-qemu-a17.sh out/ZineROM-PC-Alpha2-A17-x86_64.iso`
with the ISO attached as CD-ROM, 360 s, serial log 0.4 MB.

Observed:
- Kernel `7.2.15-lineage-pc` boots; `Run /init as init process`; `pc-init`
  finds the live folder on the ISO (`sr0`), mounts `system.img` and hands
  over to Android.
- Android `init` starts: rc parsing, `zygote64_32`, `servicemanager`,
  KernelSU, HAL services. Some services restart or crash under TCG
  (`aidl/activity` not registered yet, `cameraserver` crash, `crash_dump64`).
- No `Kernel panic`, no `Attempted to kill init`. 5 distinct frames.
- Without the ISO attached the same run ends in `pc-init: install folder
  not found on any disk` after ~82 s (expected: no `lineage/` folder).

### Run 2: UEFI OVMF boot of the ISO (shipped boot path)

`QTIME=720 SHOT_EVERY=40 bash scripts/test-qemu-a17.sh <iso>` with OVMF.
18 screenshots, 8 distinct frames, 12 minutes.

Observed sequence:
1. OVMF loads the UEFI DVD-ROM, starts GRUB 2.12 from `efi.img`; serial shows
   the ZineROM menu and `Booting 'ZineROM PC Alpha 2 Live (Android 17)'`.
2. Kernel and initrd load, `pc-init` boots the system image.
3. The **Android 17 boot log screen** appears: title
   `LineageOS for PCs :: booting`, time counter `708.85s`, resource preload
   lines (`Zygote64Timing: PreloadResources took to complete`), service and
   audio HAL messages, the capybara boot art. The frame changes between
   shots, so the boot is progressing, not frozen.
4. The desktop UI was **not** reached within 12 minutes of TCG emulation.
   Zygote was still preloading resources. This is consistent with upstream's
   note that QEMU needs KVM; TCG is roughly 20x slower.

Not verified in QEMU: Android desktop/launcher, SurfaceFlinger output,
input devices, persistent installation, installed-system boot.

### CI

`.github/workflows/alpha2-a17-iso.yml` runs the same base download, remaster,
43-check validation, a 10-minute advisory QEMU test and uploads the ISO and
`zinerom-a17-qemu-evidence` artifacts. It starts from the commit that added
the workflow; see the Actions page for the result.

## Alpha 1 - Archived test record (Android 13, Bliss OS)

| Level | Status | Evidence |
|---|---|---|
| A Build | PASS | local build + 93 installer checks |
| B ISO | PASS | `out/ZineROM-PC-Alpha1-x86_64.iso`, 2,344,222,720 bytes, SHA-256 `c5545565...f78ee843`; CI artifact (2,344,223,147 bytes) |
| C Structure | PASS | 39/39 checks local and CI |
| D QEMU boot | PARTIAL | OVMF -> GRUB -> kernel 6.1.112 -> initrd console; Android UI not reached in 12 or 24 min TCG |
| E Laptop | NOT TESTED | - |

- Installer safety tests: 40/40 (`scripts/test-installer.sh`) and 53/53 with
  `PATCHED_INSTALL_DIR` (patched `1-install` from the Alpha 1 ISO).
- CI run `50912938985` (commit `e8c80a0`): success on all steps, ISO artifact
  and QEMU evidence uploaded.

## How to reproduce (Alpha 2)

```bash
source config/base-a17.env
bash scripts/build-iso-a17.sh                       # needs xorriso, ~6 GB free
bash scripts/validate-iso-a17.sh out/ZineROM-PC-Alpha2-A17-x86_64.iso
QTIME=600 bash scripts/test-qemu-a17.sh out/ZineROM-PC-Alpha2-A17-x86_64.iso
# diagnostic (serial log, ISO attached as CD-ROM):
MODE=direct QTIME=360 bash scripts/test-qemu-a17.sh out/ZineROM-PC-Alpha2-A17-x86_64.iso
```
