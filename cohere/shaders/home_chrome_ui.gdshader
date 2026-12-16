shader_type canvas_item;

// Handcrafted Fantasy Home UI Chrome & Kingdom Pedestal Shader
// Supports 3 lightweight mobile-safe modes:
//   0 = Hero Stage Elemental Sanctuary Halo & Floating Pedestal
//   1 = Rounded Specular Glint Sweep Overlay (for Primary CTA / Badges)
//   2 = Ornate Beveled Jewel Medallion Backplate (with kingdom material tint)

uniform int mode = 0;
uniform int kingdom_id = 0;
uniform float shimmer_phase = 0.0;
uniform float corner_norm = 0.28;
uniform float press_glow = 0.0;
uniform float press_depth = 0.0;
uniform vec2 banner_aspect = vec2(3.2, 1.0);
uniform vec4 primary_tint : source_color = vec4(0.18, 0.72, 0.88, 1.0);
uniform vec4 accent_gold : source_color = vec4(0.98, 0.80, 0.36, 1.0);
uniform vec4 rim_tint : source_color = vec4(0.92, 0.98, 1.0, 1.0);

float rounded_box_sdf(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + vec2(r);
	return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r;
}

float star_sparkle(vec2 p, float rad) {
	vec2 q = abs(p);
	float h = exp(-q.y * 36.0) * smoothstep(rad, 0.0, q.x);
	float v = exp(-q.x * 36.0) * smoothstep(rad, 0.0, q.y);
	float c = exp(-dot(p, p) / max(rad * rad * 0.14, 0.0001));
	return clamp(h + v + c * 0.9, 0.0, 1.0);
}

