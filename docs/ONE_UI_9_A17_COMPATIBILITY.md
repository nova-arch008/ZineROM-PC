# Genuine One UI 9 Components on ZineROM PC (Android 17 x86_64)

Date: 2026-12-22
Base under test: LineageOS 24.0 for x86_64 PCs, Android 17 (API 37),
x86_64 with ARM translation libraries, Linux 7.2, Mesa 26.
Donor reference: Galaxy S26 Ultra SM-S948B, One UI 9.0, Android 17.
Earlier analysis (Android 13 base): `docs/ONE_UI_9_ANALYSIS.md`.

## Short answer

Genuine Samsung One UI 9 components still **cannot** be integrated into
ZineROM PC as a working system. The move to Android 17 removes the
**Android version gap** (both are API 37), but the decisive blockers
remain: Samsung framework and services, signature permissions and shared
UIDs, Samsung hardware/TrustZone dependencies, ARM64 native code, and
redistribution rights. The broader One UI 7/8/9 feasibility report is
`docs/ONEUI9_PORT_FEASIBILITY.md`; One UI 8 is the most viable hypothetical
candidate, and all versions are still blocked on x86_64. ZineROM PC does not
call any build One UI 9, and an original interface is not a substitute for
the owner's genuine One UI objective.

## Component by component

| Component | Needs | On ZineROM PC Android 17 x86_64 | Why |
|---|---|---|---|
| Samsung SystemUI (`com.android.systemui`, Samsung build, version 17) | Samsung framework classes/services, Samsung resources and overlays, signature permissions, Samsung SystemUI plugin stack; replaces the OS UI provider | **No** | AOSP/Lineage SystemUI is part of the system image. Swapping in Samsung's SystemUI without its framework and overlays is expected to crash, not to work. No public port to non-Samsung or x86_64 exists. |
| One UI Home (`com.sec.android.app.launcher`) | Samsung SDK/framework APIs, providers, widgets, signature permissions, ARM64 native libs | **No (unmodified)** | Signature checks fail after re-signing; framework classes are missing. ARM translation can run ARM code but supplies no Samsung classes, keys or services. |
| Samsung Settings / SecSettings | Deep hooks into Samsung settings providers and system services | **No** | Depends on Samsung services it does not ship with. |
| Samsung framework (SEP/SEM services, framework jars, resources) | Must match the system build; boot classpath and system services; shared UIDs | **No** | Not present in LineageOS. Not add-on APKs. |
| Samsung Account, Bixby, Galaxy Store, SmartThings | Samsung cloud services and device scope | **Not relevant** | Not OS shell components. |
| Knox / Knox Vault | Samsung TrustZone, hardware root of trust, Samsung signing and provisioning | **No** | An Intel IdeaPad has no Samsung trust chain. |
| DeX | Samsung framework and Galaxy device support | **No** | Samsung developer docs describe DeX as Samsung code plus hardware integration. ZineROM uses the LineageOS PC desktop (taskbar, free windows). |
| Samsung HALs (camera, biometrics, sensors, radios) | Samsung vendor partition and Galaxy hardware | **No** | The laptop uses Intel/AMD/Realtek hardware with Linux drivers and PC HALs. |

## What changed with Android 17

- **Solved:** version mismatch. One UI 9 and the Alpha 2 base are both
  Android 17 (API 37), so hidden-API and manifest-level differences are
  much smaller than with the Android 13 base.
- **Not solved:** Samsung signature permissions and shared UIDs (re-signing
  breaks trust), Samsung framework/system services, Samsung hardware
  dependencies, ARM64 native code, and the missing right to redistribute
  Samsung binaries.

## Evidence about ports

- Community One UI 9 ports exist **for Samsung devices only** (Galaxy S20
  FE Snapdragon, S22 series, S9/Note9) and use device-specific patches to
  framework and vendor files:
  <https://github.com/YatogamiRaito/s20fe-oneui9>,
  <https://github.com/l31-sm/ProjectDoze>,
  <https://github.com/Eend15/Unofficial-Un1ca-9810>.
- App-level One UI compatibility shims exist for Samsung-to-Samsung or
  rooted setups (e.g. Dressroom), not a full One UI system on AOSP/x86.
- No verified public One UI 9 port to x86_64, CapivaOS, Bliss OS or any
  non-Samsung device was found (search Dec 2026).
- Google publishes Android 17 GSI images for Treble phones; CapivaOS is an
  Android 17 PC project. Neither is a One UI port.

Sources:
- <https://developer.android.com/about/versions/17/gsi-release-notes>
- <https://github.com/BlueOutside/Dressroom-Advanced/blob/main/docs/research/ONE_UI_SYSTEMUI_DEEP_DIVE.md>
- <https://developer.android.com/guide/app-compatibility/restrictions-non-sdk-interfaces>
- <https://source.android.com/docs/security/features/apksigning>
- <https://docs.samsungknox.com/admin/fundamentals/whitepaper/samsung-knox-mobile-security/system-security/hw-backed-security>
- <https://developer.samsung.com/samsung-dex/how-it-works>
- <https://opensource.samsung.com/terms>

## Legal position (unchanged)

Samsung firmware, APKs, framework binaries, resources and signing keys are
proprietary. Public firmware archives show availability, not permission to
redistribute. ZineROM PC does not include, download or redistribute
Samsung firmware, APKs or proprietary files, and does not use Samsung
names, logos, icons or fonts.

## ZineROM PC direction

An earlier idea for an original ZineROM interface inspired by One UI 9
(calm cards, clock/briefing header, quick panel, PC dock and snapping) was
**not built** and was **not chosen** as a substitute for genuine One UI. The
owner rejected theming LineageOS. The Alpha 2 ISO runs the LineageOS PC
desktop and is not One UI. The project needs an owner decision if it stays on
genuine One UI only.
