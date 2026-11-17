#!/usr/bin/env python3
"""Build the Doppler Spine skeleton + animations as Spine 4.3 JSON.

The rig is described in *world* coordinates (y up, origin on the ground under
the character): every image is pinned by one of its own pixels (a joint) to a
world point, and every bone sits on a joint. This script converts all of that to
Spine's bone-local space, samples the animations from smooth functions, writes
art/spine/doppler/doppler.json, and renders a setup-pose preview PNG.

Run from the repo root:  python3 tools/spine/build_skeleton.py
"""
from __future__ import annotations

import json
import math
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
ART = ROOT / "art/spine/doppler"
IMAGES = ART / "images"
OUT_JSON = ART / "doppler.json"
SPINE_VERSION = "4.3.26"

ARM_SCALE = 0.8      # the generated arms are very long; scale them down a bit
NECK_SCALE = 0.62    # same for the neck stalk
BACK_TINT = "a9a9b8ff"   # back-side limbs: dims the white outline to read as depth


def img_size(name: str) -> tuple[int, int]:
    with Image.open(IMAGES / f"{name}.png") as im:
        return im.size


# ---------------------------------------------------------------------------
# Joint pixels inside each image (x right, y down), measured from the parts.
# ---------------------------------------------------------------------------
J = {
    "thigh": {"top": (48, 40), "bot": (46, 373)},
    "shin": {"top": (44, 38), "bot": (42, 375)},
    "upper_arm": {"top": (44, 38), "bot": (44, 379)},
    "forearm": {"top": (40, 39), "bot": (42, 381)},
    "neck": {"top": (100, 40), "bot": (60, 380)},
    # The torso/pelvis art is front-facing: limbs hang from its left/right edges.
    # The character stands turned a little, his left side towards the camera:
    # near ("_f") limbs are on the screen-left edge and drawn over the torso;
    # far ("_b") limbs are on the screen-right edge, drawn behind and tinted darker.
    "torso": {"neck": (167, 30), "shoulder_f": (48, 96), "shoulder_b": (270, 96), "waist": (174, 380)},
    "pelvis": {"socket": (124, 70), "hip_f": (58, 70), "hip_b": (190, 70)},
    "hand": {"wrist": (77, 32)},
    "foot": {"ankle": (62, 42), "sole_y": 162},
    "head": {"neck": (170, 372), "eye_f": (268, 268), "eye_b": (204, 262)},
}


def seg_len(name: str, scale: float = 1.0) -> float:
    (x0, y0), (x1, y1) = J[name]["top"], J[name]["bot"]
    return math.hypot(x1 - x0, y1 - y0) * scale


# ---------------------------------------------------------------------------
# World layout (setup pose).
# ---------------------------------------------------------------------------
ANKLE_Y = J["foot"]["sole_y"] - J["foot"]["ankle"][1]          # ankle height above ground
KNEE_Y = ANKLE_Y + seg_len("shin")
HIP_Y = KNEE_Y + seg_len("thigh")                               # leg socket height
WAIST = (0.0, HIP_Y + 40.0)                                     # torso bottom, inside pelvis
tw = J["torso"]


def torso_pt(key: str) -> tuple[float, float]:
    ix, iy = tw[key]
    wx, wy = tw["waist"]
    return (WAIST[0] + (ix - wx), WAIST[1] + (wy - iy))


NECK_BASE = torso_pt("neck")
NECK_BASE = (NECK_BASE[0], NECK_BASE[1] - 24.0)                # tuck neck into the torso
nb, nt = J["neck"]["bot"], J["neck"]["top"]
NECK_TOP = (NECK_BASE[0] + (nt[0] - nb[0]) * NECK_SCALE, NECK_BASE[1] + (nb[1] - nt[1]) * NECK_SCALE)

