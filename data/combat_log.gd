class_name CombatLog
extends CanvasLayer

## Log de combate — esquina inferior izquierda, al ras con el Attack HUD.
## Misma altura que el Attack HUD (~68px). Máximo 2 entradas visibles.

signal message_logged(message: String, color: Color)

const MAX_ENTRIES:    int   = 2       # solo 2 líneas visibles
const ENTRY_LIFETIME: float = 5.5
const FADE_DURATION:  float = 1.2
const PANEL_WIDTH:    float = 240.0
const PANEL_HEIGHT:   float = 68.0   # misma altura que el Attack HUD
const BOTTOM_MARGIN:  float = 8.0    # mismo margen que el Attack HUD

# ── Nodos UI ─────────────────────────────────────────────
var _panel: PanelContainer
var _vbox:  VBoxContainer

# ── Entradas activas ──────────────────────────────────────
var _entries: Array = []

# ─────────────────────────────────────────────────────────
#   Inicialización pública
# ─────────────────────────────────────────────────────────
func setup() -> void:
	layer = 64
	_build_ui()
	if not EventBus.combat_message.is_connected(add_entry):
		EventBus.combat_message.connect(add_entry)

func _exit_tree() -> void:
	if EventBus.combat_message.is_connected(add_entry):
		EventBus.combat_message.disconnect(add_entry)

# ─────────────────────────────────────────────────────────
#   Construcción de la UI
# ─────────────────────────────────────────────────────────
func _build_ui() -> void:
	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(PANEL_WIDTH, PANEL_HEIGHT)
	_panel.mouse_filter        = Control.MOUSE_FILTER_IGNORE
	_panel.clip_contents       = true   # corta texto que se salga
	add_child(_panel)

	# Fondo oscuro con borde — mismo estilo que el Attack HUD
	var style := StyleBoxFlat.new()
	style.bg_color     = Color(0.04, 0.04, 0.06, 0.88)
	style.border_color = Color(0.55, 0.45, 0.20, 0.90)
	for side in [SIDE_TOP, SIDE_BOTTOM, SIDE_LEFT, SIDE_RIGHT]:
		style.set_border_width(side, 1)
	for corner in range(4):
		style.set_corner_radius(corner, 8)
	style.content_margin_left   = 10
	style.content_margin_right  = 10
	style.content_margin_top    = 6
	style.content_margin_bottom = 6
	_panel.add_theme_stylebox_override("panel", style)

	# Contenedor de entradas (sin título, directo al texto)
	_vbox = VBoxContainer.new()
	_vbox.add_theme_constant_override("separation", 3)
	_panel.add_child(_vbox)

# ─────────────────────────────────────────────────────────
#   API pública — añadir entrada
# ─────────────────────────────────────────────────────────
func add_entry(message: String, color: Color) -> void:
	message_logged.emit(message, color)
	var icon := _icon_from_message(message)
	var time  := _timestamp()

	var lbl := RichTextLabel.new()
	lbl.bbcode_enabled  = true
	lbl.fit_content     = true
	lbl.scroll_active   = false
	lbl.custom_minimum_size = Vector2(PANEL_WIDTH - 22.0, 0)
	lbl.add_theme_font_size_override("normal_font_size", 10)

	var hex := color.to_html(false)
	lbl.text = "[color=#666666]%s[/color] %s[color=#%s]%s[/color]" % [time, icon, hex, message]

	lbl.modulate.a = 0.0
	_vbox.add_child(lbl)

	var tw := lbl.create_tween()
	tw.tween_property(lbl, "modulate:a", 1.0, 0.25)

	_entries.append({"label": lbl, "timer": 0.0})

	# Si supera el máximo, quitar la más antigua
	if _entries.size() > MAX_ENTRIES:
		var oldest: Dictionary = _entries.pop_front()
		var old_lbl: Node = oldest["label"]
		if is_instance_valid(old_lbl):
			old_lbl.queue_free()

# ─────────────────────────────────────────────────────────
#   Proceso por frame
# ─────────────────────────────────────────────────────────
func _process(delta: float) -> void:
	# Posición: justo a la izquierda del Attack HUD
	# El Attack HUD mide 210px y está centrado → su borde izq = (vp.x - 210) / 2
	var vp := get_viewport().get_visible_rect().size
	var attack_hud_left := (vp.x - 210.0) / 2.0
	_panel.position = Vector2(
		attack_hud_left - PANEL_WIDTH - 6.0,   # 6px de separación
		vp.y - PANEL_HEIGHT - BOTTOM_MARGIN
	)

	# Envejecer entradas y hacer fade-out de las antiguas
	for i in range(_entries.size() - 1, -1, -1):
		var entry: Dictionary = _entries[i]
		var lbl:   Node       = entry["label"]
		entry["timer"] += delta

		if entry["timer"] > ENTRY_LIFETIME:
			var fade_t: float = (entry["timer"] - ENTRY_LIFETIME) / FADE_DURATION
			if is_instance_valid(lbl):
				lbl.modulate.a = 1.0 - clampf(fade_t, 0.0, 1.0)
			if fade_t >= 1.0:
				if is_instance_valid(lbl):
					lbl.queue_free()
				_entries.remove_at(i)

# ─────────────────────────────────────────────────────────
#   Helpers
# ─────────────────────────────────────────────────────────
func _icon_from_message(msg: String) -> String:
	if msg.contains("CRÍTICO"):  return "💥"
	if msg.contains("Evadido"):  return "🛡"
	if msg.contains("Fallo"):    return "✗ "
	if msg.contains("Sin daño"): return "🛡"
	if msg.contains("Aire"):     return "〜"
	return "⚔ "

func _timestamp() -> String:
	var t := Time.get_ticks_msec() / 1000.0
	var m := int(t / 60) % 60
	var s := int(t) % 60
	return "%d:%02d" % [m, s]
