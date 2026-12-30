class_name FalloutHUD
extends CanvasLayer
## Barra inferior fiel a alexbatalov/fallout2-ce (src/interface.cc) sobre iface.png (640x100).
## - Escala compacta (~1.0x–1.15x) para no comerse la pantalla.
## - Sin luces AP verdes encendidas fuera de combate por turnos (mantiene LEDs apagados de iface.png).
## - Sin nombre del arma ni marcas fantasma "SINGLE/BURST" grabadas: placa metálica limpia
##   con ícono del arma centrado, modo activo arriba-derecha y munición abajo-izquierda.

const IFACE_PATH := "res://data/ui/frames/hr_iface_800.png"
const SIDE_LEFT_PATH := "res://data/ui/frames/hr_ifacelft2.png"
const SIDE_RIGHT_PATH := "res://data/ui/frames/hr_ifacerht2.png"
const ACTION_UP_PATH := "res://data/ui/buttons/sattkbup.png"
const ACTION_DN_PATH := "res://data/ui/buttons/sattkbdn.png"
const LABEL_BASE_PATH := "res://data/ui/labels/"
const TOTAL_W := 800.0
const EXTRA_MONITOR_W := 160.0 # hr_iface_800.png nativo (640 + 160 = 800)
const BASE_H := 99.0
const MAX_MONITOR_LINES := 18
const AP_LIGHT_COUNT := 10

var _stats: CharacterStats = null
var _character: Node = null
var _weapon: WeaponData = null
var _inventory: Inventory = null
var _combat_log: CombatLog = null

var _backdrop: ColorRect
var _side_left: TextureRect
var _side_right: TextureRect
var _board: Control
var _monitor_lbl: RichTextLabel
var _monitor_lines: PackedStringArray = []
var _weapon_icon: TextureRect
var _ammo_lbl: Label
var _mode_tex: TextureRect
var _unarmed_tex: TextureRect
var _cd_fill: ColorRect
var _hp_lbl: Label
var _ac_lbl: Label
var _is_burst_mode: bool = false
var _action_rx: float = EXTRA_MONITOR_W
var _label_cache: Dictionary = {}
var _ap_lights: Array[TextureRect] = []
var _bulb_grn: Texture2D = null
var _bulb_yel: Texture2D = null
var _bulb_red: Texture2D = null

func setup(
	stats: CharacterStats,
	character: Node,
	weapon: WeaponData,
	inv: Inventory = null,
	combat_log: CombatLog = null
) -> void:
	_stats = stats
	_character = character
	_weapon = weapon
	_inventory = inv
	_combat_log = combat_log
	layer = 64
	_build_ui()
	_refresh_weapon()
	_refresh_stats()
	_layout()

	get_viewport().size_changed.connect(_layout)
	if not EventBus.fire_mode_changed.is_connected(_on_fire_mode_changed):
		EventBus.fire_mode_changed.connect(_on_fire_mode_changed)
	if not EventBus.weapon_changed.is_connected(_on_weapon_changed):
		EventBus.weapon_changed.connect(_on_weapon_changed)
	if _combat_log != null and not _combat_log.message_logged.is_connected(_on_combat_message):
		_combat_log.message_logged.connect(_on_combat_message)
	elif not EventBus.combat_message.is_connected(_on_combat_message):
		EventBus.combat_message.connect(_on_combat_message)

func _exit_tree() -> void:
	if EventBus.fire_mode_changed.is_connected(_on_fire_mode_changed):
		EventBus.fire_mode_changed.disconnect(_on_fire_mode_changed)
	if EventBus.weapon_changed.is_connected(_on_weapon_changed):
		EventBus.weapon_changed.disconnect(_on_weapon_changed)
	if _combat_log != null and _combat_log.message_logged.is_connected(_on_combat_message):
		_combat_log.message_logged.disconnect(_on_combat_message)
	if EventBus.combat_message.is_connected(_on_combat_message):
		EventBus.combat_message.disconnect(_on_combat_message)

func update_weapon(weapon: WeaponData) -> void:
	_weapon = weapon
	_refresh_weapon()

func add_monitor_message(message: String, color: Color = Color(0.32, 0.96, 0.34)) -> void:
	_on_combat_message(message, color)

func _on_weapon_changed(weapon: Resource) -> void:
	if weapon is WeaponData or weapon == null:
		_weapon = weapon as WeaponData
		_refresh_weapon()

