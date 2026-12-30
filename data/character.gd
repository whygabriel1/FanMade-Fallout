extends CharacterBody2D
# ── S.P.E.C.I.A.L. ──────────────────────────────────────
## Asigna un CharacterStats Resource desde el Inspector.
## Si está vacío se crea uno con valores por defecto (5 en todo).
@export var stats: CharacterStats
## Activa/desactiva el panel de depuración en pantalla (F1 lo oculta en runtime).
@export var show_debug_hud: bool = true
## Arma equipada actualmente. Si está vacía se usa "Puños" por defecto.
@export var equipped_weapon: WeaponData

# ── Configuración de movimiento ─────────────────────────
@export var max_speed: float = 180.0
@export var acceleration: float = 800.0
@export var friction: float = 1000.0
@export var instant_movement: bool = true
@export var use_isometric_basis: bool = false
@export var iso_x: Vector2 = Vector2(1.0, 0.5)
@export var iso_y: Vector2 = Vector2(-1.0, 0.5)

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var camera: Camera2D = $Camera2D
@onready var aim_ray: RayCast2D = $AimRay

var input_vector: Vector2 = Vector2.ZERO
var movement_dir: Vector2 = Vector2.ZERO
var facing_vector: Vector2 = Vector2.DOWN
var is_punching: bool = false
var is_running: bool = false
var _is_shooting: bool = false # true durante animación de disparo
var _is_reloading: bool = false # true durante animación de recarga
var _is_drawing: bool = false # true durante animación de desenfunde
var _is_holstering: bool = false # true durante animación de guardado (backwards)
var _burst_mode_enabled: bool = true # true = Ráfaga, false = Tiro a Tiro (tecla F)
var _casing_particles: CPUParticles2D = null
var _muzzle_light: PointLight2D = null
var _reload_sfx_played: bool = false
var _ns_toggle_timer: float = 0.0
var _ns_use_right: bool = true
var _weapon_slot: int = 0 # 0=puños, 1=slot_item1, 2=slot_item2
var _pending_weapon_slot: int = -1 # Slot al que cambiaremos tras guardar el arma
var DIRECTIONS: Dictionary

# ── Retención de diagonal al soltar teclas ─────────────────────
const DIAGONAL_HOLD_DURATION := 0.10 ## segundos que se mantiene el facing diagonal
var _diagonal_hold_timer: float = 0.0
var _prev_movement_dir: Vector2 = Vector2.ZERO

# ── Cooldown de ataque (basado en Agilidad) ─────────────
var _attack_timer: float = 0.0 # tiempo restante hasta próximo ataque
var _can_attack: bool = true

# ── Referencia al combat log ───────────────────────
var _combat_log: CombatLog = null

# ── Estado de muerte ───────────────────────────────
var _is_dead: bool = false

# ── Estado de fatiga (Stamina) ─────────────────────────
var _exhausted: bool = false

# ── Inventario (Fase 5) ─────────────────────────────────
var inventory: Inventory = null
var _inventory_layer: CanvasLayer = null
var _inventory_panel: Control = null
var _inventory_open: bool = false

# ── Referencia al AttackHUD / DebugHUD / FalloutHUD ──────
var _debug_hud: DebugHUD = null
var _attack_hud: AttackHUD = null
var _fallout_hud: FalloutHUD = null
var _debug_hud_mode: bool = false

# ── Pausa ────────────────────────────────────────────────
var _pause_layer: CanvasLayer = null
var _paused: bool = false

# ── Targeted Shots (V) ──────────────────────────────────
var _targeted_layer: CanvasLayer = null
var _targeted_open: bool = false

# ── Creación S.P.E.C.I.A.L. (al inicio o tecla C) ───────
var _char_creation_layer: CanvasLayer = null

# ── Fallout 2 "gEgg" cutout (transparencia detrás de muros/techos) ──
var _egg_materials: Array[ShaderMaterial] = []
var _egg_wall_layers: Array[TileMapLayer] = []
var _egg_strength: float = 0.0

@export var idle_base_path: String = "res://data/character_vault1"
@export var walk_base_path: String = "res://data/character_vault1/up_walk"
@export var direction_folders: Dictionary = {
	"N": "N",
	"NE": "NE",
	"E": "E",
	"SE": "SE",
	"S": "S",
	"SW": "SW",
	"W": "W",
	"NW": "NW"
}

# Nueva ruta para PNGs de idle direccional
@export var idle_images_path: String = "res://data/character_vault1"
# Nueva ruta para PNGs de walk direccional
@export var walk_images_path: String = "res://data/up_walk"

# Nueva ruta para PNGs de punch direccional
@export var punch_images_path: String = "res://data/character_vault1/down_punch"
@export var punch_speed_fps: float = 6.0

# Correr (Shift + movimiento)
@export var run_speed_multiplier: float = 1.7 # Factor sobre max_speed al correr
@export var run_speed_fps: float = 12.0 # FPS de las animaciones de run

# Configuración de spritesheet único (GIF/PNG) para idle/walk
@export var use_spritesheet: bool = false
@export var sheet_path: String = "res://data/character_vault.png"
@export var frame_size: Vector2i = Vector2i(64, 64)
@export var frames_per_row: int = 8
@export var use_grid_layout: bool = true
@export var grid_rows: int = 6
@export var idle_row: int = 0
@export var idle_frame_count: int = 8
@export var walk_start_row: int = 1
@export var walk_frame_count: int = 40
@export var sheet_margin: Vector2i = Vector2i(0, 0)
@export var sheet_spacing: Vector2i = Vector2i(0, 0)
@export var gif_idle_start: int = 0
@export var gif_idle_count: int = 4
@export var gif_walk_start: int = 4
@export var gif_walk_count: int = 8
@export var idle_speed_fps: int = 4
@export var walk_speed_fps: int = 7
@export var auto_single_row: bool = true
@export var hit_row: int = -1
@export var hit_frame_count: int = 0
@export var hit_speed_fps: int = 6

# Eliminación opcional de fondo (color key)
@export var remove_bg_colorkey: bool = true
@export var colorkey_sample_from_corner: bool = true
@export var bg_color: Color = Color(0, 0, 0, 1)
@export var colorkey_tolerance: float = 0.08

# ── Calibración de Y-Sort ─────────────────────────────────
## Píxeles de espacio en blanco que hay entre el BORDE INFERIOR del frame
## y los pies visuales del personaje. Ajusta hasta que la línea rosa
## (y=0 del nodo) quede exactamente en los pies en el editor.
## Ejemplo: si el frame mide 300px y los pies están 20px antes del borde → 20.
@export var sprite_feet_from_bottom: float = 0.0

func _ready() -> void:
	# ── S.P.E.C.I.A.L. setup ────────────────────────────
	if stats == null:
		stats = CharacterStats.new()
	if equipped_weapon == null:
		equipped_weapon = WeaponData.make_fists() # puños por defecto
	stats.stats_changed.connect(_on_stats_changed)
	_apply_stats_to_movement()
	# ── Debug HUD ─────────────────────────────────
	if show_debug_hud:
		_debug_hud = DebugHUD.new()
		add_child(_debug_hud)
		_debug_hud.setup(stats, self)
	# ── Attack HUD (Fase 3) ────────────────────────
	_attack_hud = AttackHUD.new()
	add_child(_attack_hud)
	_attack_hud.setup(stats, self, equipped_weapon, inventory)
	# ── Combat Log (Fase 4) ────────────────────────
	_combat_log = CombatLog.new()
	add_child(_combat_log)
	# ── Registro global en GameState / EventBus ────
	GameState.register_player(self)
	FalloutShadow.attach_contact_shadow(self, Vector2(44, 18), Vector2(0, 2), 0.90)
	EventBus.weapon_changed.emit(equipped_weapon)
	EventBus.player_hp_changed.emit(stats.current_hp, stats.max_hp)
	_combat_log.setup()

	# ── Inventario ───────────────────────────────────────
	inventory = Inventory.new()
	inventory.label = "Mi Inventario"
	# Ítems de muestra (se quitan cuando haya loot real)
	inventory.add_item(ItemData.make_stimpak(3))
	inventory.add_item(ItemData.make_ammo_10mm(96))

	# ── HUD clásico Fallout 2 (iface.png) — F3 alterna a Debug HUD ──
	_fallout_hud = FalloutHUD.new()
	add_child(_fallout_hud)
	_fallout_hud.setup(stats, self, equipped_weapon, inventory, _combat_log)
	_set_debug_hud_mode(false)
	inventory.add_item(ItemData.make_caps(120))
	# Registrar tecla B para cambiar arma
	if not InputMap.has_action("switch_weapon"):
		InputMap.add_action("switch_weapon")
	else:
		InputMap.action_erase_events("switch_weapon")
	var ev_b := InputEventKey.new()
	ev_b.keycode = KEY_B
	InputMap.action_add_event("switch_weapon", ev_b)

	# Registrar tecla Tab para el inventario
	if not InputMap.has_action("open_inventory"):
		InputMap.add_action("open_inventory")
	else:
		InputMap.action_erase_events("open_inventory")
	var ev_tab := InputEventKey.new()
	ev_tab.keycode = KEY_TAB
	InputMap.action_add_event("open_inventory", ev_tab)

	# Registrar tecla R para recargar
	if not InputMap.has_action("reload_weapon"):
		InputMap.add_action("reload_weapon")
	else:
		InputMap.action_erase_events("reload_weapon")
	var ev_r := InputEventKey.new()
	ev_r.keycode = KEY_R
	InputMap.action_add_event("reload_weapon", ev_r)

	# Aplicar stats de armadura cada vez que cambie el inventario
	inventory.inventory_changed.connect(_apply_armor_stats)

	# ── Configurar físicas top-down (Diablo 2) ──────────────────────────────
	# Jugador en Capa 3. El player NO detecta enemigos por física (mask 2 = false)
	# → el motor NUNCA genera contacto. La separación es 100% scripted.
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	set_collision_layer_value(1, false) # Quitar de la capa por defecto
	set_collision_layer_value(3, true) # Jugador en Capa 3
	set_collision_mask_value(1, true) # Detectar muros
	set_collision_mask_value(2, false) # SIN detección física de enemigos
	safe_margin = 0.08
	
	add_to_group("player")
	
	if is_instance_valid(camera):
		camera.enabled = true
	if is_instance_valid(aim_ray):
		aim_ray.enabled = true
	DIRECTIONS = {
		"N": Vector2(0, -1),
		"NE": Vector2(1, -1).normalized(),
		"E": Vector2(1, 0),
		"SE": Vector2(1, 1).normalized(),
		"S": Vector2(0, 1),
		"SW": Vector2(-1, 1).normalized(),
		"W": Vector2(-1, 0),
		"NW": Vector2(-1, -1).normalized()
	}
	_setup_animated_sprite()
	
	# Conectar señal de animación terminada
	sprite.animation_finished.connect(_on_animation_finished)
	call_deferred("_setup_fallout_egg_cutout")
	# Aplicar perfil S.P.E.C.I.A.L. si venimos de scenes/ui/character_creation.tscn
	if not GameState.pending_character_profile.is_empty() and stats != null:
		var prof := GameState.pending_character_profile
		var tags: Array[String] = []
		for t in prof.get("tags", []):
			tags.append(str(t))
		stats.apply_creation_profile(
			int(prof["strength"]), int(prof["perception"]),
			int(prof["endurance"]), int(prof["charisma"]),
			int(prof["intelligence"]), int(prof["agility"]),
			int(prof["luck"]), tags, str(prof.get("name", "Morador"))
		)
		GameState.pending_character_profile.clear()

