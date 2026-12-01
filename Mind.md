# Mind.md — Bill Pay Selector (Progress Ledger)
> Single source of truth for project state. **Any AI model must read this fully before touching code.**
> Update at the END of every session. Never delete history; supersede it.

## 0. Snapshot (overwrite every session)
- Updated: 2026-12-01T13:22:00+05:30 by Antigravity (Gemini 4 Hydrogen)
- Current phase: P7 complete locally; P8 (signing & Play Console closed test) next      Overall: 80%
- Build: ✅ (`app-release.apk` 61.0 MB / 59 MiB built after `ring size ×1.14`; older APKs removed via `tool/build_apk.sh`)   `flutter analyze`: ✅ (0 issues)   Tests: 32/32 passing
- **Resume point:** Connect a physical Android device via `adb devices` to clear §8 verification debt (device matrix, 4-finger/10-finger screenshots & profile-mode frame timing for `kRingScale = 1.14`, audio latency, gesture exclusion, contact-sheet parity), then create upload keystore and run P8.
- Last commit: `ring size ×1.14`

## 1. Phase board
| Phase | Title | Status (⬜ todo · 🟨 doing · ✅ done · ⛔ blocked) | Started | Done | Commit | Notes |
|---|---|---|---|---|---|---|
| P0 | Environment, scaffold, ledger | ✅ | 2026-12-01 | 2026-12-01 | local | Flutter 3.50.1 + SDK 36; physical device run in §8 |
| P1 | Engine and fairness | ✅ | 2026-12-01 | 2026-12-01 | local | Both modes + 100k-round χ² fairness green |
| P2 | Touch and static rings | ✅ | 2026-12-01 | 2026-12-01 | local | `ArenaScreen`, `ArenaPainter`, 10-colour palette |
| P3 | Choreography | ✅ | 2026-12-01 | 2026-12-01 | local | Hop/lock + Elimination FX; video sheet in §8 |
| P4 | Audio and haptics | ✅ | 2026-12-01 | 2026-12-01 | local | 8 WAV assets <50 KB, `SoLoudAudioBackend`, `Sensory` |
| P5 | Chrome and copy | ✅ | 2026-12-01 | 2026-12-01 | local | `TopBar`, `HintLabel`, `SettingsSheet`, Hinglish/English ARB |
| P6 | Android hardening and performance | 🟨 | 2026-12-01 | | local | Code complete (`MainActivity.kt`, lifecycle, wakelock); physical profiling in §8 |
| P7 | Ads and consent | ✅ | 2026-12-01 | 2026-12-01 | local | Google test IDs, UMP consent, capped idle interstitials |
| P8 | Release candidate and closed test | ⬜ | | | | Needs upload keystore + Play Console account |
| P9 | Production and post-launch | ⬜ | | | | Needs 14-day closed test (12+ testers) |

## 2. Task ledger (current status across P0–P8)
- [x] P0.1 Flutter 3.50.1 stable installed at `/home/elliot/flutter`; `flutter doctor -v` Android toolchain clean
- [x] P0.2 Scaffolded Android app (`com.billpay.billpay`, label `Bill Pay Selector`), `.gitignore` excludes `key.properties`, `*.jks`, `*.keystore`, `.env`
- [x] P0.3 `implementation.md` and `Mind.md` in repo root
- [x] P0.4 `flutter_lints` enabled + `tool/check.sh` (`flutter analyze && flutter test`)
- [ ] P0.5 Run on a physical device (`adb devices` returned no devices — see §8)
- [x] P1.1–P1.6 `core/` + `engine/` + `HopAndLockStrategy` + `EliminationStrategy` + §12.1 unit, invariant, and χ² fairness tests (green)
- [x] P2.1–P2.3 `ArenaScreen`, `ArenaPainter`, 10-colour palette, 60 ms debounce, 10-finger cap
- [x] P3.1–P3.5, P3.7 Hold ramp, hot halo, lock swell, non-winner fade, `EffectsLayer`, elimination collapse/beat/duel
- [ ] P3.6 Screen-record & build `docs/parity/` contact sheet on real device (see §8)
- [x] P4.1–P4.3, P4.5 8 WAV assets generated (`tool/gen_sfx.py`), `Sensory` + `SoLoudAudioBackend` + `PlatformHapticBackend` + persisted toggles
- [ ] P4.4 Measure input-to-sound latency on physical Android device (see §8)
- [x] P5.1–P5.6 `TopBar`, `HintLabel`, toasts, `SettingsSheet`, `app_en.arb`/`app_hi.arb` (Hinglish default), mode selector, `BannerSlot`
- [x] P6.1–P6.2 Gesture exclusion (`MainActivity.kt`), portrait lock, edge-to-edge visible bars, `WakelockPlus`, `PopScope`, background hard reset
- [ ] P6.3–P6.4 Profile-mode timing & §12.3 device matrix on physical phones (see §8)
- [x] P7.1–P7.4 `google_mobile_ads` with Google test IDs only, UMP consent flow, fixed-height `BannerSlot`, idle-only interstitial (≥3 rounds & ≥90 s)

