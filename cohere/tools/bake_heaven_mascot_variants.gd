extends SceneTree

## Bakes Win, Sad, and Sleeping (Splash) 512x512 transparent RGBA pose variants
## for the first 4 Heaven Kingdom 3D mascots (Angel Bunny, Baby Pegasus,
## Celestial Unicorn, Divine Swan) in OpenGL 3.3.

const HEAVEN_BUBBLE_DOME_SHADER := """
shader_type canvas_item;

void fragment() {
	vec2 p = (UV - vec2(0.5, 0.455)) * vec2(1.0, 1.04);
	float r = length(p);
	vec4 col = vec4(0.0);

	// 1. Soft cream-pearl & champagne-gold scalloped cloud cushion beneath sleep dome
	vec2 cp = UV - vec2(0.5, 0.845);
	float sc_wave = 0.018 * abs(cos(cp.x * 36.0));
	float cush_d = length(vec2(cp.x * 1.12, cp.y * 4.0)) - (0.375 + sc_wave);
	if (cush_d < 0.022) {
		float cm = 1.0 - smoothstep(-0.014, 0.016, cush_d);
		float ribs = 0.5 + 0.5 * cos(cp.x * 48.0);
		vec3 top_p = vec3(1.0, 0.98, 0.94);
		vec3 bot_p = vec3(0.58, 0.47, 0.72);
		vec3 ccol = mix(top_p, bot_p, smoothstep(-0.08, 0.09, cp.y));
		ccol -= vec3(0.05, 0.04, 0.02) * (1.0 - ribs) * 0.36;
		// Subtle golden satin trim highlight
		float trim = exp(-abs(cp.y) * 52.0) * 0.24;
		ccol += vec3(0.95, 0.80, 0.46) * trim;
		col = mix(col, vec4(ccol, 1.0), cm);
	}

	// 2. Iridescent celestial pearl-gold & soft rose-lavender sleep dome
	float dome_r = 0.42;
	if (r < dome_r) {
		float nr = r / dome_r;
		float rim = pow(nr, 3.5);
		vec3 irid = mix(vec3(1.0, 0.88, 0.96), vec3(0.98, 0.90, 0.66), 0.5 + 0.5 * sin(p.x * 5.2 - p.y * 4.6));
		float spec1 = exp(-length((p - vec2(-0.17, -0.22)) * vec2(1.5, 2.3)) * 11.0);
		float spec2 = exp(-length((p - vec2(0.24, -0.14)) * vec2(2.3, 1.5)) * 16.0);
		vec3 bubble_rgb = mix(vec3(0.96, 0.93, 1.0), irid, 0.50) + vec3(1.0, 0.98, 0.94) * (spec1 * 0.95 + spec2 * 0.65);
		float bubble_a = clamp(0.05 + rim * 0.42 + spec1 * 0.52 + spec2 * 0.28, 0.0, 0.80);
		float stroke = smoothstep(0.964, 0.992, nr) * (1.0 - smoothstep(0.992, 1.0, nr));
		bubble_rgb = mix(bubble_rgb, vec3(1.0, 0.91, 0.72), stroke * 0.88);
		col.rgb = mix(col.rgb, bubble_rgb, bubble_a);
		col.a = max(col.a, bubble_a);
	}
	COLOR = col;
}
"""

const HEAVEN_BACK_GLASS_SHADER := """
shader_type canvas_item;
void fragment() {
	vec2 p = (UV - vec2(0.5, 0.455)) * vec2(1.0, 1.04);
	float r = length(p);
	float dome_r = 0.415;
	if (r > dome_r) { COLOR = vec4(0.0); }
	else {
		float nr = r / dome_r;
		vec3 bg = mix(vec3(1.0, 0.96, 0.98), vec3(0.60, 0.50, 0.86), pow(nr, 1.55));
		COLOR = vec4(bg, 0.28);
	}
}
"""

