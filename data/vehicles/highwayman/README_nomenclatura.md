# Diccionario de Nomenclatura — Highwayman 32 Direcciones (v2)

Spritesheet completo: `highwayman_spritesheet_32dir.png` (`1792 × 8192 px`, **`7 columnas × 32 filas`**, PNG RGBA transparente)  
Tamaño de cada cuadro: **`256 × 256 px`**  
Cuadros individuales: `highwayman_sprites_32dir/frames_v2/dir_XX_cY_<estado>.png`

---

## Columnas / Estados (`c0` – `c6`)

| Columna | Nombre | Dirección (`FL`/`FR`) | Suspensión / Inercia | Giro ruedas | Faros y humo |
| :---: | :--- | :---: | :--- | :---: | :--- |
| **`c0`** | `off` | `0°` (rectas) | `dz=0.000`, `pitch=0.0°`, `roll=0.0°` | `0°` | Apagados, sin humo |
| **`c1`** | `idle` | `0°` (rectas) | `dz=+0.003`, `pitch=+0.3°`, `roll=0.0°` | `0°` | Encendidos, humo suave |
| **`c2`** | `straight_a` | `0°` (rectas) | `dz=+0.015`, `pitch=+2.6°` (squat), `roll=0.0°` | `45°` | Encendidos, escape doble |
| **`c3`** | `straight_b` | `0°` (rectas) | `dz=+0.008`, `pitch=+1.2°`, `roll=0.0°` | `135°` | Encendidos, escape doble |
| **`c4`** | `turn_left` | **`-26°` (izquierda)** | `dz=+0.016`, `pitch=+1.4°`, **`roll=+5.0°`** (inclina hacia afuera) | `90°` | Encendidos, escape doble |
| **`c5`** | `turn_right` | **`+26°` (derecha)** | `dz=+0.016`, `pitch=+1.4°`, **`roll=-5.0°`** (inclina hacia afuera) | `90°` | Encendidos, escape doble |
| **`c6`** | `brake_dive` | `0°` (rectas) | `dz=-0.010`, **`pitch=-4.2°`** (trompa abajo), `roll=0.0°` | `165°` | Encendidos, estela final |

---

## Filas / Direcciones (`dir_00` – `dir_31`)

Cada fila avanza **`11.25°`** en sentido horario alrededor de `360°`:
- `dir_00` = `0.00°` (S — abajo)
- `dir_04` = `45.00°` (SW — 3/4 frontal)
- `dir_08` = `90.00°` (W — derecha)
- `dir_16` = `180.00°` (N — arriba)
- `dir_24` = `270.00°` (E — izquierda)

Fórmula en Godot:
```gdscript
var dir_idx := posmod(int(round(rad_to_deg(_heading_rad) / 11.25)), 32)
```
