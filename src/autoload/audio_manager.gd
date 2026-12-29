extends Node
## Gestor global de efectos de sonido (SFX) para F Project.
## Mantiene un pool pequeño de AudioStreamPlayer para permitir sonidos solapados
## (ráfagas, impactos, pasos, UI) sin cortarse entre sí.

const POOL_SIZE := 10
const SFX_BASE_PATH := "res://data/audio/sfx/"

var _players: Array[AudioStreamPlayer] = []
var _next_idx: int = 0
var _cache: Dictionary = {}

func _ready() -> void:
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.name = "SFXPlayer_%d" % i
		p.bus = "Master"
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(p)
		_players.append(p)
	# Conectar automáticamente todos los botones de la UI (inventario, loot, pausa, diálogo)
	get_tree().node_added.connect(_on_node_added)
	_hook_existing_buttons(get_tree().root)

func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		var btn := node as BaseButton
		if not btn.pressed.is_connected(_on_any_button_pressed):
			btn.pressed.connect(_on_any_button_pressed)

func _hook_existing_buttons(root: Node) -> void:
	if root is BaseButton:
		_on_node_added(root)
	for child in root.get_children():
		_hook_existing_buttons(child)

func _on_any_button_pressed() -> void:
	play_sfx("ui_click", -3.0, 0.02)

func play_sfx(file_stem: String, volume_db: float = 0.0, pitch_jitter: float = 0.04) -> void:
	var stream := _get_stream(file_stem)
	if stream == null or _players.is_empty():
		return
	var p := _players[_next_idx]
	_next_idx = (_next_idx + 1) % _players.size()
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter) if pitch_jitter > 0.0 else 1.0
	p.play()

func _get_stream(file_stem: String) -> AudioStream:
	if _cache.has(file_stem):
		return _cache[file_stem] as AudioStream
	var wav_path := SFX_BASE_PATH + file_stem + ".wav"
	if ResourceLoader.exists(wav_path):
		var s := load(wav_path) as AudioStream
		_cache[file_stem] = s
		return s
	return null

