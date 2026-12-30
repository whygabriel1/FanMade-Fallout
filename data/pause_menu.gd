class_name PauseMenu
extends Control
## Menú de pausa auténtico de Fallout 1/2 (alexbatalov/fallout2-ce/src/options.cc):
##   - OPBASE.FRM (164x217)
##   - 5 botones OPBTNOFF/OPBTNON.FRM (137x34) en x=13, y=17 + i * 37
##   - Etiquetas centradas en FONT3.FNT (16px) sin acentos:
##     GUARDAR, CARGAR, PREFERENCIAS, SALIR, LISTO
## Se agrega a un CanvasLayer(layer=100) desde character.gd con ESC.

signal resumed

const BG_PATH     := "res://data/ui/pause/opbase.png"
const BTN_OFF_PATH := "res://data/ui/pause/opbtnoff.png"
const BTN_ON_PATH  := "res://data/ui/pause/opbtnon.png"
const MAIN_MENU_SCENE := "res://scenes/ui/main_menu.tscn"

const BOARD_W := 164.0
const BOARD_H := 217.0

const C_GOLD       := Color(0.68, 0.56, 0.24) # _colorTable[18979]
const C_GOLD_HOVER := Color(0.96, 0.84, 0.36) # _colorTable[14723]
const C_DISABLED   := Color(0.46, 0.40, 0.22)
const C_CRT        := Color(0.32, 0.96, 0.34)

var _board: Control = null
var _main_group: Control = null
var _prefs_group: Control = null
var _status_lbl: Label = null
var _vol_lbl: Label = null
var _vol_slider: HSlider = null
var _screen_lbl: Label = null
var _in_options: bool = false

var _btn_off_tex: Texture2D = null
var _btn_on_tex: Texture2D = null

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	if ResourceLoader.exists(BTN_OFF_PATH):
		_btn_off_tex = load(BTN_OFF_PATH) as Texture2D
	if ResourceLoader.exists(BTN_ON_PATH):
		_btn_on_tex = load(BTN_ON_PATH) as Texture2D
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
	# Escala nítida estilo Fallout 2 (2x en 720p, 1.5x/2.5x según ventana)
	var s := minf(vp.x / 640.0, vp.y / 480.0)
	s = clampf(floor(s * 2.0) / 2.0, 1.0, 3.0)
	_board.scale = Vector2(s, s)
	_board.position = Vector2(
		round((vp.x - BOARD_W * s) * 0.5),
		round((vp.y - BOARD_H * s) * 0.5) - round(16.0 * s)
	)

func _build_ui() -> void:
	var hf := FalloutTheme.get_header_font()
	var bf := FalloutTheme.get_body_font()

	var overlay := ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.58)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay)

	_board = Control.new()
	_board.size = Vector2(BOARD_W, BOARD_H)
	_board.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_board)

	var bg := TextureRect.new()
	bg.position = Vector2.ZERO
	bg.size = Vector2(BOARD_W, BOARD_H)
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists(BG_PATH):
		bg.texture = load(BG_PATH) as Texture2D
	_board.add_child(bg)

	# ── Vista principal: 5 botones exactos de options.cc (x=13, y=17+i*37) ──
	_main_group = Control.new()
	_main_group.size = Vector2(BOARD_W, BOARD_H)
	_board.add_child(_main_group)

	var btns := [
		{"text": "GUARDAR",      "enabled": false, "cb": func(): _set_status("Guardado: proximamente.")},
		{"text": "CARGAR",       "enabled": false, "cb": func(): _set_status("Carga: proximamente.")},
		{"text": "PREFERENCIAS", "enabled": true,  "cb": _on_options},
		{"text": "SALIR",        "enabled": true,  "cb": _on_quit_to_menu},
		{"text": "LISTO",        "enabled": true,  "cb": _on_resume},
	]

	for i in range(btns.size()):
		var b: Dictionary = btns[i]
		var enabled: bool = bool(b["enabled"])
		_add_op_button(_main_group, Vector2(13, 17 + i * 37), str(b["text"]), enabled, b["cb"], hf)

	_status_lbl = Label.new()
	_status_lbl.position = Vector2(-48, 222)
	_status_lbl.size = Vector2(260, 16)
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_color_override("font_color", C_GOLD_HOVER)
	_status_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	_status_lbl.add_theme_constant_override("shadow_offset_x", 1)
	_status_lbl.add_theme_constant_override("shadow_offset_y", 1)
	if bf != null:
		_status_lbl.add_theme_font_override("font", bf)
		_status_lbl.add_theme_font_size_override("font_size", 9)
	_board.add_child(_status_lbl)

	# ── Vista de Preferencias (volumen + pantalla completa) ──
	_prefs_group = Control.new()
	_prefs_group.size = Vector2(BOARD_W, BOARD_H)
	_prefs_group.visible = false
	_board.add_child(_prefs_group)

	var hdr := Label.new()
	hdr.text = "PREFERENCIAS"
	hdr.position = Vector2(13, 20)
	hdr.size = Vector2(137, 18)
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_color_override("font_color", C_GOLD)
	if hf != null:
		hdr.add_theme_font_override("font", hf)
		hdr.add_theme_font_size_override("font_size", 16)
	_prefs_group.add_child(hdr)

	var cur_pct := _get_master_volume_pct()
	_vol_lbl = Label.new()
	_vol_lbl.text = "VOLUMEN: %d%%" % cur_pct
	_vol_lbl.position = Vector2(16, 56)
	_vol_lbl.size = Vector2(132, 14)
	_vol_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_vol_lbl.add_theme_color_override("font_color", C_CRT)
	if bf != null:
		_vol_lbl.add_theme_font_override("font", bf)
		_vol_lbl.add_theme_font_size_override("font_size", 9)
	_prefs_group.add_child(_vol_lbl)

	_vol_slider = HSlider.new()
	_vol_slider.min_value = 0.0
	_vol_slider.max_value = 100.0
	_vol_slider.step = 5.0
	_vol_slider.value = float(cur_pct)
	_vol_slider.position = Vector2(20, 74)
	_vol_slider.size = Vector2(124, 18)
	_vol_slider.value_changed.connect(_on_volume_changed)
	_prefs_group.add_child(_vol_slider)

	_screen_lbl = _add_op_button(_prefs_group, Vector2(13, 118), "PANTALLA", true, _on_toggle_fullscreen, hf)
	_refresh_screen_btn()
	_add_op_button(_prefs_group, Vector2(13, 165), "LISTO", true, _on_back_to_main, hf)

