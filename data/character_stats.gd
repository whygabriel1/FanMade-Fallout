class_name CharacterStats
extends Resource

## Sistema S.P.E.C.I.A.L. — Fase 1
## Todos los atributos base están limitados entre 1 y 10.
## Las estadísticas derivadas se recalculan automáticamente
## cada vez que un atributo cambia, y se emite stats_changed.

signal stats_changed

# ─────────────────────────────────────────────
#  Identidad y Tag Skills (Fallout 2: 3 skills con +20%)
# ─────────────────────────────────────────────
@export var character_name: String = "Morador"
@export var tagged_skills: Array[String] = []

# ─────────────────────────────────────────────
#  S.P.E.C.I.A.L.  — Atributos base (1–10)
# ─────────────────────────────────────────────
@export_group("S.P.E.C.I.A.L.")

@export_range(1, 10) var strength: int = 5:
	set(val):
		strength = clampi(val, 1, 10)
		_recalculate()
		stats_changed.emit()

@export_range(1, 10) var perception: int = 5:
	set(val):
		perception = clampi(val, 1, 10)
		_recalculate()
		stats_changed.emit()

@export_range(1, 10) var endurance: int = 5:
	set(val):
		endurance = clampi(val, 1, 10)
		_recalculate()
		stats_changed.emit()

@export_range(1, 10) var charisma: int = 5:
	set(val):
		charisma = clampi(val, 1, 10)
		_recalculate()
		stats_changed.emit()

@export_range(1, 10) var intelligence: int = 5:
	set(val):
		intelligence = clampi(val, 1, 10)
		_recalculate()
		stats_changed.emit()

@export_range(1, 10) var agility: int = 5:
	set(val):
		agility = clampi(val, 1, 10)
		_recalculate()
		stats_changed.emit()

@export_range(1, 10) var luck: int = 5:
	set(val):
		luck = clampi(val, 1, 10)
		_recalculate()
		stats_changed.emit()

# ─────────────────────────────────────────────
#  Estadísticas Derivadas  (calculadas, no editar)
# ─────────────────────────────────────────────
@export_group("Derived Stats")

## HP máximo: 15 + Fuerza + (2 × Resistencia)
var max_hp: int = 0

## HP actual durante el juego
var current_hp: int = 0

## Stamina máxima para correr (100 base + 20 × Resistencia)
var max_stamina: float = 0.0

## Stamina actual 
var current_stamina: float = 0.0

## Recuperación de Stamina por segundo (15 base + 3 × Resistencia)
var stamina_recovery_rate: float = 0.0

## Clase de Armadura base = Agilidad (penaliza la tirada del enemigo)
var armor_class: int = 0

## Peso máximo cargable: 25 + (Fuerza × 25)
var carry_weight: float = 0.0

## Secuencia (quién detecta primero): 2 × Percepción
var sequence: int = 0

## Cooldown de ataque en segundos: 2.0 − (Agilidad × 0.1)
## Mínimo 0.2 s para no romper el juego con Agilidad 10
var attack_cooldown: float = 0.0

## Distancia máxima de auto-aim / visibilidad: 100 + (Percepción × 30) px
var perception_range: float = 0.0

# ─────────────────────────────────────────────
#  Habilidades / Skills  (calculadas)
# ─────────────────────────────────────────────
@export_group("Skills")

## Armas pequeñas: 5 + (4 × Agilidad)
var skill_small_guns: int = 0

## Armas cuerpo a cuerpo: 20 + (2 × (Fuerza + Resistencia))
var skill_melee: int = 0

## Medicina: 2 × (Inteligencia + Percepción)
var skill_medicine: int = 0

## Sigilo: 5 + (3 × Agilidad)
var skill_sneak: int = 0

## Discurso / Persuasión: 5 × Carisma
var skill_speech: int = 0

## Reparación: 3 × Inteligencia
var skill_repair: int = 0

# ─────────────────────────────────────────────
#  Armadura equipada  (editable en Inspector)
# ─────────────────────────────────────────────
@export_group("Equipped Armor")

## Umbral de daño (DT): si el golpe no supera esto, no hace daño
@export var damage_threshold: int = 0

## Resistencia al daño (DR): porcentaje de reducción (0.0–0.95)
@export_range(0.0, 0.95, 0.01) var damage_resistance: float = 0.0

# ─────────────────────────────────────────────
#  Inicialización
# ─────────────────────────────────────────────
func _init() -> void:
	_recalculate()

