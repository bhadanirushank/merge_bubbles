# Remaining Limitations

1. **External Legal & Support Destinations Not Configured:**
   - The `Cohere` project contains no external web Privacy Policy URL, Terms of Use URL, or support email/helpdesk endpoint. Per strict non-fabrication policy, the `Privacy`, `Terms`, and `Support` buttons open dedicated localized in-app notices displaying Cohere's local offline data policy, offline usage terms, and local Player ID (`Copy User-Id` button included) rather than inventing placeholder URLs or copying third-party links.
2. **Theme Catalog Scope Preserved:**
   - `ThemeCatalog` preserves the project's 9 independently authored cosmic/sky themes (`0` to `160` level unlock thresholds) rather than synthesizing placeholder 2,000-level progression data (`LevelRepository` defines 35 real levels). Because 9 cards fit in 3 rows on tall `540x960` viewports, Gallery scrolling is exercised on compact heights (`360x640`) or once additional themes are added to `ThemeCatalog`, while `Languages` (9 items in a ~6-row tray) actively scrolls across all portrait viewports.
3. **Headless DisplayServer Clipboard Constraint:**
   - Godot's `--headless` driver does not implement `DisplayServer.clipboard_get()`; `Modals` guards `DisplayServer.clipboard_set()` behind `DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD)` and verified GPU-window execution (`after_ui_sequence.mp4` / `after_settings_copy_id.png`), while automated headless QA checks `last_copied_user_id` + toast confirmation.
