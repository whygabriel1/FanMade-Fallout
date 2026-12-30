class_name DialoguePanel
extends CanvasLayer
## Ventana de diálogo inspirada en fallout2-ce (src/game_dialog.cc).
## - NPC común (sin retrato): encuadra suavemente la cámara sobre el NPC en un
##   visor en vivo (proporción 388:200 de gIsoWindow) y atenúa la música (-6 dB).
## - NPC importante (con retrato / Talking Head): muestra el retrato en el visor
##   y pausa la música de fondo.
## - Oculta HUDs activos (equivalente a indicatorBarHide()) y congela IA/jugador.
## - Incluye historial de conversación (Review, hasta 80 entradas), botón opcional
##   de Trueque (Barter), reacción (GOOD/NEUTRAL/BAD) y atajos 1..9 / ESC.

signal option_selected(index: int)
signal barter_requested()
signal closed()

enum Reaction { GOOD = 49, NEUTRAL = 50, BAD = 51 }

const VISOR_WIDTH := 466.0
const VISOR_HEIGHT := 240.0
const PANEL_WIDTH := 540.0
const REPLY_MIN_HEIGHT := 64.0
const REVIEW_CAPACITY := 80
const FOCUS_ZOOM_FACTOR := 1.45
const CAM_TWEEN_DURATION := 0.28
const NPC_FOCUS_OFFSET_Y := -58.0
const DIM_COLOR := Color(0.02, 0.02, 0.03, 0.72)

var _root: Control
var _panel: PanelContainer
var _visor_bezel: Panel
var _visor_bezel_style: StyleBoxFlat
var _portrait_bg: ColorRect
var _portrait_rect: TextureRect
var _dim_top: ColorRect
var _dim_bottom: ColorRect
var _dim_left: ColorRect
var _dim_right: ColorRect
var _name_lbl: Label
var _review_btn: Button
var _barter_btn: Button
var _body_lbl: RichTextLabel
var _options_box: VBoxContainer
var _review_panel: ScrollContainer
var _review_lbl: RichTextLabel

var _speaker: Node2D = null
var _has_talking_head: bool = false
var _session_active: bool = false
var _closing: bool = false
var _showing_review: bool = false
var _option_count: int = 0
var _review_entries: Array[Dictionary] = []
var _hidden_hud_layers: Array[CanvasLayer] = []

var _camera: Camera2D = null
var _saved_cam_pos: Vector2 = Vector2.ZERO
var _saved_cam_zoom: Vector2 = Vector2.ONE
var _cam_tween: Tween = null

func setup(
	npc_name: String,
	body_text: String,
	options: Array,
	speaker: Node2D = null,
	portrait: Texture2D = null,
	reaction: Reaction = Reaction.NEUTRAL,
	allow_barter: bool = false
) -> void:
	layer = 120
	if _panel == null:
		_build_ui()

	_speaker = speaker
	_has_talking_head = portrait != null
	_option_count = options.size()
	_showing_review = false

	_name_lbl.text = npc_name
	_body_lbl.text = body_text
	_body_lbl.visible = true
	_options_box.visible = true
	_review_panel.visible = false
	_review_btn.text = "HISTORIAL"
	_barter_btn.visible = allow_barter

	_append_review(npc_name, body_text)
	_apply_reaction_style(reaction)

	_portrait_bg.visible = _has_talking_head
	_portrait_rect.visible = _has_talking_head
	_portrait_rect.texture = portrait

	for child in _options_box.get_children():
		child.queue_free()

	var body_font := FalloutTheme.get_body_font()
	for i in range(options.size()):
		var opt_text: String = String(options[i])
		var btn := Button.new()
		btn.text = "%d. %s" % [i + 1, opt_text]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0, 28)
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		FalloutTheme.style_button(btn, false)
		if body_font != null:
			btn.add_theme_font_size_override("font_size", 18) # 2x exacto de font1.fnt
		var captured_i := i
		btn.pressed.connect(func():
			_append_review("Morador", opt_text)
			option_selected.emit(captured_i)
		)
		_options_box.add_child(btn)

	if not _session_active:
		_enter_dialogue_state()
	call_deferred("_update_layout")

