# ZineROM PC - Next Task / Checkpoint

Last updated: 2026-12-23 (Experimental Android 17 branch)

## Current checkpoint

- Branch: `development/experimental` (created from `development/alpha-1`).
  Alpha 1 and Alpha 2 are preserved on `development/alpha-1`.
- Base: pinned upstream LineageOS 24.0 for x86_64 PCs snapshot
  2026-12-22 (Android 17 / API 37), SHA-256
  `cf382f1663ecb2fb4ab7200537f5b6672917cdf3b2b7689b0f601f4533598d4c`,
  size 2,872,686,592 bytes. See `config/base-experimental.env`.
- Built artifact: `out/ZineROM-PC-Experimental-x86_64.iso` with `.sha256`.
- Boot menu: `overlay/experimental/grub.cfg`. New recovery, diagnostics and
  Intel-only fallback entries. Kernel, initrd, system image, shim and GRUB
  are byte-identical to the pinned upstream ISO.
- Validation: `scripts/validate-iso-experimental.sh`.
- CI: `.github/workflows/experimental-a17-iso.yml`. Run `51342185211`
  success: build, validation, advisory QEMU UEFI, ISO/evidence artifacts.
  QEMU TCG reached Android init and zygote preload at 586.43 s; no desktop.
- No physical laptop test yet. No hardware driver claimed as verified.

## Completed in this cycle

1. Verified that the upstream `lineageos-pc-latest.iso` URL changed on
   2026-12-23. Pinned the new image separately; kept Alpha 2 pin intact.
2. Inspected the new image: Android 17, API 37, build
   `CP2A.260605.016/202612221705`, Linux 7.2 kernel, 4,808 kernel modules
   and 4,177 firmware files. Driver modules and firmware for the IdeaPad
   target are present (static evidence, not hardware tests).
3. Investigated the upstream installer `PcInstaller` + `pc-installd`:
   refuses BitLocker/LUKS/LVM/RAID/encrypted/live-USB targets; shows a
   confirmation before writing; adds a partition only on confirmation;
   keeps other partitions and the ESP; writes `EFI/LineageOS` boot files;
   adds a Windows chainload entry. It does not enforce an 80-90 GB minimum.
4. Added separate experimental boot menu with Live, Installer, persistent
   live, safe graphics, Intel-only fallback, diagnostics, recovery,
   installed-system chainload, Windows chainload, firmware settings, help.
5. Added Experimental build, validation and CI workflow.
6. CI run `51342185211` passed. QEMU advisory evidence: Experimental menu,
   kernel, Android init, zygote preload at 586.43 s under TCG; desktop not
   reached in 600 s. Details in `docs/TESTING.md` and
   `docs/qemu-experimental-result.txt`.

## Remaining tasks (priority order)

1. **Physical laptop test (levels E-I):** boot the Experimental ISO on the
   Lenovo IdeaPad 330-15IKB (81DE), UEFI, Secure Boot off first. Record
   display (UHD 620), keyboard, touchpad, Wi-Fi card, Bluetooth, audio,
   ACPI/power, suspend/resume, Radeon 530 behavior. Update
   `HARDWARE_COMPATIBILITY.md` and `docs/TESTING.md` with real results.
2. **Installer partition test (levels J-K):** on a real or virtual disk,
   create a dedicated 80-90 GB partition, run PcInstaller, verify Windows
   and ESP are untouched, reboot into the installed system, verify boot
   logs and rollback entries. Do not format unrelated partitions.
3. **Enforce/guide 80-90 GB target:** upstream PcInstaller accepts Linux
   partitions smaller than 80 GB (data minimum 2 GB). Either document the
   partition preparation clearly (done in `docs/INSTALLATION.md`) or add a
   ZineROM-side guard in a future system image rebuild.
4. **Installed-system branding:** upstream `pc-installd` writes the
   installed menu title `LineageOS`. A ZineROM-branded installed menu needs
   a rebuilt system image or patched `pc-installd`; not done yet.
5. **QEMU/KVM validation:** a host with `/dev/kvm` should run the full
   desktop test (levels E-G) and take screenshots. TCG in this sandbox is
   too slow to reach the desktop in a short run.
6. **Hardware fixes:** add a kernel command-line or init patch only if a
   real laptop test shows a concrete failure (for example Radeon 530
   suspend, Wi-Fi card variant, Elan touchpad).

## Rules to keep

- Do not claim a driver or boot stage works without evidence.
- Do not call any build Samsung One UI. Genuine One UI 7/8/9 is not
  technically achievable on this x86_64 laptop; see
  `docs/ONEUI9_PORT_FEASIBILITY.md`.
- Do not include Samsung binaries or proprietary vendor files.
- Preserve Alpha 1 and Alpha 2.
