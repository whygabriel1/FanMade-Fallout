class_name PauseMenu
extends Control

## Menú de pausa modal con panel de Opciones (volumen + pantalla completa/ventana).
## Pausa el SceneTree mientras está abierto.
## Se agrega a un CanvasLayer(layer=100) desde character.gd con ESC.

signal resumed

# ── Paleta ────────────────────────────────────────────────
const C_BORDER := Color(0.55, 0.44, 0.20)
const C_GOLD := Color(1.00, 0.84, 0.00)
const C_TEXT := Color(0.88, 0.90, 0.82)
const C_CRT := Color(0.32, 0.96, 0.34)

var _title_lbl: Label
var _main_box: VBoxContainer
var _options_box: VBoxContainer
var _vol_lbl: Label
var _vol_slider: HSlider
var _screen_btn: Button
var _in_options: bool = false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS # funciona aunque el árbol esté pausado
	_build_ui()

func _build_ui() -> void:
	# Overlay oscuro
	var overlay := ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.72)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay)

	# Contenedor central
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(360, 340)
	_style_panel(panel)
	center.add_child(panel)

	var root_vbox := VBoxContainer.new()
	root_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	root_vbox.add_theme_constant_override("separation", 16)
	panel.add_child(root_vbox)

	# Título (font3.fnt 1x exacto = 16 px)
	_title_lbl = Label.new()
	_title_lbl.text = "PAUSA"
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_color_override("font_color", C_GOLD)
	var hf := FalloutTheme.get_header_font()
	if hf != null:
		_title_lbl.add_theme_font_override("font", hf)
	_title_lbl.add_theme_font_size_override("font_size", 16)
	root_vbox.add_child(_title_lbl)

	var sep := HSeparator.new()
	_style_sep(sep)
	root_vbox.add_child(sep)

	# ── Vista principal ────────────────────────────────────
	_main_box = VBoxContainer.new()
	_main_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_main_box.add_theme_constant_override("separation", 14)
	root_vbox.add_child(_main_box)

	_add_button(_main_box, "CONTINUAR", false, _on_resume)
	_add_button(_main_box, "OPCIONES", false, _on_options)
	_add_button(_main_box, "SALIR", true, _on_quit)

	# ── Vista de Opciones (template) ───────────────────────
	_options_box = VBoxContainer.new()
	_options_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_options_box.add_theme_constant_override("separation", 14)
	_options_box.visible = false
	root_vbox.add_child(_options_box)

	var bf := FalloutTheme.get_body_font()

	# Volumen General (Master)
	var cur_pct := _get_master_volume_pct()
	_vol_lbl = Label.new()
	_vol_lbl.text = "VOLUMEN: %d%%" % cur_pct
	_vol_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_vol_lbl.add_theme_color_override("font_color", C_TEXT)
	if bf != null:
		_vol_lbl.add_theme_font_override("font", bf)
	_vol_lbl.add_theme_font_size_override("font_size", 18) # 2x exacto de font1.fnt
	_options_box.add_child(_vol_lbl)

	_vol_slider = HSlider.new()
	_vol_slider.min_value = 0.0
	_vol_slider.max_value = 100.0
	_vol_slider.step = 5.0
	_vol_slider.value = float(cur_pct)
	_vol_slider.custom_minimum_size = Vector2(280, 24)
	_vol_slider.value_changed.connect(_on_volume_changed)
	_options_box.add_child(_vol_slider)

	# Modo de pantalla (Ventana / Pantalla completa)
	_screen_btn = Button.new()
	_screen_btn.custom_minimum_size = Vector2(280, 44)
	_style_btn(_screen_btn, false)
	_screen_btn.pressed.connect(_on_toggle_fullscreen)
	_options_box.add_child(_screen_btn)
	_refresh_screen_btn()

	var sep2 := HSeparator.new()
	_style_sep(sep2)
	_options_box.add_child(sep2)

	_add_button(_options_box, "VOLVER", false, _on_back_to_main)

func _add_button(parent: Control, label: String, danger: bool, callback: Callable) -> Button:
	var btn := Button.new()
	btn.text = label
	btn.custom_minimum_size = Vector2(280, 44)
	_style_btn(btn, danger)
	btn.pressed.connect(callback)
	parent.add_child(btn)
	return btn

# ── Acciones ──────────────────────────────────────────────
func _on_resume() -> void:
	_close()

func _on_options() -> void:
	_in_options = true
	_title_lbl.text = "OPCIONES"
	_main_box.visible = false
	_options_box.visible = true
	_refresh_screen_btn()

func _on_back_to_main() -> void:
	_in_options = false
	_title_lbl.text = "PAUSA"
	_options_box.visible = false
	_main_box.visible = true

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
		_screen_btn.text = "VENTANA (INCRUSTADO EN EDITOR)"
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
	if _screen_btn == null:
		return
	var win := get_window()
	var is_fs := false
	if win != null:
		is_fs = win.mode == Window.MODE_FULLSCREEN or win.mode == Window.MODE_EXCLUSIVE_FULLSCREEN
	_screen_btn.text = "PANTALLA: COMPLETA" if is_fs else "PANTALLA: VENTANA"

func _on_quit() -> void:
	get_tree().paused = false
	get_tree().quit()

func _close() -> void:
	get_tree().paused = false
	resumed.emit()
	if get_parent() is CanvasLayer:
		get_parent().queue_free()
	else:
		queue_free()

# ── ESC cierra o vuelve desde Opciones ────────────────────
func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if _in_options:
				_on_back_to_main()
			else:
				_close()
			get_viewport().set_input_as_handled()

# ── Estilos ───────────────────────────────────────────────
func _style_panel(c: PanelContainer) -> void:
	c.add_theme_stylebox_override("panel", FalloutTheme.make_panel_style(true, 24.0))

func _style_btn(b: Button, danger: bool) -> void:
	FalloutTheme.style_button(b, danger)
	b.add_theme_font_size_override("font_size", 18) # 2x exacto de font1.fnt

func _style_sep(sep: HSeparator) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = C_BORDER
	s.content_margin_top = 1
	s.content_margin_bottom = 1
	sep.add_theme_stylebox_override("separator", s)
