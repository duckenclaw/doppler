#!/usr/bin/env python3
"""Build the Doppler head Spine rig from the Higgsfield master illustration.

Pipeline (deterministic, re-runnable):
  1. key out the green background of source/master.png -> RGBA, despill
  2. cut the figure into parts (torso, neck, head, hair curls, tufts, eyes) with
     half-plane / polygon masks, keeping overlaps so parts never gap when moved;
     hidden overlap areas are filled with body black
  3. make 2 extra "boil" variants per part by warping it with smooth noise, so
     the hand-drawn lines wobble while staying aligned
  4. shelf-pack everything into doppler_head.png + a Spine 4.x .atlas
  5. write the Spine 4.2 skeleton JSON (doppler_head.spine-json) with the
     `idle` and `boil` animations
  6. validate the output and render preview frames / GIF with a tiny
     forward-kinematics compositor (so the rig is checkable without Spine)

Usage:  python3 tools/spine/build_doppler_head.py
"""
from __future__ import annotations

import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/spine/doppler_head"
SRC = OUT / "source/master.png"
PARTS_DIR = OUT / "parts"
PREVIEW_DIR = OUT / "preview"

SCALE = 0.5                  # master is 1792x2400 -> rig at 896x1200
BODY = np.array([13, 13, 15], dtype=np.float32)
ORIGIN = (448.0, 1140.0)     # rig px that becomes Spine (0, 0); Spine y is up
BOIL_VARIANTS = 2
BOIL_AMPLITUDE = 1.6         # px of noise displacement at rig resolution
SPINE_VERSION = "4.3.00"
IDLE_T = 2.4
BOIL_FPS = 8.0


# ---------------------------------------------------------------- helpers ----

def half_plane(shape, fn):
    """Boolean mask of pixels where fn(x, y) is true (vectorised)."""
    h, w = shape
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    return fn(xx, yy)


def polygon_mask(shape, pts):
    h, w = shape
    im = Image.new("L", (w, h), 0)
    ImageDraw.Draw(im).polygon(pts, fill=255)
    return np.asarray(im) > 127


def ellipse(shape, cx, cy, rx, ry):
    return half_plane(shape, lambda x, y: ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1.0)


def smooth_noise(h, w, seed, cell=24):
    """Low-frequency value noise in [-1, 1], bicubic-upsampled."""
    rng = np.random.default_rng(seed)
    gh, gw = h // cell + 3, w // cell + 3
    grid = rng.uniform(-1, 1, (gh, gw)).astype(np.float32)
    im = _img(((grid + 1) * 127.5).astype(np.uint8), "L")
    im = im.resize((gw * cell, gh * cell), Image.BICUBIC)
    a = np.asarray(im).astype(np.float32)[:h, :w] / 127.5 - 1.0
    return a


def warp(rgba: np.ndarray, seed: int, amp: float) -> np.ndarray:
    """Displace an RGBA image by a smooth noise field (bilinear resample)."""
    h, w, _ = rgba.shape
    dx = smooth_noise(h, w, seed) * amp
    dy = smooth_noise(h, w, seed + 7919) * amp
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    sx = np.clip(xx + dx, 0, w - 1.001)
    sy = np.clip(yy + dy, 0, h - 1.001)
    x0, y0 = np.floor(sx).astype(int), np.floor(sy).astype(int)
    fx, fy = (sx - x0)[..., None], (sy - y0)[..., None]
    # premultiply so transparent pixels don't bleed colour
    p = rgba.astype(np.float32)
    p[..., :3] *= p[..., 3:4] / 255.0
    out = (p[y0, x0] * (1 - fx) * (1 - fy) + p[y0, x0 + 1] * fx * (1 - fy)
           + p[y0 + 1, x0] * (1 - fx) * fy + p[y0 + 1, x0 + 1] * fx * fy)
    a = out[..., 3:4]
    out[..., :3] = np.where(a > 0, out[..., :3] * 255.0 / np.maximum(a, 1e-3), 0)
    return np.clip(out, 0, 255).astype(np.uint8)


