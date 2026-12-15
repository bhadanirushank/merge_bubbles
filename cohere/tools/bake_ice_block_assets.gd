extends SceneTree

## OpenGL 3.3 3D Heightfield & Ray-Lit Texture Baker for Frost Valley Rounded Ice Blocks.
## Generates:
## - High-resolution 1024x1024 source renders under reports/rounded_ice_block_prototype/source_art/
## - Optimized 512x512 runtime textures under cohere/assets/textures/ice_blocks/:
##     ice_block_base.png   (neutral-tinted translucent 3D rounded ice block w/ bevels, frost corners, air pockets)
##     ice_block_royal.png  (Stage 4 Royal Ice Block w/ diamond crystalline bevels & crown frost)
##     ice_block_relief.png (R = 3D bevel+facet height, G = frost+edge fractures, B = internal crystal dendrites+shatter veins)

const SHADER_ICE_BAKER := """
shader_type canvas_item;
uniform int mode = 0; // 0 = base albedo, 1 = royal albedo, 2 = relief map (R=height, G=frost/edge, B=internal cracks/crystals)

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.5;
	mat2 rot = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
	for (int k = 0; k < 5; k++) {
		v += amp * noise2(p);
		p = (rot * p) * 2.03 + vec2(13.1, 7.7);
		amp *= 0.5;
	}
	return v;
}

float voronoi_crack(vec2 p, float scale) {
	vec2 q = p * scale;
	vec2 ip = floor(q);
	vec2 fp = fract(q);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 nb = vec2(float(x), float(y));
			vec2 pt = vec2(hash21(ip + nb), hash21(ip + nb + vec2(19.7, 43.1)));
			float d = length(nb + pt - fp);
			if (d < d1) {
				d2 = d1;
				d1 = d;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return d2 - d1;
}

float sd_rounded_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float air_pockets(vec2 p) {
	float acc = 0.0;
	for (int i = 0; i < 14; i++) {
		float fi = float(i);
		vec2 center = vec2(hash21(vec2(fi, 1.3)) - 0.5, hash21(vec2(fi, 7.9)) - 0.5) * 1.18;
		float rad = mix(0.014, 0.040, hash21(vec2(fi, 3.7)));
		float d = length(p - center);
		float pocket = smoothstep(rad, rad * 0.25, d);
		float glint = smoothstep(rad * 0.45, 0.0, length(p - (center + vec2(-rad * 0.28, -rad * 0.28))));
		acc = max(acc, pocket * 0.55 + glint * 0.45);
	}
	return clamp(acc, 0.0, 1.0);
}

float sd_squircle_pillow(vec2 p) {
	// C^2 continuous superellipse field for pillowing across the face with zero diagonal X-creases.
	vec2 ap = max(abs(p) / vec2(0.84, 0.84), vec2(0.0001));
	return (pow(pow(ap.x, 4.0) + pow(ap.y, 4.0), 0.25) - 1.0) * 0.84;
}

float eval_height(vec2 p) {
	float d_bevel = sd_rounded_box(p, vec2(0.84, 0.84), 0.30);
	float d_smooth = sd_squircle_pillow(p);
	// Smooth chamfer strictly in the outer rim band, transitioning to C^2 radial pillow across the face
	float bevel = smoothstep(0.04, -0.22, d_bevel);
	float inner_pillow = smoothstep(0.02, -0.76, d_smooth) * 0.20 + (1.0 - smoothstep(0.0, 0.92, length(p))) * 0.08;
	vec2 wp = p * 2.6 + vec2(fbm(p * 2.1), fbm(p * 2.1 + 5.2)) * 0.45;
	float glacial_facets = fbm(wp) * 0.075 + abs(fbm(wp * 1.9 + 9.4) - 0.5) * 0.045;
	float corner_mass = smoothstep(0.55, 1.06, length(abs(p) - vec2(0.16))) * 0.045;
	return clamp(bevel * 0.66 + inner_pillow + glacial_facets + corner_mass, 0.0, 1.0);
}

void fragment() {
	// Map UV 0..1 to centered -1.24..1.24 matching shader quad scale
	vec2 p = (UV - 0.5) * 2.48;
	float d = sd_rounded_box(p, vec2(0.84, 0.84), 0.30);
	float h = eval_height(p);

	// Corner frost accumulation (organic wind-swept frost near the 4 rounded corners and thick bevel rim)
	float corner_dist = length(max(abs(p) - vec2(0.45), 0.0));
	vec2 frost_uv = p * 6.8 + vec2(fbm(p * 3.4), fbm(p * 3.4 + 11.3)) * 0.75;
	float frost_noise = fbm(frost_uv + vec2(4.2, 1.7));
	float rim_mask = smoothstep(-0.26, -0.02, d) * (1.0 - smoothstep(-0.01, 0.05, d));
	float corner_frost = smoothstep(0.14, 0.44, corner_dist) * smoothstep(0.36, 0.74, frost_noise);
	float frost_mask = clamp(corner_frost * 0.88 + rim_mask * smoothstep(0.42, 0.76, frost_noise) * 0.58, 0.0, 1.0);

	// Internal fracture lines & crystalline dendrites (calmer across center face so text stays crisp)
	vec2 warp = vec2(fbm(p * 3.1) - 0.5, fbm(p * 3.1 + vec2(6.4, 2.9)) - 0.5) * 0.16;
	float c1 = 1.0 - smoothstep(0.005, 0.030, voronoi_crack(p + warp, 2.5));
	float c2 = 1.0 - smoothstep(0.004, 0.022, voronoi_crack(p * 1.35 - warp * 0.8, 4.3));
	float perimeter_bias = mix(0.28, 1.0, smoothstep(-0.62, -0.06, d));
	float edge_crack = c1 * smoothstep(-0.56, -0.02, d);
	float crystal_dendrites = clamp((c2 * 0.72 + smoothstep(0.56, 0.84, fbm(p * 9.5 + warp)) * 0.34) * perimeter_bias, 0.0, 1.0);

	if (mode == 2) {
		// Relief pack: R=height, G=frost+edge cracks, B=internal cracks & crystal formations
		COLOR = vec4(h, clamp(frost_mask * 0.78 + edge_crack * 0.48, 0.0, 1.0), clamp(c1 * perimeter_bias * 0.65 + crystal_dendrites * 0.68, 0.0, 1.0), 1.0);
	} else {
		float eps = 0.008;
		float hx = eval_height(p + vec2(eps, 0.0));
		float hy = eval_height(p + vec2(0.0, eps));
		vec3 nrm = normalize(vec3((h - hx) / eps * 0.14, (h - hy) / eps * 0.14, 0.94));

		vec3 L_key = normalize(vec3(-0.52, -0.58, 0.68));
		vec3 L_fill = normalize(vec3(0.55, 0.48, 0.44));
		vec3 H_key = normalize(L_key + vec3(0.0, 0.0, 1.0));
		float diff = clamp(dot(nrm, L_key), 0.0, 1.0);
		float fill = clamp(dot(nrm, L_fill), 0.0, 1.0);
		float spec = pow(clamp(dot(nrm, H_key), 0.0, 1.0), 56.0);
		float broad_spec = pow(clamp(dot(nrm, H_key), 0.0, 1.0), 12.0);
		float fresnel_rim = pow(clamp(1.0 - nrm.z, 0.0, 1.0), 1.35);

		// Neutral translucent sculpted ice base (colored cleanly per variant in runtime shader)
		float pockets = air_pockets(p);
		float sub_refract = fbm(p * 2.4 + nrm.xy * 0.55);
		vec3 ice_base = vec3(0.49, 0.56, 0.63) + vec3(0.18) * diff + vec3(0.09) * fill;
		ice_base += vec3(0.11, 0.14, 0.17) * sub_refract;
		ice_base = mix(ice_base, vec3(0.84, 0.91, 0.97), pockets * 0.38);

		// Thick luminous beveled walls (bright ice refraction all along edge, zero dark outline)
		float bevel_band = smoothstep(-0.26, -0.05, d) * (1.0 - smoothstep(-0.02, 0.06, d));
		ice_base = mix(ice_base, vec3(0.76, 0.86, 0.95), bevel_band * 0.50);
		ice_base += vec3(0.18, 0.24, 0.30) * fresnel_rim;

		// Soft-shouldered specular & Stage 4 Royal diamond facets (never clipping to flat white)
		float center_damp = mix(0.45, 1.0, smoothstep(-0.62, -0.14, d));
		ice_base += vec3(0.28, 0.32, 0.36) * (spec * 0.90 + broad_spec * 0.42) * center_damp;
		if (mode == 1) {
			float facet_ang = atan(p.y, p.x);
			float facet_glow = pow(abs(cos(facet_ang * 4.0 + sub_refract * 1.2)), 4.0) * bevel_band;
			ice_base += vec3(0.24, 0.30, 0.36) * facet_glow;
			ice_base += vec3(0.18, 0.24, 0.30) * crystal_dendrites;
		}

		// Corner frost & delicate ice veins
		ice_base = mix(ice_base, vec3(0.88, 0.94, 0.99), frost_mask * (mode == 0 ? 0.58 : 0.70));
		ice_base += vec3(0.16, 0.22, 0.28) * edge_crack;

		// Soft-shoulder highlight compression so bright bevels retain gradient sculptural detail
		ice_base = ice_base / (ice_base + vec3(0.26)) * 1.18;

		// Crisp outer mask over pre-bled bright ice RGB (avoids dark perimeter halos)
		float body_a = 1.0 - smoothstep(-0.008, 0.008, d);
		COLOR = vec4(clamp(ice_base, 0.0, 0.98), body_a);
	}
}
"""