# Bones: name -> (parent, world_x, world_y, world_rotation_deg, length)
DOWN = -90.0
UP = 90.0
neck_rot = math.degrees(math.atan2(NECK_TOP[1] - NECK_BASE[1], NECK_TOP[0] - NECK_BASE[0]))
BONES: dict[str, tuple] = {
    "root": (None, 0.0, 0.0, 0.0, 0.0),
    "hip": ("root", 0.0, HIP_Y, 0.0, 0.0),
    "torso": ("hip", WAIST[0], WAIST[1], UP, NECK_BASE[1] - WAIST[1]),
    "neck": ("torso", NECK_BASE[0], NECK_BASE[1], neck_rot, math.dist(NECK_BASE, NECK_TOP)),
    "head": ("neck", NECK_TOP[0], NECK_TOP[1], UP, 300.0),
    "eye_f": ("head", 0, 0, 0.0, 0.0),   # positions filled below from the head image
    "eye_b": ("head", 0, 0, 0.0, 0.0),
}
for side in ("f", "b"):
    sx, sy = torso_pt(f"shoulder_{side}")
    ua, fa = seg_len("upper_arm", ARM_SCALE), seg_len("forearm", ARM_SCALE)
    BONES[f"upper_arm_{side}"] = ("torso", sx, sy, DOWN, ua)
    BONES[f"forearm_{side}"] = (f"upper_arm_{side}", sx, sy - ua, DOWN, fa)
    BONES[f"hand_{side}"] = (f"forearm_{side}", sx, sy - ua - fa, DOWN, 60.0)
    hx = J["pelvis"][f"hip_{side}"][0] - J["pelvis"]["socket"][0]   # leg socket on the pelvis
    BONES[f"thigh_{side}"] = ("hip", hx, HIP_Y, DOWN, seg_len("thigh"))
    BONES[f"shin_{side}"] = (f"thigh_{side}", hx, KNEE_Y, DOWN, seg_len("shin"))
    BONES[f"foot_target_{side}"] = ("root", hx, ANKLE_Y, 0.0, 0.0)
    BONES[f"foot_{side}"] = (f"foot_target_{side}", hx, ANKLE_Y, 0.0, 80.0)


def head_pt(key: str) -> tuple[float, float]:
    ix, iy = J["head"][key]
    hx, hy = J["head"]["neck"]
    return (NECK_TOP[0] + (ix - hx), NECK_TOP[1] + (hy - iy))


for e in ("eye_f", "eye_b"):
    p = head_pt(e)
    BONES[e] = ("head", p[0], p[1], 0.0, 0.0)

# Slots in draw order: (slot, bone, attachment, image, anchor_px, anchor_world_from_bone?, scale, extra)
# Each image is placed by pinning `anchor` (image px) to the bone's world origin
# (or to an explicit world point).
SLOTS: list[dict] = []


def slot(name, bone, image, anchor, scale=1.0, color=None, blend=None, world=None, attachment=None):
    SLOTS.append(dict(name=name, bone=bone, image=image, anchor=anchor, scale=scale,
                      color=color, blend=blend, world=world, attachment=attachment or image))


def limb_slots(side: str, tint: str | None) -> None:
    slot(f"upper_arm_{side}", f"upper_arm_{side}", "upper_arm", J["upper_arm"]["top"], ARM_SCALE, tint)
    slot(f"forearm_{side}", f"forearm_{side}", "forearm", J["forearm"]["top"], ARM_SCALE, tint)
    slot(f"hand_{side}", f"hand_{side}", "hand", J["hand"]["wrist"], ARM_SCALE, tint)


def leg_slots(side: str, tint: str | None) -> None:
    slot(f"thigh_{side}", f"thigh_{side}", "thigh", J["thigh"]["top"], 1.0, tint)
    slot(f"shin_{side}", f"shin_{side}", "shin", J["shin"]["top"], 1.0, tint)
    slot(f"foot_{side}", f"foot_{side}", "foot", J["foot"]["ankle"], 1.0, tint)


limb_slots("b", BACK_TINT)
leg_slots("b", BACK_TINT)
slot("neck", "neck", "neck", J["neck"]["bot"], NECK_SCALE)
slot("pelvis", "hip", "pelvis", J["pelvis"]["socket"])
slot("torso", "torso", "torso", J["torso"]["waist"])
slot("head", "head", "head", J["head"]["neck"])
slot("eye_b", "eye_b", "eye", None, 0.82)
slot("eye_f", "eye_f", "eye", None, 1.0)
slot("eye_glow_b", "eye_b", "eye_glow", None, 1.25, blend="additive")
slot("eye_glow_f", "eye_f", "eye_glow", None, 1.5, blend="additive")
leg_slots("f", None)
limb_slots("f", None)


