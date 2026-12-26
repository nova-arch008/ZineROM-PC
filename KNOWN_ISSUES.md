# Known Issues and Limitations — Ultra Stable Edition

Last updated: 2026-12-26 (branch `development/stable-edition`)

## Open blockers

1. **No physical laptop test (levels D–G).** No one has booted ZineROM PC on
   the Lenovo IdeaPad 330-15IKB (81DE). Hardware compatibility is unverified.
   Static modules and firmware do not prove a driver works.
2. **Installer not tested on a real or virtual disk (levels H–I).** Safety
   behavior was checked by static strings in `PcInstaller.apk` and
   `pc-installd`. The full flow (90 GB target selection, confirmation, copy,
   ESP/Windows preservation, installed boot) has not been executed by ZineROM.
3. **Stability not measured (level J).** Smooth animation, app launch, thermal
   behavior, memory use, suspend/resume, reboot and shutdown need real tests.
4. **No ready Android 16 PC base.** Android 16 was evaluated. No maintained
   Android 16 x86_64 PC ISO with the needed driver and installer stack was
   found. Android 17 CapivaOS was selected as the only complete maintained
   base. See `docs/STABLE_BASE_SELECTION.md`.
5. **QEMU has no KVM in this environment.** TCG is slow. The diagnostic harness
   uses `virtio-vga-gl` + host GL on Xvfb. CI run `52009982275` reached the
   Android launcher, opened Settings as a desktop window and returned home
   with result `ANDROID-LAUNCHER-VERIFIED` and no Watchdog/display block.
   QEMU is diagnostic only and cannot verify laptop hardware.
6. **Upstream URL moves.** `lineageos-pc-latest.iso` changed several times on
   2026-12-23. The Stable pin is the 2026-12-23 09:27 build. If the URL moves
   again, exact rebuilds need an archived copy of that ISO.
7. **Installed-system branding is upstream.** After install, `pc-installd`
   writes GRUB menu titles `LineageOS`, not ZineROM. Changing it needs a
   rebuilt system image or a patched binary.
8. **Installer does not enforce 90 GB.** Upstream accepts Linux partitions and
   checks free space (data minimum about 2 GB). The 90 GB target must be
   prepared by the user as documented in `INSTALLATION.md`.
9. **Secure Boot needs the upstream key.** ZineROM does not own the signing
   key. Enroll `ENROLL_THIS_KEY_IN_MOKMANAGER.der` in MokManager or turn
   Secure Boot off.

## QEMU test environment notes (2026-12-26)

- The CI runner has no `/dev/kvm`; QEMU uses TCG with 4 vCPUs and 6 GB RAM.
  Graphics use `-device virtio-vga-gl` and `-display sdl,gl=on` on Xvfb with
  host Mesa llvmpipe.
- `screendump` cannot read virtio-vga-gl GL scanouts (it returns `no surface`),
  so frames are captured from the Xvfb root window with `xwd` and converted to
  PPM. `WATCHDOG KILLING SYSTEM PROCESS` is also a static string in the loaded
  framework, so the harness only treats the dynamic
  `WATCHDOG KILLING SYSTEM PROCESS: Blocked in handler` log or the 70 s block
  text as a real Watchdog kill.
- ADB approval on the QEMU screen is fragile with window-focus-dependent
  keyboard or xdotool input. The harness now adds a USB tablet and QMP socket
  and clicks Allow through QMP absolute events, with xdotool/keyboard fallback.
  This is test automation only and is not part of the installed OS.
- Settings opens as its own freeform desktop window while the launcher activity
  can stay topResumed; the check therefore looks for Settings windows/activity
  records as well as the foreground activity.
- `adb-launcher.png` in run `52009982275` was captured before the launcher
  frame drew (mostly black bar); the launcher is visible in
  `adb-launcher-home.png` and `latest.png`.

## Known limitations

1. **Remaster only, no system image changes.** The Ultra Stable ISO changes
   only the GRUB menu, readme and Secure Boot note. Kernel, initrd,
   `system.img`, shim, GRUB, `efi.img` and boot records stay byte-identical to
   the pinned upstream ISO. ZineROM does not build Android or the kernel from
   source.
2. **No extra kernel tuning.** The project does not add overclocking,
   undervolting, aggressive thermal changes or unverified kernel patches. The
   upstream zram (half RAM, zstd), BFQ HDD scheduler and CPU power handling are
   kept as shipped.
3. **Radeon 530 variant is unknown.** Some Radeon 530 units are Polaris 12 and
   some are GCN 3.0. Both `amdgpu`/`radeon` and Polaris 12 firmware are in the
   image, but the actual chip and behavior must be confirmed on the laptop.
4. **Hybrid GPU path unverified.** The default entry keeps upstream graphics
   handling. The `amdgpu.modeset=0` entry disables the Radeon driver as a
   fallback; it is not tested on this laptop.
5. **WLAN card variant is unknown.** The 81DE may have Intel 3165, Qualcomm
   QCA9377, or Realtek RTL8821CE. Static modules and firmware for all three
   are present.
6. **Touchpad / keyboard path unverified.** Elan I2C and I2C HID modules are
   present; PS/2 modules are expected built into the kernel. Confirm on the
   laptop.
7. **Android 16 not used.** A stable Android 16 base would be preferable if a
   maintained PC image existed. None was found in December 2026. Revisit only
   if a maintained Android 16 PC port with installer, UEFI and driver stack is
   published.
8. **No stable release before hardware testing.** A `stable-v*` tag may build
   and publish only after CI passes, but the project must not label a release
   "stable for the laptop" before levels D–J have real hardware evidence.
9. **Samsung One UI is cancelled and unsupported.** No Samsung binaries,
   framework, services or logos are included. No theme is called One UI.
10. **Desktop is verified only in QEMU.** Run `52009982275` shows the Android
    launcher and Settings in QEMU. Laptop desktop, drivers, audio, Wi-Fi,
    Bluetooth, touchpad, suspend, reboot and shutdown are still untested.
