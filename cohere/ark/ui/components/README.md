# Word Ark UI Components (`res://ark/ui/components/`)

Reusable, realm-tinted, accessible UI components driven by `ArkTokens`, `ArkTheme`, `MotionKit`, `AccessibilityService`, `HapticsService`, `AudioFx`, and `InputGuard`.

## Components
- **`ArkButton`** (`ark_button.tscn`) — Variants `primary`, `secondary`, `ghost`, `icon`. Enforces `>= 44x44` pt target size, 1-frame press feedback, light haptic, UI click, 300 ms `InputGuard` repeat-tap guard, and auto-expands at `130%` text scale.
- **`ArkPanel`** (`ark_panel.tscn`) — Realm-harmonized glass panel with `raised` elevation and soft drop shadow.
- **`BottomSheet`** (`bottom_sheet.tscn`) — Safe-area-aware modal sheet (`max_height <= 92%` of safe viewport) with grabber, swipe-down dismiss (`> 30%` or fast flick), scrim tap dismiss, and `✕` close button.
- **`ArkDialog`** (`ark_dialog.tscn`) — Centered confirmation modal with scrim, wrapping title/body, and `ArkButton` actions.
- **`ArkToast`** (`ark_toast.tscn`) — Top banner toast sliding in with `MotionKit` and auto-dismissing after 2 s.
- **`ArkChip`** (`ark_chip.tscn`) — Selectable pill/chip filter (`>= 44` pt height).
- **`ArkResourceCounter`** (`resource_counter.tscn`) — Icon + `MotionKit.count_roll` rolling digits + `get_fly_target_global_pos()` for Treasure Tide.
- **`ArkTabBar`** (`ark_tab_bar.tscn`) — 4-tab bar (`Ark`, `Voyage`, `Daily`, `Journal`) with sliding indicator pill and badge dots.
- **`ArkCardTile`** (`card_tile.tscn`) — Interactive card tile with optional icon, wrapped title/subtitle, press lift, and `tapped` signal.
- **`ArkStaggerList`** (`stagger_list.tscn`) — Container stagger helper wrapping children in motion holders so `MotionKit.stagger()` never fights Container layout.
- **`ArkSafeAreaContainer`** (`safe_area_container.tscn`) — `MarginContainer` reading `DisplayServer.get_display_safe_area()` or deterministic `set_debug_insets()`.
- **`ArkRealmBackdrop`** (`realm_backdrop.tscn`) — Layered background using existing realm artwork with Reduce-Motion-safe `set_parallax()`.
- **`ArkProgressRing`** (`progress_ring.tscn`) — Anti-aliased radial arc progress ring with scaled centered label.
- **`ArkStarRow`** (`star_row.tscn`) — 0..3 star row using existing `icon_star_gold.png` / `icon_star_empty.png` with staggered pop-in.
- **`ArkBadge`** (`ark_badge.tscn`) — Difficulty, rescue, treasure, and Fair Winds badges with optional colorblind shape glyphs (`○`, `●`, `▲`, `▲▲`, `♥`, `◆`, `≋`).
