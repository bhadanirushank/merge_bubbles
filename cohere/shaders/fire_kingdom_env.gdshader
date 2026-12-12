shader_type canvas_item;

// Unified Multi-Biome Fire Kingdom Animated Environment Shader (OpenGL 3.3 GL Compatibility):
// Powers the 7 Fire Kingdom expansion environments (`theme_mode` 0..6) using theme-specific
// pixel-derived RGB effect masks and distinct material/lighting/fluid/foliage/atmospheric math,
// while preserving Ember Valley separately and keeping central gameplay crisp for word contrast.

uniform sampler2D base_tex : filter_linear, repeat_disable;
uniform sampler2D effect_mask_tex : filter_linear, repeat_disable;
uniform int theme_mode = 0; // 0:Caverns, 1:Dunes, 2:Temple, 3:Fortress, 4:Forest, 5:Summit, 6:Eternal Sun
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
		p = p * 2.06 + vec2(4.1, 6.7);
		a *= 0.46;
	}
	return v;
}

float flame_tongue(vec2 uv, vec2 anchor, float w_s, float h_s, float phase, float t) {
	vec2 p = (uv - anchor) / vec2(w_s, h_s);
	float up = clamp(-p.y, 0.0, 1.22);
	if (up <= 0.001 || up >= 1.20 || abs(p.x) > 1.7) {
		return 0.0;
	}
	float sway = sin(up * 6.2 - t * 6.4 + phase) * 0.25 * up + sin(up * 10.5 - t * 9.0 + phase * 1.4) * 0.09 * up;
	float turb = fbm2(vec2((p.x - sway) * 3.2 + sin(t * 2.0 + phase) * 0.3, up * 4.0 + t * 3.3 + phase));
	float taper = mix(1.0, 0.10, smoothstep(0.0, 1.02, up));
	float dx = abs(p.x - sway + (turb - 0.5) * 0.65);
	float env = (1.0 - smoothstep(taper * 0.25, taper * 1.15, dx)) * smoothstep(0.0, 0.12, up) * (1.0 - smoothstep(0.40, 1.14, up));
	return clamp(env * (0.58 + 0.68 * turb), 0.0, 1.0);
}

