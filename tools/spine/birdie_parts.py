#!/usr/bin/env python3
"""Cut the generated Birdie parts sheet into Spine images (shared code: spine_style.py).

Fairy-tale storybook look (matches the approved Golem v2): painted dusty-blue
feathers, cream chest, mustard scarf, with the house messy white outline.
The feather dart and seed bomb are projectile sprites for the game.

Run from the repo root:  python3 tools/spine/birdie_parts.py
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
import spine_style as st  # noqa: E402

ART = st.ROOT / "art/spine/birdie"
SHEET = ART / "source/parts_sheet.png"
OUT = ART / "images"
SCALE = 2.0          # Birdie ends up ~0.7x Doppler's height (small, as in the game)
PAD = 18
SEED = 23

ROWS = [
    ["head", "body", "tail", "scarf"],
    ["upper_wing", "wing_tip", "thigh", "shin"],
    ["foot", "feather", "bomb"],
]
COLOURS = st.body_keep(darken=0.95, contrast=1.05, sat=1.0)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    rng = np.random.default_rng(SEED)
    rgba = st.load_sheet(SHEET)
    parts = st.merge_fragments(st.cut_components(rgba, merge_px=3, min_area=10), min_big=1500, attach_px=60)
    named = st.assign_names(parts, ROWS)
    meta = {}
    for name, p in named.items():
        arr = st.crop_part(rgba, p, SCALE, PAD, despill_green=True)
        st.save(st.stylise(arr, rng, COLOURS), OUT / f"{name}.png")
        meta[name] = {"width": arr.shape[1], "height": arr.shape[0], "sheet_bbox": [int(v) for v in p["bbox"]]}
    (ART / "source/parts_meta.json").write_text(json.dumps(meta, indent=2))
    st.contact_sheet(OUT, [n for row in ROWS for n in row], ART / "source/contact_sheet.png")
    print(json.dumps({k: (v["width"], v["height"]) for k, v in meta.items()}))


if __name__ == "__main__":
    main()
