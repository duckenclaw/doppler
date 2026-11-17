"""Shared image pipeline for the Spine characters.

Chroma-key a generated parts sheet, split it into named pieces by grid
position, and apply the house style: a recoloured body plus a thin, messy,
hand-drawn white outline. Each character's *_parts.py script configures this.
"""
from __future__ import annotations

import math
from pathlib import Path
from typing import Callable

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[2]
OUTLINE_RGB = (246, 244, 238)


def key_green(rgb: np.ndarray) -> np.ndarray:
    """Alpha from green dominance (G - max(R, B))."""
    r, g, b = (rgb[..., i].astype(np.float32) for i in range(3))
    dom = g - np.maximum(r, b)
    return np.clip((170.0 - dom) / 110.0, 0.0, 1.0)


def despill(rgb: np.ndarray) -> np.ndarray:
    """Remove green fringing: clamp G to max(R, B) where green dominates."""
    out = rgb.astype(np.float32).copy()
    rb = np.maximum(out[..., 0], out[..., 2])
    out[..., 1] = np.minimum(out[..., 1], rb + 6.0)
    return out.clip(0, 255).astype(np.uint8)


def smooth_noise(rng: np.random.Generator, shape: tuple[int, int], sigma: float) -> np.ndarray:
    n = ndimage.gaussian_filter(rng.standard_normal(shape).astype(np.float32), sigma)
    return n / (np.abs(n).max() + 1e-6)


def cut_components(rgba: np.ndarray, merge_px: int = 5, min_area: int = 40) -> list[dict]:
    alpha = rgba[..., 3] / 255.0
    solid = alpha > 0.5
    # Dilate before labelling so thin strands stay attached to their piece.
    labels, n = ndimage.label(ndimage.binary_dilation(solid, iterations=merge_px))
    parts = []
    for i in range(1, n + 1):
        region = labels == i
        if (region & solid).sum() < min_area:
            continue
        ys, xs = np.nonzero(region & (alpha > 0.02))
        parts.append({
            "bbox": (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1),
            "cy": float(ys.mean()), "cx": float(xs.mean()), "mask": region,
        })
    return parts


def merge_fragments(parts: list[dict], min_big: int, attach_px: float) -> list[dict]:
    """Keep pieces with >= min_big px; fold smaller bits (flying leaves, pebbles,
    stray grass) into the nearest big piece within attach_px, drop the rest."""
    big = [p for p in parts if p["mask"].sum() >= min_big]
    for p in parts:
        if p in big:
            continue
        def gap(b):
            x0, y0, x1, y1 = b["bbox"]
            dx = max(x0 - p["cx"], 0, p["cx"] - x1)
            dy = max(y0 - p["cy"], 0, p["cy"] - y1)
            return math.hypot(dx, dy)
        target = min(big, key=gap)
        if gap(target) > attach_px:
            continue
        target["mask"] = target["mask"] | p["mask"]
        bx0, by0, bx1, by1 = target["bbox"]
        px0, py0, px1, py1 = p["bbox"]
        target["bbox"] = (min(bx0, px0), min(by0, py0), max(bx1, px1), max(by1, py1))
    return big


def assign_names(parts: list[dict], rows: list[list[str]], row_gap: float = 90) -> dict[str, dict]:
    """Name pieces row-major (rows split by large vertical gaps, then left to right)."""
    expected = sum(len(r) for r in rows)
    if len(parts) != expected:
        raise SystemExit(f"expected {expected} pieces, found {len(parts)}")
    parts = sorted(parts, key=lambda p: p["cy"])
    clustered: list[list[dict]] = [[]]
    for p in parts:
        if clustered[-1] and p["cy"] - clustered[-1][-1]["cy"] > row_gap:
            clustered.append([])
        clustered[-1].append(p)
    if [len(r) for r in clustered] != [len(r) for r in rows]:
        clustered, i = [], 0       # fall back to fixed slicing
        for r in rows:
            clustered.append(parts[i:i + len(r)])
            i += len(r)
    named = {}
    for row_parts, row_names in zip(clustered, rows):
        for p, name in zip(sorted(row_parts, key=lambda p: p["cx"]), row_names):
            named[name] = p
    return named


def assign_by_grid(parts: list[dict], rows: list[list[str]], size: tuple[int, int]) -> dict[str, dict]:
    """Name pieces by which cell of an even grid their centroid falls in.

    More robust than gap clustering when pieces in a row differ a lot in height.
    """
    w, h = size
    named = {}
    for p in parts:
        r = min(len(rows) - 1, int(p["cy"] / h * len(rows)))
        row = rows[r]
        c = min(len(row) - 1, int(p["cx"] / w * len(row)))
        name = row[c]
        if name in named:
            raise SystemExit(f"two pieces landed in grid cell {name!r}")
        named[name] = p
    missing = [n for row in rows for n in row if n not in named]
    if missing:
        raise SystemExit(f"no piece found for {missing}")
    return named


# ---- body colouring ----------------------------------------------------------

def body_black(rgba: np.ndarray) -> np.ndarray:
    """Doppler: near-black with the scratchy grey hatching kept."""
    lum = rgba[..., :3].mean(axis=2)
    body = 0.035 + 0.30 * np.clip(lum, 0, 1) ** 0.85
    return np.dstack([body * 0.96, body * 0.97, body * 1.04])


