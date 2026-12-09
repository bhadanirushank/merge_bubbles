extends SceneTree

## GPU-rendered 3D-sculpted UI icons & extruded glossy game logo via SubViewport shaders.
## Produces crisp 256x256 RGBA icons (with 3D bevel/diffuse/specular shading + clean AA)
## plus icon_heart_x.png derived directly from the 3D heart asset, and logo_merge_bubbles.png.

const SHADER_SCULPTED_ICON := """
shader_type canvas_item;
uniform int icon_kind = 0; // 0=close, 1=gear, 2=music, 3=sfx, 4=haptics, 5=lock, 6=plus_green, 7=palette
uniform vec4 col_main : source_color = vec4(0.45, 0.34, 0.90, 1.0);
uniform vec4 col_hi : source_color = vec4(0.68, 0.58, 1.0, 1.0);
uniform vec4 col_lo : source_color = vec4(0.28, 0.18, 0.68, 1.0);

float sd_capsule(vec2 p, vec2 a, vec2 b, float r) {
	vec2 pa = p - a, ba = b - a;
	float h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-5), 0.0, 1.0);
	return length(pa - ba * h) - r;
}

float sd_box(vec2 p, vec2 b, float r) {
	vec2 d = abs(p) - b + r;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - r;
}

float smin(float a, float b, float k) {
	float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
	return mix(b, a, h) - k * h * (1.0 - h);
}

float icon_sdf(vec2 p) {
	if (icon_kind == 0) { // Close X
		float d1 = sd_capsule(p, vec2(-0.34, -0.34), vec2(0.34, 0.34), 0.13);
		float d2 = sd_capsule(p, vec2(0.34, -0.34), vec2(-0.34, 0.34), 0.13);
		return min(d1, d2);
	} else if (icon_kind == 1) { // Settings Gear
		float a = atan(p.y, p.x);
		float r = length(p);
		float tooth = cos(a * 8.0) * 0.09;
		float body = r - (0.52 + tooth);
		float hole = -(r - 0.21);
		return max(body, hole);
	} else if (icon_kind == 2) { // Music Note (double beamed eighth note)
		float bar = sd_capsule(p, vec2(-0.22, -0.44), vec2(0.38, -0.52), 0.09);
		float st1 = sd_capsule(p, vec2(-0.22, -0.44), vec2(-0.22, 0.28), 0.065);
		float st2 = sd_capsule(p, vec2(0.38, -0.52), vec2(0.38, 0.20), 0.065);
		float n1 = length((p - vec2(-0.32, 0.31)) * vec2(0.82, 1.08)) - 0.17;
		float n2 = length((p - vec2(0.28, 0.23)) * vec2(0.82, 1.08)) - 0.17;
		return min(min(bar, min(st1, st2)), min(n1, n2));
	} else if (icon_kind == 3) { // Sound Speaker + 2 waves
		float cone = max(sd_box(p - vec2(-0.20, 0.0), vec2(0.22, 0.22), 0.06), -99.0);
		vec2 q = p - vec2(-0.08, 0.0);
		float tri = max(abs(q.y) - (0.20 + clamp(q.x + 0.14, 0.0, 0.35) * 0.85), max(q.x - 0.16, -q.x - 0.24));
		float r = length(p - vec2(-0.04, 0.0));
		float ang = abs(atan(p.y, p.x + 0.04));
		float w1 = max(abs(r - 0.38) - 0.055, ang - 0.72);
		float w2 = max(abs(r - 0.56) - 0.055, ang - 0.80);
		return min(min(cone, tri), min(w1, w2));
	} else if (icon_kind == 4) { // Haptics Phone + waves
		float phone_outer = sd_box(p, vec2(0.26, 0.48), 0.10);
		float phone_inner = sd_box(p, vec2(0.14, 0.34), 0.04);
		float phone = max(phone_outer, -phone_inner);
		float wL1 = sd_capsule(p, vec2(-0.46, -0.26), vec2(-0.46, 0.26), 0.055);
		float wL2 = sd_capsule(p, vec2(-0.64, -0.18), vec2(-0.64, 0.18), 0.05);
		float wR1 = sd_capsule(p, vec2(0.46, -0.26), vec2(0.46, 0.26), 0.055);
		float wR2 = sd_capsule(p, vec2(0.64, -0.18), vec2(0.64, 0.18), 0.05);
		return min(phone, min(min(wL1, wL2), min(wR1, wR2)));
	} else if (icon_kind == 5) { // Rounded Padlock
		float shackle = max(abs(length(p - vec2(0.0, -0.14)) - 0.28) - 0.08, p.y + 0.12);
		float body = sd_box(p - vec2(0.0, 0.20), vec2(0.42, 0.34), 0.14);
		return min(shackle, body);
	} else if (icon_kind == 6) { // Green Plus Badge
		return length(p) - 0.78;
	} else { // Paintbrush / Palette
		float handle = sd_capsule(p, vec2(-0.40, 0.40), vec2(0.14, -0.14), 0.09);
		float ferrule = sd_capsule(p, vec2(0.10, -0.10), vec2(0.24, -0.24), 0.11);
		float tip = smin(length(p - vec2(0.36, -0.34)) - 0.18, length(p - vec2(0.48, -0.46)) - 0.07, 0.14);
		return min(min(handle, ferrule), tip);
	}
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	if (icon_kind == 6) { // Plus Green Badge (circle + crisp white rim + plus)
		float r = length(p);
		float rim_mask = 1.0 - smoothstep(0.84, 0.89, r);
		float inner_mask = 1.0 - smoothstep(0.73, 0.78, r);
		float p1 = sd_capsule(p, vec2(-0.34, 0.0), vec2(0.34, 0.0), 0.10);
		float p2 = sd_capsule(p, vec2(0.0, -0.34), vec2(0.0, 0.34), 0.10);
		float plus_mask = 1.0 - smoothstep(-0.015, 0.025, min(p1, p2));
		vec3 green_body = mix(vec3(0.06, 0.72, 0.26), vec3(0.30, 0.96, 0.46), smoothstep(0.65, -0.65, p.y));
		float spec = smoothstep(0.45, 0.0, length(p - vec2(-0.22, -0.28))) * 0.32;
		vec3 col = mix(vec3(1.0), green_body + vec3(spec), inner_mask);
		col = mix(col, vec3(1.0), plus_mask);
		COLOR = vec4(col, rim_mask);
	} else {
		float d = icon_sdf(p);
		float a = 1.0 - smoothstep(-0.025, 0.025, d);
		vec2 eps = vec2(0.015, 0.0);
		float gx = icon_sdf(p + eps.xy) - icon_sdf(p - eps.xy);
		float gy = icon_sdf(p + eps.yx) - icon_sdf(p - eps.yx);
		vec3 nrm = normalize(vec3(-gx, -gy, 0.14));
		float diff = clamp(dot(nrm, normalize(vec3(-0.45, -0.65, 0.85))), 0.0, 1.0);
		float spec = pow(clamp(dot(nrm, normalize(vec3(-0.35, -0.55, 1.0))), 0.0, 1.0), 14.0);
		float edge_bevel = clamp(-d * 10.0, 0.0, 1.0);
		vec3 body = mix(col_lo.rgb, col_main.rgb, 0.45 + 0.55 * diff);
		body = mix(body, col_hi.rgb, spec * 0.55 + edge_bevel * 0.14);
		COLOR = vec4(body, a);
	}
}
"""

