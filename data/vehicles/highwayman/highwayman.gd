extends CharacterBody2D
class_name Highwayman

## Vehículo Chryslus Highwayman (Fallout 2) — 32 direcciones isométricas + animación de arranque.
## Controles (usa las mismas acciones del Input Map del proyecto):
##   E / Clic derecho (interact) : Entrar / salir cuando el jugador está cerca.
##   W / S                       : Acelerar / reversa.
##   A / D                       : Girar (recorre las 32 direcciones pre-renderizadas).

@export_group("Conducción")
@export var max_speed: float = 340.0
@export var reverse_speed: float = 150.0
@export var acceleration: float = 420.0
@export var braking: float = 650.0
@export var friction: float = 280.0
@export var turn_speed_rad: float = 2.6
@export var initial_direction: int = 4  ## dir_04 = SW (3/4 frontal)
@export var interact_radius: float = 175.0

@export_group("Animación")
@export var startup_fps: float = 9.0
@export var drive_fps: float = 10.0

@export_group("Colisión OBB Isométrica")
@export var obb_half_length: float = 88.0  ## Mitad del largo real del chasis
@export var obb_half_width: float = 38.0   ## Mitad del ancho real del chasis
@export var iso_y_squash: float = 0.62     ## Aplastado Y isométrico (igual que GroundShadow)
@export var debug_show_obb: bool = false   ## Activar para ver el contorno OBB en pantalla

const NUM_DIRS: int = 32
const NUM_FRAMES: int = 7

# Columnas reales del spritesheet 32x7:
const COL_OFF: int = 0
const COL_IDLE: int = 1
const COL_STRAIGHT_A: int = 2
const COL_STRAIGHT_B: int = 3
const COL_TURN_LEFT: int = 5
const COL_TURN_RIGHT: int = 4
const COL_BRAKE_DIVE: int = 6

var _last_throttle: float = 0.0
var _last_steer: float = 0.0
var _startup_step: int = 0
const STARTUP_SEQ: Array[int] = [COL_OFF, COL_IDLE, COL_STRAIGHT_A, COL_IDLE]

@onready var sprite: Sprite2D = $Sprite2D
@onready var car_camera: Camera2D = $Camera2D
@onready var interact_area: Area2D = $InteractArea
@onready var prompt_label: Label = $PromptLabel
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var _obb_poly_node: CollisionPolygon2D = null

var _driver: CharacterBody2D = null
var _player_ref: CharacterBody2D = null
var _heading_rad: float = 0.0
var _speed: float = 0.0
var _dir_idx: int = 0
var _just_toggled: float = 0.0
var _shadow_node: Node2D = null
var _exhaust_l: CPUParticles2D = null
var _exhaust_r: CPUParticles2D = null

enum EngineState { OFF, STARTING, RUNNING }
var _engine_state: EngineState = EngineState.OFF
var _engine_audio: AudioStreamPlayer = null
var _anim_frame: int = 0
var _anim_timer: float = 0.0


func _ready() -> void:
	add_to_group("interactable")
	_dir_idx = posmod(initial_direction, NUM_DIRS)
	_heading_rad = deg_to_rad(_dir_idx * (360.0 / NUM_DIRS))
	sprite.hframes = NUM_FRAMES
	sprite.vframes = NUM_DIRS
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	car_camera.enabled = false
	prompt_label.visible = false
	_setup_ground_shadow()
	_setup_soft_exhaust()
	_setup_obb_collision()
	_apply_sprite_frame()


func _setup_obb_collision() -> void:
	# Desactivar el CapsuleShape2D estático de la escena y usar un OBB proyectado
	# en el suelo isométrico que rota con el ángulo continuo (_heading_rad).
	if collision_shape:
		collision_shape.disabled = true
	_obb_poly_node = CollisionPolygon2D.new()
	_obb_poly_node.name = "OBB_Isometric"
	_obb_poly_node.position = Vector2(0, -8)
	add_child(_obb_poly_node)
	_update_obb_collision()


func _compute_obb_polygon() -> PackedVector2Array:
	var fwd := _get_heading_vector()
	var side := fwd.rotated(PI * 0.5)
	var corners := [
		fwd * obb_half_length + side * obb_half_width,
		fwd * obb_half_length - side * obb_half_width,
		-fwd * obb_half_length - side * obb_half_width,
		-fwd * obb_half_length + side * obb_half_width,
	]
	var pts := PackedVector2Array()
	for c in corners:
		pts.append(Vector2(c.x, c.y * iso_y_squash))
	return pts


func _update_obb_collision() -> void:
	if _obb_poly_node:
		_obb_poly_node.polygon = _compute_obb_polygon()


