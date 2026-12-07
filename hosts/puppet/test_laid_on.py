#!/usr/bin/env python3
"""Gate for a drawing laid on the one it was painted from (rig.py `sticker` with a `base`, StickerPoses `same`).

Run it with any python that has numpy, scipy and Pillow (the puppet or the paint venv):

    ~/.local/share/godot/app_userdata/ghost/puppet_venv/bin/python -I hosts/puppet/test_laid_on.py

On made paintings - a figure (a body, a head with two eyes and a shut mouth, outlined in ink) on flat magenta, cut as the
base, and the same figure painted again as a painter redraws it: a little bigger, a few pixels over, its mouth open:

  1. IT IS THE BASE'S SIZE, AND THE BASE EVERYWHERE BUT THE MOUTH: the body, the eyes, the outline and the feet are the base's to
     the pixel, and what is laid lies round the mouth alone. CONTROLS: the new painting differs from the base there (it moved),
     and kept without a strong change anywhere in it (TONE_SURE no more than TONE), the head's outline a pixel off is laid too.
  2. THE MOUTH IS THE NEW ONE: the middle of the open mouth is dark. CONTROL: in the base it is skin.
  3. A DRAWING CHANGED IN MORE THAN ONE SMALL PLACE IS REFUSED (the body painted another color), and so is one with nothing
     changed, each said in words.
  4. A SMALL MOUTH ON A FULL FIGURE IS LAID: an open mouth a sixtieth of the figure's height, as a full figure's is - its
     middle the open mouth's color. CONTROL: in the base it is not.
  5. A HEAD WHOSE JAW DROPS IS ITS BASE WITH ITS MOUTH OPENED (`laid_on`'s `crown`, as a face sheet's heads are laid): a head
     alone whose wide mouth drops its chin an eighth of its height lower is laid at its own size from its crown - the open
     mouth's middle its color, the dropped chin under the base's, and nothing laid above its mouth. CONTROL: brought to its
     base's height on its base's chin, it is a smaller head - its chin the base's, laid again from its crown down.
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
SKIN = (232, 196, 160)
COAT = (70, 110, 160)
INK = (20, 18, 16)
fails = 0


def check(ok, what):
    global fails
    print(("  ok    " if ok else "  FAIL  ") + what)
    if not ok:
        fails += 1


MOUTH = (470, 420, 554, 480)
SMALL_MOUTH = (500, 443, 524, 457)
CAVITY = (60, 20, 24)


def painting(scale=1.0, shift=(0, 0), mouth_open=False, coat=COAT, mouth=MOUTH, lip=8):
    """A figure on flat magenta, 1024 x 1536, as a painter would hand it back: its mouth open in the box [mouth], outlined [lip]
    px wide."""
    img = Image.new("RGB", (1024, 1536), MAGENTA)
    d = ImageDraw.Draw(img)
    cx, feet = 512 + shift[0], 1420 + shift[1]

    def p(x, y):
        return (cx + (x - 512) * scale, feet + (y - 1420) * scale)

    def box(x0, y0, x1, y1):
        a, b = p(x0, y0), p(x1, y1)
        return [a[0], a[1], b[0], b[1]]

    w = max(2, round(8 * scale))
    d.rectangle(box(380, 560, 644, 1420), fill=coat, outline=INK, width=w)
    d.ellipse(box(392, 160, 632, 560), fill=SKIN, outline=INK, width=w)
    d.ellipse(box(450, 300, 486, 336), fill=INK)
    d.ellipse(box(538, 300, 574, 336), fill=INK)
    if mouth_open:
        d.ellipse(box(*mouth), fill=CAVITY, outline=INK, width=max(2, round(lip * scale)))
    else:
        d.line([p(470, 450), p(554, 450)], fill=INK, width=w)
    return img


def head(jaw=0, wide=False):
    """A head alone (RGBA, clear round it) as a face sheet paints one: its chin [jaw] px lower and its mouth open wide for
    [wide]."""
    img = Image.new("RGBA", (440, 560), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for color, g in ((INK, 6), (SKIN, 0)):
        d.ellipse((100 - g, 60 - g, 340 + g, 380 + g), fill=color)
        d.ellipse((100 - g, 60 + jaw - g, 340 + g, 380 + jaw + g), fill=color)
        d.rectangle((100 - g, 220, 340 + g, 220 + jaw), fill=color)
    d.ellipse((170, 180, 196, 206), fill=INK)
    d.ellipse((244, 180, 270, 206), fill=INK)
    if wide:
        d.ellipse((175, 280, 265, 320 + jaw), fill=CAVITY, outline=INK, width=6)
    else:
        d.line([(180, 300), (260, 300)], fill=INK, width=6)
    return np.asarray(img)


def cut(img, folder, name, base=None):
    src = folder / (name + "_painted.png")
    img.save(src)
    spec = {"src": str(src), "out": str(folder / (name + ".png")), "dir": str(folder)}
    if base:
        spec["base"] = str(base)
    return rig.sticker(spec)


def run():
    with tempfile.TemporaryDirectory() as t:
        folder = Path(t)
        cut(painting(), folder, "base")
        base = np.asarray(Image.open(folder / "base.png").convert("RGBA")).astype(int)
        moved = painting(scale=1.02, shift=(5, -4), mouth_open=True)
        res = cut(moved, folder, "speak", folder / "base.png")
        out = np.asarray(Image.open(folder / "speak.png").convert("RGBA")).astype(int)
        print("laid:", json.dumps(res.get("laid")))
        check(out.shape == base.shape, "1. it is the base's size (%s, base %s)" % (out.shape, base.shape))
        if out.shape != base.shape:
            return
        bb = rig._bbox(base[..., 3] > 128)
        # where the base's figure is, in its own coordinates: its painting's (512, 1420) feet, cropped
        ox = (bb[0] + bb[2]) / 2.0 - 512.0
        oy = bb[3] - 1420.0 - 4
        far = [(512, 900), (468, 318), (556, 318), (384, 1000), (512, 1400), (400, 400)]
        same = all(np.abs(out[round(y + oy), round(x + ox)] - base[round(y + oy), round(x + ox)]).max() <= 1 for x, y in far)
        check(same, "1. the body, the eyes, the outline and the feet are the base's to the pixel")
        raw = np.asarray(Image.open(folder / "speak_painted.png").convert("RGB")).astype(int)
        check(np.abs(raw[318, 468] - np.array(SKIN)).max() < 40 or np.abs(raw[322, 472] - np.array(INK)).max() > 40,
              "1. CONTROL: the new painting differs from the base there (it moved)")
        mx, my = round(512 + ox), round(450 + oy)
        check(out[my, mx, :3].max() < 110, "2. the middle of the open mouth is dark (%s)" % out[my, mx, :3].tolist())
        check(base[my, mx, :3].max() > 150, "2. CONTROL: in the base it is skin (%s)" % base[my, mx, :3].tolist())
        tall = bb[3] - bb[1]
        near = 0.012 * tall
        around = (MOUTH[0] + ox - near, MOUTH[1] + oy - near, MOUTH[2] + ox + near, MOUTH[3] + oy + near)

        def inside(patch):
            return patch[0] >= around[0] and patch[1] >= around[1] and patch[2] <= around[2] and patch[3] <= around[3]

        patch = res["laid"]["patch"]
        check(inside(patch), "1. what is laid lies round the mouth alone (%s in %s)" % (patch, [round(v) for v in around]))
        sure = rig.TONE_SURE
        rig.TONE_SURE = rig.TONE
        try:
            loose = cut(moved, folder, "loose", folder / "base.png")["laid"]["patch"]
        finally:
            rig.TONE_SURE = sure
        check(not inside(loose), "1. CONTROL: kept without a strong change, the outline is laid too (%s)" % loose)
        try:
            recolored = painting(scale=1.02, shift=(5, -4), mouth_open=True, coat=(200, 60, 40))
            cut(recolored, folder, "recolored", folder / "base.png")
            check(False, "3. a drawing changed in more than one place is refused")
        except rig.SpecError as e:
            check("more than one" in str(e) or "changed" in str(e),
                  "3. a drawing changed in more than one place is refused: %s" % e)
        try:
            cut(painting(), folder, "unchanged", folder / "base.png")
            check(False, "3. a drawing with nothing changed is refused")
        except rig.SpecError as e:
            check("nothing changed" in str(e), "3. a drawing with nothing changed is refused: %s" % e)
        small = painting(scale=1.02, shift=(5, -4), mouth_open=True, mouth=SMALL_MOUTH, lip=3)
        try:
            cut(small, folder, "small", folder / "base.png")
            got = np.asarray(Image.open(folder / "small.png").convert("RGBA")).astype(int)
            sx, sy = round((SMALL_MOUTH[0] + SMALL_MOUTH[2]) / 2 + ox), round((SMALL_MOUTH[1] + SMALL_MOUTH[3]) / 2 + oy)
            check(np.abs(got[sy, sx, :3] - np.array(CAVITY)).max() < 25, "4. a small mouth on a full figure is laid: its middle "
                  "is the mouth's (%s)" % got[sy, sx, :3].tolist())
            check(np.abs(base[sy, sx, :3] - np.array(CAVITY)).max() > 60, "4. CONTROL: in the base it is not (%s)"
                  % base[sy, sx, :3].tolist())
        except rig.SpecError as e:
            check(False, "4. a small mouth on a full figure is laid: %s" % e)
    rest, dropped = head(), head(jaw=40, wide=True)
    base_chin = int(np.nonzero((rest[..., 3] > 128).any(axis=1))[0].max())
    eyes = 206
    try:
        laid, info = rig.laid_on(rest, dropped, zone_share=1.0, most=rig.HEAD_CHANGE_MOST, alone=True, crown=True)
        chin = int(np.nonzero((laid[..., 3] > 128).any(axis=1))[0].max())
        mid = laid[320, 220, :3].astype(int)
        check(np.abs(mid - np.array(CAVITY)).max() < 25 and chin >= base_chin + 30 and info["laid"]["patch"][1] > eyes,
              "5. a head whose jaw drops is laid from its crown: the open mouth's middle %s, its chin at %d under the base's %d, "
              "what is laid from row %d, under its eyes" % (mid.tolist(), chin, base_chin, info["laid"]["patch"][1]))
    except rig.SpecError as e:
        check(False, "5. a head whose jaw drops is laid from its crown: %s" % e)
    try:
        laid, info = rig.laid_on(rest, dropped, zone_share=1.0, most=rig.HEAD_CHANGE_MOST, alone=True)
        chin = int(np.nonzero((laid[..., 3] > 128).any(axis=1))[0].max())
        check(chin < base_chin + 10 and info["laid"]["patch"][1] < eyes,
              "5. CONTROL: brought to its base's height, a smaller head: its chin at %d (the base's %d), laid from row %d"
              % (chin, base_chin, info["laid"]["patch"][1]))
    except rig.SpecError as e:
        check(True, "5. CONTROL: brought to its base's height, it is refused: %s" % e)


if __name__ == "__main__":
    run()
    print("ALL OK" if fails == 0 else "%d FAILED" % fails)
    sys.exit(1 if fails else 0)
