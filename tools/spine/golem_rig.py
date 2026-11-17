#!/usr/bin/env python3
"""Golem Spine rig (v2, mossy fairy-tale look): skeleton + animations as Spine 4.3 JSON.

Body plan: short thin splayed legs (IK) -> small pelvis -> belly -> big chest;
a blocky head sunk low in front of the chest with a hinged jaw; huge mossy
boulder shoulder pads on the chest corners, each carrying a long segmented arm
whose giant fist rests on the ground. A hidden `ball` slot and four `dust`
puffs drive the rolling-boulder transform (crouch, hug the knees, dust, ball).

Near limbs are on the screen-left and drawn over the body; far limbs are on the
screen-right, drawn behind and tinted darker (same convention as Doppler).

Animations: idle, walk, slam, uppercut, roar, to_ball, ball_roll, from_ball.

Run from the repo root:  python3 tools/spine/golem_rig.py
"""
from __future__ import annotations

import json
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from spine_rig import (DOWN, TAU, UP, Rig, attachment_keys, ease, keyed,  # noqa: E402
                       rgba_keys, rot, rotate_tl, sample, scale_tl, xy_tl)

ROOT = Path(__file__).resolve().parents[2]
ART = ROOT / "art/spine/golem"
OUT_JSON = ART / "golem.json"

WORLD_SCALE = 1.5     # root scale: ~1.4x Doppler's height, ~5x his width
LEG_SCALE = 0.6       # short, thin, splayed
ARM_SCALE = 1.16      # long enough for the fists to rest on the ground
FIST_SCALE = 0.95     # fists slightly smaller than the arm scale so the legs stay visible
HEAD_SCALE = 0.68
SHOULDER_SCALE = 0.78
PELVIS_SCALE = 0.85
BELLY_SCALE = 0.9
BALL_SCALE = 2.2
DUST_SCALE = 0.85
BACK_TINT = "a3a3a3ff"
LEG_SPREAD = 200.0
SHOULDER_X = 470.0
ARM_SPLAY = 16.0      # upper arms bow outward from the shoulders...
ELBOW_IN = -4.0       # ...forearms keep a slight outward lean: fists planted wide

# Joint pixels inside each image (x right, y down), measured from the parts.
J = {
    "pelvis": {"centre": (271, 210)},
    "belly": {"base": (334, 470)},
    "chest": {"base": (540, 590), "head": (560, 330), "shoulder_f": (120, 175), "shoulder_b": (960, 175)},
    "head": {"base": (340, 555), "hinge": (120, 540)},
    "jaw": {"hinge": (80, 55)},
    "shoulder": {"socket": (410, 360)},
    "upper_arm": {"top": (177, 95), "bot": (177, 505)},
    "forearm": {"top": (240, 95), "bot": (245, 560)},
    "fist": {"wrist": (330, 95)},
    "thigh": {"top": (137, 60), "bot": (137, 420)},
    "shin": {"top": (132, 55), "bot": (132, 410)},
    "foot": {"ankle": (215, 75), "sole_y": 355},
}


def seg(name, scale):
    (x0, y0), (x1, y1) = J[name]["top"], J[name]["bot"]
    return math.hypot(x1 - x0, y1 - y0) * scale


def pin(part, key, origin, scale, at_key):
    """World point of J[part][key], given J[part][at_key] sits at `origin`."""
    (ix, iy), (ax, ay) = J[part][key], J[part][at_key]
    return (origin[0] + (ix - ax) * scale, origin[1] - (iy - ay) * scale)