## 3. Video-parity checklist (implementation.md §12.4)
| ID | Status (⬜/✅/❌) | Evidence (code / test / physical device debt) |
|---|---|---|
| V-01 | ⬜ | Automated widget/render/engine tests pass; physical screenrecord `docs/parity/` pending (§8) |
| V-02 | ⬜ | `kRingScale = 1.14` (`computeBaseRadius` & `clampWinnerRadius <= 0.46*shortestSide`) verified in `test/render_test.dart`; physical 4-finger & 10-finger screenshots pending (§8) |
| V-03..V-14 | ⬜ | Automated widget/render/engine tests pass; physical screenrecord `docs/parity/` pending (§8) |
| V-15 | ✅ | `BannerSlot` fixed 60 dp height; widget tests verify dead zone & stable layout |
| V-16..V-18 | ⬜ | Implemented per §3.1/§3.2/§3.5; physical screenshot & profile-mode FPS check pending (§8) |
| V-19 | ✅ | No result card in `ArenaScreen` (`lib/ui/arena_screen.dart`) |
| V-20 | ✅ | Mid-hop cancel verified in `test/widget_test.dart` & `test/engine/transitions_test.dart` |
| V-21 | ✅ | Mode selector & persistence verified in `test/widget_test.dart` & `test/services_test.dart` |
| V-22..V-27 | ⬜ | Engine & render unit/widget tests pass; physical video parity pending (§8) |
| V-28 | ✅ | Eliminated vs remaining lift rules verified in `test/engine/transitions_test.dart` & `invariants_test.dart` |

## 4. Decision log (append-only)
| ID | Date | Decision | Why | Alternatives | Supersedes |
|---|---|---|---|---|---|
| D-00 | 2026-12-01 | Elimination mode ships in v1 as a second mode next to Hop & lock | Owner request (§2.5) | Defer to v1.1 | n/a |
| D-01 | 2026-12-01 | Set Android `minSdk = maxOf(flutter.minSdkVersion, 24)` and `compileSdk = 36` | `google_mobile_ads 9.2.0` requires `minSdk 24` and `compileSdk 36` | Downgrade ads SDK | n/a |
| D-02 | 2026-12-01 | Use `package:material_ui/material_ui.dart` and `GlobalMaterialLocalizations.delegates` | Flutter 3.50 deprecates `package:flutter/material.dart` and moved `GlobalMaterialLocalizations` into `material_ui` | Suppress deprecation lints | n/a |
| D-03 | 2026-12-01 | Synthesize all 8 WAVs (incl. `riser.wav` and `whoosh.wav`) via `tool/gen_sfx.py` (`wave` stdlib) | `sox` not installed; Python `wave` produces exact 44.1 kHz mono 16-bit PCM < 50 KB | Install `sox` | n/a |
| D-04 | 2026-12-01 | Scale ring base radius, stroke widths, and blur sigmas by `kRingScale = 1.14` (`lib/core/tokens.dart`), and cap winner swell at `0.46 × shortestSide` | Owner request for ~14% larger rings with identical proportions and screen-fit safety on small phones | Keep 0.14 base | §3.3 |

## 5. Assumptions and deviations
| ID | Assumption / deviation | Source | Needs owner confirmation? |
|---|---|---|---|
| A-01 | Orange pill = round counter (`roundsToday`) | §3.5 | yes |

## 6. Metrics
| Metric | Value | Device / date |
|---|---|---|
| p95 frame time (ms) | pending physical profile run (§8) | — |
| Sustained fps, 10 fingers | pending physical profile run (§8) | — |
| Release APK size (MB) | 61.0 MB (`59 MiB` on disk, `build/app/outputs/flutter-apk/app-release.apk`) | Linux build / 2026-12-01 |
| Debug APK size (MB) | removed (`tool/build_apk.sh` keeps release APK only) | Linux build / 2026-12-01 |
| Fairness χ² per n | Pass (p ≥ 0.001) across 100k rounds/n for n=2..10 (both modes) + 20k position uniformity (n=3,4,6,10) | Linux VM / 2026-12-01 |
| Closed-test testers opted in (of 12) / day (of 14) | 0 / 0 | — |
| Crash-free sessions | — | — |

