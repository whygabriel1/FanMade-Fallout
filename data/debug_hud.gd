class_name DebugHUD
extends CanvasLayer

## HUD de depuración para el sistema S.P.E.C.I.A.L.
## Se instancia automáticamente desde character.gd.
## Pulsa F1 para mostrar/ocultar.

var _stats: CharacterStats
var _character: Node # referencia al CharacterBody2D

# ── Nodos UI (creados en código) ─────────────────────────
var _root: Control
var _panel: PanelContainer
var _special_lbl: RichTextLabel
var _derived_lbl: RichTextLabel
var _hp_bar: ProgressBar
var _cd_bar: ProgressBar
var _anim_lbl: Label
var _toggle_hint: Label

# ── Estado interno ────────────────────────────────────────
var _hud_visible: bool = true

# ─────────────────────────────────────────────────────────
#   Inicialización pública
# ─────────────────────────────────────────────────────────
func setup(stats: CharacterStats, character: Node) -> void:
	_stats = stats
	_character = character
	layer = 128 # encima de todo
	_build_ui()
	if _stats:
		_stats.stats_changed.connect(_on_stats_changed)

# ─────────────────────────────────────────────────────────
#   Construcción de la UI en código
# ─────────────────────────────────────────────────────────
func _build_ui() -> void:
	# Raíz
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	# Panel principal (esquina superior-izquierda)
	_panel = PanelContainer.new()
	_panel.position = Vector2(8, 8)
	_panel.custom_minimum_size = Vector2(260, 0)
	_root.add_child(_panel)

	# Fondo semi-transparente
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.0, 0.0, 0.0, 0.72)
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_left = 6
	style.corner_radius_bottom_right = 6
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	_panel.add_theme_stylebox_override("panel", style)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	_panel.add_child(vbox)

	# ── Título ──────────────────────────────────────────
	var title := Label.new()
	title.text = "◈ S.P.E.C.I.A.L. DEBUG"
	title.add_theme_color_override("font_color", Color(1.0, 0.78, 0.2))
	title.add_theme_font_size_override("font_size", 11)
	vbox.add_child(title)

	_add_separator(vbox)

	# ── Barra de HP ─────────────────────────────────────
	var hp_lbl := Label.new()
	hp_lbl.text = "HP"
	hp_lbl.add_theme_font_size_override("font_size", 10)
	hp_lbl.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
	vbox.add_child(hp_lbl)

	_hp_bar = ProgressBar.new()
	_hp_bar.custom_minimum_size = Vector2(0, 12)
	_hp_bar.show_percentage = false
	_hp_bar.add_theme_color_override("font_color", Color.WHITE)
	_style_bar(_hp_bar, Color(0.85, 0.15, 0.15), Color(0.25, 0.07, 0.07))
	vbox.add_child(_hp_bar)

	# ── Barra de cooldown de ataque ─────────────────────
	var cd_lbl := Label.new()
	cd_lbl.text = "ATK Cooldown"
	cd_lbl.add_theme_font_size_override("font_size", 10)
	cd_lbl.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
	vbox.add_child(cd_lbl)

	_cd_bar = ProgressBar.new()
	_cd_bar.custom_minimum_size = Vector2(0, 12)
	_cd_bar.show_percentage = false
	_style_bar(_cd_bar, Color(0.2, 0.6, 1.0), Color(0.07, 0.15, 0.28))
	vbox.add_child(_cd_bar)

	_add_separator(vbox)

	# ── Stats S.P.E.C.I.A.L. ────────────────────────────
	_special_lbl = RichTextLabel.new()
	_special_lbl.bbcode_enabled = true
	_special_lbl.fit_content = true
	_special_lbl.scroll_active = false
	_special_lbl.add_theme_font_size_override("normal_font_size", 10)
	vbox.add_child(_special_lbl)

	_add_separator(vbox)

	# ── Stats derivadas ──────────────────────────────────
	_derived_lbl = RichTextLabel.new()
	_derived_lbl.bbcode_enabled = true
	_derived_lbl.fit_content = true
	_derived_lbl.scroll_active = false
	_derived_lbl.add_theme_font_size_override("normal_font_size", 10)
	vbox.add_child(_derived_lbl)

	_add_separator(vbox)

	# ── Animación actual ─────────────────────────────────
	_anim_lbl = Label.new()
	_anim_lbl.add_theme_font_size_override("font_size", 10)
	_anim_lbl.add_theme_color_override("font_color", Color(0.6, 1.0, 0.6))
	vbox.add_child(_anim_lbl)

	# ── Hint de toggle ───────────────────────────────────
	_toggle_hint = Label.new()
	_toggle_hint.text = "[F1] Ocultar HUD"
	_toggle_hint.add_theme_font_size_override("font_size", 9)
	_toggle_hint.add_theme_color_override("font_color", Color(0.5, 0.5, 0.5))
	_root.add_child(_toggle_hint)
	_toggle_hint.position = Vector2(8, 0) # se reubica en _process

	_refresh_all()

