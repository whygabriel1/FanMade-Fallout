class_name InventoryWindowHD
extends Control
## Inventario panorámico HD montado sobre invbox_modern_hd.png (1280x760).
## Incluye pestañas de filtro, vista previa del Morador, bahías de equipo
## con íconos reales de Fallout 2, monitor de detalles/stats y botón LISTO.

signal closed()

const FRAME_PATH := "res://data/ui/frames/invbox_modern_hd.png"
const PREVIEW_PATH := "res://data/character_vault1/down_right.png"
const BASE_W := 1280.0
const BASE_H := 760.0

enum Filter {ALL, WEAPON, ARMOR, CONSUMABLE, AMMO, MISC}

const FILTER_TABS := [
	{"id": Filter.ALL, "label": "TODO"},
	{"id": Filter.WEAPON, "label": "ARMAS"},
	{"id": Filter.ARMOR, "label": "ARMADURA"},
	{"id": Filter.CONSUMABLE, "label": "CONSUM."},
	{"id": Filter.AMMO, "label": "MUNICIÓN"},
	{"id": Filter.MISC, "label": "MISC"},
]

var _inventory: Inventory = null
var _stats: CharacterStats = null
var _filter: Filter = Filter.ALL
var _selected_item: ItemData = null

var _board: Control
var _list_vbox: VBoxContainer
var _filter_buttons: Dictionary = {}
var _weight_lbl: Label
var _caps_lbl: Label
var _detail_vbox: VBoxContainer
var _slot_btns: Dictionary = {}

func setup(inv: Inventory, stats: CharacterStats) -> void:
	_inventory = inv
	_stats = stats
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	if _inventory != null and not _inventory.inventory_changed.is_connected(_refresh):
		_inventory.inventory_changed.connect(_refresh)
	_refresh()

func _exit_tree() -> void:
	if _inventory != null and _inventory.inventory_changed.is_connected(_refresh):
		_inventory.inventory_changed.disconnect(_refresh)

