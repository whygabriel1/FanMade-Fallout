class_name MainMenuScreen
extends Control
## Menú Principal auténtico de Fallout 2 (alexbatalov/fallout2-ce/src/mainmenu.cc):
##   - Fondo MAINMENU.FRM (640x480) escalado nítido (nearest-neighbor)
##   - 6 botones MENUUP/MENUDOWN.FRM (26x26) en x=30, y=19 + i * 41
##   - Etiquetas en FONT4.FNT (22px) centradas en x=126 sobre cada placa
##   - Footer de versión en FONT0.FNT (9px) abajo a la izquierda

const BG_PATHS := [
	"res://data/ui/frames/mainmenu.png",
	"res://data/ui/frames/mainmenu_texas.png",
]
const BTN_UP_PATH  := "res://data/ui/main_menu/menuup.png"
const BTN_DN_PATH  := "res://data/ui/main_menu/menudown.png"
const FONT_MENU    := "res://data/ui/fonts/font4.fnt"
const FONT_SMALL   := "res://data/ui/fonts/font0.fnt"

const CHAR_CREATE_SCENE := "res://scenes/ui/character_creation.tscn"
const BOARD_W := 640.0
const BOARD_H := 480.0

const COL_GOLD       := Color(0.76, 0.62, 0.24)
const COL_GOLD_HOVER := Color(1.00, 0.90, 0.44)
const COL_DISABLED   := Color(0.60, 0.50, 0.22)

var _board: Control = null
var _btn_up_tex: Texture2D = null
var _btn_dn_tex: Texture2D = null
var _font_menu: Font = null
var _font_small: Font = null
var _status_lbl: Label = null
var _credits_overlay: Control = null

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if ResourceLoader.exists(BTN_UP_PATH):
		_btn_up_tex = load(BTN_UP_PATH) as Texture2D
	if ResourceLoader.exists(BTN_DN_PATH):
		_btn_dn_tex = load(BTN_DN_PATH) as Texture2D
	if ResourceLoader.exists(FONT_MENU):
		_font_menu = load(FONT_MENU) as Font
	if ResourceLoader.exists(FONT_SMALL):
		_font_small = load(FONT_SMALL) as Font

	_build_ui()
	call_deferred("_layout_board")

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout_board()

func _layout_board() -> void:
	if _board == null:
		return
	var vp := get_viewport_rect().size
	if vp.x <= 1.0 or vp.y <= 1.0:
		return
	var s := minf(vp.x / BOARD_W, vp.y / BOARD_H)
	_board.scale = Vector2(s, s)
	_board.position = Vector2(
		round((vp.x - BOARD_W * s) * 0.5),
		round((vp.y - BOARD_H * s) * 0.5)
	)