const SHADER_HEART_X := """
shader_type canvas_item;
uniform sampler2D heart_tex : filter_linear;

float sd_capsule(vec2 p, vec2 a, vec2 b, float r) {
	vec2 pa = p - a, ba = b - a;
	float h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-5), 0.0, 1.0);
	return length(pa - ba * h) - r;
}

void fragment() {
	vec4 base = texture(heart_tex, UV);
	vec2 p = (UV - vec2(0.50, 0.52)) * 2.0;
	float d1 = sd_capsule(p, vec2(-0.22, -0.22), vec2(0.22, 0.22), 0.095);
	float d2 = sd_capsule(p, vec2(0.22, -0.22), vec2(-0.22, 0.22), 0.095);
	float d = min(d1, d2);
	float d_off = min(sd_capsule(p - vec2(0.0, 0.03), vec2(-0.22, -0.22), vec2(0.22, 0.22), 0.095),
	                  sd_capsule(p - vec2(0.0, 0.03), vec2(0.22, -0.22), vec2(-0.22, 0.22), 0.095));
	float mask = 1.0 - smoothstep(-0.015, 0.020, d);
	// Soft debossed lip shadow at top of X + bright subtle rim below X
	float inner_sh = smoothstep(0.0, -0.06, d_off) * 0.42;
	vec3 x_col = mix(vec3(0.76, 0.10, 0.18), vec3(0.48, 0.04, 0.10), inner_sh);
	float bot_rim = smoothstep(0.04, 0.0, d) * smoothstep(-0.02, 0.02, d) * 0.25;
	vec3 out_col = mix(base.rgb + vec3(bot_rim, bot_rim * 0.4, bot_rim * 0.4), x_col, mask);
	COLOR = vec4(out_col, base.a);
}
"""