const HEAVEN_POSE_FILTER := """
shader_type canvas_item;
uniform int pose_mode = 0; // 0=win radiant gold-pearl glow, 1=sad worried+tear, 2=sleep closed eyelids
uniform vec2 eye_l = vec2(0.35, 0.45);
uniform vec2 eye_r = vec2(0.55, 0.45);
uniform float eye_rad = 0.055;
uniform vec4 lid_color : source_color = vec4(0.95, 0.92, 0.90, 1.0);

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (tex.a < 0.01) { COLOR = tex; }
	else {
		vec3 rgb = tex.rgb;
		if (pose_mode == 0) {
			// Radiant golden-pearl joy luminance + gentle cheek warmth
			rgb = mix(rgb, rgb * vec3(1.06, 1.04, 1.00) + vec3(0.025, 0.020, 0.010), 0.34);
		} else if (pose_mode == 1) {
			// Gentle cool twilight tint + furrowed worried brows & glossy pearl-blue teardrops
			float lum = dot(rgb, vec3(0.299, 0.587, 0.114));
			rgb = mix(rgb, vec3(lum * 0.92, lum * 0.90, lum * 1.02), 0.18);
			for (int e = 0; e < 2; e++) {
				vec2 ec = (e == 0) ? eye_l : eye_r;
				float side = (e == 0) ? -1.0 : 1.0;
				vec2 bp = UV - (ec + vec2(side * eye_rad * 0.10, -eye_rad * 1.25));
				float brow_y = bp.y - side * bp.x * 0.34;
				float brow = (1.0 - smoothstep(0.005, 0.013, abs(brow_y))) * (1.0 - smoothstep(eye_rad * 0.56, eye_rad * 0.88, abs(bp.x)));
				rgb = mix(rgb, vec3(0.48, 0.38, 0.56), brow * 0.82);

				vec2 tc = ec + vec2(side * eye_rad * 0.62, eye_rad * 0.82);
				float td = length((UV - tc) * vec2(1.0, 1.55));
				float drop = 1.0 - smoothstep(0.014, 0.024, td);
				float hl = 1.0 - smoothstep(0.004, 0.009, length(UV - (tc + vec2(-0.005, -0.004))));
				rgb = mix(rgb, vec3(0.72, 0.90, 1.0), drop * 0.86);
				rgb = mix(rgb, vec3(1.0), hl * 0.95);
			}
		} else if (pose_mode == 2) {
			// Peaceful closed sleeping eyelids seamlessly blended into soft cream fur
			rgb = mix(rgb, rgb * vec3(0.96, 0.95, 1.0), 0.12);
			for (int e = 0; e < 2; e++) {
				vec2 ec = (e == 0) ? eye_l : eye_r;
				float cover_r = eye_rad * 1.26;
				float d = length((UV - ec) * vec2(0.95, 1.02));
				float cover = 1.0 - smoothstep(cover_r * 0.78, cover_r * 1.05, d);
				vec3 lid_grad = mix(lid_color.rgb * 1.02, lid_color.rgb * 0.88, smoothstep(-cover_r, cover_r, UV.y - ec.y));
				vec2 ep = UV - (ec + vec2(0.0, eye_rad * 0.22));
				float arc_y = ep.y + (ep.x * ep.x) * 4.2 - eye_rad * 0.04;
				float lash = (1.0 - smoothstep(0.004, 0.011, abs(arc_y))) * (1.0 - smoothstep(eye_rad * 0.58, eye_rad * 0.86, abs(ep.x)));
				rgb = mix(rgb, lid_grad, cover * 0.98);
				rgb = mix(rgb, vec3(0.26, 0.20, 0.34), lash * 0.92);
			}
		}
		COLOR = vec4(clamp(rgb, 0.0, 1.0), tex.a);
	}
}
"""