func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.01, 0.01, 0.01, 1.0)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)

	_board = Control.new()
	_board.size = Vector2(BOARD_W, BOARD_H)
	_board.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_board)

	var bg := TextureRect.new()
	bg.position = Vector2.ZERO
	bg.size = Vector2(BOARD_W, BOARD_H)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var valid_bgs: Array[String] = []
	for p in BG_PATHS:
		if ResourceLoader.exists(p):
			valid_bgs.append(p)
	if not valid_bgs.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		var chosen := valid_bgs[rng.randi_range(0, valid_bgs.size() - 1)]
		bg.texture = load(chosen) as Texture2D
	_board.add_child(bg)

	var items := [
		{"text": "INTRO",       "enabled": false, "cb": func(): _set_status("Intro cinematica: proximamente.")},
		{"text": "NUEVO JUEGO", "enabled": true,  "cb": _on_new_game},
		{"text": "CARGAR",      "enabled": false, "cb": func(): _set_status("Guardado/carga: proximamente.")},
		{"text": "OPCIONES",    "enabled": false, "cb": func(): _set_status("Opciones: proximamente.")},
		{"text": "CREDITOS",    "enabled": true,  "cb": _on_credits},
		{"text": "SALIR",       "enabled": true,  "cb": _on_exit},
	]

	for i in range(items.size()):
		var item: Dictionary = items[i]
		var enabled: bool = bool(item["enabled"])
		var cb: Callable = item["cb"]
		var by := 19 + i * 41 # mainmenu.cc L183: 19 + index * 42 - index

		# Botón redondo remachado (26x26) en x=30
		var tbtn := TextureButton.new()
		tbtn.position = Vector2(30, by)
		tbtn.size = Vector2(26, 26)
		tbtn.texture_normal = _btn_up_tex
		tbtn.texture_pressed = _btn_dn_tex
		tbtn.texture_hover = _btn_up_tex
		tbtn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tbtn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if enabled else Control.CURSOR_ARROW
		_board.add_child(tbtn)

		# Etiqueta en font4 (17px limpio dentro de la placa) centrada en x=126
		var lbl := Label.new()
		lbl.text = str(item["text"])
		lbl.position = Vector2(56, by)
		lbl.size = Vector2(140, 26)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.clip_text = true
		lbl.add_theme_color_override("font_color", COL_GOLD if enabled else COL_DISABLED)
		if _font_menu != null:
			lbl.add_theme_font_override("font", _font_menu)
			lbl.add_theme_font_size_override("font_size", 17)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_board.add_child(lbl)

		# Hitbox sobre toda la placa para clic cómodo + hover
		var hit := Button.new()
		hit.position = Vector2(56, by - 2)
		hit.size = Vector2(142, 30)
		hit.flat = true
		hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if enabled else Control.CURSOR_ARROW
		_board.add_child(hit)

		var on_press := func():
			AudioManager.play_sfx("but_in", -4.0, 0.02)
			cb.call()
		tbtn.pressed.connect(on_press)
		hit.pressed.connect(on_press)

		if enabled:
			var on_enter := func(): lbl.add_theme_color_override("font_color", COL_GOLD_HOVER)
			var on_exit  := func(): lbl.add_theme_color_override("font_color", COL_GOLD)
			hit.mouse_entered.connect(on_enter)
			hit.mouse_exited.connect(on_exit)
			tbtn.mouse_entered.connect(on_enter)
			tbtn.mouse_exited.connect(on_exit)

	# Aviso discreto bajo los botones
	_status_lbl = Label.new()
	_status_lbl.position = Vector2(20, 276)
	_status_lbl.size = Vector2(190, 18)
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_color_override("font_color", Color(0.86, 0.78, 0.45))
	_status_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	_status_lbl.add_theme_constant_override("shadow_offset_x", 1)
	_status_lbl.add_theme_constant_override("shadow_offset_y", 1)
	if _font_small != null:
		_status_lbl.add_theme_font_override("font", _font_small)
		_status_lbl.add_theme_font_size_override("font_size", 9)
	_board.add_child(_status_lbl)

	# Footer auténtico (mainmenu.cc L123: font0 en esquina inferior izquierda)
	var ver_lbl := Label.new()
	ver_lbl.text = "F PROJECT  v0.11.0-dev  |  GODOT 4.6"
	ver_lbl.position = Vector2(15, 459)
	ver_lbl.size = Vector2(360, 14)
	ver_lbl.add_theme_color_override("font_color", COL_GOLD)
	ver_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	ver_lbl.add_theme_constant_override("shadow_offset_x", 1)
	ver_lbl.add_theme_constant_override("shadow_offset_y", 1)
	if _font_small != null:
		ver_lbl.add_theme_font_override("font", _font_small)
		ver_lbl.add_theme_font_size_override("font_size", 9)
	_board.add_child(ver_lbl)

func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if _credits_overlay != null and is_instance_valid(_credits_overlay):
		if event.keycode == KEY_ESCAPE or event.keycode == KEY_ENTER or event.keycode == KEY_SPACE:
			_close_credits()
		return
	match event.keycode:
		KEY_N, KEY_ENTER:
			_on_new_game()
		KEY_C:
			_on_credits()
		KEY_E, KEY_ESCAPE:
			_on_exit()

func _set_status(msg: String) -> void:
	if _status_lbl != null:
		_status_lbl.text = msg

func _on_new_game() -> void:
	if ResourceLoader.exists(CHAR_CREATE_SCENE):
		get_tree().change_scene_to_file(CHAR_CREATE_SCENE)
	else:
		_set_status("No se encontró character_creation.tscn")

func _on_credits() -> void:
	if _credits_overlay != null and is_instance_valid(_credits_overlay):
		_close_credits()
		return
	var overlay := ColorRect.new()
	overlay.position = Vector2.ZERO
	overlay.size = Vector2(BOARD_W, BOARD_H)
	overlay.color = Color(0.02, 0.02, 0.02, 0.86)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed:
			_close_credits()
	)
	_board.add_child(overlay)
	_credits_overlay = overlay

	var lbl := Label.new()
	lbl.position = Vector2(120, 120)
	lbl.size = Vector2(400, 220)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.text = "F PROJECT\n\nFan-made Fallout 2 en tiempo real\nDesarrollado en Godot 4.6\n\nReferencia tecnica: fallout2-ce\nAssets clasicos extraidos de Fallout 2\n\n(Clic o Esc para volver)"
	lbl.add_theme_color_override("font_color", COL_GOLD)
	if _font_menu != null:
		lbl.add_theme_font_override("font", _font_menu)
		lbl.add_theme_font_size_override("font_size", 18)
	overlay.add_child(lbl)

func _close_credits() -> void:
	if _credits_overlay != null and is_instance_valid(_credits_overlay):
		_credits_overlay.queue_free()
	_credits_overlay = null

func _on_exit() -> void:
	get_tree().quit()

