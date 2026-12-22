# Genuine Samsung One UI 9 Port to the Lenovo IdeaPad 330-15IKB — Feasibility Report

Date: 2026-12-22
Target: Lenovo IdeaPad 330-15IKB (81DE), Intel Core i5-8250U, Intel UHD Graphics 620,
AMD Radeon 530, 8 GB RAM, x86_64, internal HDD.
Requested target: genuine Samsung One UI 9 on Android 17 (Samsung framework, SystemUI,
Settings, launcher, Samsung apps/services where technically compatible).
Donors evaluated: Galaxy S26 Ultra (SM-S948B) and Galaxy S23 Ultra (SM-S918B).
Current ZineROM PC Alpha 2 base: LineageOS 24.0 for x86_64 PCs (CapivaOS), Android 17
(API 37). This ISO is only a research and testing baseline for this report.

## Verdict

**A genuine Samsung One UI 9 operating system on this laptop is not technically
achievable with the public firmware and tooling that exist today.** The blockers are
below. No repository build or overlay was changed to pursue this objective. The
feasibility report is the only new document.

## 1. Why the port fails — exact blockers

### 1.1 Architecture: the Samsung system is ARM64 only

- Samsung firmware for SM-S948B and SM-S918B is built for `arm64-v8a` with
  `armeabi-v7a` (32-bit ARM). It has no x86_64 code.
- The Android runtime (ART) is mostly architecture-neutral, but the system image is
  not. `zygote`, `system_server`, SurfaceFlinger, the HALs, `libandroid_servers`,
  `libui`, `libgui`, `libinputflinger`, and every native service are ARM64 ELF files.
- On an x86_64 PC, a native bridge (ARM-to-x86 translator) works only inside an
  **app process**. It does not replace system libraries or the system server.
  Android 17 x86_64 builds translate ARM64 app libraries only (`libndk_translation`,
  closed, from Google's emulator images; the open Digitalis/Berberis backend is for
  apps too). There is no 32-bit ARM translation on this stack.
- To run Samsung's framework on x86_64 you would need to rebuild the whole Android
  framework and system services as x86_64 from Samsung's source. That source is not
  public.

### 1.2 Samsung framework and system services are closed and not add-on APKs

- One UI is not a set of apps on top of AOSP. Samsung changes `framework.jar`,
  `services.jar`, SystemUI, Settings and adds many Samsung system services and shared
  UIDs. Those classes live in the boot classpath of the Samsung build.
- `system_server` is one process built from AOSP plus Samsung code and Samsung native
  libraries. AOSP/LineageOS `system_server` cannot load Samsung's framework services,
  and Samsung's `system_server` cannot start on a non-Samsung build.
- Samsung's SystemUI and One UI Home depend on these framework classes, Samsung
  providers, Samsung signature permissions and Samsung overlays. Re-signed copies of
  the APKs fail signature checks and cannot find the missing classes or services.

### 1.3 Non-Samsung One UI ports prove the ARM64 + vendor requirement

The working community ports show what a real port needs:

- **UN1CA** (Samsung devices to Samsung devices) requires an `arm64-v8a` +
  `armeabi-v7a` device, a Samsung or SoC vendor kernel with Samsung patches, and EROFS
  system partitions. It does not support x86_64.
- **oneui-renoir** (One UI 8, Galaxy S23 firmware on a Xiaomi Mi 11 Lite 5G) works
  only because the target is another **ARM64 Treble phone**. The port keeps the
  Xiaomi's own vendor, kernel and modem, stacks Samsung's system/system_ext/product
  over them, and adds small native shims and resource overlays. Samsung's camera app
  is removed because it needs Samsung's camera HAL. Knox features are expected not to
  work. The laptop has no ARM64 vendor partition, no Treble vendor and no Samsung HALs
  to shim against.
- No public One UI port to x86_64 exists. A "One UI GSI" found on XDA is still an
  ARM64 image for ARM64 phones.

### 1.4 Kernel, HAL and TrustZone dependencies

- Samsung's kernel tree carries Samsung and SoC patches. Samsung HALs and services
  expect Samsung kernel drivers, Samsung's TrustZone and Knox protections.
- The x86_64 base has a standard Linux kernel with PC hardware: i915/Mesa, minigbm,
  drm_hwcomposer, PC audio, Intel/Realtek Wi-Fi. It has no Samsung display, camera,
  biometrics, sensor or vibrator HALs.
- Even a partial Samsung user interface would need new x86_64 HALs and shims for
  every Samsung dependency. That is new engineering, and the result would still not
  be genuine One UI 9.

### 1.5 Signing, security and redistribution

- Android grants signature permissions and shared UIDs only to APKs signed with the
  Samsung key. Re-signing Samsung APKs with a ZineROM key breaks that trust. A port
  must disable verified boot and patch the framework permission checks.
