# Fresh-Eyes Review — Phase 11 (Native iOS Bridge, Notifications, Localization & Accessibility)

- **Scope Reviewed:** Phase 11 diff against `phase-11-start` (`f2f86c1`), locked tests (`test_notifications.gd`, `test_native_bridge.gd`, `test_localization_9_locales.gd`, `test_a11y_settings.gd`), `verify.sh full`, and `docs/captures/phase-11/*.png`.

## What Was Built
1. **WordArkNative iOS Plugin Source (`ios/plugins/word_ark_native/`):** Authored `.gdip`, `WordArkNative.h`, `WordArkNative.mm`, `WordArkNativeBridge.swift`, and `BUILD.md` supporting iOS Reduce Motion, VoiceOver, Dynamic Type scaling, haptic generators, and `UNUserNotificationCenter`.
2. **Notifications (`NotificationService`, `SettingsSheet`, `ArkShell`):** Enforces `<= 1` scheduled notification per calendar day, defers OS permission prompt via a gentle pre-prompt after Level 10 or first Daily Rescue, persists daily/time/hearts-full prefs, and surfaces `"Available on iPhone and iPad"` honestly outside iOS.
3. **Localization & Accessibility (`localization_ark.json`, `Localization`, `AccessibilityService`, `BubbleEntity`):** Registered 9-locale Word Ark translations (`en`, `tr`, `es`, `ja`, `de`, `fr`, `pt`, `ru`, `ko`), wired platform accessibility sync, and added `ColorblindPatternBadge` symbols (`❄`, `◆`, `▲`, `✦`, `★`, `●●`, `●`) onto bubbles when `colorblind_patterns` is enabled.

## Findings Caught & Fixed During Phase 11
1. **`BubbleEntity` Off-Tree Autoload Lookup:** Initial `refresh_accessibility_patterns()` ran during `setup_from_data()` before `BoardController.add_child(ent)`, triggering `Can't use get_node() with absolute paths from outside the active scene tree`; guarded with `is_inside_tree()` and triggered cleanly in `_ready()`.
2. **Godot 4 Strict GDScript & Autoload Checks:** Removed `class_name` conflict on `NotificationService` autoload, replaced `tr()` with `TranslationServer.translate()` in static methods, typed `var parsed: Variant` in `localization.gd`, and removed duplicate `set_system_reduce_motion` in `accessibility.gd`.
3. **French Cognate Check in 9-Locale Lint:** Updated French labels for `"Voyage"` (`"Traversée"`) and `"Notifications"` (`"Alertes"`) in `localization_ark.json` so all 9 locales hold distinct non-English strings.

## Verification & Blocks
- **Full Suite:** `bash scripts/verify.sh full` -> `RUN_TESTS_SUMMARY files=54 passed=672 failed=0` with `0` engine errors.
- **Captures:** `8` PNGs in `docs/captures/phase-11/` inspected across German Easy-Read 130% and Japanese Settings with Unicode glyphs crisp and zero layout clipping.
- **Explicit Block (`AC-11.1` binary):** Compiling `word_ark_native.xcframework` is **BLOCKED** on this Windows workstation (no macOS/Xcode); JJ must run `xcodebuild` per `ios/plugins/word_ark_native/BUILD.md`.
