#!/usr/bin/env python3
"""Cut the generated X parts sheet into Spine images (shared code: spine_style.py).

Fairy-tale storybook look (matches the approved Golem / Birdie): a wiry
brick-red horned imp with a tattered maroon cape, with the house messy white
outline. The mist cloud (Mist Form) and the flame ring (Rage aura) are effect
sprites: the flame gets no outline.

Run from the repo root:  python3 tools/spine/x_parts.py
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
import spine_style as st  # noqa: E402

ART = st.ROOT / "art/spine/x"
SHEET = ART / "source/parts_sheet.png"
OUT = ART / "images"
SCALE = 2.2
PAD = 18
SEED = 31

ROWS = [
    ["head", "torso", "pelvis", "cape"],
    ["upper_arm", "forearm", "fist", "thigh"],
    ["shin", "foot", "mist", "flame"],
]
COLOURS = st.body_keep(darken=0.95, contrast=1.04, sat=1.0)
FX = st.body_keep(darken=1.0, contrast=1.0, sat=1.0)


def waist_only(arr: np.ndarray, keep: float = 0.5, fade: int = 40) -> np.ndarray:
    """The generated pelvis is full shorts; keep the waistband + hips so the thigh
    pieces (trouser legs) can swing freely, with a soft fade at the cut."""
    out = arr.copy()
    ys = np.nonzero(out[..., 3].max(axis=1) > 0.5)[0]
    cut = int(ys.min() + (ys.max() - ys.min()) * keep)
    ramp = np.clip((cut - np.arange(out.shape[0])) / fade, 0, 1)
    out[..., 3] *= ramp[:, None]
    return out[: cut + 4]


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    rng = np.random.default_rng(SEED)
    rgba = st.load_sheet(SHEET)
    parts = st.merge_fragments(st.cut_components(rgba, merge_px=3, min_area=10), min_big=1500, attach_px=70)
    named = st.assign_names(parts, ROWS)
    meta = {}
    for name, p in named.items():
        arr = st.crop_part(rgba, p, SCALE, PAD, despill_green=True, despill_all=name in ("mist", "flame"))
        if name == "mist":
            # The model painted some wisps olive: pull green down to blue so they turn crimson/violet.
            arr[..., 1] = np.minimum(arr[..., 1], arr[..., 2] * 0.85)
        styled = st.stylise(arr, rng, FX, outline=False) if name == "flame" else st.stylise(arr, rng, COLOURS)
        if name == "pelvis":
            styled = waist_only(styled)      # trim after outlining so the cut fades instead of getting a line
        st.save(styled, OUT / f"{name}.png")
        meta[name] = {"width": arr.shape[1], "height": arr.shape[0], "sheet_bbox": [int(v) for v in p["bbox"]]}
    (ART / "source/parts_meta.json").write_text(json.dumps(meta, indent=2))
    st.contact_sheet(OUT, [n for row in ROWS for n in row], ART / "source/contact_sheet.png")
    print(json.dumps({k: (v["width"], v["height"]) for k, v in meta.items()}))


if __name__ == "__main__":
    main()
