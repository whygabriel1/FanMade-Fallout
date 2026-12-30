# Directrices para Agentes — F Project (Godot 4.6.2)

Lee este archivo **antes** de editar código, escenas o assets del proyecto.

## 1. Contexto del proyecto
- **Motor:** Godot `4.6.2-stable` (`GL Compatibility`, `default_texture_filter = 0` / nearest).
- **Lenguaje:** GDScript con tipado estático siempre que sea posible.
- **Estilo visual:** Prerenderizado isométrico clásico **Fallout 1/2 / Baldur's Gate** (sin contornos *Freestyle*, paleta envejecida/óxido, densidad de píxel nativa 1:1).
- **Escena jugable actual:** `game_scene.tscn` (ejecutar con **F6**).

## 2. Reglas de arquitectura y código
- **No romper compatibilidad existente:** antes de modificar `character.gd`, `item_data.gd`, `chest.gd` o `highwayman.gd`, leer las secciones exactas que se van a tocar.
- **Contratos de interacción:** todo objeto interactuable (`Chest`, `door_1`, `Highwayman`, futuros NPCs) pertenece al grupo `"interactable"` e implementa `is_click_inside(mouse_pos: Vector2) -> bool` e `interact_from_player() -> void`.
- **Nombres de variables en GDScript:** evitar declarar la misma variable local (`var scene`, `var result`, etc.) dos veces en distintos `if` del mismo alcance de función (Godot 4 lo marca como `Parser Error`).
- **Separar física de renderizado en vehículos:** usar ángulo continuo (`_heading_rad`) para `OBB_Isometric` (`CollisionPolygon2D`) y el índice cuantizado (`0..31`) solo para `sprite.frame_coords`.
- **No agregar sacudida de cámara** en armas/combate salvo que el usuario lo pida explícitamente.
- **Límites de texto y fuentes en UI (sin bordes extra visibles):**
  - Todo bloque de texto dentro de marcos prerenderizados (`InventoryWindowHD`, `LootWindow`, `DialoguePanel`) debe quedar contenido en un `ScrollContainer` (sin scroll horizontal) o con `clip_contents = true`, `autowrap_mode = TextServer.AUTOWRAP_WORD_SMART` y `size_flags_horizontal = Control.SIZE_EXPAND_FILL` (o `clip_text` / `OVERRUN_TRIM_ELLIPSIS` en filas de una línea). No dibujar bordes visibles de depuración sobre los monitores.
  - Perímetro de `InventoryWindowHD` (`1280×760`): lista izquierda `x=58..574, y=152..694` (`516×542 px`); monitor derecho *Detalles/Stats* `x=930..1218, y=156..580` (`288×424 px`, margen interno `10×8 px`, ancho útil **`268 px`**); bahías de equipo `x=624..876` (`252 px`).
  - Convención verificada en `fallout2-ce`: **`font1.fnt` (`101`, 9 px / 18 px 2×)** para todo el contenido CRT de inventario, saqueo y diálogo (`inventoryRenderSummary`, `game_dialog.cc`); **`font3.fnt` (`103`, 16 px 1×)** solo para botones y encabezados de menú (`options.cc`, ventana de cantidad).
- **Mover archivos de Godot:** nunca mover `.tscn`/`.gd`/`.png` con referencias `uid://` desde fuera del editor sin actualizar los `res://` afectados.

## 3. Pipeline de assets (Blender 3.6.0 y FRM)
- **Prerenderizado de vehículos/props 3D (Blender MCP):**
  - Cámara `ORTHO`, elevación `35.264°` (pitch `54.736°`).
  - `256×256` RGBA transparente, `filter_size = 0.01`, **sin** nodo `Pixelate` y **sin** `Freestyle`.
  - Iluminación *Interplay 1998*: `Sun` cálido desde arriba-izquierda (`4.4`), `Fill` bajo (`3.2`), `World` (`0.28`), `Filmic / High Contrast`.
  - Siempre verificar visualmente las direcciones izquierda/derecha (`dir_00` y `dir_16`) **abriendo los PNGs reales** antes de mapear columnas en Godot.
- **Conversión de `.FRM / .FR0–.FR5`:** usar `tools/frm_to_godot.py`.
  - Paleta VGA 6-bit detectada con `np.percentile(raw[:224], 98) <= 63` (no `raw.max()`).
  - En locomoción (`AB, AS, DB..MB`) cancelar la deriva lineal `ax/ay`.
  - Al alinear armas nuevas con `idle`, usar el **centroide de píxeles azules del traje Vault** (`0.0 px` de error).
- **Códigos verificados de `HMJMPS*` (SMG 10mm):** `IA = reload`, `IC = draw`, `IJ = single`, `IK = burst`.

## 4. Versionado (SemVer)
Formato: **`vMAJOR.MINOR.PATCH`** (con sufijo opcional `-vs` para el Vertical Slice).
- **`MAJOR`**: cambio completo de arquitectura, motor o lanzamiento final.
- **`MINOR`**: nueva mecánica, arma, vehículo, mapa o hito del Vertical Slice (ej. `v0.5.0` → `v0.6.0`).
- **`PATCH`**: corrección de bugs, alineación de sprites, balanceo o ajustes visuales (ej. `v0.5.0` → `v0.5.1`).

### Regla obligatoria al cerrar un bloque de cambios
1. Actualizar `CHANGELOG.md` bajo la versión correspondiente (o en `[Unreleased]`).
2. Actualizar el estado de las tareas en `ROADMAP.md` si se completó o desbloqueó un hito.
3. No dejar archivos temporales (`*.tmp`, carpetas de prueba en `Downloads/`) sin avisar al usuario.
4. No modificar `data/character_vault1/` sin conservar compatibilidad con `character.gd`.

## 5. Documentación de referencia
- `README.md` — resumen general y controles.
- `ARCHITECTURE_PROPOSAL.md` — refactor de carpetas y backend propuesto.
- `ROADMAP.md` — plan hacia el Vertical Slice.
- `CHANGELOG.md` — registro de versiones.
- `GUIA_TECNICA_PIPELINE_2026-12-28.md` — parámetros exactos de Blender, Highwayman, FRM y SMG.
- **Referencia oficial del motor original:** https://github.com/alexbatalov/fallout2-ce (`fallout2-ce` — fórmulas de combate, críticos, `AP`, SFX y animaciones de Fallout 2).

