class_name UITheme
extends RefCounted

## Centralized Ocean Kingdom Translucent Glass & Tactile 3D UI Design System.
## Built on the locked Ocean Kingdom palette (#062D46, #087F96, #42D9D0, #FFE0A3, #FF8D91, #E9FFF8)
## with cached 9-slice depth gradients, pearl-gold rims, deep-ocean shadows, and bold rounded typography.

const COL_DEEP_OCEAN := Color("#062D46")
const COL_OCEAN_TEAL := Color("#087F96")
const COL_AQUA_GLASS := Color("#42D9D0")
const COL_PEARL_GOLD := Color("#FFE0A3")
const COL_CORAL_PINK := Color("#FF8D91")
const COL_PEARL_WHITE := Color("#E9FFF8")

const COL_MODAL_TOP := Color("#0E7C94")
const COL_MODAL_VIOLET := Color("#095974")
const COL_MODAL_BOT := Color("#063752")
const COL_MODAL_BORDER := Color("#54E3DA")
const COL_TRAY_DEEP := Color("#05344E")
const COL_PILL_HUD := Color("#086680")
const COL_PILL_BORDER := Color("#4AE0D8")
const COL_TRACK_DEEP := Color("#04263B")
const COL_DOCK_VIOLET := Color("#063B57")
const COL_DOCK_BORDER := Color("#54E3DA")

const COL_GREEN := Color("#17D488")
const COL_GREEN_TOP := Color("#4CF6B3")
const COL_GREEN_LIP := Color("#0D8D5C")
const COL_GOLD := Color("#FFC857")
const COL_GOLD_TOP := Color("#FFE79E")
const COL_GOLD_LIP := Color("#B8790C")
const COL_CORAL := Color("#FF6A73")
const COL_CORAL_TOP := Color("#FF9EA3")
const COL_CORAL_LIP := Color("#AD2336")
const COL_BLUE := Color("#23B5DF")
const COL_BLUE_TOP := Color("#62E3FC")
const COL_BLUE_LIP := Color("#0E6991")
const COL_LAVENDER := Color("#E9FFF8")
const COL_LAVENDER_TOP := Color("#FFFFFF")
const COL_LAVENDER_LIP := Color("#8CD1CF")
const COL_INDIGO_TEXT := Color("#064B63")
const COL_DARK_INDIGO := Color("#042438")
const COL_OFFWHITE := Color("#E9FFF8")
const COL_MUTED := Color("#99E5E0")

