class_name InventoryPanel
extends Control

## Panel de inventario de un solo propietario.
## Construye su interfaz completamente en GDScript (sin .tscn).
## Usado tanto por el inventario del jugador como por el del cofre.

signal item_left_clicked(item: ItemData)
signal item_right_clicked(item: ItemData, screen_pos: Vector2)
signal closed

# ─────────────────────────────────────────────────────────
#  Paleta de colores (estilo Fallout 2 modernizado)
# ─────────────────────────────────────────────────────────
const C_BG_DARK    := Color(0.055, 0.075, 0.045)
const C_BG_PANEL   := Color(0.09,  0.12,  0.06)
const C_BORDER     := Color(0.55,  0.44,  0.20)
const C_TEXT       := Color(0.67,  0.86,  0.70)
const C_GOLD       := Color(1.00,  0.84,  0.00)
const C_ROW_A      := Color(0.065, 0.095, 0.050)
const C_ROW_B      := Color(0.085, 0.120, 0.065)
const C_ROW_HOVER  := Color(0.16,  0.26,  0.12)
const C_ROW_SEL    := Color(0.22,  0.36,  0.16)
const C_WEIGHT_OK  := Color(0.28,  0.52,  0.32)
const C_WEIGHT_WARN:= Color(0.75,  0.55,  0.10)
const C_WEIGHT_FULL:= Color(0.80,  0.28,  0.10)
const C_BTN_NORM   := Color(0.16,  0.28,  0.11)
const C_BTN_HOVER  := Color(0.26,  0.44,  0.17)
const C_DISABLED   := Color(0.35,  0.35,  0.30)

# ─────────────────────────────────────────────────────────
#  Estado interno
# ─────────────────────────────────────────────────────────
var _inventory: Inventory         = null
var _stats: CharacterStats        = null   # null en contenedores
var _max_weight: float            = 150.0
var _filter: String               = ""
var _selected_item: ItemData      = null

# Nodos UI
var _title_label: Label
var _weight_bar: ProgressBar
var _weight_label: Label
var _search: LineEdit
var _list_container: VBoxContainer
var _scroll: ScrollContainer
var _slots_panel: VBoxContainer
var _context_menu: PopupMenu

# ─────────────────────────────────────────────────────────
#  Setup
# ─────────────────────────────────────────────────────────

## Llama esto después de instanciar para conectar el inventario.
func setup(inv: Inventory, stats: CharacterStats = null, title: String = "") -> void:
	_inventory = inv
	_stats      = stats
	if stats != null:
		_max_weight = stats.carry_weight
	if not title.is_empty():
		inv.label = title
	_build_ui()
	_connect_signals()
	_refresh()

# ─────────────────────────────────────────────────────────
#  Construcción de la interfaz
# ─────────────────────────────────────────────────────────
func _build_ui() -> void:
	# Panel raíz
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_apply_panel_style(panel, C_BG_DARK, C_BORDER, 2)
	add_child(panel)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 4)
	panel.add_child(root)

	# ── Encabezado ──────────────────────────────────────
	var header := _build_header()
	root.add_child(header)

	# ── Barra de peso ────────────────────────────────────
	var wbar := _build_weight_bar()
	root.add_child(wbar)

	# ── Controles de sort + búsqueda ─────────────────────
	var sort_row := _build_sort_row()
	root.add_child(sort_row)

	# ── Contenido principal: lista + slots ────────────────
	var content := HBoxContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 6)
	root.add_child(content)

	# Scroll con lista
	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical   = Control.SIZE_EXPAND_FILL
	_apply_panel_style_scroll(_scroll)
	content.add_child(_scroll)

	_list_container = VBoxContainer.new()
	_list_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_container.add_theme_constant_override("separation", 1)
	_scroll.add_child(_list_container)

	# Panel de ranuras de equipo (solo jugador)
	if _stats != null:
		var slots := _build_slots_panel()
		content.add_child(slots)

	# ── Menú contextual ──────────────────────────────────
	_context_menu = PopupMenu.new()
	_context_menu.add_item("Usar / Equipar",    0)
	_context_menu.add_item("Inspeccionar",       1)
	_context_menu.add_separator()
	_context_menu.add_item("Soltar",             3)
	_context_menu.id_pressed.connect(_on_context_pressed)
	add_child(_context_menu)

