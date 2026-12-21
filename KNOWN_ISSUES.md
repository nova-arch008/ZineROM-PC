# Known Issues and Limitations

Last updated: 2026-12-21 (session 2)

## Open blockers

1. **Physical laptop test has not been done (level E).** No one has booted
   ZineROM PC on the Lenovo IdeaPad 330-15IKB yet. Hardware compatibility is
   unverified. See `HARDWARE_COMPATIBILITY.md`.
2. **QEMU TCG boot stops at the initrd console.** In the software-emulated
   QEMU run (no KVM), UEFI -> GRUB -> kernel -> initrd console is reached,
   but the Android UI did not appear within 12 minutes. Cause not yet known
   (TCG speed, virtual VGA, or Android init). See `docs/TESTING.md`.
3. **Repository owner differs from the request.** The GitHub app is connected
   as `nova-arch008`, so the public repo is `nova-arch008/ZineROM-PC`, not
   `ZineFather/ZineROM-PC`. See `BUILD_STATUS.md`.
4. **ZineROM Home APK is not built yet.** The ISO has ZineROM boot branding
   and the patched installer, but the UI inside Android 13 is still the
   upstream launcher/SystemUI. The original interface is designed in
   `docs/ONE_UI_9_ANALYSIS.md` and is the next feature stage.
5. **Installer has not been run against a real or virtual disk yet.** The
   safety rules are tested with fixtures and static checks only. The full
   install flow (partition selection, ext4 format, copy of ~4.7 GB
   `system.img`, GRUB2 EFI install, `efibootmgr` entry) is untested.

## Known limitations

1. **Not a Samsung One UI 9 port.** The base is Bliss OS 16.9.7 (Android 13).
   Samsung One UI 9 is built on Android 17 and needs Samsung framework
   classes, proprietary services, signing keys and Samsung hardware HALs.
   See `docs/ONE_UI_9_ANALYSIS.md`.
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