func _setup_ground_shadow() -> void:
	_shadow_node = Node2D.new()
	_shadow_node.name = "GroundShadow"
	_shadow_node.z_as_relative = true
	_shadow_node.z_index = -1
	_shadow_node.show_behind_parent = true
	_shadow_node.position = Vector2(4, -6)
	add_child(_shadow_node)
	move_child(_shadow_node, 0)
	_shadow_node.draw.connect(_on_draw_shadow)
	_shadow_node.queue_redraw()


func _on_draw_shadow() -> void:
	var fwd := _get_heading_vector()
	var side := fwd.rotated(PI * 0.5)
	# Proyección isométrica aplastada en Y para coincidir con el piso del mapa
	var half_len := 102.0
	var half_wid := 44.0
	var pts := PackedVector2Array()
	for i in 24:
		var a := (TAU * i) / 24.0
		var p := fwd * (cos(a) * half_len) + side * (sin(a) * half_wid)
		p.y *= iso_y_squash
		pts.append(p)
	_shadow_node.draw_colored_polygon(pts, Color(0.08, 0.06, 0.04, 0.44))
	if debug_show_obb:
		var obb := _compute_obb_polygon()
		obb.append(obb[0])
		_shadow_node.draw_polyline(obb, Color(0.2, 1.0, 0.3, 0.9), 2.0)


func _make_soft_smoke_texture() -> ImageTexture:
	var size := 32
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var center := Vector2(size * 0.5, size * 0.5)
	var max_r := size * 0.48
	for y in size:
		for x in size:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(center) / max_r
			var a := clampf(1.0 - d, 0.0, 1.0)
			# Curva suave gaussiana para bordes difuminados reales (cero bolitas duras)
			a = a * a * (3.0 - 2.0 * a)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	return ImageTexture.create_from_image(img)


func _create_exhaust_emitter(tex: ImageTexture, emitter_name: String) -> CPUParticles2D:
	var em := CPUParticles2D.new()
	em.name = emitter_name
	em.texture = tex
	em.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	em.emitting = false
	em.amount = 16
	em.lifetime = 0.85
	em.randomness = 0.35
	em.local_coords = false
	em.spread = 32.0
	em.initial_velocity_min = 18.0
	em.initial_velocity_max = 46.0
	em.damping_min = 25.0
	em.damping_max = 40.0
	em.gravity = Vector2(0, -18)
	em.angle_min = -180.0
	em.angle_max = 180.0
	em.angular_velocity_min = -35.0
	em.angular_velocity_max = 35.0
	em.scale_amount_min = 0.55
	em.scale_amount_max = 0.90

	# Crece suavemente mientras se disipa
	var sc := Curve.new()
	sc.add_point(Vector2(0.0, 0.42))
	sc.add_point(Vector2(0.45, 1.05))
	sc.add_point(Vector2(1.0, 1.65))
	em.scale_amount_curve = sc

	# Aparece rápido y se desvanece poco a poco hasta alpha 0.0
	var grad := Gradient.new()
	grad.set_color(0, Color(0.28, 0.25, 0.22, 0.0))
	grad.add_point(0.15, Color(0.26, 0.23, 0.20, 0.48))
	grad.add_point(0.55, Color(0.36, 0.32, 0.28, 0.24))
	grad.set_color(grad.get_point_count() - 1, Color(0.44, 0.40, 0.36, 0.0))
	em.color_ramp = grad
	add_child(em)
	return em


func _setup_soft_exhaust() -> void:
	var tex := _make_soft_smoke_texture()
	_exhaust_l = _create_exhaust_emitter(tex, "SoftExhaust_L")
	_exhaust_r = _create_exhaust_emitter(tex, "SoftExhaust_R")


func _find_player() -> CharacterBody2D:
	if is_instance_valid(_player_ref):
		return _player_ref
	var parent := get_parent()
	if parent:
		var p := parent.get_node_or_null("CharacterBody2D")
		if p is CharacterBody2D:
			_player_ref = p
			return _player_ref
	return null


func _is_player_near() -> bool:
	var p := _find_player()
	if p == null:
		return false
	return global_position.distance_to(p.global_position) <= interact_radius


## Llamado por character.gd al presionar E o clic derecho cerca del coche.
func is_click_inside(mouse_pos: Vector2) -> bool:
	if _driver != null:
		return true
	var click_near_car := global_position.distance_to(mouse_pos) <= 130.0
	return _is_player_near() and (click_near_car or Input.is_key_pressed(KEY_E))