func _physics_process(delta: float) -> void:
	if _is_dead or GameState.is_dialogue_open or GameState.is_char_creation_open or _targeted_open:
		velocity = Vector2.ZERO
		move_and_slide()
		return
		
	# ── Cooldown de ataque ───────────────────────────────
	if not _can_attack:
		_attack_timer -= delta
		if _attack_timer <= 0.0:
			_can_attack = true
	
	# Si está golpeando, disparando, recargando, desenfundando o guardando arma, no permitir movimiento
	if is_punching or _is_shooting or _is_reloading or _is_drawing or _is_holstering:
		velocity = Vector2.ZERO
		move_and_slide()
		# NO actualizamos facing ni aim aquí para mantener la dirección del ataque/acción
		_update_animation()
		return
	
	_diagonal_hold_timer = maxf(_diagonal_hold_timer - delta, 0.0)

	# Entrada de movimiento (WASD)
	var axis_x: float = Input.get_axis("move_left", "move_right")
	var axis_y: float = Input.get_axis("move_forward", "move_back")
	input_vector = Vector2(axis_x, axis_y)
	if use_isometric_basis:
		movement_dir = iso_x * axis_x + iso_y * axis_y
	else:
		movement_dir = input_vector

	if movement_dir.length() > 0.001:
		movement_dir = movement_dir.normalized()

	# Correr: Shift + cualquier tecla de movimiento
	var wants_to_run: bool = Input.is_key_pressed(KEY_SHIFT) and movement_dir.length() > 0.001
	
	if wants_to_run and not _exhausted:
		is_running = true
		stats.current_stamina = maxf(0.0, stats.current_stamina - (delta * 25.0)) # Drena 25/s
		if stats.current_stamina <= 0.0:
			_exhausted = true
			is_running = false
	else:
		is_running = false
		stats.current_stamina = minf(stats.max_stamina, stats.current_stamina + (delta * stats.stamina_recovery_rate))
		# Puede volver a correr si soltó Shift y tiene al menos 15% de stamina
		if not Input.is_key_pressed(KEY_SHIFT) and stats.current_stamina >= (stats.max_stamina * 0.15):
			_exhausted = false
			
	var effective_speed := max_speed * (run_speed_multiplier if is_running else 1.0)

	var desired_velocity: Vector2 = movement_dir * effective_speed
	if instant_movement:
		velocity = desired_velocity
	else:
		var accel: float = acceleration if movement_dir != Vector2.ZERO else friction
		velocity = velocity.move_toward(desired_velocity, accel * delta)
	move_and_slide()

	# ── Separación exacta por centro de círculo (post-movimiento) ────────────
	# NO usa física de motor (mask 2 = false). Calcula el overlap exacto
	# entre los círculos de colisión y corrige la posición del jugador.
	var my_center := global_position + Vector2(1.293, -13.0)
	for en in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(en): continue
		var ec := (en as Node2D).global_position + Vector2(0.0, -16.0)
		var diff := my_center - ec
		var d := diff.length()
		if d < 31.0 and d > 0.01:
			global_position += diff.normalized() * (31.0 - d)

	_update_aim()
	_update_facing()
	_update_animation()
	_update_fallout_egg(delta)

func _update_aim() -> void:
	var mouse_global: Vector2 = get_global_mouse_position()
	var aim_dir: Vector2 = (mouse_global - global_position)
	if aim_dir.length() > 0.001:
		if is_instance_valid(aim_ray):
			# Apunta el RayCast hacia el mouse para acciones/ataques
			aim_ray.target_position = aim_dir.normalized() * 1000.0

func _unhandled_input(event: InputEvent) -> void:
	# Durante diálogo, creación S.P.E.C.I.A.L. o disparo dirigido, esos paneles gestionan sus teclas
	if GameState.is_dialogue_open or GameState.is_char_creation_open or _targeted_open:
		return
	# ESC: cierra inventario si está abierto, si no abre/cierra pausa
	if event.is_action_pressed("ui_cancel"):
		if _inventory_open:
			_toggle_inventory()
		else:
			_toggle_pause()
		return
	if _paused:
		return
	if event.is_action_pressed("attack"):
		_perform_attack()
	elif event.is_action_pressed("interact"):
		_perform_interact()
	elif event.is_action_pressed("open_inventory"):
		_toggle_inventory()
	elif event.is_action_pressed("switch_weapon"):
		_cycle_weapon()
	elif event.is_action_pressed("reload_weapon"):
		_perform_reload()
	elif event is InputEventKey and event.pressed and not event.is_echo() and event.physical_keycode == KEY_F:
		_toggle_fire_mode()
	elif event is InputEventKey and event.pressed and not event.is_echo() and event.physical_keycode == KEY_V:
		_open_targeted_shots()
	elif event is InputEventKey and event.pressed and not event.is_echo() and event.physical_keycode == KEY_C:
		_open_char_creation()
	elif event is InputEventKey and event.pressed and not event.is_echo() and event.physical_keycode == KEY_F3:
		_toggle_debug_hud_mode()

func _toggle_inventory() -> void:
	if _inventory_open:
		AudioManager.play_sfx("but_out", -4.0, 0.02)
		if is_instance_valid(_inventory_layer):
			_inventory_layer.queue_free()
			_inventory_layer = null
			_inventory_panel = null
		_inventory_open = false
		return

	AudioManager.play_sfx("but_in", -4.0, 0.02)
	_inventory_open = true
	_inventory_layer = CanvasLayer.new()
	_inventory_layer.layer = 80 # Encima de AttackHUD/CombatLog (64)
	get_tree().current_scene.add_child(_inventory_layer)

	var overlay := ColorRect.new()
	overlay.color = Color(0.0, 0.0, 0.0, 0.65)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_inventory_layer.add_child(overlay)

	_inventory_panel = InventoryWindowHD.new()
	_inventory_layer.add_child(_inventory_panel)
	_inventory_panel.setup(inventory, stats)
	_inventory_panel.closed.connect(func():
		_inventory_open = false
		if is_instance_valid(_inventory_layer):
			_inventory_layer.queue_free()
			_inventory_layer = null
			_inventory_panel = null
	)

func _toggle_pause() -> void:
	if _paused:
		# ya lo cierra la PauseMenu internamente
		return
	_paused = true
	AudioManager.play_sfx("menu_click", -3.0, 0.02)
	get_tree().paused = true

	_pause_layer = CanvasLayer.new()
	_pause_layer.layer = 100
	_pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().current_scene.add_child(_pause_layer)

	var menu := PauseMenu.new()
	_pause_layer.add_child(menu)
	menu.resumed.connect(func():
		_paused = false
		get_tree().paused = false
		if is_instance_valid(_pause_layer):
			_pause_layer.queue_free()
			_pause_layer = null
	)

func _apply_armor_stats() -> void:
	## Sincroniza damage_threshold y damage_resistance del jugador
	## con la armadura equipada en slot_armor. Se llama al cambiar el inventario.
	if inventory == null or stats == null:
		return
	if inventory.slot_armor != null:
		stats.damage_threshold = inventory.slot_armor.armor_dt
		stats.damage_resistance = inventory.slot_armor.armor_dr
	else:
		stats.damage_threshold = 0
		stats.damage_resistance = 0.0
	stats.stats_changed.emit()

func _setup_animated_sprite() -> void:
	var frames := SpriteFrames.new()
	if use_spritesheet:
		_build_from_spritesheet(frames)
	else:
		_build_from_folders(frames)
	# Agrega (o sobrescribe) animaciones idle_<dir> desde PNGs sueltos si existen
	_add_directional_idle_from_images(frames)
	# Agrega animaciones walk_<dir> desde PNGs sueltos si existen
	_add_directional_walk_from_images(frames)
	# Agrega animaciones punch_<dir> desde PNGs sueltos si existen
	_add_directional_punch_from_images(frames)
	# Agrega animaciones run_<dir> desde carpetas left_run/, right_run/, etc.
	_add_directional_run_from_images(frames)
	
	sprite.sprite_frames = frames
	# Reproducir solo si existe y tiene frames
	if use_spritesheet:
		if frames.has_animation("idle") and frames.get_frame_count("idle") > 0:
			sprite.play("idle")
	else:
		if frames.has_animation("idle_S") and frames.get_frame_count("idle_S") > 0:
			sprite.play("idle_S")
	# ── Calibrar posición Y para Y-Sort correcto ──────────────
	_apply_sprite_feet_offset()

