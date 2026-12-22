# Genuine Samsung One UI Port to the Lenovo IdeaPad 330-15IKB — Feasibility Report

Date: 2026-12-22 (revised for One UI 7, 8 and 9)
Target: Lenovo IdeaPad 330-15IKB (81DE), Intel Core i5-8250U, Intel UHD
Graphics 620, AMD Radeon 530, 8 GB RAM, x86_64, internal HDD.
Requirement: **native bare-metal only**. No QEMU, UTM, VMware, VirtualBox or
other emulator as the final solution. Bootable ISO, dedicated 80-90 GB HDD
partition, native bootloader, persistent installation, dual boot with Windows,
direct hardware access.
Versions evaluated: One UI 7 (Android 15), One UI 8 (Android 16), One UI 9
(Android 17).
Current ZineROM PC Alpha 2 base: LineageOS 24.0 for x86_64 PCs (CapivaOS),
Android 17 (API 37). It is a temporary research and testing baseline, not a
Samsung One UI build.

## Verdict

**None of One UI 7, One UI 8 or One UI 9 can be built as a genuine native
x86_64 operating system with the public firmware and tooling that exist
today.** All three are ARM64-only Samsung phone systems with closed framework
code and Samsung hardware dependencies.

**For a hypothetical future port, One UI 8 is the most technically viable of
the three** because it has the most documented non-Samsung port tooling. That
choice does **not** remove any blocker on the IdeaPad. A genuine One UI
bootable ISO cannot be delivered for this laptop with current resources.

No repository build script, base image, overlay or installer was changed to
pursue this objective. No Samsung binary is included or redistributed.

## 1. Version comparison and selection

| Version | Android / API | Donor firmware examples | Public non-Samsung ports found | Relative viability |
|---|---|---|---|---|
| **One UI 7** | Android 15 / API 35 | Galaxy S25 series (shipped with One UI 7); Galaxy S23 Ultra and Galaxy A05s firmware used by porters | EmberUI for Redmi Note 5 Pro (Galaxy A05s base); One UI 7 port for Motorola Edge 50s Pro (Galaxy S23 Ultra base). Both are ARM64 phones. | **2nd.** More non-Samsung phone ports and older, less hardened base, but older API and fewer detailed port guides. |
| **One UI 8** | Android 16 / API 36 | Galaxy S23 SM-S911B (`S911BXXS9EZCI` in oneui-renoir), Galaxy S22 (UN1CA 3.x), Galaxy A73 5G (tucana port) | oneui-renoir (Galaxy S23 firmware to Xiaomi Mi 11 Lite 5G); UN1CA 3.x (One UI 8, Samsung devices); One UI 8 port for Mi Note 10 / Note 10 Pro. All ARM64. | **1st (selected).** Best-documented non-Samsung port requirements (vendor, kernel, shims, removed Samsung apps). UN1CA 3.x is mature and final on One UI 8. |
| **One UI 9** | Android 17 / API 37 | Galaxy S26 Ultra SM-S948B (`S948BXXS7BZL3`); Galaxy S23 Ultra SM-S918B (`S918BXXSAGZL3`); Galaxy S24 FE SM-S721B | Mostly Samsung-device ports (S20 FE, S22, S9/Note9) and an unofficial UN1CA 9810 branch. No non-Samsung x86_64 port. | **3rd.** Newest and closest API level to the current baseline, but smallest port ecosystem and newest security/boot chain. |

### Why One UI 8 is the selected candidate

- **Documented non-Samsung blueprint:** oneui-renoir is a public, detailed One
  UI 8 port to a non-Samsung ARM64 phone. No comparable document exists for
  One UI 7 or One UI 9 on non-Samsung hardware.
- **Stable tooling:** UN1CA 3.x is based on One UI 8 and is the final major
  release line, so its rules and patches are stable.
- **Recent base:** Android 16 (API 36) is one level below the Android 17
  baseline, close without the newest One UI 9 boot chain.
