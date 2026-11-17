#!/usr/bin/env python3
"""Birdie Spine rig: skeleton + animations as Spine 4.3 JSON (shared code: spine_rig.py).

A small melancholic bird-folk: round body, head with a drooping crest, tail
fan, trailing scarf end, wings (upper wing + fingered wing tip) in place of
arms, and thin bird legs whose joint bends backwards (IK). A `held` slot on
the near wing tip shows the seed bomb / feather dart before they're released.

Animations: idle, walk, jump, double_jump, fall, land, shot, throw, flight, dash.

Run from the repo root:  python3 tools/spine/birdie_rig.py
"""
from __future__ import annotations

import json
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from spine_rig import (DOWN, TAU, UP, Rig, attachment_keys, ease, keyed,  # noqa: E402
                       rotate_tl, sample, scale_tl, xy_tl)

ROOT = Path(__file__).resolve().parents[2]
ART = ROOT / "art/spine/birdie"
OUT_JSON = ART / "birdie.json"

WORLD_SCALE = 0.85     # ~0.7x Doppler's height
BACK_TINT = "b4b4bcff"
FAR_DX = -34.0         # far wing / leg sit a little behind (character faces +x)
LEG_DX = 30.0

J = {
    "body": {"hip": (190, 370), "neck": (195, 60), "tail": (40, 330), "scarf": (40, 90), "shoulder": (205, 150)},
    "head": {"neck": (300, 392)},
    "tail": {"base": (560, 120)},
    "scarf": {"top": (75, 55)},
    "upper_wing": {"top": (100, 35), "bot": (135, 395)},
    "wing_tip": {"root": (58, 42)},
    "thigh": {"top": (100, 40), "bot": (100, 320)},
    "shin": {"top": (67, 40), "bot": (72, 345)},
    "foot": {"ankle": (100, 32), "sole_y": 205},
    "bomb": {"centre": (190, 250)},
    "feather": {"centre": (270, 66)},
}


def seg(name):
    (x0, y0), (x1, y1) = J[name]["top"], J[name]["bot"]
    return math.hypot(x1 - x0, y1 - y0)


def body_pt(key):
    ix, iy = J["body"][key]
    hx, hy = J["body"]["hip"]
    return (ix - hx, HIP_Y + hy - iy)


ANKLE_Y = J["foot"]["sole_y"] - J["foot"]["ankle"][1]
SHIN_L, THIGH_L = seg("shin"), seg("thigh")
KNEE_Y = ANKLE_Y + SHIN_L
HIP_Y = KNEE_Y + THIGH_L
UW = seg("upper_wing")
NECK = body_pt("neck")

rig = Rig(ART / "images")
rig.bones["root"] = (None, 0.0, 0.0, 0.0, 0.0, {"scaleX": WORLD_SCALE, "scaleY": WORLD_SCALE})
rig.bone("hip", "root", 0, HIP_Y)
rig.bone("body", "hip", 0, HIP_Y, UP, NECK[1] - HIP_Y)
rig.bone("head", "body", *NECK, UP, 250)
rig.bone("tail", "body", *body_pt("tail"), 180.0, 300)
SCARF_LEAN = -18.0     # the scarf end hangs off the back of the collar, trailing a little
rig.bone("scarf", "body", *body_pt("scarf"), DOWN + SCARF_LEAN, 450)
for side in ("f", "b"):
    dx = 0.0 if side == "f" else FAR_DX
    sx, sy = body_pt("shoulder")
    rig.bone(f"upper_wing_{side}", "body", sx + dx, sy, DOWN, UW)
    rig.bone(f"wing_tip_{side}", f"upper_wing_{side}", sx + dx, sy - UW, DOWN, 300)
    lx = LEG_DX if side == "f" else LEG_DX + FAR_DX
    rig.bone(f"thigh_{side}", "hip", lx, HIP_Y, DOWN, THIGH_L)
    rig.bone(f"shin_{side}", f"thigh_{side}", lx, KNEE_Y, DOWN, SHIN_L)
    rig.bone(f"foot_target_{side}", "root", lx, ANKLE_Y, color="ff3f00ff")
    rig.bone(f"foot_{side}", f"foot_target_{side}", lx, ANKLE_Y, 0.0, 150)