func _apply_sprite_feet_offset() -> void:
	## Si sprite_feet_from_bottom == 0 (default), NO modifica sprite.position
	## y usa el valor seteado desde el editor 2D.
	## Cuando se asigna un valor > 0, posiciona el sprite para que los pies
	## queden en y=0 del CharacterBody2D (correcto para Y-Sort).
	if sprite_feet_from_bottom == 0.0:
		# Modo diagnóstico: calcula y muestra el valor recomendado
		var _frames := sprite.sprite_frames
		if _frames != null:
			var _ref := ""
			for _a in ["idle_S", "idle_s", "idle"]:
				if _frames.has_animation(_a) and _frames.get_frame_count(_a) > 0:
					_ref = _a
					break
			if _ref.is_empty() and not _frames.get_animation_names().is_empty():
				_ref = _frames.get_animation_names()[0]
			if not _ref.is_empty():
				var _tex := _frames.get_frame_texture(_ref, 0)
				if _tex:
					var _fh := float(_tex.get_height()) * sprite.scale.y
					var _suggested := _fh * 0.5 + sprite.position.y
					print("[YSort] Frame escalado: %.1fpx | sprite.position.y actual: %.1f" % [_fh, sprite.position.y])
					print("[YSort] ► sprite_feet_from_bottom sugerido: %.1f" % _suggested)
		return # Respetar el valor del editor
	var frames := sprite.sprite_frames
	if frames == null:
		return
	var ref_anim := ""
	for a in ["idle_S", "idle_s", "idle"]:
		if frames.has_animation(a) and frames.get_frame_count(a) > 0:
			ref_anim = a
			break
	if ref_anim.is_empty():
		var all := frames.get_animation_names()
		if all.is_empty():
			return
		ref_anim = all[0]
	var tex := frames.get_frame_texture(ref_anim, 0)
	if tex == null:
		return
	var frame_h := float(tex.get_height()) * sprite.scale.y
	if frame_h <= 0.0:
		return
	sprite.centered = true
	sprite.position.y = - (frame_h * 0.5 - sprite_feet_from_bottom)

func _build_from_spritesheet(frames: SpriteFrames) -> void:
	var res := load(sheet_path)
	if res == null:
		return
	# Caso A: GIF como AnimatedTexture (secuencia de frames ya animados)
	if res is AnimatedTexture:
		var anim_tex := res as AnimatedTexture
		# Extrae frames de rangos para idle y walk como Textures independientes
		frames.add_animation("idle")
		frames.set_animation_loop("idle", true)
		for i in range(gif_idle_count):
			var idx := gif_idle_start + i
			var sub := anim_tex.get_frame_texture(idx)
			if sub:
				frames.add_frame("idle", sub)
		frames.set_animation_speed("idle", idle_speed_fps)

		frames.add_animation("walk")
		frames.set_animation_loop("walk", true)
		for i in range(gif_walk_count):
			var idx2 := gif_walk_start + i
			var sub2 := anim_tex.get_frame_texture(idx2)
			if sub2:
				frames.add_frame("walk", sub2)
		frames.set_animation_speed("walk", walk_speed_fps)
		return

	# Caso B: imagen/atlas (PNG o imagen estática)
	var tex := res as Texture2D
	if tex == null:
		return

	# Quita fondo por color key si procede
	if remove_bg_colorkey:
		var img := tex.get_image()
		if colorkey_sample_from_corner:
			bg_color = img.get_pixel(0, 0)
		img.convert(Image.FORMAT_RGBA8)
		var w := img.get_width()
		var h := img.get_height()
		for ypx in range(h):
			for xpx in range(w):
				var c := img.get_pixel(xpx, ypx)
				if _color_close(c, bg_color, colorkey_tolerance):
					img.set_pixel(xpx, ypx, Color(0, 0, 0, 0))
		tex = ImageTexture.create_from_image(img)

	# Si se usa grid, intenta deducir frame_size si está en cero
	if use_grid_layout and (frame_size.x <= 0 or frame_size.y <= 0) and frames_per_row > 0 and grid_rows > 0:
		frame_size = Vector2i(tex.get_width() / frames_per_row, tex.get_height() / grid_rows)

	# Idle (8 direcciones)
	frames.add_animation("idle")
	frames.set_animation_loop("idle", true)
	for frame_idx in range(idle_frame_count):
		var y := sheet_margin.y + idle_row * (frame_size.y + sheet_spacing.y)
		var x := sheet_margin.x + frame_idx * (frame_size.x + sheet_spacing.x)
		var region := Rect2i(Vector2i(x, y), frame_size)
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(region)
		frames.add_frame("idle", at)
	frames.set_animation_speed("idle", idle_speed_fps)

	# Walk (5 filas x 8 columnas = 40 frames total)
	frames.add_animation("walk")
	frames.set_animation_loop("walk", true)
	for frame_idx in range(walk_frame_count):
		var row := int(float(frame_idx) / float(frames_per_row)) + walk_start_row
		var col := frame_idx % frames_per_row
		var y_walk := sheet_margin.y + row * (frame_size.y + sheet_spacing.y)
		var x2 := sheet_margin.x + col * (frame_size.x + sheet_spacing.x)
		var region2 := Rect2i(Vector2i(x2, y_walk), frame_size)
		var at2 := AtlasTexture.new()
		at2.atlas = tex
		at2.region = Rect2(region2)
		frames.add_frame("walk", at2)
	frames.set_animation_speed("walk", walk_speed_fps)

	# Hit opcional
	if hit_row >= 0 and hit_frame_count > 0:
		var added := 0
		var y_hit := sheet_margin.y + hit_row * (frame_size.y + sheet_spacing.y)
		frames.add_animation("hit")
		frames.set_animation_loop("hit", false)
		for i in range(frames_per_row):
			if added >= hit_frame_count:
				break
			var xh := sheet_margin.x + i * (frame_size.x + sheet_spacing.x)
			var r3 := Rect2i(Vector2i(xh, y_hit), frame_size)
			var at3 := AtlasTexture.new()
			at3.atlas = tex
			at3.region = Rect2(r3)
			frames.add_frame("hit", at3)
			added += 1
		frames.set_animation_speed("hit", hit_speed_fps)

func _build_from_folders(frames: SpriteFrames) -> void:
	# Si existen subcarpetas por dirección, úsalo; de lo contrario, usa frames directamente en la carpeta raíz por estado
	for state in ["idle", "walk"]:
		var base_path := idle_base_path if state == "idle" else walk_base_path
		var has_directional := false
		var base_dir := DirAccess.open(base_path)
		if base_dir:
			for dir_key in ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]:
				var folder_name: String = String(direction_folders.get(dir_key, dir_key))
				if base_dir.dir_exists(folder_name):
					has_directional = true
					break
		if has_directional:
			for dir_key in ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]:
				var anim_name_dir: String = state + "_" + dir_key
				frames.add_animation(anim_name_dir)
				frames.set_animation_loop(anim_name_dir, state == "walk")
				var folder_name2: String = String(direction_folders.get(dir_key, dir_key))
				var dir_folder: String = base_path + "/" + folder_name2
				var files_dir: Array = _list_pngs(dir_folder)
				for file_path in files_dir:
					var tex_dir: Texture2D = load(file_path) as Texture2D
					if tex_dir:
						frames.add_frame(anim_name_dir, tex_dir)
				if frames.get_frame_count(anim_name_dir) == 0:
					frames.set_animation_speed(anim_name_dir, 6)
				else:
					frames.set_animation_speed(anim_name_dir, 10 if state == "walk" else 6)
		else:
			# Para walk, buscar frames numerados en la carpeta up_walk
			if state == "walk":
				_build_walk_animations_from_up_walk(frames)
			else:
				var anim_name_simple: String = state
				frames.add_animation(anim_name_simple)
				frames.set_animation_loop(anim_name_simple, state == "walk")
				var files_simple: Array = _list_pngs(base_path)
				for file_path in files_simple:
					var tex_simple: Texture2D = load(file_path) as Texture2D
					if tex_simple:
						frames.add_frame(anim_name_simple, tex_simple)
				frames.set_animation_speed(anim_name_simple, 10 if state == "walk" else 6)

func _list_pngs(folder_path: String) -> Array:
	var results: Array = []
	var dir := DirAccess.open(folder_path)
	if dir:
		dir.list_dir_begin()
		var fname := dir.get_next()
		while fname != "":
			if !dir.current_is_dir() and fname.to_lower().ends_with(".png"):
				results.append(folder_path + "/" + fname)
			fname = dir.get_next()
		dir.list_dir_end()
	results.sort() # orden consistente
	return results

func _color_close(a: Color, b: Color, tol: float) -> bool:
	return abs(a.r - b.r) <= tol and abs(a.g - b.g) <= tol and abs(a.b - b.b) <= tol

func _update_facing() -> void:
	var is_diagonal: bool = abs(movement_dir.x) > 0.15 and abs(movement_dir.y) > 0.15
	var was_diagonal: bool = abs(_prev_movement_dir.x) > 0.15 and abs(_prev_movement_dir.y) > 0.15

	if movement_dir.length() > 0.01:
		if is_diagonal:
			# Movimiento diagonal real: actualizar y reiniciar timer
			_diagonal_hold_timer = DIAGONAL_HOLD_DURATION
			var dir_key: String = _dir_to_key(movement_dir)
			facing_vector = DIRECTIONS.get(dir_key, Vector2.DOWN)
		elif was_diagonal and _diagonal_hold_timer > 0.0:
			# Se soltó una tecla del diagonal pero el timer aún no expiró:
			# mantener el facing diagonal anterior para que el idle sea correcto
			pass
		else:
			# Movimiento cardinal normal
			var dir_key: String = _dir_to_key(movement_dir)
			facing_vector = DIRECTIONS.get(dir_key, Vector2.DOWN)

	_prev_movement_dir = movement_dir

