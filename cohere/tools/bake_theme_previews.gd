extends SceneTree

## Bakes high-resolution (256x400) cosmic preview portraits for every theme in ThemeCatalog
## using the live starfield_bg.gdshader so the Theme Selection Grid displays genuine
## rich art thumbnails matching each theme's sky, nebula, glow, and star colors.

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var out_dir := ProjectSettings.globalize_path("res://assets/textures/themes")
	DirAccess.make_dir_recursive_absolute(out_dir)

	var sv := SubViewport.new()
	sv.size = Vector2i(256, 400)
	sv.disable_3d = true
	sv.transparent_bg = false
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)

	var rect := ColorRect.new()
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/starfield_bg.gdshader")
	if ResourceLoader.exists("res://assets/textures/bg_nebula_clouds.png"):
		mat.set_shader_parameter("nebula_tex", load("res://assets/textures/bg_nebula_clouds.png"))
	mat.set_shader_parameter("viewport_size", Vector2(256.0, 400.0))
	rect.material = mat
	sv.add_child(rect)

	for _i in 3:
		await process_frame

	var themes: Array[Dictionary] = ThemeCatalog.all_themes()
	for t in themes:
		mat.set_shader_parameter("top_color", t["top"])
		mat.set_shader_parameter("mid_color", t["mid"])
		mat.set_shader_parameter("glow_color", t["glow"])
		mat.set_shader_parameter("star_tint", t["stars"])
		for _f in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var img: Image = sv.get_texture().get_image()
		if img != null:
			var p := out_dir.path_join("%s.png" % str(t["id"]))
			img.save_png(p)
			print("BAKED_THEME_PREVIEW ", t["id"], " -> ", p)

	sv.queue_free()
	await process_frame
	print("THEME_PREVIEWS_DONE count=%d" % themes.size())
	quit(0)
