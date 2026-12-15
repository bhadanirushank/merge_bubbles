shader_type canvas_item;

// Realistic 3D Natural Ice Formations Shader (OpenGL 3.3 GL Compatibility):
// Active strictly for Frost Valley (`ice_frost_valley`) rounded_ice_block profile:
// - 12 distinct natural 3D-beveled ice silhouettes (0..11) fitted cleanly inside collider bounds
// - Stage 1 (1 word): Uniform translucent icy blue across all unmerged pieces
// - Stage 2 (2 words): Smooth transformation into glowing turquoise ice + internal energy
// - Stage 3 (3 words): Lavender-purple enchanted ice + deeper frozen formations
// - Stage 4 (4 words): Brilliant golden-white Royal Ice + illuminated fractures & gold/blue shatter
// - Smooth dual-shape physical contact fusion morph (frost weld + color sweep)
// - Calm center reading zone for high-contrast upright word typography

uniform sampler2D ice_albedo : filter_linear, repeat_disable;
uniform sampler2D ice_royal_albedo : filter_linear, repeat_disable;
uniform sampler2D ice_relief : filter_linear, repeat_disable;

uniform int kingdom_id = 2;
uniform int ice_shape = 0;         // 0..11 assigned balanced shape
uniform int fuse_from_shape = 0;   // incoming shape during contact fusion
uniform float fuse_progress = 1.0; // 0.0 (two contacting pieces) -> 1.0 (unified formation)
uniform vec2 fuse_dir = vec2(1.0, 0.0);

uniform float stage_blend = 1.0;      // Target stage 1.0..4.0
uniform float prev_stage_blend = 1.0; // Previous stage 1.0..4.0 swept out on merge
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

float smin_ice(float a, float b, float k) {
	float h = clamp(0.5 + 0.5 * (b - a) / max(k, 0.001), 0.0, 1.0);
	return mix(b, a, h) - k * h * (1.0 - h);
}

float smax_ice(float a, float b, float k) {
	return -smin_ice(-a, -b, k);
}

float sd_rounded_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float sd_ngon(vec2 p, float r, float sides, float corner_r, float rot_ang) {
	float c = cos(rot_ang);
	float s = sin(rot_ang);
	vec2 rp = vec2(c * p.x + s * p.y, -s * p.x + c * p.y);
	float an = 6.2831853 / sides;
	float he = r * tan(an * 0.5);
	// Fold symmetry onto base wedge
	float bn = mod(atan(rp.y, rp.x) + an * 0.5, an) - an * 0.5;
	float rad = length(rp);
	vec2 q = rad * vec2(cos(bn), abs(sin(bn)));
	q -= vec2(r, he);
	q.y = max(q.y, 0.0);
	return length(vec2(max(q.x, 0.0), q.y)) + min(max(q.x, q.y), 0.0) - corner_r;
}

float sd_trapezoid(vec2 p, float r1, float r2, float he, float corner_r) {
	vec2 q = vec2(abs(p.x), p.y);
	vec2 k1 = vec2(r2, he);
	vec2 k2 = vec2(r2 - r1, 2.0 * he);
	vec2 ca = vec2(q.x - min(q.x, (q.y < 0.0) ? r1 : r2), abs(q.y) - he);
	vec2 cb = q - k1 + k2 * clamp(dot(k1 - q, k2) / max(dot(k2, k2), 0.0001), 0.0, 1.0);
	float s = (cb.x < 0.0 && ca.y < 0.0) ? -1.0 : 1.0;
	return s * sqrt(min(dot(ca, ca), dot(cb, cb))) - corner_r;
}

float sd_oval(vec2 p, vec2 rad) {
	vec2 np = p / rad;
	float d = (length(np) - 1.0) * min(rad.x, rad.y);
	return d;
}