- Samsung publishes only part of its source (GPL kernel and some open components).
  The framework and system apps are proprietary. Redistributing Samsung firmware or
  repacked Samsung APKs without authorization is not allowed. ZineROM PC does not
  include or distribute Samsung binaries.

### 1.6 Hardware mismatch

- One UI 9 features such as DeX, Knox, Galaxy AI, camera and biometrics depend on
  Samsung devices and services. The IdeaPad has Intel/AMD/Realtek hardware, a laptop
  embedded controller, touchpad and keyboard. Samsung SystemUI and Settings do not
  model this hardware.

### 1.7 Donor comparison does not change the verdict

| Donor | Software | Chipset | Firmware availability | Use for an x86_64 port |
|---|---|---|---|---|
| Galaxy S26 Ultra SM-S948B | One UI 9.0 / Android 17, build `S948BXXS7BZL3` (Dec 2026) | Snapdragon 8 Elite Gen 5 for Galaxy (ARM64) | Public firmware exists | Newest One UI 9.0 reference. ARM64 only. Closed framework. |
| Galaxy S23 Ultra SM-S918B | One UI 9.0 / Android 17 (since Oct 2026), latest `S918BXXSAGZL3` (21 Dec 2026) | Snapdragon 8 Gen 2 for Galaxy (ARM64) | Public firmware exists | ARM64 only too, but has community One UI port tooling (for example oneui-renoir uses S23 firmware). The more practical donor if anyone ever attempts a port. |

Both donors are ARM64 phones with locked Samsung frameworks. Switching donor does not
remove any of the blockers in sections 1.1 to 1.6.

## 2. What would be needed for a real attempt

If someone still wants to try a genuine port, the minimum scope is:

1. Permission to use Samsung firmware in a derived image (not given by Samsung).
2. A fork of AOSP 17 with the Samsung framework, services, SystemUI and Settings
   rebuilt as x86_64 (no source exists today).
3. New x86_64 HALs replacing every Samsung HAL used by the framework, plus a
   compatibility layer for Samsung kernel drivers and TrustZone calls.
4. A rewrite of the display compositor and window integration for minigbm/Mesa.
5. Disabled verified boot and patched permission checks.

This is a multi-person-year project, not a port of an existing package, and it
depends on redistribution rights ZineROM does not have. It is not a realistic path.

## 3. Technically valid alternatives

| Option | What it gives | Honest label | Verdict |
|---|---|---|---|
| A. ZineROM original interface on Android 17 x86_64 | Working PC OS, original launcher/desktop inspired by One UI 9 design rules, bootable and installable on the IdeaPad | "ZineROM PC Home", **not One UI 9** | Recommended. Buildable with current tools. |
| B. Samsung apps only through ARM translation | One UI Home may install only after re-signing and patching, and will still miss Samsung framework classes and providers | Not genuine One UI 9 | Not recommended; low chance of a stable result. |
| C. Run One UI 9 in an emulator or VM on the laptop | Phone UI in a window | Not bare metal, not the target | Rejected by the project rules. |
| D. Samsung Galaxy Book or phone | Genuine One UI (Galaxy Book uses Windows with Samsung apps, not phone One UI) | Different hardware | Not ZineROM. |

## 4. Repository impact

- No build script, base image, overlay or installer was changed for this report.
- The Alpha 2 Android 17 base and ISO stay as the research and testing baseline.
- The uncommitted draft launcher files from the earlier UI step were removed; they
  were never committed.
- The project documentation still describes the original-interface plan. Any change
  to that objective needs a decision from the project owner.

## Sources checked (22 Dec 2026)

- Samsung update notes for SM-S918B (Android 17, One UI 9):
  <https://doc.samsungmobile.com/SM-S918B/025832230221/roh.html>
- SM-S918B latest build and dates: <https://firmwareindex.com/samsung/sm-s918b>
- One UI 8 port to a non-Samsung ARM64 phone (vendor/kernel/shims requirements):
  <https://github.com/janhurn9400/oneui-renoir>
- UN1CA compatibility definition (ARM64, Samsung kernel, EROFS):
  <https://github.com/Fede2782/UN1CA/wiki/UN1CA-Compatibility-Definition-Document>
- Android 17 x86_64 ARM64-only translation and limits:
  <https://androidlab.it/en/arm64-apps-x86-pc-android-17-libndk-translation>
- Digitalis (open ARM64-to-x86_64 app translation for AOSP):
  <https://digitalisx64.github.io/>
- Android 17 GSI release notes: <https://developer.android.com/about/versions/17/gsi-release-notes>
- Samsung open source terms: <https://opensource.samsung.com/terms>
