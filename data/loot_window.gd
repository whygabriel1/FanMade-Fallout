class_name LootWindow
extends Control
## Ventana de saqueo (cofres y cadáveres) montada sobre lootbox_modern_hd.png (1080x680).
## Mantiene la misma API pública: setup(player_inv, player_stats, container_inv, title) y signal closed.

signal closed

const FRAME_PATH := "res://data/ui/frames/lootbox_modern_hd.png"
const BASE_W := 1080.0
const BASE_H := 680.0

var _player_inv: Inventory = null
var _player_stats: CharacterStats = null
var _container_inv: Inventory = null
var _title_text: String = "SAQUEO"

var _board: Control
var _title_lbl: Label
var _weight_lbl: Label
var _left_vbox: VBoxContainer
var _right_vbox: VBoxContainer

func setup(
	player_inv: Inventory,
	player_stats: CharacterStats,
	container_inv: Inventory,
	container_label: String = "SAQUEO"
) -> void:
	_player_inv = player_inv
	_player_stats = player_stats
	_container_inv = container_inv
	_title_text = container_label.to_upper()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	if _player_inv and not _player_inv.inventory_changed.is_connected(_refresh):
		_player_inv.inventory_changed.connect(_refresh)
	if _container_inv and not _container_inv.inventory_changed.is_connected(_refresh):
		_container_inv.inventory_changed.connect(_refresh)
	_refresh()

func _exit_tree() -> void:
	if _player_inv and _player_inv.inventory_changed.is_connected(_refresh):
		_player_inv.inventory_changed.disconnect(_refresh)
	if _container_inv and _container_inv.inventory_changed.is_connected(_refresh):
		_container_inv.inventory_changed.disconnect(_refresh)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE or event.keycode == KEY_E:
			get_viewport().set_input_as_handled()
			_close()

func _close() -> void:
	closed.emit()
	queue_free()

func _resized_board() -> void:
	if _board == null:
		return
	var vp := size
	if vp.x <= 0 or vp.y <= 0:
		return
	var s := minf((vp.x * 0.72) / BASE_W, (vp.y * 0.72) / BASE_H)
	_board.scale = Vector2(s, s)
	_board.position = Vector2(
		(vp.x - BASE_W * s) * 0.5,
		(vp.y - BASE_H * s) * 0.5 - 24.0
	)

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_resized_board()

func _build_ui() -> void:
	var overlay := ColorRect.new()
	overlay.color = Color(0.0, 0.0, 0.0, 0.58)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay)

	_board = Control.new()
	_board.size = Vector2(BASE_W, BASE_H)
	var bf := FalloutTheme.get_body_font()
	if bf != null:
		var th := Theme.new()
		th.default_font = bf
		th.default_font_size = 18
		_board.theme = th
	add_child(_board)

	var bg := TextureRect.new()
	bg.size = Vector2(BASE_W, BASE_H)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(FRAME_PATH):
		bg.texture = load(FRAME_PATH) as Texture2D
	_board.add_child(bg)

	# Barra superior: título contenedor + peso del Morador
	var top_hb := HBoxContainer.new()
	top_hb.position = Vector2(58, 38)
	top_hb.size = Vector2(964, 42)
	_board.add_child(top_hb)

	_title_lbl = Label.new()
	_title_lbl.text = _title_text
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 18)
	_title_lbl.add_theme_color_override("font_color", FalloutTheme.COL_AMBER)
	var hf := FalloutTheme.get_header_font()
	if hf != null:
		_title_lbl.add_theme_font_override("font", hf)
	top_hb.add_child(_title_lbl)

	_weight_lbl = Label.new()
	_weight_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_weight_lbl.add_theme_font_size_override("font_size", 16)
	_weight_lbl.add_theme_color_override("font_color", FalloutTheme.COL_CRT_GREEN)
	top_hb.add_child(_weight_lbl)

	# Lista izquierda (MORADOR)
	var left_scroll := ScrollContainer.new()
	left_scroll.position = Vector2(54, 142)
	left_scroll.size = Vector2(412, 426)
	left_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_board.add_child(left_scroll)
	_left_vbox = VBoxContainer.new()
	_left_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_left_vbox.add_theme_constant_override("separation", 4)
	left_scroll.add_child(_left_vbox)

	# Lista derecha (SAQUEO)
	var right_scroll := ScrollContainer.new()
	right_scroll.position = Vector2(614, 142)
	right_scroll.size = Vector2(412, 426)
	right_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_board.add_child(right_scroll)
	_right_vbox = VBoxContainer.new()
	_right_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right_vbox.add_theme_constant_override("separation", 4)
	right_scroll.add_child(_right_vbox)

	# Botón central TOMAR TODO
	var take_all := Button.new()
	take_all.text = "<<\nTODO"
	take_all.position = Vector2(500, 292)
	take_all.size = Vector2(80, 118)
	take_all.add_theme_font_size_override("font_size", 16)
	FalloutTheme.style_button(take_all, true)
	take_all.pressed.connect(func():
		if _container_inv and _player_inv:
			_container_inv.transfer_all_to(_player_inv)
			_refresh()
	)
	_board.add_child(take_all)

	# Área clicable sobre el botón rojo 3D LISTO
	var close_btn := Button.new()
	close_btn.position = Vector2(886, 594)
	close_btn.size = Vector2(146, 60)
	close_btn.flat = true
	close_btn.tooltip_text = "Cerrar (Esc / E)"
	close_btn.pressed.connect(_close)
	_board.add_child(close_btn)

	call_deferred("_resized_board")

