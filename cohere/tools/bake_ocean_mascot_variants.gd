extends SceneTree

## Renders high-quality Ocean Kingdom pose variants (win, sad, splash) for Jellyfish,
## Clownfish, Seahorse, and Anglerfish using exact measured eye coordinates, real 3D pearl
## extraction, rounded scalloped golden tiara shader, and iridescent sleep-bubble dome.

const BUBBLE_DOME_SHADER := """
shader_type canvas_item;

void fragment() {
	vec2 p = (UV - vec2(0.5, 0.455)) * vec2(1.0, 1.04);
	float r = length(p);
	vec4 col = vec4(0.0);

	// 1. Plush scalloped cream-pearl cushion resting beneath bubble
	vec2 cp = UV - vec2(0.5, 0.845);
	float ang = atan(cp.y, cp.x);
	float sc_wave = 0.016 * abs(cos(cp.x * 38.0));
	float cush_d = length(vec2(cp.x * 1.12, cp.y * 4.0)) - (0.37 + sc_wave);
	if (cush_d < 0.020) {
		float cm = 1.0 - smoothstep(-0.014, 0.016, cush_d);
		float ribs = 0.5 + 0.5 * cos(cp.x * 50.0);
		vec3 top_p = vec3(1.0, 0.96, 0.92);
		vec3 bot_p = vec3(0.90, 0.78, 0.72);
		vec3 ccol = mix(top_p, bot_p, smoothstep(-0.08, 0.09, cp.y));
		ccol -= vec3(0.07, 0.08, 0.07) * (1.0 - ribs) * 0.42;
		ccol += vec3(0.06, 0.14, 0.18) * exp(-cp.y * cp.y * 120.0) * 0.35;
		col = mix(col, vec4(ccol, 1.0), cm);
	}

	// 2. Crystal-clear iridescent pearlescent glass bubble dome (bright pastel cyan/pink rim)
	float dome_r = 0.42;
	if (r < dome_r) {
		float nr = r / dome_r;
		float rim = pow(nr, 3.6);
		vec3 irid = mix(vec3(0.74, 0.98, 1.0), vec3(1.0, 0.86, 0.98), 0.5 + 0.5 * sin(p.x * 5.2 - p.y * 4.6));
		float spec1 = exp(-length((p - vec2(-0.17, -0.22)) * vec2(1.5, 2.3)) * 11.0);
		float spec2 = exp(-length((p - vec2(0.24, -0.14)) * vec2(2.3, 1.5)) * 16.0);
		vec3 bubble_rgb = mix(vec3(0.92, 0.99, 1.0), irid, 0.45) + vec3(1.0) * (spec1 * 0.92 + spec2 * 0.62);
		float bubble_a = clamp(0.06 + rim * 0.46 + spec1 * 0.55 + spec2 * 0.30, 0.0, 0.84);
		float stroke = smoothstep(0.965, 0.992, nr) * (1.0 - smoothstep(0.992, 1.0, nr));
		bubble_rgb = mix(bubble_rgb, vec3(0.96, 1.0, 1.0), stroke * 0.85);
		col.rgb = mix(col.rgb, bubble_rgb, bubble_a);
		col.a = max(col.a, bubble_a);
	}
	COLOR = col;
}
"""

const BACK_GLASS_SHADER := """
shader_type canvas_item;
void fragment() {
	vec2 p = (UV - vec2(0.5, 0.455)) * vec2(1.0, 1.04);
	float r = length(p);
	float dome_r = 0.415;
	if (r > dome_r) { COLOR = vec4(0.0); }
	else {
		float nr = r / dome_r;
		vec3 bg = mix(vec3(0.92, 0.98, 1.0), vec3(0.76, 0.93, 0.97), pow(nr, 1.6));
		COLOR = vec4(bg, 0.26);
	}
}
"""