func interact_from_player() -> void:
	if _just_toggled > 0.0:
		return
	if _driver != null:
		_exit_vehicle()
	else:
		var p := _find_player()
		if p and _is_player_near():
			_enter_vehicle(p)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and not event.is_echo():
		if _driver != null:
			_exit_vehicle()
			get_viewport().set_input_as_handled()
		elif event is InputEventKey and _is_player_near():
			var p := _find_player()
			if p:
				_enter_vehicle(p)
				get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	if _just_toggled > 0.0:
		_just_toggled -= delta

	if _driver != null:
		_process_driving(delta)
		_driver.global_position = global_position
	else:
		_speed = move_toward(_speed, 0.0, friction * delta)
		velocity = _get_heading_vector() * _speed
		move_and_slide()

	_update_engine_animation(delta)
	_update_exhaust_and_shadow()
	_update_prompt()
	_apply_sprite_frame()


func _update_exhaust_and_shadow() -> void:
	_update_obb_collision()
	if _shadow_node:
		_shadow_node.queue_redraw()
	if _exhaust_l and _exhaust_r:
		var fwd := _get_heading_vector()
		var side := fwd.rotated(PI * 0.5)
		var is_on := _engine_state != EngineState.OFF
		# Salidas reales de los tubos laterales (justo delante de las ruedas traseras)
		var base_l := (-fwd * 24.0 - side * 42.0) * Vector2(1.0, 0.68) + Vector2(0, -14)
		var base_r := (-fwd * 24.0 + side * 42.0) * Vector2(1.0, 0.68) + Vector2(0, -14)
		_exhaust_l.position = base_l
		_exhaust_r.position = base_r
		_exhaust_l.direction = (-side * 0.75 - fwd * 0.65).normalized()
		_exhaust_r.direction = (side * 0.75 - fwd * 0.65).normalized()
		var vel_scale := clampf(absf(_speed) / max_speed, 0.28, 1.15)
		_exhaust_l.initial_velocity_min = 14.0 * vel_scale
		_exhaust_l.initial_velocity_max = 38.0 * vel_scale
		_exhaust_r.initial_velocity_min = 14.0 * vel_scale
		_exhaust_r.initial_velocity_max = 38.0 * vel_scale
		_exhaust_l.emitting = is_on
		_exhaust_r.emitting = is_on


func _process_driving(delta: float) -> void:
	var throttle := Input.get_axis("move_back", "move_forward")
	var steer := Input.get_axis("move_left", "move_right")
	_last_throttle = throttle
	_last_steer = steer

	# Solo rotar el chasis cuando el vehículo se mueve (como un coche real).
	# Estando quieto, A/D únicamente gira las ruedas delanteras para "apuntar".
	var abs_spd := absf(_speed)
	var steer_factor := clampf(abs_spd / 140.0, 0.15, 1.0) if abs_spd >= 12.0 else 0.0
	if _speed < -12.0 or (abs_spd < 12.0 and throttle < 0.0):
		steer = -steer
	_heading_rad = wrapf(_heading_rad - steer * turn_speed_rad * steer_factor * delta, -PI, PI)

	var angle_deg := rad_to_deg(_heading_rad)
	_dir_idx = posmod(int(round(angle_deg / 11.25)), NUM_DIRS)

	if _engine_state == EngineState.STARTING:
		_speed = move_toward(_speed, 0.0, friction * delta)
	elif throttle > 0.0:
		_speed = move_toward(_speed, max_speed * throttle, acceleration * delta)
	elif throttle < 0.0:
		if _speed > 20.0:
			_speed = move_toward(_speed, 0.0, braking * delta)
		else:
			_speed = move_toward(_speed, reverse_speed * throttle, acceleration * delta)
	else:
		_speed = move_toward(_speed, 0.0, friction * delta)

	velocity = _get_heading_vector() * _speed
	move_and_slide()


