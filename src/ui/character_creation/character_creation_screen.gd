class_name CharacterCreationScreen
extends Control
## Pantalla independiente de creación de personaje S.P.E.C.I.A.L. + 3 Tag Skills + 2 Optional Traits
## con coordenadas y assets exactos de alexbatalov/fallout2-ce/src/character_editor.cc:
##   - EDTRCRTE.FRM (640x480), NAMEOFF/AGEOFF/SEXOFF, BIGNUM.FRM (14x24)
##   - TGSKLOFF/ON.FRM en Skills (x=347) y Optional Traits (x=23 / x=298, y=352)
##   - LILREDUP/DN.FRM en (345,454), (457,454), (553,454)
##   - Vault Boy 140x117 (art/skilldex/*.FRM) en el pergamino inferior derecho

signal creation_completed(profile: Dictionary)
signal creation_cancelled()

@export var next_scene_path: String = "res://scenes/world/test.tscn"
@export var standalone_mode: bool = true

const FRAME_PATH   := "res://data/ui/frames/edtrcrte.png"
const BIGNUM_PATH  := "res://data/ui/char_editor/bignum.png"
const RED_UP_PATH  := "res://data/ui/char_editor/lilredup.png"
const RED_DN_PATH  := "res://data/ui/char_editor/lilreddn.png"
const TAG_OFF_PATH := "res://data/ui/char_editor/tgskloff.png"
const TAG_ON_PATH  := "res://data/ui/char_editor/tgsklon.png"
const NAME_OFF_PATH := "res://data/ui/char_editor/nameoff.png"
const NAME_ON_PATH  := "res://data/ui/char_editor/nameon.png"
const AGE_OFF_PATH  := "res://data/ui/char_editor/ageoff.png"
const AGE_ON_PATH   := "res://data/ui/char_editor/ageon.png"
const SEX_OFF_PATH  := "res://data/ui/char_editor/sexoff.png"
const SEX_ON_PATH   := "res://data/ui/char_editor/sexon.png"
const CHARWIN_PATH  := "res://data/ui/char_editor/charwin.png"
const NAMEBOX_PATH  := "res://data/ui/char_editor/namebox.png"
const AGEBOX_PATH   := "res://data/ui/char_editor/agebox.png"
const DONEBOX_PATH  := "res://data/ui/char_editor/donebox.png"
const SLU_PATH      := "res://data/ui/char_editor/slu.png"
const SLD_PATH      := "res://data/ui/char_editor/sld.png"
const SRU_PATH      := "res://data/ui/char_editor/sru.png"
const SRD_PATH      := "res://data/ui/char_editor/srd.png"
const VAULTBOY_DIR  := "res://data/ui/char_editor/vaultboy/"

const BOARD_W := 640.0
const BOARD_H := 480.0
const MAX_TAGS := 3
const MAX_TRAITS := 2
const START_POOL := 5

# Calificaciones cortas que caben exactas dentro de la ventanilla 46px (x=99..145)
const RATINGS := [
	"", "Nulo", "Malo", "Pobre", "Bajo", "Medio",
	"Bueno", "Alto", "Genial", "Épico", "Héroe"
]

const STAT_DEFS := [
	{"key": "strength",     "name": "Fuerza",       "desc": "Potencia física bruta. Sube HP máximo (+1), peso cargable (+25 lb) y Melé."},
	{"key": "perception",   "name": "Percepción",   "desc": "Sentidos agudos. Sube detección (+30 px), Secuencia y Medicina."},
	{"key": "endurance",    "name": "Resistencia",  "desc": "Aguante físico. Sube HP (+2), Stamina (+20), recuperación y Melé."},
	{"key": "charisma",     "name": "Carisma",      "desc": "Encanto personal. Aumenta Discurso (+5%) en diálogos y trueque."},
	{"key": "intelligence", "name": "Inteligencia", "desc": "Astucia técnica. Aumenta Medicina y Reparación."},
	{"key": "agility",      "name": "Agilidad",     "desc": "Reflejos. Sube velocidad, AC, Armas pequeñas, Sigilo y baja cooldown."},
	{"key": "luck",         "name": "Suerte",       "desc": "Azar del yermo. Sube probabilidad base de crítico y Targeted Shots."},
]

const SKILL_DEFS := [
	{"key": "small_guns", "name": "Armas peq.",   "desc": "Pistolas 10mm, subfusiles y rifles. Base: 5 + 4×AG. Tag: +20%."},
	{"key": "melee",      "name": "Melé / Puños", "desc": "Combate cuerpo a cuerpo. Base: 20 + 2×(ST+EN). Tag: +20%."},
	{"key": "medicine",   "name": "Medicina",     "desc": "Primeros auxilios. Base: 2×(IN+PE). Tag: +20%."},
	{"key": "sneak",      "name": "Sigilo",       "desc": "Moverse sin ser visto. Base: 5 + 3×AG. Tag: +20%."},
	{"key": "speech",     "name": "Discurso",     "desc": "Persuasión en diálogos. Base: 5×CH. Tag: +20%."},
	{"key": "repair",     "name": "Reparación",   "desc": "Reparar armas y el Highwayman. Base: 3×IN. Tag: +20%."},
]