# ---- world layout -------------------------------------------------------------
ANKLE_Y = (J["foot"]["sole_y"] - J["foot"]["ankle"][1]) * LEG_SCALE
SHIN_L, THIGH_L = seg("shin", LEG_SCALE), seg("thigh", LEG_SCALE)
KNEE_Y = ANKLE_Y + SHIN_L
HIP_Y = KNEE_Y + THIGH_L
BELLY_BASE = (0.0, HIP_Y + 150.0)
CHEST_BASE = (0.0, HIP_Y + 470.0)
HEAD_BASE = pin("chest", "head", CHEST_BASE, 1.0, "base")
HEAD_BASE = (HEAD_BASE[0] + 40.0, HEAD_BASE[1])
JAW_HINGE = pin("head", "hinge", HEAD_BASE, HEAD_SCALE, "base")
UA, FA = seg("upper_arm", ARM_SCALE), seg("forearm", ARM_SCALE)
BALL_R = 258 * BALL_SCALE
TOP_Y = CHEST_BASE[1] + (J["chest"]["base"][1] - 16)

rig = Rig(ART / "images")
rig.bones["root"] = (None, 0.0, 0.0, 0.0, 0.0, {"scaleX": WORLD_SCALE, "scaleY": WORLD_SCALE})
rig.bone("hip", "root", 0, HIP_Y)
rig.bone("torso", "hip", *BELLY_BASE, UP, CHEST_BASE[1] - BELLY_BASE[1])
rig.bone("chest", "torso", *CHEST_BASE, UP, 500)
rig.bone("head", "chest", *HEAD_BASE, UP, 300)
rig.bone("jaw", "head", *JAW_HINGE, 0.0, 300)
INWARD = {"f": 1, "b": -1}   # rotation sign that swings an arm towards the body's centre line
ARM_ROT = {}                 # side -> (upper arm, forearm) world rotation in the setup pose
for side in ("f", "b"):
    k = INWARD[side]
    sx = -SHOULDER_X if side == "f" else SHOULDER_X
    sy = pin("chest", f"shoulder_{side}", CHEST_BASE, 1.0, "base")[1]
    ua_r, fa_r = DOWN - k * ARM_SPLAY, DOWN + k * ELBOW_IN
    ARM_ROT[side] = (ua_r, fa_r)
    s0 = (sx, sy - 110)          # arm top tucked under the shoulder pad
    e = (s0[0] + UA * math.cos(math.radians(ua_r)), s0[1] + UA * math.sin(math.radians(ua_r)))
    wr = (e[0] + FA * math.cos(math.radians(fa_r)), e[1] + FA * math.sin(math.radians(fa_r)))
    rig.bone(f"shoulder_{side}", "chest", sx, sy, DOWN, 80)
    rig.bone(f"upper_arm_{side}", f"shoulder_{side}", *s0, ua_r, UA)
    rig.bone(f"forearm_{side}", f"upper_arm_{side}", *e, fa_r, FA)
    rig.bone(f"fist_{side}", f"forearm_{side}", *wr, fa_r, 200)
    hx = -LEG_SPREAD if side == "f" else LEG_SPREAD
    rig.bone(f"thigh_{side}", "hip", hx, HIP_Y, DOWN, THIGH_L)
    rig.bone(f"shin_{side}", f"thigh_{side}", hx, KNEE_Y, DOWN, SHIN_L)
    rig.bone(f"foot_target_{side}", "root", hx, ANKLE_Y, color="ff3f00ff")
    rig.bone(f"foot_{side}", f"foot_target_{side}", hx, ANKLE_Y, 0.0, 120)
rig.bone("ball", "root", 0, BALL_R, 0.0, 0.0, color="c08040ff")
DUST_POS = [(-520, 160), (540, 180), (-80, 360), (220, 620)]
for i, (x, y) in enumerate(DUST_POS):
    rig.bone(f"dust_{i}", "root", x, y)


def arm(side, tint):
    # Limb art is drawn hanging straight down: rotate it by the bone's angle from DOWN.
    ua_r, fa_r = ARM_ROT[side]
    rig.slot(f"upper_arm_{side}", f"upper_arm_{side}", "upper_arm", J["upper_arm"]["top"], ARM_SCALE, tint,
             rotation=ua_r - DOWN)
    rig.slot(f"forearm_{side}", f"forearm_{side}", "forearm", J["forearm"]["top"], ARM_SCALE, tint,
             rotation=fa_r - DOWN)
    rig.slot(f"fist_{side}", f"fist_{side}", "fist", J["fist"]["wrist"], FIST_SCALE, tint, rotation=fa_r - DOWN)
    rig.slot(f"shoulder_{side}", f"shoulder_{side}", "shoulder", J["shoulder"]["socket"], SHOULDER_SCALE, tint)


