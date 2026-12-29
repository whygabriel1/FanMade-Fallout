class_name ItemData
extends Resource

## Resource base para todos los ítems del juego.
## Cubre armas, armaduras, consumibles, munición y chatarra.
## Los campos específicos de cada tipo se activan según `item_type`.

# ─────────────────────────────────────────────────────────
#  Tipo de ítem
# ─────────────────────────────────────────────────────────
enum Type {
	WEAPON,
	ARMOR,
	CONSUMABLE,
	AMMO,
	JUNK,
	MISC,
}

# ─────────────────────────────────────────────────────────
#  Datos generales (todos los ítems)
# ─────────────────────────────────────────────────────────
@export_group("General")
@export var id: String = ""
@export var display_name: String = "Ítem desconocido"
@export var description: String = ""
@export var item_type: Type = Type.MISC
@export var icon: Texture2D = null
@export var weight: float = 0.5 ## Peso por unidad (lbs)
@export var value: int = 1 ## Valor en Caps
@export var max_stack: int = 1 ## 1 = no apilable; >1 = apilable
var stack_size: int = 1 ## Cantidad actual (no se expone al Inspector)

# ─────────────────────────────────────────────────────────
#  Consumibles (Stimpak, Radaway, etc.)
# ─────────────────────────────────────────────────────────
@export_group("Consumable")
@export var heal_hp: int = 0
@export var buff_attribute: String = "" ## "strength", "agility", etc.
@export var buff_amount: int = 0
@export var buff_duration: float = 0.0 ## 0 = permanente

# ─────────────────────────────────────────────────────────
#  Armadura
# ─────────────────────────────────────────────────────────
@export_group("Armor")
@export var armor_dt: int = 0 ## Damage Threshold
@export var armor_dr: float = 0.0 ## Damage Resistance (0.0–0.95)

# ─────────────────────────────────────────────────────────
#  Arma
# ─────────────────────────────────────────────────────────
@export_group("Weapon")
@export var damage_min: int = 0
@export var damage_max: int = 0
@export var weapon_range_px: float = 60.0
@export var skill_type: String = "unarmed" ## "unarmed","melee","small_guns"
@export var ammo_type: String = ""
@export var strength_req: int = 1
## Munición actual cargada
@export var current_clip: int = 0
## Capacidad máxima del cargador
@export var clip_size: int = 1
## Si true → es un arma de fuego. Usa animación shoot_<dir> y combate ranged.
@export var is_ranged: bool = false
## Carpeta dentro de character_vault1 con las subcarpetas de animación de disparo.
@export var shoot_anim_folder: String = ""
## Carpeta con animación de desenfunde. Vacío = sin desenfunde.
@export var draw_anim_folder: String = ""
## Balas disparadas por ráfaga (1 = tiro único, >1 = ráfaga automática).
@export var burst_count: int = 1

# ─────────────────────────────────────────────────────────
#  API pública
# ─────────────────────────────────────────────────────────
func get_total_weight() -> float:
	return weight * stack_size

func get_type_label() -> String:
	match item_type:
		Type.WEAPON: return "ARMA"
		Type.ARMOR: return "ARMADURA"
		Type.CONSUMABLE: return "CONSUMIBLE"
		Type.AMMO: return "MUNICIÓN"
		Type.JUNK: return "CHATARRA"
		_: return "MISC"

## Crea una copia independiente con stack_size propio.
func clone(qty: int = 1) -> ItemData:
	var c := ItemData.new()
	c.id = id
	c.display_name = display_name
	c.description = description
	c.item_type = item_type
	c.icon = icon
	c.weight = weight
	c.value = value
	c.max_stack = max_stack
	c.stack_size = qty
	c.heal_hp = heal_hp
	c.buff_attribute = buff_attribute
	c.buff_amount = buff_amount
	c.buff_duration = buff_duration
	c.armor_dt = armor_dt
	c.armor_dr = armor_dr
	c.damage_min = damage_min
	c.damage_max = damage_max
	c.weapon_range_px = weapon_range_px
	c.skill_type = skill_type
	c.ammo_type = ammo_type
	c.strength_req = strength_req
	c.is_ranged = is_ranged
	c.current_clip = current_clip
	c.clip_size = clip_size
	c.shoot_anim_folder = shoot_anim_folder
	c.draw_anim_folder = draw_anim_folder
	c.burst_count = burst_count
	return c

## Convierte este ítem de tipo WEAPON en un WeaponData para usar en combate.
func to_weapon_data() -> WeaponData:
	var w := WeaponData.new()
	w.weapon_name = display_name
	w.damage_min = damage_min
	w.damage_max = damage_max
	w.skill_type = skill_type
	w.range_px = weapon_range_px
	w.ammo_type = ammo_type
	w.strength_req = strength_req
	w.weight = weight
	w.is_ranged = is_ranged
	w.current_clip = current_clip
	w.clip_size = clip_size
	w.shoot_anim_folder = shoot_anim_folder
	w.draw_anim_folder = draw_anim_folder
	w.burst_count = burst_count
	return w

