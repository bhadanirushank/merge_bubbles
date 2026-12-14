shader_type canvas_item;

// Transparent Elemental Animal Rescue Prison Shader (GL Compatibility / OpenGL 3.3 safe).
// Supports dual-pass layering around a live MascotDisplay:
//   is_front_layer = 0: soft radiant atmospheric aura behind the trapped animal
//   is_front_layer = 1: crystal-transparent curved glass shell, Fresnel rim, reflections,
//                       progressive procedural crack network, and elastic impact wobble.

uniform int kingdom_id = 0; // 0:Ocean, 1:Fire, 2:Ice, 3:Heaven
uniform int is_front_layer = 1;
uniform float damage_level = 0.0; // 0.0 (intact) -> 0.45 (cracked) -> 0.85 (weakened) -> 1.0 (shatter)
uniform float glow_pulse = 0.0; // 0..1 energy hit / rescue highlight
uniform float reject_flash = 0.0; // 0..1 gentle rejection rim
uniform float shatter_progress = 0.0; // 0..1 break expansion & fade
uniform float wobble_phase = 0.0;
uniform vec2 squash = vec2(1.0, 1.0);
uniform vec2 impact_axis = vec2(0.0, 1.0);
uniform float impact_strain = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

// Procedural Voronoi edge distance for sharp crystalline / glass fracture lines
float crack_pattern(vec2 uv) {
	vec2 gv = fract(uv) - 0.5;
	vec2 id = floor(uv);
	float min_d1 = 8.0;
	float min_d2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 offs = vec2(float(x), float(y));
			float n = hash21(id + offs);
			vec2 pt = offs + vec2(sin(n * 6.2831), cos(n * 4.712)) * 0.36 - gv;
			float d = length(pt);
			if (d < min_d1) {
				min_d2 = min_d1;
				min_d1 = d;
			} else if (d < min_d2) {
				min_d2 = d;
			}
		}
	}
	return min_d2 - min_d1;
}

void fragment() {
	vec2 raw_p = (UV - vec2(0.5)) * 2.0 / 0.84;
	// Match BubbleEntity elastic strain & velocity squash cleanly
	vec2 ax = normalize(impact_axis + vec2(0.0001, 0.0));
	float par = dot(raw_p, ax);
	vec2 perp = raw_p - ax * par;
	vec2 p = ax * (par / (1.0 - clamp(impact_strain, -0.18, 0.18))) + perp * (1.0 - clamp(impact_strain, -0.18, 0.18) * 0.55);
	p /= max(squash, vec2(0.75));
	float r = length(p);

	if (r > 1.06) {
		discard;
	}

	vec3 rim_col;
	vec3 tint_col;
	vec3 hi_col;
	if (kingdom_id == 1) {
		// Fire: Molten Energy Prison (stays crystal transparent with amber-gold glowing rims)
		rim_col = vec3(1.0, 0.56, 0.16);
		tint_col = vec3(1.0, 0.38, 0.08);
		hi_col = vec3(1.0, 0.90, 0.58);
	} else if (kingdom_id == 2) {
		// Ice: Frozen Prison (crystalline cyan/frost reflections)
		rim_col = vec3(0.54, 0.90, 1.0);
		tint_col = vec3(0.32, 0.72, 0.98);
		hi_col = vec3(0.96, 1.0, 1.0);
	} else if (kingdom_id == 3) {
		// Heaven: Celestial Prison (warm golden-pearl radiance & stars)
		rim_col = vec3(1.0, 0.86, 0.42);
		tint_col = vec3(0.92, 0.72, 1.0);
		hi_col = vec3(1.0, 0.98, 0.88);
	} else {
		// Ocean: Water Prison (aqua cyan reflections & water caustics)
		rim_col = vec3(0.28, 0.92, 0.89);
		tint_col = vec3(0.10, 0.65, 0.82);
		hi_col = vec3(0.88, 1.0, 0.99);
	}

	float mask = smoothstep(1.01, 0.94, r);
	float fade_out = 1.0 - smoothstep(0.15, 1.0, shatter_progress);

	if (is_front_layer == 0) {
		// Soft transparent backdrop halo behind animal (keeps mascot vivid inside!)
		float inner_aura = smoothstep(1.0, 0.05, r);
		float halo_ring = smoothstep(0.55, 0.96, r) * mask;
		float a = (0.14 * inner_aura + 0.16 * halo_ring + glow_pulse * 0.25) * mask * fade_out;
		vec3 col = mix(tint_col * 0.45, rim_col, halo_ring);
		COLOR = vec4(col, a);
	} else {
		float z = sqrt(max(0.0, 1.0 - min(r * r, 0.99)));
		float fresnel = pow(1.0 - z, 2.35);

		// Curved studio glass highlight + lower bounce reflection
		vec2 spec_p = p - vec2(-0.34, -0.36);
		float spec_arc = exp(-dot(spec_p * vec2(1.4, 2.5), spec_p * vec2(1.4, 2.5)) * 6.5);
		float thin_glint = smoothstep(0.90, 0.98, z + 0.08 * sin(p.x * 5.0 - TIME * 2.2 + wobble_phase));
		float caustic = 0.5 + 0.5 * sin(p.x * 5.2 + p.y * 4.4 - TIME * 2.0);
		vec2 bot_p = p - vec2(0.26, 0.46);
		float bot_spec = exp(-dot(bot_p * vec2(1.6, 3.0), bot_p * vec2(1.6, 3.0)) * 9.0) * 0.45;

		// Subtle sparkling points inside prison membrane (especially Heaven/Ice)
		float sp_grid = crack_pattern(p * 4.5 + vec2(TIME * 0.25, -TIME * 0.18));
		float magic_sheen = fresnel * (0.35 + 0.25 * caustic) + (1.0 - smoothstep(0.0, 0.03, sp_grid)) * 0.08;

		// Progressive crystal / energy crack network keyed by damage_level (0..1)
		float crack_val = 0.0;
		if (damage_level > 0.02) {
			float cd = crack_pattern(p * (2.6 + damage_level * 1.4) + vec2(1.7, 3.1));
			float width = mix(0.015, 0.055, damage_level);
			float edge_reach = smoothstep(0.98, 0.25 - damage_level * 0.22, r);
			crack_val = (1.0 - smoothstep(0.0, width, cd)) * damage_level * edge_reach;
			// Add glowing fracture energy on stronger damage
			crack_val = clamp(crack_val * 1.35, 0.0, 1.0);
		}

		// Center remains super clear so animal face shines through cleanly
		float edge_opacity = mix(0.05, 0.68, fresnel);
		float alpha = edge_opacity + spec_arc * 0.56 + bot_spec * 0.35 + crack_val * 0.78 + glow_pulse * 0.35;
		alpha = clamp(alpha, 0.0, 0.92) * mask * fade_out;

		vec3 out_col = mix(tint_col, rim_col, fresnel);
		out_col = mix(out_col, hi_col, clamp(spec_arc * 0.85 + bot_spec + thin_glint * 0.25 + magic_sheen * 0.18, 0.0, 1.0));
		out_col = mix(out_col, hi_col, crack_val * 0.92);
		out_col += rim_col * (glow_pulse * 0.65 + damage_level * 0.18 * (0.5 + 0.5 * sin(TIME * 7.5)));

		if (reject_flash > 0.01) {
			out_col = mix(out_col, vec3(1.0, 0.42, 0.26), reject_flash * 0.65);
		}

		COLOR = vec4(out_col, alpha);
	}
}