wx, wy, _ = rig.world("wing_tip_f")
rig.bone("held", "wing_tip_f", wx + 120, wy - 240, 0.0, 0.0)


def wing(side, tint):
    rig.slot(f"upper_wing_{side}", f"upper_wing_{side}", "upper_wing", J["upper_wing"]["top"], 1.0, tint)
    rig.slot(f"wing_tip_{side}", f"wing_tip_{side}", "wing_tip", J["wing_tip"]["root"], 1.0, tint)


def leg(side, tint):
    rig.slot(f"thigh_{side}", f"thigh_{side}", "thigh", J["thigh"]["top"], 1.0, tint)
    rig.slot(f"shin_{side}", f"shin_{side}", "shin", J["shin"]["top"], 1.0, tint)
    rig.slot(f"foot_{side}", f"foot_{side}", "foot", J["foot"]["ankle"], 1.0, tint)


# Draw order: far wing, tail, scarf end, legs (tucked behind the body), body, head, near wing, held item.
wing("b", BACK_TINT)
rig.slot("tail", "tail", "tail", J["tail"]["base"])
rig.slot("scarf", "scarf", "scarf", J["scarf"]["top"], rotation=SCARF_LEAN)
leg("b", BACK_TINT)
leg("f", None)
rig.slot("body", "body", "body", J["body"]["hip"])
rig.slot("head", "head", "head", J["head"]["neck"])
wing("f", None)
rig.slot("held", "held", "bomb", J["bomb"]["centre"], 0.8, visible=False)
rig.add_attachment("held", "feather", "feather", J["feather"]["centre"], 1.05)


# ---- animations -----------------------------------------------------------------

def flap(t, period, up=-150.0, down=-5.0, ph=0.0):
    """Upper-wing angle for a flap cycle: fast downstroke, slower upstroke."""
    u = ((t / period) + ph) % 1.0
    if u < 0.4:                     # downstroke
        return up + (down - up) * ease(u / 0.4)
    return down + (up - down) * ease((u - 0.4) / 0.6)


def anim_idle():
    T = 2.8
    w = lambda t, ph=0.0: math.sin(TAU * t / T + ph)
    B = {
        "hip": {"translate": xy_tl(sample(T, 15, lambda t: (0, -10 + 5 * w(t, -1.0))))},
        "body": {"rotate": rotate_tl(sample(T, 15, lambda t: -3 + 2 * w(t))),
                 "scale": scale_tl(sample(T, 15, lambda t: (1 + 0.02 * w(t), 1 + 0.025 * w(t))))},
        # A slow, sad droop of the head with a little sigh.
        "head": {"rotate": rotate_tl(sample(T, 15, lambda t: -8 + 5 * w(t, 0.9)))},
        "tail": {"rotate": rotate_tl(sample(T, 15, lambda t: 4 * w(t, 1.6)))},
        "scarf": {"rotate": rotate_tl(sample(T, 15, lambda t: 5 * w(t, 2.0)))},
    }
    for side, ph in (("f", 0.0), ("b", 0.8)):
        B[f"upper_wing_{side}"] = {"rotate": rotate_tl(sample(T, 15, lambda t, ph=ph: 4 + 3 * w(t, ph)))}
        B[f"wing_tip_{side}"] = {"rotate": rotate_tl(sample(T, 15, lambda t, ph=ph: 6 + 4 * w(t, ph + 0.7)))}
    return {"bones": B}


STRIDE, LIFT = 90.0, 55.0


def hop_foot(u):
    stance = 0.5
    if u < stance:
        return (STRIDE * (1 - 2 * u / stance), 0.0)
    s = (u - stance) / (1 - stance)
    return (-STRIDE + 2 * STRIDE * ease(s), LIFT * math.sin(math.pi * s))


