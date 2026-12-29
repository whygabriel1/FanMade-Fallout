class_name AttackHUD
extends CanvasLayer

## HUD de combate — visible durante el juego real (no solo en debug).
## Muestra: arma equipada, barra de cooldown con color reactivo,
## y un destello verde cuando el ataque vuelve a estar disponible.
## Se instancia desde character.gd.

var _stats: CharacterStats
var _character: Node
var _weapon: WeaponData
var _inventory: Inventory = null ## Para leer cantidad de balas

# ── Nodos UI ─────────────────────────────────────────────
var _panel: PanelContainer
var _weapon_lbl: Label
var _ammo_lbl: Label ## Muestra balas restantes
var _mode_lbl: Label ## Indicador SINGLE / BURST (F)
var _cd_bar: ProgressBar
var _ap_bar: ProgressBar
var _status_lbl: Label
var _is_burst_mode: bool = false

# ── Estado ───────────────────────────────────────────────
var _was_ready: bool = true
var _pulse_tween: Tween = null

# ─────────────────────────────────────────────────────────
#   Inicialización pública
# ─────────────────────────────────────────────────────────
func setup(stats: CharacterStats, character: Node, weapon: WeaponData, inv: Inventory = null) -> void:
	_stats = stats
	_character = character
	_weapon = weapon
	_inventory = inv
	layer = 64 # Encima del juego, debajo del debug HUD (128)
	_build_ui()
	_refresh_mode_label()
	if not EventBus.fire_mode_changed.is_connected(_on_fire_mode_changed):
		EventBus.fire_mode_changed.connect(_on_fire_mode_changed)
	if not EventBus.weapon_changed.is_connected(_on_weapon_changed):
		EventBus.weapon_changed.connect(_on_weapon_changed)

func _exit_tree() -> void:
	if EventBus.fire_mode_changed.is_connected(_on_fire_mode_changed):
		EventBus.fire_mode_changed.disconnect(_on_fire_mode_changed)
	if EventBus.weapon_changed.is_connected(_on_weapon_changed):
		EventBus.weapon_changed.disconnect(_on_weapon_changed)

# ─────────────────────────────────────────────────────────
#   Construcción de la UI
# ─────────────────────────────────────────────────────────
func _build_ui() -> void:
	# Panel principal — se posiciona en _process según el tamaño real de la ventana
	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(210, 0)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)

	# Fondo oscuro con borde
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.04, 0.06, 0.88)
	style.border_color = Color(0.55, 0.45, 0.2, 0.9)
	for side in [SIDE_TOP, SIDE_BOTTOM, SIDE_LEFT, SIDE_RIGHT]:
		style.set_border_width(side, 1)
	for corner in range(4):
		style.set_corner_radius(corner, 8)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	_panel.add_theme_stylebox_override("panel", style)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 5)
	_panel.add_child(vbox)

	# ── Nombre del arma ─────────────────────────────────
	_weapon_lbl = Label.new()
	_weapon_lbl.text = _weapon.weapon_name if _weapon else "Puños"
	_weapon_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_weapon_lbl.add_theme_color_override("font_color", Color(1.0, 0.80, 0.25))
	_weapon_lbl.add_theme_font_size_override("font_size", 12)
	vbox.add_child(_weapon_lbl)

	# ── Contador de munición (oculto para armas melé) ────────────
	_ammo_lbl = Label.new()
	_ammo_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ammo_lbl.add_theme_font_size_override("font_size", 11)
	_ammo_lbl.add_theme_color_override("font_color", Color(0.9, 0.55, 0.15))
	_ammo_lbl.text = "" # Vacío hasta que haya arma ranged
	_ammo_lbl.visible = true # Siempre visible para no cambiar el tamaño del panel
	vbox.add_child(_ammo_lbl)

	# ── Indicador de modo de fuego (solo armas con ráfaga) ──
	_mode_lbl = Label.new()
	_mode_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mode_lbl.add_theme_font_size_override("font_size", 10)
	_mode_lbl.visible = false
	vbox.add_child(_mode_lbl)

	# ── Barra de cooldown ────────────────────────────────
	_cd_bar = ProgressBar.new()
	_cd_bar.custom_minimum_size = Vector2(0, 10)
	_cd_bar.min_value = 0.0
	_cd_bar.max_value = 1.0
	_cd_bar.value = 1.0
	_cd_bar.show_percentage = false
	vbox.add_child(_cd_bar)
	_set_bar_color(Color(0.2, 0.92, 0.35)) # verde = listo

	# ── Barra de Stamina ────────────────────────────
	var ap_hbox := HBoxContainer.new()
	var ap_icon := Label.new()
	ap_icon.text = "STA"
	ap_icon.add_theme_font_size_override("font_size", 9)
	ap_icon.add_theme_color_override("font_color", Color(0.4, 0.8, 1.0))
	ap_hbox.add_child(ap_icon)
	
	_ap_bar = ProgressBar.new()
	_ap_bar.custom_minimum_size = Vector2(0, 8)
	_ap_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ap_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_ap_bar.min_value = 0.0
	_ap_bar.max_value = 1.0
	_ap_bar.value = 1.0
	_ap_bar.show_percentage = false
	
	var ap_sb := StyleBoxFlat.new()
	ap_sb.bg_color = Color(0.15, 0.45, 0.85) # Azul
	ap_sb.corner_radius_top_left = 2
	ap_sb.corner_radius_top_right = 2
	ap_sb.corner_radius_bottom_left = 2
	ap_sb.corner_radius_bottom_right = 2
	_ap_bar.add_theme_stylebox_override("fill", ap_sb)
	
	var ap_bg := StyleBoxFlat.new()
	ap_bg.bg_color = Color(0.1, 0.1, 0.15)
	_ap_bar.add_theme_stylebox_override("background", ap_bg)
	
	ap_hbox.add_child(_ap_bar)
	vbox.add_child(ap_hbox)

	# ── Estado de ataque ─────────────────────────────────
	_status_lbl = Label.new()
	_status_lbl.text = "⚡  LISTO"
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_size_override("font_size", 10)
	_status_lbl.add_theme_color_override("font_color", Color(0.3, 1.0, 0.4))
	vbox.add_child(_status_lbl)