# 16 Rasgos Opcionales auténticos de Fallout 2 (trait.cc: 8 izq + 8 der, máx 2)
const TRAIT_DEFS := [
	{"key": "fast_metab",  "name": "Metab. rápido",  "icon": "endurance",    "desc": "Curación más rápida, pero menor resistencia a veneno y radiación."},
	{"key": "bruiser",     "name": "Brutote",        "icon": "strength",     "desc": "Más fuerza en combate melé, a cambio de ataques algo más lentos."},
	{"key": "small_frame", "name": "Cuerpo chico",   "icon": "agility",      "desc": "+1 Agilidad, pero cargas menos peso máximo."},
	{"key": "one_hander",  "name": "Una mano",       "icon": "small_guns",   "desc": "Mejor puntería con pistolas/armas de una mano; peor con armas de dos manos."},
	{"key": "finesse",     "name": "Fino",           "icon": "luck",         "desc": "+10% de golpe crítico, pero el daño base se reduce un 30%."},
	{"key": "kamikaze",    "name": "Kamikaze",       "icon": "agility",      "desc": "Reaccionas más rápido (Secuencia), pero pierdes Clase de Armadura natural."},
	{"key": "heavy_hand",  "name": "Mano pesada",    "icon": "melee",        "desc": "Golpes melé más fuertes, pero críticos menos devastadores."},
	{"key": "fast_shot",   "name": "Tiro rápido",    "icon": "small_guns",   "desc": "Menor cooldown con armas de fuego, pero no puedes hacer Targeted Shots."},
	{"key": "bloody_mess", "name": "Sanguinario",    "icon": "strength",     "desc": "Los enemigos mueren de las formas más violentas posibles."},
	{"key": "jinxed",      "name": "Gafe",           "icon": "luck",         "desc": "Más fallos críticos en combate... tanto para enemigos como para ti."},
	{"key": "good_nature", "name": "Buena índole",   "icon": "charisma",     "desc": "Mejor Medicina y Discurso, a cambio de menos habilidad en armas."},
	{"key": "chem_rel",    "name": "Adicto quím.",   "icon": "medicine",     "desc": "Mayor riesgo de adicción, pero recuperación más rápida."},
	{"key": "chem_res",    "name": "Resist. quím.",  "icon": "endurance",    "desc": "Los químicos duran la mitad, pero casi nunca causan adicción."},
	{"key": "night_pers",  "name": "Nocturno",       "icon": "perception",   "desc": "Más percepción e inteligencia de noche, menos durante el día."},
	{"key": "skilled",     "name": "Habilidoso",     "icon": "intelligence", "desc": "Más puntos de habilidad al subir de nivel, menos Perks."},
	{"key": "gifted",      "name": "Dotado",         "icon": "luck",         "desc": "+1 a todos los S.P.E.C.I.A.L., pero -10% inicial a todas las habilidades."},
]

var _vals: Dictionary = {
	"strength": 5, "perception": 5, "endurance": 5, "charisma": 5,
	"intelligence": 5, "agility": 5, "luck": 5,
}
var _pool: int = START_POOL
var _tags: Array[String] = []
var _traits: Array[String] = []
var _char_name: String = "MORADOR"
var _age: int = 22
var _is_female: bool = false

var _bignum_tex: Texture2D = null
var _tag_off_tex: Texture2D = null
var _tag_on_tex: Texture2D = null
var _red_up_tex: Texture2D = null
var _red_dn_tex: Texture2D = null

var _board: Control = null
var _name_lbl: Label = null
var _age_lbl: Label = null
var _sex_lbl: Label = null
var _active_popup: Control = null
var _stat_odometers: Dictionary = {}
var _stat_rat_lbls: Dictionary = {}
var _pool_odo: Array[TextureRect] = []
var _tags_odo: Array[TextureRect] = []
var _derived_top_lbl: Label = null
var _derived_bot_lbl: Label = null
var _skill_rows: Dictionary = {}
var _trait_rows: Dictionary = {}
var _desc_title_lbl: Label = null
var _desc_body_lbl: Label = null
var _vaultboy_tex: TextureRect = null

func _ready() -> void:
	if standalone_mode and _board == null:
		setup(null)

func setup(initial_stats: CharacterStats = null) -> void:
	if initial_stats != null:
		_vals["strength"] = initial_stats.strength
		_vals["perception"] = initial_stats.perception
		_vals["endurance"] = initial_stats.endurance
		_vals["charisma"] = initial_stats.charisma
		_vals["intelligence"] = initial_stats.intelligence
		_vals["agility"] = initial_stats.agility
		_vals["luck"] = initial_stats.luck
		var used: int = 0
		for k in _vals.keys():
			used += int(_vals[k])
		_pool = maxi(0, 40 - used)
		_tags = initial_stats.tagged_skills.duplicate()

	if ResourceLoader.exists(BIGNUM_PATH):
		_bignum_tex = load(BIGNUM_PATH) as Texture2D
	if ResourceLoader.exists(TAG_OFF_PATH):
		_tag_off_tex = load(TAG_OFF_PATH) as Texture2D
	if ResourceLoader.exists(TAG_ON_PATH):
		_tag_on_tex = load(TAG_ON_PATH) as Texture2D
	if ResourceLoader.exists(RED_UP_PATH):
		_red_up_tex = load(RED_UP_PATH) as Texture2D
	if ResourceLoader.exists(RED_DN_PATH):
		_red_dn_tex = load(RED_DN_PATH) as Texture2D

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
	var s := minf(vp.x / BOARD_W, vp.y / BOARD_H)
	s = maxf(1.0, floor(s * 2.0) / 2.0)
	_board.scale = Vector2(s, s)
	_board.position = Vector2(
		round((vp.x - BOARD_W * s) * 0.5),
		round((vp.y - BOARD_H * s) * 0.5)
	)