float sd_single_ice_shape(vec2 p, int sid) {
	if (sid == 1) {
		// 1: Rounded rectangular ice block (wide glacier slab)
		return sd_rounded_box(p, vec2(0.92, 0.72), 0.23);
	} else if (sid == 2) {
		// 2: Rounded triangular ice crystal (centroid lowered slightly so inner label band is centered & wide)
		vec2 tp = vec2(p.x, -p.y + 0.14);
		float tri = smax_ice(
			dot(tp, vec2(0.0, -1.0)) - 0.58,
			max(dot(tp, vec2(0.866, 0.52)), dot(tp, vec2(-0.866, 0.52))) - 0.62,
			0.18
		);
		return smax_ice(tri, length(p) - 0.94, 0.06);
	} else if (sid == 3) {
		// 3: Pentagon-shaped ice block
		return sd_ngon(p + vec2(0.0, 0.03), 0.66, 5.0, 0.22, -1.5708);
	} else if (sid == 4) {
		// 4: Hexagonal ice block
		return sd_ngon(p, 0.72, 6.0, 0.18, 0.0);
	} else if (sid == 5) {
		// 5: Rounded diamond-shaped ice crystal (wide readable diamond prism)
		vec2 d_ax = abs(vec2(p.x * 0.96, p.y * 1.04));
		float d_rhomb = (d_ax.x * 0.72 + d_ax.y * 0.76 - 0.66);
		return smax_ice(d_rhomb, sd_oval(p, vec2(0.94, 0.92)), 0.14) - 0.04;
	} else if (sid == 6) {
		// 6: Irregular natural ice chunk (multi-plane cleaved chunk w/ gentle organic undulation)
		float c1 = dot(p, normalize(vec2(0.95, 0.26))) - 0.80;
		float c2 = dot(p, normalize(vec2(-0.92, 0.34))) - 0.76;
		float c3 = dot(p, normalize(vec2(0.22, -0.96))) - 0.72;
		float c4 = dot(p, normalize(vec2(-0.34, 0.94))) - 0.76;
		float c5 = dot(p, normalize(vec2(0.68, -0.72))) - 0.84;
		float c6 = dot(p, normalize(vec2(-0.74, -0.66))) - 0.86;
		float poly = max(max(c1, c2), max(max(c3, c4), max(c5, c6)));
		float ang = atan(p.y, p.x);
		float und = sin(ang * 3.0 + 0.7) * 0.025 + cos(ang * 5.0 - 1.2) * 0.014;
		return smax_ice(poly - 0.08 + und, length(p) - 0.93, 0.08);
	} else if (sid == 7) {
		// 7: Rounded trapezoidal ice block (keystone slab)
		return sd_trapezoid(vec2(p.x, -p.y + 0.04), 0.56, 0.76, 0.58, 0.20);
	} else if (sid == 8) {
		// 8: Oval frozen crystal
		return sd_oval(p, vec2(0.94, 0.77));
	} else if (sid == 9) {
		// 9: Asymmetrical glacier fragment (tilted cleaved slab)
		vec2 q = vec2(p.x * 0.96 - p.y * 0.24, p.x * 0.24 + p.y * 0.96);
		float slab = sd_rounded_box(q, vec2(0.84, 0.70), 0.24);
		float cleave = dot(p - vec2(0.48, -0.44), normalize(vec2(0.75, -0.66))) - 0.16;
		return smax_ice(slab, cleave, 0.12);
	} else if (sid == 10) {
		// 10: Rounded octagonal ice block
		return sd_ngon(p, 0.76, 8.0, 0.16, 0.3927);
	} else if (sid == 11) {
		// 11: Smooth naturally fractured ice block (rounded cushion w/ smooth perimeter ice notches)
		float base_b = sd_rounded_box(p, vec2(0.86, 0.80), 0.26);
		float n1 = length(p - vec2(0.78, -0.58)) - 0.22;
		float n2 = length(p - vec2(-0.76, 0.56)) - 0.20;
		return smax_ice(base_b, -min(n1, n2), 0.08);
	} else {
		// 0: Rounded square ice block
		return sd_rounded_box(p, vec2(0.84, 0.84), 0.27);
	}
}

float eval_ice_sdf(vec2 p) {
	float d_target = sd_single_ice_shape(p, ice_shape);
	if (fuse_progress >= 0.995) {
		return d_target;
	}
	// True contact fusion morph: incoming block & target block physically slide & weld into unified form
	vec2 fdir = length(fuse_dir) > 0.001 ? normalize(fuse_dir) : vec2(1.0, 0.0);
	float t = smoothstep(0.0, 1.0, fuse_progress);
	float sep = (1.0 - t) * 0.42;
	float d_keep_sub = sd_single_ice_shape(p + fdir * (sep * 0.45), ice_shape) + 0.03 * (1.0 - t);
	float d_drop_sub = sd_single_ice_shape(p - fdir * (sep * 0.85), fuse_from_shape) + 0.05 * (1.0 - t);
	float welded = smin_ice(d_keep_sub, d_drop_sub, mix(0.28, 0.10, t));
	return mix(welded, d_target, smoothstep(0.32, 1.0, t));
}