# ─────────────────────────────────────────────────────────
#  Fábrica — ítems de ejemplo predefinidos
# ─────────────────────────────────────────────────────────
static func _load_icon(stem: String) -> Texture2D:
	var p := "res://data/ui/icons/" + stem + ".png"
	if ResourceLoader.exists(p):
		return load(p) as Texture2D
	return null

static func make_stimpak(qty: int = 1) -> ItemData:
	var i := ItemData.new()
	i.id = "stimpak"
	i.display_name = "Stimpak"
	i.description = "Paquete médico de emergencia. Recupera 30 HP."
	i.item_type = Type.CONSUMABLE
	i.icon = _load_icon("stimpak")
	i.weight = 0.5
	i.value = 175
	i.max_stack = 20
	i.stack_size = qty
	i.heal_hp = 30
	return i

static func make_ammo_10mm(qty: int = 1) -> ItemData:
	var i := ItemData.new()
	i.id = "ammo_10mm"
	i.display_name = "Bala 10mm"
	i.description = "Munición estándar para pistolas de 10mm."
	i.item_type = Type.AMMO
	i.icon = _load_icon("ammo_10mm")
	i.weight = 0.02
	i.value = 2
	i.max_stack = 200
	i.stack_size = qty
	i.ammo_type = "10mm"
	return i

static func make_combat_knife() -> ItemData:
	var i := ItemData.new()
	i.id = "combat_knife"
	i.display_name = "Cuchillo de Combate"
	i.description = "Una hoja afilada de acero. Favorita de los Raiders."
	i.item_type = Type.WEAPON
	i.icon = _load_icon("knife")
	i.weight = 1.0
	i.value = 100
	i.max_stack = 1
	i.stack_size = 1
	i.damage_min = 5
	i.damage_max = 12
	i.weapon_range_px = 60.0
	i.skill_type = "melee"
	i.strength_req = 2
	return i

static func make_leather_armor() -> ItemData:
	var i := ItemData.new()
	i.id = "leather_armor"
	i.display_name = "Armadura de Cuero"
	i.description = "Protección básica de cuero curtido. Mejor que nada."
	i.item_type = Type.ARMOR
	i.icon = _load_icon("leather_armor")
	i.weight = 8.0
	i.value = 250
	i.max_stack = 1
	i.stack_size = 1
	i.armor_dt = 4
	i.armor_dr = 0.20
	return i

static func make_caps(qty: int = 1) -> ItemData:
	var i := ItemData.new()
	i.id = "caps"
	i.display_name = "Caps"
	i.description = "La moneda del yermo. Tapas de botella radiactivas."
	i.item_type = Type.MISC
	i.icon = _load_icon("caps")
	i.weight = 0.0
	i.value = 1
	i.max_stack = 9999
	i.stack_size = qty
	return i

static func make_10mm_pistol(qty: int = 1) -> ItemData:
	var i := ItemData.new()
	i.id = "pistol_10mm"
	i.display_name = "Pistola 10mm"
	i.description = "Pistola semiautoática estándar. Confiable y común en el yermo."
	i.item_type = Type.WEAPON
	i.icon = _load_icon("10mm_pistol")
	i.weight = 2.5
	i.value = 300
	i.max_stack = 1
	i.stack_size = qty
	i.damage_min = 5
	i.damage_max = 12
	i.weapon_range_px = 250.0
	i.skill_type = "small_guns"
	i.ammo_type = "10mm"
	i.strength_req = 2
	i.is_ranged = true
	i.clip_size = 12
	i.current_clip = 12
	i.shoot_anim_folder = "10mm_pistol"
	i.draw_anim_folder = "10mm_pistol" # Carpeta con subcarpetas up_draw/, down_draw/ etc.
	return i

static func make_10mm_smg(qty: int = 1) -> ItemData:
	var i := ItemData.new()
	i.id = "smg_10mm"
	i.display_name = "Subfusil 10mm (SMG)"
	i.description = "Subfusil automático compacto de calibre 10mm. Capaz de ráfagas letales a media distancia."
	i.item_type = Type.WEAPON
	i.icon = _load_icon("10mm_smg")
	i.weight = 5.0
	i.value = 1000
	i.max_stack = 1
	i.stack_size = qty
	i.damage_min = 5
	i.damage_max = 12
	i.weapon_range_px = 240.0
	i.skill_type = "small_guns"
	i.ammo_type = "10mm"
	i.strength_req = 4
	i.is_ranged = true
	i.clip_size = 30
	i.current_clip = 30
	i.shoot_anim_folder = "10mm_smg"
	i.draw_anim_folder = "10mm_smg"
	i.burst_count = 10
	return i
