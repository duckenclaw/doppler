#!/usr/bin/env python3
"""Golem Spine rig: skeleton + animations as Spine 4.3 JSON (shared code: spine_rig.py).

Huge boulder body, tiny head with a hinged jaw, giant arms, short stumpy legs
with IK. A hidden `ball` slot and four `dust` puffs drive the rolling-boulder
transform: crouch and hug the knees -> dust burst -> swap to the ball.

Animations: idle, walk, slam, uppercut, roar, to_ball, ball_roll, from_ball.

Run from the repo root:  python3 tools/spine/golem_rig.py
"""
from __future__ import annotations

import json
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from spine_rig import (DOWN, TAU, UP, Rig, attachment_keys, keyed, rgba_keys,  # noqa: E402
                       rotate_tl, sample, scale_tl, xy_tl, ease)

ROOT = Path(__file__).resolve().parents[2]
ART = ROOT / "art/spine/golem"
OUT_JSON = ART / "golem.json"

ARM_SCALE = 0.72      # still gorilla-long: knuckles hang near the knees
LEG_SCALE = 0.9       # short, thick, stumpy
JAW_SCALE = 0.85
BALL_SCALE = 1.3
DUST_SCALE = 0.9
BACK_TINT = "a6a6aeff"
WORLD_SCALE = 1.3     # root scale: ~1.4x Doppler's height, ~4x his width
LEG_SPREAD = 230.0    # wide stance: legs sit under the torso's sides

# Joint pixels inside each image (x right, y down), measured from the parts.
J = {
    "torso": {"waist": (634, 860), "neck": (770, 92), "shoulder_f": (235, 235), "shoulder_b": (1055, 235)},
    "pelvis": {"centre": (282, 150)},
    "head": {"neck": (200, 296), "hinge": (96, 286)},
    "jaw": {"hinge": (48, 50)},
    "upper_arm": {"top": (188, 110), "bot": (188, 720)},
    "forearm": {"top": (210, 110), "bot": (250, 640)},
    "fist": {"wrist": (310, 70)},
    "thigh": {"top": (206, 90), "bot": (206, 360)},
    "shin": {"top": (174, 80), "bot": (174, 330)},
    "foot": {"ankle": (240, 70), "sole_y": 355},
}


def seg(name, scale):
    (x0, y0), (x1, y1) = J[name]["top"], J[name]["bot"]
    return math.hypot(x1 - x0, y1 - y0) * scale


# ---- world layout -------------------------------------------------------------
ANKLE_Y = (J["foot"]["sole_y"] - J["foot"]["ankle"][1]) * LEG_SCALE
SHIN_L, THIGH_L = seg("shin", LEG_SCALE), seg("thigh", LEG_SCALE)
KNEE_Y = ANKLE_Y + SHIN_L
HIP_Y = KNEE_Y + THIGH_L
WAIST = (0.0, HIP_Y + 70.0)


def torso_pt(key):
    ix, iy = J["torso"][key]
    wx, wy = J["torso"]["waist"]
    return (WAIST[0] + ix - wx, WAIST[1] + wy - iy)


NECK = torso_pt("neck")
HEAD_TOP_Y = NECK[1] + J["head"]["neck"][1]
UA, FA = seg("upper_arm", ARM_SCALE), seg("forearm", ARM_SCALE)
BALL_R = 405 * BALL_SCALE

rig = Rig(ART / "images")
rig.bones["root"] = (None, 0.0, 0.0, 0.0, 0.0, {"scaleX": WORLD_SCALE, "scaleY": WORLD_SCALE})
rig.bone("hip", "root", 0, HIP_Y)
rig.bone("torso", "hip", *WAIST, UP, NECK[1] - WAIST[1])
rig.bone("head", "torso", *NECK, UP, 200)
hinge = (NECK[0] + J["head"]["hinge"][0] - J["head"]["neck"][0], NECK[1] + J["head"]["neck"][1] - J["head"]["hinge"][1])
rig.bone("jaw", "head", *hinge, 0.0, 180)
for side in ("f", "b"):
    sx, sy = torso_pt(f"shoulder_{side}")
    rig.bone(f"upper_arm_{side}", "torso", sx, sy, DOWN, UA)
    rig.bone(f"forearm_{side}", f"upper_arm_{side}", sx, sy - UA, DOWN, FA)
    rig.bone(f"fist_{side}", f"forearm_{side}", sx, sy - UA - FA, DOWN, 150)
    hx = -LEG_SPREAD if side == "f" else LEG_SPREAD
    rig.bone(f"thigh_{side}", "hip", hx, HIP_Y, DOWN, THIGH_L)
    rig.bone(f"shin_{side}", f"thigh_{side}", hx, KNEE_Y, DOWN, SHIN_L)
    rig.bone(f"foot_target_{side}", "root", hx, ANKLE_Y, color="ff3f00ff")
    rig.bone(f"foot_{side}", f"foot_target_{side}", hx, ANKLE_Y, 0.0, 120)
