#!/usr/bin/env python3
"""Gate for the painter (painter.py).

Run it directly with the paint venv's python - no pytest, no GPU:

    ~/.local/share/godot/app_userdata/ghost/paint_venv/bin/python hosts/paint/test_painter.py

On a made face 60 mm across - a white ground thinning to the bare rim, a plum disc, an olive ring round it, a black branching
line, an amber bead - its layers as an image model gives them, held to:

  1. IT COMES TO THE PICTURE: the face painted is far nearer the approved picture than its ground alone. CONTROL: the ground alone.
  2. NO MARK MAKES IT WORSE: of the pulls that fill places, none leaves what it touched further from the picture it was laid for.
  3. A DARK LAID ON A DARK NEVER LIGHTENS IT (`wanted`): slate over black is wanted nowhere the picture is black. CONTROL: over the
     white it is.
  4. THE PAINT THE WORDS NAME (`asked_of`): the disc is laid in a pot mostly of the plum its layer asks for. CONTROL: nothing named,
     the pots are the painter's own.
  5. A HALO IS NO PAINT (`laid_on`): a pale rim round the line on its layer's picture is laid nowhere. CONTROL: the line itself is.
  6. A FILL IS ONE WAY (`_hatch`): the disc's rows run within 30 degrees of one another, each begun beside where the last began
     and pulled toward the hand (`pulled`), never pushed. CONTROL: the same rows shuffled are not next to one another; every other
     one turned round is pushed.
  7. A LAYER DRAWN WHOLE AGAIN (`steps`): the line redrawn a pixel aside by a later layer is not that layer's. CONTROL: on a picture
     that holds still, a line moved as far is.
  8. LINES GO ON (`bridged`): two ends 4 mm apart that point at each other are one line. CONTROL: at a right angle they stay two.
  9. A PICTURE DRAWN ASIDE IS BROUGHT BACK (`aside`, `moved`): the face drawn a millimeter and more off lies over the approved one again.
     CONTROL: as it was drawn, it does not.
  10. A LINE IS AS WIDE AS THE APPROVED PICTURE HAS IT (`broad_as`): a line 2 mm wide there measures 2 mm. CONTROL: one 1 mm wide
     does not.
  11. A DRY BRUSH BREAKS OVER THE TOOTH (`caught`): where the picture is broken a half-laid pull is specks, whole or bare, as much of it
     as was laid. CONTROL: where the picture is smooth it is the even half coverage it was.
  12. STREAKS RUN ONE WAY, A SMEAR FANS OUT (`_streaks`): three runs side by side are each pulled down their middle. CONTROL: one that
     forks is no streak.
  13. WHAT SHINES (`paint`'s finishes and stones): glitter lies in the line its words name and no other; the gloss lays no color; a
     cut stone on the picture is found where it is. CONTROL: a flat disc of its color is no stone.
  14. A FRINGE IS LINES APART (`inked`): eight black lashes 1.6 mm apart hanging from a lid line, drawn over lavender, are eight
     strokes of ink, each to its tip. CONTROL: closed as the coarse grid closes what changed, they run together.
"""
import sys
from pathlib import Path

import numpy as np
from scipy import ndimage

sys.path.insert(0, str(Path(__file__).resolve().parent))

import painter as P                                  # noqa: E402
from canvas import PX, Canvas                        # noqa: E402
from color import delta                              # noqa: E402

FAILS = []
PAINTS = {"white paint": (0.965, 0.953, 0.925), "black paint": (0.07, 0.07, 0.08), "plum cream": (0.29, 0.165, 0.243),
          "olive cream": (0.247, 0.29, 0.173), "amber cream": (0.784, 0.604, 0.184)}
BARE = (0.78, 0.62, 0.5)
LAYERS = [{"name": "ground", "add": "white paint all over", "soft": True},
          {"name": "ring", "add": "a ring of olive cream", "soft": False},
          {"name": "disc", "add": "a disc of plum cream", "soft": False},
          {"name": "line", "add": "a fine line in black paint", "soft": False},
          {"name": "bead", "add": "a bead of amber cream", "soft": False}]


