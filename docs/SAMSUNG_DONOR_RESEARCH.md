# Samsung One UI 9 Donor Device Research

Date: 2026-12-22

Purpose: pick **one** Samsung device as a research and compatibility
reference for One UI 9 (Android 17). A donor is not a boot target and no
Samsung firmware or APK is copied into ZineROM PC.

## Devices running genuine One UI 9 (Android 17)

Samsung announced One UI 9 on 16 September 2026, starting with the Galaxy
S26, S26+ and S26 Ultra. Later the same rollout reached S25, S24, S23,
Z Fold/Flip models, A-series and tablets; the first devices to ship with
One UI 9 were the Z Fold8 Ultra, Z Fold8 and Z Flip8.
One UI 9.0 is the stable release; **One UI 9.5 is a separate beta** (S26
series, beta from 18 November 2026) and is not the reference firmware here.

Sources:
- Samsung: <https://news.samsung.com/global/samsung-begins-official-rollout-of-one-ui-9-bringing-the-latest-galaxy-experiences-to-more-devices>
- Samsung: <https://news.samsung.com/global/samsung-launches-one-ui-9-beta-for-galaxy-s26-series-users>
- Samsung: <https://news.samsung.com/global/samsung-begins-one-ui-9-5-beta-program>
- Tracker: <https://samupdater.com/one-ui-9-device-list>

## Selected donor: Galaxy S26 Ultra, model SM-S948B (Europe)

| Item | Value | Source |
|---|---|---|
| Model | SM-S948B (Galaxy S26 Ultra, Europe) | Samsung update record |
| SoC | Snapdragon 8 Elite Gen 5 for Galaxy, 64-bit (ARMv9-A, ARM64) | Samsung spec page |
| OS | Android 17 (API 37), One UI 9.0 | Samsung update record |
| Latest stable build seen | `S948BXXS7BZL3` / CSC `S948BOXM7BZL3` (9 Dec 2026) | Samsung update record, firmware archive |
| One UI 9.5 beta (not used) | `S948BXXU7ZZLC` | build tracker |
| Firmware set | BL, AP (`meta_OS17` in AP name), CP, CSC, HOME_CSC; dynamic partitions in `super.img` (lz4), EROFS system partitions | firmware archive listings |
| Public downloads | Yes, listed by third-party archives (SamFrew, SamFW, etc.) | archive listings |
| Licensing | Proprietary; no right to redistribute | Samsung Open Source terms |

Sources:
- <https://doc.samsungmobile.com/SM-S948B/037106260310/eng.html>
- <https://www.samsung.com/de/support/mobile-devices/vergleich-galaxy-s26-ultra-vs-galaxy-s26plus-vs-galaxy-s26>
- <https://samfrew.com/download/Galaxy__S26__Ultra__/2azb/EUX/S948BXXS7BZL3/S948BOXM7BZL3>
- <https://samfw.com/firmware/SM-S948B/EUX/S948BXXS7BZL3>
- <https://frankonedigital.com/build-watch>
- <https://opensource.samsung.com/terms>

## Why SM-S948B is the most useful donor

1. **Stable One UI 9.0 on Android 17**, not a beta: it is the same API
   level (37) as the ZineROM Alpha 2 base, so framework and permission
   comparisons are meaningful.
2. **Widely archived, unencrypted Odin packages**: full BL/AP/CP/CSC files
   are listed publicly, which allows read-only analysis of package names,
   manifest permissions, native libraries and framework dependencies.
3. **Single SoC family (Snapdragon/ARM64)** for all regions, so one donor
   describes the One UI 9 platform without Exynos variants.
4. **Reference-grade One UI 9.0**, not One UI 9.5 beta or an older ported
   build; S26 Ultra gets the full feature set (DeX, Knox, Now Brief, etc.).

Other candidates: S26 / S26+ share the same firmware generation and are
equally valid; Z Fold8/Flip8 shipped One UI 9 first but their foldable
hardware adds dependencies that are not relevant to a PC. S25/S24/S23
devices run the same One UI 9 but added later, so S26 Ultra is the first
and cleanest reference.

## Limits of this selection

- The donor is a reference only. It is ARM64 phone hardware with Samsung
  TrustZone/Knox, Samsung HALs and a Samsung boot chain; none of that runs
  on an Intel x86_64 laptop.
- Firmware archive listings show public availability, not a license to
  redistribute. ZineROM PC does not download, bundle or ship Samsung files.
- No SM-S948B firmware was downloaded in this session; this research is
  based on Samsung records and public archive listings.
