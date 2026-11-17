#!/usr/bin/env python3
"""X Spine rig: skeleton + animations as Spine 4.3 JSON (shared code: spine_rig.py).

A wiry horned imp brawler: head with horn spikes (Headspike), tattered cape
hanging from the neck clasp (it flares out for Float), bandaged fists, legs
with forward-bending IK. Effect slots: a flame `aura` behind the body
(Rage) and a `mist` cloud (Mist Form fades the body into it).

Animations: idle, walk, jump, fall, float, land, strike, stomp, headspike,
rage, to_mist, mist_loop, from_mist.

Run from the repo root:  python3 tools/spine/x_rig.py
"""
from __future__ import annotations

import json
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from spine_rig import (DOWN, TAU, UP, Rig, attachment_keys, keyed, rgba_keys,  # noqa: E402
                       rotate_tl, sample, scale_tl, xy_tl)

ROOT = Path(__file__).resolve().parents[2]
ART = ROOT / "art/spine/x"
OUT_JSON = ART / "x.json"

WORLD_SCALE = 1.0      # about Doppler's height
ARM_SCALE = 0.8        # the generated arms are long: fists hang at mid-thigh
CAPE_TRAIL = -12.0     # the cape hangs from the back of the neck, trailing a little
BACK_TINT = "b0a8a8ff"
FAR_DX = -40.0
AURA_SCALE = 3.0
MIST_SCALE = 2.2

J = {
    "torso": {"waist": (255, 455), "neck": (212, 45), "shoulder": (225, 125), "clasp": (310, 95), "cape_back": (150, 85)},
    "pelvis": {"hip": (230, 120)},
    "head": {"neck": (350, 470)},
    "cape": {"clasp": (235, 45)},
    "upper_arm": {"top": (84, 40), "bot": (108, 390)},
    "forearm": {"top": (95, 40), "bot": (140, 375)},
    "fist": {"wrist": (45, 140)},
    "thigh": {"top": (107, 45), "bot": (111, 330)},
    "shin": {"top": (66, 40), "bot": (130, 440)},
    "foot": {"ankle": (96, 40), "sole_y": 290},
}


def seg(name):
    (x0, y0), (x1, y1) = J[name]["top"], J[name]["bot"]
    return math.hypot(x1 - x0, y1 - y0)


def seg_angle(name):
    """World angle of a limb image's top->bottom axis (image y is down)."""
    (x0, y0), (x1, y1) = J[name]["top"], J[name]["bot"]
    return math.degrees(math.atan2(-(y1 - y0), x1 - x0))


ANKLE_Y = J["foot"]["sole_y"] - J["foot"]["ankle"][1]
SHIN_L, THIGH_L = seg("shin"), seg("thigh")
KNEE_Y = ANKLE_Y + SHIN_L
HIP_Y = KNEE_Y + THIGH_L
WAIST = (0.0, HIP_Y + 60.0)


def torso_pt(key):
    ix, iy = J["torso"][key]
    wx, wy = J["torso"]["waist"]
    return (WAIST[0] + ix - wx, WAIST[1] + wy - iy)


NECK = torso_pt("neck")
UA, FA = seg("upper_arm") * ARM_SCALE, seg("forearm") * ARM_SCALE

rig = Rig(ART / "images")
rig.bones["root"] = (None, 0.0, 0.0, 0.0, 0.0, {"scaleX": WORLD_SCALE, "scaleY": WORLD_SCALE})
rig.bone("hip", "root", 0, HIP_Y)
rig.bone("torso", "hip", *WAIST, UP, NECK[1] - WAIST[1])
rig.bone("head", "torso", *NECK, UP, 300)
rig.bone("cape", "torso", *torso_pt("cape_back"), DOWN + CAPE_TRAIL, 550)
rig.bone("aura", "hip", 0, HIP_Y + 250)
rig.bone("mist", "root", 0, HIP_Y + 200)
for side in ("f", "b"):
    dx = 0.0 if side == "f" else FAR_DX
    sx, sy = torso_pt("shoulder")
    rig.bone(f"upper_arm_{side}", "torso", sx + dx, sy, DOWN, UA)
    rig.bone(f"forearm_{side}", f"upper_arm_{side}", sx + dx, sy - UA, DOWN, FA)
    rig.bone(f"fist_{side}", f"forearm_{side}", sx + dx, sy - UA - FA, DOWN, 160)
    rig.bone(f"thigh_{side}", "hip", dx, HIP_Y, DOWN, THIGH_L)
    rig.bone(f"shin_{side}", f"thigh_{side}", dx, KNEE_Y, DOWN, SHIN_L)
    rig.bone(f"foot_target_{side}", "root", dx, ANKLE_Y, color="ff3f00ff")
    rig.bone(f"foot_{side}", f"foot_target_{side}", dx, ANKLE_Y, 0.0, 150)

