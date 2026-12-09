# Screen Layout Measurements (Normalized & `540x960` Baseline)

| Screen / Element | Normalized Rect (`x, y, w, h`) | `540x960` Reference Units |
| :--- | :--- | :--- |
| **Splash Logo** | centered `(0.50, 0.50)` | `h ~ 76px` rounded wordmark |
| **Loading Logo** | `y: 0.11–0.28`, `w: 0.72` | `388x164` centered |
| **Loading Moon + Mascot** | `y: 0.31–0.60`, `size: 0.56 W` | `300x300` centered |
| **Loading Quote Box** | `y: 0.64–0.73`, `w: 0.84` | `454x88` translucent navy card |
| **Loading Progress Bar** | `y: 0.765`, `w: 0.72`, `h: 22px` | `388x22` cyan gradient pill |
| **Home Top Feature Card** | `x: 0.04, y: 0.035`, `68x68` + `"Lvl 21"` pill | Top-left safe inset |
| **Home Top Hearts / Coins** | `y: 0.045`, height `44px`, compact icon overlap | Centered top-middle / right-middle |
| **Home Top Settings Gear** | `x: 0.86, y: 0.042`, `48x48` circle | Top-right safe inset |
| **Home Mascot + Big Glass Bubble** | centered `y: 0.28–0.65` | Bubble `d=238px`, Mascot `170px` seated on top |
| **Home Bottom Level N Button** | centered `y: 0.82`, `w: 0.48 W` (`min 230, max 310`), `h: 66px` | `260x68` framed green pill |
| **Home Bottom Gallery / Trophy** | left `x: 0.06` / right `x: 0.78`, `y: 0.805` | `84x86` icon + bottom label pill |
| **Universal Modal Card** | centered `w: min(0.86 W, 440px)`, `r=32px` | `456px` max on tablets, `316–464px` on phones |
| **Modal Close `X`** | top-right inside modal header (`40x40` circle, `44x44` hit target) | `44x44` touch-safe |
| **Theme Grid** | Full-screen `w: 0.94 W`, 3 columns (`10px` gap), portrait `aspect = 1:1.55` | Tablet adapts up to 4 cols max (`card_w` capped `<= 190px`) |
