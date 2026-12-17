# Motion rules (Game Animation Specialist)
Durations: micro 90–120 ms · short 180–220 ms · medium 260–350 ms · long 450–600 ms · celebration ≤ 1,200 ms (tap to skip).
Easing: enter = QUART/OUT or BACK/OUT (overshoot ≤ 1.06); exit = QUAD/IN; loops = SINE/IN_OUT; elastic only for reward pops.
Lifecycle: tweens owned by their target node; kill on `tree_exiting`; never await a tween on a freed node (check `is_instance_valid`); MotionKit.busy increments for blocking animations and InputGuard blocks taps meanwhile; every blocking sequence has a timeout fallback (max 1.5 s) that completes state.
Reduce Motion: movement/scale → fade ≤ 120 ms; no particles, no shake, no parallax, no looping idles (static pose).

| Element | Animation | Realm flavor |
|---|---|---|
| Buttons | down: scale 0.94 (90 ms) + darken; up: BACK/OUT to 1.0 (140 ms); haptic light | Fire faster (70/110 ms) |
| Tab bar | indicator slides 220 ms; icon bounce 1.0→1.12→1.0; content slides 260 ms with backdrop parallax 30% | tint per active realm |
| Lists / grids | stagger entrance 30 ms per item (first 12 items), fade+rise 12 px, rest appear instantly | — |
| Bottom sheets | scrim fade 200 ms; sheet slide up 280 ms QUART/OUT; dismiss 200 ms; drag follows finger, release > 30% or fast flick closes | — |
| Dialogs | scale 0.9→1.0 + fade 220 ms | — |
| Cards | press lift (shadow up, scale 1.02); flip for Word Card detail 320 ms | — |
| Resource counters | digits roll 400 ms; coins fly along curve to counter, counter bumps 1.08 | — |
| HUD Wind (moves) | each move: tick-down roll; ≤5 amber pulse 1 Hz; ≤3 red pulse 2 Hz + soft haptic at 3 | — |
| Group Knots | knot ties with rope tighten 260 ms + sparkle | Ocean rope teal, Fire chain, Ice frost rope, Heaven ribbon |
| Merge | magnet pull 120 ms, squash-stretch 1.1/0.9, settle; rejected attempt: soft wobble 180 ms (no red flash) | Ocean wobble, Fire spark, Ice clink, Heaven puff |
| Category complete | converge 200 ms → glow 150 ms → name reveal 250 ms → realm burst | Ocean pearl ripple, Fire molten fracture, Ice royal fracture, Heaven royal cloud (existing FX reused) |
| Rescue | bubble cracks (3 frames), animal hops along arc to Ark icon 500 ms, heart pop | realm particle color |
| Special Bubble | spawn: wash-in from edge 350 ms + glint; use: realm effect ≤ 600 ms | per §6.3 |
| Combo | chip pop BACK/OUT; number punch; pitch step +1 semitone per level | — |
| Name-It row | slide up 180 ms, auto-hide fade 200 ms at 3 s | — |
| Treasure Tide | leftover-move bubbles rise and pop into coins (50 ms stagger), tap to fast-forward | — |
| Rescue Card | card rises 300 ms; stars pop 120 ms apart with chime; coin lines count up; friend portrait bounce | — |
| Scene transitions | tide wipe 450 ms (realm-tinted wave texture) / fade 200 ms | — |
| Idle loops | Ark friends bob 2–3 s sine; backdrops slow parallax drift (pause when menus idle > 10 s) | Heaven slower, Fire subtle flicker |
| Toasts | slide down from top safe area 200 ms, auto-dismiss 2 s | — |
