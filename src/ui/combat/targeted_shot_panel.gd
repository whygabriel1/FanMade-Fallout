class_name TargetedShotPanel
extends Control
## Ventana auténtica de Disparo Dirigido (Targeted Shots / V) sobre data/ui/frames/called.png (504x309)
## siguiendo las coordenadas exactas de alexbatalov/fallout2-ce/src/combat.cc (L5476-L5586).

signal location_selected(target: Node2D, hit_location: int)
signal cancelled()

const FRAME_PATH := "res://data/ui/frames/called.png"
const WIREFRAME_HUMAN := "res://data/ui/called_shots/human_wireframe.png"
const WIREFRAME_ANT   := "res://data/ui/called_shots/ant_wireframe.png"
const WIREFRAME_RAT   := "res://data/ui/called_shots/rat_wireframe.png"
const BOARD_W := 504.0
const BOARD_H := 309.0

# Coordenadas Y exactas de combat.cc: _call_ty[4] = {122, 188, 251, 316}
const CALL_TY := [122, 188, 251, 316]

# Orden exacto de fallout2-ce/src/combat.cc (_hit_loc_left / _hit_loc_right)
const LEFT_ZONES := [
	{"key": "1", "loc": CombatSystem.HitLocation.HEAD,      "label": "Cabeza",     "fx": "Aturde"},
	{"key": "2", "loc": CombatSystem.HitLocation.EYES,      "label": "Ojos",       "fx": "Crit x3 / Ciega"},
	{"key": "3", "loc": CombatSystem.HitLocation.RIGHT_ARM, "label": "Brazo der.", "fx": "Lisia ataque"},
	{"key": "4", "loc": CombatSystem.HitLocation.RIGHT_LEG, "label": "Pierna der.", "fx": "Ralentiza"},
]

const RIGHT_ZONES := [
	{"key": "5", "loc": CombatSystem.HitLocation.TORSO,     "label": "Torso",      "fx": "Seguro"},
	{"key": "6", "loc": CombatSystem.HitLocation.GROIN,     "label": "Ingle",      "fx": "Derriba"},
	{"key": "7", "loc": CombatSystem.HitLocation.LEFT_ARM,  "label": "Brazo izq.", "fx": "Lisia ataque"},
	{"key": "8", "loc": CombatSystem.HitLocation.LEFT_LEG,  "label": "Pierna izq.", "fx": "Ralentiza"},
]

var _attacker_stats: CharacterStats = null
var _weapon: WeaponData = null
var _attacker_pos: Vector2 = Vector2.ZERO
var _targets: Array[Node2D] = []
var _target_idx: int = 0

var _board: Control = null
var _top_lbl: Label = null
var _hint_lbl: Label = null
var _preview_tex: TextureRect = null
var _row_nodes: Array[Node] = []

func setup(attacker_stats: CharacterStats, weapon: WeaponData, attacker_pos: Vector2, targets: Array[Node2D], initial_idx: int = 0) -> void:
	_attacker_stats = attacker_stats
	_weapon = weapon
	_attacker_pos = attacker_pos
	_targets = targets
	_target_idx = clampi(initial_idx, 0, maxi(0, _targets.size() - 1))
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_refresh()
	call_deferred("_layout_board")

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout_board()

func _layout_board() -> void:
	if _board == null:
		return
	var vp := get_viewport_rect().size
	if vp.x <= 1.0 or vp.y <= 1.0:
		return
	var raw_scale := minf((vp.x * 0.78) / BOARD_W, ((vp.y - 110.0) * 0.84) / BOARD_H)
	# Escala limpia (1.0, 1.5, 2.0) para mantener pixel-art y font1.fnt 9px nítidos
	var s := 2.0 if raw_scale >= 1.95 else (1.5 if raw_scale >= 1.35 else 1.0)
	_board.scale = Vector2(s, s)
	_board.position = Vector2(
		round((vp.x - BOARD_W * s) * 0.5),
		round(((vp.y - 100.0) - BOARD_H * s) * 0.5)
	)

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.is_echo():
		match event.physical_keycode:
			KEY_ESCAPE, KEY_V:
				get_viewport().set_input_as_handled()
				cancelled.emit()
				return
			KEY_TAB:
				get_viewport().set_input_as_handled()
				if _targets.size() > 1:
					_target_idx = (_target_idx + 1) % _targets.size()
					AudioManager.play_sfx("ui_click", -5.0, 0.03)
					_refresh()
				return
			KEY_1, KEY_2, KEY_3, KEY_4:
				var idx := int(event.physical_keycode - KEY_1)
				get_viewport().set_input_as_handled()
				_pick_zone(int(LEFT_ZONES[idx]["loc"]))
				return
			KEY_5, KEY_6, KEY_7, KEY_8:
				var idx2 := int(event.physical_keycode - KEY_5)
				get_viewport().set_input_as_handled()
				_pick_zone(int(RIGHT_ZONES[idx2]["loc"]))
				return