def anim_walk():
    """Quick bird steps with a forward-back head bob."""
    T = 0.5
    B = {
        "hip": {"translate": xy_tl(sample(T, 30, lambda t: (0, -30 + 14 * math.cos(2 * TAU * t / T))))},
        "body": {"rotate": rotate_tl(sample(T, 30, lambda t: -8 + 3 * math.sin(2 * TAU * t / T)))},
        "head": {"translate": xy_tl(sample(T, 30, lambda t: (22 * math.sin(2 * TAU * t / T), 0))),
                 "rotate": rotate_tl(sample(T, 30, lambda t: -4 + 3 * math.sin(2 * TAU * t / T + 1.0)))},
        "tail": {"rotate": rotate_tl(sample(T, 30, lambda t: 6 * math.sin(2 * TAU * t / T + 0.5)))},
        "scarf": {"rotate": rotate_tl(sample(T, 30, lambda t: 12 + 6 * math.sin(2 * TAU * t / T + 0.8)))},
    }
    for side, ph in (("f", 0.0), ("b", 0.5)):
        B[f"foot_target_{side}"] = {"translate": xy_tl(sample(T, 30, lambda t, ph=ph: hop_foot(((t / T) + ph) % 1)))}
        B[f"upper_wing_{side}"] = {"rotate": rotate_tl(sample(T, 30, lambda t, ph=ph: 8 + 6 * math.cos(TAU * (t / T + ph))))}
    return {"bones": B}


def anim_jump():
    B = {
        "hip": {"translate": keyed([(0, (0, -10)), (0.12, (0, -70)), (0.24, (0, 40)), (0.36, (0, 30))], "xy")},
        "body": {"rotate": keyed([(0, -3), (0.12, -14), (0.24, 6), (0.36, 2)])},
        "head": {"rotate": keyed([(0, -6), (0.12, -14), (0.24, 8), (0.36, 4)])},
        "tail": {"rotate": keyed([(0, 0), (0.12, 12), (0.24, -18), (0.36, -10)])},
        "scarf": {"rotate": keyed([(0, 0), (0.24, -30), (0.36, -40)])},
    }
    for side in ("f", "b"):
        B[f"upper_wing_{side}"] = {"rotate": keyed([(0, 4), (0.12, -120), (0.24, 10), (0.36, -40)])}
        B[f"wing_tip_{side}"] = {"rotate": keyed([(0, 6), (0.12, -30), (0.24, 25), (0.36, -10)])}
        B[f"foot_target_{side}"] = {"translate": keyed([(0, (0, 0)), (0.12, (0, 0)), (0.24, (-30, 60)), (0.36, (-50, 110))], "xy")}
    return {"bones": B}


def anim_double_jump():
    """Mid-air: one big wing beat and a little flip of the tail."""
    T = 0.42
    B = {
        "hip": {"translate": keyed([(0, (0, 30)), (0.14, (0, 10)), (0.28, (0, 60)), (T, (0, 40))], "xy")},
        "body": {"rotate": keyed([(0, 2), (0.14, -10), (0.28, 8), (T, 2)])},
        "tail": {"rotate": keyed([(0, -10), (0.14, 20), (0.28, -25), (T, -10)])},
        "scarf": {"rotate": keyed([(0, -40), (0.14, -10), (0.28, -50), (T, -40)])},
    }
    for side in ("f", "b"):
        B[f"upper_wing_{side}"] = {"rotate": keyed([(0, -40), (0.14, -165), (0.28, 25), (T, -40)])}
        B[f"wing_tip_{side}"] = {"rotate": keyed([(0, -10), (0.14, -35), (0.28, 35), (T, -10)])}
        B[f"foot_target_{side}"] = {"translate": keyed([(0, (-50, 110)), (0.28, (-60, 140)), (T, (-50, 110))], "xy")}
    return {"bones": B}