# ─────────────────────────────────────────────────────────
#   Proceso por frame
# ─────────────────────────────────────────────────────────
func _process(_delta: float) -> void:
	if not _character or not _stats:
		return

	# Obtener inventario si no fue pasado al setup (se inicializa tarde en _ready)
	if _inventory == null and _character:
		_inventory = _character.get("inventory") as Inventory

	# Centrar el panel en la parte inferior de la ventana
	var vp := get_viewport().get_visible_rect().size
	_panel.position = Vector2(
		(vp.x - _panel.size.x) / 2.0,
		vp.y - _panel.size.y - 8.0
	)
	# Leer estado de cooldown desde el personaje
	var can_atk: bool = _character.get("_can_attack") if "_can_attack" in _character else true
	var cd_timer: float = _character.get("_attack_timer") if "_attack_timer" in _character else 0.0
	var cd_max: float = _stats.attack_cooldown

	# Progreso de la barra: 1.0 = listo, 0.0 = recién atacó
	var progress: float = 1.0 - (cd_timer / cd_max) if (cd_max > 0.0 and not can_atk) else 1.0
	_cd_bar.value = progress

	if can_atk:
		# ── Listo para atacar ──────────────────────────
		if not _was_ready:
			_was_ready = true
			_play_ready_pulse()
		_status_lbl.text = "⚡  LISTO"
		_status_lbl.add_theme_color_override("font_color", Color(0.3, 1.0, 0.4))
	else:
		# ── En cooldown ────────────────────────────────
		_was_ready = false
		_status_lbl.text = "⏳  %.1f s" % cd_timer
		_status_lbl.add_theme_color_override("font_color", Color(0.9, 0.55, 0.15))

		# Color de la barra: rojo→naranja→amarillo según avanza el cooldown
		var r: float = lerpf(0.9, 0.95, progress)
		var g: float = lerpf(0.15, 0.75, progress)
		var b: float = lerpf(0.05, 0.1, progress)
		_set_bar_color(Color(r, g, b))

	# ── Actualizar barra de Stamina ─────────────────────
	if _stats.max_stamina > 0.0:
		_ap_bar.value = _stats.current_stamina / _stats.max_stamina
		
		# Cambiar color si está agotado
		var ap_fill: StyleBoxFlat = _ap_bar.get_theme_stylebox("fill").duplicate() as StyleBoxFlat
		if _character.get("_exhausted") == true:
			ap_fill.bg_color = Color(0.8, 0.2, 0.2) # Rojo (Agotado)
		elif _character.get("is_running") == true:
			ap_fill.bg_color = Color(0.3, 0.8, 0.9) # Cyan (Corriendo)
		else:
			ap_fill.bg_color = Color(0.15, 0.45, 0.85) # Azul normal
		_ap_bar.add_theme_stylebox_override("fill", ap_fill)

	# ── Actualizar contador de munición (solo armas ranged) ──────────
	if _weapon != null and _weapon.is_ranged and _inventory != null and _weapon.ammo_type != "":
		var ammo_count := 0
		for item in _inventory.items:
			if item.item_type == ItemData.Type.AMMO and item.ammo_type == _weapon.ammo_type:
				ammo_count += item.stack_size
		if ammo_count == 0 and _weapon.current_clip == 0:
			_ammo_lbl.text = "[ SIN MUNICION ]"
			_ammo_lbl.add_theme_color_override("font_color", Color(1.0, 0.2, 0.2))
		else:
			if _weapon.current_clip == 0:
				_ammo_lbl.text = "[ RECARGAR ] %d / %d" % [_weapon.current_clip, ammo_count]
				_ammo_lbl.add_theme_color_override("font_color", Color(1.0, 0.4, 0.2))
			else:
				_ammo_lbl.text = "🔴 %d / %d" % [_weapon.current_clip, ammo_count]
				_ammo_lbl.add_theme_color_override("font_color", Color(0.9, 0.75, 0.25))
	else:
		_ammo_lbl.text = "" # Vacío pero ocupa espacio → panel no cambia de tamaño

