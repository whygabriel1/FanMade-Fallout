#!/usr/bin/env python3
"""
Ensamblador exacto de paredes Fallout 2 (.FRM) a sprites completos PNG para Godot 4.

Usa la fórmula exacta de alexbatalov/fallout2-ce:
  - object.cc (L2347-2348): left = tx - w // 2 + sx,  top = ty - h + 1 + sy
  - tile.cc   (L94-109):    dir 2 (SE '\\'): (+16, +12) por tira 16px
                            dir 1+0 (NE '/'): (+32, 0) y (+16, -12) alternados (hex = +48, -12)
"""
from __future__ import annotations

import struct
from pathlib import Path
from typing import List, Tuple

import numpy as np
from PIL import Image

DEFAULT_FRM_ROOT = Path(
    r"C:\Users\Soporte.ti\Downloads\Jesús Zabala\FPROYECT\Titanium FRM Browser 1.3 (en)\titanium_frm_browser_1.3_en"
)
DEFAULT_OUT_DIR = Path(
    r"C:\Users\Soporte.ti\Downloads\Jesús Zabala\FPROYECT\Godot_v4.6.2-stable_win64.exe\21-08-25\21-08-25\data\enviroment\vertical_slice_pack\walls_stitched"
)


def load_palette(pal_path: Path) -> np.ndarray:
    raw = np.frombuffer(pal_path.read_bytes()[:768], dtype=np.uint8).reshape(256, 3)
    if np.percentile(raw[:224], 98) <= 63:
        raw = np.clip((raw.astype(np.uint16) * 255) // 63, 0, 255).astype(np.uint8)
    rgba = np.zeros((256, 4), dtype=np.uint8)
    rgba[:, :3] = raw
    rgba[:, 3] = 255
    rgba[0, 3] = 0
    return rgba


def load_wall_frm(walls_dir: Path, name: str, pal: np.ndarray) -> Tuple[Image.Image, int, int, int, int]:
    candidates = [walls_dir / f"{name}.FRM", walls_dir / f"{name}.frm"]
    path = next((p for p in candidates if p.exists()), None)
    if path is None:
        # Case-insensitive fallback
        lower = name.lower()
        for p in walls_dir.iterdir():
            if p.stem.lower() == lower and p.suffix.lower() == ".frm":
                path = p
                break
    if path is None:
        raise FileNotFoundError(f"No se encontró {name}.FRM en {walls_dir}")
    d = path.read_bytes()
    sx = struct.unpack(">6h", d[10:22])[0]
    sy = struct.unpack(">6h", d[22:34])[0]
    off0 = struct.unpack(">I", d[34:38])[0]
    f0 = 62 + off0
    w, h = struct.unpack(">HH", d[f0 : f0 + 4])
    px = np.frombuffer(d[f0 + 12 : f0 + 12 + w * h], dtype=np.uint8).reshape(h, w)
    return Image.fromarray(pal[px], "RGBA"), w, h, sx, sy


def stitch_pieces(
    walls_dir: Path,
    pal: np.ndarray,
    steps: List[Tuple[str, int, int]],
    pad: int = 2,
) -> Image.Image:
    """Ensambla [(nombre_frm, tx, ty), ...] usando los shifts reales del FRM y recorta el bbox."""
    placed = []
    min_x, min_y = 10**9, 10**9
    max_x, max_y = -10**9, -10**9
    for name, tx, ty in steps:
        im, w, h, sx, sy = load_wall_frm(walls_dir, name, pal)
        left = tx - (w // 2) + sx
        top = ty - h + 1 + sy
        placed.append((im, left, top))
        min_x = min(min_x, left)
        min_y = min(min_y, top)
        max_x = max(max_x, left + w)
        max_y = max(max_y, top + h)
    cw = max_x - min_x + pad * 2
    ch = max_y - min_y + pad * 2
    canvas = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    for im, left, top in placed:
        canvas.alpha_composite(im, (left - min_x + pad, top - min_y + pad))
    return canvas


def main() -> None:
    walls_dir = DEFAULT_FRM_ROOT / "art" / "walls"
    pal = load_palette(DEFAULT_FRM_ROOT / "default.pal")
    out_bar = DEFAULT_OUT_DIR / "bar"
    out_bar.mkdir(parents=True, exist_ok=True)

    # 1) BAR recto NW->SE (\)
    se_steps = []
    tx, ty = 0, 0
    for nm in ["BAR001", "BAR002", "BAR003", "BAR004", "BAR003", "BAR004"]:
        se_steps.append((nm, tx, ty))
        tx += 16
        ty += 12
    stitch_pieces(walls_dir, pal, se_steps).save(out_bar / "bar_straight_se.png")

    # 2) BAR recto SW->NE (/)
    ne_steps = []
    tx, ty = 0, 0
    for nm, dx, dy in [
        ("BAR006", 32, 0),
        ("BAR007", 16, -12),
        ("BAR008", 32, 0),
        ("BAR009", 16, -12),
        ("BAR008", 32, 0),
        ("BAR009", 16, -12),
        ("BAR010", 0, 0),
    ]:
        ne_steps.append((nm, tx, ty))
        tx += dx
        ty += dy
    stitch_pieces(walls_dir, pal, ne_steps).save(out_bar / "bar_straight_ne.png")

    # 3) BAR en L perfecta (BAR012..BAR016 -> BAR017..BAR019)
    l_steps = [
        ("BAR012", 0, 0),
        ("BAR013", 16, -12),
        ("BAR014", 48, -12),
        ("BAR015", 64, -24),
        ("BAR016", 96, -24),
        ("BAR017", 128, 0),
        ("BAR018", 144, 12),
        ("BAR019", 160, 24),
    ]
    stitch_pieces(walls_dir, pal, l_steps).save(out_bar / "bar_corner_l.png")

    print(f"OK: piezas BAR guardadas en {out_bar}")

    # --- TEMPLE (Templo de las Pruebas) ---
    out_temple = DEFAULT_OUT_DIR / "temple"
    out_temple.mkdir(parents=True, exist_ok=True)

    t_ne_steps = []
    tx, ty = 0, 0
    for i in range(1, 9):
        t_ne_steps.append((f"temple{i:02d}", tx, ty))
        if i % 2 == 1:
            tx += 16
            ty -= 12
        else:
            tx += 32
    stitch_pieces(walls_dir, pal, t_ne_steps).save(out_temple / "temple_straight_ne.png")

    t_se_steps = []
    tx, ty = 0, 0
    for i in range(9, 17):
        t_se_steps.append((f"temple{i:02d}", tx, ty))
        tx += 16
        ty += 12
    stitch_pieces(walls_dir, pal, t_se_steps).save(out_temple / "temple_straight_se.png")

    print(f"OK: piezas TEMPLE guardadas en {out_temple}")


if __name__ == "__main__":
    main()