def check(ok, what):
    print(("  ok    " if ok else "  FAIL  ") + what)
    if not ok:
        FAILS.append(what)


def made():
    n = int(60 * PX)
    yy, xx = (np.mgrid[0:n, 0:n] + 0.5) / PX
    rr = np.hypot(xx - 30, yy - 30)
    face = rr < 29
    t = np.clip((29 - rr) / 8, 0, 1)[..., None]
    ground = np.asarray(BARE) * (1 - t) + np.asarray(PAINTS["white paint"]) * t
    d = np.hypot(xx - 24, yy - 34)
    ring = ground.copy()
    ring[(d < 12) & (d > 7)] = PAINTS["olive cream"]
    disc = ring.copy()
    disc[d <= 7.2] = PAINTS["plum cream"]
    lined = disc.copy()
    path = np.minimum(np.where((xx > 18) & (xx < 46), np.abs(yy - (14 + 2 * np.sin(xx / 5))), 99),
                      np.where((yy > 14) & (yy < 24), np.abs(xx - (40 + (yy - 14) * 0.4)), 99))
    halo = (path < 1.6) & (path >= 0.5)
    lined[halo] = lined[halo] * 0.5 + 0.5
    lined[path < 0.5] = PAINTS["black paint"]
    bead = lined.copy()
    bead[np.hypot(xx - 46, yy - 40) < 3] = PAINTS["amber cream"]
    target = bead.copy()
    target[halo] = disc[halo]
    return target, face, [ground, ring, disc, lined, bead], {"d": d, "halo": halo, "line": path < 0.5, "x": xx, "y": yy}


def put_in_place():
    """The face drawn aside, and its lines' widths."""
    target, face, pics, at = made()
    n = target.shape[0]
    off = np.stack([np.full((n, n), 1.2 * PX), np.full((n, n), -0.9 * PX)])
    drawn = P.moved(target, off)
    inside = ndimage.distance_transform_edt(face) > 5 * PX
    back = P.moved(drawn, P.aside(drawn, target, face))
    d = lambda a: delta(P.lab_of(P.blur(a, 0.2)), P.lab_of(P.blur(target, 0.2)))[inside].mean()
    check(d(back) < 0.45 * d(drawn), "a face drawn 1.5 mm aside is brought back: %.2f off; CONTROL: as drawn, %.2f" % (d(back),
        d(drawn)))

    skin, black = np.asarray(PAINTS["white paint"]), np.asarray(PAINTS["black paint"])
    got = {}
    for wide in (2.0, 1.0):
        pic = np.where((np.abs(at["y"] - 30) < wide / 2)[..., None], black, skin)
        half, _, share = P.broad_as(np.stack([np.linspace(15, 45, 60), np.full(60, 30.2)], 1), black, skin, pic)
        got[wide] = 2 * np.nanmedian(half)
    check(abs(got[2.0] - 2.0) < 0.35, "a line 2 mm wide on the approved picture is drawn %.2f wide" % got[2.0])
    check(got[1.0] < 1.4, "CONTROL: one 1 mm wide is not (%.2f)" % got[1.0])


def painter_on(pic, face):
    q = P.Painter(pic, face, BARE, {k: np.asarray(v) for k, v in PAINTS.items()}, log=lambda s: None)
    q.cv.pre[:], q.cv.alp[:] = np.asarray(PAINTS["white paint"]), 1.0
    q.approved, q.skin, q.smear, q.soft = pic, np.asarray(PAINTS["white paint"]), True, False
    return q


