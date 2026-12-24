# ZineROM PC Ultra Stable Edition — Testing Report

Last updated: 2026-12-24  
Branch: `development/stable-edition`  
ISO: `out/ZineROM-PC-UltraStable-x86_64.iso` (local)  
Base: CapivaOS / LineageOS 24.0 PC, `lineage-pc-combined-20261223-0927.iso`

## Verification levels

| Level | Meaning | Status | Evidence |
|---|---|---|---|
| A | Build successful | **PASS** (local + CI) | Base size + SHA-256 verified; xorriso remaster completed locally and in CI runs `51431175572` / `51567859651` / `51577767530` |
| B | ISO generated | **PASS** (local + CI) | Local ISO 2,872,836,096 bytes; `.sha256` matches; CI artifact uploaded |
| C | ISO validated | **PASS** (local + CI) | 61/61 checks; static audit 58/58 locally and in CI run `51577767530`; `fsck.erofs` passed |
| D | UEFI boot verified | **PASS (QEMU diagnostic only)** | CI QEMU OVMF: ZineROM menu -> kernel -> Android init -> boot complete -> Setup Wizard in run `51577767530`; **laptop UEFI not tested** |
| E | Android userspace verified | **PARTIAL (QEMU diagnostic only)** | Run `51577767530`: `bootanim` exited status 0 after 179.8 s, `BOOT_COMPLETED` posted, first-boot Setup Wizard (`PcSetupActivity`: Welcome / Choose your language, Step 1 of 10) visible; Launcher pid 3246 runs in background; no dynamic Watchdog block; launcher UI/usability not verified; **laptop untested** |
| F | Desktop verified | **NOT VERIFIED** | Run `51577767530` shows the Setup Wizard, not the launcher UI. Completing the 10-step wizard and using the launcher is still untested; desktop support is **not claimed** |
| G | Hardware drivers verified | **NOT TESTED** | Needs physical laptop |
| H | Installation verified | **NOT TESTED** | Needs real or virtual disk test |
| I | Installed system boot verified | **NOT TESTED** | Needs installed-system test |
| J | Stability testing completed | **NOT TESTED** | Needs long-run laptop testing |

QEMU is diagnostic only. QEMU results are never physical laptop evidence.
The CI QEMU run uses software emulation (TCG) because the runner has no KVM.
Host GL on Xvfb (`virtio-vga-gl` + `sdl,gl=on` + Mesa llvmpipe) removes the
slow emulated-guest software renderer from the Android display path, but a
TCG pass is still diagnostic only.

## Local build and validation (2026-12-24)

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
- SHA-256: `b6d00bbbc6b283f37352586266a3147aa8943ed41ea5ccdde97498f3e2505799`
- Build command: `CACHE=/tmp/work/dl XORRISO=/tmp/tools/xorriso bash scripts/build-iso-stable.sh`
- Rebuilt on 2026-12-24 with the same overlay (boot menu, readme, Secure Boot
  note); validation 61/61 and static audit 58/58 passed locally.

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

Static evidence only. Run with `SYS_ROOT=work/sysroot`. Local result:
**58 passed, 0 failed** locally and in CI run `51577767530`. Report is recorded in
`out/stable-static-report.txt`.

| Test area | Result | Notes |
|---|---|---|
| Installer safety (static) | **PASS (static)** | Strings in `PcInstaller.apk` and `pc-installd`: BitLocker, LUKS/encrypted, LVM, RAID refusal; confirmation before write; files not erased; Windows/EFI boot handling; live-USB target refusal. Not executed on disk. |
| 90 GB target rule | **PASS (documentation)** | README and INSTALLATION.md require a dedicated 90 GB partition; upstream installer does not enforce it. |
| Memory / zram (static) | **PASS (static)** | `init.pc.tuning.rc`: zram auto = half RAM, zstd; `fstab.zram.auto/25/50`; no swap read-ahead; BFQ on rotational HDD; no overclock/undervolt settings. Memory use not measured. |
| Kernel modules (static) | **PASS (static)** | `i915`, `amdgpu`, `radeon`, `snd-hda-intel`, `iwlwifi`, `iwlmvm`, `ath10k_pci`, `rtw88_8821ce`, `r8169`, `elan_i2c`, `i2c-hid-acpi`, `btusb` present |
| Firmware (static) | **PASS (static)** | Kaby Lake i915 DMC/GuC/HuC, Polaris 12 amdgpu, Intel 7265D/3160 Wi-Fi, QCA9377, RTL8821C present |
| Graphics stack (static) | **PASS (static)** | drm_hwcomposer init, minigbm Mesa allocator init, `libGLESv2_mesa.so`, Mesa EGL libs present. Not initialized on laptop. |
| QEMU harness (static) | **PASS (static)** | `test-qemu-a17.sh` uses `virtio-vga-gl` + `sdl,gl=on` (not `-vga std`), disables S3/S4, captures Xvfb frames with `xwd` (QEMU `screendump` has no surface on GL scanouts), counts only the dynamic Watchdog kill log (not the static framework string), scans display-block markers, requires desktop-like frame (not boot animation only); CI installs QEMU OpenGL/GUI modules, Xvfb, x11-apps and Mesa and does not swallow QEMU failure with `|| true`. |