func _build_header() -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)

	var lbl := Label.new()
	_title_label = lbl
	lbl.text = (_inventory.label if _inventory else "INVENTARIO").to_upper()
	lbl.add_theme_color_override("font_color", C_GOLD)
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(lbl)

	# Botón cerrar (solo si es ventana standalone)
	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.flat = true
	close_btn.add_theme_color_override("font_color", C_TEXT)
	close_btn.pressed.connect(func(): closed.emit())
	h.add_child(close_btn)

	var sep := HSeparator.new()
	var vb := VBoxContainer.new()
	vb.add_child(h)
	vb.add_child(sep)
	_style_separator(sep)
	vb.add_theme_constant_override("separation", 2)
	return vb

func _build_weight_bar() -> Control:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)

	var hb := HBoxContainer.new()
	var icon_lbl := Label.new()
	icon_lbl.text = "⚖"
	icon_lbl.add_theme_color_override("font_color", C_TEXT)
	hb.add_child(icon_lbl)

	_weight_bar = ProgressBar.new()
	_weight_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_weight_bar.custom_minimum_size.y = 12
	_weight_bar.show_percentage = false
	_weight_bar.value = 0
	_weight_bar.max_value = 100
	hb.add_child(_weight_bar)

	_weight_label = Label.new()
	_weight_label.text = "0 / 150 lbs"
	_weight_label.add_theme_color_override("font_color", C_TEXT)
	_weight_label.add_theme_font_size_override("font_size", 11)
	hb.add_child(_weight_label)

	vb.add_child(hb)
	return vb

func _build_sort_row() -> Control:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 4)

	# Búsqueda
	_search = LineEdit.new()
	_search.placeholder_text = "🔍 Buscar..."
	_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search.custom_minimum_size.y = 26
	_search.add_theme_color_override("font_color", C_TEXT)
	_search.text_changed.connect(func(t): _filter = t; _refresh())
	hb.add_child(_search)

	# Botones de orden (PackedStringArray evita problemas de inferencia de tipo)
	var sort_labels: PackedStringArray = ["Nombre", "Peso", "Tipo", "Auto"]
	var sort_keys: PackedStringArray   = ["name",   "weight", "type", "auto"]
	for i in range(sort_labels.size()):
		var b := Button.new()
		b.text = sort_labels[i]
		b.custom_minimum_size = Vector2(56, 26)
		_style_button(b)
		var key: String = sort_keys[i]
		b.pressed.connect(func(): _do_sort(key))
		hb.add_child(b)

	return hb

func _build_slots_panel() -> Control:
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 120
	_apply_panel_style(panel, C_BG_PANEL, C_BORDER, 1)

	_slots_panel = VBoxContainer.new()
	_slots_panel.add_theme_constant_override("separation", 8)
	panel.add_child(_slots_panel)

	var header := Label.new()
	header.text = "EQUIPO"
	header.add_theme_color_override("font_color", C_GOLD)
	header.add_theme_font_size_override("font_size", 13)
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_slots_panel.add_child(header)

	var sep := HSeparator.new()
	_style_separator(sep)
	_slots_panel.add_child(sep)

	var slot_labels: PackedStringArray = ["ARMADURA", "ÍTEM 1", "ÍTEM 2"]
	var slot_keys: PackedStringArray   = ["armor",    "item1",  "item2"]
	for i in range(slot_labels.size()):
		_slots_panel.add_child(_build_slot_widget(slot_labels[i], slot_keys[i]))

	# Spacer
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_slots_panel.add_child(spacer)

	return panel