func _initialize() -> void:
	call_deferred("_run")


func _bake_icon(sv: SubViewport, mat: ShaderMaterial, kind: int, main_c: Color, hi_c: Color, lo_c: Color, out_path: String) -> void:
	mat.set_shader_parameter("icon_kind", kind)
	mat.set_shader_parameter("col_main", main_c)
	mat.set_shader_parameter("col_hi", hi_c)
	mat.set_shader_parameter("col_lo", lo_c)
	for _i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = sv.get_texture().get_image()
	if img != null:
		img.save_png(out_path)
		print("BAKED_ICON ", out_path)


func _run() -> void:
	var tex_dir := ProjectSettings.globalize_path("res://assets/textures")

	# 1. Bake sculpted purple/green UI icons
	var sv := SubViewport.new()
	sv.size = Vector2i(256, 256)
	sv.disable_3d = true
	sv.transparent_bg = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)

	var rect := ColorRect.new()
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sh := Shader.new()
	sh.code = SHADER_SCULPTED_ICON
	var mat := ShaderMaterial.new()
	mat.shader = sh
	rect.material = mat
	sv.add_child(rect)

	var p_main := Color("#6E48EE")
	var p_hi := Color("#9A80FF")
	var p_lo := Color("#4A29BE")

	await _bake_icon(sv, mat, 0, p_main, p_hi, p_lo, tex_dir.path_join("icon_close.png"))
	await _bake_icon(sv, mat, 1, p_main, p_hi, p_lo, tex_dir.path_join("icon_gear.png"))
	await _bake_icon(sv, mat, 2, p_main, p_hi, p_lo, tex_dir.path_join("icon_music.png"))
	await _bake_icon(sv, mat, 3, p_main, p_hi, p_lo, tex_dir.path_join("icon_sfx.png"))
	await _bake_icon(sv, mat, 4, p_main, p_hi, p_lo, tex_dir.path_join("icon_haptics.png"))
	await _bake_icon(sv, mat, 5, Color("#EAE4FF"), Color("#FFFFFF"), Color("#A699E0"), tex_dir.path_join("icon_lock.png"))
	await _bake_icon(sv, mat, 6, Color("#24DF60"), Color("#68FF96"), Color("#12993D"), tex_dir.path_join("icon_plus_green.png"))
	await _bake_icon(sv, mat, 7, Color("#7B5DF0"), Color("#A792FF"), Color("#4B2EC2"), tex_dir.path_join("icon_palette.png"))

	# 2. Bake 3D debossed Heart-X from existing high-res 3D icon_heart.png
	if ResourceLoader.exists("res://assets/textures/icon_heart.png"):
		var hx_sh := Shader.new()
		hx_sh.code = SHADER_HEART_X
		var hx_mat := ShaderMaterial.new()
		hx_mat.shader = hx_sh
		hx_mat.set_shader_parameter("heart_tex", ImageTexture.create_from_image(Image.load_from_file(tex_dir.path_join("icon_heart.png"))))
		rect.material = hx_mat
		for _i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var hx_img: Image = sv.get_texture().get_image()
		if hx_img != null:
			hx_img.save_png(tex_dir.path_join("icon_heart_x.png"))
			print("BAKED_HEART_X ", tex_dir.path_join("icon_heart_x.png"))

	sv.queue_free()

	# 3. Bake extruded 3D chunky game logo "MERGE BUBBLES!"
	var lsv := SubViewport.new()
	lsv.size = Vector2i(760, 300)
	lsv.disable_3d = true
	lsv.transparent_bg = true
	lsv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(lsv)

	var font: Font = UITheme.get_rounded_font(700)
	var holder := Control.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lsv.add_child(holder)

	# Drop shadow layers + cobalt 3D extrusion + luminous white-to-lavender front face
	var lines := [{"txt": "MERGE", "y": 14.0, "sz": 116}, {"txt": "BUBBLES!", "y": 124.0, "sz": 116}]
	for item in lines:
		# Deep indigo ambient shadow
		for dy in range(14, 4, -2):
			var sl := Label.new()
			sl.text = item["txt"]
			sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			sl.position = Vector2(0, float(item["y"]) + float(dy))
			sl.size = Vector2(760, 148)
			sl.add_theme_font_override("font", font)
			sl.add_theme_font_size_override("font_size", int(item["sz"]))
			sl.add_theme_color_override("font_color", Color("#192996"))
			sl.add_theme_color_override("font_outline_color", Color("#192996"))
			sl.add_theme_constant_override("outline_size", 26)
			holder.add_child(sl)
		# Crisp bright cobalt-blue outer rim
		var ol := Label.new()
		ol.text = item["txt"]
		ol.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ol.position = Vector2(0, float(item["y"]))
		ol.size = Vector2(760, 148)
		ol.add_theme_font_override("font", font)
		ol.add_theme_font_size_override("font_size", int(item["sz"]))
		ol.add_theme_color_override("font_color", Color("#264AE6"))
		ol.add_theme_color_override("font_outline_color", Color("#264AE6"))
		ol.add_theme_constant_override("outline_size", 24)
		holder.add_child(ol)
		# Warm sky-lavender inner highlight rim
		var mid := Label.new()
		mid.text = item["txt"]
		mid.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mid.position = Vector2(0, float(item["y"]) + 1.5)
		mid.size = Vector2(760, 148)
		mid.add_theme_font_override("font", font)
		mid.add_theme_font_size_override("font_size", int(item["sz"]))
		mid.add_theme_color_override("font_color", Color("#CBE7FF"))
		mid.add_theme_color_override("font_outline_color", Color("#5B7BFF"))
		mid.add_theme_constant_override("outline_size", 6)
		holder.add_child(mid)
		# Bright glossy front face
		var top := Label.new()
		top.text = item["txt"]
		top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		top.position = Vector2(0, float(item["y"]) - 2.0)
		top.size = Vector2(760, 148)
		top.add_theme_font_override("font", font)
		top.add_theme_font_size_override("font_size", int(item["sz"]))
		top.add_theme_color_override("font_color", Color("#FFFFFF"))
		holder.add_child(top)

	for _i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var logo_img: Image = lsv.get_texture().get_image()
	if logo_img != null:
		logo_img.save_png(tex_dir.path_join("logo_merge_bubbles.png"))
		print("BAKED_LOGO ", tex_dir.path_join("logo_merge_bubbles.png"))

	lsv.queue_free()
	await process_frame
	quit(0)
