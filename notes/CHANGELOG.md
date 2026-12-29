# Changelog — F Project

Todas las novedades relevantes de este proyecto se documentan aquí siguiendo **Keep a Changelog** y **Semantic Versioning (`vMAJOR.MINOR.PATCH`)**.

## [Unreleased]
### Added
- Autoloads globales en `src/autoload/`: `EventBus` (`event_bus.gd`) para señales desacopladas y `GameState` (`game_state.gd`) para referencias de sesión (jugador, vehículo activo, pausa, flags de misión).
- Archivo `.gdignore` en `data/character_vault_auto/` para evitar la importación automática de los 6,427 PNGs crudos en `.godot/`.
- Indicador visual `[F] SINGLE` / `[F] BURST 10` en `AttackHUD`, suscrito a `EventBus.fire_mode_changed` y `EventBus.weapon_changed`.
- Módulo `PlayerAnimator` (`src/entities/player/player_animator.gd`) para carga data-driven de animaciones direccionales de armas (`shoot`, `single`, `reload`, `draw`, `idle_weapon`), reduciendo ~203 líneas duplicadas en `character.gd`.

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