# ─────────────────────────────────────────────────────────
#   Proceso por frame
# ─────────────────────────────────────────────────────────
func _process(_delta: float) -> void:
	if Input.is_key_pressed(KEY_F1) and not _f1_held:
		_f1_held = true
		_hud_visible = !_hud_visible
		_panel.visible = _hud_visible
		_toggle_hint.text = "[F1] " + ("Ocultar HUD" if _hud_visible else "Mostrar HUD")
	elif not Input.is_key_pressed(KEY_F1):
		_f1_held = false

	if not _hud_visible:
		return

	_update_dynamic()

	# Reposicionar hint debajo del panel
	_toggle_hint.position = Vector2(8, _panel.position.y + _panel.size.y + 4)

var _f1_held: bool = false

# ─────────────────────────────────────────────────────────
#   Actualización dinámica (cada frame)
# ─────────────────────────────────────────────────────────
func _update_dynamic() -> void:
	if not _stats:
		return

	# HP bar
	_hp_bar.max_value = _stats.max_hp
	_hp_bar.value = _stats.current_hp

	# Cooldown bar: leído desde el personaje
	var can_atk: bool = true
	var cd_timer: float = 0.0
	var cd_max: float = _stats.attack_cooldown
	var anim_name: String = "—"

	if _character:
		if _character.has_method("get"):
			can_atk = _character.get("_can_attack") if "_can_attack" in _character else true
			cd_timer = _character.get("_attack_timer") if "_attack_timer" in _character else 0.0
		# Animación actual
		var spr = _character.get_node_or_null("AnimatedSprite2D")
		if spr:
			anim_name = spr.animation

	_cd_bar.max_value = cd_max if cd_max > 0 else 1.0
	_cd_bar.value = cd_timer if not can_atk else 0.0

	# Label animación
	_anim_lbl.text = "Anim: " + anim_name + ("  ⚡READY" if can_atk else "  ⏳%.2fs" % cd_timer)

# ─────────────────────────────────────────────────────────
#   Actualización de stats (cuando cambian)
# ─────────────────────────────────────────────────────────
func _on_stats_changed() -> void:
	_refresh_all()

func _refresh_all() -> void:
	if not _stats:
		return
	_refresh_special()
	_refresh_derived()

func _refresh_special() -> void:
	var s := _stats
	var txt := ""
	txt += _stat_line("S", s.strength)
	txt += _stat_line("P", s.perception)
	txt += _stat_line("E", s.endurance)
	txt += _stat_line("C", s.charisma)
	txt += _stat_line("I", s.intelligence)
	txt += _stat_line("A", s.agility)
	txt += _stat_line("L", s.luck)
	_special_lbl.text = txt

func _refresh_derived() -> void:
	var s := _stats
	var txt := ""
	txt += "[color=#aaffaa]Max HP[/color]  %d  |  [color=#aaffaa]AC[/color] %d\n" % [s.max_hp, s.armor_class]
	txt += "[color=#aaffaa]Spd[/color] %.0f px/s  |  [color=#aaffaa]cd[/color] %.2fs\n" % [100.0 + s.agility * 16.0, s.attack_cooldown]
	txt += "[color=#aaffaa]PRange[/color] %.0fpx  |  [color=#aaffaa]Seq[/color] %d\n" % [s.perception_range, s.sequence]
	txt += "[color=#aaffaa]Guns[/color] %d  [color=#aaffaa]Mel[/color] %d  [color=#aaffaa]Med[/color] %d\n" % [s.skill_small_guns, s.skill_melee, s.skill_medicine]
	# Armadura activa
	if s.damage_threshold > 0 or s.damage_resistance > 0.0:
		txt += "[color=#ffc84a]DT[/color] %d  |  [color=#ffc84a]DR[/color] %d%%" % [s.damage_threshold, int(s.damage_resistance * 100)]
	else:
		txt += "[color=#555555]Sin armadura[/color]"
	_derived_lbl.text = txt

# ─────────────────────────────────────────────────────────
#   Helpers internos
# ─────────────────────────────────────────────────────────
func _stat_line(letter: String, value: int) -> String:
	var color := _value_color(value)
	var bar := _mini_bar(value, 10)
	return "[color=#ffc84a]%s[/color] [color=%s]%2d[/color] %s\n" % [letter, color, value, bar]

func _value_color(v: int) -> String:
	if v <= 3: return "#ff5555"
	if v <= 5: return "#ffaa55"
	if v <= 7: return "#ffffaa"
	return "#55ff55"

func _mini_bar(value: int, max_val: int) -> String:
	var filled := int((float(value) / max_val) * 10)
	var empty := 10 - filled
	return "[color=#55ff55]" + "█".repeat(filled) + "[/color][color=#333333]" + "░".repeat(empty) + "[/color]"

func _add_separator(parent: Control) -> void:
	var sep := HSeparator.new()
	sep.add_theme_color_override("color", Color(1, 1, 1, 0.1))
	parent.add_child(sep)

func _style_bar(bar: ProgressBar, fill_color: Color, bg_color: Color) -> void:
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill_color
	fg.corner_radius_top_left = 3
	fg.corner_radius_top_right = 3
	fg.corner_radius_bottom_left = 3
	fg.corner_radius_bottom_right = 3
	bar.add_theme_stylebox_override("fill", fg)

	var bg := StyleBoxFlat.new()
	bg.bg_color = bg_color
	bg.corner_radius_top_left = 3
	bg.corner_radius_top_right = 3
	bg.corner_radius_bottom_left = 3
	bg.corner_radius_bottom_right = 3
	bar.add_theme_stylebox_override("background", bg)