func _on_fire_mode_changed(is_burst: bool, _burst_count: int) -> void:
	_is_burst_mode = is_burst
	_refresh_weapon()

func _on_combat_message(message: String, color: Color) -> void:
	if _monitor_lbl == null:
		return
	var hex := color.to_html(false)
	_monitor_lines.append("[color=#%s]%s[/color]" % [hex, message])
	while _monitor_lines.size() > MAX_MONITOR_LINES:
		_monitor_lines.remove_at(0)
	_monitor_lbl.text = "\n".join(_monitor_lines)
	_monitor_lbl.scroll_to_line(maxi(0, _monitor_lbl.get_line_count() - 1))

func _process(_delta: float) -> void:
	if not visible:
		return
	_refresh_stats()
	_refresh_ammo_and_cooldown()

func _layout() -> void:
	if _board == null or _backdrop == null:
		return
	var vp := get_viewport().get_visible_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		return
	# Escala compacta estilo Fallout 2 High-Res (100px nativo en pantallas ~720p, máx 1.25x en 1080p+)
	var s := clampf(vp.y / 640.0, 1.0, 1.25)
	if vp.x < TOTAL_W * s:
		s = vp.x / TOTAL_W
	var bar_w := TOTAL_W * s
	var bar_h := BASE_H * s
	_board.scale = Vector2(s, s)
	_board.position = Vector2((vp.x - bar_w) * 0.5, vp.y - bar_h)

	_backdrop.position = Vector2(0.0, vp.y - bar_h)
	_backdrop.size = Vector2(vp.x, bar_h)

	# Correas de cuero cosido f2_res (hr_ifacelft2 / hr_ifacerht2) a ambos lados
	var board_left := _board.position.x
	var board_right := _board.position.x + bar_w
	if _side_left != null:
		var side_w := 640.0 * s
		_side_left.scale = Vector2(s, s)
		_side_left.position = Vector2(board_left - side_w, vp.y - bar_h)
		_side_left.size = Vector2(640.0, BASE_H)
	if _side_right != null:
		_side_right.scale = Vector2(s, s)
		_side_right.position = Vector2(board_right, vp.y - bar_h)
		_side_right.size = Vector2(640.0, BASE_H)

