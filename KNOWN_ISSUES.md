# Known Issues and Limitations

Last updated: 2026-12-22 (One UI 7/8/9 feasibility)

## Open blockers

1. **Physical laptop test has not been done (level E).** No one has booted
   ZineROM PC on the Lenovo IdeaPad 330-15IKB yet. Hardware compatibility is
   unverified. See `HARDWARE_COMPATIBILITY.md`.
2. **QEMU TCG boot is partial (Alpha 2).** Under software emulation (no KVM),
   UEFI -> ZineROM GRUB -> Linux 7.2 -> pc-init -> Android init -> zygote
   resource preload is reached. The desktop UI did not appear within 12
   minutes. This is preliminary testing only, not acceptance. See
   `docs/TESTING.md`.
3. **Repository owner differs from the request.** The GitHub app is connected
   as `nova-arch008`, so the public repo is `nova-arch008/ZineROM-PC`, not
   `ZineFather/ZineROM-PC`. See `BUILD_STATUS.md`.
4. **No genuine Samsung One UI image exists.** The Alpha 2 ISO has ZineROM
   boot branding and the patched installer, but the userspace is the upstream
   LineageOS PC desktop. It is not genuine One UI. The earlier ZineROM Home
   idea is not built and is not accepted as a substitute.
5. **Installer has not been run against a real or virtual disk yet.** The
   safety rules are tested with fixtures and static checks only. The full
   install flow (partition selection, ext4 format, copy of ~4.7 GB
   `system.img`, GRUB2 EFI install, `efibootmgr` entry) is untested.

## Known limitations

1. **Not a Samsung One UI port (One UI 7, 8 or 9).** The current base is
   LineageOS 24.0 for x86_64 PCs (CapivaOS, Android 17). All One UI versions
   are ARM64-only and need closed Samsung framework classes, proprietary
   services, signing keys and Samsung hardware HALs. See
   `docs/ONEUI9_PORT_FEASIBILITY.md`.
2. **Upstream Bliss OS 16.9.7 is an archived snapshot (October 2024).**
   BlissLabs paused public images in August 2026. No newer security patches
   come from this base.
3. **No KVM in the build sandbox.** QEMU tests use TCG and are slow; this
   does not replace physical laptop testing.
4. **Secure Boot is not supported** by the upstream bootloader chain. Secure
   Boot must be off on the laptop.
5. **GRUB prints `error: file '/EFI/' not found.` in QEMU UEFI boot.** It is
   non-fatal: the menu appears and the Live entry boots. Not yet investigated.
6. **Initrd text art still says "Have A Truly Blissful Experience".** The
   text comes from the upstream initrd; only the version/title were changed.
7. **Wi-Fi card varies between 81DE units** (Intel 3165, Qualcomm QCA9377 or
   Realtek RTL8821CE). Confirm with `lspci -nn` on the laptop.
8. **AMD Radeon 530 hybrid graphics** may not be used by the display
   compositor; Intel UHD 620 is expected to drive the internal panel. Must be
   tested.
9. **No proprietary binaries in the repository.** The ISO is assembled at
   build time from the checksum-verified upstream ISO.
