# ZineROM PC Ultra Stable Edition — Testing Report

Last updated: 2026-12-26
Branch: `development/stable-edition`
Base: CapivaOS / LineageOS 24.0 PC, `lineage-pc-combined-20261223-0927.iso`
(Android 17, x86_64)

## Verification levels

| Level | Meaning | Status | Evidence |
|---|---|---|---|
| A | Build successful | **PASS** (local + CI) | Pinned base size + SHA-256 verified; xorriso remaster completed locally and in CI |
| B | ISO generated | **PASS** (local + CI) | Artifact `ZineROM-PC-UltraStable-x86_64` uploaded (2,542,047,572 bytes, includes `.sha256`) |
| C | ISO validated | **PASS** (local + CI) | 61/61 validation checks; static audit 63/63; `fsck.erofs` passed |
| D | UEFI boot verified | **PASS (QEMU diagnostic only)** | OVMF UEFI -> ZineROM GRUB menu -> kernel -> Android init; **laptop UEFI untested** |
| E | Android first boot | **PASS (QEMU diagnostic only)** | Run `52009982275`: `boot_completed=1`, `device_provisioned=1`, setup complete for user 10 and user 0; no Watchdog block; **laptop untested** |
| F | Android desktop verified | **PASS (QEMU diagnostic only)** | Run `52009982275`: launcher foreground, Settings opened as a desktop window, returned home, desktop-like frame; **NOT VERIFIED ON LAPTOP** |
| G | Hardware drivers verified | **NOT TESTED** | Needs physical laptop |
| H | Installation and Windows preservation | **NOT TESTED** | Needs real or virtual disk test |
| I | Installed system boot / dual-boot | **NOT TESTED** | Needs installed-system test |
| J | Reboot, shutdown, stability | **NOT TESTED** | Needs laptop runtime tests |
| K | Recovery after failed Android boot | **NOT TESTED at runtime** | Live ISO recovery/rescue menu is documented and validated statically |

QEMU is diagnostic only. QEMU results never prove laptop hardware, drivers,
installation, Windows preservation or stability. The CI runner has no KVM, so
the QEMU test uses TCG (4 vCPUs, 6 GB RAM) with `virtio-vga-gl` and host Mesa
GL on Xvfb.

## Latest CI run — `52009982275` (success)

- Workflow: `Ultra Stable Edition - Android 17 ISO`
- Trigger: push of commit `9bc12045f0fcb245c2427a7ae34df64c30bbb123`
- Conclusion: **success** (build, validation, 63-check static audit, QEMU test,
  artifact upload; release job skipped because there is no `stable-v*` tag)
- Artifacts:
  - ISO: `ZineROM-PC-UltraStable-x86_64`, 2,542,047,572 bytes
  - Evidence: `zinerom-ultrastable-evidence`, 947,640 bytes
- QEMU result: `ANDROID-LAUNCHER-VERIFIED`

Key evidence from `out/qemu-stable/` in the evidence artifact:

- `desktop-state.txt`:
  - `adb_authorized=1`, `boot_completed=1`
  - `launcher_activity=com.android.launcher3/.uioverrides.QuickstepLauncher`
  - `device_provisioned=1`, `user_setup_complete_user10=1`,
    `user_setup_complete_user0=1`
  - `settings_opened=1`, `settings_activity=Window #8 Window{... Splash Screen
    com.android.settings}`; `settings-window.txt` shows
    `com.android.settings/.homepage.SettingsHomepageActivity` in a visible
    freeform task
  - `launcher_after_home=1`, `launcher_verified=1`, `verified=1`
  - `reason=launcher_visible_and_settings_opened`
  - `auth_method=click:856,514`, `auth_clicks_tried=17`