def _img(arr, _mode=None):
    """PIL image from an array (mode inferred; avoids Pillow's deprecated arg)."""
    return Image.fromarray(np.ascontiguousarray(arr))


# ------------------------------------------------------------- 1. keying ----

def load_keyed() -> np.ndarray:
    im = Image.open(SRC).convert("RGB")
    im = im.resize((int(im.width * SCALE), int(im.height * SCALE)), Image.LANCZOS)
    rgb = np.asarray(im).astype(np.float32)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    dom = g - np.maximum(r, b)                 # "greenness"; bg ~200, figure ~0
    alpha = np.clip(1.0 - (dom - 25.0) / 150.0, 0.0, 1.0)
    # despill: clamp green to the max of red/blue on semi-transparent / fringe pixels
    g2 = np.minimum(g, np.maximum(r, b) + 10.0)
    rgb[..., 1] = np.where(dom > 10.0, g2, g)
    alpha[alpha < 0.04] = 0.0
    # The figure is monochrome by design: drop any leftover green tint and push
    # the sketchy outlines towards clean white.
    v = rgb.mean(axis=2, keepdims=True)
    v = np.where(v > 110.0, np.minimum(v * 1.12 + 6.0, 255.0), v)
    rgb = np.repeat(v, 3, axis=2)
    rgba = np.dstack([rgb, alpha * 255.0])
    return np.clip(rgba, 0, 255).astype(np.uint8)


# ------------------------------------------------------------- 2. parts -----
# All coordinates are rig pixels (896x1200). See source/master.png.

EYES = {"eye_l": (449.0, 449.0), "eye_r": (621.0, 432.0)}
EYE_R = (92.0, 70.0)          # ellipse radius covering eye + its bloom


def jaw_line(x):
    """Under-jaw line: head is above it, neck below (runs chin -> jaw tip)."""
    return 600.0 + (x - 340.0) * (180.0 / 260.0)


