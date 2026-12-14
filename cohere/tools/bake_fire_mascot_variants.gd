extends SceneTree

## Bakes Win, Sad, and Sleeping poses (512x512 transparent RGBA) for the 3 generated
## Fire Kingdom 3D mascots (mascot_fire_dragon, mascot_fire_magma_turtle, mascot_fire_salamander)
## with warm golden ember celebration crowns, worried teardrops, and warm amber sleep domes.

const FIRE_BUBBLE_DOME_SHADER := """
shader_type canvas_item;

void fragment() {
	vec2 p = (UV - vec2(0.5, 0.455)) * vec2(1.0, 1.04);
	float r = length(p);
	vec4 col = vec4(0.0);

	// 1. Warm velvet burgundy-gold cushion under slumber bubble
	vec2 cp = UV - vec2(0.5, 0.845);
	float sc_wave = 0.016 * abs(cos(cp.x * 38.0));
	float cush_d = length(vec2(cp.x * 1.12, cp.y * 4.0)) - (0.37 + sc_wave);
	if (cush_d < 0.020) {
		float cm = 1.0 - smoothstep(-0.014, 0.016, cush_d);
		float ribs = 0.5 + 0.5 * cos(cp.x * 50.0);
		vec3 top_p = vec3(1.0, 0.88, 0.72);
		vec3 bot_p = vec3(0.56, 0.24, 0.20);
		vec3 ccol = mix(top_p, bot_p, smoothstep(-0.08, 0.09, cp.y));
		ccol -= vec3(0.08, 0.05, 0.04) * (1.0 - ribs) * 0.42;
		ccol += vec3(0.18, 0.12, 0.04) * exp(-cp.y * cp.y * 120.0) * 0.35;
		col = mix(col, vec4(ccol, 1.0), cm);
	}

	// 2. Iridescent warm amber-peach volcanic glass dome
	float dome_r = 0.42;
	if (r < dome_r) {
		float nr = r / dome_r;
		float rim = pow(nr, 3.6);
		vec3 irid = mix(vec3(1.0, 0.88, 0.56), vec3(1.0, 0.64, 0.38), 0.5 + 0.5 * sin(p.x * 5.2 - p.y * 4.6));
		float spec1 = exp(-length((p - vec2(-0.17, -0.22)) * vec2(1.5, 2.3)) * 11.0);
		float spec2 = exp(-length((p - vec2(0.24, -0.14)) * vec2(2.3, 1.5)) * 16.0);
		vec3 bubble_rgb = mix(vec3(1.0, 0.90, 0.68), irid, 0.52) + vec3(1.0, 0.96, 0.86) * (spec1 * 0.95 + spec2 * 0.64);
		float bubble_a = clamp(0.05 + rim * 0.44 + spec1 * 0.55 + spec2 * 0.30, 0.0, 0.82);
		float stroke = smoothstep(0.965, 0.992, nr) * (1.0 - smoothstep(0.992, 1.0, nr));
		bubble_rgb = mix(bubble_rgb, vec3(1.0, 0.92, 0.72), stroke * 0.85);
		col.rgb = mix(col.rgb, bubble_rgb, bubble_a);
		col.a = max(col.a, bubble_a);
	}
	COLOR = col;
}
"""

const FIRE_BACK_GLASS_SHADER := """
shader_type canvas_item;
void fragment() {
	vec2 p = (UV - vec2(0.5, 0.455)) * vec2(1.0, 1.04);
	float r = length(p);
	float dome_r = 0.415;
	if (r > dome_r) { COLOR = vec4(0.0); }
	else {
		float nr = r / dome_r;
		vec3 bg = mix(vec3(1.0, 0.92, 0.78), vec3(0.86, 0.48, 0.24), pow(nr, 1.6));
		COLOR = vec4(bg, 0.24);
	}
}
"""

