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
@export var min_player_gap: float = 44.0 # distancia mínima para no solapar sprites
@export var is_ranged: bool = false
@export var attack_range: float = 240.0
@export var weapon_damage_min: int = 3
@export var weapon_damage_max: int = 8

# Stats base oficiales (Fallout 2 .pro) exportables por escena
@export_group("Fallout 2 Stats")
@export var base_str: int = 1
@export var base_per: int = 2
@export var base_end: int = 1
@export var base_cha: int = 1
@export var base_int: int = 1
@export var base_agi: int = 4
@export var base_lck: int = 1
@export var base_hp: int = 6
@export var base_ac: int = 4
@export var base_dt: int = 0
@export var base_dr: float = 0.0
@export var move_speed: float = 55.0 # px/s base (modificado por Agilidad)
@export var enemy_color: Color = Color(0.85, 0.12, 0.12) # rojo = hostil
@export var enemy_name: String = "Hormiga Gigante"
@export var collision_radius: float = 16.0 # Ajustar esto para enemigos grandes/pequeños
@export var sprite_folder: String = "res://data/enemy/giant_ant"
@export var sprite_scale: Vector2 = Vector2(1.65, 1.55)
@export var use_sprite_animations: bool = true
@export var interact_radius: float = 85.0
@export var loot_table: LootTable = null
@export var hp_bar_y: float = -44.0
@export var anim_idle: String = "maanttaa_unarmed_idle"
@export var anim_walk: String = "maanttab_unarmed_walk"
@export var anim_attack: String = "maanttaq_unarmed_punch"
@export var anim_hit: String = "maanttao_hit_front"
@export var anim_death: String = "maanttba_death_front"

const DIR_FILE_BASE := {
	"S": "down_right",
	"SW": "down_left",
	"SE": "down_right",
	"W": "left",
	"E": "right",
	"NW": "up_left",
	"NE": "up_right",
	"N": "up_right",
}

const DIRECTIONS := {
	"E": Vector2(1, 0),
	"NE": Vector2(0.7071, -0.7071),
	"N": Vector2(0, -1),
	"NW": Vector2(-0.7071, -0.7071),
	"W": Vector2(-1, 0),
	"SW": Vector2(-0.7071, 0.7071),
	"S": Vector2(0, 1),
	"SE": Vector2(0.7071, 0.7071),
}

@onready var _sprite: AnimatedSprite2D = get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
var _facing_key: String = "SE"
var _is_playing_action: bool = false
var _last_hp: int = -1
var _corpse_inventory: Inventory = null
var _loot_open: bool = false
var _hint_label: Label = null
var _muzzle_light: PointLight2D = null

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
#   Cooldown de ataque y estados de Targeted Shots
# ─────────────────────────────────────────────────────────
var _attack_timer: float = 0.0
var _can_attack: bool = true
var _stun_timer: float = 0.0
var _crippled_leg_timer: float = 0.0
var _crippled_arm_timer: float = 0.0
var _blind_timer: float = 0.0

# ─────────────────────────────────────────────────────────
#   _ready
# ─────────────────────────────────────────────────────────
func _ready() -> void:
	add_to_group("enemy")
	_origin = global_position
	_patrol_target = global_position
	var sh_w := clampf(collision_radius * 2.6, 30.0, 56.0)
	FalloutShadow.attach_contact_shadow(self, Vector2(sh_w, sh_w * 0.42), Vector2(0, 2), 0.85)
	
	# ── FISICA TOP-DOWN ─────────────────────────────
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	safe_margin = 0.08
	
	# Restaurar colisión física pero con máscara limpia
	set_collision_mask_value(1, true) # Chocar contra el jugador (Capa 1)
	set_collision_layer_value(2, true) # Ser un obstáculo sólido (Capa 2)

	if stats == null:
		stats = _make_default_stats()

	_last_hp = stats.current_hp
	stats.stats_changed.connect(_on_stats_changed)
	_setup_enemy_sprites()

# ─────────────────────────────────────────────────────────
#   Stats por defecto (si no se asigna Resource en el Inspector)
# ─────────────────────────────────────────────────────────
func _make_default_stats() -> CharacterStats:
	var s := CharacterStats.new()
	s.strength = base_str
	s.perception = base_per
	s.endurance = base_end
	s.charisma = base_cha
	s.intelligence = base_int
	s.agility = base_agi
	s.luck = base_lck
	s.max_hp = base_hp
	s.current_hp = base_hp
	s.armor_class = base_ac
	s.damage_threshold = base_dt
	s.damage_resistance = base_dr
	return s

