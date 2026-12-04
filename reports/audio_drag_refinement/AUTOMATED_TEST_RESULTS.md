# Automated Regression Test Results (`cohere`)

All tests executed cleanly via Godot CLI (`Godot Engine v4.7.2.stable.official.ed1daf0bf`) after final code and asset updates.

| Script | Mode | Result Summary | Exit Code |
|---|---|---|---:|
| `tests/compile_shaders.gd` | `--headless` | `SHADERS_COMPILED count=2 failed=0` | `0` |
| `tests/test_rules.gd` | `--headless` | `RULES_TESTS passed=40 failed=0` (`RULES_OK`) | `0` |
| `tests/test_solver.gd` | `--headless` | `SOLVER_SUMMARY total=35 failed=0` (`SOLVER_OK`) | `0` |
| `tests/test_persistence.gd` | `--headless` | `PERSIST_TESTS passed=14 failed=0` (`PERSIST_OK`) | `0` |
| `tests/test_ui_layout.gd` | `--headless` | `UI_LAYOUT_SUMMARY viewports=4 failed=0` (`UI_LAYOUT_OK`) | `0` |
| `tests/test_performance.gd` | `--headless` | `load_ms=22.461 avg_ms=0.310 p95_ms=0.353 p99_ms=0.475 max_ms=0.961 orphan_delta=0` | `0` |
| `tests/test_interactions.gd` | `--headless` | `INTERACTIONS_TESTS passed=6 failed=0` (`INTERACTIONS_OK`) | `0` |
| `tests/test_audio_and_drag.gd` | `--headless --fixed-fps 60` | `AUDIO_DRAG_TESTS passed=579 failed=0 attempts_55=55 max_land_err=0.0000px max_settle_err=0.9057px` (`AUDIO_DRAG_OK`) | `0` |
| `tests/smoke.gd` | `--headless` | `SMOKE_OK` | `0` |

## Highlighted Regression Coverage in `test_audio_and_drag.gd`
- All `25` `AudioManager` streams loaded (`has_stream`), `Master`, `Music`, `SFX`, `UI` buses verified.
- `DragSession` capture immutability + state machine transitions verified (`IDLE -> MERGE_COMPLETE` rejected cleanly).
- `55` consecutive real pointer drag-and-drop incompatible drops tested across random pairs:
  - Move deduction (`-1`), streak reset (`0`), single `error` trigger, crimson shader flash (`error_flash > 0.1`), and auto-clear (`<= 0.01`).
  - Maximum landing distance error at tween completion: **`0.0000 px`**; maximum post-return neighbor-settled deviation: **`0.9057 px`**.
- Empty-space drop, out-of-bounds release, locked-bubble block (`0` moves deducted, `ui_disabled` played), mid-drag `lock_input` cancel, multitouch extra-finger guard, audio cooldown debounce (`6` burst calls -> `1` play), Music continuity across modals/levels, independent bus muting, and `SaveManager` persistence all verified (`579/579` passed).
