# ZineROM PC — Build Status

Last updated: 2026-12-26 (Ultra Stable Edition / Android 17 branch)

## Current state

| Item | Status |
|---|---|
| GitHub repository | **`nova-arch008/ZineROM-PC`** (public) |
| Current branch | **`development/stable-edition`** |
| Preserved branches | `development/experimental`, `development/alpha-1` (Alpha 1 + Alpha 2), `main` |
| Edition | **Ultra Stable Edition** — stability-first, target laptop Lenovo IdeaPad 330-15IKB (81DE) |
| **Selected base** | **CapivaOS / LineageOS 24.0 for x86_64 PCs**, Android 17 (API 37), upstream build `lineage-pc-combined-20261223-0927.iso` (2026-12-23). Android 16 was evaluated; no ready maintained Android 16 PC image exists. See `docs/STABLE_BASE_SELECTION.md`. |
| Base snapshot | 2,872,739,840 bytes; SHA-256 `d71adf7cd67b90939984bf305477c568cea490c138b4c493253e4c611f3df9fd`; kernel `7.2.15-lineage-pc`; Android 17; SDK 37; security patch 2026-12-01; fingerprint `LineageOS/lineage_pc_x86_64/pc_x86_64:17/CP2A.260605.016/202612230927:userdebug/test-keys`. Pinned in `config/base-stable.env`. |
| **Ultra Stable ISO** | Local: `out/ZineROM-PC-UltraStable-x86_64.iso`, 2,872,836,096 bytes, SHA-256 `b6d00bbbc6b283f37352586266a3147aa8943ed41ea5ccdde97498f3e2505799` (+ `.sha256`), rebuilt 2026-12-24 with the same remaster overlay (boot menu, readme and Secure Boot note only). CI artifact from run `52009982275`: 2,542,047,572 bytes. |
| Validation | **61/61 passed** locally and in CI (levels A-C), including `fsck.erofs`, pinned kernel/initrd/system sizes, build.prop identity, recovery and diagnostics entries. |
| Static audit | **63/63 PASS (static)** — installer safety strings, 90 GB docs, zram/BFQ tuning, target modules and firmware, QEMU harness and CI checks. Static only, not hardware tests. |
| CI | Run **`52009982275`** (commit `9bc1204`) **success**: build, 61-check validation, 63/63 static audit, QEMU UEFI test and artifact upload passed. Release job skipped (no `stable-v*` tag; expected). |
| QEMU UEFI (diagnostic) | Run `52009982275`: OVMF -> ZineROM GRUB menu -> kernel/initrd -> Android 17. ADB approved on screen at 21:24:18 UTC; `boot_completed=1`, `device_provisioned=1`, `user_setup_complete=1` (user 10 and user 0); launcher `com.android.launcher3/.uioverrides.QuickstepLauncher` in foreground; Settings opened as a desktop window (`com.android.settings/.homepage.SettingsHomepageActivity`, visible freeform task); returned home; final 1280x800 frame desktop-like (nonblack 0.9997, 6,441 colors). Result: **`ANDROID-LAUNCHER-VERIFIED`**. Dynamic Watchdog kill log=0, 70 s block=0, `DisplayManagerService.onBootPhase`=0, `Output::composeSurfaces`=0, `drmhwc` fb error=0. QEMU only; not laptop evidence. |
| Physical laptop test | **NOT DONE** (levels D-J not reached on hardware) |
| Installer disk test | **NOT DONE** on real or virtual disk (levels H-I) |
| Samsung One UI | **Cancelled objective. Not supported.** |

## Verification levels (Ultra Stable Edition)

| Level | Meaning | Status |
|---|---|---|
| A | Build successful | **PASS** (local + CI run `52009982275`) |
| B | ISO generated | **PASS** (local ISO + CI artifact) |
| C | ISO validated | **PASS** (61/61 validation; 63/63 static audit; `fsck.erofs`) |
| D | UEFI boot verified | **PASS (QEMU diagnostic only)** — OVMF UEFI -> ZineROM menu -> kernel -> Android init; laptop UEFI untested |
| E | Android first boot | **PASS (QEMU diagnostic only)** — run `52009982275`: boot complete, provisioning complete, no Watchdog block; laptop untested |
| F | Desktop verified | **PASS (QEMU diagnostic only)** — run `52009982275`: launcher home, Settings window opened, returned home, desktop-like frame; **NOT VERIFIED ON LAPTOP** |
| G | Hardware drivers verified | **NOT TESTED** — needs physical laptop |
| H | Installation verified | **NOT TESTED** — needs real or virtual disk |
| I | Installed system boot verified | **NOT TESTED** |
| J | Stability testing completed | **NOT TESTED** |

QEMU is diagnostic only and cannot replace physical laptop evidence.

## How the QEMU desktop check works

- The CI test boots the GRUB diagnostics entry
  "Debug: ADB over the network (TCP 5555)" under OVMF UEFI.
- QEMU runs TCG (no KVM on the runner), 4 vCPUs, 6 GB RAM,
  `-device virtio-vga-gl` and `-display sdl,gl=on` on Xvfb with host Mesa GL.
- A USB tablet and QMP socket are added for absolute pointer events.
- `scripts/qemu-desktop-drive.py` waits for ADB, approves the on-screen ADB
  dialog by clicking Allow through QMP (xdotool and keyboard fallback), checks
  `boot_completed`, provisioning and setup-complete settings, requires the
  launcher in the foreground, opens Settings, verifies the Settings
  window/activity, returns home with HOME, and writes `desktop-state.txt`.
- `scripts/test-qemu-a17.sh` captures Xvfb frames with `xwd`, scans guest RAM
  for dynamic Watchdog/display-block markers, and reports
  `ANDROID-LAUNCHER-VERIFIED` only when `launcher_verified=1`, `verified=1`
  and the final frame is desktop-like.

## Installer facts (static)

Upstream `PcInstaller` + `pc-installd` is used unchanged. Static inspection
shows it detects GPT/ESP/Windows Boot Manager, lists Linux partitions, refuses
BitLocker/LUKS/LVM/RAID/live-USB targets, asks for confirmation before writing,
copies Android to `lineage/`, writes `EFI/LineageOS` and adds a Windows
chainload entry. It does **not** enforce the 90 GB target, and its installed
menu title is `LineageOS`. It has not been executed on a real or virtual disk
by ZineROM yet.

## Blockers / what is not done

1. Physical test on the IdeaPad 330-15IKB (levels G): needs the laptop.
2. Installer test on a dedicated 90 GB partition with Windows/ESP preservation
   and installed reboot (levels H-I): needs real or virtual disk.
3. Stability testing (level J): needs real laptop runs with measurements.
4. Recovery runtime test (level K): rescue menu is documented and statically
   validated, but runtime boot recovery is untested.
5. Installed-system branding: upstream `pc-installd` writes `LineageOS`.
6. 90 GB minimum is a project rule, not an upstream installer limit.
7. Secure Boot: kernel/GRUB use the upstream builder key. Enroll it in
   MokManager or turn Secure Boot off.

## Next steps

See `NEXT_TASK.md` for the checkpoint and priority order.
