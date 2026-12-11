# Remaining Limitations & Engineering Notes

1. **Image Generation Service Quota Fallback (Fire / Ice / Heaven Paintings):**
   - During asset generation for Fire, Ice, and Heaven environments, the external `image-generator` agent returned `RESOURCE_EXHAUSTED` (HTTP 429 quota cooldown).
   - **Mitigation:** The 6 existing painted Ocean Kingdom environments (`coral_lagoon.png`, `lost_atlantis.png`, `jellyfish_forest.png`, `treasure_bay.png`, `pearl_cavern.png`, `midnight_ocean.png`) were preserved verbatim, and all 24 Fire/Ice/Heaven `720x1280` compositions plus all 30 `200x310` Gallery previews were rendered cleanly in Godot OpenGL 3.3 (`cohere/tools/bake_elemental_themes.gd`) and re-imported cleanly (`--import`).
   - All 24 paths remain cleanly drop-in replaceable (`res://assets/textures/themes/<id>.png`) if higher-detail hand-painted or external renders are desired later without code changes.

2. **Background Music Preservation:**
   - Existing `cohere/assets/audio/background_music.mp3` (explicitly provided and requested by the user) and SFX pools in `AudioManager` were preserved untouched rather than generating separate procedural ambience loops that could alter the approved audio experience.

3. **Uncommitted User / Local Environment Artifacts Kept Cleanly Isolated:**
   - Pre-existing local files (`cohere/build/`, user audio edits, and local save data under OS `user://`) were kept untouched; test/QA scripts exclusively use disposable `user://*_save.json` files and clean up afterward.
   - Raw per-theme dump images under `reports/elemental_kingdoms/themes_30/` and local `.mp4` / `.avi` movie renders are excluded via `.gitignore` while summary contact sheets (`all_30_themes_sheet.png`, `four_kingdom_bubbles.png`, `four_kingdom_hud.png`, `four_kingdom_category_fx.png`, `gallery_and_unlock.png`, `theme_unlock_celebration.png`, `responsive_viewports.png`) and all 9 markdown reports remain tracked.
