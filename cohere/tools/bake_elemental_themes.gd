extends SceneTree

## Legacy elemental baker: regenerates Ice and Heaven backgrounds and Ocean previews.
## Fire art is authored and baked separately by bake_fire_kingdom_art.gd.

const COMMON_GLSL := """
float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}
float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
	           mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += noise2(p) * a;
		p = p * 2.04 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v;
}
float sd_rbox(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
// Upright pointed spire/triangle anchored at base_y pointing UP to (base_y - h)
float sd_spire(vec2 uv, float cx, float base_y, float hw, float h) {
	float t = clamp((base_y - uv.y) / max(h, 0.001), 0.0, 1.0);
	float cur_hw = hw * (1.0 - t);
	float dx = abs(uv.x - cx) - cur_hw;
	float dy_top = (base_y - h) - uv.y;
	float dy_bot = uv.y - base_y;
	return max(dx, max(dy_top, dy_bot));
}
// Curved dome or cupola anchored at base_y pointing UP
float sd_dome(vec2 uv, float cx, float base_y, float rx, float ry) {
	vec2 d = (uv - vec2(cx, base_y)) / vec2(rx, ry);
	float d_circ = length(vec2(d.x, min(d.y, 0.0))) - 1.0;
	return max(d_circ, uv.y - base_y);
}
// Fluffy multi-lobe volumetric cloud bank at base_y..1.0
float fluffy_clouds(vec2 uv, float base_y, float seed, float f1) {
	float h = base_y;
	h -= 0.036 * abs(sin(uv.x * 7.2 + seed));
	h -= 0.024 * abs(sin(uv.x * 13.5 - seed * 1.4));
	h -= 0.015 * f1;
	return smoothstep(h - 0.022, h + 0.018, uv.y);
}
"""