const KINGDOM_UI_PALETTES := {
	"ocean": {
		"modal_top": Color("#0E7C94"),
		"modal_mid": Color("#095974"),
		"modal_bot": Color("#063752"),
		"modal_lip": Color("#04273D"),
		"modal_border": Color("#54E3DA"),
		"modal_frame": Color("#FFE0A3"),
		"tray_bg": Color("#05344E"),
		"tray_border": Color("#2CB8BE"),
		"recessed_bg": Color("#064B63"),
		"recessed_border": Color("#39C8C7"),
		"pill_bg": Color("#086680"),
		"pill_border": Color("#4AE0D8"),
		"track_bg": Color("#04263B"),
		"dock_bg": Color("#063B57"),
		"dock_border": Color("#FFE0A3"),
		"fill_bg": Color("#2CE5AC"),
		"fill_border": Color("#A2FFE3"),
		"violet_btn": Color("#0D6C87"),
		"violet_lip": Color("#053C50"),
		"sq_locked_bg": Color("#074E68"),
		"sq_locked_lip": Color("#043045"),
		"blue_top": Color("#62E3FC"),
		"blue_base": Color("#23B5DF"),
		"blue_bot": Color("#128DBB"),
		"blue_lip": Color("#0E6991"),
		"light_bg": Color("#E9FFF8"),
		"light_lip": Color("#8CD1CF"),
		"light_text": Color("#064B63"),
		"frame_accent": Color("#FFE0A3"),
		"heading_accent": Color("#FFE0A3"),
		"body_offwhite": Color("#E9FFF8"),
		"shadow": Color(0.015, 0.08, 0.14, 0.48),
	},
	"fire": {
		"modal_top": Color("#8D2C22"),
		"modal_mid": Color("#631E1B"),
		"modal_bot": Color("#3B1217"),
		"modal_lip": Color("#220A0E"),
		"modal_border": Color("#FF8736"),
		"modal_frame": Color("#FFD17A"),
		"tray_bg": Color("#29121C"),
		"tray_border": Color("#D9622B"),
		"recessed_bg": Color("#42191E"),
		"recessed_border": Color("#FF8736"),
		"pill_bg": Color("#6D221D"),
		"pill_border": Color("#FF9A48"),
		"track_bg": Color("#220D14"),
		"dock_bg": Color("#38151A"),
		"dock_border": Color("#FFD17A"),
		"fill_bg": Color("#FF8736"),
		"fill_border": Color("#FFD17A"),
		"violet_btn": Color("#8A2A20"),
		"violet_lip": Color("#491312"),
		"sq_locked_bg": Color("#541B19"),
		"sq_locked_lip": Color("#2C0D0E"),
		"blue_top": Color("#FFB65C"),
		"blue_base": Color("#F0782C"),
		"blue_bot": Color("#C9501D"),
		"blue_lip": Color("#7F270D"),
		"light_bg": Color("#FFF0D9"),
		"light_lip": Color("#E5AF7E"),
		"light_text": Color("#6A1E15"),
		"frame_accent": Color("#FFD17A"),
		"heading_accent": Color("#FFD17A"),
		"body_offwhite": Color("#FFF0D9"),
		"shadow": Color(0.14, 0.04, 0.04, 0.50),
	},
	"ice": {
		"modal_top": Color("#3683B0"),
		"modal_mid": Color("#245E87"),
		"modal_bot": Color("#143B5E"),
		"modal_lip": Color("#0B233C"),
		"modal_border": Color("#8FEAFF"),
		"modal_frame": Color("#E3F7FF"),
		"tray_bg": Color("#102B48"),
		"tray_border": Color("#63C9EE"),
		"recessed_bg": Color("#184269"),
		"recessed_border": Color("#8FEAFF"),
		"pill_bg": Color("#25628C"),
		"pill_border": Color("#8FEAFF"),
		"track_bg": Color("#0B1F36"),
		"dock_bg": Color("#14385A"),
		"dock_border": Color("#C5DFF3"),
		"fill_bg": Color("#62DFFF"),
		"fill_border": Color("#F3FCFF"),
		"violet_btn": Color("#2C6D98"),
		"violet_lip": Color("#143B59"),
		"sq_locked_bg": Color("#1A476E"),
		"sq_locked_lip": Color("#0E2842"),
		"blue_top": Color("#A9F2FF"),
		"blue_base": Color("#46B6E8"),
		"blue_bot": Color("#2489C4"),
		"blue_lip": Color("#135282"),
		"light_bg": Color("#F3FCFF"),
		"light_lip": Color("#A8CBE4"),
		"light_text": Color("#12395B"),
		"frame_accent": Color("#C5DFF3"),
		"heading_accent": Color("#8FEAFF"),
		"body_offwhite": Color("#F3FCFF"),
		"shadow": Color(0.03, 0.09, 0.18, 0.48),
	},
	"heaven": {
		"modal_top": Color("#8F7FD0"),
		"modal_mid": Color("#6D5EA8"),
		"modal_bot": Color("#4C407E"),
		"modal_lip": Color("#322959"),
		"modal_border": Color("#FFC8D8"),
		"modal_frame": Color("#EFC66E"),
		"tray_bg": Color("#473C6E"),
		"tray_border": Color("#B8AAE9"),
		"recessed_bg": Color("#5D4F8E"),
		"recessed_border": Color("#EFC66E"),
		"pill_bg": Color("#66589B"),
		"pill_border": Color("#EFC66E"),
		"track_bg": Color("#352C57"),
		"dock_bg": Color("#483D73"),
		"dock_border": Color("#EFC66E"),
		"fill_bg": Color("#F4C96B"),
		"fill_border": Color("#FFF9EE"),
		"violet_btn": Color("#7968BA"),
		"violet_lip": Color("#453878"),
		"sq_locked_bg": Color("#5B4E8A"),
		"sq_locked_lip": Color("#352B59"),
		"blue_top": Color("#CFC3FF"),
		"blue_base": Color("#9483DC"),
		"blue_bot": Color("#715FC0"),
		"blue_lip": Color("#4B3C8D"),
		"light_bg": Color("#FFF9EE"),
		"light_lip": Color("#D8CBEF"),
		"light_text": Color("#4D3E7A"),
		"frame_accent": Color("#EFC66E"),
		"heading_accent": Color("#EFC66E"),
		"body_offwhite": Color("#FFF9EE"),
		"shadow": Color(0.11, 0.08, 0.22, 0.46),
	},
}

const BUBBLE_SHADER := preload("res://shaders/glass_bubble.gdshader")
const CHROME_SHADER := preload("res://shaders/home_chrome_ui.gdshader")

static var active_kingdom: String = "ocean"
static var _font_cache: Dictionary = {}
static var _style_cache: Dictionary = {}
static var _tex_cache: Dictionary = {}
static var _fallback_fonts: Array[Font] = []


static func set_active_kingdom(kingdom: String) -> void:
	var k := kingdom if KINGDOM_UI_PALETTES.has(kingdom) else "ocean"
	active_kingdom = k


static func get_kingdom_colors(kingdom: String = "") -> Dictionary:
	var k := active_kingdom if kingdom == "" else kingdom
	if not KINGDOM_UI_PALETTES.has(k):
		k = "ocean"
	return KINGDOM_UI_PALETTES[k]


static func _get_unicode_fallbacks() -> Array[Font]:
	if not _fallback_fonts.is_empty():
		return _fallback_fonts
	var sf_lat := SystemFont.new()
	sf_lat.font_names = PackedStringArray(["Noto Sans", "Segoe UI", "Roboto", "Arial", "sans-serif"])
	sf_lat.font_weight = 700
	var sf_jp := SystemFont.new()
	sf_jp.font_names = PackedStringArray(["Noto Sans CJK JP", "Yu Gothic", "Meiryo", "MS Gothic", "sans-serif"])
	sf_jp.font_weight = 700
	var sf_kr := SystemFont.new()
	sf_kr.font_names = PackedStringArray(["Noto Sans CJK KR", "Malgun Gothic", "Gulim", "sans-serif"])
	sf_kr.font_weight = 700
	_fallback_fonts = [sf_lat, sf_jp, sf_kr]
	return _fallback_fonts