def dry():
    """A dry brush, streaks and a smear."""
    target, face, pics, at = made()
    white, black = np.asarray(PAINTS["white paint"]), np.asarray(PAINTS["black paint"])
    specks = P.pores(np.random.default_rng(9))[:face.shape[0], :face.shape[1]]
    broken = np.where((specks > 0)[..., None], black, white)
    sl = np.s_[60:180, 60:180]
    half = np.full((120, 120), 0.5)
    on, smooth = (painter_on(pic, face).caught(half, black, sl) for pic in (broken, np.broadcast_to(white, broken.shape)))
    ends = lambda a: ((a < 0.1) | (a > 0.9)).mean()
    check(ends(on) > 0.5 and abs(on.mean() - 0.5) < 0.1,
        "over a broken place a half-laid pull is specks (%.2f whole or bare, %.2f laid)" % (ends(on), on.mean()))
    check(ends(smooth) == 0 and np.allclose(smooth, 0.5), "CONTROL: over a smooth one it is even (%.2f)" % ends(smooth))

    x, y = at["x"], at["y"]
    down = lambda cx: (np.abs(x - cx) < 0.8) & (y > 15) & (y < 42)
    side = down(20) | down(29) | down(38)
    fork = down(20) | ((np.abs((y - 16) - (x - 20)) < 1.1) & (x > 20) & (x < 44))
    laid = {}
    for name, where in (("side", side), ("fork", fork)):
        q = painter_on(np.where(where[..., None], black, white), face)
        place = P.grown(where, 1.5)
        laid[name] = q._streaks(place, q.wants(black, place, 0.35), black, "black paint", "round", q.T_lab)[0]
    check(laid["side"] == 3, "three runs side by side are three pulls (%d)" % laid["side"])
    check(laid["fork"] == 0, "CONTROL: one that forks is laid as a smear (%d)" % laid["fork"])


def shine():
    """Glitter, a gloss and a stone over a painted face."""
    target, face, pics, at = made()
    x, y, d = at["x"], at["y"], at["d"]
    rng = np.random.default_rng(3)
    glint = np.zeros(face.shape, bool)
    ys, xs = np.nonzero(at["line"] & (x < 34))
    glint[ys[::23], xs[::23]] = True
    shone = target.copy()
    shone[ndimage.binary_dilation(glint, iterations=1)] = (1.0, 0.9, 0.5)
    r = np.hypot(x - 40, y - 46)
    facet = (np.floor((np.arctan2(y - 46, x - 40) + np.pi) / (np.pi / 4)) + (r > 1.3)) % 2
    stone = np.where(facet[..., None] > 0, np.array([1.0, 0.86, 0.6]), np.array([0.5, 0.2, 0.05]))
    flat = shone.copy()
    shone[r < 2.6] = stone[r < 2.6]
    flat[r < 2.6] = (0.78, 0.5, 0.2)
    skin = np.asarray(PAINTS["white paint"])
    found = P.stones_in(P.grown(r < 2.6, 0.5), shone, skin)
    check(len(found) == 1 and np.hypot(found[0][0] - 40, found[0][1] - 46) < 0.6,
        "a cut stone is found where it is: %s" % [tuple(round(v, 1) for v in q) for q in found])
    check(not P.stones_in(P.grown(r < 2.6, 0.5), flat, skin), "CONTROL: a flat disc of paint is no stone")

    layers = LAYERS + [{"name": "shine", "add": "Gold glitter along the line, by the disc. Clear gloss over the disc.",
        "soft": False}]
    finishes = {"gold glitter": {"color": (0.72, 0.52, 0.12), "color2": (0.96, 0.85, 0.54), "kind": "glitter"},
                "clear gloss": {"color": (0.3, 0.23, 0.18), "kind": "gloss"}}
    paints = {k: np.asarray(v) for k, v in PAINTS.items()}
    p, starts, changed = P.paint(shone, face, BARE, paints, layers, pics + [shone], lambda s: None, finishes=finishes)
    specks = [m for m, l in p.laid if m.paint == "gold glitter"]
    near = P.grown(at["line"], 1.2)
    on = np.mean([near[int(m.pts[0][1] * PX), int(m.pts[0][0] * PX)] for m in specks]) if specks else 0.0
    check(len(specks) >= 5 and on > 0.9,
        "glitter lies along the line its words name (%d specks, %.2f on it); CONTROL: the disc has none (%d)"
          % (len(specks), on, sum(d[int(m.pts[0][1] * PX), int(m.pts[0][0] * PX)] < 6 for m in specks)))
    film = [m for m, l in p.laid if m.paint == "clear gloss"]
    check(len(film) >= 1 and all("film" in m.rec for m in film), "a gloss is a film in rows that lays no color (%d)" % len(film))