func _resized_board() -> void:
	if _board == null:
		return
	var vp := size
	if vp.x <= 0 or vp.y <= 0:
		return
	# Proporción compacta estilo fallout2-ce (~68% de la ventana, despejando el HUD inferior)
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
	_board = Control.new()
	_board.size = Vector2(BASE_W, BASE_H)
	var bf := FalloutTheme.get_body_font()
	if bf != null:
		var th := Theme.new()
		th.default_font = bf
		th.default_font_size = 18
		_board.theme = th
	add_child(_board)

	# Fondo 3D prerenderizado de Blender
	var bg := TextureRect.new()
	bg.size = Vector2(BASE_W, BASE_H)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(FRAME_PATH):
		bg.texture = load(FRAME_PATH) as Texture2D
	_board.add_child(bg)

	# 1. Barra superior de filtros + peso/caps (x=54..1226, y=42..88)
	var filter_hbox := HBoxContainer.new()
	filter_hbox.position = Vector2(62, 46)
	filter_hbox.size = Vector2(1156, 38)
	filter_hbox.add_theme_constant_override("separation", 8)
	_board.add_child(filter_hbox)

	for tab in FILTER_TABS:
		var fid: Filter = tab["id"]
		var btn := Button.new()
		btn.text = String(tab["label"])
		btn.custom_minimum_size = Vector2(108, 34)
		btn.add_theme_font_size_override("font_size", 18) # 2x exacto de font1.fnt
		btn.pressed.connect(func():
			_filter = fid
			_refresh()
		)
		filter_hbox.add_child(btn)
		_filter_buttons[fid] = btn

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filter_hbox.add_child(spacer)

	_caps_lbl = Label.new()
	_caps_lbl.add_theme_font_size_override("font_size", 18)
	_caps_lbl.add_theme_color_override("font_color", FalloutTheme.COL_AMBER)
	_caps_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	filter_hbox.add_child(_caps_lbl)

	var sep := Label.new()
	sep.text = "  |  "
	sep.add_theme_color_override("font_color", Color(0.5, 0.45, 0.3))
	filter_hbox.add_child(sep)

	_weight_lbl = Label.new()
	_weight_lbl.add_theme_font_size_override("font_size", 18)
	_weight_lbl.add_theme_color_override("font_color", FalloutTheme.COL_CRT_GREEN)
	_weight_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	filter_hbox.add_child(_weight_lbl)

	# 2. Lista de inventario izquierda (x=58..574, y=150..696)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(58, 152)
	scroll.size = Vector2(516, 542)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_board.add_child(scroll)

	_list_vbox = VBoxContainer.new()
	_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_vbox.add_theme_constant_override("separation", 4)
	scroll.add_child(_list_vbox)

	# 3. Vista previa del Morador (x=626..874, y=148..336)
	var prev := TextureRect.new()
	prev.position = Vector2(628, 158)
	prev.size = Vector2(244, 168)
	prev.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	prev.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	prev.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	prev.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(PREVIEW_PATH):
		var raw_tex := load(PREVIEW_PATH) as Texture2D
		if raw_tex != null:
			# Recorta los márgenes transparentes de down_right.png (128x128 -> bbox 50,64..78,128)
			# para centrar y escalar correctamente al personaje sin modificar el archivo original.
			var atlas := AtlasTexture.new()
			atlas.atlas = raw_tex
			atlas.region = Rect2(46, 60, 36, 68)
			prev.texture = atlas
	_board.add_child(prev)

	# 4. 3 bahías de equipo (ARMADURA, ARMA 1, ARMA 2)
	for slot_def in [
		{"key": "armor", "rect": Rect2(624, 398, 252, 70)},
		{"key": "item1", "rect": Rect2(624, 518, 252, 70)},
		{"key": "item2", "rect": Rect2(624, 636, 252, 66)},
	]:
		var skey: String = slot_def["key"]
		var r: Rect2 = slot_def["rect"]
		var sbtn := Button.new()
		sbtn.position = r.position
		sbtn.size = r.size
		sbtn.flat = true
		sbtn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		sbtn.add_theme_font_size_override("font_size", 18)
		sbtn.add_theme_color_override("font_color", FalloutTheme.COL_TEXT)
		sbtn.add_theme_color_override("font_hover_color", FalloutTheme.COL_AMBER)
		sbtn.pressed.connect(func():
			if _inventory != null:
				_inventory.unequip_slot(skey)
				_refresh()
		)
		_board.add_child(sbtn)
		_slot_btns[skey] = sbtn

	# 5. Monitor derecho: Detalles / Stats (x=926..1222, y=152..584)
	# Perímetro visible + ScrollContainer para evitar cualquier desbordamiento de texto.
	var detail_frame := PanelContainer.new()
	detail_frame.position = Vector2(930, 156)
	detail_frame.size = Vector2(288, 424)
	detail_frame.clip_contents = true
	var detail_sb := StyleBoxFlat.new()
	detail_sb.bg_color = Color(0.0, 0.02, 0.0, 0.15)
	detail_sb.border_color = Color(0.32, 0.96, 0.34, 0.32)
	for side in [SIDE_TOP, SIDE_BOTTOM, SIDE_LEFT, SIDE_RIGHT]:
		detail_sb.set_border_width(side, 1)
	detail_sb.set_corner_radius_all(2)
	detail_sb.content_margin_left = 10
	detail_sb.content_margin_right = 10
	detail_sb.content_margin_top = 8
	detail_sb.content_margin_bottom = 8
	detail_frame.add_theme_stylebox_override("panel", detail_sb)
	_board.add_child(detail_frame)

	var detail_scroll := ScrollContainer.new()
	detail_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	detail_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	detail_frame.add_child(detail_scroll)

	_detail_vbox = VBoxContainer.new()
	_detail_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_vbox.add_theme_constant_override("separation", 5)
	detail_scroll.add_child(_detail_vbox)

	# 6. Área clicable sobre el botón rojo 3D LISTO
	var close_btn := Button.new()
	close_btn.position = Vector2(1078, 636)
	close_btn.size = Vector2(150, 62)
	close_btn.flat = true
	close_btn.tooltip_text = "Cerrar inventario (Esc / I)"
	close_btn.pressed.connect(func(): closed.emit())
	_board.add_child(close_btn)

	call_deferred("_resized_board")