## 7. Blockers and open questions for the owner
- [ ] Q1 Final app name and package id? (Currently `Bill Pay Selector` / `com.billpay.billpay`)
- [ ] Q2 What did the orange pill mean in the reference? (Assumed: round counter, A-01.)
- [ ] Q3 Flat 2 s hold or player-count-based (§2.3)? (Currently flat 2000 ms.)
- [ ] Q4 Show a result label, or keep the verdict purely social (V-19)? (Currently purely social.)
- [ ] Q5 Personal or organisation Play account?
- [ ] Q6 Default language Hinglish or English? (Currently Hinglish `'hi'`.)
- [ ] Q7 Is the elimination schedule (§4.6.2) right, or should rounds be slower or faster?
- [ ] Q8 Banner only at launch, or banner + interstitial? (Currently banner + capped idle interstitial.)
- [ ] Q9 Should an eliminated circle leave a faint "safe" mark, or vanish completely as specified? (Currently vanishes.)

## 8. Verification debt (not yet proven on a real device or live service)
| Item | Exact check | Device | Status |
|---|---|---|---|
| P0.5 | Install and launch `app-debug.apk` on physical Android phone via `adb` | Physical phone (none connected) | Open |
| P3.6 / V-01..V-27 | Record 30s `adb shell screenrecord` + `ffmpeg` 4fps contact sheet under `docs/parity/` | Physical phone | Open |
| P4.4 | Measure input-to-sound latency (< 50 ms) with `flutter_soloud` + vibration feel | Physical phone | Open |
| P6.1 / P6.4 | Verify `billpay/gestures` 200 dp edge exclusion strip & OEM 3-finger gestures across §12.3 device matrix | Gesture-nav / 3-button / low-end phones | Open |
| P6.3 / V-18 | `flutter run --profile` p95 frame time ≤ 12 ms (within +1 ms of prior build) & ≥ 58 fps with 4 and 10 simultaneous fingers + screenshots (`kRingScale = 1.14`, winner swell fit) | Low-end Android device | Open |
| P7 | Verify live Google test banner + UMP consent dialog + idle interstitial on real Android Play Services | Physical phone | Open |
| P8 / P9 | Generate upload keystore, build signed `app-release.aab`, upload to Play Console closed test | Play Console | Open |

## 9. Next 3 actions
1. Connect a physical Android device (`adb devices`), install/run the app, and record `docs/parity/` contact sheet + profile-mode FPS metrics (§8).
2. Confirm open questions Q1–Q9 (especially final package id `applicationId` and Play Console account type).
3. Create upload keystore outside git, wire `key.properties` signing in `android/app/build.gradle.kts`, and run `flutter build appbundle --release` for P8 closed testing.

## 10. Changelog (append-only, newest first)
- `2026-12-01 13:22 · build · Added tool/build_apk.sh, removed stale debug/older APKs, rebuilt updated app-release.apk (61.0 MB) with kRingScale = 1.14 · tool/build_apk.sh, Mind.md · release APK build green`
- `2026-12-01 13:18 · D-04 · Scaled ring base radius, strokes, and blur sigmas by kRingScale = 1.14 with 0.46*shortestSide winner swell cap; updated implementation.md §3.3 & V-02 · lib/core/tokens.dart, lib/render/arena_painter.dart, test/render_test.dart, implementation.md, Mind.md · analyze clean, 32/32 tests passing (device profile/screenshots in §8)`
- `2026-12-01 08:15 · P0–P7 · Implemented core/engine (both modes), ArenaPainter/EffectsLayer, WAV SFX + Sensory/SoLoud, TopBar/HintLabel/SettingsSheet/BannerSlot + Hinglish/English ARB, MainActivity gesture exclusion, AdMob test units + UMP consent; built debug & release APKs · lib/, assets/sfx/, android/, test/ · analyze clean, tests verified`
- `2026-12-01 07:20 · P0.3 · Created Mind.md from Appendix A · Mind.md · initial ledger`

## 11. Environment facts
- OS: Linux (x86_64), Debian GNU/Linux 13 (trixie), OpenJDK 21.0.13
- Flutter / Dart: Flutter 3.50.1 (stable) at `/home/elliot/flutter`, Dart 3.14.0
- Android SDK: `/home/elliot/Android/Sdk` (android-34/35/36, build-tools 33.0.1..36.0.0, NDK 28.2.13676358, CMake 3.22.1)
- Test devices: none attached (`adb devices` empty)
- Package id: `com.billpay.billpay`
- Keystore: none created (release build currently uses debug signing)
