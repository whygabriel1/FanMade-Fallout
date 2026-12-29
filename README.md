# F Project — Fan-Made *Fallout* RPG (Godot 4.6.2)

RPG 2D isométrico inspirado en **Fallout 1 / 2**, desarrollado en **Godot 4.6.2-stable** (`GL Compatibility`, `default_texture_filter = 0`) usando GDScript.

## Características actuales
- **Sistema S.P.E.C.I.A.L.** (`CharacterStats`) con 7 atributos, HP/AC derivados, habilidades y cooldown basado en Agilidad.
- **Combate por dados** (`CombatSystem`): melé (`unarmed`/`melee`) y distancia (`small_guns`), críticos que ignoran DT, texto flotante de daño y *Combat Log*.
- **Movimiento y animaciones**: caminar/correr (`Shift + WASD`), truco clásico N/S alternando diagonales `NE↔NW` / `SE↔SW` sin sprites extra, desenfunde y recarga (`R`).
- **Armas equipables** (`B`): Puños, **Pistola 10mm** y **SMG 10mm** (con selector **`F`** entre **Tiro a Tiro** de 5 frames y **Ráfaga de 10 balas** en cono de 9 frames, fogonazo `PointLight2D` y casquillos de latón).
- **Inventario, armadura y cofres** (`I` / `E`): peso, apilado, slots `armor / item1 / item2`, `LootTable` configurable en `.tres` (`loot_armeria.tres`).
- **Vehículo Chryslus Highwayman (`32 × 7`)**: prerenderizado desde Blender 3.6.0 con 4 ruedas independientes, dirección en parado, suspensión/inercia lateral y de frenado, escapes laterales con humo suave en tiempo real, sombra dinámica y **colisión OBB isométrica rotativa**.
- **Pipeline automático `.FRM / .FR0–.FR5` → Godot 4**: `tools/frm_to_godot.py` (6,427 PNGs del traje Vault exportados con paleta VGA 6-bit corregida y alineación de pies).

## Cómo ejecutar
1. Abre **Godot 4.6.2-stable** y carga `project.godot`.
2. Abre **`game_scene.tscn`** y presiona **F6** para probar el mapa completo con el cofre, el enemigo, las puertas, los pilares y el **Highwayman**.
   > *Nota:* `run/main_scene` en `project.godot` todavía apunta a `character_body_2d.tscn`; conviene cambiarlo a `game_scene.tscn` (o al menú principal) al armar el Vertical Slice.

## Controles
| Tecla / Acción | Función |
| :--- | :--- |
| `W / A / S / D` | Mover personaje (o acelerar / frenar / girar en el Highwayman) |
| `Shift` + `WASD` | Correr |
| `Clic izquierdo` | Atacar / disparar |
| `B` | Alternar arma equipada (`Puños → ITEM1 → ITEM2`) |
| `F` | Alternar modo de fuego en SMG (`Tiro a Tiro ↔ Ráfaga`) |
| `R` | Recargar arma |
| `I` | Abrir / cerrar inventario |
| `E` / `Clic derecho` | Interactuar (cofre, puerta, entrar/salir del Highwayman) |
| `F1` | Mostrar / ocultar HUD de depuración S.P.E.C.I.A.L. |
| `Esc` | Menú de pausa |

## Documentación del proyecto
- **Directrices para agentes e IA:** [`.agents/AGENTS.md`](.agents/AGENTS.md)
- **Propuesta de arquitectura / refactor:** [`ARCHITECTURE_PROPOSAL.md`](ARCHITECTURE_PROPOSAL.md)
- **Hoja de ruta hacia Vertical Slice:** [`ROADMAP.md`](ROADMAP.md)
- **Historial de versiones:** [`CHANGELOG.md`](CHANGELOG.md)
- **Guía técnica de Blender / FRM / Highwayman:** [`GUIA_TECNICA_PIPELINE_2026-12-28.md`](GUIA_TECNICA_PIPELINE_2026-12-28.md)
- **Conversor FRM:** [`tools/README_frm_converter.md`](tools/README_frm_converter.md)

