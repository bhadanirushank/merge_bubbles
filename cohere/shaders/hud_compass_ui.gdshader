shader_type canvas_item;

// Premium Fantasy Gameplay HUD & Elemental Compass Navigation Shader
// GL Compatibility / OpenGL 3.3 mobile-safe (single-pass analytic SDF + beveled trim)
//   mode 0 = Dimensional Jewel HUD Frame (Moves, Level Plaque, Star/Coin Badges)
//   mode 1 = Animated Elemental Category Progress Meter (liquid sheen + completion flash)
//   mode 2 = Compact Translucent Kingdom Bottom Booster Toolbar
//   mode 3 = Adventure Map Elemental Compass Navigation Surface (translucent frosted obsidian + antique gold filigree)
//   mode 4 = Individual Kingdom Filter Tab / Booster Surface Plaque

uniform int mode = 0;
uniform float corner_norm = 0.28;
uniform vec2 rect_aspect = vec2(2.0, 1.0);
uniform float fill_pct = 0.0;
uniform float flash_boost = 0.0;
uniform float selected_glow = 0.0;
uniform vec4 base_top : source_color = vec4(0.06, 0.34, 0.46, 0.94);
uniform vec4 base_bot : source_color = vec4(0.03, 0.16, 0.26, 0.96);
uniform vec4 gold_rim : source_color = vec4(0.96, 0.80, 0.42, 1.0);
uniform vec4 elem_accent : source_color = vec4(0.28, 0.90, 0.84, 1.0);
uniform vec4 glow_col : source_color = vec4(0.22, 0.94, 0.72, 1.0);