func close_dialogue() -> void:
	if _closing:
		return
	_closing = true
	_exit_dialogue_state(true)
	closed.emit()

func _exit_tree() -> void:
	if _session_active:
		_exit_dialogue_state(false)

func _unhandled_input(event: InputEvent) -> void:
	if _closing:
		return
	if event is InputEventKey and event.pressed and not event.is_echo():
		if event.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			if _showing_review:
				_toggle_review()
			else:
				close_dialogue()
			return
		if _showing_review:
			return
		# Atajos 1..9 como en Fallout 2
		var num_idx: int = event.keycode - KEY_1
		if num_idx >= 0 and num_idx < _option_count:
			get_viewport().set_input_as_handled()
			var chosen_btn := _options_box.get_child(num_idx) as Button
			if chosen_btn != null:
				_append_review("Morador", chosen_btn.text)
			option_selected.emit(num_idx)

func _append_review(speaker_label: String, line: String) -> void:
	_review_entries.append({"speaker": speaker_label, "text": line})
	while _review_entries.size() > REVIEW_CAPACITY:
		_review_entries.pop_front()
	_refresh_review_text()

func _refresh_review_text() -> void:
	if _review_lbl == null:
		return
	var parts: PackedStringArray = []
	for entry in _review_entries:
		var spk: String = String(entry["speaker"])
		var txt: String = String(entry["text"])
		var col := "#ffd14d" if spk != "Morador" else "#52f557"
		parts.append("[color=%s]%s:[/color] %s" % [col, spk, txt])
	_review_lbl.text = "\n\n".join(parts)

func _toggle_review() -> void:
	_showing_review = not _showing_review
	_body_lbl.visible = not _showing_review
	_options_box.visible = not _showing_review
	_review_panel.visible = _showing_review
	_review_btn.text = "VOLVER" if _showing_review else "HISTORIAL"
	_refresh_review_text()
	call_deferred("_update_layout")

func _apply_reaction_style(reaction: Reaction) -> void:
	if _visor_bezel_style == null:
		return
	match reaction:
		Reaction.GOOD:
			_visor_bezel_style.border_color = Color(0.32, 0.85, 0.42, 0.96)
		Reaction.BAD:
			_visor_bezel_style.border_color = Color(0.88, 0.30, 0.24, 0.96)
		_:
			_visor_bezel_style.border_color = Color(0.62, 0.50, 0.22, 0.96)

func _hide_world_huds() -> void:
	_hidden_hud_layers.clear()
	var roots: Array[Node] = []
	if get_tree().current_scene != null:
		roots.append(get_tree().current_scene)
	if GameState.player != null and is_instance_valid(GameState.player):
		roots.append(GameState.player)
	for r in roots:
		for child in r.get_children():
			if child is CanvasLayer and child != self:
				var cl := child as CanvasLayer
				if cl.visible and cl.layer > 0 and cl.layer < layer:
					cl.visible = false
					_hidden_hud_layers.append(cl)

func _restore_world_huds() -> void:
	for cl in _hidden_hud_layers:
		if is_instance_valid(cl):
			cl.visible = true
	_hidden_hud_layers.clear()

func _enter_dialogue_state() -> void:
	_session_active = true
	GameState.is_dialogue_open = true
	_hide_world_huds()
	EventBus.dialogue_started.emit(_speaker, _has_talking_head)
	AudioManager.enter_dialogue_audio(_has_talking_head)

	var p := GameState.player
	if p != null and is_instance_valid(p):
		_camera = p.get_node_or_null("Camera2D") as Camera2D
	if _camera != null and is_instance_valid(_camera) and _speaker != null and is_instance_valid(_speaker):
		_saved_cam_pos = _camera.position
		_saved_cam_zoom = _camera.zoom
		if not _has_talking_head:
			var target_zoom := _saved_cam_zoom * FOCUS_ZOOM_FACTOR
			var vp_size := get_viewport().get_visible_rect().size
			var visor_rect := _compute_visor_rect(vp_size)
			var screen_center_y := vp_size.y * 0.5
			var visor_center_y := visor_rect.position.y + visor_rect.size.y * 0.5
			var world_offset_y := (screen_center_y - visor_center_y) / maxf(target_zoom.y, 0.01)
			var target_global := _speaker.global_position + Vector2(0.0, NPC_FOCUS_OFFSET_Y + world_offset_y)
			if _cam_tween != null:
				_cam_tween.kill()
			_cam_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_cam_tween.tween_property(_camera, "global_position", target_global, CAM_TWEEN_DURATION)
			_cam_tween.tween_property(_camera, "zoom", target_zoom, CAM_TWEEN_DURATION)