func _refresh() -> void:
	if _inventory == null:
		return

	# Estilo de pestañas activas/inactivas
	for fid in _filter_buttons.keys():
		var b: Button = _filter_buttons[fid]
		FalloutTheme.style_button(b, fid == _filter)

	# Caps & Peso
	var caps := _inventory.count_item("caps")
	_caps_lbl.text = "CAPS: %d" % caps
	var cur_w := _inventory.get_total_weight()
	var max_w := _stats.carry_weight if _stats != null else 150.0
	_weight_lbl.text = "PESO: %.1f / %.0f lb" % [cur_w, max_w]

	# Bahías de equipo
	_update_slot_btn("armor", _inventory.slot_armor, "(sin armadura)")
	_update_slot_btn("item1", _inventory.slot_item1, "(vacío)")
	_update_slot_btn("item2", _inventory.slot_item2, "(vacío)")

	# Lista filtrada
	for c in _list_vbox.get_children():
		c.queue_free()

	var filtered: Array[ItemData] = []
	for item in _inventory.items:
		if _matches_filter(item):
			filtered.append(item)

	if filtered.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "Sin objetos en esta categoría."
		empty_lbl.add_theme_color_override("font_color", Color(0.55, 0.58, 0.50))
		empty_lbl.add_theme_font_size_override("font_size", 18)
		_list_vbox.add_child(empty_lbl)
	else:
		for item in filtered:
			_list_vbox.add_child(_make_item_row(item))

	_refresh_details()

func _matches_filter(item: ItemData) -> bool:
	match _filter:
		Filter.ALL: return true
		Filter.WEAPON: return item.item_type == ItemData.Type.WEAPON
		Filter.ARMOR: return item.item_type == ItemData.Type.ARMOR
		Filter.CONSUMABLE: return item.item_type == ItemData.Type.CONSUMABLE
		Filter.AMMO: return item.item_type == ItemData.Type.AMMO
		Filter.MISC: return item.item_type == ItemData.Type.MISC or item.item_type == ItemData.Type.JUNK
	return true

func _make_item_row(item: ItemData) -> Control:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(0, 46)
	var is_sel := item == _selected_item
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.16, 0.24, 0.14, 0.92) if is_sel else Color(0.06, 0.08, 0.06, 0.72)
	sb.border_color = FalloutTheme.COL_CRT_GREEN if is_sel else Color(0.24, 0.28, 0.20, 0.65)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	btn.add_theme_stylebox_override("normal", sb)
	var hov := sb.duplicate() as StyleBoxFlat
	hov.bg_color = Color(0.14, 0.20, 0.12, 0.92)
	hov.border_color = FalloutTheme.COL_AMBER
	btn.add_theme_stylebox_override("hover", hov)

	var hb := HBoxContainer.new()
	hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hb.offset_left = 8
	hb.offset_right = -10
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_theme_constant_override("separation", 10)
	btn.add_child(hb)

	if item.icon != null:
		var ic := TextureRect.new()
		ic.texture = item.icon
		ic.custom_minimum_size = Vector2(44, 34)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(ic)

	var name_lbl := Label.new()
	var qty := (" ×%d" % item.stack_size) if item.max_stack > 1 else ""
	name_lbl.text = item.display_name + qty
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_lbl.clip_text = true
	name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_lbl.add_theme_font_size_override("font_size", 18)
	name_lbl.add_theme_color_override("font_color", FalloutTheme.COL_CRT_GREEN if is_sel else FalloutTheme.COL_TEXT)
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(name_lbl)

	var w_lbl := Label.new()
	w_lbl.text = "%.1f lb" % item.get_total_weight()
	w_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	w_lbl.add_theme_font_size_override("font_size", 18)
	w_lbl.add_theme_color_override("font_color", Color(0.65, 0.70, 0.58))
	w_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(w_lbl)

	btn.pressed.connect(func():
		_selected_item = item
		_refresh()
	)
	return btn

func _update_slot_btn(key: String, item: ItemData, empty_txt: String) -> void:
	var btn := _slot_btns.get(key) as Button
	if btn == null:
		return
	for c in btn.get_children():
		c.queue_free()
	btn.text = ""
	btn.icon = null
	if item != null:
		btn.tooltip_text = "Clic para desequipar"
		var hb := HBoxContainer.new()
		hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		hb.offset_left = 8
		hb.offset_right = -8
		hb.offset_top = 4
		hb.offset_bottom = -4
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_theme_constant_override("separation", 8)
		btn.add_child(hb)

		if item.icon != null:
			var ic := TextureRect.new()
			ic.texture = item.icon
			ic.custom_minimum_size = Vector2(56, 44)
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hb.add_child(ic)

		var lbl := Label.new()
		lbl.text = item.display_name
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		lbl.add_theme_font_size_override("font_size", 18)
		lbl.add_theme_color_override("font_color", FalloutTheme.COL_TEXT)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(lbl)
	else:
		btn.text = "  " + empty_txt
		btn.tooltip_text = ""

