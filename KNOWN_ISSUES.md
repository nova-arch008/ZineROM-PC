# Known Issues and Limitations

Last updated: 2026-12-23 (Experimental Android 17 branch)

## Open blockers

1. **Physical laptop test has not been done (levels H-I).** No one has booted
   ZineROM PC on the Lenovo IdeaPad 330-15IKB (81DE). Hardware compatibility
   is unverified. Static driver/firmware presence is not a hardware test.
2. **Installer has not been tested on a real or virtual disk (levels J-K).**
   Upstream installer behavior was checked by static inspection of
   `PcInstaller.apk` strings and `pc-installd`. The full flow (partition
   choice, copy, UEFI/BIOS boot files, Windows preserved, installed reboot)
   is not executed yet.
3. **QEMU in this sandbox has no KVM.** TCG is very slow: the CI advisory
   UEFI run reached Android init and zygote preload at 586.43 s, but no
   desktop in 600 s. A full desktop test needs a KVM host. QEMU evidence is
   diagnostic only, never hardware evidence.
4. **Upstream URL moved.** `lineageos-pc-latest.iso` changed on 2026-12-23.
   Alpha 2 (2026-12-21 image) and Experimental (2026-12-22 image) have
   different pins. The URL will move again. Keep an archived copy of the
   exact ISO for exact rebuilds.
5. **Installed-system branding is upstream.** After install, `pc-installd`
   writes GRUB menu titles `LineageOS`, not ZineROM. ZineROM branding is in
   the live ISO menu only. Changing it needs a rebuilt system image or
   patched binary.
6. **Installer does not enforce the 80-90 GB size.** Upstream accepts Linux
   partitions and checks free space (data minimum 2 GB). The 80-90 GB rule is
   a ZineROM target that the user must prepare as documented.

## Known limitations

1. **Not a Samsung One UI port (One UI 7, 8 or 9).** The base is LineageOS
   24.0 for x86_64 PCs (CapivaOS, Android 17). All One UI versions are
   ARM64-only and need closed Samsung framework, services, signing keys and
   Samsung hardware HALs. See `docs/ONEUI9_PORT_FEASIBILITY.md`.
2. **Remaster only, no system image changes.** The Experimental ISO changes
   the GRUB menu, readme and Secure Boot note. Kernel, initrd, `system.img`,
   shim, GRUB and boot records stay byte-identical to the pinned upstream
   ISO. ZineROM does not yet build Android or the kernel from source.
3. **Secure Boot needs the upstream key.** ZineROM does not own the signing
   key. Enroll `ENROLL_THIS_KEY_IN_MOKMANAGER.der` in MokManager or turn
   Secure Boot off.
4. **No guarantee for the WLAN card variant until the laptop is checked.**
   The 81DE may have Intel 3165, Qualcomm QCA9377 or Realtek RTL8821CE.
   Static modules/firmware for all three paths are present.
5. **AMD Radeon 530 hybrid graphics** may not be used by the display
   compositor; Intel UHD 620 is expected to drive the internal panel. A boot
   fallback `amdgpu.modeset=0` is in the menu. Must be tested.
6. **PS/2 keyboard/touchpad and Realtek HDA codec modules** are not present
   as separate `.ko` files; parts are expected built-in. Confirm on laptop.
7. **No proprietary binaries in the repository.** Upstream ISO is downloaded
   at build time and verified by SHA-256. No Samsung files are included.
8. **Upstream key and LineageOS/CapivaOS names** remain in the upstream
   boot files and installed menu. ZineROM does not claim to be an official
   LineageOS or CapivaOS release.
