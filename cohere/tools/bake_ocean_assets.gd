extends SceneTree

## Bakes stylized 3D-lit Ocean Kingdom icons and Treasure Bay portrait art via GLSL viewports,
## and composes an inspection contact sheet on Deep Ocean (#062D46) backdrop.

const SHADER_TREASURE_BAY := """
shader_type canvas_item;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float caustic_net(vec2 uv) {
	float v = 0.0;
	for (int k = 0; k < 3; k++) {
		float fk = float(k) * 1.45 + 1.0;
		vec2 q = uv * (4.8 * fk) + vec2(fk * 1.7, -fk * 0.9);
		float n = abs(noise2(q) - 0.5);
		v += pow(clamp(1.0 - n * 3.8, 0.0, 1.0), 3.0) * (0.45 / fk);
	}
	return clamp(v, 0.0, 1.0);
}

float sd_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 uv = UV;
	// 1. Deep ocean depth gradient (#42D9D0 sunlit top -> #087F96 mid -> #062D46 abyss)
	vec3 col_top = vec3(0.11, 0.56, 0.65);
	vec3 col_mid = vec3(0.031, 0.36, 0.48);
	vec3 col_bot = vec3(0.022, 0.14, 0.25);
	vec3 col = mix(col_top, col_mid, smoothstep(0.0, 0.52, uv.y));
	col = mix(col, col_bot, smoothstep(0.45, 0.98, uv.y));

	// 2. Rippled sunlit water surface cap (top 14%)
	float surf_rip = noise2(vec2(uv.x * 10.0, uv.y * 28.0));
	float surf_glow = exp(-uv.y * 9.5) * (0.42 + 0.58 * surf_rip);
	col += vec3(0.28, 0.85, 0.82) * surf_glow;
	col += vec3(1.0, 0.92, 0.68) * exp(-uv.y * 18.0) * smoothstep(0.35, 0.85, surf_rip) * 0.38;

	// 3. Soft diagonal volumetric sun god-rays (gentle across calm open center)
	float ray_u = uv.x + uv.y * 0.24 - 0.52;
	float r1 = smoothstep(0.26, 0.0, abs(sin(ray_u * 13.0 + 0.6))) * exp(-uv.y * 2.1);
	float r2 = smoothstep(0.42, 0.0, abs(sin(ray_u * 7.2 - 1.1))) * exp(-uv.y * 1.7);
	col += vec3(0.26, 0.82, 0.78) * (r1 * 0.13 + r2 * 0.10);
	col += vec3(1.0, 0.88, 0.64) * (r1 * 0.04) * smoothstep(0.6, 0.0, abs(uv.x - 0.5));

	// 4. Rolling sandy seabed ridge near bottom 22%
	float sand_h = 0.81 + 0.045 * sin(uv.x * 6.5 + 0.8) + 0.022 * noise2(uv * 11.0);
	if (uv.y > sand_h) {
		float depth_in = clamp((uv.y - sand_h) / 0.20, 0.0, 1.0);
		vec3 sand_lit = vec3(0.24, 0.47, 0.51);
		vec3 sand_deep = vec3(0.07, 0.21, 0.31);
		float caus = caustic_net(vec2(uv.x * 1.2, (uv.y - sand_h) * 3.2));
		vec3 sand_col = mix(sand_lit, sand_deep, depth_in) + vec3(0.35, 0.72, 0.65) * caus * (1.0 - depth_in * 0.6) * 0.45;
		col = mix(col, sand_col, smoothstep(sand_h, sand_h + 0.012, uv.y));
	}

	// 5. Detailed sunken wooden galleon ribs & leaning mast on bottom-right reef
	vec2 sp = uv - vec2(0.79, 0.78);
	vec2 sp_r = vec2(sp.x * 0.94 - sp.y * 0.34, sp.x * 0.34 + sp.y * 0.94);
	float hull_body = sd_box(sp_r, vec2(0.19, 0.065), 0.045);
	float hull_deck = sd_box(sp_r - vec2(-0.02, -0.055), vec2(0.14, 0.022), 0.014);
	float stern_tower = sd_box(sp_r - vec2(0.12, -0.08), vec2(0.055, 0.055), 0.015);
	float mast = sd_box(sp_r - vec2(-0.04, -0.17), vec2(0.011, 0.14), 0.006);
	float yardarm = sd_box(sp_r - vec2(-0.04, -0.22), vec2(0.095, 0.008), 0.004);
	float mast2 = sd_box(sp_r - vec2(0.06, -0.14), vec2(0.009, 0.10), 0.005);
	float ship_d = min(min(min(hull_body, hull_deck), stern_tower), min(min(mast, yardarm), mast2));
	float ship_m = 1.0 - smoothstep(-0.004, 0.006, ship_d);
	float hull_lit = clamp(1.0 - (sp_r.y + 0.09) * 5.0, 0.0, 1.0);
	vec3 wood_col = mix(vec3(0.035, 0.14, 0.23), vec3(0.11, 0.32, 0.40), hull_lit);
	col = mix(col, wood_col, ship_m * 0.90);
	// Glowing lantern hung on sunken stern
	float lan_d = length(uv - vec2(0.89, 0.69));
	col += vec3(1.0, 0.85, 0.48) * exp(-lan_d * 28.0) * 0.65;

	// 6. Glowing open golden sunken treasure chest tucked at bottom-left reef (uv ~ 0.19, 0.84)
	vec2 cp = uv - vec2(0.19, 0.855);
	float c_base = sd_box(cp - vec2(0.0, 0.025), vec2(0.095, 0.046), 0.012);
	vec2 lp = cp - vec2(-0.015, -0.028);
	vec2 lp_r = vec2(lp.x * 0.94 + lp.y * 0.34, -lp.x * 0.34 + lp.y * 0.94);
	float c_lid = sd_box(lp_r, vec2(0.092, 0.026), 0.012);
	float chest_glow = exp(-length(cp * vec2(1.0, 1.4)) * 11.0);
	col += vec3(1.0, 0.85, 0.45) * chest_glow * 0.48;
	col += vec3(0.26, 0.92, 0.86) * exp(-length(cp) * 8.0) * 0.20;
	// Gold pile inside chest opening
	float gold_m = 1.0 - smoothstep(0.045, 0.058, length((cp - vec2(0.0, 0.004)) * vec2(0.68, 1.35)));
	col = mix(col, vec3(0.98, 0.78, 0.32), gold_m);
	// Chest wooden body & golden trim
	float base_m = 1.0 - smoothstep(-0.003, 0.004, c_base);
	float lid_m = 1.0 - smoothstep(-0.003, 0.004, c_lid);
	float rim_b = smoothstep(0.009, 0.0, abs(c_base + 0.004));
	float rim_l = smoothstep(0.008, 0.0, abs(c_lid + 0.004));
	col = mix(col, vec3(0.28, 0.16, 0.12), max(base_m, lid_m));
	col = mix(col, vec3(0.95, 0.76, 0.34), max(rim_b * base_m, rim_l * lid_m) * 0.92);
	// Radiant white-gold pearls & coral rim around chest
	float p1 = 1.0 - smoothstep(0.011, 0.014, length(cp - vec2(-0.04, 0.068)));
	float p2 = 1.0 - smoothstep(0.009, 0.012, length(cp - vec2(-0.018, 0.072)));
	float p3 = 1.0 - smoothstep(0.010, 0.013, length(cp - vec2(0.055, 0.066)));
	col = mix(col, vec3(0.95, 0.99, 0.97), max(p1, max(p2, p3)));

	// 7. Gentle coral rock silhouettes framing bottom corners
	float r_left = length((uv - vec2(0.04, 0.96)) * vec2(0.85, 1.45)) - 0.18;
	float r_right = length((uv - vec2(0.96, 0.95)) * vec2(0.82, 1.38)) - 0.19;
	float rocks = 1.0 - smoothstep(-0.01, 0.02, min(r_left, r_right));
	col = mix(col, vec3(0.03, 0.13, 0.22), rocks * 0.92);

	// 8. Soft floating ocean sparkles along edges only (keep middle tranquil)
	for (int i = 0; i < 18; i++) {
		float fi = float(i);
		float side = mod(fi, 2.0) < 0.5 ? 0.12 + hash21(vec2(fi, 1.0)) * 0.18 : 0.70 + hash21(vec2(fi, 2.0)) * 0.18;
		float py = 0.14 + hash21(vec2(fi, 3.0)) * 0.72;
		float dist = length((uv - vec2(side, py)) * vec2(1.0, 1.77));
		float dot_s = 1.0 - smoothstep(0.003, 0.009, dist);
		col += vec3(0.65, 0.98, 0.94) * dot_s * 0.35;
	}

	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
"""

