# ZineROM PC — Next Task / Checkpoint

Last updated: 2026-12-26 (Ultra Stable Edition, branch `development/stable-edition`)

## Current checkpoint

- Branch: `development/stable-edition`.
- Base: **CapivaOS / LineageOS 24.0 for x86_64 PCs**, Android 17, upstream
  build `lineage-pc-combined-20261223-0927.iso` (2026-12-23), size
  2,872,739,840 bytes, SHA-256
  `d71adf7cd67b90939984bf305477c568cea490c138b4c493253e4c611f3df9fd`.
  Pin: `config/base-stable.env`.
- Local ISO: `out/ZineROM-PC-UltraStable-x86_64.iso`, 2,872,836,096 bytes,
  SHA-256 `b6d00bbbc6b283f37352586266a3147aa8943ed41ea5ccdde97498f3e2505799`.
- Validation: **61/61 passed**. Static audit: **63/63 passed** (static only).
- CI run **`52009982275`** (commit `9bc1204`): **success**.
  - Build, 61-check validation, 63/63 static audit, QEMU test and artifact
    upload passed.
  - ISO artifact: `ZineROM-PC-UltraStable-x86_64`, 2,542,047,572 bytes.
  - Evidence artifact: `zinerom-ultrastable-evidence`, 947,640 bytes.
  - QEMU result: **`ANDROID-LAUNCHER-VERIFIED`** (`launcher_verified=1`,
    `verified=1`, `settings_opened=1`, `launcher_after_home=1`).
  - ADB approved by on-screen QMP click at 21:24:18 UTC; launcher foreground;
    Settings opened as a desktop window; returned home; final frame
    desktop-like (nonblack 0.9997, 6,441 colors); no Watchdog/display block.
  - Release job skipped (no `stable-v*` tag; expected).
- The QEMU desktop verification is **diagnostic only**. Physical laptop and
  installer remain untested.

## Completed in this cycle

1. Selected and pinned Android 17 CapivaOS base; wrote base selection doc.
2. Created Ultra Stable GRUB menu, readme, Secure Boot note, build/validate
   scripts, static audit and CI workflow with guarded release job.
3. Built ISO; passed validation and static audit.
4. Investigated QEMU TCG rendering failures; moved harness to
   `virtio-vga-gl` + host GL on Xvfb, Xvfb `xwd` frame capture, dynamic
   Watchdog marker checks and RAM logcat context.
5. Added ADB/UI Automator automation driver and iterated on ADB approval and
   Settings detection:
   - fixed `adb get-state` unauthorized parsing;
   - added no-disconnect keyboard tries and exact Allow click coordinates;
   - detected Settings as a separate desktop window/activity;
   - added USB tablet + QMP absolute clicks for the on-screen ADB dialog;
   - fast `UsbDebuggingActivity` dismissal and System UI ANR handling.
6. Rewrote `README.md` for the product goal and updated docs with actual
   verification status.
7. CI run `52009982275` verified the Android launcher desktop, Settings app
   and return home in QEMU.

## Remaining tasks (priority order)

1. **Physical laptop test (levels D–G):** boot Ultra Stable live ISO on the
   Lenovo IdeaPad 330-15IKB (81DE), UEFI, Secure Boot off first. Record:
   - desktop, keyboard, touchpad
   - Intel UHD 620 display, brightness, video
   - Radeon 530 behavior with default and `amdgpu.modeset=0` entries
   - audio, Wi-Fi card model, Bluetooth, Ethernet
   - ACPI, thermal, suspend/resume
   Update `HARDWARE_COMPATIBILITY.md` and `TESTING.md` with real results.
2. **Installer disk test (levels H–I):** use a real disk or virtual disk.
   Create a dedicated 90 GB partition. Run PcInstaller. Verify Windows, ESP
   and recovery partitions are untouched. Reboot installed system. Verify
   rollback/previous-system entry. Do not format unrelated partitions.
3. **Recovery runtime test (level K):** simulate a failed Android boot and
   verify the GRUB previous-system fallback and the live-ISO Recovery/rescue
   menu actions.
4. **Stability test (level J):** on the laptop, run sustained checks: app
   launches, UI smoothness, memory use (`free`, `/proc/swaps`), zram active,
   BFQ scheduler, temperature, suspend/resume cycle, reboot, shutdown, audio
   and network after resume. Record measured results. Do not claim "zero lag"
   or "100% stable".
5. **Hardware fixes:** add a boot option or documented workaround only if a
   real laptop test shows a concrete failure (Radeon 530, Wi-Fi variant,
   touchpad, suspend, audio).
6. **Release guard:** do not create a `stable-v*` tag or call the edition
   stable until levels H–J have real hardware evidence.

## Rules to keep

- Do not claim a driver, stability level or boot stage works without evidence.
- QEMU results are never laptop evidence.
- Do not disable security mechanisms just to improve performance.
- Do not add aggressive kernel patches, overclocking or undervolting.
- Do not use Samsung One UI names, binaries or fake components.
- Preserve Alpha 1, Alpha 2 and Experimental branches and reports.