# The shin art is drawn at a slant: rotate it so its joint axis lines up with the bone.
SHIN_ROT = DOWN - seg_angle("shin")
ARM_ROT = {"upper_arm": DOWN - seg_angle("upper_arm"), "forearm": DOWN - seg_angle("forearm")}


def arm(side, tint):
    rig.slot(f"upper_arm_{side}", f"upper_arm_{side}", "upper_arm", J["upper_arm"]["top"], ARM_SCALE, tint,
             rotation=ARM_ROT["upper_arm"])
    rig.slot(f"forearm_{side}", f"forearm_{side}", "forearm", J["forearm"]["top"], ARM_SCALE, tint,
             rotation=ARM_ROT["forearm"])
    # Fist art points right (knuckles +x); hanging down it is turned a quarter clockwise.
    rig.slot(f"fist_{side}", f"fist_{side}", "fist", J["fist"]["wrist"], ARM_SCALE, tint, rotation=-90.0)


def leg(side, tint):
    rig.slot(f"thigh_{side}", f"thigh_{side}", "thigh", J["thigh"]["top"], 1.0, tint)
    rig.slot(f"shin_{side}", f"shin_{side}", "shin", J["shin"]["top"], 1.0, tint, rotation=SHIN_ROT)
    rig.slot(f"foot_{side}", f"foot_{side}", "foot", J["foot"]["ankle"], 1.0, tint)


# Draw order: aura, cape, far arm, far leg, pelvis, torso, head, near leg, near arm, mist on top.
# Normal blend: additive washed the painted flames out to pink on light backgrounds.
rig.slot("aura", "aura", "flame", None, AURA_SCALE, visible=False)
rig.slot("cape", "cape", "cape", J["cape"]["clasp"], rotation=CAPE_TRAIL)
arm("b", BACK_TINT)
leg("b", BACK_TINT)
leg("f", None)
rig.slot("pelvis", "hip", "pelvis", J["pelvis"]["hip"])
rig.slot("torso", "torso", "torso", J["torso"]["waist"])
rig.slot("head", "head", "head", J["head"]["neck"])
arm("f", None)
rig.slot("mist", "mist", "mist", None, MIST_SCALE, visible=False)

BODY_SLOTS = [s["name"] for s in rig.slots if s["name"] not in ("aura", "mist")]
BODY_TINT = {s["name"]: (s["color"] or "ffffffff")[:6] for s in rig.slots}


def body_alpha(points) -> dict:
    """Fade every body slot: points = [(time, alpha)]."""
    out = {}
    for n in BODY_SLOTS:
        keys = []
        for t, a in points:
            k = {"color": BODY_TINT[n] + format(int(max(0, min(1, a)) * 255), "02x")}
            if t:
                k["time"] = t
            keys.append(k)
        out[n] = {"rgba": keys}
    return out


# ---- animations -----------------------------------------------------------------

def anim_idle():
    """Restless, bouncing on the balls of the feet, fists up."""
    T = 1.2
    w = lambda t, ph=0.0: math.sin(TAU * t / T + ph)
    B = {
        "hip": {"translate": xy_tl(sample(T, 20, lambda t: (0, -40 + 14 * abs(w(t)))))},
        "torso": {"rotate": rotate_tl(sample(T, 20, lambda t: -6 + 2 * w(t)))},
        "head": {"rotate": rotate_tl(sample(T, 20, lambda t: 3 * w(t, 0.7)))},
        "cape": {"rotate": rotate_tl(sample(T, 20, lambda t: -4 + 3 * w(t, 1.3)))},
    }
    for side, ph in (("f", 0.0), ("b", 0.6)):
        B[f"upper_arm_{side}"] = {"rotate": rotate_tl(sample(T, 20, lambda t, ph=ph: 40 + 6 * w(t, ph)))}
        B[f"forearm_{side}"] = {"rotate": rotate_tl(sample(T, 20, lambda t, ph=ph: 95 + 6 * w(t, ph + 0.5)))}
        B[f"foot_target_{side}"] = {"translate": xy_tl(sample(T, 20, lambda t, s=side: (40 if s == "f" else -60, 0)))}
    return {"bones": B}