def cut_parts(keyed: np.ndarray) -> dict[str, np.ndarray]:
    h, w, _ = keyed.shape
    shp = (h, w)
    alpha = keyed[..., 3] > 0
    lum = keyed[..., :3].astype(np.float32).mean(axis=2)

    def take(mask, fill_mask=None):
        out = np.zeros_like(keyed)
        out[mask] = keyed[mask]
        if fill_mask is not None:
            f = fill_mask & ~(mask & alpha)
            out[f, :3] = BODY.astype(np.uint8)
            out[f, 3] = 255
        return out

    # Hair regions (core = removed from head, part = core + overlap into the mass)
    curl_top_core = half_plane(shp, lambda x, y: (y < 165) & (x < 480))
    curl_top_part = half_plane(shp, lambda x, y: (y < 190) & (x < 490))
    curl_r_core = half_plane(shp, lambda x, y: (x > 655) & (y < 330))
    curl_r_part = half_plane(shp, lambda x, y: (x > 630) & (y < 340))
    tufts_core = half_plane(shp, lambda x, y: (x < 235) & (y > 190) & (y < 470))
    tufts_part = half_plane(shp, lambda x, y: (x < 258) & (y > 185) & (y < 475))

    above_jaw = half_plane(shp, lambda x, y: y < jaw_line(np.maximum(x, 340.0)))
    head_region = above_jaw & (half_plane(shp, lambda x, y: y < 800))
    head_core = head_region & ~curl_top_core & ~curl_r_core & ~tufts_core

    eyes_any = np.zeros(shp, bool)
    for cx, cy in EYES.values():
        eyes_any |= ellipse(shp, cx, cy, *EYE_R)

    parts: dict[str, np.ndarray] = {}

    # Head: eyes painted out so the separate eye/glow slots can animate them.
    head = take(head_core & alpha)
    w_dark = np.clip((lum - 35.0) / 90.0, 0.0, 1.0) * eyes_any * (head[..., 3] > 0)
    head_rgb = head[..., :3].astype(np.float32)
    head_rgb = head_rgb * (1 - w_dark[..., None]) + BODY * w_dark[..., None]
    head[..., :3] = head_rgb.astype(np.uint8)
    # keep the bloom that spills outside the silhouette out of the head part
    outside_glow = eyes_any & (head[..., 3] < 250)
    head[outside_glow, 3] = 0
    parts["head"] = head

    # Neck: below the jaw line, down into the torso; black fill hidden under the head.
    neck_region = ~above_jaw & half_plane(shp, lambda x, y: (y < 965) & (x > 290) & (x < 600))
    # Hidden overlap: fill up under the jaw, but only where the head covers it.
    neck_fill = polygon_mask(shp, [(350, 600), (560, 700), (590, 800), (370, 810)]) & (head[..., 3] > 250)
    parts["neck"] = take(neck_region & alpha, neck_fill)

    # Torso: shoulders; filled up under the neck base.
    torso_region = half_plane(shp, lambda x, y: y >= 895)
    torso_fill = polygon_mask(shp, [(330, 880), (550, 880), (590, 960), (300, 960)])
    parts["torso"] = take(torso_region & alpha, torso_fill)

    parts["hair_curl_top"] = take(curl_top_part & alpha)
    parts["hair_curl_r"] = take(curl_r_part & alpha)
    parts["hair_tufts"] = take(tufts_part & alpha)

    # Eye cores: white light with alpha from brightness (incl. the spill outside).
    for name, (cx, cy) in EYES.items():
        m = ellipse(shp, cx, cy, *EYE_R)
        e = np.zeros_like(keyed)
        a = np.clip((lum - 40.0) / 200.0, 0.0, 1.0) ** 1.2
        a = a * m * (keyed[..., 3] / 255.0)
        e[..., :3] = np.clip(keyed[..., :3].astype(np.float32) * 0.2 + 215.0, 0, 255).astype(np.uint8)
        e[..., 3] = (a * 255).astype(np.uint8)
        parts[name] = e
    return parts


def make_glow(size=256) -> np.ndarray:
    """Soft white radial bloom for the additive glow slots."""
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    r = np.hypot(xx - size / 2 + 0.5, yy - size / 2 + 0.5) / (size / 2)
    a = np.exp(-(r ** 2) * 5.0) * 0.9 + np.exp(-(r ** 2) * 28.0) * 0.6
    a = np.clip(a, 0, 1) * (r < 1.0)
    out = np.zeros((size, size, 4), np.uint8)
    out[..., 0] = 255
    out[..., 1] = 252
    out[..., 2] = 240
    out[..., 3] = (a * 255).astype(np.uint8)
    return out


def trim(rgba: np.ndarray, pad: int = 4):
    ys, xs = np.nonzero(rgba[..., 3] > 0)
    x0, x1 = max(xs.min() - pad, 0), min(xs.max() + pad + 1, rgba.shape[1])
    y0, y1 = max(ys.min() - pad, 0), min(ys.max() + pad + 1, rgba.shape[0])
    return rgba[y0:y1, x0:x1].copy(), (int(x0), int(y0))


# ------------------------------------------------------------ 3-4. atlas ----

def shelf_pack(images: dict[str, np.ndarray], max_w=2048, pad=2):
    order = sorted(images, key=lambda k: -images[k].shape[0])
    x = y = shelf_h = 0
    pos = {}
    width = 0
    for k in order:
        h, w, _ = images[k].shape
        if x + w + pad > max_w:
            x, y, shelf_h = 0, y + shelf_h + pad, 0
        pos[k] = (x, y)
        x += w + pad
        width = max(width, x)
        shelf_h = max(shelf_h, h)
    height = y + shelf_h
    pw = 1 << (width - 1).bit_length()
    ph = 1 << (height - 1).bit_length()
    page = np.zeros((ph, pw, 4), np.uint8)
    for k, (px, py) in pos.items():
        h, w, _ = images[k].shape
        page[py:py + h, px:px + w] = images[k]
    return page, pos