# ---------------------------------------------------------------------------
# World -> local conversion
# ---------------------------------------------------------------------------
def rot(v, deg):
    r = math.radians(deg)
    return (v[0] * math.cos(r) - v[1] * math.sin(r), v[0] * math.sin(r) + v[1] * math.cos(r))


def bone_json() -> list[dict]:
    out = []
    for name, (parent, wx, wy, wr, length) in BONES.items():
        b = {"name": name}
        if parent:
            b["parent"] = parent
            _, px, py, pr, _ = BONES[parent]
            lx, ly = rot((wx - px, wy - py), -pr)
            lr = wr - pr
        else:
            lx, ly, lr = wx, wy, wr
        if length:
            b["length"] = round(length, 2)
        if abs(lx) > 1e-4:
            b["x"] = round(lx, 2)
        if abs(ly) > 1e-4:
            b["y"] = round(ly, 2)
        if abs(lr) > 1e-4:
            b["rotation"] = round(lr, 3)
        if name.startswith("foot_target"):
            b["color"] = "ff3f00ff"
        out.append(b)
    return out


def attachment_json(s: dict) -> dict:
    w, h = img_size(s["image"])
    _, bx, by, br, _ = BONES[s["bone"]]
    sc = s["scale"]
    if s["anchor"] is None:   # centred on the bone
        cx, cy = bx, by
    else:
        ax, ay = s["anchor"]
        cx = bx + sc * (w / 2 - ax)
        cy = by - sc * (h / 2 - ay)
    lx, ly = rot((cx - bx, cy - by), -br)
    a = {"x": round(lx, 2), "y": round(ly, 2), "rotation": round(-br, 3), "width": w, "height": h}
    if sc != 1.0:
        a["scaleX"] = a["scaleY"] = sc
    if s["attachment"] != s["image"]:
        a["path"] = s["image"]
    return a


# ---------------------------------------------------------------------------
# Animations (sampled from smooth functions -> linear keys)
# ---------------------------------------------------------------------------
TAU = math.tau


def sample(duration: float, fps: int, fn, loop: bool = True):
    """Sample fn(t) into keys; for loops the last key repeats t=0 so it closes cleanly."""
    n = max(2, round(duration * fps))
    keys = []
    for i in range(n + 1):
        t = duration * i / n
        keys.append((round(t, 4), fn(0.0 if (loop and i == n) else t)))
    return keys


def rotate_tl(keys):
    return [{"time": t, "value": round(v, 3)} if t else {"value": round(v, 3)} for t, v in keys]


def xy_tl(keys):
    out = []
    for t, (x, y) in keys:
        k = {"x": round(x, 2), "y": round(y, 2)}
        if t:
            k["time"] = t
        out.append(k)
    return out


def scale_tl(keys):
    return xy_tl(keys)


def ease(x: float) -> float:
    return 0.5 - 0.5 * math.cos(math.pi * max(0.0, min(1.0, x)))


