# Conversor Automático Fallout `.FRM` / `.FR0`–`.FR5` → Godot 4

Este script elimina el cuello de botella de convertir y alinear sprites a mano desde Titanium FRM Browser.

## Qué hace
- Lee **todos los archivos `.FRM` y `.FR0`–`.FR5`** de cualquier carpeta de `critters/`.
- Aplica la paleta oficial **`default.pal`** con corrección de brillo/gamma (`--gamma 0.60`) para igualar el color del Vault Suit que ya usas en el proyecto.
- Usa los **offsets nativos internos del formato FRM** (`shift_x/y` y `off_x/y` por frame) para alinear todos los frames al **pivote exacto de tu juego** (`128×128 RGBA`, centro `X = 64`, pies `Y = 127`).
- Nombra cada frame automáticamente con la convención de tu proyecto: `up_right_1.png`, `right_1.png`, `down_right_1.png`, `down_left_1.png`, `left_1.png`, `up_left_1.png`...
- Genera `manifest.json` con el nombre de carpeta, `fps` original y cantidad de frames por dirección.

## Cómo convertir **cualquier otro personaje / armadura** en 1 comando

```powershell
python "tools\frm_to_godot.py" `
  --input "C:\Users\Soporte.ti\Downloads\Jesús Zabala\FPROYECT\Titanium FRM Browser 1.3 (en)\titanium_frm_browser_1.3_en\critters\Leather" `
  --output "data\character_leather_auto" `
  --pal "C:\Users\Soporte.ti\Downloads\Jesús Zabala\FPROYECT\Titanium FRM Browser 1.3 (en)\titanium_frm_browser_1.3_en\default.pal"
```

### Opciones útiles
- `--filter HMJMPSAA HMJMPSAB HMJMPSHA` — convierte solo las animaciones que indiques.
- `--gamma 0.60` — ajusta el brillo si alguna paleta sale más clara u oscura (`1.0` = sin gamma).
- `--canvas 128 --anchor-x 64 --anchor-y 127` — cambia tamaño o pivote si algún enemigo/mutante es más grande (ej. `--canvas 192 --anchor-x 96 --anchor-y 191`).