def leg(side, tint):
    rig.slot(f"thigh_{side}", f"thigh_{side}", "thigh", J["thigh"]["top"], LEG_SCALE, tint)
    rig.slot(f"shin_{side}", f"shin_{side}", "shin", J["shin"]["top"], LEG_SCALE, tint)
    rig.slot(f"foot_{side}", f"foot_{side}", "foot", J["foot"]["ankle"], LEG_SCALE, tint)


# Draw order: far arm + pad, far leg, pelvis, belly, chest, jaw, head, near leg, near arm + pad.
arm("b", BACK_TINT)
leg("b", BACK_TINT)
rig.slot("pelvis", "hip", "pelvis", J["pelvis"]["centre"], PELVIS_SCALE)
rig.slot("belly", "torso", "belly", J["belly"]["base"], BELLY_SCALE)
rig.slot("chest", "chest", "chest", J["chest"]["base"])
rig.slot("jaw", "jaw", "jaw", J["jaw"]["hinge"], HEAD_SCALE)
rig.slot("head", "head", "head", J["head"]["base"], HEAD_SCALE)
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
            "translate": keyed([(0, (0, 0)), (s, (0, 0)), (s + 0.55, (d * 110, 80))], "xy"),
            "rotate": keyed([(0, 0), (s, 0), (s + 0.55, d * -14)]),
        }


def crouch(v: float, side: str = "f") -> dict:
    """'Hug the knees' pose offsets, blended by v in [0, 1]."""
    e = ease(v)
    k = INWARD[side]
    return {"hip": (0, -260 * e), "torso": -14 * e, "chest": -20 * e, "head": -12 * e,
            "upper_arm": k * 34 * e, "forearm": k * 46 * e, "fist": k * 20 * e, "shoulder": k * 6 * e}


def pose_timelines(pts, B):
    """Write crouch-blend timelines for every posed bone. pts = [(time, blend)]."""
    B["hip"] = {"translate": keyed([(t, crouch(v)["hip"]) for t, v in pts], "xy")}
    for bone in ("torso", "chest", "head"):
        B[bone] = {"rotate": keyed([(t, crouch(v)[bone]) for t, v in pts])}
    for side in ("f", "b"):
        for part in ("shoulder", "upper_arm", "forearm", "fist"):
            B[f"{part}_{side}"] = {"rotate": keyed([(t, crouch(v, side)[part]) for t, v in pts])}


# ---- animations -----------------------------------------------------------------

def anim_idle():
    T = 3.2
    w = lambda t, ph=0.0: math.sin(TAU * t / T + ph)
    B = {
        "hip": {"translate": xy_tl(sample(T, 12, lambda t: (0, -12 + 6 * w(t, -1.0))))},
        "torso": {"rotate": rotate_tl(sample(T, 12, lambda t: 0.8 * w(t)))},
        "chest": {"rotate": rotate_tl(sample(T, 12, lambda t: 1.0 * w(t, 0.4))),
                  "scale": scale_tl(sample(T, 12, lambda t: (1 + 0.010 * w(t), 1 + 0.016 * w(t))))},
        "head": {"rotate": rotate_tl(sample(T, 12, lambda t: 2.5 * w(t, 0.9)))},
        # A slow grumble: the jaw drops a little twice per loop.
        "jaw": {"rotate": keyed([(0, 0), (1.1, 0), (1.35, -10), (1.6, -2), (1.8, -8), (2.1, 0), (T, 0)])},
    }
    for side, ph in (("f", 0.0), ("b", 1.1)):
        k = INWARD[side]
        B[f"shoulder_{side}"] = {"rotate": rotate_tl(sample(T, 12, lambda t, ph=ph, k=k: k * 1.5 * w(t, ph)))}
        B[f"upper_arm_{side}"] = {"rotate": rotate_tl(sample(T, 12, lambda t, ph=ph, k=k: k * (2 + 2 * w(t, ph + 0.4))))}
        B[f"forearm_{side}"] = {"rotate": rotate_tl(sample(T, 12, lambda t, ph=ph, k=k: k * (2 + 2.5 * w(t, ph + 0.9))))}
    return {"bones": B}