func _refresh_details() -> void:
	for c in _detail_vbox.get_children():
		c.queue_free()

	if _selected_item == null or not _inventory.items.has(_selected_item):
		_selected_item = null
		var hdr := Label.new()
		hdr.text = "ESTADÍSTICAS DEL MORADOR"
		hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hdr.add_theme_font_size_override("font_size", 18) # 2x exacto de font1.fnt (fallout2-ce inventoryRenderSummary usa 101)
		hdr.add_theme_color_override("font_color", FalloutTheme.COL_AMBER)
		_detail_vbox.add_child(hdr)
		if _stats != null:
			var info := Label.new()
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			info.add_theme_font_size_override("font_size", 18)
			info.add_theme_color_override("font_color", FalloutTheme.COL_CRT_GREEN)
			info.text = "HP: %d / %d\nAC: %d  |  DT: %d  |  DR: %d%%\n\nFUE: %d   PER: %d   RES: %d\nCAR: %d   INT: %d   AGI: %d\nSUE: %d\n\nArmas peq.: %d  |  Melé: %d" % [
				_stats.current_hp, _stats.max_hp,
				_stats.armor_class, _stats.damage_threshold, int(_stats.damage_resistance * 100),
				_stats.strength, _stats.perception, _stats.endurance,
				_stats.charisma, _stats.intelligence, _stats.agility,
				_stats.luck,
				_stats.skill_small_guns, _stats.skill_melee
			]
			_detail_vbox.add_child(info)
		return

	var it := _selected_item
	if it.icon != null:
		var big_ic := TextureRect.new()
		big_ic.texture = it.icon
		big_ic.custom_minimum_size = Vector2(110, 64)
		big_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		big_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		big_ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_detail_vbox.add_child(big_ic)

	var nm := Label.new()
	nm.text = it.display_name
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nm.add_theme_font_size_override("font_size", 18) # 2x exacto de font1.fnt (fallout2-ce inventoryRenderSummary usa 101)
	nm.add_theme_color_override("font_color", FalloutTheme.COL_AMBER)
	_detail_vbox.add_child(nm)

	var desc := Label.new()
	desc.text = it.description
	desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 18)
	desc.add_theme_color_override("font_color", FalloutTheme.COL_TEXT)
	_detail_vbox.add_child(desc)

	var stat_txt := "Tipo: %s\nValor: %d Caps\nPeso: %.2f lb" % [it.get_type_label(), it.value, it.weight]
	if it.item_type == ItemData.Type.WEAPON:
		stat_txt += "\nDaño: %d-%d\nAlcance: %.0f px" % [it.damage_min, it.damage_max, it.weapon_range_px]
		if it.is_ranged:
			stat_txt += "\nCargador: %d / %d" % [it.current_clip, it.clip_size]
	elif it.item_type == ItemData.Type.ARMOR:
		stat_txt += "\nDT: %d  |  DR: %d%%" % [it.armor_dt, int(it.armor_dr * 100)]
	elif it.item_type == ItemData.Type.CONSUMABLE and it.heal_hp > 0:
		stat_txt += "\nCura: +%d HP" % it.heal_hp

	var st_lbl := Label.new()
	st_lbl.text = stat_txt
	st_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	st_lbl.add_theme_font_size_override("font_size", 18)
	st_lbl.add_theme_color_override("font_color", FalloutTheme.COL_CRT_GREEN)
	_detail_vbox.add_child(st_lbl)

	if it.item_type == ItemData.Type.WEAPON or it.item_type == ItemData.Type.ARMOR:
		var eq_btn := Button.new()
		eq_btn.text = "EQUIPAR"
		eq_btn.custom_minimum_size = Vector2(0, 34)
		FalloutTheme.style_button(eq_btn, true)
		eq_btn.pressed.connect(func():
			_inventory.equip(it)
			_selected_item = null
			_refresh()
		)
		_detail_vbox.add_child(eq_btn)
	elif it.item_type == ItemData.Type.CONSUMABLE and it.heal_hp > 0:
		var use_btn := Button.new()
		use_btn.text = "USAR (+%d HP)" % it.heal_hp
		use_btn.custom_minimum_size = Vector2(0, 34)
		FalloutTheme.style_button(use_btn, true)
		use_btn.pressed.connect(func():
			if _stats != null:
				_stats.heal(it.heal_hp)
			_inventory.remove_item(it, 1)
			if not _inventory.items.has(it):
				_selected_item = null
			_refresh()
		)
		_detail_vbox.add_child(use_btn)
