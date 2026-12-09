# Visual Design System (`UITheme` + Shaders + StyleBoxes)

## Color Tokens
- **Splash Indigo:** Top `#4E5CFF`, Center Glow `#6B74FF`, Bottom `#4349EB`
- **Cosmos Galaxy Backdrop:** Driven by `starfield_bg.gdshader` + `ThemeCatalog` palettes (`#050C20` -> `#0F416A`)
- **Modal Royal Purple Surface:** Upper `#6342F2`, Mid `#5630DC`, Lower `#4822C4`, Rim `#9C86FF`
- **Recessed Tray Purple:** `#4928BD` with soft inner top bevel `#381BA1` & bottom rim `#765AE8`
- **Primary Green Action:** Upper `#3DF073`, Face `#1ED959`, Lower Lip `#139B3D`, Lavender-White Frame `#E9E4FF`
- **Destructive Coral Red:** Upper `#FF666E`, Face `#FA3B4A`, Lower Lip `#C21F30`
- **Secondary Lavender Pill:** Upper `#FFFFFF`, Body `#EAE4FF`, Lower Lip `#BDB2EE`, Text `#5C43CC`
- **Text Hierarchy:** Bold `Fredoka` (`wght=700`) White `#FFFFFF` with soft deep indigo drop shadow `#180B48` (no harsh black outlines except logo extrusion).

## Corner Radii & Depth
- **Modal Panel:** `32px` radius, `2.5px` rim border `#9680FF`, soft drop shadow (`size=18`, `offset=(0, 8)`, `alpha=0.45`).
- **Inner Recessed Tray:** `22px` radius, subtle top dark shadow + bottom rim sheen.
- **Primary Pill Buttons (`Level N`, `Retry`, `Quit Level`, `Quit`):** `26px` radius (`h = 56–66px`), `5px` bottom 3D lip (`hover +6%` lift, `pressed -3px` sink + `0.95x` scale).
- **Circular Controls (`Close`, `Settings`, `Music/SFX/Haptics`):** Full circle (`r = h/2`), top highlight bevel, `4px` bottom lip.
- **Theme Cards:** Portrait `1 : 1.56` aspect, `18px` radius, `3px` crisp white active outline.
