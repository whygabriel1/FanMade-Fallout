extends StaticBody2D

## Cofre interactuable.
## - Extiende StaticBody2D → el jugador NO puede atravesarlo (colisión real).
## - Se integra con el sistema _perform_interact de character.gd:
##     is_click_inside(pos) + interact_from_player() para tecla E.
## - También soporta clic derecho directo sobre el sprite.

signal opened(chest)
signal looted(chest)

# ─────────────────────────────────────────────────────────
#  Config pública (Inspector)
# ─────────────────────────────────────────────────────────
@export var chest_label: String    = "Cofre"
@export var interact_radius: float = 90.0   ## px — distancia máxima para abrir
@export var open_once: bool        = false  ## true = solo se puede saquear 1 vez
## Tabla de loot asignable desde el Inspector (archivo .tres).
## Si se deja vacío, se usa el loot hardcodeado en _setup_default_loot.
@export var loot_table: LootTable  = null

# ─────────────────────────────────────────────────────────
#  Estado interno
# ─────────────────────────────────────────────────────────
var inventory: Inventory      = null
var _is_open: bool            = false
var _was_looted: bool         = false
var _player: Node2D           = null
var _hint_label: Label        = null

# ─────────────────────────────────────────────────────────
#  Inicialización
# ─────────────────────────────────────────────────────────
func _ready() -> void:
	# Poner el cofre en Capa 1 (muros) para que el jugador choque con él
	set_collision_layer_value(1, true)
	set_collision_mask_value(1, false)

	inventory       = Inventory.new()
	inventory.label = chest_label
	_setup_default_loot()
	_build_hint_label()
	add_to_group("interactable")

func _setup_default_loot() -> void:
	# Si hay una LootTable asignada en el Inspector, usarla.
	if loot_table != null:
		for item in loot_table.generate():
			inventory.add_item(item)
		return
	# Fallback: loot hardcodeado (se usará si no hay .tres asignado)
	inventory.add_item(ItemData.make_10mm_pistol())
	inventory.add_item(ItemData.make_10mm_smg())
	inventory.add_item(ItemData.make_stimpak(2))
	inventory.add_item(ItemData.make_ammo_10mm(100))
	inventory.add_item(ItemData.make_caps(75))
	inventory.add_item(ItemData.make_leather_armor())

func _build_hint_label() -> void:
	_hint_label                   = Label.new()
	_hint_label.text              = "[E] Abrir cofre"
	_hint_label.position          = Vector2(-40, -42)
	_hint_label.visible           = false
	_hint_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	_hint_label.add_theme_font_size_override("font_size", 12)
	add_child(_hint_label)

# ─────────────────────────────────────────────────────────
#  Loop principal — hint label y clic derecho
# ─────────────────────────────────────────────────────────
func _process(_delta: float) -> void:
	_find_player()
	if _player == null:
		_hint_label.visible = false
		return

	var in_range := global_position.distance_to(_player.global_position) <= interact_radius
	_hint_label.visible = in_range and not _is_open and not _was_looted

func _input(event: InputEvent) -> void:
	if _was_looted or _is_open:
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			var local_pos := to_local(get_global_mouse_position())
			var sprite    := get_node_or_null("Sprite2D") as Sprite2D
			if sprite == null or sprite.texture == null:
				return
			var half_size := sprite.texture.get_size() * sprite.scale / 2.0
			var tex_rect  := Rect2(-half_size, sprite.texture.get_size() * sprite.scale)
			if tex_rect.has_point(local_pos):
				_find_player()
				if _player != null and global_position.distance_to(_player.global_position) <= interact_radius:
					_try_open()
					get_viewport().set_input_as_handled()

func _find_player() -> void:
	if is_instance_valid(_player):
		return
	var group := get_tree().get_nodes_in_group("player")
	if group.size() > 0:
		_player = group[0] as Node2D

# ─────────────────────────────────────────────────────────
#  API del sistema _perform_interact de character.gd
# ─────────────────────────────────────────────────────────

## Devuelve true si el jugador está lo suficientemente cerca
## (el parámetro mouse_pos se ignora — usamos distancia al jugador).
func is_click_inside(_mouse_pos: Vector2) -> bool:
	_find_player()
	if _player == null:
		return false
	return global_position.distance_to(_player.global_position) <= interact_radius

## Llamado por character.gd cuando el jugador presiona E cerca del cofre.
func interact_from_player() -> void:
	_try_open()

# ─────────────────────────────────────────────────────────
#  Abrir ventana de loot
# ─────────────────────────────────────────────────────────
func _try_open() -> void:
	if _is_open:
		return
	if open_once and _was_looted:
		return

	_is_open = true
	AudioManager.play_sfx("chest_open", -2.0, 0.03)
	opened.emit(self)

	_find_player()
	var player_inv: Inventory        = _player.get("inventory")
	var player_stats: CharacterStats = _player.get("stats")
	if player_inv == null:
		push_warning("Chest: el jugador no tiene variable 'inventory'")
		_is_open = false
		return

	# Usar CanvasLayer para que el LootWindow quede encima del mundo 2D
	var layer        := CanvasLayer.new()
	layer.layer      = 10
	get_tree().current_scene.add_child(layer)

	var window := LootWindow.new()
	layer.add_child(window)
	window.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	window.setup(player_inv, player_stats, inventory, chest_label)
	window.closed.connect(func():
		_on_window_closed()
		layer.queue_free()
	)
	_hint_label.visible = false

func _on_window_closed() -> void:
	_is_open = false
	if open_once:
		_was_looted = true
	if inventory.is_empty():
		looted.emit(self)
		_hint_label.text = "(vacío)"