func _dir_to_key(dir_vec: Vector2) -> String:
	# Mapea el vector a la dirección 8-way más cercana
	var best_key: String = "S"
	var best_dot: float = - INF
	for key in DIRECTIONS.keys():
		var d: Vector2 = DIRECTIONS[key] as Vector2
		var dot: float = d.dot(dir_vec)
		if dot > best_dot:
			best_dot = dot
			best_key = key
	return best_key

## Devuelve el nombre de la mejor animación idle disponible para dir_key.
## Si idle_NW no tiene frames, prueba idle_W → idle_N → cualquier idle_*
func _get_best_idle(dir_key: String) -> String:
	# Prioridades de fallback por dirección
	var fallbacks: Dictionary = {
		"NW": ["NW", "W", "N"],
		"SW": ["SW", "W", "S"],
		"NE": ["NE", "E", "N"],
		"SE": ["SE", "E", "S"],
		"N": ["N", "NE", "NW"],
		"S": ["S", "SE", "SW"],
		"W": ["W", "NW", "SW"],
		"E": ["E", "NE", "SE"],
	}
	var priority: Array = fallbacks.get(dir_key, [dir_key])
	
	# Priority 1: idle_weapon_<dir> si hay arma
	var check_w := (equipped_weapon != null and equipped_weapon.weapon_name != "Puños")
	if check_w:
		for candidate in priority:
			var anim := "idle_weapon_" + str(candidate)
			if sprite.sprite_frames.has_animation(anim) and sprite.sprite_frames.get_frame_count(anim) > 0:
				return anim
				
	# Priority 2: idle_<dir> normal
	for candidate in priority:
		var anim := "idle_" + str(candidate)
		if sprite.sprite_frames.has_animation(anim) and sprite.sprite_frames.get_frame_count(anim) > 0:
			return anim
	# Último recurso: cualquier idle_* con frames
	for anim in sprite.sprite_frames.get_animation_names():
		if str(anim).begins_with("idle_") and sprite.sprite_frames.get_frame_count(anim) > 0:
			return str(anim)
	return ""

func _update_animation() -> void:
	if sprite.sprite_frames == null:
		return
	
	if _is_reloading:
		var dir_key := _dir_to_key(facing_vector)
		var reload_anim := "reload_" + dir_key
		if sprite.sprite_frames.has_animation(reload_anim) and sprite.sprite_frames.get_frame_count(reload_anim) > 0:
			if sprite.animation != reload_anim:
				sprite.play(reload_anim)
			return
		else:
			_is_reloading = false

	# Si está desenfundando o guardando, mantener la animación de draw
	if _is_drawing or _is_holstering:
		var dir_key := _dir_to_key(facing_vector)
		var draw_anim := "draw_" + dir_key
		if sprite.sprite_frames.has_animation(draw_anim) and sprite.sprite_frames.get_frame_count(draw_anim) > 0:
			if sprite.animation != draw_anim:
				if _is_holstering:
					sprite.play_backwards(draw_anim)
				else:
					sprite.play(draw_anim)
			return
		else:
			_is_drawing = false
			_is_holstering = false

	# Si está disparando, priorizar animación actual (single_<dir> o shoot_<dir>)
	if _is_shooting:
		var dir_key := _dir_to_key(facing_vector)
		var single_anim := "single_" + dir_key
		var shoot_anim := "shoot_" + dir_key
		var want_single := equipped_weapon != null and equipped_weapon.burst_count > 1 and not _burst_mode_enabled
		var active_shoot := single_anim if (want_single and sprite.sprite_frames.has_animation(single_anim) and sprite.sprite_frames.get_frame_count(single_anim) > 0) else shoot_anim
		if sprite.sprite_frames.has_animation(active_shoot) and sprite.sprite_frames.get_frame_count(active_shoot) > 0:
			if sprite.animation != active_shoot:
				sprite.play(active_shoot)
			return
		else:
			_is_shooting = false # No hay animación, cancelar estado
	
	# Si está golpeando, priorizar animación de punch
	if is_punching:
		var dir_key := _dir_to_key(facing_vector)
		var punch_anim := "punch_" + dir_key
		
		# Permitir punch en cualquier dirección que tenga animación disponible
		if sprite.sprite_frames.has_animation(punch_anim) and sprite.sprite_frames.get_frame_count(punch_anim) > 0:
			if sprite.animation != punch_anim:
				sprite.play(punch_anim)
			return
		else:
			# Para otras direcciones, usar idle y terminar punch
			var idle_anim := "idle_" + dir_key
			if sprite.sprite_frames.has_animation(idle_anim) and sprite.sprite_frames.get_frame_count(idle_anim) > 0:
				sprite.play(idle_anim)
			is_punching = false
			return
	
	var moving := movement_dir.length() > 0.01
	
	# Usar walk_<dir> cuando se mueve, idle_<dir> cuando está quieto.
	# Truco clásico para N/S (sin sprites extra): alternar diagonales NW<->NE y SW<->SE al caminar/correr.
	var dir_key := _dir_to_key(facing_vector)
	var anim_name: String
	var preserve_frame := false
	
	if moving:
		if dir_key == "N" or dir_key == "S":
			_ns_toggle_timer += get_physics_process_delta_time()
			if _ns_toggle_timer >= 0.36:
				_ns_toggle_timer = 0.0
				_ns_use_right = not _ns_use_right
				preserve_frame = true
			dir_key = ("NE" if _ns_use_right else "NW") if dir_key == "N" else ("SE" if _ns_use_right else "SW")
		else:
			_ns_toggle_timer = 0.0
		if is_running:
			# Intentar run_<dir>, fallback a walk_<dir>, fallback a idle_<dir>
			anim_name = "run_" + dir_key
			if not (sprite.sprite_frames.has_animation(anim_name) and sprite.sprite_frames.get_frame_count(anim_name) > 0):
				anim_name = "walk_" + dir_key
		else:
			anim_name = "walk_" + dir_key
		# Fallback final a idle si tampoco existe walk
		if not (sprite.sprite_frames.has_animation(anim_name) and sprite.sprite_frames.get_frame_count(anim_name) > 0):
			anim_name = _get_best_idle(dir_key)
	else:
		_ns_toggle_timer = 0.0
		anim_name = _get_best_idle(dir_key)
	
	if anim_name != "" and sprite.sprite_frames.has_animation(anim_name) and sprite.sprite_frames.get_frame_count(anim_name) > 0:
		if sprite.animation != anim_name:
			if preserve_frame:
				var prev_f := sprite.frame
				var prev_p := sprite.frame_progress
				sprite.play(anim_name)
				var max_f := maxi(sprite.sprite_frames.get_frame_count(anim_name) - 1, 0)
				sprite.set_frame_and_progress(mini(prev_f, max_f), prev_p)
			else:
				sprite.play(anim_name)
	elif sprite.sprite_frames.has_animation("idle") and sprite.sprite_frames.get_frame_count("idle") > 0:
		if sprite.animation != "idle":
			sprite.play("idle")

