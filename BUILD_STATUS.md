# ZineROM PC — Build Status

Last updated: 2026-12-23 (Ultra Stable Edition / Android 17 branch)

## Current state

| Item | Status |
|---|---|
| GitHub repository | **`nova-arch008/ZineROM-PC`** (public) |
| Current branch | **`development/stable-edition`** (from `development/experimental`) |
| Preserved branches | `development/experimental`, `development/alpha-1` (Alpha 1 + Alpha 2), `main` |
| Edition | **Ultra Stable Edition** — stability-first, target laptop Lenovo IdeaPad 330-15IKB (81DE) |
| **Selected base** | **CapivaOS / LineageOS 24.0 for x86_64 PCs**, Android 17 (API 37), upstream build `lineage-pc-combined-20261223-0927.iso` (2026-12-23). Android 16 was evaluated; no ready maintained Android 16 PC image exists. See `docs/STABLE_BASE_SELECTION.md`. |
| Base snapshot | 2,872,739,840 bytes; SHA-256 `d71adf7cd67b90939984bf305477c568cea490c138b4c493253e4c611f3df9fd`; kernel `7.2.15-lineage-pc`; Android 17; SDK 37; security patch 2026-12-01; fingerprint `LineageOS/lineage_pc_x86_64/pc_x86_64:17/CP2A.260605.016/202612230927:userdebug/test-keys`. Pinned in `config/base-stable.env`. |
| **Ultra Stable ISO** | **BUILT locally**: `out/ZineROM-PC-UltraStable-x86_64.iso`, 2,872,836,096 bytes, SHA-256 `2a8a9f17071b870a3e245b571d210f2cc47448471ff831c3028567c33cd20948` (+ `.sha256`). Only boot menu, readme and Secure Boot note changed. |
| Validation | **61/61 passed locally** (levels A-C), including `fsck.erofs` integrity, pinned kernel/initrd/system sizes, build.prop identity, recovery and diagnostics entries. |
| Static audit | **48/48 PASS (static)** — installer safety strings, 90 GB docs, zram/BFQ tuning, target modules and firmware. Static only, not hardware tests. |
| CI | **PASSING**: run `51431175572` (commit `cb9480f`, job `stable-edition`) completed `success`: base verification, build, 61-check validation, static audit, 15-minute advisory QEMU UEFI test, artifact upload. Release job skipped (no `stable-v*` tag; expected). |
| QEMU UEFI (advisory) | **PARTIAL**: OVMF -> ZineROM Ultra Stable GRUB menu -> kernel/initrd -> pc-init -> Android init -> Android boot animation (15 screenshots, 12 distinct frames, 900 s, TCG, no KVM). Desktop not observed; no kernel panic. Evidence: CI artifact, `docs/qemu-stable-result.txt`. |
| Physical laptop test | **NOT DONE** (levels D-J not fully reached) |
| Installer disk test | **NOT DONE** on real or virtual disk (levels H-I) |
| Samsung One UI | **Cancelled objective. Not supported.** Genuine One UI 7/8/9 is not technically possible on this x86_64 laptop with public firmware and tools. |

## Verification levels (Ultra Stable Edition)

| Level | Meaning | Status |
|---|---|---|
| A | Build successful | **PASS** (local; base verified + remaster built) |
| B | ISO generated | **PASS** (local `out/ZineROM-PC-UltraStable-x86_64.iso`) |
| C | ISO validated | **PASS** (61/61 local; static audit PASS; fsck.erofs PASS) |
| D | UEFI boot verified | **PASS (QEMU diagnostic only)** — OVMF UEFI -> ZineROM menu -> kernel -> Android init -> boot animation in run `51431175572`; laptop UEFI untested |
| E | Android userspace verified | **PARTIAL (QEMU diagnostic only)** — Android boot animation reached; desktop not observed in 900 s TCG; laptop untested |
| F | Desktop verified | **NOT VERIFIED** — boot animation seen, desktop not reached in 900 s TCG run |
| G | Hardware drivers verified | **NOT TESTED** — needs physical laptop |
| H | Installation verified | **NOT TESTED** — needs real or virtual disk |
| I | Installed system boot verified | **NOT TESTED** |
| J | Stability testing completed | **NOT TESTED** |

QEMU is diagnostic only and cannot replace physical laptop evidence.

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
4. QEMU without KVM: TCG is slow; the 15-minute CI run reached the Android
   boot animation (12 distinct frames) but not the desktop.
5. Installed-system branding: upstream `pc-installd` writes `LineageOS`.
6. 90 GB minimum is a project rule, not an upstream installer limit.
7. Secure Boot: kernel/GRUB use the upstream builder key. Enroll it in
   MokManager or turn Secure Boot off.

## Next steps

See `NEXT_TASK.md` for the checkpoint and priority order.
