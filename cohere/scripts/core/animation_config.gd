class_name AnimationConfig
extends RefCounted

## Centralized animation, physics, and tutorial timing parameters.
## Physics timings calibrated to VID_20261207_162939.mp4 (30fps reference).
## Drag-return timings calibrated to Screenrecorder-2026-12-03-17-40-41-614.mp4.

# Physics tuning (Soft lightweight soap-bubble bounce, elastic deformation & graph-support sleep)
const GRAVITY := 1280.0
const PHYSICS_SUBSTEPS := 8
const WALL_BOUNCE := 0.32
const FLOOR_BOUNCE := 0.36
const BUBBLE_RESTITUTION := 0.38
const AIR_DAMPING := 0.996
const RELATIVE_SLIDE_FRICTION := 0.0015
const RELATIVE_SLIDE_DAMPING_RATE := 0.72
const COLLISION_POS_COMPLIANCE := 0.64
const RESTITUTION_DEADZONE_VN := 42.0
const RESTITUTION_FULL_VN := 115.0
const FLOOR_STOP_VY := 54.0
const IMPACT_DEFORM_MIN_SPEED := 44.0
const IMPACT_DEFORM_MAX_SPEED := 620.0
const IMPACT_MAX_STRAIN := 0.145
const ELASTIC_SPRING_STIFFNESS := 380.0
const ELASTIC_SPRING_DAMPING := 14.5
const SLEEP_SPEED_THRESHOLD := 16.0
const SLEEP_POS_DELTA_MAX := 0.35
const SLEEP_CALM_FRAMES := 8
const SETTLE_SPEED_THRESHOLD := 16.0
const SETTLE_HOLD_SECONDS := 0.14
const SOFT_OVERLAP_FACTOR := 0.972

# Interaction & drag (Measured 60fps: 17-40-41 MP4)
const DRAG_PICKUP_SCALE := 1.07
const DRAG_PICKUP_TIME := 0.065
const DRAG_ALPHA := 0.92
const DRAG_FOLLOW_SPEED := 32.0
const DRAG_MIN_DISTANCE := 10.0
const FREE_RELEASE_MAX_SPEED := 360.0
const FREE_RELEASE_INHERIT_GAIN := 0.55

# Merge, text transition & error timings
const MERGE_CONVERGE_TIME := 0.14
const MERGE_PUNCH_SCALE := Vector2(1.09, 0.93)
const MERGE_PUNCH_TIME := 0.20
const WORD_LAYOUT_MOVE_TIME := 0.19
const WORD_SCALE_TRANS_TIME := 0.18
const WORD_INCOMING_TRANSFER_TIME := 0.17
const CAT_WORDS_ABSORB_DELAY := 0.14
const INVALID_FLASH_HOLD := 0.16
const INVALID_FLASH_FADE := 0.58
const INVALID_RETURN_TIME := 0.18
const CANCEL_RETURN_TIME := 0.15
const INVALID_REBOUND_IMPULSE := 0.0

# Category & subcategory timings (Measured)
const CAT_WORDS_FADE_TIME := 0.50
const CAT_HOLD_TIME := 1.15
const CAT_POP_SHRINK_TIME := 0.14
const SUBCAT_HOLD_TIME := 0.75
const SUBCAT_SHRINK_TIME := 0.25

# Wave spawning & HUD (Measured)
const WAVE_STAGGER_TIME := 0.045
const STREAK_FLY_TIME := 0.60
const LINK_HIGHLIGHT_TIME := 0.50
const LINK_SWOOP_TIME := 0.20
const COIN_FLY_TIME := 0.70

# UI transitions (Measured)
const MODAL_OPEN_TIME := 0.22
const MODAL_CLOSE_TIME := 0.15

# Interactive tutorial & suggestion timings (Measured 30fps: VID_20261207_162939.mp4)
const TUT_HAND_ENTER_TIME := 0.18
const TUT_PICKUP_PRESS_TIME := 0.14
const TUT_DRAG_TIME := 0.58
const TUT_OVERLAP_HOLD_TIME := 0.16
const TUT_RELEASE_FADE_TIME := 0.20
const TUT_LOOP_DELAY_L1 := 0.72
const TUT_L1_FIRST_DELAY := 0.25
const TUT_L1_NEXT_DELAY := 0.35
const TUT_L2_IDLE_DELAY := 4.20
const TUT_PROXY_ALPHA := 0.78
const TUT_DIM_ALPHA := 0.56