static func get_rounded_font(weight: int = 700) -> Font:
	if _font_cache.has(weight):
		return _font_cache[weight]
	var base: Font = load("res://assets/fonts/Fredoka.ttf") as Font
	if base == null:
		return ThemeDB.fallback_font
	var fv := FontVariation.new()
	fv.base_font = base
	fv.variation_opentype = {2003265652: clampi(weight, 300, 700), 2003072104: 100}
	if weight >= 650:
		fv.variation_embolden = 0.08
	fv.fallbacks = _get_unicode_fallbacks()
	_font_cache[weight] = fv
	return fv


static func _sd_round_box(p: Vector2, half_sz: Vector2, r: float) -> float:
	var q: Vector2 = Vector2(absf(p.x), absf(p.y)) - half_sz + Vector2(r, r)
	return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - r


static func _build_capsule_texture(
	top_col: Color,
	mid_col: Color,
	bot_col: Color,
	lip_col: Color,
	rim_col: Color,
	tex_size: int = 96,
	corner_r: float = 28.0,
	lip_h: float = 6.0,
	shadow_pad: float = 7.0,
	outer_frame_col: Color = Color(0, 0, 0, 0),
	outer_frame_w: float = 0.0
) -> ImageTexture:
	var key := "%s|%s|%s|%s|%s|%d|%.1f|%.1f|%.1f|%s|%.1f" % [
		top_col.to_html(), mid_col.to_html(), bot_col.to_html(),
		lip_col.to_html(), rim_col.to_html(), tex_size, corner_r,
		lip_h, shadow_pad, outer_frame_col.to_html(), outer_frame_w
	]
	if _tex_cache.has(key):
		return _tex_cache[key]

	var img := Image.create(tex_size, tex_size, false, Image.FORMAT_RGBA8)
	var is_circle_bake := corner_r >= float(tex_size) * 0.40
	var half_w: float = float(tex_size) * 0.5 - 3.5
	var half_h: float = float(tex_size) * 0.5 - shadow_pad
	if is_circle_bake:
		var rad_b: float = minf(half_w, half_h)
		half_w = rad_b
		half_h = rad_b
	var center := Vector2(float(tex_size) * 0.5, float(tex_size) * 0.5 - shadow_pad * 0.36)
	var half_sz := Vector2(half_w, half_h)

	for y in tex_size:
		for x in tex_size:
			var p := Vector2(float(x) + 0.5, float(y) + 0.5) - center
			var d: float = _sd_round_box(p, half_sz, corner_r)

			# Soft grounded drop shadow underneath shape (Deep Ocean / midnight tint)
			var sd: float = _sd_round_box(p - Vector2(0.0, shadow_pad * 0.68), half_sz, corner_r)
			var sh_a: float = clampf(1.0 - smoothstep_f(-1.2, shadow_pad * 0.96, sd), 0.0, 1.0) * 0.50
			var out_c := Color(0.015, 0.05, 0.12, sh_a)

			var body_a: float = 1.0 - smoothstep_f(-0.78, 0.78, d)
			if body_a > 0.002:
				var v_t: float = clampf((p.y + half_h) / maxf(half_h * 2.0, 1.0), 0.0, 1.0)
				var face_c: Color = top_col.lerp(mid_col, smoothstep_f(0.0, 0.56, v_t))
				face_c = face_c.lerp(bot_col, smoothstep_f(0.44, 1.0, v_t))

				# Candy-glass curved upper dome highlight ribbon
				var inner_pad := maxf(outer_frame_w, 2.2)
				if p.y < -half_h * 0.08 and d < -inner_pad:
					var gloss_v: float = clampf(1.0 - v_t / 0.34, 0.0, 1.0)
					var edge_fade := smoothstep_f(-inner_pad - 3.0, -inner_pad - 0.5, d)
					face_c = face_c.lerp(top_col.lightened(0.32), gloss_v * gloss_v * 0.44 * (1.0 - edge_fade * 0.35))

				# 3D extruded bottom lip plinth with subtle darkened base catchlight
				var d_lip: float = _sd_round_box(p + Vector2(0.0, lip_h), half_sz, corner_r)
				if lip_h > 0.5 and d_lip > 0.0 and p.y > 0.0:
					var lip_mix := smoothstep_f(-0.5, 1.5, d_lip)
					face_c = face_c.lerp(lip_col, lip_mix)

				# Embossed inner catchlight rim just inside the outer frame
				if rim_col.a > 0.01 and d < -outer_frame_w * 0.5 and d > -(outer_frame_w + 3.0):
					var rim_mix := smoothstep_f(-(outer_frame_w + 3.0), -(outer_frame_w + 1.0), d) * rim_col.a * (1.0 - v_t * 0.45)
					face_c = face_c.lerp(rim_col, rim_mix)

				# Beveled metallic/champagne fantasy frame (burnished top specular -> warm bronze underside)
				if outer_frame_w > 0.5 and d > -outer_frame_w:
					var fr_mix := smoothstep_f(-outer_frame_w - 0.85, -outer_frame_w + 0.75, d)
					var metal_hi: Color = outer_frame_col.lightened(0.36)
					var metal_lo: Color = outer_frame_col.darkened(0.34)
					var shaded_frame: Color = metal_hi.lerp(outer_frame_col, smoothstep_f(0.05, 0.52, v_t))
					shaded_frame = shaded_frame.lerp(metal_lo, smoothstep_f(0.50, 0.96, v_t))
					# Crisp 1px outer definition contour
					if d > -1.35:
						shaded_frame = shaded_frame.darkened(0.28)
					face_c = face_c.lerp(shaded_frame, fr_mix)

				face_c.a = body_a
				out_c = Color(
					out_c.r * (1.0 - body_a) + face_c.r * body_a,
					out_c.g * (1.0 - body_a) + face_c.g * body_a,
					out_c.b * (1.0 - body_a) + face_c.b * body_a,
					maxf(out_c.a, body_a)
				)
			img.set_pixel(x, y, out_c)

	var tex := ImageTexture.create_from_image(img)
	_tex_cache[key] = tex
	return tex


