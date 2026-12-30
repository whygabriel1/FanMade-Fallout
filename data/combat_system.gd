class_name CombatSystem
extends RefCounted

## Motor de resolución de combate — Sistema S.P.E.C.I.A.L.
## Todas las funciones son estáticas: no necesita instancia.
##
## Flujo de un ataque:
##   1. Tirada de Acierto  D100  vs  (Skill - AC_enemigo - penalización)
##   2. Tirada de Daño          del rango del arma
##   3. Tirada de Crítico  D100  vs  Suerte del atacante
##   4. Aplicar armadura        fórmula DT + DR

# ─────────────────────────────────────────────────────────
#   Zonas de impacto — valores exactos de fallout2-ce/src/combat.cc (L172, L3853)
# ─────────────────────────────────────────────────────────
enum HitLocation {
	HEAD,
	LEFT_ARM,
	RIGHT_ARM,
	TORSO,
	RIGHT_LEG,
	LEFT_LEG,
	EYES,
	GROIN,
	UNCALLED,
}

const HIT_LOCATION_PENALTIES := {
	HitLocation.HEAD:      -40,
	HitLocation.LEFT_ARM:  -30,
	HitLocation.RIGHT_ARM: -30,
	HitLocation.TORSO:       0,
	HitLocation.RIGHT_LEG: -20,
	HitLocation.LEFT_LEG:  -20,
	HitLocation.EYES:      -60,
	HitLocation.GROIN:     -30,
	HitLocation.UNCALLED:    0,
}

const HIT_LOCATION_LABELS := {
	HitLocation.HEAD:      "Cabeza",
	HitLocation.LEFT_ARM:  "Brazo izq.",
	HitLocation.RIGHT_ARM: "Brazo der.",
	HitLocation.TORSO:     "Torso",
	HitLocation.RIGHT_LEG: "Pierna der.",
	HitLocation.LEFT_LEG:  "Pierna izq.",
	HitLocation.EYES:      "Ojos",
	HitLocation.GROIN:     "Ingle",
	HitLocation.UNCALLED:  "Cuerpo",
}

static func get_location_penalty(hit_location: int) -> int:
	return int(HIT_LOCATION_PENALTIES.get(hit_location, 0))

static func get_location_label(hit_location: int) -> String:
	return str(HIT_LOCATION_LABELS.get(hit_location, "Cuerpo"))

static func calc_hit_chance(
		attacker: CharacterStats,
		target: CharacterStats,
		weapon: WeaponData,
		distance_px: float = 0.0,
		hit_location: int = HitLocation.UNCALLED) -> int:
	var skill := _get_skill(attacker, weapon.skill_type)
	var loc_pen := get_location_penalty(hit_location)
	if weapon.is_ranged:
		var dist_pen := 0
		if distance_px > weapon.range_px:
			dist_pen = int((distance_px - weapon.range_px) / 50.0)
		return clampi(skill - target.armor_class - dist_pen + loc_pen, 5, 95)
	var melee_bonus := 20 if (weapon.skill_type == "melee" or weapon.skill_type == "unarmed") else 0
	return clampi(skill + melee_bonus - target.armor_class + loc_pen, 5, 95)

static func calc_crit_chance(attacker: CharacterStats, hit_location: int = HitLocation.UNCALLED) -> int:
	# fallout2-ce combat.cc L3853: chance - hit_location_penalty[loc] (penalización negativa suma crítico)
	var loc_pen := get_location_penalty(hit_location)
	return clampi(attacker.luck - loc_pen, 1, 95)

# ─────────────────────────────────────────────────────────
#   Estructura del resultado de combate
# ─────────────────────────────────────────────────────────
## Devuelve un Dictionary con:
##   hit         : bool   — ¿el ataque acertó?
##   critical    : bool   — ¿fue un golpe crítico?
##   damage_raw  : int    — daño antes de armadura
##   damage_final: int    — daño real recibido
##   roll_hit    : int    — valor del dado de acierto (1-100)
##   roll_crit   : int    — valor del dado de crítico (1-100)
##   hit_chance  : int    — probabilidad de acierto calculada
##   message     : String — texto para el combat log / floating text
##   color       : Color  — color sugerido para el floating text

