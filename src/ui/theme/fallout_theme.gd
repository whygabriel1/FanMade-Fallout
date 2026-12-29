class_name FalloutTheme
extends RefCounted
## Fábrica de estilos UI inspirada en Fallout 2 (fallout2-ce).
## Usa StyleBoxTexture (9-slice) sobre los marcos extraídos de art/intrface/
## con fallback automático a StyleBoxFlat si falta alguna textura.

const PANEL_LIGHT_PATH := "res://data/ui/frames/invltbox.png"
const PANEL_DARK_PATH := "res://data/ui/frames/invdkbox.png"
const FONT_BODY_PATH := "res://data/ui/fonts/font1.fnt"
const FONT_HEADER_PATH := "res://data/ui/fonts/font3.fnt"

static var _body_font: Font = null
static var _header_font: Font = null

static func get_body_font() -> Font:
	if _body_font == null and ResourceLoader.exists(FONT_BODY_PATH):
		_body_font = load(FONT_BODY_PATH) as Font
	return _body_font

static func get_header_font() -> Font:
	if _header_font == null and ResourceLoader.exists(FONT_HEADER_PATH):
		_header_font = load(FONT_HEADER_PATH) as Font
	return _header_font

const COL_CRT_GREEN := Color(0.32, 0.96, 0.34)
const COL_AMBER := Color(0.98, 0.80, 0.28)
const COL_TEXT := Color(0.90, 0.92, 0.82)
const COL_BORDER := Color(0.45, 0.42, 0.28)
const COL_STEEL_DARK := Color(0.10, 0.12, 0.09, 0.95)
const COL_STEEL_BTN := Color(0.16, 0.19, 0.14, 0.96)
const COL_STEEL_HOVER := Color(0.24, 0.29, 0.20, 0.98)

static func make_panel_style(use_dark: bool = false, margin: float = 12.0) -> StyleBox:
	# Estilo oscuro y nítido que combina con AttackHUD, CombatLog y DebugHUD
	# (sin estirar la textura pixelada de invltbox.png como 9-slice).
	var flat := StyleBoxFlat.new()
	flat.bg_color = Color(0.04, 0.04, 0.06, 0.92) if use_dark else Color(0.06, 0.06, 0.08, 0.90)
	flat.border_color = Color(0.62, 0.50, 0.22, 0.92)
	for side in [SIDE_TOP, SIDE_BOTTOM, SIDE_LEFT, SIDE_RIGHT]:
		flat.set_border_width(side, 1 if not use_dark else 2)
	flat.set_corner_radius_all(6)
	flat.content_margin_left = margin
	flat.content_margin_right = margin
	flat.content_margin_top = margin
	flat.content_margin_bottom = margin
	flat.shadow_color = Color(0, 0, 0, 0.45)
	flat.shadow_size = 6
	return flat

static func style_button(btn: Button, is_primary: bool = false) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.18, 0.11, 0.09, 0.96) if is_primary else COL_STEEL_BTN
	normal.border_color = COL_AMBER if is_primary else COL_BORDER
	for side in [SIDE_TOP, SIDE_BOTTOM, SIDE_LEFT, SIDE_RIGHT]:
		normal.set_border_width(side, 1)
	normal.set_corner_radius_all(3)
	normal.content_margin_left = 10
	normal.content_margin_right = 10
	normal.content_margin_top = 5
	normal.content_margin_bottom = 5

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.28, 0.16, 0.12, 0.98) if is_primary else COL_STEEL_HOVER
	hover.border_color = COL_CRT_GREEN

	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.08, 0.10, 0.07, 1.0)
	pressed.border_color = COL_CRT_GREEN

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_color_override("font_color", COL_AMBER if is_primary else COL_TEXT)
	btn.add_theme_color_override("font_hover_color", COL_CRT_GREEN)
	btn.add_theme_color_override("font_pressed_color", COL_CRT_GREEN)
	var bf := get_body_font()
	if bf != null:
		btn.add_theme_font_override("font", bf)