# ─────────────────────────────────────────────────────────
#   Bucle principal
# ─────────────────────────────────────────────────────────
func _physics_process(delta: float) -> void:
	if _state == State.DEAD:
		_update_corpse_hint()
		return

	# Fallout 2: isoDisable() — congelar IA/movimiento durante diálogos o creación S.P.E.C.I.A.L.
	if GameState.is_dialogue_open or GameState.is_char_creation_open:
		velocity = Vector2.ZERO
		return

	# Temporizadores de estados tácticos (Targeted Shots)
	if _crippled_leg_timer > 0.0:
		_crippled_leg_timer = maxf(0.0, _crippled_leg_timer - delta)
	if _crippled_arm_timer > 0.0:
		_crippled_arm_timer = maxf(0.0, _crippled_arm_timer - delta)
	if _blind_timer > 0.0:
		_blind_timer = maxf(0.0, _blind_timer - delta)
	if _stun_timer > 0.0:
		_stun_timer = maxf(0.0, _stun_timer - delta)
		velocity = Vector2.ZERO
		queue_redraw()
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
		var min_gap := min_player_gap
		if dist < min_gap and dist > 0.01:
			# 1) Sacar al enemigo de la zona de contacto
			global_position += diff.normalized() * (min_gap - dist)
			# 2) Cancelar velocidad que lo seguiría acercando
			var toward := (-diff).normalized()
			var approaching := velocity.dot(toward)
			if approaching > 0.0:
				velocity -= toward * approaching

	move_and_slide()
	_update_enemy_animation()
	queue_redraw()

# ─────────────────────────────────────────────────────────
#   Localizar jugador
# ─────────────────────────────────────────────────────────
func _find_player() -> void:
	if is_instance_valid(_player):
		return
	if GameState.player != null and is_instance_valid(GameState.player):
		_player = GameState.player
		_player_stats = _player.get("stats") as CharacterStats
		return
	var group := get_tree().get_nodes_in_group("player")
	if group.size() > 0:
		_player = group[0] as Node2D
		_player_stats = _player.get("stats") as CharacterStats

# ─────────────────────────────────────────────────────────
#   Transiciones de estado
# ─────────────────────────────────────────────────────────
func _update_state() -> void:
	if not is_instance_valid(_player):
		if _state != State.PATROL:
			_state = State.IDLE
		return

	var dist: float = global_position.distance_to(_player.global_position)
	var engage_range: float = attack_range if is_ranged else melee_range

	match _state:
		State.IDLE, State.PATROL:
			# Detección basada en Percepción (o alcance del arma si es ranged)
			var detect_range := maxf(stats.perception_range, engage_range * 1.1)
			if dist <= detect_range:
				_state = State.CHASE

		State.CHASE:
			# Si el jugador se alejó demasiado, volver a patrullar
			var lose_range := maxf(stats.perception_range, engage_range) * 1.35
			if dist > lose_range:
				_state = State.PATROL
				_pick_patrol_point()
			elif dist <= engage_range:
				_state = State.ATTACK

		State.ATTACK:
			# Si el jugador se alejó del rango de ataque, perseguir
			if dist > engage_range * 1.2:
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
				
				var stop_dist := (attack_range * 0.78) if is_ranged else maxf(min_player_gap, melee_range - 4.0)
				if dist > stop_dist:
					var leg_mult := 0.45 if _crippled_leg_timer > 0.0 else 1.0
					velocity = dir * (move_speed + stats.agility * 4.0) * leg_mult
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

	var result: Dictionary
	var dist_to_player := global_position.distance_to(_player.global_position) if is_instance_valid(_player) else 0.0

	if is_ranged:
		var gun := WeaponData.make_10mm_pistol()
		gun.damage_min = weapon_damage_min
		gun.damage_max = weapon_damage_max
		gun.range_px = attack_range
		result = CombatSystem.resolve_ranged_attack(stats, _player_stats, gun, dist_to_player)
		_flash_enemy_muzzle((_player.global_position - global_position).normalized() if is_instance_valid(_player) else Vector2.RIGHT)
		AudioManager.play_sfx("pistol_shot", -4.0, 0.06)
	else:
		var fists := WeaponData.make_fists()
		fists.damage_min = 1 + stats.strength / 3
		fists.damage_max = 2 + stats.strength / 2
		result = CombatSystem.resolve_melee_attack(stats, _player_stats, fists)
		var lower_name := enemy_name.to_lower()
		if lower_name.contains("hormiga"):
			AudioManager.play_sfx("ant_attack", -3.0, 0.08)
		elif lower_name.contains("rata"):
			AudioManager.play_sfx("rat_attack", -3.0, 0.08)
		else:
			AudioManager.play_sfx("punch_swing", -3.0, 0.06)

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
	EventBus.combat_message.emit("%s: %s" % [enemy_name, result["message"]], result["color"])

	_can_attack = false
	var arm_mult := 1.6 if _crippled_arm_timer > 0.0 else 1.0
	_attack_timer = stats.attack_cooldown * arm_mult
	if is_instance_valid(_player):
		_facing_key = _dir_to_key(_player.global_position - global_position)
	_play_action_anim("attack_" + _facing_key)