const POSE_FILTER_SHADER := """
shader_type canvas_item;
uniform int pose_mode = 0; // 0=win warm, 1=sad worried+tear, 2=sleep closed eyelids
uniform vec2 eye_l = vec2(0.35, 0.45);
uniform vec2 eye_r = vec2(0.55, 0.45);
uniform float eye_rad = 0.082;
uniform vec4 lid_color : source_color = vec4(0.6, 0.8, 0.9, 1.0);

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (tex.a < 0.01) { COLOR = tex; }
	else {
		vec3 rgb = tex.rgb;
		if (pose_mode == 0) {
			rgb = mix(rgb, rgb * vec3(1.05, 1.03, 0.98) + vec3(0.015, 0.01, 0.0), 0.35);
		} else if (pose_mode == 1) {
			float lum = dot(rgb, vec3(0.299, 0.587, 0.114));
			rgb = mix(rgb, vec3(lum * 0.94, lum * 0.96, lum * 1.02), 0.14);
			for (int e = 0; e < 2; e++) {
				vec2 ec = (e == 0) ? eye_l : eye_r;
				float side = (e == 0) ? -1.0 : 1.0;
				// Worried drooping brow above eye
				vec2 bp = UV - (ec + vec2(side * eye_rad * 0.10, -eye_rad * 1.15));
				float brow_y = bp.y - side * bp.x * 0.32;
				float brow = (1.0 - smoothstep(0.006, 0.014, abs(brow_y))) * (1.0 - smoothstep(eye_rad * 0.55, eye_rad * 0.85, abs(bp.x)));
				rgb = mix(rgb, lid_color.rgb * 0.46, brow * 0.82);
				// Translucent glistening tear droplet at outer lower eye corner
				vec2 tc = ec + vec2(side * eye_rad * 0.56, eye_rad * 0.72);
				float td = length((UV - tc) * vec2(1.0, 1.55));
				float drop = 1.0 - smoothstep(0.015, 0.025, td);
				float hl = 1.0 - smoothstep(0.004, 0.009, length(UV - (tc + vec2(-0.005, -0.004))));
				rgb = mix(rgb, vec3(0.76, 0.95, 1.0), drop * 0.74);
				rgb = mix(rgb, vec3(1.0), hl * 0.90);
			}
		} else if (pose_mode == 2) {
			rgb = mix(rgb, rgb * vec3(0.96, 0.98, 1.03), 0.16);
			for (int e = 0; e < 2; e++) {
				vec2 ec = (e == 0) ? eye_l : eye_r;
				float d = length((UV - ec) * vec2(1.0, 0.96));
				float cover = 1.0 - smoothstep(eye_rad * 0.92, eye_rad * 1.18, d);
				vec3 lid_grad = mix(lid_color.rgb * 1.06, lid_color.rgb * 0.86, smoothstep(-eye_rad, eye_rad, UV.y - ec.y));
				// Smooth closed smiling sleeping lash curve near bottom 35% of eye
				vec2 ep = UV - (ec + vec2(0.0, eye_rad * 0.20));
				float arc_y = ep.y + (ep.x * ep.x) * 4.5 - eye_rad * 0.04;
				float lash = (1.0 - smoothstep(0.004, 0.010, abs(arc_y))) * (1.0 - smoothstep(eye_rad * 0.58, eye_rad * 0.82, abs(ep.x)));
				rgb = mix(rgb, lid_grad, cover * 0.98);
				rgb = mix(rgb, vec3(0.11, 0.18, 0.28), lash * 0.95);
			}
		}
		COLOR = vec4(rgb, tex.a);
	}
}
"""

