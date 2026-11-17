#!/usr/bin/env python3
"""Cut the generated Golem parts sheet into Spine images (shared code: spine_style.py).

v2, fairy-tale look: mossy, flowery stone kept close to its painted colours,
with the same messy hand-drawn white outline. The dust puff stays soft (no
outline). Flying leaves/pebbles are folded into the dust piece. Parts are
upscaled more than Doppler's so the Golem is much bigger in the shared world.

Run from the repo root:  python3 tools/spine/golem_parts.py
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
import spine_style as st  # noqa: E402

ART = st.ROOT / "art/spine/golem"
SHEET = ART / "source/parts_sheet.png"
OUT = ART / "images"
SCALE = 3.2          # Doppler uses 2.0: the Golem ends up roughly 1.2x taller and 3x wider
PAD = 18
SEED = 11

ROWS = [
    ["head", "jaw", "chest", "belly"],
    ["pelvis", "shoulder", "upper_arm", "forearm"],
    ["fist", "thigh", "shin", "foot"],
    ["ball", "dust"],
]
STONE = st.body_keep(darken=0.93, contrast=1.06, sat=1.0)
DUST = st.body_keep(darken=0.97, contrast=0.95, sat=0.9)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    rng = np.random.default_rng(SEED)
    rgba = st.load_sheet(SHEET)
    parts = st.merge_fragments(st.cut_components(rgba, merge_px=3, min_area=10), min_big=3000, attach_px=90)
    named = st.assign_names(parts, ROWS)
    meta = {}
    for name, p in named.items():
        arr = st.crop_part(rgba, p, SCALE, PAD, despill_green=True)
        if name == "dust":
            styled = st.stylise(arr, rng, DUST, outline=False)
        else:
            styled = st.stylise(arr, rng, STONE)
        st.save(styled, OUT / f"{name}.png")
        meta[name] = {"width": arr.shape[1], "height": arr.shape[0], "sheet_bbox": [int(v) for v in p["bbox"]]}
    (ART / "source/parts_meta.json").write_text(json.dumps(meta, indent=2))
    st.contact_sheet(OUT, [n for row in ROWS for n in row], ART / "source/contact_sheet.png", max_h=700)
    print(json.dumps({k: (v["width"], v["height"]) for k, v in meta.items()}))


if __name__ == "__main__":
    main()
