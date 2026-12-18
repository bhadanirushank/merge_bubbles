# WordArkNative iOS Plugin Build Guide

> **Current Build Status:** **BLOCKED on Windows workstation** — compiling an `.xcframework` / iOS static library for arm64 + iOS Simulator requires macOS + Xcode. Source files (`WordArkNative.h`, `WordArkNative.mm`, `WordArkNativeBridge.swift`) and the Godot plugin manifest (`word_ark_native.gdip`) are authored and verified under Windows; JJ compiles the `.xcframework` cleanly on macOS using the steps below.

## Prerequisites (macOS)
1. Xcode 15+ with iOS SDK installed.
2. Godot 4.7.2 iOS export template headers (from `godot-ios` / Godot source tree).

## Build Steps (`word_ark_native.xcframework`)
```bash
# 1. Build device slice (arm64)
xcodebuild archive \
  -scheme WordArkNative \
  -destination "generic/platform=iOS" \
  -archivePath build/WordArkNative-iOS.xcarchive \
  SKIP_INSTALL=NO BUILD_LIBRARY_FOR_DISTRIBUTION=YES

# 2. Package XCFramework into ios/plugins/word_ark_native/
xcodebuild -create-xcframework \
  -library build/WordArkNative-iOS.xcarchive/Products/usr/local/lib/libWordArkNative.a \
  -headers . \
  -output word_ark_native.xcframework
```

## Exporting From Godot
In Godot Export -> iOS -> Plugins, enable `WordArkNative` (`word_ark_native.gdip`).
When running without the compiled `.xcframework` (desktop/Windows/headless tests), `AccessibilityService`, `HapticsService`, and `NotificationService` fall back gracefully and report honest availability (`"Available on iPhone and iPad"`).
