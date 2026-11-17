#!/usr/bin/env python3
"""Cut the generated Doppler parts sheet into Spine images and apply the house style.

Pipeline: chroma-key the green background -> split connected components -> name
them by grid position -> upscale -> recolour the body to black/charcoal ->
draw a thin, messy, hand-drawn white outline -> save PNGs. Eyes are drawn
procedurally (hot core + additive glow + closed/blink line) so they glow evenly.

Run from the repo root:  python3 tools/spine/build_parts.py
"""
from __future__ import annotations

import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[2]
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
OUTLINE_RGB = (246, 244, 238)

rng = np.random.default_rng(SEED)


def key_green(rgb: np.ndarray) -> np.ndarray:
    """Alpha from green dominance (G - max(R, B))."""
    r, g, b = (rgb[..., i].astype(np.float32) for i in range(3))
    dom = g - np.maximum(r, b)
    return np.clip((170.0 - dom) / 110.0, 0.0, 1.0)


def smooth_noise(shape: tuple[int, int], sigma: float) -> np.ndarray:
    n = ndimage.gaussian_filter(rng.standard_normal(shape).astype(np.float32), sigma)
    return n / (np.abs(n).max() + 1e-6)


def cut_components(rgba: np.ndarray) -> list[dict]:
    alpha = rgba[..., 3] / 255.0
    solid = alpha > 0.5
    # Dilate before labelling so thin hair strands stay attached to their piece.
    labels, n = ndimage.label(ndimage.binary_dilation(solid, iterations=5))
    parts = []
    for i in range(1, n + 1):
        region = labels == i
        if (region & solid).sum() < 40:
            continue
        ys, xs = np.nonzero(region & (alpha > 0.02))
        parts.append({
            "bbox": (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1),
            "cy": float(ys.mean()), "cx": float(xs.mean()), "mask": region,
        })
    return parts


def assign_names(parts: list[dict]) -> dict[str, dict]:
    expected = sum(len(r) for r in ROWS)
    if len(parts) != expected:
        raise SystemExit(f"expected {expected} pieces, found {len(parts)}")
    parts.sort(key=lambda p: p["cy"])
    named, i = {}, 0
    # Rows are separated by large vertical gaps: cluster by sorted centroid y.
    rows: list[list[dict]] = [[]]
    for p in parts:
        if rows[-1] and p["cy"] - rows[-1][-1]["cy"] > 90:
            rows.append([])
        rows[-1].append(p)
    if [len(r) for r in rows] != [len(r) for r in ROWS]:
        # Fall back to fixed slicing if clustering is off.
        rows = [parts[0:3], parts[3:8], parts[8:11]]
    for row_parts, row_names in zip(rows, ROWS):
        for p, name in zip(sorted(row_parts, key=lambda p: p["cx"]), row_names):
            named[name] = p
            i += 1
    return named