const SHADER_OCEAN_ICONS := """
shader_type canvas_item;
uniform int icon_id = 0;
// 0 = Scallop Seashell Coin (#FFE0A3 gold)
// 1 = Bioluminescent Starfish Hint (#FFE0A3 / #42D9D0)
// 2 = Golden Shell Pocket Compass (#FFE0A3 gold ring + #062D46 dial + #42D9D0 needle)
// 3 = Ocean Conch Chalice Trophy + Glowing Aqua Pearl
// 4 = Aqua-Gold Pearl Gallery Frame
// 5 = Ocean Teal Gear Icon (for HUD / Settings)
// 6 = Ocean Teal Close X
// 7 = Ocean Teal Brush / Themes Icon
// 8 = Pearl White Ocean Padlock Icon

float smin(float a, float b, float k) {
	float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
	return mix(b, a, h) - k * h * (1.0 - h);
}

float sd_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float sd_seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a, ba = b - a;
	float h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-6), 0.0, 1.0);
	return length(pa - ba * h);
}

float sd_star5(vec2 p, float r, float rf) {
	const vec2 k1 = vec2(0.80901699, -0.58778525);
	const vec2 k2 = vec2(-k1.x, k1.y);
	p.x = abs(p.x);
	p -= 2.0 * max(dot(k1, p), 0.0) * k1;
	p -= 2.0 * max(dot(k2, p), 0.0) * k2;
	p.x = abs(p.x);
	p.y -= r;
	vec2 ba = rf * vec2(-k1.y, k1.x) - vec2(0.0, 1.0);
	float h = clamp(dot(p, ba) / dot(ba, ba), 0.0, r);
	return length(p - ba * h) * sign(p.y * ba.x - p.x * ba.y);
}

vec4 shade_gold_3d(float d, float bevel_h, vec2 grad_dir, vec3 c_hi, vec3 c_mid, vec3 c_lo, float spec_boost) {
	float a = 1.0 - smoothstep(-0.015, 0.015, d);
	vec3 n = normalize(vec3(grad_dir * 0.72, max(bevel_h, 0.35)));
	vec3 l = normalize(vec3(-0.48, -0.62, 0.72));
	vec3 v = vec3(0.0, 0.0, 1.0);
	vec3 h_v = normalize(l + v);
	float diff = clamp(dot(n, l) * 0.5 + 0.5, 0.0, 1.0);
	float spec = pow(max(dot(n, h_v), 0.0), 26.0) * spec_boost;
	float rim = pow(clamp(1.0 - n.z, 0.0, 1.0), 2.2) * 0.42;
	vec3 col = mix(c_lo, c_mid, smoothstep(0.18, 0.72, diff));
	col = mix(col, c_hi, smoothstep(0.68, 0.98, diff));
	col += vec3(1.0, 0.97, 0.86) * spec + c_hi * rim * 0.35;
	return vec4(col, a);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	vec2 eps = vec2(0.008, 0.0);

	if (icon_id == 0) {
		// Plump 3D Golden Scallop Seashell Coin Medallion
		float coin_circle = length(p * vec2(0.96, 1.04) - vec2(0.0, 0.02)) - 0.76;
		float a_ang = atan(p.x, -p.y + 0.45);
		float scallops = cos(a_ang * 12.0) * 0.032 * smoothstep(0.15, 0.85, -p.y + 0.45);
		float hinge = sd_box(p - vec2(0.0, 0.62), vec2(0.28, 0.10), 0.075);
		float outer_d = smin(coin_circle - scallops, hinge, 0.06);
		// Deep 3D sculptural dome + radial shell ridges
		float dome = sqrt(max(1.0 - clamp(length(p) / 0.82, 0.0, 0.99), 0.0));
		float rib = sin(a_ang * 14.0) * 0.5 + 0.5;
		float mask_rib = smoothstep(0.20, 0.68, length(p - vec2(0.0, 0.58))) * smoothstep(-0.02, -0.18, outer_d);
		float h_val = dome * 0.72 + rib * 0.22 * mask_rib;
		float h_x = sqrt(max(1.0 - clamp(length(p + eps.xy) / 0.82, 0.0, 0.99), 0.0)) * 0.72 + (sin(atan(p.x + eps.x, -p.y + 0.45) * 14.0) * 0.5 + 0.5) * 0.22 * mask_rib;
		float h_y = sqrt(max(1.0 - clamp(length(p + eps.yx) / 0.82, 0.0, 0.99), 0.0)) * 0.72 + (sin(atan(p.x, -(p.y + eps.x) + 0.45) * 14.0) * 0.5 + 0.5) * 0.22 * mask_rib;
		vec4 gcol = shade_gold_3d(outer_d, h_val, vec2(h_val - h_x, h_val - h_y) * 28.0, vec3(1.0, 0.92, 0.62), vec3(0.97, 0.72, 0.20), vec3(0.66, 0.34, 0.04), 1.05);
		// Raised inner gold coin rim
		float ring_inner = abs(outer_d + 0.10) - 0.032;
		gcol.rgb = mix(gcol.rgb, vec3(1.0, 0.90, 0.56), (1.0 - smoothstep(-0.014, 0.014, ring_inner)) * 0.52);
		// Crisp specular pearl dome nestled above hinge
		vec2 pc = p - vec2(0.0, 0.48);
		float pd = length(pc) - 0.155;
		float pa = 1.0 - smoothstep(-0.015, 0.015, pd);
		vec2 pn = pc / 0.155;
		float p_spec = pow(max(dot(normalize(vec3(pn, sqrt(max(1.0 - dot(pn, pn), 0.0)))), normalize(vec3(-0.45, -0.55, 0.72))), 0.0), 20.0);
		vec3 pcol = mix(vec3(0.62, 0.92, 0.92), vec3(0.98, 1.0, 0.99), clamp(0.68 - pn.y * 0.36, 0.0, 1.0)) + vec3(1.0) * p_spec * 0.90;
		vec3 rgb = mix(gcol.rgb, pcol, pa);
		float rim_dark = smoothstep(-0.055, -0.004, outer_d) * gcol.a;
		rgb = mix(rgb, vec3(0.52, 0.25, 0.02), rim_dark * 0.62);
		COLOR = vec4(rgb, max(gcol.a, pa));
	} else if (icon_id == 1) {
		// 3D Chubby Glowing Golden-Pearl Starfish (Hint Booster)
		float st = sd_star5(p - vec2(0.0, 0.03), 0.72, 0.48) - 0.10;
		float st_x = sd_star5(p + eps.xy - vec2(0.0, 0.03), 0.72, 0.48) - 0.10;
		float st_y = sd_star5(p + eps.yx - vec2(0.0, 0.03), 0.72, 0.48) - 0.10;
		vec2 gd = vec2(st_x - st, st_y - st) * 42.0;
		vec4 scol = shade_gold_3d(st, clamp(-st * 2.5, 0.0, 1.0), gd, vec3(1.0, 0.93, 0.68), vec3(1.0, 0.73, 0.25), vec3(0.84, 0.41, 0.14), 1.05);
		// Aqua bioluminescent gleam around outer star aura
		float aura = exp(-max(st, 0.0) * 6.5) * 0.45;
		// Glowing aqua-pearl core & arm dots
		float core_d = length(p - vec2(0.0, 0.02)) - 0.17;
		float core_a = 1.0 - smoothstep(-0.015, 0.015, core_d);
		vec3 core_col = mix(vec3(0.26, 0.85, 0.82), vec3(0.96, 1.0, 0.99), smoothstep(0.16, 0.0, length(p - vec2(-0.04, -0.02))));
		vec3 rgb = scol.rgb;
		rgb = mix(rgb, core_col, core_a);
		// Crisp gloss dot
		float spec_dot = 1.0 - smoothstep(0.035, 0.075, length(p - vec2(-0.05, -0.04)));
		rgb += vec3(1.0) * spec_dot * 0.72;
		vec3 bg_glow = vec3(1.0, 0.90, 0.56) * aura;
		float out_a = clamp(max(scol.a, aura * 0.78), 0.0, 1.0);
		vec3 final_rgb = mix(bg_glow, rgb, scol.a);
		COLOR = vec4(clamp(final_rgb, 0.0, 1.0), out_a);
	} else if (icon_id == 2) {
		// 3D Golden Shell Pocket Compass
		float ring_loop = abs(length(p - vec2(0.0, -0.76)) - 0.135) - 0.048;
		float body_outer = length(p - vec2(0.0, 0.06)) - 0.68;
		float shell_sc = cos(atan(p.x, p.y - 0.06) * 16.0) * 0.016;
		float case_d = smin(body_outer + shell_sc, ring_loop, 0.04);
		float gx = length(p + eps.xy - vec2(0.0, 0.06)) - body_outer - 0.68;
		float gy = length(p + eps.yx - vec2(0.0, 0.06)) - body_outer - 0.68;
		vec4 gcol = shade_gold_3d(case_d, 0.75, vec2(gx, gy) * 20.0, vec3(1.0, 0.90, 0.60), vec3(0.95, 0.68, 0.18), vec3(0.62, 0.34, 0.05), 1.0);
		// Recessed Deep Ocean Dial (#062D46)
		float dial_d = length(p - vec2(0.0, 0.06)) - 0.50;
		float dial_a = 1.0 - smoothstep(-0.014, 0.014, dial_d);
		vec3 dial_col = mix(vec3(0.04, 0.45, 0.55), vec3(0.024, 0.176, 0.275), smoothstep(-0.35, 0.55, p.y));
		// Cardinal ticks
		vec2 dp = p - vec2(0.0, 0.06);
		float tick = min(abs(dp.x), abs(dp.y));
		float tick_m = (1.0 - smoothstep(0.015, 0.028, tick)) * step(0.32, length(dp)) * step(length(dp), 0.46);
		dial_col = mix(dial_col, vec3(0.88, 0.99, 0.96), tick_m * 0.75);
		// Tilted 3D diamond needle (top-right pointing ~35 deg)
		vec2 np = vec2(dp.x * 0.82 - dp.y * 0.57, dp.x * 0.57 + dp.y * 0.82);
		float needle_mask = step(abs(np.x) * 3.1 + abs(np.y), 0.42);
		float north_half = step(np.y, 0.0);
		vec3 needle_col = mix(vec3(0.26, 0.85, 0.82), vec3(1.0, 0.55, 0.57), north_half);
		dial_col = mix(dial_col, needle_col, needle_mask);
		// Center pearl-gold pin
		float pin_a = 1.0 - smoothstep(0.055, 0.075, length(dp));
		dial_col = mix(dial_col, vec3(1.0, 0.92, 0.68), pin_a);
		// Glass highlight arc across dial
		float glass_arc = smoothstep(0.0, -0.28, dp.y + dp.x * 0.35) * 0.16;
		dial_col += vec3(0.85, 0.99, 1.0) * glass_arc;
		vec3 rgb = mix(gcol.rgb, dial_col, dial_a);
		COLOR = vec4(clamp(rgb, 0.0, 1.0), gcol.a);
	} else if (icon_id == 3) {
		// 3D Sculpted Gold Ocean Chalice Trophy + Glowing Aqua Pearl
		vec2 q = p - vec2(0.0, 0.02);
		float cup = sd_box(q - vec2(0.0, -0.22), vec2(0.39 - clamp((q.y + 0.56) * 0.26, 0.0, 0.20), 0.36), 0.12);
		float cup_rim = sd_box(q - vec2(0.0, -0.56), vec2(0.46, 0.068), 0.05);
		float stem = sd_box(q - vec2(0.0, 0.30), vec2(0.095, 0.22), 0.04);
		float base1 = sd_box(q - vec2(0.0, 0.53), vec2(0.30, 0.070), 0.05);
		float base2 = sd_box(q - vec2(0.0, 0.66), vec2(0.42, 0.070), 0.048);
		float h_l = abs(length(q - vec2(-0.42, -0.24)) - 0.19) - 0.052;
		float h_r = abs(length(q - vec2(0.42, -0.24)) - 0.19) - 0.052;
		float handles = max(min(h_l, h_r), abs(q.x) - 0.65);
		float body = smin(smin(cup, cup_rim, 0.04), smin(stem, min(base1, base2), 0.04), 0.04);
		body = min(body, max(handles, -cup));

		// Smooth 3D cylindrical highlight along cup width + crisp bronze contour
		float cyl_n = clamp(q.x / 0.42, -0.95, 0.95);
		vec2 gd = vec2(cyl_n * 1.45, q.y * 0.45);
		vec4 gcol = shade_gold_3d(body, sqrt(max(1.0 - cyl_n * cyl_n * 0.6, 0.08)), gd, vec3(1.0, 0.94, 0.68), vec3(0.95, 0.69, 0.19), vec3(0.56, 0.28, 0.04), 1.15);
		float cyl_band = exp(-pow((q.x + 0.14) * 5.2, 2.0)) * step(-0.56, q.y) * step(q.y, 0.14);
		gcol.rgb += vec3(1.0, 0.95, 0.78) * cyl_band * 0.35;
		float rim_dark = smoothstep(-0.038, -0.002, body) * gcol.a;
		gcol.rgb = mix(gcol.rgb, vec3(0.48, 0.22, 0.03), rim_dark * 0.58);
		// Aqua glowing pearl nestled on cup chest
		vec2 pc = q - vec2(0.0, -0.22);
		float pd = length(pc) - 0.205;
		float pa = 1.0 - smoothstep(-0.015, 0.015, pd);
		vec2 pn = pc / 0.205;
		float p_hi = pow(max(dot(normalize(vec3(pn, sqrt(max(1.0 - dot(pn, pn), 0.0)))), normalize(vec3(-0.45, -0.55, 0.72))), 0.0), 22.0);
		vec3 pearl = mix(vec3(0.14, 0.72, 0.78), vec3(0.94, 1.0, 0.98), clamp(0.68 - pn.y * 0.38, 0.0, 1.0)) + vec3(1.0) * p_hi;
		vec3 rgb = mix(gcol.rgb, pearl, pa);
		COLOR = vec4(clamp(rgb, 0.0, 1.0), gcol.a);
	} else if (icon_id == 4) {
		// 3D Aqua-Gold Pearl Gallery Picture Frame
		vec2 pr = vec2(p.x * 0.992 + p.y * 0.122, -p.x * 0.122 + p.y * 0.992);
		float frame_outer = sd_box(pr, vec2(0.68, 0.62), 0.16);
		float frame_inner = sd_box(pr, vec2(0.50, 0.44), 0.09);
		vec4 fcol = shade_gold_3d(frame_outer, 0.8, pr * 0.85, vec3(1.0, 0.91, 0.64), vec3(0.94, 0.72, 0.28), vec3(0.58, 0.34, 0.08), 0.85);
		// Mini lagoon painting inside frame_inner
		float in_a = 1.0 - smoothstep(-0.012, 0.012, frame_inner);
		vec3 scene_col = mix(vec3(0.26, 0.86, 0.82), vec3(0.024, 0.20, 0.35), smoothstep(-0.42, 0.42, pr.y));
		// Sun rays & mini coral hills
		scene_col += vec3(0.95, 0.95, 0.75) * exp(-length(pr - vec2(-0.1, -0.32)) * 3.8) * 0.45;
		float hill = smoothstep(0.28, 0.18, pr.y + 0.07 * sin(pr.x * 6.0));
		scene_col = mix(scene_col, vec3(1.0, 0.52, 0.56), (1.0 - hill) * 0.9);
		float pearl_mini = 1.0 - smoothstep(0.09, 0.11, length(pr - vec2(0.46, 0.42)));
		vec3 rgb = mix(fcol.rgb, scene_col, in_a);
		rgb = mix(rgb, vec3(0.94, 1.0, 0.98), pearl_mini);
		COLOR = vec4(clamp(rgb, 0.0, 1.0), fcol.a);
	} else if (icon_id == 5) {
		// Clean Ocean Teal Gear (#087F96)
		float r = length(p);
		float a = atan(p.y, p.x);
		float teeth = cos(a * 8.0) * 0.085;
		float gear = max(r - (0.64 + teeth), -(r - 0.24));
		float alpha = 1.0 - smoothstep(-0.02, 0.02, gear);
		float sh = (1.0 - smoothstep(-0.02, 0.04, max(length(p - vec2(0.0, 0.06)) - (0.64 + cos(atan(p.y - 0.06, p.x) * 8.0) * 0.085), -(length(p - vec2(0.0, 0.06)) - 0.24)))) * 0.28;
		vec3 gc = mix(vec3(0.031, 0.498, 0.588), vec3(0.259, 0.851, 0.816), clamp(0.4 - p.y * 0.5, 0.0, 1.0));
		vec3 out_rgb = mix(vec3(0.015, 0.15, 0.24), gc, alpha);
		COLOR = vec4(out_rgb, max(alpha, sh));
	} else if (icon_id == 6) {
		// Clean Ocean Teal Close X (#087F96)
		float d = min(sd_seg(p, vec2(-0.46, -0.46), vec2(0.46, 0.46)), sd_seg(p, vec2(0.46, -0.46), vec2(-0.46, 0.46))) - 0.14;
		float a = 1.0 - smoothstep(-0.025, 0.025, d);
		float d_sh = min(sd_seg(p - vec2(0.0, 0.06), vec2(-0.46, -0.46), vec2(0.46, 0.46)), sd_seg(p - vec2(0.0, 0.06), vec2(0.46, -0.46), vec2(-0.46, 0.46))) - 0.14;
		float a_sh = (1.0 - smoothstep(-0.025, 0.045, d_sh)) * 0.28;
		vec3 xc = mix(vec3(0.024, 0.36, 0.46), vec3(0.045, 0.58, 0.68), clamp(0.55 - p.y * 0.6, 0.0, 1.0));
		COLOR = vec4(mix(vec3(0.015, 0.14, 0.22), xc, a), max(a, a_sh));
	} else if (icon_id == 7) {
		// Clean Ocean Teal Theme Brush
		float handle = sd_seg(p, vec2(-0.48, 0.48), vec2(0.14, -0.14)) - 0.105;
		float ferrule = sd_seg(p, vec2(0.10, -0.10), vec2(0.26, -0.26)) - 0.135;
		float tip = sd_box(vec2((p.x - 0.40) * 0.707 + (p.y + 0.40) * 0.707, -(p.x - 0.40) * 0.707 + (p.y + 0.40) * 0.707), vec2(0.18, 0.14), 0.11);
		float d = smin(min(handle, ferrule), tip, 0.04);
		float a = 1.0 - smoothstep(-0.025, 0.025, d);
		vec3 bc = mix(vec3(0.031, 0.498, 0.588), vec3(0.259, 0.851, 0.816), clamp(0.5 - p.y * 0.5, 0.0, 1.0));
		COLOR = vec4(bc, a);
	} else if (icon_id == 8) {
		// Pearl White & Aqua Shaded Padlock
		float shackle = abs(length(p - vec2(0.0, -0.14)) - 0.30) - 0.085;
		shackle = max(shackle, p.y + 0.08);
		float legs = sd_box(vec2(abs(p.x) - 0.30, p.y + 0.06), vec2(0.085, 0.14), 0.03);
		float arc_all = min(shackle, legs);
		float body = sd_box(p - vec2(0.0, 0.26), vec2(0.46, 0.36), 0.14);
		float d = min(arc_all, body);
		float a = 1.0 - smoothstep(-0.025, 0.025, d);
		vec3 pc = mix(vec3(0.68, 0.94, 0.93), vec3(0.96, 1.0, 0.99), clamp(0.62 - p.y * 0.45, 0.0, 1.0));
		float rim = smoothstep(-0.07, -0.005, d) * a;
		pc = mix(pc, vec3(0.24, 0.62, 0.68), rim * 0.58);
		COLOR = vec4(pc, a);
	}
}
"""


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var tex_dir := ProjectSettings.globalize_path("res://assets/textures")
	var theme_dir := tex_dir.path_join("themes")

	# 1. Bake Treasure Bay portrait (540x960)
	await _bake_shader_png(SHADER_TREASURE_BAY, 540, 960, false, theme_dir.path_join("treasure_bay.png"), {})

	# 2. Bake 256x256 stylized 3D ocean icons
	var icon_jobs := [
		{"id": 0, "name": "icon_coin.png"},
		{"id": 1, "name": "icon_lightbulb.png"},
		{"id": 2, "name": "icon_compass.png"},
		{"id": 3, "name": "icon_trophy.png"},
		{"id": 4, "name": "icon_gallery.png"},
		{"id": 5, "name": "icon_gear.png"},
		{"id": 6, "name": "icon_close.png"},
		{"id": 7, "name": "icon_palette.png"},
		{"id": 8, "name": "icon_lock.png"},
	]
	for j in icon_jobs:
		await _bake_shader_png(SHADER_OCEAN_ICONS, 256, 256, true, tex_dir.path_join(str(j["name"])), {"icon_id": int(j["id"])})

	# 3. Compose icon_heart_x.png from matted icon_heart.png + 3D pearl X badge
	await _bake_heart_x(tex_dir.path_join("icon_heart.png"), tex_dir.path_join("icon_heart_x.png"))

	# 4. Compose icon_home_feature_card.png using Ocean cameo + matted baby octopus
	await _bake_home_feature_card(tex_dir.path_join("mascot_home.png"), tex_dir.path_join("icon_home_feature_card.png"))

	# 5. Build visual inspection contact sheet on Deep Ocean (#062D46) backdrop
	await _build_contact_sheet(tex_dir, ProjectSettings.globalize_path("res://../reports/ocean_kingdom_transformation/ocean_asset_contact_sheet.png"))

	print("OCEAN_ASSETS_BAKED_OK")
	quit(0)


