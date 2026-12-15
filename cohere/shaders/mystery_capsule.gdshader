shader_type canvas_item;

uniform sampler2D sprite_tex : source_color, filter_linear;
uniform int kingdom_id = 0; // 0 Ocean Shell, 1 Fire Phoenix Egg, 2 Ice Crystal, 3 Heaven Lotus
uniform float crack_level = 0.0; // 0.0 = pristine sealed .. 0.92 = about to burst
uniform float open_progress = 0.0; // 0.0 = closed .. 1.0 = kingdom-specific open/bloom/shatter
uniform float glow_intensity = 0.35;
uniform float hit_flash = 0.0;
uniform float tutorial_focus = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float fissure_pattern(vec2 p) {
	vec2 q = p * 4.4;
	vec2 ip = floor(q);
	vec2 fp = fract(q);
	float min_d1 = 8.0;
	float min_d2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 nb = vec2(float(x), float(y));
			vec2 cell_pt = vec2(hash21(ip + nb), hash21(ip + nb + vec2(17.3, 9.2)));
			float d = length(nb + cell_pt - fp);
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
	vec2 centered = (UV - 0.5) * 2.0;
	float r = length(centered);

	vec3 aura_col = vec3(0.32, 0.92, 0.90);
	vec3 crack_col = vec3(0.65, 1.00, 0.98);
	if (kingdom_id == 1) {
		aura_col = vec3(1.00, 0.56, 0.14);
		crack_col = vec3(1.00, 0.86, 0.36);
	} else if (kingdom_id == 2) {
		aura_col = vec3(0.48, 0.90, 1.00);
		crack_col = vec3(0.88, 0.98, 1.00);
	} else if (kingdom_id == 3) {
		aura_col = vec3(1.00, 0.84, 0.42);
		crack_col = vec3(1.00, 0.98, 0.78);
	}

	float pulse = 0.5 + 0.5 * sin(TIME * 2.6);
	float aura_strength = (glow_intensity + crack_level * 0.55 + open_progress * 0.95 + tutorial_focus * 0.38) * (0.78 + 0.22 * pulse);
	float halo = smoothstep(0.98, 0.42, r) * aura_strength * 0.48;

	// Sample 3D capsule sprite with kingdom-specific opening deformation
	vec2 tex_uv = (UV - 0.5) * 1.18 + 0.5;
	if (open_progress > 0.001) {
		if (kingdom_id == 0) {
			// Ocean Shell: upper valve parts upward cleanly revealing pearl core
			float split_y = 0.56;
			float lift = open_progress * 0.16;
			if (tex_uv.y < split_y) {
				tex_uv.y += lift;
				tex_uv.x = (tex_uv.x - 0.5) * (1.0 - open_progress * 0.08) + 0.5;
			} else {
				tex_uv.y -= lift * 0.35;
			}
		} else if (kingdom_id == 1) {
			// Phoenix Egg: halves crack apart from fiery center seam
			float dir_x = tex_uv.x < 0.5 ? 1.0 : -1.0;
			tex_uv.x += dir_x * open_progress * 0.08;
			tex_uv.y += (tex_uv.y < 0.48 ? 1.0 : -0.4) * open_progress * 0.07;
		} else if (kingdom_id == 2) {
			// Frozen Crystal: fractures pull outward sharply before shatter
			vec2 dir = normalize(tex_uv - 0.5 + vec2(0.0001));
			tex_uv -= dir * open_progress * 0.11;
		} else {
			// Celestial Lotus: petals bloom/unfurl outward beautifully
			vec2 duv = tex_uv - vec2(0.5, 0.58);
			tex_uv.x = 0.5 + duv.x * (1.0 - open_progress * 0.22);
			tex_uv.y = 0.58 + duv.y * (1.0 + open_progress * 0.14);
		}
	}

	vec4 sp = vec4(0.0);
	if (tex_uv.x >= 0.0 && tex_uv.x <= 1.0 && tex_uv.y >= 0.0 && tex_uv.y <= 1.0) {
		sp = texture(sprite_tex, tex_uv);
	}

	vec3 rgb = aura_col * halo;
	float out_a = halo;

	// Inner radiant pearl/flame/prism core revealed as capsule opens
	if (open_progress > 0.05) {
		float core_glow = smoothstep(0.55, 0.0, r) * open_progress * 0.95;
		rgb += mix(aura_col, vec3(1.0), 0.55) * core_glow;
		out_a = max(out_a, core_glow * 0.85);
	}

	if (sp.a > 0.02) {
		vec3 body = sp.rgb;

		// Subtle breathing inner illumination + specular sweep across capsule surface
		float sweep = smoothstep(0.28, 0.0, abs((centered.x - centered.y * 0.55) - sin(TIME * 1.4) * 0.65));
		body += aura_col * sweep * (0.09 + glow_intensity * 0.16);

		// Progressive magical energy cracks as countdown drops toward 0
		float eff_crack = clamp(crack_level + open_progress * 0.75, 0.0, 1.0);
		if (eff_crack > 0.02) {
			float f = fissure_pattern(centered + vec2(float(kingdom_id) * 0.7));
			float crack_mask = (1.0 - smoothstep(0.014, 0.046 + eff_crack * 0.095, f)) * eff_crack;
			crack_mask *= smoothstep(0.94, 0.22, r);
			body = mix(body, crack_col * (1.2 + 0.3 * pulse), clamp(crack_mask, 0.0, 1.0));
			body += aura_col * crack_mask * 0.42;
		}

		body = mix(body, crack_col, clamp(hit_flash * 0.65 + open_progress * 0.75, 0.0, 1.0));
		rgb = mix(rgb, body, sp.a);
		out_a = max(out_a, sp.a);
	}

	if (tutorial_focus > 0.01) {
		float tut_ring = smoothstep(0.06, 0.0, abs(r - (0.74 + 0.04 * sin(TIME * 4.0))));
		rgb += crack_col * tut_ring * tutorial_focus * 0.60;
		out_a = max(out_a, tut_ring * tutorial_focus * 0.70);
	}

	float fade = 1.0 - smoothstep(0.58, 1.0, open_progress);
	COLOR = vec4(clamp(rgb, 0.0, 1.0), clamp(out_a * fade, 0.0, 1.0));
}
