# Changelog — F Project

Todas las novedades relevantes de este proyecto se documentan aquí siguiendo **Keep a Changelog** y **Semantic Versioning (`vMAJOR.MINOR.PATCH`)**.

## [Unreleased]
### Added
- **Creación de personaje `S.P.E.C.I.A.L.` + 3 Tag Skills (`EDTRCRTE.FRM`):** extraído `data/ui/frames/edtrcrte.png` (`640×480`) e implementado `CharacterCreationScreen` (`src/ui/character_creation/character_creation_screen.gd`) siguiendo `fallout2-ce/src/character_editor.cc` (7 stats en `5`, `+5` puntos libres, rango `1..10`, 3 Tag Skills `+20%`, 4 perfiles rápidos, stats derivadas en vivo y descripciones en pergamino). Se abre al iniciar la partida (con botón `SALTAR`) o con la tecla **`C`**, conectado a `CharacterStats.apply_creation_profile()`.
- **Targeted Shots (`V`):** implementado el sistema de **Disparo Dirigido** en tiempo real con cámara lenta (`Engine.time_scale = 0.12`) siguiendo los valores exactos de `alexbatalov/fallout2-ce/src/combat.cc` (`L172`, `L3853`):
  - `CombatSystem` (`data/combat_system.gd`): `enum HitLocation` (`EYES -60%/+60% crit`, `HEAD -40%/+40%`, `LEFT_ARM/RIGHT_ARM/GROIN -30%/+30%`, `LEFT_LEG/RIGHT_LEG -20%/+20%`, `TORSO 0%`), `calc_hit_chance()`, `calc_crit_chance()`, crítico `×3` en Ojos y efectos tácticos por zona.
  - `TargetedShotPanel` (`src/ui/combat/targeted_shot_panel.gd`): ventana estilo Fallout 2 con silueta del enemigo, atajos `1..7`, `TAB` para cambiar de objetivo y `Esc`/`V` para cancelar.
  - `Enemy` (`data/enemy.gd`): estados tácticos reales (`blinded`, `stunned`, `knocked_down`, `crippled_leg` velocidad `×0.45`, `crippled_arm` cooldown `×1.6`).
  - `character.gd`: activación con **`V`**, costo extra (`+35%` cooldown y `+15 STA`), restauración segura de `Engine.time_scale` al cerrar o salir de escena.

### Planned
- Creación de personaje (`S.P.E.C.I.A.L.` + 3 Tag Skills), iluminación/sombras estilo Fallout 2, `SaveSystem`, menú principal y escena final `vertical_slice.tscn` (`v1.0.0-vs`).

---

