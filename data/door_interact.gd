extends StaticBody2D

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D

var is_door_opened: bool = false

## Cuántos píxeles mover el nodo al norte para Y-sort.
## Valor grande = puerta detrás de todos los muros.
@export var open_sort_offset: float = 3000.0

# Posición Y mundial del sprite (guardada antes de abrir)
var _sprite_world_y: float = INF
# Posición Y local del nodo cuando está abierta
var _target_node_y: float = INF

func _ready() -> void:
	add_to_group("interactable")
	print("DEBUG: Script de puerta cargado")

func _process(_delta: float) -> void:
	if _sprite_world_y == INF:
		return

	# 1. Mantener el nodo en la Y de Y-sort (muy al norte = detrás de muros)
	position.y = _target_node_y

	# 2. Restaurar el sprite a su posición mundial original usando global_position.
	#    Esto funciona correctamente SIN IMPORTAR la escala del nodo padre,
	#    porque Godot calcula automáticamente la posición local equivalente.
	var g := animated_sprite.global_position
	g.y = _sprite_world_y
	animated_sprite.global_position = g

# Verifica si un click está dentro del área de la puerta
func is_click_inside(click_pos: Vector2) -> bool:
	var collision = get_node_or_null("CollisionPolygon2D")
	if collision:
		var local_pos = collision.to_local(click_pos)
		var polygon = collision.polygon
		if polygon.size() > 0:
			return _point_in_polygon(local_pos, polygon)
	var sprite_rect = Rect2(-50, -50, 100, 100)
	var local_pos = to_local(click_pos)
	return sprite_rect.has_point(local_pos)

func _point_in_polygon(point: Vector2, polygon: PackedVector2Array) -> bool:
	var inside = false
	var j = polygon.size() - 1
	for i in range(polygon.size()):
		if ((polygon[i].y > point.y) != (polygon[j].y > point.y)) and \
		   (point.x < (polygon[j].x - polygon[i].x) * (point.y - polygon[i].y) / (polygon[j].y - polygon[i].y) + polygon[i].x):
			inside = !inside
		j = i
	return inside

# Llamada desde el personaje al interactuar
func interact_from_player() -> void:
	print("DEBUG: interact_from_player() llamado")
	if is_door_opened:
		return

	if not (animated_sprite.sprite_frames and animated_sprite.sprite_frames.has_animation("default")):
		print("DEBUG: Animación 'default' no encontrada")
		return

	# Guardar la Y MUNDIAL del sprite ANTES de cualquier movimiento.
	# Usamos global_position para que sea correcto independientemente de la escala.
	_sprite_world_y  = animated_sprite.global_position.y
	_target_node_y   = position.y - open_sort_offset

	print("DEBUG: sprite world Y guardada = %.1f | target node Y = %.1f" \
		% [_sprite_world_y, _target_node_y])

	# Animación
	animated_sprite.sprite_frames.set_animation_loop("default", false)
	animated_sprite.play("default")

	# Desactivar colisión
	var collision = get_node_or_null("CollisionPolygon2D")
	if collision:
		collision.set_deferred("disabled", true)

	is_door_opened = true
