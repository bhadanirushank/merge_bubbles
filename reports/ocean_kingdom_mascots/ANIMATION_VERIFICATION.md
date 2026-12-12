# Shared Animation System & Species Kinematics Verification

## Shared State Interface (`cohere/scripts/ui/mascot_display.gd`)
`MascotDisplay` supports all 10 required states uniformly via `play_state(state_name: StringName)`:
- `Idle`, `Blink`, `Happy`, `Excited`, `Celebrate`, `Surprised`, `Disappointed`, `Sleep`, `Wake`, `TapReaction`

All animation curves advance frame-rate independently via accumulated `delta` time with randomized natural blink intervals (`2.5s–4.9s`) and a tap-cooldown guard (`_react_t > 0.14`) preventing overlapping tap animations.

## Distinct Species Motion & Shader Profiles (`cohere/shaders/mascot_character.gdshader`)

| Species (`species_id`) | Secondary Vertex/UV Shader Motion | Body Bobbing & Rotation Pattern | Glow / Particle Accent |
|---|---|---|---|
| **Octopus** (`0`) | Smooth lateral wave along bottom tentacles (`UV.y > 0.56`) | Bouncy soft hover (`1.75 rad/s`) + squash breathe | Aqua sparkles (`#42D9D0`) |
| **Sea Turtle** (`1`) | Alternating-phase vertical paddling on outer flippers (`abs(UV.x - 0.5) > 0.10`) | Slow, calm wise drift (`1.35 rad/s`) + warm golden Atlantis shell sheen | Pearl-gold sparkles (`#FFE0A3`) |
| **Jellyfish** (`2`) | Radial bell contraction/expansion (`UV.y < 0.58`) + multi-phase tentacle drift (`UV.y > 0.52`) | Pulsed swim lift synchronized cleanly with bell contraction | Soft pink/violet internal glow pulse |
| **Clownfish** (`3`) | Brisk tail-fin wag (`UV.x > 0.54`, `4.4 rad/s`) + pectoral fin flutter | Figure-eight playful horizontal/vertical swim inside hero bubble | Golden-orange bubbles (`#FFC966`) |
| **Seahorse** (`4`) | Fast delicate dorsal-fin flutter (`7.8 rad/s`) + bottom tail curl coil flex | Graceful upright suspended bob + pearlescent scale shimmer | Pastel pearl mist (`#FFD6F0`) |
| **Anglerfish** (`5`) | Smooth pendulum swing of forehead antenna (`UV.y < 0.48, UV.x < 0.62`) + small fin flutter | Curious floating sway + soft rhythmic non-flashing lantern orb glow | Cyan deep-sea glow (`#64EFFF`) |

## Automated Functional Suite Verification (`res://tests/test_ocean_mascots.gd`)
- `OCEAN_MASCOT_TESTS passed=112 failed=0` -> `OCEAN_MASCOTS_OK`
- Verified all 6 theme mappings, distinct species & animation profiles, all 10 state transitions, single-sprite cleanup across 18 rapid theme switches, tap cooldown & zero economy side effects, Splash/Win/Fail/Gallery integrations, save-file persistence across restart, locked-theme enforcement, and missing-mascot fallback.