func _add_op_button(parent: Control, pos: Vector2, text: String, enabled: bool, cb: Callable, hf: Font) -> Label:
	var tbtn := TextureButton.new()
	tbtn.position = pos
	tbtn.size = Vector2(137, 34)
	tbtn.texture_normal = _btn_off_tex
	tbtn.texture_pressed = _btn_on_tex
	tbtn.texture_hover = _btn_off_tex
	tbtn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tbtn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if enabled else Control.CURSOR_ARROW
	parent.add_child(tbtn)

	var lbl := Label.new()
	lbl.text = text
	lbl.position = pos + Vector2(4, 1)
	lbl.size = Vector2(129, 32)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.clip_text = true
	lbl.add_theme_color_override("font_color", C_GOLD if enabled else C_DISABLED)
	if hf != null:
		lbl.add_theme_font_override("font", hf)
		lbl.add_theme_font_size_override("font_size", 16)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(lbl)

	tbtn.pressed.connect(func():
		AudioManager.play_sfx("but_in", -4.0, 0.02)
		cb.call()
	)
	if enabled:
		tbtn.mouse_entered.connect(func(): lbl.add_theme_color_override("font_color", C_GOLD_HOVER))
		tbtn.mouse_exited.connect(func(): lbl.add_theme_color_override("font_color", C_GOLD))
	return lbl

func _set_status(msg: String) -> void:
	if _status_lbl != null:
		_status_lbl.text = msg

func _on_resume() -> void:
	_close()

func _on_options() -> void:
	_in_options = true
	_set_status("")
	_main_group.visible = false
	_prefs_group.visible = true
	_refresh_screen_btn()

func _on_back_to_main() -> void:
	_in_options = false
	_prefs_group.visible = false
	_main_group.visible = true

func _on_volume_changed(val: float) -> void:
	var pct := int(round(val))
	_vol_lbl.text = "VOLUMEN: %d%%" % pct
	if pct <= 0:
		AudioServer.set_bus_mute(0, true)
	else:
		AudioServer.set_bus_mute(0, false)
		AudioServer.set_bus_volume_db(0, linear_to_db(pct / 100.0))

func _get_master_volume_pct() -> int:
	if AudioServer.is_bus_mute(0):
		return 0
	var lin := db_to_linear(AudioServer.get_bus_volume_db(0))
	return clampi(int(round(lin * 100.0)), 0, 100)

func _on_toggle_fullscreen() -> void:
	if Engine.is_embedded_in_editor():
		_set_status("Ventana incrustada en editor.")
		return
	var win := get_window()
	if win == null:
		return
	if win.mode == Window.MODE_FULLSCREEN or win.mode == Window.MODE_EXCLUSIVE_FULLSCREEN:
		win.mode = Window.MODE_WINDOWED
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		win.mode = Window.MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	call_deferred("_refresh_screen_btn")

func _refresh_screen_btn() -> void:
	if _screen_lbl == null:
		return
	var win := get_window()
	var is_fs := false
	if win != null:
		is_fs = win.mode == Window.MODE_FULLSCREEN or win.mode == Window.MODE_EXCLUSIVE_FULLSCREEN
	_screen_lbl.text = "FULLSCREEN" if is_fs else "VENTANA"

func _on_quit_to_menu() -> void:
	get_tree().paused = false
	if ResourceLoader.exists(MAIN_MENU_SCENE):
		get_tree().change_scene_to_file(MAIN_MENU_SCENE)
	else:
		get_tree().quit()

func _close() -> void:
	get_tree().paused = false
	resumed.emit()
	if get_parent() is CanvasLayer:
		get_parent().queue_free()
	else:
		queue_free()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if _in_options:
				_on_back_to_main()
			else:
				_close()
			get_viewport().set_input_as_handled()
