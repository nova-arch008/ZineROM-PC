# ZineROM PC — Build Status

Last updated: 2026-12-24 (Ultra Stable Edition / Android 17 branch)

## Current state

| Item | Status |
|---|---|
| GitHub repository | **`nova-arch008/ZineROM-PC`** (public) |
| Current branch | **`development/stable-edition`** (from `development/experimental`) |
| Preserved branches | `development/experimental`, `development/alpha-1` (Alpha 1 + Alpha 2), `main` |
| Edition | **Ultra Stable Edition** — stability-first, target laptop Lenovo IdeaPad 330-15IKB (81DE) |
| **Selected base** | **CapivaOS / LineageOS 24.0 for x86_64 PCs**, Android 17 (API 37), upstream build `lineage-pc-combined-20261223-0927.iso` (2026-12-23). Android 16 was evaluated; no ready maintained Android 16 PC image exists. See `docs/STABLE_BASE_SELECTION.md`. |
| Base snapshot | 2,872,739,840 bytes; SHA-256 `d71adf7cd67b90939984bf305477c568cea490c138b4c493253e4c611f3df9fd`; kernel `7.2.15-lineage-pc`; Android 17; SDK 37; security patch 2026-12-01; fingerprint `LineageOS/lineage_pc_x86_64/pc_x86_64:17/CP2A.260605.016/202612230927:userdebug/test-keys`. Pinned in `config/base-stable.env`. |
| **Ultra Stable ISO** | **BUILT locally**: `out/ZineROM-PC-UltraStable-x86_64.iso`, 2,872,836,096 bytes, SHA-256 `b6d00bbbc6b283f37352586266a3147aa8943ed41ea5ccdde97498f3e2505799` (+ `.sha256`), rebuilt 2026-12-24 with the same remaster overlay (boot menu, readme and Secure Boot note only). |
| Validation | **61/61 passed locally** (levels A-C), including `fsck.erofs` integrity, pinned kernel/initrd/system sizes, build.prop identity, recovery and diagnostics entries. |
| Static audit | **58/58 PASS (static)** — installer safety strings, 90 GB docs, zram/BFQ tuning, target modules and firmware, plus 10 checks for the QEMU virtio-vga-gl/desktop-evidence harness. Static only, not hardware tests. |
| CI | Old run `51431175572` (commit `cb9480f`) passed with the advisory 900 s QEMU test. Run `51567859651` (commit `0ea92b8`) passed build, validation and 55-check static audit, but failed the QEMU step: `virtio-vga-gl` boot ran 1800 s, `screendump` produced 0 frames (QEMU returns `no surface` on GL scanouts), and the harness falsely flagged the static framework string `WATCHDOG KILLING SYSTEM PROCESS` as a kill; RAM showed `watchdog_blocked=0`, `displaymanager_blocked=0`, `surfaceflinger_compose=0`, `drmhwc_fb_error=0`. Fixed in commit `169df38` (`xwd` Xvfb frame capture + dynamic Watchdog-log check + RAM context/log artifacts); run **`51577767530`** (commit `169df38`) completed **success**: build, validation, 58/58 static audit and QEMU step passed; artifacts uploaded (ISO artifact 2,542,047,470 bytes, evidence artifact 52,226 bytes). Release job skipped (no `stable-v*` tag; expected). |
| QEMU UEFI (diagnostic) | Old survey: OVMF -> ZineROM menu -> kernel/initrd -> Android boot animation (900 s, TCG, no KVM), desktop not observed. Root cause found on 2026-12-24: guest software rendering (`llvmpipe`) under TCG blocks SurfaceFlinger beyond the Android 70 s Watchdog, so `system_server` is killed in a loop. Virtio-vga-gl run `51567859651` reached Android bootanim with no Watchdog block markers and no drmhwc framebuffer error, but produced no screenshots (`screendump` has no surface on GL scanouts) and was misclassified by the static Watchdog string. Harness fixed in `169df38` (Xvfb `xwd` capture + dynamic marker logic); run `51577767530` completed **success**: 30 screenshots / 30 distinct frames; final 1280x800 frame is the Android **first-boot Setup Wizard** (Welcome / Choose your language, Step 1 of 10); nonblack 0.5998, 1,377 colors; `bootanim` exited status 0 after 179.8 s; `BOOT_COMPLETED` posted; `PcSetupActivity` surface created; Launcher process (pid 3246) running; dynamic Watchdog kill log=0, 70 s block=0, `DisplayManagerService.onBootPhase`=0, `Output::composeSurfaces`=0, `drmhwc` fb error=0. **Launcher UI is not in the foreground and usability is not verified; desktop support is NOT claimed.** |
| Physical laptop test | **NOT DONE** (levels D-J not fully reached) |
| Installer disk test | **NOT DONE** on real or virtual disk (levels H-I) |
| Samsung One UI | **Cancelled objective. Not supported.** Genuine One UI 7/8/9 is not technically possible on this x86_64 laptop with public firmware and tools. |

