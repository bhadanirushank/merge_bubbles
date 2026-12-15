shader_type canvas_item;

// Continuous Physical Elemental Adventure Pathway Shader (OpenGL 3.3 GL Compatibility):
// Renders seamless winding physical stone/sand/magma/ice/marble ribbons from subdivided triangle strips.
// Expects COLOR vertex attributes:
//   COLOR.r = kingdom index / 3.0 (0=Ocean, 0.33=Fire, 0.67=Ice, 1.0=Heaven)
//   COLOR.g = unlocked (0.0..1.0)
//   COLOR.b = completed (0.0..1.0)
// Expects UV:
//   UV.x = cross-section 0.0 (left edge) .. 1.0 (right edge)
//   UV.y = continuous path distance in world units (tiled)

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.12);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void eval_kingdom_road(int kd, vec2 uv_p, float dist_edge, float curb_band, float w_n, float fine_n, float unlocked, float completed, out vec3 col_out, out vec3 curb_out) {
	if (kd == 0) {
		// OCEAN: Warm coral-sand walkway with cobblestone edges & pearlescent beads
		float caustic = pow(0.5 + 0.5 * sin(uv_p.y * 4.2 + uv_p.x * 5.8 - TIME * 1.3 + w_n * 3.0), 4.0);
		vec3 sand_base = mix(vec3(0.54, 0.68, 0.65), vec3(0.76, 0.72, 0.56), fine_n * 0.55 + (1.0 - dist_edge) * 0.45);
		sand_base += vec3(0.16, 0.62, 0.60) * caustic * (0.08 + 0.10 * completed);
		float stone_row = smoothstep(0.10, 0.28, abs(fract(uv_p.y * 0.65) - 0.5)) * (1.0 - smoothstep(0.32, 0.52, dist_edge));
		col_out = mix(sand_base * 0.86, sand_base, stone_row);
		curb_out = mix(vec3(0.24, 0.50, 0.52), vec3(0.62, 0.78, 0.76), w_n);
		float p_cell = fract(uv_p.y * 0.9 + (uv_p.x > 0.5 ? 0.35 : 0.0));
		float p_dot = 1.0 - smoothstep(0.06, 0.14, length(vec2((dist_edge - 0.62) * 1.6, p_cell - 0.5)));
		curb_out = mix(curb_out, vec3(0.96, 0.94, 0.90), p_dot * 0.78);
	} else if (kd == 1) {
		// FIRE: Volcanic basalt flagstones with glowing magma seams & warm ember trim
		float block = vnoise(vec2(uv_p.x * 8.0, floor(uv_p.y * 1.6)));
		float seam = 1.0 - smoothstep(0.02, 0.11, abs(fract(uv_p.y * 1.6) - 0.5));
		vec3 basalt = mix(vec3(0.22, 0.14, 0.15), vec3(0.36, 0.22, 0.19), fine_n * 0.6 + block * 0.4);
		float lava_pulse = 0.65 + 0.35 * sin(TIME * 2.2 + uv_p.y * 2.0);
		vec3 magma = vec3(1.0, 0.48, 0.12) * (0.55 + 0.45 * unlocked) * lava_pulse;
		col_out = mix(basalt, magma, seam * (0.34 + 0.45 * completed));
		curb_out = mix(vec3(0.28, 0.15, 0.14), vec3(0.95, 0.46, 0.14), curb_band * 0.55);
	} else if (kd == 2) {
		// ICE: Packed crystalline snow-brick bridge with frosted cyan edges
		vec3 snow = mix(vec3(0.56, 0.76, 0.88), vec3(0.84, 0.94, 0.99), fine_n * 0.5 + (1.0 - dist_edge) * 0.5);
		float seam = 1.0 - smoothstep(0.02, 0.09, abs(fract(uv_p.y * 1.5) - 0.5));
		col_out = mix(snow, vec3(0.36, 0.74, 0.92), seam * 0.35);
		float glint = pow(max(0.0, sin(uv_p.y * 7.0 + uv_p.x * 9.0 + TIME * 1.6)), 6.0);
		col_out += vec3(0.75, 0.95, 1.0) * glint * 0.20;
		curb_out = mix(vec3(0.32, 0.62, 0.82), vec3(0.76, 0.94, 1.0), w_n);
	} else {
		// HEAVEN: Celestial white marble slab walkway lined with polished golden filigree borders
		vec3 marble = mix(vec3(0.74, 0.71, 0.82), vec3(0.90, 0.88, 0.86), fine_n * 0.5 + (1.0 - dist_edge) * 0.5);
		float runner = smoothstep(0.18, 0.30, dist_edge);
		col_out = mix(mix(vec3(0.92, 0.78, 0.46), marble, 0.55), marble, runner);
		float shimmer = 0.5 + 0.5 * sin(uv_p.y * 3.0 - TIME * 1.8);
		curb_out = mix(vec3(0.78, 0.58, 0.22), vec3(0.98, 0.86, 0.48), shimmer * 0.6 + w_n * 0.4);
	}
}