func _build_ui() -> void:
	var bf := FalloutTheme.get_body_font()

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.0, 0.02, 0.0, 0.48)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	_board = Control.new()
	_board.size = Vector2(BOARD_W, BOARD_H)
	_board.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_board)

	# Fondo original CALLED.FRM (504x309)
	var bg := TextureRect.new()
	bg.position = Vector2.ZERO
	bg.size = Vector2(BOARD_W, BOARD_H)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists(FRAME_PATH):
		bg.texture = load(FRAME_PATH) as Texture2D
	_board.add_child(bg)

	# Visor central del objetivo — coordenadas EXACTAS de combat.cc L5526: (168, 31, 170, 225)
	# Las líneas verdes de *_wireframe.png empalman al píxel con las 8 líneas de CALLED.FRM!
	_preview_tex = TextureRect.new()
	_preview_tex.position = Vector2(168, 31)
	_preview_tex.size = Vector2(170, 225)
	_preview_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_preview_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_preview_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.add_child(_preview_tex)

	# Nombre del enemigo y HP en el borde superior del monitor
	_top_lbl = Label.new()
	_top_lbl.position = Vector2(120, 16)
	_top_lbl.size = Vector2(264, 14)
	_top_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_top_lbl.add_theme_color_override("font_color", FalloutTheme.COL_CRT_GREEN)
	if bf != null:
		_top_lbl.add_theme_font_override("font", bf)
		_top_lbl.add_theme_font_size_override("font_size", 9)
	_board.add_child(_top_lbl)

	# Detalle inferior (crítico / efecto / TAB) debajo del wireframe sin taparlo
	_hint_lbl = Label.new()
	_hint_lbl.position = Vector2(74, 248)
	_hint_lbl.size = Vector2(356, 12)
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_lbl.add_theme_color_override("font_color", FalloutTheme.COL_AMBER)
	if bf != null:
		_hint_lbl.add_theme_font_override("font", bf)
		_hint_lbl.add_theme_font_size_override("font_size", 9)
	_board.add_child(_hint_lbl)

	# Botón invisible sobre el botón rojo CANCEL de CALLED.FRM (x=206..298, y=264..288)
	var cancel_btn := Button.new()
	cancel_btn.position = Vector2(204, 263)
	cancel_btn.size = Vector2(96, 26)
	cancel_btn.flat = true
	cancel_btn.tooltip_text = "Cancelar disparo dirigido (Esc / V)"
	cancel_btn.pressed.connect(func(): cancelled.emit())
	_board.add_child(cancel_btn)

func _refresh() -> void:
	if _targets.is_empty():
		cancelled.emit()
		return
	var target: Node2D = _targets[_target_idx]
	if not is_instance_valid(target):
		cancelled.emit()
		return

	var en_stats := target.get("stats") as CharacterStats
	var en_name: String = str(target.get("enemy_name")) if target.get("enemy_name") != null else String(target.name)
	var dist := _attacker_pos.distance_to(target.global_position)
	var hp_txt := ("%d/%d" % [en_stats.current_hp, en_stats.max_hp]) if en_stats != null else "?"

	_top_lbl.text = "%s (%s HP)" % [en_name, hp_txt]
	_hint_lbl.text = "[TAB] Objetivo %d/%d  |  +15 STA" % [_target_idx + 1, _targets.size()] if _targets.size() > 1 else "Elige zona (1-8) | +15 STA"
	_preview_tex.texture = _extract_enemy_texture(target)

	for n in _row_nodes:
		if is_instance_valid(n):
			n.queue_free()
	_row_nodes.clear()

	# 4 zonas izquierdas + 4 zonas derechas en las coordenadas exactas de CALLED.FRM
	for i in range(4):
		var ty: int = CALL_TY[i]
		_add_zone_slot(LEFT_ZONES[i], true, ty, en_stats, dist)
		_add_zone_slot(RIGHT_ZONES[i], false, ty, en_stats, dist)