func apply_targeted_effect(effect: String) -> void:
	if _state == State.DEAD or effect.is_empty():
		return
	var scene := get_tree().current_scene
	var pos := global_position + Vector2(0, -56)
	match effect:
		"blinded":
			_blind_timer = 5.0
			_stun_timer = maxf(_stun_timer, 0.8)
			if scene:
				FloatingLabel.spawn(scene, pos, "CEGADO!", Color(1.0, 0.85, 0.25))
		"stunned":
			_stun_timer = maxf(_stun_timer, 1.8)
			if scene:
				FloatingLabel.spawn(scene, pos, "ATURDIDO!", Color(1.0, 0.65, 0.2))
		"knocked_down":
			_stun_timer = maxf(_stun_timer, 1.5)
			if scene:
				FloatingLabel.spawn(scene, pos, "DERRIBADO!", Color(1.0, 0.55, 0.2))
		"crippled_leg":
			_crippled_leg_timer = 6.0
			if scene:
				FloatingLabel.spawn(scene, pos, "PIERNA LISIADA!", Color(0.95, 0.45, 0.35))
		"crippled_arm":
			_crippled_arm_timer = 6.0
			if scene:
				FloatingLabel.spawn(scene, pos, "BRAZO LISIADO!", Color(0.95, 0.55, 0.35))

func _flash_enemy_muzzle(dir: Vector2) -> void:
	if _muzzle_light == null:
		_muzzle_light = PlayerCombat.create_muzzle_light()
		add_child(_muzzle_light)
	var n := dir.normalized() if dir != Vector2.ZERO else Vector2.RIGHT
	_muzzle_light.position = n * 28.0 + Vector2(0, -68.0)
	_muzzle_light.enabled = true
	var t := get_tree().create_timer(0.06)
	t.timeout.connect(func():
		if is_instance_valid(_muzzle_light):
			_muzzle_light.enabled = false
	)

# ─────────────────────────────────────────────────────────
#   Muerte
# ─────────────────────────────────────────────────────────
func _on_stats_changed() -> void:
	if stats.is_dead() and _state != State.DEAD:
		die()
	elif _state != State.DEAD and _last_hp >= 0 and stats.current_hp < _last_hp:
		if is_instance_valid(_player):
			_facing_key = _dir_to_key(_player.global_position - global_position)
		_play_action_anim("hit_" + _facing_key)
	_last_hp = stats.current_hp
	queue_redraw()

