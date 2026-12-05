#!/usr/bin/env python3
"""Gate for a paper doll cut from its sheets (rig.py `doll`, next/animation_study.md).

Run it with the puppet venv's python:

    ~/.local/share/godot/app_userdata/ghost/puppet_venv/bin/python -I hosts/puppet/test_doll.py

On made sheets on flat magenta - a body sheet of nine pieces in two rows (a head, a chest with a neck and shoulders narrowing
to its waist, hips; an upper arm and a forearm painted long, a hand, a thigh, a shin, a foot, the rows' tops uneven), a hands
sheet at twice the size whose open hand is painted as a right hand (its thumb on the picture's left), and a heads sheet at twice
the size whose mouths and eyes change:

  1. IT IS CUT WHOLE: doll.json's pieces are every joint's (the right limbs the left's mirrored) and the mouth and eyes riding the
     head, and every picture it names is written.
  2. A LIMB IS PEGGED AT ITS ROUND ENDS: the upper arm's pivot is the middle of its top end's circle and the forearm's socket its
     bottom's, as the arm is scaled. CONTROL: the drawing's own top edge is a radius above the pivot.
  3. THE CHEST AND HIPS ARE PEGGED BY THEIR SHAPE: the head's socket down the neck by its half width, so the jaw covers the
     neck's round top (CONTROL: its top edge is that far above), its own left upper arm's on the right of the picture at a
     shoulder, set in from the edge; the thighs' in from the hips' bottom corners, the left one's on the right.
  4. THE ARMS ARE A PERSON'S: hanging, shoulder to wrist is ARM_REACH of the shoulder's height over the hip joints (CONTROL: as
     painted, far longer); the relaxed hand HAND_SHARE of the forearm (CONTROL: as painted, far longer); the open hand a left
     hand palm out, its thumb on the picture's right (CONTROL: as painted, on its left).
  5. A CLOAK IS MEASURED: this chest, narrowing under the shoulders, leaves its arms free (`cloak` false); one flaring out over
     them is a cloak.
  6. A HEAD'S CHANGES RIDE IT: the head is the body sheet's head's height; the open mouth a sticker in its lower half, smaller
     than it, and the shut eyes one in its upper half; the closed mouth and the open eyes draw nothing.
  7. A SHEET OF ANOTHER COUNT IS REFUSED, in words: two pieces painted touching make eight.
"""
import json
import sys
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import rig  # noqa: E402

MAGENTA = (255, 0, 255)
SKIN = (232, 190, 150)
CLOTH = (70, 100, 160)
INK = (20, 18, 16)
fails = 0


def check(ok, what):
    global fails
    if not ok:
        fails += 1
    print(("ok    " if ok else "FAIL  ") + what)