func _exit_dialogue_state(animate_camera: bool) -> void:
	_session_active = false
	GameState.is_dialogue_open = false
	_restore_world_huds()
	AudioManager.exit_dialogue_audio()
	EventBus.dialogue_ended.emit(_speaker)

	if _cam_tween != null:
		_cam_tween.kill()
		_cam_tween = null

	if _camera != null and is_instance_valid(_camera):
		if animate_camera:
			var restore_cam := _camera
			var restore_pos := _saved_cam_pos
			var restore_zoom := _saved_cam_zoom
			var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tween.tween_property(restore_cam, "position", restore_pos, CAM_TWEEN_DURATION)
			tween.tween_property(restore_cam, "zoom", restore_zoom, CAM_TWEEN_DURATION)
			_fade_and_free(tween)
			return
		else:
			_camera.position = _saved_cam_pos
			_camera.zoom = _saved_cam_zoom

	queue_free()

func _fade_and_free(cam_tween: Tween) -> void:
	if is_instance_valid(_root):
		var ui_tween := create_tween()
		ui_tween.tween_property(_root, "modulate:a", 0.0, 0.16)
	cam_tween.finished.connect(func():
		queue_free()
	)

func _compute_visor_rect(vp_size: Vector2) -> Rect2:
	var panel_est_h := 210.0
	var gap := 10.0
	var total_h := VISOR_HEIGHT + gap + panel_est_h
	var top_y := maxf(18.0, (vp_size.y - total_h) * 0.5)
	var left_x := (vp_size.x - VISOR_WIDTH) * 0.5
	return Rect2(left_x, top_y, VISOR_WIDTH, VISOR_HEIGHT)

func _update_layout() -> void:
	if _root == null:
		return
	var vp_size := get_viewport().get_visible_rect().size
	var vr := _compute_visor_rect(vp_size)

	_dim_top.position = Vector2.ZERO
	_dim_top.size = Vector2(vp_size.x, vr.position.y)

	_dim_bottom.position = Vector2(0.0, vr.end.y)
	_dim_bottom.size = Vector2(vp_size.x, maxf(0.0, vp_size.y - vr.end.y))

	_dim_left.position = Vector2(0.0, vr.position.y)
	_dim_left.size = Vector2(vr.position.x, vr.size.y)

	_dim_right.position = Vector2(vr.end.x, vr.position.y)
	_dim_right.size = Vector2(maxf(0.0, vp_size.x - vr.end.x), vr.size.y)

	_visor_bezel.position = vr.position
	_visor_bezel.size = vr.size

	_portrait_bg.position = vr.position
	_portrait_bg.size = vr.size
	_portrait_rect.position = vr.position + Vector2(6.0, 6.0)
	_portrait_rect.size = vr.size - Vector2(12.0, 12.0)

	_panel.position = Vector2((vp_size.x - PANEL_WIDTH) * 0.5, vr.end.y + 10.0)
	_panel.size = Vector2(PANEL_WIDTH, 0.0)

