shader_type canvas_item;

// Realistic Iridescent Ocean Pearl Shader (OpenGL 3.3 GL Compatibility):
// Activated strictly inside Coral Lagoon (`ocean_coral_lagoon`), preserving identical
// BubbleEntity circular collision footprints, soft pearl elasticity, word label hierarchy,
// Chain Lock overlay clearance, and all 4 category merge stages (Royal Rose-Champagne Pearl at Stage 4).

uniform sampler2D pearl_albedo : filter_linear, repeat_disable;
uniform sampler2D royal_pearl_albedo : filter_linear, repeat_disable;
uniform sampler2D pearl_relief : filter_linear, repeat_disable;

uniform int kingdom_id = 0;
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

// Pearl-specific fusion & crack shatter uniforms
uniform float merge_surge = 0.0;
uniform float shatter_progress = 0.0;

void fragment() {
	vec2 centered = (UV - vec2(0.5)) * 2.48;

	// Resilient pearl elastic squash & stretch (52% of rubber glass strain: solid nacre shell feel)
	vec2 ax = length(impact_axis) > 0.001 ? normalize(impact_axis) : vec2(0.0, 1.0);
	vec2 tang = vec2(-ax.y, ax.x);
	float n_comp = dot(centered, ax);
	float t_comp = dot(centered, tang);
	float pearl_strain = impact_strain * 0.52;
	float n_scale = max(1.0 - pearl_strain, 0.84);
	float t_scale = 1.0 / sqrt(n_scale);
	vec2 imp_uv = ax * (n_comp / n_scale) + tang * (t_comp / t_scale);

	vec2 pearl_squash = mix(vec2(1.0), squash, 0.52);
	vec2 uv_s = imp_uv / max(pearl_squash, vec2(0.84, 0.84));
	float r = length(uv_s);

	// Exact circular pearl silhouette inside collision radius + soft underwater shadow cushion
	float body_mask = 1.0 - smoothstep(0.962, 0.996, r);
	float shadow_mask = (1.0 - smoothstep(0.88, 1.14, length(uv_s - vec2(0.0, 0.08)))) * 0.30;

	if (body_mask <= 0.002 && shadow_mask <= 0.002) {
		COLOR = vec4(0.0);
	} else {
		// Stable per-pearl relief orientation while keeping spherical top-left specular fixed
		float id_ang = fract(sin(floor(wobble_phase) * 19.371) * 43.17) * 6.283185;
		float cs = cos(id_ang);
		float sn = sin(id_ang);
		vec2 uv_rot = vec2(uv_s.x * cs - uv_s.y * sn, uv_s.x * sn + uv_s.y * cs);
		// Keep radial sample cleanly inside 0.455 to avoid outer vignette corners of baked spheres
		vec2 sphere_uv = clamp(uv_s * 0.455 + vec2(0.5), vec2(0.04), vec2(0.96));
		vec2 relief_uv = clamp(uv_rot * 0.44 + vec2(0.5), vec2(0.02), vec2(0.98));

		float st2 = clamp(stack_pink, 0.0, 1.0);
		float st3 = clamp(stack_green, 0.0, 1.0);
		float st4 = clamp(category_cyan, 0.0, 1.0);

		vec3 aqua_p = texture(pearl_albedo, sphere_uv).rgb;
		vec3 royal_p = texture(royal_pearl_albedo, sphere_uv).rgb;
		float relief_h = texture(pearl_relief, relief_uv).r;
		vec3 base_pearl = mix(aqua_p, royal_p, st4);

		// Compute subtle spherical normal + mother-of-pearl swirl relief bump
		float eps = 0.007;
		float h_dx = texture(pearl_relief, clamp(relief_uv + vec2(eps, 0.0), 0.02, 0.98)).r - relief_h;
		float h_dy = texture(pearl_relief, clamp(relief_uv + vec2(0.0, eps), 0.02, 0.98)).r - relief_h;
		vec3 dome_n = normalize(vec3(uv_s.x * 0.92, uv_s.y * 0.92, sqrt(max(1.0 - min(r * r * 0.82, 0.96), 0.04))));
		vec3 pearl_n = normalize(dome_n + vec3(-h_dx * 2.1, -h_dy * 2.1, 0.0));

		float fresnel = pow(clamp(1.0 - pearl_n.z, 0.0, 1.0), 2.0);
		float drift = TIME * (1.25 + st3 * 0.65 + st4 * 0.95) + wobble_phase * 0.7;

		// Thin-film iridescent nacre rainbow shimmer sweeping smoothly around the pearl curvature
		float film_phase = r * 5.2 + uv_s.x * 2.1 - uv_s.y * 1.8 - drift * 0.85 + (relief_h - 0.5) * 2.4;
		vec3 iridescence = vec3(
			0.5 + 0.5 * sin(film_phase),
			0.5 + 0.5 * sin(film_phase + 2.094),
			0.5 + 0.5 * sin(film_phase + 4.188)
		);

		// Sunlit upper-left specular highlight + cool lagoon rim caustic bounce
		vec3 l_key = normalize(vec3(-0.52, -0.60, 0.61));
		vec3 half_v = normalize(l_key + vec3(0.0, 0.0, 1.0));
		float spec = pow(max(dot(pearl_n, half_v), 0.0), 36.0);
		float sheen_band = smoothstep(0.35, 0.95, 1.0 - abs(uv_s.x * 0.7 + uv_s.y * 0.7 + 0.38)) * (0.20 + 0.14 * relief_h);

		// Stage chromatic accents while preserving authentic solid mother-of-pearl finish
		vec3 stage_tint = vec3(0.70, 0.96, 1.0);
		stage_tint = mix(stage_tint, vec3(1.0, 0.68, 0.88), st2 * 0.85);
		stage_tint = mix(stage_tint, vec3(0.45, 0.98, 0.76), st3 * 0.90);
		stage_tint = mix(stage_tint, vec3(1.0, 0.86, 0.58), st4);

		vec3 lit = base_pearl * (0.84 - 0.10 * st4 + 0.18 * relief_h);
		lit = mix(lit, lit * stage_tint, 0.24 + 0.20 * max(st2, st3) + 0.28 * st4);
		lit += iridescence * (0.09 + 0.10 * fresnel + 0.09 * st2 + 0.11 * st3 + 0.12 * st4 + 0.14 * merge_surge);
		lit += vec3(0.98, 0.99, 1.0) * (spec * (0.40 - 0.10 * st4) + sheen_band * 0.20);

		// Calm deeper pearlescent reading center so white outlined word labels stay effortlessly legible
		float center_calm = smoothstep(0.72, 0.15, r);
		vec3 read_pad = mix(vec3(0.08, 0.28, 0.38), vec3(0.32, 0.14, 0.22), st4);
		lit = mix(lit, read_pad, center_calm * (0.44 + 0.10 * st4));

		// Luminous inner rim & nacre crown glow
		float rim_ring = smoothstep(0.58, 0.95, r);
		float rim_pulse = 0.65 + 0.35 * sin(drift * 1.4 + uv_s.x * 3.0);
		lit += stage_tint * fresnel * (0.34 + 0.22 * st2 + 0.30 * st3 + 0.36 * st4 * rim_pulse + 0.32 * merge_surge);

		// Stage 4 Royal Pearl iridescent micro-sparkle lattice + pre-pop crack shimmer
		if (st4 > 0.02) {
			float sparkle_wave = max(0.0, sin(uv_s.x * 14.0 + TIME * 2.6) * cos(uv_s.y * 14.0 - TIME * 2.1));
			lit += vec3(1.0, 0.92, 0.72) * pow(sparkle_wave, 5.0) * st4 * rim_ring * 0.34;
		}
		if (shatter_progress > 0.01) {
			float vein = smoothstep(0.45, 0.72, abs(relief_h - 0.5) * 2.2);
			lit += vec3(1.0, 0.92, 0.84) * shatter_progress * (0.18 + 0.38 * vein);
		}

		// Frozen & Locked gameplay overlays
		if (locked_amount > 0.01) {
			lit = mix(lit, vec3(0.28, 0.36, 0.44), locked_amount * 0.62);
		}
		if (frozen_amount > 0.01) {
			float ice_vein = 0.5 + 0.5 * sin(uv_s.x * 16.0 + uv_s.y * 14.0);
			lit = mix(lit, vec3(0.54, 0.90, 1.0) + ice_vein * 0.08, frozen_amount * 0.62);
		}

		// Selection, hint pulse, merge surge & invalid flash
		float sel_halo = clamp(select_glow + hint_pulse * (0.50 + 0.50 * sin(TIME * 7.5)) + merge_surge * 0.85, 0.0, 1.0);
		lit += mix(vec3(0.52, 0.98, 0.96), vec3(1.0, 0.88, 0.62), st4) * sel_halo * (0.32 * fresnel + 0.12);
		if (error_flash > 0.01) {
			lit = mix(lit, vec3(1.0, 0.22, 0.26), error_flash * (0.48 + 0.28 * fresnel));
		}

		// Clean mother-of-pearl outer bevel edge so pearl silhouette reads crisply against coral water
		float outer_edge = smoothstep(0.89, 0.97, r);
		lit = mix(lit, stage_tint * 0.72 + vec3(0.18), outer_edge * 0.35);

		vec3 final_col = mix(vec3(0.02, 0.12, 0.20), lit, body_mask);
		float alpha = max(body_mask * drag_alpha, shadow_mask * drag_alpha * (1.0 - body_mask));
		COLOR = vec4(clamp(final_col, 0.0, 1.0), clamp(alpha, 0.0, 1.0));
	}
}
