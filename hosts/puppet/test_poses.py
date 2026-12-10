#!/usr/bin/env python3
"""Gate for a character's key poses cut from the sheets painted over its guides (rig.py `poses`, PoseMaker).

Run it with the puppet venv's python:

    ~/.local/share/godot/app_userdata/ghost/puppet_venv/bin/python -I hosts/puppet/test_poses.py

On made sheets on flat magenta - a guide of three plain figures (a body and a round head) and its painting, the second figure
painted a little right of its place with an arm reaching into the third's cell, each painted head's mouth lower than the heads
sheet draws it and the third's not painted at all; and a heads guide of four heads and its painting (mouth closed, open, wide,
eyes shut):

  1. EVERY POSE IS CUT WHOLE: three cels written, the second's arm in its own cel though it reaches into the next cell (CONTROL:
     the third cel is only as wide as its own figure).
  2. ITS FEET COME FROM ITS GUIDE: a cel's `ground` is its guide's, on the cel's own pixels - the middle of the figure's bottom.
  3. ITS FACE IS STICKERS: the open and wide mouths and the shut eyes written, and every cel's head found.
  4. A STICKER LIES ON THE CEL'S OWN FEATURES: the open mouth's middle on the cel's own mouth (CONTROL: where the head's fit
     alone puts it, it is off by most of the difference).
  5. A FEATURE PAINTED OTHERWISE TAKES NO STICKER: the third, its mouth not painted, takes no mouth stickers and its eyes still
     (CONTROL: the first takes both).
  6. A HEADS SHEET OF ANOTHER COUNT IS REFUSED, in words: three heads painted.
  7. THE MOUTHS ARE PAINTED ON THE VIEW'S OWN HEAD: a mouth sheet of one row (the cels' head as painted, repeated, each copy with
     one mouth) gives that view's stickers, and the wide mouth lies on the first cel's own mouth, never the heads sheet's
     stickers there (CONTROL: a copy painted no different from the rest - the closed mouth - gives no sticker).
  8. A BIG HEAD IS LOOKED FOR SMALL FIRST AND FOUND WHERE LOOKING EVERYWHERE FINDS IT: a head 240 px across moved (13, -9) from
     where it is looked for is found there by the search over shrunk copies, as by the search over every place at full size
     (CONTROL: moved past the reach, it is not found there).
  9. A VIEW'S FACE OVER TWO SHEETS IS ONE ROW: a second face sheet, its heads smaller and elsewhere on it, gives that view's
     expression (`face_<key>`) and look (`look_<key>`) stickers, and the look's eyes lie on the cel's own eyes, raised
     (CONTROL: its guide saying its heads are 20 px from where they were painted, the look lands elsewhere or nowhere). The
     view's head is its largest sheet's: the second's, painted half again as big (CONTROL: the first's, the second smaller).
 10. THE KIT IS SEEN WHOLE: kit.png beside bank.json holds a row of the cels and, below it, each view's head with each sticker
     laid on it (CONTROL: with no face sheet, the row of cels alone).
 11. WHAT BLOWS IS WHAT LIES OFF THE BODY: every cel has its wind mask beside it (`sway`); on a made cel - a body painted over
     its guide's, a head, and a long strand off to one side - the mask is 0 on the body and in the head's disc, and above 0.8 at
     the strand's tip (CONTROL: with the guide left out, the strand's root is no longer 0).
"""
import json
import math
import sys
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import rig  # noqa: E402

MAGENTA = (255, 0, 255)
CELL = (200, 400)
SKIN = (224, 172, 120)
CLOTH = (120, 70, 40)
INK = (30, 20, 15)
# where a mouth is drawn below a head's middle, a share of its radius: on the heads sheet, and on the painted cels
SHEET_MOUTH = 0.45
CEL_MOUTH = 0.62
FIGURES = [(100, 30), (100, 30), (100, 30)]   # each cell's figure: its middle across, its head's radius
HAIR = (90, 50, 25)


