class_name Enemy
extends CharacterBody2D

## Enemigo con sistema S.P.E.C.I.A.L., IA por estados y barra de HP en el mundo.
## Requiere un CollisionShape2D hijo para funcionar.

# ─────────────────────────────────────────────────────────
#   Configuración exportable (Inspector de Godot)
# ─────────────────────────────────────────────────────────
@export var stats: CharacterStats
@export var patrol_radius: float = 130.0 # radio máximo de patrullaje
@export var melee_range: float = 52.0 # distancia para golpear
@export var move_speed: float = 55.0 # px/s base (modificado por Agilidad)
@export var enemy_color: Color = Color(0.85, 0.12, 0.12) # rojo = hostil
@export var enemy_name: String = "Raider"
@export var collision_radius: float = 16.0 # Ajustar esto para enemigos grandes/pequeños

# ─────────────────────────────────────────────────────────
#   Máquina de estados
# ─────────────────────────────────────────────────────────
enum State {IDLE, PATROL, CHASE, ATTACK, DEAD}
var _state: State = State.IDLE

# ─────────────────────────────────────────────────────────
#   Referencias compartidas
# ─────────────────────────────────────────────────────────
var _player: Node2D = null
var _player_stats: CharacterStats = null

# ─────────────────────────────────────────────────────────
#   Patrullaje
# ─────────────────────────────────────────────────────────
var _origin: Vector2 = Vector2.ZERO
var _patrol_target: Vector2 = Vector2.ZERO
var _idle_timer: float = 0.0

# ─────────────────────────────────────────────────────────
#   Cooldown de ataque
# ─────────────────────────────────────────────────────────
var _attack_timer: float = 0.0
var _can_attack: bool = true

# ─────────────────────────────────────────────────────────
#   _ready
# ─────────────────────────────────────────────────────────
func _ready() -> void:
	add_to_group("enemy")
	_origin = global_position
	_patrol_target = global_position
	
	# ── FISICA TOP-DOWN ─────────────────────────────
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	safe_margin = 0.08
	
	# Restaurar colisión física pero con máscara limpia
	set_collision_mask_value(1, true) # Chocar contra el jugador (Capa 1)
	set_collision_layer_value(2, true) # Ser un obstáculo sólido (Capa 2)

	if stats == null:
		stats = _make_default_stats()

	stats.stats_changed.connect(_on_stats_changed)

# ─────────────────────────────────────────────────────────
#   Stats por defecto (si no se asigna Resource en el Inspector)
# ─────────────────────────────────────────────────────────
func _make_default_stats() -> CharacterStats:
	var s := CharacterStats.new()
	s.strength = 4
	s.perception = 4 # detección ~220 px
	s.endurance = 3 # HP = 15 + 4 + 6 = 25
	s.charisma = 1
	s.intelligence = 2
	s.agility = 3 # cd ~1.7s, velocidad moderada
	s.luck = 2
	s.damage_threshold = 0
	s.damage_resistance = 0.0
	return s

# ─────────────────────────────────────────────────────────
#   Bucle principal
# ─────────────────────────────────────────────────────────
func _physics_process(delta: float) -> void:
	if _state == State.DEAD:
		return

	# Cooldown de ataque
	if not _can_attack:
		_attack_timer -= delta
		if _attack_timer <= 0.0:
			_can_attack = true

	# Localizar al jugador si aún no lo tenemos
	_find_player()

	# Máquina de estados
	_update_state()
	_execute_state(delta)

	# ── CORRECIÓN DE POSICIÓN (antes del physics) ────────────────────────
	# El nudge ANTES de move_and_slide garantiza que el enemigo nunca
	# esté en superposición con el jugador cuando el physics resuelve.
	# Así el jugador no detecta contacto y no es empujado.
	if is_instance_valid(_player):
		var diff := global_position - _player.global_position
		var dist := diff.length()
		var min_gap := 32.0
		if dist < min_gap and dist > 0.01:
			# 1) Sacar al enemigo de la zona de contacto
			global_position += diff.normalized() * (min_gap - dist)
			# 2) Cancelar velocidad que lo seguiría acercando
			var toward := (-diff).normalized()
			var approaching := velocity.dot(toward)
			if approaching > 0.0:
				velocity -= toward * approaching

	move_and_slide()
	queue_redraw()

