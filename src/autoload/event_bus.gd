extends Node
## Bus global de señales para desacoplar gameplay, UI, inventario y vehículos.
## Uso: EventBus.combat_message.emit("Texto", Color.WHITE)

# --- Jugador y stats ---
signal player_registered(player: Node2D)
signal player_hp_changed(current_hp: int, max_hp: int)
signal player_stamina_changed(current: float, maximum: float)
signal player_died()
signal player_stats_changed()

# --- Armas y combate ---
signal weapon_changed(weapon: Resource)
signal ammo_changed(current_clip: int, clip_size: int, reserve: int)
signal fire_mode_changed(is_burst: bool, burst_count: int)
signal attack_cooldown_changed(remaining: float, total: float)
signal combat_message(text: String, color: Color)
signal floating_text_requested(world_pos: Vector2, text: String, color: Color)

# --- Interacción y mundo ---
signal interact_prompt_changed(prompt: String, visible: bool)
signal door_state_changed(door: Node, is_open: bool)
signal loot_window_requested(source: Node, items: Array)

# --- Vehículos ---
signal vehicle_entered(vehicle: Node2D)
signal vehicle_exited(vehicle: Node2D)

# --- Inventario, UI y flujo ---
signal inventory_changed()
signal inventory_toggled(is_open: bool)
signal pause_toggled(is_paused: bool)
signal quest_updated(quest_id: String, stage: int, objective_text: String)
signal dialogue_started(speaker: Node2D, has_talking_head: bool)
signal dialogue_ended(speaker: Node2D)

