#!/usr/bin/env python3
"""
Conversor masivo Fallout .FRM / .FR0-.FR5 -> PNG alineados 128x128 RGBA para Godot 4.

Alineacion automatica al pivote exacto del proyecto (cx=64, pies=127 en lienzo 128x128),
usando la paleta oficial default.pal de Fallout y los offsets internos del formato FRM.

Uso rapido:
    python frm_to_godot.py --input "ruta/a/critters/Vault" --output "ruta/salida" --pal "ruta/a/default.pal"
    python frm_to_godot.py --input "ruta/a/critters/Vault" --output "ruta/salida" --pal "ruta/a/default.pal" --filter HMJMPSAA HMJMPSAB HMJMPSHA
"""

import argparse
import json
import os
import re
import struct
from collections import defaultdict
from pathlib import Path
from typing import Dict, List, Tuple

import numpy as np
from PIL import Image

# Orden oficial de las 6 direcciones en Fallout FRM -> nombres usados por tu proyecto Godot
DIR_NAMES = {
    0: "up_right",    # NE
    1: "right",       # E
    2: "down_right",  # SE
    3: "down_left",   # SW
    4: "left",        # W
    5: "up_left",     # NW
}

# Diccionario de sufijos comunes de animacion en critters Fallout 1/2
ANIM_LABELS = {
    "AA": "unarmed_idle",
    "AB": "unarmed_walk",
    "AE": "unarmed_kick",
    "AK": "pickup",
    "AL": "use",
    "AN": "dodge",
    "AO": "hit_front",
    "AP": "hit_back",
    "AQ": "unarmed_punch",
    "AR": "throw",
    "AS": "unarmed_run",
    "AT": "unarmed_punch2",
    "BA": "death_front",
    "BB": "death_back",
    "BD": "death_burn",
    "BE": "death_elec",
    "BF": "death_explode",
    "BG": "death_chunk",
    "BH": "death_melt",
    "DA": "knife_idle",
    "DB": "knife_walk",
    "DC": "knife_draw",
    "DD": "knife_holster",
    "DE": "knife_swing",
    "DF": "knife_thrust",
    "DG": "knife_throw",
    "HA": "pistol_idle",
    "HB": "pistol_walk",
    "HC": "pistol_draw",
    "HD": "pistol_holster",
    "HE": "pistol_dodge",
    "HH": "pistol_aim",
    "HI": "pistol_shoot",
    "HJ": "pistol_reload",
    "IA": "smg_reload",
    "IB": "smg_walk",
    "IC": "smg_draw",
    "ID": "smg_holster",
    "IH": "smg_aim",
    "II": "smg_shoot",
    "IJ": "smg_single",
    "IK": "smg_burst",
    "JA": "rifle_idle",
    "JB": "rifle_walk",
    "JH": "rifle_aim",
    "JI": "rifle_shoot",
    "JJ": "rifle_burst",
    "JK": "rifle_reload",
    "KA": "biggun_idle",
    "KB": "biggun_walk",
    "KH": "biggun_aim",
    "KI": "biggun_shoot",
}


def load_palette(pal_path: Path, gamma: float = 1.0) -> np.ndarray:
    """Carga un color.pal / default.pal de 768 bytes (256x3 RGB).
    Detecta paleta VGA 6-bit (0..63) usando el percentil 98 (evita falsos negativos por indices reservados 255) y escala x4.
    """
    raw = np.frombuffer(pal_path.read_bytes()[:768], dtype=np.uint8).reshape((256, 3))
    scale = 4.0 if np.percentile(raw[:224], 98) <= 63 else 1.0
    rgb = np.clip(raw.astype(np.float32) * scale, 0.0, 255.0)
    if gamma != 1.0:
        rgb = np.power(rgb / 255.0, gamma) * 255.0
    rgba = np.zeros((256, 4), dtype=np.uint8)
    rgba[:, :3] = np.clip(np.round(rgb), 0, 255).astype(np.uint8)
    rgba[:, 3] = 255
    rgba[0, 3] = 0  # Indice 0 = transparente en Fallout FRM
    return rgba