func _make_odometer(pos: Vector2) -> Array[TextureRect]:
	var digits: Array[TextureRect] = []
	for d in range(2):
		var tr := TextureRect.new()
		tr.position = pos + Vector2(d * 14, 0)
		tr.size = Vector2(14, 24)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_SCALE
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_board.add_child(tr)
		digits.append(tr)
	return digits

func _set_odometer(digits: Array[TextureRect], value: int, use_red: bool = false) -> void:
	if _bignum_tex == null or digits.size() < 2:
		return
	var v := clampi(value, 0, 99)
	var base_idx := 12 if use_red else 0
	var d_vals := [int(v / 10), v % 10]
	for i in range(2):
		var at := AtlasTexture.new()
		at.atlas = _bignum_tex
		at.region = Rect2((base_idx + d_vals[i]) * 14, 0, 14, 24)
		digits[i].texture = at

func _add_red_action_button(red_pos: Vector2, label_text: String, cb: Callable) -> void:
	var hf := FalloutTheme.get_header_font()
	var tbtn := TextureButton.new()
	tbtn.position = red_pos
	tbtn.size = Vector2(15, 16)
	tbtn.texture_normal = _red_up_tex
	tbtn.texture_pressed = _red_dn_tex
	tbtn.texture_hover = _red_up_tex
	tbtn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tbtn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tbtn.pressed.connect(cb)
	_board.add_child(tbtn)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.position = red_pos + Vector2(18, -1)
	lbl.size = Vector2(72, 18)
	lbl.clip_text = true
	lbl.add_theme_color_override("font_color", Color(0.68, 0.56, 0.24))
	if hf != null:
		lbl.add_theme_font_override("font", hf)
		lbl.add_theme_font_size_override("font_size", 16)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.add_child(lbl)

	var hit := Button.new()
	hit.position = red_pos + Vector2(16, -2)
	hit.size = Vector2(74, 20)
	hit.flat = true
	hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	hit.pressed.connect(cb)
	_board.add_child(hit)