# ─────────────────────────────────────────────────────────
#   Ataque cuerpo a cuerpo / sin armas
# ─────────────────────────────────────────────────────────
static func resolve_melee_attack(
		attacker: CharacterStats,
		target:   CharacterStats,
		weapon:   WeaponData,
		hit_location: int = HitLocation.UNCALLED) -> Dictionary:

	var result := _empty_result()
	result["hit_location"] = hit_location

	# ── 1. Tirada de Acierto ──────────────────────────────
	var hit_chance := calc_hit_chance(attacker, target, weapon, 0.0, hit_location)
	var loc_tag := ("[%s] " % get_location_label(hit_location)) if hit_location != HitLocation.UNCALLED else ""
	result["hit_chance"] = hit_chance
	result["roll_hit"]   = randi() % 100 + 1   # 1–100

	if result["roll_hit"] > hit_chance:
		var near_miss: bool = (int(result["roll_hit"]) - hit_chance) <= 10
		if near_miss:
			result["message"] = "%s¡Evadido!  (dado %d vs %d)" % [loc_tag, result["roll_hit"], hit_chance]
			result["color"]   = Color(0.9, 0.75, 0.2)
		else:
			result["message"] = "%sFallo  (dado %d vs %d)" % [loc_tag, result["roll_hit"], hit_chance]
			result["color"]   = Color(0.55, 0.55, 0.55)
		return result

	result["hit"] = true

	# ── 2. Tirada de Daño ─────────────────────────────────
	result["damage_raw"] = randi_range(weapon.damage_min, weapon.damage_max)

	# ── 3. Tirada de Crítico (Suerte + bono por zona fallout2-ce) ──
	var crit_chance := calc_crit_chance(attacker, hit_location)
	result["roll_crit"] = randi() % 100 + 1
	result["critical"]  = result["roll_crit"] <= crit_chance

	if result["critical"]:
		var crit_mult := 3 if hit_location == HitLocation.EYES else 2
		result["damage_raw"]   = result["damage_raw"] * crit_mult
		result["damage_final"] = int(result["damage_raw"] * (1.0 - target.damage_resistance))
		result["status_effect"] = _roll_location_effect(hit_location, true)
		result["message"] = "%sCRITICO! %d dmg (d%d/%d, x%d, ignora DT)" % [
			loc_tag, result["damage_final"], result["roll_hit"], hit_chance, crit_mult]
		result["color"]   = Color(1.0, 0.3, 0.1)
	else:
		var after_dt := maxi(0, result["damage_raw"] - target.damage_threshold)
		result["damage_final"] = int(after_dt * (1.0 - target.damage_resistance))
		result["status_effect"] = _roll_location_effect(hit_location, false)

		if result["damage_final"] == 0:
			result["message"] = "%sSin daño (d%d/%d, blq. DT %d)" % [
				loc_tag, result["roll_hit"], hit_chance, target.damage_threshold]
			result["color"]   = Color(0.4, 0.8, 1.0)
		else:
			result["message"] = "%s%d dmg (d%d/%d, %d - DT %d)" % [
				loc_tag, result["damage_final"], result["roll_hit"], hit_chance, result["damage_raw"], target.damage_threshold]
			result["color"]   = Color(1.0, 0.9, 0.9)

	return result