func _bake_shader_png(code: String, w: int, h: int, transparent: bool, out_path: String, uniforms: Dictionary) -> void:
	var sv := SubViewport.new()
	sv.size = Vector2i(w, h)
	sv.transparent_bg = transparent
	sv.disable_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)

	var rect := ColorRect.new()
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = code
	mat.shader = sh
	for k in uniforms.keys():
		mat.set_shader_parameter(k, uniforms[k])
	rect.material = mat
	sv.add_child(rect)

	for _i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = sv.get_texture().get_image()
	if img != null:
		img.save_png(out_path)
		print("BAKED ", out_path)
	sv.queue_free()
	await process_frame


func _bake_heart_x(heart_path: String, out_path: String) -> void:
	var sv := SubViewport.new()
	sv.size = Vector2i(256, 256)
	sv.transparent_bg = true
	sv.disable_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)

	var h_tex := ImageTexture.create_from_image(Image.load_from_file(heart_path))
	var tr := TextureRect.new()
	tr.texture = h_tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tr.modulate = Color(0.92, 0.85, 0.88, 1.0)
	sv.add_child(tr)

	var overlay := ColorRect.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
float sd_seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a, ba = b - a;
	float h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-6), 0.0, 1.0);
	return length(pa - ba * h);
}
void fragment() {
	vec2 p = (UV - 0.5) * 2.0 - vec2(0.0, 0.02);
	float d1 = sd_seg(p, vec2(-0.26, -0.26), vec2(0.26, 0.26)) - 0.088;
	float d2 = sd_seg(p, vec2(0.26, -0.26), vec2(-0.26, 0.26)) - 0.088;
	float dx = min(d1, d2);
	float sh_d = min(sd_seg(p - vec2(0.0, 0.05), vec2(-0.26, -0.26), vec2(0.26, 0.26)), sd_seg(p - vec2(0.0, 0.05), vec2(0.26, -0.26), vec2(-0.26, 0.26))) - 0.095;
	float a = 1.0 - smoothstep(-0.018, 0.018, dx);
	float a_sh = (1.0 - smoothstep(-0.02, 0.05, sh_d)) * 0.45;
	vec3 xcol = mix(vec3(0.86, 0.96, 0.96), vec3(1.0, 1.0, 1.0), clamp(0.65 - p.y, 0.0, 1.0));
	vec3 rgb = mix(vec3(0.45, 0.06, 0.14), xcol, a);
	COLOR = vec4(rgb, max(a, a_sh));
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	overlay.material = mat
	sv.add_child(overlay)

	for _i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = sv.get_texture().get_image()
	if img != null:
		img.save_png(out_path)
		print("BAKED ", out_path)
	sv.queue_free()
	await process_frame


func _bake_home_feature_card(mascot_path: String, out_path: String) -> void:
	var sv := SubViewport.new()
	sv.size = Vector2i(256, 256)
	sv.transparent_bg = true
	sv.disable_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)

	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