STRIDE, LIFT = 170.0, 75.0


def run_foot(u):
    stance = 0.45
    if u < stance:
        return (STRIDE * (1 - 2 * u / stance), 0.0)
    s = (u - stance) / (1 - stance)
    return (-STRIDE + 2 * STRIDE * (0.5 - 0.5 * math.cos(math.pi * s)), LIFT * math.sin(math.pi * s))


def anim_walk():
    """Aggressive forward-leaning stride, cape snapping."""
    T = 0.55
    B = {
        "hip": {"translate": xy_tl(sample(T, 30, lambda t: (0, -55 + 16 * math.cos(2 * TAU * t / T))))},
        "torso": {"rotate": rotate_tl(sample(T, 30, lambda t: -14 + 3 * math.sin(2 * TAU * t / T)))},
        "head": {"rotate": rotate_tl(sample(T, 30, lambda t: 6 - 2 * math.sin(2 * TAU * t / T + 0.8)))},
        "cape": {"rotate": rotate_tl(sample(T, 30, lambda t: -22 + 8 * math.sin(2 * TAU * t / T + 1.2)))},
    }
    for side, ph in (("f", 0.0), ("b", 0.5)):
        B[f"foot_target_{side}"] = {"translate": xy_tl(sample(T, 30, lambda t, ph=ph: run_foot(((t / T) + ph) % 1)))}
        p = ph + 0.5
        B[f"upper_arm_{side}"] = {"rotate": rotate_tl(sample(T, 30, lambda t, p=p: 20 + 35 * math.cos(TAU * (t / T + p))))}
        B[f"forearm_{side}"] = {"rotate": rotate_tl(sample(T, 30, lambda t, p=p: 80 + 15 * math.cos(TAU * (t / T + p) - 0.6)))}
    return {"bones": B}


def anim_jump():
    B = {
        "hip": {"translate": keyed([(0, (0, -40)), (0.12, (0, -110)), (0.24, (0, 40)), (0.36, (0, 30))], "xy")},
        "torso": {"rotate": keyed([(0, -6), (0.12, -18), (0.24, 4), (0.36, 0)])},
        "head": {"rotate": keyed([(0, 0), (0.12, -8), (0.24, 10), (0.36, 6)])},
        "cape": {"rotate": keyed([(0, -4), (0.24, 30), (0.36, 40)])},
    }
    for side in ("f", "b"):
        B[f"upper_arm_{side}"] = {"rotate": keyed([(0, 40), (0.12, -30), (0.24, 160), (0.36, 140)])}
        B[f"forearm_{side}"] = {"rotate": keyed([(0, 95), (0.12, 40), (0.24, 20), (0.36, 30)])}
        B[f"foot_target_{side}"] = {"translate": keyed([(0, (0, 0)), (0.12, (0, 0)), (0.24, (-20, 80)), (0.36, (-40, 140))], "xy")}
    return {"bones": B}


def anim_fall():
    T = 0.6
    w = lambda t, ph=0.0: math.sin(TAU * t / T + ph)
    B = {
        "hip": {"translate": xy_tl(sample(T, 20, lambda t: (0, 30 + 4 * w(t))))},
        "torso": {"rotate": rotate_tl(sample(T, 20, lambda t: 4 + 2 * w(t, 0.5)))},
        "head": {"rotate": rotate_tl(sample(T, 20, lambda t: 6 + 2 * w(t, 1.0)))},
        "cape": {"rotate": rotate_tl(sample(T, 20, lambda t: 150 + 10 * w(t, 1.4)))},
    }
    for side, ph in (("f", 0.0), ("b", 1.2)):
        B[f"upper_arm_{side}"] = {"rotate": rotate_tl(sample(T, 20, lambda t, ph=ph: 120 + 10 * w(t, ph)))}
        B[f"forearm_{side}"] = {"rotate": rotate_tl(sample(T, 20, lambda t, ph=ph: 20 + 8 * w(t, ph + 0.8)))}
        B[f"foot_target_{side}"] = {"translate": xy_tl(sample(T, 20, lambda t, ph=ph: (-30 + 8 * w(t, ph), 140 + 10 * w(t, ph + 0.6))))}
    return {"bones": B}


