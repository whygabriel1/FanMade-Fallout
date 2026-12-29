class_name WeaponData
extends Resource

## Datos de un arma equipable.
## Asignable desde el Inspector del CharacterBody2D.

@export_group("Identificación")
@export var weapon_name: String = "Puños"

@export_group("Daño")
@export var damage_min: int = 1
@export var damage_max: int = 4

@export_group("Tipo y Alcance")
## "melee" | "small_guns" | "energy_guns" | "big_guns" | "unarmed"
@export var skill_type: String = "unarmed"
## Alcance efectivo en píxeles (solo relevante para armas de fuego)
@export var range_px: float = 60.0
## Tipo de munición que consume (ej. "10mm"). Vacío = sin munición.
@export var ammo_type: String = ""
## Capacidad del arma
@export var clip_size: int = 1
## Munición cargada actualmente
@export var current_clip: int = 0

@export_group("Requisitos")
@export var strength_req: int = 1
@export var weight: float = 0.0

@export_group("Animaciones de Arma")
## Carpeta dentro de character_vault1 con subcarpetas up_shoot/, down_shoot/, etc.
## Vacío = sin animación de disparo (usa puño como fallback visual).
@export var shoot_anim_folder: String = ""
## Carpeta con la animación de desenfunde. Vacío = sin desenfunde.
@export var draw_anim_folder: String = ""
## Si true → usa resolve_ranged_attack() y animación shoot_<dir>.
@export var is_ranged: bool = false
## Balas disparadas por ráfaga (1 = tiro único, >1 = ráfaga automática).
@export var burst_count: int = 1

# ── Preset de puños (creado cuando no hay arma asignada) ──
static func make_fists() -> WeaponData:
	var w := WeaponData.new()
	w.weapon_name = "Puños"
	w.damage_min = 1
	w.damage_max = 4
	w.skill_type = "unarmed"
	w.range_px = 60.0
	w.strength_req = 1
	w.weight = 0.0
	w.is_ranged = false
	w.clip_size = 1
	w.current_clip = 1
	return w

static func make_10mm_pistol() -> WeaponData:
	var w := WeaponData.new()
	w.weapon_name = "Pistola 10mm"
	w.damage_min = 5
	w.damage_max = 12
	w.skill_type = "small_guns"
	w.range_px = 250.0
	w.ammo_type = "10mm"
	w.strength_req = 2
	w.weight = 2.5
	w.is_ranged = true
	w.clip_size = 12
	w.current_clip = 12
	w.shoot_anim_folder = "10mm_pistol"
	w.draw_anim_folder = "10mm_pistol" # Carpeta con subcarpetas up_draw/, down_draw/ etc.
	return w
