# ZineROM PC — Next Task / Checkpoint

Last updated: 2026-12-24 (Ultra Stable Edition, branch `development/stable-edition`)

## Current checkpoint

- Branch: `development/stable-edition` (created from `development/experimental`
  at `17babee`). Alpha 1, Alpha 2 and Experimental branches are preserved.
- Selected base: **CapivaOS / LineageOS 24.0 for x86_64 PCs**, Android 17,
  upstream build `lineage-pc-combined-20261223-0927.iso` (2026-12-23).
  - Size 2,872,739,840 bytes
  - SHA-256 `d71adf7cd67b90939984bf305477c568cea490c138b4c493253e4c611f3df9fd`
  - Kernel `7.2.15-lineage-pc`, initrd 21,544,460 bytes, `system.img`
    2,810,761,216 bytes (EROFS), 4,808 modules, 4,178 firmware files
  - Android 17 / API 37, security patch 2026-12-01
  - Pin: `config/base-stable.env`
- Built artifact: `out/ZineROM-PC-UltraStable-x86_64.iso`
  - Local size 2,872,836,096 bytes
  - Local SHA-256 `b6d00bbbc6b283f37352586266a3147aa8943ed41ea5ccdde97498f3e2505799`
    (rebuilt 2026-12-24, same remaster overlay)
- Boot menu: `overlay/stable/grub.cfg` — default Live with exact upstream
  command line; Installer hint; persistent live; Intel UHD 620 only
  (`amdgpu.modeset=0`); safe graphics (`nomodeset`); Diagnostics; Recovery
  (installed system, shim, Windows, firmware settings, reboot, power off);
  Help.
- Validation: `scripts/validate-iso-stable.sh` **61/61 passed** locally and
  in CI.
- Static audit: `scripts/test-stable-static.sh` **58/58 passed** locally
  and in CI run `51577767530` (static evidence only), including 10 new QEMU
  harness checks (48 -> 58).
- CI: old run **`51431175572` success** (commit `cb9480f`) with the 15-minute
  advisory QEMU test. Run **`51567859651`** on commit `0ea92b8` passed build,
  validation and 55-check audit but failed the QEMU step: host-GL boot ran
  1800 s with no Watchdog block markers, no display block and no drmhwc
  framebuffer error, but `screendump` produced no frames (`no surface` on GL
  scanouts) and the static literal `WATCHDOG KILLING SYSTEM PROCESS` caused a
  false failure. Fixed in commit `169df38`; run **`51577767530`** is
  **success** (commit `169df38`): build, validation, 58/58 static audit and
  QEMU step passed; ISO artifact 2,542,047,470 bytes, evidence artifact 52,226
  bytes. Release job skipped (no `stable-v*` tag; expected).
- QEMU UEFI diagnostic: old 900 s run reached ZineROM menu -> kernel/initrd ->
  Android init -> boot animation only (TCG, no KVM). Root cause found
  2026-12-24: guest `llvmpipe` software rendering blocks SurfaceFlinger
  `Output::composeSurfaces` -> `DisplayManagerService.onBootPhase` -> 70 s
  Watchdog kills `system_server` in a loop. New harness uses upstream
  `virtio-vga-gl` + host GL on Xvfb, captures Xvfb frames with `xwd`, counts
  only the dynamic Watchdog log, and requires a desktop-like frame. Run
  `51577767530` result: **success**; 30 screenshots / 30 distinct frames;
  final frame is the Android first-boot Setup Wizard (Welcome / Choose your
  language, Step 1 of 10), `bootanim` exited status 0 after 179.8 s,
  `BOOT_COMPLETED` posted, Launcher process pid 3246 running in background;
  dynamic Watchdog kill log=0 and no display-block markers. Launcher UI is not
  foreground yet; desktop support is **not** claimed.
- No physical laptop test yet. No hardware driver claimed as verified.

## Completed in this cycle

1. Created branch `development/stable-edition`.
2. Evaluated Android 16 vs Android 17 PC bases. Found no ready maintained
   Android 16 x86_64 PC image; selected maintained Android 17 CapivaOS base.
   Wrote `docs/STABLE_BASE_SELECTION.md`.
3. Detected upstream snapshot changed to `20261223-0927` with stability fixes.
   Pinned and verified new base by size, SHA-256 and `system/build.prop`.
4. Inspected new `system.img`: modules/firmware for UHD 620, Radeon 530,
   Intel/Qualcomm/Realtek Wi-Fi, Bluetooth, audio, input, Ethernet; zram auto
   (half RAM, zstd), BFQ on HDD; upstream installer safety strings.
5. Created Ultra Stable boot menu, readme, Secure Boot note.
6. Added `build-iso-stable.sh`, `validate-iso-stable.sh` (61 checks incl.
   `fsck.erofs`), `test-stable-static.sh`, and CI workflow with guarded
   release job.
