#!/usr/bin/env python3
"""Doppler Spine rig: skeleton + animations as Spine 4.3 JSON.

The rig is described in world coordinates (see spine_rig.Rig). Writes
art/spine/doppler/doppler.json and a setup-pose preview PNG.

Run from the repo root:  python3 tools/spine/doppler_rig.py
"""
from __future__ import annotations

import json
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from spine_rig import DOWN, TAU, UP, Rig, ease, keyed, rotate_tl, sample, scale_tl, xy_tl  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
ART = ROOT / "art/spine/doppler"
OUT_JSON = ART / "doppler.json"

ARM_SCALE = 0.8      # the generated arms are very long; scale them down a bit
NECK_SCALE = 0.62    # same for the neck stalk
BACK_TINT = "a9a9b8ff"   # back-side limbs: dims the white outline to read as depth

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



def head_pt(key: str) -> tuple[float, float]:
    ix, iy = J["head"][key]
    hx, hy = J["head"]["neck"]
    return (NECK_TOP[0] + (ix - hx), NECK_TOP[1] + (hy - iy))


rig = Rig(ART / "images")
rig.bone("hip", "root", 0.0, HIP_Y)
rig.bone("torso", "hip", WAIST[0], WAIST[1], UP, NECK_BASE[1] - WAIST[1])
rig.bone("neck", "torso", NECK_BASE[0], NECK_BASE[1],
         math.degrees(math.atan2(NECK_TOP[1] - NECK_BASE[1], NECK_TOP[0] - NECK_BASE[0])),
         math.dist(NECK_BASE, NECK_TOP))
rig.bone("head", "neck", NECK_TOP[0], NECK_TOP[1], UP, 300.0)
for e in ("eye_f", "eye_b"):
    rig.bone(e, "head", *head_pt(e))
for side in ("f", "b"):
    sx, sy = torso_pt(f"shoulder_{side}")
    ua, fa = seg_len("upper_arm", ARM_SCALE), seg_len("forearm", ARM_SCALE)
    rig.bone(f"upper_arm_{side}", "torso", sx, sy, DOWN, ua)
    rig.bone(f"forearm_{side}", f"upper_arm_{side}", sx, sy - ua, DOWN, fa)
    rig.bone(f"hand_{side}", f"forearm_{side}", sx, sy - ua - fa, DOWN, 60.0)
    hx = J["pelvis"][f"hip_{side}"][0] - J["pelvis"]["socket"][0]   # leg socket on the pelvis
    rig.bone(f"thigh_{side}", "hip", hx, HIP_Y, DOWN, seg_len("thigh"))
    rig.bone(f"shin_{side}", f"thigh_{side}", hx, KNEE_Y, DOWN, seg_len("shin"))
    rig.bone(f"foot_target_{side}", "root", hx, ANKLE_Y, color="ff3f00ff")
    rig.bone(f"foot_{side}", f"foot_target_{side}", hx, ANKLE_Y, 0.0, 80.0)


def limb_slots(side: str, tint: str | None) -> None:
    rig.slot(f"upper_arm_{side}", f"upper_arm_{side}", "upper_arm", J["upper_arm"]["top"], ARM_SCALE, tint)
    rig.slot(f"forearm_{side}", f"forearm_{side}", "forearm", J["forearm"]["top"], ARM_SCALE, tint)
    rig.slot(f"hand_{side}", f"hand_{side}", "hand", J["hand"]["wrist"], ARM_SCALE, tint)


def leg_slots(side: str, tint: str | None) -> None:
    rig.slot(f"thigh_{side}", f"thigh_{side}", "thigh", J["thigh"]["top"], 1.0, tint)
    rig.slot(f"shin_{side}", f"shin_{side}", "shin", J["shin"]["top"], 1.0, tint)
    rig.slot(f"foot_{side}", f"foot_{side}", "foot", J["foot"]["ankle"], 1.0, tint)


# Draw order: far limbs, body, head + eyes, near limbs.
limb_slots("b", BACK_TINT)
leg_slots("b", BACK_TINT)
rig.slot("neck", "neck", "neck", J["neck"]["bot"], NECK_SCALE)
rig.slot("pelvis", "hip", "pelvis", J["pelvis"]["socket"])
rig.slot("torso", "torso", "torso", J["torso"]["waist"])
rig.slot("head", "head", "head", J["head"]["neck"])
rig.slot("eye_b", "eye_b", "eye", None, 0.82)
rig.slot("eye_f", "eye_f", "eye", None, 1.0)
rig.slot("eye_glow_b", "eye_b", "eye_glow", None, 1.25, blend="additive")
rig.slot("eye_glow_f", "eye_f", "eye_glow", None, 1.5, blend="additive")
leg_slots("f", None)
limb_slots("f", None)
# Blink attachment on the eye slots.
for side, sc in (("f", 0.9), ("b", 0.75)):
    w, h = rig.img_size("eye_closed")
    rig.extra_attachments[f"eye_{side}"] = {"eye_closed": {"width": w, "height": h, "scaleX": sc, "scaleY": sc}}


# ---------------------------------------------------------------------------
# Animations (sampled from smooth functions -> linear keys)
# ---------------------------------------------------------------------------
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

def main() -> None:
    constraints = [{"type": "ik", "name": f"leg_{side}_ik", "bones": [f"thigh_{side}", f"shin_{side}"],
                    "target": f"foot_target_{side}", "bendPositive": False}  # knees point forward (+x)
                   for side in ("f", "b")]
    anims = {"idle": anim_idle(), "walk": anim_walk(), "jump": anim_jump(), "fall": anim_fall(), "land": anim_land()}
    data = rig.skeleton_json("doppler", anims, constraints,
                             bounds=(-260, -10, 620, round(head_pt("eye_f")[1] + 260)))
    OUT_JSON.write_text(json.dumps(data, indent=1))
    (ART / "preview").mkdir(exist_ok=True)
    rig.preview(ART / "preview/setup_pose.png", size=(900, int(head_pt("eye_f")[1] + 320)))
    print(f"wrote {OUT_JSON.relative_to(ROOT)}: {len(data['bones'])} bones, {len(data['slots'])} slots, "
          f"animations={list(data['animations'])}")


if __name__ == "__main__":
    main()