rig.bone("ball", "root", 0, BALL_R, 0.0, 0.0, color="c08040ff")
DUST_POS = [(-420, 150), (430, 170), (-60, 330), (180, 560)]
for i, (x, y) in enumerate(DUST_POS):
    rig.bone(f"dust_{i}", "root", x, y)


def arm(side, tint):
    rig.slot(f"upper_arm_{side}", f"upper_arm_{side}", "upper_arm", J["upper_arm"]["top"], ARM_SCALE, tint)
    rig.slot(f"forearm_{side}", f"forearm_{side}", "forearm", J["forearm"]["top"], ARM_SCALE, tint)
    rig.slot(f"fist_{side}", f"fist_{side}", "fist", J["fist"]["wrist"], ARM_SCALE, tint)


def leg(side, tint):
    rig.slot(f"thigh_{side}", f"thigh_{side}", "thigh", J["thigh"]["top"], LEG_SCALE, tint)
    rig.slot(f"shin_{side}", f"shin_{side}", "shin", J["shin"]["top"], LEG_SCALE, tint)
    rig.slot(f"foot_{side}", f"foot_{side}", "foot", J["foot"]["ankle"], LEG_SCALE, tint)


# Draw order: far arm/leg, pelvis, torso, jaw, head, near leg, near arm, ball, dust on top.
arm("b", BACK_TINT)
leg("b", BACK_TINT)
rig.slot("pelvis", "hip", "pelvis", J["pelvis"]["centre"])
rig.slot("torso", "torso", "torso", J["torso"]["waist"])
rig.slot("jaw", "jaw", "jaw", J["jaw"]["hinge"], JAW_SCALE)
rig.slot("head", "head", "head", J["head"]["neck"])
leg("f", None)
arm("f", None)
rig.slot("ball", "ball", "ball", None, BALL_SCALE, visible=False)
for i in range(len(DUST_POS)):
    rig.slot(f"dust_{i}", f"dust_{i}", "dust", None, DUST_SCALE, attachment="dust", visible=False)

BODY_SLOTS = [s["name"] for s in rig.slots if not s["name"].startswith(("ball", "dust"))]
BODY_ATTACH = {s["name"]: s["attachment"] for s in rig.slots}


# ---- animation helpers ----------------------------------------------------------

def body_visible(t: float, on: bool) -> dict:
    return {n: {"attachment": attachment_keys([(t, BODY_ATTACH[n] if on else None)])} for n in BODY_SLOTS}


def dust_burst(t0: float, slots: dict) -> None:
    """Puffs pop in, swell and fade, staggered."""
    for i in range(len(DUST_POS)):
        s = t0 + 0.04 * i
        slots[f"dust_{i}"] = {
            "attachment": attachment_keys([(0, None), (s, "dust"), (s + 0.55, None)]),
            "rgba": rgba_keys([(0, 0.0), (s, 0.95), (s + 0.2, 0.85), (s + 0.55, 0.0)]),
        }


def dust_bones(t0: float, bones: dict) -> None:
    for i, (x, y) in enumerate(DUST_POS):
        s = t0 + 0.04 * i
        d = 1 if x >= 0 else -1
        bones[f"dust_{i}"] = {
            "scale": keyed([(0, (0.3, 0.3)), (s, (0.3, 0.3)), (s + 0.18, (1.1, 1.0)), (s + 0.55, (1.6, 1.35))], "xy"),
            "translate": keyed([(0, (0, 0)), (s, (0, 0)), (s + 0.55, (d * 90, 70))], "xy"),
            "rotate": keyed([(0, 0), (s, 0), (s + 0.55, d * -14)]),
        }


