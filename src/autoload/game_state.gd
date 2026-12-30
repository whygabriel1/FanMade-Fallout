extends Node
## Estado global mínimo del juego (sin lógica pesada de escenas).
## Evita buscar nodos por nombre ("CharacterBody2D") desde HUDs o interactuables.

var player: Node2D = null
var active_vehicle: Node2D = null
var is_in_vehicle: bool = false
var is_paused: bool = false
var is_inventory_open: bool = false
var is_dialogue_open: bool = false
var is_char_creation_open: bool = false
var has_created_character: bool = false
var pending_character_profile: Dictionary = {}
var quest_flags: Dictionary = {}

func register_player(node: Node2D) -> void:
	player = node
	EventBus.player_registered.emit(node)

func unregister_player(node: Node2D) -> void:
	if player == node:
		player = null

func enter_vehicle(vehicle: Node2D) -> void:
	active_vehicle = vehicle
	is_in_vehicle = true
	EventBus.vehicle_entered.emit(vehicle)

func exit_vehicle() -> void:
	var prev := active_vehicle
	active_vehicle = null
	is_in_vehicle = false
	if prev != null:
		EventBus.vehicle_exited.emit(prev)

func set_quest_flag(flag_name: String, value: Variant) -> void:
	quest_flags[flag_name] = value

func get_quest_flag(flag_name: String, default_value: Variant = null) -> Variant:
	return quest_flags.get(flag_name, default_value)

func reset_session() -> void:
	active_vehicle = null
	is_in_vehicle = false
	is_paused = false
	is_inventory_open = false
	is_dialogue_open = false
	quest_flags.clear()