STRIDE, LIFT = 140.0, 45.0


def heavy_foot(u):
    stance = 0.6
    if u < stance:
        return (STRIDE * (1 - 2 * u / stance), 0.0)
    s = (u - stance) / (1 - stance)
    return (-STRIDE + 2 * STRIDE * ease(s), LIFT * math.sin(math.pi * s))


def anim_walk():
    """Heavy waddle: big body rocks side to side, fists swing and drag forward."""
    T = 1.15
    B = {
        "hip": {"translate": xy_tl(sample(T, 30, lambda t: (0, -30 - 18 * abs(math.cos(TAU * t / T)) ** 3)))},
        "torso": {"rotate": rotate_tl(sample(T, 30, lambda t: 3.5 * math.sin(TAU * t / T)))},
        "chest": {"rotate": rotate_tl(sample(T, 30, lambda t: -2 + 2.5 * math.sin(TAU * t / T + 0.4)))},
        "head": {"rotate": rotate_tl(sample(T, 30, lambda t: -2.5 * math.sin(TAU * t / T + 0.8)))},
    }
    for side, ph in (("f", 0.0), ("b", 0.5)):
        B[f"foot_target_{side}"] = {"translate": xy_tl(sample(T, 30, lambda t, ph=ph: heavy_foot(((t / T) + ph) % 1)))}
        p = ph + 0.5
        B[f"upper_arm_{side}"] = {"rotate": rotate_tl(sample(T, 30, lambda t, p=p: 10 * math.cos(TAU * (t / T + p))))}
        B[f"forearm_{side}"] = {"rotate": rotate_tl(sample(T, 30, lambda t, p=p: 4 + 8 * math.cos(TAU * (t / T + p) - 0.7)))}
        B[f"shoulder_{side}"] = {"rotate": rotate_tl(sample(T, 30, lambda t, p=p: 3 * math.cos(TAU * (t / T + p))))}
    return {"bones": B}


def anim_slam():
    """Both fists swing up over the head (out to the sides), roar, smash down in front."""
    B = {
        "hip": {"translate": keyed([(0, (0, -12)), (0.38, (0, 30)), (0.5, (0, -120)), (0.72, (0, -100)), (1.05, (0, -12))], "xy")},
        "chest": {"rotate": keyed([(0, 0), (0.38, 7), (0.5, -12), (0.72, -10), (1.05, 0)])},
        "head": {"rotate": keyed([(0, 0), (0.38, 12), (0.5, -8), (1.05, 0)])},
        "jaw": {"rotate": keyed([(0, 0), (0.25, -26), (0.5, -30), (0.65, -8), (1.05, 0)])},
    }
    for side in ("f", "b"):
        k = INWARD[side]
        B[f"upper_arm_{side}"] = {"rotate": keyed([(0, 0), (0.38, -k * 170), (0.5, k * 22), (0.72, k * 20), (1.05, 0)])}
        B[f"forearm_{side}"] = {"rotate": keyed([(0, 0), (0.38, -k * 20), (0.5, k * 8), (1.05, 0)])}
        B[f"shoulder_{side}"] = {"rotate": keyed([(0, 0), (0.38, -k * 18), (0.5, k * 6), (1.05, 0)])}
    return {"bones": B}