def crouch_pose(t: float) -> dict:
    """Bone offsets for the 'hug the knees' crouch, blended by t in [0,1]."""
    e = ease(t)
    return {
        # Body curls forward over the knees; upper arms reach down in front, forearms
        # curl back towards the shins so the fists wrap around the knees.
        "hip": (0, -420 * e), "torso": -42 * e, "head": -24 * e, "jaw": 0,
        "upper_arm": 82 * e, "forearm": -112 * e, "fist": -25 * e,
    }


# ---- animations -----------------------------------------------------------------

def anim_idle():
    T = 3.2
    w = lambda t, ph=0.0: math.sin(TAU * t / T + ph)
    B = {
        "hip": {"translate": xy_tl(sample(T, 12, lambda t: (0, -18 + 7 * w(t, -1.0))))},
        "torso": {"rotate": rotate_tl(sample(T, 12, lambda t: -1.5 + 1.2 * w(t))),
                  "scale": scale_tl(sample(T, 12, lambda t: (1 + 0.010 * w(t), 1 + 0.016 * w(t))))},
        "head": {"rotate": rotate_tl(sample(T, 12, lambda t: 2.5 * w(t, 0.9)))},
        # A slow chew / grumble: the jaw drops a little twice per loop.
        "jaw": {"rotate": keyed([(0, 0), (1.1, 0), (1.35, -9), (1.6, -2), (1.8, -7), (2.1, 0), (T, 0)])},
    }
    for side, ph in (("f", 0.0), ("b", 1.1)):
        B[f"upper_arm_{side}"] = {"rotate": rotate_tl(sample(T, 12, lambda t, ph=ph: 3 + 2.5 * w(t, ph + 0.4)))}
        B[f"forearm_{side}"] = {"rotate": rotate_tl(sample(T, 12, lambda t, ph=ph: 5 + 3 * w(t, ph + 0.9)))}
        B[f"fist_{side}"] = {"rotate": rotate_tl(sample(T, 12, lambda t, ph=ph: 2 * w(t, ph + 1.4)))}
    return {"bones": B}


STRIDE, LIFT = 170.0, 50.0


def heavy_foot(u):
    stance = 0.6
    if u < stance:
        return (STRIDE * (1 - 2 * u / stance), 0.0)
    s = (u - stance) / (1 - stance)
    return (-STRIDE + 2 * STRIDE * ease(s), LIFT * math.sin(math.pi * s))


def anim_walk():
    T = 1.15
    B = {}
    # Heavy: the body drops hard at each footfall, sways side to side.
    B["hip"] = {"translate": xy_tl(sample(T, 30, lambda t: (0, -40 - 22 * abs(math.cos(TAU * t / T)) ** 3)))}
    B["torso"] = {"rotate": rotate_tl(sample(T, 30, lambda t: -4 + 3.5 * math.sin(TAU * t / T)))}
    B["head"] = {"rotate": rotate_tl(sample(T, 30, lambda t: 2 - 2.5 * math.sin(TAU * t / T + 0.6)))}
    for side, ph in (("f", 0.0), ("b", 0.5)):
        B[f"foot_target_{side}"] = {"translate": xy_tl(sample(T, 30, lambda t, ph=ph: heavy_foot(((t / T) + ph) % 1)))}
        arm_ph = ph + 0.5
        B[f"upper_arm_{side}"] = {"rotate": rotate_tl(sample(T, 30, lambda t, p=arm_ph: 5 + 14 * math.cos(TAU * (t / T + p))))}
        B[f"forearm_{side}"] = {"rotate": rotate_tl(sample(T, 30, lambda t, p=arm_ph: 10 + 8 * math.cos(TAU * (t / T + p) - 0.7)))}
        B[f"fist_{side}"] = {"rotate": rotate_tl(sample(T, 30, lambda t, p=arm_ph: 6 * math.cos(TAU * (t / T + p) - 1.3)))}
    return {"bones": B}