def anim_float():
    """Hold to float: cape flares wide behind like a glider, arms out, slow sway."""
    T = 1.4
    w = lambda t, ph=0.0: math.sin(TAU * t / T + ph)
    B = {
        "hip": {"translate": xy_tl(sample(T, 15, lambda t: (0, 40 + 12 * w(t))))},
        "torso": {"rotate": rotate_tl(sample(T, 15, lambda t: 8 + 3 * w(t, 0.4)))},
        "head": {"rotate": rotate_tl(sample(T, 15, lambda t: -4 + 2 * w(t, 0.9)))},
        "cape": {"rotate": rotate_tl(sample(T, 15, lambda t: -62 + 6 * w(t, 1.2))),
                 "scale": scale_tl(sample(T, 15, lambda t: (0.9, 1.55 + 0.08 * w(t, 1.6))))},
    }
    for side, ph in (("f", 0.0), ("b", 0.5)):
        B[f"upper_arm_{side}"] = {"rotate": rotate_tl(sample(T, 15, lambda t, ph=ph: (75 if side == "f" else -60) + 5 * w(t, ph)))}
        B[f"forearm_{side}"] = {"rotate": rotate_tl(sample(T, 15, lambda t, ph=ph: 15 + 5 * w(t, ph + 0.6)))}
        B[f"foot_target_{side}"] = {"translate": xy_tl(sample(T, 15, lambda t, ph=ph: (-40 + 10 * w(t, ph), 120 + 15 * w(t, ph + 0.6))))}
    return {"bones": B}


def anim_land():
    B = {
        "hip": {"translate": keyed([(0, (0, 20)), (0.06, (0, -120)), (0.2, (0, -60)), (0.32, (0, -40))], "xy")},
        "torso": {"rotate": keyed([(0, 4), (0.06, -20), (0.32, -6)])},
        "cape": {"rotate": keyed([(0, 150), (0.1, 40), (0.32, -4)])},
    }
    for side in ("f", "b"):
        B[f"upper_arm_{side}"] = {"rotate": keyed([(0, 120), (0.06, 60), (0.32, 40)])}
        B[f"forearm_{side}"] = {"rotate": keyed([(0, 20), (0.06, 60), (0.32, 95)])}
        B[f"foot_target_{side}"] = {"translate": keyed([(0, (-30, 60)), (0.05, (0, 0)), (0.32, (40 if side == "f" else -60, 0))], "xy")}
    return {"bones": B}


def anim_strike():
    """Quick straight punch with the near fist; body lunges into it."""
    B = {
        "hip": {"translate": keyed([(0, (0, -40)), (0.05, (-20, -50)), (0.1, (40, -45)), (0.28, (0, -40))], "xy")},
        "torso": {"rotate": keyed([(0, -6), (0.05, 2), (0.1, -20), (0.28, -6)])},
        "head": {"rotate": keyed([(0, 0), (0.1, 8), (0.28, 0)])},
        "upper_arm_f": {"rotate": keyed([(0, 40), (0.05, 10), (0.1, 98), (0.18, 95), (0.28, 40)])},
        "forearm_f": {"rotate": keyed([(0, 95), (0.05, 120), (0.1, 0), (0.18, 2), (0.28, 95)])},
        "upper_arm_b": {"rotate": keyed([(0, 40), (0.1, -10), (0.28, 40)])},
        "cape": {"rotate": keyed([(0, -4), (0.1, -30), (0.28, -4)])},
    }
    return {"bones": B}