## [v0.9.0] — 2026-12-29
### Added
- **Primer enemigo real (`v0.7.0`):** `MAANTT*.FRM` (*Hormiga Gigante*, 6 animaciones / 330 PNGs) convertido con `tools/frm_to_godot.py` a `data/enemy/giant_ant/` (`idle`, `walk`, `attack`, `hit`, `death_front`, `death_back`).
- **Rata Gigante (`MASRAT*`) y Raider (`NMLTHR*` / `NMGANG*`)**: convertidos a `data/enemy/giant_rat/` (126 PNGs), `data/enemy/raider_leather/` (654 PNGs incluyendo pistola `HA/HB/HH/HI/HJ`) y `data/enemy/raider/` (Shi Guard, 924 PNGs).
- `enemy.gd` ahora es *data-driven* (`@export anim_idle/walk/attack/hit/death`, `hp_bar_y`, `min_player_gap`, `is_ranged`, `attack_range`, `weapon_damage_min/max`, más grupo `"Fallout 2 Stats"`), con **combate a distancia** (`CombatSystem.resolve_ranged_attack` + fogonazo `PointLight2D`) y progreso automático de misión al morir.
- Aplicadas estadísticas originales de **Fallout 2** a las 4 escenas enemigas: `Hormiga Gigante` (`6 HP`, `AC 4`, `0 DT`), `Rata Gigante` (`6 HP`, `AC 4`, `0 DT`), `Raider` melé y pistola (`35 HP`, `AC 15`, `DT 2`, `DR 25%`, pistola 10mm `5–12`).
- Corregido `z_index` de cadáveres (`-1` → `0`) para que el terreno (`-1`) no tape la mitad del cuerpo.
- Escenas listas para usar en `scenes/entities/`: `enemy_giant_rat.tscn`, `enemy_raider.tscn`, `enemy_raider_pistol.tscn` y `npc_doctor.tscn` (todas con `z_index = 1` para Y-sort correcto).
- **LootWindow moderno HD (`lootbox_modern_hd.png`):** modelado y renderizado en Blender 3.6 (`models/lootbox_modern_hd.blend`, `1080×680` RGBA con dithering Bayer 1998 + `NEAREST`) y montado en `data/loot_window.gd` con `MORADOR`, `SAQUEO`, botón `<< TODO` y botón rojo `LISTO` usando las fuentes originales de Fallout 2 (`font1.fnt` / `font3.fnt`).
- **Fuentes originales de Fallout 2 (`.AAF` → `.fnt` + `.png`):** convertidas `font0.aaf`..`FONT4.AAF` (big-endian Interplay, con soporte completo de `Ñ`, tildes, `¿`, `¡`) a fuentes bitmap nativas de Godot 4 en `data/ui/fonts/`. `FalloutTheme` expone `get_body_font()` (`font1.fnt`) y `get_header_font()` (`font3.fnt`, grunge clásica), aplicadas a `InventoryWindowHD`, `DialoguePanel`, `QuestHUD` y botones.
- **Inventario moderno HD (`InventoryWindowHD`):** modelado y renderizado en Blender 3.6 (`models/invbox_modern_hd.blend` → `data/ui/frames/invbox_modern_hd.png`, `1280×760` RGBA con post-proceso **Interplay 1998 Bayer dither 64 colores** y `NEAREST`), montado en `src/ui/inventory/inventory_window_hd.gd`.
- **Tema base Fallout 2 (`FalloutTheme`):** creado `src/ui/theme/fallout_theme.gd` y aplicado a `PauseMenu`, `DialoguePanel` y `QuestHUD`. Extraídos 16 botones de UI en `data/ui/buttons/`.
- **Pack de escenario y marcos UI (Fallout 2):** convertidos **39 PNGs** en `data/enviroment/vertical_slice_pack/` (`tiles/` 16, `walls/` 8, `scenery/` 15) + **12 familias de paredes variadas** (`walls_variety/`, 72 PNGs) + prefabs modulares `4x` (`wall_adobe_4x.tscn`, `wall_adobe_4x_backslash.tscn`, `wall_adobe_corner.tscn`) y **7 marcos/paneles UI** en `data/ui/frames/`.
- **Íconos reales de inventario (Fallout 2):** convertidos **11 íconos `.FRM` de `art/inven/`** a PNG transparente en `data/ui/icons/` (`10mm_pistol`, `10mm_smg`, `ammo_10mm`, `ammo_10mm_ap`, `stimpak` rojo corregido, `super_stimpak`, `caps`, `leather_armor`, `knife`, `metal_armor`, `power_armor`), conectados a `ItemData` y renderizados en `InventoryWindowHD` y `LootWindow`.
- **Sistema de audio y SFX originales (`v0.9.0`):** convertidos **15 SFX `.ACM` originales de Fallout 2** a `.WAV` (`22050 Hz mono`) en `data/audio/sfx/` mediante `imageio-ffmpeg` (`interplayacm`). Creado el Autoload **`AudioManager`** (`src/autoload/audio_manager.gd`, pool de 10 reproductores + hook global en todos los `BaseButton` de la UI) y conectado a disparos (Pistola 10mm / SMG 10mm), recarga sincronizada al 80% (`right_13/14`), arranque del Highwayman + loop V8 procedural, cofre, puerta, ataques y muertes.
- **HUD clásico Fallout 2 (`FalloutHUD`):** creado `src/ui/hud/fallout_hud.gd` sobre `data/ui/frames/iface.png` (`640×100`) siguiendo coordenadas exactas de `alexbatalov/fallout2-ce/src/interface.cc`: monitor de mensajes (`24,24,166,62` conectado a `CombatLog.message_logged` y `EventBus.combat_message`), 10 luces `AP/STA` (`316,14`), slot de arma/acción (`267,26,188,67` con ícono real, munición, barra de cooldown y `SINGLE`/`BURST`), contadores digitales `HP` (`473,40`) y `AC` (`473,75`), y botones `Cambio de mano (B)`, `INV (I)`, `OPT (Esc)`, `Skilldex`, `MAP`, `CHA` y `PIP`. Añadida tecla **`F3`** para alternar entre el HUD clásico y el modo debug anterior (`DebugHUD` + `AttackHUD` + `CombatLog`).
- **Sistema de diálogo estilo Fallout 2 (`fallout2-ce`):** actualizado `DialoguePanel` (`src/systems/dialogue/dialogue_panel.gd`) con visor superior `466×240` (proporción `388:200` original): en NPCs comunes sin retrato encuadra la cámara suavemente sobre el NPC en vivo con zoom `1.45×` y atenúa la música (`-6 dB`); en NPCs con `portrait_texture` muestra el retrato en escenario oscuro y pausa la música. Añadidos ocultamiento/restauración automática de HUDs (`indicatorBarHide()`), congelamiento de IA enemiga (`enemy.gd`), historial de conversación (*Review*, hasta 80 entradas), botón opcional **TRUEQUE** (`can_barter`), reacción (`GOOD`/`NEUTRAL`/`BAD`), atajos `1..9`, bloqueo de movimiento/ataque durante diálogo (`GameState.is_dialogue_open`), señales `EventBus.dialogue_started`/`dialogue_ended`, `NPC.show_bark()` (`float_msg`), corrección de `add_child.call_deferred(_quest_hud)` en `npc.gd` y tamaños enteros exactos para fuentes bitmap (`font3` a `16 px`, `font1` a `18 px`) tanto en `DialoguePanel` como en `InventoryWindowHD`.
- **Sistema de diálogo y mini-misión (`v0.8.0`):** `DialoguePanel` (`src/systems/dialogue/dialogue_panel.gd`), `QuestHUD` (`src/ui/hud/quest_hud.gd`), `NPC` (`src/entities/npc/npc.gd`) y sprites de **Doc Morales** (`NMDOCC*` → `data/npc/doctor/`, 120 PNGs). Incluye la mini-misión *"Despeja la zona"* (elimina 2 enemigos → recompensa de `50 Caps + 2 Stimpaks`).
- `enemy.gd` y `scenes/entities/enemy.tscn` actualizados con animaciones direccionales reales, escala nativa `Vector2(1.65, 1.55)`, animación `hit` al recibir daño y **cadáver persistente saqueable** (`LootWindow`, estilo Fallout clásico sin desvanecer).

