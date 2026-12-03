extends SceneTree

## Headless shader compilation check (godot-shaders Pattern 4).

func _initialize() -> void:
	var paths := _find("res://shaders", "gdshader")
	var failed := 0
	for p in paths:
		print("Compiling shader: ", p)
		var sh := load(p) as Shader
		if sh == null:
			failed += 1
			push_error("Failed to load shader: %s" % p)
			continue
		sh.get_shader_uniform_list()
	print("SHADERS_COMPILED count=%d failed=%d" % [paths.size(), failed])
	quit(1 if failed > 0 else 0)


func _find(dir: String, ext: String) -> PackedStringArray:
	var found := PackedStringArray()
	if not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(dir)):
		return found
	for file in DirAccess.get_files_at(dir):
		if file.get_extension() == ext:
			found.append(dir.path_join(file))
	for sub in DirAccess.get_directories_at(dir):
		if not sub.begins_with("."):
			found.append_array(_find(dir.path_join(sub), ext))
	return found
