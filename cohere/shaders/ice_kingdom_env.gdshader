shader_type canvas_item;

// Unified Multi-Biome Ice Kingdom Animated Environment Shader (OpenGL 3.3 GL Compatibility):
// Powers all 8 Ice Kingdom environments (`theme_mode` 0..7)
// using pixel-derived RGB effect masks for snowfall mist, crystal sparkles, frozen caves,
// aurora curtains & lake reflections, frosted floral petals, dragon fissures, and North Star glow
// while keeping central bubble word legibility crisp.

uniform sampler2D base_tex : filter_linear, repeat_disable;
uniform sampler2D effect_mask_tex : filter_linear, repeat_disable;
uniform int theme_mode = 0; // 0:Frost Valley, 1:Crystal Woods, 2:Glacier Palace, 3:Frozen Falls, 4:Aurora Lake, 5:Winter Bloom, 6:Frost Dragon, 7:Eternal Winter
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
	if ((theme_mode == 1 || theme_mode == 5) && m.g > 0.03) {
		// Crystal Woods & Winter Bloom: subtle frozen canopy / frosted vine breeze
		float sway = sin(t * 1.15 + uv.x * 6.5 + uv.y * 4.0) * 0.0018
		           + (noise2(uv * 8.0 + vec2(t * 0.45, t * 0.22)) - 0.5) * 0.0016;
		sample_uv.x += sway * m.g;
		sample_uv.y += sway * 0.35 * m.g;
	} else if (theme_mode == 3 && m.b > 0.04) {
		// Frozen Falls: ultra-soft surface ripple on lower mirror ice pool
		float rpl = (noise2(uv * vec2(18.0, 42.0) + vec2(t * 0.45, -t * 0.25)) - 0.5) * 0.0014;
		sample_uv.x += rpl * m.b;
	} else if (theme_mode == 4 && m.g > 0.04) {
		// Aurora Lake: silky faint water reflection drift across frozen ice surface
		float lr = (noise2(uv * vec2(14.0, 36.0) + vec2(-t * 0.35, t * 0.18)) - 0.5) * 0.0015;
		sample_uv.x += lr * m.g;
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
	} else if (theme_mode == 3) {
		// 3: FROZEN FALLS — icy waterfall frost glaze (R), sapphire ice caves & drifting cold mist (G), mirror pool (B)
		if (m.r > 0.02) {
			float glaze = 0.5 + 0.5 * sin(uv.y * 14.0 - t * 1.15 + noise2(uv * 16.0) * 2.0);
			float icicle_glint = smoothstep(0.72, 0.96, noise2(uv * 38.0 + vec2(0.0, t * 0.4)));
			col += vec3(0.56, 0.95, 1.0) * m.r * (0.10 * glaze + 0.24 * icicle_glint);
		}
		if (m.g > 0.02) {
			float cave_pulse = 0.55 + 0.45 * sin(t * 1.65 + uv.x * 4.0);
			float cold_fog = fbm2(uv * vec2(4.4, 5.8) + vec2(t * 0.065, -t * 0.035));
			col += vec3(0.32, 0.86, 1.0) * m.g * (0.14 * cave_pulse + smoothstep(0.46, 0.82, cold_fog) * 0.10);
		}
		if (m.b > 0.02) {
			float refl = 0.5 + 0.5 * sin(uv.x * 10.0 + t * 0.85 - uv.y * 12.0);
			col += vec3(0.52, 0.92, 0.98) * m.b * refl * 0.10;
		}
	} else if (theme_mode == 4) {
		// 4: AURORA LAKE — flowing green-cyan-violet sky aurora (R), synced mirrored lake glow (G), shoreline mist (B)
		if (m.r > 0.02) {
			float wave = sin(uv.x * 6.5 - t * 0.72 + fbm2(vec2(uv.x * 3.8 + t * 0.12, uv.y * 4.2)) * 3.4);
			float curtain = 0.5 + 0.5 * wave;
			vec3 a_col = mix(vec3(0.36, 0.96, 0.78), vec3(0.68, 0.52, 0.98), 0.5 + 0.5 * sin(uv.x * 4.5 + t * 0.55));
			col += a_col * m.r * (0.12 + 0.20 * curtain);
		}
		if (m.g > 0.02) {
			float rwave = 0.5 + 0.5 * sin(uv.x * 6.5 - t * 0.72 + noise2(uv * 10.0 + vec2(0.0, t * 0.35)) * 2.4);
			vec3 l_col = mix(vec3(0.32, 0.92, 0.82), vec3(0.64, 0.50, 0.95), 0.5 + 0.5 * sin(uv.x * 4.5 + t * 0.55));
			col += l_col * m.g * (0.10 + 0.18 * rwave);
		}
		if (m.b > 0.02) {
			float bmist = fbm2(uv * vec2(5.0, 7.0) + vec2(t * 0.055, -t * 0.02));
			col = mix(col, vec3(0.58, 0.72, 0.88), smoothstep(0.48, 0.84, bmist) * m.b * 0.14);
		}
	} else if (theme_mode == 5) {
		// 5: WINTER BLOOM — shimmering translucent ice petals & sparkling dew (R), frosted canopy glint (G), soft mist (B)
		if (m.r > 0.02) {
			float petal_glow = 0.55 + 0.45 * sin(t * 1.55 + uv.x * 8.0 + uv.y * 6.0);
			float dew_spark = smoothstep(0.74, 0.96, noise2(uv * 40.0 + vec2(sin(t * 0.5) * 0.4, cos(t * 0.45) * 0.4)));
			vec3 bloom_tint = mix(vec3(0.78, 0.74, 1.0), vec3(0.56, 0.96, 0.94), 0.5 + 0.5 * sin(uv.x * 5.0 + t * 0.6));
			col += bloom_tint * m.r * (0.14 * petal_glow + 0.26 * dew_spark);
		}
		if (m.g > 0.02) {
			float frost_rim = smoothstep(0.76, 0.96, noise2(uv * 36.0 + vec2(t * 0.25, -t * 0.2)));
			col += vec3(0.84, 0.92, 1.0) * m.g * frost_rim * 0.14;
		}
		if (m.b > 0.02) {
			float hazy = fbm2(uv * vec2(4.0, 5.2) + vec2(-t * 0.05, t * 0.03));
			col = mix(col, vec3(0.60, 0.66, 0.86), smoothstep(0.44, 0.80, hazy) * m.b * 0.15);
		}
	} else if (theme_mode == 6) {
		// 6: FROST DRAGON REALM — arcane cyan frozen fissures (R), sentinel dragon statues & crystal keep (G), canyon fog (B)
		if (m.r > 0.02) {
			float ley = 0.52 + 0.48 * sin(t * 2.1 + uv.y * 9.0 + sin(uv.x * 8.0));
			float spark = smoothstep(0.74, 0.95, noise2(uv * 34.0 + vec2(0.0, -t * 0.4)));
			col += vec3(0.28, 0.88, 1.0) * m.r * (0.18 * ley + 0.22 * spark);
		}
		if (m.g > 0.02) {
			float glint = 0.5 + 0.5 * sin(t * 1.4 + uv.x * 6.0);
			col += vec3(0.62, 0.90, 1.0) * m.g * (0.08 * glint);
		}
		if (m.b > 0.02) {
			float gorge = fbm2(uv * vec2(3.8, 5.4) + vec2(t * 0.075, -t * 0.025));
			col = mix(col, vec3(0.26, 0.44, 0.64), smoothstep(0.44, 0.82, gorge) * m.b * 0.18);
		}
	} else if (theme_mode == 7) {
		// 7: ETERNAL WINTER — sky aurora & North Star radiance (R), prismatic sapphire obelisk crystals (G), silver mist & marble (B)
		if (m.r > 0.02) {
			float awave = 0.5 + 0.5 * sin(uv.x * 6.2 + t * 0.68 + fbm2(uv * 3.6 + vec2(-t * 0.1, 0.0)) * 3.0);
			vec3 acol = mix(vec3(0.36, 0.95, 0.86), vec3(0.74, 0.58, 1.0), 0.5 + 0.5 * cos(uv.x * 4.2 - t * 0.5));
			float star_d = length((uv - vec2(0.50, 0.14)) * vec2(1.0, 1.77));
			float nstar = exp(-star_d * 10.0) * (0.12 + 0.10 * sin(t * 2.4));
			col += acol * m.r * (0.14 + 0.18 * awave) + vec3(0.90, 0.98, 1.0) * nstar;
		}
		if (m.g > 0.02) {
			float prism = 0.55 + 0.45 * sin(t * 1.85 + floor(uv.x * 5.0) * 1.7 + uv.y * 5.0);
			float facet = smoothstep(0.72, 0.96, noise2(uv * 38.0 + vec2(t * 0.35, -t * 0.25)));
			vec3 pcol = mix(vec3(0.44, 0.92, 1.0), vec3(0.78, 0.72, 1.0), prism);
			col += pcol * m.g * (0.16 * prism + 0.28 * facet);
		}
		if (m.b > 0.02) {
			float mist = fbm2(uv * vec2(4.2, 5.6) + vec2(-t * 0.06, -t * 0.02));
			col += vec3(0.58, 0.80, 0.98) * m.b * smoothstep(0.50, 0.86, mist) * 0.12;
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
