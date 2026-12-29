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

## 🔄 Fase Actual — `v0.6.0`: Limpieza, Backend y Estabilidad
- [x] Eliminar residuo `game_scene.tscn5074973894.tmp` y limpiar `print("DEBUG...")` masivos (`character.gd` y `door_interact.gd`).
- [x] Añadir `.gdignore` a `data/character_vault_auto/` para acelerar Godot.
- [ ] Migrar carpetas según `ARCHITECTURE_PROPOSAL.md` (desde el FileSystem de Godot).
- [x] Crear Autoloads **`EventBus`** y **`GameState`** registrados en `project.godot`.
- [x] Conectar `character.gd`, `highwayman.gd` y `door_interact.gd` a `EventBus`/`GameState`.
- [ ] Dividir `character.gd` en `player.gd` + `player_animator.gd` + `player_combat.gd`.
- [ ] Corregir `z_index` de `door_1` al abrir/cerrar para que no se dibuje sobre paredes/jugador.

---

## ⚔️ `v0.7.0`: Enemigos Reales y Combate del Vertical Slice
- [ ] Reemplazar el sprite rojo placeholder de `Enemy` usando sprites convertidos con `frm_to_godot.py` (ej. *Raider / Leather Armor* + muerte `BA/BB`).
- [ ] IA enemiga básica: patrulla → detección → cobertura/avance → disparo ranged o melé.
- [ ] Cadáver saqueable (*lootable corpse*) al morir un enemigo reutilizando `LootWindow`.
- [x] Mostrar indicador visual del modo de fuego (`SINGLE` / `BURST 10`) dentro de `AttackHUD`.
- [ ] Balanceo de daño/precisión entre Puños, Cuchillo, Pistola 10mm y SMG 10mm.

---

## 🗣️ `v0.8.0`: NPCs, Diálogo y Mini-Quest
- [ ] Sistema de diálogo sencillo basado en `Resource` / JSON (nombre, retrato, líneas, opciones y checks básicos de `S.P.E.C.I.A.L.`).
- [ ] 1 NPC con una mini-misión de 2–3 pasos (ej. *recuperar un repuesto/célula para encender el Highwayman o despejar el puesto de Raiders*).
- [ ] Objetivo activo discreto en HUD.

---

## 🚗 `v0.9.0`: Zona Jugable, Audio y Highwayman Integrado
- [ ] Escena `vertical_slice.tscn` con composición cuidada (suelo texturizado, muro/portón, puesto de Raiders, cofre, NPC y espacio real para conducir el Highwayman).
- [ ] Ajustar `run/main_scene` en `project.godot` a la pantalla de inicio o al Vertical Slice.
- [ ] SFX básicos: pasos, pistola, ráfaga SMG, recarga, cofre, puerta, arranque y motor del Highwayman, impacto/muerte.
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