void fragment() {
	vec2 uv = UV;

	if (mode == 0) {
		// Hero Sanctuary Halo + Floating Pedestal Aura
		vec2 p = (uv - vec2(0.5, 0.47)) * 2.0;
		float d = length(p);
		float ang = atan(p.y, p.x);

		// Soft celestial inner vignette aura behind mascot
		float inner_glow = exp(-d * d * 2.4) * 0.36;

		// Double sculpted metallic-pearl sanctuary rings
		float r_outer = smoothstep(0.022, 0.0, abs(d - 0.88));
		float r_mid = smoothstep(0.012, 0.0, abs(d - 0.81));
		float notch_wave = 0.5 + 0.5 * cos(ang * 24.0 + TIME * 0.35);
		float beads = smoothstep(0.013, 0.0, abs(d - 0.845)) * smoothstep(0.58, 0.92, notch_wave);

		// Top crown & side diamond ornaments on the sanctuary ring
		float top_d = length(p - vec2(0.0, -0.88));
		float crown_gem = smoothstep(0.055, 0.025, top_d);
		float crown_spark = star_sparkle(p - vec2(0.0, -0.88), 0.12) * 0.65;

		// Soft luminous pedestal cushion below mascot feet
		vec2 ped_p = (uv - vec2(0.5, 0.78)) * vec2(1.18, 4.2);
		float ped_d = length(ped_p);
		float ped_disc = smoothstep(0.78, 0.44, ped_d) * 0.42;
		float ped_rim = smoothstep(0.08, 0.0, abs(ped_d - 0.58)) * 0.52;

		// Subtle travelling shimmer along the outer rim
		float arc_light = pow(max(0.0, cos(ang - TIME * 0.65)), 6.0);
		vec3 halo_col = mix(primary_tint.rgb, accent_gold.rgb, 0.42 + 0.38 * arc_light);
		vec3 col = mix(primary_tint.rgb * 1.15, rim_tint.rgb, 0.45) * inner_glow;
		col += halo_col * (r_outer * (0.78 + 0.35 * arc_light) + r_mid * 0.42 + beads * 0.65);
		col += mix(accent_gold.rgb, vec3(1.0), 0.35) * (crown_gem + crown_spark);
		col += mix(primary_tint.rgb, accent_gold.rgb, 0.55) * ped_disc + rim_tint.rgb * ped_rim;

		float alpha = clamp(
			inner_glow * 0.65 +
			r_outer * 0.72 +
			r_mid * 0.40 +
			beads * 0.58 +
			crown_gem * 0.92 +
			crown_spark * 0.60 +
			ped_disc +
			ped_rim * 0.75,
			0.0, 0.95
		);
		COLOR = vec4(col, alpha);
	} else if (mode == 1) {
		// Rounded Specular Glint Sweep Overlay (non-destructive additive/alpha sheen)
		vec2 p = uv - vec2(0.5);
		float sdf = rounded_box_sdf(p, vec2(0.495, 0.495), clamp(corner_norm * 0.5, 0.02, 0.49));
		float mask = 1.0 - smoothstep(-0.012, 0.008, sdf);

		// Sweeps once every ~4.2 seconds cleanly across button width
		float cycle = fract((TIME * 0.24) + shimmer_phase);
		float sweep_x = mix(-1.2, 1.8, smoothstep(0.0, 0.42, cycle));
		float diag = p.x * 0.88 - p.y * 0.38 - sweep_x;
		float band = exp(-diag * diag * 78.0) * step(cycle, 0.46);
		float thin_band = exp(-(diag + 0.085) * (diag + 0.085) * 260.0) * 0.65 * step(cycle, 0.46);

		// Top crisp glossy rim highlight
		float top_rim = smoothstep(-0.18, -0.47, p.y) * smoothstep(0.01, -0.05, sdf) * 0.18;
		vec3 shine_col = mix(vec3(1.0, 0.99, 0.92), accent_gold.rgb, 0.22);
		float a = mask * (band * 0.34 + thin_band * 0.24 + top_rim + press_glow * 0.22);
		COLOR = vec4(shine_col, clamp(a, 0.0, 0.62));
	} else if (mode == 2) {
		// Ornate Beveled Jewel Medallion Backplate
		vec2 p = uv - vec2(0.5);
		float rad = clamp(corner_norm * 0.5, 0.05, 0.49);
		float sdf = rounded_box_sdf(p, vec2(0.465, 0.465), rad * 0.92);
		float outer = 1.0 - smoothstep(-0.01, 0.015, sdf);
		float drop_sdf = rounded_box_sdf(p - vec2(0.0, 0.028), vec2(0.465, 0.465), rad * 0.92);
		float shadow = (1.0 - smoothstep(-0.02, 0.04, drop_sdf)) * 0.45 * (1.0 - outer);

		// Outer beveled gold/metallic frame ring (sdf between -0.055 and 0.0)
		float frame_band = smoothstep(-0.068, -0.045, sdf) * (1.0 - smoothstep(-0.008, 0.01, sdf));
		float bevel_light = clamp(0.58 - p.y * 0.95 + p.x * 0.30, 0.18, 1.0);
		vec3 gold_col = mix(accent_gold.rgb * 0.52, mix(accent_gold.rgb, vec3(1.0, 0.97, 0.85), 0.55), bevel_light);

		// Inner frosted jewel basin (rich dark depth so 3D gold/crystal icons pop cleanly across all 4 kingdoms)
		float vgrad = clamp(0.5 - p.y, 0.0, 1.0);
		vec3 basin_bot = primary_tint.rgb * 0.14;
		vec3 basin_top = mix(primary_tint.rgb * 0.34, rim_tint.rgb * 0.30, 0.16);
		vec3 jewel_col = mix(basin_bot, basin_top, vgrad);
		// Crisp tight upper glass specular arc right under top gold bevel
		float gloss = smoothstep(0.28, 0.45, -p.y) * smoothstep(-0.12, -0.055, sdf) * 0.18;
		jewel_col += rim_tint.rgb * gloss;

		// Inner crisp highlight line
		float inner_line = smoothstep(0.012, 0.0, abs(sdf + 0.056)) * 0.52;

		vec3 final_rgb = mix(vec3(0.02, 0.03, 0.07), mix(jewel_col, gold_col, clamp(frame_band, 0.0, 1.0)) + rim_tint.rgb * inner_line, outer);
		float final_a = clamp(outer * 0.96 + shadow, 0.0, 0.98);
		COLOR = vec4(final_rgb, final_a);
	} else if (mode == 3) {
		// Circular Mascot Portrait Cameo Mask with inner gold bezel lip
		vec2 p = uv - vec2(0.5);
		float r = length(p);
		float mask = 1.0 - smoothstep(0.455, 0.485, r);
		vec4 tex = texture(TEXTURE, uv);
		float vig = smoothstep(0.32, 0.47, r) * 0.26;
		float inner_bezel = smoothstep(0.016, 0.0, abs(r - 0.448)) * 0.65;
		vec3 rgb = mix(tex.rgb, primary_tint.rgb * 0.30, vig);
		rgb = mix(rgb, mix(accent_gold.rgb, vec3(1.0), 0.28), inner_bezel);
		COLOR = vec4(rgb, tex.a * mask);
	} else {
		// Mode 4: Royal 3D Emerald-Teal Fantasy Play CTA Banner with Extruded Plinth & Gold Trim
		vec2 asp = vec2(max(banner_aspect.x, 1.4), max(banner_aspect.y, 1.0));
		vec2 p = (uv - vec2(0.5)) * asp;
		float half_h = 0.385 * asp.y;
		float half_w = 0.468 * asp.x;
		float rad = half_h * 0.90;

		float push_y = press_depth * 0.042 * asp.y;
		vec2 face_c = vec2(0.0, -0.025 * asp.y + push_y);
		vec2 lip_c = vec2(0.0, 0.052 * asp.y);
		vec2 sh_c = vec2(0.0, 0.092 * asp.y);

		float d_face = rounded_box_sdf(p - face_c, vec2(half_w, half_h), rad);
		float d_lip  = rounded_box_sdf(p - lip_c,  vec2(half_w, half_h), rad);
		float d_sh   = rounded_box_sdf(p - sh_c,   vec2(half_w * 0.99, half_h * 0.98), rad);

		float m_face = 1.0 - smoothstep(-0.012, 0.012, d_face);
		float m_lip  = 1.0 - smoothstep(-0.012, 0.012, d_lip);
		float m_sh   = (1.0 - smoothstep(-0.025, 0.095, d_sh)) * 0.56 * (1.0 - max(m_face, m_lip));

		// 3D Extruded Deep Emerald-Gold Plinth Lip
		float rim_dark = smoothstep(0.0, 0.48 * asp.x, abs(p.x));
		vec3 plinth_col = mix(vec3(0.03, 0.36, 0.26), vec3(0.015, 0.22, 0.16), rim_dark);
		// Subtle warm gold trim edge on bottom plinth lip
		float plinth_edge = smoothstep(0.020, 0.0, abs(d_lip + 0.015)) * 0.42;
		plinth_col = mix(plinth_col, accent_gold.rgb * 0.58, plinth_edge);

		// Sculpted Double-Beveled Metallic Gold Frame Band (-0.068 .. +0.012 around d_face)
		float gold_band = smoothstep(-0.072, -0.046, d_face) * (1.0 - smoothstep(-0.004, 0.014, d_face));
		float gold_ridge = smoothstep(0.016, 0.0, abs(d_face + 0.036));
		float metal_l = clamp(0.60 - (p.y - face_c.y) * 1.15 - p.x * 0.12, 0.14, 1.0);
		vec3 gold_base = mix(vec3(0.58, 0.36, 0.06), mix(accent_gold.rgb, vec3(1.0, 0.97, 0.80), 0.52), metal_l);
		gold_base += vec3(1.0, 0.96, 0.78) * gold_ridge * 0.28;

		// Ornamental Side Diamond Studs at left/right waist of frame
		float stud_x = half_w - 0.032;
		vec2 d1 = abs(p - face_c - vec2(-stud_x, 0.0));
		vec2 d2 = abs(p - face_c - vec2( stud_x, 0.0));
		float sd_stud = min(d1.x + d1.y, d2.x + d2.y) - 0.062;
		float m_stud = 1.0 - smoothstep(-0.010, 0.010, sd_stud);
		vec3 stud_col = mix(vec3(0.24, 0.96, 0.72), vec3(0.92, 1.0, 0.96), clamp(0.7 - (p.y - face_c.y) * 5.0, 0.0, 1.0));

		// Rich Vibrant Emerald -> Teal Dome Interior
		float vy = clamp(0.5 - (p.y - face_c.y) / (2.0 * half_h), 0.0, 1.0);
		vec3 em_bot = vec3(0.03, 0.44, 0.34);
		vec3 em_mid = vec3(0.07, 0.76, 0.49);
		vec3 em_top = vec3(0.32, 0.96, 0.68);
		vec3 dome_col = mix(em_bot, mix(em_mid, em_top, smoothstep(0.45, 0.98, vy)), smoothstep(0.02, 0.85, vy));

		// Crisp Candy-Glass Gloss Ribbon across top 36% of face + soft inner emerald glow
		float gloss = smoothstep(0.56, 0.92, vy) * smoothstep(-0.18, -0.075, d_face) * 0.34;
		float inner_edge_glow = smoothstep(0.032, 0.0, abs(d_face + 0.076)) * 0.44;
		dome_col += vec3(0.62, 1.0, 0.85) * (gloss + inner_edge_glow);

		// Gentle diagonal starlight sheen sweep inside the emerald dome
		float cyc = fract(TIME * 0.23);
		float sw_x = mix(-asp.x * 0.75, asp.x * 0.95, smoothstep(0.0, 0.44, cyc));
		float diag = p.x * 0.82 - p.y * 0.48 - sw_x;
		float band = exp(-diag * diag * 16.0) * step(cyc, 0.46) * (1.0 - smoothstep(-0.07, -0.04, d_face));
		dome_col += mix(vec3(0.88, 1.0, 0.94), accent_gold.rgb, 0.25) * band * 0.32;

		// Top subtle specular glint Sparkle on left gold bezel corner
		float corner_sp = star_sparkle((p - face_c) - vec2(-half_w * 0.78, -half_h * 0.72), 0.22) * (0.45 + 0.45 * sin(TIME * 2.4));
		dome_col += vec3(1.0, 0.98, 0.88) * press_glow * 0.26;

		vec3 face_rgb = mix(dome_col, gold_base, gold_band);
		face_rgb = mix(face_rgb, stud_col, m_stud);
		face_rgb += vec3(1.0, 0.98, 0.88) * corner_sp * 0.65;

		vec3 solid_rgb = mix(plinth_col, face_rgb, m_face);
		float body_a = max(m_face, m_lip);
		vec3 final_rgb = mix(vec3(0.01, 0.04, 0.03), solid_rgb, body_a);
		COLOR = vec4(final_rgb, clamp(body_a + m_sh, 0.0, 1.0));
	}
}
