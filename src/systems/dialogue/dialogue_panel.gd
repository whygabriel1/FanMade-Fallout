class_name DialoguePanel
extends CanvasLayer
## Ventana de diálogo minimalista estilo Fallout clásico.
## Muestra nombre del NPC, texto actual y botones de respuesta.

signal option_selected(index: int)
signal closed()

var _panel: PanelContainer
var _name_lbl: Label
var _body_lbl: RichTextLabel
var _options_box: VBoxContainer

func setup(npc_name: String, body_text: String, options: Array) -> void:
	layer = 120
	if _panel == null:
		_build_ui()
	_name_lbl.text = npc_name
	_body_lbl.text = body_text
	for child in _options_box.get_children():
		child.queue_free()
	for i in range(options.size()):
		var opt_text: String = String(options[i])
		var btn := Button.new()
		btn.text = "%d. %s" % [i + 1, opt_text]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0, 28)
		FalloutTheme.style_button(btn, false)
		var captured_i := i
		btn.pressed.connect(func():
			option_selected.emit(captured_i)
		)
		_options_box.add_child(btn)

func close_dialogue() -> void:
	closed.emit()
	queue_free()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close_dialogue()

func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(560, 175)
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = -280.0
	_panel.offset_right = 280.0
	_panel.offset_top = -205.0
	_panel.offset_bottom = -20.0
	root.add_child(_panel)

	_panel.add_theme_stylebox_override("panel", FalloutTheme.make_panel_style(true, 14.0))

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	_panel.add_child(vbox)

	_name_lbl = Label.new()
	_name_lbl.add_theme_color_override("font_color", Color(1.0, 0.82, 0.3))
	_name_lbl.add_theme_font_size_override("font_size", 18)
	var hf := FalloutTheme.get_header_font()
	if hf != null:
		_name_lbl.add_theme_font_override("font", hf)
	vbox.add_child(_name_lbl)

	_body_lbl = RichTextLabel.new()
	_body_lbl.fit_content = true
	_body_lbl.scroll_active = false
	_body_lbl.custom_minimum_size = Vector2(0, 48)
	_body_lbl.add_theme_font_size_override("normal_font_size", 18)
	var bf := FalloutTheme.get_body_font()
	if bf != null:
		_body_lbl.add_theme_font_override("normal_font", bf)
	_body_lbl.add_theme_color_override("default_color", Color(0.92, 0.92, 0.88))
	vbox.add_child(_body_lbl)

	_options_box = VBoxContainer.new()
	_options_box.add_theme_constant_override("separation", 4)
	vbox.add_child(_options_box)