func _perform_attack() -> void:
	if _is_dead:
		return
		
	# ── Girar hacia el objetivo antes de atacar ───────────
	var target_mouse := get_global_mouse_position()
	var dir_to_mouse := (target_mouse - global_position).normalized()
	if dir_to_mouse.length() > 0.1:
		facing_vector = dir_to_mouse
		_update_animation() # Forzar actualización visual del giro

	# ── Cooldown check (basado en Agilidad) ─────────────
	if not _can_attack:
		return

	# ── Line of Sight: el RayCast verifica obstáculos, no determina el hit ──
	var target_stats: CharacterStats = null
	var target_node: Node = null
	var hit_world_pos: Vector2 = global_position + Vector2(0, -30)

	if is_instance_valid(aim_ray):
		aim_ray.force_raycast_update()
		if aim_ray.is_colliding():
			var col := aim_ray.get_collider()
			if col.is_in_group("enemy"):
				target_node = col
				target_stats = col.get("stats") as CharacterStats
				hit_world_pos = col.global_position + Vector2(0, -30)

	# ── Fallback por proximidad (cubre casos donde el RayCast falla) ──────
	# Si el RayCast no detectó enemigo, buscamos el más cercano dentro del
	# rango cuerpo a cuerpo. Esto es más robusto que depender de un rayo
	# que puede no colisionar por la forma o las capas del enemigo.
	if target_stats == null:
		var melee_range: float = (equipped_weapon.range_px if equipped_weapon else 80.0) * 1.5
		var closest_dist: float = melee_range
		for en in get_tree().get_nodes_in_group("enemy"):
			if not is_instance_valid(en):
				continue
				
			# Validar si el enemigo está frente al personaje (Cono de ~145°)
			var dir_to_en := global_position.direction_to(en.global_position)
			var facing_dir := facing_vector.normalized()
			if facing_dir.dot(dir_to_en) < 0.3:
				continue # Está detrás o muy de lado, ignorar
				
			var en_stats := en.get("stats") as CharacterStats
			if en_stats == null or en_stats.is_dead():
				continue
			var dist := global_position.distance_to((en as Node2D).global_position)
			if dist < closest_dist:
				closest_dist = dist
				target_node = en
				target_stats = en_stats
				hit_world_pos = (en as Node2D).global_position + Vector2(0, -30)

	# ── Verificar munición ANTES de consumir cooldown (armas de fuego) ──
	if equipped_weapon and equipped_weapon.is_ranged and equipped_weapon.ammo_type != "":
		if equipped_weapon.current_clip <= 0:
			var scene := get_tree().current_scene
			var msg := "Cargador vacio - R para recargar"
			var col := Color(1.0, 0.4, 0.2)
			if scene:
				FloatingLabel.spawn(scene, global_position + Vector2(0, -30), msg, col)
			if _combat_log:
				_combat_log.add_entry(msg, col)
			return # Sin cooldown: intenta atacar pero no puede

	# ── Activar cooldown ─────────────────────────────────────────────────
	_can_attack = false
	_attack_timer = stats.attack_cooldown if stats else 1.5

	# ── Rama: ARMA DE FUEGO (tiro único o ráfaga) ────────────────────────
	if equipped_weapon and equipped_weapon.is_ranged:
		var use_burst := equipped_weapon.burst_count > 1 and _burst_mode_enabled
		var max_burst := maxi(equipped_weapon.burst_count, 1) if use_burst else 1
		var shots_to_fire := max_burst
		if equipped_weapon.ammo_type != "":
			shots_to_fire = mini(max_burst, equipped_weapon.current_clip)
			equipped_weapon.current_clip -= shots_to_fire
			_sync_equipped_weapon_clip()

		# Animación: si está en tiro único y existe single_<dir> (5 frames), usarla; si no, shoot_<dir>
		var dir_key := _dir_to_key(facing_vector)
		var single_anim := "single_" + dir_key
		var shoot_anim := "shoot_" + dir_key
		var chosen_anim := single_anim if (not use_burst and sprite.sprite_frames.has_animation(single_anim) and sprite.sprite_frames.get_frame_count(single_anim) > 0) else shoot_anim
		if sprite.sprite_frames.has_animation(chosen_anim) and \
				sprite.sprite_frames.get_frame_count(chosen_anim) > 0:
			sprite.sprite_frames.set_animation_speed(chosen_anim, 14.0 if use_burst else 9.0)
			_is_shooting = true
			sprite.play(chosen_anim)

		var scene := get_tree().current_scene
		if shots_to_fire == 1:
			_trigger_muzzle_juice(facing_vector)
			var result: Dictionary
			if target_stats != null:
				var dist := global_position.distance_to((target_node as Node2D).global_position)
				result = CombatSystem.resolve_ranged_attack(stats, target_stats, equipped_weapon, dist)
				if result["hit"] and result["damage_final"] > 0:
					target_stats.apply_final_damage(result["damage_final"])
					if target_stats.is_dead() and target_node.has_method("die"):
						target_node.die()
			else:
				result = {"message": "[Aire] Disparo al vacío", "color": Color(0.55, 0.55, 0.55)}
			if scene:
				FloatingLabel.spawn(scene, hit_world_pos, result["message"], result["color"])
			if _combat_log:
				_combat_log.add_entry(result["message"], result["color"])
		else:
			# Ráfaga en cono escalonada + fogonazo y casquillos (sin sacudida de cámara)
			_fire_burst_sequence(shots_to_fire, target_node, target_stats, hit_world_pos, equipped_weapon)
		return

	# ── Rama: MELÉ / PUÑOS ─────────────────────────────────────────────
	# Activar animación de golpe si existe, o idle como fallback
	var dir_key := _dir_to_key(facing_vector)
	var punch_anim := "punch_" + dir_key
	if sprite.sprite_frames.has_animation(punch_anim) and \
			sprite.sprite_frames.get_frame_count(punch_anim) > 0:
		is_punching = true
		sprite.play(punch_anim)
	# else: sin animación de punch — el combate igual se resuelve

	# ── Resolver combate ─────────────────────────────────────────────────
	var result: Dictionary
	if target_stats != null:
		# Ataque contra un enemigo real
		result = CombatSystem.resolve_melee_attack(stats, target_stats, equipped_weapon)
		if result["hit"] and result["damage_final"] > 0:
			# damage_final ya tiene DT/DR aplicados por CombatSystem — pasar directo
			target_stats.apply_final_damage(result["damage_final"])
			if target_stats.is_dead() and target_node.has_method("die"):
				target_node.die()
		print("COMBATE: ", result["message"])
	else:
		# Sin objetivo — modo entrenamiento (muestra el sistema funcionando)
		result = CombatSystem.resolve_training_attack(stats, equipped_weapon)
		result["message"] = "[Aire]  " + result["message"]
		print("ENTRENAMIENTO: ", result["message"])

	# ── Texto flotante + Combat Log ───────────────────────────────────────
	var melee_scene := get_tree().current_scene
	if melee_scene:
		FloatingLabel.spawn(melee_scene, hit_world_pos, result["message"], result["color"])
	if _combat_log:
		_combat_log.add_entry(result["message"], result["color"])

func _toggle_fire_mode() -> void:
	if not equipped_weapon or not equipped_weapon.is_ranged or equipped_weapon.burst_count <= 1:
		return
	_burst_mode_enabled = not _burst_mode_enabled
	AudioManager.play_sfx("ui_click", -4.0, 0.03)
	var msg := ("Modo: RÁFAGA (%d)" % equipped_weapon.burst_count) if _burst_mode_enabled else "Modo: TIRO A TIRO"
	var col := Color(1.0, 0.78, 0.25) if _burst_mode_enabled else Color(0.65, 0.92, 1.0)
	var sc := get_tree().current_scene
	if sc:
		FloatingLabel.spawn(sc, global_position + Vector2(0, -48), msg, col)
	EventBus.fire_mode_changed.emit(_burst_mode_enabled, equipped_weapon.burst_count)
	EventBus.combat_message.emit(msg, col)


# ─────────────────────────────────────────────────────────
#   Targeted Shots (V) — Cámara lenta + selector de zona (fallout2-ce)
# ─────────────────────────────────────────────────────────
func _open_targeted_shots() -> void:
	if _is_dead or _paused or _inventory_open or _targeted_open or is_punching or _is_shooting or _is_reloading or _is_drawing or _is_holstering:
		return
	if not _can_attack:
		return
	var weapon := equipped_weapon if equipped_weapon != null else WeaponData.make_fists()
	if weapon.is_ranged and weapon.ammo_type != "" and weapon.current_clip <= 0:
		var sc0 := get_tree().current_scene
		if sc0:
			FloatingLabel.spawn(sc0, global_position + Vector2(0, -42), "Cargador vacío - R para recargar", Color(1.0, 0.4, 0.2))
		return
	if stats != null and stats.current_stamina < 15.0:
		var sc1 := get_tree().current_scene
		if sc1:
			FloatingLabel.spawn(sc1, global_position + Vector2(0, -42), "Sin STA suficiente (15)", Color(0.95, 0.75, 0.25))
		return

	var max_range := maxf(weapon.range_px * 1.45, 260.0) if weapon.is_ranged else maxf(weapon.range_px * 1.8, 120.0)
	var mouse_pos := get_global_mouse_position()
	var valid_targets: Array[Node2D] = []
	for en in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(en) or not (en is Node2D):
			continue
		var en_stats := en.get("stats") as CharacterStats
		if en_stats == null or en_stats.is_dead():
			continue
		if global_position.distance_to((en as Node2D).global_position) <= max_range:
			valid_targets.append(en as Node2D)

	if valid_targets.is_empty():
		var sc2 := get_tree().current_scene
		if sc2:
			FloatingLabel.spawn(sc2, global_position + Vector2(0, -42), "Sin enemigos en rango", Color(0.75, 0.75, 0.75))
		return

	# Ordenar por cercanía al cursor para seleccionar directo al enemigo bajo el mouse
	valid_targets.sort_custom(func(a: Node2D, b: Node2D) -> bool:
		return a.global_position.distance_squared_to(mouse_pos) < b.global_position.distance_squared_to(mouse_pos)
	)

	_targeted_open = true
	Engine.time_scale = 0.12 # Cámara lenta táctica en tiempo real
	AudioManager.play_sfx("but_in", -4.0, 0.02)

	_targeted_layer = CanvasLayer.new()
	_targeted_layer.layer = 85
	_targeted_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().current_scene.add_child(_targeted_layer)

	var panel := TargetedShotPanel.new()
	_targeted_layer.add_child(panel)
	panel.setup(stats, weapon, global_position, valid_targets, 0)
	panel.cancelled.connect(_close_targeted_shots)
	panel.location_selected.connect(func(target: Node2D, hit_location: int):
		_close_targeted_shots()
		_execute_targeted_attack(target, hit_location)
	)


func _close_targeted_shots() -> void:
	Engine.time_scale = 1.0
	_targeted_open = false
	if is_instance_valid(_targeted_layer):
		_targeted_layer.queue_free()
		_targeted_layer = null