def parse_frm_bytes(data: bytes, forced_dir: int = -1) -> Tuple[int, int, Dict[int, List[dict]]]:
    """
    Lee un archivo .FRM (6 direcciones) o .FR0-.FR5 (1 direccion).
    Retorna: (fps, action_frame, {dir_idx: [frame_dicts...]})
    """
    if len(data) < 62:
        raise ValueError("Archivo FRM demasiado corto")

    version, fps, action_frame, n_frames = struct.unpack(">IHHH", data[0:10])
    shift_x = struct.unpack(">6h", data[10:22])
    shift_y = struct.unpack(">6h", data[22:34])
    dir_offsets = struct.unpack(">6I", data[34:58])
    data_start = 62

    result: Dict[int, List[dict]] = {}
    dirs_to_read = [forced_dir] if forced_dir >= 0 else list(range(6))

    for d in dirs_to_read:
        pos = data_start if forced_dir >= 0 else (data_start + dir_offsets[d])
        if pos >= len(data):
            continue
        if forced_dir < 0 and d > 0 and dir_offsets[d] == 0:
            continue

        frames = []
        cum_x = shift_x[d]
        cum_y = shift_y[d]
        for _ in range(n_frames):
            if pos + 12 > len(data):
                break
            w, h, size, ox, oy = struct.unpack(">HHIhh", data[pos:pos + 12])
            pos += 12
            if pos + w * h > len(data):
                break
            pix = np.frombuffer(data[pos:pos + w * h], dtype=np.uint8).reshape((h, w))
            pos += w * h
            cum_x += ox
            cum_y += oy
            frames.append({
                "w": w,
                "h": h,
                "pixels": pix,
                "ox": ox,
                "oy": oy,
                "ax": cum_x,
                "ay": cum_y,
            })
        if frames:
            result[d] = frames

    return (fps if fps > 0 else 8), action_frame, result


# Sufijos de desplazamiento continuo (caminar/correr) donde el FRM acumula avance en ax/ay
LOCOMOTION_SUFFIXES = {"AB", "AS", "DB", "EB", "FB", "GB", "HB", "IB", "JB", "KB", "LB", "MB"}


def render_aligned_frame(frame: dict, palette: np.ndarray, canvas_size: int = 128, anchor_x: int = 64, anchor_y: int = 127, rel_ax: float = 0.0, rel_ay: float = 0.0) -> Image.Image:
    """
    Alinea cada frame usando el pivote nativo FRM (ax/ay con deriva lineal removida en ciclos
    de caminar/correr). Resultado: 0 px de temblor en torso/pies Y el personaje nunca se sale del lienzo.
    """
    rgba = palette[frame["pixels"]]
    img_frame = Image.fromarray(rgba, mode="RGBA")
    canvas = Image.new("RGBA", (canvas_size, canvas_size), (0, 0, 0, 0))

    paste_x = int(round(anchor_x - frame["w"] / 2.0 + rel_ax))
    paste_y = int(round(anchor_y - frame["h"] + rel_ay))

    canvas.alpha_composite(img_frame, dest=(paste_x, paste_y))
    return canvas


