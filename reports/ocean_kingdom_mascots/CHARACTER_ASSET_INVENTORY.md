# Character Asset Inventory & Provenance

## 1. Preserved Existing Baby Octopus (`mascot_ocean_octopus`)
- `cohere/assets/textures/mascot_home.png` (`512x512` RGBA, preserved)
- `cohere/assets/textures/mascot_win.png` (`512x512` RGBA, preserved)
- `cohere/assets/textures/mascot_sad.png` (`512x512` RGBA, preserved)
- `cohere/assets/textures/mascot_splash.png` (`512x512` RGBA, preserved)
- `cohere/assets/textures/mascots/mascot_ocean_octopus_portrait.png` (`128x128` RGBA thumbnail derived for Gallery badges)

## 2. Generated 3D Character Assets (`image-generator` -> Alpha-Matted `512x512` PNG + `128x128` Portrait)
Matted via flood-fill edge feathering in `reports/ocean_kingdom_mascots/matte_mascots.ps1` and imported via Godot `--import`:
- **Baby Sea Turtle (`mascot_ocean_turtle`):**
  - `mascot_ocean_turtle_home.png` (`512x512` RGBA)
  - `mascot_ocean_turtle_win.png` (`512x512` RGBA — golden Atlantis crown + glowing pearl)
  - `mascot_ocean_turtle_sad.png` (`512x512` RGBA — drooping puppy eyes, tear glints, pout)
  - `mascot_ocean_turtle_splash.png` (`512x512` RGBA — sleeping inside pearl glass bubble on scallop cushion)
  - `mascot_ocean_turtle_portrait.png` (`128x128` RGBA)
- **Baby Jellyfish (`mascot_ocean_jellyfish`):** `mascot_ocean_jellyfish_home.png` (`512x512` RGBA), `mascot_ocean_jellyfish_portrait.png` (`128x128` RGBA).
- **Baby Clownfish (`mascot_ocean_clownfish`):** `mascot_ocean_clownfish_home.png` (`512x512` RGBA), `mascot_ocean_clownfish_portrait.png` (`128x128` RGBA).
- **Baby Seahorse (`mascot_ocean_seahorse`):** `mascot_ocean_seahorse_home.png` (`512x512` RGBA), `mascot_ocean_seahorse_portrait.png` (`128x128` RGBA).
- **Baby Anglerfish (`mascot_ocean_anglerfish`):** `mascot_ocean_anglerfish_home.png` (`512x512` RGBA), `mascot_ocean_anglerfish_portrait.png` (`128x128` RGBA).

## 3. Quota Limitation & Godot OpenGL 3.3 Pose Variant Compositing
- After generating the 8 `image-generator` assets listed above (all 5 master species + all 4 Sea Turtle poses), `generate_image` returned `RESOURCE_EXHAUSTED (HTTP 429)` (`"quota will reset after ~4h57m"`), and `Clownfish Win` generation on attempt 1 had anatomy distortion (`mitten-shaped pectoral fins`).
- **Resolution (`cohere/tools/bake_ocean_mascot_variants.gd`):** For Jellyfish, Clownfish, Seahorse, and Anglerfish, cleanly baked cohesive `win`, `sad`, and `splash` `512x512` RGBA variants directly from their verified `image-generator` master hero sprites inside Godot OpenGL 3.3 using extracted 3D pearl props (`prop_pearl.png`), sculpted golden tiara shader (`TIARA_SHADER`), measured pixel-exact closed sleeping eyelids + pearlescent glass bubble dome, and soft worried eyebrows + tear droplets (`POSE_FILTER_SHADER`).
- **Contact Sheet Proof:** [all_6_mascot_poses_sheet.png](file:///D:/antigravity%20workspace/game/merge_bubbles/reports/ocean_kingdom_mascots/all_6_mascot_poses_sheet.png).