void eval_stage_palette(float st_val, out vec3 core_c, out vec3 edge_c, out vec3 rim_c) {
	// Stage 1 (1.0): Uniform Natural Icy Blue (all single-word pieces identical base color)
	vec3 s1_core = vec3(0.110, 0.305, 0.510);
	vec3 s1_edge = vec3(0.415, 0.760, 0.955);
	vec3 s1_rim  = vec3(0.875, 0.968, 1.000);

	// Stage 2 (2.0): Awakened Glowing Turquoise Ice
	vec3 s2_core = vec3(0.055, 0.365, 0.425);
	vec3 s2_edge = vec3(0.195, 0.855, 0.815);
	vec3 s2_rim  = vec3(0.755, 1.000, 0.975);

	// Stage 3 (3.0): Enchanted Lavender-Purple Ice
	vec3 s3_core = vec3(0.235, 0.135, 0.435);
	vec3 s3_edge = vec3(0.640, 0.445, 0.895);
	vec3 s3_rim  = vec3(0.945, 0.865, 1.000);

	// Stage 4 (4.0): Brilliant Golden-White Royal Ice
	vec3 s4_core = vec3(0.405, 0.305, 0.130);
	vec3 s4_edge = vec3(0.955, 0.825, 0.425);
	vec3 s4_rim  = vec3(1.000, 0.985, 0.885);

	float s = clamp(st_val, 1.0, 4.0);
	if (s <= 2.0) {
		float f = s - 1.0;
		core_c = mix(s1_core, s2_core, f);
		edge_c = mix(s1_edge, s2_edge, f);
		rim_c  = mix(s1_rim, s2_rim, f);
	} else if (s <= 3.0) {
		float f = s - 2.0;
		core_c = mix(s2_core, s3_core, f);
		edge_c = mix(s2_edge, s3_edge, f);
		rim_c  = mix(s2_rim, s3_rim, f);
	} else {
		float f = s - 3.0;
		core_c = mix(s3_core, s4_core, f);
		edge_c = mix(s3_edge, s4_edge, f);
		rim_c  = mix(s3_rim, s4_rim, f);
	}
}