func _build_ui() -> void:
	var bf := FalloutTheme.get_body_font()
	var hf := FalloutTheme.get_header_font()

	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.02, 0.02, 0.02, 1.0)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)

	_board = Control.new()
	_board.size = Vector2(BOARD_W, BOARD_H)
	_board.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_board)

	var bg := TextureRect.new()
	bg.position = Vector2.ZERO
	bg.size = Vector2(BOARD_W, BOARD_H)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists(FRAME_PATH):
		bg.texture = load(FRAME_PATH) as Texture2D
	_board.add_child(bg)

	# 1. Placas superiores NAME / AGE / SEX exactas de character_editor.cc (x=9, 154, 235)
	# Todas renderizadas en font3 (16px) centradas sobre su placa, sin textbox incrustado.
	# Al hacer clic en NAME o AGE se abre el popup modal auténtico de CHARWIN.FRM.
	var name_btn := TextureButton.new()
	name_btn.position = Vector2(9, 0)
	name_btn.size = Vector2(145, 35)
	if ResourceLoader.exists(NAME_OFF_PATH):
		name_btn.texture_normal = load(NAME_OFF_PATH) as Texture2D
	if ResourceLoader.exists(NAME_ON_PATH):
		name_btn.texture_pressed = load(NAME_ON_PATH) as Texture2D
	name_btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	name_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	name_btn.pressed.connect(_open_name_popup)
	_board.add_child(name_btn)

	_name_lbl = Label.new()
	_name_lbl.position = Vector2(12, 7)
	_name_lbl.size = Vector2(139, 19)
	_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_name_lbl.clip_text = true
	_name_lbl.add_theme_color_override("font_color", Color(0.68, 0.56, 0.24))
	if hf != null:
		_name_lbl.add_theme_font_override("font", hf)
		_name_lbl.add_theme_font_size_override("font_size", 16)
	_name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.add_child(_name_lbl)

	var age_btn := TextureButton.new()
	age_btn.position = Vector2(154, 0)
	age_btn.size = Vector2(81, 32)
	if ResourceLoader.exists(AGE_OFF_PATH):
		age_btn.texture_normal = load(AGE_OFF_PATH) as Texture2D
	if ResourceLoader.exists(AGE_ON_PATH):
		age_btn.texture_pressed = load(AGE_ON_PATH) as Texture2D
	age_btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	age_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	age_btn.pressed.connect(_open_age_popup)
	_board.add_child(age_btn)

	_age_lbl = Label.new()
	_age_lbl.position = Vector2(156, 6)
	_age_lbl.size = Vector2(77, 19)
	_age_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_age_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_age_lbl.clip_text = true
	_age_lbl.add_theme_color_override("font_color", Color(0.68, 0.56, 0.24))
	if hf != null:
		_age_lbl.add_theme_font_override("font", hf)
		_age_lbl.add_theme_font_size_override("font_size", 16)
	_age_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.add_child(_age_lbl)

	var sex_btn := TextureButton.new()
	sex_btn.position = Vector2(235, 0)
	sex_btn.size = Vector2(80, 32)
	if ResourceLoader.exists(SEX_OFF_PATH):
		sex_btn.texture_normal = load(SEX_OFF_PATH) as Texture2D
	if ResourceLoader.exists(SEX_ON_PATH):
		sex_btn.texture_pressed = load(SEX_ON_PATH) as Texture2D
	sex_btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sex_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	sex_btn.pressed.connect(func():
		_is_female = not _is_female
		AudioManager.play_sfx("ui_click", -5.0, 0.03)
		_refresh()
	)
	_board.add_child(sex_btn)

	_sex_lbl = Label.new()
	_sex_lbl.position = Vector2(237, 6)
	_sex_lbl.size = Vector2(76, 19)
	_sex_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sex_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sex_lbl.clip_text = true
	_sex_lbl.add_theme_color_override("font_color", Color(0.68, 0.56, 0.24))
	if hf != null:
		_sex_lbl.add_theme_font_override("font", hf)
		_sex_lbl.add_theme_font_size_override("font_size", 16)
	_sex_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.add_child(_sex_lbl)

	# 2. 7 filas S.P.E.C.I.A.L. con BIGNUM.FRM (x=59, y=38+i*33) y calificación sin desborde
	for i in range(STAT_DEFS.size()):
		var sd: Dictionary = STAT_DEFS[i]
		var key: String = str(sd["key"])
		var y := 38 + i * 33

		_stat_odometers[key] = _make_odometer(Vector2(59, y))

		var rat_lbl := Label.new()
		rat_lbl.position = Vector2(101, y + 7)
		rat_lbl.size = Vector2(43, 12)
		rat_lbl.clip_text = true
		rat_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rat_lbl.add_theme_color_override("font_color", FalloutTheme.COL_CRT_GREEN)
		if bf != null:
			rat_lbl.add_theme_font_override("font", bf)
			rat_lbl.add_theme_font_size_override("font_size", 9)
		_board.add_child(rat_lbl)
		_stat_rat_lbls[key] = rat_lbl

		var hover_btn := Button.new()
		hover_btn.position = Vector2(14, y)
		hover_btn.size = Vector2(132, 24)
		hover_btn.flat = true
		hover_btn.mouse_entered.connect(func(): _show_card(key, str(sd["name"]), str(sd["desc"])))
		hover_btn.pressed.connect(func(): _show_card(key, str(sd["name"]), str(sd["desc"])))
		_board.add_child(hover_btn)

		var plus_btn := Button.new()
		plus_btn.position = Vector2(149, y)
		plus_btn.size = Vector2(17, 12)
		plus_btn.flat = true
		plus_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		plus_btn.pressed.connect(func(): _change_stat(key, 1, sd))
		_board.add_child(plus_btn)

		var minus_btn := Button.new()
		minus_btn.position = Vector2(149, y + 12)
		minus_btn.size = Vector2(17, 12)
		minus_btn.flat = true
		minus_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		minus_btn.pressed.connect(func(): _change_stat(key, -1, sd))
		_board.add_child(minus_btn)

	# 3. PUNTOS RESTANTES (character_editor.cc L1402-1407: font3 + BIGNUM en 126,282)
	var pts_txt := Label.new()
	pts_txt.text = "PUNTOS"
	pts_txt.position = Vector2(20, 286)
	pts_txt.size = Vector2(96, 18)
	pts_txt.add_theme_color_override("font_color", Color(0.68, 0.56, 0.24))
	if hf != null:
		pts_txt.add_theme_font_override("font", hf)
		pts_txt.add_theme_font_size_override("font_size", 16)
	_board.add_child(pts_txt)
	_pool_odo = _make_odometer(Vector2(126, 282))

	# 4. Monitores centrales (clip_contents = true, cero desbordes!)
	_derived_top_lbl = Label.new()
	_derived_top_lbl.position = Vector2(190, 44)
	_derived_top_lbl.size = Vector2(126, 108)
	_derived_top_lbl.clip_text = false
	_derived_top_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_derived_top_lbl.add_theme_color_override("font_color", FalloutTheme.COL_CRT_GREEN)
	if bf != null:
		_derived_top_lbl.add_theme_font_override("font", bf)
		_derived_top_lbl.add_theme_font_size_override("font_size", 9)
	_board.add_child(_derived_top_lbl)

	_derived_bot_lbl = Label.new()
	_derived_bot_lbl.position = Vector2(190, 180)
	_derived_bot_lbl.size = Vector2(126, 124)
	_derived_bot_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_derived_bot_lbl.add_theme_color_override("font_color", FalloutTheme.COL_CRT_GREEN)
	if bf != null:
		_derived_bot_lbl.add_theme_font_override("font", bf)
		_derived_bot_lbl.add_theme_font_size_override("font_size", 9)
	_board.add_child(_derived_bot_lbl)

	# 5. OPTIONAL TRAITS exactos de character_editor.cc (L77-L83: x=23 izq, x=298 der, y=352, paso 13px!)
	var tr_hdr := Label.new()
	tr_hdr.text = "RASGOS OPCIONALES"
	tr_hdr.position = Vector2(50, 326)
	tr_hdr.size = Vector2(240, 18)
	tr_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tr_hdr.add_theme_color_override("font_color", Color(0.68, 0.56, 0.24))
	if hf != null:
		tr_hdr.add_theme_font_override("font", hf)
		tr_hdr.add_theme_font_size_override("font_size", 16)
	_board.add_child(tr_hdr)

	for ti in range(TRAIT_DEFS.size()):
		var td: Dictionary = TRAIT_DEFS[ti]
		var tkey: String = str(td["key"])
		var is_left := ti < 8
		var row_i := ti if is_left else (ti - 8)
		var ty := 352 + row_i * 13

		var led := TextureRect.new()
		led.position = Vector2(23 if is_left else 298, ty)
		led.size = Vector2(17, 11)
		led.texture = _tag_off_tex
		led.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		led.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_board.add_child(led)

		var tb := Button.new()
		tb.position = Vector2(46 if is_left else 174, ty - 2)
		tb.size = Vector2(122, 14)
		tb.flat = true
		tb.clip_text = true
		tb.alignment = HORIZONTAL_ALIGNMENT_LEFT if is_left else HORIZONTAL_ALIGNMENT_RIGHT
		tb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		if bf != null:
			tb.add_theme_font_override("font", bf)
			tb.add_theme_font_size_override("font_size", 9)
		tb.mouse_entered.connect(func(): _show_card(str(td["icon"]), str(td["name"]), str(td["desc"])))
		tb.pressed.connect(func(): _toggle_trait(tkey, td))
		_board.add_child(tb)

		# También clic directo sobre el botón LED lateral
		var led_hit := Button.new()
		led_hit.position = Vector2(22 if is_left else 297, ty - 1)
		led_hit.size = Vector2(19, 13)
		led_hit.flat = true
		led_hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		led_hit.pressed.connect(func(): _toggle_trait(tkey, td))
		_board.add_child(led_hit)

		_trait_rows[tkey] = {"btn": tb, "led": led}

	# 6. SKILLS + TAG SKILLS (character_editor.cc L59: TAG_SKILLS_BUTTON_X = 347)
	var sk_hdr := Label.new()
	sk_hdr.text = "HABILIDADES"
	sk_hdr.position = Vector2(376, 6)
	sk_hdr.size = Vector2(180, 18)
	sk_hdr.add_theme_color_override("font_color", Color(0.68, 0.56, 0.24))
	if hf != null:
		sk_hdr.add_theme_font_override("font", hf)
		sk_hdr.add_theme_font_size_override("font_size", 16)
	_board.add_child(sk_hdr)

	for si in range(SKILL_DEFS.size()):
		var sk: Dictionary = SKILL_DEFS[si]
		var skey: String = str(sk["key"])
		var sy := 36 + si * 24

		var led := TextureRect.new()
		led.position = Vector2(347, sy + 4)
		led.size = Vector2(17, 11)
		led.texture = _tag_off_tex
		led.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		led.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_board.add_child(led)

		var led_btn := Button.new()
		led_btn.position = Vector2(346, sy + 2)
		led_btn.size = Vector2(19, 15)
		led_btn.flat = true
		led_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		led_btn.pressed.connect(func(): _toggle_tag(skey, sk))
		_board.add_child(led_btn)

		var sb := Button.new()
		sb.position = Vector2(376, sy)
		sb.size = Vector2(236, 18)
		sb.flat = true
		sb.clip_text = true
		sb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		sb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		if bf != null:
			sb.add_theme_font_override("font", bf)
			sb.add_theme_font_size_override("font_size", 9)
		sb.mouse_entered.connect(func(): _show_card(skey, str(sk["name"]), str(sk["desc"])))
		sb.pressed.connect(func(): _toggle_tag(skey, sk))
		_board.add_child(sb)
		_skill_rows[skey] = {"btn": sb, "led": led}

	var tag_txt := Label.new()
	tag_txt.text = "TAG SKILLS"
	tag_txt.position = Vector2(378, 234)
	tag_txt.size = Vector2(130, 18)
	tag_txt.add_theme_color_override("font_color", Color(0.68, 0.56, 0.24))
	if hf != null:
		tag_txt.add_theme_font_override("font", hf)
		tag_txt.add_theme_font_size_override("font_size", 16)
	_board.add_child(tag_txt)
	_tags_odo = _make_odometer(Vector2(522, 230))

	# 7. Pergamino inferior derecho: Título + descripción + Vault Boy 140x117
	_desc_title_lbl = Label.new()
	_desc_title_lbl.position = Vector2(352, 274)
	_desc_title_lbl.size = Vector2(266, 18)
	_desc_title_lbl.clip_text = true
	_desc_title_lbl.add_theme_color_override("font_color", Color(0.10, 0.06, 0.03))
	if hf != null:
		_desc_title_lbl.add_theme_font_override("font", hf)
		_desc_title_lbl.add_theme_font_size_override("font_size", 16)
	_board.add_child(_desc_title_lbl)

	var desc_clip := Control.new()
	desc_clip.position = Vector2(352, 298)
	desc_clip.size = Vector2(128, 138)
	desc_clip.clip_contents = true
	_board.add_child(desc_clip)

	_desc_body_lbl = Label.new()
	_desc_body_lbl.position = Vector2.ZERO
	_desc_body_lbl.size = Vector2(128, 138)
	_desc_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc_body_lbl.add_theme_color_override("font_color", Color(0.15, 0.10, 0.05))
	if bf != null:
		_desc_body_lbl.add_theme_font_override("font", bf)
		_desc_body_lbl.add_theme_font_size_override("font_size", 9)
	desc_clip.add_child(_desc_body_lbl)

	_vaultboy_tex = TextureRect.new()
	_vaultboy_tex.position = Vector2(483, 304)
	_vaultboy_tex.size = Vector2(140, 117)
	_vaultboy_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vaultboy_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_vaultboy_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_vaultboy_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.add_child(_vaultboy_tex)

	# 8. Botones rojos exactos de character_editor.cc (L62-69: 345, 457, 553, y=454)
	_add_red_action_button(Vector2(345, 454), "RESET", _reset_defaults)
	_add_red_action_button(Vector2(457, 454), "LISTO", _on_done_pressed)
	_add_red_action_button(Vector2(553, 454), "CANCEL", _on_cancel_pressed)

	_show_card("strength", "S.P.E.C.I.A.L.", "Reparte 5 puntos (+/-), elige 3 Tag Skills (+20%) y hasta 2 Rasgos Opcionales.")