# ─────────────────────────────────────────────────────────
#   Localizar jugador
# ─────────────────────────────────────────────────────────
func _find_player() -> void:
	if is_instance_valid(_player):
		return
	var group := get_tree().get_nodes_in_group("player")
	if group.size() > 0:
		_player = group[0] as Node2D
		_player_stats = _player.get("stats") as CharacterStats
		# Nota: Hemos quitado la excepción para que el bloqueo sea real.

# ─────────────────────────────────────────────────────────
#   Transiciones de estado
# ─────────────────────────────────────────────────────────
func _update_state() -> void:
	if not is_instance_valid(_player):
		if _state != State.PATROL:
			_state = State.IDLE
		return

	var dist: float = global_position.distance_to(_player.global_position)

	match _state:
		State.IDLE, State.PATROL:
			# Detección basada en Percepción
			if dist <= stats.perception_range:
				_state = State.CHASE

		State.CHASE:
			# Si el jugador se alejó demasiado, volver a patrullar
			if dist > stats.perception_range * 1.25:
				_state = State.PATROL
				_pick_patrol_point()
			elif dist <= melee_range:
				_state = State.ATTACK

		State.ATTACK:
			# Si el jugador se alejó del rango de golpe, perseguir
			if dist > melee_range * 1.4:
				_state = State.CHASE

# ─────────────────────────────────────────────────────────
#   Comportamiento por estado
# ─────────────────────────────────────────────────────────
func _execute_state(delta: float) -> void:
	match _state:
		State.IDLE:
			velocity = Vector2.ZERO
			_idle_timer += delta
			if _idle_timer >= randf_range(1.5, 3.0):
				_idle_timer = 0.0
				_state = State.PATROL
				_pick_patrol_point()

		State.PATROL:
			var to_target := _patrol_target - global_position
			if to_target.length() < 8.0:
				_state = State.IDLE
				velocity = Vector2.ZERO
			else:
				velocity = to_target.normalized() * (move_speed * 0.55)

		State.CHASE:
			if is_instance_valid(_player):
				var dist := global_position.distance_to(_player.global_position)
				var dir := (_player.global_position - global_position).normalized()
				
				# ERROR CORREGIDO: Frenar a 45px (dentro del rango de 52px)
				# para que el estado ATTACK pueda activarse.
				if dist > 45.0:
					velocity = dir * (move_speed + stats.agility * 4.0)
				else:
					velocity = Vector2.ZERO

		State.ATTACK:
			velocity = Vector2.ZERO
			if _can_attack and is_instance_valid(_player_stats):
				_perform_enemy_attack()

	# move_and_slide() se llama desde _physics_process, después del nudge

# ─────────────────────────────────────────────────────────
#   Patrullaje — elegir punto aleatorio
# ─────────────────────────────────────────────────────────
func _pick_patrol_point() -> void:
	_patrol_target = _origin + Vector2(
		randf_range(-patrol_radius, patrol_radius),
		randf_range(-patrol_radius, patrol_radius)
	)

