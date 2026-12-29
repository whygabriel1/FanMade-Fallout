# 🎮 Análisis del Proyecto — FPROYECT (Godot 4.4.1)
**F Project — 20/04/2029**

## Resumen Ejecutivo

Proyecto RPG 2D **top-down** con inspiración directa en **Fallout**, implementado en **Godot 4.4.1** usando GDScript. Cuenta con sistema S.P.E.C.I.A.L., combate por dados, inventario funcional, animaciones 8-way dinámicas, correr con Shift, y armas de fuego con gestión de munición.

---

## 📁 Estructura del Proyecto

```
21-08-25/
├── project.godot
├── game_scene.tscn
├── map.tscn
├── enemy.tscn
├── door_1.tscn
└── data/
    ├── character.gd           ← Jugador: movimiento, animaciones, armas, correr
    ├── enemy.gd               ← IA enemigo: patrullaje y percepción
    ├── character_stats.gd     ← Resource S.P.E.C.I.A.L.
    ├── combat_system.gd       ← Motor de combate (melee + ranged)
    ├── weapon_data.gd         ← Datos de armas (incluye is_ranged, ammo_type, shoot_anim_folder)
    ├── item_data.gd           ← Todos los ítems del juego (armas, armadura, consumibles, munición)
    ├── inventory.gd           ← Inventario con slots armor/item1/item2
    ├── attack_hud.gd          ← HUD: arma equipada, cooldown, contador de balas
    ├── debug_hud.gd           ← HUD debug S.P.E.C.I.A.L.
    ├── combat_log.gd          ← Log lateral de combate
    ├── floating_label.gd      ← Texto flotante de daño
    ├── chest.gd               ← Cofre interactuable con loot (soporta LootTable .tres)
    ├── loot_entry.gd          ← Resource: una entrada de loot (método, cantidad, probabilidad)
    ├── loot_table.gd          ← Resource: tabla de drops asignable desde el Inspector
    └── door_interact.gd       ← Lógica de puertas

data/character_vault1/         ← Animaciones del jugador
    ├── idle_*/                ← Idle por dirección
    ├── up_walk/, down_walk/,  ← Walk: arriba, abajo
    │   left_walk/, right_walk/
    ├── up_run/, down_run/,    ← Run (Shift+movimiento)
    │   left_run/, right_run/
    ├── up_punch/, down_punch/,← Punch (melee)
    │   left_punch/, right_punch/
    └── 10mm_pistol/           ← Animaciones de la pistola
        ├── up_shoot/
        ├── down_shoot/
        ├── left_shoot/
        └── right_shoot/
```

### Convención de nombres de imágenes
Todas las carpetas usan los mismos nombres base para sus frames:
`up_left`, `up_right`, `down_left`, `down_right`, `left`, `right` + `_1.png`, `_2.png`...

---

## 🧠 Arquitectura del Sistema

### 1. `CharacterStats` — S.P.E.C.I.A.L.
7 atributos (1–10): Fuerza, Percepción, Resistencia, Carisma, Inteligencia, Agilidad, Suerte.
Stats derivados: HP, AC, skills, cooldown de ataque.
`apply_final_damage(amount)` para combate sin doble cálculo de armadura.

### 2. `CombatSystem` — Motor de dados (estático)
- `resolve_melee_attack()` — usa skill Melee/Unarmed, bono +20 de rango cero.
- `resolve_ranged_attack(distance_px)` — usa Small Guns, penalización por distancia.
- Crítico duplica daño e ignora DT (pero no DR).

### 3. `character.gd` — Controlador del Jugador
- Movimiento 8 direcciones + animaciones cargadas dinámicamente desde carpetas.
- **Correr**: Shift + WASD → `run_speed_multiplier` (x1.7), animaciones `run_<dir>`.
- **Armas**: tecla B alterna entre Puños → ITEM1 → ITEM2 → Puños.
- **Disparo**: verifica munición, descuenta 1 bala, reproduce animación `shoot_<dir>`.
- **Animaciones** de disparo cargadas dinámicamente al equipar arma (`_load_weapon_shoot_animations`).
- Soporte para animación de desenfunde (`draw_<dir>`) cuando exista.

### 4. `WeaponData` y `ItemData`
- `WeaponData`: `is_ranged`, `ammo_type`, `shoot_anim_folder`, `draw_anim_folder`.
- `ItemData.to_weapon_data()` convierte un ítem de tipo WEAPON a WeaponData para combate.
- Fábricas: `make_fists()`, `make_10mm_pistol()`, `make_stimpak()`, `make_leather_armor()`, `make_ammo_10mm()`, `make_caps()`.

### 5. `AttackHUD`
- Muestra: nombre del arma, barra de cooldown reactiva (rojo→verde), estado (LISTO / tiempo).
- Si es ranged: muestra contador de balas en tiempo real.
- Se actualiza vía `update_weapon(weapon)` al cambiar arma con B.
- `_inventory` se obtiene del personaje lazily (primer frame útil).

