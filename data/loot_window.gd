class_name LootWindow
extends Control

## Ventana dual de saqueo: inventario del jugador (izquierda) + contenedor (derecha).
## Se instancia desde chest.gd y se añade a la escena root.

signal closed

const C_BG       := Color(0.04, 0.06, 0.03, 0.95)
const C_BORDER   := Color(0.55, 0.44, 0.20)
const C_GOLD     := Color(1.00, 0.84, 0.00)
const C_TEXT     := Color(0.67, 0.86, 0.70)
const C_BTN_NORM := Color(0.16, 0.28, 0.11)
const C_BTN_HOV  := Color(0.26, 0.44, 0.17)

var _player_inv: Inventory
var _container_inv: Inventory
var _player_stats: CharacterStats

var _panel_player: InventoryPanel
var _panel_container: InventoryPanel

# ─────────────────────────────────────────────────────────
#  Inicialización
# ─────────────────────────────────────────────────────────
func setup(player_inv: Inventory, player_stats: CharacterStats,
		   container_inv: Inventory, container_title: String = "COFRE") -> void:
	_player_inv    = player_inv
	_container_inv = container_inv
	_player_stats  = player_stats
	container_inv.label = container_title
	_build_ui()

func _build_ui() -> void:
	# Fondo semi-transparente que cubre toda la pantalla
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP  # bloquea clics al juego

	# Overlay oscuro
	var overlay := ColorRect.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0, 0, 0, 0.6)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay)

	# Contenedor centrado
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var outer := PanelContainer.new()
	outer.custom_minimum_size = Vector2(960, 560)
	_style_panel(outer)
	center.add_child(outer)

	var vroot := VBoxContainer.new()
	vroot.add_theme_constant_override("separation", 6)
	outer.add_child(vroot)

	# ── Título de la ventana ──────────────────────────────
	vroot.add_child(_build_title_bar())

	# ── Cuerpo: dos paneles + columna central ─────────────
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 8)
	vroot.add_child(body)

	# Panel del jugador
	_panel_player = InventoryPanel.new()
	_panel_player.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panel_player.size_flags_vertical   = Control.SIZE_EXPAND_FILL
	body.add_child(_panel_player)
	_panel_player.setup(_player_inv, _player_stats, "MI INVENTARIO")
	_panel_player.item_left_clicked.connect(_on_player_item_clicked)
	_panel_player.item_right_clicked.connect(_on_player_item_right_clicked)

	# Columna de acciones centrales
	body.add_child(_build_center_column())

	# Panel del contenedor
	_panel_container = InventoryPanel.new()
	_panel_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panel_container.size_flags_vertical   = Control.SIZE_EXPAND_FILL
	body.add_child(_panel_container)
	_panel_container.setup(_container_inv, null, _container_inv.label)
	_panel_container.item_left_clicked.connect(_on_container_item_clicked)
	_panel_container.item_right_clicked.connect(_on_container_item_right_clicked)

	# ── Barra inferior ────────────────────────────────────
	vroot.add_child(_build_footer())

func _build_title_bar() -> Control:
	var hb := HBoxContainer.new()

	var title := Label.new()
	title.text = "⊞  SAQUEAR — " + _container_inv.label.to_upper() + "  ⊞"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment  = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", C_GOLD)
	title.add_theme_font_size_override("font_size", 18)
	hb.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "✕  CERRAR"
	_style_button(close_btn)
	close_btn.pressed.connect(_close)
	hb.add_child(close_btn)

	var vb := VBoxContainer.new()
	vb.add_child(hb)
	var sep := HSeparator.new()
	var s := StyleBoxFlat.new()
	s.bg_color = C_BORDER
	sep.add_theme_stylebox_override("separator", s)
	vb.add_child(sep)
	return vb

func _build_center_column() -> Control:
	var vb := VBoxContainer.new()
	vb.custom_minimum_size.x    = 110
	vb.alignment                = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 12)

	# Botón: tomar todo del cofre
	var take_all := Button.new()
	take_all.text      = "◄ TOMAR\n  TODO"
	take_all.custom_minimum_size = Vector2(100, 50)
	_style_button(take_all)
	take_all.pressed.connect(_take_all)
	vb.add_child(take_all)

	# Botón: dejar todo en el cofre
	var drop_all := Button.new()
	drop_all.text      = "DEJAR\nTODO ►"
	drop_all.custom_minimum_size = Vector2(100, 50)
	_style_button(drop_all)
	drop_all.pressed.connect(_drop_all)
	vb.add_child(drop_all)

	return vb

func _build_footer() -> Control:
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_END

	var done_btn := Button.new()
	done_btn.text = "✔  LISTO"
	done_btn.custom_minimum_size = Vector2(120, 36)
	_style_button(done_btn)
	done_btn.pressed.connect(_close)
	hb.add_child(done_btn)
	return hb

# ─────────────────────────────────────────────────────────
#  Acciones
# ─────────────────────────────────────────────────────────

## Clic izquierdo en ítem del contenedor → pasar al jugador
func _on_container_item_clicked(item: ItemData) -> void:
	_container_inv.transfer_to(_player_inv, item)

## Clic izquierdo en ítem del jugador → pasar al contenedor
func _on_player_item_clicked(item: ItemData) -> void:
	_player_inv.transfer_to(_container_inv, item)

func _on_player_item_right_clicked(_item: ItemData, _pos: Vector2) -> void:
	pass  # context menu ya se muestra en InventoryPanel

func _on_container_item_right_clicked(_item: ItemData, _pos: Vector2) -> void:
	pass

func _take_all() -> void:
	_container_inv.transfer_all_to(_player_inv)

func _drop_all() -> void:
	_player_inv.transfer_all_to(_container_inv)

func _close() -> void:
	closed.emit()
	queue_free()

# ─────────────────────────────────────────────────────────
#  Captura ESC
# ─────────────────────────────────────────────────────────
func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE or event.keycode == KEY_I:
			_close()

# ─────────────────────────────────────────────────────────
#  Estilos
# ─────────────────────────────────────────────────────────
func _style_panel(c: Control) -> void:
	var s               := StyleBoxFlat.new()
	s.bg_color          = C_BG
	s.border_color      = C_BORDER
	s.set_border_width_all(2)
	s.set_corner_radius_all(4)
	s.content_margin_left   = 12
	s.content_margin_right  = 12
	s.content_margin_top    = 10
	s.content_margin_bottom = 10
	c.add_theme_stylebox_override("panel", s)

func _style_button(b: Button) -> void:
	var norm := StyleBoxFlat.new()
	norm.bg_color = C_BTN_NORM
	norm.border_color = C_BORDER
	norm.set_border_width_all(1)
	norm.set_corner_radius_all(3)

	var hov := StyleBoxFlat.new()
	hov.bg_color = C_BTN_HOV
	hov.border_color = C_GOLD
	hov.set_border_width_all(1)
	hov.set_corner_radius_all(3)

	b.add_theme_stylebox_override("normal",  norm)
	b.add_theme_stylebox_override("hover",   hov)
	b.add_theme_stylebox_override("pressed", hov)
	b.add_theme_color_override("font_color", C_TEXT)
	b.add_theme_font_size_override("font_size", 12)
