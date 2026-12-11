# UI Reference Analysis (`Screen Recording 2026-12-11 134146.mp4`)

## Source Video Metadata
- **Raw capture:** `410 x 1016`, `30 FPS`, `18.3s` (`549` video frames)
- **Normalized inner game viewport (excluding mirror window titlebar & Android 3-button nav bar):** `x=4..410`, `y=48..960` -> `406 x 912` (`0.445` aspect ratio)

## Screen Measurements & Visual Tokens
| Screen / Element | Reference Window | Normalized Proportions | Measured Palette & Styling |
| --- | --- | --- | --- |
| **Gallery (`Theme`)** | `1.0–5.5s` (`ref_4fps_008.png`) | Outer H-margins `2.7%` gw (`11/406`); 3 cards/row, card `W=29.8%` gw (`121/406`), `H=188px` (`1:1.55` W:H ratio), gap `~2.9%` gw (`12px`), bottom name strip `~15%` card H | Dimmed home behind grid; fixed `"Theme"` title + circular close `(X)`; locked cards royal purple `#562DE0` with soft lavender rim & centered `"Complete\nN levels"` (no center padlock); selected card crisp white rounded outline |
| **Home Settings** | `6.0–8.0s`, `11.0–16.0s` (`ref_4fps_027.png`, `049.png`, `062.png`) | Width `92.6%` gw (`376/406`), Height `62.5%` gh (`570/912`); full buttons `73.4%` of modal width (`276/376`), height `7.7%` gh; generous bottom modal padding (`~59px`) | Top `#6946F6` -> bottom `#4C29E0` rounded purple modal; recessed tray `#714DBB`/`#5E38EA`; circular pale-lavender toggles `#EFEAFF` with purple outlined icons; disabled red diagonal slash `#E9374A` (lower-left -> upper-right) without greying button; cyan-blue 3D buttons `#5FD7FF -> #5AB4FF`; green Support `#28FF82 -> #17EF57` with white `?` chat icon; bottom clipboard confirmation pill |
| **Languages** | `8.0–11.0s` (`ref_4fps_033.png`, `038.png`) | Same outer purple modal size as Settings; ~6 language rows visible inside recessed scroll tray | Fixed `"Languages"` heading + `(X)` returning to Settings; native names (`English`, `Türkçe`, `Español`, `日本語`, `Deutsch`, `Français`, `Português`, `Русский`, `한국어`); selected green, unselected cyan-blue |
