# 08 — Game Architecture (`Cohere` Godot 4.7.2)

## 1. Module Separation & Autoload Services

Pure gameplay state and solver logic live in `RefCounted` classes (`res://scripts/core/`), completely decoupled from Godot scene nodes (`res://scripts/game/`, `res://scripts/ui/`).

### Autoload Services (`project.godot`)
1. `SaveManager` (`res://scripts/services/save_manager.gd`): Versioned JSON persistence (`user://save_data.json` + `.tmp` + `.bak` atomic writes, `SAVE_VERSION = 1`).
2. `GameManager` (`res://scripts/services/game_manager.gd`): Owns player progression (`current_level`, `completed_levels`, `unlocked_themes`, `selected_theme`), `CurrencyManager` (coins), `HeartManager` (max 5, 30-min refill timestamp), `BoosterManager` (unlocks & charges), `TutorialManager` flags, and settings (`music_enabled`, `sfx_enabled`, `haptics_enabled`, `language`, `tap_assist`).
3. `AudioManager` (`res://scripts/services/audio_manager.gd`): Bus-routed (`Master` <- `Music`, `SFX`, `UI`) polyphonic audio player using original synthesized `.wav` assets + pitch variation.
4. `HapticManager` (`res://scripts/services/haptic_manager.gd`): Respects `haptics_enabled` setting, uses `Input.vibrate_handheld()` on mobile with gentle durations (`12ms` grab, `22ms` merge, `35ms` pop/error).
5. `SceneRouter` (`res://scripts/services/scene_router.gd`): Smooth fade transitions between `SplashScene`, `HomeScene`, and `GameScene`, plus `PopupManager` modal stack.

### Pure Gameplay Core (`res://scripts/core/`)
- `LevelSchema.gd`: Typed level specification parser & resource model (`LevelSpec`, `CategorySpec`, `WaveSpec`, `BubbleModifier`).
- `LevelRepository.gd`: Loads all 35+ authored levels from `res://data/levels/levels.json` (plus helper constructors).
- `LevelSolver.gd`: Deterministic BFS/greedy solvability & reachability validator checking every level before release.
- `MergeRuleEngine.gd` (+ backward-compatible `res://scripts/rules.gd` facade): Pure state machine returning `(board, events)` for `new_board`, `merge`, `resolve_category_pop`, `advance_wave`, `apply_booster_link`, `apply_booster_lightbulb`, `apply_booster_compass`, `revive_add_moves`, and `unlock_modifiers`.
- `DailySpinRules.gd`: Seeded weighted reward wheel + cooldown gate (`L-006`).
- `HeartRules.gd`: Time-based heart refill math (`L-007`).

### Scene & Rendering Layer (`res://scripts/game/`, `res://scenes/`, `res://shaders/`)
- `glass_bubble.gdshader` + `starfield_bg.gdshader`: GPU-accelerated cosmic sky & multi-state iridescent glass spheres.
- `BubbleEntity.gd` (`res://scenes/components/word_bubble.tscn`): Visual bubble node with dynamic `Label` auto-fit, shader uniform tweens, squash/stretch, wobble, drag lift, and special overlays (`frozen`, `locked`, `hidden`).
- `BubblePhysicsController.gd`: Deterministic sub-stepped 2D circle physics solver in `_physics_process` (fixed 60Hz): gravity, soft elastic wall/floor containment, smooth circle-circle resolution with gentle positional damping (zero jitter, zero tunneling, zero grid alignment), drag spring & release capture.
- `BoardController.gd`: Orchestrates `MergeRuleEngine` events, wave drops, category transform->auto-pop sequence, subcategory in-place transform, bubble fountain particles, tutorial hand animation, and booster execution.
- `SplashScreen.tscn`, `HomeScreen.tscn`, `GameScreen.tscn`, and modular modals (`SettingsModal`, `ThemesModal`, `ShopModal`, `LivesModal`, `OutOfMovesModal`, `QuitConfirmModal`, `LevelFailedModal`, `PerfectWinModal`, `RewardUnlockModal`, `SubcategoryIntroModal`, `DailySpinModal`, `GalleryModal`, `ToastBanner`).
