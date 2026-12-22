# ZineROM PC - Build Status

Last updated: 2026-12-22 (Alpha 2 / Android 17 migration; One UI 7/8/9 feasibility)

## Current state

| Item | Status |
|---|---|
| GitHub repository | **`nova-arch008/ZineROM-PC`** (public). Connected GitHub account is `nova-arch008`; `ZineFather/ZineROM-PC` does not exist and this account cannot create it. |
| Branch | `development/alpha-1` (all work; main = Day 1 seed). Earlier commits kept. Latest Alpha 1 commit: `60161fd`. |
| **Primary base (Alpha 2)** | **LineageOS 24.0 for x86_64 PCs (CapivaOS) = Android 17, API 37**, kernel 7.2.15-lineage-pc, Mesa 26 (iris/radeon/radv), minigbm, drm_hwcomposer, UEFI + BIOS + Secure Boot (shim + MOK). Pinned in `config/base-a17.env`. |
| Alpha 1 base (kept as archive) | Bliss OS 16.9.7, Android 13, kernel 6.1.112. Scripts, overlay, installer patches and docs stay in the repo. Not the target generation any more. |
| Android 17 base ISO | `lineage-pc-combined-20261221-1630.iso`, 2,871,074,816 bytes, SHA-256 `2209ed2820ae0262796259a2e3fcce809b87f3b7c34e57f11a9d7237251992c7`. Verified from `system.img`: `ro.build.version.release=17`, `sdk=37`, fingerprint `LineageOS/lineage_pc_x86_64/pc_x86_64:17/CP2A.260605.016/202612211630:userdebug/test-keys`. |
| **Alpha 2 ISO (Android 17)** | **BUILT locally** with `scripts/build-iso-a17.sh`: `out/ZineROM-PC-Alpha2-A17-x86_64.iso`, 2,871,197,696 bytes, SHA-256 `9fb72b950c68c112d0ecc8005b05d76e2510d8a71e883ed793c6a32abc184c9a`. Remaster keeps kernel, initrd, system.img, shim, GRUB and boot records byte-identical; replaces the GRUB menu, Secure Boot note, adds ZineROM readme. |
| Alpha 2 ISO validation | **43/43 checks passed** (level C, local). |
| Alpha 2 CI workflow | **PASSING**: run `51035825100` (commit `69bec00`) completed `success`: base download + SHA-256 check, remaster, 43/43 validation, 10-minute QEMU UEFI test, ISO artifact upload, QEMU evidence upload. First run `51031320072` failed only on the evidence upload step (invalid `if-no-files-found: warning`); fixed to `warn` in `69bec00`. |
| Alpha 2 QEMU test (level D) | **PARTIAL**: OVMF UEFI -> ZineROM GRUB menu -> Live entry -> Linux 7.2.15-lineage-pc -> pc-init -> Android init -> zygote resource preload; boot log screen "LineageOS for PCs :: booting" at 708 s under TCG (no KVM). Desktop UI not reached in 12 min. Direct-kernel serial run started Android init too (no panic, `-cpu max`). |
| Original ZineROM Home UI (Android 17) | **NOT BUILT; NOT A SUBSTITUTE FOR GENUINE ONE UI.** Alpha 2 runs the LineageOS PC desktop. `docs/ONE_UI_9_A17_COMPATIBILITY.md` describes it only as a separate idea. The owner rejected theming LineageOS. |
| Samsung One UI donors | One UI 9: **Galaxy S26 Ultra SM-S948B** (`S948BXXS7BZL3`) and **Galaxy S23 Ultra SM-S918B** (`S918BXXSAGZL3`). One UI 8: **Galaxy S23 SM-S911B** (`S911BXXS9EZCI`). Research references only. Report: `docs/SAMSUNG_DONOR_RESEARCH.md`. |
| Genuine Samsung One UI port (One UI 7, 8, 9) | **CANNOT BE BUILT** as a native x86_64 OS on the IdeaPad with public firmware/tools. All three are ARM64-only with closed Samsung framework, Samsung HALs/kernel/TrustZone and no redistribution rights. Most viable hypothetical candidate: **One UI 8 (Android 16)**, still blocked. Report: `docs/ONEUI9_PORT_FEASIBILITY.md`. |
| Physical laptop test | **NO** (level E not reached) |

## Verification labels (Alpha 2, Android 17)

- **A. Source integration:** YES (verified upstream Android 17 ISO extracted, SHA-256 checked, build.prop checked).
- **B. Compilation / ISO generation:** YES (local remaster; upstream system is prebuilt and unchanged).
- **C. ISO structurally validated:** YES, 43/43 (local).
- **D. QEMU boot:** PARTIAL (UEFI path reached Android init and zygote preload; desktop UI not reached under TCG). Details in `docs/TESTING.md`.
- **E. Physical Lenovo laptop boot:** NO.
- **F. Installation:** NO. **G. Installed system boots:** NO. **H. Drivers verified on hardware:** NO.

## Alpha 1 status (archived, Android 13)

Alpha 1 remains buildable and validated on the Bliss OS base: local ISO
SHA-256 `c5545565...f78ee843`, validation 39/39, installer tests 40/40 and
53/53, CI run `50912938985` success with ISO artifact, QEMU TCG reached only
the initrd console. Details in `docs/TESTING.md`.

## What is not done / blockers

1. Physical test on the IdeaPad 330-15IKB: needs the user's laptop.
2. QEMU without KVM: TCG is very slow (zygote preload after ~12 min). A host
   with KVM is needed for a full desktop test in QEMU.
3. Original ZineROM Home APK for Android 17: not built (needs Android 17
   SDK platform jar and build tools; no Android build tools in sandbox).
4. Secure Boot: ZineROM does not own the upstream signing key. Users enroll
   the upstream key in MokManager or turn Secure Boot off.
5. GitHub Actions cannot build Android 17 from source within a reasonable
   time/disk budget; the workflow remasters the verified upstream ISO.

## Next steps

1. Owner decision on the objective: genuine One UI only (blocked at research
   stage, no ISO possible) or a clearly labelled non-One UI native system.
2. Boot `out/ZineROM-PC-Alpha2-A17-x86_64.iso` on the IdeaPad: UEFI, Secure
   Boot off, Live entry. Record display, keyboard, touchpad, Wi-Fi, sound.
   This is the Android 17 baseline, not One UI.
3. Run Installer app -> dedicated 80-90 GB ext4 partition -> reboot into
   installed system; record `HARDWARE_COMPATIBILITY.md`.
4. Test QEMU/KVM on a host with virtualization (preliminary testing only).