def anim_slam():
    """Both fists overhead, roar, then smash down in front."""
    B = {
        "hip": {"translate": keyed([(0, (0, -18)), (0.35, (0, 10)), (0.48, (0, -110)), (0.7, (0, -90)), (1.0, (0, -18))], "xy")},
        "torso": {"rotate": keyed([(0, -1.5), (0.35, 10), (0.48, -24), (0.7, -20), (1.0, -1.5)])},
        "head": {"rotate": keyed([(0, 0), (0.35, 14), (0.48, -10), (1.0, 0)])},
        "jaw": {"rotate": keyed([(0, 0), (0.25, -28), (0.48, -32), (0.62, -8), (1.0, 0)])},
    }
    for side, lag in (("f", 0.0), ("b", 0.02)):
        B[f"upper_arm_{side}"] = {"rotate": keyed([(0, 3), (0.35 + lag, 195), (0.48 + lag, 55), (0.7, 50), (1.0, 3)])}
        B[f"forearm_{side}"] = {"rotate": keyed([(0, 5), (0.35 + lag, 30), (0.48 + lag, -5), (0.7, 0), (1.0, 5)])}
        B[f"fist_{side}"] = {"rotate": keyed([(0, 0), (0.35, 20), (0.48, -15), (1.0, 0)])}
    return {"bones": B}


def anim_uppercut():
    """Near fist swings up from behind; body twists up into it."""
    B = {
        "hip": {"translate": keyed([(0, (0, -18)), (0.3, (0, -90)), (0.45, (0, 30)), (0.9, (0, -18))], "xy")},
        "torso": {"rotate": keyed([(0, -1.5), (0.3, -14), (0.45, 12), (0.9, -1.5)])},
        "head": {"rotate": keyed([(0, 0), (0.3, -8), (0.45, 12), (0.9, 0)])},
        "jaw": {"rotate": keyed([(0, 0), (0.42, 0), (0.5, -18), (0.9, 0)])},
        "upper_arm_f": {"rotate": keyed([(0, 3), (0.3, -45), (0.45, 165), (0.62, 150), (0.9, 3)])},
        "forearm_f": {"rotate": keyed([(0, 5), (0.3, 40), (0.45, 25), (0.9, 5)])},
        "fist_f": {"rotate": keyed([(0, 0), (0.3, 30), (0.45, -10), (0.9, 0)])},
        "upper_arm_b": {"rotate": keyed([(0, 3), (0.3, 25), (0.45, -20), (0.9, 3)])},
    }
    return {"bones": B}


def anim_roar():
    """Showcase for the jaw: head tips back, mouth gapes, body puffs up."""
    B = {
        "hip": {"translate": keyed([(0, (0, -18)), (0.25, (0, -50)), (0.45, (0, 15)), (1.0, (0, 10)), (1.3, (0, -18))], "xy")},
        "torso": {"rotate": keyed([(0, -1.5), (0.25, -10), (0.45, 9), (1.0, 7), (1.3, -1.5)]),
                  "scale": keyed([(0, (1, 1)), (0.45, (1.05, 1.06)), (1.0, (1.04, 1.05)), (1.3, (1, 1))], "xy")},
        "head": {"rotate": keyed([(0, 0), (0.25, -10), (0.45, 22), (1.0, 18), (1.3, 0)])},
        "jaw": {"rotate": rotate_tl(
            [(round(t, 3), v) for t, v in [(0, 0), (0.25, 0)]] +
            [(round(0.45 + i * 0.05, 3), -38 + 4 * math.sin(i * 1.7)) for i in range(11)] +
            [(1.3, 0)])},
    }
    # Arms pulled back and slightly out, chest pushed forward.
    for side, d in (("f", 1), ("b", -1)):
        B[f"upper_arm_{side}"] = {"rotate": keyed([(0, 3), (0.25, 12), (0.45, -32 + 4 * d), (1.0, -28 + 4 * d), (1.3, 3)])}
        B[f"forearm_{side}"] = {"rotate": keyed([(0, 5), (0.45, 28), (1.0, 24), (1.3, 5)])}
        B[f"fist_{side}"] = {"rotate": keyed([(0, 0), (0.45, 15), (1.0, 12), (1.3, 0)])}
    return {"bones": B}


