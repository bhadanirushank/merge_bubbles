# Fire Kingdom background redesign

Replaced the eight existing Fire Kingdom PNG backgrounds with independently composed, stylized 2D vector fantasy scenes, rasterized through Godot at 1080 × 1920 (previous fallback was 720 × 1280). Gallery previews are 200 × 310 with aspect-preserving crops. Existing names, stable IDs, unlock milestones, materials, game rules and other kingdoms are unchanged.

| Environment | New composition | Completed levels required |
|---|---|---:|
| Ember Valley | Volcanic peak, layered canyon, winding lava | 120 |
| Molten Caverns | Vaulted cave, faceted amber crystals, magma pool | 220 |
| Crimson Dunes | Sunset, sandstone arch, sweeping layered dunes | 350 |
| Phoenix Temple | Golden phoenix crest, columns, torches and steps | 520 |
| Obsidian Fortress | Twilight gothic towers, warm windows, lava cascades | 740 |
| Blazing Forest | Golden enchanted tree canopy, winding forest path | 1000 |
| Dragon's Summit | Eclipse, carved dragon guardians and mountain stair | 1350 |
| Eternal Sun | Floating golden temples, solar halo, luminous waterfalls | 1850 |

## Evidence

- [All eight backgrounds](fire_kingdom_contact_sheet.png)
- [Live gameplay contact sheet](fire_gameplay_contact_sheet.png)
- [Gallery screenshot](fire_gallery.png)

## Reproduction

Run Godot with `--headless --path cohere --script res://tools/bake_fire_kingdom_art.gd` to regenerate only these art assets. Import assets before running the project. Run `--path cohere --script res://tools/qa_fire_kingdom_redesign.gd` with a real graphics renderer for visual evidence. The legacy elemental baker skips Fire so it cannot overwrite these new assets.

## Verification

- Bake: 8/8 at 1080 × 1920; PNG and thumbnails saved.
- Editor import: 16/16 replaced textures reimported, exit 0.
- Rendered real gameplay for all eight themes on GTX 1650, exit 0; gallery captured with an isolated QA save.
- Elemental kingdom suite: 185/185, exit 0.
- Ocean mascot suite: 112/112, exit 0.
- Smoke suite: SMOKE_OK, exit 0.
- Visual review: separate compositions, readable bubble labels in the captured Level 5 board, no preview distortion.

## Limitations

This is original layered vector illustration, not AI-painted or fully modeled 3D artwork. Physical device testing was not performed. Godot emitted editor user-directory/build-tools warnings, a shader-cache-folder error during graphical capture, and resource-cleanup warnings at shutdown of the bake and mascot tests; all listed commands exited successfully. Unrelated local music edits and build artifacts were not included.
