shader_type canvas_item;

// Mathematically C0-continuous UPRIGHT vertical chunk sampler (GL Compatibility 3.3).
// Preserves upper horizon on the first pass (v <= 0.74), then loops seamlessly upright
// across [0.18..0.74] by smoothly crossfading bottom continuation [0.74..0.90] into
// upper continuation [0.18..0.34] across a 16% overlap band — zero abrupt seams, zero flips.

uniform float section_pages = 1.0; // section_height / (section_width * 1.7778)
uniform float parallax_v = 0.0;
uniform float locked_dim = 0.0;
uniform vec4 seam_fog_color : source_color = vec4(0.03, 0.16, 0.25, 1.0);

void fragment() {
	float v_world = UV.y * max(section_pages, 0.65) + max(parallax_v, 0.0);
	float stride = 0.56;
	float overlap = 0.16;
	vec3 rgb = vec3(0.0);

	if (v_world <= 0.74) {
		rgb = texture(TEXTURE, vec2(UV.x, clamp(v_world, 0.01, 0.99))).rgb;
	} else {
		float rel_total = v_world - 0.18;
		float cyc = floor(rel_total / stride);
		float ph = rel_total - cyc * stride; // 0.0 .. 0.56
		float v_curr = 0.18 + ph;
		vec3 col_curr = texture(TEXTURE, vec2(UV.x, clamp(v_curr, 0.01, 0.99))).rgb;

		if (ph < overlap) {
			float v_prev_cont = 0.74 + ph; // exact continuation of previous cycle's 0.74 end!
			vec3 col_prev = texture(TEXTURE, vec2(UV.x, clamp(v_prev_cont, 0.01, 0.99))).rgb;
			float blend = smoothstep(0.0, overlap, ph);
			rgb = mix(col_prev, col_curr, blend);
		} else {
			rgb = col_curr;
		}
	}

	// Subtle soft mist feather at section boundaries so adjacent territory transitions flow smoothly
	float px_span = max(section_pages * 960.0, 240.0);
	float mist_w = 54.0 / px_span;
	float edge_mist = max(1.0 - smoothstep(0.0, mist_w, UV.y),
	                      smoothstep(1.0 - mist_w, 1.0, UV.y));
	rgb = mix(rgb, seam_fog_color.rgb, edge_mist * 0.56);

	if (locked_dim > 0.01) {
		float g = dot(rgb, vec3(0.299, 0.587, 0.114));
		rgb = mix(rgb, vec3(g) * 0.62 + seam_fog_color.rgb * 0.24, clamp(locked_dim, 0.0, 0.85));
	}
	COLOR = vec4(rgb, 1.0);
}
