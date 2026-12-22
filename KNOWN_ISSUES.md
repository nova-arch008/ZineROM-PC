# Known Issues and Limitations

Last updated: 2026-12-22 (Alpha 2 / Android 17)

## Open blockers (Alpha 2)

1. **Physical laptop test has not been done (level E).** No one has booted
   ZineROM PC on the Lenovo IdeaPad 330-15IKB yet. Hardware compatibility is
   unverified. See `HARDWARE_COMPATIBILITY.md`.
2. **No full desktop in QEMU under TCG.** The sandbox has no `/dev/kvm`.
   Upstream documents that TCG (or a CPU without SSE4.2) panics when Android
   starts; with `-cpu max` the kernel and Android init do start and run, but
   the full desktop is not confirmed within the test window. See
   `docs/TESTING.md`.
3. **Repository owner differs from the request.** The GitHub app is connected
   as `nova-arch008`, so the public repo is `nova-arch008/ZineROM-PC`, not
   `ZineFather/ZineROM-PC`. See `BUILD_STATUS.md`.
4. **ZineROM Home APK for Android 17 is not built yet.** The Alpha 2 ISO
   runs the LineageOS PC desktop (taskbar, free windows). The original
   ZineROM interface is designed in `docs/ONE_UI_9_A17_COMPATIBILITY.md`.
   There are no Android build tools in the sandbox (no Android 17 platform
   jar, aapt2, d8 or apksigner).
5. **Installation with the Android 17 installer is untested.** Upstream
   `PcInstaller` has its own tests and upstream testers; ZineROM has not
   run it against a real or virtual disk yet.
6. **Secure Boot key belongs to the upstream builder.** The signed kernel
   and GRUB use the upstream key. Either enroll the upstream key in
   MokManager (documented in `SECURE_BOOT.txt`) or turn Secure Boot off.
   ZineROM cannot re-sign the kernel without that private key.
7. **Installed system menu is upstream branded.** After installation,
   pc-installd builds its own GRUB menu titled LineageOS; it lists Windows
   and other systems. ZineROM boot branding applies to the live ISO.
8. **No Android 17 build from source yet.** The system image is the
   upstream prebuilt Android 17 image. A full LineageOS 24 x86_64 build
   needs a large builder (32 GB RAM advised upstream) and is not run in this
   sandbox or in the current CI workflow.

## Known limitations

1. **Not a Samsung One UI 9 port.** The base is LineageOS 24.0 for PCs
   (Android 17, API 37). Genuine Samsung One UI 9 components cannot run on
   x86_64 (Samsung framework/services, signature permissions, Samsung
   hardware and Knox, ARM64 code) and cannot be redistributed. See
   `docs/ONE_UI_9_A17_COMPATIBILITY.md` and `docs/SAMSUNG_DONOR_RESEARCH.md`.
2. **SELinux is permissive** in the upstream build (`androidboot.selinux=permissive`).
3. **Upstream ISO is a moving URL.** `lineageos-pc-latest.iso` changes with
   each upstream build; the build script checks the pinned size and SHA-256
   and fails if upstream replaced the file. A newer upstream build needs a
   new pin in `config/base-a17.env`.
4. **No KVM in the build sandbox.** QEMU tests use TCG and are slow; this
   does not replace physical laptop testing.
5. **Wi-Fi card varies between 81DE units** (Intel 3165, Qualcomm QCA9377 or
   Realtek RTL8821CE). Confirm with `lspci -nn` on the laptop. Upstream
   reports Wi-Fi failures on some laptops.
6. **AMD Radeon 530 hybrid graphics** may not be used by the display
   compositor; Intel UHD 620 is expected to drive the internal panel. Upstream
   reports UHD 620 laptops working. Must be tested on this laptop.
7. **Suspend, audio and touchpad on this laptop** are unverified; upstream
   reports vary by model.
8. **No proprietary Samsung or Google files in the repository.** The ISO is
   assembled at build time from the checksum-verified upstream ISO. The
   upstream image already contains proprietary Google ARM translation
   libraries and a Chromium build; ZineROM does not add them.

## Resolved in Alpha 2

- Android 13 base (Bliss OS 16.9.7) replaced as primary base by Android 17
  (LineageOS 24.0 for PCs). Alpha 1 files are kept in the repo.
- Secure Boot is now supported by the upstream chain (shim + MOK).
- Initrd "Blissful" text and GRUB `/EFI/` notice from Alpha 1 no longer
  apply (different boot chain).
