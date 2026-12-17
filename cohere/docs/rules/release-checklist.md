# Release checklist
1. `RELEASE=1 bash scripts/verify.sh full` green (no TODO_FROM_JJ left).
2. iOS export preset: display name "Word Ark", clean bundle ID `com.wordark.animalrescue`, `application/min_ios_version="15.6"` (and confirm Xcode `IPHONEOS_DEPLOYMENT_TARGET = 15.6` after export), portrait, iPad supported (`targeted_device_family=2`), plugin WordArkNative enabled, no unused capabilities.
3. Export Xcode project → build on device → run device checklist D1–D12.
4. App Store Connect: metadata from docs/store/, privacy label, age rating, review notes, screenshots (6.7"/6.9" and 6.5" iPhone + 12.9"/13" iPad), support/privacy URLs.
5. Archive, upload, TestFlight smoke (D1, D2, D6), submit.