float sd_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + vec2(r);
	return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 asp = vec2(max(rect_aspect.x, 0.6), max(rect_aspect.y, 0.5));
	vec2 p = (UV - vec2(0.5)) * asp;
	float half_w = 0.472 * asp.x;
	float half_h = 0.455 * asp.y;

	if (mode == 0) {
		// Dimensional Jewel HUD Frame
		float rad = min(half_h * clamp(corner_norm, 0.14, 0.96), half_w * 0.90);
		float d = sd_box(p, vec2(half_w, half_h), rad);
		float d_sh = sd_box(p - vec2(0.0, 0.045 * asp.y), vec2(half_w, half_h), rad);
		float mask = 1.0 - smoothstep(-0.012, 0.012, d);
		float sh = (1.0 - smoothstep(-0.02, 0.08, d_sh)) * 0.45 * (1.0 - mask);

		float v = clamp(0.5 - p.y / max(half_h * 2.0, 0.01), 0.0, 1.0);
		vec3 basin = mix(base_bot.rgb, base_top.rgb, v);
		// Soft top glass sheen arc
		float glass = smoothstep(0.58, 0.96, v) * smoothstep(-0.08, -0.025, d) * 0.22;
		basin += elem_accent.rgb * glass * 0.65 + vec3(1.0) * glass * 0.50;

		// Double beveled gold & inner elemental highlight rim
		float outer_gold = smoothstep(-0.055, -0.030, d) * (1.0 - smoothstep(-0.004, 0.012, d));
		float rim_l = clamp(0.58 - p.y * 0.95 + p.x * 0.22, 0.16, 1.0);
		vec3 metal = mix(gold_rim.rgb * 0.50, mix(gold_rim.rgb, vec3(1.0, 0.97, 0.86), 0.52), rim_l);
		float inner_hair = smoothstep(0.014, 0.0, abs(d + 0.048)) * 0.48;

		vec3 rgb = mix(basin, metal, outer_gold) + elem_accent.rgb * inner_hair + glow_col.rgb * flash_boost * 0.45;
		float a = mix(sh, base_bot.a, mask);
		COLOR = vec4(rgb, clamp(a, 0.0, 0.98));

	} else if (mode == 1) {
		// Animated Elemental Category Progress Meter Fill
		float rad = half_h * 0.90;
		float d = sd_box(p, vec2(half_w, half_h), rad);
		float mask = 1.0 - smoothstep(-0.012, 0.012, d);
		float v = clamp(0.5 - p.y / max(half_h * 2.0, 0.01), 0.0, 1.0);

		vec3 energy = mix(base_bot.rgb, base_top.rgb, clamp(v * 0.85 + UV.x * 0.22, 0.0, 1.0));
		// Traveling liquid sheen wave across filled portion
		float wave = exp(-pow(fract(UV.x * 0.85 - TIME * 0.42) - 0.5, 2.0) * 18.0) * 0.16;
		float spec_top = smoothstep(0.60, 0.96, v) * 0.22;
		// Luminous right leading edge tip
		float tip = smoothstep(0.14, 0.0, abs(UV.x - 0.92)) * 0.24;
		vec3 final_c = energy + elem_accent.rgb * (wave + tip) + vec3(1.0, 0.96, 0.86) * (spec_top + flash_boost * 0.42);
		COLOR = vec4(final_c, mask * 0.97);

	} else if (mode == 2) {
		// Compact Kingdom-Themed Bottom Booster Toolbar (flush bottom + sides, beveled rounded top lip)
		float top_curve = 0.14 * asp.y;
		float rad = min(top_curve, 0.42);
		float d_top = sd_box(p - vec2(0.0, 0.08 * asp.y), vec2(asp.x * 0.505, 0.56 * asp.y), rad);
		float mask = 1.0 - smoothstep(-0.010, 0.010, d_top);
		// Subtle radial focus behind the 4 controls
		float center_lift = exp(-dot(p * vec2(0.65, 1.4), p * vec2(0.65, 1.4)) * 1.8) * 0.14;
		float v = clamp(1.0 - UV.y, 0.0, 1.0);
		vec3 bg = mix(base_bot.rgb, base_top.rgb, clamp(v * 0.78 + center_lift, 0.0, 1.0));
		// Sculpted brushed gold top trim border + subtle inner highlight
		float trim = smoothstep(-0.042, -0.022, d_top) * (1.0 - smoothstep(-0.002, 0.012, d_top));
		float hair = smoothstep(0.014, 0.0, abs(d_top + 0.038)) * 0.40;
		float gl = 0.65 + 0.35 * sin(p.x * 2.2);
		vec3 trim_c = mix(gold_rim.rgb * 0.65, mix(gold_rim.rgb, vec3(1.0, 0.97, 0.85), 0.45), gl);
		vec3 col = mix(bg, trim_c, trim) + elem_accent.rgb * hair;
		COLOR = vec4(col, mask * base_top.a);

	} else if (mode == 3) {
		// Elemental Compass Navigation Panel (sleek translucent glass + antique gold filigree)
		float rad = min(half_h * 0.28, half_w * 0.12);
		float d = sd_box(p, vec2(half_w, half_h), rad);
		float d_sh = sd_box(p - vec2(0.0, 0.055 * asp.y), vec2(half_w, half_h), rad);
		float mask = 1.0 - smoothstep(-0.012, 0.012, d);
		float sh = (1.0 - smoothstep(-0.02, 0.095, d_sh)) * 0.48 * (1.0 - mask);

		float v = clamp(1.0 - UV.y, 0.0, 1.0);
		vec3 glass_bg = mix(base_bot.rgb, base_top.rgb, v * 0.72);
		// Subtle diagonal ambient frost sheen
		float sheen = smoothstep(0.65, 1.0, v) * 0.12;
		glass_bg += elem_accent.rgb * sheen;

		// Fine double antique gold filigree border + top horizontal divider hint
		float rim = smoothstep(-0.046, -0.024, d) * (1.0 - smoothstep(-0.002, 0.012, d));
		float rim_hi = 0.55 + 0.45 * clamp(0.6 - UV.y * 0.65 + (0.5 - abs(UV.x - 0.5)) * 0.4, 0.0, 1.0);
		vec3 gold_c = mix(gold_rim.rgb * 0.52, mix(gold_rim.rgb, vec3(1.0, 0.97, 0.84), 0.48), rim_hi);
		float inner_edge = smoothstep(0.012, 0.0, abs(d + 0.045)) * 0.38;

		vec3 rgb = mix(glass_bg, gold_c, rim) + elem_accent.rgb * inner_edge;
		float a = mix(sh, mix(base_bot.a, 0.96, rim), mask);
		COLOR = vec4(rgb, clamp(a, 0.0, 0.98));

	} else {
		// Mode 4: Individual Kingdom Elemental Tab / Booster Medallion Plate
		float rad = min(half_h * clamp(corner_norm, 0.18, 0.92), half_w * 0.65);
		float d = sd_box(p, vec2(half_w, half_h), rad);
		float d_sh = sd_box(p - vec2(0.0, 0.05 * asp.y), vec2(half_w, half_h), rad);
		float mask = 1.0 - smoothstep(-0.012, 0.012, d);
		float sh = (1.0 - smoothstep(-0.02, 0.08, d_sh)) * 0.42 * (1.0 - mask);

		float v = clamp(1.0 - UV.y, 0.0, 1.0);
		vec3 core = mix(base_bot.rgb, base_top.rgb, v);
		float rad_aura = exp(-dot(p * vec2(0.75, 1.2), p * vec2(0.75, 1.2)) * 2.2);
		core += glow_col.rgb * rad_aura * selected_glow * 0.34;
		float top_spec = smoothstep(0.62, 0.95, v) * smoothstep(-0.08, -0.025, d) * (0.14 + 0.18 * selected_glow);
		core += vec3(1.0) * top_spec;

		float rim_thick = mix(0.042, 0.062, selected_glow);
		float rim = smoothstep(-rim_thick, -rim_thick * 0.45, d) * (1.0 - smoothstep(-0.002, 0.012, d));
		vec3 rim_c = mix(gold_rim.rgb * 0.68, mix(gold_rim.rgb, vec3(1.0, 0.98, 0.88), 0.50), clamp(0.55 + v * 0.35 + selected_glow * 0.25, 0.0, 1.0));
		float inner_gl = smoothstep(0.012, 0.0, abs(d + rim_thick)) * (0.24 + 0.48 * selected_glow);

		vec3 rgb = mix(core, rim_c, rim) + elem_accent.rgb * inner_gl;
		float a = mix(sh, mix(base_bot.a, 0.98, rim), mask);
		COLOR = vec4(rgb, clamp(a, 0.0, 0.99));
	}
}
