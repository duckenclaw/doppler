#!/usr/bin/env python3
"""Cut the generated Doppler parts sheet into Spine images and apply the house style.

Pipeline (shared code in spine_style.py): chroma-key the green background ->
split connected components -> name them by grid position -> upscale ->
recolour the body to black/charcoal -> messy hand-drawn white outline -> PNGs.
Eyes are drawn procedurally (hot core + additive glow + closed/blink line).

Run from the repo root:  python3 tools/spine/doppler_parts.py
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, str(Path(__file__).parent))
import spine_style as st  # noqa: E402

ROOT = st.ROOT
ART = ROOT / "art/spine/doppler"
SHEET = ART / "source/parts_sheet.png"
OUT = ART / "images"
SCALE = 2            # upscale factor applied to every cut part
PAD = 18             # transparent padding (px, after scaling) for the outline
SEED = 7             # deterministic "messiness"

# Grid layout of the sheet (row-major, left to right), see the generation prompt.
ROWS = [
    ["head", "eye_src", "neck"],
    ["torso", "pelvis", "upper_arm", "forearm", "hand"],
    ["thigh", "shin", "foot"],
]

rng = np.random.default_rng(SEED)


def save(arr: np.ndarray, name: str) -> Path:
    return st.save(arr, OUT / f"{name}.png")


def make_eyes(diameter: int) -> None:
    """Hand-drawn glowing eye: core, additive glow, and a closed (blink) line."""
    s = diameter * 2 + 8
    core = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(core)
    cx = cy = s / 2
    r = diameter / 2
    pts = []
    for k in range(28):
        ang = k / 28 * np.pi * 2
        rr = r * (1 + 0.08 * rng.standard_normal())
        pts.append((cx + rr * np.cos(ang), cy + rr * 1.08 * np.sin(ang)))
    d.polygon(pts, fill=(255, 255, 255, 255))
    soft = core.filter(ImageFilter.GaussianBlur(r * 0.35))
    core = Image.alpha_composite(soft, core)
    core.save(OUT / "eye.png")

    g = diameter * 7
    yy, xx = np.mgrid[0:g, 0:g].astype(np.float32)
    rr = np.hypot(xx - g / 2, yy - g / 2) / (g / 2)
    # Soft halo: a low peak so the two eyes stay distinct when the glows overlap.
    glow = np.clip(0.5 * np.exp(-(rr ** 2) * 4.5) + 0.35 * np.exp(-(rr ** 2) * 22), 0, 1)
    arr = np.zeros((g, g, 4), np.float32)
    arr[..., 0], arr[..., 1], arr[..., 2] = 0.88, 0.94, 1.0
    arr[..., 3] = glow
    save(arr, "eye_glow")

    closed = Image.new("RGBA", (diameter * 2, diameter), (0, 0, 0, 0))
    d = ImageDraw.Draw(closed)
    wob = [(x, diameter / 2 + 1.2 * np.sin(x * 0.6) + rng.normal(0, 0.4)) for x in range(3, diameter * 2 - 3)]
    d.line(wob, fill=(255, 255, 255, 255), width=max(2, diameter // 6))
    closed.filter(ImageFilter.GaussianBlur(0.6)).save(OUT / "eye_closed.png")


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    rgba = st.load_sheet(SHEET)
    named = st.assign_names(st.cut_components(rgba), ROWS)

    meta = {}
    for name, p in named.items():
        if name == "eye_src":
            continue
        arr = st.crop_part(rgba, p, SCALE, PAD)
        save(st.stylise(arr, rng, st.body_black), name)
        meta[name] = {"width": arr.shape[1], "height": arr.shape[0],
                      "sheet_bbox": [int(v) for v in p["bbox"]]}

    head_w = meta["head"]["width"] - 2 * PAD
    make_eyes(max(14, int(head_w * 0.085)))
    for n in ("eye", "eye_glow", "eye_closed"):
        im = Image.open(OUT / f"{n}.png")
        meta[n] = {"width": im.width, "height": im.height}
    (ART / "source/parts_meta.json").write_text(json.dumps(meta, indent=2))
    st.contact_sheet(OUT, ["head", "eye", "eye_glow", "neck", "torso", "pelvis", "upper_arm",
                           "forearm", "hand", "thigh", "shin", "foot"], ART / "source/contact_sheet.png")
    print(json.dumps({k: (v["width"], v["height"]) for k, v in meta.items()}))


if __name__ == "__main__":
    main()
