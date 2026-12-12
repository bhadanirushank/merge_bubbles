shader_type canvas_item;

// Realistic Rounded Volcanic Basalt Molten Stone Shader (OpenGL 3.3 GL Compatibility):
// Replaces transparent orbs strictly inside Ember Valley (`fire_ember_valley`) while preserving
// identical BubbleEntity physical footprints, word label hierarchy, and all 4 merge stages.

uniform sampler2D basalt_albedo : filter_linear, repeat_disable;
uniform sampler2D basalt_relief : filter_linear, repeat_disable; // R=height, G=primary rim fissures, B=secondary inner fissures

uniform int kingdom_id = 1;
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
uniform float ember_boost = 1.0;

uniform vec2 squash = vec2(1.0, 1.0);
uniform vec2 impact_axis = vec2(0.0, 1.0);
uniform float impact_strain = 0.0;
uniform float wobble_phase = 0.0;

// Stone-specific animation uniforms
uniform float merge_surge = 0.0;
uniform float shatter_progress = 0.0;

void fragment() {
	vec2 centered = (UV - vec2(0.5)) * 2.48;

	// Solid rock magical-energy compression (36% of rubber glass strain so stone stays solid while reactive)
	vec2 ax = length(impact_axis) > 0.001 ? normalize(impact_axis) : vec2(0.0, 1.0);
	vec2 tang = vec2(-ax.y, ax.x);
	float n_comp = dot(centered, ax);
	float t_comp = dot(centered, tang);
	float rock_strain = impact_strain * 0.36;
	float n_scale = max(1.0 - rock_strain, 0.86);
	float t_scale = 1.0 / sqrt(n_scale);
	vec2 imp_uv = ax * (n_comp / n_scale) + tang * (t_comp / t_scale);

	vec2 rock_squash = mix(vec2(1.0), squash, 0.36);
	vec2 uv_s = imp_uv / max(rock_squash, vec2(0.86, 0.86));

	// Per-stone orientation derived stably from wobble_phase seed (only integer part of bubble_id)
	float id_ang = fract(sin(floor(wobble_phase) * 12.9898) * 78.233) * 6.283185;
	float cs = cos(id_ang);
	float sn = sin(id_ang);
	vec2 uv_rot = vec2(uv_s.x * cs - uv_s.y * sn, uv_s.x * sn + uv_s.y * cs);
	vec2 tex_uv = clamp(uv_rot * 0.48 + vec2(0.5), vec2(0.01), vec2(0.99));

	float r = length(uv_s);
	float ang = atan(uv_rot.y, uv_rot.x);

	vec3 alb = texture(basalt_albedo, tex_uv).rgb;
	vec3 rel = texture(basalt_relief, tex_uv).rgb;
	float height = rel.r;
	float crack_primary = rel.g;
	float crack_secondary = rel.b;

	// Organic slightly chipped rounded volcanic stone silhouette inside collision radius
	float chip_edge = 0.022 * sin(ang * 5.0 + id_ang) + 0.014 * cos(ang * 9.0 - id_ang * 1.3) + (height - 0.5) * 0.036;
	float r_rock = r - chip_edge;
	float body_mask = 1.0 - smoothstep(0.955, 0.995, r_rock);
	float shadow_mask = (1.0 - smoothstep(0.90, 1.15, length(uv_s - vec2(0.0, 0.08)))) * 0.38;

	if (body_mask <= 0.002 && shadow_mask <= 0.002) {
		COLOR = vec4(0.0);
	} else {
		// Compute local rock bump gradient for true 3D basalt facets
		float eps = 0.006;
		float h_dx = texture(basalt_relief, clamp(tex_uv + vec2(eps, 0.0), 0.01, 0.99)).r - height;
		float h_dy = texture(basalt_relief, clamp(tex_uv + vec2(0.0, eps), 0.01, 0.99)).r - height;
		vec3 dome_n = normalize(vec3(uv_s.x * 0.85, uv_s.y * 0.85, sqrt(max(1.0 - min(r * r * 0.72, 0.95), 0.05))));
		vec3 rock_n = normalize(dome_n + vec3(-h_dx * 3.8, -h_dy * 3.8, 0.0));

		// Directional lighting: warm caldera upper-left key + cool obsidian fill + molten bottom bounce
		vec3 l_key = normalize(vec3(-0.48, -0.62, 0.62));
		vec3 l_lava = normalize(vec3(0.15, 0.78, 0.25));
		float diff_key = max(dot(rock_n, l_key), 0.0);
		float diff_lava = max(dot(rock_n, l_lava), 0.0);
		float fresnel = pow(clamp(1.0 - rock_n.z, 0.0, 1.0), 2.1);

		// Stage blend weights (Stage 1 dormant -> Stage 2 awakened -> Stage 3 charged -> Stage 4 magma core)
		float st2 = clamp(stack_pink, 0.0, 1.0);
		float st3 = clamp(stack_green, 0.0, 1.0);
		float st4 = clamp(category_cyan, 0.0, 1.0);
		float glow_phase = 0.55 + 0.45 * sin(TIME * (1.8 + st3 * 1.4 + st4 * 2.2) + wobble_phase + r * 3.0);

		// Base rock shading + smooth calmer center reading pad (protects white typography cleanly)
		float center_calm = smoothstep(0.62, 0.16, r);
		vec3 lit_rock = alb * (0.48 + diff_key * 0.88 + height * 0.28);
		lit_rock += vec3(0.95, 0.40, 0.12) * diff_lava * (0.14 + 0.12 * st2 + 0.16 * st4);
		lit_rock = mix(lit_rock, vec3(0.13, 0.085, 0.085), center_calm * (0.36 - 0.14 * st4));

		// Multi-stage rim tint + molten crack network:
		// Stage 1: subtle orange fissures along outer rim
		// Stage 2: brighter glowing molten cracks + warm rose-amethyst crystal rim sheen
		// Stage 3: strong golden molten veins + emerald-gold alchemy energy rim
		// Stage 4: incandescent Magma Core glow surging radially + shatter crack bloom
		float active_fissure = clamp(
			crack_primary * (0.68 + 0.34 * st2 + 0.46 * st3 + 0.65 * st4) +
			crack_secondary * (0.12 + 0.48 * st2 + 0.78 * st3 + 1.05 * st4 + shatter_progress * 0.95 + merge_surge * 0.75),
			0.0, 1.35
		);

		float magma_scroll = sin(tex_uv.x * 18.0 + tex_uv.y * 14.0 - TIME * 2.4 + wobble_phase) * 0.5 + 0.5;
		vec3 fissure_col = mix(vec3(0.92, 0.28, 0.04), vec3(1.0, 0.72, 0.16), clamp(active_fissure * 0.65 + magma_scroll * 0.28, 0.0, 1.0));
		fissure_col = mix(fissure_col, vec3(1.0, 0.94, 0.66), smoothstep(0.72, 1.25, active_fissure + st4 * 0.35 + shatter_progress * 0.45));

		// Apply glowing molten lava along fissures while keeping central text pad calm & legible
		float fissure_lum = clamp(active_fissure * (0.58 + 0.32 * glow_phase + merge_surge * 0.55 + shatter_progress * 0.85), 0.0, 1.0);
		float text_pad_damp = mix(1.0 - center_calm * 0.72, 1.0 - center_calm * 0.54, st4);
		lit_rock = mix(lit_rock, fissure_col, fissure_lum * text_pad_damp);
		lit_rock += fissure_col * active_fissure * (0.18 + 0.20 * st3 + 0.38 * st4 + 0.35 * merge_surge) * text_pad_damp;

		// Stage-distinct rim illumination so 1/4, 2/4, 3/4, 4/4 remain immediately distinguishable
		vec3 stage_rim = vec3(1.0, 0.56, 0.20);
		stage_rim = mix(stage_rim, vec3(1.0, 0.44, 0.78), st2 * 0.85);
		stage_rim = mix(stage_rim, vec3(0.24, 0.96, 0.58), st3 * 0.88);
		stage_rim = mix(stage_rim, vec3(1.0, 0.86, 0.34), st4);

		float rim_amt = fresnel * (0.42 + 0.34 * st2 + 0.42 * st3 + 0.56 * st4 + 0.22 * glow_phase * (st3 + st4));
		lit_rock += stage_rim * rim_amt;

		// Stage 4 Magma Core outer glow + Shatter pre-burst crack spread
		if (st4 > 0.01) {
			float core_warmth = smoothstep(0.25, 0.92, r) * st4;
			lit_rock = mix(lit_rock, vec3(0.32, 0.11, 0.05) + fissure_col * 0.38, core_warmth * 0.34);
		}
		if (shatter_progress > 0.01) {
			lit_rock += vec3(1.0, 0.78, 0.30) * shatter_progress * (0.35 + 0.65 * crack_secondary);
		}

		// Frozen / Locked special gameplay states cleanly preserved
		if (locked_amount > 0.01) {
			lit_rock = mix(lit_rock, vec3(0.24, 0.30, 0.36), locked_amount * 0.65);
		}
		if (frozen_amount > 0.01) {
			float frost = 0.5 + 0.5 * sin(uv_s.x * 16.0 + uv_s.y * 12.0);
			lit_rock = mix(lit_rock, vec3(0.42, 0.84, 0.96) + frost * 0.10, frozen_amount * 0.66);
		}

		// Interaction highlights: selection glow, lightbulb hint pulse, invalid red scorch flash, and merge surge
		float sel_halo = clamp(select_glow + hint_pulse * (0.50 + 0.50 * sin(TIME * 7.5)) + merge_surge * 0.85, 0.0, 1.0);
		lit_rock += vec3(1.0, 0.74, 0.28) * sel_halo * (0.28 * fresnel + 0.16 * crack_primary + 0.08);
		if (error_flash > 0.01) {
			vec3 red_scorch = vec3(1.0, 0.14, 0.06);
			lit_rock = mix(lit_rock, red_scorch, error_flash * (0.42 + 0.45 * crack_primary + 0.30 * fresnel));
		}

		// Subtle crisp dark rock bevel contour along outer chipped edge
		float outer_bevel = smoothstep(0.90, 0.97, r_rock);
		lit_rock = mix(lit_rock, vec3(0.08, 0.04, 0.04), outer_bevel * 0.42);

		// Shadow & final alpha composite
		vec3 final_col = mix(vec3(0.05, 0.02, 0.02), lit_rock, body_mask);
		float alpha = max(body_mask * drag_alpha, shadow_mask * drag_alpha * (1.0 - body_mask));
		COLOR = vec4(clamp(final_col, 0.0, 1.0), clamp(alpha, 0.0, 1.0));
	}
}