---

## [v0.6.0] — 2026-12-29
### Added
- Autoloads globales en `src/autoload/`: `EventBus` (`event_bus.gd`) para señales desacopladas y `GameState` (`game_state.gd`) para referencias de sesión (jugador, vehículo activo, pausa, flags de misión).
- Archivo `.gdignore` en `data/character_vault_auto/` para evitar la importación automática de los 6,427 PNGs crudos en `.godot/`.
- Indicador visual `[F] SINGLE` / `[F] BURST 10` en `AttackHUD`, suscrito a `EventBus.fire_mode_changed` y `EventBus.weapon_changed`.
- Módulo `PlayerAnimator` (`src/entities/player/player_animator.gd`) para carga data-driven de animaciones direccionales de armas (`shoot`, `single`, `reload`, `draw`, `idle_weapon`), reduciendo ~203 líneas duplicadas en `character.gd`.
- Módulo `PlayerCombat` (`src/entities/player/player_combat.gd`) para fogonazo, casquillos y cono de ráfaga, reduciendo ~55 líneas adicionales en `character.gd`.
- `CombatLog` conectado a `EventBus.combat_message` (eliminado doble log al alternar modo de fuego).

### Fixed
- Eliminadas 22 entradas de tiles fuera de textura en dos `TileSetAtlasSource` de `game_scene.tscn` (`grown.png` y `ADB1005.png`) que generaban errores al abrir la escena.

### Changed
- `run/main_scene` en `project.godot` actualizado a `res://scenes/world/game_scene.tscn`.
- Raíz reorganizada: documentación movida a `docs/` (`analysis_project.md`, `ARCHITECTURE_PROPOSAL.md`, `GUIA_TECNICA_PIPELINE_2026-12-28.md`) y escenas `.tscn` movidas a `scenes/{entities,interactables,world}/` conservando todos los `uid://` y actualizando sus rutas `res://`.
- `character.gd`, `highwayman.gd` y `door_interact.gd` conectados a `GameState` y `EventBus` (registro/baja del jugador, HP/stats/muerte, modo de fuego, entrada/salida de vehículo y estado de puerta).

### Removed
- Eliminado archivo temporal residual `game_scene.tscn5074973894.tmp`.
- Eliminados 31 `print("DEBUG...")` masivos en `character.gd` (27) y `door_interact.gd` (4).

### Planned
- Migración de scripts/escenas de `data/` a `src/{core,entities,world,ui}` desde el FileSystem de Godot.
- División de `character.gd` en `player.gd` + `player_animator.gd` + `player_combat.gd`.
- Vertical Slice jugable (`v1.0.0-vs`) con enemigo armado, misión corta, NPC con diálogo y transición de mapa.

---