def anim_uppercut():
    """Near fist swings forward and up; the body rises into it."""
    B = {
        "hip": {"translate": keyed([(0, (0, -12)), (0.3, (0, -80)), (0.45, (0, 30)), (0.9, (0, -12))], "xy")},
        "chest": {"rotate": keyed([(0, 0), (0.3, -10), (0.45, 10), (0.9, 0)])},
        "head": {"rotate": keyed([(0, 0), (0.3, -6), (0.45, 10), (0.9, 0)])},
        "jaw": {"rotate": keyed([(0, 0), (0.42, 0), (0.5, -18), (0.9, 0)])},
        "upper_arm_f": {"rotate": keyed([(0, 0), (0.3, -30), (0.45, 160), (0.62, 150), (0.9, 0)])},
        "forearm_f": {"rotate": keyed([(0, 0), (0.3, 25), (0.45, 20), (0.9, 0)])},
        "shoulder_f": {"rotate": keyed([(0, 0), (0.3, -8), (0.45, 20), (0.9, 0)])},
        "upper_arm_b": {"rotate": keyed([(0, 0), (0.3, 15), (0.45, -15), (0.9, 0)])},
    }
    return {"bones": B}


def anim_roar():
    """Showcase for the jaw: arms flung out, head tips back, mouth gapes."""
    B = {
        "hip": {"translate": keyed([(0, (0, -12)), (0.25, (0, -45)), (0.45, (0, 15)), (1.0, (0, 10)), (1.3, (0, -12))], "xy")},
        "chest": {"rotate": keyed([(0, 0), (0.25, -7), (0.45, 6), (1.0, 5), (1.3, 0)]),
                  "scale": keyed([(0, (1, 1)), (0.45, (1.05, 1.06)), (1.0, (1.04, 1.05)), (1.3, (1, 1))], "xy")},
        "head": {"rotate": keyed([(0, 0), (0.25, -8), (0.45, 14), (1.0, 12), (1.3, 0)])},
        "jaw": {"rotate": rotate_tl(
            [(0, 0), (0.25, 0)] + [(round(0.45 + i * 0.05, 3), -34 + 4 * math.sin(i * 1.7)) for i in range(11)] + [(1.3, 0)])},
    }
    for side in ("f", "b"):
        k = INWARD[side]
        B[f"upper_arm_{side}"] = {"rotate": keyed([(0, 0), (0.25, k * 10), (0.45, -k * 24), (1.0, -k * 21), (1.3, 0)])}
        B[f"forearm_{side}"] = {"rotate": keyed([(0, 0), (0.45, k * 18), (1.0, k * 15), (1.3, 0)])}
        B[f"shoulder_{side}"] = {"rotate": keyed([(0, 0), (0.45, -k * 14), (1.0, -k * 12), (1.3, 0)])}
    return {"bones": B}


def anim_to_ball():
    """Crouch, hug the knees, dust burst, become the ball."""
    T_CROUCH, T_SWAP, T_END = 0.5, 0.62, 1.1
    B, S = {}, {}
    pose_timelines([(0, 0.0), (T_CROUCH, 1.0), (T_SWAP, 1.05)], B)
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
    pose_timelines([(0, 1.0), (T_SWAP, 1.0), (0.35, 0.9), (T_END, 0.0)], B)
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
    height = round(TOP_Y + 120)
    data = rig.skeleton_json("golem", anims, constraints,
                             bounds=(-1100 * WORLD_SCALE, -10, 2200 * WORLD_SCALE, height * WORLD_SCALE))
    OUT_JSON.write_text(json.dumps(data, indent=1))
    (ART / "preview").mkdir(exist_ok=True)
    rig.preview(ART / "preview/setup_pose.png", size=(2400, height + 200))
    for side in ("f", "b"):
        x, y, r = rig.world(f"fist_{side}")
        print(f"fist_{side} wrist at ({x:.0f}, {y:.0f}); fist bottom ~ {y - (476 - 95) * FIST_SCALE * math.cos(math.radians(r - DOWN)):.0f}")
    print(f"wrote {OUT_JSON.relative_to(ROOT)}: {len(data['bones'])} bones, {len(data['slots'])} slots, "
          f"animations={list(anims)}, height={height} (x{WORLD_SCALE} in Spine)")


if __name__ == "__main__":
    main()