func _build_ui() -> void:
	# Extensión lateral oscura de acero/cuero envejecido
	_backdrop = ColorRect.new()
	_backdrop.color = Color(0.13, 0.11, 0.08, 1.0)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_backdrop)

	# Correas de cuero cosido originales de BGforgeNet/f2_res (Pip-Boy strap + Vault Boy + hebilla)
	_side_left = TextureRect.new()
	_side_left.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_side_left.stretch_mode = TextureRect.STRETCH_SCALE
	_side_left.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_side_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(SIDE_LEFT_PATH):
		_side_left.texture = load(SIDE_LEFT_PATH) as Texture2D
	add_child(_side_left)

	_side_right = TextureRect.new()
	_side_right.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_side_right.stretch_mode = TextureRect.STRETCH_SCALE
	_side_right.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_side_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(SIDE_RIGHT_PATH):
		_side_right.texture = load(SIDE_RIGHT_PATH) as Texture2D
	add_child(_side_right)

	_board = Control.new()
	_board.size = Vector2(TOTAL_W, BASE_H)
	_board.mouse_filter = Control.MOUSE_FILTER_PASS
	var bf := FalloutTheme.get_body_font()
	if bf != null:
		var th := Theme.new()
		th.default_font = bf
		th.default_font_size = 9 # 1x exacto de font1.fnt
		_board.theme = th
	add_child(_board)

	# 1. Textura oficial nativa hr_iface_800.png (800x99) de BGforgeNet/f2_res — sin estiramiento
	var iface_bg := TextureRect.new()
	iface_bg.position = Vector2.ZERO
	iface_bg.size = Vector2(TOTAL_W, BASE_H)
	iface_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	iface_bg.stretch_mode = TextureRect.STRETCH_SCALE
	iface_bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	iface_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(IFACE_PATH):
		iface_bg.texture = load(IFACE_PATH) as Texture2D
	_board.add_child(iface_bg)

	# Offset horizontal para todos los controles ubicados a la derecha del monitor (800 - 640 = 160)
	var rx := EXTRA_MONITOR_W
	_action_rx = rx

	# 2. Monitor de mensajes nativo de hr_iface_800 (24, 24, 326, 60)
	_monitor_lbl = RichTextLabel.new()
	_monitor_lbl.position = Vector2(24, 24)
	_monitor_lbl.size = Vector2(166 + EXTRA_MONITOR_W, 60)
	_monitor_lbl.bbcode_enabled = true
	_monitor_lbl.scroll_active = true
	_monitor_lbl.scroll_following = true
	_monitor_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_monitor_lbl.add_theme_font_size_override("normal_font_size", 9)
	_monitor_lbl.add_theme_constant_override("line_separation", 1)
	_monitor_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.add_child(_monitor_lbl)

	# 2b. Bombillitos originales AP/Stamina (HLGRN/HLYEL/HLRED 5x5) en (316 + rx + i * 9, 14)
	_bulb_grn = _get_label_tex("hlgrn")
	_bulb_yel = _get_label_tex("hlyel")
	_bulb_red = _get_label_tex("hlred")
	for i in range(AP_LIGHT_COUNT):
		var bulb := TextureRect.new()
		bulb.position = Vector2(316.0 + rx + float(i) * 9.0, 14.0)
		bulb.size = Vector2(5.0, 5.0)
		bulb.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		bulb.stretch_mode = TextureRect.STRETCH_KEEP
		bulb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bulb.texture = _bulb_grn
		_board.add_child(bulb)
		_ap_lights.append(bulb)

	# 3. Sprite original de Fallout 2: SATTKBUP.FRM (188x67) en (267 + rx, 26)
	var plate_tex := TextureRect.new()
	plate_tex.position = Vector2(267 + rx, 26)
	plate_tex.size = Vector2(188, 67)
	plate_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plate_tex.stretch_mode = TextureRect.STRETCH_SCALE
	plate_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	plate_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tex_up: Texture2D = load(ACTION_UP_PATH) as Texture2D if ResourceLoader.exists(ACTION_UP_PATH) else null
	var tex_dn: Texture2D = load(ACTION_DN_PATH) as Texture2D if ResourceLoader.exists(ACTION_DN_PATH) else null
	plate_tex.texture = tex_up
	_board.add_child(plate_tex)

	# Ícono del arma centrado, sin texto de nombre encima (igual que Fallout 2 real)
	_weapon_icon = TextureRect.new()
	_weapon_icon.position = Vector2(278 + rx, 32)
	_weapon_icon.size = Vector2(166, 54)
	_weapon_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_weapon_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_weapon_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_weapon_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.add_child(_weapon_icon)

	# Gráfico central UNARMED.FRM cuando no hay arma equipada
	_unarmed_tex = TextureRect.new()
	_unarmed_tex.position = Vector2(278 + rx, 48)
	_unarmed_tex.size = Vector2(166, 20)
	_unarmed_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_unarmed_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_unarmed_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_unarmed_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_unarmed_tex.visible = false
	_unarmed_tex.texture = _get_label_tex("unarmed")
	_board.add_child(_unarmed_tex)

	# Sprite original de modo de ataque (.FRM) en posición exacta interface.cc: (181 - width, 7)
	_mode_tex = TextureRect.new()
	_mode_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_mode_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mode_tex.stretch_mode = TextureRect.STRETCH_KEEP
	_board.add_child(_mode_tex)

	# Munición discreta abajo a la izquierda (sustituye visualmente a "AP X" de Fallout 2)
	_ammo_lbl = Label.new()
	_ammo_lbl.position = Vector2(274 + rx, 76)
	_ammo_lbl.size = Vector2(80, 12)
	_ammo_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_ammo_lbl.add_theme_font_size_override("font_size", 9)
	_ammo_lbl.add_theme_color_override("font_color", Color(0.95, 0.85, 0.25))
	_ammo_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.add_child(_ammo_lbl)

	# Barra de cooldown: SOLO visible mientras está en cooldown
	_cd_fill = ColorRect.new()
	_cd_fill.position = Vector2(270 + rx, 88)
	_cd_fill.size = Vector2(0, 2)
	_cd_fill.color = Color(0.95, 0.72, 0.20, 0.90)
	_cd_fill.visible = false
	_cd_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.add_child(_cd_fill)

	var action_btn := Button.new()
	action_btn.position = Vector2(267 + rx, 26)
	action_btn.size = Vector2(188, 67)
	action_btn.flat = true
	action_btn.tooltip_text = "Clic: alternar modo de tiro (F)"
	action_btn.button_down.connect(func():
		if tex_dn != null:
			plate_tex.texture = tex_dn
	)
	action_btn.button_up.connect(func():
		if tex_up != null:
			plate_tex.texture = tex_up
	)
	action_btn.mouse_exited.connect(func():
		if tex_up != null:
			plate_tex.texture = tex_up
	)
	action_btn.pressed.connect(_on_action_box_pressed)
	_board.add_child(action_btn)

	# 4. Contadores digitales HP (470 + rx, 39) y AC (470 + rx, 74)
	var hp_bg := ColorRect.new()
	hp_bg.position = Vector2(470 + rx, 39)
	hp_bg.size = Vector2(45, 16)
	hp_bg.color = Color(0.06, 0.06, 0.06, 1.0)
	hp_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.add_child(hp_bg)

	_hp_lbl = Label.new()
	_hp_lbl.position = Vector2(470 + rx, 41)
	_hp_lbl.size = Vector2(45, 13)
	_hp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hp_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hp_lbl.add_theme_font_size_override("font_size", 9)
	_hp_lbl.add_theme_color_override("font_color", Color(0.88, 0.90, 0.85))
	_hp_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.add_child(_hp_lbl)

	var ac_bg := ColorRect.new()
	ac_bg.position = Vector2(470 + rx, 74)
	ac_bg.size = Vector2(45, 16)
	ac_bg.color = Color(0.06, 0.06, 0.06, 1.0)
	ac_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.add_child(ac_bg)

	_ac_lbl = Label.new()
	_ac_lbl.position = Vector2(470 + rx, 76)
	_ac_lbl.size = Vector2(45, 13)
	_ac_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ac_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ac_lbl.add_theme_font_size_override("font_size", 9)
	_ac_lbl.add_theme_color_override("font_color", Color(0.88, 0.90, 0.85))
	_ac_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.add_child(_ac_lbl)

	# 5. Botones clicables exactos de interface.cc (desplazados por rx)
	_add_hotspot(Rect2(218 + rx, 6, 22, 21), "Cambiar arma (B)", func():
		if _character != null and _character.has_method("_cycle_weapon"):
			_character.call("_cycle_weapon")
	)
	_add_hotspot(Rect2(211 + rx, 40, 32, 21), "Inventario (I)", func():
		if _character != null and _character.has_method("_toggle_inventory"):
			_character.call("_toggle_inventory")
	)
	_add_hotspot(Rect2(210 + rx, 61, 34, 34), "Opciones / Pausa (Esc)", func():
		if _character != null and _character.has_method("_toggle_pause"):
			_character.call("_toggle_pause")
	)
	_add_hotspot(Rect2(523 + rx, 6, 22, 21), "Skilldex", func():
		add_monitor_message("Skilldex pendiente.", Color(0.95, 0.82, 0.32))
	)
	_add_hotspot(Rect2(526 + rx, 39, 41, 19), "Mapa (Tab)", func():
		add_monitor_message("Mapa pendiente.", Color(0.95, 0.82, 0.32))
	)
	_add_hotspot(Rect2(526 + rx, 58, 41, 19), "Personaje / S.P.E.C.I.A.L. (F3 Debug)", func():
		if _character != null and _character.has_method("_toggle_debug_hud_mode"):
			_character.call("_toggle_debug_hud_mode")
	)
	_add_hotspot(Rect2(526 + rx, 77, 41, 19), "Pip-Boy 2000 (P)", func():
		add_monitor_message("Pip-Boy 2000 pendiente.", Color(0.95, 0.82, 0.32))
	)