func _refresh() -> void:
	if _player_inv == null or _container_inv == null:
		return
	var cur_w := _player_inv.get_total_weight()
	var max_w := _player_stats.carry_weight if _player_stats != null else 150.0
	_weight_lbl.text = "PESO: %.1f / %.0f lb" % [cur_w, max_w]

	for c in _left_vbox.get_children(): c.queue_free()
	for c in _right_vbox.get_children(): c.queue_free()

	if _player_inv.items.is_empty():
		var e := Label.new()
		e.text = "(vacío)"
		e.add_theme_color_override("font_color", Color(0.55, 0.58, 0.50))
		_left_vbox.add_child(e)
	else:
		for it in _player_inv.items:
			_left_vbox.add_child(_make_row(it, true))

	if _container_inv.items.is_empty():
		var e := Label.new()
		e.text = "(vacío)"
		e.add_theme_color_override("font_color", Color(0.55, 0.58, 0.50))
		_right_vbox.add_child(e)
	else:
		for it in _container_inv.items:
			_right_vbox.add_child(_make_row(it, false))

func _make_row(item: ItemData, is_player_side: bool) -> Control:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(0, 44)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.08, 0.06, 0.72)
	sb.border_color = Color(0.24, 0.28, 0.20, 0.65)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	btn.add_theme_stylebox_override("normal", sb)
	var hov := sb.duplicate() as StyleBoxFlat
	hov.bg_color = Color(0.14, 0.22, 0.12, 0.92)
	hov.border_color = FalloutTheme.COL_AMBER
	btn.add_theme_stylebox_override("hover", hov)

	var hb := HBoxContainer.new()
	hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hb.offset_left = 8
	hb.offset_right = -10
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_theme_constant_override("separation", 8)
	btn.add_child(hb)

	if item.icon != null:
		var ic := TextureRect.new()
		ic.texture = item.icon
		ic.custom_minimum_size = Vector2(40, 32)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(ic)

	var nm := Label.new()
	var qty := (" ×%d" % item.stack_size) if item.max_stack > 1 else ""
	nm.text = item.display_name + qty
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nm.add_theme_color_override("font_color", FalloutTheme.COL_TEXT)
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(nm)

	var wl := Label.new()
	wl.text = "%.1f lb" % item.get_total_weight()
	wl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	wl.add_theme_color_override("font_color", Color(0.65, 0.70, 0.58))
	wl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(wl)

	btn.pressed.connect(func():
		if is_player_side:
			_player_inv.transfer_to(_container_inv, item, item.stack_size)
		else:
			_container_inv.transfer_to(_player_inv, item, item.stack_size)
		_refresh()
	)
	return btn
