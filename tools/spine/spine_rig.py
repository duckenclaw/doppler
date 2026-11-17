"""Shared rig builder for the Spine characters.

A rig is described in *world* coordinates (y up, origin on the ground under the
character): every bone sits on a joint, and every image is pinned by one of its
own pixels to its bone's origin. `Rig` converts that to Spine 4.3 bone-local
JSON, and the timeline helpers turn smooth functions / hand keys into keys.
"""
from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageChops

SPINE_VERSION = "4.3.26"
DOWN = -90.0
UP = 90.0
TAU = math.tau


def rot(v, deg):
    r = math.radians(deg)
    return (v[0] * math.cos(r) - v[1] * math.sin(r), v[0] * math.sin(r) + v[1] * math.cos(r))


class Rig:
    def __init__(self, images: Path):
        self.images = images
        # name -> (parent, world_x, world_y, world_rotation_deg, length, extra)
        self.bones: dict[str, tuple] = {"root": (None, 0.0, 0.0, 0.0, 0.0, {})}
        self.slots: list[dict] = []
        self.extra_attachments: dict[str, dict] = {}   # slot -> {name: attachment json}

    # ---- authoring -------------------------------------------------------
    def bone(self, name, parent, x, y, rotation=0.0, length=0.0, **extra):
        self.bones[name] = (parent, float(x), float(y), float(rotation), float(length), extra)

    def world(self, name):
        _, x, y, r, _, _ = self.bones[name]
        return x, y, r

    def slot(self, name, bone, image, anchor, scale=1.0, color=None, blend=None, attachment=None,
             visible=True, rotation=0.0):
        """Pin `anchor` (image px, y down; None = image centre) to the bone's origin.

        `rotation` is the image's world rotation in the setup pose (degrees).
        """
        self.slots.append(dict(name=name, bone=bone, image=image, anchor=anchor, scale=scale, color=color,
                               blend=blend, attachment=attachment or image, visible=visible, rotation=rotation))

    def add_attachment(self, slot, name, image, anchor, scale=1.0, rotation=0.0):
        """Extra (initially hidden) attachment on an existing slot."""
        s = next(s for s in self.slots if s["name"] == slot)
        self.extra_attachments.setdefault(slot, {})[name] = self._attachment(
            dict(bone=s["bone"], image=image, anchor=anchor, scale=scale, attachment=name, rotation=rotation))

    def img_size(self, name):
        with Image.open(self.images / f"{name}.png") as im:
            return im.size

    # ---- export ----------------------------------------------------------
    def bone_json(self) -> list[dict]:
        out = []
        for name, (parent, wx, wy, wr, length, extra) in self.bones.items():
            b = {"name": name}
            if parent:
                b["parent"] = parent
                px, py, pr = self.world(parent)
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
            b.update(extra)
            out.append(b)
        return out

    def _attachment(self, s: dict) -> dict:
        w, h = self.img_size(s["image"])
        bx, by, br = self.world(s["bone"])
        sc = s["scale"]
        ir = s.get("rotation", 0.0)
        if s["anchor"] is None:
            off = (0.0, 0.0)
        else:
            ax, ay = s["anchor"]
            off = rot((sc * (w / 2 - ax), -sc * (h / 2 - ay)), ir)
        lx, ly = rot(off, -br)
        a = {"x": round(lx, 2), "y": round(ly, 2), "rotation": round(ir - br, 3), "width": w, "height": h}
        if sc != 1.0:
            a["scaleX"] = a["scaleY"] = sc
        if s["attachment"] != s["image"]:
            a["path"] = s["image"]
        return a

    def skeleton_json(self, name: str, animations: dict, constraints: list | None = None,
                      bounds=(-400, -10, 800, 2000)) -> dict:
        skins = {}
        for s in self.slots:
            skins.setdefault(s["name"], {})[s["attachment"]] = self._attachment(s)
        for slot, atts in self.extra_attachments.items():
            skins.setdefault(slot, {}).update(atts)
        slots = []
        for s in self.slots:
            j = {"name": s["name"], "bone": s["bone"]}
            if s["visible"]:
                j["attachment"] = s["attachment"]
            if s["color"]:
                j["color"] = s["color"]
            if s["blend"]:
                j["blend"] = s["blend"]
            slots.append(j)
        x, y, w, h = bounds
        data = {
            "skeleton": {"hash": name, "spine": SPINE_VERSION, "x": x, "y": y, "width": w, "height": h,
                         "images": "./images/", "audio": ""},
            "bones": self.bone_json(),
            "slots": slots,
        }
        if constraints:
            # Spine 4.3 keeps all constraints in one "constraints" list (the old "ik" key is ignored).
            data["constraints"] = constraints
        data["skins"] = [{"name": "default", "attachments": skins}]
        data["animations"] = animations
        return data

    # ---- preview ---------------------------------------------------------
    def preview(self, path: Path, size=(900, 2000), origin_y_pad=60, bg=(92, 108, 150, 255)) -> None:
        """Composite the setup pose to check placement (visible slots only)."""
        W, H = size
        canvas = Image.new("RGBA", (W, H), bg)
        ox, oy = W / 2, H - origin_y_pad
        for s in self.slots:
            if not s["visible"]:
                continue
            im = Image.open(self.images / f"{s['image']}.png").convert("RGBA")
            sc = s["scale"]
            if sc != 1.0:
                im = im.resize((round(im.width * sc), round(im.height * sc)), Image.LANCZOS)
            bx, by, _ = self.world(s["bone"])
            ax, ay = (im.width / 2, im.height / 2) if s["anchor"] is None else (s["anchor"][0] * sc, s["anchor"][1] * sc)
            if s.get("rotation"):
                # Rotate around the anchor (PIL rotates counter-clockwise for positive angles).
                big = Image.new("RGBA", (im.width * 3, im.height * 3), (0, 0, 0, 0))
                big.alpha_composite(im, (int(im.width * 1.5 - ax), int(im.height * 1.5 - ay)))
                im = big.rotate(s["rotation"], resample=Image.BICUBIC)
                ax, ay = im.width / 2, im.height / 2
            if s["color"]:
                r, g, b, a = (int(s["color"][i:i + 2], 16) / 255 for i in (0, 2, 4, 6))
                ch = im.split()
                im = Image.merge("RGBA", [c.point(lambda v, k=k: int(v * k)) for c, k in zip(ch, (r, g, b, a))])
            x, y = int(ox + bx - ax), int(oy - by - ay)
            # paste() accepts negative offsets (alpha_composite does not): build a full layer.
            layer = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
            layer.paste(im, (x, y), im)
            if s["blend"] == "additive":
                lay = Image.new("RGB", canvas.size, (0, 0, 0))
                lay.paste(layer, mask=layer.split()[3])
                canvas = ImageChops.add(canvas.convert("RGB"), lay).convert("RGBA")
            else:
                canvas = Image.alpha_composite(canvas, layer)
        canvas.save(path)