const SHADER_FIRE := """
shader_type canvas_item;
uniform int scene_idx = 0;
""" + COMMON_GLSL + """
void fragment() {
	vec2 uv = UV;
	float f1 = fbm(uv * 3.8 + float(scene_idx) * 2.3);
	float f2 = fbm(uv * 8.5 - float(scene_idx) * 1.7);
	vec3 col = mix(vec3(0.30, 0.10, 0.12), vec3(0.14, 0.05, 0.08), uv.y);

	if (scene_idx == 0) {
		// 0: Ember Valley - volcano skyline + misty basalt slopes + glowing canyon lava cracks
		col = mix(vec3(0.36, 0.13, 0.13), vec3(0.16, 0.05, 0.08), smoothstep(0.0, 0.85, uv.y));
		col += vec3(1.0, 0.48, 0.16) * exp(-length((uv - vec2(0.5, 0.78)) * vec2(0.8, 1.8)) * 2.6) * 0.42;
		// Distant central volcano peak in warm mist
		float volc = 0.46 + abs(uv.x - 0.5) * 0.65 - f1 * 0.06;
		if (uv.y > volc) col = mix(col, vec3(0.20, 0.07, 0.09), 0.72);
		// Foreground canyon walls L/R
		float cliff_l = 0.24 - uv.y * 0.12 + f1 * 0.13;
		float cliff_r = 0.76 + uv.y * 0.12 - fbm(uv * 4.2 + 7.1) * 0.13;
		float mask_c = max(smoothstep(cliff_l + 0.02, cliff_l - 0.02, uv.x), smoothstep(cliff_r - 0.02, cliff_r + 0.02, uv.x));
		col = mix(col, vec3(0.08, 0.03, 0.05), mask_c);
		float floor_y = 0.80 + sin(uv.x * 7.0) * 0.03 + f2 * 0.025;
		if (uv.y > floor_y) {
			float crack = abs(sin(uv.x * 16.0 + f1 * 5.0) - (uv.y - 0.87) * 4.2);
			float lava = smoothstep(0.15, 0.015, crack);
			col = mix(vec3(0.10, 0.04, 0.06), vec3(1.0, 0.56, 0.14), lava);
			col += vec3(1.0, 0.86, 0.46) * smoothstep(0.035, 0.0, crack);
		}
	} else if (scene_idx == 1) {
		// 1: Molten Caverns - vaulted rocky cave + upward & downward stalagmites + faceted amber geodes + magma stream
		col = mix(vec3(0.18, 0.05, 0.08), vec3(0.38, 0.12, 0.09), smoothstep(0.12, 0.85, uv.y));
		float stal = 0.08 + abs(sin(uv.x * 20.0 + f1 * 2.5)) * 0.14 * (0.35 + 0.9 * abs(uv.x - 0.5));
		float side_cave = smoothstep(0.74, 0.92, abs(uv.x - 0.5) * 2.0 + f1 * 0.28);
		col = mix(col, vec3(0.07, 0.03, 0.05), max(smoothstep(stal + 0.015, stal - 0.01, uv.y), side_cave));
		// Faceted glowing amber crystal spires jutting upward from cavern ledges
		for (int c = 0; c < 4; c++) {
			float sx = c < 2 ? 0.09 + float(c) * 0.07 : 0.91 - float(c - 2) * 0.07;
			float sy = 0.84 - float(c % 2) * 0.08;
			float sp = sd_spire(uv, sx, sy, 0.034, 0.14);
			float m = 1.0 - smoothstep(-0.005, 0.005, sp);
			float facet = mix(0.65, 1.0, step(sx, uv.x));
			col = mix(col, vec3(1.0, 0.62, 0.16) * facet, m);
			col += vec3(1.0, 0.64, 0.18) * exp(-max(sp, 0.0) * 18.0) * 0.45;
		}
		float river = abs(uv.x - (0.5 + 0.16 * sin(uv.y * 9.0))) - mix(0.03, 0.24, clamp((uv.y - 0.74) / 0.26, 0.0, 1.0));
		if (uv.y > 0.75) {
			float rm = 1.0 - smoothstep(-0.015, 0.02, river);
			col = mix(vec3(0.10, 0.04, 0.06), mix(vec3(1.0, 0.36, 0.08), vec3(1.0, 0.84, 0.42), f2), rm);
		}
	} else if (scene_idx == 2) {
		// 2: Crimson Dunes - luminous sunset + layered hazy desert ridges + sculpted sandstone arch & dunes
		col = mix(vec3(0.42, 0.12, 0.14), vec3(0.86, 0.34, 0.18), smoothstep(0.05, 0.72, uv.y));
		float sun_d = length((uv - vec2(0.5, 0.27)) * vec2(1.0, 1.77));
		col += vec3(1.0, 0.84, 0.48) * (1.0 - smoothstep(0.12, 0.15, sun_d)) * 0.92;
		col += vec3(1.0, 0.54, 0.20) * exp(-sun_d * 4.2) * 0.44;
		// Far desert mesa ridge
		float far_r = 0.62 + 0.04 * sin(uv.x * 4.5 + 1.2) + f1 * 0.03;
		if (uv.y > far_r) col = mix(col, vec3(0.54, 0.17, 0.14), 0.75);
		// Sweeping S-dunes in foreground
		float d1 = 0.74 + 0.055 * sin(uv.x * 5.0 + 0.4);
		float d2 = 0.84 + 0.065 * cos(uv.x * 4.2 - 0.6);
		if (uv.y > d1) col = mix(vec3(0.72, 0.22, 0.14), vec3(0.32, 0.08, 0.09), smoothstep(0.0, 0.16, uv.y - d1));
		if (uv.y > d2) col = mix(vec3(0.88, 0.34, 0.16), vec3(0.36, 0.10, 0.10), smoothstep(0.0, 0.14, uv.y - d2));
	} else if (scene_idx == 3) {
		// 3: Phoenix Temple - sunlit temple courtyard silhouettes + rising phoenix flame wings
		col = mix(vec3(0.28, 0.08, 0.12), vec3(0.62, 0.22, 0.14), smoothstep(0.10, 0.88, uv.y));
		// Sunlit sanctuary steps at bottom
		float step1 = step(0.86, uv.y);
		float step2 = step(0.91, uv.y);
		col = mix(col, vec3(0.24, 0.09, 0.10), step1 * 0.85);
		col = mix(col, vec3(0.15, 0.05, 0.07), step2);
		// Sweeping twin flame wings rising left & right
		for (int i = 0; i < 2; i++) {
			float sx = i == 0 ? 0.15 : 0.85;
			float dir = i == 0 ? 1.0 : -1.0;
			float arch = sd_spire(uv, sx, 0.86, 0.055, 0.48);
			col = mix(col, vec3(0.19, 0.07, 0.09), 1.0 - smoothstep(-0.005, 0.005, arch));
			vec2 wp = uv - vec2(sx, 0.34);
			float feather = exp(-length(vec2(wp.x * 3.5, wp.y * 1.4 - dir * wp.x * 1.6)) * 12.0);
			col += vec3(1.0, 0.72, 0.24) * feather * 0.90;
		}
	} else if (scene_idx == 4) {
		// 4: Obsidian Fortress - pointed gothic obsidian citadel spires (pointing UP!) + lava cascade
		col = mix(vec3(0.13, 0.05, 0.08), vec3(0.34, 0.10, 0.11), smoothstep(0.2, 0.94, uv.y));
		float wall = smoothstep(0.76, 0.74, uv.y);
		for (int s = 0; s < 2; s++) {
			float sx = s == 0 ? 0.12 : 0.88;
			float bx = s == 0 ? 0.24 : 0.76;
			float main_t = min(sd_rbox(uv - vec2(sx, 0.70), vec2(0.075, 0.30), 0.004), sd_spire(uv, sx, 0.41, 0.082, 0.20));
			float side_t = min(sd_rbox(uv - vec2(bx, 0.78), vec2(0.042, 0.22), 0.004), sd_spire(uv, bx, 0.56, 0.048, 0.12));
			float mask = 1.0 - smoothstep(-0.004, 0.004, min(main_t, side_t));
			col = mix(col, vec3(0.06, 0.025, 0.045), mask);
			// Warm lancet window glow
			float win = 1.0 - smoothstep(-0.002, 0.004, sd_rbox(uv - vec2(sx, 0.54), vec2(0.014, 0.036), 0.007));
			col = mix(col, vec3(1.0, 0.78, 0.28), win);
			// Cascading lava ribbons inside fortress rim
			float fx = s == 0 ? 0.19 : 0.81;
			float lfall = (1.0 - smoothstep(0.010, 0.022, abs(uv.x - fx + sin(uv.y * 26.0) * 0.005))) * step(0.60, uv.y);
			col = mix(col, mix(vec3(1.0, 0.42, 0.10), vec3(1.0, 0.86, 0.45), f2), lfall);
		}
		if (uv.y > 0.90) col = mix(col, vec3(0.95, 0.45, 0.14), smoothstep(0.90, 0.96, uv.y) * 0.85);
		float _w = wall;
	} else if (scene_idx == 5) {
		// 5: Blazing Forest - enchanted twisting autumn trees + multi-lobe golden foliage (organic clouds, not ovals)
		col = mix(vec3(0.28, 0.10, 0.12), vec3(0.64, 0.26, 0.14), smoothstep(0.08, 0.86, uv.y));
		float rays = smoothstep(0.30, 0.0, abs(sin((uv.x + uv.y * 0.2 - 0.5) * 9.0))) * exp(-uv.y * 1.5);
		col += vec3(1.0, 0.82, 0.44) * rays * 0.24;
		for (int tr = 0; tr < 2; tr++) {
			float side = tr == 0 ? 1.0 : -1.0;
			float tx = tr == 0 ? 0.08 : 0.92;
			float curve_x = tx + sin(uv.y * 5.0) * 0.025 * side;
			float trunk = (1.0 - smoothstep(0.022, 0.032, abs(uv.x - curve_x))) * step(0.35, uv.y);
			col = mix(col, vec3(0.15, 0.05, 0.06), trunk);
			// Organic multi-cluster leaf crown
			float c1 = length((uv - vec2(tx + 0.04 * side, 0.28)) * vec2(1.0, 1.4)) - (0.14 + f1 * 0.05);
			float c2 = length((uv - vec2(tx + 0.11 * side, 0.36)) * vec2(1.0, 1.5)) - (0.11 + f2 * 0.04);
			float cm = 1.0 - smoothstep(-0.02, 0.03, min(c1, c2));
			col = mix(col, mix(vec3(0.86, 0.30, 0.10), vec3(1.0, 0.76, 0.28), f2), cm * 0.88);
		}
		if (uv.y > 0.83) col = mix(col, vec3(0.22, 0.08, 0.07), smoothstep(0.83, 0.90, uv.y));
	} else if (scene_idx == 6) {
		// 6: Dragon's Summit - jagged obsidian fang peaks + glowing solar eclipse crest
		col = mix(vec3(0.16, 0.06, 0.12), vec3(0.54, 0.18, 0.14), smoothstep(0.12, 0.88, uv.y));
		vec2 rc = (uv - vec2(0.5, 0.23)) * vec2(1.0, 1.77);
		col += vec3(1.0, 0.68, 0.24) * exp(-abs(length(rc) - 0.20) * 30.0) * 0.78;
		float pk_l = 0.44 + abs(uv.x - 0.14) * 1.45 - f1 * 0.09;
		float pk_r = 0.42 + abs(uv.x - 0.86) * 1.45 - f2 * 0.09;
		float mt = max(smoothstep(pk_l - 0.01, pk_l + 0.01, uv.y), smoothstep(pk_r - 0.01, pk_r + 0.01, uv.y));
		col = mix(col, vec3(0.10, 0.04, 0.07) * (1.0 + 0.3 * f2), mt);
		col += vec3(1.0, 0.50, 0.15) * clamp(1.0 - abs(uv.y - min(pk_l, pk_r)) * 55.0, 0.0, 1.0) * 0.55;
	} else {
		// 7: Eternal Sun - radiant golden solar temple sky + sunlit floating cloud-isles & light waterfalls
		col = mix(vec3(0.58, 0.24, 0.14), vec3(0.96, 0.58, 0.22), exp(-uv.y * 1.4));
		col = mix(col, vec3(0.26, 0.09, 0.11), smoothstep(0.56, 0.98, uv.y));
		vec2 sc = (uv - vec2(0.5, 0.22)) * vec2(1.0, 1.77);
		col += vec3(1.0, 0.90, 0.56) * (exp(-length(sc) * 4.2) * 0.85 + exp(-abs(length(sc) - 0.22) * 34.0) * 0.88);
		for (int isl = 0; isl < 2; isl++) {
			float ix = isl == 0 ? 0.15 : 0.85;
			float rocky = sd_dome(vec2(uv.x, 1.38 - uv.y), ix, 0.68, 0.14, 0.10);
			float plat = sd_rbox(uv - vec2(ix, 0.69), vec2(0.13, 0.025), 0.012);
			col = mix(col, vec3(0.46, 0.22, 0.12), 1.0 - smoothstep(-0.006, 0.006, min(rocky, plat)));
			float dome = min(sd_rbox(uv - vec2(ix, 0.62), vec2(0.032, 0.06), 0.005), sd_dome(uv, ix, 0.56, 0.042, 0.048));
			col = mix(col, vec3(0.98, 0.78, 0.36), 1.0 - smoothstep(-0.004, 0.004, dome));
			float fall = (1.0 - smoothstep(0.008, 0.018, abs(uv.x - ix))) * step(0.72, uv.y);
			col = mix(col, vec3(1.0, 0.90, 0.60), fall * 0.78);
		}
	}

	for (int e = 0; e < 18; e++) {
		float fi = float(e);
		float sx = mod(fi, 2.0) < 0.5 ? 0.05 + hash21(vec2(fi, 3.1)) * 0.20 : 0.75 + hash21(vec2(fi, 4.7)) * 0.20;
		float sy = 0.18 + hash21(vec2(fi, 8.9 + float(scene_idx))) * 0.72;
		float d = length((uv - vec2(sx, sy)) * vec2(1.0, 1.77));
		col += vec3(1.0, 0.85, 0.46) * exp(-d * 95.0) * 0.85;
	}
	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
"""