- `result.txt`:
  - `screenshots=7 distinct_frames=7`
  - `guest_ram_markers=watchdog_kill=0 watchdog_blocked=0
    displaymanager_blocked=0 boot_display_call=0 surfaceflinger_compose=0
    surfaceflinger_bootanim=0 drmhwc_fb_error=0 boot_completed_marker=1
    watchdog_kill_log=0`
  - `latest_frame: 1280x800 nonblack_pixels=1023688
    nonblack_fraction=0.9997 distinct_colors=6441 desktop_like=True`
  - `result: ANDROID-LAUNCHER-VERIFIED (launcher_verified=True,
    desktop-like frame=True, panic=False, watchdog_or_display_block=False)`
- Screenshots in the evidence artifact:
  - `adb-settings.png`: Settings home window over the Android desktop
  - `adb-launcher-home.png` and `latest.png`: Android launcher home screen
    with wallpaper, clock, Trash, status bar and dock
  - `adb-launcher.png` was captured before the first launcher frame drew
    (mostly black bar); the launcher is visible in `adb-launcher-home.png`
    and `latest.png`
- `automation.log` timeline (UTC): ADB connected at 21:23:37, ADB approved by
  on-screen click at 21:24:18, launcher foreground at 21:24:55, Settings
  opened at 21:25:48, returned home at 21:26:04, desktop verification passed
  at 21:26:12.

The ADB approval UI is on-screen and was driven by QMP absolute tablet clicks
(`usb-tablet` + `input-send-event`) with xdotool/keyboard as fallback. This is
test-harness automation only; it does not change the installed OS.

### Earlier QEMU diagnostic runs

- `51577767530` (success): reached the first-boot Setup Wizard in QEMU with no
  Watchdog kill; launcher UI not yet shown.
- `51666525638`, `51673714103`, `51679133310`, `51998834324`, `52001470009`,
  `52006839742`: progress and failures in ADB approval / Settings detection.
  Root causes fixed in commits `a784680`, `a7f3041`, `8d642f1`, `459df629`,
  `2b5a853`, `9bc1204`:
  - ADB state parsing lost the `unauthorized` text.
  - ADB keyboard focus was reset by transport disconnects between key tries.
  - Settings opens as a separate desktop window while the launcher activity
    can stay topResumed; now Settings windows/activities are checked.
  - On-screen pointer clicks now use QMP absolute events on a USB tablet.

## Local build and validation

Base verification:

- Upstream ISO: `lineage-pc-combined-20261223-0927.iso`
- Size: 2,872,739,840 bytes
- SHA-256: `d71adf7cd67b90939984bf305477c568cea490c138b4c493253e4c611f3df9fd`
- Kernel `7.2.15-lineage-pc`, initrd 21,544,460 bytes, `system.img`
  2,810,761,216 bytes (EROFS), 4,808 modules, 4,178 firmware files
- `build.prop`: Android 17, SDK 37, security patch 2026-12-01,
  fingerprint `LineageOS/lineage_pc_x86_64/pc_x86_64:17/CP2A.260605.016/202612230927:userdebug/test-keys`

Build output (local, rebuilt 2026-12-24 with the same overlay):

- ISO: `out/ZineROM-PC-UltraStable-x86_64.iso`, 2,872,836,096 bytes
- SHA-256: `b6d00bbbc6b283f37352586266a3147aa8943ed41ea5ccdde97498f3e2505799`

Validation: `scripts/validate-iso-stable.sh` — **61 passed, 0 failed**.
Checks include ISO size/hash, El Torito BIOS/UEFI images, hybrid MBR/GPT,
required files, boot menu entries (no Auto Install entry), exact upstream
kernel command line on default entry, pinned kernel/initrd/system sizes,
`fsck.erofs` integrity, and `build.prop` identity.

Static audit: `scripts/test-stable-static.sh` — **63 passed, 0 failed**.
Static evidence only: installer safety strings, 90 GB docs, zram/BFQ tuning,
target modules/firmware, graphics stack files, QEMU harness and CI checks.
Module/firmware presence does not prove a driver works.

## Required test items

