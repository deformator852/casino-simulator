#!/usr/bin/env python3
"""Recolors a flat-colored .glb to the Casino Free palette.

Each material's base color is snapped to the nearest color of the pack's
palette texture (or set from an explicit UV point), and roughness/metallic are
set to the pack's values, so third-party models match the casino style.

Usage: recolor_glb.py in.glb out.glb [MATERIAL=U,V ...]
"""
import json
import struct
import sys

from PIL import Image

PALETTE = "assets/Casino_Free_glb/Casino_Free_Assets_glb/Table_06_Textures_4.png"


def srgb_to_linear(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def linear_to_srgb(c):
    return c * 12.92 if c <= 0.0031308 else 1.055 * c ** (1 / 2.4) - 0.055


def palette_colors(img):
    """sRGB colors on a grid over the palette (right white strip excluded)."""
    w, h = img.size
    cols = []
    for v in range(52, 100):
        for u in range(0, 95):
            cols.append(img.getpixel((u * w // 100, v * h // 100))[:3])
    return cols


def nearest(rgb, cols):
    # Weighted RGB distance; good enough for flat cartoon colors.
    def d(c):
        dr, dg, db = rgb[0] - c[0], rgb[1] - c[1], rgb[2] - c[2]
        return 2 * dr * dr + 4 * dg * dg + 3 * db * db
    return min(cols, key=d)


def main():
    src, dst = sys.argv[1], sys.argv[2]
    img = Image.open(PALETTE).convert("RGB")
    overrides = {}
    for arg in sys.argv[3:]:
        name, uv = arg.split("=")
        u, v = (float(x) for x in uv.split(","))
        overrides[name] = img.getpixel((int(u * (img.width - 1)), int(v * (img.height - 1))))
    cols = palette_colors(img)

    data = open(src, "rb").read()
    json_len = struct.unpack("<I", data[12:16])[0]
    gltf = json.loads(data[20:20 + json_len])
    rest = data[20 + json_len:]

    for m in gltf.get("materials", []):
        pbr = m.setdefault("pbrMetallicRoughness", {})
        r, g, b, a = pbr.get("baseColorFactor", [1, 1, 1, 1])
        srgb = tuple(round(linear_to_srgb(c) * 255) for c in (r, g, b))
        new = overrides.get(m.get("name")) or nearest(srgb, cols)
        pbr["baseColorFactor"] = [srgb_to_linear(c / 255) for c in new] + [a]
        pbr["metallicFactor"] = 0.0
        pbr["roughnessFactor"] = 0.75
        print(f"{m.get('name')}: #{bytes(srgb).hex()} -> #{bytes(new).hex()}")

    out = json.dumps(gltf, separators=(",", ":")).encode()
    out += b" " * (-len(out) % 4)
    body = struct.pack("<II", len(out), 0x4E4F534A) + out + rest
    with open(dst, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 12 + len(body)) + body)


if __name__ == "__main__":
    main()