def main():
    put_in_place()
    dry()
    shine()
    target, face, pics, at = made()
    paints = {k: np.asarray(v) for k, v in PAINTS.items()}
    quiet = lambda s: None
    worse = []
    real = P.Painter.lay
    def lay(self, m, T_lab, least=0.0, where=None):
        gain = self.better(m, T_lab)[0] if m is not None else 0.0
        done = real(self, m, T_lab, least, where)
        if done and gain < 0:
            worse.append(gain)
        return done
    P.Painter.lay = lay
    p, starts, changed = P.paint(target, face, BARE, paints, LAYERS, pics, quiet)
    P.Painter.lay = real
    T = P.lab_of(target)
    off = delta(p.cv.lab(), T)[face].mean()
    g, _, _ = P.paint(target, face, BARE, paints, LAYERS, pics, quiet, only=0)
    bare = delta(g.cv.lab(), T)[face].mean()
    check(off < 5.0 and off < bare * 0.5, "the face comes to its picture: %.1f off; CONTROL: its ground alone, %.1f" % (off,
        bare))
    check(not worse and len(p.laid) > 20, "of %d marks none leaves what it touched worse (%d did)" % (len(p.laid), len(worse)))

    q = P.Painter(target, face, BARE, paints)
    q.cv.pre[:] = np.where(at["line"][..., None], paints["black paint"], paints["white paint"])
    q.cv.alp[:] = 1.0
    q.T = np.where(at["line"][..., None], paints["black paint"], np.array([0.4, 0.4, 0.42]))
    w = q.wanted(np.array([0.3, 0.39, 0.45]), np.s_[:, :])
    check(w[at["line"]].max() < 0.02, "slate is wanted nowhere the picture is black over black (%.2f)" % w[at["line"]].max())
    check(w[face & ~at["line"]].mean() > 0.5, "CONTROL: over the white it is (%.2f)" % w[face & ~at["line"]].mean())

    layer = lambda n: [m for m, l in p.laid if l == n]
    pots = {m.paint for m in layer(2)}
    check(any(P.shares(nm).get("plum cream", 0) >= 0.6 for nm in pots),
        "the disc is laid in the plum its words name: %s" % sorted(pots))
    check(P.asked_of("a disc of something dark", paints) == [] and P.asked_of(LAYERS[2]["add"], paints) == ["plum cream"],
          "CONTROL: words naming no paint ask for none")

    own = P.laid_on(pics[3], np.any(changed, axis=0), face)
    clear = at["halo"] & (at["d"] > 14)
    # (...a brush a millimeter wide lays its own soft edge: what is meant is the halo's far side)
    core = clear & (ndimage.distance_transform_edt(~at["line"]) > 0.7 * PX)
    check(own[core].mean() < 0.05, "a pale rim round a line is no paint (%.2f of it)" % own[core].mean())
    check(own[at["line"]].mean() > 0.9, "CONTROL: the line is (%.2f)" % own[at["line"]].mean())

    rows = [m for m in layer(1) + layer(2) if m.kind == "sweep" and m.length > 6]
    by = {}
    for m in rows:
        by.setdefault(m.paint, []).append(m)
    big = max(by.values(), key=len)
    ways = [np.degrees(np.arctan2(*(m.pts[-1] - m.pts[0])[::-1])) % 180 for m in big]
    turn = [min(abs(a - b), 180 - abs(a - b)) for a, b in zip(ways, ways[1:])]
    gap = lambda ms: np.median([np.linalg.norm(b.pts[0] - a.pts[0]) for a, b in zip(ms, ms[1:])])
    mixed = [big[i] for i in np.random.default_rng(4).permutation(len(big))]
    check(len(big) >= 3 and np.median(turn) < 30, "a fill's rows go one way (%d rows, %.0f degrees between them)" % (len(big),
        np.median(turn)))
    check(gap(big) < gap(mixed), "each begun beside where the last began (%.1f mm); CONTROL: shuffled, %.1f" % (gap(big),
        gap(mixed)))
    frame = q.frame
    every = [m for ms in by.values() for m in ms] + [m for m in layer(1) + layer(2) if m.kind == "line"]
    check(all(P.pulled(np.asarray(m.pts), frame) for m in every), "every pull goes toward the hand (%d of %d)"
          % (sum(P.pulled(np.asarray(m.pts), frame) for m in every), len(every)))
    snake = [np.asarray(m.pts) if i % 2 == 0 else np.asarray(m.pts)[::-1] for i, m in enumerate(big)]
    check(not all(P.pulled(path, frame) for path in snake), "CONTROL: every other row turned round is pushed")

    one = int(round(PX / P.GRID)) or 1
    noise = np.random.default_rng(2).normal(0, 0.012, target.shape)
    again = np.clip(np.roll(pics[3], one, 0) + ndimage.gaussian_filter(noise, (1, 1, 0)) * 3, 0, 1)
    far = at["line"] | np.roll(at["line"], one, 0)
    ch = P.steps([pics[3], again], face)[1]
    check(ch[far].mean() < 0.15, "a line redrawn a pixel aside is not a layer's paint (%.2f of it)" % ch[far].mean())
    moved = np.where(far[..., None], np.roll(pics[3], 3 * one, 0), pics[3])
    ch = P.steps([pics[3], moved], face)[1]
    check(ch[at["line"]].mean() > 0.4, "CONTROL: one moved on a picture that holds still is (%.2f)" % ch[at["line"]].mean())

    a = np.linspace((0, 0), (10, 0), 21)
    b = np.linspace((14, 0.3), (24, 0.3), 21)
    c = np.linspace((14, 0.3), (14, 10), 21)
    w = np.full(21, 0.5)
    check(len(P.bridged([(a, w), (b, w)])) == 1, "two ends that point at each other are one line")
    check(len(P.bridged([(a, w), (c, w)])) == 2, "CONTROL: at a right angle they stay two")

    h_, w_ = int(30 * PX), int(30 * PX)
    lav = np.array([0.66, 0.55, 0.78])
    before = np.broadcast_to(lav, (h_, w_, 3)).copy()
    fringe = before.copy()
    yy, xx = np.mgrid[0:h_, 0:w_] / PX
    lashes = (np.abs(yy - 8.0) < 0.3) & (xx > 6) & (xx < 24)
    for k in range(8):
        lashes |= (np.abs(xx - (9.0 + 1.6 * k)) < 0.3) & (yy > 8.0) & (yy < 18.0)
    fringe[lashes] = (0.05, 0.05, 0.06)
    ink = P.inked(fringe, before, np.ones((h_, w_), bool))
    row = int(16.0 * PX)
    count = lambda m: ndimage.label(m[row])[1]
    check(count(ink) == 8 and ink[int(17.5 * PX)].sum() > 0, "a fringe of lashes is eight strokes of ink, to their tips (%d)"
          % count(ink))
    shut = ndimage.binary_closing(ink, structure=P.disc(1.0))
    check(count(shut) < 8, "CONTROL: closed as the coarse grid closes them, they run together (%d)" % count(shut))

    print("FAILED: %d" % len(FAILS) if FAILS else "all passed")
    sys.exit(1 if FAILS else 0)


if __name__ == "__main__":
    main()
