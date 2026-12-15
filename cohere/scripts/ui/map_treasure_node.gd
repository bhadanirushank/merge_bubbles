class_name MapTreasureNode
extends Control

## Pooled Treasure Milestone node anchored beside milestone levels without replacing any level.

signal treasure_selected(treasure_id: String)

var treasure_id: String = ""
var _pill: PanelContainer
var _icon: TextureRect
var _lbl: Label
var _btn: Button
var _bob: float = 0.0
var _claimable: bool = false


func _ready() -> void:
	custom_minimum_size = Vector2(76, 76)
	size = Vector2(76, 76)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_ui()


func _build_ui() -> void:
	_pill = PanelContainer.new()
	_pill.name = "TreasureBadge"
	_pill.position = Vector2(8, 2)
	_pill.size = Vector2(60, 52)
	_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_pill)

	var cc := CenterContainer.new()
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pill.add_child(cc)
	var chest_path := "res://assets/textures/map/icon_treasure_chest.png" if ResourceLoader.exists("res://assets/textures/map/icon_treasure_chest.png") else "res://assets/textures/icon_coin.png"
	_icon = UITheme.make_icon(chest_path, Vector2(42, 42))
	cc.add_child(_icon)

	var lbl_pill := PanelContainer.new()
	lbl_pill.position = Vector2(4, 50)
	lbl_pill.size = Vector2(68, 22)
	lbl_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#2D1C08"), Color("#FFE066"), 10, 1, 2))
	add_child(lbl_pill)
	_lbl = UITheme.make_label("Chest", 10, Color("#FFF4C2"), 1)
	lbl_pill.add_child(_lbl)

	_btn = Button.new()
	_btn.flat = true
	_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_btn.mouse_filter = Control.MOUSE_FILTER_PASS
	_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var empty := StyleBoxEmpty.new()
	for s in ["normal", "hover", "pressed", "disabled", "focus"]:
		_btn.add_theme_stylebox_override(s, empty)
	_btn.pressed.connect(func() -> void:
		if treasure_id != "":
			treasure_selected.emit(treasure_id)
	)
	add_child(_btn)


func bind_treasure(spec: Dictionary, claimed: bool, claimable: bool) -> void:
	treasure_id = str(spec.get("id", ""))
	_claimable = claimable and not claimed
	if claimed:
		_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#1A3F32"), Color("#6EEB9E"), 16, 2, 3))
		_lbl.text = tr("Opened")
		_icon.modulate = Color(0.75, 1.0, 0.85, 0.85)
	elif claimable:
		_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#7C4908"), Color("#FFE066"), 16, 3, 5))
		_lbl.text = tr("Claim!")
		_icon.modulate = Color.WHITE
	else:
		_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#1E2432"), Color("#8894AA"), 16, 2, 3))
		_lbl.text = "+%d" % int(spec.get("coins", 75))
		_icon.modulate = Color(0.65, 0.70, 0.80, 0.82)


func _process(delta: float) -> void:
	if not visible or not _claimable:
		_pill.position.y = 2.0
		return
	_bob += delta
	_pill.position.y = 2.0 + sin(_bob * 4.2) * 3.5