- One UI 7 has more old ARM64 phone ports but older tooling. One UI 9 has the
  fewest non-Samsung examples.

**The choice does not change the architecture, framework, driver or licensing
verdict. One UI 7, 8 and 9 all fail on the same blockers.**

## 2. Exact blockers (apply to One UI 7, 8 and 9)

### 2.1 Architecture: Samsung system binaries are ARM64 only

- Samsung firmware for the donor phones is built for `arm64-v8a` with
  `armeabi-v7a` (32-bit ARM). It contains no x86_64 system code.
- The Android runtime (ART) is partly architecture-neutral, but the system
  image is not. `zygote`, `system_server`, SurfaceFlinger, HALs,
  `libandroid_servers`, `libui`, `libgui`, `libinputflinger` and every native
  service are ARM64 ELF files.
- ARM-to-x86 translation on x86_64 Android works only inside **app processes**
  (for example Google's closed `libndk_translation`, or the open Digitalis
  project). It does not replace system libraries, HALs or the system server.
- A native x86_64 build needs the whole Android framework and system services
  rebuilt from Samsung's source, which is not public.

### 2.2 Samsung framework and system services are closed

- One UI is not a set of apps on top of AOSP. Samsung changes `framework.jar`,
  `services.jar`, SystemUI, Settings and many system services. Those classes
  are in the boot classpath of the Samsung build.
- `system_server` is one process built from AOSP plus Samsung code and Samsung
  native libraries. AOSP/LineageOS `system_server` cannot load Samsung's
  framework services. Samsung's `system_server` cannot start on a non-Samsung
  build.
- Samsung SystemUI and One UI Home need Samsung framework classes, providers,
  signature permissions and overlays. Re-signed APKs fail signature checks and
  cannot find the missing classes or services. This applies to One UI 7, 8 and
  9 regardless of API level.

### 2.3 Community ports prove the ARM64 phone + vendor requirement

- **UN1CA** (Samsung phones only) requires an `arm64-v8a` + `armeabi-v7a`
  device, Samsung/SoC vendor kernel support (generic GKI is not accepted) and
  EROFS system partitions. It does not support x86_64.
- **oneui-renoir** (One UI 8 on Xiaomi Mi 11 Lite 5G) works only because the
  target is an **ARM64 Treble phone**. It keeps the Xiaomi vendor, boot, DTBO
  and modem, adds shims/overlays, removes Samsung Camera (no Samsung camera
  HAL) and Knox fails. One UI 7 phone ports (Motorola Edge 50s Pro, EmberUI)
  also need ARM64 phone hardware and an unlocked bootloader.
- The IdeaPad has no ARM64 vendor partition and no Samsung HALs. No public One
  UI 7, 8 or 9 port to x86_64 was found.

### 2.4 Kernel, HAL and TrustZone dependencies

- Samsung kernels carry Samsung and SoC patches. Samsung HALs and services
  expect Samsung kernel drivers, TrustZone and Knox protections.
- The x86_64 baseline has a standard Linux kernel with PC hardware: i915/Mesa,
  minigbm, drm_hwcomposer, PC audio, Intel/Realtek Wi-Fi. It has no Samsung
  display, camera, biometrics, sensor or vibrator HALs.
- A partial Samsung interface would need new x86_64 HALs and shims for every
  Samsung dependency. That is new engineering, and the result would still not
  be genuine One UI.

### 2.5 Signing, verified boot and redistribution

- Android grants signature permissions and shared UIDs only to APKs signed
  with the Samsung key. Re-signing breaks that trust; a port must disable
  verified boot and patch permission checks.
- The framework and system apps are proprietary. Redistributing Samsung
  firmware or repacked APKs without authorization is not allowed. ZineROM PC
  does not include or distribute Samsung binaries.

### 2.6 Hardware mismatch and missing PC support

- One UI features such as DeX, Knox, Galaxy AI, camera and biometrics depend
  on Samsung devices and services.
