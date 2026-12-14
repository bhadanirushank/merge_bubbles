shader_type canvas_item;

// Unified Multi-Biome Ice Kingdom Animated Environment Shader (OpenGL 3.3 GL Compatibility):
// Powers the completed Ice Kingdom environments (`theme_mode` 0..2: Frost Valley, Crystal Woods, Glacier Palace)
// using pixel-derived RGB effect masks for snowfall mist, crystal sparkles, reflected light pulses,
// cold canopy breeze, and palace window shimmer while preserving central bubble word legibility.

uniform sampler2D base_tex : filter_linear, repeat_disable;
uniform sampler2D effect_mask_tex : filter_linear, repeat_disable;
uniform int theme_mode = 0; // 0:Frost Valley, 1:Crystal Woods, 2:Glacier Palace
uniform float anim_time = 0.0;
uniform float scene_dim = 0.20;
uniform vec2 viewport_size = vec2(540.0, 960.0);

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
	           mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm2(vec2 p) {
	float v = 0.0;
	float a = 0.54;
	for (int i = 0; i < 3; i++) {
		v += noise2(p) * a;
		p = p * 2.05 + vec2(3.7, 7.1);
		a *= 0.46;
	}
	return v;
}

void fragment() {
	vec2 uv = UV;
	float t = anim_time;

	vec3 m = texture(effect_mask_tex, uv).rgb;
	vec2 sample_uv = uv;

	// Localized gentle cold-wind branch/mist motion (strictly masked away from crisp central silhouette/bubbles)
	if (theme_mode == 1 && m.g > 0.03) {
		// Crystal Woods: subtle frozen canopy & icy branch breeze
		float sway = sin(t * 1.15 + uv.x * 6.5 + uv.y * 4.0) * 0.0018
		           + (noise2(uv * 8.0 + vec2(t * 0.45, t * 0.22)) - 0.5) * 0.0016;
		sample_uv.x += sway * m.g;
		sample_uv.y += sway * 0.35 * m.g;
	}

	vec3 col = texture(base_tex, clamp(sample_uv, 0.001, 0.999)).rgb;

	if (theme_mode == 0) {
		// 0: FROST VALLEY — cliff ice sparkle (R), drifting cold valley mist (G), gentle sunlit haze (B)
		if (m.r > 0.02) {
			float glint_wave = 0.5 + 0.5 * sin(t * 1.8 + uv.y * 12.0 + uv.x * 7.0);
			float ice_sp = smoothstep(0.72, 0.96, noise2(uv * 36.0 + vec2(sin(t * 0.5) * 0.5, cos(t * 0.45) * 0.5)));
			col += vec3(0.54, 0.92, 1.0) * m.r * (0.08 * glint_wave + 0.26 * ice_sp);
		}
		if (m.g > 0.02) {
			float mist_n = fbm2(uv * vec2(4.2, 6.0) + vec2(-t * 0.075, sin(t * 0.28) * 0.04));
			float wisp = smoothstep(0.42, 0.80, mist_n) * m.g;
			col = mix(col, vec3(0.68, 0.82, 0.92), wisp * 0.16);
		}
		if (m.b > 0.02) {
			float sun_ray = smoothstep(0.32, 0.0, abs(sin((uv.x * 0.85 + uv.y * 0.55) * 7.5 - t * 0.12))) * m.b;
			col += vec3(1.0, 0.92, 0.82) * sun_ray * (0.07 + 0.04 * sin(t * 0.85));
		}
	} else if (theme_mode == 1) {
		// 1: CRYSTAL WOODS — pulsing glowing cyan crystals (R), branch frost shimmer (G), reflected snow light + moon mist (B)
		if (m.r > 0.02) {
			float pulse = 0.55 + 0.45 * sin(t * 1.7 + floor(uv.x * 6.0) * 1.9 + uv.y * 4.0);
			float facet = smoothstep(0.70, 0.95, noise2(uv * 32.0 + vec2(t * 0.35, -t * 0.25)));
			col += vec3(0.40, 0.94, 1.0) * m.r * (0.16 * pulse + 0.28 * facet);
		}
		if (m.g > 0.02) {
			float rime = smoothstep(0.78, 0.97, noise2(uv * 42.0 + vec2(sin(t * 0.7) * 0.3, cos(t * 0.6) * 0.3)));
			col += vec3(0.78, 0.96, 1.0) * m.g * rime * 0.14;
		}
		if (m.b > 0.02) {
			float refl = 0.5 + 0.5 * sin(t * 1.35 + uv.x * 5.0 - uv.y * 4.0);
			float cold_mist = fbm2(uv * vec2(4.6, 5.2) + vec2(t * 0.06, -t * 0.03));
			col += vec3(0.46, 0.84, 1.0) * m.b * (0.08 * refl + smoothstep(0.50, 0.86, cold_mist) * 0.08);
		}
	} else if (theme_mode == 2) {
		// 2: GLACIER PALACE — illuminated crystal windows (R), mirror floor shimmer (G), cold twilight light beams (B)
		if (m.r > 0.02) {
			float win_pulse = 0.62 + 0.38 * sin(t * 1.55 + floor(uv.y * 10.0) * 2.1 + floor(uv.x * 5.0) * 1.7);
			float cryst_glint = smoothstep(0.74, 0.96, noise2(uv * 34.0 + vec2(sin(t * 0.45) * 0.3, -cos(t * 0.4) * 0.3)));
			col += vec3(0.62, 0.94, 1.0) * m.r * (0.14 * win_pulse + 0.22 * cryst_glint);
		}
		if (m.g > 0.02) {
			float floor_sheen = fbm2(vec2(uv.x * 10.0 + t * 0.12, uv.y * 16.0 - t * 0.08));
			col += vec3(0.68, 0.92, 1.0) * m.g * smoothstep(0.52, 0.88, floor_sheen) * 0.11;
		}
		if (m.b > 0.02) {
			float shaft = smoothstep(0.36, 0.0, abs(sin((uv.x * 0.72 + uv.y * 0.52 - 0.2) * 8.0 + t * 0.11))) * m.b;
			col += vec3(0.72, 0.86, 1.0) * shaft * (0.08 + 0.04 * sin(t * 0.9));
		}
	}

	// Calm central bubble-legibility dim during active gameplay (preserves crisp white/gold word contrast)
	if (scene_dim > 0.005) {
		float center_w = 1.0 - smoothstep(0.20, 0.56, length((uv - vec2(0.5, 0.54)) * vec2(1.0, 0.86)));
		float dim_k = scene_dim * mix(0.45, 1.15, center_w);
		col = mix(col, vec3(0.05, 0.11, 0.20), clamp(dim_k, 0.0, 0.50));
	}

	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