func _change_stat(key: String, delta: int, sd: Dictionary) -> void:
	var cur: int = int(_vals[key])
	if delta > 0:
		if _pool <= 0 or cur >= 10:
			return
		_vals[key] = cur + 1
		_pool -= 1
	else:
		if cur <= 1:
			return
		_vals[key] = cur - 1
		_pool += 1
	AudioManager.play_sfx("ui_click", -5.0, 0.03)
	_show_card(key, str(sd["name"]), str(sd["desc"]))
	_refresh()

func _toggle_tag(skey: String, sk: Dictionary) -> void:
	if _tags.has(skey):
		_tags.erase(skey)
	else:
		if _tags.size() >= MAX_TAGS:
			_show_card(skey, "Máximo 3 Tags", "Ya elegiste 3 Tag Skills. Quita una antes de marcar otra.")
			return
		_tags.append(skey)
	AudioManager.play_sfx("ui_click", -4.0, 0.03)
	_show_card(skey, str(sk["name"]), str(sk["desc"]))
	_refresh()

func _toggle_trait(tkey: String, td: Dictionary) -> void:
	if _traits.has(tkey):
		_traits.erase(tkey)
	else:
		if _traits.size() >= MAX_TRAITS:
			_show_card(str(td["icon"]), "Máximo 2 Rasgos", "Solo puedes elegir hasta 2 Rasgos Opcionales (regla Fallout 2).")
			return
		_traits.append(tkey)
	AudioManager.play_sfx("ui_click", -4.0, 0.03)
	_show_card(str(td["icon"]), str(td["name"]), str(td["desc"]))
	_refresh()

