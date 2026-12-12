shader_type canvas_item;

// Ember Valley Animated Volcanic Environment Shader (OpenGL 3.3 GL Compatibility):
// Layers realistic molten lava flow, cascading lava waterfalls, natural edge flames,
// glowing rock fissures, rock bounce lighting, localized heat shimmer, and subtle smoke
// directly onto the painted basalt canyon artwork while keeping the central gameplay
// corridor calm and dark for crystal-clear word bubble readability.

uniform sampler2D base_tex : filter_linear, repeat_disable;
uniform sampler2D lava_mask_tex : filter_linear, repeat_disable; // R=waterfall, G=molten pools/fissures, B=rock bounce halo
uniform float anim_time = 0.0;
uniform float scene_dim = 0.20;
uniform float quality_level = 1.0; // 1.0 = full mobile effect, 0.5 = lightweight fallback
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

float fbm3(vec2 p) {
	float v = 0.0;
	float a = 0.52;
	for (int i = 0; i < 3; i++) {
		v += noise2(p) * a;
		p = p * 2.07 + vec2(3.1, 7.4);
		a *= 0.48;
	}
	return v;
}

float flame_tongue(vec2 uv, vec2 anchor, float width_s, float height_s, float phase, float t) {
	vec2 p = (uv - anchor) / vec2(width_s, height_s);
	// Upward-rising sinuous organic flame above anchor (p.y negative upward)
	float up = clamp(-p.y, 0.0, 1.25);
	if (up <= 0.001 || up >= 1.24 || abs(p.x) > 1.8) {
		return 0.0;
	}
	float sway = sin(up * 6.4 - t * 6.8 + phase) * 0.28 * up + sin(up * 11.0 - t * 9.5 + phase * 1.7) * 0.10 * up;
	float turb = fbm3(vec2((p.x - sway) * 3.4 + sin(t * 2.1 + phase) * 0.35, up * 4.2 + t * 3.6 + phase));
	float taper = mix(1.05, 0.08, smoothstep(0.0, 1.05, up));
	float dx = abs(p.x - sway + (turb - 0.5) * 0.72);
	float env = (1.0 - smoothstep(taper * 0.25, taper * 1.15, dx)) * smoothstep(0.0, 0.12, up) * (1.0 - smoothstep(0.38, 1.15, up));
	return clamp(env * (0.55 + 0.72 * turb), 0.0, 1.0);
}