7. Built ISO locally and passed validation 61/61 and static audit 48/48.
8. Updated README, BUILD_STATUS, HARDWARE_COMPATIBILITY, KNOWN_ISSUES,
   INSTALLATION, TESTING, CHANGELOG, architecture docs.
9. Pushed branch, ran CI `51431175572` successful, inspected QEMU evidence
   and artifacts, recorded results in docs.
10. Investigated the boot-animation-only failure: inspected QEMU serial,
    screenshots and guest RAM logcat for `-vga std` and `virtio-vga`; found
    70 s Watchdog kills caused by blocked
    `DisplayManagerService.onBootPhase`/`SurfaceFlinger::getBootDisplayModeSupport`
    while RenderEngine ran guest `llvmpipe` in `Output::composeSurfaces`
    under TCG.
11. Rewrote `scripts/test-qemu-a17.sh` to use upstream-style
    `virtio-vga-gl` + `-display sdl,gl=on` under Xvfb/Mesa, scan guest RAM
    for Watchdog/display-block markers, require a desktop-like frame, and exit
    non-zero on failure. Updated CI packages/logic and added 7 static checks
    (55 total); pushed commit `0ea92b8`; CI run `51567859651` started.
12. Inspected run `51567859651`: host-GL boot had `watchdog_blocked=0`,
    `displaymanager_blocked=0`, `surfaceflinger_compose=0`, `drmhwc_fb_error=0`,
    but 0 screenshots due to QEMU `screendump` returning `no surface` on GL
    scanouts, and a false failure from the static framework literal
    `WATCHDOG KILLING SYSTEM PROCESS`. Switched frame capture to Xvfb `xwd`, used
    only dynamic Watchdog log markers, saved RAM context/log artifacts, added
    3 static checks (55 -> 58), and pushed commit `169df38`; CI run
    `51577767530` started and completed **success**: QEMU reached the Android
    first-boot Setup Wizard (not launcher); 58/58 static audit passed.

## Remaining tasks (priority order)

1. **Complete Setup Wizard and verify launcher (QEMU diagnostic):** run `51577767530`
   stopped at the Setup Wizard language screen (Step 1 of 10). Add automated
   input to finish the wizard, or run QEMU/KVM manually, then confirm the
   Android launcher is visible and usable (open apps, window controls). Do not
   claim desktop support until this is seen and recorded.
2. **Physical laptop test (levels D–G):** boot Ultra Stable live ISO on the
   Lenovo IdeaPad 330-15IKB (81DE), UEFI, Secure Boot off first. Record:
   - desktop, keyboard, touchpad
   - Intel UHD 620 display, brightness, video
   - Radeon 530 behavior with default and `amdgpu.modeset=0` entries
   - audio, Wi-Fi card model, Bluetooth, Ethernet
   - ACPI, thermal, suspend/resume
   Update `HARDWARE_COMPATIBILITY.md` and `TESTING.md` with real results.
   Confirm whether the desktop starts on real hardware; the old QEMU TCG run
   did not reach it within 900 s. The new host-GL QEMU run is diagnostic only.
3. **Installer disk test (levels H–I):** use a real disk or virtual disk.
   Create a dedicated 90 GB partition. Run PcInstaller. Verify Windows, ESP
   and recovery partitions are untouched. Reboot installed system. Verify
   rollback/previous-system entry. Do not format unrelated partitions.
4. **Stability test (level J):** on the laptop, run sustained checks: app
   launches, UI smoothness, memory use (`free`, `/proc/swaps`), zram active,
   BFQ scheduler, temperature, suspend/resume cycle, reboot, shutdown, audio
   and network after resume. Record measured results. Do not claim "zero lag"
   or "100% stable".
5. **QEMU/KVM validation:** if a KVM host is available, run full desktop test
   and capture screenshots. Without KVM, the harness now uses host GL with
   `virtio-vga-gl`; a TCG pass is still diagnostic only and does not prove
   laptop hardware.
6. **Hardware fixes:** add a boot option or documented workaround only if a
   real laptop test shows a concrete failure (Radeon 530, Wi-Fi variant,
   touchpad, suspend, audio).
7. **Release guard:** do not create a `stable-v*` tag or call the edition
   stable until levels H–J have real evidence. The workflow release job only
   runs after CI passes.

## Rules to keep

- Do not claim a driver, stability level or boot stage works without evidence.
- Do not disable security mechanisms just to improve performance.
- Do not add aggressive kernel patches, overclocking or undervolting.
- Do not use Samsung One UI names, binaries or fake components.
- Preserve Alpha 1, Alpha 2 and Experimental branches and reports.