func _reset_defaults() -> void:
	for k in _vals.keys():
		_vals[k] = 5
	_pool = START_POOL
	_tags.clear()
	_traits.clear()
	_age = 22
	_is_female = false
	AudioManager.play_sfx("but_out", -4.0, 0.02)
	_refresh()

func _on_done_pressed() -> void:
	if _pool > 0:
		_show_card("luck", "Faltan puntos", "Reparte los %d puntos S.P.E.C.I.A.L. restantes." % _pool)
		return
	if _tags.size() < MAX_TAGS:
		_show_card("small_guns", "Faltan Tags", "Marca %d Tag Skills (+20%%) antes de continuar." % (MAX_TAGS - _tags.size()))
		return
	AudioManager.play_sfx("but_in", -3.0, 0.02)
	var profile := _vals.duplicate()
	profile["tags"] = _tags.duplicate()
	profile["traits"] = _traits.duplicate()
	profile["age"] = _age
	profile["sex"] = "F" if _is_female else "M"
	profile["name"] = _char_name if not _char_name.is_empty() else "MORADOR"
	GameState.pending_character_profile = profile
	GameState.has_created_character = true
	creation_completed.emit(profile)
	if standalone_mode and ResourceLoader.exists(next_scene_path):
		get_tree().change_scene_to_file(next_scene_path)

func _on_cancel_pressed() -> void:
	AudioManager.play_sfx("but_out", -4.0, 0.02)
	creation_cancelled.emit()
	if standalone_mode and ResourceLoader.exists(next_scene_path):
		get_tree().change_scene_to_file(next_scene_path)

func _show_card(icon_key: String, title: String, body: String) -> void:
	if _desc_title_lbl:
		_desc_title_lbl.text = title.to_upper()
	if _desc_body_lbl:
		_desc_body_lbl.text = body
	if _vaultboy_tex:
		var path := VAULTBOY_DIR + icon_key + ".png"
		if ResourceLoader.exists(path):
			_vaultboy_tex.texture = load(path) as Texture2D

func _close_active_popup() -> void:
	if _active_popup != null and is_instance_valid(_active_popup):
		_active_popup.queue_free()
	_active_popup = null