def body_keep(darken: float = 1.0, contrast: float = 1.0, sat: float = 1.0) -> Callable:
    """Keep the generated colours, optionally darkened / contrast- / saturation-adjusted."""
    def fn(rgba: np.ndarray) -> np.ndarray:
        rgb = rgba[..., :3]
        lum = rgb.mean(axis=2, keepdims=True)
        rgb = lum + (rgb - lum) * sat
        rgb = (rgb - 0.5) * contrast + 0.5
        return np.clip(rgb * darken, 0, 1)
    return fn


# ---- outline -----------------------------------------------------------------

def stylise(rgba: np.ndarray, rng: np.random.Generator, body: Callable = body_black,
            outline: bool = True, outline_scale: float = 1.0) -> np.ndarray:
    """Recolour the body and add the messy white outline. rgba is float 0..1, HxWx4."""
    h, w = rgba.shape[:2]
    a = rgba[..., 3]
    out = np.zeros((h, w, 4), np.float32)
    out[..., :3] = body(rgba)
    out[..., 3] = a
    if not outline:
        return out

    mask = a > 0.5
    dist_out = ndimage.distance_transform_edt(~mask)
    dist_in = ndimage.distance_transform_edt(mask)
    signed = dist_out - dist_in          # <0 inside the body, >0 outside
    k = outline_scale

    def band(centre, width):
        """Anti-aliased stroke following the silhouette at a wandering offset."""
        return np.clip(width * 0.5 - np.abs(signed - centre) + 0.5, 0, 1)

    n = lambda sigma: (smooth_noise(rng, (h, w), sigma) + 1) * 0.5   # 0..1 fields

    # Main line: drifts off the edge, varying width, ~15% gaps.
    line1 = band(k * (0.4 + 2.2 * n(8)), k * (1.4 + 2.4 * n(5)))
    line1 *= smooth_noise(rng, (h, w), 10) > -0.62
    # Re-trace: a thinner broken second line further out, like a quick sketch pass.
    line2 = band(k * (2.8 + 3.0 * n(6)), k * (1.1 + 1.0 * n(4))) * (smooth_noise(rng, (h, w), 7) > -0.05) * 0.95
    # Overshoot ticks: short faint strokes even further out.
    line3 = band(k * (6.0 + 2.0 * n(6)), k * 0.9) * (smooth_noise(rng, (h, w), 3) > 0.62) * 0.55
    # Stray inner strokes: broken lines a few px inside the edge.
    inner = np.clip(1.0 - np.abs(dist_in - k * 4.5), 0, 1) * (smooth_noise(rng, (h, w), 4) > 0.58) * 0.45

    line1 = ndimage.gaussian_filter(line1, 0.45)
    stroke = np.clip(np.maximum.reduce([line1, line2, line3, inner]), 0, 1)
    col = np.array(OUTLINE_RGB, np.float32) / 255.0
    for c in range(3):
        out[..., c] = out[..., c] * (1 - stroke) + col[c] * stroke
    out[..., 3] = np.maximum(out[..., 3], stroke)
    return out


# ---- I/O ---------------------------------------------------------------------

def load_sheet(path: Path) -> np.ndarray:
    rgb = np.asarray(Image.open(path).convert("RGB"))
    alpha = key_green(rgb)
    return np.dstack([rgb, (alpha * 255).astype(np.uint8)])


def crop_part(rgba: np.ndarray, p: dict, scale: float, pad: int, despill_green: bool = False,
              despill_all: bool = False) -> np.ndarray:
    x0, y0, x1, y1 = p["bbox"]
    crop = rgba[y0:y1, x0:x1].copy()
    if despill_all:
        # Pieces with no real green in them (smoke, fire): remove spill everywhere.
        crop[..., :3] = despill(crop[..., :3])
    elif despill_green:
        # Only semi-transparent edge pixels: solid green moss/grass must keep its colour.
        edge = crop[..., 3] < 242
        crop[..., :3][edge] = despill(crop[..., :3])[edge]
    crop = crop.astype(np.float32) / 255.0
    crop[..., 3] *= p["mask"][y0:y1, x0:x1]
    img = Image.fromarray((crop * 255).astype(np.uint8))
    img = img.resize((round(img.width * scale), round(img.height * scale)), Image.LANCZOS)
    arr = np.asarray(img).astype(np.float32) / 255.0
    return np.pad(arr, ((pad, pad), (pad, pad), (0, 0)))


def save(arr: np.ndarray, path: Path) -> Path:
    Image.fromarray((np.clip(arr, 0, 1) * 255).astype(np.uint8)).save(path)
    return path


def contact_sheet(images_dir: Path, names: list[str], path: Path, bg=(92, 108, 150, 255), max_h: int = 0) -> None:
    imgs = [Image.open(images_dir / f"{n}.png") for n in names]
    if max_h:
        imgs = [im.resize((max(1, im.width * max_h // max(im.height, max_h)), min(im.height, max_h)))
                if im.height > max_h else im for im in imgs]
    w = sum(i.width for i in imgs) + 20 * (len(imgs) + 1)
    h = max(i.height for i in imgs) + 60
    sheet = Image.new("RGBA", (w, h), bg)
    x = 20
    d = ImageDraw.Draw(sheet)
    for n, im in zip(names, imgs):
        sheet.alpha_composite(im.convert("RGBA"), (x, 20))
        d.text((x, h - 30), n, fill=(255, 255, 255, 255))
        x += im.width + 20
    sheet.save(path)