const FIRE_POSE_FILTER := """
shader_type canvas_item;
uniform int pose_mode = 0; // 0=win warm, 1=sad worried+tear, 2=sleep closed eyelids
uniform vec2 eye_l = vec2(0.35, 0.45);
uniform vec2 eye_r = vec2(0.55, 0.45);
uniform float eye_rad = 0.064;
uniform vec4 lid_color : source_color = vec4(0.92, 0.48, 0.25, 1.0);

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (tex.a < 0.01) { COLOR = tex; }
	else {
		vec3 rgb = tex.rgb;
		if (pose_mode == 0) {
			rgb = mix(rgb, rgb * vec3(1.08, 1.04, 0.94) + vec3(0.025, 0.015, 0.0), 0.35);
		} else if (pose_mode == 1) {
			float lum = dot(rgb, vec3(0.299, 0.587, 0.114));
			rgb = mix(rgb, vec3(lum * 0.95, lum * 0.90, lum * 0.94), 0.16);
			for (int e = 0; e < 2; e++) {
				vec2 ec = (e == 0) ? eye_l : eye_r;
				float side = (e == 0) ? -1.0 : 1.0;
				vec2 bp = UV - (ec + vec2(side * eye_rad * 0.10, -eye_rad * 1.15));
				float brow_y = bp.y - side * bp.x * 0.32;
				float brow = (1.0 - smoothstep(0.006, 0.014, abs(brow_y))) * (1.0 - smoothstep(eye_rad * 0.55, eye_rad * 0.85, abs(bp.x)));
				rgb = mix(rgb, lid_color.rgb * 0.44, brow * 0.82);
				vec2 tc = ec + vec2(side * eye_rad * 0.56, eye_rad * 0.72);
				float td = length((UV - tc) * vec2(1.0, 1.55));
				float drop = 1.0 - smoothstep(0.014, 0.024, td);
				float hl = 1.0 - smoothstep(0.004, 0.009, length(UV - (tc + vec2(-0.005, -0.004))));
				rgb = mix(rgb, vec3(0.76, 0.95, 1.0), drop * 0.78);
				rgb = mix(rgb, vec3(1.0), hl * 0.90);
			}
		} else if (pose_mode == 2) {
			rgb = mix(rgb, rgb * vec3(0.98, 0.95, 0.92), 0.14);
			for (int e = 0; e < 2; e++) {
				vec2 ec = (e == 0) ? eye_l : eye_r;
				float d = length((UV - ec) * vec2(1.0, 0.96));
				float cover = 1.0 - smoothstep(eye_rad * 0.90, eye_rad * 1.15, d);
				vec3 lid_grad = mix(lid_color.rgb * 1.08, lid_color.rgb * 0.84, smoothstep(-eye_rad, eye_rad, UV.y - ec.y));
				vec2 ep = UV - (ec + vec2(0.0, eye_rad * 0.18));
				float arc_y = ep.y + (ep.x * ep.x) * 4.5 - eye_rad * 0.04;
				float lash = (1.0 - smoothstep(0.004, 0.010, abs(arc_y))) * (1.0 - smoothstep(eye_rad * 0.56, eye_rad * 0.80, abs(ep.x)));
				rgb = mix(rgb, lid_grad, cover * 0.98);
				rgb = mix(rgb, vec3(0.18, 0.10, 0.10), lash * 0.95);
			}
		}
		COLOR = vec4(rgb, tex.a);
	}
}
"""

const FIRE_CROWN_SHADER := """
shader_type canvas_item;
void fragment() {
	vec2 p = UV - vec2(0.5, 0.58);
	float bend = p.x * p.x * 0.42;
	float y_c = p.y - bend;
	float base_bar = max(abs(p.x) - 0.30, abs(y_c - 0.09) - 0.062);
	float p_mid = length(vec2(p.x * 2.1, (y_c + 0.07) * 1.1)) - 0.22;
	float p_l = length(vec2((p.x + 0.20) * 2.4, (y_c + 0.03) * 1.25)) - 0.16;
	float p_r = length(vec2((p.x - 0.20) * 2.4, (y_c + 0.03) * 1.25)) - 0.16;
	float sdf = max(min(min(base_bar, p_mid), min(p_l, p_r)), y_c - 0.155);
	if (sdf > 0.025) { COLOR = vec4(0.0); }
	else {
		float m = 1.0 - smoothstep(-0.015, 0.015, sdf);
		vec3 gcol = mix(vec3(1.0, 0.90, 0.42), vec3(0.84, 0.46, 0.12), smoothstep(-0.22, 0.16, y_c));
		// Glowing ruby/amber center gem
		float g0 = 1.0 - smoothstep(0.036, 0.048, length(UV - vec2(0.5, 0.65)));
		float g1 = 1.0 - smoothstep(0.024, 0.034, length(UV - vec2(0.5, 0.31)));
		float gems = max(g0, g1);
		gcol = mix(gcol, vec3(1.0, 0.38, 0.18), gems * 0.95);
		float edge_rim = smoothstep(-0.025, 0.0, sdf);
		gcol = mix(gcol, vec3(0.54, 0.24, 0.06), edge_rim * 0.45);
		COLOR = vec4(gcol, max(m, gems));
	}
}
"""