def anim_stomp():
    """Hop up, then drive straight down: legs locked, fists down, big impact squash."""
    B = {
        "hip": {"translate": keyed([(0, (0, -40)), (0.12, (0, 120)), (0.24, (0, 140)), (0.32, (0, -150)), (0.5, (0, -80)), (0.65, (0, -40))], "xy")},
        "torso": {"rotate": keyed([(0, -6), (0.24, 8), (0.32, -22), (0.65, -6)]),
                  "scale": keyed([(0, (1, 1)), (0.32, (1.08, 0.9)), (0.45, (1, 1))], "xy")},
        "cape": {"rotate": keyed([(0, -4), (0.24, 40), (0.32, 160), (0.45, 20), (0.65, -4)])},
    }
    for side in ("f", "b"):
        B[f"upper_arm_{side}"] = {"rotate": keyed([(0, 40), (0.24, 150), (0.32, 20), (0.65, 40)])}
        B[f"forearm_{side}"] = {"rotate": keyed([(0, 95), (0.24, 30), (0.32, 10), (0.65, 95)])}
        B[f"foot_target_{side}"] = {"translate": keyed([(0, (0, 0)), (0.12, (0, 120)), (0.24, (0, 140)), (0.32, (0, 0)), (0.65, (40 if side == "f" else -60, 0))], "xy")}
    return {"bones": B}


def anim_headspike():
    """Crouch, then spring straight up head-first with the horns."""
    B = {
        "hip": {"translate": keyed([(0, (0, -40)), (0.14, (0, -140)), (0.26, (0, 120)), (0.4, (0, 90)), (0.55, (0, -40))], "xy")},
        "torso": {"rotate": keyed([(0, -6), (0.14, -24), (0.26, 10), (0.55, -6)]),
                  "scale": keyed([(0, (1, 1)), (0.14, (1.05, 0.92)), (0.26, (0.94, 1.1)), (0.4, (1, 1))], "xy")},
        "head": {"rotate": keyed([(0, 0), (0.14, -20), (0.26, 30), (0.4, 24), (0.55, 0)])},
        "cape": {"rotate": keyed([(0, -4), (0.26, -170), (0.4, -150), (0.55, -4)])},
    }
    for side in ("f", "b"):
        B[f"upper_arm_{side}"] = {"rotate": keyed([(0, 40), (0.14, -40), (0.26, -70), (0.4, -60), (0.55, 40)])}
        B[f"forearm_{side}"] = {"rotate": keyed([(0, 95), (0.14, 60), (0.26, 10), (0.55, 95)])}
        B[f"foot_target_{side}"] = {"translate": keyed([(0, (0, 0)), (0.14, (0, 0)), (0.26, (0, 100)), (0.4, (0, 80)), (0.55, (40 if side == "f" else -60, 0))], "xy")}
    return {"bones": B}


def anim_rage():
    """Power up: hunch, then explode upright with a flame aura and a roar (loops the pulse)."""
    T = 1.0
    B = {
        "hip": {"translate": keyed([(0, (0, -40)), (0.25, (0, -90)), (0.45, (0, -20)), (T, (0, -30))], "xy")},
        "torso": {"rotate": keyed([(0, -6), (0.25, -26), (0.45, 8), (T, 6)]),
                  "scale": keyed([(0, (1, 1)), (0.45, (1.08, 1.06)), (0.7, (1.04, 1.03)), (T, (1.06, 1.05))], "xy")},
        "head": {"rotate": keyed([(0, 0), (0.25, -16), (0.45, 22), (T, 16)])},
        "cape": {"rotate": rotate_tl([(0, -4), (0.25, -10)] + [(round(0.45 + i * 0.05, 3), 150 + 12 * math.sin(i * 1.3)) for i in range(12)])},
        "aura": {"scale": keyed([(0, (0.2, 0.2)), (0.4, (0.2, 0.2)), (0.5, (1.1, 1.1)), (0.7, (0.95, 1.0)), (0.85, (1.05, 1.04)), (T, (1.0, 1.0))], "xy")},
    }
    for side in ("f", "b"):
        B[f"upper_arm_{side}"] = {"rotate": keyed([(0, 40), (0.25, 20), (0.45, -35), (T, -30)])}
        B[f"forearm_{side}"] = {"rotate": keyed([(0, 95), (0.25, 130), (0.45, 115), (T, 120)])}
    S = {"aura": {"attachment": attachment_keys([(0, None), (0.42, "flame")]),
                  "rgba": rgba_keys([(0, 0.0), (0.42, 0.2), (0.5, 1.0), (0.7, 0.75), (0.85, 0.95), (T, 0.8)])}}
    for n in BODY_SLOTS:
        S.setdefault(n, {})["rgba"] = [{"color": BODY_TINT[n] + "ff"},
                                       {"time": 0.45, "color": "ff9a80ff" if BODY_TINT[n] == "ffffff" else "c08070ff"},
                                       {"time": T, "color": "ffb8a0ff" if BODY_TINT[n] == "ffffff" else "c09080ff"}]
    return {"bones": B, "slots": S}