# ---- timelines ----------------------------------------------------------------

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


scale_tl = xy_tl


def ease(x: float) -> float:
    return 0.5 - 0.5 * math.cos(math.pi * max(0.0, min(1.0, x)))


def keyed(points, kind="rotate", fps: int = 30):
    """Hand-keyed timeline from [(time, value)] with ease-in-out sampling between keys."""
    out = []
    for (t0, v0), (t1, v1) in zip(points, points[1:]):
        steps = max(2, int((t1 - t0) * fps))
        for i in range(steps):
            u = i / steps
            e = ease(u)
            v = (v0 + (v1 - v0) * e) if kind == "rotate" else tuple(a + (b - a) * e for a, b in zip(v0, v1))
            out.append((round(t0 + (t1 - t0) * u, 4), v))
    out.append((points[-1][0], points[-1][1]))
    return rotate_tl(out) if kind == "rotate" else xy_tl(out)


def rgba_keys(points):
    """[(time, alpha 0..1)] -> slot rgba timeline (white tint)."""
    out = []
    for t, a in points:
        k = {"color": "ffffff" + format(int(max(0, min(1, a)) * 255), "02x")}
        if t:
            k["time"] = t
        out.append(k)
    return out


def attachment_keys(points):
    """[(time, attachment name or None)] -> slot attachment timeline."""
    out = []
    for t, name in points:
        k = {"name": name}
        if t:
            k["time"] = t
        out.append(k)
    return out