func _add_hotspot(rect: Rect2, tip: String, callback: Callable) -> void:
	var b := Button.new()
	b.position = rect.position
	b.size = rect.size
	b.flat = true
	b.tooltip_text = tip
	b.pressed.connect(callback)
	_board.add_child(b)

func _on_action_box_pressed() -> void:
	if _character != null and _weapon != null and _weapon.burst_count > 1:
		if _character.has_method("_toggle_fire_mode"):
			_character.call("_toggle_fire_mode")

func _get_label_tex(stem: String) -> Texture2D:
	if _label_cache.has(stem):
		return _label_cache[stem] as Texture2D
	var p := LABEL_BASE_PATH + stem + ".png"
	var t: Texture2D = load(p) as Texture2D if ResourceLoader.exists(p) else null
	_label_cache[stem] = t
	return t

func _refresh_weapon() -> void:
	if _weapon_icon == null or _mode_tex == null:
		return
	var icon_tex := _find_weapon_icon(_weapon)
	_weapon_icon.texture = icon_tex

	var is_unarmed := _weapon == null or _weapon.skill_type == "unarmed"
	var is_melee := _weapon != null and _weapon.skill_type == "melee"
	var is_ranged := _weapon != null and _weapon.is_ranged

	# En Fallout 2 real (Temple of Trials), desarmado deja el centro limpio solo con PUNCH/KICK
	_unarmed_tex.visible = false

	var label_stem := ""
	if is_ranged:
		label_stem = "burst" if (_weapon.burst_count > 1 and _is_burst_mode) else "single"
	elif is_melee:
		label_stem = "swing"
	else:
		label_stem = "punch"

	var ltex := _get_label_tex(label_stem)
	if ltex != null:
		_mode_tex.texture = ltex
		var lw := float(ltex.get_width())
		var lh := float(ltex.get_height())
		# Posición exacta de fallout2-ce/src/interface.cc: x = 181 - width, y = 7 dentro de (267, 26)
		_mode_tex.size = Vector2(lw, lh)
		_mode_tex.position = Vector2(267.0 + _action_rx + (181.0 - lw), 26.0 + 7.0)
		_mode_tex.visible = true
	else:
		_mode_tex.visible = false