No physical device was tested. Module/firmware presence does not prove a
driver works.

## Required test items

| # | Test | How tested | Result |
|---|---|---|---|
| 1 | ISO integrity | Size + SHA-256 + xorriso layout | **PASS** |
| 2 | UEFI boot structure | El Torito UEFI/BIOS, hybrid MBR/GPT, shim/GRUB files, QEMU OVMF UEFI boot in CI runs `51431175572` and `51577767530` | **PASS (QEMU only)**; laptop untested |
| 3 | Kernel and initramfs | Pinned sizes, bzImage magic, `pc-init` in initrd | **PASS** |
| 4 | Android system image | EROFS magic, `fsck.erofs`, build.prop identity | **PASS** |
| 5 | Installer safety | Static strings of PcInstaller/pc-installd; menu has no Auto Install | **PASS (static)**; runtime untested |
| 6 | Partition detection | Static installer strings only; no disk test yet | **NOT TESTED** (runtime) |
| 7 | Filesystem integrity | `fsck.erofs` on extracted `system.img` | **PASS** |
| 8 | Boot reliability | Old QEMU run hit the 70 s Watchdog loop; host-GL run `51577767530` completed boot (`bootanim` exit status 0, `BOOT_COMPLETED`, Setup Wizard) with dynamic Watchdog kill=0 and no display-block markers; no laptop boot | **PARTIAL (QEMU only)** |
| 9 | Memory consumption | zram configuration checked; no runtime measurement | **NOT TESTED** (runtime) |
| 10 | Graphics initialization | Static modules/firmware/Mesa/drm_hwcomposer checks only | **NOT TESTED** (runtime) |
| 11 | Android userspace | Old QEMU: Android init + boot animation, then Watchdog kill loop; run `51577767530`: boot completed to Setup Wizard, Launcher process running; no laptop test | **PARTIAL (QEMU only)** |
| 12 | Desktop startup | Run `51577767530`: first-boot Setup Wizard shown (Step 1 of 10 language selection), not the launcher UI; completing wizard and using the desktop are untested | **NOT TESTED** |
| 13 | Reboot | No runtime test yet | **NOT TESTED** |
| 14 | Shutdown | No runtime test yet | **NOT TESTED** |

## CI workflow

Workflow: `.github/workflows/stable-edition-iso.yml`  
Triggers: push to `development/stable-edition` for build files, manual
dispatch, and `stable-v*` tags for release.

Steps: cache/verify pinned base, build, validate (with extracted `SYS_ROOT` and
`fsck.erofs`), static audit (58 checks), 30-minute desktop-required QEMU UEFI
test (TCG + `virtio-vga-gl` on Xvfb with host Mesa GL), upload ISO and
evidence. The QEMU step is no longer hidden by `|| true`: a missing GL path, a
Watchdog/display block, or a boot-animation-only frame fails the job. Release
job runs only after the build job passes and only on a `stable-v*` tag.

### CI run `51431175572` (success)

- Trigger: `workflow_dispatch` on commit `cb9480f` (`development/stable-edition`).
- Base download + SHA-256 check: success.
- Build remaster: success.
- Validation with extracted `SYS_ROOT` and `fsck.erofs`: success.
- Static audit: **48 passed, 0 failed** (before the 2026-12-24 harness update; now 58 checks).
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

## QEMU boot-animation-only root cause and harness fix (2026-12-24)

Old runs (`-vga std` bochs-drm and `virtio-vga` 2D, TCG) captured serial,
screenshots and guest RAM logcat. The boot stops completing because:

- `system_server` main thread waits in
  `DisplayManagerService.onBootPhase(DisplayManagerService.java:829)` for
  `DisplayManagerService$SyncRoot` held by thread 16 (`android.display`).
- Thread 16 waits in the binder call
  `SurfaceFlinger::getBootDisplayModeSupport` from `LocalDisplayAdapter.<init>`.