void fragment() {
	vec2 uv = UV;
	float t = anim_time;

	vec3 m = texture(lava_mask_tex, uv).rgb;
	float wf_mask = m.r;
	float lava_mask = m.g;
	float halo_mask = m.b;

	// 1. Localized subtle heat distortion strictly over/above hot cliff waterfalls & bottom pools
	vec2 sample_uv = uv;
	if (quality_level > 0.65) {
		float center_calm = smoothstep(0.24, 0.40, abs(uv.x - 0.5));
		float hot_zone = clamp(max(wf_mask, halo_mask * 0.85) * mix(center_calm, 1.0, smoothstep(0.76, 0.90, uv.y)), 0.0, 1.0);
		if (hot_zone > 0.02) {
			float h1 = noise2(uv * vec2(26.0, 38.0) + vec2(0.0, t * 2.6)) - 0.5;
			float h2 = noise2(uv * vec2(15.0, 22.0) - vec2(t * 0.4, t * 1.9)) - 0.5;
			sample_uv.x += (h1 * 0.6 + h2 * 0.4) * 0.0024 * hot_zone;
			sample_uv.y += h2 * 0.0018 * hot_zone;
		}
	}

	vec3 base_col = texture(base_tex, clamp(sample_uv, 0.001, 0.999)).rgb;
	vec3 m_dist = texture(lava_mask_tex, clamp(sample_uv, 0.001, 0.999)).rgb;
	wf_mask = max(wf_mask * 0.45, m_dist.r);
	lava_mask = max(lava_mask * 0.45, m_dist.g);

	// 2. Natural flowing molten lava channels & dark cooling crust modulation inside pools/fissures
	float pool_only = clamp(lava_mask - wf_mask * 0.65, 0.0, 1.0);
	if (pool_only > 0.02) {
		float flow_n = fbm3(uv * vec2(12.5, 15.5) + vec2(t * 0.20, -t * 0.13));
		float crust_n = fbm3(uv * vec2(21.0, 23.0) - vec2(t * 0.11, t * 0.16));
		float vein = smoothstep(0.28, 0.74, mix(flow_n, crust_n, 0.45));
		vec3 dark_crust = vec3(0.20, 0.055, 0.05);
		vec3 molten_mid = vec3(1.0, 0.36, 0.07);
		vec3 molten_core = vec3(1.0, 0.88, 0.48);
		vec3 synth_lava = mix(dark_crust, molten_mid, vein);
		synth_lava = mix(synth_lava, molten_core, smoothstep(0.60, 0.90, flow_n));
		base_col = mix(base_col, mix(base_col, synth_lava, 0.68) + molten_core * smoothstep(0.65, 0.92, flow_n) * 0.28, pool_only * 0.88);
	}

	// 3. Continuously falling lava waterfalls with incandescent streaks & rock impact shimmer
	if (wf_mask > 0.02) {
		float fall_u = uv.x * 26.0 + noise2(vec2(uv.x * 12.0, uv.y * 8.0 - t * 0.85)) * 0.95;
		float fall_streak = fbm3(vec2(fall_u, uv.y * 14.0 - t * 2.55));
		float hot_ribbon = smoothstep(0.36, 0.80, fall_streak);
		vec3 fall_col = mix(vec3(0.96, 0.28, 0.05), vec3(1.0, 0.88, 0.48), hot_ribbon);
		base_col = mix(base_col, fall_col, wf_mask * (0.48 + 0.44 * hot_ribbon));
		// Gentle incandescent impact bloom where streams strike rock steps
		base_col += vec3(1.0, 0.64, 0.20) * wf_mask * smoothstep(0.58, 0.94, fall_streak) * 0.34;
	}

	// 4. Out-of-phase glowing rock fissure & bounced rock light illumination (never global tint!)
	float fissure_phase = 0.62 + 0.38 * sin(t * 1.65 + floor(uv.x * 7.0) * 1.9 + floor(uv.y * 9.0) * 2.3);
	float bounce_amt = clamp(halo_mask - lava_mask * 0.8, 0.0, 1.0);
	base_col += vec3(0.98, 0.34, 0.08) * bounce_amt * fissure_phase * 0.20;

	// 5. Animated natural flames licking upward out of cliff vents & pool rims (rich crimson-amber-gold)
	float flame_acc = 0.0;
	flame_acc += flame_tongue(uv, vec2(0.085, 0.440), 0.028, 0.072, 0.4, t);
	flame_acc += flame_tongue(uv, vec2(0.115, 0.560), 0.030, 0.078, 2.1, t);
	flame_acc += flame_tongue(uv, vec2(0.185, 0.725), 0.034, 0.088, 3.8, t);
	flame_acc += flame_tongue(uv, vec2(0.240, 0.895), 0.040, 0.095, 1.4, t);
	flame_acc += flame_tongue(uv, vec2(0.920, 0.510), 0.026, 0.068, 4.9, t);
	flame_acc += flame_tongue(uv, vec2(0.840, 0.745), 0.032, 0.082, 2.9, t);
	flame_acc += flame_tongue(uv, vec2(0.825, 0.905), 0.038, 0.090, 5.6, t);
	flame_acc = clamp(flame_acc, 0.0, 1.0);
	if (flame_acc > 0.01) {
		vec3 flame_crimson = vec3(0.92, 0.22, 0.04);
		vec3 flame_amber = vec3(1.0, 0.56, 0.12);
		vec3 flame_heart = vec3(1.0, 0.92, 0.54);
		vec3 fcol = mix(flame_crimson, flame_amber, smoothstep(0.12, 0.55, flame_acc));
		fcol = mix(fcol, flame_heart, smoothstep(0.65, 0.96, flame_acc));
		base_col += fcol * pow(flame_acc, 1.15) * 0.54;
	}

	// 6. Upper caldera sunbeams & subtle edge volcanic smoke plumes (central board stays crisp/calm)
	float beam_mask = smoothstep(0.35, 0.0, abs(sin((uv.x + uv.y * 0.18 - 0.5) * 9.5 + t * 0.16))) * exp(-uv.y * 3.1);
	base_col += vec3(1.0, 0.72, 0.36) * beam_mask * (0.06 + 0.03 * sin(t * 0.75));

	float edge_smoke_zone = smoothstep(0.22, 0.44, abs(uv.x - 0.5)) * smoothstep(0.25, 0.78, uv.y);
	if (edge_smoke_zone > 0.02) {
		float sm_n = fbm3(uv * vec2(4.5, 6.5) + vec2(sin(t * 0.25) * 0.12, -t * 0.11));
		float smoke = smoothstep(0.44, 0.78, sm_n) * edge_smoke_zone;
		base_col = mix(base_col, vec3(0.22, 0.14, 0.15), smoke * 0.24);
	}

	// 7. Keep gameplay center dark & clean for bubble typography contrast during play
	float center_mask = smoothstep(0.50, 0.18, abs(uv.x - 0.5)) * smoothstep(0.10, 0.26, uv.y) * smoothstep(0.90, 0.72, uv.y);
	base_col = mix(base_col, vec3(0.11, 0.075, 0.09), clamp(scene_dim * (0.48 + 0.52 * center_mask), 0.0, 0.46));

	vec2 vuv = uv - vec2(0.5);
	base_col *= clamp(1.0 - dot(vuv, vuv) * 0.32, 0.82, 1.0);

	COLOR = vec4(clamp(base_col, 0.0, 1.0), 1.0);
}