func _add_zone_slot(z: Dictionary, is_left: bool, ty: int, en_stats: CharacterStats, dist: float) -> void:
	var bf := FalloutTheme.get_body_font()
	var loc: int = int(z["loc"])
	var hit_pct := CombatSystem.calc_hit_chance(_attacker_stats, en_stats, _weapon, dist, loc)
	var crit_pct := CombatSystem.calc_crit_chance(_attacker_stats, loc)

	# Porcentaje dentro de la ventanilla metálica izquierda (x=28..56) o derecha (x=448..476)
	var pct_lbl := Label.new()
	pct_lbl.text = "%d%%" % hit_pct
	pct_lbl.position = Vector2(28 if is_left else 448, ty - 86)
	pct_lbl.size = Vector2(28, 16)
	pct_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pct_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var pct_col := FalloutTheme.COL_CRT_GREEN if hit_pct >= 60 else (FalloutTheme.COL_AMBER if hit_pct >= 30 else Color(1.0, 0.35, 0.25))
	pct_lbl.add_theme_color_override("font_color", pct_col)
	if bf != null:
		pct_lbl.add_theme_font_override("font", bf)
		pct_lbl.add_theme_font_size_override("font_size", 9)
	pct_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.add_child(pct_lbl)
	_row_nodes.append(pct_lbl)

	# Etiqueta sobre la línea verde CRT de CALLED.FRM (combat.cc: x=74 izq, right-align 431 der)
	var name_lbl := Label.new()
	name_lbl.text = str(z["label"])
	name_lbl.position = Vector2(74 if is_left else 336, ty - 91)
	name_lbl.size = Vector2(94, 14)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if is_left else HORIZONTAL_ALIGNMENT_RIGHT
	name_lbl.add_theme_color_override("font_color", FalloutTheme.COL_CRT_GREEN)
	if bf != null:
		name_lbl.add_theme_font_override("font", bf)
		name_lbl.add_theme_font_size_override("font_size", 9)
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.add_child(name_lbl)
	_row_nodes.append(name_lbl)

	# Botón transparente exacto sobre toda la fila clicable
	var btn := Button.new()
	btn.position = Vector2(26 if is_left else 336, ty - 95)
	btn.size = Vector2(144, 24)
	btn.flat = true
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.tooltip_text = "[%s] %s — %d%% acierto | %d%% crítico (%s)" % [z["key"], z["label"], hit_pct, crit_pct, z["fx"]]
	btn.mouse_entered.connect(func():
		name_lbl.add_theme_color_override("font_color", Color(1.0, 1.0, 0.85))
		_hint_lbl.text = "%s: Crit %d%% (%s)" % [z["label"], crit_pct, z["fx"]]
	)
	btn.mouse_exited.connect(func():
		name_lbl.add_theme_color_override("font_color", FalloutTheme.COL_CRT_GREEN)
	)
	btn.pressed.connect(func(): _pick_zone(loc))
	_board.add_child(btn)
	_row_nodes.append(btn)

func _pick_zone(loc: int) -> void:
	if _targets.is_empty():
		cancelled.emit()
		return
	var target: Node2D = _targets[_target_idx]
	if is_instance_valid(target):
		location_selected.emit(target, loc)
	else:
		cancelled.emit()

func _extract_enemy_texture(target: Node2D) -> Texture2D:
	# Silueta verde wireframe auténtica de Fallout 2 (*NA.FRM, 170x225) según tipo de enemigo
	var en_name: String = (str(target.get("enemy_name")) if target.get("enemy_name") != null else String(target.name)).to_lower()
	var wf_path := WIREFRAME_HUMAN
	if en_name.contains("hormiga") or en_name.contains("ant"):
		wf_path = WIREFRAME_ANT
	elif en_name.contains("rata") or en_name.contains("rat"):
		wf_path = WIREFRAME_RAT
	if ResourceLoader.exists(wf_path):
		var wf := load(wf_path) as Texture2D
		if wf != null:
			return wf
	# Fallback al sprite actual del enemigo
	for child in target.get_children():
		if child is AnimatedSprite2D:
			var sp := child as AnimatedSprite2D
			if sp.sprite_frames != null and sp.sprite_frames.has_animation(sp.animation):
				return sp.sprite_frames.get_frame_texture(sp.animation, sp.frame)
		elif child is Sprite2D:
			return (child as Sprite2D).texture
	return null
