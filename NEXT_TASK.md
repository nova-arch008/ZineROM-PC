# ZineROM PC — Next Task / Checkpoint

Last updated: 2026-12-23 (Ultra Stable Edition, branch `development/stable-edition`)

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
  - Local SHA-256 `2a8a9f17071b870a3e245b571d210f2cc47448471ff831c3028567c33cd20948`
- Boot menu: `overlay/stable/grub.cfg` — default Live with exact upstream
  command line; Installer hint; persistent live; Intel UHD 620 only
  (`amdgpu.modeset=0`); safe graphics (`nomodeset`); Diagnostics; Recovery
  (installed system, shim, Windows, firmware settings, reboot, power off);
  Help.
- Validation: `scripts/validate-iso-stable.sh` **61/61 passed** locally and
  in CI.
- Static audit: `scripts/test-stable-static.sh` **48/48 passed** locally and
  in CI (static evidence only).
- CI: run **`51431175572` success** (commit `cb9480f`, job `stable-edition`):
  base verify, build, validation, static audit, 15-minute advisory QEMU UEFI
  test, ISO artifact `ZineROM-PC-UltraStable-x86_64` (2,542,047,367 bytes),
  evidence artifact `zinerom-ultrastable-evidence` (11,245 bytes). Release job
  skipped (no `stable-v*` tag; expected).
- QEMU UEFI diagnostic: ZineROM menu -> kernel/initrd -> pc-init -> Android
  init -> **Android boot animation** (15 screenshots, 12 distinct frames,
  900 s, TCG, no KVM, no kernel panic). Desktop not observed in 900 s.
  Evidence: `docs/qemu-stable-result.txt`.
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

## Remaining tasks (priority order)

1. **Physical laptop test (levels D–G):** boot Ultra Stable live ISO on the
   Lenovo IdeaPad 330-15IKB (81DE), UEFI, Secure Boot off first. Record:
   - desktop, keyboard, touchpad
   - Intel UHD 620 display, brightness, video
   - Radeon 530 behavior with default and `amdgpu.modeset=0` entries
   - audio, Wi-Fi card model, Bluetooth, Ethernet
   - ACPI, thermal, suspend/resume
   Update `HARDWARE_COMPATIBILITY.md` and `TESTING.md` with real results.
   Confirm whether the desktop starts on real hardware; the QEMU TCG run did
   not reach it within 900 s.
2. **Installer disk test (levels H–I):** use a real disk or virtual disk.
   Create a dedicated 90 GB partition. Run PcInstaller. Verify Windows, ESP
   and recovery partitions are untouched. Reboot installed system. Verify
   rollback/previous-system entry. Do not format unrelated partitions.
3. **Stability test (level J):** on the laptop, run sustained checks: app
   launches, UI smoothness, memory use (`free`, `/proc/swaps`), zram active,
   BFQ scheduler, temperature, suspend/resume cycle, reboot, shutdown, audio
   and network after resume. Record measured results. Do not claim "zero lag"
   or "100% stable".
4. **QEMU/KVM validation:** if a KVM host is available, run full desktop test
   and capture screenshots. TCG in this environment is too slow to reach the
   desktop in 15 minutes.
5. **Hardware fixes:** add a boot option or documented workaround only if a
   real laptop test shows a concrete failure (Radeon 530, Wi-Fi variant,
   touchpad, suspend, audio).
6. **Release guard:** do not create a `stable-v*` tag or call the edition
   stable until levels H–J have real evidence. The workflow release job only
   runs after CI passes.

## Rules to keep

- Do not claim a driver, stability level or boot stage works without evidence.
- Do not disable security mechanisms just to improve performance.
- Do not add aggressive kernel patches, overclocking or undervolting.
- Do not use Samsung One UI names, binaries or fake components.
- Preserve Alpha 1, Alpha 2 and Experimental branches and reports.