func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	get_viewport().size_changed.connect(_update_layout)

	_dim_top = ColorRect.new()
	_dim_bottom = ColorRect.new()
	_dim_left = ColorRect.new()
	_dim_right = ColorRect.new()
	for dr in [_dim_top, _dim_bottom, _dim_left, _dim_right]:
		dr.color = DIM_COLOR
		dr.mouse_filter = Control.MOUSE_FILTER_STOP
		_root.add_child(dr)

	_portrait_bg = ColorRect.new()
	_portrait_bg.color = Color(0.03, 0.03, 0.04, 1.0)
	_portrait_bg.visible = false
	_root.add_child(_portrait_bg)

	_portrait_rect = TextureRect.new()
	_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait_rect.visible = false
	_root.add_child(_portrait_rect)

	_visor_bezel = Panel.new()
	_visor_bezel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_visor_bezel_style = StyleBoxFlat.new()
	_visor_bezel_style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	_visor_bezel_style.border_color = Color(0.62, 0.50, 0.22, 0.96)
	for side in [SIDE_TOP, SIDE_BOTTOM, SIDE_LEFT, SIDE_RIGHT]:
		_visor_bezel_style.set_border_width(side, 2)
	_visor_bezel_style.set_corner_radius_all(3)
	_visor_bezel.add_theme_stylebox_override("panel", _visor_bezel_style)
	_root.add_child(_visor_bezel)

	var top_gloss := ColorRect.new()
	top_gloss.color = Color(0.85, 0.92, 0.80, 0.06)
	top_gloss.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_gloss.offset_left = 4
	top_gloss.offset_top = 4
	top_gloss.offset_right = -4
	top_gloss.offset_bottom = 24
	top_gloss.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_visor_bezel.add_child(top_gloss)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(PANEL_WIDTH, 185.0)
	_panel.add_theme_stylebox_override("panel", FalloutTheme.make_panel_style(true, 14.0))
	_root.add_child(_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	_panel.add_child(vbox)

	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 8)
	vbox.add_child(header_row)

	_name_lbl = Label.new()
	_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_lbl.add_theme_color_override("font_color", Color(1.0, 0.82, 0.3))
	_name_lbl.add_theme_font_size_override("font_size", 16) # 1x exacto de font3.fnt
	var hf := FalloutTheme.get_header_font()
	if hf != null:
		_name_lbl.add_theme_font_override("font", hf)
	header_row.add_child(_name_lbl)

	var bf := FalloutTheme.get_body_font()

	_barter_btn = Button.new()
	_barter_btn.text = "TRUEQUE"
	_barter_btn.visible = false
	FalloutTheme.style_button(_barter_btn, true)
	if bf != null:
		_barter_btn.add_theme_font_size_override("font_size", 18)
	_barter_btn.pressed.connect(func():
		barter_requested.emit()
	)
	header_row.add_child(_barter_btn)

	_review_btn = Button.new()
	_review_btn.text = "HISTORIAL"
	FalloutTheme.style_button(_review_btn, false)
	if bf != null:
		_review_btn.add_theme_font_size_override("font_size", 18)
	_review_btn.pressed.connect(_toggle_review)
	header_row.add_child(_review_btn)

	_body_lbl = RichTextLabel.new()
	_body_lbl.fit_content = true
	_body_lbl.scroll_active = false
	_body_lbl.custom_minimum_size = Vector2(0, REPLY_MIN_HEIGHT)
	_body_lbl.add_theme_font_size_override("normal_font_size", 18) # 2x exacto de font1.fnt
	if bf != null:
		_body_lbl.add_theme_font_override("normal_font", bf)
	_body_lbl.add_theme_color_override("default_color", Color(0.92, 0.92, 0.88))
	vbox.add_child(_body_lbl)

	_options_box = VBoxContainer.new()
	_options_box.add_theme_constant_override("separation", 4)
	vbox.add_child(_options_box)

	_review_panel = ScrollContainer.new()
	_review_panel.visible = false
	_review_panel.custom_minimum_size = Vector2(0, 140)
	_review_panel.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(_review_panel)

	_review_lbl = RichTextLabel.new()
	_review_lbl.bbcode_enabled = true
	_review_lbl.fit_content = true
	_review_lbl.scroll_active = false
	_review_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_review_lbl.add_theme_font_size_override("normal_font_size", 18)
	if bf != null:
		_review_lbl.add_theme_font_override("normal_font", bf)
	_review_lbl.add_theme_color_override("default_color", Color(0.88, 0.88, 0.82))
	_review_panel.add_child(_review_lbl)
