extends SceneTree

## GPU-rendered 3D faceted-bevel Trophy Star textures (`256x256` RGBA).
## Produces `res://assets/textures/icon_star_gold.png` and `icon_star_empty.png`.

const SHADER_STAR_3D := """
shader_type canvas_item;
uniform int is_gold = 1;

// Exact signed distance to a rounded 5-pointed star (IQ formulation, crisp tips & valleys)
float sd_star5(vec2 p, float r, float rf) {
	const vec2 k1 = vec2(0.809016994375, -0.587785252292);
	const vec2 k2 = vec2(-k1.x, k1.y);
	p.x = abs(p.x);
	p -= 2.0 * max(dot(k1, p), 0.0) * k1;
	p -= 2.0 * max(dot(k2, p), 0.0) * k2;
	p.x = abs(p.x);
	p.y -= r;
	vec2 ba = rf * vec2(-k1.y, k1.x) - vec2(0.0, 1.0);
	float h = clamp(dot(p, ba) / dot(ba, ba), 0.0, r);
	return length(p - ba * h) * sign(p.y * ba.x - p.x * ba.y);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	p.y = -p.y; // Upright star: point up

	// Soft outer corner rounding & fuller casual star silhouette
	float rad_round = 0.095;
	float d = sd_star5(p, 0.70, 0.56) - rad_round;
	float alpha = 1.0 - smoothstep(-0.022, 0.022, d);

	if (alpha <= 0.001) {
		COLOR = vec4(0.0);
	} else {
		// Multi-facet heightfield: rounded outer pillow bevel + 5 radial crystal ridges toward apex
		float ang = atan(p.x, p.y);
		float sector = mod(ang + 3.14159265 / 5.0, 6.2831853 / 5.0) - 3.14159265 / 5.0;
		float facet_slope = abs(sector) / (3.14159265 / 5.0);
		float center_crown = clamp(1.0 - length(p) / 0.74, 0.0, 1.0);
		float edge_pill = smoothstep(0.0, 0.24, -d);

		float h_base = edge_pill * 0.62 + center_crown * (1.0 - facet_slope * 0.42) * 0.48;
		vec2 eps = vec2(0.012, 0.0);
		float d_x = sd_star5(p + eps.xy, 0.70, 0.56) - rad_round;
		float d_y = sd_star5(p + eps.yx, 0.70, 0.56) - rad_round;
		float ang_x = atan(p.x + eps.x, p.y);
		float sec_x = abs(mod(ang_x + 0.6283185, 1.256637) - 0.6283185) / 0.6283185;
		float ang_y = atan(p.x, p.y + eps.x);
		float sec_y = abs(mod(ang_y + 0.6283185, 1.256637) - 0.6283185) / 0.6283185;

		float h_x = smoothstep(0.0, 0.24, -d_x) * 0.62 + clamp(1.0 - length(p + eps.xy) / 0.74, 0.0, 1.0) * (1.0 - sec_x * 0.42) * 0.48;
		float h_y = smoothstep(0.0, 0.24, -d_y) * 0.62 + clamp(1.0 - length(p + eps.yx) / 0.74, 0.0, 1.0) * (1.0 - sec_y * 0.42) * 0.48;

		// Left-vs-right jewel crease sharpness across each spoke
		float spoke_sign = sign(sector);
		vec3 nrm = normalize(vec3((h_base - h_x) / eps.x * 0.65 - spoke_sign * 0.14 * (1.0 - edge_pill * 0.35),
		                          (h_base - h_y) / eps.x * 0.65,
		                          0.42));

		vec3 L1 = normalize(vec3(-0.48, 0.68, 0.78));
		vec3 L2 = normalize(vec3(0.55, -0.45, 0.65));
		vec3 V  = vec3(0.0, 0.0, 1.0);
		vec3 H1 = normalize(L1 + V);

		float ndl1 = clamp(dot(nrm, L1), 0.0, 1.0);
		float ndl2 = clamp(dot(nrm, L2), 0.0, 1.0);
		float spec1 = pow(clamp(dot(nrm, H1), 0.0, 1.0), 28.0);
		float spec_broad = pow(clamp(dot(nrm, H1), 0.0, 1.0), 7.0);
		float rim = pow(1.0 - clamp(nrm.z, 0.0, 1.0), 2.2);
		float inner_bevel = smoothstep(-0.08, -0.01, d);

		if (is_gold == 1) {
			vec3 gold_deep = vec3(0.62, 0.26, 0.02);
			vec3 gold_mid  = vec3(0.98, 0.72, 0.10);
			vec3 gold_hi   = vec3(1.00, 0.94, 0.56);
			vec3 col = mix(gold_deep, gold_mid, 0.28 + 0.72 * ndl1);
			col += vec3(0.32, 0.16, 0.02) * ndl2;
			col = mix(col, gold_hi, spec_broad * 0.46 + rim * 0.22);
			col += vec3(1.0, 0.99, 0.88) * spec1 * 0.85;
			// Crisp carved warm bronze outer rim contour
			col = mix(col, vec3(0.45, 0.18, 0.02), inner_bevel * 0.62);
			COLOR = vec4(col, alpha);
		} else {
			vec3 slate_deep = vec3(0.14, 0.19, 0.30);
			vec3 slate_mid  = vec3(0.28, 0.36, 0.52);
			vec3 slate_hi   = vec3(0.54, 0.65, 0.82);
			vec3 col = mix(slate_deep, slate_mid, 0.24 + 0.64 * ndl1);
			col += vec3(0.10, 0.14, 0.22) * ndl2;
			col = mix(col, slate_hi, spec_broad * 0.28 + rim * 0.16);
			col += vec3(0.84, 0.90, 1.0) * spec1 * 0.24;
			col = mix(col, vec3(0.08, 0.12, 0.20), inner_bevel * 0.68);
			COLOR = vec4(col, alpha);
		}
	}
}
"""


func _initialize() -> void:
	call_deferred("_run")


func _bake_one(sv: SubViewport, rect: ColorRect, mat: ShaderMaterial, is_gold: int, out_path: String) -> void:
	mat.set_shader_parameter("is_gold", is_gold)
	rect.queue_redraw()
	for _i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = sv.get_texture().get_image()
	if img != null:
		img.save_png(out_path)
		print("BAKED_STAR ", out_path)


func _run() -> void:
	var tex_dir := ProjectSettings.globalize_path("res://assets/textures")
	var sv := SubViewport.new()
	sv.size = Vector2i(256, 256)
	sv.disable_3d = true
	sv.transparent_bg = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)

	var rect := ColorRect.new()
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sh := Shader.new()
	sh.code = SHADER_STAR_3D
	var mat := ShaderMaterial.new()
	mat.shader = sh
	rect.material = mat
	sv.add_child(rect)

	await _bake_one(sv, rect, mat, 1, tex_dir.path_join("icon_star_gold.png"))
	await _bake_one(sv, rect, mat, 0, tex_dir.path_join("icon_star_empty.png"))

	sv.queue_free()
	await process_frame
	quit(0)
