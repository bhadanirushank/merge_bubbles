shader_type canvas_item;

// Realistic 3D Rounded Ice Block Shader (OpenGL 3.3 GL Compatibility):
// Activated strictly inside Frost Valley (`ice_frost_valley`) prototype, featuring:
// - Softly beveled rounded-square solid ice geometry inside existing collision bounds
// - 8 natural mineral ice color variations (Glacier Blue .. Golden Frost)
// - 4 distinct merge stages (Stage 1 Normal -> Stage 2 Fused -> Stage 3 Charged -> Stage 4 Royal)
// - Calm high-contrast front reading surface for sharp white word typography
// - Solid ice impact compression (never rubbery/jelly), crack illumination, & red edge rejection

uniform sampler2D ice_albedo : filter_linear, repeat_disable;
uniform sampler2D ice_royal_albedo : filter_linear, repeat_disable;
uniform sampler2D ice_relief : filter_linear, repeat_disable;

uniform int kingdom_id = 2;
uniform int ice_variant = 0; // 0..7 natural ice palettes
uniform float drag_alpha = 1.0;
uniform float select_glow = 0.0;
uniform float hint_pulse = 0.0;
uniform float stack_pink = 0.0;
uniform float stack_green = 0.0;
uniform float category_cyan = 0.0;
uniform float error_flash = 0.0;
uniform float frozen_amount = 0.0;
uniform float locked_amount = 0.0;
uniform float hero_clarity = 0.0;
uniform float ember_boost = 0.0;

uniform vec2 squash = vec2(1.0, 1.0);
uniform vec2 impact_axis = vec2(0.0, 1.0);
uniform float impact_strain = 0.0;
uniform float wobble_phase = 0.0;

uniform float merge_surge = 0.0;
uniform float shatter_progress = 0.0;

float sd_rounded_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void get_ice_palette(int vid, out vec3 core_c, out vec3 edge_c, out vec3 rim_c) {
	if (vid == 1) {
		// Frozen Cyan
		core_c = vec3(0.085, 0.295, 0.360);
		edge_c = vec3(0.320, 0.770, 0.840);
		rim_c  = vec3(0.840, 0.985, 1.000);
	} else if (vid == 2) {
		// Arctic White
		core_c = vec3(0.180, 0.255, 0.340);
		edge_c = vec3(0.660, 0.790, 0.890);
		rim_c  = vec3(0.960, 0.990, 1.000);
	} else if (vid == 3) {
		// Lavender Frost
		core_c = vec3(0.205, 0.175, 0.365);
		edge_c = vec3(0.560, 0.510, 0.840);
		rim_c  = vec3(0.920, 0.900, 1.000);
	} else if (vid == 4) {
		// Frozen Mint
		core_c = vec3(0.090, 0.290, 0.255);
		edge_c = vec3(0.390, 0.785, 0.695);
		rim_c  = vec3(0.860, 1.000, 0.955);
	} else if (vid == 5) {
		// Rose Quartz Ice
		core_c = vec3(0.305, 0.165, 0.245);
		edge_c = vec3(0.795, 0.515, 0.660);
		rim_c  = vec3(1.000, 0.910, 0.955);
	} else if (vid == 6) {
		// Sapphire Blue
		core_c = vec3(0.075, 0.175, 0.395);
		edge_c = vec3(0.295, 0.545, 0.875);
		rim_c  = vec3(0.830, 0.925, 1.000);
	} else if (vid == 7) {
		// Golden Frost
		core_c = vec3(0.295, 0.245, 0.135);
		edge_c = vec3(0.805, 0.695, 0.420);
		rim_c  = vec3(1.000, 0.955, 0.830);
	} else {
		// 0: Glacier Blue
		core_c = vec3(0.095, 0.245, 0.400);
		edge_c = vec3(0.395, 0.715, 0.915);
		rim_c  = vec3(0.875, 0.965, 1.000);
	}
}