def capsule(d, x, y, w, h, fill):
    """A capsule [w] wide and [h] tall, its top-left at [x], [y]: round at both ends, outlined."""
    d.rounded_rectangle([x, y, x + w, y + h], radius=w // 2, fill=fill, outline=INK, width=4)


def body_sheet(path, touching=False, cloak=False):
    im = Image.new("RGB", (1536, 1024), MAGENTA)
    d = ImageDraw.Draw(im)
    d.ellipse([100, 80, 240, 250], fill=SKIN, outline=INK, width=4)                    # head
    # chest: a neck 60 wide on shoulders 220 wide, narrowing to its waist; or a cloak flaring out from them
    d.rectangle([450, 60, 510, 120], fill=SKIN, outline=INK, width=4)
    if cloak:
        d.polygon([(400, 110), (560, 110), (600, 150), (640, 420), (320, 420), (360, 150)], fill=CLOTH, outline=INK, width=4)
    else:
        d.polygon([(385, 110), (575, 110), (590, 125), (590, 150), (540, 420), (420, 420), (370, 150), (370, 125)], fill=CLOTH,
                  outline=INK, width=4)
    d.rounded_rectangle([700, 120 if not touching else 100, 900, 240], radius=20, fill=CLOTH, outline=INK, width=4)  # hips
    if touching:
        d.rectangle([585, 150, 705, 170], fill=CLOTH)
    capsule(d, 100, 560, 50, 300, CLOTH)                                                # upper arm, top 560, painted long
    capsule(d, 260, 580, 44, 280, SKIN)                                                 # forearm, painted long
    capsule(d, 400, 600, 52, 90, SKIN)                                                  # hand
    capsule(d, 560, 550, 70, 230, CLOTH)                                                # thigh
    capsule(d, 720, 570, 60, 220, CLOTH)                                                # shin
    d.rounded_rectangle([880, 600, 950, 650], radius=16, fill=INK)                      # foot
    im.save(path)


def hands_sheet(path):
    im = Image.new("RGB", (1536, 1024), MAGENTA)
    d = ImageDraw.Draw(im)
    capsule(d, 100, 300, 88, 180, SKIN)                                                 # relaxed: 180 long = 2 x the body's hand
    d.ellipse([365, 340, 425, 400], fill=SKIN, outline=INK, width=4)                    # open: its thumb on the picture's left
    d.rounded_rectangle([400, 300, 520, 500], radius=40, fill=SKIN, outline=INK, width=4)
    capsule(d, 700, 300, 96, 120, SKIN)
    capsule(d, 1000, 300, 70, 260, SKIN)
    im.save(path)


def heads_sheet(path):
    im = Image.new("RGB", (1536, 1024), MAGENTA)
    d = ImageDraw.Draw(im)
    for i, kind in enumerate(("closed", "open", "wide", "shut")):
        x = 60 + i * 370
        d.ellipse([x, 300, x + 280, 640], fill=SKIN, outline=INK, width=6)
        if kind == "shut":
            d.line([x + 80, 420, x + 120, 420], fill=INK, width=6)
            d.line([x + 160, 420, x + 200, 420], fill=INK, width=6)
        else:
            d.ellipse([x + 90, 405, x + 110, 435], fill=INK)
            d.ellipse([x + 170, 405, x + 190, 435], fill=INK)
        if kind == "closed" or kind == "shut":
            d.line([x + 110, 560, x + 170, 560], fill=INK, width=6)
        else:
            tall = 30 if kind == "open" else 60
            d.ellipse([x + 105, 545, x + 175, 545 + tall], fill=(90, 20, 30), outline=INK, width=4)
    im.save(path)


def reach(mask):
    """How far a hand drawn hanging reaches left and right of its wrist's middle across THUMB_BAND of its length."""
    ys, xs = np.nonzero(mask)
    top, h = ys.min(), ys.max() - ys.min() + 1
    wrist = xs[ys <= top + 0.1 * h].mean()
    band = (ys >= top + rig.THUMB_BAND[0] * h) & (ys <= top + rig.THUMB_BAND[1] * h)
    return wrist - xs[band].min(), xs[band].max() - wrist


def main():
    with tempfile.TemporaryDirectory() as tmp:
        t = Path(tmp)
        body_sheet(t / "body.png")
        hands_sheet(t / "hands.png")
        heads_sheet(t / "heads.png")
        out = t / "doll"
        res = rig.doll({"dir": str(out), "body": str(t / "body.png"), "hands": str(t / "hands.png"),
            "heads": str(t / "heads.png")})
        d = json.loads((out / "doll.json").read_text())
        p = d["pieces"]
        k = d["measured"]["arm_scale"]

        # 1. IT IS CUT WHOLE
        joints = {"hips", "chest", "head", "upper_arm_l", "forearm_l", "hand_l", "thigh_l", "shin_l", "foot_l",
                  "upper_arm_r", "forearm_r", "hand_r", "thigh_r", "shin_r", "foot_r"}
        check(set(p) == joints | {"mouth", "eyes"}, "every joint's piece, the mouth and the eyes: %s" % sorted(p))
        check(all(p[n + "_r"].get("mirror") == n + "_l" for n in ("upper_arm", "forearm", "hand", "thigh", "shin", "foot")),
              "the right limbs are the left's mirrored")
        named = [dr["image"] for pc in p.values() for dr in pc.get("drawings", {}).values() if dr.get("image")]
        check(len(named) == res["files"] and all((out / f).exists() for f in named),
            "every picture named is written (%d)" % len(named))

        # 2. A LIMB IS PEGGED AT ITS ROUND ENDS
        arm = np.asarray(Image.open(out / "upper_arm.png"))
        top = int(np.nonzero((arm[..., 3] > 128).any(axis=1))[0].min())
        piv = p["upper_arm_l"]["drawings"]["rest"]["pivot"]
        w = arm.shape[1]
        check(abs(piv[0] - w / 2.0) < 3.0 and abs(piv[1] - (top + 25.0 * k)) < 4.0,
              "the upper arm's pivot is its top circle's middle: %s (top %d, %d wide)" % (piv, top, w))
        check(piv[1] - top > 15.0, "CONTROL: its drawing's top edge is a radius above its pivot (%.0f px)" % (piv[1] - top))
        fore = np.asarray(Image.open(out / "forearm.png"))
        bottom = int(np.nonzero((fore[..., 3] > 128).any(axis=1))[0].max())
        sock = p["forearm_l"]["sockets"]["hand_l"]
        check(abs(sock[1] - (bottom - 22.0 * k)) < 4.0,
              "the forearm's socket is its bottom circle's middle: %s (bottom %d)" % (sock, bottom))

        # 3. THE CHEST AND HIPS ARE PEGGED BY THEIR SHAPE
        chest = np.asarray(Image.open(out / "chest.png"))[..., 3] > 128
        rows = np.nonzero(chest.any(axis=1))[0]
        cols = np.nonzero(chest.any(axis=0))[0]
        mid = (cols.min() + cols.max()) / 2.0
        cs = p["chest"]["sockets"]
        tuck = 30.5
        check(abs(cs["head"][0] - mid) < 3.0 and abs(cs["head"][1] - rows.min() - tuck) < 3.0,
              "the head's socket is down the neck by its half width, so the jaw covers its top: %s" % cs["head"])
        check(cs["head"][1] - rows.min() > 20.0, "CONTROL: the neck's top edge is that far above it (%.1f px)"
              % (cs["head"][1] - rows.min()))
        check(cs["upper_arm_l"][0] > mid + 60 and cs["upper_arm_r"][0] < mid - 60
              and abs(cs["upper_arm_l"][0] - (cols.max() - 25 * k)) < 4.0
              and abs(cs["upper_arm_l"][1] - (rows.min() + 50 + 25 * k)) < 6.0,
              "its left arm's socket on the picture's right at a shoulder, set in from its edge: %s / %s" % (cs["upper_arm_l"],
                  cs["upper_arm_r"]))
        hips = np.asarray(Image.open(out / "hips.png"))[..., 3] > 128
        hcols = np.nonzero(hips.any(axis=0))[0]
        hs = p["hips"]["sockets"]
        check(abs(hs["thigh_l"][0] - (hcols.max() - 35)) < 4.0 and abs(hs["thigh_r"][0] - (hcols.min() + 35)) < 4.0,
              "the thighs' sockets in from the hips' bottom corners, the left one's on the right: %s / %s" % (hs["thigh_l"],
                  hs["thigh_r"]))

        # 4. THE ARMS ARE A PERSON'S
        def apart(a, b):
            return float(np.hypot(a[0] - b[0], a[1] - b[1]))
        ps = {n: p[n]["drawings"]["rest"] for n in ("upper_arm_l", "forearm_l")}
        upper = apart(ps["upper_arm_l"]["pivot"], p["upper_arm_l"]["sockets"]["forearm_l"])
        fore = apart(ps["forearm_l"]["pivot"], p["forearm_l"]["sockets"]["hand_l"])
        drop = (p["chest"]["drawings"]["rest"]["pivot"][1] - cs["upper_arm_l"][1]) \
            + (hs["thigh_l"][1] - p["hips"]["sockets"]["chest"][1])
        check(abs((upper + fore) / (rig.ARM_REACH * drop) - 1.0) < 0.02,
              "hanging, shoulder to wrist is ARM_REACH of the shoulder's height over the hip joints: %.0f of %.0f px"
              % (upper + fore, rig.ARM_REACH * drop))
        check((upper + fore) / k > 1.2 * rig.ARM_REACH * drop, "CONTROL: as painted, far longer (%.0f px)" % ((upper + fore) / k))
        long = rig._ends(np.asarray(Image.open(out / "hand_relaxed.png"))[..., 3] > 128)["length"]
        check(abs(long / (rig.HAND_SHARE * fore) - 1.0) < 0.05,
              "the relaxed hand is HAND_SHARE of the forearm: %.0f of %.0f px" % (long, fore))
        check(180.0 > 1.5 * rig.HAND_SHARE * fore, "CONTROL: as painted, far longer (180 px)")
        left, right = reach(np.asarray(Image.open(out / "hand_open.png"))[..., 3] > 128)
        painted = np.asarray(Image.open(t / "hands.png").convert("RGB"))[290:510, 355:530]
        pleft, pright = reach(np.any(painted != MAGENTA, axis=2))
        check(right > left + 8, "the open hand's thumb is on the picture's right, a left hand palm out (%.0f > %.0f)" % (right,
              left))
        check(pleft > pright + 8, "CONTROL: as painted, on its left (%.0f > %.0f)" % (pleft, pright))

        # 5. A CLOAK IS MEASURED
        check(d["cloak"] is False, "this chest, narrowing under the shoulders, leaves its arms free (%.2f covered)"
              % d["measured"]["cover"])
        body_sheet(t / "cloak.png", cloak=True)
        cloaked = rig.doll({"dir": str(t / "cloaked"), "body": str(t / "cloak.png"), "hands": str(t / "hands.png"),
            "heads": str(t / "heads.png")})
        check(cloaked["cloak"] is True, "one flaring out over them is a cloak (%.2f covered)" % cloaked["measured"]["cover"])

        # 6. A HEAD'S CHANGES RIDE IT
        head = np.asarray(Image.open(out / "head.png"))
        hh = rig._height(head)
        check(abs(hh - 171.0) < 4.0, "the head is the body sheet's head's height (%.0f px)" % hh)
        md = p["mouth"]["drawings"]
        ed = p["eyes"]["drawings"]
        check(md["closed"]["image"] == "" and ed["open"]["image"] == "", "the closed mouth and the open eyes draw nothing")
        hb = rig._bbox(head[..., 3] > 128)
        cy = (hb[1] + hb[3]) / 2.0

        def where(dr):
            im = np.asarray(Image.open(out / dr["image"]))
            b = rig._bbox(im[..., 3] > 128)
            return -dr["pivot"][1] + (b[1] + b[3]) / 2.0, im.shape[0] * im.shape[1]
        my, marea = where(md["open"])
        ey, _ = where(ed["shut"])
        check(my > cy and marea < 0.4 * head.shape[0] * head.shape[1],
            "the open mouth is a small sticker in its lower half (%.0f > %.0f)" % (my, cy))
        check(ey < cy, "the shut eyes are one in its upper half (%.0f < %.0f)" % (ey, cy))
        check("wide" in md, "and a wide mouth")

        # 7. A SHEET OF ANOTHER COUNT IS REFUSED
        body_sheet(t / "touching.png", touching=True)
        try:
            rig.doll({"dir": str(t / "bad"), "body": str(t / "touching.png"), "hands": str(t / "hands.png"),
                "heads": str(t / "heads.png")})
            check(False, "two pieces painted touching are refused")
        except rig.SpecError as e:
            check("8 pieces" in str(e) and "9" in str(e), "two pieces painted touching are refused: %s" % e)
    print("test_doll:", "ok" if fails == 0 else "%d failed" % fails)
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(main())