def anim_fall():
    T = 0.6
    w = lambda t, ph=0.0: math.sin(TAU * t / T + ph)
    B = {
        "hip": {"translate": xy_tl(sample(T, 20, lambda t: (0, 30 + 4 * w(t))))},
        "body": {"rotate": rotate_tl(sample(T, 20, lambda t: 4 + 2 * w(t, 0.5)))},
        "head": {"rotate": rotate_tl(sample(T, 20, lambda t: 8 + 3 * w(t, 1.0)))},
        "tail": {"rotate": rotate_tl(sample(T, 20, lambda t: -15 + 6 * w(t, 1.4)))},
        "scarf": {"rotate": rotate_tl(sample(T, 20, lambda t: -150 + 10 * w(t, 2.0)))},
    }
    for side, ph in (("f", 0.0), ("b", 1.2)):
        B[f"upper_wing_{side}"] = {"rotate": rotate_tl(sample(T, 20, lambda t, ph=ph: -120 + 18 * w(t * 2, ph)))}
        B[f"wing_tip_{side}"] = {"rotate": rotate_tl(sample(T, 20, lambda t, ph=ph: -20 + 14 * w(t * 2, ph + 0.8)))}
        B[f"foot_target_{side}"] = {"translate": xy_tl(sample(T, 20, lambda t, ph=ph: (-20 + 8 * w(t, ph), 130 + 10 * w(t, ph + 0.6))))}
    return {"bones": B}


def anim_land():
    B = {
        "hip": {"translate": keyed([(0, (0, 20)), (0.06, (0, -80)), (0.18, (0, -30)), (0.3, (0, -10))], "xy")},
        "body": {"rotate": keyed([(0, 4), (0.06, -16), (0.3, -3)])},
        "head": {"rotate": keyed([(0, 8), (0.06, -16), (0.18, 0), (0.3, -6)])},
        "tail": {"rotate": keyed([(0, -15), (0.06, 18), (0.3, 0)])},
        "scarf": {"rotate": keyed([(0, -150), (0.1, -40), (0.3, 0)])},
    }
    for side in ("f", "b"):
        B[f"upper_wing_{side}"] = {"rotate": keyed([(0, -120), (0.06, -60), (0.3, 4)])}
        B[f"wing_tip_{side}"] = {"rotate": keyed([(0, -20), (0.06, 20), (0.3, 6)])}
        B[f"foot_target_{side}"] = {"translate": keyed([(0, (-20, 60)), (0.05, (0, 0)), (0.3, (0, 0))], "xy")}
    return {"bones": B}


def anim_shot():
    """Near wing flicks a feather dart forward."""
    B = {
        "body": {"rotate": keyed([(0, -3), (0.08, 6), (0.14, -10), (0.35, -3)])},
        "head": {"rotate": keyed([(0, -6), (0.08, -2), (0.14, -10), (0.35, -6)])},
        "upper_wing_f": {"rotate": keyed([(0, 4), (0.08, -40), (0.14, 95), (0.24, 80), (0.35, 4)])},
        "wing_tip_f": {"rotate": keyed([(0, 6), (0.08, -20), (0.14, 30), (0.35, 6)])},
    }
    S = {"held": {"attachment": attachment_keys([(0, "feather"), (0.14, None)])}}
    return {"bones": B, "slots": S}


def anim_throw():
    """Lob the seed bomb overhand."""
    B = {
        "hip": {"translate": keyed([(0, (0, -10)), (0.2, (0, -30)), (0.32, (0, 0)), (0.55, (0, -10))], "xy")},
        "body": {"rotate": keyed([(0, -3), (0.2, 10), (0.32, -14), (0.55, -3)])},
        "head": {"rotate": keyed([(0, -6), (0.2, 6), (0.32, -10), (0.55, -6)])},
        "upper_wing_f": {"rotate": keyed([(0, 4), (0.2, -70), (0.32, 150), (0.42, 120), (0.55, 4)])},
        "wing_tip_f": {"rotate": keyed([(0, 6), (0.2, -25), (0.32, 30), (0.55, 6)])},
        "tail": {"rotate": keyed([(0, 0), (0.2, -10), (0.32, 12), (0.55, 0)])},
    }
    S = {"held": {"attachment": attachment_keys([(0, "bomb"), (0.33, None)])}}
    return {"bones": B, "slots": S}


def tuck_offset(side):
    """Foot-target offset that tucks the legs up behind the pitched body."""
    lx = LEG_DX if side == "f" else LEG_DX + FAR_DX
    return (-300 - lx, HIP_Y - 120 - ANKLE_Y)


