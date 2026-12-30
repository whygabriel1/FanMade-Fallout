# Roadmap — Camino al Vertical Slice (`v1.0.0-vs`)

Objetivo del **Vertical Slice**: una zona corta pero **completa y pulida** (5–10 minutos jugables) que demuestre la esencia de un *Fallout* isométrico moderno: explorar → hablar con un NPC → equipar/saquear → combatir contra enemigos reales → conducir el Highwayman → salir de la zona.

---

## ✅ Completado (`v0.1.0` – `v0.5.0`)
- [x] Atributos **S.P.E.C.I.A.L.** y stats derivados (`CharacterStats`).
- [x] Combate por dados melé/distancia + críticos + `CombatLog` + `FloatingLabel`.
- [x] Inventario, armaduras, consumibles (`Stimpak`), cofres y `LootTable` `.tres`.
- [x] Movimiento + correr (`Shift + WASD`) + truco N/S alternando diagonales.
- [x] **Pistola 10mm** y **SMG 10mm** (draw, single, ráfaga 10 balas en cono, reload, modo **`F`**, fogonazo y casquillos).
- [x] **Chryslus Highwayman `32×7`** jugable (entrada/salida `E`, dirección en parado, OBB rotativo, sombra y humo suave).
- [x] Conversor automático `tools/frm_to_godot.py` (6,427 PNGs del traje Vault listos).
- [x] Documentación base (`README.md`, `CHANGELOG.md`, `ARCHITECTURE_PROPOSAL.md`, `.agents/AGENTS.md`).

---

## ✅ `v0.6.0` Completado — Limpieza, Backend y Estabilidad
- [x] Eliminar residuo `game_scene.tscn5074973894.tmp` y limpiar `print("DEBUG...")` masivos (`character.gd` y `door_interact.gd`).
- [x] Añadir `.gdignore` a `data/character_vault_auto/` para acelerar Godot.
- [x] Reorganizar raíz en `docs/`, `notes/` y `scenes/{entities,interactables,world}/` conservando `uid://`.
- [x] Crear Autoloads **`EventBus`** y **`GameState`** registrados en `project.godot`.
- [x] Conectar `character.gd`, `highwayman.gd`, `door_interact.gd`, `AttackHUD` y `CombatLog` a `EventBus`/`GameState`.
- [x] Extraer módulos `PlayerAnimator` (`src/entities/player/player_animator.gd`) y `PlayerCombat` (`src/entities/player/player_combat.gd`).

---

## ✅ `v0.7.0` Completado — Enemigos Reales y Combate del Vertical Slice
- [x] Reemplazar el sprite rojo placeholder de `Enemy` usando sprites convertidos con `frm_to_godot.py` (**Hormiga Gigante** `MAANTT*` → `data/enemy/giant_ant/`, 330 PNGs).
- [x] IA enemiga básica mejorada: patrulla → detección → persecución → golpe/mordisco + animaciones `hit`.
- [x] Cadáver saqueable (*lootable corpse*) al morir un enemigo reutilizando `LootWindow` (persistente en el suelo estilo Fallout).
- [x] Mostrar indicador visual del modo de fuego (`SINGLE` / `BURST 10`) dentro de `AttackHUD`.
- [x] Balanceo con estadísticas oficiales de **Fallout 2** (`.pro` / wiki): `Hormiga Gigante` (6 HP), `Rata Gigante` (6 HP), `Raider` melé/pistola con `Leather Armor` (35 HP, AC 15, DT 2, DR 25%, pistola 10mm `5–12`).

---

## ✅ `v0.8.0` Completado — NPCs, Diálogo y Mini-Quest
- [x] Sistema de diálogo sencillo estilo Fallout (`DialoguePanel` + `NPC` en `src/systems/dialogue/` y `src/entities/npc/`).
- [x] 1 NPC (**Doc Morales**, `scenes/entities/npc_doctor.tscn`) con mini-misión *"Despeja la zona"* (hablar → eliminar 2 enemigos → recibir `50 Caps + 2 Stimpaks`).
- [x] Objetivo activo discreto en HUD (`QuestHUD` conectado a `EventBus.quest_updated`).