void fragment() {
	vec2 centered = (UV - vec2(0.5)) * 2.48;

	// Solid crystalline ice compression (24% of glass strain so solid ice never feels rubbery)
	vec2 ax = length(impact_axis) > 0.001 ? normalize(impact_axis) : vec2(0.0, 1.0);
	vec2 tang = vec2(-ax.y, ax.x);
	float n_comp = dot(centered, ax);
	float t_comp = dot(centered, tang);
	float ice_strain = impact_strain * 0.24;
	float n_scale = max(1.0 - ice_strain, 0.90);
	float t_scale = 1.0 / sqrt(n_scale);
	vec2 imp_uv = ax * (n_comp / n_scale) + tang * (t_comp / t_scale);

	vec2 ice_squash = mix(vec2(1.0), squash, 0.24);
	vec2 uv_s = imp_uv / max(ice_squash, vec2(0.90, 0.90));

	// Rounded square distance field aligned cleanly to physical collider
	float d_box = sd_rounded_box(uv_s, vec2(0.84, 0.84), 0.28);
	float body_mask = 1.0 - smoothstep(-0.016, 0.018, d_box);
	float shadow_d = sd_rounded_box(uv_s - vec2(0.0, 0.075), vec2(0.86, 0.86), 0.29);
	float shadow_mask = (1.0 - smoothstep(-0.04, 0.12, shadow_d)) * 0.34;

	if (body_mask <= 0.002 && shadow_mask <= 0.002) {
		COLOR = vec4(0.0);
	} else {
		vec2 tex_uv = clamp(uv_s / 2.48 + vec2(0.5), vec2(0.01), vec2(0.99));

		float st2 = clamp(stack_pink, 0.0, 1.0);
		float st3 = clamp(stack_green, 0.0, 1.0);
		float st4 = clamp(category_cyan, 0.0, 1.0);

		vec3 base_tex = texture(ice_albedo, tex_uv).rgb;
		vec3 royal_tex = texture(ice_royal_albedo, tex_uv).rgb;
		vec3 rel = texture(ice_relief, tex_uv).rgb;
		float h_val = rel.r;
		float frost_edge = rel.g;
		float crystal_vein = rel.b;

		// Deterministic per-block 8-variant natural ice palette
		vec3 v_core;
		vec3 v_edge;
		vec3 v_rim;
		get_ice_palette(ice_variant, v_core, v_edge, v_rim);

		// Compute surface bump gradient for crisp specular refraction & corner catchlights
		float eps = 0.006;
		float h_dx = texture(ice_relief, clamp(tex_uv + vec2(eps, 0.0), 0.01, 0.99)).r - h_val;
		float h_dy = texture(ice_relief, clamp(tex_uv + vec2(0.0, eps), 0.01, 0.99)).r - h_val;
		vec3 prism_n = normalize(vec3(uv_s.x * 0.42 - h_dx * 2.8, uv_s.y * 0.42 - h_dy * 2.8, 0.84));
		float fresnel = pow(clamp(1.0 - prism_n.z, 0.0, 1.0), 1.85);

		// Combine baked translucent 3D shading with the block's natural ice color variation
		vec3 ice_surf = mix(base_tex, royal_tex, st4);
		float lum = dot(ice_surf, vec3(0.299, 0.587, 0.114));
		vec3 tinted_ice = mix(v_core, v_edge, clamp(lum * 1.12 - 0.18, 0.0, 1.0));
		tinted_ice = mix(tinted_ice, v_rim, smoothstep(0.68, 0.96, lum) * 0.68);

		// Thick crystalline edge thickness & translucent inner depth
		float edge_band = smoothstep(-0.26, -0.02, d_box);
		float center_calm = smoothstep(-0.22, -0.62, d_box);
		vec3 col = mix(tinted_ice, v_core * 0.82, center_calm * 0.38);
		col = mix(col, mix(v_edge, v_rim, 0.52), edge_band * 0.52);

		// Crystalline specular glints & subtle animated light sweep across beveled surface
		vec3 l_key = normalize(vec3(-0.50, -0.62, 0.65));
		float spec = pow(max(dot(prism_n, normalize(l_key + vec3(0.0, 0.0, 1.0))), 0.0), 44.0);
		float sheen = smoothstep(0.32, 0.0, abs((uv_s.x - uv_s.y * 0.65) - sin(TIME * 1.2 + wobble_phase * 0.4) * 0.85));
		col += v_rim * (spec * 0.42 + sheen * (0.06 + 0.06 * st3 + 0.09 * st4));

		// Stage 2 (Fused): additional internal ice crystals + crisp freezing surge
		// Stage 3 (Charged): stronger crystalline reflections + internal frost formations
		// Stage 4 (Royal): illuminated crystal lattice + progressive shatter cracks
		float crystal_vis = clamp(
			crystal_vein * (0.14 + 0.36 * st2 + 0.58 * st3 + 0.72 * st4) +
			merge_surge * 0.45 * crystal_vein,
			0.0, 1.0
		);
		float text_safe = 1.0 - center_calm * (0.70 - 0.18 * st4);
		vec3 stage_crystal_col = mix(v_rim, vec3(0.84, 0.98, 1.0), 0.55);
		stage_crystal_col = mix(stage_crystal_col, vec3(0.95, 0.84, 1.0), st2 * 0.35);
		stage_crystal_col = mix(stage_crystal_col, vec3(0.68, 1.00, 0.92), st3 * 0.48);
		stage_crystal_col = mix(stage_crystal_col, vec3(0.92, 0.99, 1.00), st4);

		col = mix(col, stage_crystal_col, crystal_vis * text_safe * 0.64);
		col += stage_crystal_col * crystal_vis * (0.12 * st2 + 0.22 * st3 + 0.36 * st4 + 0.45 * merge_surge) * text_safe;

		// Corner frost accumulation crispness
		float corner_mask = smoothstep(-0.32, -0.02, d_box) * smoothstep(0.35, 0.85, frost_edge);
		col = mix(col, vec3(0.94, 0.985, 1.0), corner_mask * (0.34 + 0.14 * st3 + 0.20 * st4));

		// Stage 4 Royal Ice crack spread & bright internal fissure illumination before shatter
		if (st4 > 0.02 || shatter_progress > 0.01) {
			float crack_spread = clamp(st4 * 0.45 + shatter_progress * 1.15, 0.0, 1.0);
			float crack_mask = smoothstep(0.56 - crack_spread * 0.32, 0.92, crystal_vein) * crack_spread;
			float crack_pulse = 0.75 + 0.25 * sin(TIME * 6.0);
			col = mix(col, vec3(0.95, 0.995, 1.0), crack_mask * 0.75 * text_safe);
			col += vec3(0.75, 0.97, 1.0) * crack_mask * (0.42 + 0.58 * shatter_progress) * crack_pulse * text_safe;
		}

		// Locked & Frozen modifier compatibility
		if (locked_amount > 0.01) {
			col = mix(col, vec3(0.24, 0.32, 0.42), locked_amount * 0.62);
		}
		if (frozen_amount > 0.01) {
			float f_vein = 0.5 + 0.5 * sin(uv_s.x * 16.0 + uv_s.y * 12.0);
			col = mix(col, vec3(0.68, 0.93, 1.0) + f_vein * 0.08, frozen_amount * 0.55);
		}

		// Selection, lightbulb hint pulse, merge freezing surge & red invalid-merge edge flash
		float sel_halo = clamp(select_glow + hint_pulse * (0.50 + 0.50 * sin(TIME * 7.5)) + merge_surge * 0.90, 0.0, 1.0);
		col += v_rim * sel_halo * (0.34 * fresnel + 0.22 * edge_band + 0.10);
		if (error_flash > 0.01) {
			vec3 red_edge = vec3(1.0, 0.18, 0.22);
			col = mix(col, red_edge, error_flash * (0.32 + 0.62 * edge_band + 0.38 * fresnel));
		}

		// Crisp dark-sapphire outer contour so translucent ice blocks read clearly over snowy Frost Valley
		float outer_contour = smoothstep(-0.045, -0.004, d_box);
		col = mix(col, v_core * 0.55, outer_contour * 0.42);

		vec3 final_col = mix(vec3(0.05, 0.14, 0.24), col, body_mask);
		float alpha = max(body_mask * drag_alpha, shadow_mask * drag_alpha * (1.0 - body_mask));
		COLOR = vec4(clamp(final_col, 0.0, 1.0), clamp(alpha, 0.0, 1.0));
	}
}
