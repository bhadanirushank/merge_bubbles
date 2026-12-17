class_name ArkStarRow
extends HBoxContainer

## Displays 0..3 stars using the existing 3D gold/empty star icons with optional
## MotionKit pop-in stagger.

const STAR_GOLD_PATH := "res://assets/textures/icon_star_gold.png"
const STAR_EMPTY_PATH := "res://assets/textures/icon_star_empty.png"

@export_range(0, 3) var stars: int = 3
@export var star_size: Vector2 = Vector2(28, 28)

var _slots: Array[TextureRect] = []


func _ready() -> void:
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_theme_constant_override("separation", 4)
	alignment = BoxContainer.ALIGNMENT_CENTER
	_ensure_slots()
	set_stars(stars, false)


func _ensure_slots() -> void:
	if _slots.size() == 3:
		return
	for ch in get_children():
		ch.queue_free()
	_slots.clear()
	for i in 3:
		var tr := TextureRect.new()
		tr.name = "Star_%d" % (i + 1)
		tr.custom_minimum_size = star_size
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(tr)
		_slots.append(tr)


func set_stars(count: int, animate: bool = false) -> void:
	stars = clampi(count, 0, 3)
	_ensure_slots()
	var tex_gold := load(STAR_GOLD_PATH) as Texture2D if ResourceLoader.exists(STAR_GOLD_PATH) else null
	var tex_empty := load(STAR_EMPTY_PATH) as Texture2D if ResourceLoader.exists(STAR_EMPTY_PATH) else null
	var mk := ArkTheme.get_service(self, "MotionKit")
	for i in 3:
		var tr := _slots[i]
		tr.custom_minimum_size = star_size
		var earned := i < stars
		tr.texture = tex_gold if earned else tex_empty
		tr.modulate = Color.WHITE if earned else Color(0.8, 0.86, 0.92, 0.55)
		if animate and earned and mk != null:
			mk.call("pop_in", tr, float(i) * 0.12, "ocean")