func _execute_targeted_attack(target_node: Node2D, hit_location: int) -> void:
	if _is_dead or not is_instance_valid(target_node):
		return
	var target_stats := target_node.get("stats") as CharacterStats
	if target_stats == null or target_stats.is_dead():
		return

	var weapon := equipped_weapon if equipped_weapon != null else WeaponData.make_fists()
	var dir_to_target := (target_node.global_position - global_position).normalized()
	if dir_to_target.length() > 0.05:
		facing_vector = dir_to_target
		_update_animation()

	# Costo extra de Disparo Dirigido (equivalente al +1 PA de Fallout 2)
	_can_attack = false
	_attack_timer = (stats.attack_cooldown if stats else 1.5) * 1.35
	if stats != null:
		stats.current_stamina = maxf(0.0, stats.current_stamina - 15.0)
		EventBus.player_stamina_changed.emit(stats.current_stamina, stats.max_stamina)

	var hit_world_pos := target_node.global_position + Vector2(0, -34)
	var result: Dictionary
	var dir_key := _dir_to_key(facing_vector)

	if weapon.is_ranged:
		if weapon.ammo_type != "":
			weapon.current_clip = maxi(0, weapon.current_clip - 1)
			_sync_equipped_weapon_clip()
		var single_anim := "single_" + dir_key
		var shoot_anim := "shoot_" + dir_key
		var chosen_anim := single_anim if (sprite.sprite_frames.has_animation(single_anim) and sprite.sprite_frames.get_frame_count(single_anim) > 0) else shoot_anim
		if sprite.sprite_frames.has_animation(chosen_anim) and sprite.sprite_frames.get_frame_count(chosen_anim) > 0:
			sprite.sprite_frames.set_animation_speed(chosen_anim, 9.0)
			_is_shooting = true
			sprite.play(chosen_anim)
		_trigger_muzzle_juice(facing_vector)
		var dist := global_position.distance_to(target_node.global_position)
		result = CombatSystem.resolve_ranged_attack(stats, target_stats, weapon, dist, hit_location)
	else:
		var punch_anim := "punch_" + dir_key
		if sprite.sprite_frames.has_animation(punch_anim) and sprite.sprite_frames.get_frame_count(punch_anim) > 0:
			is_punching = true
			sprite.play(punch_anim)
		AudioManager.play_sfx("punch_swing", -3.0, 0.05)
		result = CombatSystem.resolve_melee_attack(stats, target_stats, weapon, hit_location)

	if result["hit"] and result["damage_final"] > 0:
		target_stats.apply_final_damage(result["damage_final"])
		if target_stats.is_dead() and target_node.has_method("die"):
			target_node.die()
		elif not str(result.get("status_effect", "")).is_empty() and target_node.has_method("apply_targeted_effect"):
			target_node.apply_targeted_effect(str(result["status_effect"]))

	var sc := get_tree().current_scene
	if sc:
		FloatingLabel.spawn(sc, hit_world_pos, result["message"], result["color"])
	if _combat_log:
		_combat_log.add_entry(result["message"], result["color"])
	else:
		EventBus.combat_message.emit(result["message"], result["color"])


func _ensure_gun_juice_nodes() -> void:
	if _casing_particles == null:
		_casing_particles = PlayerCombat.create_casing_particles()
		add_child(_casing_particles)
	if _muzzle_light == null:
		_muzzle_light = PlayerCombat.create_muzzle_light()
		add_child(_muzzle_light)


func _trigger_muzzle_juice(dir: Vector2) -> void:
	_ensure_gun_juice_nodes()
	PlayerCombat.trigger_muzzle_juice(self, _muzzle_light, _casing_particles, dir)
	if equipped_weapon and equipped_weapon.burst_count > 1 and _burst_mode_enabled:
		AudioManager.play_sfx("smg_shot", -3.0, 0.05)
	else:
		AudioManager.play_sfx("pistol_shot", -2.0, 0.05)


func _get_enemies_in_burst_cone(weapon: WeaponData) -> Array:
	return PlayerCombat.get_enemies_in_burst_cone(self, facing_vector, weapon.range_px)


func _fire_burst_sequence(shots: int, target_node: Node, target_stats: CharacterStats, hit_world_pos: Vector2, weapon: WeaponData) -> void:
	var burst_scene := get_tree().current_scene
	for i in range(shots):
		if i > 0:
			await get_tree().create_timer(0.075).timeout
		if not is_instance_valid(self) or _is_dead:
			return
		_trigger_muzzle_juice(facing_vector)
		# Cono de ráfaga: puede repartir balas entre varios enemigos en el cono frontal
		var cone_enemies := _get_enemies_in_burst_cone(weapon)
		var cur_node: Node = target_node
		var cur_stats: CharacterStats = target_stats
		var cur_pos := hit_world_pos
		if not cone_enemies.is_empty():
			cur_node = cone_enemies[randi() % cone_enemies.size()]
			cur_stats = cur_node.get("stats") as CharacterStats
			cur_pos = (cur_node as Node2D).global_position + Vector2(0, -30)
		var result: Dictionary
		if is_instance_valid(cur_node) and cur_stats != null and not cur_stats.is_dead():
			var dist := global_position.distance_to((cur_node as Node2D).global_position)
			result = CombatSystem.resolve_ranged_attack(stats, cur_stats, weapon, dist)
			if result["hit"] and result["damage_final"] > 0:
				cur_stats.apply_final_damage(result["damage_final"])
				if cur_stats.is_dead() and cur_node.has_method("die"):
					cur_node.die()
		elif cone_enemies.is_empty() and target_stats == null:
			result = {"message": "[Ráfaga %d/%d] Al vacío" % [i + 1, shots], "color": Color(0.55, 0.55, 0.55)}
		else:
			continue
		var jitter := Vector2(randf_range(-18.0, 18.0), -float(i % 5) * 12.0)
		if burst_scene:
			FloatingLabel.spawn(burst_scene, cur_pos + jitter, result["message"], result["color"])
		if _combat_log:
			_combat_log.add_entry("[Ráfaga %d/%d] %s" % [i + 1, shots, result["message"]], result["color"])

func _perform_reload() -> void:
	if _is_dead or is_punching or _is_shooting or _is_reloading:
		return
	if not equipped_weapon or not equipped_weapon.is_ranged or equipped_weapon.ammo_type == "":
		return
	
	var needed: int = equipped_weapon.clip_size - equipped_weapon.current_clip
	if needed <= 0:
		return # Cargador ya está lleno
		
	# Contar cuanta munición tenemos en el inventario de ese tipo
	var total_available := 0
	if inventory != null:
		for it in inventory.items:
			if it.item_type == ItemData.Type.AMMO and it.ammo_type == equipped_weapon.ammo_type:
				total_available += it.stack_size
			
	if total_available <= 0:
		var scene := get_tree().current_scene
		if scene:
			FloatingLabel.spawn(scene, global_position + Vector2(0, -30), "Sin munición", Color(1.0, 0.2, 0.2))
		return
		
	# Activar animación (el SFX suena sincronizado a mitad de la animación en _on_reload_frame_changed)
	var dir_key := _dir_to_key(facing_vector)
	var reload_anim := "reload_" + dir_key
	if sprite.sprite_frames.has_animation(reload_anim) and sprite.sprite_frames.get_frame_count(reload_anim) > 0:
		_is_reloading = true
		_reload_sfx_played = false
		if not sprite.frame_changed.is_connected(_on_reload_frame_changed):
			sprite.frame_changed.connect(_on_reload_frame_changed)
		sprite.play(reload_anim)
	else:
		# Si no hay animación configurada, recarga instantánea como fallback
		AudioManager.play_sfx("weapon_reload", -2.0, 0.02)
		_finish_reload()

func _on_reload_frame_changed() -> void:
	if not _is_reloading or _reload_sfx_played or sprite == null or sprite.sprite_frames == null:
		return
	var anim := sprite.animation
	if not anim.begins_with("reload_"):
		return
	var total := sprite.sprite_frames.get_frame_count(anim)
	var trigger_frame := maxi(1, int(total * 0.80)) # En SMG (16 frames) dispara en right_13/14 al encajar el cargador
	if sprite.frame >= trigger_frame:
		_reload_sfx_played = true
		AudioManager.play_sfx("weapon_reload", -2.0, 0.02)
		
func _finish_reload() -> void:
	if not equipped_weapon: return
	var needed: int = equipped_weapon.clip_size - equipped_weapon.current_clip
	var to_load := 0
	
	# Restar del inventario
	if inventory != null:
		var size = inventory.items.size()
		for i in range(size - 1, -1, -1):
			var it: ItemData = inventory.items[i]
			if it.item_type == ItemData.Type.AMMO and it.ammo_type == equipped_weapon.ammo_type:
				var take = mini(needed, it.stack_size)
				inventory.remove_item(it, take) # Actualiza inventario visualmente
				to_load += take
				needed -= take
				if needed <= 0:
					break
				
	equipped_weapon.current_clip += to_load
	_sync_equipped_weapon_clip()
	if _combat_log:
		_combat_log.add_entry("Recarga completa", Color(0.4, 1.0, 0.4))
	
func _sync_equipped_weapon_clip() -> void:
	if _weapon_slot == 1 and inventory != null and inventory.slot_item1 != null:
		inventory.slot_item1.current_clip = equipped_weapon.current_clip
	elif _weapon_slot == 2 and inventory != null and inventory.slot_item2 != null:
		inventory.slot_item2.current_clip = equipped_weapon.current_clip

func _perform_interact() -> void:
	var mouse_pos = get_global_mouse_position()
	var nearby_objects = get_tree().get_nodes_in_group("interactable")
	if nearby_objects.is_empty():
		return

	for obj in nearby_objects:
		if obj.has_method("is_click_inside") and obj.is_click_inside(mouse_pos):
			if obj.has_method("interact_from_player"):
				obj.interact_from_player()
				return

# Construye animaciones idle_<dir> a partir de PNGs en idle_images_path
func _add_directional_idle_from_images(frames: SpriteFrames) -> void:
	var filename_by_dir: Dictionary = {
		"S": "down_right.png", # fallback si no hay down
		"SW": "down_left.png",
		"SE": "down_right.png",
		"W": "left.png",
		"E": "right.png",
		"NW": "up_left.png",
		"NE": "up_right.png",
		"N": "up_right.png" # fallback si no hay up
	}
	for key_variant in filename_by_dir.keys():
		var key: String = String(key_variant)
		var file_path := idle_images_path + "/" + String(filename_by_dir[key])
		if FileAccess.file_exists(file_path):
			var tex: Texture2D = load(file_path) as Texture2D
			if tex:
				var anim_name: String = "idle_" + key
				if frames.has_animation(anim_name):
					frames.remove_animation(anim_name)
				frames.add_animation(anim_name)
				frames.set_animation_loop(anim_name, false)
				frames.add_frame(anim_name, tex)
				frames.set_animation_speed(anim_name, idle_speed_fps)

