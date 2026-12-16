shader_type canvas_item;

// Heaven Kingdom Magical Clouds Shader (OpenGL 3.3 GL Compatibility):
// - 12 distinct 3D cumulus puff silhouettes (cloud_shape 0..11) inscribed inside collider footprint
// - Pearl/creamy white base + pastel sky/lavender/blush/gold celestial progression (Stages 1..4)
// - Smooth metaball cloud puff fusion morph (fuse_from_shape + fuse_dir + fuse_progress)
// - Volumetric subsurface glow (zero dirty storm gray) + twinkling stardust + calm center reading zone

uniform sampler2D cloud_albedo : filter_linear, repeat_disable;
uniform sampler2D cloud_royal_albedo : filter_linear, repeat_disable;
uniform sampler2D cloud_relief : filter_linear, repeat_disable;

uniform int kingdom_id = 3;
uniform int cloud_shape = 0;       // 0..11 balanced puff cloud silhouette
uniform int fuse_from_shape = 0;   // incoming puff silhouette during merge
uniform float fuse_progress = 1.0; // 0.0 (two contacting clouds) -> 1.0 (unified cloud)
uniform vec2 fuse_dir = vec2(1.0, 0.0);

uniform float stage_blend = 1.0;      // 1.0 (1w) .. 4.0 (4w Royal Cloud)
uniform float prev_stage_blend = 1.0;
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

float smin_cloud(float a, float b, float k) {
	float h = clamp(0.5 + 0.5 * (b - a) / max(k, 0.001), 0.0, 1.0);
	return mix(b, a, h) - k * h * (1.0 - h);
}

float sd_ell(vec2 p, vec2 c, vec2 rad) {
	vec2 np = (p - c) / rad;
	return (length(np) - 1.0) * min(rad.x, rad.y);
}

float sd_circ(vec2 p, vec2 c, float r) {
	return length(p - c) - r;
}