def anim_to_mist():
    T = 0.35
    B = {"torso": {"scale": keyed([(0, (1, 1)), (0.2, (0.85, 1.12)), (T, (0.6, 1.3))], "xy")},
         "mist": {"scale": keyed([(0, (0.3, 0.3)), (0.12, (0.3, 0.3)), (T, (1, 1))], "xy"),
                  "rotate": keyed([(0, 30), (T, 0)])}}
    S = body_alpha([(0, 1.0), (0.12, 0.8), (0.3, 0.0)])
    S["mist"] = {"attachment": attachment_keys([(0, None), (0.1, "mist")]),
                 "rgba": rgba_keys([(0, 0.0), (0.1, 0.2), (T, 0.95)])}
    return {"bones": B, "slots": S}


def anim_mist_loop():
    T = 1.0
    w = lambda t, ph=0.0: math.sin(TAU * t / T + ph)
    B = {"mist": {"rotate": rotate_tl(sample(T, 15, lambda t: 6 * w(t))),
                  "scale": scale_tl(sample(T, 15, lambda t: (1 + 0.06 * w(t, 0.5), 1 + 0.08 * w(t, 1.2)))),
                  "translate": xy_tl(sample(T, 15, lambda t: (0, 10 * w(t, 2.0))))}}
    S = body_alpha([(0, 0.0)])
    S["mist"] = {"attachment": attachment_keys([(0, "mist")]),
                 "rgba": rgba_keys([(0, 0.95), (0.5, 0.8), (T, 0.95)])}
    return {"bones": B, "slots": S}


def anim_from_mist():
    T = 0.35
    B = {"torso": {"scale": keyed([(0, (0.6, 1.3)), (0.2, (1.08, 0.94)), (T, (1, 1))], "xy")},
         "mist": {"scale": keyed([(0, (1, 1)), (T, (1.5, 1.4))], "xy")}}
    S = body_alpha([(0, 0.0), (0.08, 0.0), (0.25, 1.0)])
    S["mist"] = {"attachment": attachment_keys([(0, "mist"), (T, None)]),
                 "rgba": rgba_keys([(0, 0.95), (T, 0.0)])}
    return {"bones": B, "slots": S}


def main() -> None:
    constraints = [{"type": "ik", "name": f"leg_{side}_ik", "bones": [f"thigh_{side}", f"shin_{side}"],
                    "target": f"foot_target_{side}", "bendPositive": False}
                   for side in ("f", "b")]
    anims = {"idle": anim_idle(), "walk": anim_walk(), "jump": anim_jump(), "fall": anim_fall(),
             "float": anim_float(), "land": anim_land(), "strike": anim_strike(), "stomp": anim_stomp(),
             "headspike": anim_headspike(), "rage": anim_rage(), "to_mist": anim_to_mist(),
             "mist_loop": anim_mist_loop(), "from_mist": anim_from_mist()}
    height = round(NECK[1] + 480)
    data = rig.skeleton_json("x", anims, constraints,
                             bounds=(-500 * WORLD_SCALE, -10, 1000 * WORLD_SCALE, height * WORLD_SCALE))
    OUT_JSON.write_text(json.dumps(data, indent=1))
    (ART / "preview").mkdir(exist_ok=True)
    rig.preview(ART / "preview/setup_pose.png", size=(1200, height + 200))
    print(f"wrote {OUT_JSON.relative_to(ROOT)}: {len(data['bones'])} bones, {len(data['slots'])} slots, "
          f"animations={list(anims)}, height={height}")


if __name__ == "__main__":
    main()
