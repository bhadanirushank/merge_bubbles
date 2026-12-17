class_name ArkTokens
extends RefCounted

## Word Ark design system tokens built on the existing Ocean, Fire, Ice, and
## Heaven kingdom palettes with accessible contrast pairs, spacing, and radii.

const SPACE_XS := 4
const SPACE_SM := 8
const SPACE_MD := 12
const SPACE_LG := 16
const SPACE_XL := 24
const SPACE_2XL := 32

const RADIUS_SM := 12
const RADIUS_MD := 20
const RADIUS_LG := 28

const MIN_TOUCH_PT := 44

const FONT_DISPLAY_XL := 32
const FONT_TITLE := 24
const FONT_HEADING := 20
const FONT_BODY := 16
const FONT_CAPTION := 13
const FONT_BADGE := 12

# High-contrast semantic palette grounded in UITheme
const SURFACE := Color("#062D46")
const SURFACE_RAISED := Color("#094B66")
const SURFACE_CARD := Color("#0B5B78")
const SCRIM := Color(0.015, 0.08, 0.14, 0.62)

const PRIMARY := Color("#0D7A52")
const PRIMARY_TOP := Color("#169E6B")
const PRIMARY_LIP := Color("#074E34")

const SECONDARY := Color("#0E6385")
const SECONDARY_TOP := Color("#1783AB")
const SECONDARY_LIP := Color("#073C54")

const ACCENT_GOLD := Color("#FFE0A3")
const ACCENT_GOLD_DEEP := Color("#B8790C")

const TEXT_PRIMARY := Color("#F2FCFA")
const TEXT_MUTED := Color("#BCECE8")
const TEXT_ON_PRIMARY := Color("#FFFFFF")
const TEXT_ON_GOLD := Color("#1E1402")

const DANGER := Color("#B82638")
const SUCCESS := Color("#0E7C53")
const WARNING := Color("#9E5B08")

const BORDER_SUBTLE := Color("#42D9D0")
const BORDER_GOLD := Color("#FFE0A3")
const SHADOW_SOFT := Color(0.015, 0.08, 0.14, 0.48)

const REALM_TINTS := {
	"ocean": {
		"base": Color("#087F96"),
		"glow": Color("#42D9D0"),
		"edge": Color("#54E3DA"),
		"surface": Color("#063752"),
		"surface_raised": Color("#095974"),
		"accent": Color("#FFE0A3"),
		"rope": Color("#42D9D0"),
	},
	"fire": {
		"base": Color("#8D2C22"),
		"glow": Color("#FF8736"),
		"edge": Color("#FFB65C"),
		"surface": Color("#3B1217"),
		"surface_raised": Color("#631E1B"),
		"accent": Color("#FFD17A"),
		"rope": Color("#FF8736"),
	},
	"ice": {
		"base": Color("#245E87"),
		"glow": Color("#8FEAFF"),
		"edge": Color("#C5DFF3"),
		"surface": Color("#143B5E"),
		"surface_raised": Color("#1E5078"),
		"accent": Color("#E3F7FF"),
		"rope": Color("#8FEAFF"),
	},
	"heaven": {
		"base": Color("#6D5EA8"),
		"glow": Color("#FFC8D8"),
		"edge": Color("#EFC66E"),
		"surface": Color("#41356B"),
		"surface_raised": Color("#5A4B8E"),
		"accent": Color("#FFF4D4"),
		"rope": Color("#EFC66E"),
	},
}


static func get_realm_tokens(realm: String = "ocean") -> Dictionary:
	var key := realm.to_lower()
	if not REALM_TINTS.has(key):
		key = "ocean"
	return REALM_TINTS[key]


static func _linearize_channel(c: float) -> float:
	if c <= 0.04045:
		return c / 12.92
	return pow((c + 0.055) / 1.055, 2.4)


static func relative_luminance(col: Color) -> float:
	var r := _linearize_channel(col.r)
	var g := _linearize_channel(col.g)
	var b := _linearize_channel(col.b)
	return 0.2126 * r + 0.7152 * g + 0.0722 * b


static func contrast_ratio(fg: Color, bg: Color) -> float:
	var l1 := relative_luminance(fg)
	var l2 := relative_luminance(bg)
	var hi := maxf(l1, l2)
	var lo := minf(l1, l2)
	return (hi + 0.05) / (lo + 0.05)


static func get_contrast_pairs() -> Array[Dictionary]:
	return [
		{"name": "body_on_surface", "fg": TEXT_PRIMARY, "bg": SURFACE, "min_ratio": 4.5},
		{"name": "body_on_raised", "fg": TEXT_PRIMARY, "bg": SURFACE_RAISED, "min_ratio": 4.5},
		{"name": "muted_on_surface", "fg": TEXT_MUTED, "bg": SURFACE, "min_ratio": 4.5},
		{"name": "muted_on_raised", "fg": TEXT_MUTED, "bg": SURFACE_RAISED, "min_ratio": 4.5},
		{"name": "primary_cta", "fg": TEXT_ON_PRIMARY, "bg": PRIMARY, "min_ratio": 4.5},
		{"name": "secondary_cta", "fg": TEXT_ON_PRIMARY, "bg": SECONDARY, "min_ratio": 4.5},
		{"name": "danger_cta", "fg": TEXT_ON_PRIMARY, "bg": DANGER, "min_ratio": 4.5},
		{"name": "gold_badge", "fg": TEXT_ON_GOLD, "bg": ACCENT_GOLD, "min_ratio": 4.5},
		{"name": "large_gold_on_surface", "fg": ACCENT_GOLD, "bg": SURFACE, "min_ratio": 3.0},
	]