func _build_slot_widget(slot_label: String, slot_key: String) -> Control:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)

	var lbl := Label.new()
	lbl.text = slot_label
	lbl.add_theme_color_override("font_color", C_TEXT)
	lbl.add_theme_font_size_override("font_size", 10)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(lbl)

	var slot_box := PanelContainer.new()
	slot_box.name = "slot_" + slot_key
	# Armadura necesita más altura para mostrar nombre + stats
	slot_box.custom_minimum_size = Vector2(100, 68 if slot_key == "armor" else 52)
	slot_box.mouse_filter = Control.MOUSE_FILTER_STOP
	_apply_panel_style(slot_box, C_BG_PANEL, C_BORDER, 1)

	var inner := VBoxContainer.new()
	inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inner.alignment = BoxContainer.ALIGNMENT_CENTER
	inner.add_theme_constant_override("separation", 2)
	slot_box.add_child(inner)

	var slot_lbl := Label.new()
	slot_lbl.name = "SlotLabel"
	slot_lbl.text = "—"
	slot_lbl.add_theme_color_override("font_color", C_DISABLED)
	slot_lbl.add_theme_font_size_override("font_size", 10)
	slot_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	slot_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	inner.add_child(slot_lbl)

	# Stats secundarias (solo visible en slot de armadura)
	if slot_key == "armor":
		var stats_lbl := Label.new()
		stats_lbl.name = "StatsLabel"
		stats_lbl.text = ""
		stats_lbl.visible = false
		stats_lbl.add_theme_color_override("font_color", C_GOLD)
		stats_lbl.add_theme_font_size_override("font_size", 9)
		stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		inner.add_child(stats_lbl)

	# Clic derecho en slot = desequipar
	slot_box.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed:
			if event.button_index == MOUSE_BUTTON_RIGHT:
				_inventory.unequip_slot(slot_key)
				_refresh()
	)

	vb.add_child(slot_box)
	return vb

# ─────────────────────────────────────────────────────────
#  Señales
# ─────────────────────────────────────────────────────────
func _connect_signals() -> void:
	if _inventory:
		if not _inventory.inventory_changed.is_connected(_refresh):
			_inventory.inventory_changed.connect(_refresh)

# ─────────────────────────────────────────────────────────
#  Actualizar lista
# ─────────────────────────────────────────────────────────
func _refresh() -> void:
	if _inventory == null:
		return

	# Actualizar barra de peso
	if _stats != null:
		_max_weight = _stats.carry_weight
	var w    := _inventory.get_total_weight()
	var pct  := (w / _max_weight) * 100.0 if _max_weight > 0 else 0.0
	_weight_bar.value = pct
	_weight_label.text = "%.1f / %.0f lbs" % [w, _max_weight]

	# Color de la barra
	var bar_color: Color
	if pct >= 100.0: bar_color = C_WEIGHT_FULL
	elif pct >= 75.0: bar_color = C_WEIGHT_WARN
	else: bar_color = C_WEIGHT_OK
	var fill_style               := StyleBoxFlat.new()
	fill_style.bg_color          = bar_color
	_weight_bar.add_theme_stylebox_override("fill", fill_style)

	# Actualizar ranuras si existen
	if _stats != null:
		_update_slots()

	# Reconstruir lista de ítems
	for child in _list_container.get_children():
		child.queue_free()

	var display_items: Array[ItemData] = []
	for item in _inventory.items:
		if _filter.is_empty() or item.display_name.to_lower().contains(_filter.to_lower()):
			display_items.append(item)

	if display_items.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "(sin ítems)" if _filter.is_empty() else "(sin resultados)"
		empty_lbl.add_theme_color_override("font_color", C_DISABLED)
		empty_lbl.add_theme_font_size_override("font_size", 12)
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_list_container.add_child(empty_lbl)
		return

	var use_alt := false
	for item in display_items:
		var row := _build_item_row(item, use_alt)
		_list_container.add_child(row)
		use_alt = !use_alt

