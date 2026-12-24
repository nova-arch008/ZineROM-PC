# Known Issues and Limitations — Ultra Stable Edition

Last updated: 2026-12-24 (branch `development/stable-edition`)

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
5. **QEMU has no KVM in this environment.** TCG is slow. The old 900 s run
   reached Android init and the boot animation, but not the desktop. Root
   cause found 2026-12-24: under TCG, guest `llvmpipe` software rendering
   blocks SurfaceFlinger in `Output::composeSurfaces`, which blocks
   `DisplayManagerService.onBootPhase`, and Android Watchdog kills
   `system_server` after 70 s in a loop. The harness now uses upstream
   `virtio-vga-gl` + host GL on Xvfb and requires desktop evidence. Run
   `51567859651` reached bootanim with no Watchdog block markers and no drmhwc
   framebuffer error, but `screendump` returns `no surface` on GL scanouts and
   the harness misread the static framework literal `WATCHDOG KILLING SYSTEM
   PROCESS`. Commit `169df38` switches frame capture to Xvfb `xwd` and only
   counts the dynamic Watchdog kill log. Run `51577767530` completed **success**:
   30 screenshots, `bootanim` exited status 0 after 179.8 s, `BOOT_COMPLETED`
   posted, and the final 1280x800 frame is the Android first-boot Setup Wizard
   (Welcome / Choose your language, Step 1 of 10). Dynamic Watchdog kill log=0,
   70 s block=0, `DisplayManagerService.onBootPhase`=0,
   `Output::composeSurfaces`=0, `drmhwc` fb error=0. Launcher process pid 3246
   is running, but the launcher UI is **not** in the foreground and usability
   is not verified; desktop support is not claimed. QEMU is diagnostic only and
   cannot verify laptop hardware.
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

## QEMU test environment note (2026-12-24)

- Old CI QEMU used `-vga std` (bochs-drm) in 2D and installed QEMU without
  the OpenGL/GUI modules. Guest logcat showed renderer
  `llvmpipe (LLVM 16.0.0, 256 bits)`, `drmhwc : could not create drm fb -22`
  (bochs) or `-2` (`virtio-vga`), `minigbm: No render node: software buffers
  on bochs-drm`, then 70 s Watchdog kills of `system_server`.
- New harness uses `-device virtio-vga-gl` and `-display sdl,gl=on` under
  Xvfb with Mesa llvmpipe on the host, and checks RAM markers and desktop
  frames. It exits non-zero on Watchdog/display-block evidence or if only the
  boot animation appears. A TCG pass is still not laptop evidence, and KVM is
  not available on the runner.
- `screendump` cannot read virtio-vga-gl GL scanouts (it returns `no surface`),
  so frames are captured from the Xvfb root window with `xwd` and converted to
  PPM. `WATCHDOG KILLING SYSTEM PROCESS` is also a static string in the loaded
  framework, so the harness only treats the dynamic
  `WATCHDOG KILLING SYSTEM PROCESS: Blocked in handler` log or the 70 s block
  text as a real Watchdog kill.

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
   and publish only after CI passes, but the project should not label a release
   "stable for the laptop" before levels D–J have real evidence.
9. **Samsung One UI is cancelled and unsupported.** No Samsung binaries,
   framework, services or logos are included. No theme is called One UI.
10. **QEMU reaches Setup Wizard, not launcher UI.** Run `51577767530`
    completes the boot animation exit and shows the first-boot Setup Wizard
    (language selection). Launcher process is running in the background, but
    no test has completed the 10-step Setup Wizard or shown/used the launcher
    desktop. Do not claim desktop support until that is verified on screen.