# ─────────────────────────────────────────────────────────
#   Efectos visuales
# ─────────────────────────────────────────────────────────
func _play_ready_pulse() -> void:
	## Destello verde y pequeño "rebote" del panel al quedar listo.
	_set_bar_color(Color(0.2, 0.92, 0.35))

	if _pulse_tween:
		_pulse_tween.kill()
	_pulse_tween = create_tween()

	# Flash del panel: brillo → normal
	_pulse_tween.set_parallel(true)
	_pulse_tween.tween_property(_panel, "modulate", Color(1.4, 1.9, 1.4, 1.0), 0.08)
	_pulse_tween.chain()
	_pulse_tween.tween_property(_panel, "modulate", Color.WHITE, 0.22) \
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)

	# Pequeño "salto" vertical del panel
	var base_y: float = _panel.position.y
	_pulse_tween.set_parallel(true)
	_pulse_tween.tween_property(_panel, "position:y", base_y - 5.0, 0.08) \
		.set_ease(Tween.EASE_OUT)
	_pulse_tween.chain()
	_pulse_tween.tween_property(_panel, "position:y", base_y, 0.18) \
		.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BOUNCE)

# ─────────────────────────────────────────────────────────
#   API pública
# ─────────────────────────────────────────────────────────
## Llama esto desde character.gd cuando se cambia de arma.
func update_weapon(weapon: WeaponData) -> void:
	_weapon = weapon
	if _weapon_lbl:
		_weapon_lbl.text = weapon.weapon_name if weapon else "Puños"
	# Limpiar texto de munición al cambiar arma (se actualizará en _process)
	if _ammo_lbl:
		_ammo_lbl.text = ""
	_refresh_mode_label()

func _on_weapon_changed(weapon: Resource) -> void:
	if weapon is WeaponData or weapon == null:
		update_weapon(weapon as WeaponData)

func _on_fire_mode_changed(is_burst: bool, _burst_count: int) -> void:
	_is_burst_mode = is_burst
	_refresh_mode_label()

func _refresh_mode_label() -> void:
	if not _mode_lbl:
		return
	if _weapon != null and _weapon.is_ranged and _weapon.burst_count > 1:
		_mode_lbl.visible = true
		if _is_burst_mode:
			_mode_lbl.text = "[F] BURST %d" % _weapon.burst_count
			_mode_lbl.add_theme_color_override("font_color", Color(1.0, 0.78, 0.25))
		else:
			_mode_lbl.text = "[F] SINGLE"
			_mode_lbl.add_theme_color_override("font_color", Color(0.65, 0.92, 1.0))
	else:
		_mode_lbl.visible = false

# ─────────────────────────────────────────────────────────
#   Helper de color de barra
# ─────────────────────────────────────────────────────────
func _set_bar_color(fill_color: Color) -> void:
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill_color
	for corner in range(4):
		fg.set_corner_radius(corner, 3)
	_cd_bar.add_theme_stylebox_override("fill", fg)

	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.06, 0.08, 0.06, 1.0)
	for corner in range(4):
		bg.set_corner_radius(corner, 3)
	_cd_bar.add_theme_stylebox_override("background", bg)