def anim_flight():
    """Body pitched forward, legs tucked back, big wing beats, scarf and tail streaming."""
    T = 0.48
    B = {
        "hip": {"rotate": rotate_tl(sample(T, 30, lambda t: -62 + 3 * math.sin(TAU * t / T))),
                "translate": xy_tl(sample(T, 30, lambda t: (0, 60 + 18 * math.sin(TAU * t / T + 2.0))))},
        "head": {"rotate": rotate_tl(sample(T, 30, lambda t: 48 + 3 * math.sin(TAU * t / T + 0.6)))},
        "tail": {"rotate": rotate_tl(sample(T, 30, lambda t: 6 * math.sin(TAU * t / T + 1.2)))},
        "scarf": {"rotate": rotate_tl(sample(T, 30, lambda t: 4 + 9 * math.sin(TAU * t / T * 2)))},   # streams straight back
    }
    for side, ph in (("f", 0.0), ("b", 0.06)):
        B[f"upper_wing_{side}"] = {"rotate": rotate_tl(sample(T, 30, lambda t, ph=ph: flap(t, T, -165, 20, ph)))}
        B[f"wing_tip_{side}"] = {"rotate": rotate_tl(sample(T, 30, lambda t, ph=ph: 0.25 * flap(t, T, -60, 50, ph + 0.08)))}
        B[f"foot_target_{side}"] = {"translate": xy_tl(sample(T, 30, lambda t, s=side: tuck_offset(s)))}
        B[f"foot_{side}"] = {"rotate": rotate_tl(sample(T, 30, lambda t: -80))}
    return {"bones": B}


def anim_dash():
    """A short streak: body leans hard, wings swept back, legs tucked."""
    B = {
        "hip": {"rotate": keyed([(0, 0), (0.05, -40), (0.2, -38), (0.28, 0)]),
                "translate": keyed([(0, (0, -10)), (0.05, (0, 40)), (0.2, (0, 40)), (0.28, (0, -10))], "xy")},
        "head": {"rotate": keyed([(0, -6), (0.05, 28), (0.2, 26), (0.28, -6)])},
        "tail": {"rotate": keyed([(0, 0), (0.05, -10), (0.28, 0)])},
        "scarf": {"rotate": keyed([(0, 0), (0.05, -40), (0.2, -36), (0.28, 0)])},
    }
    for side in ("f", "b"):
        B[f"upper_wing_{side}"] = {"rotate": keyed([(0, 4), (0.05, -60), (0.2, -58), (0.28, 4)])}
        B[f"wing_tip_{side}"] = {"rotate": keyed([(0, 6), (0.05, -30), (0.2, -28), (0.28, 6)])}
        off = tuck_offset(side)
        B[f"foot_target_{side}"] = {"translate": keyed([(0, (0, 0)), (0.05, (off[0] * 0.6, off[1] * 0.7)),
                                                         (0.2, (off[0] * 0.6, off[1] * 0.7)), (0.28, (0, 0))], "xy")}
    return {"bones": B}


def main() -> None:
    # Bird legs: the visible joint (the ankle) bends backwards.
    constraints = [{"type": "ik", "name": f"leg_{side}_ik", "bones": [f"thigh_{side}", f"shin_{side}"],
                    "target": f"foot_target_{side}", "bendPositive": True}
                   for side in ("f", "b")]
    anims = {"idle": anim_idle(), "walk": anim_walk(), "jump": anim_jump(), "double_jump": anim_double_jump(),
             "fall": anim_fall(), "land": anim_land(), "shot": anim_shot(), "throw": anim_throw(),
             "flight": anim_flight(), "dash": anim_dash()}
    height = round(NECK[1] + 420)
    data = rig.skeleton_json("birdie", anims, constraints,
                             bounds=(-500 * WORLD_SCALE, -10, 1000 * WORLD_SCALE, height * WORLD_SCALE))
    OUT_JSON.write_text(json.dumps(data, indent=1))
    (ART / "preview").mkdir(exist_ok=True)
    rig.preview(ART / "preview/setup_pose.png", size=(1200, height + 200))
    print(f"wrote {OUT_JSON.relative_to(ROOT)}: {len(data['bones'])} bones, {len(data['slots'])} slots, "
          f"animations={list(anims)}, height={height} (x{WORLD_SCALE} in Spine)")


if __name__ == "__main__":
    main()
