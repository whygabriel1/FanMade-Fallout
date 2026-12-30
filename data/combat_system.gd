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
		weapon:   WeaponData) -> Dictionary:

	var result := _empty_result()

	# ── Skill de acierto según tipo de arma ───────────────
	var skill := _get_skill(attacker, weapon.skill_type)

	# ── 1. Tirada de Acierto ──────────────────────────────
	# Probabilidad = Skill del atacante − AC del defensor
	# Melee/unarmed recibe +20 de bono base (alcance 0, sin penalización de distancia)
	# Rango forzado: mínimo 5%, máximo 95% (nunca imposible ni garantizado)
	var melee_bonus := 20 if (weapon.skill_type == "melee" or weapon.skill_type == "unarmed") else 0
	var hit_chance := clampi(skill + melee_bonus - target.armor_class, 5, 95)
	result["hit_chance"] = hit_chance
	result["roll_hit"]   = randi() % 100 + 1   # 1–100

	if result["roll_hit"] > hit_chance:
		# Fallo: clasificar en "evadido" (fallo por poco) o "fallo total"
		var near_miss: bool = (int(result["roll_hit"]) - hit_chance) <= 10
		if near_miss:
			result["message"] = "¡Evadido!  (dado %d vs %d)" % [result["roll_hit"], hit_chance]
			result["color"]   = Color(0.9, 0.75, 0.2)   # amarillo
		else:
			result["message"] = "Fallo  (dado %d vs %d)" % [result["roll_hit"], hit_chance]
			result["color"]   = Color(0.55, 0.55, 0.55) # gris
		return result

	result["hit"] = true

	# ── 2. Tirada de Daño ─────────────────────────────────
	result["damage_raw"] = randi_range(weapon.damage_min, weapon.damage_max)

	# ── 3. Tirada de Crítico (Suerte) ─────────────────────
	result["roll_crit"] = randi() % 100 + 1
	result["critical"]  = result["roll_crit"] <= attacker.luck

	if result["critical"]:
		# Crítico: daño x2, ignora DT (pero no DR)
		result["damage_raw"]   = result["damage_raw"] * 2
		result["damage_final"] = int(result["damage_raw"] * (1.0 - target.damage_resistance))
		result["message"] = "CRITICO! %d dmg (d%d/%d, x2, ignora DT)" % [
			result["damage_final"], result["roll_hit"], hit_chance]
		result["color"]   = Color(1.0, 0.3, 0.1)   # naranja-rojo
	else:
		# Normal: aplicar DT luego DR
		var after_dt := maxi(0, result["damage_raw"] - target.damage_threshold)
		result["damage_final"] = int(after_dt * (1.0 - target.damage_resistance))

		if result["damage_final"] == 0:
			result["message"] = "Sin daño (d%d/%d, blq. DT %d)" % [
				result["roll_hit"], hit_chance, target.damage_threshold]
			result["color"]   = Color(0.4, 0.8, 1.0)  # azul claro
		else:
			result["message"] = "%d dmg (d%d/%d, %d - DT %d)" % [
				result["damage_final"], result["roll_hit"], hit_chance, result["damage_raw"], target.damage_threshold]
			result["color"]   = Color(1.0, 0.9, 0.9)  # blanco rosado

	return result

# ─────────────────────────────────────────────────────────
#   Ataque a distancia (para Fase 5 — armas de fuego)
# ─────────────────────────────────────────────────────────
static func resolve_ranged_attack(
		attacker:    CharacterStats,
		target:      CharacterStats,
		weapon:      WeaponData,
		distance_px: float) -> Dictionary:

	# Penalización de distancia: −1 por cada 50 px fuera del rango efectivo
	var penalty := 0
	if distance_px > weapon.range_px:
		penalty = int((distance_px - weapon.range_px) / 50.0)

	# Mismo flujo que melee pero con penalización de distancia
	var result := _empty_result()
	var skill      := _get_skill(attacker, weapon.skill_type)
	var hit_chance := clampi(skill - target.armor_class - penalty, 5, 95)
	result["hit_chance"] = hit_chance
	result["roll_hit"]   = randi() % 100 + 1

	if result["roll_hit"] > hit_chance:
		var near_miss: bool = (int(result["roll_hit"]) - hit_chance) <= 10
		result["message"] = ("¡Evadido!" if near_miss else "Fallo") + \
			"  (dado %d vs %d, dist %.0fpx)" % [result["roll_hit"], hit_chance, distance_px]
		result["color"] = Color(0.55, 0.55, 0.55)
		return result

	result["hit"]        = true
	result["damage_raw"] = randi_range(weapon.damage_min, weapon.damage_max)
	result["roll_crit"]  = randi() % 100 + 1
	result["critical"]   = result["roll_crit"] <= attacker.luck

	if result["critical"]:
		result["damage_raw"]   = result["damage_raw"] * 2
		result["damage_final"] = int(result["damage_raw"] * (1.0 - target.damage_resistance))
		result["message"] = "CRITICO! %d dmg (d%d/%d, x2, ignora DT)" % [
			result["damage_final"], result["roll_hit"], hit_chance]
		result["color"]   = Color(1.0, 0.3, 0.1)
	else:
		var after_dt := maxi(0, result["damage_raw"] - target.damage_threshold)
		result["damage_final"] = int(after_dt * (1.0 - target.damage_resistance))
		if result["damage_final"] == 0:
			result["message"] = "Sin daño (d%d/%d, DT %d)" % [
				result["roll_hit"], hit_chance, target.damage_threshold]
			result["color"] = Color(0.4, 0.8, 1.0)
		else:
			result["message"] = "%d dmg (d%d/%d, %d - DT %d)" % [
				result["damage_final"], result["roll_hit"], hit_chance, result["damage_raw"], target.damage_threshold]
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

static func _empty_result() -> Dictionary:
	return {
		"hit":          false,
		"critical":     false,
		"damage_raw":   0,
		"damage_final": 0,
		"roll_hit":     0,
		"roll_crit":    0,
		"hit_chance":   0,
		"message":      "",
		"color":        Color.WHITE,
	}
