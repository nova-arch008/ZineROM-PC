# ZineROM PC - Build Status

Last updated: 2026-12-23 (Experimental / Android 17 branch)

## Current state

| Item | Status |
|---|---|
| GitHub repository | **`nova-arch008/ZineROM-PC`** (public) |
| Current branch | **`development/experimental`** (from `development/alpha-1`) |
| Preserved branches | `development/alpha-1` (Alpha 1 + Alpha 2), `main` (seed) |
| **Experimental base** | LineageOS 24.0 for x86_64 PCs (CapivaOS), Android 17 (API 37), Linux 7.2, Mesa 26.3.6 (iris, radeon/radeonsi, radv), minigbm, drm_hwcomposer, UEFI + BIOS + Secure Boot (shim + MOK). Pinned in `config/base-experimental.env`. |
| Base snapshot | Upstream `lineageos-pc-latest.iso` as served 2026-12-23, 2,872,686,592 bytes, SHA-256 `cf382f1663ecb2fb4ab7200537f5b6672917cdf3b2b7689b0f601f4533598d4c`. Verified: Android 17, SDK 37, security patch 2026-12-01, fingerprint `LineageOS/lineage_pc_x86_64/pc_x86_64:17/CP2A.260605.016/202612221705:userdebug/test-keys`. |
| **Experimental ISO** | **BUILT locally**: `out/ZineROM-PC-Experimental-x86_64.iso`, 2,872,770,560 bytes, SHA-256 `56f8ff8243ff95c311847271edbc1bbf677eeffe2c5884b3afc3be4c8338d5b4` (+ `.sha256`). Remaster keeps kernel, initrd, `system.img`, shim, GRUB and boot records byte-identical. New menu/readme/Secure Boot note only. |
| Experimental validation | **55/55 checks passed** (levels C/D, local). Includes boot menu, recovery/diagnostics entries, kernel/initrd/system sizes, EROFS magic and build.prop identity. CI validation also passed (52/52 structure checks; build.prop checks skipped without `SYS_ROOT`). |
| Experimental CI | **PASSING**: run `51342185211` (commit `e728d67`, job `experimental-a17`) completed `success`: base download + SHA-256 check, build, structure validation, 10-minute advisory QEMU UEFI test, ISO artifact `ZineROM-PC-Experimental-x86_64` (2,542,037,193 bytes), evidence artifact `zinerom-experimental-qemu-evidence` (223,520 bytes). |
| Experimental QEMU UEFI (advisory) | **PARTIAL**: OVMF -> ZineROM Experimental GRUB menu -> kernel/initrd -> pc-init -> Android init -> zygote resource preload; boot log screen at 586.43 s under TCG (no KVM). Desktop not reached in 600 s. No kernel panic. Evidence: CI artifact and `docs/qemu-experimental-result.txt`. |
| Physical laptop test | **NO** (levels H-I not reached) |
| Installer test | **NO** on real/virtual disk (levels J-K not reached) |
| Genuine Samsung One UI | **Not possible** on this x86_64 laptop with public firmware/tools. Report: `docs/ONEUI9_PORT_FEASIBILITY.md`. |

## Verification levels (A-K)

| Level | Meaning | Experimental status |
|---|---|---|
| A | Source verified | **PASS** - pinned ISO SHA-256 and `system/build.prop` checked |
| B | Build completed | **PASS** - remaster completed locally with xorriso |
| C | ISO generated | **PASS** - `out/ZineROM-PC-Experimental-x86_64.iso` + `.sha256` |
| D | ISO structure validated | **PASS** - 55/55 checks |
| E | UEFI boot verified | **PARTIAL** - QEMU OVMF UEFI boot of this ISO verified (GRUB -> kernel -> Android init); physical laptop UEFI not tested |
| F | Android userspace started | **PARTIAL** - QEMU TCG reached Android init and zygote preload; desktop not reached |
| G | Desktop displayed | **NOT TESTED** - desktop not reached in 600 s TCG QEMU run |
| H | Physical laptop boot verified | **NOT TESTED** - needs the IdeaPad |
| I | Hardware acceleration verified | **NOT TESTED** - needs the IdeaPad |
| J | Installation verified | **NOT TESTED** - needs real/virtual disk test |
| K | Installed system reboot verified | **NOT TESTED** - needs install test |

QEMU is diagnostic only and cannot replace physical laptop evidence.

## Findings from base and installer inspection (2026-12-23)

- The upstream `lineageos-pc-latest.iso` changed on 2026-12-23. Old Alpha 2
  image: 2,871,074,816 bytes, SHA-256 `2209ed28...1992c7`. New Experimental
  image: 2,872,686,592 bytes, SHA-256 `cf382f16...984c`. Alpha 2 pin is kept
  in `config/base-a17.env`; Experimental uses the new pin. Rebuilds need an
  archived copy because the URL is moving.
- New `system.img` contains 4,808 kernel modules and 4,177 firmware files.
  Target-relevant static evidence: `i915.ko` + Kaby Lake `i915/kbl_*`
  firmware; `amdgpu.ko`/`radeon.ko` + Polaris 12 firmware; `snd-hda-intel.ko`;
  `iwlwifi.ko`/`iwlmvm.ko` + Intel 7265/3160 firmware; `ath10k_pci.ko` +
  QCA9377 firmware; `rtw88_8821ce.ko` + RTL8821C firmware; `r8169.ko`;
  `elan_i2c.ko`; `i2c-hid-acpi.ko`; `btusb.ko`. This is static evidence only.
- Upstream `PcInstaller` refuses BitLocker, LUKS, LVM, RAID, encrypted, ISO
  and live-USB partitions; asks for confirmation before writing; adds a
  partition from free space only after confirmation; keeps other partitions
  and the ESP; writes `EFI/LineageOS` boot files and a Windows chainload
  entry. It does **not** enforce the 80-90 GB target; prepare the partition.
- Installed-system menu title is upstream `LineageOS` (written by
  `pc-installd`). ZineROM branding is in the live ISO menu only.

## Alpha 2 and Alpha 1 archive (preserved on `development/alpha-1`)

- Alpha 2 (Android 17, old base SHA-256 `2209ed28...1992c7`): ISO
  `out/ZineROM-PC-Alpha2-A17-x86_64.iso`, 2,871,197,696 bytes, SHA-256
  `9fb72b950c68c112d0ecc8005b05d76e2510d8a71e883ed793c6a32abc184c9a`,
  validation 43/43. CI run `51035825100` success. QEMU OVMF UEFI reached
  Android init and zygote preload in 12 min under TCG; no desktop.
- Alpha 1 (Android 13, Bliss OS): ISO 2,344,222,720 bytes, SHA-256
  `c5545565...f78ee843`, validation 39/39, installer tests 40/40 and 53/53,
  CI run `50912938985` success.

## Blockers / what is not done

1. Physical test on the IdeaPad 330-15IKB: needs the user's laptop.
2. Installer test (dedicated 80-90 GB partition, Windows/ESP preserved,
   installed boot): needs a real or virtual disk test.
3. QEMU without KVM: TCG is slow; full desktop needs KVM.
4. Installed-system branding: upstream `pc-installd` writes `LineageOS`
   titles; changing it needs a rebuilt system image or patched binary.
5. 80-90 GB minimum is a project rule, not an upstream installer limit.
6. Secure Boot: kernel/GRUB use the upstream builder key. Enroll it in
   MokManager or turn Secure Boot off.

## Next steps

See `NEXT_TASK.md` for the full checkpoint and priority order.