## Verification levels (Ultra Stable Edition)

| Level | Meaning | Status |
|---|---|---|
| A | Build successful | **PASS** (local; base verified + remaster built) |
| B | ISO generated | **PASS** (local `out/ZineROM-PC-UltraStable-x86_64.iso`) |
| C | ISO validated | **PASS** (61/61 local; static audit PASS; fsck.erofs PASS) |
| D | UEFI boot verified | **PASS (QEMU diagnostic only)** — OVMF UEFI -> ZineROM menu -> kernel -> Android init in run `51431175572`; laptop UEFI untested |
| E | Android userspace verified | **PARTIAL (QEMU diagnostic only)** — run `51577767530` booted Android through `bootanim` exit (status 0) and `BOOT_COMPLETED` to the first-boot Setup Wizard (`PcSetupActivity`: Welcome / Choose your language, Step 1 of 10); no dynamic Watchdog block; Launcher process runs in the background; launcher UI and usability not verified; laptop untested |
| F | Desktop verified | **NOT VERIFIED** — QEMU run `51577767530` shows the Android Setup Wizard, not the launcher; launcher UI visible/usable not yet verified; desktop support is not claimed |
| G | Hardware drivers verified | **NOT TESTED** — needs physical laptop |
| H | Installation verified | **NOT TESTED** — needs real or virtual disk |
| I | Installed system boot verified | **NOT TESTED** |
| J | Stability testing completed | **NOT TESTED** |

QEMU is diagnostic only and cannot replace physical laptop evidence.

## QEMU boot-animation-only root cause (2026-12-24)

Inspected QEMU serial logs, screenshots and guest RAM logcat from the old
`-vga std` (bochs-drm) and `virtio-vga` 2D test runs:

- `system_server` starts, the Android boot animation appears, and then the
  Watchdog kills `system_server` in a loop:
  `*** WATCHDOG KILLING SYSTEM PROCESS: Blocked in handler on main thread
  (main) for 70s`.
- The main thread is blocked in
  `DisplayManagerService.onBootPhase(DisplayManagerService.java:829)` waiting
  for `DisplayManagerService$SyncRoot`, held by thread 16 (`android.display`).
- Thread 16 is blocked in the binder call
  `SurfaceFlinger::getBootDisplayModeSupport` from
  `LocalDisplayAdapter.<init>` / `registerDefaultDisplayAdapters`.
- SurfaceFlinger main thread (pid 728) is blocked in
  `Output::composeSurfaces` waiting for the RenderEngine thread (tid 804)
  inside `libgallium_dri.so`. The renderer is
  `llvmpipe (LLVM 16.0.0, 256 bits)` under QEMU TCG.
- Logcat also shows `drmhwc : could not create drm fb -22` (bochs) or `-2`
  (`virtio-vga`), `1280x800 XB24`, and `minigbm: No render node: software
  buffers on bochs-drm`.

This is a QEMU TCG guest software-rendering performance failure, not a
ZineROM remaster change. The upstream `iso/run_vm.sh` uses KVM with
`-device virtio-vga-gl,xres=...` and `-display sdl,gl=on`; upstream README
says QEMU/KVM with `virtio-vga-gl` is the tested path, and issue #202 says the
no-3D safe graphics path is unfinished. The old CI script used `-vga std`
(bochs) and did not install QEMU's OpenGL/GUI modules, so the guest rendered
in software on emulated CPUs.

Changes made:

- `scripts/test-qemu-a17.sh` now uses `-M q35,vmport=off -cpu max`, 2 vCPUs,
  4 GB RAM, `-display sdl,gl=on`, `-device virtio-vga-gl,xres=1280x800`,
  S3/S4 disabled, and starts a private Xvfb with GLX if `DISPLAY` is unset.
  Host Mesa llvmpipe does the 3D rendering (`LIBGL_ALWAYS_SOFTWARE=1`), not
  the emulated guest CPU. Timeout is 1800 s.
