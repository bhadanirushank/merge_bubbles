extends Node

## Adapter delegating persistence to SaveService (v2) while keeping the
## SaveManager autoload path compatible for existing game systems and tests.

const SAVE_VERSION := SaveService.SAVE_VERSION
const DEFAULT_SAVE_PATH := SaveService.DEFAULT_SAVE_PATH

var save_path: String = DEFAULT_SAVE_PATH


static func default_data(now_unix: int = 0) -> Dictionary:
	return SaveService.default_data(now_unix)


func save_atomic(data: Dictionary, path: String = "") -> Error:
	var target: String = path if path != "" else save_path
	var svc := SaveService.new()
	svc.save_path = save_path
	var err: Error = svc.save_atomic(data, target)
	svc.free()
	return err


func load_save(path: String = "", now_unix: int = 0) -> Dictionary:
	var svc := SaveService.new()
	svc.save_path = save_path
	var data: Dictionary = svc.load_save(path, now_unix)
	svc.free()
	return data


static func validate_and_sanitize(raw: Dictionary, now_unix: int = 0) -> Dictionary:
	return SaveService.validate_and_sanitize(raw, now_unix)