func _find_weapon_icon(weapon: WeaponData) -> Texture2D:
	if weapon == null or _inventory == null:
		return null
	for slot_item in [_inventory.slot_item1, _inventory.slot_item2]:
		if slot_item != null and slot_item.item_type == ItemData.Type.WEAPON and slot_item.display_name == weapon.weapon_name:
			return slot_item.icon
	for it in _inventory.items:
		if it != null and it.item_type == ItemData.Type.WEAPON and it.display_name == weapon.weapon_name:
			return it.icon
	return null

func _refresh_stats() -> void:
	if _stats == null or _hp_lbl == null:
		return
	_hp_lbl.text = "%03d" % maxi(0, _stats.current_hp)
	var hp_ratio := float(_stats.current_hp) / maxf(1.0, float(_stats.max_hp))
	if hp_ratio >= 0.6:
		_hp_lbl.add_theme_color_override("font_color", Color(0.88, 0.90, 0.85))
	elif hp_ratio >= 0.3:
		_hp_lbl.add_theme_color_override("font_color", Color(0.98, 0.78, 0.24))
	else:
		_hp_lbl.add_theme_color_override("font_color", Color(0.98, 0.26, 0.22))
	_ac_lbl.text = "%03d" % maxi(0, _stats.armor_class)

	# Bombillitos originales AP -> Stamina (10 encendidos a tope, se apagan y recargan)
	var max_sta: float = maxf(1.0, float(_stats.max_stamina))
	var cur_sta: float = clampf(float(_stats.current_stamina), 0.0, max_sta)
	var sta_ratio: float = cur_sta / max_sta
	var lit_count: int = int(floor(sta_ratio * float(AP_LIGHT_COUNT) + 0.001))
	var active_bulb: Texture2D = _bulb_grn
	if sta_ratio < 0.3:
		active_bulb = _bulb_red
	elif sta_ratio < 0.6:
		active_bulb = _bulb_yel
	for i in range(_ap_lights.size()):
		var b := _ap_lights[i]
		b.visible = i < lit_count and active_bulb != null
		if b.visible:
			b.texture = active_bulb

func _refresh_ammo_and_cooldown() -> void:
	if _ammo_lbl == null:
		return
	if _weapon != null and _weapon.is_ranged:
		var reserve := 0
		if _inventory != null and _weapon.ammo_type != "":
			for item in _inventory.items:
				if item != null and item.item_type == ItemData.Type.AMMO and item.ammo_type == _weapon.ammo_type:
					reserve += item.stack_size
		_ammo_lbl.text = "%d/%d" % [_weapon.current_clip, reserve]
	else:
		_ammo_lbl.text = ""

	var in_cd := false
	var cd_ratio := 1.0
	if _character != null:
		var atk_timer := float(_character.get("_attack_timer")) if _character.get("_attack_timer") != null else 0.0
		var can_atk := bool(_character.get("_can_attack")) if _character.get("_can_attack") != null else true
		if not can_atk and _stats != null:
			in_cd = true
			var total := maxf(0.05, _stats.attack_cooldown)
			cd_ratio = clampf(1.0 - atk_timer / total, 0.0, 1.0)
	_cd_fill.visible = in_cd
	if in_cd:
		_cd_fill.size.x = 182.0 * cd_ratio