float sd_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float box = sd_box(p, vec2(0.86, 0.86), 0.28);
	float a = 1.0 - smoothstep(-0.02, 0.02, box);
	vec3 inner = mix(vec3(0.031, 0.498, 0.588), vec3(0.024, 0.176, 0.275), smoothstep(-0.6, 0.7, p.y));
	float halo = exp(-length(p) * 1.8) * 0.42;
	inner += vec3(0.259, 0.851, 0.816) * halo;
	float rim = smoothstep(-0.08, -0.02, box) * step(box, 0.02);
	inner = mix(inner, vec3(1.0, 0.88, 0.64), rim * 0.85);
	COLOR = vec4(inner, a);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	bg.material = mat
	sv.add_child(bg)

	var m_tex := ImageTexture.create_from_image(Image.load_from_file(mascot_path))
	var tr := TextureRect.new()
	tr.texture = m_tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.position = Vector2(24, 24)
	tr.size = Vector2(208, 208)
	sv.add_child(tr)

	for _i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = sv.get_texture().get_image()
	if img != null:
		img.save_png(out_path)
		print("BAKED ", out_path)
	sv.queue_free()
	await process_frame


func _build_contact_sheet(tex_dir: String, out_path: String) -> void:
	var sv := SubViewport.new()
	sv.size = Vector2i(1080, 760)
	sv.transparent_bg = false
	sv.disable_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)

	var bg := ColorRect.new()
	bg.color = Color("#062D46")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sv.add_child(bg)

	var items := [
		"mascot_home.png", "mascot_splash.png", "mascot_win.png", "mascot_sad.png", "logo_merge_bubbles.png",
		"icon_heart.png", "icon_heart_x.png", "icon_coin.png", "icon_gallery.png", "icon_trophy.png",
		"icon_link.png", "icon_lightbulb.png", "icon_compass.png", "icon_home_feature_card.png", "icon_gear.png",
		"themes/coral_lagoon.png", "themes/lost_atlantis.png", "themes/jellyfish_forest.png", "themes/treasure_bay.png", "themes/pearl_cavern.png",
	]
	var cols := 5
	for idx in items.size():
		var col := idx % cols
		var row := idx / cols
		var cell := ColorRect.new()
		cell.color = Color("#087F96")
		cell.position = Vector2(20 + col * 212, 20 + row * 182)
		cell.size = Vector2(196, 166)
		sv.add_child(cell)

		var p := tex_dir.path_join(items[idx])
		if FileAccess.file_exists(p):
			var img := Image.load_from_file(p)
			var tx := ImageTexture.create_from_image(img)
			var tr := TextureRect.new()
			tr.texture = tx
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.position = Vector2(8, 8)
			tr.size = Vector2(180, 128)
			cell.add_child(tr)

		var lbl := Label.new()
		lbl.text = items[idx].get_file()
		lbl.position = Vector2(6, 138)
		lbl.size = Vector2(184, 24)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", Color("#E9FFF8"))
		cell.add_child(lbl)

	for _i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var sheet: Image = sv.get_texture().get_image()
	if sheet != null:
		sheet.save_png(out_path)
		print("CONTACT_SHEET ", out_path)
	sv.queue_free()
	await process_frame