func _open_name_popup() -> void:
	_close_active_popup()
	AudioManager.play_sfx("but_in", -5.0, 0.02)
	var bf := FalloutTheme.get_body_font()
	var hf := FalloutTheme.get_header_font()

	var overlay := Control.new()
	overlay.position = Vector2.ZERO
	overlay.size = Vector2(BOARD_W, BOARD_H)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_board.add_child(overlay)
	_active_popup = overlay

	# character_editor.cc L3204: CHARWIN en (17, 0)
	var win := TextureRect.new()
	win.position = Vector2(17, 0)
	win.size = Vector2(139, 72)
	if ResourceLoader.exists(CHARWIN_PATH):
		win.texture = load(CHARWIN_PATH) as Texture2D
	win.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	overlay.add_child(win)

	var namebox := TextureRect.new()
	namebox.position = Vector2(13, 13)
	namebox.size = Vector2(111, 20)
	if ResourceLoader.exists(NAMEBOX_PATH):
		namebox.texture = load(NAMEBOX_PATH) as Texture2D
	namebox.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	win.add_child(namebox)

	var edit_clip := Control.new()
	edit_clip.position = Vector2(16, 16)
	edit_clip.size = Vector2(104, 14)
	edit_clip.clip_contents = true
	win.add_child(edit_clip)

	var edit := LineEdit.new()
	# Godot 4 fuerza min_size.y = 31px en LineEdit; lo centramos con offset negativo dentro del clip 104x14.
	edit.position = Vector2(0, -9)
	edit.size = Vector2(104, 31)
	edit.text = _char_name
	edit.max_length = 11
	edit.flat = true
	edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	var empty_sb := StyleBoxEmpty.new()
	empty_sb.content_margin_left = 0
	empty_sb.content_margin_right = 0
	empty_sb.content_margin_top = 0
	empty_sb.content_margin_bottom = 0
	edit.add_theme_stylebox_override("normal", empty_sb)
	edit.add_theme_stylebox_override("focus", empty_sb)
	edit.add_theme_color_override("font_color", FalloutTheme.COL_CRT_GREEN)
	edit.add_theme_color_override("caret_color", FalloutTheme.COL_CRT_GREEN)
	edit.add_theme_constant_override("minimum_character_width", 0)
	if bf != null:
		edit.add_theme_font_override("font", bf)
		edit.add_theme_font_size_override("font_size", 9)
	edit_clip.add_child(edit)
	edit.grab_focus()
	edit.caret_column = edit.text.length()

	var donebox := TextureRect.new()
	donebox.position = Vector2(13, 40)
	donebox.size = Vector2(108, 24)
	if ResourceLoader.exists(DONEBOX_PATH):
		donebox.texture = load(DONEBOX_PATH) as Texture2D
	donebox.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	win.add_child(donebox)

	var done_red := TextureButton.new()
	done_red.position = Vector2(26, 44)
	done_red.size = Vector2(15, 16)
	done_red.texture_normal = _red_up_tex
	done_red.texture_pressed = _red_dn_tex
	done_red.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	done_red.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	win.add_child(done_red)

	var done_lbl := Label.new()
	done_lbl.text = "LISTO"
	done_lbl.position = Vector2(48, 43)
	done_lbl.size = Vector2(64, 18)
	done_lbl.add_theme_color_override("font_color", Color(0.68, 0.56, 0.24))
	if hf != null:
		done_lbl.add_theme_font_override("font", hf)
		done_lbl.add_theme_font_size_override("font_size", 16)
	done_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	win.add_child(done_lbl)

	var confirm := func():
		var cleaned := edit.text.strip_edges().to_upper()
		if not cleaned.is_empty():
			_char_name = cleaned
		AudioManager.play_sfx("but_out", -5.0, 0.02)
		_close_active_popup()
		_refresh()

	done_red.pressed.connect(confirm)
	edit.text_submitted.connect(func(_t: String): confirm.call())

	var done_hit := Button.new()
	done_hit.position = Vector2(42, 42)
	done_hit.size = Vector2(72, 20)
	done_hit.flat = true
	done_hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	done_hit.pressed.connect(confirm)
	win.add_child(done_hit)

