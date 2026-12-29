# Propuesta de Arquitectura y Estructura de Carpetas (Backend Mejorado)

> **Estado:** Propuesta para aprobar antes del Vertical Slice (no se ha movido ningún archivo todavía).

## Diagnóstico actual
El proyecto funciona muy bien para prototipar, pero hoy presenta **deuda estructural** que dificultará escalar al Vertical Slice:
1. **`data/` mezcla todo en un solo nivel**: scripts, escenas, sprites, recursos `.tres`, UI y utilidades conviven sin separación por dominio.
2. **`character.gd` concentra demasiadas responsabilidades** (`~1,790` líneas): movimiento, carga dinámica de carpetas de sprites, combate melé/ranged/ráfaga, fogonazo/casquillos, inventario UI, pausa y depuración.
3. **Residuos temporales**: `game_scene.tscn5074973894.tmp` en raíz, prints `DEBUG:` masivos en consola, y `run/main_scene` apuntando a `character_body_2d.tscn`.
4. **Cargas dinámicas de PNGs sueltos**: `data/character_vault_auto/` tiene **6,427 PNGs** que Godot importa individualmente a `.godot/`; conviene mantenerla fuera de importación automática o convertirla a `SpriteFrames` / *spritesheets* bajo demanda.
5. **Sin bus de eventos / Autoloads**: los sistemas se buscan por nombre de nodo (`get_node_or_null("CharacterBody2D")`) o `get_parent()`.

---

## Estructura propuesta (compatible con Godot 4.6)

```text
21-08-25/
├── .agents/
│   └── AGENTS.md                  # Reglas de desarrollo, versionado y pipeline
├── README.md
├── CHANGELOG.md
├── ROADMAP.md
├── ARCHITECTURE_PROPOSAL.md
├── project.godot
├── tools/                         # Herramientas externas (no exportables)
│   ├── frm_to_godot.py
│   └── README_frm_converter.md
├── assets/                        # Solo arte, audio y fuentes
│   ├── characters/
│   │   ├── vault_suit/            # Sprites activos del jugador
│   │   └── enemies/
│   ├── vehicles/
│   │   └── highwayman/            # highwayman_spritesheet_32dir.png + README
│   ├── environment/               # Tilesets, muros, puertas, pilares
│   └── audio/                     # SFX (disparo, motor, UI) y ambiente
├── src/
│   ├── autoload/                  # Singletons globales (EventBus, GameState)
│   │   ├── event_bus.gd           # Señales desacopladas (hp_changed, weapon_changed, etc.)
│   │   └── game_state.gd          # Pausa, flags de quest, referencia al jugador actual
│   ├── core/                      # Lógica pura / Resources (sin depender de escenas)
│   │   ├── stats/character_stats.gd
│   │   ├── combat/combat_system.gd
│   │   ├── items/item_data.gd
│   │   ├── items/weapon_data.gd
│   │   ├── items/inventory.gd
│   │   └── loot/
│   │       ├── loot_entry.gd
│   │       └── loot_table.gd
│   ├── entities/                  # Escenas + controladores de entidades del mundo
│   │   ├── player/
│   │   │   ├── player.tscn
│   │   │   ├── player.gd          # Orquestador delgado (<350 líneas)
│   │   │   ├── player_animator.gd # Carga de SpriteFrames + truco N/S
│   │   │   └── player_combat.gd   # Ataque, recarga, ráfaga, modo F, juice
│   │   ├── enemy/
│   │   │   ├── enemy.tscn
│   │   │   └── enemy.gd           # IA: patrulla, percepción, melee/ranged
│   │   └── vehicles/
│   │       ├── highwayman.tscn
│   │       └── highwayman.gd
│   ├── world/                     # Mapas y objetos interactuables
│   │   ├── scenes/
│   │   │   ├── vertical_slice.tscn
│   │   │   └── game_scene.tscn
│   │   └── interactables/
│   │       ├── chest.tscn / chest.gd
│   │       ├── door_1.tscn / door_interact.gd
│   │       └── pilar.tscn
│   └── ui/                        # Toda la interfaz separada de la lógica
│       ├── hud/
│       │   ├── attack_hud.gd
│       │   ├── debug_hud.gd
│       │   └── combat_log.gd
│       ├── inventory/
│       │   ├── inventory_panel.gd
│       │   └── loot_window.gd
│       ├── menus/
│       │   ├── pause_menu.gd
│       │   └── game_over_hud.gd
│       └── effects/
│           └── floating_label.gd
└── resources/                     # Instancias .tres configurables desde el Inspector
    ├── items/
    ├── weapons/
    └── loot_tables/
        └── loot_armeria.tres
```

---

## Mejoras clave del "backend" (arquitectura interna)

1. **`EventBus` (Autoload)**:
   - Reemplaza referencias directas como `if _attack_hud: _attack_hud.update_weapon(...)` por señales globales (`EventBus.weapon_changed.emit(weapon)`, `EventBus.combat_message.emit(msg, color)`, `EventBus.player_hp_changed.emit(hp, max_hp)`).
2. **`Interactable` (interfaz / contrato único)**:
   - Un pequeño script base o convención uniforme (`can_interact(actor) -> bool`, `get_prompt() -> String`, `interact(actor) -> void`) para cofres, puertas, vehículos y futuros NPCs.
3. **Separar `character.gd` en 3 módulos**:
   - `player.gd` (movimiento, input, estado, enter/exit vehículo)
   - `player_animator.gd` (carga desde carpetas o `manifest.json` + truco N/S alternado)
   - `player_combat.gd` (raycast, cooldown, ráfaga en cono, fogonazo y casquillos)
4. **Control de importación de `character_vault_auto/`**:
   - Guardar el *dump* crudo de 6,427 PNGs en `FPROYECT/raw_sprites/` (fuera del proyecto Godot) o añadir un `.gdignore` dentro de `data/character_vault_auto/` para que Godot no tarde en reimportar archivos que aún no usas.
5. **Recursos `.tres` para armas e ítems**:
   - Además de las fábricas en `ItemData`, guardar cada arma (`smg_10mm.tres`, `pistol_10mm.tres`) para balancear daño, `burst_count` y alcance desde el Inspector sin tocar código.

---

## Plan de migración segura (sin romper UIDs de Godot)
1. **Siempre mover archivos desde el panel FileSystem de Godot** (no desde el Explorador de Windows) para que Godot actualice automáticamente los `uid://` y `res://` en todas las escenas.
2. Hacer la migración en **3 pasos cortos** con commit de Git entre cada paso:
   - **Paso 1:** Limpiar `*.tmp`, añadir `.gdignore` en `character_vault_auto/` si no se usa directa, y crear `src/autoload/event_bus.gd`.
   - **Paso 2:** Mover scripts de `data/` a `src/{core,entities,world,ui}` y probar `game_scene.tscn` (F6).
   - **Paso 3:** Dividir `character.gd` en `player.gd` + `player_animator.gd` + `player_combat.gd` y fijar `run/main_scene` al Vertical Slice.