void fragment() {
	vec2 uv = UV;
	float t = anim_time;

	vec3 m = texture(effect_mask_tex, uv).rgb;
	vec2 sample_uv = uv;

	// Localized distortion per biome (never smears center bubbles or crisp rock edges globally)
	if (theme_mode == 0 || theme_mode == 3 || theme_mode == 5) {
		// Molten Caverns, Obsidian Fortress, Dragon's Summit: subtle heat shimmer strictly over lava R/G
		float hot = clamp(max(m.r, m.g * 0.75), 0.0, 1.0);
		if (hot > 0.03) {
			float h1 = noise2(uv * vec2(24.0, 34.0) + vec2(0.0, t * 2.4)) - 0.5;
			sample_uv.x += h1 * 0.0020 * hot;
			sample_uv.y += (noise2(uv * vec2(16.0, 22.0) - vec2(t * 0.3, t * 1.8)) - 0.5) * 0.0014 * hot;
		}
	} else if (theme_mode == 1) {
		// Crimson Dunes: localized mirage shimmer above horizon/rock crevices (B mask)
		if (m.b > 0.05) {
			float mirage = noise2(uv * vec2(18.0, 42.0) + vec2(t * 1.1, t * 2.1)) - 0.5;
			sample_uv.x += mirage * 0.0016 * m.b;
			sample_uv.y += mirage * 0.0010 * m.b;
		}
	} else if (theme_mode == 4) {
		// Blazing Forest: gentle living wind sway strictly inside upper foliage canopy (G mask)
		if (m.g > 0.03) {
			float breeze = sin(t * 1.25 + uv.x * 7.5 + uv.y * 5.0) * 0.0022 + (noise2(uv * 9.0 + vec2(t * 0.55, t * 0.25)) - 0.5) * 0.0025;
			sample_uv.x += breeze * m.g;
			sample_uv.y += breeze * 0.45 * m.g;
		}
	} else if (theme_mode == 2 || theme_mode == 6) {
		// Phoenix Temple & Eternal Sun: ultra-mild shimmer over molten gold channels / falls
		if (m.r > 0.05) {
			float shimmer = noise2(uv * vec2(22.0, 30.0) + vec2(0.0, t * 2.0)) - 0.5;
			sample_uv.x += shimmer * 0.0014 * m.r;
		}
	}

	vec3 col = texture(base_tex, clamp(sample_uv, 0.001, 0.999)).rgb;

	if (theme_mode == 0) {
		// 0: MOLTEN CAVERNS — cave waterfalls (R), glowing floor pools (G), faceted amber crystals (B), vault steam
		if (m.r > 0.02) {
			float ribbon = fbm2(vec2(uv.x * 24.0 + noise2(vec2(uv.x * 10.0, uv.y * 8.0 - t * 0.7)) * 0.7, uv.y * 15.0 - t * 2.4));
			float hot = smoothstep(0.38, 0.82, ribbon);
			vec3 fcol = mix(vec3(0.95, 0.30, 0.06), vec3(1.0, 0.88, 0.46), hot);
			col = mix(col, fcol, m.r * (0.45 + 0.40 * hot));
			col += vec3(1.0, 0.65, 0.20) * m.r * smoothstep(0.60, 0.94, ribbon) * 0.28;
		}
		if (m.g > 0.02) {
			float p1 = fbm2(uv * vec2(12.0, 15.0) + vec2(t * 0.16, -t * 0.11));
			float vein = smoothstep(0.32, 0.76, p1);
			vec3 crust = mix(vec3(0.22, 0.06, 0.05), vec3(1.0, 0.40, 0.08), vein);
			col = mix(col, mix(col, crust, 0.58) + vec3(1.0, 0.85, 0.42) * smoothstep(0.64, 0.92, p1) * 0.26, m.g * 0.85);
		}
		if (m.b > 0.02) {
			float cryst_pulse = 0.55 + 0.45 * sin(t * 1.45 + floor(uv.x * 5.0) * 2.1 + floor(uv.y * 6.0) * 1.7);
			float facet_spark = smoothstep(0.66, 0.94, noise2(uv * 28.0 + vec2(sin(t * 0.6) * 0.4, cos(t * 0.5) * 0.4)));
			col += vec3(1.0, 0.74, 0.24) * m.b * (0.20 * cryst_pulse + 0.26 * facet_spark);
		}
		float vault_steam = (1.0 - smoothstep(0.08, 0.38, uv.y)) * smoothstep(0.14, 0.40, abs(uv.x - 0.5));
		if (vault_steam > 0.02) {
			float st_n = fbm2(uv * vec2(4.2, 5.5) + vec2(sin(t * 0.3) * 0.18, -t * 0.09));
			col = mix(col, vec3(0.32, 0.25, 0.26), smoothstep(0.42, 0.78, st_n) * vault_steam * 0.22);
		}
	} else if (theme_mode == 1) {
		// 1: CRIMSON DUNES — drifting sand-crest wind sheen (G), molten veins (R), warm dusk sun glow (B)
		if (m.g > 0.02) {
			float wind = fbm2(vec2(uv.x * 7.5 - t * 0.42, uv.y * 14.0 + sin(uv.x * 4.0) * 0.6));
			float sand_sheen = smoothstep(0.46, 0.82, wind) * m.g;
			col += vec3(0.95, 0.54, 0.30) * sand_sheen * 0.13;
		}
		if (m.r > 0.02) {
			float mag = fbm2(uv * vec2(15.0, 18.0) + vec2(t * 0.22, -t * 0.18));
			col += vec3(1.0, 0.72, 0.24) * m.r * (0.22 + 0.38 * smoothstep(0.45, 0.88, mag));
		}
		float dusk_pulse = 0.06 + 0.04 * sin(t * 0.75);
		col += vec3(1.0, 0.68, 0.38) * m.b * dusk_pulse;
	} else if (theme_mode == 2) {
		// 2: PHOENIX TEMPLE — surging ritual floor channels (R), side brazier flames (G), warm arch god-rays (B)
		if (m.r > 0.02) {
			// Forward-moving arcane runes/gold energy surging forward along left/right channels
			float flow = sin(uv.y * 28.0 + t * 2.8) * 0.5 + 0.5;
			float core = fbm2(vec2(uv.x * 18.0, uv.y * 16.0 + t * 1.4));
			vec3 ritual = mix(vec3(1.0, 0.54, 0.14), vec3(1.0, 0.92, 0.58), smoothstep(0.35, 0.85, core * 0.65 + flow * 0.35));
			col = mix(col, ritual, m.r * 0.55) + vec3(1.0, 0.86, 0.42) * m.r * flow * 0.24;
		}
		// Organic brazier flames directly over temple side ledges
		float fl = 0.0;
		fl += flame_tongue(uv, vec2(0.115, 0.485), 0.028, 0.065, 0.3, t);
		fl += flame_tongue(uv, vec2(0.200, 0.548), 0.024, 0.056, 2.0, t);
		fl += flame_tongue(uv, vec2(0.305, 0.718), 0.020, 0.046, 3.6, t);
		fl += flame_tongue(uv, vec2(0.892, 0.490), 0.028, 0.065, 1.5, t);
		fl += flame_tongue(uv, vec2(0.800, 0.548), 0.024, 0.056, 4.4, t);
		fl += flame_tongue(uv, vec2(0.685, 0.718), 0.020, 0.046, 5.5, t);
		fl = clamp(fl, 0.0, 1.0);
		if (fl > 0.01) {
			vec3 fcol = mix(vec3(1.0, 0.46, 0.08), vec3(1.0, 0.94, 0.60), smoothstep(0.35, 0.90, fl));
			col += fcol * fl * 0.52;
		}
		float beam = smoothstep(0.38, 0.0, abs(sin((uv.x + uv.y * 0.14 - 0.5) * 9.0 + t * 0.14))) * m.b;
		col += vec3(1.0, 0.82, 0.46) * beam * (0.09 + 0.04 * sin(t * 0.8));
	} else if (theme_mode == 3) {
		// 3: OBSIDIAN FORTRESS — gargoyle spouts (R), swirling moat (G), flickering windows/cracks (B), brooding top smoke
		if (m.r > 0.02) {
			float spout = fbm2(vec2(uv.x * 32.0, uv.y * 18.0 - t * 2.8));
			col = mix(col, mix(vec3(0.95, 0.32, 0.05), vec3(1.0, 0.88, 0.48), smoothstep(0.38, 0.82, spout)), m.r * 0.65);
			col += vec3(1.0, 0.66, 0.18) * m.r * smoothstep(0.56, 0.92, spout) * 0.32;
		}
		if (m.g > 0.02) {
			float moat_n = fbm2(uv * vec2(11.0, 16.0) + vec2(t * 0.24, sin(t * 0.4) * 0.12));
			float hot = smoothstep(0.35, 0.78, moat_n);
			col = mix(col, mix(vec3(0.24, 0.06, 0.06), vec3(1.0, 0.52, 0.10), hot), m.g * 0.68);
			col += vec3(1.0, 0.88, 0.46) * m.g * smoothstep(0.68, 0.95, moat_n) * 0.25;
		}
		if (m.b > 0.02) {
			float flick = 0.65 + 0.35 * sin(t * 4.2 + floor(uv.y * 12.0) * 2.7 + floor(uv.x * 6.0) * 3.1) * (0.85 + 0.15 * sin(t * 11.3));
			col += vec3(1.0, 0.54, 0.12) * m.b * flick * 0.24;
		}
		float top_smoke = (1.0 - smoothstep(0.06, 0.38, uv.y));
		if (top_smoke > 0.02) {
			float sc = fbm2(uv * vec2(4.0, 6.0) + vec2(t * 0.045, -t * 0.02));
			col = mix(col, vec3(0.18, 0.11, 0.19), smoothstep(0.45, 0.82, sc) * top_smoke * 0.18);
		}
	} else if (theme_mode == 4) {
		// 4: BLAZING FOREST — amber forest brooks (R), living sunlit canopy rays + breathing magic flora/veins (B)
		if (m.r > 0.02) {
			float stream = fbm2(vec2(uv.x * 16.0 + t * 0.6, uv.y * 18.0 - t * 1.4));
			col += vec3(1.0, 0.76, 0.28) * m.r * (0.18 + 0.32 * smoothstep(0.48, 0.86, stream));
		}
		if (m.b > 0.02) {
			float bloom = 0.55 + 0.45 * sin(t * 1.85 + uv.x * 11.0 + uv.y * 9.0);
			col += vec3(1.0, 0.68, 0.20) * m.b * bloom * 0.28;
		}
		// Warm slanted forest sunbeams from top-left
		float slant = (uv.x * 0.75 - uv.y * 0.55);
		float sunbeams = smoothstep(0.42, 0.0, abs(sin(slant * 11.0 + t * 0.15))) * (1.0 - smoothstep(0.10, 0.56, uv.y));
		col += vec3(1.0, 0.84, 0.44) * sunbeams * (0.09 + 0.04 * sin(t * 0.7));
	} else if (theme_mode == 5) {
		// 5: DRAGON'S SUMMIT — lava cliff cascades (R), glowing eclipse corona flares (G), drifting valley mist (B)
		if (m.r > 0.02) {
			float fall = fbm2(vec2(uv.x * 26.0, uv.y * 15.0 - t * 2.5));
			float rib = smoothstep(0.38, 0.82, fall);
			col = mix(col, mix(vec3(0.95, 0.30, 0.06), vec3(1.0, 0.88, 0.46), rib), m.r * 0.62);
			col += vec3(1.0, 0.68, 0.20) * m.r * smoothstep(0.60, 0.94, fall) * 0.28;
		}
		if (m.g > 0.02) {
			float angle = atan(uv.y - 0.158, uv.x - 0.50);
			float flare = 0.55 + 0.45 * sin(angle * 7.0 + t * 1.1) * cos(angle * 3.0 - t * 0.75);
			col += vec3(1.0, 0.58, 0.16) * m.g * (0.20 + 0.26 * flare);
		}
		if (m.b > 0.02) {
			float mist = fbm2(uv * vec2(3.6, 5.2) + vec2(t * 0.055, sin(t * 0.2) * 0.03));
			col = mix(col, vec3(0.26, 0.20, 0.23), smoothstep(0.44, 0.82, mist) * m.b * 0.18);
		}
	} else {
		// 6: ETERNAL SUN — cascading molten liquid gold waterfalls (R), solar corona & zenith clouds (G), lower golden mist (B)
		if (m.r > 0.02) {
			float gold_fall = fbm2(vec2(uv.x * 24.0 + noise2(vec2(uv.x * 9.0, uv.y * 8.0 - t * 0.5)) * 0.6, uv.y * 15.0 - t * 2.35));
			float sheen = smoothstep(0.36, 0.84, gold_fall);
			vec3 liq_gold = mix(vec3(0.96, 0.68, 0.20), vec3(1.0, 0.96, 0.74), sheen);
			col = mix(col, liq_gold, m.r * (0.40 + 0.42 * sheen));
			col += vec3(1.0, 0.92, 0.60) * m.r * smoothstep(0.64, 0.95, gold_fall) * 0.26;
		}
		if (m.g > 0.02) {
			vec2 sun_off = vec2(uv.x - 0.50, (uv.y - 0.145) * 1.7778);
			float sun_r = length(sun_off);
			float outside_orb = smoothstep(0.055, 0.135, sun_r);
			float angle = atan(sun_off.y, sun_off.x);
			float rays = (0.5 + 0.5 * sin(angle * 8.0 - t * 0.35)) * outside_orb;
			float cloud_wisp = fbm2(uv * vec2(4.2, 5.0) + vec2(t * 0.035, 0.0));
			col += vec3(1.0, 0.88, 0.58) * m.g * (0.12 * rays + 0.10 * smoothstep(0.45, 0.85, cloud_wisp) * smoothstep(0.06, 0.14, sun_r));
		}
		if (m.b > 0.02) {
			float mist = fbm2(uv * vec2(4.5, 6.0) + vec2(-t * 0.045, -t * 0.03));
			col += vec3(1.0, 0.82, 0.48) * m.b * smoothstep(0.42, 0.84, mist) * 0.14;
		}
	}

	// Calm dark central corridor scrim for crisp white bubble typography contrast during gameplay
	float center_mask = smoothstep(0.48, 0.18, abs(uv.x - 0.5)) * smoothstep(0.10, 0.26, uv.y) * smoothstep(0.90, 0.72, uv.y);
	col = mix(col, vec3(0.10, 0.065, 0.085), clamp(scene_dim * (0.44 + 0.56 * center_mask), 0.0, 0.48));

	vec2 vuv = uv - vec2(0.5);
	col *= clamp(1.0 - dot(vuv, vuv) * 0.28, 0.84, 1.0);

	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
