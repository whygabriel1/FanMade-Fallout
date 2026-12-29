class_name PauseMenu
extends Control

## Menú de pausa modal. Pausa el SceneTree mientras está abierto.
## Se agrega a un CanvasLayer(layer=100) desde character.gd con ESC.

signal resumed

# ── Paleta ────────────────────────────────────────────────
const C_BG      := Color(0.04, 0.06, 0.03, 0.96)
const C_BORDER  := Color(0.55, 0.44, 0.20)
const C_GOLD    := Color(1.00, 0.84, 0.00)
const C_TEXT    := Color(0.67, 0.86, 0.70)
const C_BTN_N   := Color(0.12, 0.20, 0.08)
const C_BTN_H   := Color(0.22, 0.38, 0.14)
const C_BTN_D   := Color(0.30, 0.12, 0.08)  # rojo apagado para Salir

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS   # funciona aunque el árbol esté pausado
	_build_ui()

func _build_ui() -> void:
	# Overlay oscuro
	var overlay        := ColorRect.new()
	overlay.color      = Color(0, 0, 0, 0.72)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay)

	# Contenedor central
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel          := PanelContainer.new()
	panel.custom_minimum_size = Vector2(320, 360)
	_style_panel(panel)
	center.add_child(panel)

	var vbox           := VBoxContainer.new()
	vbox.alignment     = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 18)
	panel.add_child(vbox)

	# Título
	var title          := Label.new()
	title.text         = "— PAUSA —"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", C_GOLD)
	title.add_theme_font_size_override("font_size", 26)
	vbox.add_child(title)

	var sep            := HSeparator.new()
	_style_sep(sep)
	vbox.add_child(sep)

	# Botones
	_add_button(vbox, "▶  CONTINUAR",  false, _on_resume)
	_add_button(vbox, "⚙  OPCIONES",   false, _on_options)  # placeholder
	_add_button(vbox, "✕  SALIR AL MENÚ", true, _on_quit)

func _add_button(parent: Control, label: String, danger: bool, callback: Callable) -> void:
	var btn                    := Button.new()
	btn.text                   = label
	btn.custom_minimum_size    = Vector2(260, 48)
	_style_btn(btn, danger)
	btn.pressed.connect(callback)
	parent.add_child(btn)

# ── Acciones ──────────────────────────────────────────────
func _on_resume() -> void:
	_close()

func _on_options() -> void:
	# TODO: implementar opciones (volumen, controles, etc.)
	pass

func _on_quit() -> void:
	get_tree().paused = false
	get_tree().quit()

func _close() -> void:
	get_tree().paused = false
	resumed.emit()
	# El CanvasLayer padre se libera desde character.gd
	if get_parent() is CanvasLayer:
		get_parent().queue_free()
	else:
		queue_free()

# ── ESC cierra el menú ────────────────────────────────────
func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			_close()
			get_viewport().set_input_as_handled()

# ── Estilos ───────────────────────────────────────────────
func _style_panel(c: PanelContainer) -> void:
	var s               := StyleBoxFlat.new()
	s.bg_color          = C_BG
	s.border_color      = C_BORDER
	s.set_border_width_all(2)
	s.set_corner_radius_all(5)
	s.content_margin_left   = 24
	s.content_margin_right  = 24
	s.content_margin_top    = 20
	s.content_margin_bottom = 24
	c.add_theme_stylebox_override("panel", s)

func _style_btn(b: Button, danger: bool) -> void:
	var norm   := StyleBoxFlat.new()
	norm.bg_color     = C_BTN_D if danger else C_BTN_N
	norm.border_color = C_BORDER
	norm.set_border_width_all(1)
	norm.set_corner_radius_all(4)

	var hov    := StyleBoxFlat.new()
	hov.bg_color      = Color(0.5, 0.15, 0.1) if danger else C_BTN_H
	hov.border_color  = C_GOLD if not danger else Color(1.0, 0.4, 0.3)
	hov.set_border_width_all(1)
	hov.set_corner_radius_all(4)

	b.add_theme_stylebox_override("normal",  norm)
	b.add_theme_stylebox_override("hover",   hov)
	b.add_theme_stylebox_override("pressed", hov)
	b.add_theme_color_override("font_color",
		Color(1.0, 0.5, 0.4) if danger else C_TEXT)
	b.add_theme_font_size_override("font_size", 15)

func _style_sep(sep: HSeparator) -> void:
	var s      := StyleBoxFlat.new()
	s.bg_color = C_BORDER
	s.content_margin_top    = 1
	s.content_margin_bottom = 1
	sep.add_theme_stylebox_override("separator", s)
