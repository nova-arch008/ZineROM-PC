# ZineROM PC - Build Status

Last updated: 2026-12-21 (session 2)

## Current state

| Item | Status |
|---|---|
| GitHub repository | **`nova-arch008/ZineROM-PC`** (public). The connected GitHub account is `nova-arch008`; `ZineFather/ZineROM-PC` does not exist and this account cannot create it. |
| Branches | `main` (Day 1 seed) and `development/alpha-1` (all development work) |
| Branch `development/alpha-1` | Pushed. Latest work: boot overlay, installer guard, build/validate/QEMU scripts, CI workflow, docs. |
| Upstream base | Bliss OS 16.9.7 FOSS Generic, SHA-256 verified |
| Remaster build script | DONE: `scripts/build-iso.sh` |
| Installer safety patches | DONE: `scripts/patch-installer.py` + `overlay/installer/zinerom-lib.sh`, tested |
| Boot menus | DONE: `overlay/efi/boot/android.cfg`, `overlay/isolinux/isolinux.cfg` |
| GitHub Actions workflow | **DONE and PASSING**: run `50912938985` (commit `e8c80a0`) completed `success`. All steps passed: deps, installer tests, build ISO, patched installer tests, validate ISO, QEMU test, summary, upload ISO artifact (`ZineROM-PC-Alpha1-x86_64`, 2,344,223,147 bytes), upload QEMU evidence. Earlier run `50912400276` failed on a bad apt package name (`firmware-ovmf`), fixed. |
| ZineROM Home APK (original UI) | NOT BUILT YET. The ISO currently uses the upstream Android 13 launcher/SystemUI with ZineROM boot branding. The UI analysis is in `docs/ONE_UI_9_ANALYSIS.md`. |
| ZineROM Alpha 1 ISO built | **YES, locally and in CI** (level B). Local: `out/ZineROM-PC-Alpha1-x86_64.iso`, 2,344,222,720 bytes, SHA-256 `c554556511f2ad64e5421f2a59ecfb78c35db58d0c04651e84d0e415f78ee843`. CI artifact: `ZineROM-PC-Alpha1-x86_64` from run `50912938985` (Actions artifact, not a release). |
| ISO structural validation | **YES** (level C): 39/39 checks passed (`scripts/validate-iso.sh`) |
| QEMU boot test | **PARTIAL** (level D): OVMF UEFI -> GRUB -> kernel -> initrd console reached under TCG; Android UI not seen in 24 min (two runs: 12 min and 24 min; only 4 distinct frames). Report: `docs/TESTING.md` |
| Installer run on real disk | NO |
| Physical laptop boot test | **NO** (level E not reached) |

The locally built ISO is in the gitignored `out/` folder of the workspace. It
is reproduced by `scripts/build-iso.sh` and by the GitHub Actions workflow,
which uploads it as an artifact.

## Verification labels

- **A. Build pipeline successful:** YES (local: patcher, initrd, install.img, ISO build, 93 installer test checks).
- **B. ISO generated:** YES (local and CI artifact).
- **C. ISO structurally validated:** YES (39/39, local and CI).
- **D. QEMU boot successful:** PARTIAL (kernel/initrd/console only; full Android UI not observed).
- **E. Physical laptop boot successful:** NO. Must be tested on the IdeaPad 330-15IKB.

## GitHub repository note

The user asked for `ZineFather/ZineROM-PC`. The Freebuff GitHub app is
connected as `nova-arch008`, which cannot create repositories under the
`ZineFather` account. To keep persistence working, the public repository
`nova-arch008/ZineROM-PC` was created and all work is pushed there.
If `ZineFather/ZineROM-PC` must be the home, the ZineFather account (or a
collaborator with admin rights on a repo there) must push or mirror this repo.

Because the sandbox has no Git credential helper, commits on GitHub were
made through the GitHub app API. The local git history in the workspace is
kept in step with the same content.

## What was done in session 2

1. Created public repo `nova-arch008/ZineROM-PC`, seeded `main` with Day 1
   files, created and pushed `development/alpha-1`.
2. Inspected the upstream `1-install` installer and boot menus in detail.
3. Wrote the ZineROM boot menus (GRUB2 + isolinux): Live, Live PC Mode,
   Live No Setup Wizard, Installer, Diagnostics submenu; no Auto Install or
   Auto Update entries; Windows/UEFI chainload kept.
4. Wrote the installer safety library and patcher. Patched functions:
   header/branding, `set_answer_if_auto`, `auto_partition`, `select_dev`,
   `format_fs`, `make_userdata_part`, `install_to`, `make_esp`,
   `do_install`; removed automatic-install entries from the installed GRUB
   template. Patcher fails loudly if an upstream anchor is missing.
5. Wrote `scripts/build-iso.sh`, `scripts/validate-iso.sh`,
   `scripts/test-installer.sh`, `scripts/test-qemu.sh`.
6. Built the ISO locally from the re-verified upstream ISO; validation
   39/39; installer tests 40/40 (lib) and 53/53 (patched installer).
7. Ran QEMU UEFI tests (TCG). Reached the initrd console; see `docs/TESTING.md`
   and `docs/qemu-initrd-console.png`.
8. Added the GitHub Actions workflow. Run `50912938985` is `success` and
   uploaded the ISO artifact and QEMU evidence. First run failed on
   `firmware-ovmf` (not an Ubuntu package); removed it.
9. Wrote docs: README, INSTALLATION, TESTING, HARDWARE_COMPATIBILITY,
   ONE_UI_9_ANALYSIS, KNOWN_ISSUES, CHANGELOG, BUILD_STATUS.

## Next steps

1. Test the ISO on the physical IdeaPad 330-15IKB: UEFI boot, Live desktop,
   then Installer to a dedicated 80-90 GB ext4 partition; record results in
   `HARDWARE_COMPATIBILITY.md` (level E).
2. Find out why Android userspace does not start under QEMU TCG (two runs,
   12 and 24 minutes, stayed at the initrd console). Try a build with
   `console=ttyS0` or `DEBUG=2` in the kernel command line to capture Android
   init output on the serial port; try KVM on a host with virtualization.
3. Build the original ZineROM Home launcher APK (plain Java, no Gradle) and
   inject it into `system.img` with `WITH_UI=1` in the build script.
4. Brand the initrd ASCII art text ("Blissful" text art) and investigate the
   non-fatal GRUB message `error: file '/EFI/' not found.` seen in QEMU.
5. Test the installer in QEMU with a virtual disk (partition detection,
   refusal of NTFS/ESP targets, typed INSTALL, ext4 install, UEFI entry).

## Temporary items (not durable; rebuilt by scripts)

- `/tmp/tools/root` - locally extracted tools (xorriso, qemu, erofs-utils,
  mtools, OVMF, cpio, isolinux/isohdpfx.bin).
- `/tmp/work` - cached upstream ISO, extracted trees, logs, QEMU logs.
- `out/` - built ISO, SHA-256 file, QEMU screenshots (gitignored).