const CELESTIAL_SPARK_AURA_SHADER := """
shader_type canvas_item;
float star4(vec2 q, float s) {
	vec2 a = abs(q);
	return max(min(a.x * 3.8 + a.y, a.y * 3.8 + a.x) - s, length(q) - s * 1.05);
}
void fragment() {
	vec2 p = UV - vec2(0.5);
	vec4 col = vec4(0.0);
	vec2 pts[6] = vec2[6](
		vec2(-0.34, -0.26), vec2(0.35, -0.22), vec2(-0.38, 0.08),
		vec2(0.38, 0.12), vec2(-0.22, -0.40), vec2(0.24, -0.39)
	);
	float szs[6] = float[6](0.068, 0.062, 0.048, 0.052, 0.045, 0.045);
	for (int i = 0; i < 6; i++) {
		float d = star4(p - pts[i], szs[i]);
		float core = 1.0 - smoothstep(-0.006, 0.010, d);
		float glow = exp(-length(p - pts[i]) * 24.0) * 0.45;
		vec3 scol = (i % 2 == 0) ? vec3(1.0, 0.88, 0.45) : vec3(1.0, 0.84, 0.94);
		col.rgb = max(col.rgb, mix(scol, vec3(1.0, 0.94, 0.74), core * 0.45));
		col.a = max(col.a, clamp(core + glow, 0.0, 1.0));
	}
	COLOR = col;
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
		print("HEAVEN_MASCOT_POSE_BAKED ", out_path)
	sv.queue_free()
	await process_frame


func _run() -> void:
	var dir := ProjectSettings.globalize_path("res://assets/textures/mascots")
	var specs := {
		"mascot_heaven_bunny": {
			"src": "mascot_heaven_bunny_home.png",
			"eye_l": Vector2(0.355, 0.455),
			"eye_r": Vector2(0.519, 0.463),
			"eye_rad": 0.048,
			"lid": Color("#F2ECEA"),
			"splash_scale": 0.65,
			"splash_offset": Vector2(0, 6),
		},
		"mascot_heaven_pegasus": {
			"src": "mascot_heaven_pegasus_home.png",
			"eye_l": Vector2(0.294, 0.355),
			"eye_r": Vector2(0.467, 0.359),
			"eye_rad": 0.056,
			"lid": Color("#F5EFEA"),
			"splash_scale": 0.66,
			"splash_offset": Vector2(0, 4),
		},
		"mascot_heaven_unicorn": {
			"src": "mascot_heaven_unicorn_home.png",
			"eye_l": Vector2(0.278, 0.424),
			"eye_r": Vector2(0.461, 0.437),
			"eye_rad": 0.061,
			"lid": Color("#F5EEEC"),
			"splash_scale": 0.66,
			"splash_offset": Vector2(0, 6),
		},
		"mascot_heaven_swan": {
			"src": "mascot_heaven_swan_home.png",
			"eye_l": Vector2(0.341, 0.343),
			"eye_r": Vector2(0.528, 0.353),
			"eye_rad": 0.054,
			"lid": Color("#F4EEEC"),
			"splash_scale": 0.65,
			"splash_offset": Vector2(0, 4),
		},
	}

	var filter_sh := Shader.new()
	filter_sh.code = HEAVEN_POSE_FILTER
	var dome_sh := Shader.new()
	dome_sh.code = HEAVEN_BUBBLE_DOME_SHADER
	var back_sh := Shader.new()
	back_sh.code = HEAVEN_BACK_GLASS_SHADER
	var spark_sh := Shader.new()
	spark_sh.code = CELESTIAL_SPARK_AURA_SHADER

	for mid in specs.keys():
		var cfg: Dictionary = specs[mid]
		var tex := ImageTexture.create_from_image(Image.load_from_file(dir.path_join(str(cfg["src"]))))

		# 1. WIN POSE (radiant warm joy tilt + golden/rose celestial stars aura)
		await _bake_pose(dir.path_join("%s_win.png" % mid), func(sv: SubViewport) -> void:
			var sp := ColorRect.new()
			var sp_m := ShaderMaterial.new()
			sp_m.shader = spark_sh
			sp.material = sp_m
			sp.size = Vector2(512, 512)
			sv.add_child(sp)

			var spr := TextureRect.new()
			spr.texture = tex
			spr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			spr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			spr.position = Vector2(30, 38)
			spr.size = Vector2(452, 452)
			spr.pivot_offset = spr.size * 0.5
			spr.rotation = -0.045
			var mat := ShaderMaterial.new()
			mat.shader = filter_sh
			mat.set_shader_parameter("pose_mode", 0)
			spr.material = mat
			sv.add_child(spr)
		)

		# 2. SAD POSE (gentle worried droop + brows + teardrops)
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

		# 3. SPLASH SLEEP POSE (serene celestial cloud dome + closed sleeping eyelids)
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
			spr.position = Vector2(256, 236) - s_sz * 0.5 + (cfg["splash_offset"] as Vector2)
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

	print("HEAVEN_MASCOT_POSES_ALL_OK")
	quit(0)