# ─────────────────────────────────────────────────────────
#   Ataque del enemigo al jugador
# ─────────────────────────────────────────────────────────
func _perform_enemy_attack() -> void:
	if not is_instance_valid(_player_stats) or _player_stats.is_dead():
		return

	# Puños del enemigo escalados por Fuerza
	var fists := WeaponData.make_fists()
	fists.damage_min = 1 + stats.strength / 3
	fists.damage_max = 2 + stats.strength / 2

	var result := CombatSystem.resolve_melee_attack(stats, _player_stats, fists)

	if result["hit"] and result["damage_final"] > 0:
		# damage_final ya tiene DT/DR de CombatSystem — pasar directo
		_player_stats.apply_final_damage(result["damage_final"])

	# Texto flotante sobre el jugador
	var scene := get_tree().current_scene
	if scene and is_instance_valid(_player):
		var pos := _player.global_position + Vector2(0, -30)
		var msg: String
		if result["critical"]:
			msg = "💢 CRIT  %d" % result["damage_final"]
		elif result["hit"] and result["damage_final"] > 0:
			msg = "💢 %d" % result["damage_final"]
		elif result["hit"]:
			msg = "🛡 Bloqueado"
		else:
			msg = "✗ Fallo"
		FloatingLabel.spawn(scene, pos, msg, result["color"])

	_can_attack = false
	_attack_timer = stats.attack_cooldown

# ─────────────────────────────────────────────────────────
#   Muerte
# ─────────────────────────────────────────────────────────
func _on_stats_changed() -> void:
	if stats.is_dead() and _state != State.DEAD:
		die()
	queue_redraw()

func die() -> void:
	_state = State.DEAD
	velocity = Vector2.ZERO
	set_collision_layer_value(1, false)
	set_collision_mask_value(1, false)

	# Texto de muerte
	var scene := get_tree().current_scene
	if scene:
		FloatingLabel.spawn(scene, global_position + Vector2(0, -40),
			enemy_name + " eliminado", Color(1.0, 0.6, 0.1))

	# Fade-out y eliminación
	var tw := create_tween()
	tw.tween_property(self , "modulate:a", 0.0, 1.2)
	tw.tween_callback(queue_free)

# ─────────────────────────────────────────────────────────
#   Dibujo en espacio de mundo
#   Silueta del enemigo + barra de HP + rango de detección (debug)
# ─────────────────────────────────────────────────────────
func _draw() -> void:
	if _state == State.DEAD:
		return

	# ── Cuerpo (cápsula simple) ──────────────────────
	var body_color := enemy_color
	if _state == State.CHASE or _state == State.ATTACK:
		body_color = body_color.lightened(0.15)

	# Tronco
	draw_rect(Rect2(-9, -18, 18, 20), body_color)
	# Cabeza
	draw_circle(Vector2(0, -26), 10, body_color)
	# Sombra/borde
	draw_arc(Vector2(0, -26), 10, 0, TAU, 16, body_color.darkened(0.4), 1.5)

	# ── Círculo de detección (solo en debug, suave) ────
	if OS.is_debug_build() and _state == State.PATROL or _state == State.IDLE:
		draw_arc(Vector2.ZERO, stats.perception_range, 0, TAU, 48,
			Color(1.0, 0.5, 0.1, 0.08), 1.0)

	# ── Barra de HP sobre la cabeza ────────────────────
	if stats and stats.max_hp > 0:
		var bw: float = 46.0
		var bh: float = 5.0
		var bx: float = - bw / 2.0
		var by: float = -44.0

		# Fondo negro
		draw_rect(Rect2(bx - 1, by - 1, bw + 2, bh + 2), Color(0, 0, 0, 0.85))

		# Relleno con color según % de HP
		var pct: float = float(stats.current_hp) / float(stats.max_hp)
		var fill_w: float = bw * clampf(pct, 0.0, 1.0)
		var bar_col: Color
		if pct > 0.55:
			bar_col = Color(0.15, 0.85, 0.2) # verde
		elif pct > 0.25:
			bar_col = Color(0.95, 0.72, 0.1) # naranja
		else:
			bar_col = Color(0.9, 0.1, 0.1) # rojo
		if fill_w > 0:
			draw_rect(Rect2(bx, by, fill_w, bh), bar_col)

		# Nombre del enemigo
		# (draw_string requiere Font, omitido por simplicidad)