func _update_slots() -> void:
	for slot_key in ["armor", "item1", "item2"]:
		var slot_box := _slots_panel.find_child("slot_" + slot_key, true, false)
		if slot_box == null:
			continue
		var slot_lbl   := slot_box.find_child("SlotLabel",  true, false) as Label
		var stats_lbl  := slot_box.find_child("StatsLabel", true, false) as Label
		var item: ItemData = null
		match slot_key:
			"armor":  item = _inventory.slot_armor
			"item1":  item = _inventory.slot_item1
			"item2":  item = _inventory.slot_item2

		if item != null:
			if slot_lbl:
				slot_lbl.text = item.display_name
				slot_lbl.add_theme_color_override("font_color", C_TEXT)
			# Mostrar DT y DR si es armadura
			if stats_lbl != null and slot_key == "armor":
				stats_lbl.text    = "DT %d  │  DR %d%%" % [item.armor_dt, int(item.armor_dr * 100)]
				stats_lbl.visible = true
				stats_lbl.add_theme_color_override("font_color",
					C_WEIGHT_OK if item.armor_dt > 0 or item.armor_dr > 0 else C_DISABLED)
		else:
			if slot_lbl:
				slot_lbl.text = "—"
				slot_lbl.add_theme_color_override("font_color", C_DISABLED)
			if stats_lbl != null:
				stats_lbl.visible = false

# ─────────────────────────────────────────────────────────
#  Fila de ítem
# ─────────────────────────────────────────────────────────
func _build_item_row(item: ItemData, alternate: bool) -> Control:
	var row := PanelContainer.new()
	row.custom_minimum_size.y = 34
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	_apply_panel_style(row, C_ROW_A if alternate else C_ROW_B, Color.TRANSPARENT, 0)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	row.add_child(hb)

	# Ícono real de Fallout 2 (si existe)
	if item.icon != null:
		var icon_rect := TextureRect.new()
		icon_rect.texture = item.icon
		icon_rect.custom_minimum_size = Vector2(36, 28)
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(icon_rect)

	# Tipo tag
	var type_tag := Label.new()
	type_tag.text = _type_short(item.item_type)
	type_tag.custom_minimum_size.x = 20
	type_tag.add_theme_color_override("font_color", _type_color(item.item_type))
	type_tag.add_theme_font_size_override("font_size", 9)
	type_tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hb.add_child(type_tag)

	# Nombre
	var name_lbl := Label.new()
	var qty_str := (" ×%d" % item.stack_size) if item.max_stack > 1 else ""
	name_lbl.text = item.display_name + qty_str
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.add_theme_color_override("font_color", C_TEXT)
	name_lbl.add_theme_font_size_override("font_size", 13)
	name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hb.add_child(name_lbl)

	# Peso
	var w_lbl := Label.new()
	w_lbl.text = "%.1f lb" % item.get_total_weight()
	w_lbl.custom_minimum_size.x = 52
	w_lbl.add_theme_color_override("font_color", C_DISABLED)
	w_lbl.add_theme_font_size_override("font_size", 11)
	w_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	w_lbl.vertical_alignment   = VERTICAL_ALIGNMENT_CENTER
	hb.add_child(w_lbl)

	# Eventos de mouse
	row.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed:
			match event.button_index:
				MOUSE_BUTTON_LEFT:
					_select_item(item, row)
					item_left_clicked.emit(item)
				MOUSE_BUTTON_RIGHT:
					_select_item(item, row)
					item_right_clicked.emit(item, get_global_mouse_position())
					_show_context_menu(item, get_global_mouse_position())
		elif event is InputEventMouseMotion:
			_apply_panel_style(row, C_ROW_HOVER, Color.TRANSPARENT, 0)
	)
	row.mouse_exited.connect(func():
		if _selected_item != item:
			_apply_panel_style(row, C_ROW_A if alternate else C_ROW_B, Color.TRANSPARENT, 0)
	)

	return row

func _select_item(item: ItemData, row: PanelContainer) -> void:
	_selected_item = item

func _show_context_menu(item: ItemData, pos: Vector2) -> void:
	_context_menu.position = Vector2i(pos)
	_context_menu.popup()

