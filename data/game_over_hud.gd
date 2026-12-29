class_name GameOverHUD
extends CanvasLayer

## Pantalla de Game Over.
## Muestra la imagen death.jpg y un botón para reintentar.

var _death_image_path: String = "res://data/death.jpg"

func setup() -> void:
	layer = 200 # Por encima de todo
	_build_ui()

func _build_ui() -> void:
	var control = Control.new()
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(control)
	
	# Imagen de fondo
	var tex_rect = TextureRect.new()
	var tex = load(_death_image_path)
	if tex:
		tex_rect.texture = tex
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tex_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	control.add_child(tex_rect)
	
	# Filtro oscuro
	var color_rect = ColorRect.new()
	color_rect.color = Color(0, 0, 0, 0.4)
	color_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	control.add_child(color_rect)
	
	# Contenedor central
	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	control.add_child(center)
	
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 20)
	center.add_child(vbox)
	
	# Texto de muerte
	var label = Label.new()
	label.text = "HAS MUERTO"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 48)
	label.add_theme_color_override("font_color", Color(0.8, 0, 0))
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 8)
	vbox.add_child(label)
	
	# Botón de reinicio
	var btn = Button.new()
	btn.text = "REINTENTAR"
	btn.custom_minimum_size = Vector2(200, 50)
	btn.pressed.connect(_on_restart_pressed)
	vbox.add_child(btn)
	
	# Estilo del botón
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.2, 0.2, 0.2, 0.8)
	style.border_width_bottom = 4
	style.border_color = Color(0.4, 0, 0)
	style.set_corner_radius_all(4)
	btn.add_theme_stylebox_override("normal", style)
	
	# Animación de entrada
	control.modulate.a = 0
	var tween = create_tween()
	tween.tween_property(control, "modulate:a", 1.0, 1.5)
	
	# Pausar el juego (opcional, pero recomendado)
	# get_tree().paused = true # Esto requeriría que el HUD procese en modo pausa

func _on_restart_pressed() -> void:
	# get_tree().paused = false
	get_tree().reload_current_scene()
