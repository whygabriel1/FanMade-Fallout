class_name NPC
extends StaticBody2D
## NPC interactuable con diálogo y mini-misión "Despeja la zona".
## Contrato compatible con character.gd: grupo "interactable",
## is_click_inside(mouse_pos) e interact_from_player().

const QUEST_ID := "clear_zone"

@export var npc_name: String = "Doc Morales"
@export var interact_radius: float = 90.0
@export var sprite_folder: String = "res://data/npc/doctor"
@export var idle_subfolder: String = "nmdoccaa_unarmed_idle"
@export var sprite_scale: Vector2 = Vector2(1.65, 1.55)
@export var quest_target_kills: int = 2
@export var portrait_texture: Texture2D = null ## Si está asignado, usa modo Talking Head; si no, cámara en vivo estilo Fallout 2.
@export var can_barter: bool = false ## Muestra botón TRUEQUE en el diálogo si está activo.

@onready var _sprite: AnimatedSprite2D = get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
var _hint_label: Label = null
var _active_dialogue: DialoguePanel = null
var _quest_hud: QuestHUD = null

func _ready() -> void:
	z_index = 1
	add_to_group("interactable")
	set_collision_layer_value(1, true)
	set_collision_mask_value(1, false)
	_setup_sprite()
	_build_hint_label()
	FalloutShadow.attach_contact_shadow(self, Vector2(42, 17), Vector2(0, 2), 0.88)
	# Nota: QuestHUD desactivado por estética fiel a Fallout 2; las misiones
	# se mostrarán en el futuro Pip-Boy 2000 (tecla P). EventBus.quest_updated
	# sigue emitiéndose para conectarlo allí.

func _ensure_quest_hud() -> void:
	if get_tree().current_scene and get_tree().current_scene.get_node_or_null("QuestHUD") == null:
		_quest_hud = QuestHUD.new()
		_quest_hud.name = "QuestHUD"
		get_tree().current_scene.add_child.call_deferred(_quest_hud)

func _setup_sprite() -> void:
	if _sprite == null or sprite_folder == "":
		return
	var folder := sprite_folder + "/" + idle_subfolder
	var frame_files: Array[String] = []
	var idx := 1
	while true:
		var p := folder + "/down_right_" + str(idx) + ".png"
		if FileAccess.file_exists(p):
			frame_files.append(p)
			idx += 1
		else:
			break
	if frame_files.size() > 0:
		var frames := SpriteFrames.new()
		frames.add_animation("idle")
		frames.set_animation_loop("idle", true)
		frames.set_animation_speed("idle", 6.0)
		for fp in frame_files:
			var tex := load(fp) as Texture2D
			if tex:
				frames.add_frame("idle", tex)
		_sprite.sprite_frames = frames
		_sprite.scale = sprite_scale
		_sprite.offset = Vector2(0, -64)
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_sprite.play("idle")

func _build_hint_label() -> void:
	_hint_label = Label.new()
	_hint_label.text = "[E] Hablar (%s)" % npc_name
	_hint_label.position = Vector2(-56, -122)
	_hint_label.visible = false
	_hint_label.z_as_relative = false
	_hint_label.z_index = 25
	_hint_label.add_theme_color_override("font_color", Color(0.55, 0.95, 1.0))
	_hint_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	_hint_label.add_theme_constant_override("outline_size", 4)
	_hint_label.add_theme_font_size_override("font_size", 12)
	add_child(_hint_label)

func _process(_delta: float) -> void:
	var p := GameState.player
	if p == null or not is_instance_valid(p) or _active_dialogue != null or GameState.is_dialogue_open:
		_hint_label.visible = false
		return
	_hint_label.visible = global_position.distance_to(p.global_position) <= interact_radius

func is_click_inside(_mouse_pos: Vector2) -> bool:
	var p := GameState.player
	if p == null or not is_instance_valid(p):
		return false
	return global_position.distance_to(p.global_position) <= interact_radius