static func smoothstep_f(e0: float, e1: float, x: float) -> float:
	var t := clampf((x - e0) / maxf(e1 - e0, 0.0001), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func make_modal_panel_style(radius: int = 32) -> StyleBoxTexture:
	var kp: Dictionary = get_kingdom_colors()
	var key := "modal_panel_%s_%d" % [active_kingdom, radius]
	if _style_cache.has(key):
		return _style_cache[key]
	var tex := _build_capsule_texture(
		kp["modal_top"], kp["modal_mid"], kp["modal_bot"],
		kp["modal_lip"], kp["modal_border"],
		112, float(radius), 5.0, 8.0,
		kp["modal_frame"], 2.0
	)
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	var m: float = float(radius) + 8.0
	sb.texture_margin_left = m
	sb.texture_margin_right = m
	sb.texture_margin_top = m
	sb.texture_margin_bottom = m + 4.0
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 10.0
	sb.expand_margin_left = 4.0
	sb.expand_margin_right = 4.0
	sb.expand_margin_top = 4.0
	sb.expand_margin_bottom = 8.0
	_style_cache[key] = sb
	return sb


static func make_panel_style(
	bg: Color,
	border: Color = Color(1, 1, 1, 0.2),
	radius: int = 24,
	border_width: int = 2,
	shadow_size: int = 0
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(radius)
	if shadow_size > 0:
		sb.shadow_color = Color(0.02, 0.02, 0.10, 0.44)
		sb.shadow_size = shadow_size
		sb.shadow_offset = Vector2(0, 4)
	return sb


static func make_tray_style(radius: int = 22) -> StyleBoxFlat:
	var kp: Dictionary = get_kingdom_colors()
	var sb := StyleBoxFlat.new()
	sb.bg_color = kp["tray_bg"]
	sb.border_color = kp["tray_border"]
	sb.border_width_top = 2
	sb.border_width_left = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 2
	sb.set_corner_radius_all(radius)
	return sb


static func make_recessed_purple_tray_style(radius: int = 24) -> StyleBoxFlat:
	var kp: Dictionary = get_kingdom_colors()
	var sb := StyleBoxFlat.new()
	sb.bg_color = kp["recessed_bg"]
	sb.border_color = kp["recessed_border"]
	sb.border_width_top = 2
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.set_corner_radius_all(radius)
	sb.shadow_color = kp["shadow"]
	sb.shadow_size = 3
	sb.shadow_offset = Vector2(0, 2)
	return sb


static func make_tactile_style(base: Color, lip: Color, radius: int = 24, hover_boost: float = 0.09, variant: String = "") -> Dictionary:
	var kp: Dictionary = get_kingdom_colors()
	var key := "tactile2|%s|%s|%s|%d|%.2f|%s" % [active_kingdom, base.to_html(), lip.to_html(), radius, hover_boost, variant]
	if _style_cache.has(key):
		return _style_cache[key]

	var top_c: Color = base.lightened(0.24)
	var bot_c: Color = base.darkened(0.14)
	var rim_c: Color = Color(1.0, 1.0, 1.0, 0.42)
	var frame_c: Color = kp.get("modal_frame", Color("#F4CF70"))
	var frame_w := 3.6
	var lip_h := 5.0
	var is_circle := (variant == "light_circle")

	if variant == "framed_green" or variant == "green":
		top_c = Color("#4DF8B1")
		base = Color("#13C978")
		bot_c = Color("#088A56")
		lip = Color("#045333")
		rim_c = Color(0.86, 1.0, 0.94, 0.56)
		if variant == "framed_green":
			frame_c = Color("#F8D46A")
			frame_w = 5.5
			lip_h = 6.5
		else:
			frame_c = kp.get("frame_accent", Color("#F4CF70"))
			frame_w = 3.8
			lip_h = 5.2
	elif variant == "gold":
		top_c = Color("#FFF09A")
		base = Color("#F5B834")
		bot_c = Color("#D17D14")
		lip = Color("#874704")
		rim_c = Color(1.0, 0.99, 0.86, 0.62)
		frame_c = Color("#FFE688")
		frame_w = 5.0
		lip_h = 6.2
	elif variant == "aqua":
		top_c = Color("#74F7EE")
		base = Color("#13BAC8")
		bot_c = Color("#087C94")
		lip = Color("#044C60")
		rim_c = Color(0.88, 1.0, 1.0, 0.54)
		frame_c = kp.get("frame_accent", Color("#FFE0A3"))
		frame_w = 4.0
		lip_h = 5.2
	elif variant == "blue":
		top_c = kp["blue_top"]
		base = kp["blue_base"]
		bot_c = kp["blue_bot"]
		lip = kp["blue_lip"]
		rim_c = Color(0.92, 0.99, 1.0, 0.48)
		frame_c = kp.get("frame_accent", Color("#FFE0A3"))
		frame_w = 3.6
	elif variant == "coral":
		top_c = Color("#FF8D98")
		base = Color("#EF3E53")
		bot_c = Color("#BD1E34")
		lip = Color("#7A0C1D")
		rim_c = Color(1.0, 0.90, 0.92, 0.48)
		frame_c = Color("#F4CF7B")
		frame_w = 3.8
		lip_h = 5.4
	elif variant == "violet":
		top_c = (kp["violet_btn"] as Color).lightened(0.24)
		base = kp["violet_btn"]
		bot_c = (kp["violet_btn"] as Color).darkened(0.18)
		lip = kp["violet_lip"]
		rim_c = Color(0.92, 0.96, 1.0, 0.40)
		frame_c = kp.get("modal_frame", Color("#F4CF70"))
		frame_w = 3.6
	elif variant == "lavender" or variant == "pill" or variant == "light_circle" or variant == "squircle_unlocked":
		top_c = Color.WHITE
		base = kp["light_bg"]
		bot_c = (kp["light_bg"] as Color).darkened(0.09)
		lip = kp["light_lip"]
		rim_c = Color(1.0, 1.0, 1.0, 0.85)
		frame_c = kp.get("modal_frame", Color("#EAD396"))
		frame_w = 3.8 if (variant == "squircle_unlocked" or variant == "light_circle") else 3.4
		lip_h = 4.5 if variant == "light_circle" else 4.8
	elif variant == "squircle_locked":
		top_c = (kp["sq_locked_bg"] as Color).lightened(0.16)
		base = kp["sq_locked_bg"]
		bot_c = (kp["sq_locked_bg"] as Color).darkened(0.16)
		lip = kp["sq_locked_lip"]
		rim_c = Color(0.84, 0.94, 1.0, 0.30)
		frame_c = (kp.get("frame_accent", Color("#98B2C8")) as Color).darkened(0.18)
		frame_w = 3.2
		lip_h = 4.4

	var tex_sz := 112 if is_circle else 120
	var r_f := 46.0 if is_circle else clampf(float(radius), 12.0, 26.0)
	var normal_tex := _build_capsule_texture(top_c, base, bot_c, lip, rim_c, tex_sz, r_f, lip_h, 6.0, frame_c, frame_w)
	var hover_tex := _build_capsule_texture(top_c.lightened(hover_boost), base.lightened(hover_boost), bot_c.lightened(hover_boost * 0.6), lip, rim_c, tex_sz, r_f, lip_h, 6.0, frame_c.lightened(0.10), frame_w)
	var pressed_tex := _build_capsule_texture(base.darkened(0.04), base.darkened(0.12), bot_c.darkened(0.12), lip, rim_c, tex_sz, r_f, maxf(lip_h * 0.42, 1.8), 4.0, frame_c.darkened(0.10), frame_w)
	var dis_tex := _build_capsule_texture(Color("#445F6E"), Color("#334B59"), Color("#243744"), Color("#16242E"), Color(0.75, 0.90, 0.95, 0.16), tex_sz, r_f, 3.5, 4.5, Color("#607685"), maxf(frame_w * 0.72, 2.2))

	var m := 0.0 if is_circle else clampf(r_f + 4.0, 14.0, 26.0)
	var pad_lr := 4 if is_circle else 14
	var pad_tb_n := 4 if is_circle else 8
	var pad_tb_b := 6 if is_circle else 12
	var make_sb := func(tx: ImageTexture, cm_top: int, cm_bot: int) -> StyleBoxTexture:
		var s := StyleBoxTexture.new()
		s.texture = tx
		s.texture_margin_left = m
		s.texture_margin_right = m
		s.texture_margin_top = m
		s.texture_margin_bottom = m
		s.content_margin_left = pad_lr
		s.content_margin_right = pad_lr
		s.content_margin_top = cm_top
		s.content_margin_bottom = cm_bot
		return s

	var out := {
		"normal": make_sb.call(normal_tex, pad_tb_n, pad_tb_b),
		"hover": make_sb.call(hover_tex, pad_tb_n, pad_tb_b),
		"pressed": make_sb.call(pressed_tex, pad_tb_n + 2, maxi(pad_tb_b - 3, 2)),
		"disabled": make_sb.call(dis_tex, pad_tb_n, pad_tb_b),
	}
	_style_cache[key] = out
	return out


static func style_button(btn: Button, variant: String = "green", radius: int = 22, font_size: int = 20) -> void:
	var kp: Dictionary = get_kingdom_colors()
	var base := COL_GREEN
	var lip := COL_GREEN_LIP
	var txt_col := Color.WHITE
	match variant:
		"gold":
			base = COL_GOLD
			lip = COL_GOLD_LIP
			txt_col = Color("#3A1D00")
		"coral":
			base = COL_CORAL
			lip = COL_CORAL_LIP
		"aqua":
			base = Color("#13BAC8")
			lip = Color("#044C60")
		"blue":
			base = kp["blue_base"]
			lip = kp["blue_lip"]
		"lavender":
			base = kp["light_bg"]
			lip = kp["light_lip"]
			txt_col = kp["light_text"]
		"violet":
			base = kp["violet_btn"]
			lip = kp["violet_lip"]
		"pill":
			base = kp["light_bg"]
			lip = kp["light_lip"]
			txt_col = kp["light_text"]
		"light_circle":
			base = kp["light_bg"]
			lip = kp["light_lip"]
			txt_col = kp["light_text"]
		"squircle_unlocked":
			base = kp["light_bg"]
			lip = kp["light_lip"]
			txt_col = kp["light_text"]
		"squircle_locked":
			base = kp["sq_locked_bg"]
			lip = kp["sq_locked_lip"]
			txt_col = kp["body_offwhite"]
		_:
			pass

	var styles: Dictionary = make_tactile_style(base, lip, radius, 0.09, variant)
	var focus_st := (styles["hover"] as StyleBox).duplicate()
	btn.add_theme_stylebox_override("normal", styles["normal"])
	btn.add_theme_stylebox_override("hover", styles["hover"])
	btn.add_theme_stylebox_override("pressed", styles["pressed"])
	btn.add_theme_stylebox_override("disabled", styles["disabled"])
	btn.add_theme_stylebox_override("focus", focus_st)
	btn.add_theme_color_override("font_color", txt_col)
	btn.add_theme_color_override("font_hover_color", txt_col)
	btn.add_theme_color_override("font_pressed_color", txt_col)
	btn.add_theme_color_override("font_focus_color", txt_col)
	btn.add_theme_color_override("font_hover_pressed_color", txt_col)
	btn.add_theme_color_override("font_disabled_color", Color(0.84, 0.88, 0.96, 0.72))
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_font_override("font", get_rounded_font(700))
	if txt_col == Color.WHITE:
		var out_c := Color(0.02, 0.14, 0.22, 0.62)
		var out_sz := 3
		if variant == "blue" or variant == "aqua":
			out_c = Color(0.015, 0.16, 0.28, 0.74)
			out_sz = 3
		elif variant == "green" or variant == "framed_green":
			out_c = Color(0.015, 0.22, 0.14, 0.80)
			out_sz = 4 if variant == "framed_green" else 3
		elif variant == "coral":
			out_c = Color(0.28, 0.03, 0.08, 0.76)
			out_sz = 3
		btn.add_theme_color_override("font_shadow_color", Color(0.015, 0.10, 0.18, 0.60))
		btn.add_theme_constant_override("shadow_offset_x", 0)
		btn.add_theme_constant_override("shadow_offset_y", 2)
		btn.add_theme_color_override("font_outline_color", out_c)
		btn.add_theme_constant_override("outline_size", out_sz)
	elif variant == "gold":
		btn.add_theme_color_override("font_shadow_color", Color(1.0, 0.96, 0.72, 0.50))
		btn.add_theme_constant_override("shadow_offset_x", 0)
		btn.add_theme_constant_override("shadow_offset_y", 1)
		btn.add_theme_color_override("font_outline_color", Color(1.0, 0.96, 0.76, 0.45))
		btn.add_theme_constant_override("outline_size", 1)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.focus_mode = Control.FOCUS_ALL
	attach_press_bounce(btn)
	if (variant == "framed_green" or variant == "gold") and btn.custom_minimum_size.x >= 145.0:
		attach_shine_overlay(btn, clampf(float(radius) / maxf(btn.custom_minimum_size.y * 0.5, 22.0), 0.35, 0.95))


static func make_button(text: String, variant: String = "green", min_size: Vector2 = Vector2(180, 56), font_size: int = 20, radius: int = 22) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = min_size
	style_button(btn, variant, radius, font_size)
	return btn


static func make_label(text: String, font_size: int = 18, color: Color = COL_OFFWHITE, shadow_strength: int = 2, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER, weight: int = 700) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = align
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", get_rounded_font(weight))
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	if shadow_strength > 0:
		lbl.add_theme_color_override("font_shadow_color", Color(0.015, 0.10, 0.18, 0.64))
		lbl.add_theme_constant_override("shadow_offset_x", 0)
		lbl.add_theme_constant_override("shadow_offset_y", maxi(1, int(round(float(shadow_strength) * 0.65))))
		lbl.add_theme_constant_override("shadow_outline_size", maxi(2, shadow_strength))
	return lbl


static func make_icon(path: String, size: Vector2) -> TextureRect:
	var tr := TextureRect.new()
	if ResourceLoader.exists(path):
		tr.texture = load(path)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = size
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


static func make_glass_orb(size_px: float, glow_tint: float = 0.0, wobble_phase: float = 0.0, clarity: float = 1.0) -> ColorRect:
	var orb := ColorRect.new()
	orb.custom_minimum_size = Vector2(size_px, size_px)
	orb.size = Vector2(size_px, size_px)
	orb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = BUBBLE_SHADER
	mat.set_shader_parameter("drag_alpha", 0.94)
	mat.set_shader_parameter("stack_pink", glow_tint)
	mat.set_shader_parameter("wobble_phase", wobble_phase)
	mat.set_shader_parameter("hero_clarity", clarity)
	orb.material = mat
	return orb


static func attach_shine_overlay(btn: BaseButton, corner_norm: float = 0.82) -> void:
	if btn == null:
		return
	var existing := btn.get_node_or_null("ButtonShineOverlay") as ColorRect
	if is_instance_valid(existing):
		if btn.disabled:
			existing.visible = false
		return
	if btn.disabled:
		return
	var kp: Dictionary = get_kingdom_colors()
	var shine := ColorRect.new()
	shine.name = "ButtonShineOverlay"
	shine.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = CHROME_SHADER
	mat.set_shader_parameter("mode", 1)
	mat.set_shader_parameter("corner_norm", clampf(corner_norm, 0.25, 0.96))
	mat.set_shader_parameter("shimmer_phase", fmod(float(btn.get_instance_id() % 11) * 0.19, 1.0))
	mat.set_shader_parameter("accent_gold", kp.get("modal_frame", Color("#FFE0A3")))
	shine.material = mat
	shine.visible = not btn.disabled
	btn.add_child(shine)
	btn.draw.connect(func() -> void:
		if is_instance_valid(shine):
			shine.visible = not btn.disabled
	)


static func attach_press_bounce(btn: BaseButton) -> void:
	if btn.has_meta(&"ui_bounce_wired"):
		return
	btn.set_meta(&"ui_bounce_wired", true)
	btn.pivot_offset = btn.custom_minimum_size * 0.5
	btn.resized.connect(func() -> void:
		btn.pivot_offset = btn.size * 0.5
	)
	btn.button_down.connect(func() -> void:
		var am := btn.get_node_or_null("/root/AudioManager")
		if btn.disabled:
			if am != null and not bool(btn.get_meta(&"suppress_disabled_click", false)):
				am.call("play_ui", "ui_disabled")
			return
		if am != null and not bool(btn.get_meta(&"suppress_default_click", false)):
			var override_key: String = str(btn.get_meta(&"ui_sound_override", "click"))
			am.call("play_ui", override_key)
		var hm := btn.get_node_or_null("/root/HapticManager")
		if hm != null and hm.has_method("pulse_button"):
			hm.call("pulse_button")
		var tw := btn.create_tween().set_parallel(true)
		tw.tween_property(btn, "scale", Vector2(0.94, 0.91), 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "self_modulate", Color(1.06, 1.06, 1.06, 1.0), 0.06)
	)
	var reset_btn := func(use_bounce: bool) -> void:
		var tw := btn.create_tween().set_parallel(true)
		var trans := Tween.TRANS_BACK if use_bounce else Tween.TRANS_QUAD
		tw.tween_property(btn, "scale", Vector2.ONE, 0.14).set_trans(trans).set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "self_modulate", Color.WHITE, 0.14)
	btn.button_up.connect(func() -> void: reset_btn.call(true))
	btn.mouse_entered.connect(func() -> void:
		if not btn.disabled and not btn.button_pressed:
			var tw := btn.create_tween()
			tw.tween_property(btn, "scale", Vector2(1.025, 1.025), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)
	btn.mouse_exited.connect(func() -> void:
		if btn.scale != Vector2.ONE or btn.self_modulate != Color.WHITE:
			reset_btn.call(false)
	)


static func animate_modal_in(overlay: Control, card: Control) -> void:
	overlay.modulate.a = 0.0
	card.modulate.a = 0.0
	card.scale = Vector2(0.86, 0.86)
	card.pivot_offset = card.custom_minimum_size * 0.5
	if card.size.x > 0.0:
		card.pivot_offset = card.size * 0.5
	var tw := overlay.create_tween().set_parallel(true)
	tw.tween_property(overlay, "modulate:a", 1.0, 0.16)
	tw.tween_property(card, "modulate:a", 1.0, 0.16)
	tw.tween_property(card, "scale", Vector2.ONE, AnimationConfig.MODAL_OPEN_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func animate_modal_out(overlay: Control, card: Control, on_done: Callable) -> void:
	card.pivot_offset = card.size * 0.5
	var tw := overlay.create_tween().set_parallel(true)
	tw.tween_property(overlay, "modulate:a", 0.0, AnimationConfig.MODAL_CLOSE_TIME)
	tw.tween_property(card, "scale", Vector2(0.90, 0.90), AnimationConfig.MODAL_CLOSE_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.finished.connect(on_done)


static func fit_button_font_size(btn: Button, avail_w: float, max_fs: int, min_fs: int = 13) -> int:
	if btn == null:
		return max_fs
	var f: Font = btn.get_theme_font("font")
	if f == null:
		f = get_rounded_font(700)
	var usable_w := maxf(avail_w - 26.0, 48.0)
	var chosen := max_fs
	while chosen > min_fs:
		var sz := f.get_string_size(btn.text, HORIZONTAL_ALIGNMENT_LEFT, -1, chosen)
		if sz.x <= usable_w:
			break
		chosen -= 1
	btn.add_theme_font_size_override("font_size", chosen)
	return chosen


static func get_modal_width(vis_w: float, preferred: float = 368.0) -> float:
	if vis_w <= 1.0:
		vis_w = 540.0
	if vis_w >= 680.0:
		return clampf(preferred * 1.12, 340.0, minf(vis_w * 0.64, 520.0))
	if preferred >= 400.0:
		return clampf(vis_w * 0.92, 300.0, minf(preferred + 60.0, vis_w - 18.0))
	return clampf(vis_w * 0.88, 292.0, minf(preferred + 40.0, vis_w - 24.0))


static func attach_kinetic_scroll(scroll: ScrollContainer) -> void:
	if scroll == null or scroll.has_meta(&"kinetic_wired"):
		return
	scroll.set_meta(&"kinetic_wired", true)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.follow_focus = false
	var helper := _KineticScrollHelper.new()
	helper.bind_scroll(scroll)
	scroll.add_child(helper)


static func is_scroll_drag_suppressing_tap(scroll: ScrollContainer) -> bool:
	if scroll == null:
		return false
	if bool(scroll.get_meta(&"kinetic_dragging", false)):
		return true
	var last_ms: int = int(scroll.get_meta(&"last_drag_ms", -999999))
	return (Time.get_ticks_msec() - last_ms) < 200


class _KineticScrollHelper extends Node:
	var _scroll: ScrollContainer
	var _pressed := false
	var _dragging := false
	var _start_y := 0.0
	var _last_y := 0.0
	var _start_scroll_y := 0.0
	var _vel_y := 0.0
	var _scroll_f := 0.0
	var _active_touch_idx := -1

	func bind_scroll(s: ScrollContainer) -> void:
		_scroll = s

	func _input(event: InputEvent) -> void:
		if _scroll == null or not _scroll.is_visible_in_tree():
			return
		var rect: Rect2 = _scroll.get_global_rect()
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP and rect.has_point(mb.position):
				_vel_y = -420.0
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and rect.has_point(mb.position):
				_vel_y = 420.0
			elif mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.pressed:
					if rect.has_point(mb.position):
						_begin_drag(mb.position.y)
				elif _pressed:
					_end_drag()
		elif event is InputEventMouseMotion and _pressed:
			var mm := event as InputEventMouseMotion
			_update_drag(mm.position.y)
		elif event is InputEventScreenTouch:
			var st := event as InputEventScreenTouch
			if st.pressed and _active_touch_idx == -1 and rect.has_point(st.position):
				_active_touch_idx = st.index
				_begin_drag(st.position.y)
			elif not st.pressed and st.index == _active_touch_idx:
				_active_touch_idx = -1
				_end_drag()
		elif event is InputEventScreenDrag:
			var sd := event as InputEventScreenDrag
			if sd.index == _active_touch_idx and _pressed:
				_update_drag(sd.position.y)

	func _begin_drag(y: float) -> void:
		_pressed = true
		_dragging = false
		_start_y = y
		_last_y = y
		_start_scroll_y = float(_scroll.scroll_vertical)
		_scroll_f = _start_scroll_y
		_vel_y = 0.0
		_scroll.set_meta(&"kinetic_dragging", false)

	func _update_drag(y: float) -> void:
		var total_dy := y - _start_y
		if not _dragging and absf(total_dy) > 9.0:
			_dragging = true
			_scroll.set_meta(&"kinetic_dragging", true)
			_scroll.set_meta(&"last_drag_ms", Time.get_ticks_msec())
		if _dragging:
			var step_dy := y - _last_y
			var dt := maxf(get_process_delta_time(), 0.008)
			_vel_y = lerpf(_vel_y, -step_dy / dt, 0.55)
			_scroll_f = clampf(_start_scroll_y - total_dy, 0.0, _max_scroll_y())
			_scroll.scroll_vertical = int(round(_scroll_f))
			_scroll.set_meta(&"last_drag_ms", Time.get_ticks_msec())
		_last_y = y

	func _end_drag() -> void:
		if _dragging:
			_scroll.set_meta(&"last_drag_ms", Time.get_ticks_msec())
		_pressed = false
		_dragging = false
		_scroll.set_meta(&"kinetic_dragging", false)

	func _max_scroll_y() -> float:
		var vbar := _scroll.get_v_scroll_bar()
		if vbar != null:
			return maxf(vbar.max_value - vbar.page, 0.0)
		return 0.0

	func _process(delta: float) -> void:
		if _scroll == null or _pressed:
			return
		if absf(_vel_y) > 8.0:
			_scroll_f = clampf(float(_scroll.scroll_vertical) + _vel_y * delta, 0.0, _max_scroll_y())
			_scroll.scroll_vertical = int(round(_scroll_f))
			_vel_y *= exp(-7.5 * delta)
			if _scroll_f <= 0.0 or _scroll_f >= _max_scroll_y():
				_vel_y = 0.0
		else:
			_vel_y = 0.0


static func format_mmss(total_seconds: int) -> String:
	var s: int = maxi(total_seconds, 0)
	var mins: int = s / 60
	var secs: int = s % 60
	return "%02d:%02d" % [mins, secs]


static func get_safe_margins(viewport: Viewport) -> Dictionary:
	var top := 10.0
	var bottom := 10.0
	if viewport == null:
		return {"top": top, "bottom": bottom}
	var os_name := OS.get_name()
	if os_name == "Android" or os_name == "iOS":
		var safe := DisplayServer.get_display_safe_area()
		var screen_size := DisplayServer.screen_get_size()
		var vis := viewport.get_visible_rect().size
		if screen_size.y > 0 and vis.y > 0.0:
			var scale_y := vis.y / float(screen_size.y)
			top = maxf(top, float(safe.position.y) * scale_y + 4.0)
			var bot_px := maxi(screen_size.y - (safe.position.y + safe.size.y), 0)
			bottom = maxf(bottom, float(bot_px) * scale_y + 6.0)
	return {"top": top, "bottom": bottom}