### 6. `LootTable` y `LootEntry` — Drops configurables sin código
- `LootEntry`: Resource con 3 campos: `factory_method` (nombre de función en ItemData), `qty`, `chance` (0.0–1.0).
- `LootTable`: Resource con `Array[LootEntry]` y método `generate()` que tira probabilidades y llama dinámicamente al factory.
- `chest.gd` tiene `@export var loot_table: LootTable`. Si se asigna un `.tres` desde el Inspector, lo usa. Si no, cae al loot hardcodeado.
- Crear tabla: click derecho en FileSystem → **New Resource** → `LootTable` → guardar como `.tres` → configurar entradas en el Inspector.

---

## ✅ Historial de Cambios Completados

| # | Cambio |
|---|---|
| 1 | Sistema S.P.E.C.I.A.L. + `apply_final_damage` (sin doble cálculo de armadura) |
| 2 | Movimiento 8-way + animaciones dinámicas desde carpetas |
| 3 | HUD de Ataque (cooldown, barra reactiva, destello al recargar) |
| 4 | Combat Log + Floating Labels |
| 5 | Inventario con slots armor/item1/item2, peso, apilado, drag & drop |
| 6 | Cofres interactuables con LootWindow |
| 7 | Sistema de correr: Shift+WASD, carpetas `up_run/`, `down_run/`, `left_run/`, `right_run/` |
| 8 | **Armas de fuego**: tecla B, `is_ranged`, `shoot_anim_folder`, animaciones de disparo |
| 9 | **Munición**: verificación antes de disparar (sin gastar cooldown si no hay), descuento automático |
| 10 | **HUD actualizado**: muestra nombre del arma activa + contador de balas en tiempo real |
| 11 | Pistola 10mm en cofre por defecto para testing |
| 12 | **LootTable (.tres)**: `loot_entry.gd` + `loot_table.gd`, cofres configurables visualmente desde el Inspector |

---

## 🗺️ Roadmap

| Fase | Descripción | Estado |
|---|---|---|
| Fase 1 | Atributos S.P.E.C.I.A.L. | ✅ Completo |
| Fase 2 | Movimiento y Animaciones 8-way | ✅ Completo |
| Fase 3 | HUD de Ataque | ✅ Completo |
| Fase 4 | Feedback visual (Log + Daño Flotante) | ✅ Completo |
| Fase 4.5 | Inventario, Ítems, Cofres, Armadura | ✅ Completo |
| Fase 4.6 | Correr (Shift + WASD) | ✅ Completo |
| Fase 5 | Armas de Fuego — núcleo | ✅ Completo |
| Fase 5.1 | Recarga de armas (tecla R, clip size) | 🔲 Pendiente |
| Fase 5.2 | Sistema LootTable con archivos `.tres` | ✅ Completo |
| Fase 5.3 | Segunda arma / más armas (escopeta, rifle) | 🔲 Pendiente |
| Fase 6 | Enemigos con IA de disparo ranged | 🔲 Pendiente |
| Fase 7 | Sistema de guardado / carga de partida | 🔲 Pendiente |

---

## ⚠️ Pendientes y Deuda Técnica

### 🔴 Bugs conocidos
- **Puertas**: el Z-index al abrir deja la puerta sobre paredes/jugador en ciertos casos. Aún sin solución limpia.
- **Animación idle fija**: sin walk/run animations el jugador sigue mostrando idle; revisar si todas las carpetas tienen frames.

### 🟡 Mejoras planeadas
1. **Recarga (tecla R)**: `clip_size` en WeaponData, barra de recarga en AttackHUD, buscar ammo en inventario.
2. **LootTable (.tres)**: `loot_entry.gd` + `loot_table.gd` → cofres configurables visualmente desde el Inspector sin tocar código.
3. **Animación de desenfunde**: cuando exista la carpeta `draw/` dentro de `10mm_pistol/`, se reproduce automáticamente (código ya preparado).
4. **Prints de DEBUG**: limpiar los `print("DEBUG...")` en las funciones de animación para mejorar rendimiento.
5. **Optimización de mapa**: `map.tscn` pesa 1.1 MB — considerar dividir en sectores o usar TileMap formal.

### 🟢 Ideas futuras
- Múltiples mapas / transiciones entre zonas
- Sistema de diálogo con NPCs
- Economía (comprar/vender en tiendas)
- Efectos de estado: veneno, radiación, sangrado

---

## 📐 Convenciones del Proyecto

| Elemento | Convención |
|---|---|
| Animación walk | Carpetas `up_walk/`, `down_walk/`, `left_walk/`, `right_walk/` dentro de `character_vault1/` |
| Animación run | Carpetas `up_run/`, `down_run/`, `left_run/`, `right_run/` |
| Animación disparo | `<weapon_folder>/up_shoot/`, `<weapon_folder>/down_shoot/`, etc. |
| Nombres de frame | `up_left_1.png`, `down_right_2.png`, `left_1.png`... |
| Dirección N | Usa `up_right` como fallback si no hay `up` puro |
| Dirección S | Usa `down_right` como fallback si no hay `down` puro |