---

## 🚗 `v0.9.0`: Zona Jugable, Audio y Highwayman Integrado
- [ ] Escena `vertical_slice.tscn` con composición cuidada (suelo texturizado, muro/portón, puesto de Raiders, cofre, NPC y espacio real para conducir el Highwayman).
- [ ] Ajustar `run/main_scene` en `project.godot` a la pantalla de inicio o al Vertical Slice.
- [x] SFX básicos: **15 `.ACM` originales de Fallout 2** convertidos a `.WAV` (`data/audio/sfx/`) y conectados vía **`AudioManager`** (clics UI, pistola, SMG, recarga sincronizada al 80%, cofre, puerta, arranque del Highwayman, ataques y muertes) + loop V8 procedural.
- [ ] **Deuda técnica de audio:** reemplazar `v8_engine_loop.wav` procedural por un sample V8 real de los 50 (libre de derechos) y pulir el último detalle/blip de audio pendiente.
- [x] **Inventario moderno HD:** `invbox_modern_hd.png` (Blender 3D) montado en `InventoryWindowHD` con filtros, íconos reales de `art/inven/`, vista previa del Morador, equipo y detalles CRT.
- [x] **LootWindow moderno HD:** `lootbox_modern_hd.png` (Blender 3D + Bayer 1998) montado en `data/loot_window.gd` con `MORADOR`, `SAQUEO`, `<< TODO`, íconos y fuentes reales.
- [ ] **Deuda de arte UI / HUD:** extraer retrato de **Doc Morales** (`art/heads/`) y pulir `AttackHUD`.
- [x] **Targeted Shots (`V`):** cámara lenta en tiempo real (`Engine.time_scale = 0.12`) con `TargetedShotPanel` (`src/ui/combat/targeted_shot_panel.gd`), penalizaciones/bonos de crítico exactos de `fallout2-ce` (Ojos `-60/+60`, Cabeza `-40/+40`, Brazos/Ingle `-30/+30`, Piernas `-20/+20`, Torso `0`), estados tácticos en `enemy.gd` (`blinded`, `stunned`, `crippled_leg`, `crippled_arm`, `knocked_down`) y costo extra (`+35%` cooldown, `+15 STA`).
- [x] **Creación de personaje (`S.P.E.C.I.A.L.` + 3 Tag Skills):** pantalla auténtica sobre `EDTRCRTE.FRM` (`src/ui/character_creation/character_creation_screen.gd`) con 5 puntos base (`1..10`, total 40), 3 Tag Skills (`+20%`), 4 perfiles rápidos, descripciones en pergamino y conexión directa a `CharacterStats` (al iniciar o con **`C`**).
- [ ] **Iluminación y sombras estilo Fallout 2:** `CanvasModulate` + luces suaves `PointLight2D` y sombras de contacto en personajes/objetos.
- [ ] Sistema de guardado/carga mínimo (posición, HP, inventario, estado de quest, posición del Highwayman).
- [ ] Verificación de `OBB_Isometric` del Highwayman contra esquinas y portón (`debug_show_obb`).

---

## 🎯 `v1.0.0-vs`: Vertical Slice Terminado
- [ ] Menú principal minimalista (*Jugar / Continuar / Salir*).
- [ ] Flujo completo de principio a fin sin errores en consola ni *softlocks*.
- [ ] Compilación de prueba (`Export Windows .exe`) verificada.
- [ ] *Playtest* completo de 5–10 minutos y ajustes finales de balanceo.

---

## 🔮 Post-Vertical Slice (Ideas futuras)
- Más armas (Rifle, Escopeta, Cuchillo) aprovechando `data/character_vault_auto/`.
- Más armaduras (`Leather`, `Combat`, `Power Armor`) con el mismo pipeline `frm_to_godot.py`.
- Mapa mundial (*World Map*) / transición entre zonas conduciendo el Highwayman.
- Sistema de comercio con *Caps* y efectos de estado (radiación, veneno, sangrado).