# ----------------------------------------------------------- 5. skeleton ----

def to_spine(x, y):
    return round(x - ORIGIN[0], 2), round(ORIGIN[1] - y, 2)


BONES = [  # name, parent, rig-px pivot
    ("torso", "root", (430.0, 1000.0)),
    ("neck", "torso", (440.0, 905.0)),
    ("head", "neck", (470.0, 770.0)),
    ("hair_curl_top", "head", (440.0, 175.0)),
    ("hair_curl_r", "head", (648.0, 268.0)),
    ("hair_tufts", "head", (248.0, 330.0)),
    ("eye_l", "head", EYES["eye_l"]),
    ("eye_r", "head", EYES["eye_r"]),
]
SLOTS = [  # draw order back -> front: slot, bone, attachment, blend
    ("torso", "torso", "torso", None),
    ("neck", "neck", "neck", None),
    ("head", "head", "head", None),
    ("hair_tufts", "hair_tufts", "hair_tufts", None),
    ("hair_curl_r", "hair_curl_r", "hair_curl_r", None),
    ("hair_curl_top", "hair_curl_top", "hair_curl_top", None),
    ("eye_l", "eye_l", "eye_l", None),
    ("eye_r", "eye_r", "eye_r", None),
    ("glow_l", "eye_l", "glow", "additive"),
    ("glow_r", "eye_r", "glow", "additive"),
]
GLOW_SIZE = 230.0  # glow attachment display size (px)


def wave(t, amp, phase=0.0, mult=1.0):
    return amp * math.sin(2 * math.pi * mult * t / IDLE_T + phase)


def idle_animation():
    times = [round(i * IDLE_T / 12, 4) for i in range(13)]

    def rot(amp, phase):
        return [{"time": t, "value": round(wave(t, amp, phase), 3)} if t else {"value": round(wave(0, amp, phase), 3)} for t in times]

    def keyed(fn):
        out = []
        for t in times:
            k = fn(t)
            if t:
                k = {"time": t, **k}
            out.append(k)
        return out

    bones = {
        "torso": {
            "translate": keyed(lambda t: {"y": round(wave(t, 3.0), 3)}),
            "scale": keyed(lambda t: {"x": round(1 + wave(t, 0.006, math.pi), 4), "y": round(1 + wave(t, 0.016), 4)}),
        },
        "neck": {"rotate": rot(0.8, 0.5)},
        "head": {
            "rotate": rot(1.6, 1.0),
            "translate": keyed(lambda t: {"y": round(wave(t, 1.5, 0.9), 3)}),
        },
        "hair_curl_top": {"rotate": rot(5.0, 1.9)},
        "hair_curl_r": {"rotate": rot(-6.0, 2.3)},
        "hair_tufts": {"rotate": rot(4.0, 2.1)},
        "eye_l": {"scale": keyed(lambda t: {"x": round(1 + wave(t, 0.05, 0, 2), 4), "y": round(1 + wave(t, 0.05, 0, 2), 4)})},
        "eye_r": {"scale": keyed(lambda t: {"x": round(1 + wave(t, 0.05, 0.6, 2), 4), "y": round(1 + wave(t, 0.05, 0.6, 2), 4)})},
    }

    def glow_alpha(phase):
        out = []
        for t in times:
            a = 0.85 + wave(t, 0.15, phase, 2)
            k = {"color": "ffffff%02x" % int(round(a * 255))}
            if t:
                k = {"time": t, **k}
            out.append(k)
        return out

    slots = {"glow_l": {"rgba": glow_alpha(0.0)}, "glow_r": {"rgba": glow_alpha(0.6)}}
    return {"slots": slots, "bones": bones}