func _update_engine_animation(delta: float) -> void:
	match _engine_state:
		EngineState.OFF:
			_anim_frame = COL_OFF
		EngineState.STARTING:
			_anim_timer += delta
			if _anim_timer >= 1.0 / maxf(startup_fps, 1.0):
				_anim_timer = 0.0
				_startup_step += 1
				if _startup_step >= STARTUP_SEQ.size():
					_anim_frame = COL_IDLE
					_engine_state = EngineState.RUNNING
					_start_engine_audio()
					return
			_anim_frame = STARTUP_SEQ[clampi(_startup_step, 0, STARTUP_SEQ.size() - 1)]
		EngineState.RUNNING:
			var abs_spd := absf(_speed)
			_update_engine_audio(abs_spd)
			# Frenado / cabeceo hacia adelante (trompa abajo, ruedas rectas)
			if (_speed > 35.0 and _last_throttle < 0.0) or (_speed < -35.0 and _last_throttle > 0.0):
				_anim_frame = COL_BRAKE_DIVE
			# Viraje real: ruedas y balanceo lateral hacia el lado correcto!
			elif absf(_last_steer) > 0.1 and abs_spd > 15.0:
				_anim_frame = COL_TURN_RIGHT if _last_steer > 0.0 else COL_TURN_LEFT
			elif absf(_last_steer) > 0.1:
				# Girando despacio o casi quieto: mostrar dirección real sin inclinar fuerte
				_anim_frame = COL_TURN_RIGHT if _last_steer > 0.0 else COL_TURN_LEFT
			# Conducción en línea recta: alternar ruedas girando 100% RECTAS
			elif abs_spd > 20.0:
				_anim_timer += delta
				var step_rate := clampf(abs_spd / max_speed, 0.35, 1.35)
				if _anim_timer >= (1.0 / maxf(drive_fps, 1.0)) / step_rate:
					_anim_timer = 0.0
					_anim_frame = COL_STRAIGHT_B if _anim_frame == COL_STRAIGHT_A else COL_STRAIGHT_A
			else:
				_anim_frame = COL_IDLE


func _enter_vehicle(player: CharacterBody2D) -> void:
	_just_toggled = 0.25
	_driver = player
	_driver.visible = false
	_driver.set_physics_process(false)
	_driver.set_process_input(false)
	_driver.set_process_unhandled_input(false)
	var player_cam := _driver.get_node_or_null("Camera2D") as Camera2D
	if player_cam:
		player_cam.enabled = false
	car_camera.enabled = true
	car_camera.make_current()
	_engine_state = EngineState.STARTING
	_startup_step = 0
	_anim_frame = COL_OFF
	_anim_timer = 0.0
	AudioManager.play_sfx("car_start", -1.0, 0.02)
	GameState.enter_vehicle(self)


func _exit_vehicle() -> void:
	if _driver == null:
		return
	_just_toggled = 0.25
	var exiting := _driver
	_driver = null
	_speed = 0.0
	_engine_state = EngineState.OFF
	_anim_frame = 0
	_stop_engine_audio()

	var side_vec := _get_heading_vector().rotated(PI * 0.5)
	exiting.global_position = global_position + side_vec * 95.0
	exiting.visible = true
	exiting.set_physics_process(true)
	exiting.set_process_input(true)
	exiting.set_process_unhandled_input(true)
	car_camera.enabled = false
	var player_cam := exiting.get_node_or_null("Camera2D") as Camera2D
	if player_cam:
		player_cam.enabled = true
		player_cam.make_current()
	GameState.exit_vehicle()


func _get_heading_vector() -> Vector2:
	return Vector2(sin(_heading_rad), cos(_heading_rad))


func _ensure_engine_audio() -> void:
	if _engine_audio != null:
		return
	var path := "res://data/audio/sfx/v8_engine_loop.wav"
	if not ResourceLoader.exists(path):
		return
	var stream := load(path) as AudioStreamWAV
	if stream == null:
		return
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	var sample_count := int(stream.data.size() / 2)
	if sample_count > 0:
		stream.loop_end = sample_count
	_engine_audio = AudioStreamPlayer.new()
	_engine_audio.name = "V8EngineLoop"
	_engine_audio.stream = stream
	_engine_audio.volume_db = -14.0
	_engine_audio.pitch_scale = 0.78
	add_child(_engine_audio)


func _start_engine_audio() -> void:
	_ensure_engine_audio()
	if _engine_audio and not _engine_audio.playing:
		_engine_audio.play()


func _stop_engine_audio() -> void:
	if _engine_audio and _engine_audio.playing:
		_engine_audio.stop()


func _update_engine_audio(abs_spd: float) -> void:
	if _engine_audio == null or not _engine_audio.playing:
		return
	var t := clampf(abs_spd / maxf(max_speed, 1.0), 0.0, 1.0)
	_engine_audio.pitch_scale = lerpf(0.78, 1.75, t)
	_engine_audio.volume_db = lerpf(-14.0, -4.5, t)


func _apply_sprite_frame() -> void:
	sprite.frame_coords = Vector2i(clampi(_anim_frame, 0, NUM_FRAMES - 1), posmod(_dir_idx, NUM_DIRS))


func _update_prompt() -> void:
	if _driver != null:
		prompt_label.text = "[E] Salir"
		prompt_label.visible = true
	elif _is_player_near():
		prompt_label.text = "[E] Entrar al Highwayman"
		prompt_label.visible = true
	else:
		prompt_label.visible = false