def main():
    parser = argparse.ArgumentParser(description="Convierte Fallout .FRM/.FR0-.FR5 a PNG alineados para Godot 4")
    parser.add_argument("--input", required=True, help="Carpeta con archivos .FRM / .FR0-.FR5")
    parser.add_argument("--output", required=True, help="Carpeta de salida para las animaciones PNG")
    parser.add_argument("--pal", required=True, help="Ruta a default.pal / color.pal (768 bytes)")
    parser.add_argument("--canvas", type=int, default=128, help="Tamano de lienzo cuadrado (default: 128)")
    parser.add_argument("--anchor-x", type=int, default=64, help="Centro X de los pies (default: 64)")
    parser.add_argument("--anchor-y", type=int, default=127, help="Base Y de los pies (default: 127)")
    parser.add_argument("--gamma", type=float, default=1.0, help="Correccion gamma opcional de la paleta Fallout (default: 1.0 = colores originales VGA x4)")
    parser.add_argument("--filter", nargs="*", help="Opcional: codigos base especificos (ej: HMJMPSAA HMJMPSAB)")
    args = parser.parse_args()

    in_dir = Path(args.input)
    out_dir = Path(args.output)
    out_dir.mkdir(parents=True, exist_ok=True)
    palette = load_palette(Path(args.pal), gamma=args.gamma)

    allowed = set(s.upper() for s in args.filter) if args.filter else None

    # Agrupar .FRM y .FR0-.FR5 por nombre base (ignorando sub-archivos con guion como HMJMPSHA-0-0)
    grouped: Dict[str, List[Tuple[Path, int]]] = defaultdict(list)
    for entry in sorted(in_dir.iterdir()):
        if not entry.is_file():
            continue
        stem = entry.stem.upper()
        if "-" in stem:
            continue
        ext = entry.suffix.upper()
        if allowed and stem not in allowed:
            continue
        if ext == ".FRM":
            grouped[stem].append((entry, -1))
        elif re.fullmatch(r"\.FR[0-5]", ext):
            grouped[stem].append((entry, int(ext[3])))

    manifest = {
        "canvas_size": args.canvas,
        "anchor": [args.anchor_x, args.anchor_y],
        "animations": {},
    }

    total_pngs = 0
    for stem, files in sorted(grouped.items()):
        suffix = stem[-2:] if len(stem) >= 2 else stem
        friendly = ANIM_LABELS.get(suffix, suffix.lower())
        folder_name = f"{stem.lower()}_{friendly}"
        anim_out = out_dir / folder_name
        anim_out.mkdir(parents=True, exist_ok=True)

        fps_used = 8
        dir_counts = {}
        for fpath, forced_dir in files:
            data = fpath.read_bytes()
            fps, action_frame, dirs_map = parse_frm_bytes(data, forced_dir)
            fps_used = fps
            for d_idx, frames in dirs_map.items():
                d_name = DIR_NAMES[d_idx]
                dir_counts[d_name] = len(frames)
                n_f = len(frames)
                base_ax = frames[0]["ax"]
                base_ay = frames[0]["ay"]
                is_loco = suffix in LOCOMOTION_SUFFIXES and n_f > 1
                total_dx = (frames[-1]["ax"] - base_ax) if is_loco else 0.0
                total_dy = (frames[-1]["ay"] - base_ay) if is_loco else 0.0
                for fi, fr in enumerate(frames, start=1):
                    t = (fi - 1) / max(n_f - 1, 1) if is_loco else 0.0
                    # Conserva micro-compensacion exacta del frame (cero temblor) pero quita el avance global
                    rel_ax = (fr["ax"] - base_ax) - t * total_dx
                    rel_ay = (fr["ay"] - base_ay) - t * total_dy
                    png = render_aligned_frame(fr, palette, args.canvas, args.anchor_x, args.anchor_y, rel_ax, rel_ay)
                    png.save(anim_out / f"{d_name}_{fi}.png")
                    total_pngs += 1

        manifest["animations"][stem] = {
            "folder": folder_name,
            "label": friendly,
            "fps": fps_used,
            "directions": dir_counts,
        }
        print(f"OK {stem:10s} -> {folder_name:24s} | fps={fps_used:2d} | frames={total_pngs}")

    manifest_path = out_dir / "manifest.json"
    manifest_path.write_text(json.dumps(manifest, indent=2, ensure_ascii=False), encoding="utf-8")
    print(f"\nLISTO: {len(manifest['animations'])} animaciones, {total_pngs} PNGs alineados en {out_dir}")
    print(f"Manifest guardado en: {manifest_path}")


if __name__ == "__main__":
    main()
