# Asset Inventory & Provenance

All assets under `cohere/assets/textures/` are original, verified RGBA textures with clean alpha channels and zero proprietary APK assets.

| Asset File | Size | Format | Method / Provenance | Role |
| :--- | :--- | :--- | :--- | :--- |
| `mascot_home.png` | `512x512` | RGBA PNG | `image-generator` + `BlackGlassToPng` helmet glass alpha matte | Home centerpiece 3D mascot |
| `mascot_splash.png` | `640x640` | RGBA PNG | `image-generator` + `BlackGlassToPng` crescent glass matte | Loading sleeping moon mascot |
| `mascot_win.png` | `512x512` | RGBA PNG | `image-generator` + `BlackGlassToPng` bubble glass matte | `PERFECT!` celebration mascot |
| `icon_home_feature_card.png` | `256x256` | RGBA PNG | `image-generator` 3D avatar card | Home top-left feature card |
| `icon_gallery.png` | `256x256` | RGBA PNG | `image-generator` + `WhiteToPng` matte | Gallery spiral notebook |
| `icon_trophy.png` | `256x256` | RGBA PNG | `image-generator` + `WhiteToPng` matte + handle pocket punch | Leaderboard trophy |
| `icon_heart.png` | `256x256` | RGBA PNG | `image-generator` + `WhiteToPng` matte | Top HUD lives heart |
| `icon_heart_x.png` | `256x256` | RGBA PNG | GPU shader debossed crimson `X` over 3D `icon_heart` | Quit & Level Failed heart |
| `icon_coin.png` | `256x256` | RGBA PNG | `image-generator` + `WhiteToPng` matte | Coin wallet & rewards |
| `icon_close.png`, `icon_gear.png`, `icon_music.png`, `icon_sfx.png`, `icon_haptics.png`, `icon_lock.png`, `icon_plus_green.png`, `icon_palette.png` | `256x256` | RGBA PNG | GPU 3D-bevel SDF shader (`tools/bake_sculpted_ui_icons.gd`) | Consistent sculpted UI controls |
| `logo_merge_bubbles.png` | `760x300` | RGBA PNG | GPU extruded multi-layer `Fredoka-700` SubViewport bake | Loading screen game logo |
| `themes/*.png` (9 files) | `256x400` | PNG | GPU `starfield_bg.gdshader` viewport bake per `ThemeCatalog` | Unlocked Theme card previews |
