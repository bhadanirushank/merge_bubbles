shader_type canvas_item;

uniform vec4 top_color : source_color = vec4(0.027, 0.067, 0.141, 1.0);
uniform vec4 mid_color : source_color = vec4(0.047, 0.118, 0.235, 1.0);
uniform vec4 glow_color : source_color = vec4(0.075, 0.215, 0.365, 1.0);
uniform vec4 star_tint : source_color = vec4(0.88, 0.94, 1.0, 1.0);
uniform vec2 viewport_size = vec2(540.0, 960.0);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float star_layer(vec2 uv, float grid_scale, float density, float t) {
	vec2 gv = fract(uv * grid_scale) - 0.5;
	vec2 id = floor(uv * grid_scale);
	float rnd = hash21(id);
	if (rnd < density) {
		return 0.0;
	}
	vec2 offset = vec2(hash21(id + 17.3), hash21(id + 91.7)) - 0.5;
	float d = length(gv - offset * 0.68);
	float size = mix(0.025, 0.075, fract(rnd * 31.7));
	float twinkle = 0.65 + 0.35 * sin(t * (1.2 + fract(rnd * 13.0) * 2.5) + rnd * 40.0);
	float core = smoothstep(size, 0.0, d);
	return core * twinkle * mix(0.35, 1.0, fract(rnd * 73.1));
}

void fragment() {
	vec2 aspect_uv = vec2(UV.x * (viewport_size.x / max(viewport_size.y, 1.0)), UV.y);

	// Vertical night sky gradient + soft diagonal Milky Way nebula glow
	vec3 col = mix(top_color.rgb, mid_color.rgb, smoothstep(0.0, 0.72, UV.y));
	float diag = 1.0 - abs((UV.x * 0.85 + UV.y * 0.55) - 0.78);
	float nebula = pow(clamp(diag, 0.0, 1.0), 2.8) * smoothstep(0.08, 0.85, UV.y);
	col = mix(col, glow_color.rgb, nebula * 0.65);

	// Subtle procedural nebula variation
	float neb_noise = sin(aspect_uv.x * 5.0 + aspect_uv.y * 3.0) * cos(aspect_uv.x * 3.5 - aspect_uv.y * 4.5);
	col += glow_color.rgb * (0.04 * neb_noise * nebula);

	// Three-layer crisp twinkling stars
	float s1 = star_layer(aspect_uv + vec2(0.11, 0.23), 18.0, 0.72, TIME);
	float s2 = star_layer(aspect_uv + vec2(0.47, 0.83), 36.0, 0.76, TIME * 0.8);
	float s3 = star_layer(aspect_uv + vec2(0.79, 0.31), 68.0, 0.84, TIME * 0.5);

	col += star_tint.rgb * (s1 * 0.90 + s2 * 0.55 + s3 * 0.32);
	COLOR = vec4(col, 1.0);
}
