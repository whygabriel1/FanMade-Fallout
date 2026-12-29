class_name PlayerCombat
extends RefCounted
## Helpers de combate y juice de armas para el jugador (sin sacudida de cámara).
## Extraído de character.gd para mantener el controlador más ligero.

static func create_casing_particles() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.name = "BrassCasings"
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 0.85
	p.amount = 10
	p.lifetime = 0.55
	p.local_coords = false
	p.spread = 38.0
	p.initial_velocity_min = 48.0
	p.initial_velocity_max = 88.0
	p.gravity = Vector2(0, 260)
	p.scale_amount_min = 2.0
	p.scale_amount_max = 3.0
	p.color = Color(0.95, 0.78, 0.25, 1.0)
	return p

static func create_muzzle_light() -> PointLight2D:
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(Vector2(16, 16)) / 15.5
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 0.82, 0.35, a * a))
	var light := PointLight2D.new()
	light.name = "MuzzleFlashLight"
	light.texture = ImageTexture.create_from_image(img)
	light.texture_scale = 2.6
	light.color = Color(1.0, 0.78, 0.30)
	light.energy = 1.6
	light.enabled = false
	return light

static func trigger_muzzle_juice(
	owner_node: Node2D,
	muzzle_light: PointLight2D,
	casing_particles: CPUParticles2D,
	dir: Vector2
) -> void:
	var n := dir.normalized()
	if n == Vector2.ZERO:
		n = Vector2.RIGHT
	if is_instance_valid(muzzle_light):
		muzzle_light.position = n * 24.0 + Vector2(0, -34)
		muzzle_light.enabled = true
		var t := owner_node.get_tree().create_timer(0.05)
		t.timeout.connect(func():
			if is_instance_valid(muzzle_light):
				muzzle_light.enabled = false
		)
	if is_instance_valid(casing_particles):
		var eject := n.rotated(-PI * 0.55)
		casing_particles.position = n * 8.0 + Vector2(0, -36)
		casing_particles.direction = eject
		casing_particles.restart()
		casing_particles.emitting = true

static func get_enemies_in_burst_cone(
	origin_node: Node2D,
	facing_vector: Vector2,
	range_px: float,
	min_dot: float = 0.45
) -> Array:
	var out: Array = []
	var f_dir := facing_vector.normalized()
	for en in origin_node.get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(en):
			continue
		var en_stats := en.get("stats") as CharacterStats
		if en_stats == null or en_stats.is_dead():
			continue
		var d := origin_node.global_position.distance_to((en as Node2D).global_position)
		if d > range_px * 1.15:
			continue
		if f_dir.dot(origin_node.global_position.direction_to((en as Node2D).global_position)) >= min_dot:
			out.append(en)
	return out