- The IdeaPad has Intel/AMD/Realtek hardware, a laptop embedded controller,
  touchpad and keyboard. Samsung SystemUI and Settings do not model this
  hardware.
- No public Samsung x86_64 device image exists. The Samsung Galaxy Emulator
  Skin changes only the appearance of a stock Android emulator; it has no One
  UI.

## 3. What a genuine attempt would require

Permission to use Samsung firmware; an AOSP fork (Android 15, 16 or 17) with
Samsung framework, services, SystemUI and Settings rebuilt as x86_64 from
non-public source; new x86_64 HALs for display, audio, input, touchpad/hotkeys
and Wi-Fi; a layer for Samsung kernel and TrustZone calls; disabled verified
boot and patched permission checks. This is a multi-person-year project that
depends on source and rights ZineROM does not have. It is not a port of an
existing package.

## 4. Native bare-metal and installer impact

- **No emulator use in the final system.** QEMU is not an acceptance path and
  is not part of this proposal. The existing Alpha 2 ISO is a native-capable
  Android 17 x86_64 baseline for testing only; it is not One UI.
- **Installer:** the Alpha 2 installer already targets a dedicated 80-90 GB
  partition (minimum 32 GB), preserves Windows and the EFI System Partition,
  and requires explicit confirmation before destructive actions. No emulator
  or VM install path exists.
- **Acceptance status:** a bootable native genuine One UI ISO for the IdeaPad
  cannot be produced. Level E-H (laptop boot, installation, installed boot,
  drivers) remain untested because no testable genuine One UI image exists.

## 5. Repository impact

- No build script, base image, overlay or installer changed. Alpha 2 (Android
  17 x86_64) and Alpha 1 work are preserved. No Samsung binary is included.
- The earlier uncommitted draft launcher files were removed; they were never
  committed.
- Documentation does not present an "inspired by One UI" interface as a
  substitute for genuine One UI. A genuine-one-UI-only project is blocked at
  the research stage and needs an owner decision.

## Sources checked (22 Dec 2026)

- Android API levels: <https://source.android.com/docs/setup/about/build-numbers>
- One UI 7 S25 launch, One UI 8 rollout:
  <https://news.samsung.com/global/samsung-galaxy-s25-series-sets-the-standard-of-ai-phone-as-a-true-ai-companion>,
  <https://news.samsung.com/global/samsung-begins-official-rollout-of-one-ui-8-to-galaxy-devices>
- oneui-renoir (One UI 8 to non-Samsung ARM64 phone):
  <https://github.com/janhurn9400/oneui-renoir>
- UN1CA 3.0.0 and compatibility requirements:
  <https://github.com/salvogiangri/UN1CA/releases/tag/3.0.0>,
  <https://github.com/Fede2782/UN1CA/wiki/UN1CA-Compatibility-Definition-Document>
- One UI 7/8 non-Samsung ARM64 phone ports:
  <https://xdaforums.com/t/rom-wip-eqe-one-ui-7-android-15-port-for-motorola-edge-50s-pro-xt2403-5-daily-usable-some-features-missing.4813448>,
  <https://xdaforums.com/t/rom-16-one-ui-8-one-ui-8-port-for-mi-note-10-note-10-pro-tucana-g15.4812946>
- One UI 9 donors: <https://doc.samsungmobile.com/SM-S918B/025832230221/roh.html>,
  <https://firmwareindex.com/samsung/sm-s918b>,
  <https://doc.samsungmobile.com/SM-S948B/037106260310/eng.html>
- Android 17 x86_64 ARM64 app translation:
  <https://androidlab.it/en/arm64-apps-x86-pc-android-17-libndk-translation>,
  <https://digitalisx64.github.io/>
- Samsung emulator skin (no One UI):
  <https://developer.samsung.com/galaxy-emulator-skin/guide.html>
- Samsung open source terms: <https://opensource.samsung.com/terms>