def stylise(rgba: np.ndarray) -> np.ndarray:
    """Black/charcoal body + messy white outline. rgba is float 0..1, HxWx4."""
    h, w = rgba.shape[:2]
    a = rgba[..., 3]
    lum = rgba[..., :3].mean(axis=2)
    # Body: near-black with the scratchy grey hatching kept (gamma lifts it a bit).
    body = 0.035 + 0.30 * np.clip(lum, 0, 1) ** 0.85
    out = np.zeros((h, w, 4), np.float32)
    out[..., 0] = body * 0.96
    out[..., 1] = body * 0.97
    out[..., 2] = body * 1.04
    out[..., 3] = a

    mask = a > 0.5
    dist_out = ndimage.distance_transform_edt(~mask)
    dist_in = ndimage.distance_transform_edt(mask)

    signed = dist_out - dist_in          # <0 inside the body, >0 outside

    def band(centre, width):
        """Anti-aliased stroke following the silhouette at a wandering offset."""
        return np.clip(width * 0.5 - np.abs(signed - centre) + 0.5, 0, 1)

    n = lambda sigma: (smooth_noise((h, w), sigma) + 1) * 0.5   # 0..1 fields

    # Main line: drifts 0.5-2.5 px off the edge, 1.2-3.6 px wide, ~15% gaps.
    line1 = band(0.4 + 2.2 * n(8), 1.4 + 2.4 * n(5))
    line1 *= smooth_noise((h, w), 10) > -0.62
    # Re-trace: a thinner broken second line further out, like a quick sketch pass.
    line2 = band(2.8 + 3.0 * n(6), 1.1 + 1.0 * n(4)) * (smooth_noise((h, w), 7) > -0.05) * 0.95
    # Overshoot ticks: short faint strokes even further out.
    line3 = band(6.0 + 2.0 * n(6), 0.9) * (smooth_noise((h, w), 3) > 0.62) * 0.55
    # Stray inner strokes: broken lines a few px inside the edge.
    inner = np.clip(1.0 - np.abs(dist_in - 4.5), 0, 1) * (smooth_noise((h, w), 4) > 0.58) * 0.45

    line1 = ndimage.gaussian_filter(line1, 0.45)
    stroke = np.clip(np.maximum.reduce([line1, line2, line3, inner]), 0, 1)
    col = np.array(OUTLINE_RGB, np.float32) / 255.0
    for c in range(3):
        out[..., c] = out[..., c] * (1 - stroke) + col[c] * stroke
    out[..., 3] = np.maximum(out[..., 3], stroke)
    return out


def save(arr: np.ndarray, name: str) -> Path:
    img = Image.fromarray((np.clip(arr, 0, 1) * 255).astype(np.uint8))
    path = OUT / f"{name}.png"
    img.save(path)
    return path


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


def contact_sheet(names: list[str]) -> None:
    imgs = [Image.open(OUT / f"{n}.png") for n in names]
    w = sum(i.width for i in imgs) + 20 * (len(imgs) + 1)
    h = max(i.height for i in imgs) + 60
    sheet = Image.new("RGBA", (w, h), (92, 108, 150, 255))  # the reference's blue
    x = 20
    d = ImageDraw.Draw(sheet)
    for n, im in zip(names, imgs):
        sheet.alpha_composite(im, (x, 20))
        d.text((x, h - 30), n, fill=(255, 255, 255, 255))
        x += im.width + 20
    sheet.save(ART / "source/contact_sheet.png")


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    rgb = np.asarray(Image.open(SHEET).convert("RGB"))
    alpha = key_green(rgb)
    rgba = np.dstack([rgb, (alpha * 255).astype(np.uint8)])
    named = assign_names(cut_components(rgba))

    meta = {}
    for name, p in named.items():
        if name == "eye_src":
            continue
        x0, y0, x1, y1 = p["bbox"]
        crop = rgba[y0:y1, x0:x1].astype(np.float32) / 255.0
        crop[..., 3] *= p["mask"][y0:y1, x0:x1]
        img = Image.fromarray((crop * 255).astype(np.uint8))
        img = img.resize((img.width * SCALE, img.height * SCALE), Image.LANCZOS)
        arr = np.asarray(img).astype(np.float32) / 255.0
        arr = np.pad(arr, ((PAD, PAD), (PAD, PAD), (0, 0)))
        save(stylise(arr), name)
        meta[name] = {"width": arr.shape[1], "height": arr.shape[0],
                      "sheet_bbox": [int(v) for v in p["bbox"]]}

    head_w = meta["head"]["width"] - 2 * PAD
    make_eyes(max(14, int(head_w * 0.085)))
    for n in ("eye", "eye_glow", "eye_closed"):
        im = Image.open(OUT / f"{n}.png")
        meta[n] = {"width": im.width, "height": im.height}
    (ART / "source/parts_meta.json").write_text(json.dumps(meta, indent=2))
    contact_sheet(["head", "eye", "eye_glow", "neck", "torso", "pelvis", "upper_arm",
                   "forearm", "hand", "thigh", "shin", "foot"])
    print(json.dumps({k: (v["width"], v["height"]) for k, v in meta.items()}))


if __name__ == "__main__":
    main()