void fragment() {
	int packed = clamp(int(floor(COLOR.r * 16.0)), 0, 15);
	int ka = packed / 4;
	int kb = packed - ka * 4;
	float cross_t = clamp(COLOR.a, 0.0, 1.0);
	float unlocked = clamp(COLOR.g, 0.0, 1.0);
	float completed = clamp(COLOR.b, 0.0, 1.0);

	float cx = UV.x - 0.5;
	float dist_edge = abs(cx) * 2.0; // 0 center .. 1 outer margin
	float w_n = vnoise(vec2(UV.x * 6.0, UV.y * 2.2));
	float fine_n = vnoise(vec2(UV.x * 18.0, UV.y * 8.0));

	// Organic slightly wavy edge silhouette + soft ambient ground drop shadow
	float wobble = (w_n - 0.5) * 0.09;
	float path_mask = 1.0 - smoothstep(0.68, 0.78, dist_edge + wobble);
	float curb_band = smoothstep(0.48, 0.62, dist_edge + wobble) * path_mask;
	float shadow_band = (1.0 - smoothstep(0.68, 0.98, dist_edge + wobble)) * (1.0 - path_mask) * 0.42;

	if (path_mask <= 0.002 && shadow_band <= 0.002) {
		COLOR = vec4(0.0);
	} else {
		vec3 col_a = vec3(0.5);
		vec3 curb_a = vec3(0.4);
		eval_kingdom_road(ka, UV, dist_edge, curb_band, w_n, fine_n, unlocked, completed, col_a, curb_a);
		vec3 col = col_a;
		vec3 curb_col = curb_a;
		if (kb != ka) {
			vec3 col_b = vec3(0.5);
			vec3 curb_b = vec3(0.4);
			eval_kingdom_road(kb, UV, dist_edge, curb_band, w_n, fine_n, unlocked, completed, col_b, curb_b);
			float m = smoothstep(0.14, 0.86, cross_t + (fine_n - 0.5) * 0.14);
			col = mix(col_a, col_b, m);
			curb_col = mix(curb_a, curb_b, m);
			float portal_gleam = pow(sin(clamp(cross_t, 0.0, 1.0) * 3.14159), 2.5);
			col += vec3(0.28, 0.24, 0.14) * portal_gleam * (0.4 + 0.6 * unlocked);
		}

		vec3 surf = mix(col, curb_col, curb_band);

		// Gentle enchanted progress glow along completed & unlocked stretches without washing out
		if (completed > 0.5) {
			float flow = pow(0.5 + 0.5 * sin(UV.y * 1.4 - TIME * 2.1), 6.0);
			surf += vec3(0.09, 0.13, 0.11) * flow * (1.0 - dist_edge * 0.6);
		} else if (unlocked < 0.5) {
			float lum = dot(surf, vec3(0.299, 0.587, 0.114));
			surf = mix(vec3(lum) * 0.44, surf * 0.52, 0.40);
		}

		vec3 final_col = mix(vec3(0.03, 0.06, 0.10), surf, path_mask);
		float alpha = max(path_mask * mix(0.76, 0.94, unlocked), shadow_band * (1.0 - path_mask));
		COLOR = vec4(clamp(final_col, 0.0, 1.0), clamp(alpha, 0.0, 1.0));
	}
}