| # | Test | How tested | Result |
|---|---|---|---|
| 1 | ISO integrity | Size + SHA-256 + xorriso layout | **PASS** |
| 2 | UEFI boot structure | El Torito UEFI/BIOS, hybrid MBR/GPT, shim/GRUB; QEMU OVMF boot in CI | **PASS (QEMU only)**; laptop untested |
| 3 | Kernel and initramfs | Pinned sizes, bzImage magic, `pc-init` in initrd | **PASS** |
| 4 | Android system image | EROFS magic, `fsck.erofs`, build.prop identity | **PASS** |
| 5 | Installer safety | Static strings of PcInstaller/pc-installd; menu has no Auto Install | **PASS (static)**; runtime untested |
| 6 | Partition detection | Static installer strings only; no disk test yet | **NOT TESTED** (runtime) |
| 7 | Filesystem integrity | `fsck.erofs` on extracted `system.img` | **PASS** |
| 8 | Boot reliability | QEMU run `52009982275`: boot completes, no Watchdog block; no laptop boot | **PARTIAL (QEMU only)** |
| 9 | Memory consumption | zram configuration checked; no runtime measurement | **NOT TESTED** (runtime) |
| 10 | Graphics initialization | Static modules/firmware/Mesa/drm_hwcomposer checks only | **NOT TESTED** (runtime laptop) |
| 11 | Android userspace | QEMU run `52009982275`: boot complete, setup complete, launcher foreground | **PASS (QEMU only)** |
| 12 | Desktop startup | QEMU run `52009982275`: launcher home, Settings opened, return home | **PASS (QEMU only)**; laptop untested |
| 13 | Reboot | No runtime test yet | **NOT TESTED** |
| 14 | Shutdown | No runtime test yet | **NOT TESTED** |
| 15 | Installation + Windows/ESP preservation | No disk test yet | **NOT TESTED** |
| 16 | Dual-boot selection | No installed-system test yet | **NOT TESTED** |

## CI workflow

Workflow: `.github/workflows/stable-edition-iso.yml`
Triggers: push to `development/stable-edition` for build files, manual
dispatch, and `stable-v*` tags for release.

Steps: cache/verify pinned base, build, validate (with extracted `SYS_ROOT` and
`fsck.erofs`), static audit (63 checks), 30-minute desktop-required QEMU UEFI
test (TCG + `virtio-vga-gl` on Xvfb with host Mesa GL, 4 vCPUs, 6 GB RAM),
upload ISO and evidence. The QEMU step fails on a kernel panic, Watchdog or
display block, or missing launcher/Settings evidence. Release job runs only
after the build job passes and only on a `stable-v*` tag.

## Reproduce locally

```bash
source config/base-stable.env
CACHE=/tmp/work/dl bash scripts/build-iso-stable.sh

mkdir -p work/sysroot /tmp/work/inspect
xorriso -indev out/ZineROM-PC-UltraStable-x86_64.iso -osirrox on \
  -extract /lineage/system.img /tmp/work/inspect/system.img
fsck.erofs --extract=work/sysroot /tmp/work/inspect/system.img

SYS_ROOT=$PWD/work/sysroot bash scripts/validate-iso-stable.sh \
  out/ZineROM-PC-UltraStable-x86_64.iso
SYS_ROOT=$PWD/work/sysroot bash scripts/test-stable-static.sh

QTIME=1800 SHOT_EVERY=60 CPUS=4 MEM=6144 OUTDIR=out/qemu-stable \
  bash scripts/test-qemu-a17.sh out/ZineROM-PC-UltraStable-x86_64.iso
```

The QEMU test needs `qemu-system-x86_64` with OpenGL/GUI modules, OVMF, Xvfb
with GLX, Mesa, `xwd`, `xdotool` and `adb`. It boots the GRUB entry
"Debug: ADB over the network (TCP 5555)", approves the ADB key on screen, and
requires the launcher plus Settings app evidence.

## Archived test records

- Full CI QEMU result for run `52009982275`: `docs/qemu-stable-result.txt`
- Experimental Android 17 (2026-12-23): `docs/qemu-experimental-result.txt`;
  details in git history (`development/experimental`).
- Alpha 2 and Alpha 1: preserved on `development/alpha-1` and in git history.
