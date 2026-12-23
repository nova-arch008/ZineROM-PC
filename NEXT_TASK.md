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
  - Size 2,872,836,096 bytes
  - SHA-256 `2a8a9f17071b870a3e245b571d210f2cc47448471ff831c3028567c33cd20948`
- Boot menu: `overlay/stable/grub.cfg` — default Live with exact upstream
  command line; Installer hint; persistent live; Intel UHD 620 only
  (`amdgpu.modeset=0`); safe graphics (`nomodeset`); Diagnostics; Recovery
  (installed system, shim, Windows, firmware settings, reboot, power off);
  Help.
- Validation: `scripts/validate-iso-stable.sh` **61/61 passed locally**.
- Static audit: `scripts/test-stable-static.sh` passed locally (static
  evidence only).
- CI: `.github/workflows/stable-edition-iso.yml` added. **First run result not
  recorded yet.**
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
7. Built ISO locally and passed validation 61/61.
8. Updated README, BUILD_STATUS, HARDWARE_COMPATIBILITY, KNOWN_ISSUES,
   INSTALLATION, TESTING, CHANGELOG, architecture docs.

## Remaining tasks (priority order)

1. **Push branch and run CI.** Push `development/stable-edition`; wait for
   workflow run; download and inspect QEMU evidence; record run ID, result and
   artifact names in `BUILD_STATUS.md`, `TESTING.md`, `NEXT_TASK.md`.
2. **Physical laptop test (levels D–G):** boot Ultra Stable live ISO on the
   Lenovo IdeaPad 330-15IKB (81DE), UEFI, Secure Boot off first. Record:
   - desktop, keyboard, touchpad
   - Intel UHD 620 display, brightness, video
   - Radeon 530 behavior with default and `amdgpu.modeset=0` entries
   - audio, Wi-Fi card model, Bluetooth, Ethernet
   - ACPI, thermal, suspend/resume
   Update `HARDWARE_COMPATIBILITY.md` and `TESTING.md` with real results.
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
   and capture screenshots. TCG in this environment is slow.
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