def boil_animation():
    step = 1.0 / BOIL_FPS
    frames = 6
    seq = ["", "_b1", "_b2"]
    slots = {}
    for i, (slot, _bone, att, blend) in enumerate(SLOTS):
        if blend == "additive":
            continue
        keys = []
        for f in range(frames + 1):
            name = att + seq[(f + i) % 3] if f < frames else att + seq[i % 3]
            k = {"name": name}
            if f:
                k = {"time": round(f * step, 4), **k}
            keys.append(k)
        slots[slot] = {"attachment": keys}
    return {"slots": slots}


def build_skeleton(regions: dict[str, tuple], world: dict[str, tuple]):
    bones = [{"name": "root"}]
    for name, parent, (px, py) in BONES:
        wx, wy = to_spine(px, py)
        if parent == "root":
            lx, ly = wx, wy
        else:
            ppx, ppy = world[parent]
            lx, ly = wx - ppx, wy - ppy
        bones.append({"name": name, "parent": parent, "x": round(lx, 2), "y": round(ly, 2)})

    slots = []
    for slot, bone, att, blend in SLOTS:
        s = {"name": slot, "bone": bone, "attachment": att}
        if blend:
            s["blend"] = blend
            s["color"] = "ffffffd9"
        slots.append(s)

    skin = {}
    for slot, bone, att, blend in SLOTS:
        bx, by = world[bone]
        entries = {}
        if att == "glow":
            # region is 256px; scaled to GLOW_SIZE
            entries["glow"] = {"x": 0, "y": 0, "scaleX": GLOW_SIZE / 256.0, "scaleY": GLOW_SIZE / 256.0,
                               "width": 256, "height": 256}
        else:
            for suffix in ["", "_b1", "_b2"]:
                rname = att + suffix
                ox, oy, w, h = regions[rname]
                cx, cy = to_spine(ox + w / 2.0, oy + h / 2.0)
                entries[rname] = {"x": round(cx - bx, 2), "y": round(cy - by, 2), "width": w, "height": h}
        skin[slot] = entries

    xs = [to_spine(r[0], 0)[0] for r in regions.values()] + [to_spine(r[0] + r[2], 0)[0] for r in regions.values()]
    ys = [to_spine(0, r[1])[1] for r in regions.values()] + [to_spine(0, r[1] + r[3])[1] for r in regions.values()]
    return {
        "skeleton": {"hash": "doppler-head", "spine": SPINE_VERSION, "x": min(xs), "y": min(ys),
                     "width": round(max(xs) - min(xs), 2), "height": round(max(ys) - min(ys), 2),
                     "images": "./parts/", "audio": ""},
        "bones": bones,
        "slots": slots,
        "skins": [{"name": "default", "attachments": skin}],
        "animations": {"idle": idle_animation(), "boil": boil_animation()},
    }


# ------------------------------------------------------------ 6. checks -----

def validate(skel, atlas_regions, page_size):
    errors = []
    bone_names = {b["name"] for b in skel["bones"]}
    for b in skel["bones"][1:]:
        if b["parent"] not in bone_names:
            errors.append(f"bone {b['name']} has unknown parent")
    slot_names = {s["name"] for s in skel["slots"]}
    for s in skel["slots"]:
        if s["bone"] not in bone_names:
            errors.append(f"slot {s['name']} -> unknown bone")
    skin = skel["skins"][0]["attachments"]
    for slot, atts in skin.items():
        if slot not in slot_names:
            errors.append(f"skin slot {slot} unknown")
        for a in atts:
            if a not in atlas_regions:
                errors.append(f"attachment {slot}/{a} missing from atlas")
    for name, (x, y, w, h) in atlas_regions.items():
        if x + w > page_size[0] or y + h > page_size[1]:
            errors.append(f"region {name} outside page")
    for an, anim in skel["animations"].items():
        for group in ("bones", "slots"):
            for target, tls in anim.get(group, {}).items():
                for tl, keys in tls.items():
                    ts = [k.get("time", 0.0) for k in keys]
                    if ts != sorted(ts):
                        errors.append(f"{an}/{target}/{tl} keys out of order")
                    if tl == "attachment":
                        for k in keys:
                            if k["name"] not in skin.get(target, {}):
                                errors.append(f"{an}/{target} uses unknown attachment {k['name']}")
    return errors


