class_name PlayerAnimator
extends RefCounted
## Utilidades de carga de animaciones direccionales de armas para el jugador.
## Reemplaza la duplicación de single/shoot/reload/draw en character.gd.

const WEAPON_PREFIXES := ["shoot_", "single_", "reload_", "draw_", "idle_weapon_"]

const DIR_FILE_BASE := {
	"S": "down_right",
	"SW": "down_left",
	"SE": "down_right",
	"W": "left",
	"E": "right",
	"NW": "up_left",
	"NE": "up_right",
	"N": "up_right",
}

const DIR_SUBFOLDER_PREFIX := {
	"S": "down",
	"SW": "down",
	"SE": "down",
	"W": "left",
	"E": "right",
	"NW": "up",
	"NE": "up",
	"N": "up",
}

static func clear_weapon_animations(sprite: AnimatedSprite2D) -> void:
	if sprite == null or sprite.sprite_frames == null:
		return
	for anim in sprite.sprite_frames.get_animation_names():
		for prefix in WEAPON_PREFIXES:
			if anim.begins_with(prefix):
				sprite.sprite_frames.remove_animation(anim)
				break

static func load_weapon_animations(frames: SpriteFrames, base_path: String, weapon_folder: String) -> void:
	if frames == null or weapon_folder == "":
		return
	add_directional_action(frames, base_path, weapon_folder, "shoot", 10.0, true)
	add_directional_action(frames, base_path, weapon_folder, "single", 10.0, false)
	add_directional_action(frames, base_path, weapon_folder, "reload", 8.0, true)
	add_directional_action(frames, base_path, weapon_folder, "draw", 8.0, true)
	add_directional_idle(frames, base_path, weapon_folder, 8.0)

static func add_directional_action(
	frames: SpriteFrames,
	base_path: String,
	weapon_folder: String,
	action_name: String,
	speed_fps: float,
	allow_unnumbered_fallback: bool = true
) -> void:
	for key_variant in DIR_FILE_BASE.keys():
		var key: String = String(key_variant)
		var sub_folder: String = String(DIR_SUBFOLDER_PREFIX[key]) + "_" + action_name
		var file_base: String = String(DIR_FILE_BASE[key])
		var folder_path: String = base_path + "/" + weapon_folder + "/" + sub_folder
		var anim_name: String = action_name + "_" + key

		var frame_files: Array[String] = []
		var frame_number := 1
		while true:
			var file_path := folder_path + "/" + file_base + "_" + str(frame_number) + ".png"
			if FileAccess.file_exists(file_path):
				frame_files.append(file_path)
				frame_number += 1
			else:
				break
		if frame_files.is_empty() and allow_unnumbered_fallback:
			var base_file := folder_path + "/" + file_base + ".png"
			if FileAccess.file_exists(base_file):
				frame_files.append(base_file)

		if frame_files.size() > 0:
			if frames.has_animation(anim_name):
				frames.remove_animation(anim_name)
			frames.add_animation(anim_name)
			frames.set_animation_loop(anim_name, false)
			frames.set_animation_speed(anim_name, speed_fps)
			for file_path in frame_files:
				var tex: Texture2D = load(file_path) as Texture2D
				if tex:
					frames.add_frame(anim_name, tex)

static func add_directional_idle(
	frames: SpriteFrames,
	base_path: String,
	weapon_folder: String,
	speed_fps: float = 6.0
) -> void:
	var folder_path: String = base_path + "/" + weapon_folder
	for key_variant in DIR_FILE_BASE.keys():
		var key: String = String(key_variant)
		var file_path := folder_path + "/" + String(DIR_FILE_BASE[key]) + ".png"
		if FileAccess.file_exists(file_path):
			var tex: Texture2D = load(file_path) as Texture2D
			if tex:
				var anim_name: String = "idle_weapon_" + key
				if frames.has_animation(anim_name):
					frames.remove_animation(anim_name)
				frames.add_animation(anim_name)
				frames.set_animation_loop(anim_name, false)
				frames.add_frame(anim_name, tex)
				frames.set_animation_speed(anim_name, speed_fps)