func _initialize() -> void:
	call_deferred("_run")


func _bake_tex(mode_val: int, tex_size: int, out_abs_path: String) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(tex_size, tex_size)
	vp.transparent_bg = (mode_val != 2)
	vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE

	var rect := ColorRect.new()
	rect.size = Vector2(tex_size, tex_size)
	var sh := Shader.new()
	sh.code = SHADER_ICE_BAKER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("mode", mode_val)
	rect.material = mat
	vp.add_child(rect)
	root.add_child(vp)

	await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(out_abs_path.get_base_dir())
	img.save_png(out_abs_path)
	vp.queue_free()
	await process_frame
	print("BAKED_ICE_TEX mode=%d size=%dx%d -> %s" % [mode_val, img.get_width(), img.get_height(), out_abs_path])


func _run() -> void:
	var src_dir := ProjectSettings.globalize_path("res://../reports/rounded_ice_block_prototype/source_art")
	var rt_dir := ProjectSettings.globalize_path("res://assets/textures/ice_blocks")
	# High-resolution 1024x1024 source renders
	await _bake_tex(0, 1024, src_dir.path_join("ice_block_base_1024.png"))
	await _bake_tex(1, 1024, src_dir.path_join("ice_block_royal_1024.png"))
	await _bake_tex(2, 1024, src_dir.path_join("ice_block_relief_1024.png"))
	# Optimized 512x512 runtime textures
	await _bake_tex(0, 512, rt_dir.path_join("ice_block_base.png"))
	await _bake_tex(1, 512, rt_dir.path_join("ice_block_royal.png"))
	await _bake_tex(2, 512, rt_dir.path_join("ice_block_relief.png"))
	print("ICE_BLOCK_BAKE_DONE")
	quit(0)