# ----------------------------------------------------------- preview -----

def sample(keys, t, field="value", default=0.0):
    if not keys:
        return default
    prev = keys[0]
    for k in keys[1:]:
        kt = k.get("time", 0.0)
        if t < kt:
            pt = prev.get("time", 0.0)
            f = (t - pt) / max(kt - pt, 1e-6)
            return prev.get(field, default) * (1 - f) + k.get(field, default) * f
        prev = k
    return prev.get(field, default)


def render_frame(skel, part_images, t, size=(896, 1200), bg=(30, 32, 44)):
    """Minimal FK compositor matching Spine's bone/attachment math (no shear)."""
    idle = skel["animations"]["idle"]
    boil = skel["animations"]["boil"]
    world = {"root": np.array([[1, 0, 0], [0, 1, 0], [0, 0, 1]], float)}
    for b in skel["bones"][1:]:
        tl = idle["bones"].get(b["name"], {})
        rot = sample(tl.get("rotate", []), t)
        tx = sample(tl.get("translate", []), t, "x")
        ty = sample(tl.get("translate", []), t, "y")
        sx = sample(tl.get("scale", []), t, "x", 1.0)
        sy = sample(tl.get("scale", []), t, "y", 1.0)
        c, s = math.cos(math.radians(rot)), math.sin(math.radians(rot))
        local = np.array([[c * sx, -s * sy, b["x"] + tx], [s * sx, c * sy, b["y"] + ty], [0, 0, 1]])
        world[b["name"]] = world[b["parent"]] @ local
    canvas = Image.new("RGBA", size, bg + (255,))
    skin = skel["skins"][0]["attachments"]
    bt = t % (6 / BOIL_FPS)
    for s in skel["slots"]:
        att = s["attachment"]
        if s["name"] in boil["slots"]:
            keys = boil["slots"][s["name"]]["attachment"]
            for k in keys:
                if k.get("time", 0.0) <= bt + 1e-6:
                    att = k["name"]
        a = skin[s["name"]][att]
        img = part_images["glow" if att == "glow" else att]
        w, h = img.size
        asx, asy = a.get("scaleX", 1.0), a.get("scaleY", 1.0)
        # attachment -> spine world
        m = world[s["bone"]] @ np.array([[asx, 0, a["x"]], [0, asy, a["y"]], [0, 0, 1]])
        # image px (u, v) -> attachment local: (u - w/2, h/2 - v)
        img_to_local = np.array([[1, 0, -w / 2], [0, -1, h / 2], [0, 0, 1]])
        # spine world -> canvas px: (x + ox, oy - y)
        world_to_px = np.array([[1, 0, ORIGIN[0]], [0, -1, ORIGIN[1]], [0, 0, 1]])
        full = world_to_px @ m @ img_to_local
        inv = np.linalg.inv(full)
        layer = img.transform(size, Image.AFFINE, tuple(inv[:2].flatten()), resample=Image.BILINEAR)
        alpha_mul = 1.0
        if s.get("blend") == "additive":
            ck = idle["slots"].get(s["name"], {}).get("rgba", [])
            alpha_mul = int(s.get("color", "ffffffff")[6:], 16) / 255.0
            if ck:
                alpha_mul = sample([{"time": k.get("time", 0.0), "value": int(k["color"][6:], 16) / 255.0} for k in ck], t)
            arr = np.asarray(canvas).astype(np.float32)
            la = np.asarray(layer).astype(np.float32)
            add = la[..., :3] * (la[..., 3:4] / 255.0) * alpha_mul
            arr[..., :3] = np.clip(arr[..., :3] + add, 0, 255)
            canvas = _img(arr.astype(np.uint8), "RGBA")
        else:
            canvas.alpha_composite(layer)
    return canvas