# ─────────────────────────────────────────────────────────
#   Ataque a distancia (para Fase 5 — armas de fuego)
# ─────────────────────────────────────────────────────────
static func resolve_ranged_attack(
		attacker:    CharacterStats,
		target:      CharacterStats,
		weapon:      WeaponData,
		distance_px: float,
		hit_location: int = HitLocation.UNCALLED) -> Dictionary:

	var result := _empty_result()
	result["hit_location"] = hit_location
	var hit_chance := calc_hit_chance(attacker, target, weapon, distance_px, hit_location)
	var loc_tag := ("[%s] " % get_location_label(hit_location)) if hit_location != HitLocation.UNCALLED else ""
	result["hit_chance"] = hit_chance
	result["roll_hit"]   = randi() % 100 + 1

	if result["roll_hit"] > hit_chance:
		var near_miss: bool = (int(result["roll_hit"]) - hit_chance) <= 10
		result["message"] = loc_tag + ("¡Evadido!" if near_miss else "Fallo") + \
			"  (dado %d vs %d, dist %.0fpx)" % [result["roll_hit"], hit_chance, distance_px]
		result["color"] = Color(0.55, 0.55, 0.55)
		return result

	result["hit"]        = true
	result["damage_raw"] = randi_range(weapon.damage_min, weapon.damage_max)
	var crit_chance      := calc_crit_chance(attacker, hit_location)
	result["roll_crit"]  = randi() % 100 + 1
	result["critical"]   = result["roll_crit"] <= crit_chance

	if result["critical"]:
		var crit_mult := 3 if hit_location == HitLocation.EYES else 2
		result["damage_raw"]   = result["damage_raw"] * crit_mult
		result["damage_final"] = int(result["damage_raw"] * (1.0 - target.damage_resistance))
		result["status_effect"] = _roll_location_effect(hit_location, true)
		result["message"] = "%sCRITICO! %d dmg (d%d/%d, x%d, ignora DT)" % [
			loc_tag, result["damage_final"], result["roll_hit"], hit_chance, crit_mult]
		result["color"]   = Color(1.0, 0.3, 0.1)
	else:
		var after_dt := maxi(0, result["damage_raw"] - target.damage_threshold)
		result["damage_final"] = int(after_dt * (1.0 - target.damage_resistance))
		result["status_effect"] = _roll_location_effect(hit_location, false)
		if result["damage_final"] == 0:
			result["message"] = "%sSin daño (d%d/%d, DT %d)" % [
				loc_tag, result["roll_hit"], hit_chance, target.damage_threshold]
			result["color"] = Color(0.4, 0.8, 1.0)
		else:
			result["message"] = "%s%d dmg (d%d/%d, %d - DT %d)" % [
				loc_tag, result["damage_final"], result["roll_hit"], hit_chance, result["damage_raw"], target.damage_threshold]
			result["color"] = Color(1.0, 0.9, 0.9)

	return result

# ─────────────────────────────────────────────────────────
#   Combate sin objetivo (golpe en el aire — para testing)
# ─────────────────────────────────────────────────────────
## Simula un ataque contra un dummy imaginario con AC = 0.
## Útil para ver el sistema funcionando sin enemigos reales.
static func resolve_training_attack(
		attacker: CharacterStats,
		weapon:   WeaponData) -> Dictionary:

	var dummy := CharacterStats.new()
	dummy.armor_class       = 0
	dummy.damage_threshold  = 0
	dummy.damage_resistance = 0.0
	return resolve_melee_attack(attacker, dummy, weapon)

# ─────────────────────────────────────────────────────────
#   Helpers privados
# ─────────────────────────────────────────────────────────
static func _get_skill(stats: CharacterStats, skill_type: String) -> int:
	match skill_type:
		"small_guns":   return stats.skill_small_guns
		"energy_guns":  return stats.skill_small_guns   # misma base por ahora
		"big_guns":     return stats.skill_small_guns
		"unarmed":      return stats.skill_melee
		"melee":        return stats.skill_melee
		_:              return stats.skill_melee

static func _roll_location_effect(hit_location: int, is_critical: bool) -> String:
	match hit_location:
		HitLocation.EYES:
			return "blinded" if is_critical else ""
		HitLocation.HEAD:
			return "stunned" if is_critical else ""
		HitLocation.LEFT_LEG, HitLocation.RIGHT_LEG:
			return "crippled_leg" if (is_critical or randi() % 100 < 35) else ""
		HitLocation.LEFT_ARM, HitLocation.RIGHT_ARM:
			return "crippled_arm" if (is_critical or randi() % 100 < 35) else ""
		HitLocation.GROIN:
			return "knocked_down" if is_critical else ""
		_:
			return ""

static func _empty_result() -> Dictionary:
	return {
		"hit":           false,
		"critical":      false,
		"damage_raw":    0,
		"damage_final":  0,
		"roll_hit":      0,
		"roll_crit":     0,
		"hit_chance":    0,
		"hit_location":  HitLocation.UNCALLED,
		"status_effect": "",
		"message":       "",
		"color":         Color.WHITE,
	}
