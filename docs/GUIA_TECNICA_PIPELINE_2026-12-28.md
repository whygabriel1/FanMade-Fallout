# Guía Técnica y Recuento — Pipeline Prerenderizado, Highwayman, FRM y SMG 10mm

**Fecha:** 28 de diciembre de 2026  
**Proyecto:** F Project (`Godot 4.6.2-stable`, `GL Compatibility`, `default_texture_filter = 0`)  
**Ruta del proyecto:** `C:\Users\Soporte.ti\Downloads\Jesús Zabala\FPROYECT\Godot_v4.6.2-stable_win64.exe\21-08-25\21-08-25\`

---

## 1. Directrices de Prerenderizado Isométrico en Blender (Estilo *Fallout 2 / Baldur's Gate*)

Para que cualquier vehículo, edificio o personaje 3D encaje **nativamente** con tus pilares, muros, portón y Vault Dweller:

### Cámara ortográfica isométrica
| Parámetro | Valor | Notas |
| :--- | :--- | :--- |
| Tipo de cámara | **`ORTHO`** | Obligatorio para evitar fuga en los bordes |
| Elevación (ángulo clásico) | **`35.264°`** (pitch **`54.736°`**) | `location = (0.0, -5.0, 3.55)` mirando a `(0.0, 0.0, 0.28)` |
| `ortho_scale` (Highwayman) | **`2.68`** | Encuadra carro + aletas + giro/inclinación en todas las direcciones |
| `ortho_scale` (Casa medieval) | **`11.2`** (Baldur's Gate) / **`12.2`** (con humo) | Diorama `6.8 × 6.8 m` |
| Giro de direcciones | **`32` pasos** (`360° / 32 = 11.25°`) | Rotando un *Empty* padre (`Highwayman_Pivot`) sobre eje `Z` |

### Render y nitidez (regla crítica de densidad de píxel)
- **Resolución por cuadro:** **`256 × 256 px`** RGBA con `film_transparent = True`.
- **Filtro:** **`scene.render.filter_size = 0.01`** (píxeles duros 1:1, sin desenfoque).
- **NO usar nodo `Pixelate` en el compositor** para assets que se escalarán en Godot (`1.55×`):
  - *Motivo:* `0.5× → Pixelate → 2.0×` combinado con `scale = 1.55` produce bloques de `~3.1 px`, mucho más toscos que los pilares/portón (`~1–1.5 px`).
- **NO usar *Freestyle*** para estilo *Fallout 2 / Infinity Engine* (sin bordes negros de caricatura).
- **Color Management:** `Filmic` + `High Contrast` (EEVEE, `use_gtao = True`, `gtao_distance = 0.35`, `taa_render_samples = 10–12`).

### Iluminación *Interplay 1998*
| Luz | Valor | Dirección / Propósito |
| :--- | :--- | :--- |
| **World Ambient** | `Color(0.38, 0.34, 0.30)`, `Strength = 0.28` | Ambiente cálido bajo para sombras profundas |
| **Key Sun (`Sprite_Sun`)** | `energy = 4.4`, `Color(1.0, 0.90, 0.74)`, `angle = 2.0°` | Desde arriba-izquierda `(44°, 24°, -38°)` igualando pilares |
| **Fill Area (`Sprite_Fill`)** | `energy = 3.2`, `Color(0.58, 0.64, 0.74)` | Relleno muy bajo para grietas casi negras |

### Exportación a un solo Spritesheet (`bpy` + `numpy`)
- Lienzo RGBA: `sheet = np.zeros((fh * n_dirs, fw * n_cols, 4), dtype=np.float32)`.
- **Inversión de eje Y de Blender:** `y0 = (n_dirs - 1 - r) * fh` para que `dir_00` quede en la **fila superior**.
- Transferencia rápida en C nativo: `img.pixels.foreach_get(px)` / `out.pixels.foreach_set(sheet.ravel())`.
- En Godot: `hframes = 7`, `vframes = 32`, `texture_filter = TEXTURE_FILTER_NEAREST`.

---

## 2. Especificaciones Técnicas del Highwayman (`32 × 7`)

- **Modelo base:** `fallout_2_highwayman.glb` (tamaño `0.793 × 2.000 × 0.554`, frente hacia **`-Y`**, trasera hacia **`+Y`**).
- **Rigging en Blender (`highwayman_32dir_rigged.blend`):**
  - `Highwayman_Pivot` (rotación `Z` por dirección `0..31`)
    - `Highwayman_Body` (suspensión independiente: `dz`, `pitch`, `roll` + carrocería + faros)
    - `Steer_FL` / `Steer_FR` en `(±0.305, -0.687, 0.122)` (dirección independiente eje `Z`)
    - `WheelPivot_FL/FR/RL/RR` (giro independiente eje `X`; `1,024` caras neumático + `160` caras tapacubos por rueda)
- **Escapes reales (laterales, NO traseros):** `defaultMaterial.014` (material `Truba`), puntas en:
  - Izquierdo: `(-0.357, +0.268, +0.033)`
  - Derecho: `(+0.362, +0.268, +0.033)`
- **Spritesheet final limpio (sin humo horneado):** `1792 × 8192 px` RGBA (`256 × 256` por celda).

### Mapa de columnas verificado visualmente (`c0` – `c6`)
| Col | Constante en `highwayman.gd` | Estado | `steer` | `pitch` | `roll` | `spin` |
| :-: | :--- | :--- | :-: | :-: | :-: | :-: |
| `0` | `COL_OFF` | Apagado | `0°` | `0.0°` | `0.0°` | `0°` |
| `1` | `COL_IDLE` | Ralentí encendido | `0°` | `+0.3°` | `0.0°` | `0°` |
| `2` | `COL_STRAIGHT_A` | Recta A (*squat*) | `0°` | `+2.6°` | `0.0°` | `45°` |
| `3` | `COL_STRAIGHT_B` | Recta B | `0°` | `+1.2°` | `0.0°` | `135°` |
| `4` | `COL_TURN_RIGHT` | Giro derecha (**`D`**) | `-26°` | `+1.4°` | `+5.0°` | `90°` |
| `5` | `COL_TURN_LEFT` | Giro izquierda (**`A`**) | `+26°` | `+1.4°` | `-5.0°` | `90°` |
| `6` | `COL_BRAKE_DIVE` | Frenado (*nose dive*) | `0°` | `-4.2°` | `0.0°` | `165°` |

### Integración y física en Godot (`highwayman.gd` / `highwayman.tscn`)
- **Escala final en escena:** `Sprite2D.scale = Vector2(1.55, 1.55)`, `modulate = Color(1, 1, 1, 1)`.
- **Interacción compatible con `character.gd`:** `add_to_group("interactable")`, `is_click_inside()`, `interact_from_player()`, `_input()` con protección *debounce* (`_just_toggled = 0.25 s`).
- **Mapeo ángulo ↔ fila:** `dir_idx = posmod(int(round(rad_to_deg(_heading_rad) / 11.25)), 32)` con vector frontal `Vector2(sin(_heading_rad), cos(_heading_rad))`.
- **Dirección en parado:** si `abs(_speed) < 12.0`, `steer_factor = 0.0` (solo giran las ruedas delanteras para apuntar); al acelerar sube con `clampf(abs_spd / 140.0, 0.15, 1.0)`.
- **Colisión OBB isométrica rotativa (`OBB_Isometric`):** `CollisionPolygon2D` de 4 esquinas calculado desde el ángulo **continuo** `_heading_rad` (`obb_half_length = 88.0`, `obb_half_width = 38.0`, `iso_y_squash = 0.62`). Incluye `@export var debug_show_obb = false` para visualizarla en verde.
- **Sombra dinámica (`GroundShadow`):** elipse de 24 vértices aplastada en `Y` (`0.62`), `z_as_relative = true`, `z_index = -1` y `show_behind_parent = true` (queda siempre encima del `TileMapLayer` `-1` y debajo del `Sprite2D`).
- **Humo suave en tiempo real (`SoftExhaust_L/R`):** doble `CPUParticles2D` en los escapes laterales reales con textura gaussiana procedural (`32×32`), expansión `0.42 → 1.65` y desvanecimiento suave hasta `alpha = 0.0`.

---

## 3. Conversor Automático Fallout `.FRM` / `.FR0`–`.FR5` → Godot 4

**Script:** `tools/frm_to_godot.py` (guía en `tools/README_frm_converter.md`)

### Resultado sobre `critters\Vault`
- **126 animaciones completas / 6,427 PNGs** de `128 × 128 px` RGBA exportados en `10 s` dentro de `data/character_vault_auto/` + `manifest.json`.
- **No modifica** tu carpeta original `data/character_vault1/`.

### Tres problemas resueltos en el conversor
1. **Paleta oscura (VGA 6-bit):** `default.pal` contiene valores `0–63` con algunos índices reservados `255` al final. Se corrigió cambiando `raw.max() <= 63` por **`np.percentile(raw[:224], 98) <= 63`** para escalar correctamente `× 4`.
2. **Personaje saliéndose del lienzo en caminar/correr:** se resta únicamente la **deriva lineal de avance** (`rel_ax = (ax - base_ax) - t * total_dx`) en los sufijos de locomoción (`AB, AS, DB, EB, FB, GB, HB, IB, JB, KB, LB, MB`), conservando la micro-compensación nativa `ox/oy`.
3. **Alineación exacta con tus `idle` existentes (`0.0 px` de error):** para la SMG se alineó cada PNG por el **centroide de los píxeles azules del traje Vault** (`b > r + 18` y `b > g + 8`, banda torso/piernas), evitando falsos desplazamientos por brazos, arma, fogonazo o sombra.

---

## 4. SMG 10mm — Corrección de Códigos FRM y Modo Ráfaga

### Corrección de códigos descubierta en `HMJMPS*`
- `IA` (`hmjmpsia`) = **`smg_reload`** (16 frames/dir)
- `IC` (`hmjmpsic`) = **`smg_draw`** (6 frames/dir)
- `IJ` (`hmjmpsij`) = **`smg_single`** (tiro individual, 5 frames/dir)
- `IK` (`hmjmpsik`) = **`smg_burst`** (ráfaga real, 9 frames/dir)

### Estructura instalada en `data/character_vault1/10mm_smg/`
- `down_draw`, `up_draw`, `left_draw`, `right_draw` (36 PNGs)
- `down_single`, `up_single`, `left_single`, `right_single` (30 PNGs — tiro a tiro)
- `down_shoot`, `up_shoot`, `left_shoot`, `right_shoot` (54 PNGs — ráfaga)
- `down_reload`, `up_reload`, `left_reload`, `right_reload` (96 PNGs)

### Cambios de gameplay
- **`weapon_data.gd` & `item_data.gd`:** agregado `burst_count: int = 1`; nueva fábrica `make_10mm_smg()` (`damage 5–12/bala`, `clip_size = 30`, `burst_count = 10`, `strength_req = 4`, `range = 240`, `ammo_type = "10mm"`).
- **`chest.gd`:** agregada `ItemData.make_10mm_smg()` y munición `10mm` aumentada a `100` en el loot fallback.
- **`character.gd`:**
  - Tecla **`F`**: alterna **`TIRO A TIRO`** (`1` bala, animación `single_<dir>` a `9 fps`) ↔ **`RÁFAGA (10)`** (`10` balas, animación `shoot_<dir>` a `14 fps`, cono frontal `dot >= 0.45` capaz de repartir balas entre varios enemigos).
  - **Juice visual (sin sacudida de cámara):** fogonazo cálido (`PointLight2D`, `0.05 s`) y casquillos de latón (`CPUParticles2D`).
  - **Corregido:** `_fire_burst_sequence()` fuera de `_perform_attack()` (sin colisión de variable `scene`) y `_update_animation` respetando `single_<dir>`.

---

## 5. Truco N/S de Diagonales Alternadas (Sin Sprites Extra)

Implementado en `character.gd` (`_ns_toggle_timer`, `_ns_use_right`):
- Al caminar o correr hacia **`N`**, alterna **`NE ↔ NW`** cada **`0.36 s`**.
- Al caminar o correr hacia **`S`**, alterna **`SE ↔ SW`** cada **`0.36 s`**.
- Usa `sprite.set_frame_and_progress(mini(prev_f, max_f), prev_p)` para cambiar de diagonal **sin reiniciar el ciclo de pasos**.

---

## 6. Resumen de Archivos Creados / Modificados Hoy

| Archivo | Acción |
| :--- | :--- |
| `Downloads\casa_medieval_pixelart.blend` / `.png` | Escena y render isométrico estilo *Baldur's Gate* |
| `FPROYECT\models\highwayman_32dir_rigged.blend` | Rig 4 ruedas + dirección + suspensión + iluminación *Fallout 2* |
| `data/vehicles/highwayman/highwayman_spritesheet_32dir.png` | Spritesheet final limpio `32×7` (`1792×8192` px) |
| `data/vehicles/highwayman/highwayman.gd` | Conducción 32 dir, OBB rotativo, sombra, humo suave, interacción `E` |
| `data/vehicles/highwayman/README_nomenclatura.md` | Diccionario de filas/columnas del Highwayman |
| `highwayman.tscn` | Escena reutilizable (`hframes=7, vframes=32, scale=1.55`) |
| `game_scene.tscn` | Instancia de `Highwayman` en `(740, 560)` |
| `tools/frm_to_godot.py` y `tools/README_frm_converter.md` | Conversor masivo `.FRM/.FR0–.FR5` → PNGs alineados |
| `data/character_vault_auto/` | 126 animaciones / 6,427 PNGs + `manifest.json` |
| `data/character_vault1/10mm_smg/` | Subcarpetas `draw`, `single`, `shoot`, `reload` alineadas `0.0 px` |
| `data/weapon_data.gd`, `data/item_data.gd`, `data/chest.gd` | `burst_count`, `make_10mm_smg()` y loot de prueba |
| `data/character.gd` | Modo `F`, `single_`, ráfaga en cono, fogonazo/casquillos, truco N/S |