func _open_age_popup() -> void:
	_close_active_popup()
	AudioManager.play_sfx("but_in", -5.0, 0.02)
	var hf := FalloutTheme.get_header_font()

	var overlay := Control.new()
	overlay.position = Vector2.ZERO
	overlay.size = Vector2(BOARD_W, BOARD_H)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_board.add_child(overlay)
	_active_popup = overlay

	# character_editor.cc L3336: CHARWIN en (154, 0)
	var win := TextureRect.new()
	win.position = Vector2(154, 0)
	win.size = Vector2(139, 72)
	if ResourceLoader.exists(CHARWIN_PATH):
		win.texture = load(CHARWIN_PATH) as Texture2D
	win.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	overlay.add_child(win)

	var agebox := TextureRect.new()
	agebox.position = Vector2(8, 7)
	agebox.size = Vector2(124, 29)
	if ResourceLoader.exists(AGEBOX_PATH):
		agebox.texture = load(AGEBOX_PATH) as Texture2D
	agebox.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	win.add_child(agebox)

	var age_digits: Array[TextureRect] = []
	for d in range(2):
		var tr := TextureRect.new()
		tr.position = Vector2(55 + d * 14, 10)
		tr.size = Vector2(14, 24)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_SCALE
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		win.add_child(tr)
		age_digits.append(tr)
	_set_odometer(age_digits, _age, false)

	var prev_btn := TextureButton.new()
	prev_btn.position = Vector2(19, 13)
	prev_btn.size = Vector2(20, 18)
	if ResourceLoader.exists(SLU_PATH):
		prev_btn.texture_normal = load(SLU_PATH) as Texture2D
	if ResourceLoader.exists(SLD_PATH):
		prev_btn.texture_pressed = load(SLD_PATH) as Texture2D
	prev_btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	prev_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	prev_btn.pressed.connect(func():
		if _age > 16:
			_age -= 1
			AudioManager.play_sfx("ui_click", -5.0, 0.03)
			_set_odometer(age_digits, _age, false)
			_refresh()
	)
	win.add_child(prev_btn)

	var next_btn := TextureButton.new()
	next_btn.position = Vector2(105, 13)
	next_btn.size = Vector2(20, 18)
	if ResourceLoader.exists(SRU_PATH):
		next_btn.texture_normal = load(SRU_PATH) as Texture2D
	if ResourceLoader.exists(SRD_PATH):
		next_btn.texture_pressed = load(SRD_PATH) as Texture2D
	next_btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	next_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	next_btn.pressed.connect(func():
		if _age < 35:
			_age += 1
			AudioManager.play_sfx("ui_click", -5.0, 0.03)
			_set_odometer(age_digits, _age, false)
			_refresh()
	)
	win.add_child(next_btn)

	var donebox := TextureRect.new()
	donebox.position = Vector2(13, 40)
	donebox.size = Vector2(108, 24)
	if ResourceLoader.exists(DONEBOX_PATH):
		donebox.texture = load(DONEBOX_PATH) as Texture2D
	donebox.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	win.add_child(donebox)

	var done_red := TextureButton.new()
	done_red.position = Vector2(26, 44)
	done_red.size = Vector2(15, 16)
	done_red.texture_normal = _red_up_tex
	done_red.texture_pressed = _red_dn_tex
	done_red.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	done_red.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	win.add_child(done_red)

	var done_lbl := Label.new()
	done_lbl.text = "LISTO"
	done_lbl.position = Vector2(48, 43)
	done_lbl.size = Vector2(64, 18)
	done_lbl.add_theme_color_override("font_color", Color(0.68, 0.56, 0.24))
	if hf != null:
		done_lbl.add_theme_font_override("font", hf)
		done_lbl.add_theme_font_size_override("font_size", 16)
	done_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	win.add_child(done_lbl)

	var confirm := func():
		AudioManager.play_sfx("but_out", -5.0, 0.02)
		_close_active_popup()
		_refresh()

	done_red.pressed.connect(confirm)
	var done_hit := Button.new()
	done_hit.position = Vector2(42, 42)
	done_hit.size = Vector2(72, 20)
	done_hit.flat = true
	done_hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	done_hit.pressed.connect(confirm)
	win.add_child(done_hit)

func _refresh() -> void:
	_name_lbl.text = _char_name
	_age_lbl.text = "AGE %d" % _age
	_sex_lbl.text = "MUJER" if _is_female else "HOMBRE"

	for sd in STAT_DEFS:
		var key: String = str(sd["key"])
		var v: int = int(_vals[key])
		_set_odometer(_stat_odometers[key], v, false)
		(_stat_rat_lbls[key] as Label).text = RATINGS[clampi(v, 1, 10)]

	_set_odometer(_pool_odo, _pool, _pool > 0)
	var tags_rem := MAX_TAGS - _tags.size()
	_set_odometer(_tags_odo, tags_rem, tags_rem > 0)

	var s: int = int(_vals["strength"])
	var p: int = int(_vals["perception"])
	var e: int = int(_vals["endurance"])
	var c: int = int(_vals["charisma"])
	var i: int = int(_vals["intelligence"])
	var a: int = int(_vals["agility"])
	var l: int = int(_vals["luck"])

	_derived_top_lbl.text = "HP Máx.: %d\nClase Arm.: %d\nSTA Máx.: %d\nPeso: %d lb\nSecuencia: %d\nCooldown: %.2fs" % [
		15 + s + 2 * e, a, 100 + e * 20, 25 + s * 25, 2 * p, maxf(0.2, 2.0 - a * 0.1)
	]
	_derived_bot_lbl.text = "Crítico: %d%%\nDetección: %d\nVelocidad: %d\nRec. STA: %d/s\nBono Melé: +%d" % [
		l, 100 + p * 30, 100 + a * 16, 15 + e * 3, int(s / 2)
	]

	var skill_vals := {
		"small_guns": 5 + 4 * a,
		"melee":      20 + 2 * (s + e),
		"medicine":   2 * (i + p),
		"sneak":      5 + 3 * a,
		"speech":     5 * c,
		"repair":     3 * i,
	}
	for sk in SKILL_DEFS:
		var skey: String = str(sk["key"])
		var is_tag := _tags.has(skey)
		var val: int = int(skill_vals[skey]) + (20 if is_tag else 0)
		var row: Dictionary = _skill_rows[skey]
		var btn := row["btn"] as Button
		var led := row["led"] as TextureRect
		led.texture = _tag_on_tex if is_tag else _tag_off_tex
		btn.text = "%-15s %3d%%" % [str(sk["name"]), val]
		btn.add_theme_color_override("font_color", Color(1.0, 0.96, 0.72) if is_tag else FalloutTheme.COL_CRT_GREEN)
		btn.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))

	for td in TRAIT_DEFS:
		var tkey: String = str(td["key"])
		var is_on := _traits.has(tkey)
		var row: Dictionary = _trait_rows[tkey]
		var btn := row["btn"] as Button
		var led := row["led"] as TextureRect
		led.texture = _tag_on_tex if is_on else _tag_off_tex
		btn.text = str(td["name"])
		btn.add_theme_color_override("font_color", Color(1.0, 0.96, 0.72) if is_on else FalloutTheme.COL_CRT_GREEN)
		btn.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