func die() -> void:
	_state = State.DEAD
	velocity = Vector2.ZERO
	z_index = 0 # Encima del suelo (-1) y debajo de los actores vivos (1)
	set_collision_layer_value(1, false)
	set_collision_layer_value(2, false)
	set_collision_mask_value(1, false)
	remove_from_group("enemy")

	# Texto de muerte
	var scene := get_tree().current_scene
	if scene:
		FloatingLabel.spawn(scene, global_position + Vector2(0, -40),
			enemy_name + " eliminada", Color(1.0, 0.6, 0.1))

	# Reproducir animación de muerte y quedarse en el último frame (estilo Fallout)
	var d_name := enemy_name.to_lower()
	if d_name.contains("hormiga"):
		AudioManager.play_sfx("ant_death", -2.0, 0.05)
	elif d_name.contains("rata"):
		AudioManager.play_sfx("rat_death", -2.0, 0.05)
	else:
		AudioManager.play_sfx("human_death", -2.0, 0.05)
	if _sprite and _sprite.sprite_frames and _sprite.sprite_frames.has_animation("death_" + _facing_key):
		_is_playing_action = true
		_sprite.play("death_" + _facing_key)

	# Preparar cadáver saqueable
	_setup_corpse_loot()
	add_to_group("interactable")

	# Actualizar progreso de mini-misión si está activa
	var q_stage: int = int(GameState.get_quest_flag("clear_zone_stage", 0))
	if q_stage == 1:
		var kills: int = int(GameState.get_quest_flag("clear_zone_kills", 0)) + 1
		var target_kills: int = int(GameState.get_quest_flag("clear_zone_target", 2))
		GameState.set_quest_flag("clear_zone_kills", kills)
		if kills >= target_kills:
			GameState.set_quest_flag("clear_zone_stage", 2)
			EventBus.quest_updated.emit("clear_zone", 2, "Vuelve con Doc Morales (%d / %d)" % [kills, target_kills])
			EventBus.combat_message.emit("Objetivo listo: vuelve con Doc Morales", Color(0.35, 1.0, 0.45))
		else:
			EventBus.quest_updated.emit("clear_zone", 1, "Elimina enemigos: %d / %d" % [kills, target_kills])
	queue_redraw()

# ─────────────────────────────────────────────────────────
#   Cadáver saqueable (mismo contrato que Chest)
# ─────────────────────────────────────────────────────────
func _setup_corpse_loot() -> void:
	_corpse_inventory = Inventory.new()
	_corpse_inventory.label = "Cadáver: " + enemy_name
	if loot_table != null:
		for item in loot_table.generate():
			_corpse_inventory.add_item(item)
	else:
		# Botín base por defecto si no hay LootTable asignada
		_corpse_inventory.add_item(ItemData.make_caps(randi_range(5, 18)))
		if randf() < 0.45:
			_corpse_inventory.add_item(ItemData.make_ammo_10mm(randi_range(4, 12)))

	if _hint_label == null:
		_hint_label = Label.new()
		_hint_label.text = "[E] Saquear"
		_hint_label.position = Vector2(-42, -56)
		_hint_label.visible = false
		_hint_label.z_as_relative = false
		_hint_label.z_index = 25
		_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_hint_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.25))
		_hint_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.95))
		_hint_label.add_theme_constant_override("outline_size", 4)
		_hint_label.add_theme_font_size_override("font_size", 12)
		add_child(_hint_label)

func _update_corpse_hint() -> void:
	if _hint_label == null:
		return
	_find_player()
	if not is_instance_valid(_player) or _loot_open:
		_hint_label.visible = false
		return
	var in_range := global_position.distance_to(_player.global_position) <= interact_radius
	_hint_label.visible = in_range
	if _corpse_inventory and _corpse_inventory.is_empty():
		_hint_label.text = "(vacío)"

func is_click_inside(_mouse_pos: Vector2) -> bool:
	if _state != State.DEAD:
		return false
	_find_player()
	if not is_instance_valid(_player):
		return false
	return global_position.distance_to(_player.global_position) <= interact_radius

func interact_from_player() -> void:
	if _state != State.DEAD or _loot_open or _corpse_inventory == null:
		return
	_find_player()
	if not is_instance_valid(_player):
		return
	var player_inv: Inventory = _player.get("inventory")
	var player_stats: CharacterStats = _player.get("stats")
	if player_inv == null:
		return
	_loot_open = true
	if _hint_label:
		_hint_label.visible = false

	var layer := CanvasLayer.new()
	layer.layer = 10
	get_tree().current_scene.add_child(layer)

	var window := LootWindow.new()
	layer.add_child(window)
	window.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	window.setup(player_inv, player_stats, _corpse_inventory, _corpse_inventory.label)
	window.closed.connect(func():
		_loot_open = false
		if _hint_label and _corpse_inventory and _corpse_inventory.is_empty():
			_hint_label.text = "(vacío)"
		layer.queue_free()
	)

