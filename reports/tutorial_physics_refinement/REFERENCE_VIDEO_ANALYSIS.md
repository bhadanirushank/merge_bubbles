# Reference Video & Level 2 Analysis — Tutorial & Wave Physics Refinement

## 1. Primary Video Benchmark (`VID_20261207_162939.mp4`)
- **Stream Metadata (`ffprobe`):** `860x1920`, `30.00 FPS` (`3244` video frames), `108.135s` (`H.264` + `AAC`)
- **Contact Sheets Extracted (`reports/tutorial_physics_refinement/ref_frames/`):**
  - `seq_18_21_init_fall.jpg`: Initial wave entrance behind HUD -> soft bottom bounce -> settle -> Focus Dim & `"Merge the bubbles / that belong to the same category!"` fade in -> first white glove appearance.
  - `seq_21_24_first_hand.jpg` & `hand_025.png`: 3D shaded white cartoon glove angled `-38°` at bottom-right edge of `Two`, gliding a translucent ghost copy across onto `One` while leaving real `Two` stationary; repeats after brief idle loop delay.
  - `seq_24_38_merges.jpg`: Actual player merges advancing `4 -> 1` category orb without tutorial interference.
  - `seq_39_43_pop_wave1.jpg`: `Numbers` pop (`~0.25s` after transform complete) -> banner flips `"Keep merging / to complete the category and get more bubbles!"`, **Focus Dim lifts off**, Wave 1 (`12` bubbles) pours down from above behind Top HUD & Tutorial Banner (`~1.4s` fall, `~0.6s` settle), followed quickly by `Table -> Sofa` suggestion (`seq_43_45_table_sofa.jpg`).
  - `seq_72_76_wave2_eye_mouth.jpg`: Wave 2 drops from above onto settled pile with gentle deflection without exploding bottom stacks -> `Eye -> Mouth` hand suggestion.
  - `seq_105_108_finish.jpg`: Final category pop clears banner smoothly before `PERFECT!` level summary.

## 2. Level 2 Evidence from Original APK / REA (`rea-session-bundle.json`)
- Verified via CheerGames IL2CPP metadata in `rea-apk/evidence/rea-session-bundle.json`:
  - `TutorialType.ONBOARDING` belongs exclusively to Level 1 initial focused onboarding (`GameOnboardingController`: `MaskAllExcept`, `TutorialTextView` 2-stage copy).
  - `HintCoordinator` separates drop-settle gating (`TickSpawnDropSettle`, `SpawnDropSettleSpeed`, `SpawnDropSettleHoldSeconds`) from idle hint scheduling (`IdleSecondsBeforeHint`, `OnTouchDown`, `OnTouchUp`, `SpawnGhostBubble`, `GuideHandUIEntity`).
  - Matching `PLAY_OBSERVATION.md`: **Level 2 launches without the Level 1 banner and without background dimming**, displaying contextual hand+ghost suggestions only after player inactivity on a settled board.