def anim_to_ball():
    """Crouch, hug the knees, dust burst, become the ball."""
    T_CROUCH, T_SWAP, T_END = 0.5, 0.62, 1.1
    B, S = {}, {}
    pts = [(0, 0.0), (T_CROUCH, 1.0), (T_SWAP, 1.05)]
    B["hip"] = {"translate": keyed([(t, crouch_pose(v)["hip"]) for t, v in pts], "xy")}
    for bone in ("torso", "head"):
        B[bone] = {"rotate": keyed([(t, crouch_pose(v)[bone]) for t, v in pts])}
    for side in ("f", "b"):
        for part in ("upper_arm", "forearm", "fist"):
            B[f"{part}_{side}"] = {"rotate": keyed([(t, crouch_pose(v)[part]) for t, v in pts])}
    S.update(body_visible(T_SWAP, False))
    S["ball"] = {"attachment": attachment_keys([(0, None), (T_SWAP, "ball")])}
    B["ball"] = {"scale": keyed([(0, (0.7, 0.7)), (T_SWAP, (0.7, 0.7)), (T_SWAP + 0.1, (1.12, 0.9)),
                                 (T_SWAP + 0.22, (0.95, 1.05)), (T_END, (1, 1))], "xy"),
                 "translate": keyed([(0, (0, -40)), (T_SWAP, (0, -40)), (T_SWAP + 0.1, (0, -70)), (T_END, (0, 0))], "xy")}
    dust_bones(T_SWAP - 0.1, B)
    dust_burst(T_SWAP - 0.1, S)
    return {"bones": B, "slots": S}


def anim_ball_roll():
    """Rolling boulder loop (rolls to the right = clockwise)."""
    T = 0.7
    S = body_visible(0, False)
    S["ball"] = {"attachment": attachment_keys([(0, "ball")])}
    B = {"ball": {
        "rotate": rotate_tl([(0, 0), (round(T / 2, 4), -180), (T, -359.9)]),
        "translate": xy_tl(sample(T, 20, lambda t: (0, 14 * abs(math.sin(TAU * t / T)))))}}
    return {"bones": B, "slots": S}


def anim_from_ball():
    """Dust burst, the ball unfolds back into the crouch, then he stands up."""
    T_SWAP, T_END = 0.12, 0.85
    B, S = {}, {}
    S.update({n: {"attachment": attachment_keys([(0, None), (T_SWAP, BODY_ATTACH[n])])} for n in BODY_SLOTS})
    S["ball"] = {"attachment": attachment_keys([(0, "ball"), (T_SWAP, None)])}
    B["ball"] = {"scale": keyed([(0, (1, 1)), (T_SWAP, (1.15, 0.85))], "xy")}
    pts = [(0, 1.0), (T_SWAP, 1.0), (0.35, 0.9), (T_END, 0.0)]
    B["hip"] = {"translate": keyed([(t, crouch_pose(v)["hip"]) for t, v in pts], "xy")}
    for bone in ("torso", "head"):
        B[bone] = {"rotate": keyed([(t, crouch_pose(v)[bone]) for t, v in pts])}
    for side in ("f", "b"):
        for part in ("upper_arm", "forearm", "fist"):
            B[f"{part}_{side}"] = {"rotate": keyed([(t, crouch_pose(v)[part]) for t, v in pts])}
    B["jaw"] = {"rotate": keyed([(0, 0), (0.5, 0), (0.62, -14), (T_END, 0)])}
    dust_bones(0.0, B)
    dust_burst(0.0, S)
    return {"bones": B, "slots": S}


def main() -> None:
    constraints = [{"type": "ik", "name": f"leg_{side}_ik", "bones": [f"thigh_{side}", f"shin_{side}"],
                    "target": f"foot_target_{side}", "bendPositive": False}
                   for side in ("f", "b")]
    anims = {"idle": anim_idle(), "walk": anim_walk(), "slam": anim_slam(), "uppercut": anim_uppercut(),
             "roar": anim_roar(), "to_ball": anim_to_ball(), "ball_roll": anim_ball_roll(),
             "from_ball": anim_from_ball()}
    height = round(HEAD_TOP_Y + 80)
    data = rig.skeleton_json("golem", anims, constraints,
                             bounds=(-900 * WORLD_SCALE, -10, 1800 * WORLD_SCALE, height * WORLD_SCALE))
    OUT_JSON.write_text(json.dumps(data, indent=1))
    (ART / "preview").mkdir(exist_ok=True)
    rig.preview(ART / "preview/setup_pose.png", size=(2000, height + 160))
    print(f"wrote {OUT_JSON.relative_to(ROOT)}: {len(data['bones'])} bones, {len(data['slots'])} slots, "
          f"animations={list(anims)}, height={height}")


if __name__ == "__main__":
    main()