func _on_context_pressed(id: int) -> void:
	if _selected_item == null or _inventory == null:
		return
	match id:
		0: # Usar / Equipar
			_use_item(_selected_item)
		1: # Inspeccionar
			_inspect_item(_selected_item)
		3: # Soltar
			_inventory.remove_item(_selected_item)
			_selected_item = null

func _use_item(item: ItemData) -> void:
	match item.item_type:
		ItemData.Type.CONSUMABLE:
			if _stats != null and item.heal_hp > 0:
				_stats.heal(item.heal_hp)
				_inventory.remove_item(item, 1)
		ItemData.Type.ARMOR, ItemData.Type.WEAPON:
			if _stats != null:
				_inventory.equip(item)
		_:
			pass

func _inspect_item(item: ItemData) -> void:
	# TODO: abrir panel de detalle
	print("Inspeccionar: %s — %s" % [item.display_name, item.description])

# ─────────────────────────────────────────────────────────
#  Ordenamiento
# ─────────────────────────────────────────────────────────
func _do_sort(key: String) -> void:
	if _inventory == null: return
	match key:
		"name":   _inventory.sort_by_name()
		"weight": _inventory.sort_by_weight()
		"type":   _inventory.sort_by_type()
		"auto":   _inventory.auto_sort()

# ─────────────────────────────────────────────────────────
#  Helpers visuales
# ─────────────────────────────────────────────────────────
func _apply_panel_style(c: Control, bg: Color, border: Color, border_w: int) -> void:
	var s               := StyleBoxFlat.new()
	s.bg_color          = bg
	s.border_color      = border
	s.set_border_width_all(border_w)
	s.set_corner_radius_all(3)
	s.content_margin_left   = 8
	s.content_margin_right  = 8
	s.content_margin_top    = 4
	s.content_margin_bottom = 4
	c.add_theme_stylebox_override("panel", s)

func _apply_panel_style_scroll(c: ScrollContainer) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = C_BG_PANEL
	s.border_color = C_BORDER
	s.set_border_width_all(1)
	s.set_corner_radius_all(3)
	c.add_theme_stylebox_override("panel", s)

func _style_button(b: Button) -> void:
	var norm := StyleBoxFlat.new()
	norm.bg_color = C_BTN_NORM
	norm.border_color = C_BORDER
	norm.set_border_width_all(1)
	norm.set_corner_radius_all(3)
	norm.content_margin_left  = 4
	norm.content_margin_right = 4

	var hover := StyleBoxFlat.new()
	hover.bg_color = C_BTN_HOVER
	hover.border_color = C_GOLD
	hover.set_border_width_all(1)
	hover.set_corner_radius_all(3)
	hover.content_margin_left  = 4
	hover.content_margin_right = 4

	b.add_theme_stylebox_override("normal", norm)
	b.add_theme_stylebox_override("hover",  hover)
	b.add_theme_stylebox_override("pressed", hover)
	b.add_theme_color_override("font_color", C_TEXT)
	b.add_theme_font_size_override("font_size", 11)

func _style_separator(sep: HSeparator) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = C_BORDER
	s.content_margin_top    = 1
	s.content_margin_bottom = 1
	sep.add_theme_stylebox_override("separator", s)

func _type_short(t: ItemData.Type) -> String:
	match t:
		ItemData.Type.WEAPON:     return "ARm"
		ItemData.Type.ARMOR:      return "ARM"
		ItemData.Type.CONSUMABLE: return "CON"
		ItemData.Type.AMMO:       return "MUN"
		ItemData.Type.JUNK:       return "CHA"
		_:                        return "---"

func _type_color(t: ItemData.Type) -> Color:
	match t:
		ItemData.Type.WEAPON:     return Color(0.9, 0.5, 0.3)
		ItemData.Type.ARMOR:      return Color(0.5, 0.7, 1.0)
		ItemData.Type.CONSUMABLE: return Color(0.5, 1.0, 0.6)
		ItemData.Type.AMMO:       return Color(1.0, 0.9, 0.4)
		_:                        return C_DISABLED
