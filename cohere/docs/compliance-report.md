# Word Ark: Animal Rescue — App Store Compliance Report

- **Target Product:** `Word Ark: Animal Rescue` (`com.wordark.animalrescue`)
- **Audit Scope:** Full repository (`ark/`, `scripts/`, `scenes/`, `assets/`, `ios/`, `export_presets.cfg`)

## Compliance Matrix
| Requirement | Verification Result | Evidence |
|---|---|---|
| **Zero Ads / Zero Ad SDKs** | **PASS** | `tests/lint/test_forbidden_symbols.gd` (`5/5`), zero `AdMob`/`GADApplicationIdentifier` symbols |
| **Zero In-App Purchases (IAP)** | **PASS** | `tests/lint/test_forbidden_symbols.gd`, `tests/unit/test_supplies.gd` (coins-only at 250/750) |
| **Zero External Telemetry / Data Collection** | **PASS** | `export_presets.cfg` (`collects_data=false`), `ios/PrivacyInfo.xcprivacy` (`NSPrivacyTracking = false`) |
| **Export Encryption Compliance** | **PASS** | Offline save only (`export_presets.cfg`: `encrypt_pck=false`, `permissions/internet=false`); standard OS HTTPS not invoked directly -> Apple Exempt (`ITSAppUsesNonExemptEncryption = false`) |
| **Kids / Family Safety (Age 4+)** | **PASS** | Zero external links when `TODO_FROM_JJ_*` unset, offline legal reader in `res://ark/legal/`, zero chat or UGC |
| **Fair Odds Transparency** | **PASS** | `DailyWheelSheet` prints exact weights via `DailyWheelService.get_odds_table()` |
| **Local Notification Restraint** | **PASS** | Max 1/day local schedule (`NotificationService`), deferred pre-prompt after L10 / first Daily Rescue |
| **Non-iOS Feature Honesty** | **PASS** | Settings & Notifications UI displays `"Available on iPhone and iPad"` outside iOS |

## Pre-Submission JJ Checklist (`verify.sh RELEASE=1`)
Before clicking Submit on App Store Connect, JJ populates in `ark/config/brand_config.gd`:
1. `TODO_FROM_JJ_PRIVACY_URL`
2. `TODO_FROM_JJ_TERMS_URL`
3. `TODO_FROM_JJ_SUPPORT_URL`
4. `TODO_FROM_JJ_SUPPORT_EMAIL`
5. `TODO_FROM_JJ_TRADEMARK_CHECKED` (`true`)
6. Compile `word_ark_native.xcframework` on macOS Xcode per `ios/plugins/word_ark_native/BUILD.md`.