def anim_idle() -> dict:
    T = 2.4
    w = lambda t, ph=0.0: math.sin(TAU * t / T + ph)
    a = {"bones": {}, "slots": {}}
    B = a["bones"]
    B["hip"] = {"translate": xy_tl(sample(T, 15, lambda t: (0.0, -16 + 5 * w(t, -1.2))))}
    B["torso"] = {"rotate": rotate_tl(sample(T, 15, lambda t: -2.5 + 1.2 * w(t))),
                  "scale": scale_tl(sample(T, 15, lambda t: (1 + 0.012 * w(t), 1 + 0.018 * w(t))))}
    B["neck"] = {"rotate": rotate_tl(sample(T, 15, lambda t: 1.8 * w(t, 0.6)))}
    B["head"] = {"rotate": rotate_tl(sample(T, 15, lambda t: -3 + 3.0 * w(t, 1.1)))}
    for side, ph in (("f", 0.0), ("b", 0.9)):
        B[f"upper_arm_{side}"] = {"rotate": rotate_tl(sample(T, 15, lambda t, ph=ph: 4 + 2.5 * w(t, ph + 0.4)))}
        B[f"forearm_{side}"] = {"rotate": rotate_tl(sample(T, 15, lambda t, ph=ph: 6 + 3.0 * w(t, ph + 0.9)))}
        B[f"hand_{side}"] = {"rotate": rotate_tl(sample(T, 15, lambda t, ph=ph: 5 + 4.0 * w(t, ph + 1.4)))}
    pulse = lambda t: 1 + 0.12 * w(t, 0.3) + 0.04 * math.sin(TAU * t * 3 / T)
    for side in ("f", "b"):
        B[f"eye_{side}"] = {"scale": scale_tl(sample(T, 15, lambda t: (pulse(t), pulse(t))))}
    # Glow breathing + one blink at ~1.5 s.
    blink0, blink1 = 1.5, 1.62

    def glow_a(t):
        base = 0.78 + 0.22 * w(t, 0.3)
        if blink0 <= t <= blink1:
            base *= 0.25
        return base

    for side in ("f", "b"):
        a["slots"][f"eye_glow_{side}"] = {"rgba": [
            ({"time": t} if t else {}) | {"color": "ffffff" + format(int(glow_a(t) * 255), "02x")}
            for t, _ in sample(T, 15, lambda t: 0)] + [{"time": blink0, "color": "ffffff40"}, {"time": blink1, "color": "ffffff40"}]}
        a["slots"][f"eye_{side}"] = {"attachment": [
            {"name": "eye"}, {"time": blink0, "name": "eye_closed"}, {"time": blink1, "name": "eye"}]}
        a["slots"][f"eye_glow_{side}"]["rgba"].sort(key=lambda k: k.get("time", 0))
    return a


STRIDE = 150.0
LIFT = 70.0


def foot_path(u: float) -> tuple[float, float]:
    """One walk cycle for a foot target, u in [0,1). Stance 0..0.55, swing after."""
    stance = 0.55
    if u < stance:
        x = STRIDE * (1 - 2 * u / stance)
        return (x, 0.0)
    s = (u - stance) / (1 - stance)
    x = -STRIDE + 2 * STRIDE * ease(s)
    return (x, LIFT * math.sin(math.pi * s))


def anim_walk() -> dict:
    T = 0.62
    a = {"bones": {}}
    B = a["bones"]
    B["hip"] = {"translate": xy_tl(sample(T, 30, lambda t: (0.0, -46 + 12 * math.cos(2 * TAU * t / T + math.pi))))}
    B["torso"] = {"rotate": rotate_tl(sample(T, 30, lambda t: -8 + 2 * math.sin(2 * TAU * t / T)))}
    B["neck"] = {"rotate": rotate_tl(sample(T, 30, lambda t: 3 + 2 * math.sin(2 * TAU * t / T + 0.8)))}
    B["head"] = {"rotate": rotate_tl(sample(T, 30, lambda t: 2 - 3 * math.sin(2 * TAU * t / T + 1.3)))}
    for side, ph in (("f", 0.0), ("b", 0.5)):
        B[f"foot_target_{side}"] = {"translate": xy_tl(sample(T, 30, lambda t, ph=ph: foot_path(((t / T) + ph) % 1.0)))}

        def foot_rot(t, ph=ph):
            u = ((t / T) + ph) % 1.0
            if u < 0.55:
                return 0.0
            s = (u - 0.55) / 0.45
            return 22 * math.sin(math.pi * s) - 8 * math.sin(TAU * s)
        B[f"foot_{side}"] = {"rotate": rotate_tl(sample(T, 30, foot_rot))}
        # Arms swing opposite to the same-side leg.
        arm_ph = ph + 0.5
        B[f"upper_arm_{side}"] = {"rotate": rotate_tl(sample(T, 30, lambda t, p=arm_ph: 6 + 26 * math.cos(TAU * (t / T + p))))}
        B[f"forearm_{side}"] = {"rotate": rotate_tl(sample(T, 30, lambda t, p=arm_ph: 18 + 14 * math.cos(TAU * (t / T + p) - 0.6)))}
        B[f"hand_{side}"] = {"rotate": rotate_tl(sample(T, 30, lambda t, p=arm_ph: 10 + 10 * math.cos(TAU * (t / T + p) - 1.2)))}
    return a