# Construye animaciones walk_<dir> a partir de PNGs en walk_images_path
func _add_directional_walk_from_images(frames: SpriteFrames) -> void:
	var filename_by_dir: Dictionary = {
		"S": "down_right", # base name without number
		"SW": "down_left",
		"SE": "down_right",
		"W": "left",
		"E": "right",
		"NW": "up_left",
		"NE": "up_right",
		"N": "up_right"
	}
	
	for key_variant in filename_by_dir.keys():
		var key: String = String(key_variant)
		var base_name: String = String(filename_by_dir[key])
		var anim_name: String = "walk_" + key
		
		# Buscar frames numerados (base_name_1, base_name_2, etc.)
		var frame_files: Array = []
		var frame_number := 1
		
		while true:
			var file_path := walk_images_path + "/" + base_name + "_" + str(frame_number) + ".png"
			if FileAccess.file_exists(file_path):
				frame_files.append(file_path)
				frame_number += 1
			else:
				break
		
		# Si no hay frames numerados, buscar el archivo base sin número
		if frame_files.is_empty():
			var base_file := walk_images_path + "/" + base_name + ".png"
			if FileAccess.file_exists(base_file):
				frame_files.append(base_file)
		
		# Crear animación con todos los frames encontrados
		if frame_files.size() > 0:
			if frames.has_animation(anim_name):
				frames.remove_animation(anim_name)
			frames.add_animation(anim_name)
			frames.set_animation_loop(anim_name, true) # Loop para walk
			frames.set_animation_speed(anim_name, walk_speed_fps)
			
			for file_path in frame_files:
				var tex: Texture2D = load(file_path) as Texture2D
				if tex:
					frames.add_frame(anim_name, tex)

# Construye animaciones run_<dir> a partir de carpetas left_run/, right_run/, etc.
# Cada carpeta está dentro de idle_base_path (character_vault1).
# Las imágenes siguen el mismo nombre base que walk: down_left, up_right, left, etc.
func _add_directional_run_from_images(frames: SpriteFrames) -> void:
	var dir_mapping: Dictionary = {
		# down_run/ contiene down_left_*.png y down_right_*.png
		"S": {"folder": "down_run", "file_base": "down_right"}, # fallback down_right
		"SW": {"folder": "down_run", "file_base": "down_left"},
		"SE": {"folder": "down_run", "file_base": "down_right"},
		# left/right tienen su propia carpeta
		"W": {"folder": "left_run", "file_base": "left"},
		"E": {"folder": "right_run", "file_base": "right"},
		# up_run/ contiene up_left_*.png y up_right_*.png
		"NW": {"folder": "up_run", "file_base": "up_left"},
		"NE": {"folder": "up_run", "file_base": "up_right"},
		"N": {"folder": "up_run", "file_base": "up_right"}, # fallback up_right
	}
	for key_variant in dir_mapping.keys():
		var key: String = String(key_variant)
		var info = dir_mapping[key]
		var folder_path: String = idle_base_path + "/" + String(info["folder"])
		var file_base: String = String(info["file_base"])
		var anim_name: String = "run_" + key

		var frame_files: Array = []
		var frame_number := 1
		while true:
			var file_path := folder_path + "/" + file_base + "_" + str(frame_number) + ".png"
			if FileAccess.file_exists(file_path):
				frame_files.append(file_path)
				frame_number += 1
			else:
				break
		if frame_files.is_empty():
			var base_file := folder_path + "/" + file_base + ".png"
			if FileAccess.file_exists(base_file):
				frame_files.append(base_file)
		if frame_files.size() > 0:
			if frames.has_animation(anim_name):
				frames.remove_animation(anim_name)
			frames.add_animation(anim_name)
			frames.set_animation_loop(anim_name, true)
			frames.set_animation_speed(anim_name, run_speed_fps)
			for file_path in frame_files:
				var tex: Texture2D = load(file_path) as Texture2D
				if tex:
					frames.add_frame(anim_name, tex)

# Construye animaciones punch_<dir> a partir de PNGs en punch_images_path
func _add_directional_punch_from_images(frames: SpriteFrames) -> void:
	var filename_by_dir: Dictionary = {
		"S": "down_right", # base name without number
		"SW": "down_left",
		"SE": "down_right",
		"W": "left",
		"E": "right",
		"NW": "up_left",
		"NE": "up_right",
		"N": "up_right"
	}
	
	for key_variant in filename_by_dir.keys():
		var key: String = String(key_variant)
		var base_name: String = String(filename_by_dir[key])
		var anim_name: String = "punch_" + key
		
			# Buscar frames numerados (base_name_1, base_name_2, etc.)
		var frame_files: Array = []
		var frame_number := 1
		
		# Buscar primero en la carpeta específica de la dirección
		var specific_punch_path := "res://data/character_vault1/"
		if key == "E": # Para golpe hacia la derecha
			specific_punch_path += "right_punch"
		elif key == "W": # Para golpe puro izquierda (left_*.png)
			specific_punch_path += "left_punch"
		elif key == "N" or key == "NE" or key == "NW": # up_punch tiene up_left_*.png y up_right_*.png
			specific_punch_path += "up_punch"
		elif key == "S" or key == "SE" or key == "SW": # down_punch tiene down_left_*.png y down_right_*.png
			specific_punch_path += "down_punch"
		else:
			specific_punch_path += "up_punch" # Fallback
		
		# Buscar frames numerados en la carpeta específica
		while true:
			var file_path := specific_punch_path + "/" + base_name + "_" + str(frame_number) + ".png"
			if FileAccess.file_exists(file_path):
				frame_files.append(file_path)
				frame_number += 1
			else:
				break
		
		# Si no hay frames numerados, buscar el archivo base sin número
		if frame_files.is_empty():
			var base_file := specific_punch_path + "/" + base_name + ".png"
			if FileAccess.file_exists(base_file):
				frame_files.append(base_file)
		
		# Crear animación con todos los frames encontrados
		if frame_files.size() > 0:
			if frames.has_animation(anim_name):
				frames.remove_animation(anim_name)
			frames.add_animation(anim_name)
			frames.set_animation_loop(anim_name, false) # No loop para punch
			frames.set_animation_speed(anim_name, punch_speed_fps)
			
			for file_path in frame_files:
				var tex: Texture2D = load(file_path) as Texture2D
				if tex:
					frames.add_frame(anim_name, tex)

# Construye animaciones walk_<dir> desde la carpeta up_walk (para modo carpetas)
func _build_walk_animations_from_up_walk(frames: SpriteFrames) -> void:
	# Mapeo de direcciones a nombres de archivo base
	var filename_by_dir: Dictionary = {
		"S": "down_right", # base name without number
		"SW": "down_left",
		"SE": "down_right",
		"W": "left",
		"E": "right",
		"NW": "up_left",
		"NE": "up_right",
		"N": "up_right"
	}
	
	# Buscar carpetas de walk en character_vault1
	var base_dir := DirAccess.open(idle_base_path)
	if not base_dir:
		return
		
	var walk_folders: Array = []
	base_dir.list_dir_begin()
	var folder_name := base_dir.get_next()
	while folder_name != "":
		if base_dir.current_is_dir() and folder_name.contains("walk"):
			walk_folders.append(folder_name)
		folder_name = base_dir.get_next()
	base_dir.list_dir_end()
	
	# Para cada dirección, buscar frames en las carpetas de walk
	for key_variant in filename_by_dir.keys():
		var key: String = String(key_variant)
		var base_name: String = String(filename_by_dir[key])
		var anim_name: String = "walk_" + key
		
		var frame_files: Array = []
		
		# Buscar en todas las carpetas de walk
		for walk_folder_variant in walk_folders:
			var walk_folder: String = String(walk_folder_variant)
			var walk_path: String = idle_base_path + "/" + walk_folder
			
			# Buscar frames numerados (base_name_1, base_name_2, etc.)
			var frame_number := 1
			while true:
				var file_path := walk_path + "/" + base_name + "_" + str(frame_number) + ".png"
				if FileAccess.file_exists(file_path):
					frame_files.append(file_path)
					frame_number += 1
				else:
					break
			
			# Si no hay frames numerados, buscar el archivo base sin número
			if frame_files.is_empty():
				var base_file := walk_path + "/" + base_name + ".png"
				if FileAccess.file_exists(base_file):
					frame_files.append(base_file)
		
		# Crear animación con todos los frames encontrados
		if frame_files.size() > 0:
			if frames.has_animation(anim_name):
				frames.remove_animation(anim_name)
			frames.add_animation(anim_name)
			frames.set_animation_loop(anim_name, true) # Loop para walk
			frames.set_animation_speed(anim_name, walk_speed_fps)
			
			for file_path in frame_files:
				var tex: Texture2D = load(file_path) as Texture2D
				if tex:
					frames.add_frame(anim_name, tex)

func _on_animation_finished() -> void:
	if sprite and sprite.animation.begins_with("reload_"):
		_finish_reload()
		_is_reloading = false

	if sprite and sprite.animation.begins_with("draw_"):
		if _is_holstering:
			_is_holstering = false
			_apply_pending_weapon_swap()
		else:
			_is_drawing = false
		
	is_punching = false
	_is_shooting = false

# ─────────────────────────────────────────────────────────
#  S.P.E.C.I.A.L. — Callbacks y helpers
# ─────────────────────────────────────────────────────────

func _exit_tree() -> void:
	if _targeted_open:
		Engine.time_scale = 1.0
		_targeted_open = false
	GameState.unregister_player(self)

## Llamado automáticamente cuando cualquier atributo S.P.E.C.I.A.L. cambia.
func _on_stats_changed() -> void:
	_apply_stats_to_movement()
	if stats:
		EventBus.player_stats_changed.emit()
		EventBus.player_hp_changed.emit(stats.current_hp, stats.max_hp)
	
	if stats and stats.is_dead() and not _is_dead:
		die()

