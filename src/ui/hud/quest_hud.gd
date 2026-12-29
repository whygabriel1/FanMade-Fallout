class_name QuestHUD
extends CanvasLayer
## Indicador discreto de misión activa (esquina superior derecha).
## Escucha EventBus.quest_updated automáticamente.

var _panel: PanelContainer
var _title_lbl: Label
var _obj_lbl: Label

func _ready() -> void:
	layer = 64
	_build_ui()
	_panel.visible = false
	if not EventBus.quest_updated.is_connected(_on_quest_updated):
		EventBus.quest_updated.connect(_on_quest_updated)

func _exit_tree() -> void:
	if EventBus.quest_updated.is_connected(_on_quest_updated):
		EventBus.quest_updated.disconnect(_on_quest_updated)

func _on_quest_updated(_quest_id: String, stage: int, objective_text: String) -> void:
	if stage <= 0 or objective_text == "":
		_panel.visible = false
		return
	_panel.visible = true
	_title_lbl.text = "◆ MISIÓN COMPLETADA" if stage >= 3 else "◆ MISIÓN ACTIVA"
	_title_lbl.add_theme_color_override(
		"font_color",
		Color(0.35, 1.0, 0.45) if stage >= 2 else Color(1.0, 0.82, 0.25)
	)
	_obj_lbl.text = objective_text

func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.anchor_left = 1.0
	_panel.anchor_right = 1.0
	_panel.offset_left = -255.0
	_panel.offset_right = -12.0
	_panel.offset_top = 12.0
	_panel.offset_bottom = 72.0
	root.add_child(_panel)

	_panel.add_theme_stylebox_override("panel", FalloutTheme.make_panel_style(true, 10.0))

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 3)
	_panel.add_child(vbox)

	_title_lbl = Label.new()
	_title_lbl.add_theme_font_size_override("font_size", 16)
	var hf := FalloutTheme.get_header_font()
	if hf != null:
		_title_lbl.add_theme_font_override("font", hf)
	vbox.add_child(_title_lbl)

	_obj_lbl = Label.new()
	_obj_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_obj_lbl.add_theme_font_size_override("font_size", 16)
	var bf := FalloutTheme.get_body_font()
	if bf != null:
		_obj_lbl.add_theme_font_override("font", bf)
	_obj_lbl.add_theme_color_override("font_color", Color(0.92, 0.92, 0.88))
	vbox.add_child(_obj_lbl)