def keyed(points, kind="rotate"):
    """Hand-keyed timeline from [(time, value)] with ease-in-out sampling between keys."""
    out = []
    for (t0, v0), (t1, v1) in zip(points, points[1:]):
        steps = max(2, int((t1 - t0) * 30))
        for i in range(steps):
            u = i / steps
            e = ease(u)
            v = (v0 + (v1 - v0) * e) if kind == "rotate" else tuple(a + (b - a) * e for a, b in zip(v0, v1))
            out.append((round(t0 + (t1 - t0) * u, 4), v))
    out.append((points[-1][0], points[-1][1]))
    return rotate_tl(out) if kind == "rotate" else xy_tl(out)


def anim_jump() -> dict:
    B = {}
    B["hip"] = {"translate": keyed([(0, (0, -16)), (0.14, (0, -78)), (0.26, (0, 34)), (0.4, (0, 20))], "xy")}
    B["torso"] = {"rotate": keyed([(0, -3), (0.14, -14), (0.26, 4), (0.4, 0)])}
    B["head"] = {"rotate": keyed([(0, -3), (0.14, -10), (0.26, 8), (0.4, 4)])}
    for side, d in (("f", 1), ("b", -1)):
        B[f"upper_arm_{side}"] = {"rotate": keyed([(0, 4), (0.14, -40), (0.26, 150 if side == "f" else 135), (0.4, 120)])}
        B[f"forearm_{side}"] = {"rotate": keyed([(0, 6), (0.14, 30), (0.26, 10), (0.4, 25)])}
        B[f"foot_target_{side}"] = {"translate": keyed(
            [(0, (0, 0)), (0.14, (0, 0)), (0.26, (d * 20, 30)), (0.4, (d * 30 - 20, 90))], "xy")}
        B[f"foot_{side}"] = {"rotate": keyed([(0, 0), (0.14, 0), (0.26, -25), (0.4, -15)])}
    return {"bones": B}


def anim_fall() -> dict:
    T = 0.8
    B = {}
    w = lambda t, ph=0.0: math.sin(TAU * t / T + ph)
    B["hip"] = {"translate": xy_tl(sample(T, 20, lambda t: (0.0, 24 + 4 * w(t))))}
    B["torso"] = {"rotate": rotate_tl(sample(T, 20, lambda t: 3 + 2 * w(t, 0.5)))}
    B["head"] = {"rotate": rotate_tl(sample(T, 20, lambda t: 10 + 3 * w(t, 1.0)))}
    for side, d, ph in (("f", 1, 0.0), ("b", -1, 1.6)):
        B[f"upper_arm_{side}"] = {"rotate": rotate_tl(sample(T, 20, lambda t, ph=ph, s=side: (128 if s == "f" else 112) + 12 * w(t, ph)))}
        B[f"forearm_{side}"] = {"rotate": rotate_tl(sample(T, 20, lambda t, ph=ph: 22 + 14 * w(t, ph + 0.8)))}
        B[f"hand_{side}"] = {"rotate": rotate_tl(sample(T, 20, lambda t, ph=ph: 12 * w(t, ph + 1.5)))}
        B[f"foot_target_{side}"] = {"translate": xy_tl(sample(T, 20, lambda t, d=d, ph=ph: (d * 28 - 10 + 8 * w(t, ph), 120 + 16 * w(t, ph + 0.7))))}
        B[f"foot_{side}"] = {"rotate": rotate_tl(sample(T, 20, lambda t, ph=ph: -30 + 8 * w(t, ph)))}
    return {"bones": B}


def anim_land() -> dict:
    B = {}
    B["hip"] = {"translate": keyed([(0, (0, 10)), (0.06, (0, -92)), (0.2, (0, -30)), (0.36, (0, -16))], "xy")}
    B["torso"] = {"rotate": keyed([(0, 2), (0.06, -16), (0.36, -3)])}
    B["head"] = {"rotate": keyed([(0, 8), (0.06, -12), (0.2, 2), (0.36, -3)])}
    for side, d in (("f", 1), ("b", -1)):
        B[f"upper_arm_{side}"] = {"rotate": keyed([(0, 110), (0.06, 40), (0.2, -10), (0.36, 4)])}
        B[f"forearm_{side}"] = {"rotate": keyed([(0, 20), (0.06, 35), (0.36, 6)])}
        B[f"foot_target_{side}"] = {"translate": keyed([(0, (d * 25, 50)), (0.05, (d * 22, 0)), (0.36, (0, 0))], "xy")}
    return {"bones": B}


