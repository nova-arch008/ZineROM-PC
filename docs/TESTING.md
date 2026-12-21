# ZineROM PC Alpha 1 - Testing Report

Last updated: 2026-12-21 (session 2)

## Verification labels

| Level | Meaning | Status |
|---|---|---|
| A | Build scripts and installer patch run without errors | PASS (local, 2026-12-21) |
| B | ISO generated | PASS (local and CI artifact) |
| C | ISO structurally validated | PASS, 39/39 checks (local and CI) |
| D | QEMU UEFI boot | PARTIAL - see below. UEFI firmware -> GRUB -> kernel -> initrd -> initrd console reached under TCG. Android UI not observed within the software-emulation window. |
| E | Physical laptop boot | **NOT TESTED** |

QEMU is software emulation (TCG, no KVM in the build sandbox). A QEMU result is
not hardware validation. Level E requires a real test on the Lenovo IdeaPad
330-15IKB.

## Local ISO build (level B), 2026-12-21

- Command: `scripts/build-iso.sh` with the verified upstream ISO.
- Result: `out/ZineROM-PC-Alpha1-x86_64.iso`, 2,344,222,720 bytes.
- SHA-256: `c554556511f2ad64e5421f2a59ecfb78c35db58d0c04651e84d0e415f78ee843`.
- Upstream ISO SHA-256 was re-verified before extraction.
- The local build used `WITH_UI=0` (upstream `system.efs` unchanged). The
  ZineROM Home APK is not built yet.
- GitHub Actions run `50912938985` (commit `e8c80a0`) completed `success`:
  built the ISO, passed validation (39/39) and both installer test sets, and
  uploaded the ISO artifact (`ZineROM-PC-Alpha1-x86_64`, 2,344,223,147 bytes)
  plus the QEMU evidence artifact.

## Installer safety tests (local)

- `bash scripts/test-installer.sh` - 40/40 checks passed (guard fixtures,
  typed confirmation, overlay static checks).
- `PATCHED_INSTALL_DIR=... bash scripts/test-installer.sh` - 53/53 checks
  passed against the patched installer extracted from the generated ISO:
  shell syntax OK, AUTO_INSTALL refused, auto_partition disabled, typed
  `INSTALL` required, NTFS/FAT/exFAT/f2fs absent from format menus, ESP never
  formatted, userdata partition guarded, installed GRUB template has no
  Auto Install entries, Windows BIOS placeholder kept, EFI label ZineROM-PC.

## ISO structural validation (level C)

`bash scripts/validate-iso.sh out/ZineROM-PC-Alpha1-x86_64.iso` - 39 passed,
0 failed. Checks include:

- ISO size > 2 GB and SHA-256 file match.
- El Torito BIOS boot image (`isolinux/isolinux.bin`) and UEFI boot image
  (`boot/grub/efi.img`), isohybrid GPT.
- Required files present (kernel, initrd.img, install.img, system.efs,
  BOOTx64.EFI, android.cfg, isolinux, grub).
- GRUB and isolinux menus carry ZineROM labels, keep the Installer entry and
  Windows/UEFI chainload, and have no AUTO_INSTALL.
- `.disk/info` names ZineROM PC; kernel has the x86 bzImage `HdrS` magic.
- initrd unpacks; `scripts/00-ver` sets `VER=alpha1` and `OS_TITLE="ZineROM PC"`.
- install.img unpacks; patched `1-install` passes `sh -n`; zinerom-lib.sh
  present; safety patches and UEFI label verified.

## QEMU UEFI boot test (level D)

Environment: QEMU 8.2.2, OVMF 4M firmware (UEFI), q35, TCG (no KVM), 3072 MB
RAM, 2 vCPU, `-vga std`, no disk attached (Live ISO only), monitor screendump
every 30-60 s. Script: `scripts/test-qemu.sh`.

Observed sequence:

1. OVMF UEFI boots from the DVD-ROM and starts GRUB from the ISO
   (`BdsDxe: starting Boot0001 ...`, `Welcome to GRUB!`). GRUB prints a
   non-fatal note `error: file '/EFI/' not found.` and continues.
2. The **ZineROM PC Alpha 1** GRUB menu is shown (graphical theme), then the
   default Live entry boots after the timeout.
3. Linux kernel and initrd load, and the Android-x86 initrd reaches its
   console: ASCII art, `Have A Truly Blissful Experience` and the Virtual A/B
   notice are visible on screen (`docs/qemu-initrd-console.png`).
4. Two runs (12 min and 24 min) stayed at the initrd console. Frame
   analysis of the 24-min run: only 4 distinct frames in 24 screenshots
   (firmware, GRUB, and two console frames with a blinking cursor). No
   Android boot animation or launcher was observed. This may be TCG
   slowness, the virtual VGA driver, or an Android init problem; it is not
   resolved yet. Next step: serial console (`console=ttyS0`) or `DEBUG=2`
   to see whether Android init starts.

Not verified in QEMU yet: Android userspace UI, SurfaceFlinger, input devices,
persistent installation to a virtual disk.

## Not tested yet

- Physical laptop boot (level E): UEFI boot, graphics, keyboard, touchpad,
  Wi-Fi, Bluetooth, audio, suspend/resume.
- Installer run on the real disk (partition detection on the IdeaPad HDD,
  UEFI boot entry creation, Windows preservation).
- Android userspace in QEMU: cause of the console hang not found yet.

## How to reproduce

```bash
bash scripts/test-installer.sh
bash scripts/build-iso.sh                       # needs ~8 GB free + network
bash scripts/validate-iso.sh out/ZineROM-PC-Alpha1-x86_64.iso
QTIME=900 bash scripts/test-qemu.sh out/ZineROM-PC-Alpha1-x86_64.iso
```
