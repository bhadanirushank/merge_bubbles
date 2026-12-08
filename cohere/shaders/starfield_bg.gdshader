shader_type canvas_item;

uniform vec4 top_color : source_color = vec4(0.018, 0.048, 0.125, 1.0);
uniform vec4 mid_color : source_color = vec4(0.032, 0.145, 0.275, 1.0);
uniform vec4 glow_color : source_color = vec4(0.058, 0.255, 0.415, 1.0);
uniform vec4 star_tint : source_color = vec4(0.92, 0.96, 1.0, 1.0);
uniform vec2 viewport_size = vec2(540.0, 960.0);
uniform sampler2D nebula_tex : filter_linear, repeat_disable;

float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float star_pinpoint(vec2 px, float cell_size, float density, float seed_offset, float max_rad, float twinkle_speed) {
	vec2 id = floor(px / cell_size) + seed_offset;
	float h = hash21(id);
	if (h > density) {
		return 0.0;
	}
	vec2 rnd = vec2(hash21(id + 13.7), hash21(id + 47.3));
	vec2 local = fract(px / cell_size) - (0.18 + 0.64 * rnd);
	float d = length(local) * cell_size;
	float r = max_rad * (0.45 + 0.55 * hash21(id + 81.9));
	float core = smoothstep(r, 0.0, d);
	float halo = smoothstep(r * 2.6, 0.0, d) * 0.24;
	float phase = h * 6.283185 + TIME * twinkle_speed;
	float tw = 0.72 + 0.28 * sin(phase);
	return (core + halo) * tw;
}

void fragment() {
	vec2 uv = UV;
	vec4 neb = texture(nebula_tex, uv);

	// Vertical base cosmic depth preserving rich contrast behind white bubble typography
	vec3 col = mix(top_color.rgb, mid_color.rgb, smoothstep(0.0, 0.62, uv.y));
	col = mix(col, top_color.rgb * 1.08, smoothstep(0.75, 1.0, uv.y));

	// Diagonal Milky Way nebula sweep + fine cosmic cloud wisps
	float cloud = neb.r;
	float wisp = neb.g;
	float star_weight = neb.b;
	col = mix(col, glow_color.rgb, clamp(cloud * 0.72 + wisp * 0.34, 0.0, 0.88));
	// Deep royal cosmos contrast vignette toward side edges
	float edge_v = abs(uv.x - 0.5) * 2.0;
	col *= mix(1.0, 0.80, edge_v * edge_v);

	// Multi-scale crisp cosmic stars weighted along nebula band
	vec2 px = uv * viewport_size;
	float s_micro = star_pinpoint(px, 11.0, 0.14 + 0.16 * star_weight, 3.0, 0.78, 0.85) * 0.55;
	float s_fine  = star_pinpoint(px, 24.0, 0.11 + 0.12 * star_weight, 19.0, 1.12, 1.15) * 0.72;
	float s_med   = star_pinpoint(px, 52.0, 0.09 + 0.08 * star_weight, 53.0, 1.55, 1.40) * 0.85;
	float s_anc   = star_pinpoint(px, 118.0, 0.10, 97.0, 2.25, 1.75) * 0.92;

	float total_star = clamp(s_micro + s_fine + s_med + s_anc, 0.0, 1.25);
	col += star_tint.rgb * total_star;

	// Subtle cool blue-white nebula highlights on dense star clusters
	col += glow_color.rgb * (s_anc * 0.35);

	COLOR = vec4(clamp(col, vec3(0.0), vec3(1.0)), 1.0);
}