## Sincroniza max_speed con la Agilidad actual.
## Fórmula: velocidad base 100 + (Agilidad × 16), máximo ~256 con AG 10.
func _apply_stats_to_movement() -> void:
	if stats:
		max_speed = 100.0 + (stats.agility * 16.0)

## Maneja la muerte del jugador
func die() -> void:
	_is_dead = true
	EventBus.player_died.emit()

	# Mostrar HUD de Game Over
	var go_hud = GameOverHUD.new()
	add_child(go_hud)
	go_hud.setup()

	# Cambiar animación a algo que parezca muerte o simplemente detener
	if sprite:
		sprite.stop()
		sprite.modulate = Color(0.5, 0.5, 0.5, 1.0) # Oscurecer un poco

	# Desactivar colisiones (opcional)
	set_collision_layer_value(1, false)

# ─────────────────────────────────────────────────────────
#  Fallout 2 "gEgg" — Transparencia ovalada detrás de muros/techos
# ─────────────────────────────────────────────────────────
func _setup_fallout_egg_cutout() -> void:
	const SHADER_PATH := "res://src/shaders/fallout_egg_cutout.gdshader"
	if not ResourceLoader.exists(SHADER_PATH):
		return
	var sh := load(SHADER_PATH) as Shader
	if sh == null:
		return
	var root := get_tree().current_scene
	if root == null:
		return
	_egg_materials.clear()
	_egg_wall_layers.clear()
	for node in root.get_children():
		if not (node is TileMapLayer):
			continue
		var layer := node as TileMapLayer
		var lname := layer.name.to_lower()
		# Aplicar automáticamente a TileMapLayer2 (muros), *Wall*, *Roof* o grupo "egg_cutout"
		if lname == "tilemaplayer2" or lname.contains("wall") or lname.contains("roof") or layer.is_in_group("egg_cutout"):
			var smat := ShaderMaterial.new()
			smat.shader = sh
			smat.set_shader_parameter("is_roof", lname.contains("roof"))
			layer.material = smat
			_egg_materials.append(smat)
			_egg_wall_layers.append(layer)

func _update_fallout_egg(delta: float) -> void:
	if _egg_materials.is_empty():
		return
	# 1) Detección continua por colisión de muros (Capa 1) al sur del Morador:
	#    los muros 4x solo ocupan 1 celda en TileMapLayer2, pero su polígono de colisión es continuo.
	var occluded := false
	var space := get_world_2d().direct_space_state
	if space != null:
		for x_off in [-26.0, 0.0, 26.0]:
			var q := PhysicsRayQueryParameters2D.create(
				global_position + Vector2(x_off, 6.0),
				global_position + Vector2(x_off, 120.0),
				1, # Capa 1: muros sólidos
				[get_rid()]
			)
			var hit := space.intersect_ray(q)
			if not hit.is_empty():
				occluded = true
				break

	# 2) Fallback para techos (Roof_Dark) que no tienen colisión física
	if not occluded:
		for layer in _egg_wall_layers:
			if not is_instance_valid(layer) or not layer.visible:
				continue
			if not layer.name.to_lower().contains("roof"):
				continue
			for off in [Vector2(0, -48), Vector2(-24, -48), Vector2(24, -48), Vector2(0, -16)]:
				var cell: Vector2i = layer.local_to_map(layer.to_local(global_position + off))
				if layer.get_cell_source_id(cell) != -1:
					occluded = true
					break
			if occluded:
				break

	var target := 1.0 if occluded else 0.0
	_egg_strength = move_toward(_egg_strength, target, delta * 8.0)
	for smat in _egg_materials:
		smat.set_shader_parameter("player_world_pos", global_position)
		smat.set_shader_parameter("egg_strength", _egg_strength)

# ─────────────────────────────────────────────────────────
#  Creación de personaje S.P.E.C.I.A.L. (EDTRCRTE.FRM)
# ─────────────────────────────────────────────────────────
func _open_char_creation() -> void:
	if GameState.is_char_creation_open or _paused or _is_dead:
		return
	GameState.is_char_creation_open = true
	_char_creation_layer = CanvasLayer.new()
	_char_creation_layer.layer = 95
	_char_creation_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().current_scene.add_child(_char_creation_layer)

	var cc_script := preload("res://src/ui/character_creation/character_creation_screen.gd")
	var screen := cc_script.new() as Control
	screen.set("standalone_mode", false)
	_char_creation_layer.add_child(screen)
	screen.call("setup", stats)
	screen.connect("creation_completed", func(profile: Dictionary):
		if stats != null:
			var tags: Array[String] = []
			for t in profile.get("tags", []):
				tags.append(str(t))
			stats.apply_creation_profile(
				int(profile["strength"]), int(profile["perception"]),
				int(profile["endurance"]), int(profile["charisma"]),
				int(profile["intelligence"]), int(profile["agility"]),
				int(profile["luck"]), tags, str(profile.get("name", "Morador"))
			)
		GameState.pending_character_profile.clear()
		GameState.has_created_character = true
		_close_char_creation()
		EventBus.combat_message.emit("Bienvenido al yermo, %s." % stats.character_name, FalloutTheme.COL_CRT_GREEN)
	)
	screen.connect("creation_cancelled", func():
		_close_char_creation()
	)

func _close_char_creation() -> void:
	GameState.is_char_creation_open = false
	if is_instance_valid(_char_creation_layer):
		_char_creation_layer.queue_free()
		_char_creation_layer = null

# ─────────────────────────────────────────────────────────
#  Sistema de Armas — ciclo B, shoot animations
# ─────────────────────────────────────────────────────────

## Cicla entre puños → slot_item1 → slot_item2 → puños...
func _cycle_weapon() -> void:
	if _is_drawing or _is_holstering or _is_reloading or _is_shooting or is_punching:
		return # Bloquear ciclo de arma si estamos ocupados

	var target_slot := _weapon_slot
	var tries := 3
	while tries > 0:
		tries -= 1
		target_slot = (target_slot + 1) % 3
		if target_slot == 0:
			break
		var slot_item: ItemData = inventory.slot_item1 if target_slot == 1 else inventory.slot_item2
		if slot_item != null and slot_item.item_type == ItemData.Type.WEAPON:
			break
			
	if target_slot == _weapon_slot:
		return
		
	_pending_weapon_slot = target_slot
	
	# Verificar si podemos reproducir la animación de guardar
	if equipped_weapon != null and equipped_weapon.draw_anim_folder != "":
		var dir_key := _dir_to_key(facing_vector)
		var draw_anim := "draw_" + dir_key
		if sprite.sprite_frames.has_animation(draw_anim) and sprite.sprite_frames.get_frame_count(draw_anim) > 0:
			_is_holstering = true
			sprite.play_backwards(draw_anim)
			return
			
	# Si no, aplicamos directamente
	_apply_pending_weapon_swap()

func _apply_pending_weapon_swap() -> void:
	if _pending_weapon_slot == -1: return
	_weapon_slot = _pending_weapon_slot
	_pending_weapon_slot = -1
	
	# Cambiar a una animación segura temporalmente para evitar frame blanco
	equipped_weapon = null
	var temp_idle := _get_best_idle(_dir_to_key(facing_vector))
	if temp_idle != "":
		sprite.play(temp_idle)
	
	if _weapon_slot == 0:
		equipped_weapon = WeaponData.make_fists()
		_clear_shoot_animations()
		if _attack_hud:
			_attack_hud.update_weapon(equipped_weapon)
		if _fallout_hud:
			_fallout_hud.update_weapon(equipped_weapon)
	else:
		var slot_item: ItemData = inventory.slot_item1 if _weapon_slot == 1 else inventory.slot_item2
		if slot_item != null:
			equipped_weapon = slot_item.to_weapon_data()
			_load_weapon_shoot_animations(equipped_weapon.shoot_anim_folder)
			_try_play_draw_animation()
			if _attack_hud:
				_attack_hud.update_weapon(equipped_weapon)
			if _fallout_hud:
				_fallout_hud.update_weapon(equipped_weapon)

func _toggle_debug_hud_mode() -> void:
	_set_debug_hud_mode(not _debug_hud_mode)

func _set_debug_hud_mode(enabled: bool) -> void:
	_debug_hud_mode = enabled
	if _fallout_hud != null and is_instance_valid(_fallout_hud):
		_fallout_hud.visible = not enabled
	if _debug_hud != null and is_instance_valid(_debug_hud):
		_debug_hud.visible = enabled
	if _attack_hud != null and is_instance_valid(_attack_hud):
		_attack_hud.visible = enabled
	if _combat_log != null and is_instance_valid(_combat_log):
		_combat_log.visible = enabled

## Elimina todas las animaciones del arma (shoot, single, reload, draw, idle)
func _clear_shoot_animations() -> void:
	PlayerAnimator.clear_weapon_animations(sprite)

## Carga las animaciones de disparo, tiro único, recarga, draw e idle de arma.
func _load_weapon_shoot_animations(folder_name: String) -> void:
	if folder_name == "" or sprite.sprite_frames == null:
		return
	_clear_shoot_animations()
	PlayerAnimator.load_weapon_animations(sprite.sprite_frames, idle_base_path, folder_name)

## Reproduce la animación de desenfunde si existe para la dirección actual.
## Si no existe, no pasa nada.
func _try_play_draw_animation() -> void:
	if equipped_weapon == null or equipped_weapon.draw_anim_folder == "":
		return
	var dir_key := _dir_to_key(facing_vector)
	var draw_anim := "draw_" + dir_key
	if sprite.sprite_frames.has_animation(draw_anim) and \
			sprite.sprite_frames.get_frame_count(draw_anim) > 0:
		_is_drawing = true
		sprite.play(draw_anim)