const SHADER_ICE := """
shader_type canvas_item;
uniform int scene_idx = 0;
""" + COMMON_GLSL + """
void fragment() {
	vec2 uv = UV;
	float f1 = fbm(uv * 3.6 + float(scene_idx) * 3.1);
	float f2 = fbm(uv * 9.0 + float(scene_idx) * 1.4);
	vec3 col = mix(vec3(0.15, 0.44, 0.64), vec3(0.06, 0.17, 0.30), uv.y);

	if (scene_idx == 0) {
		// 0: Frost Valley - sweeping mountain ridges + upright pointed crystal glaciers + gentle snowdrifts
		float rays = smoothstep(0.32, 0.0, abs(sin((uv.x + uv.y * 0.25 - 0.5) * 8.0))) * exp(-uv.y * 1.4);
		col += vec3(0.68, 0.94, 1.0) * rays * 0.22;
		float far_m = 0.66 + 0.05 * sin(uv.x * 4.0) - f1 * 0.08;
		if (uv.y > far_m) col = mix(col, vec3(0.18, 0.42, 0.60), 0.75);
		// Upright faceted glacier spires on L/R
		float g_l = min(sd_spire(uv, 0.09, 0.82, 0.10, 0.42), sd_spire(uv, 0.19, 0.84, 0.07, 0.26));
		float g_r = min(sd_spire(uv, 0.91, 0.82, 0.11, 0.45), sd_spire(uv, 0.80, 0.84, 0.075, 0.28));
		float gm = 1.0 - smoothstep(-0.005, 0.005, min(g_l, g_r));
		float facet = mix(0.68, 1.0, smoothstep(0.12, 0.22, fract(uv.x * 5.5)));
		col = mix(col, mix(vec3(0.40, 0.78, 0.95), vec3(0.92, 0.98, 1.0), 0.45) * facet, gm * 0.90);
		float snow = 0.80 + 0.04 * cos(uv.x * 5.2);
		if (uv.y > snow) col = mix(vec3(0.88, 0.96, 1.0), vec3(0.45, 0.72, 0.89), smoothstep(snow, 1.0, uv.y));
	} else if (scene_idx == 1) {
		// 1: Crystal Woods - tiered snow pine silhouettes + glowing upright crystal prisms
		col = mix(vec3(0.10, 0.32, 0.50), vec3(0.05, 0.15, 0.27), uv.y);
		for (int t = 0; t < 4; t++) {
			float tx = t < 2 ? 0.07 + float(t) * 0.09 : 0.93 - float(t - 2) * 0.09;
			float h0 = 0.48 + float(t % 2) * 0.10;
			float pine = min(min(sd_spire(uv, tx, h0, 0.055, 0.14), sd_spire(uv, tx, h0 + 0.12, 0.075, 0.16)),
			                 sd_spire(uv, tx, h0 + 0.25, 0.095, 0.18));
			col = mix(col, vec3(0.14, 0.36, 0.54), 1.0 - smoothstep(-0.005, 0.005, pine));
			float prism = sd_spire(uv, tx + (t < 2 ? 0.05 : -0.05), 0.85, 0.032, 0.16);
			float pm = 1.0 - smoothstep(-0.004, 0.004, prism);
			col = mix(col, mix(vec3(0.58, 0.94, 1.0), vec3(0.96, 1.0, 1.0), f2), pm * 0.92);
		}
		if (uv.y > 0.83) col = mix(col, vec3(0.74, 0.92, 0.99), smoothstep(0.83, 0.92, uv.y));
	} else if (scene_idx == 2) {
		// 2: Frozen Falls - curved glacial canyon arch + cascading frozen ribbons + mist pool
		col = mix(vec3(0.14, 0.42, 0.62), vec3(0.05, 0.16, 0.29), uv.y);
		float ledge_l = smoothstep(0.28 + f1 * 0.06, 0.24 + f1 * 0.06, uv.x) * step(0.22, uv.y);
		float ledge_r = smoothstep(0.72 - f1 * 0.06, 0.76 - f1 * 0.06, uv.x) * step(0.16, uv.y);
		col = mix(col, vec3(0.09, 0.24, 0.39), max(ledge_l, ledge_r));
		float fall = (1.0 - smoothstep(0.045, 0.075, abs(uv.x - 0.80 + sin(uv.y * 12.0) * 0.01))) * step(0.22, uv.y);
		float fall2 = (1.0 - smoothstep(0.035, 0.060, abs(uv.x - 0.20 + sin(uv.y * 10.0) * 0.01))) * step(0.30, uv.y);
		vec3 ice_str = mix(vec3(0.56, 0.92, 1.0), vec3(0.95, 0.99, 1.0), f2);
		col = mix(col, ice_str, max(fall, fall2) * 0.85);
		col += vec3(0.88, 0.98, 1.0) * exp(-pow((uv.y - 0.88) * 10.0, 2.0)) * 0.45;
	} else if (scene_idx == 3) {
		// 3: Glacier Palace - fairytale layered ice castle towers with graceful upward spires & onion domes
		col = mix(vec3(0.16, 0.42, 0.66), vec3(0.06, 0.18, 0.32), uv.y);
		for (int i = 0; i < 2; i++) {
			float tx = i == 0 ? 0.13 : 0.87;
			float ix = i == 0 ? 0.23 : 0.77;
			float main_w = min(sd_rbox(uv - vec2(tx, 0.72), vec2(0.058, 0.22), 0.008), sd_spire(uv, tx, 0.50, 0.064, 0.22));
			float side_w = min(sd_rbox(uv - vec2(ix, 0.78), vec2(0.036, 0.16), 0.006), sd_dome(uv, ix, 0.62, 0.042, 0.055));
			float m = 1.0 - smoothstep(-0.004, 0.004, min(main_w, side_w));
			col = mix(col, mix(vec3(0.60, 0.88, 0.98), vec3(0.96, 1.0, 1.0), 0.5 + 0.5 * f2), m * 0.90);
			float win = 1.0 - smoothstep(-0.002, 0.004, sd_dome(uv, tx, 0.62, 0.015, 0.030));
			col = mix(col, vec3(0.75, 0.96, 1.0), win);
		}
		if (uv.y > 0.86) col = mix(col, vec3(0.84, 0.95, 1.0), smoothstep(0.86, 0.94, uv.y));
	} else if (scene_idx == 4) {
		// 4: Aurora Lake - swirling emerald-cyan-violet aurora ribbons + arctic mountains + glassy lake reflection
		col = mix(vec3(0.04, 0.12, 0.24), vec3(0.09, 0.24, 0.42), smoothstep(0.0, 0.72, uv.y));
		float aur_band = sin(uv.x * 5.0 + 0.4) * 0.08 + cos(uv.x * 9.0) * 0.03;
		float a1 = exp(-abs(uv.y - (0.20 + aur_band)) * 18.0);
		float a2 = exp(-abs(uv.y - (0.28 - aur_band * 0.7)) * 22.0);
		col += mix(vec3(0.22, 0.96, 0.76), vec3(0.62, 0.45, 0.98), uv.x) * a1 * 0.78;
		col += vec3(0.45, 0.94, 1.0) * a2 * 0.48;
		float mt = 0.68 + abs(uv.x - 0.5) * 0.18 - f1 * 0.12;
		if (uv.y > mt && uv.y < 0.75) col = mix(col, vec3(0.06, 0.16, 0.28), 0.9);
		if (uv.y >= 0.75) {
			float ref = exp(-abs((1.0 - uv.y) - 0.14) * 16.0);
			col = mix(vec3(0.10, 0.28, 0.46), vec3(0.32, 0.92, 0.88), ref * 0.55 + f2 * 0.15);
		}
	} else if (scene_idx == 5) {
		// 5: Winter Bloom - pastel frost-lotus blossoms nestled in gentle snow hills
		col = mix(vec3(0.20, 0.48, 0.68), vec3(0.09, 0.22, 0.36), uv.y);
		col = mix(col, vec3(0.84, 0.95, 1.0), fluffy_clouds(uv, 0.84, 1.4, f1));
		for (int b = 0; b < 4; b++) {
			vec2 fc = vec2(b < 2 ? 0.12 + float(b) * 0.12 : 0.88 - float(b - 2) * 0.12, 0.81 + float(b % 2) * 0.05);
			vec2 d = (uv - fc) * vec2(1.0, 1.77);
			float ang = atan(d.y, d.x);
			float r = length(d) - (0.072 + 0.022 * abs(cos(ang * 3.0)));
			float pm = 1.0 - smoothstep(-0.008, 0.008, r);
			vec3 pcol = mix(vec3(0.75, 0.94, 1.0), vec3(0.95, 0.82, 0.94), clamp(length(d) * 12.0, 0.0, 1.0));
			col = mix(col, pcol, pm);
		}
	} else if (scene_idx == 6) {
		// 6: Frost Dragon Realm - jagged upright dragon ice fangs + glowing frost rune circle
		col = mix(vec3(0.08, 0.25, 0.44), vec3(0.04, 0.13, 0.25), uv.y);
		vec2 rc = (uv - vec2(0.5, 0.24)) * vec2(1.0, 1.77);
		col += vec3(0.48, 0.92, 1.0) * exp(-abs(length(rc) - 0.18) * 32.0) * 0.55;
		float f_l = min(sd_spire(uv, 0.10, 0.86, 0.12, 0.52), sd_spire(uv, 0.22, 0.88, 0.08, 0.32));
		float f_r = min(sd_spire(uv, 0.90, 0.86, 0.12, 0.52), sd_spire(uv, 0.78, 0.88, 0.08, 0.32));
		float wm = 1.0 - smoothstep(-0.005, 0.005, min(f_l, f_r));
		col = mix(col, mix(vec3(0.24, 0.62, 0.86), vec3(0.84, 0.98, 1.0), f2), wm * 0.90);
		if (uv.y > 0.85) col = mix(col, vec3(0.65, 0.90, 1.0), smoothstep(0.85, 0.94, uv.y) * 0.7);
	} else {
		// 7: Eternal Winter - platinum sanctuary with concentric diamond halo & arched frosted colonnade
		col = mix(vec3(0.22, 0.50, 0.72), vec3(0.09, 0.22, 0.38), uv.y);
		vec2 ac = (uv - vec2(0.5, 0.24)) * vec2(1.0, 1.77);
		float halo = exp(-abs(length(ac) - 0.22) * 32.0) + exp(-abs(length(ac) - 0.16) * 42.0) * 0.6;
		col += vec3(0.78, 0.97, 1.0) * halo * 0.75;
		for (int i = 0; i < 2; i++) {
			float tx = i == 0 ? 0.12 : 0.88;
			float arch = min(sd_rbox(uv - vec2(tx, 0.70), vec2(0.044, 0.22), 0.008), sd_spire(uv, tx, 0.48, 0.056, 0.19));
			col = mix(col, mix(vec3(0.86, 0.97, 1.0), vec3(0.56, 0.84, 0.97), uv.y), 1.0 - smoothstep(-0.004, 0.004, arch));
		}
		col = mix(col, vec3(0.92, 0.98, 1.0), fluffy_clouds(uv, 0.86, 2.2, f1));
	}

	for (int s = 0; s < 22; s++) {
		float fi = float(s);
		float sx = hash21(vec2(fi, 2.3 + float(scene_idx))) * (mod(fi, 3.0) == 0.0 ? 0.90 : 0.28);
		if (mod(fi, 2.0) > 0.5 && sx < 0.30) sx = 1.0 - sx;
		float sy = 0.08 + hash21(vec2(fi, 6.7 + float(scene_idx))) * 0.82;
		float d = length((uv - vec2(sx, sy)) * vec2(1.0, 1.77));
		col += vec3(0.95, 0.99, 1.0) * (1.0 - smoothstep(0.004, 0.011, d)) * 0.75;
	}
	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
"""