# ---------------------------------------------------------------------------

def build() -> dict:
    skins = {}
    for s in SLOTS:
        skins.setdefault(s["name"], {})[s["attachment"]] = attachment_json(s)
    # Blink attachment on the eye slots.
    for side in ("f", "b"):
        w, h = img_size("eye_closed")
        skins[f"eye_{side}"]["eye_closed"] = {"width": w, "height": h, "scaleX": 0.9 if side == "f" else 0.75,
                                              "scaleY": 0.9 if side == "f" else 0.75}
    slots = []
    for s in SLOTS:
        j = {"name": s["name"], "bone": s["bone"], "attachment": s["attachment"]}
        if s["color"]:
            j["color"] = s["color"]
        if s["blend"]:
            j["blend"] = s["blend"]
        slots.append(j)
    # Spine 4.3 keeps all constraints in one "constraints" list (the old "ik" key is ignored).
    constraints = [{"type": "ik", "name": f"leg_{side}_ik", "bones": [f"thigh_{side}", f"shin_{side}"],
                    "target": f"foot_target_{side}", "bendPositive": False}  # knees point forward (+x)
                   for side in ("f", "b")]
    return {
        "skeleton": {"hash": "doppler", "spine": SPINE_VERSION, "x": -260, "y": -10, "width": 620,
                     "height": round(head_pt("eye_f")[1] + 260), "images": "./images/", "audio": ""},
        "bones": bone_json(),
        "slots": slots,
        "constraints": constraints,
        "skins": [{"name": "default", "attachments": skins}],
        "animations": {"idle": anim_idle(), "walk": anim_walk(), "jump": anim_jump(),
                       "fall": anim_fall(), "land": anim_land()},
    }


def preview(path: Path) -> None:
    """Composite the setup pose (all rotation-0 images) to check placement."""
    pad = 60
    H = int(head_pt("eye_f")[1] + 320)
    W = 900
    canvas = Image.new("RGBA", (W, H), (92, 108, 150, 255))
    ox, oy = W / 2, H - pad  # world origin in canvas px
    for s in SLOTS:
        im = Image.open(IMAGES / f"{s['image']}.png").convert("RGBA")
        sc = s["scale"]
        if sc != 1.0:
            im = im.resize((round(im.width * sc), round(im.height * sc)), Image.LANCZOS)
        _, bx, by, _, _ = BONES[s["bone"]]
        if s["anchor"] is None:
            ax, ay = im.width / 2, im.height / 2
        else:
            ax, ay = s["anchor"][0] * sc, s["anchor"][1] * sc
        if s["color"]:
            r, g, b, a = (int(s["color"][i:i + 2], 16) / 255 for i in (0, 2, 4, 6))
            px = im.load()
            for yy in range(im.height):
                for xx in range(im.width):
                    p = px[xx, yy]
                    px[xx, yy] = (int(p[0] * r), int(p[1] * g), int(p[2] * b), int(p[3] * a))
        x = int(ox + bx - ax)
        y = int(oy - by - ay)
        if s["blend"] == "additive":
            layer = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
            layer.alpha_composite(im, (x, y))
            base = canvas.convert("RGB")
            from PIL import ImageChops
            lay = Image.new("RGB", canvas.size, (0, 0, 0))
            lay.paste(layer, mask=layer.split()[3])
            canvas = ImageChops.add(base, lay).convert("RGBA")
        else:
            canvas.alpha_composite(im, (max(x, 0), max(y, 0)))
    canvas.save(path)


def main() -> None:
    data = build()
    OUT_JSON.write_text(json.dumps(data, indent=1))
    (ART / "preview").mkdir(exist_ok=True)
    preview(ART / "preview/setup_pose.png")
    print(f"wrote {OUT_JSON.relative_to(ROOT)}: {len(data['bones'])} bones, {len(data['slots'])} slots, "
          f"animations={list(data['animations'])}")


if __name__ == "__main__":
    main()