# ─────────────────────────────────────────────────────────
#   Sprites y animaciones reales (pipeline FRM)
# ─────────────────────────────────────────────────────────
func _setup_enemy_sprites() -> void:
	if not use_sprite_animations or _sprite == null or sprite_folder == "":
		return
	var frames := SpriteFrames.new()
	var mapping := [
		{"anim": "idle", "sub": anim_idle, "loop": true, "fps": 8.0},
		{"anim": "walk", "sub": anim_walk, "loop": true, "fps": 10.0},
		{"anim": "attack", "sub": anim_attack, "loop": false, "fps": 10.0},
		{"anim": "hit", "sub": anim_hit, "loop": false, "fps": 10.0},
		{"anim": "death", "sub": anim_death, "loop": false, "fps": 10.0},
	]
	var loaded_any := false
	for entry in mapping:
		var anim_prefix: String = String(entry["anim"])
		var sub: String = String(entry["sub"])
		var loop_flag: bool = bool(entry["loop"])
		var fps: float = float(entry["fps"])
		for key_variant in DIR_FILE_BASE.keys():
			var key: String = String(key_variant)
			var base: String = String(DIR_FILE_BASE[key])
			var anim_name := anim_prefix + "_" + key
			var folder := sprite_folder + "/" + sub
			var frame_files: Array[String] = []
			var idx := 1
			while true:
				var p := folder + "/" + base + "_" + str(idx) + ".png"
				if FileAccess.file_exists(p):
					frame_files.append(p)
					idx += 1
				else:
					break
			if frame_files.size() > 0:
				frames.add_animation(anim_name)
				frames.set_animation_loop(anim_name, loop_flag)
				frames.set_animation_speed(anim_name, fps)
				for fp in frame_files:
					var tex := load(fp) as Texture2D
					if tex:
						frames.add_frame(anim_name, tex)
				loaded_any = true
	if loaded_any:
		_sprite.sprite_frames = frames
		_sprite.scale = sprite_scale
		_sprite.position = Vector2.ZERO
		_sprite.offset = Vector2(0, -64)
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if not _sprite.animation_finished.is_connected(_on_enemy_anim_finished):
			_sprite.animation_finished.connect(_on_enemy_anim_finished)
		if frames.has_animation("idle_" + _facing_key):
			_sprite.play("idle_" + _facing_key)

func _on_enemy_anim_finished() -> void:
	if _state == State.DEAD:
		return
	_is_playing_action = false

func _play_action_anim(anim_name: String) -> void:
	if _sprite and _sprite.sprite_frames and _sprite.sprite_frames.has_animation(anim_name):
		_is_playing_action = true
		_sprite.play(anim_name)

func _update_enemy_animation() -> void:
	if not use_sprite_animations or _sprite == null or _sprite.sprite_frames == null:
		return
	if _state == State.DEAD or _is_playing_action:
		return
	if velocity.length() > 4.0:
		_facing_key = _dir_to_key(velocity)
		var w := "walk_" + _facing_key
		if _sprite.sprite_frames.has_animation(w) and _sprite.animation != w:
			_sprite.play(w)
	else:
		if _state == State.ATTACK and is_instance_valid(_player):
			_facing_key = _dir_to_key(_player.global_position - global_position)
		var idle := "idle_" + _facing_key
		if _sprite.sprite_frames.has_animation(idle) and _sprite.animation != idle:
			_sprite.play(idle)

func _dir_to_key(dir_vec: Vector2) -> String:
	var best_key := "SE"
	var best_dot := -INF
	for k in DIRECTIONS.keys():
		var d: Vector2 = DIRECTIONS[k]
		var dot := d.dot(dir_vec.normalized())
		if dot > best_dot:
			best_dot = dot
			best_key = String(k)
	return best_key

# ─────────────────────────────────────────────────────────
#   Dibujo en espacio de mundo
#   Silueta del enemigo + barra de HP + rango de detección (debug)
# ─────────────────────────────────────────────────────────
func _draw() -> void:
	if _state == State.DEAD:
		return

	# Solo dibujar cápsula placeholder si no hay animaciones de sprite
	if not use_sprite_animations:
		var body_color := enemy_color
		if _state == State.CHASE or _state == State.ATTACK:
			body_color = body_color.lightened(0.15)
		draw_rect(Rect2(-9, -18, 18, 20), body_color)
		draw_circle(Vector2(0, -26), 10, body_color)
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
		var by: float = hp_bar_y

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