const SHADER_HEAVEN := """
shader_type canvas_item;
uniform int scene_idx = 0;
""" + COMMON_GLSL + """
void fragment() {
	vec2 uv = UV;
	float f1 = fbm(uv * 3.5 + float(scene_idx) * 2.9);
	float f2 = fbm(uv * 8.2 + float(scene_idx) * 1.1);
	vec3 col = mix(vec3(0.54, 0.48, 0.80), vec3(0.30, 0.25, 0.48), uv.y);
	float rays = smoothstep(0.34, 0.0, abs(sin((uv.x + uv.y * 0.16 - 0.5) * 8.5))) * exp(-uv.y * 1.5);
	col += vec3(0.96, 0.84, 0.58) * rays * 0.22;

	if (scene_idx == 0) {
		// 0: Cloud Garden - lush multi-layered dawn cumulus clouds + rose-gold flower bushes
		col = mix(col, mix(vec3(0.98, 0.94, 0.92), vec3(0.78, 0.72, 0.90), smoothstep(0.74, 0.98, uv.y)), fluffy_clouds(uv, 0.76, 0.7, f1));
		for (int f = 0; f < 4; f++) {
			vec2 fp = vec2(f < 2 ? 0.13 + float(f) * 0.11 : 0.87 - float(f - 2) * 0.11, 0.81 + float(f % 2) * 0.04);
			float d = length((uv - fp) * vec2(1.0, 1.77));
			col = mix(col, vec3(1.0, 0.76, 0.85), 1.0 - smoothstep(0.032, 0.044, d));
			col = mix(col, vec3(0.98, 0.82, 0.42), 1.0 - smoothstep(0.012, 0.018, d));
		}
	} else if (scene_idx == 1) {
		// 1: Golden Gates - ornate arched golden portal with domed finials (NO inverted cones!) + stepped cloud path
		for (int i = 0; i < 2; i++) {
			float gx = i == 0 ? 0.13 : 0.87;
			float col_sdf = min(sd_rbox(uv - vec2(gx, 0.64), vec2(0.036, 0.25), 0.010), sd_dome(uv, gx, 0.40, 0.046, 0.055));
			float spire = sd_spire(uv, gx, 0.36, 0.020, 0.08);
			float m = 1.0 - smoothstep(-0.004, 0.004, min(col_sdf, spire));
			col = mix(col, mix(vec3(0.96, 0.82, 0.48), vec3(1.0, 0.97, 0.90), f2 * 0.45), m);
		}
		float crown_arc = abs(length((uv - vec2(0.5, 0.36)) * vec2(1.0, 1.4)) - 0.38);
		col += vec3(1.0, 0.88, 0.56) * exp(-crown_arc * 65.0) * 0.48 * step(uv.y, 0.42);
		col = mix(col, vec3(0.99, 0.96, 0.92), fluffy_clouds(uv, 0.82, 1.8, f1));
	} else if (scene_idx == 2) {
		// 2: Floating Paradise - turquoise-edged sky islands + cloud tufts + rainbow bridge + misty falls
		for (int isl = 0; isl < 2; isl++) {
			float ix = isl == 0 ? 0.16 : 0.84;
			float rock = sd_dome(vec2(uv.x, 1.32 - uv.y), ix, 0.66, 0.15, 0.11);
			float grass = sd_rbox(uv - vec2(ix, 0.65), vec2(0.145, 0.022), 0.011);
			col = mix(col, vec3(0.62, 0.58, 0.82), 1.0 - smoothstep(-0.006, 0.006, rock));
			col = mix(col, vec3(0.68, 0.92, 0.84), 1.0 - smoothstep(-0.006, 0.006, grass));
			float wf = (1.0 - smoothstep(0.010, 0.020, abs(uv.x - ix))) * step(0.67, uv.y);
			col = mix(col, vec3(0.92, 0.98, 1.0), wf * 0.78);
		}
		float bridge = abs((uv.y - 0.58) + pow((uv.x - 0.5) * 1.4, 2.0) * 0.16);
		col += vec3(0.98, 0.86, 0.56) * exp(-bridge * 95.0) * 0.55;
		col = mix(col, vec3(0.98, 0.95, 0.90), fluffy_clouds(uv, 0.86, 2.9, f1));
	} else if (scene_idx == 3) {
		// 3: Celestial Lotus - rose-lavender sky pool + glowing sacred lotus blooms
		col = mix(vec3(0.49, 0.40, 0.72), vec3(0.35, 0.28, 0.54), uv.y);
		if (uv.y > 0.79) col = mix(vec3(0.68, 0.60, 0.88), vec3(0.98, 0.88, 0.92), exp(-pow((uv.y - 0.84) * 12.0, 2.0)));
		for (int l = 0; l < 2; l++) {
			vec2 lc = vec2(l == 0 ? 0.18 : 0.82, 0.83);
			vec2 d = (uv - lc) * vec2(1.0, 1.77);
			float ang = atan(d.y, d.x);
			float pet = length(d) - (0.11 + 0.035 * abs(cos(ang * 4.0)));
			col = mix(col, mix(vec3(1.0, 0.78, 0.86), vec3(1.0, 0.96, 0.84), clamp(length(d) * 9.0, 0.0, 1.0)), 1.0 - smoothstep(-0.008, 0.008, pet));
		}
	} else if (scene_idx == 4) {
		// 4: Moon Palace - serene crescent moon sky + twin domed ivory moon pavilions
		col = mix(vec3(0.28, 0.25, 0.52), vec3(0.42, 0.37, 0.68), smoothstep(0.1, 0.85, uv.y));
		vec2 mc = (uv - vec2(0.5, 0.24)) * vec2(1.0, 1.77);
		float moon = 1.0 - smoothstep(0.13, 0.15, length(mc));
		float cut = 1.0 - smoothstep(0.10, 0.12, length(mc - vec2(0.055, -0.04)));
		col += vec3(1.0, 0.97, 0.88) * max(moon - cut, 0.0) * 0.92;
		for (int t = 0; t < 2; t++) {
			float tx = t == 0 ? 0.13 : 0.87;
			float tw = min(sd_rbox(uv - vec2(tx, 0.72), vec2(0.044, 0.20), 0.008), sd_dome(uv, tx, 0.52, 0.056, 0.068));
			col = mix(col, vec3(0.93, 0.95, 1.0), 1.0 - smoothstep(-0.004, 0.004, tw));
		}
		col = mix(col, vec3(0.88, 0.85, 0.98), fluffy_clouds(uv, 0.85, 3.3, f1));
	} else if (scene_idx == 5) {
		// 5: Rainbow Sanctuary - shimmering pastel rainbow arc over cotton-candy sky valley
		vec2 rc = (uv - vec2(0.5, 0.56)) * vec2(1.0, 1.55);
		float rr = length(rc);
		float band = smoothstep(0.32, 0.40, rr) * smoothstep(0.62, 0.50, rr);
		vec3 rcol = 0.58 + 0.42 * cos(clamp((rr - 0.32) / 0.26, 0.0, 1.0) * 5.2 + vec3(0.0, 2.1, 4.2));
		col = mix(col, rcol, band * 0.46 * step(uv.y, 0.58));
		col = mix(col, vec3(0.99, 0.96, 0.94), fluffy_clouds(uv, 0.79, 4.1, f1));
	} else if (scene_idx == 6) {
		// 6: Divine Sanctuary - grand marbled rotunda wings + glowing winged harp halos
		vec2 hc = (uv - vec2(0.5, 0.26)) * vec2(1.0, 1.77);
		col += vec3(1.0, 0.90, 0.62) * exp(-abs(length(hc) - 0.19) * 36.0) * 0.65;
		for (int i = 0; i < 2; i++) {
			float sx = i == 0 ? 0.12 : 0.88;
			float bx = i == 0 ? 0.22 : 0.78;
			float d1 = min(sd_rbox(uv - vec2(sx, 0.66), vec2(0.044, 0.24), 0.008), sd_dome(uv, sx, 0.42, 0.056, 0.072));
			float d2 = min(sd_rbox(uv - vec2(bx, 0.74), vec2(0.028, 0.16), 0.006), sd_dome(uv, bx, 0.58, 0.036, 0.048));
			col = mix(col, mix(vec3(0.98, 0.85, 0.50), vec3(1.0, 0.98, 0.92), f2 * 0.5), 1.0 - smoothstep(-0.004, 0.004, min(d1, d2)));
		}
		col = mix(col, vec3(0.99, 0.96, 0.92), fluffy_clouds(uv, 0.84, 5.2, f1));
	} else {
		// 7: Eternal Paradise - grand finale: prism halo + rainbow veil + tiered golden cloud citadel + waterfalls
		vec2 rc = (uv - vec2(0.5, 0.52)) * vec2(1.0, 1.50);
		float rr = length(rc);
		float band = smoothstep(0.35, 0.43, rr) * smoothstep(0.64, 0.52, rr);
		vec3 rcol = 0.62 + 0.38 * cos(clamp((rr - 0.35) / 0.28, 0.0, 1.0) * 5.2 + vec3(0.0, 2.0, 4.1));
		col = mix(col, rcol, band * 0.40 * step(uv.y, 0.55));
		vec2 gc = (uv - vec2(0.5, 0.22)) * vec2(1.0, 1.77);
		col += vec3(1.0, 0.91, 0.64) * exp(-abs(length(gc) - 0.20) * 34.0) * 0.88;
		for (int i = 0; i < 2; i++) {
			float ix = i == 0 ? 0.13 : 0.87;
			float tw = min(sd_rbox(uv - vec2(ix, 0.64), vec2(0.042, 0.20), 0.008), sd_spire(uv, ix, 0.44, 0.052, 0.16));
			col = mix(col, mix(vec3(0.97, 0.84, 0.48), vec3(1.0, 0.98, 0.92), f2 * 0.5), 1.0 - smoothstep(-0.004, 0.004, tw));
			float wf = (1.0 - smoothstep(0.01, 0.02, abs(uv.x - ix))) * step(0.72, uv.y);
			col = mix(col, vec3(0.96, 0.99, 1.0), wf * 0.82);
		}
		col = mix(col, vec3(0.99, 0.96, 0.92), fluffy_clouds(uv, 0.82, 6.4, f1));
	}

	for (int k = 0; k < 20; k++) {
		float fi = float(k);
		float fx = mod(fi, 2.0) < 0.5 ? 0.06 + hash21(vec2(fi, 2.2)) * 0.22 : 0.72 + hash21(vec2(fi, 5.4)) * 0.22;
		float fy = 0.12 + hash21(vec2(fi, 9.1 + float(scene_idx))) * 0.76;
		float d = length((uv - vec2(fx, fy)) * vec2(1.0, 1.77));
		col += vec3(1.0, 0.93, 0.72) * exp(-d * 90.0) * 0.82;
	}
	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
"""


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var theme_dir := ProjectSettings.globalize_path("res://assets/textures/themes")
	var prev_dir := theme_dir.path_join("previews")
	DirAccess.make_dir_recursive_absolute(prev_dir)

	var jobs := [
		{"id": "fire_ember_valley", "shader": SHADER_FIRE, "idx": 0},
		{"id": "fire_molten_caverns", "shader": SHADER_FIRE, "idx": 1},
		{"id": "fire_crimson_dunes", "shader": SHADER_FIRE, "idx": 2},
		{"id": "fire_phoenix_temple", "shader": SHADER_FIRE, "idx": 3},
		{"id": "fire_obsidian_fortress", "shader": SHADER_FIRE, "idx": 4},
		{"id": "fire_blazing_forest", "shader": SHADER_FIRE, "idx": 5},
		{"id": "fire_dragon_summit", "shader": SHADER_FIRE, "idx": 6},
		{"id": "fire_eternal_sun", "shader": SHADER_FIRE, "idx": 7},

		{"id": "ice_frost_valley", "shader": SHADER_ICE, "idx": 0},
		{"id": "ice_crystal_woods", "shader": SHADER_ICE, "idx": 1},
		{"id": "ice_frozen_falls", "shader": SHADER_ICE, "idx": 2},
		{"id": "ice_glacier_palace", "shader": SHADER_ICE, "idx": 3},
		{"id": "ice_aurora_lake", "shader": SHADER_ICE, "idx": 4},
		{"id": "ice_winter_bloom", "shader": SHADER_ICE, "idx": 5},
		{"id": "ice_frost_dragon", "shader": SHADER_ICE, "idx": 6},
		{"id": "ice_eternal_winter", "shader": SHADER_ICE, "idx": 7},

		{"id": "heaven_cloud_garden", "shader": SHADER_HEAVEN, "idx": 0},
		{"id": "heaven_golden_gates", "shader": SHADER_HEAVEN, "idx": 1},
		{"id": "heaven_floating_paradise", "shader": SHADER_HEAVEN, "idx": 2},
		{"id": "heaven_celestial_lotus", "shader": SHADER_HEAVEN, "idx": 3},
		{"id": "heaven_moon_palace", "shader": SHADER_HEAVEN, "idx": 4},
		{"id": "heaven_rainbow_sanctuary", "shader": SHADER_HEAVEN, "idx": 5},
		{"id": "heaven_divine_sanctuary", "shader": SHADER_HEAVEN, "idx": 6},
		{"id": "heaven_eternal_paradise", "shader": SHADER_HEAVEN, "idx": 7},
	]

	var sv := SubViewport.new()
	sv.size = Vector2i(720, 1280)
	sv.transparent_bg = false
	sv.disable_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)

	var rect := ColorRect.new()
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var mat := ShaderMaterial.new()
	rect.material = mat
	sv.add_child(rect)

	var shader_cache := {}
	for j in jobs:
		# Protect redesigned Fire & completed Ice Kingdom assets from the legacy fallback shader.
		var tid_guard: String = str(j["id"])
		if tid_guard.begins_with("fire_") or tid_guard in ["ice_frost_valley", "ice_crystal_woods", "ice_glacier_palace"]:
			continue
		var sh_src: String = str(j["shader"])
		if not shader_cache.has(sh_src):
			var sh := Shader.new()
			sh.code = sh_src
			shader_cache[sh_src] = sh
		mat.shader = shader_cache[sh_src] as Shader
		mat.set_shader_parameter("scene_idx", int(j["idx"]))
		for _i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := sv.get_texture().get_image()
		if img != null:
			var full_path := theme_dir.path_join("%s.png" % str(j["id"]))
			img.save_png(full_path)
			var prev := img.duplicate() as Image
			prev.resize(200, 310, Image.INTERPOLATE_LANCZOS)
			prev.save_png(prev_dir.path_join("%s.png" % str(j["id"])))
			print("BAKED_THEME ", j["id"])
	sv.queue_free()

	var ocean_map := {
		"ocean_coral_lagoon": "coral_lagoon.png",
		"ocean_lost_atlantis": "lost_atlantis.png",
		"ocean_jellyfish_forest": "jellyfish_forest.png",
		"ocean_treasure_bay": "treasure_bay.png",
		"ocean_pearl_cavern": "pearl_cavern.png",
		"ocean_midnight": "midnight_ocean.png",
	}
	for oid in ocean_map.keys():
		var src_p := theme_dir.path_join(str(ocean_map[oid]))
		if FileAccess.file_exists(src_p):
			var oimg := Image.load_from_file(src_p)
			if oimg != null:
				oimg.resize(200, 310, Image.INTERPOLATE_LANCZOS)
				oimg.save_png(prev_dir.path_join("%s.png" % str(oid)))
				print("PREVIEW_OCEAN ", oid)

	print("ELEMENTAL_THEMES_BAKED_OK")
	quit(0)