# ─────────────────────────────────────────────
#  Recálculo de stats derivadas
# ─────────────────────────────────────────────
func _recalculate() -> void:
	# Vida
	max_hp = 15 + strength + (2 * endurance)
	if current_hp <= 0:
		current_hp = max_hp # Inicializa al arrancar

	# Combate
	armor_class = agility
	attack_cooldown = maxf(0.2, 2.0 - (agility * 0.1))
	perception_range = 100.0 + (perception * 30.0)

	# Logística y Stamina
	carry_weight = 25.0 + (strength * 25.0)
	sequence = 2 * perception
	
	max_stamina = 100.0 + (endurance * 20.0)
	stamina_recovery_rate = 15.0 + (endurance * 3.0)
	
	if current_stamina <= 0.0 and max_stamina > 0.0:
		current_stamina = max_stamina
	else:
		current_stamina = minf(current_stamina, max_stamina)

	# Skills (base + bono de +20% por Tag Skill de Fallout 2)
	skill_small_guns = 5 + (4 * agility) + (20 if tagged_skills.has("small_guns") else 0)
	skill_melee = 20 + (2 * (strength + endurance)) + (20 if tagged_skills.has("melee") else 0)
	skill_medicine = 2 * (intelligence + perception) + (20 if tagged_skills.has("medicine") else 0)
	skill_sneak = 5 + (3 * agility) + (20 if tagged_skills.has("sneak") else 0)
	skill_speech = 5 * charisma + (20 if tagged_skills.has("speech") else 0)
	skill_repair = 3 * intelligence + (20 if tagged_skills.has("repair") else 0)

func apply_creation_profile(s: int, p: int, e: int, c: int, i: int, a: int, l: int, tags: Array[String], cname: String = "Morador") -> void:
	character_name = cname.strip_edges() if not cname.strip_edges().is_empty() else "Morador"
	tagged_skills = tags.duplicate()
	strength = clampi(s, 1, 10)
	perception = clampi(p, 1, 10)
	endurance = clampi(e, 1, 10)
	charisma = clampi(c, 1, 10)
	intelligence = clampi(i, 1, 10)
	agility = clampi(a, 1, 10)
	luck = clampi(l, 1, 10)
	_recalculate()
	current_hp = max_hp
	current_stamina = max_stamina
	stats_changed.emit()

# ─────────────────────────────────────────────
#  API pública — Buffs / Debuffs
# ─────────────────────────────────────────────

## Aplica un modificador temporal a un atributo S.P.E.C.I.A.L.
## (Psycho, RadAway, nivel, etc.)
func apply_buff(attribute: String, amount: int) -> void:
	match attribute:
		"strength": strength += amount
		"perception": perception += amount
		"endurance": endurance += amount
		"charisma": charisma += amount
		"intelligence": intelligence += amount
		"agility": agility += amount
		"luck": luck += amount
		_:
			push_warning("CharacterStats: atributo desconocido → " + attribute)

# ─────────────────────────────────────────────
#  API pública — Daño
# ─────────────────────────────────────────────

## Aplica daño YA CALCULADO (sin pasar por DT/DR de nuevo).
## Úsalo cuando el daño viene de CombatSystem.resolve_*,
## que ya aplicó la fórmula DT + DR internamente.
func apply_final_damage(final_damage: int) -> void:
	current_hp = maxi(0, current_hp - final_damage)
	stats_changed.emit()

## Recibe daño BRUTO y aplica la fórmula DT + DR internamente.
## Úsalo solo si el daño no pasó por CombatSystem.
## Devuelve el daño real recibido.
func take_damage(raw_damage: int) -> int:
	var after_dt := maxi(0, raw_damage - damage_threshold)
	var final_dmg := int(after_dt * (1.0 - damage_resistance))
	current_hp = maxi(0, current_hp - final_dmg)
	stats_changed.emit()
	return final_dmg

## Recupera HP (curación, vendas, stimpak, etc.)
func heal(amount: int) -> void:
	current_hp = mini(current_hp + amount, max_hp)
	stats_changed.emit()

## True si el personaje está muerto
func is_dead() -> bool:
	return current_hp <= 0

# ─────────────────────────────────────────────
#  Debug — imprime un resumen en consola
# ─────────────────────────────────────────────
func print_sheet() -> void:
	print("=== CHARACTER SHEET ===")
	print("S:%d P:%d E:%d C:%d I:%d A:%d L:%d" % [
		strength, perception, endurance, charisma, intelligence, agility, luck])
	print("HP: %d/%d  |  AC: %d  |  ATK cd: %.2fs" % [
		current_hp, max_hp, armor_class, attack_cooldown])
	print("Small Guns: %d  |  Melee: %d  |  Medicine: %d" % [
		skill_small_guns, skill_melee, skill_medicine])
	print("Sneak: %d  |  Speech: %d  |  Repair: %d" % [
		skill_sneak, skill_speech, skill_repair])
	print("Carry: %.0f  |  Sequence: %d  |  Perc Range: %.0fpx" % [
		carry_weight, sequence, perception_range])
	print("DT: %d  |  DR: %.0f%%" % [damage_threshold, damage_resistance * 100])
	print("=======================")
