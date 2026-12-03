class_name LevelBook
extends RefCounted

## Facade forwarding to LevelRepository (35+ original solver-validated levels).


static func count() -> int:
	return LevelRepository.count()


static func make(index: int) -> Dictionary:
	return LevelRepository.get_level(index)