- SurfaceFlinger main thread waits in `Output::composeSurfaces` for the
  RenderEngine thread, which is inside guest `libgallium_dri.so` with renderer
  `llvmpipe (LLVM 16.0.0, 256 bits)` under TCG.
- Logcat shows `drmhwc : could not create drm fb -22` (bochs) / `-2`
  (`virtio-vga`), `1280x800 XB24`, and `minigbm: No render node: software
  buffers on bochs-drm`.
- After 70 s: `*** WATCHDOG KILLING SYSTEM PROCESS: Blocked in handler on
  main thread (main) for 70s`; `system_server` restarts and repeats.

Upstream uses KVM + `virtio-vga-gl` + `-display sdl,gl=on`. The harness now
uses `virtio-vga-gl` + `sdl,gl=on` on Xvfb with host Mesa llvmpipe, dumps low
1.25 GiB guest RAM for marker scanning, requires desktop-like final frame
(nonblack >= 8%, distinct colors >= 64), and rejects Watchdog/display-block
markers. Local static audit: 58/58.

### CI run `51567859651` (failure; harness issue found)

- Trigger: push on commit `0ea92b8` (`development/stable-edition`).
- Build, validation and 55-check static audit: **success**.
- QEMU step (1800 s, TCG + `virtio-vga-gl` on Xvfb): **failure**, result
  `FAIL-DISPLAY-WATCHDOG`, but the evidence shows the diagnosis was wrong:
  - `screenshots=0 distinct_frames=0`: QEMU `screendump` returns `no surface`
    on virtio-vga-gl GL scanouts, so no frames were saved.
  - Guest RAM markers: `watchdog_blocked=0`, `displaymanager_blocked=0`,
    `surfaceflinger_compose=0`, `drmhwc_fb_error=0`,
    `surfaceflinger_bootanim=1`, `boot_display_call=3`,
    `watchdog_kill=2` (the static `WATCHDOG KILLING SYSTEM PROCESS` literal in
    the loaded framework, not the dynamic kill log).
  - No RAM context or display logs were uploaded by the old harness.
- Harness fix (commit `169df38`): capture Xvfb root frames with `xwd` -> PPM,
  only treat the dynamic `WATCHDOG KILLING SYSTEM PROCESS:\s*Blocked in handler`
  or 70 s block text as a real Watchdog kill, save compact RAM logcat context
  and QEMU/Xvfb/capture logs, and add 3 static checks (55 -> 58).
- Follow-up run **`51577767530`** (commit `169df38`): **success**.
  - Build, 61-check validation and **58/58 static audit**: success.
  - QEMU step: **success**; 30 screenshots, 30 distinct frames; final
    1280x800 frame is the Android **first-boot Setup Wizard** (Welcome /
    Choose your language, Step 1 of 10); nonblack fraction 0.5998, 1,377
    distinct colors.
  - Logcat-like RAM evidence: `bootanim` service exited status 0 after
    179.8 s; `BOOT_COMPLETED` posted for user #10;
    `org.lineageos.setupwizard/org.lineageos.setupwizard.pc.PcSetupActivity`
    surface created; Launcher process pid 3246 started and running.
  - Dynamic Watchdog kill log=0, 70 s block=0,
    `DisplayManagerService.onBootPhase`=0, `Output::composeSurfaces`=0,
    `drmhwc` fb error=0. `watchdog_kill=1` is only the static framework
    string literal (not a kill event).
  - Artifacts: `ZineROM-PC-UltraStable-x86_64` (2,542,047,470 bytes) and
    `zinerom-ultrastable-evidence` (52,226 bytes).
  - **Launcher UI is not in the foreground; usability and desktop support are
    not verified.** Next step: complete the 10-step Setup Wizard and confirm
    the launcher is visible and usable.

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

# Diagnostic QEMU UEFI boot test (needs qemu-system-x86_64 with OpenGL/GUI
# modules, OVMF, Xvfb + GLX and Mesa; exits non-zero unless desktop evidence)
QTIME=1800 SHOT_EVERY=60 CPUS=2 MEM=4096 OUTDIR=out/qemu-stable \
  bash scripts/test-qemu-a17.sh out/ZineROM-PC-UltraStable-x86_64.iso
```

## Archived test records

- Experimental Android 17 (2026-12-23): `docs/qemu-experimental-result.txt`;
  details in git history (`development/experimental`).
- Alpha 2 and Alpha 1: preserved on `development/alpha-1` and in git history.