# --------------------------------------------------------------- main -----

def main():
    PARTS_DIR.mkdir(parents=True, exist_ok=True)
    PREVIEW_DIR.mkdir(parents=True, exist_ok=True)
    keyed = load_keyed()
    _img(keyed, "RGBA").save(OUT / "source/master_keyed.png")
    parts = cut_parts(keyed)

    regions_img: dict[str, np.ndarray] = {}
    regions_off: dict[str, tuple] = {}
    for i, (name, full) in enumerate(parts.items()):
        cropped, (ox, oy) = trim(full, pad=6)
        variants = {"": cropped}
        for v in range(1, BOIL_VARIANTS + 1):
            variants[f"_b{v}"] = warp(cropped, seed=1000 * i + v, amp=BOIL_AMPLITUDE)
        for suffix, img in variants.items():
            rname = name + suffix
            regions_img[rname] = img
            h, w, _ = img.shape
            regions_off[rname] = (ox, oy, w, h)
            _img(img, "RGBA").save(PARTS_DIR / f"{rname}.png")
    glow = make_glow()
    regions_img["glow"] = glow
    regions_off["glow"] = (0, 0, 256, 256)
    _img(glow, "RGBA").save(PARTS_DIR / "glow.png")

    page, pos = shelf_pack(regions_img)
    _img(page, "RGBA").save(OUT / "doppler_head.png")
    atlas_regions = {k: (pos[k][0], pos[k][1], regions_img[k].shape[1], regions_img[k].shape[0]) for k in regions_img}
    lines = ["doppler_head.png", f"size:{page.shape[1]},{page.shape[0]}", "filter:Linear,Linear"]
    for k in sorted(atlas_regions):
        x, y, w, h = atlas_regions[k]
        lines += [k, f"bounds:{x},{y},{w},{h}"]
    (OUT / "doppler_head.atlas").write_text("\n" + "\n".join(lines) + "\n")

    world = {"root": (0.0, 0.0)}
    for name, parent, (px, py) in BONES:
        world[name] = to_spine(px, py)
    skel = build_skeleton(regions_off, world)
    (OUT / "doppler_head.spine-json").write_text(json.dumps(skel, indent=1))

    errors = validate(skel, atlas_regions, (page.shape[1], page.shape[0]))
    if errors:
        print("VALIDATION FAILED:\n  " + "\n  ".join(errors))
        sys.exit(1)

    # Preview: rest pose must reproduce the master; then animation frames + GIF.
    part_pils = {k: _img(v, "RGBA") for k, v in regions_img.items()}
    frames = []
    n = 24
    for f in range(n):
        t = f * IDLE_T / n
        frames.append(render_frame(skel, part_pils, t).convert("RGB").resize((448, 600), Image.LANCZOS))
    frames[0].save(PREVIEW_DIR / "idle_boil.gif", save_all=True, append_images=frames[1:],
                   duration=int(1000 * IDLE_T / n), loop=0)
    strip = Image.new("RGB", (448 * 4, 600))
    for i, f in enumerate([0, 6, 12, 18]):
        strip.paste(frames[f], (448 * i, 0))
    strip.save(PREVIEW_DIR / "idle_strip.png")
    print(f"parts: {len(regions_img)} regions, page {page.shape[1]}x{page.shape[0]}")
    print(f"wrote {OUT.relative_to(ROOT)}/doppler_head.(png|atlas|spine-json) + preview/")


if __name__ == "__main__":
    main()