func _initialize() -> void:
	call_deferred("_run")


func _bake_pose(out_path: String, draw_fn: Callable) -> void:
	var sv := SubViewport.new()
	sv.size = Vector2i(512, 512)
	sv.transparent_bg = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	draw_fn.call(sv)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img := sv.get_texture().get_image()
	if img != null:
		img.save_png(out_path)
		print("FIRE_MASCOT_POSE_BAKED ", out_path)
	sv.queue_free()
	await process_frame


func _run() -> void:
	var dir := ProjectSettings.globalize_path("res://assets/textures/mascots")
	var specs := {
		"mascot_fire_dragon": {
			"src": "mascot_fire_dragon_home.png",
			"eye_l": Vector2(0.370, 0.382),
			"eye_r": Vector2(0.548, 0.378),
			"eye_rad": 0.056,
			"lid": Color("#EA6C3B"),
			"crown_pos": Vector2(246, 118),
			"crown_scale": Vector2(0.68, 0.64),
			"splash_scale": 0.68,
			"splash_offset": Vector2(0, -8),
		},
		"mascot_fire_magma_turtle": {
			"src": "mascot_fire_magma_turtle_home.png",
			"eye_l": Vector2(0.228, 0.358),
			"eye_r": Vector2(0.382, 0.355),
			"eye_rad": 0.060,
			"lid": Color("#F08A38"),
			"crown_pos": Vector2(180, 108),
			"crown_scale": Vector2(0.84, 0.78),
			"splash_scale": 0.68,
			"splash_offset": Vector2(-4, -8),
		},
		"mascot_fire_salamander": {
			"src": "mascot_fire_salamander_home.png",
			"eye_l": Vector2(0.342, 0.376),
			"eye_r": Vector2(0.514, 0.370),
			"eye_rad": 0.067,
			"lid": Color("#F6A146"),
			"crown_pos": Vector2(224, 114),
			"crown_scale": Vector2(0.84, 0.78),
			"splash_scale": 0.68,
			"splash_offset": Vector2(-2, -8),
		},
		"mascot_fire_phoenix": {
			"src": "mascot_fire_phoenix_home.png",
			"eye_l": Vector2(0.412, 0.398),
			"eye_r": Vector2(0.584, 0.422),
			"eye_rad": 0.056,
			"lid": Color("#F4843D"),
			"crown_pos": Vector2(236, 98),
			"crown_scale": Vector2(0.56, 0.52),
			"splash_scale": 0.66,
			"splash_offset": Vector2(0, 4),
		},
		"mascot_fire_obsidian_wolf": {
			"src": "mascot_fire_obsidian_wolf_home.png",
			"eye_l": Vector2(0.392, 0.392),
			"eye_r": Vector2(0.566, 0.394),
			"eye_rad": 0.050,
			"lid": Color("#46444E"),
			"crown_pos": Vector2(248, 124),
			"crown_scale": Vector2(0.68, 0.64),
			"splash_scale": 0.68,
			"splash_offset": Vector2(-2, 4),
		},
		"mascot_fire_fox": {
			"src": "mascot_fire_fox_home.png",
			"eye_l": Vector2(0.356, 0.378),
			"eye_r": Vector2(0.514, 0.384),
			"eye_rad": 0.050,
			"lid": Color("#F08338"),
			"crown_pos": Vector2(232, 134),
			"crown_scale": Vector2(0.62, 0.58),
			"splash_scale": 0.65,
			"splash_offset": Vector2(0, 8),
		},
		"mascot_fire_flame_lion": {
			"src": "mascot_fire_flame_lion_home.png",
			"eye_l": Vector2(0.376, 0.370),
			"eye_r": Vector2(0.542, 0.376),
			"eye_rad": 0.054,
			"lid": Color("#F5A547"),
			"crown_pos": Vector2(252, 82),
			"crown_scale": Vector2(0.62, 0.58),
			"splash_scale": 0.65,
			"splash_offset": Vector2(0, 6),
		},
		"mascot_fire_solar_bird": {
			"src": "mascot_fire_solar_bird_home.png",
			"eye_l": Vector2(0.370, 0.402),
			"eye_r": Vector2(0.498, 0.405),
			"eye_rad": 0.045,
			"lid": Color("#FCE09D"),
			"crown_pos": Vector2(228, 108),
			"crown_scale": Vector2(0.56, 0.52),
			"splash_scale": 0.62,
			"splash_offset": Vector2(0, 6),
		},
	}

	var only_ids := [
		"mascot_fire_phoenix",
		"mascot_fire_obsidian_wolf",
		"mascot_fire_fox",
		"mascot_fire_flame_lion",
		"mascot_fire_solar_bird",
	]

	var filter_sh := Shader.new()
	filter_sh.code = FIRE_POSE_FILTER
	var dome_sh := Shader.new()
	dome_sh.code = FIRE_BUBBLE_DOME_SHADER
	var back_sh := Shader.new()
	back_sh.code = FIRE_BACK_GLASS_SHADER
	var crown_sh := Shader.new()
	crown_sh.code = FIRE_CROWN_SHADER

	for mid in only_ids:
		var cfg: Dictionary = specs[mid]
		var tex := ImageTexture.create_from_image(Image.load_from_file(dir.path_join(str(cfg["src"]))))

		# 1. WIN POSE
		await _bake_pose(dir.path_join("%s_win.png" % mid), func(sv: SubViewport) -> void:
			var spr := TextureRect.new()
			spr.texture = tex
			spr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			spr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			spr.position = Vector2(32, 48)
			spr.size = Vector2(448, 448)
			spr.pivot_offset = spr.size * 0.5
			spr.rotation = -0.04
			var mat := ShaderMaterial.new()
			mat.shader = filter_sh
			mat.set_shader_parameter("pose_mode", 0)
			spr.material = mat
			sv.add_child(spr)

			var cr := ColorRect.new()
			var cr_m := ShaderMaterial.new()
			cr_m.shader = crown_sh
			cr.material = cr_m
			cr.size = Vector2(118, 92) * (cfg["crown_scale"] as Vector2)
			cr.position = (cfg["crown_pos"] as Vector2) - cr.size * 0.5
			cr.pivot_offset = cr.size * 0.5
			cr.rotation = -0.04
			sv.add_child(cr)
		)

		# 2. SAD POSE
		await _bake_pose(dir.path_join("%s_sad.png" % mid), func(sv: SubViewport) -> void:
			var spr := TextureRect.new()
			spr.texture = tex
			spr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			spr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			spr.position = Vector2(24, 34)
			spr.size = Vector2(464, 464)
			spr.pivot_offset = spr.size * 0.5
			spr.rotation = 0.035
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

		# 3. SPLASH SLEEP POSE
		await _bake_pose(dir.path_join("%s_splash.png" % mid), func(sv: SubViewport) -> void:
			var back := ColorRect.new()
			var bmat := ShaderMaterial.new()
			bmat.shader = back_sh
			back.material = bmat
			back.size = Vector2(512, 512)
			sv.add_child(back)

			var spr := TextureRect.new()
			spr.texture = tex
			spr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			spr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			var s_sc: float = float(cfg["splash_scale"])
			var s_sz := Vector2(512, 512) * s_sc
			spr.size = s_sz
			spr.position = Vector2(256, 238) - s_sz * 0.5 + (cfg["splash_offset"] as Vector2)
			var mat := ShaderMaterial.new()
			mat.shader = filter_sh
			mat.set_shader_parameter("pose_mode", 2)
			mat.set_shader_parameter("eye_l", cfg["eye_l"])
			mat.set_shader_parameter("eye_r", cfg["eye_r"])
			mat.set_shader_parameter("eye_rad", float(cfg["eye_rad"]))
			mat.set_shader_parameter("lid_color", cfg["lid"])
			spr.material = mat
			sv.add_child(spr)

			var dome := ColorRect.new()
			var dmat := ShaderMaterial.new()
			dmat.shader = dome_sh
			dome.material = dmat
			dome.size = Vector2(512, 512)
			sv.add_child(dome)
		)

	print("FIRE_MASCOT_POSES_ALL_OK")
	quit(0)
