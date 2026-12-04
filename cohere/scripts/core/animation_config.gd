class_name AnimationConfig
extends RefCounted

## Centralized animation and physics tuning parameters.
## Measured timings come from 10fps Android recording analysis;
## unmeasured transitions are marked [Provisional].

# Physics tuning
const GRAVITY := 1480.0
const PHYSICS_SUBSTEPS := 4
const WALL_BOUNCE := 0.30
const FLOOR_BOUNCE := 0.20
const AIR_DAMPING := 0.992
const CONTACT_DAMPING := 0.92
const SLEEP_SPEED_THRESHOLD := 6.0
const SOFT_OVERLAP_FACTOR := 0.94

# Interaction & drag (Measured 60fps: 17-40-41 MP4)
const DRAG_PICKUP_SCALE := 1.07
const DRAG_PICKUP_TIME := 0.065
const DRAG_ALPHA := 0.92
const DRAG_FOLLOW_SPEED := 32.0
const DRAG_MIN_DISTANCE := 10.0

# Merge & error timings (Measured 60fps/30fps: Butter+Flour ~11 frames, Skincare return ~5 frames = 167ms, Invalid fade ~730ms)
const MERGE_CONVERGE_TIME := 0.085
const MERGE_PUNCH_SCALE := Vector2(1.16, 0.88)
const MERGE_PUNCH_TIME := 0.20
const INVALID_FLASH_HOLD := 0.16
const INVALID_FLASH_FADE := 0.58
const INVALID_RETURN_TIME := 0.18
const CANCEL_RETURN_TIME := 0.15
const INVALID_REBOUND_IMPULSE := 0.0

# Category & subcategory timings (Measured)
const CAT_WORDS_FADE_TIME := 0.50
const CAT_HOLD_TIME := 1.15
const CAT_POP_SHRINK_TIME := 0.16
const SUBCAT_HOLD_TIME := 0.75
const SUBCAT_SHRINK_TIME := 0.25

# Wave spawning & HUD (Measured)
const WAVE_STAGGER_TIME := 0.045
const STREAK_FLY_TIME := 0.60
const LINK_HIGHLIGHT_TIME := 0.50
const LINK_SWOOP_TIME := 0.20
const COIN_FLY_TIME := 0.70

# Modals [Provisional]
const MODAL_OPEN_TIME := 0.22
const MODAL_CLOSE_TIME := 0.15
