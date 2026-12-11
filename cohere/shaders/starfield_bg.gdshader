shader_type canvas_item;

// Ocean Kingdom underwater environment shader.
// Blends optional painted 9:16 ocean world artwork with live animated caustic sun rays,
// gentle underwater depth haze, and softly drifting bioluminescent pearl motes & bubbles.

uniform vec4 top_color : source_color = vec4(0.039, 0.557, 0.643, 1.0);
uniform vec4 mid_color : source_color = vec4(0.027, 0.306, 0.420, 1.0);
uniform vec4 glow_color : source_color = vec4(0.259, 0.851, 0.816, 1.0);
uniform vec4 star_tint : source_color = vec4(0.914, 1.0, 0.973, 1.0);
uniform sampler2D nebula_tex : filter_linear, repeat_enable;
uniform sampler2D scene_tex : filter_linear, repeat_disable;
uniform float has_scene_tex = 0.0;
uniform float scene_dim = 0.22;
uniform vec2 viewport_size = vec2(540.0, 960.0);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float water_wave(vec2 uv, float t) {
	float w1 = sin(uv.x * 11.0 + uv.y * 2.5 + t * 0.72);
	float w2 = cos(uv.x * 6.5 - uv.y * 3.8 - t * 0.54);
	return (w1 + w2) * 0.5;
}

float light_shafts(vec2 uv, float t) {
	float skew = uv.x + uv.y * 0.22 - 0.50;
	float s1 = smoothstep(0.28, 0.0, abs(sin(skew * 10.5 + t * 0.24)));
	float s2 = smoothstep(0.38, 0.0, abs(sin(skew * 5.8 - t * 0.16 + 1.2)));
	float fade_y = exp(-uv.y * 1.95) * smoothstep(0.0, 0.12, 1.0 - uv.y);
	return (s1 * 0.55 + s2 * 0.45) * fade_y;
}

float ocean_bubble_motes(vec2 px_coord, float cell_size, float speed_y, float density, float t) {
	vec2 shifted = px_coord + vec2(sin(px_coord.y * 0.015 + t * 0.85) * 9.0, t * speed_y);
	vec2 id = floor(shifted / cell_size);
	vec2 gv = fract(shifted / cell_size) - 0.5;
	float rnd = hash21(id);
	if (rnd > density) {
		return 0.0;
	}
	vec2 off = vec2(hash21(id + 13.7) - 0.5, hash21(id + 41.2) - 0.5) * 0.58;
	float d = length(gv - off);
	float rad = mix(0.055, 0.135, hash21(id + 71.1));
	float twinkle = 0.62 + 0.38 * sin(t * 1.8 + rnd * 19.0);
	float rim = smoothstep(rad, rad * 0.55, d) * smoothstep(rad * 0.15, rad * 0.85, d);
	float core = (1.0 - smoothstep(rad * 0.2, rad * 0.9, d)) * 0.45;
	return (rim * 0.85 + core) * twinkle;
}

void fragment() {
	vec2 uv = UV;
	float t = TIME;

	// 1. Serene vertical ocean depth gradient + subtle wave caustics
	vec3 bg = mix(top_color.rgb, mid_color.rgb, smoothstep(0.0, 0.56, uv.y));
	vec3 deep_abyss = mid_color.rgb * 0.52 + vec3(0.010, 0.045, 0.085);
	bg = mix(bg, deep_abyss, smoothstep(0.50, 0.98, uv.y));

	// 2. Blend painted 9:16 Ocean World artwork when available
	if (has_scene_tex > 0.5) {
		vec2 tex_uv = uv;
		// Subtle underwater heat/current shimmer (kept imperceptible to prevent motion sickness)
		tex_uv.x += sin(uv.y * 7.0 + t * 0.48) * 0.0018 * (1.0 - uv.y * 0.5);
		vec3 art = texture(scene_tex, clamp(tex_uv, 0.002, 0.998)).rgb;
		// Soften center mid-field cleanly for high-contrast white bubble readability
		float center_mask = smoothstep(0.55, 0.18, abs(uv.x - 0.5)) * smoothstep(0.08, 0.25, uv.y) * smoothstep(0.92, 0.72, uv.y);
		art = mix(art, bg * 0.92, clamp(scene_dim * (0.55 + 0.45 * center_mask), 0.0, 0.65));
		bg = mix(bg, art, 0.94);
	} else {
		// Soft layered ocean current texture & volumetric underwater glow
		vec2 neb_uv1 = uv * vec2(1.0, 1.35) + vec2(t * 0.005, -t * 0.007);
		vec2 neb_uv2 = uv * vec2(1.2, 0.9) - vec2(t * 0.004, t * 0.006);
		float wave_n = water_wave(uv, t) * 0.03;
		float n1 = texture(nebula_tex, neb_uv1 + wave_n).r;
		float n2 = texture(nebula_tex, neb_uv2).r;
		float flow = clamp(n1 * 0.58 + n2 * 0.42, 0.0, 1.0);
		bg += glow_color.rgb * flow * 0.22 * exp(-uv.y * 0.7);
	}

	// 3. Animated sunlit ocean caustic rays from surface
	float shafts = light_shafts(uv, t);
	bg += mix(glow_color.rgb, vec3(1.0, 0.94, 0.78), 0.25) * shafts * (has_scene_tex > 0.5 ? 0.14 : 0.26);

	// 4. Tiny suspended pearl motes and soft rising micro-bubbles
	vec2 px = uv * viewport_size;
	float m1 = ocean_bubble_motes(px, 95.0, 15.0, 0.22, t);
	float m2 = ocean_bubble_motes(px + vec2(37.0, 19.0), 155.0, 22.0, 0.14, t);
	float m3 = ocean_bubble_motes(px + vec2(11.0, 83.0), 58.0, 9.0, 0.12, t);
	bg += star_tint.rgb * (m1 * 0.26 + m2 * 0.34 + m3 * 0.16);

	// 5. Gentle abyssal vignette so HUD & board remain visually framed
	vec2 vuv = uv - vec2(0.5);
	float vig = clamp(1.0 - dot(vuv, vuv) * 0.45, 0.74, 1.0);
	bg *= vig;

	COLOR = vec4(clamp(bg, 0.0, 1.0), 1.0);
}
