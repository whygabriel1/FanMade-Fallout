class_name FloatingLabel
extends Node2D

## Texto flotante de daño / resultado de combate.
## Se instancia en código, flota hacia arriba y desaparece solo.
## Uso:
##   FloatingLabel.spawn(get_tree().current_scene, world_pos, "¡CRÍTICO! 12", Color.ORANGE)

var _label: Label

# ─────────────────────────────────────────────────────────
#   Factory — crea y añade al mundo automáticamente
# ─────────────────────────────────────────────────────────
static func spawn(parent: Node, world_pos: Vector2, text: String, color: Color = Color.WHITE) -> void:
	var node := FloatingLabel.new()
	parent.add_child(node)
	node.global_position = world_pos
	# Renderizar siempre encima de tiles y geometría del mundo
	node.z_index = 4096
	node.z_as_relative = false
	node._init_label(text, color)

# ─────────────────────────────────────────────────────────
#   Inicialización interna
# ─────────────────────────────────────────────────────────
func _init_label(text: String, color: Color) -> void:
	_label = Label.new()
	_label.text = text
	_label.add_theme_font_size_override("font_size", 13)
	_label.add_theme_color_override("font_color", color)

	# Sombra para legibilidad sobre cualquier fondo
	_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_label.add_theme_constant_override("shadow_offset_x", 1)
	_label.add_theme_constant_override("shadow_offset_y", 1)

	# Centrar horizontalmente
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.custom_minimum_size  = Vector2(120, 0)
	_label.position             = Vector2(-60, -20)   # offset sobre la cabeza

	add_child(_label)
	_animate()

func _animate() -> void:
	var tween := create_tween()
	tween.set_parallel(true)

	# Sube 45 px en 0.9 segundos
	tween.tween_property(self, "position:y", position.y - 45.0, 0.9)\
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)

	# Fade out en los últimos 0.4 s
	tween.tween_property(_label, "modulate:a", 0.0, 0.4)\
		.set_delay(0.5)

	# Eliminarse al terminar
	tween.chain().tween_callback(queue_free)