def head(d, cx, cy, r, mouth, eyes="open", painted=True):
    """A round head drawn at ([cx], [cy]) - its hair, eyes and [mouth] (how far below its middle, a share of [r], and closed,
    open or wide; None for none) - or, not [painted], a guide's plain disc."""
    if not painted:
        d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=(240, 240, 240), outline=(60, 60, 60), width=2)
        return
    d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=SKIN, outline=INK, width=max(2, r // 12))
    d.pieslice((cx - r, cy - r, cx + r, cy + r), 180, 360, fill=HAIR, outline=INK, width=max(2, r // 12))
    for ex in (cx - r * 0.38, cx + r * 0.38):
        if eyes == "open":
            d.ellipse((ex - r * 0.1, cy - r * 0.05, ex + r * 0.1, cy + r * 0.15), fill=INK)
        elif eyes == "up":
            d.ellipse((ex - r * 0.1, cy - r * 0.22, ex + r * 0.1, cy - r * 0.02), fill=INK)
        else:
            d.line((ex - r * 0.14, cy + r * 0.05, ex + r * 0.14, cy + r * 0.05), fill=INK, width=max(2, r // 15))
    if mouth is None:
        return
    my = cy + mouth[0] * r
    if mouth[1] == "closed":
        d.line((cx - r * 0.25, my, cx + r * 0.25, my), fill=INK, width=max(2, r // 15))
    else:
        h = r * (0.12 if mouth[1] == "open" else 0.25)
        d.ellipse((cx - r * 0.22, my - h, cx + r * 0.22, my + h), fill=(70, 15, 20), outline=INK, width=2)


def figure(d, cx, r, painted, arm=0, mouth=True):
    top = 60
    hy = top + r
    body = (cx - 32, hy + r, cx + 32, 360)
    if painted:
        d.rectangle(body, fill=CLOTH, outline=INK, width=3)
        if arm:
            d.rectangle((cx + 32, hy + r + 30, cx + 32 + arm, hy + r + 46), fill=CLOTH, outline=INK, width=3)
        head(d, cx, hy, r, (CEL_MOUTH, "closed") if mouth else None)
    else:
        d.rectangle(body, fill=(240, 240, 240), outline=(60, 60, 60), width=2)
        head(d, cx, hy, r, None, painted=False)
    return {"ground": [cx, 360], "head": {"at": [cx, hy], "up": [0, -1], "size": 2.0 * r}}


def sheets(t, heads_count=4):
    guide = Image.new("RGB", (CELL[0] * 3, CELL[1]), MAGENTA)
    paint = Image.new("RGB", guide.size, MAGENTA)
    g, p = ImageDraw.Draw(guide), ImageDraw.Draw(paint)
    cells = []
    for i, (cx, r) in enumerate(FIGURES):
        x0 = CELL[0] * i
        c = figure(g, x0 + cx, r, False)
        figure(p, x0 + cx + (12 if i == 1 else 0), r, True, arm=110 if i == 1 else 0, mouth=i != 2)
        cells.append({"pose": "p%d" % i, "rect": [x0, 0, CELL[0], CELL[1]], "ground": c["ground"], "head": c["head"]})
    guide.save(t / "guide_0.png")
    paint.save(t / "sheet_0.png")
    hg = Image.new("RGB", (CELL[0] * 4, CELL[1]), MAGENTA)
    hp = Image.new("RGB", hg.size, MAGENTA)
    a, b = ImageDraw.Draw(hg), ImageDraw.Draw(hp)
    head_cells = []
    states = [("closed", "open"), ("open", "open"), ("wide", "open"), ("closed", "shut")][:heads_count]
    for i in range(4):
        cx, cy, r = CELL[0] * i + 100, 200, 60
        head(a, cx, cy, r, None, painted=False)
        if i < len(states):
            head(b, cx, cy, r, (SHEET_MOUTH, states[i][0]), eyes=states[i][1])
        head_cells.append({"rect": [CELL[0] * i, 0, CELL[0], CELL[1]], "head": {"at": [cx, cy], "up": [0, -1], "size": 2.0 * r}})
    hg.save(t / "guide_heads.png")
    hp.save(t / "sheet_heads.png")
    layout = {"tall_px": 300, "yaw": 28, "sheets": [{"key": "0", "guide": str(t / "guide_0.png"),
              "painted": str(t / "sheet_0.png"), "cells": cells}],
              "heads": {"key": "heads", "guide": str(t / "guide_heads.png"), "painted": str(t / "sheet_heads.png"),
                        "cells": head_cells}}
    (t / "guides.json").write_text(json.dumps(layout))
    return t / "guides.json"


FAILS = []


def sway_cel():
    """A made cel 300 px tall: a body (the guide's and the painting's), a round head, and a strand 90 px long to its right."""
    w, h, tall = 260, 320, 300.0
    body = np.zeros((h, w), bool)
    body[80:310, 70:130] = True
    alpha = body.astype(np.float32)
    hx, hy, hr = 100.0, 45.0, 30.0
    ys, xs = np.mgrid[0:h, 0:w]
    disc = (xs - hx) ** 2 + (ys - hy) ** 2 <= hr * hr
    alpha[disc] = 1.0
    body |= disc
    alpha[150:156, 130:220] = 1.0
    m = rig.sway_mask(alpha, body, (hx, hy), (0, -1), 2.0 * hr, tall)
    check(float(m[body].max()) == 0.0 and float(m[disc].max()) == 0.0,
          "the mask is 0 on the body and in the head's disc (%.3f, %.3f)" % (m[body].max(), m[disc].max()))
    check(float(m[153, 217]) > 0.8, "and above 0.8 at the strand's tip (%.3f)" % m[153, 217])
    bare = rig.sway_mask(alpha, None, (hx, hy), (0, -1), 2.0 * hr, tall)
    check(float(bare[153, 132]) > 0.0 and float(m[153, 132]) == 0.0,
          "CONTROL: with the guide left out, the strand's root is no longer 0 (%.3f, with it %.3f)"
          % (bare[153, 132], m[153, 132]))


def check(ok, what):
    print(("ok   " if ok else "FAIL ") + what)
    if not ok:
        FAILS.append(what)


def mouth_middle(rgba):
    """The middle of what is darkest in [rgba] (a sticker): its mouth."""
    lum = rgba[..., :3].astype(np.float32).mean(axis=2)
    ys, xs = np.nonzero((lum < 90) & (rgba[..., 3] > 128))
    return xs.mean(), ys.mean()


def main():
    with tempfile.TemporaryDirectory() as tmp:
        t = Path(tmp)
        layout = sheets(t)
        out = t / "poses"
        rig.poses({"dir": str(out), "layout": str(layout)})
        bank = json.loads((out / "bank.json").read_text())
        cels = bank["cels"]

        # 1. EVERY POSE IS CUT WHOLE
        sizes = {k: Image.open(out / c["image"]).size for k, c in cels.items()}
        check(sorted(cels) == ["p0", "p1", "p2"] and all((out / c["image"]).exists() for c in cels.values()),
              "three cels written: %s" % sorted(cels))
        check(sizes["p1"][0] >= 64 + 110, "the second's arm is in its own cel (%d px wide)" % sizes["p1"][0])
        check(sizes["p2"][0] < 64 + 20, "CONTROL: the third cel is only as wide as its own figure (%d px)" % sizes["p2"][0])

        # 2. ITS FEET COME FROM ITS GUIDE
        g = cels["p0"]["ground"]
        a = np.asarray(Image.open(out / cels["p0"]["image"]))[..., 3] > 128
        ys, xs = np.nonzero(a)
        check(abs(g[0] - (xs.min() + xs.max()) / 2.0) < 2.0 and abs(g[1] - ys.max()) < 3.0,
              "a cel's ground is the middle of its figure's bottom: %s (figure %d-%d, bottom %d)"
              % (g, xs.min(), xs.max(), ys.max()))

        # 3. ITS FACE IS STICKERS
        st = bank["face"]["stickers"]
        check(set(st) == {"mouth_open", "mouth_wide", "eyes_shut"} and all((out / s["image"]).exists() for s in st.values()),
              "the open and wide mouths and the shut eyes written: %s" % sorted(st))
        check(all(c["face"]["fits"] for c in cels.values()), "every cel's head found: %s"
              % [round(c["face"]["error"], 1) for c in cels.values()])

        # 4. A STICKER LIES ON THE CEL'S OWN FEATURES
        f = cels["p0"]["face"]
        sp = np.asarray(Image.open(out / st["mouth_open"]["image"]).convert("RGBA"))
        mx, my = mouth_middle(sp)
        ox, oy, xx, xy, yx, yy = f["stickers"]["mouth_open"]
        laid = (ox + xx * mx + yx * my, oy + xy * mx + yy * my)
        r = FIGURES[0][1]
        hx, hy = cels["p0"]["head"]["at"]
        want = (hx, hy + CEL_MOUTH * r)
        k, turn = f["scale"], f["turn"]
        anchor = bank["face"]["anchor"]
        hm = (st["mouth_open"]["at"][0] + mx - anchor[0], st["mouth_open"]["at"][1] + my - anchor[1])
        alone = (f["at"][0] + k * (math.cos(turn) * hm[0] - math.sin(turn) * hm[1]),
                 f["at"][1] + k * (math.sin(turn) * hm[0] + math.cos(turn) * hm[1]))
        off = math.dist(laid, want)
        off_alone = math.dist(alone, want)
        gap = (CEL_MOUTH - SHEET_MOUTH) * r
        check(off < 1.5, "the open mouth's middle on the cel's own mouth (%.2f px off)" % off)
        check(off_alone > 0.6 * gap, "CONTROL: the head's fit alone puts it %.2f px off (the mouths differ by %.1f)"
              % (off_alone, gap))

        # 5. A FEATURE PAINTED OTHERWISE TAKES NO STICKER
        third = cels["p2"]["face"].get("stickers", {})
        first = cels["p0"]["face"].get("stickers", {})
        check("mouth_open" not in third and "mouth_wide" not in third and "eyes_shut" in third,
              "the third, its mouth not painted, takes no mouth stickers (match %s) and its eyes still"
              % third.get("mouth_match"))
        check({"mouth_open", "mouth_wide", "eyes_shut"} <= set(first), "CONTROL: the first takes both (match %s)"
              % first.get("mouth_match"))

        # 6. A HEADS SHEET OF ANOTHER COUNT IS REFUSED
        t2 = t / "three"
        t2.mkdir()
        try:
            rig.poses({"dir": str(t2 / "poses"), "layout": str(sheets(t2, heads_count=3))})
            check(False, "three heads painted is refused")
        except rig.SpecError as e:
            check("figure 4" in str(e), "three heads painted is refused: %s" % e)

        # 7. THE MOUTHS ARE PAINTED ON THE VIEW'S OWN HEAD
        t3 = t / "mouths"
        t3.mkdir()
        layout3 = json.loads(sheets(t3).read_text())
        cols = [("rest", "closed", "open"), ("closed", "closed", "open"), ("teeth", "open", "open"), ("open", "open", "open"),
                ("wide", "wide", "open"), ("round", "wide", "open"), ("fv", "closed", "open"), ("eyes_shut", "closed", "shut")]
        mg = Image.new("RGB", (100 * len(cols), 200), MAGENTA)
        mp = Image.new("RGB", mg.size, MAGENTA)
        a3, b3 = ImageDraw.Draw(mg), ImageDraw.Draw(mp)
        r = FIGURES[0][1]
        mcells = []
        for i, (shape, mouth, eyes) in enumerate(cols):
            cx, cy = 100 * i + 50, 100
            head(a3, cx, cy, r, (CEL_MOUTH, "closed"))
            head(b3, cx, cy, r, (CEL_MOUTH, mouth), eyes=eyes)
            mcells.append({"view": "three_quarter", "shape": shape, "rect": [100 * i, 0, 100, 200],
                           "head": {"at": [cx, cy], "up": [0, -1], "size": 2.0 * r}})
        mg.save(t3 / "guide_mouths_0.png")
        mp.save(t3 / "sheet_mouths_0.png")
        layout3["mouths"] = [{"key": "mouths_0", "guide": str(t3 / "guide_mouths_0.png"),
            "painted": str(t3 / "sheet_mouths_0.png"),
                              "first_view": "three_quarter", "cells": mcells}]
        (t3 / "guides.json").write_text(json.dumps(layout3))
        out3 = t3 / "poses"
        rig.poses({"dir": str(out3), "layout": str(t3 / "guides.json")})
        bank3 = json.loads((out3 / "bank.json").read_text())
        st3 = bank3["face"]["stickers"]
        mine = {n for n in st3 if n.startswith("three_quarter/")}
        check({"three_quarter/mouth_open", "three_quarter/mouth_wide", "three_quarter/eyes_shut"} <= mine,
              "the view's mouths and eyes are stickers: %s" % sorted(mine))
        check("three_quarter/mouth_closed" not in mine, "CONTROL: a copy painted no different gives no sticker")
        f3 = bank3["cels"]["p0"]["face"]
        laid3 = f3.get("stickers", {})
        check("three_quarter/mouth_wide" in laid3 and "mouth_open" not in laid3,
              "the first cel takes its view's mouths, never the heads sheet's: %s" % sorted(n for n in laid3 if "_match" not in n))
        if "three_quarter/mouth_wide" in laid3:
            sp3 = np.asarray(Image.open(out3 / st3["three_quarter/mouth_wide"]["image"]).convert("RGBA"))
            mx, my = mouth_middle(sp3)
            ox, oy, xx, xy, yx, yy = laid3["three_quarter/mouth_wide"]
            at3 = (ox + xx * mx + yx * my, oy + xy * mx + yy * my)
            hx, hy = bank3["cels"]["p0"]["head"]["at"]
            off3 = math.dist(at3, (hx, hy + CEL_MOUTH * r))
            check(off3 < 2.0, "the wide mouth lies on the cel's own mouth (%.2f px off)" % off3)

        # 9. A VIEW'S FACE OVER TWO SHEETS IS ONE ROW
        def two_sheets(t9, misplace, big=0.75, cut=True):
            layout9 = json.loads((t3 / "guides.json").read_text())
            r9 = int(r * big)
            cols9 = [("rest", "open"), ("face_unimpressed", "shut"), ("look_up", "up")]
            g9 = Image.new("RGB", (220 * len(cols9), 300), MAGENTA)
            p9 = Image.new("RGB", g9.size, MAGENTA)
            a9, b9 = ImageDraw.Draw(g9), ImageDraw.Draw(p9)
            cells9 = []
            for i, (shape, eyes) in enumerate(cols9):
                cx, cy = 220 * i + 120, 160
                head(a9, cx, cy, r9, (CEL_MOUTH, "closed"))
                head(b9, cx, cy, r9, (CEL_MOUTH, "closed"), eyes=eyes)
                cells9.append({"view": "three_quarter", "shape": shape, "rect": [220 * i, 0, 220, 300],
                               "head": {"at": [cx + misplace, cy], "up": [0, -1], "size": 2.0 * r9}})
            g9.save(t9 / "guide_mouths_1.png")
            p9.save(t9 / "sheet_mouths_1.png")
            layout9["mouths"].append({"key": "mouths_1", "guide": str(t9 / "guide_mouths_1.png"),
                                      "painted": str(t9 / "sheet_mouths_1.png"), "first_view": "three_quarter", "cells": cells9})
            (t9 / "guides.json").write_text(json.dumps(layout9))
            if not cut:
                return rig._mouth_rows(layout9, t9 / "poses")
            rig.poses({"dir": str(t9 / "poses"), "layout": str(t9 / "guides.json")})
            return json.loads((t9 / "poses" / "bank.json").read_text())

        def look_off(bank9, folder):
            laid9 = bank9["cels"]["p0"]["face"].get("stickers", {})
            if "three_quarter/look_up" not in laid9:
                return None
            sp9 = np.asarray(Image.open(folder / bank9["face"]["stickers"]["three_quarter/look_up"]["image"]).convert("RGBA"))
            mx, my = mouth_middle(sp9)
            ox, oy, xx, xy, yx, yy = laid9["three_quarter/look_up"]
            hx, hy = bank9["cels"]["p0"]["head"]["at"]
            return math.dist((ox + xx * mx + yx * my, oy + xy * mx + yy * my), (hx, hy - 0.12 * r))

        t9 = t / "faces"
        t9.mkdir()
        bank9 = two_sheets(t9, 0)
        st9 = bank9["face"]["stickers"]
        check({"three_quarter/face_unimpressed", "three_quarter/look_up", "three_quarter/mouth_wide"} <= set(st9),
              "the second sheet's expression and look are the view's stickers beside its mouths: %s"
              % sorted(n for n in st9 if n.startswith("three_quarter/")))
        off9 = look_off(bank9, t9 / "poses")
        check(off9 is not None and off9 < 2.5, "the look's eyes lie on the cel's own eyes, raised (%s px off)"
              % (None if off9 is None else round(off9, 2)))
        t9b = t / "faces_misplaced"
        t9b.mkdir()
        off9b = look_off(two_sheets(t9b, 20), t9b / "poses")
        check(off9b is None or off9b > 5.0, "CONTROL: its guide 20 px off, the look lands %s"
              % ("nowhere" if off9b is None else "%.2f px off" % off9b))
        sizes9 = {}
        for big in (1.5, 0.75):
            t9c = t / ("faces_%s" % big)
            t9c.mkdir()
            (t9c / "poses").mkdir()
            sizes9[big] = two_sheets(t9c, 0, big, False)["three_quarter"]["size"]
        first9 = float(json.loads((t3 / "guides.json").read_text())["mouths"][0]["cells"][0]["head"]["size"])
        check(sizes9[1.5] == 2.0 * int(r * 1.5), "the view's head is its largest sheet's (%s)" % sizes9[1.5])
        check(sizes9[0.75] == first9, "CONTROL: the first's, the second smaller (%s, the first's %s)" % (sizes9[0.75], first9))

        # 10. THE KIT IS SEEN WHOLE
        kit9 = t9 / "poses" / rig.KIT_SHEET
        kit1 = out / rig.KIT_SHEET
        faces9 = sum(1 for n in st9 if n.startswith("three_quarter/")) + 1
        rows9 = -(-faces9 // rig.KIT_ACROSS)
        check(kit9.exists() and Image.open(kit9).height == rig.KIT_CEL[1] + rig.KIT_LABEL + rows9 * (rig.KIT_HEAD + rig.KIT_LABEL),
              "its kit sheet is the row of cels and %d rows of its view's %d faces (%s)"
              % (rows9, faces9, Image.open(kit9).size if kit9.exists() else "none"))
        check(kit1.exists() and Image.open(kit1).height == rig.KIT_CEL[1] + rig.KIT_LABEL,
              "CONTROL: with no face sheet, the row of cels alone (%s)" % str(Image.open(kit1).size if kit1.exists() else "none"))

        # 8. A BIG HEAD IS LOOKED FOR SMALL FIRST AND FOUND WHERE LOOKING EVERYWHERE FINDS IT
        r8, pad = 120, 4
        canvas = Image.new("RGBA", (700, 700), (0, 0, 0, 0))
        head(ImageDraw.Draw(canvas), 350, 350, r8, (CEL_MOUTH, "open"))
        corner = (350 - r8 - pad, 350 - r8 - pad)
        piece = rig._premultiplied(np.asarray(canvas, np.float32)[corner[1]:350 + r8 + pad, corner[0]:350 + r8 + pad])
        for dx, dy in ((13, -9), (75, 0)):
            cel = rig._premultiplied(np.asarray(canvas.transform(canvas.size, Image.AFFINE, (1, 0, -dx, 0, 1, -dy)), np.float32))
            small = rig._shift_search(cel, piece, corner, 60, 2.0 * r8, rig._apart, 2)
            whole = rig._shift_search(cel, piece, corner, 60, rig.FIT_SIDE, rig._apart, 2)
            if dx < 60:
                check(small[1:] == (dx, dy) and whole[1:] == (dx, dy),
                      "a head 240 px across moved (%d, %d) is found at %s, as looking everywhere finds it at %s"
                      % (dx, dy, small[1:], whole[1:]))
            else:
                check(small[1] != dx, "CONTROL: moved past the reach, it is not found there (%s)" % (small[1:],))

        # 11. WHAT BLOWS IS WHAT LIES OFF THE BODY
        check(all("sway" in c and (out / c["sway"]).exists() for c in cels.values())
              and Image.open(out / cels["p0"]["sway"]).size == Image.open(out / cels["p0"]["image"]).size,
              "every cel has its wind mask beside it, its size: %s" % [c.get("sway") for c in cels.values()])
        sway_cel()

    print("test_poses: %s" % ("ALL OK" if not FAILS else "%d FAILED" % len(FAILS)))
    return 1 if FAILS else 0


if __name__ == "__main__":
    sys.exit(main())
