# Remaining Issues & Disclosed Limitations

1. **Physical Android On-Device Verification (Pending Hardware & Export Templates):**
   - `adb devices -l` reported no connected physical Android device during this pass, and Godot `4.7.2` Android export templates are not installed in `%APPDATA%\Godot\export_templates`. Touch feel and mobile GPU shader overdraw on Adreno/Mali remain unverified on real Android hardware (`REAL_DEVICE_TEST_RESULTS.md`).
2. **Direct YouTube Video Playback Unavailable:**
   - As disclosed in earlier reports, direct YouTube streaming via `browser` subagent encountered `RESOURCE_EXHAUSTED (429)`; all animation/UI measurements in this refinement pass come directly from the local `1220×2712` recording `C:\Users\rushank\Desktop\Screenrecorder-2026-12-03-17-40-41-614.mp4` (`72s`, `~88fps`) and the prior `183.2s` Android capture.
3. **Intentionally Omitted Monetization & Telemetry Surfaces (Section 31 Compliance):**
   - `G+5 moves` floating ad bubble, video-ad clapperboard badges on `Out of Moves! Free` and unlocked `Link`, Google Play Billing bundles, and AppLovin/Firebase SDKs were deliberately omitted (`Second Wind` and local Coin exchange provide non-blocking gameplay parity without ads or IAP).
4. **Stylized Procedural Substitute Details:**
   - The Home mascot (`mascot_home.png`), `Subcategories` showcase orbs (static stylized `Panel`s rather than looped mini-merge tween), and `"Level 3 / 0/10"` cloud-shaped silhouette (implemented via stacked double-pill containers rather than raster 9-patch art) differ subtly in silhouette from bespoke raster sprites in the commercial APK while preserving full crispness across aspect ratios.
   - `DailySpinButton` remains accessible on the top-right under the header on Home rather than replacing an event carousel.
5. **Minor Polish Opportunity (Optional Future Pass):**
   - Custom vector arrow heads/curves in `Out of Moves!` and curved double-rim bevel art on the `Gallery` / `Rank` book/trophy icons can be swapped seamlessly by updating `cohere/assets/textures/` PNGs without touching GDScript logic.