func interact_from_player() -> void:
	if _active_dialogue != null or GameState.is_paused or GameState.is_inventory_open or GameState.is_dialogue_open:
		return
	_open_dialogue()

func show_bark(text: String, color: Color = Color(0.95, 0.95, 0.72)) -> void:
	## Frase ambiental rápida sobre la cabeza (equivalente a float_msg de Fallout 2).
	var sc := get_tree().current_scene
	if sc:
		FloatingLabel.spawn(sc, global_position + Vector2(0, -118), text, color)

func _open_dialogue() -> void:
	var stage: int = int(GameState.get_quest_flag("clear_zone_stage", 0))
	var kills: int = int(GameState.get_quest_flag("clear_zone_kills", 0))

	_active_dialogue = DialoguePanel.new()
	get_tree().current_scene.add_child(_active_dialogue)
	_active_dialogue.closed.connect(func(): _active_dialogue = null)

	if stage == 0:
		_active_dialogue.setup(
			npc_name,
			"Por fin alguien con cara de saber disparar. Unas criaturas y raiders rondan el patio. Si eliminas a %d, te doy 50 Caps y 2 Stimpaks." % quest_target_kills,
			["Acepto el encargo.", "Ahora no, gracias."],
			self,
			portrait_texture
		)
		_active_dialogue.option_selected.connect(func(idx: int):
			if idx == 0:
				GameState.set_quest_flag("clear_zone_stage", 1)
				GameState.set_quest_flag("clear_zone_kills", 0)
				GameState.set_quest_flag("clear_zone_target", quest_target_kills)
				EventBus.quest_updated.emit(QUEST_ID, 1, "Elimina enemigos: 0 / %d" % quest_target_kills)
				EventBus.combat_message.emit("Misión aceptada: Despeja la zona", Color(1.0, 0.85, 0.25))
			_active_dialogue.close_dialogue()
		)
	elif stage == 1:
		_active_dialogue.setup(
			npc_name,
			"¿Ya despejaste la zona? Llevas %d de %d eliminados." % [kills, quest_target_kills],
			["Sigo en ello."],
			self,
			portrait_texture
		)
		_active_dialogue.option_selected.connect(func(_idx: int):
			_active_dialogue.close_dialogue()
		)
	elif stage == 2:
		_active_dialogue.setup(
			npc_name,
			"¡Buen trabajo! El patio está mucho más tranquilo. Aquí tienes lo prometido.",
			["Gracias, Doc. (Recibir 50 Caps + 2 Stimpaks)"],
			self,
			portrait_texture
		)
		_active_dialogue.option_selected.connect(func(_idx: int):
			_give_reward()
			GameState.set_quest_flag("clear_zone_stage", 3)
			EventBus.quest_updated.emit(QUEST_ID, 3, "Despeja la zona (Completada)")
			_active_dialogue.close_dialogue()
		)
	else:
		_active_dialogue.setup(
			npc_name,
			"Gracias otra vez por limpiar el sector. El Highwayman debería tener el paso despejado.",
			["Nos vemos, Doc."],
			self,
			portrait_texture
		)
		_active_dialogue.option_selected.connect(func(_idx: int):
			_active_dialogue.close_dialogue()
		)

func _give_reward() -> void:
	var p := GameState.player
	if p == null or not is_instance_valid(p):
		return
	var inv := p.get("inventory") as Inventory
	if inv != null:
		inv.add_item(ItemData.make_caps(50))
		inv.add_item(ItemData.make_stimpak(2))
		EventBus.inventory_changed.emit()
	EventBus.combat_message.emit("+50 Caps, +2 Stimpaks recibidos", Color(0.35, 1.0, 0.45))
	var sc := get_tree().current_scene
	if sc:
		FloatingLabel.spawn(sc, global_position + Vector2(0, -110), "+50 Caps / +2 Stimpaks", Color(0.35, 1.0, 0.45))