- The script dumps the low 1.25 GiB of guest RAM while QEMU is alive and scans
  for Watchdog/DisplayManagerService/SurfaceFlinger failure markers. It also
  samples frames and requires a desktop-like final frame (nonblack >= 8%,
  distinct colors >= 64) with no kernel panic or Watchdog block. Otherwise it
  reports `FAIL-DISPLAY-WATCHDOG`, `BOOT-ANIMATION-ONLY`, `FAIL-KERNEL-PANIC`
  or `INCONCLUSIVE` and exits non-zero.
- CI installs `qemu-system-modules-opengl`, `qemu-system-gui`, `xvfb`,
  `x11-xkb-utils` and Mesa libraries, and no longer hides QEMU failures with
  `|| true`.
- Static audit adds 10 harness checks (48 -> 58).
- Run `51567859651` (commit `0ea92b8`) showed the host-GL path reached bootanim
  with `watchdog_blocked=0`, `displaymanager_blocked=0`,
  `surfaceflinger_compose=0` and `drmhwc_fb_error=0`; the old harness still
  failed because `screendump` returns `no surface` on virtio-vga-gl GL scanouts
  and because `WATCHDOG KILLING SYSTEM PROCESS` is a static string literal in
  the loaded framework (counted twice even with no Watchdog log).
- Commit `169df38` captures the Xvfb root window with `xwd` and converts XWD to
  PPM, counts only the dynamic `WATCHDOG KILLING SYSTEM PROCESS:\s*Blocked in
  handler` / 70 s block log, saves RAM logcat context and QEMU/Xvfb/capture
  logs, and adds 3 static checks (55 -> 58).

## Findings from the pinned 2026-12-23 base

- Upstream build `20261223-0927` replaces the 2026-12-22 Experimental pin. It
  includes upstream stability fixes: startup loop fix on PCs without Intel HWP,
  faster internal storage access, Bluetooth reconnect after sleep, Intel HDA
  speaker fix, and network per-app limits.
- Static system image facts: 4,808 kernel modules, 4,178 firmware files.
  Target paths present: `i915.ko` + Kaby Lake DMC/GuC/HuC firmware;
  `amdgpu.ko`/`radeon.ko` + Polaris 12 firmware; `snd-hda-intel.ko`;
  `iwlwifi.ko`/`iwlmvm.ko` + Intel 7265D/3160 firmware; `ath10k_pci.ko` +
  QCA9377 firmware; `rtw88_8821ce.ko` + RTL8821C firmware; `r8169.ko`;
  `elan_i2c.ko`; `i2c-hid-acpi.ko`; `btusb.ko`.
- Upstream memory/storage tuning kept unchanged: zram auto = half RAM, zstd;
  no swap read-ahead (`page-cluster 0`); BFQ scheduler on rotational disks;
  no overclock or undervolt settings.
- Upstream installer static facts: installs to `lineage/` folder on a chosen
  Linux partition or free space; refuses BitLocker, LUKS/encrypted, LVM, RAID
  and live-USB targets; confirmation before writing; keeps other partitions
  and ESP; writes `EFI/LineageOS`; adds Windows chainload. It does **not**
  enforce the 90 GB target.
- Installed-system menu title is upstream `LineageOS`.
- Radeon 530 chip variant must be confirmed on the laptop (some units are GCN
  3.0, not Polaris 12). Both `amdgpu`/`radeon` paths are present.

## Blockers / what is not done

1. Physical test on the IdeaPad 330-15IKB (levels D-G): needs the laptop.
2. Installer test on dedicated 90 GB partition with Windows/ESP preserved and
   installed reboot (levels H-I): needs real or virtual disk.
3. Stability testing (level J): needs real laptop run with actual measurements.
4. QEMU without KVM: TCG is slow. Old 900 s run reached only the boot
   animation because guest `llvmpipe` software rendering blocked
   SurfaceFlinger past the 70 s Watchdog. New harness uses host GL with
   `virtio-vga-gl`; run `51577767530` passes QEMU to the Android Setup Wizard
   (not the launcher). QEMU remains diagnostic only; launcher UI and usability
   still need a test that completes the Setup Wizard.
5. Installed-system branding: upstream `pc-installd` writes `LineageOS`.
6. 90 GB minimum is a project rule, not an upstream installer limit.
7. Secure Boot: kernel/GRUB use the upstream builder key. Enroll it in
   MokManager or turn Secure Boot off.

## Next steps

See `NEXT_TASK.md` for the checkpoint and priority order.