## [v0.5.0] — 2026-12-28
### Added
- **Vehículo Chryslus Highwayman (`32 × 7`)**:
  - Rig en Blender 3.6.0 con 4 ruedas y tapacubos independientes, dirección `FL/FR`, giro de ruedas, suspensión (*squat*, *body roll*, *nose dive*) y faros (`FPROYECT\models\highwayman_32dir_rigged.blend`).
  - Spritesheet limpio `1792 × 8192 px` (`256×256` por celda) renderizado en `1:1` nativo (`filter_size = 0.01`, iluminación *Interplay 1998*, sin humo horneado).
  - Escena `highwayman.tscn` y controlador `highwayman.gd`: entrar/salir con `E`, conducción en 32 direcciones, dirección en parado (solo giran ruedas delanteras cuando velocidad `< 12`), **colisión OBB isométrica rotativa** (`OBB_Isometric`), sombra dinámica (`GroundShadow`) y doble emisor de humo suave en los escapes laterales reales (`SoftExhaust_L/R`).
  - Diccionario `data/vehicles/highwayman/README_nomenclatura.md`.
- **Conversor masivo `.FRM / .FR0–.FR5` → Godot 4**:
  - `tools/frm_to_godot.py` y `tools/README_frm_converter.md`.
  - Exportación automática de **126 animaciones / 6,427 PNGs** del traje Vault a `data/character_vault_auto/` + `manifest.json`.
- **Subfusil 10mm (SMG)**:
  - Sprites de `draw`, `single` (5 frames), `shoot`/ráfaga (9 frames) y `reload` (16 frames) instalados en `data/character_vault1/10mm_smg/`.
  - `burst_count` en `WeaponData` e `ItemData`, fábrica `ItemData.make_10mm_smg()` (`5–12` daño/bala, cargador `30`, `burst_count = 10`) y añadida al fallback del cofre en `chest.gd`.
  - Tecla **`F`** para alternar **`TIRO A TIRO`** ↔ **`RÁFAGA (10)`** en cono frontal (`dot >= 0.45`).
  - Fogonazo cálido (`PointLight2D`, `0.05 s`) y casquillos de latón (`CPUParticles2D`), sin sacudida de cámara.
- **Truco clásico N/S de diagonales alternadas**: en `character.gd`, caminar/correr hacia `N` alterna `NE↔NW` y hacia `S` alterna `SE↔SW` cada `0.36 s` conservando el progreso del paso (`set_frame_and_progress`).
- **Documentación**: `GUIA_TECNICA_PIPELINE_2026-12-28.md`, `README.md`, `ARCHITECTURE_PROPOSAL.md`, `ROADMAP.md`, `CHANGELOG.md` y `.agents/AGENTS.md`.

### Fixed
- Dirección de giro (`A`/`D`) y asignación visual de columnas `c4`/`c5` del Highwayman verificadas frame a frame.
- `GroundShadow` del Highwayman ya no se dibuja encima del coche bajo `y_sort_enabled`.
- Escapes del Highwayman movidos desde el parachoques trasero a las salidas laterales reales (`Truba`).
- `frm_to_godot.py`: corrección de paleta VGA 6-bit (percentil 98 en índices `0–223`), cancelación de deriva en ciclos de caminar/correr y alineación `0.0 px` por centroide azul del traje Vault.
- Códigos FRM corregidos para SMG (`IA = reload`, `IJ = single`, `IK = burst`).
- Error de parseo en `character.gd` por variable `scene` duplicada y ubicación de `_fire_burst_sequence()`.
- Modo `TIRO A TIRO` ya no es pisado por `shoot_<dir>` en `_update_animation()`.

---

## [v0.4.0] — Previo a 2026-12-28
### Added
- Sistema `LootTable` / `LootEntry` con archivos `.tres` (`loot_armeria.tres`).
- Armas de fuego (`10mm_pistol`), munición, recarga (`R`), contador de balas y nombre de arma en `AttackHUD`.
- Correr con `Shift + WASD` (`run_speed_multiplier = 1.7`).

## [v0.3.0] — Previo
### Added
- Inventario funcional (`I`), slots `armor / item1 / item2`, peso, apilado y `LootWindow` en cofres.
- `CombatLog` lateral y `FloatingLabel` de daño.

## [v0.2.0] — Previo
### Added
- Movimiento 8 direcciones, carga dinámica de carpetas y `AttackHUD` reactivo.

## [v0.1.0] — Inicial
### Added
- Base del proyecto en Godot 4, atributos **S.P.E.C.I.A.L.** (`CharacterStats`), `CombatSystem`, mapa base y enemigos placeholder.

