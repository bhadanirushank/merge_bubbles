shader_type canvas_item;

// Four-Kingdom Fantasy Environment Shader (0=Ocean, 1=Fire, 2=Ice, 3=Heaven).
// Blends painted 9:16 artwork with subtle kingdom-specific atmospheric animation:
// - Ocean (0): volumetric sunlight rays + gentle rising water bubbles
// - Fire (1): subtle rising embers near outer edges + warm upper hearth glow
// - Ice (2): drifting gentle snowfall + soft upper aurora prism shimmer
// - Heaven (3): soft celestial dawn shafts + slow drifting pearl-gold dust/feathers

uniform int kingdom_id = 0;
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

float light_shafts(vec2 uv, float t, float speed) {
	float skew = uv.x + uv.y * 0.22 - 0.50;
	float s1 = smoothstep(0.28, 0.0, abs(sin(skew * 10.5 + t * speed)));
	float s2 = smoothstep(0.38, 0.0, abs(sin(skew * 5.8 - t * speed * 0.68 + 1.2)));
	float fade_y = exp(-uv.y * 1.85) * smoothstep(0.0, 0.12, 1.0 - uv.y);
	return (s1 * 0.55 + s2 * 0.45) * fade_y;
}

float drifting_motes(vec2 px_coord, float cell_size, float speed_y, float sway_x, float density, float t, bool ring_bubble) {
	float dir_y = speed_y;
	vec2 shifted = px_coord + vec2(sin(px_coord.y * 0.015 + t * 0.9) * sway_x, t * dir_y);
	vec2 id = floor(shifted / cell_size);
	vec2 gv = fract(shifted / cell_size) - 0.5;
	float rnd = hash21(id);
	if (rnd > density) {
		return 0.0;
	}
	vec2 off = vec2(hash21(id + 13.7) - 0.5, hash21(id + 41.2) - 0.5) * 0.58;
	float d = length(gv - off);
	float rad = mix(0.055, 0.135, hash21(id + 71.1));
	float twinkle = 0.62 + 0.38 * sin(t * 2.1 + rnd * 19.0);
	if (ring_bubble) {
		float rim = smoothstep(rad, rad * 0.55, d) * smoothstep(rad * 0.15, rad * 0.85, d);
		float core = (1.0 - smoothstep(rad * 0.2, rad * 0.9, d)) * 0.40;
		return (rim * 0.85 + core) * twinkle;
	}
	return exp(-(d * d) / (rad * rad * 0.28)) * twinkle;
}

void fragment() {
	vec2 uv = UV;
	float t = TIME;

	vec3 bg = mix(top_color.rgb, mid_color.rgb, smoothstep(0.0, 0.56, uv.y));
	vec3 deep_abyss = mid_color.rgb * 0.55;
	bg = mix(bg, deep_abyss, smoothstep(0.50, 0.98, uv.y));

	if (has_scene_tex > 0.5) {
		vec2 tex_uv = uv;
		if (kingdom_id == 0) {
			tex_uv.x += sin(uv.y * 7.0 + t * 0.48) * 0.0016 * (1.0 - uv.y * 0.5);
		}
		vec3 art = texture(scene_tex, clamp(tex_uv, 0.002, 0.998)).rgb;
		// Soften center gameplay zone delicately so white word text remains crystal clear across all 30 worlds
		float center_mask = smoothstep(0.54, 0.18, abs(uv.x - 0.5)) * smoothstep(0.08, 0.25, uv.y) * smoothstep(0.92, 0.72, uv.y);
		art = mix(art, bg * 0.92, clamp(scene_dim * (0.55 + 0.45 * center_mask), 0.0, 0.62));
		bg = mix(bg, art, 0.95);
	} else {
		vec2 neb_uv1 = uv * vec2(1.0, 1.35) + vec2(t * 0.005, -t * 0.007);
		float n1 = texture(nebula_tex, neb_uv1).r;
		bg += glow_color.rgb * n1 * 0.22 * exp(-uv.y * 0.7);
	}

	vec2 px = uv * viewport_size;
	float edge_keep = mix(0.45, 1.0, smoothstep(0.18, 0.46, abs(uv.x - 0.5)));

	if (kingdom_id == 0) {
		// Ocean: sunlight caustics + rising transparent pearl bubbles
		float shafts = light_shafts(uv, t, 0.24);
		bg += mix(glow_color.rgb, vec3(1.0, 0.94, 0.78), 0.25) * shafts * (has_scene_tex > 0.5 ? 0.14 : 0.24);
		float m1 = drifting_motes(px, 95.0, 15.0, 9.0, 0.22, t, true);
		float m2 = drifting_motes(px + vec2(37.0, 19.0), 155.0, 22.0, 7.0, 0.14, t, true);
		bg += star_tint.rgb * (m1 * 0.24 + m2 * 0.30);
	} else if (kingdom_id == 1) {
		// Fire: warm upward ambient glow at bottom + gently rising embers near outer frame
		float fire_glow = (0.5 + 0.5 * sin(t * 1.4)) * exp(-(1.0 - uv.y) * 4.5) * 0.10;
		bg += glow_color.rgb * fire_glow;
		float e1 = drifting_motes(px, 84.0, 24.0, 11.0, 0.24, t, false) * edge_keep;
		float e2 = drifting_motes(px + vec2(43.0, 11.0), 130.0, 32.0, 14.0, 0.15, t, false);
		bg += star_tint.rgb * (e1 * 0.42 + e2 * 0.22);
	} else if (kingdom_id == 2) {
		// Ice: slow upper aurora shimmer + gentle drifting snowflakes
		float aur = smoothstep(0.32, 0.0, abs(uv.y - (0.14 + sin(uv.x * 5.0 + t * 0.35) * 0.04))) * 0.12;
		bg += mix(glow_color.rgb, vec3(0.65, 0.85, 1.0), 0.4) * aur;
		float s1 = drifting_motes(px, 82.0, -14.0, 10.0, 0.25, t, false) * mix(0.55, 1.0, edge_keep);
		float s2 = drifting_motes(px + vec2(29.0, 61.0), 138.0, -20.0, 12.0, 0.16, t, false);
		bg += star_tint.rgb * (s1 * 0.34 + s2 * 0.26);
	} else {
		// Heaven: soft golden celestial sunbeams + gently floating luminous pearl-gold feathers/motes
		float shafts = light_shafts(uv, t, 0.15);
		bg += glow_color.rgb * shafts * 0.15;
		float h1 = drifting_motes(px, 102.0, -8.5, 13.0, 0.22, t, false) * edge_keep;
		float h2 = drifting_motes(px + vec2(51.0, 27.0), 152.0, 10.0, 9.0, 0.14, t, false);
		bg += star_tint.rgb * (h1 * 0.36 + h2 * 0.24);
	}

	vec2 vuv = uv - vec2(0.5);
	float vig = clamp(1.0 - dot(vuv, vuv) * 0.42, 0.76, 1.0);
	bg *= vig;

	COLOR = vec4(clamp(bg, 0.0, 1.0), 1.0);
}
