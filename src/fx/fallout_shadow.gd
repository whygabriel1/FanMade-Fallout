class_name FalloutShadow
extends RefCounted
## Utilidades de sombras de contacto y luces radiales estilo Fallout 2.
## Genera texturas cacheadas en memoria (sin depender de archivos PNG externos).

static var _oval_tex: Texture2D = null
static var _light_tex: Texture2D = null

static func get_oval_texture() -> Texture2D:
	if _oval_tex != null:
		return _oval_tex
	var w := 64
	var h := 32
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var cx := (w - 1) * 0.5
	var cy := (h - 1) * 0.5
	for y in range(h):
		for x in range(w):
			var nx := (x - cx) / cx
			var ny := (y - cy) / cy
			var d := sqrt(nx * nx + ny * ny)
			var a := clampf(1.0 - d, 0.0, 1.0)
			# Caída suave con núcleo más denso bajo los pies (estética Fallout 2)
			a = pow(a, 1.35) * 0.58
			img.set_pixel(x, y, Color(0.03, 0.02, 0.01, a))
	_oval_tex = ImageTexture.create_from_image(img)
	return _oval_tex

static func get_radial_light_texture() -> Texture2D:
	if _light_tex != null:
		return _light_tex
	var sz := 256
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var c := (sz - 1) * 0.5
	for y in range(sz):
		for x in range(sz):
			var dx := (x - c) / c
			var dy := (y - c) / c
			var d := sqrt(dx * dx + dy * dy)
			var a := clampf(1.0 - d, 0.0, 1.0)
			a = a * a * (3.0 - 2.0 * a) # smoothstep sin anillos duros
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	_light_tex = ImageTexture.create_from_image(img)
	return _light_tex

static func attach_contact_shadow(parent: Node2D, size_px: Vector2 = Vector2(42, 18), offset: Vector2 = Vector2(0, 2), opacity: float = 0.85) -> Sprite2D:
	if parent == null:
		return null
	var existing := parent.get_node_or_null("ContactShadow") as Sprite2D
	if existing != null:
		return existing
	var sh := Sprite2D.new()
	sh.name = "ContactShadow"
	sh.texture = get_oval_texture()
	sh.centered = true
	sh.position = offset
	sh.scale = Vector2(size_px.x / 64.0, size_px.y / 32.0)
	sh.modulate = Color(1.0, 1.0, 1.0, opacity)
	# Render justo encima del suelo pero debajo del sprite del personaje
	sh.z_index = 0
	sh.show_behind_parent = true
	parent.add_child(sh)
	return sh

