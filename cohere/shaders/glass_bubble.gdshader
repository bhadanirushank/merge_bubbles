shader_type canvas_item;

// Four-Kingdom Translucent Bubble Shader (0=Ocean, 1=Fire, 2=Ice, 3=Heaven).
// Preserves 100% of existing gameplay uniforms, impact squash/stretch deformation,
// and state readability (1/4, selected, 2/4 partial, 3/4 near-complete, 4/4 complete,
// invalid flash, frozen ice, locked shell) across all four kingdom material families.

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
uniform float ember_boost = 0.0;
uniform vec2 squash = vec2(1.0, 1.0);
uniform vec2 impact_axis = vec2(0.0, 1.0);
uniform float impact_strain = 0.0;
uniform float wobble_phase = 0.0;

float sparkle_shape(vec2 p, float rad) {
	vec2 q = abs(p);
	float cross_h = exp(-q.y * 28.0) * smoothstep(rad, 0.0, q.x);
	float cross_v = exp(-q.x * 28.0) * smoothstep(rad, 0.0, q.y);
	float core = exp(-dot(p, p) / (rad * rad * 0.16));
	return clamp(cross_h + cross_v + core * 0.85, 0.0, 1.0);
}

void fragment() {
	vec2 centered = (UV - vec2(0.5)) * 2.48;

	// Direction-aware elastic impact deformation along contact normal + tangent expansion
	vec2 ax = length(impact_axis) > 0.001 ? normalize(impact_axis) : vec2(0.0, 1.0);
	vec2 tang = vec2(-ax.y, ax.x);
	float n_comp = dot(centered, ax);
	float t_comp = dot(centered, tang);
	float n_scale = max(1.0 - impact_strain, 0.72);
	float t_scale = 1.0 / sqrt(n_scale);
	vec2 imp_uv = ax * (n_comp / n_scale) + tang * (t_comp / t_scale);

	vec2 uv_s = imp_uv / max(squash, vec2(0.75, 0.75));
	float r = length(uv_s);
	float body_mask = 1.0 - smoothstep(0.96, 1.015, r);
	float shadow_mask = (1.0 - smoothstep(0.90, 1.16, length(uv_s - vec2(0.0, 0.075)))) * 0.30;

	if (body_mask <= 0.002 && shadow_mask <= 0.002) {
		COLOR = vec4(0.0);
	} else {
		float nz = sqrt(max(1.0 - min(r * r, 0.999), 0.0));
		vec3 normal = normalize(vec3(uv_s.x, uv_s.y, nz));
		float fresnel = pow(clamp(1.0 - normal.z, 0.0, 1.0), 2.35);

		// 1. Ordinary 1/4 Bubble Palette by Elemental Kingdom (clean dark interior for sharp white text)
		vec3 base_core = vec3(0.032, 0.255, 0.370);
		vec3 base_edge = vec3(0.240, 0.820, 0.840);
		vec3 base_rim = vec3(0.860, 0.990, 0.975);
		vec3 irid_a = vec3(0.259, 0.851, 0.816);
		vec3 irid_b = vec3(1.0, 0.878, 0.639);

		if (kingdom_id == 1) {
			// Fire Kingdom: Lightweight translucent amber-gold flame orb
			base_core = vec3(0.295, 0.110, 0.085);
			base_edge = vec3(0.960, 0.490, 0.180);
			base_rim = vec3(1.000, 0.880, 0.560);
			irid_a = vec3(1.0, 0.530, 0.210);
			irid_b = vec3(1.0, 0.840, 0.480);
			if (ember_boost > 0.01) {
				base_core = mix(base_core, vec3(0.215, 0.068, 0.065), ember_boost * 0.90);
				base_edge = mix(base_edge, vec3(1.000, 0.470, 0.130), ember_boost);
				base_rim = mix(base_rim, vec3(1.000, 0.910, 0.620), ember_boost);
			}
		} else if (kingdom_id == 2) {
			// Ice Kingdom: Translucent frost-glass sphere with crystalline cyan highlights
			base_core = vec3(0.065, 0.215, 0.365);
			base_edge = vec3(0.420, 0.840, 0.980);
			base_rim = vec3(0.945, 0.990, 1.000);
			irid_a = vec3(0.560, 0.920, 1.000);
			irid_b = vec3(0.780, 0.890, 0.980);
		} else if (kingdom_id == 3) {
			// Heaven Kingdom: Ethereal celestial pearl sphere with soft gold & pastel rainbow sheen
			base_core = vec3(0.245, 0.205, 0.420);
			base_edge = vec3(0.740, 0.690, 0.950);
			base_rim = vec3(1.000, 0.960, 0.840);
			irid_a = vec3(1.0, 0.785, 0.850);
			irid_b = vec3(0.940, 0.780, 0.440);
		}

		// 2. Partial Merge Stack (2/4) -> Unmistakable Luminous Rose-Magenta Crystal across all 4 kingdoms
		if (stack_pink > 0.01) {
			vec3 p_core = vec3(0.320, 0.110, 0.300);
			vec3 p_edge = vec3(0.980, 0.380, 0.680);
			vec3 p_rim = vec3(1.000, 0.800, 0.920);
			base_core = mix(base_core, p_core, stack_pink);
			base_edge = mix(base_edge, p_edge, stack_pink);
			base_rim = mix(base_rim, p_rim, stack_pink);
		}

		// 3. Near-Complete Stack (3/4) -> Enchanted Emerald-Mint across all 4 kingdoms
		if (stack_green > 0.01) {
			vec3 g_core = vec3(0.035, 0.310, 0.265);
			vec3 g_edge = vec3(0.140, 0.880, 0.610);
			vec3 g_rim = vec3(0.720, 1.000, 0.880);
			base_core = mix(base_core, g_core, stack_green);
			base_edge = mix(base_edge, g_edge, stack_green);
			base_rim = mix(base_rim, g_rim, stack_green);
		}

		// 4. Completed Category Transformation (4/4) -> Royal Kingdom Crown Pearl/Orb
		if (category_cyan > 0.01) {
			vec3 c_core = vec3(0.045, 0.420, 0.540);
			vec3 c_edge = vec3(0.280, 0.900, 0.880);
			vec3 c_rim = vec3(1.000, 0.910, 0.720);
			if (kingdom_id == 1) {
				c_core = vec3(0.450, 0.160, 0.080);
				c_edge = vec3(1.000, 0.680, 0.220);
				c_rim = vec3(1.000, 0.940, 0.740);
			} else if (kingdom_id == 2) {
				c_core = vec3(0.080, 0.340, 0.540);
				c_edge = vec3(0.560, 0.930, 1.000);
				c_rim = vec3(1.000, 0.990, 1.000);
			} else if (kingdom_id == 3) {
				c_core = vec3(0.340, 0.280, 0.520);
				c_edge = vec3(0.950, 0.810, 0.440);
				c_rim = vec3(1.000, 0.980, 0.920);
			}
			base_core = mix(base_core, c_core, category_cyan);
			base_edge = mix(base_edge, c_edge, category_cyan);
			base_rim = mix(base_rim, c_rim, category_cyan);
		}

		// 5. Locked & Frozen Special Mechanics (uniformly recognizable across every kingdom)
		if (locked_amount > 0.01) {
			base_core = mix(base_core, vec3(0.110, 0.200, 0.290), locked_amount * 0.75);
			base_edge = mix(base_edge, vec3(0.490, 0.650, 0.740), locked_amount * 0.68);
			base_rim = mix(base_rim, vec3(0.920, 0.960, 0.980), locked_amount * 0.48);
		}
		if (frozen_amount > 0.01) {
			float facet = sin(uv_s.x * 16.0 + uv_s.y * 9.0) * cos(uv_s.y * 14.0 - uv_s.x * 6.0);
			base_core = mix(base_core, vec3(0.32, 0.76, 0.88), frozen_amount * 0.62);
			base_edge = mix(base_edge, vec3(0.84, 0.98, 1.0) + facet * 0.08, frozen_amount * 0.78);
		}

		float interior_dark = smoothstep(0.82, 0.0, r);
		vec3 glass_col = mix(base_core * 0.74, base_edge, pow(r, 1.35) * 0.84);
		glass_col = mix(glass_col, base_core * 0.64, interior_dark * 0.36);

		// Subtle kingdom-distinct surface reflection (frost filigree rim for Ice, warm ember pulse for Fire, iridescent pearl for Heaven/Ocean)
		float irid = sin(atan(uv_s.y, uv_s.x) * (kingdom_id == 2 ? 6.0 : 2.0) + r * 3.2 - TIME * 0.9 + wobble_phase) * 0.5 + 0.5;
		vec3 irid_tint = mix(irid_a, irid_b, irid);
		float frost_rim = kingdom_id == 2 ? smoothstep(0.68, 0.95, r) * (0.25 + 0.35 * irid) : 0.0;
		glass_col += irid_tint * fresnel * mix(0.24, 0.42, hero_clarity) + vec3(0.92, 0.99, 1.0) * frost_rim * 0.32;

		float rim_band = smoothstep(0.68, 0.975, r);
		glass_col = mix(glass_col, base_rim, rim_band * (0.64 + 0.24 * category_cyan + 0.14 * hero_clarity));
		float rim_dark_edge = smoothstep(0.935, 1.0, r);
		glass_col = mix(glass_col, base_core * 0.42, rim_dark_edge * 0.45);

		vec2 hi_uv = (uv_s - vec2(-0.34, -0.40)) * vec2(1.0, 1.45);
		float top_arc = smoothstep(0.46, 0.04, length(hi_uv)) * smoothstep(0.35, 0.88, r);
		glass_col += vec3(0.96, 1.0, 0.99) * top_arc * mix(0.32, 0.48, hero_clarity);

		vec2 spec_uv = (uv_s - vec2(-0.38, -0.44)) * vec2(1.1, 1.55);
		float spec_dot = exp(-dot(spec_uv, spec_uv) * 14.0);
		glass_col += vec3(1.0) * spec_dot * mix(0.26, 0.46, hero_clarity);

		float bot_arc = smoothstep(0.32, 0.0, length(uv_s - vec2(0.18, 0.64))) * smoothstep(0.42, 0.90, r);
		glass_col += base_edge * bot_arc * 0.48;

		if (select_glow > 0.01) {
			glass_col += base_rim * (fresnel * 0.64 + 0.16) * select_glow;
		}
		if (hint_pulse > 0.01) {
			float pulse = (0.5 + 0.5 * sin(TIME * 6.0)) * hint_pulse;
			glass_col += vec3(1.0, 0.88, 0.64) * fresnel * 0.88 * pulse;
		}
		if (error_flash > 0.01) {
			glass_col = mix(glass_col, vec3(1.0, 0.26, 0.34), error_flash * 0.78);
		}

		if (category_cyan > 0.01) {
			float tw1 = 0.60 + 0.40 * sin(TIME * 4.4);
			float tw2 = 0.60 + 0.40 * sin(TIME * 4.4 + 2.1);
			float s1 = sparkle_shape(uv_s - vec2(-0.36, -0.44), 0.17) * tw1;
			float s2 = sparkle_shape(uv_s - vec2(0.38, -0.40), 0.15) * tw2;
			float s3 = sparkle_shape(uv_s - vec2(-0.40, 0.42), 0.14) * tw2;
			float s4 = sparkle_shape(uv_s - vec2(0.32, 0.46), 0.16) * tw1;
			glass_col += mix(vec3(1.0, 0.96, 0.82), base_rim, 0.35) * clamp(s1 + s2 + s3 + s4, 0.0, 1.2) * category_cyan * 0.92;
		}

		float core_alpha = mix(0.64, 0.86, smoothstep(0.32, 0.96, r));
		core_alpha = mix(core_alpha, mix(0.30, 0.80, fresnel), hero_clarity);
		core_alpha = max(core_alpha, max(stack_pink * 0.18, max(stack_green * 0.20, category_cyan * 0.92)));
		core_alpha = clamp(core_alpha + rim_band * 0.28 + select_glow * 0.12, 0.0, 1.0) * drag_alpha;

		vec3 out_rgb = mix(vec3(0.015, 0.07, 0.12), glass_col, body_mask);
		float out_a = max(shadow_mask * drag_alpha * (1.0 - hero_clarity * 0.65), body_mask * core_alpha);
		COLOR = vec4(clamp(out_rgb, 0.0, 1.0), clamp(out_a, 0.0, 1.0));
	}
}