const TIARA_SHADER := """
shader_type canvas_item;

void fragment() {
	vec2 p = UV - vec2(0.5, 0.58);
	// Curved sculpted golden seashell crown (smooth arched bottom band + 3 rounded seashell petals)
	float bend = p.x * p.x * 0.42;
	float y_c = p.y - bend;
	float base_bar = max(abs(p.x) - 0.31, abs(y_c - 0.09) - 0.065);
	// Center tall scallop + L/R shorter scallops
	float p_mid = length(vec2(p.x * 2.1, (y_c + 0.07) * 1.1)) - 0.23;
	float p_l = length(vec2((p.x + 0.20) * 2.4, (y_c + 0.03) * 1.25)) - 0.17;
	float p_r = length(vec2((p.x - 0.20) * 2.4, (y_c + 0.03) * 1.25)) - 0.17;
	float cut_bot = y_c - 0.155;
	float sdf = max(min(min(base_bar, p_mid), min(p_l, p_r)), cut_bot);
	if (sdf > 0.025) { COLOR = vec4(0.0); }
	else {
		float m = 1.0 - smoothstep(-0.015, 0.015, sdf);
		float ribs = 0.5 + 0.5 * cos(p.x * 48.0);
		vec3 gold_lo = vec3(0.76, 0.52, 0.14);
		vec3 gold_hi = vec3(1.0, 0.88, 0.45);
		vec3 gcol = mix(gold_hi, gold_lo, smoothstep(-0.22, 0.16, y_c)) - vec3(0.08, 0.07, 0.02) * (1.0 - ribs) * 0.35;
		// Tiny white pearl jewel at center base & petal tips
		float j0 = 1.0 - smoothstep(0.036, 0.048, length(UV - vec2(0.5, 0.65)));
		float j1 = 1.0 - smoothstep(0.024, 0.034, length(UV - vec2(0.5, 0.30)));
		float j2 = 1.0 - smoothstep(0.020, 0.030, length(UV - vec2(0.30, 0.39)));
		float j3 = 1.0 - smoothstep(0.020, 0.030, length(UV - vec2(0.70, 0.39)));
		float pearls = max(max(j0, j1), max(j2, j3));
		gcol = mix(gcol, vec3(1.0, 0.98, 0.92), pearls * 0.95);
		float edge_rim = smoothstep(-0.025, 0.0, sdf);
		gcol = mix(gcol, vec3(0.58, 0.36, 0.08), edge_rim * 0.45);
		COLOR = vec4(gcol, max(m, pearls));
	}
}
"""


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var dir := ProjectSettings.globalize_path("res://assets/textures/mascots")
	var pearl_path := ProjectSettings.globalize_path("res://../reports/ocean_kingdom_mascots/prop_pearl.png")
	var pearl_tex := ImageTexture.create_from_image(Image.load_from_file(pearl_path))

	var specs := {
		"jellyfish": {
			"src": "mascot_ocean_jellyfish_home.png",
			"eye_l": Vector2(0.312, 0.405),
			"eye_r": Vector2(0.562, 0.405),
			"eye_rad": 0.090,
			"lid": Color("#C7B0DA"),
			"crown_pos": Vector2(246, 94),
			"crown_scale": Vector2(1.02, 0.88),
			"pearl_pos": Vector2(246, 36),
			"needs_crown": true,
			"splash_scale": 0.72,
			"splash_offset": Vector2(0, -10),
		},
		"clownfish": {
			"src": "mascot_ocean_clownfish_home.png",
			"eye_l": Vector2(0.238, 0.468),
			"eye_r": Vector2(0.408, 0.466),
			"eye_rad": 0.082,
			"lid": Color("#F49342"),
			"crown_pos": Vector2(216, 128),
			"crown_scale": Vector2(0.95, 0.85),
			"pearl_pos": Vector2(214, 52),
			"needs_crown": true,
			"splash_scale": 0.72,
			"splash_offset": Vector2(-4, -8),
		},
		"seahorse": {
			"src": "mascot_ocean_seahorse_home.png",
			"eye_l": Vector2(0.352, 0.352),
			"eye_r": Vector2(0.512, 0.352),
			"eye_rad": 0.072,
			"lid": Color("#DFB7CA"),
			"crown_pos": Vector2(256, 60),
			"crown_scale": Vector2(0.0, 0.0),
			"pearl_pos": Vector2(138, 178),
			"needs_crown": false,
			"splash_scale": 0.68,
			"splash_offset": Vector2(0, -8),
		},
		"anglerfish": {
			"src": "mascot_ocean_anglerfish_home.png",
			"eye_l": Vector2(0.288, 0.518),
			"eye_r": Vector2(0.512, 0.514),
			"eye_rad": 0.098,
			"lid": Color("#2F6795"),
			"crown_pos": Vector2(246, 152),
			"crown_scale": Vector2(0.92, 0.85),
			"pearl_pos": Vector2(246, 68),
			"needs_crown": true,
			"splash_scale": 0.72,
			"splash_offset": Vector2(0, -6),
		},
	}

	var filter_sh := Shader.new()
	filter_sh.code = POSE_FILTER_SHADER
	var dome_sh := Shader.new()
	dome_sh.code = BUBBLE_DOME_SHADER
	var back_sh := Shader.new()
	back_sh.code = BACK_GLASS_SHADER
	var tiara_sh := Shader.new()
	tiara_sh.code = TIARA_SHADER

	for sp_name in specs.keys():
		var cfg: Dictionary = specs[sp_name]
		var tex := ImageTexture.create_from_image(Image.load_from_file(dir.path_join(str(cfg["src"]))))

		# 1. WIN POSE
		await _bake_pose(dir.path_join("mascot_ocean_%s_win.png" % sp_name), func(sv: SubViewport) -> void:
			var spr := TextureRect.new()
			spr.texture = tex
			spr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			spr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			spr.position = Vector2(36, 56)
			spr.size = Vector2(440, 440)
			spr.pivot_offset = spr.size * 0.5
			spr.rotation = -0.04
			var mat := ShaderMaterial.new()
			mat.shader = filter_sh
			mat.set_shader_parameter("pose_mode", 0)
			spr.material = mat
			sv.add_child(spr)

			if bool(cfg["needs_crown"]):
				var cr := ColorRect.new()
				var cr_m := ShaderMaterial.new()
				cr_m.shader = tiara_sh
				cr.material = cr_m
				cr.size = Vector2(118, 92) * (cfg["crown_scale"] as Vector2)
				cr.position = (cfg["crown_pos"] as Vector2) - cr.size * 0.5
				cr.pivot_offset = cr.size * 0.5
				cr.rotation = -0.04
				sv.add_child(cr)

			if pearl_tex != null:
				var pr := TextureRect.new()
				pr.texture = pearl_tex
				pr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				pr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				pr.size = Vector2(96, 96)
				pr.position = (cfg["pearl_pos"] as Vector2) - pr.size * 0.5
				sv.add_child(pr)
		)

		# 2. SAD POSE
		await _bake_pose(dir.path_join("mascot_ocean_%s_sad.png" % sp_name), func(sv: SubViewport) -> void:
			var spr := TextureRect.new()
			spr.texture = tex
			spr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			spr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			spr.position = Vector2(22, 34)
			spr.size = Vector2(468, 468)
			spr.pivot_offset = spr.size * 0.5
			spr.rotation = 0.04
			var mat := ShaderMaterial.new()
			mat.shader = filter_sh
			mat.set_shader_parameter("pose_mode", 1)
			mat.set_shader_parameter("eye_l", cfg["eye_l"])
			mat.set_shader_parameter("eye_r", cfg["eye_r"])
			mat.set_shader_parameter("eye_rad", float(cfg["eye_rad"]))
			mat.set_shader_parameter("lid_color", cfg["lid"])
			spr.material = mat
			sv.add_child(spr)
		)

		# 3. SPLASH SLEEP POSE (inside crystal iridescent bubble + scallop cushion)
		await _bake_pose(dir.path_join("mascot_ocean_%s_splash.png" % sp_name), func(sv: SubViewport) -> void:
			var back_d := ColorRect.new()
			back_d.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			var bmat := ShaderMaterial.new()
			bmat.shader = back_sh
			back_d.material = bmat
			sv.add_child(back_d)

			var sc: float = float(cfg["splash_scale"])
			var sz := 512.0 * sc
			var spr := TextureRect.new()
			spr.texture = tex
			spr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			spr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			spr.position = Vector2((512.0 - sz) * 0.5, (512.0 - sz) * 0.5) + (cfg["splash_offset"] as Vector2)
			spr.size = Vector2(sz, sz)
			var mat := ShaderMaterial.new()
			mat.shader = filter_sh
			mat.set_shader_parameter("pose_mode", 2)
			mat.set_shader_parameter("eye_l", cfg["eye_l"])
			mat.set_shader_parameter("eye_r", cfg["eye_r"])
			mat.set_shader_parameter("eye_rad", float(cfg["eye_rad"]))
			mat.set_shader_parameter("lid_color", cfg["lid"])
			spr.material = mat
			sv.add_child(spr)

			var front_d := ColorRect.new()
			front_d.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			var fmat := ShaderMaterial.new()
			fmat.shader = dome_sh
			front_d.material = fmat
			sv.add_child(front_d)
		)

	print("OCEAN_MASCOT_VARIANTS_BAKED_OK")
	quit(0)


func _bake_pose(out_path: String, builder: Callable) -> void:
	var sv := SubViewport.new()
	sv.size = Vector2i(512, 512)
	sv.transparent_bg = true
	sv.disable_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	builder.call(sv)
	for _i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := sv.get_texture().get_image()
	if img != null:
		img.save_png(out_path)
		print("BAKED ", out_path.get_file())
	sv.queue_free()
	await process_frame
