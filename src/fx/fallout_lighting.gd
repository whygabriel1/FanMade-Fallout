class_name FalloutLighting
extends Node2D
## Iluminación atmosférica estilo Fallout 2 (Templo de las Pruebas):
##   - CanvasModulate en penumbra cálida (legible pero con profundidad real)
##   - Luz radial suave centrada en el jugador (tipo linterna/aura del Morador)
##   - API opcional add_torch(pos) para antorchas o braseros del mapa

@export var ambient_color: Color = Color(0.58, 0.52, 0.45, 1.0)
@export var player_light_color: Color = Color(1.0, 0.84, 0.58, 1.0)
@export var player_light_energy: float = 0.72
@export var player_light_scale: float = 2.6

var _modulate: CanvasModulate = null
var _player_light: PointLight2D = null
var _t: float = 0.0

func _ready() -> void:
	name = "FalloutLighting"
	_modulate = CanvasModulate.new()
	_modulate.name = "AmbientModulate"
	_modulate.color = ambient_color
	add_child(_modulate)

	_player_light = PointLight2D.new()
	_player_light.name = "PlayerLight"
	_player_light.texture = FalloutShadow.get_radial_light_texture()
	_player_light.color = player_light_color
	_player_light.energy = player_light_energy
	_player_light.texture_scale = player_light_scale
	_player_light.blend_mode = Light2D.BLEND_MODE_ADD
	_player_light.range_z_min = -10
	_player_light.range_z_max = 20
	add_child(_player_light)

func _process(delta: float) -> void:
	_t += delta
	var p := GameState.player
	if p != null and is_instance_valid(p) and _player_light != null:
		_player_light.global_position = p.global_position + Vector2(0, -18)
		# Micro-respiración muy sutil para que la penumbra se sienta viva
		_player_light.energy = player_light_energy + sin(_t * 2.2) * 0.03

func add_torch(world_pos: Vector2, energy: float = 0.95, scale_val: float = 1.9) -> PointLight2D:
	var lt := PointLight2D.new()
	lt.texture = FalloutShadow.get_radial_light_texture()
	lt.color = Color(1.0, 0.68, 0.34, 1.0)
	lt.energy = energy
	lt.texture_scale = scale_val
	lt.blend_mode = Light2D.BLEND_MODE_ADD
	lt.global_position = world_pos
	add_child(lt)
	return lt

