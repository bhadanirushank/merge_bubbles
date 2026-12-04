# Invalid Merge Animation & Exact Return-to-Origin Report

## 1. Frame-by-Frame Reference Comparison
| Animation Phase | Reference (`sheet_skincare_25_28.jpg` @ 30fps) | Updated `cohere` Implementation (`after_invalid_return_sheet.jpg` @ 15fps) |
|---|---|---|
| **Pickup (`f_034` vs `f1`)** | Crisp white rim glow (`Skincare` lifted out of `(row 2, col 2)`) | White rim halo + `DRAG_PICKUP_SCALE = 1.07` over `0.065s` + `DRAG_ALPHA = 0.92` (`Copper` lifted) |
| **Mid-Drag Slot Preservation (`f_035–f_045`)** | Neighboring bubbles remain still; origin hole stays open | Reserved stationary slot (`origin_pos`, `origin_radius`) prevents collapse (`max_settle_err <= 0.906 px`) |
| **Incompatible Drop Flash (`f_046–f_051`)** | `MOVES 33 -> 32`; both bubbles flash crimson red (`~167ms` return) | `MOVES 35 -> 34`; both bubbles flash crimson red (`error_flash = 1.0`), horizontal label shake, `error` SFX |
| **Return Glide (`~167ms` vs `180ms`)** | `Skincare` glides straight back into `(row 2, col 2)` slot in `~5` frames (`~167ms`) | `Tween` (`TRANS_CUBIC / EASE_OUT`, `INVALID_RETURN_TIME = 0.18s`) lands within `0.0000 px` of `origin_pos` |
| **Red Highlight Clear (`~730ms`)** | Crimson overlay smoothly fades out by `f_073` (`~730ms` total) | `INVALID_FLASH_HOLD = 0.16s` + `INVALID_FLASH_FADE = 0.58s` (`0.74s` total), verified `error_flash <= 0.01` |

## 2. Rebound Removal
- Eliminated random post-error velocity knockback (`AnimationConfig.INVALID_REBOUND_IMPULSE := 0.0`), resolving the root cause where rejected bubbles bounced into unrelated piles instead of returning to their captured origin slot.
- Final-move rejection delays `level_failed.emit()` until the `0.18s` return tween finishes cleanly (`_return_bubble(..., has_failed)`).
