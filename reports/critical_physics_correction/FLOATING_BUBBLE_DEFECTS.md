# Floating Bubble Defects Reproduction & Resolution Matrix

| Defect ID | Symptom in `Screen Recording 2026-12-08 135915.mp4` | Pre-Fix Reproduction Trace | Root Cause | Post-Fix Verification |
|---|---|---|---|---|
| **A** (`2.5–5.0s`) | Initial 4 bubbles split; `Spring`+`Autumn` lag `~1.2s` behind `Summer`+`Winter` | `f=60: Autumn y=268.5 vy=17.8, Summer y=752.3 vy=1420.6` | Total-velocity `0.86^8` brake + 1-hop `Autumn` sleep | Cohesive fall in `test_spawn_physics.gd` (`18/18` pass) & `after_l1_init_sheet.jpg` |
| **B** (`13.5–17.0s`) | `Cloud` & `Bread` suspended in empty upper air (`def_15_cloud_bread.png`) | `w1_f=040: SLOW_PAIR: Bread(y=117.2,vy=68), Cloud(y=3.0,vy=68)` | Relative zero `vn` triggered `0.299/frame` brake + midair sleep | Zero suspended frames in `L1_Wave1_CloudBread` & `after_l1_wave1.png` |
| **C & D** (`27–62s`) | `Moth` frozen in midair at upper-right (`def_45_moth_cricket.png`) | `L2_HIGH_DORMANT=11` / midair apex sleep | Blind `for n in nodes: n.is_sleeping = true` at apex | Enforced floor-rooted BFS `pre_support` + `test_bubble_gravity.gd` (`28/28`) |
| **E** (`42–68s`) | `Cricket` floating midair after `Workshop`/`Ocean` clear | `_wake_near(5*R)` missed remote chain | Local wake radius + skipped sleeping check | `_wake_all_active()` on merge/pop + per-tick graph wake (`test_bubble_support.gd`) |
| **F** (`77–84.8s`) | Disconnected Level 2 arches; `Compass` floating upper-right (`def_82_level2_compass.png`) | `L2 f=180: 11 HIGH dormant` (`y=344..666`) | Midair sleeping arches + slow dome sliding | Unified floor pyramid in `after_l2_final.png`, `0` floaters |
| **G** | Insufficient soft rebound & lateral dome scatter | `CONTACT_DAMPING = 0.86` killed rebound energy | `0.86^8` braking + `eff_inv_m` sleeping bug | Relative slide friction `0.025`, `FLOOR_BOUNCE=0.28`, lateral deflection |