void fragment() {
	vec2 centered = (UV - vec2(0.5)) * 2.48;

	// Solid crystalline ice compression (zero rubbery stretching)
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

	float d_shape = eval_ice_sdf(uv_s);
	float body_mask = 1.0 - smoothstep(-0.016, 0.018, d_shape);
	float shadow_d = eval_ice_sdf(uv_s - vec2(0.0, 0.075));
	float shadow_mask = (1.0 - smoothstep(-0.04, 0.12, shadow_d)) * 0.34;

	if (body_mask <= 0.002 && shadow_mask <= 0.002) {
		COLOR = vec4(0.0);
	} else {
		// Subtle per-object orientation variation inside shared ice relief/albedo maps
		float r_ang = sin(wobble_phase * 1.7) * 0.32;
		float rc = cos(r_ang);
		float rs = sin(r_ang);
		vec2 uv_rot = vec2(rc * uv_s.x - rs * uv_s.y, rs * uv_s.x + rc * uv_s.y);
		vec2 tex_uv = clamp(uv_rot / 2.48 + vec2(0.5), vec2(0.02), vec2(0.98));

		// Resolve live stage (with backward fallback to uniforms stack_pink/green/category_cyan if stage_blend <= 1.01)
		float fallback_st = 1.0 + clamp(stack_pink, 0.0, 1.0) + clamp(stack_green, 0.0, 1.0) * 2.0 + clamp(category_cyan, 0.0, 1.0) * 3.0;
		float target_st = clamp(max(stage_blend, clamp(fallback_st, 1.0, 4.0)), 1.0, 4.0);

		// Gradual color wave spreading across ice body from fusion contact point
		float eff_stage = target_st;
		vec2 fdir = length(fuse_dir) > 0.001 ? normalize(fuse_dir) : vec2(1.0, 0.0);
		if (fuse_progress < 0.995 && prev_stage_blend < target_st) {
			float proj = dot(uv_s, -fdir) * 0.5 + 0.5;
			float color_wave = smoothstep(proj - 0.34, proj + 0.34, clamp(fuse_progress * 1.28, 0.0, 1.35));
			eff_stage = mix(prev_stage_blend, target_st, color_wave);
		}

		float st2 = clamp(eff_stage - 1.0, 0.0, 1.0);
		float st3 = clamp(eff_stage - 2.0, 0.0, 1.0);
		float st4 = clamp(eff_stage - 3.0, 0.0, 1.0);

		vec3 base_tex = texture(ice_albedo, tex_uv).rgb;
		vec3 royal_tex = texture(ice_royal_albedo, tex_uv).rgb;
		vec3 rel = texture(ice_relief, tex_uv).rgb;
		float frost_edge = rel.g;
		float crystal_vein = rel.b;

		// True 3D bevel normal computed from active shape SDF gradient + subtle crystal facet relief
		float s_eps = 0.022;
		float gx = eval_ice_sdf(uv_s + vec2(s_eps, 0.0)) - eval_ice_sdf(uv_s - vec2(s_eps, 0.0));
		float gy = eval_ice_sdf(uv_s + vec2(0.0, s_eps)) - eval_ice_sdf(uv_s - vec2(0.0, s_eps));
		float h_dx = texture(ice_relief, clamp(tex_uv + vec2(0.008, 0.0), 0.02, 0.98)).r - rel.r;
		float h_dy = texture(ice_relief, clamp(tex_uv + vec2(0.0, 0.008), 0.02, 0.98)).r - rel.r;
		float bevel_slope = smoothstep(-0.28, -0.01, d_shape);
		vec2 grad_n = normalize(vec2(gx, gy) + vec2(1e-5)) * bevel_slope * 0.72;
		vec3 prism_n = normalize(vec3(grad_n.x - h_dx * 2.4, grad_n.y - h_dy * 2.4, 0.78));
		float fresnel = pow(clamp(1.0 - prism_n.z, 0.0, 1.0), 1.65);

		vec3 v_core;
		vec3 v_edge;
		vec3 v_rim;
		eval_stage_palette(eff_stage, v_core, v_edge, v_rim);

		// Combine sculpted 3D bevel shading & baked internal texture depth
		vec3 l_key = normalize(vec3(-0.52, -0.60, 0.66));
		vec3 l_fill = normalize(vec3(0.55, 0.48, 0.42));
		float diff = clamp(dot(prism_n, l_key), 0.0, 1.0);
		float fill = clamp(dot(prism_n, l_fill), 0.0, 1.0);
		float spec = pow(max(dot(prism_n, normalize(l_key + vec3(0.0, 0.0, 1.0))), 0.0), 42.0);
		float rim_catch = pow(max(dot(prism_n, l_key), 0.0), 2.5) * bevel_slope;

		vec3 ice_surf = mix(base_tex, royal_tex, st4);
		float lum = clamp(dot(ice_surf, vec3(0.299, 0.587, 0.114)) * 0.55 + diff * 0.34 + fill * 0.14 + rim_catch * 0.22, 0.0, 1.0);
		vec3 tinted_ice = mix(v_core, v_edge, clamp(lum * 1.15 - 0.16, 0.0, 1.0));
		tinted_ice = mix(tinted_ice, v_rim, smoothstep(0.66, 0.95, lum) * 0.65);

		// Thick crystalline edge thickness & calm deep interior behind text
		float edge_band = smoothstep(-0.24, -0.02, d_shape);
		float center_calm = smoothstep(-0.20, -0.58, d_shape);
		vec3 col = mix(tinted_ice, v_core * 0.82, center_calm * 0.42);
		col = mix(col, mix(v_edge, v_rim, 0.48), edge_band * 0.50);

		// Specular catchlights & diagonal crystalline sheen sweep
		float sheen = smoothstep(0.30, 0.0, abs((uv_s.x - uv_s.y * 0.65) - sin(TIME * 1.15 + wobble_phase * 0.45) * 0.82));
		col += v_rim * (spec * 0.48 + sheen * (0.055 + 0.055 * st2 + 0.07 * st3 + 0.10 * st4));

		// Contact-zone fusion frost wave spreading cleanly along weld line
		if (fuse_progress < 0.995) {
			float weld_dist = abs(dot(uv_s, fdir) - mix(-0.18, 0.25, fuse_progress));
			float frost_wave = exp(-weld_dist * 5.8) * sin(clamp(fuse_progress, 0.0, 1.0) * 3.14159);
			col = mix(col, vec3(0.92, 0.99, 1.0), frost_wave * (0.45 + 0.35 * frost_edge));
			col += v_rim * frost_wave * 0.28;
		}

		// Progressive crystal & internal energy formations (calm over center for crisp readable text)
		float crystal_vis = clamp(
			crystal_vein * (0.14 + 0.30 * st2 + 0.26 * st3 + 0.28 * st4) +
			merge_surge * 0.42 * crystal_vein,
			0.0, 1.0
		);
		float text_safe = 1.0 - center_calm * (0.72 - 0.14 * st4);
		vec3 stage_crystal_col = mix(v_rim, vec3(0.84, 0.99, 1.0), 0.45);
		stage_crystal_col = mix(stage_crystal_col, vec3(0.45, 1.00, 0.95), st2 * (1.0 - st3));
		stage_crystal_col = mix(stage_crystal_col, vec3(0.88, 0.72, 1.00), st3 * (1.0 - st4));
		stage_crystal_col = mix(stage_crystal_col, vec3(1.00, 0.96, 0.72), st4);

		col = mix(col, stage_crystal_col, crystal_vis * text_safe * 0.62);
		col += stage_crystal_col * crystal_vis * (0.14 * st2 + 0.22 * st3 + 0.32 * st4 + 0.42 * merge_surge) * text_safe;

		// Perimeter frost accumulation hugging true shape vertices/edges
		float edge_frost = edge_band * smoothstep(0.30, 0.82, frost_edge);
		col = mix(col, mix(v_rim, vec3(0.96, 0.99, 1.0), 0.55), edge_frost * (0.34 + 0.14 * st3 + 0.18 * st4));

		// Stage 4 Royal Golden-White internal fissure illumination before shatter
		if (st4 > 0.02 || shatter_progress > 0.01) {
			float crack_spread = clamp(st4 * 0.45 + shatter_progress * 1.15, 0.0, 1.0);
			float crack_mask = smoothstep(0.56 - crack_spread * 0.32, 0.92, crystal_vein) * crack_spread;
			float crack_pulse = 0.75 + 0.25 * sin(TIME * 6.0);
			col = mix(col, vec3(1.00, 0.98, 0.86), crack_mask * 0.78 * text_safe);
			col += vec3(1.00, 0.88, 0.45) * crack_mask * (0.45 + 0.58 * shatter_progress) * crack_pulse * text_safe;
		}

		// Locked & Frozen compatibility
		if (locked_amount > 0.01) {
			col = mix(col, vec3(0.24, 0.32, 0.42), locked_amount * 0.55);
		}
		if (frozen_amount > 0.01) {
			float f_vein = 0.5 + 0.5 * sin(uv_s.x * 16.0 + uv_s.y * 12.0);
			col = mix(col, vec3(0.68, 0.93, 1.0) + f_vein * 0.08, frozen_amount * 0.52);
		}

		// Selection, hint pulse, fusion surge & temporary red invalid-merge flash
		float sel_halo = clamp(select_glow + hint_pulse * (0.50 + 0.50 * sin(TIME * 7.5)) + merge_surge * 0.85, 0.0, 1.0);
		col += v_rim * sel_halo * (0.34 * fresnel + 0.24 * edge_band + 0.10);
		if (error_flash > 0.01) {
			vec3 red_edge = vec3(1.0, 0.18, 0.22);
			col = mix(col, red_edge, error_flash * (0.32 + 0.62 * edge_band + 0.38 * fresnel));
		}

		// Crisp sculpted outer rim contour so translucent shapes stand out over snow & sky
		float outer_contour = smoothstep(-0.042, -0.004, d_shape);
		col = mix(col, v_core * 0.54, outer_contour * 0.46);

		vec3 final_col = mix(vec3(0.05, 0.14, 0.24), col, body_mask);
		float alpha = max(body_mask * drag_alpha, shadow_mask * drag_alpha * (1.0 - body_mask));
		COLOR = vec4(clamp(final_col, 0.0, 1.0), clamp(alpha, 0.0, 1.0));
	}
}