float sd_single_cloud_shape(vec2 p, int sid) {
	// Keep all puffs soft and compact inside <= 0.96 normalized collider radius
	if (sid == 1) {
		// 1: Oval fluffy cloud (wide dreamy pillow + soft scalloped crown)
		float base = sd_ell(p - vec2(0.0, 0.12), vec2(0.0), vec2(0.92, 0.64));
		float top = sd_ell(p - vec2(0.0, -0.26), vec2(0.0), vec2(0.58, 0.42));
		return smin_cloud(base, top, 0.14);
	} else if (sid == 2) {
		// 2: Double-puff twin cloud
		float l = sd_circ(p, vec2(-0.36, -0.18), 0.46);
		float r = sd_circ(p, vec2(0.36, -0.14), 0.44);
		float b = sd_ell(p, vec2(0.0, 0.22), vec2(0.82, 0.48));
		return smin_cloud(smin_cloud(l, r, 0.14), b, 0.16);
	} else if (sid == 3) {
		// 3: Triple-puff cumulus crown
		float c = sd_circ(p, vec2(0.0, -0.34), 0.44);
		float l = sd_circ(p, vec2(-0.48, 0.02), 0.40);
		float r = sd_circ(p, vec2(0.48, 0.02), 0.40);
		float b = sd_ell(p, vec2(0.0, 0.24), vec2(0.76, 0.44));
		return smin_cloud(smin_cloud(c, smin_cloud(l, r, 0.12), 0.14), b, 0.14);
	} else if (sid == 4) {
		// 4: Soft heart-like fluffy cloud (distinct upper twin scallops tapering gently)
		float l = sd_circ(p, vec2(-0.34, -0.24), 0.46);
		float r = sd_circ(p, vec2(0.34, -0.24), 0.46);
		float tip = sd_circ(p, vec2(0.0, 0.34), 0.48);
		float side = sd_ell(p, vec2(0.0, 0.02), vec2(0.72, 0.48));
		return smin_cloud(smin_cloud(l, r, 0.10), smin_cloud(tip, side, 0.16), 0.14);
	} else if (sid == 5) {
		// 5: Slightly stretched floating cloud
		float bed = sd_ell(p, vec2(0.0, 0.12), vec2(0.94, 0.56));
		float tuft = sd_circ(p, vec2(-0.18, -0.28), 0.42);
		float side_r = sd_circ(p, vec2(0.42, -0.06), 0.38);
		return smin_cloud(bed, smin_cloud(tuft, side_r, 0.14), 0.14);
	} else if (sid == 6) {
		// 6: Wide nimbus puff cloud
		float base = sd_ell(p, vec2(0.0, 0.18), vec2(0.92, 0.52));
		float l = sd_circ(p, vec2(-0.44, -0.10), 0.40);
		float m = sd_circ(p, vec2(0.02, -0.30), 0.42);
		float r = sd_circ(p, vec2(0.44, -0.08), 0.38);
		return smin_cloud(base, smin_cloud(m, smin_cloud(l, r, 0.12), 0.14), 0.14);
	} else if (sid == 7) {
		// 7: Compact layered cloud
		float bot = sd_ell(p, vec2(0.0, 0.28), vec2(0.84, 0.44));
		float top = sd_ell(p, vec2(0.0, -0.14), vec2(0.68, 0.50));
		return smin_cloud(bot, top, 0.14);
	} else if (sid == 8) {
		// 8: Curved crescent-like fluffy cloud
		float main_l = sd_circ(p, vec2(-0.32, -0.18), 0.46);
		float main_r = sd_circ(p, vec2(0.36, 0.14), 0.46);
		float arch = sd_ell(p, vec2(0.0, 0.02), vec2(0.76, 0.52));
		return smin_cloud(arch, smin_cloud(main_l, main_r, 0.14), 0.14);
	} else if (sid == 9) {
		// 9: Asymmetrical whimsical puff cloud
		float tall = sd_circ(p, vec2(-0.26, -0.26), 0.48);
		float cozy = sd_circ(p, vec2(0.40, 0.08), 0.44);
		float belly = sd_ell(p, vec2(-0.04, 0.20), vec2(0.76, 0.46));
		return smin_cloud(belly, smin_cloud(tall, cozy, 0.14), 0.14);
	} else if (sid == 10) {
		// 10: Clover four-puff cloud
		float tl = sd_circ(p, vec2(-0.34, -0.26), 0.42);
		float tr = sd_circ(p, vec2(0.34, -0.26), 0.42);
		float bl = sd_circ(p, vec2(-0.38, 0.20), 0.42);
		float br = sd_circ(p, vec2(0.38, 0.20), 0.42);
		float core = sd_circ(p, vec2(0.0, 0.0), 0.58);
		return smin_cloud(core, smin_cloud(smin_cloud(tl, tr, 0.12), smin_cloud(bl, br, 0.12), 0.14), 0.14);
	} else if (sid == 11) {
		// 11: Winged angel-puff cloud
		float crown = sd_circ(p, vec2(0.0, -0.30), 0.46);
		float wing_l = sd_ell(p, vec2(-0.50, -0.02), vec2(0.40, 0.34));
		float wing_r = sd_ell(p, vec2(0.50, -0.02), vec2(0.40, 0.34));
		float belly = sd_ell(p, vec2(0.0, 0.22), vec2(0.70, 0.46));
		return smin_cloud(belly, smin_cloud(crown, smin_cloud(wing_l, wing_r, 0.12), 0.14), 0.14);
	}
	// 0: Classic small rounded puff cloud
	float center_c = sd_circ(p, vec2(0.0, 0.06), 0.64);
	float puff_t = sd_circ(p, vec2(0.0, -0.32), 0.42);
	float puff_l = sd_circ(p, vec2(-0.44, 0.08), 0.38);
	float puff_r = sd_circ(p, vec2(0.44, 0.08), 0.38);
	return smin_cloud(center_c, smin_cloud(puff_t, smin_cloud(puff_l, puff_r, 0.12), 0.14), 0.14);
}

float eval_cloud_sdf(vec2 p) {
	if (fuse_progress >= 0.995) {
		return sd_single_cloud_shape(p, cloud_shape);
	}
	vec2 fdir = length(fuse_dir) > 0.001 ? normalize(fuse_dir) : vec2(1.0, 0.0);
	float t = clamp(fuse_progress, 0.0, 1.0);
	float sep = (1.0 - smoothstep(0.0, 0.72, t)) * 0.46;
	float scale_b = mix(0.68, 1.0, smoothstep(0.0, 0.85, t));
	vec2 pb = (p - fdir * sep) / scale_b;
	vec2 pa = p + fdir * (sep * 0.50);
	float da = sd_single_cloud_shape(pa, cloud_shape);
	float db = sd_single_cloud_shape(pb, fuse_from_shape) * scale_b;
	// Plump pillowy metaball puff blending during cloud fusion
	return smin_cloud(da, db, mix(0.26, 0.06, t));
}

void fragment() {
	vec2 centered = (UV - vec2(0.5)) * 2.48;

	// Plush cloud puff bounce compression (soft, airy response, never hard or jelly-like)
	vec2 ax = length(impact_axis) > 0.001 ? normalize(impact_axis) : vec2(0.0, 1.0);
	vec2 tang = vec2(-ax.y, ax.x);
	float n_comp = dot(centered, ax);
	float t_comp = dot(centered, tang);
	float cloud_strain = impact_strain * 0.56;
	float n_scale = max(1.0 - cloud_strain, 0.86);
	float t_scale = 1.0 / sqrt(n_scale);
	vec2 imp_uv = ax * (n_comp / n_scale) + tang * (t_comp / t_scale);

	vec2 cloud_squash = mix(vec2(1.0), squash, 0.55);
	vec2 p = imp_uv / max(cloud_squash, vec2(0.86, 0.86));

	vec2 tex_uv = clamp(p * 0.42 + vec2(0.5), vec2(0.01), vec2(0.99));
	vec3 alb_base = texture(cloud_albedo, tex_uv).rgb;
	vec3 alb_royal = texture(cloud_royal_albedo, tex_uv).rgb;
	vec3 rel = texture(cloud_relief, tex_uv).rgb;
	float puff_h = rel.r;
	float fluff_mask = rel.g;
	float stardust = rel.b;

	float d_raw = eval_cloud_sdf(p);
	float edge_fluff = (puff_h - 0.5) * 0.062 + (fluff_mask - 0.5) * 0.026;
	float d = d_raw - edge_fluff;

	float fade_scale = clamp(1.0 - shatter_progress * 0.45, 0.0, 1.0);
	float body_mask = (1.0 - smoothstep(-0.045, 0.022, d)) * fade_scale;
	float aura_dist = max(d_raw, 0.0);
	float outer_aura = exp(-aura_dist * 10.5) * (0.42 + 0.32 * merge_surge + 0.45 * shatter_progress);
	float drop_glow = (1.0 - smoothstep(-0.08, 0.24, eval_cloud_sdf(p - vec2(0.0, 0.06)))) * 0.22;

	if (body_mask <= 0.002 && outer_aura <= 0.002 && drop_glow <= 0.002) {
		COLOR = vec4(0.0);
	} else {
		// 3D volumetric cloud puff gradient normals
		float eps = 0.026;
		float d_dx = eval_cloud_sdf(p + vec2(eps, 0.0)) - d_raw;
		float d_dy = eval_cloud_sdf(p + vec2(0.0, eps)) - d_raw;
		float interior = clamp(-d / 0.65, 0.0, 1.0);
		float dome_z = sqrt(max(0.08, interior)) * 0.82;
		vec3 puff_n = normalize(vec3(-d_dx * 5.2, -d_dy * 5.2, dome_z + puff_h * 0.45));

		// Heavenly key light (upper sunlit pearl) + warm pastel subsurface belly light (zero gray)
		vec3 l_sun = normalize(vec3(-0.34, -0.74, 0.58));
		float ndl = max(dot(puff_n, l_sun), 0.0);
		float sss_wrap = clamp(dot(puff_n, l_sun) * 0.48 + 0.52, 0.0, 1.0);
		float rim_halo = pow(clamp(1.0 - puff_n.z, 0.0, 1.0), 2.1);
		float soft_crease = smoothstep(0.32, 0.78, 1.0 - puff_h) * (1.0 - interior * 0.5);

		// Determine smooth stage weights across 1..4
		float cur_st = clamp(stage_blend, 1.0, 4.0);
		float prev_st = clamp(prev_stage_blend, 1.0, 4.0);
		vec2 fdir_s = length(fuse_dir) > 0.001 ? normalize(fuse_dir) : vec2(1.0, 0.0);
		float sweep_u = clamp((dot(p, fdir_s) + 0.9) / 1.8, 0.0, 1.0);
		float sweep_w = smoothstep(sweep_u * 0.52, sweep_u * 0.52 + 0.44, fuse_progress);
		float eff_st = mix(prev_st, cur_st, sweep_w);

		float w2 = clamp(eff_st - 1.0, 0.0, 1.0) * (1.0 - clamp(eff_st - 2.0, 0.0, 1.0));
		float w3 = clamp(eff_st - 2.0, 0.0, 1.0) * (1.0 - clamp(eff_st - 3.0, 0.0, 1.0));
		float w4 = clamp(eff_st - 3.0, 0.0, 1.0);
		// Keep cumulative richness through stages
		float w2_plus = clamp(eff_st - 1.0, 0.0, 1.0);
		float w3_plus = clamp(eff_st - 2.0, 0.0, 1.0);

		float royal_mix = smoothstep(0.0, 1.0, w4 + clamp(category_cyan, 0.0, 1.0));
		vec3 col = mix(alb_base, alb_royal, royal_mix);

		// Sculpted cumulus 3D depth: pastel belly subsurface shadows rising into sunlit pearl cotton domes
		vec3 shadow_s1 = vec3(0.84, 0.81, 0.94); // Soft lavender-pearl belly shadow
		vec3 shadow_s2 = vec3(0.70, 0.88, 0.99); // Sky-blue celestial glow shadow
		vec3 shadow_s3 = vec3(0.87, 0.74, 0.97); // Dreamy lavender-rose celestial glow
		vec3 shadow_s4 = vec3(0.99, 0.86, 0.56); // Warm radiant royal gold belly
		vec3 under_tint = mix(shadow_s1, shadow_s2, w2);
		under_tint = mix(under_tint, shadow_s3, w3);
		under_tint = mix(under_tint, shadow_s4, w4);

		// Sculpted puff illumination (keeps bottom belly & puff creases shaded with dreamy pastels)
		float belly_shade = smoothstep(-0.35, 0.72, p.y) * 0.48 + (1.0 - sss_wrap) * 0.52;
		col = mix(col, under_tint, clamp(belly_shade * (0.48 + 0.18 * w2_plus + 0.14 * w3_plus), 0.0, 0.72));
		col = mix(col, under_tint * 0.92, soft_crease * (0.42 - 0.10 * w4));

		// Calm silky center reading pad (protects crisp dark indigo typography without erasing puff rims)
		float center_calm = smoothstep(0.56, 0.14, length(p));
		vec3 reading_cream = mix(vec3(0.995, 0.990, 0.978), vec3(1.00, 0.970, 0.86), w4 * 0.58);
		col = mix(col, reading_cream, center_calm * 0.34);

		// Golden & pastel celestial rim glow
		vec3 gold_rim = vec3(1.00, 0.85, 0.44);
		vec3 sky_rim = vec3(0.52, 0.87, 1.00);
		vec3 lav_rim = vec3(0.93, 0.64, 1.00);
		float irid_t = fract(atan(p.y, p.x) * 0.15915 + TIME * 0.18 + wobble_phase * 0.11);
		vec3 rainbow_rim = vec3(
			0.86 + 0.14 * cos(6.2831 * irid_t),
			0.84 + 0.16 * cos(6.2831 * irid_t + 2.094),
			0.92 + 0.08 * cos(6.2831 * irid_t + 4.188)
		);
		vec3 rim_col = mix(gold_rim, mix(sky_rim, gold_rim, 0.25), w2);
		rim_col = mix(rim_col, mix(lav_rim, gold_rim, 0.25), w3);
		rim_col = mix(rim_col, mix(gold_rim, rainbow_rim, 0.42), w4);

		float glow_pulse = 0.78 + 0.22 * sin(TIME * (1.8 + 0.6 * w3_plus) + wobble_phase * 0.73);
		float edge_band = smoothstep(0.30, 0.015, -d);
		col = mix(col, rim_col, clamp(edge_band * (0.44 + 0.24 * w2_plus + 0.26 * w3_plus + 0.34 * w4) * glow_pulse, 0.0, 0.80));
		col += vec3(1.0, 0.96, 0.82) * rim_halo * (0.16 + 0.18 * w3_plus + 0.28 * w4);

		// Gentle heavenly sparkles on outer puffs (keep central text pad clean)
		float twinkle = 0.5 + 0.5 * sin(TIME * (3.2 + w3_plus * 1.6) + tex_uv.x * 31.0 + tex_uv.y * 23.0 + wobble_phase);
		float star_zone = stardust * (1.0 - center_calm * 0.82) * (0.35 + 0.45 * w2_plus + 0.65 * w3_plus + 0.85 * w4);
		col += vec3(1.0, 0.95, 0.76) * star_zone * twinkle * 0.55;

		// Soft swirling mist seam during cloud-to-cloud fusion
		if (fuse_progress < 0.98) {
			float band = exp(-pow(abs(dot(p, fdir_s) - mix(0.22, -0.04, fuse_progress)) * 4.5, 2.0));
			float swirl = sin(p.y * 9.0 + TIME * 8.0) * 0.5 + 0.5;
			float mist_amt = band * sin(fuse_progress * 3.14159) * (0.45 + 0.40 * swirl);
			col += mix(vec3(0.84, 0.95, 1.0), vec3(1.0, 0.92, 0.74), w3_plus) * mist_amt * 0.52;
		}

		// Royal Cloud celestial core radiance & dissolve glow
		if (w4 > 0.05 || shatter_progress > 0.01) {
			float core_glow = (w4 * 0.24 + shatter_progress * 0.85) * (0.65 + 0.35 * sin(TIME * 4.5 + length(p) * 5.0));
			col += vec3(1.0, 0.94, 0.72) * core_glow * (0.35 + 0.65 * fluff_mask);
		}

		// Special gameplay states preserved cleanly
		if (locked_amount > 0.01) {
			col = mix(col, vec3(0.72, 0.76, 0.86), locked_amount * 0.52);
		}
		if (frozen_amount > 0.01) {
			col = mix(col, vec3(0.76, 0.94, 1.00), frozen_amount * 0.58);
		}
		float sel_halo = clamp(select_glow + hint_pulse * (0.50 + 0.50 * sin(TIME * 6.5)) + merge_surge * 0.75, 0.0, 1.0);
		col += vec3(1.0, 0.92, 0.62) * sel_halo * (0.28 * edge_band + 0.14);
		if (error_flash > 0.01) {
			col = mix(col, vec3(1.0, 0.52, 0.56), error_flash * (0.42 + 0.38 * edge_band));
		}

		vec3 aura_col = mix(vec3(1.0, 0.93, 0.76), mix(sky_rim, lav_rim, w3), w2_plus * 0.55);
		aura_col = mix(aura_col, vec3(1.0, 0.90, 0.55), w4 * 0.75);
		vec3 shadow_col = vec3(0.55, 0.50, 0.72);
		vec3 final_col = mix(mix(shadow_col, aura_col, clamp(outer_aura * 2.2, 0.0, 1.0)), col, body_mask);
		float alpha = clamp(max(body_mask, max(outer_aura, drop_glow)) * drag_alpha, 0.0, 1.0);
		COLOR = vec4(clamp(final_col, 0.0, 1.0), alpha);
	}
}
