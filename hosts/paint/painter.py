"""THE PAINTER: an approved picture painted on a bare surface with real marks, worked out in closed form - nothing is trained,
nothing is searched for by descent.

TWO PICTURES, EACH FOR WHAT IT IS RIGHT ABOUT. An episode's layers are each painted by an image model over the one before, so WHAT
goes on WHEN is theirs (`steps`) - but every one redraws the face a little smoother and warmer, and some draw it whole again, a
millimeter or more aside. The picture approved has THE PLACES AND THE COLORS: how far each layer's picture lies from it is found
point by point (`aside`), chained back through every one drawn whole again (`redrawn`), and each layer's places are brought onto
it (`moved`) and to its shades (`graded`). Makeup only it has goes to the layer it goes on from (`claimed`).

1. THE GROUND (`ground`, `tint`, `stippled`): a sponge pressed as hard as each place still wants, so the bare surface shows
   through where it does in the picture - then its grain, pressed on pot by pot: what a tool lays is broken by its pores as far as
   the picture is rougher there than the canvas (`broken`).
2. A FEW POTS FOR THE WHOLE FACE: the paints a layer's own words name (`asked_of`), each straight or tuned by a little of another;
   one nobody named only where it earns its trip.
3. EACH LAYER (`areas`, then `strings`): the paint that brings it nearest, then the next. How much of a paint a point still wants
   is the picture projected on the way from the canvas to that paint (`wanted`): nought where the paint would take it further off,
   so a dark laid on a dark never comes out lighter, and nothing is laid where it would not show. Laid in rows one way across a
   place, each row reading the canvas the last one left, every one pulled toward the hand (`pulled`) and lifted back to begin the
   next; then the same brush pressed lighter for what is left.
4. A SMEAR AND A STREAK ARE DRY: laid in the dark paint itself and broken over the surface's own tooth (`caught`), what shows
   between the specks letting it down. Streaks, side by side and all one way, are pulled down their own middles and run on to
   where they fade out (`_streaks`, `_run_on`); a smear fans out, is laid in rows, and is carried up to the line it hangs from.
5. LINES (`lines`, `strings`) are the ink a layer's own picture draws (`inked`): every dark stroke apart, a fringe of lashes each
   to its tip, and the outline of a layer that is mostly places. Each is followed whole where nothing hides it yet, as wide as the
   approved picture has it (`broad_as`); one over a thin line already drawn goes on in beads, the line under it left to show
   between.
6. WHAT SHINES IS NO COLOR (`_finish`): glitter is specks where the picture glints (`specks`), gloss a clear film (`film`), and
   the cut stones a layer asks for are found on the picture (`stones_in`) and left to the show to set, real things.

EVERY MARK IS WEIGHED: one that leaves what it touched no nearer the picture is not made.
"""
import itertools
import re

import numpy as np
from scipy import ndimage, signal, special

import lines as lines_mod
import marks as mk
from canvas import PX, Canvas
from color import dec, delta, enc, mix, oklab

SPONGE_R = 14.0                      # mm, the sponge's face; its corner...
CORNER_R = 5.5
BRUSHES = (("liner", 1.0), ("round", 3.0), ("flat", 5.0))      # each brush's half width (mm), pressed whole
TIP = 0.16                           # ...and the share of it its tip alone lays
SHARES = (0.05, 0.1, 0.15, 0.2, 0.35, 0.5, 0.65, 0.8, 0.9)
NEW_POT, NEW_MIX = 0.5, 1.6          # what a paint not on the palette yet must better one that is by (OKLab x100): opened, or mixed
PAINTS = 4                           # the most a layer is laid in
APART = 0.045                        # a paint nearer the canvas than this (sRGB) shows nothing on it
LEAST = 0.07                         # the least coverage worth a touch
SHOWS = (0.8,
    2.2)                   # how much nearer (OKLab x100, over all it touches) a pull must bring it: the first over a place, one after
GRAIN = 0.7                          # mm: finer than this is the picture's grain, no shape of it...
ROUGH_OVER = 1.6                     # ...and how wide a place its roughness is read over
CUE = 0.6                            # how far the grain laid falls where the picture's does; the rest is the tool's own pores
PORE = 0.13                          # mm, a pore's size (its blur)
TOOTH = 0.22                         # how broken the picture is (its grain, of how far the paint stands off the skin) where a brush is dry
LINE_LEAST = 0.34                    # mm, a line's least half width: what a camera over the table still sees
SPECKS = 110                         # the most specks of glitter a layer is worth
THREAD_EVEN = 0.4                    # mm, how far a place's rim is smoothed before its length is read (a thread or a patch)
INSIDE = 0.05                        # mm, how far inside a crisp edge a fill is kept: the line round it is another's
MAKEUP = 7.5                         # OKLab x100 off the bare-to-ground colors: makeup, never the skin weathered
# How a hand leans a brush over the surface, as the show holds it (src/world/work_paint.gd's HELD_UP, HELD_SIDE, HELD_SIDE_EDGE,
# line for line): its handle up along the face and out to the side the work is on. A brush is pulled toward it, never pushed.
HELD_UP, HELD_SIDE, HELD_SIDE_EDGE = 0.35, 0.6, 0.5
WEIGHT = np.array([1.0, 1.6, 1.6])   # a hue missed is seen before a lightness


def lab_of(srgb):
    return oklab(dec(srgb))


def blur(a, mm):
    s = mm * PX
    if s <= 0.2:
        return a
    f = int(s / 5)
    if f < 2:
        return ndimage.gaussian_filter(a, s if a.ndim == 2 else (s, s, 0))
    # (a wide one on a coarse grid: five points to its width is as smooth)
    h, w = a.shape[:2]
    full = np.pad(a, [(0, -h % f), (0, -w % f)] + [(0, 0)] * (a.ndim - 2), mode="edge")
    small = full.reshape(full.shape[0] // f, f, full.shape[1] // f, f, *a.shape[2:]).mean((1, 3))
    small = ndimage.gaussian_filter(small, s / f if a.ndim == 2 else (s / f, s / f, 0))
    for axis, n in ((0, h), (1, w)):
        x = np.clip((np.arange(n) + 0.5) / f - 0.5, 0, small.shape[axis] - 1)
        i = np.minimum(x.astype(int), max(small.shape[axis] - 2, 0))
        t = (x - i).reshape([-1 if d == axis else 1 for d in range(a.ndim)])
        small = np.take(small, i, axis) * (1 - t) + np.take(small, np.minimum(i + 1, small.shape[axis] - 1), axis) * t
    return small


def disc(mm):
    r = max(int(round(mm * PX)), 1)
    y, x = np.ogrid[-r:r + 1, -r:r + 1]
    return x * x + y * y <= r * r


def grown(m, mm):
    return ndimage.distance_transform_edt(~m) <= mm * PX if m.any() else m


# --- which layer each point is ------------------------------------------------------------------------------------------------

GRID = 3.0      # the pictures' own pixels a millimeter: what is found in them is found at it


def _small(a):
    h, w = int(round(a.shape[0] * GRID / PX)), int(round(a.shape[1] * GRID / PX))
    ys = np.minimum(((np.arange(h) + 0.5) * a.shape[0] / h).astype(int), a.shape[0] - 1)
    xs = np.minimum(((np.arange(w) + 0.5) * a.shape[1] / w).astype(int), a.shape[1] - 1)
    return a[ys][:, xs]


def _big(m, shape):
    """Mask `m` of the pictures' grid on the canvas, its steps smoothed."""
    z = (shape[0] / m.shape[0], shape[1] / m.shape[1])
    ys = (np.arange(shape[0]) + 0.5) / z[0] - 0.5
    xs = (np.arange(shape[1]) + 0.5) / z[1] - 0.5
    g = np.meshgrid(ys, xs, indexing="ij")
    return ndimage.map_coordinates(ndimage.gaussian_filter(m.astype(float), 0.6), g, order=1, mode="nearest") > 0.5


def redrawn(pics, face):
    """Which layers' pictures were drawn whole again - the sharpest edges of the one before moved - and how far from each point of
    it the one before has the same thing ([aside]); None for one painted on over it. -> [None or (2, h, w)]."""
    f = _small(face)
    rim = ndimage.distance_transform_edt(f) > 1.5 * GRID
    P = [lab_of(_small(blur(p, 0.1))) for p in pics]
    out = [None]
    for n in range(1, len(P)):
        sharp = ndimage.gaussian_gradient_magnitude(P[n - 1][..., 0], 1.0)
        moved_ = np.median(delta(P[n], P[n - 1])[f & rim & (sharp >= np.quantile(sharp[f & rim], 0.95))]) > 1.0
        out.append(aside(pics[n - 1], pics[n], face, ((4.0, 5.0, 25), (2.2, 3.5, 25), (1.2, 2.0, 25))) if moved_ else None)
    return out


def steps(pics, face, ways=None):
    """Where each layer changed its picture: point for point - but one drawn whole again (`ways`, [redrawn]) against the one
    before brought onto it, and nowhere near what that has a pixel round it, or every crack redrawn a pixel aside would be paint.
    -> [(h, w) bool]."""
    ways = ways or redrawn(pics, face)
    f = _small(face)
    P = [lab_of(_small(blur(p, 0.1))) for p in pics]
    rim = ndimage.distance_transform_edt(f) > 1.5 * GRID
    out = [np.zeros(face.shape, bool)]
    for n in range(1, len(P)):
        d = delta(P[n], P[n - 1])
        if ways[n] is not None:
            was = lab_of(_small(blur(moved(pics[n - 1], ways[n]), 0.1)))
            d = np.min([delta(P[n], np.roll(was, (dy, dx), (0, 1))) + 1.2 * np.hypot(dy, dx)
                        for dy in (-1, 0, 1) for dx in (-1, 0, 1)], axis=0)
        d = np.where(f & rim, d, 0.0)
        lab, k = ndimage.label(d > max(6.0, np.median(d[f]) * 2.5), np.ones((3, 3)))
        big = ndimage.sum(lab > 0, lab, range(1, k + 1))
        peak = ndimage.maximum(d, lab, range(1, k + 1))
        on = np.concatenate([[False], (big >= 5) & (peak > 12.0)])[lab]
        # (...and the inside of a thing redrawn whole, where its middle is like something beside it)
        out.append(_big(ndimage.binary_closing(np.pad(on, 4), iterations=2)[4:-4, 4:-4], face.shape))
    return out


def _features(pic, face):
    """What is drawn on picture `pic`, on the pictures' grid: each point off what is round it, a hue counted over a lightness."""
    L, f = lab_of(_small(blur(pic, 0.15))), _small(face).astype(float)
    g = lambda a: ndimage.gaussian_filter(a, (3 * GRID,) * 2 + (0,) * (a.ndim - 2))
    d = (L - g(L * f[..., None]) / np.maximum(g(f), 1e-3)[..., None]) * np.array([1.0, 2.0, 2.0])
    return np.where(f[..., None] > 0.5, d, 0.0)


def moved(a, way):
    """`a` (a picture or a mask) read `way` ((2, h, w) pixels: rows, columns) from each point."""
    at = np.mgrid[0:a.shape[0], 0:a.shape[1]] + way
    if a.dtype == bool:
        return ndimage.map_coordinates(a.astype(float), at, order=1, mode="nearest") > 0.5
    if a.ndim == 2:
        return ndimage.map_coordinates(a, at, order=1, mode="nearest")
    return np.stack([ndimage.map_coordinates(a[..., k], at, order=1, mode="nearest") for k in range(a.shape[2])], -1)


def aside(pic, target, face, by=((7.0, 7.0, 40), (4.0, 5.0, 40), (2.2, 3.5, 40), (1.2, 2.5, 30))):
    """How far from each point of the approved picture `target` the last layer's picture `pic` has the same thing: found coarse to
    fine, each place going the way that brings its drawing onto the other's (Lucas and Kanade's least squares), neighbors
    together. `by`: how fine it looks, how wide a place goes as one (the pictures' pixels) and how many times, one after another.
    -> (2, h, w) canvas pixels, for [moved]."""
    M, F = _features(pic, face), _features(target, face)
    u = np.zeros((2,) + F.shape[:2])
    for fine, near, turns_ in by:
        m, f = (ndimage.gaussian_filter(q, (fine, fine, 0)) for q in (M, F))
        k = max(np.sqrt((f ** 2).sum(-1).mean()), 1e-6)
        m, f = m / k, f / k
        fy, fx = np.gradient(f, axis=(0, 1))
        for _ in range(turns_):
            w = moved(m, u)
            gy, gx = np.gradient(w, axis=(0, 1))
            gy, gx, d = (gy + fy) / 2, (gx + fx) / 2, f - w
            # (...what one of them has and the other has not says nothing of where)
            count = 1.0 / (1.0 + (d ** 2).sum(-1) / 2.0)
            over = lambda q: ndimage.gaussian_filter(q.sum(-1) * count, near)
            yy, xy, xx, dy, dx = over(gy * gy), over(gy * gx), over(gx * gx), over(gy * d), over(gx * d)
            least = 0.02 * (yy + xx).mean() + 1e-9
            det = (yy + least) * (xx + least) - xy ** 2
            step = np.stack([((xx + least) * dy - xy * dx) / det, ((yy + least) * dx - xy * dy) / det])
            step *= np.minimum(1.0, 1.0 / np.maximum(np.hypot(*step), 1e-6)) * 0.7
            u = np.stack([ndimage.gaussian_filter(q, near * 2 / 3) for q in u + step])
    h, w = face.shape
    ys, xs = (np.arange(h) + 0.5) * u.shape[1] / h - 0.5, (np.arange(w) + 0.5) * u.shape[2] / w - 0.5
    at = np.meshgrid(ys, xs, indexing="ij")
    return np.stack([ndimage.map_coordinates(q, at, order=1, mode="nearest") * k for q, k in zip(u, (h / u.shape[1],
        w / u.shape[2]))])


def claimed(changed, made, target, skin):
    """Makeup of the approved picture (`made`) no layer has, given to the layer it goes on from: the nearest whose own is its
    color. `changed` with each layer's share of it added."""
    T = lab_of(blur(target, 0.3))
    changed = [c.copy() for c in changed]
    left = ndimage.binary_opening(made & ~grown(np.any(changed[1:], axis=0), 0.5), structure=disc(0.28))
    lab, n = ndimage.label(left, np.ones((3, 3)))
    off = np.linalg.norm(T - lab_of(skin), axis=-1)
    todo = {q + 1: bx for q, bx in enumerate(ndimage.find_objects(lab))
            if (lab[bx] == q + 1).sum() > 1.2 * PX ** 2 and np.median(off[bx][lab[bx] == q + 1]) > 2.0 * MAKEUP}
    while todo:
        given = {}
        for q, (ys, xs) in todo.items():
            pad = int(8 * PX)
            sl = (slice(max(ys.start - pad, 0), ys.stop + pad), slice(max(xs.start - pad, 0), xs.stop + pad))
            part = lab[sl] == q
            off = ndimage.distance_transform_edt(~part) / PX
            mine = np.median(T[sl][part], axis=0)
            best = None
            for k in range(1, len(changed)):
                by = changed[k][sl] & made[sl] & (off < 8.0)
                if not by.any() or off[by].min() > 4.0:
                    continue
                d = np.quantile(np.linalg.norm((T[sl][by] - mine) * WEIGHT, axis=-1), 0.25) + off[by].min()
                if d < 12.0 and (best is None or d < best[0]):
                    best = d, k
            if best:
                given[q] = best[1]
        if not given:
            break
        for q, k in given.items():
            part = lab == q
            # (...and the gap between, unless another's paint is there)
            bridge = ndimage.binary_closing(np.pad(part | (changed[k] & grown(part, 5.0)), 12), structure=disc(1.5))[12:-12,
                12:-12]
            changed[k] |= part | (bridge & made)
            del todo[q]
    return changed


def makeup(target, face, ground_rgb, bare_rgb):
    """What of the approved picture is no skin - no shade between the bare surface and the ground over it."""
    T = lab_of(blur(target, 0.1))
    a, b = lab_of(np.asarray(bare_rgb)), lab_of(np.asarray(ground_rgb))
    t = np.clip(((T - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1)[..., None]
    off = T - (a + (b - a) * t)
    off[..., 0] = np.minimum(off[..., 0], 0.0) * 0.6      # (...a feature's own shading is no makeup)
    return (np.linalg.norm(off, axis=-1) > MAKEUP) & face


def laid_on(pic, over, face):
    """What of a layer's picture `pic` is paint on its own skin (`over`: every point any layer changes, which says nothing of the
    skin): darker than the skin round it or another hue. The pale rim an image model sharpens a line with is none. -> (h, w)
    bool."""
    keep = (face & ~grown(over, 1.0)).astype(float)
    skin = np.zeros_like(pic)
    den = np.zeros(face.shape)
    for mm in (4.0, 12.0, 40.0):
        wt = blur(keep, mm)
        fresh = np.clip(1 - den / 0.2, 0, 1) * (wt > 1e-3)
        skin += blur(pic * keep[..., None], mm) / np.maximum(wt, 1e-6)[..., None] * fresh[..., None]
        den += fresh
    off = lab_of(blur(pic, 0.1)) - lab_of(np.clip(skin / np.maximum(den, 1e-6)[..., None], 0, 1))
    off[..., 0] = np.minimum(off[..., 0], 0.0)
    pale = lab_of(blur(pic, 0.1))[..., 0] > lab_of(np.clip(skin / np.maximum(den, 1e-6)[..., None], 0, 1))[..., 0]
    return (np.linalg.norm(off, axis=-1) > np.where(pale, 3.0, 1.0) * MAKEUP) & face


def graded(pic, target, where, mm=4.0):
    """Picture `pic` brought to the approved one's shades over `where`: by how far apart the two are round each point of it."""
    m = where.astype(float)
    if m.sum() < PX ** 2:
        return pic
    off = blur((target - pic) * m[..., None], mm) / np.maximum(blur(m, mm), 1e-3)[..., None]
    sure = np.clip(blur(m, mm) / 0.15, 0, 1)[..., None]
    return np.clip(pic + np.clip(off, -0.3, 0.3) * sure, 0, 1)


# --- the pots -----------------------------------------------------------------------------------------------------------------

def pool_of(paints):
    """Every color the table's paints make, two at a time, and each of those let down with the lightest: {name: sRGB}."""
    out = {n: np.asarray(c, float) for n, c in paints.items()}
    for a, b in itertools.combinations(sorted(paints), 2):
        for t in SHARES:
            out["%s+%s %.2f" % (a, b, t)] = mix(paints[a], paints[b], t)
    light = max(paints, key=lambda n: lab_of(np.asarray(paints[n]))[0])
    for nm in [q for q in out if "+" in q and light not in q]:
        for t in (0.4, 0.65, 0.85):
            out["%s+%s %.2f" % (nm, light, t)] = mix(out[nm], paints[light], t)
    return out


def shares(name):
    """How much of each paint pot `name` holds: {paint: 0-1}."""
    bits = name.rsplit(" ", 1) if "+" in name else [name]
    if len(bits) == 1:
        return {name: 1.0}
    cut = bits[0].rindex("+")
    t = float(bits[1])
    first = bits[0][:cut]
    out = {k: v * (1 - t) for k, v in shares(first).items()}
    out[bits[0][cut + 1:]] = out.get(bits[0][cut + 1:], 0.0) + t
    return out


def asked_of(words, paints):
    """The paints a layer's own words name, as the table names them, in the order they are first said."""
    low = words.lower()
    return sorted((n for n in paints if n.lower() in low), key=lambda n: low.index(n.lower()))


# --- the painter ----------------------------------------------------------------------------------------------------------------

def pull_toward(at, frame):
    """Which way a hand's brush leans over `at` (mm, y down) of a surface `frame` (mm) across (Skins.pull_toward)."""
    side = float(np.clip((at[0] - frame[0] * 0.5) / max(frame[0] * HELD_SIDE_EDGE, 1e-3), -1.0, 1.0))
    v = np.array([side * HELD_SIDE, -HELD_UP])
    return v / np.linalg.norm(v)


def pulled(pts, frame):
    """Whether path `pts` goes toward the hand's lean over its middle (`pull_toward`): drawn so, its handle leads and its hairs
    trail."""
    return float((pts[-1] - pts[0]) @ pull_toward(pts[len(pts) // 2], frame)) >= 0.0


class Painter:
    def __init__(self, target, face, bare, paints, seed=1, log=print, finishes=None):
        h, w = face.shape
        self.cv = Canvas(h, w, bare, face)
        self.frame = (w / PX, h / PX)                              # the surface across and down (mm)
        self.T = target
        self.T_lab = lab_of(target)
        self.face = face
        self.rim = ndimage.distance_transform_edt(face) / PX      # mm in from the surface's edge
        self.paints = {k: np.asarray(v, float) for k, v in paints.items()}
        self.colors = pool_of(self.paints)
        self.finishes = finishes or {}                            # {name: {"color", "kind": "glitter", "gloss"...}}: no makeup's color
        self.colors.update({nm: np.asarray(d["color"], float) for nm, d in self.finishes.items()})
        self.source = {}            # (layer, pot) -> the paint its words named that the pot is a tuning of
        self.stones = []            # [(layer, what they are, [(x, y, half width mm)], color)]
        self.smear = False          # whether this layer's places are smears: their edges soft, laid dry over the surface's tooth
        self.drawn = np.zeros(face.shape, bool)         # the lines drawn so far, where the approved picture shows them
        self.pots = []              # the ones mixed so far
        self.asked = []             # the paints this layer's words name
        self.parts = {nm: shares(nm) for nm in self.colors if nm not in self.finishes}
        self.rng = np.random.default_rng(seed)
        self.laid = []              # [(mark, layer)]
        self.layer = 0
        self.log = log
        self.pores = pores(self.rng)
        self.rough = None           # what of the picture is grain, and how far each point of it is to be trusted as that

    def _new(self, name):
        return 0.0 if name in self.pots else NEW_MIX * (1.0 + 0.2 * (name.count("+") - 1)) if "+" in name else NEW_POT

    def tunings(self, paint):
        """`paint` let into by two others at once, kept among the pots there are to mix: an olive warmed and reddened."""
        for b, c in itertools.permutations([q for q in self.paints if q != paint], 2):
            for t, u in ((0.2, 0.05), (0.2, 0.1), (0.35, 0.05), (0.35, 0.1), (0.35, 0.2), (0.45, 0.05)):
                nm = "%s+%s %.2f+%s %.2f" % (paint, b, t, c, u)
                if nm not in self.colors:
                    self.colors[nm] = mix(mix(self.paints[paint], self.paints[b], t), self.paints[c], u)
                    self.parts[nm] = shares(nm)

    def kin(self, paint):
        """`paint` and the pots at least half of it: what it may be tuned to."""
        return [nm for nm, had in self.parts.items() if had.get(paint, 0.0) >= 0.55]

    def _sourced(self, pots):
        """Which paint the words named each of `pots` is taken from: the one it holds most of."""
        for nm in pots:
            named = [a for a in self.asked if self.parts[nm].get(a, 0.0) >= 0.5]
            if named:
                self.source[(self.layer, nm)] = max(named, key=lambda a: self.parts[nm][a])

    def _color(self, name):
        return self.colors[name]

    def shown(self, sl=np.s_[:, :]):
        return enc(self.cv.shown(sl))

    def wanted(self, color, sl, T=None):
        """How much of `color` each point of box `sl` still wants, 0-1: the picture projected on the way from the canvas to it."""
        C = self.shown(sl)
        to = np.asarray(color) - C
        n2 = (to * to).sum(-1)
        a = (((self.T if T is None else T)[sl] - C) * to).sum(-1) / np.maximum(n2, 1e-6)
        return np.where(n2 > APART ** 2, np.clip(a, 0, 1), 0.0)

    def wants(self, color, where, mm):
        """[wanted] inside `where` (bool), evened out over `mm`: nought elsewhere."""
        out = np.zeros(where.shape)
        ys, xs = np.nonzero(where.any(1))[0], np.nonzero(where.any(0))[0]
        if len(ys) and len(xs):
            pad = int(3 * mm * PX) + 2
            sl = (slice(max(ys[0] - pad, 0), ys[-1] + pad), slice(max(xs[0] - pad, 0), xs[-1] + pad))
            out[sl] = blur(self.wanted(color, sl) * where[sl], mm) * where[sl]
        return out

    def better(self, m, T_lab, where=None):
        """How much nearer the picture mark `m` brings what it touched (a point made worse counts more), and how much it
        changes."""
        was, now = self.cv.shown(m.sl), Canvas.shown_of(m.pre, m.alp, self.cv.bare_lin)
        t = T_lab[m.sl]
        if m.rec.get("rough"):
            # (...its specks as an eye runs them together: never each held to the one the picture has there)
            was, now, t = blur(was, 0.35), blur(now, 0.35), blur(t, 0.35)
        was, now = oklab(was), oklab(now)
        g = np.linalg.norm((was - t) * WEIGHT, axis=-1) - np.linalg.norm((now - t) * WEIGHT, axis=-1)
        if where is not None:
            g = np.where(where[m.sl] | (g < 0), g, 0.0)
        f = self.face[m.sl]
        return float((np.where(g < 0, 1.4 * g, g) * f).sum()) / PX ** 2, float((delta(was, now) * f).sum()) / PX ** 2

    def lay(self, m, T_lab, least=0.0, where=None):
        if m is None:
            return False
        gain, change = self.better(m, T_lab, where)
        if gain <= least or change < 0.4:
            return False
        self.put(m)
        return True

    def put(self, m):
        """Mark `m` on the canvas, broken by its tool's pores ([broken]): weighed as it is meant, laid as it falls. A line drawn
        solid with a full tip is as it is meant."""
        cov, color = m.rec.pop("cov"), m.rec.pop("color")
        if m.kind != "line" or np.mean(m.rec["th"]) < 0.8:
            cov = self.broken(cov, color, m.sl)
        m.pre, m.alp = Canvas.over(self.cv.pre[m.sl], self.cv.alp[m.sl], cov, np.asarray(color))
        self.cv.lay(m.sl, m.pre, m.alp, 0.0)
        self.laid.append((m, self.layer))

    # --- grain ---

    def read_grain(self, T):
        """The grain of picture `T`: what of it is finer than [GRAIN], an edge or a line of it counted as none."""
        fine = T - blur(T, GRAIN)
        turn = ndimage.gaussian_gradient_magnitude(blur(T, 0.35).mean(-1), 0.35 * PX) * PX
        # (...nor is a thing wider than grain that stands clear of what is round it: a highlight)
        stands = np.abs(blur(T, 0.35) - blur(T, 1.8)).mean(-1)
        sure = np.exp(-(turn / 0.22) ** 2 - (stands / 0.11) ** 4) * self.face
        self.rough = fine, sure

    def broken(self, cov, color, sl):
        """Coverage `cov` (box `sl`) as a tool's pores leave it: broken into specks as far as the picture is rougher there than
        the canvas is - where its own specks are, part of it, and the rest wherever the pores fall."""
        if self.rough is None:
            return cov
        C = self.shown(sl)
        low = blur(C, GRAIN)
        to = np.asarray(color) - low
        n = np.sqrt((to * to).sum(-1))
        u = to / np.maximum(n, 1e-6)[..., None]
        fine, sure = self.rough[0][sl], self.rough[1][sl]
        over = np.maximum(blur(sure, ROUGH_OVER), 1e-3)
        want = (fine * u).sum(-1)
        want2 = blur(want ** 2 * sure, ROUGH_OVER) / over
        has2 = blur(((C - low) * u).sum(-1) ** 2 * sure, ROUGH_OVER) / over
        # (...how far it is to swing, as coverage of this paint: one near what is there already shows no grain)
        swing = np.sqrt(np.maximum(want2 - has2, 0.0)) / np.maximum(n, 0.12) * np.clip(sure * 1.6, 0, 1)
        h, w = cov.shape
        oy, ox = self.rng.integers(0, len(self.pores), 2)
        own = self.pores[(np.arange(h) + oy)[:, None] % len(self.pores), (np.arange(w) + ox)[None] % len(self.pores)]
        at = CUE * want / np.maximum(np.sqrt(want2), 1e-4) * sure + np.sqrt(1 - CUE ** 2) * own
        return np.where(cov > 0.02, np.clip(cov + np.minimum(swing, 0.5) * at * np.minimum(cov / 0.15, 1.0), 0, 1), cov)

    # --- marks ---

    def press(self, c, r, a, color, paint, tool, kind, soft, corner=False, pores=0.0, seed=0):
        """The tool pressed at `c`: `a` laid in its middle, thinning over the outer `soft` of it."""
        c = np.asarray(c, float)
        sl = mk.box(c[None], r + 1.0, self.cv.h, self.cv.w)
        if sl is None:
            return None
        X, Y = mk.grid(sl)
        d = np.hypot(X - c[0], Y - c[1])
        if pores > 0:
            d = d + (mk.fbm(X / 2.5 + seed * 0.37, Y / 2.5, seed) - 0.5) * r * 0.35
        cov = a * (1 - mk.smoothstep(r * (1 - soft) - 0.1, r + 0.1, d))
        if pores > 0:
            cov = cov * (1 - pores * mk.smoothstep(0.45, 0.75, mk.fbm(X / 0.45 + seed * 1.7, Y / 0.45, seed + 7)))
        cov = np.clip(cov, 0, 1)
        pre, alp = Canvas.over(self.cv.pre[sl], self.cv.alp[sl], cov, np.asarray(color))
        return mk.Mark(kind, tool, sl, pre, alp, c[None], 0.0, 1, paint,
                       {"c": c.tolist(), "r": float(r), "press": float(np.clip(a, 0.15, 1)), "load": 1.0, "corner": corner,
                           "cov": cov, "color": color})

    def caught(self, cov, color, sl):
        """Coverage `cov` (box `sl`) as a dry brush leaves it on the surface's own tooth: on its high places first, its low ones
        bare until it is pressed into them - as far as the approved picture is broken there."""
        fine = self.approved[sl].mean(-1) - blur(self.approved[sl], 0.5).mean(-1)
        far = max(abs(float(np.mean(color)) - float(self.skin.mean())), 0.15)
        k = np.clip(np.sqrt(blur(fine ** 2, 0.8)) / (TOOTH * far), 0, 1)
        h, w = cov.shape
        n = len(self.pores)
        high = self.pores[(np.arange(h) + sl[0].start)[:, None] % n, (np.arange(w) + sl[1].start)[None] % n]
        level = 0.5 * (1 + special.erf(high / np.sqrt(2)))
        return cov * (1 - k) + k * mk.smoothstep(level - 0.16, level + 0.16, cov) * (cov > 0.02)

    def pull(self, pts, w, th, color, paint, tool, kind="sweep", soft=0.6, join=False, dry=0.0, rough=False):
        """The brush pulled along `pts`, `w` wide and laying `th` at each point: whole down its middle, thinning over the outer
        `soft` of it. `join`: it never left the surface since the last. `dry`: how far its streaks open. `rough`: broken over the
        surface's tooth ([caught]). Drawn toward the hand ([pulled]): turned round, it is begun at its other end, lifted to it."""
        pts = np.asarray(pts, float)
        if len(pts) >= 2 and not pulled(pts, self.frame):
            pts, w, th, join = pts[::-1], np.asarray(w, float)[::-1], np.asarray(th, float)[::-1], False
        dense, s, k = mk.resample(pts, 0.12)
        if len(dense) < 2:
            return None
        wd, td = mk.along(w, k), mk.along(th, k)
        sl = mk.box(dense, float(wd.max()) + 0.3, self.cv.h, self.cv.w)
        if sl is None:
            return None
        d, i, side = mk.path_field(dense, sl)
        wi = wd[i]
        cov = td[i] * (1 - mk.smoothstep(wi * (1 - soft) - 0.08, wi + 0.08, d))
        # (...its hairs: streaks along the way it goes)
        n = mk.vnoise(side * d / 0.35 + 7.3, s[i] / 7.0, int(self.rng.integers(1 << 20)))
        cov = cov * (1 - (0.04 + dry) * mk.smoothstep(0.45, 0.8, n))
        cov = np.clip(cov, 0, 1)
        if rough:
            cov = self.caught(cov, color, sl)
        pre, alp = Canvas.over(self.cv.pre[sl], self.cv.alp[sl], cov, np.asarray(color))
        return mk.Mark(kind, tool, sl, pre, alp, pts, float(s[-1]), 1, paint,
                       {"pts": pts.tolist(), "half_w": np.asarray(w, float).tolist(), "th": np.asarray(th, float).tolist(),
                        "load": 1.0, "join": bool(join), "rough": bool(rough), "cov": cov, "color": color})

    # --- the ground ---

    def tint(self, names, T):
        """One more pot sponged over the ground, if a warmer or a darker skin wants it."""
        # (judged a point a millimeter: a ground is nothing finer)
        f = max(int(PX), 1)
        on = self.face[::f, ::f]
        C, T_ = blur(self.shown(), 0.5)[::f, ::f], blur(T, 0.5)[::f, ::f]
        t = lab_of(T_)
        off = lambda shown: np.linalg.norm((lab_of(shown) - t) * WEIGHT, axis=-1)[on].mean()
        was = off(C)
        def now(c):
            to = c - C
            n2 = (to * to).sum(-1)
            a = np.where(n2 > APART ** 2, np.clip(((T_ - C) * to).sum(-1) / np.maximum(n2, 1e-6), 0, 1), 0.0)
            a = ndimage.gaussian_filter(a * on, 3.0 * PX / f)[..., None]
            return off(C * (1 - a) + c * a)
        nm = min(names, key=lambda q: now(self.colors[q]))
        if was - now(self.colors[nm]) > 0.15 * was:
            self.ground(nm, T)
            return nm
        return ""

    def stippled(self, names, T):
        """What grain the picture has and the ground still lacks, dabbed on with the sponge's face: pot by pot of `names`, each
        where its touch leaves the place nearer than any other's would. -> presses."""
        T_lab, laid = lab_of(T), 0
        h, w = self.face.shape
        gap = SPONGE_R * 1.25
        fine, sure = self.rough
        for turn, mine in enumerate(names):
            for q, y in enumerate(np.arange(gap * 0.3, h / PX + gap * 0.5, gap * 0.87)):
                xs = np.arange(gap * (0.25 if q % 2 else 0.75), w / PX + gap * 0.5, gap)
                for x in (xs if q % 2 == 0 else xs[::-1]):
                    c = np.array([x, y]) + self.rng.normal(0, gap * 0.08, 2)
                    sl = mk.box(c[None], SPONGE_R, h, w)
                    if sl is None or self.face[sl].mean() < 0.2:
                        continue
                    on = sure[sl] * self.face[sl]
                    C = self.shown(sl)
                    rms = lambda a: np.sqrt(((a.mean(-1) ** 2) * on).sum() / max(on.sum(), 1.0))
                    lacks = 1.0 - rms(C - blur(C, GRAIN)) / max(rms(fine[sl]), 1e-4)
                    if lacks < 0.3:
                        continue
                    tried = {nm: self.press(c, SPONGE_R, 0.14 + 0.16 * lacks, self.colors[nm], nm, "sponge", "pat", 0.7, False,
                        0.2,
                                            int(self.rng.integers(1 << 20))) for nm in names[turn:]}
                    if max(tried, key=lambda nm: self.better(tried[nm], T_lab)[0]) != mine:
                        continue
                    self.put(tried[mine])
                    laid += 1
        return laid

    def ground(self, paint, T):
        """The ground pressed on with a sponge: its face over the whole surface, then its corner where a place still wants it."""
        color = self.colors[paint]
        T_lab = lab_of(T)
        self.ground_T = T
        h, w = self.face.shape
        for r, corner, step, least in ((SPONGE_R, False, 0.75, 0.1), (SPONGE_R, False, 0.9, 0.12), (CORNER_R, True, 1.0, 0.16)):
            gap = r * step
            rows = np.arange(gap * 0.4, h / PX + gap * 0.5, gap * 0.87)
            for q, y in enumerate(rows):
                xs = np.arange(gap * (0.25 if q % 2 else 0.75), w / PX + gap * 0.5, gap)
                for x in (xs if q % 2 == 0 else xs[::-1]):
                    c = np.array([x, y]) + self.rng.normal(0, gap * 0.09, 2)
                    sl = mk.box(c[None], r, h, w)
                    if sl is None:
                        continue
                    X, Y = mk.grid(sl)
                    on = (np.hypot(X - c[0], Y - c[1]) < r * 0.75) & self.face[sl]
                    if on.sum() < 0.25 * np.pi * (r * 0.75 * PX) ** 2:
                        continue
                    a = float(self.wanted(color, sl, T)[on].mean())
                    if a < least:
                        continue
                    self.lay(self.press(c, r, min(a * (1.12 if len(self.pots) < 2 else 0.95), 0.96), color, paint, "sponge",
                        "stipple" if corner else "pat", 0.6,
                                        corner, 0.35, int(self.rng.integers(1 << 20))), T_lab)

    # --- a layer's places ---

    def _hatch(self, R, dt, want, w, way, color, paint, tool, T_lab, crisp, shows, least):
        """Place `R` (bool) laid in rows `way` (unit), `w` wide (mm half): each row pulled toward the hand ([pulled]) and lifted
        back to begin the next beside it. A row must be `least` long (mm), and bring what it touches `shows` nearer. -> marks
        laid."""
        across = np.array([-way[1], way[0]])
        ys, xs = np.nonzero(R & (want > LEAST))
        if len(ys) == 0:
            return 0
        P = np.stack([(xs + 0.5) / PX, (ys + 0.5) / PX], 1)
        v = P @ across
        soft = 0.6 if crisp else 0.9
        gap = w * (2 - soft) * (0.72 if crisp else 0.55)
        lo, hi = v.min(), v.max()
        n = max(int(round((hi - lo - w * 0.7) / gap)) + 1, 1)
        offs = np.array([(lo + hi) / 2]) if n == 1 else np.linspace(lo + w * 0.5, hi - w * 0.5, n)
        u = P @ way
        u0, u1 = u.min(), u.max()
        step = max(min(w * 0.45, 1.5), 0.4)
        us = np.arange(u0, u1 + step, step)
        laid, last, began = 0, None, None
        # (...the rows of one part of it, then the next part's, never to and fro over a gap)
        runs = []
        for oi, o in enumerate(offs):
            line = us[:, None] * way + o * across
            iy = np.clip((line[:, 1] * PX).astype(int), 0, R.shape[0] - 1)
            ix = np.clip((line[:, 0] * PX).astype(int), 0, R.shape[1] - 1)
            on = R[iy, ix] & (want[iy, ix] > LEAST)
            lab, k = ndimage.label(on)
            for j in range(1, k + 1):
                q = np.nonzero(lab == j)[0]
                if len(q) >= 2:
                    runs.append([oi, line[q] if pulled(line[q], self.frame) else line[q][::-1]])
        done = [False] * len(runs)
        while not all(done):
            left = [j for j in range(len(runs)) if not done[j]]
            if began is None:
                j = left[0]
            else:
                # the next row over, begun beside where the last began; else the nearest left
                j = min(left, key=lambda q: np.linalg.norm(runs[q][1][0] - began))
            done[j] = True
            pts = runs[j][1]
            iy = np.clip((pts[:, 1] * PX).astype(int), 0, R.shape[0] - 1)
            ix = np.clip((pts[:, 0] * PX).astype(int), 0, R.shape[1] - 1)
            ww = np.clip(dt[iy, ix] / PX - (INSIDE if crisp else 0.0), min(w * 0.3, 0.45), w)
            # what each stretch of it still wants, off the canvas as the last row left it
            sl = mk.box(pts, w, *R.shape)
            a = blur(self.wanted(color, sl), w * (0.35 if crisp else 0.5))
            th = a[np.clip(iy - sl[0].start, 0, a.shape[0] - 1), np.clip(ix - sl[1].start, 0, a.shape[1] - 1)]
            th = ndimage.gaussian_filter1d(th, 1.0)
            if th.max() < LEAST:
                continue
            good = np.nonzero(th > LEAST * 0.6)[0]
            s = slice(good[0], good[-1] + 1)
            if s.stop - s.start < 2 or length(pts[s]) < least:
                continue
            pts, ww, th = pts[s], ww[s], np.clip(th[s] * 1.15, 0.0, 1.0)
            join = last is not None and np.linalg.norm(pts[0] - last) < gap * 2.2 + 0.5
            m = self.pull(pts, ww, th, color, paint, tool, "sweep", soft, join, rough=self.smear)
            if m is not None and self.lay(m, T_lab, shows * 2.0 * float(ww.mean()) * m.length):
                laid += 1
                last, began = pts[-1], pts[0]
        return laid

    def _edge(self, R, dt, w, color, paint, tool, T_lab, where):
        """A crisp place's edge drawn round, inside it, `w` wide (mm half), where it still wants it."""
        S = ndimage.binary_fill_holes(R & (dt >= (w + INSIDE) * PX))
        ring = S & ~ndimage.binary_erosion(S)
        if ring.sum() < 8:
            return 0
        laid = 0
        for l in lines_mod._follow(lines_mod._thin(ring), np.ones(ring.shape), np.zeros(ring.shape + (3,)), np.ones(ring.shape),
                PX):
            pts = smooth(l["pts"], 0.35)
            sl = mk.box(pts, w + 0.5, *R.shape)
            a = blur(self.wanted(color, sl), 0.4)
            iy = np.clip((pts[:, 1] * PX).astype(int) - sl[0].start, 0, a.shape[0] - 1)
            ix = np.clip((pts[:, 0] * PX).astype(int) - sl[1].start, 0, a.shape[1] - 1)
            th = ndimage.gaussian_filter1d(a[iy, ix], 1.5)
            lab, k = ndimage.label(th > 0.35)
            for j in range(1, k + 1):
                q = np.nonzero(lab == j)[0]
                if len(q) >= 3 and length(pts[q]) > 5.0:
                    laid += self.lay(self.pull(pts[q], np.full(len(q), w), th[q], color, paint, tool, "line", 0.3), T_lab, 0.0,
                        where)
        return laid

    def _streaks(self, place, want, color, paint, tool, T_lab):
        """What runs long and narrow in a place - a streak, a run of paint - pulled down its own middle with the brush's edge, as
        wide and as thick as it is there. -> (marks laid, where they run)."""
        stands, all_ = want - blur(want * place, 2.2), blur(self.wanted(color, np.s_[:, :]), 0.35)
        on = ndimage.binary_opening(ndimage.binary_closing(place & (want > 0.3) & (stands > 0.1), structure=disc(0.5)),
            structure=disc(0.3))
        lab, n = ndimage.label(on)
        found, run = [], np.zeros(place.shape, bool)
        for q, bx in enumerate(ndimage.find_objects(lab)):
            part = np.pad(lab[bx] == q + 1, 3)
            deep = ndimage.distance_transform_edt(part)
            bone = lines_mod._thin(part)
            if bone.sum() < 6.0 * PX or np.median(deep[bone]) > 1.8 * PX:
                continue
            corner = np.array([bx[1].start - 3, bx[0].start - 3]) / PX
            for l in lines_mod._follow(bone, np.maximum(deep, 0.5), np.zeros(part.shape + (3,)), np.ones(part.shape), PX):
                pts = smooth(l["pts"] + corner, 1.6)
                # (...the turn it takes where it runs into what it hangs from is none of it)
                way = np.gradient(pts, axis=0)
                on_way = np.abs(way @ (pts[-1] - pts[0])) > 0.8 * np.linalg.norm(way, axis=1) * np.linalg.norm(pts[-1] - pts[0])
                good = np.nonzero(on_way)[0]
                if len(good) < 8:
                    continue
                pts = self._run_on(self._run_on(pts[good[0]:good[-1] + 1])[::-1])[::-1]
                if length(pts) < 8.0:
                    continue
                iy = np.clip((pts[:, 1] * PX).astype(int), 0, place.shape[0] - 1)
                ix = np.clip((pts[:, 0] * PX).astype(int), 0, place.shape[1] - 1)
                far = ndimage.distance_transform_edt(on)[iy, ix] / PX
                w = np.clip(ndimage.gaussian_filter1d(far, 5.0) * 1.25, 0.4, 2.2)
                # (...many times as long as it is wide and going one way, or it is a patch)
                if length(pts) < 6.5 * np.median(w) or np.linalg.norm(pts[-1] - pts[0]) < 0.94 * length(pts):
                    continue
                th = np.clip(ndimage.gaussian_filter1d(ndimage.maximum_filter(all_, int(0.8 * PX) | 1)[iy, ix], 4.0) * 1.1, 0.0,
                    1.0)
                found.append((pts, w, th))
                run[iy, ix] = True
        run = grown(run, 1.1)
        # (...a place that is mostly streaks, all going one way: a smear with a darker middle fans out, and is laid as a smear)
        ways = [(p_[-1] - p_[0]) / max(np.linalg.norm(p_[-1] - p_[0]), 1e-6) for p_, _, _ in found]
        one_way = all(abs(a @ b) > 0.94 for a, b in itertools.combinations(ways, 2))
        if not one_way or not found or want[place & run].sum() < 0.4 * want[place].sum():
            return 0, run
        return sum(self.lay(self.pull(pts, w * 1.3, th, color, paint, tool, "sweep", 0.95, rough=True), T_lab, 0.0) for pts, w,
            th in found), run

    def _run_on(self, pts, most=24.0):
        """Path `pts` carried on past its end, the way it goes, as long as the approved picture is dark there yet: up into what it
        runs from, down to where it fades out."""
        go = pts[-1] - pts[max(len(pts) - 12, 0)]
        go = go / max(np.linalg.norm(go), 1e-6)
        ahead = pts[-1] + go * np.arange(0.25, most + 0.01, 0.25)[:, None]
        # (...what lies along it, so a line crossing it stops nothing and a speck carries it no further)
        dark = blur(self.approved.mean(-1), 0.5)
        at = lambda q: dark[np.clip((q[:, 1] * PX).astype(int), 0, dark.shape[0] - 1), np.clip((q[:, 0] * PX).astype(int), 0,
            dark.shape[1] - 1)]
        side = np.array([-go[1], go[0]]) * 2.2
        stands = ndimage.gaussian_filter1d((at(ahead + side) + at(ahead - side)) / 2 - at(ahead), 5.0)
        most_ = np.median((at(pts + side) + at(pts - side)) / 2 - at(pts))
        stop = np.nonzero(stands < 0.22 * most_)[0]
        return np.concatenate([pts, ahead[:stop[0] if len(stop) else len(ahead)]])

    def _thread(self, place, want, depth, color, paint, tool, T_lab):
        """A narrow place - a rim, a rind - drawn along its middle, as wide as it is. -> marks laid."""
        laid, pad = 0, 3
        m = np.pad(place, pad)
        for l in lines_mod._follow(lines_mod._thin(m), np.pad(depth, pad), np.zeros(m.shape + (3,)), np.ones(m.shape), PX):
            pts = smooth(l["pts"] - pad / PX, 0.4)
            if length(pts) < 0.8:
                continue
            iy = np.clip((pts[:, 1] * PX).astype(int), 0, place.shape[0] - 1)
            ix = np.clip((pts[:, 0] * PX).astype(int), 0, place.shape[1] - 1)
            w = np.clip(ndimage.gaussian_filter1d(depth[iy, ix], 4.0) / PX, 0.35, 3.0)
            th = np.clip(ndimage.gaussian_filter1d(want[iy, ix], 4.0) * 1.15, 0.0, 1.0)
            laid += self.lay(self.pull(pts, w, th, color, paint, tool, "line", 0.4), T_lab, 0.0)
        return laid

    def areas(self, R, T_lab, seen=None, sharp=None):
        """A layer's broad places `R`: the few pots that between them hold its colors, the one most of it is first, then the
        lightest to the darkest over it - a light only touched in, a highlight, last. `seen`: what of it nothing covers later -
        its pots are chosen for that. `sharp`: the picture its edges are read off. -> words."""
        if R.sum() < 6 * PX ** 2:
            return []
        # how deep each point lies behind an edge the picture turns sharply at: a soft edge is no edge to keep inside of
        g = ndimage.maximum_filter(ndimage.gaussian_gradient_magnitude((T_lab if sharp is None else sharp)[..., 0],
            0.25 * PX) * PX, int(0.8 * PX) | 1)
        dt = ndimage.distance_transform_edt(~(~R & (ndimage.gaussian_filter(g, 0.6 * PX) > 38.0)))
        ys, xs = np.nonzero(R if seen is None or (R & seen).sum() < 0.1 * R.sum() else R & seen)
        q = self.rng.choice(len(ys), min(len(ys), 1200), replace=False)
        C = self.shown()[ys[q], xs[q]]
        box = (slice(ys.min(), ys.max() + 1), slice(xs.min(), xs.max() + 1))
        even = blur(R[box].astype(float), 0.5)[..., None]
        srgb = (blur(self.T[box] * R[box][..., None], 0.5) / np.maximum(even, 1e-3))[ys[q] - box[0].start, xs[q] - box[1].start]
        t = lab_of(srgb)
        over = lambda c, base: mixed(c, base, srgb)[0]
        err = lambda shown: np.linalg.norm((lab_of(shown) - t) * WEIGHT, axis=-1)
        light = {nm: lab_of(c)[0] for nm, c in self.colors.items()}
        off_by = lambda names: float(run(names).mean())
        def run(names):
            base = C
            for nm in names:
                base = over(self.colors[nm], base)
            return err(base)
        def in_order(names):
            share = {}
            D = np.stack([np.linalg.norm((lab_of(self.colors[nm]) - t) * WEIGHT, axis=-1) for nm in names])
            for j, nm in enumerate(names):
                share[nm] = float((D.argmin(0) == j).mean())
            late = [nm for nm in names if share[nm] < 0.12 and light[nm] == max(light[x] for x in names) and len(names) > 1]
            return sorted([nm for nm in names if nm not in late], key=lambda nm: -light[nm]) + late
        # (...a paint tuned is still that paint: the further from it the dearer)
        strays = {nm: min((float(np.linalg.norm((lab_of(self.colors[nm]) - lab_of(self.colors[a])) * WEIGHT))
                           for a in self.asked if self.parts[nm].get(a, 0.0) >= 0.55), default=0.0) for nm in self.parts}
        # (...and a smear, broken over the surface's tooth, is in the paint itself: what shows between its specks lets it down)
        dear = 0.15 if self.smear else 0.03
        cost = lambda names: off_by(in_order(names)) + sum(0.25 * self._new(nm) + dear * strays[nm] for nm in names)
        bare = float(err(C).mean())
        # the paints its words name, each tuned in turn to what serves beside the others; one that brings nothing left in its jar
        chosen = list(self.asked)
        for _ in range(2):
            for q in range(len(chosen)):
                others = chosen[:q] + chosen[q + 1:]
                chosen[q] = min((cost(chosen[:q] + [nm] + chosen[q + 1:]),
                    nm) for nm in self.kin(self.asked[q]) if nm not in others)[1]
        for nm in list(chosen):
            rest = [x for x in chosen if x != nm]
            if (off_by(in_order(rest)) if rest else bare) - off_by(in_order(chosen)) < 0.15:
                chosen = rest
        now = off_by(in_order(chosen)) if chosen else bare
        # ...then what they cannot make: far more to gain where the words already said what it is painted with
        while len(chosen) < PAINTS:
            e, nm = min((cost(chosen + [nm]), nm) for nm in self.parts if nm not in chosen)
            if now - off_by(in_order(chosen + [nm])) < (max(0.35 * now, 2.5) if self.asked else max(0.1 * now, 0.5)):
                break
            chosen.append(nm)
            now = off_by(in_order(chosen))
        self.pots += [nm for nm in chosen if nm not in self.pots]
        self._sourced(chosen)
        return ["%s %d" % (nm, self._lay_paint(R, dt, nm, self.colors[nm], T_lab)) for nm in (in_order(chosen) if chosen else [])]

    def _lay_paint(self, R, dt, nm, color, T_lab):
        want = self.wants(color, R, 0.35)
        on = self.wants(color, R, 0.7) > LEAST * 1.6
        depth = ndimage.distance_transform_edt(R)
        if not on.any():
            return 0
        # one brush for it: the widest that suits most of what it lays - narrower is the same brush pressed lighter; a shade on a
        # moon is laid with a brush as fine as the shade, never one as broad as the moon
        mine = ndimage.distance_transform_edt(ndimage.binary_closing(on, structure=disc(0.3)) & R)
        thick = np.average(mine[on], weights=np.maximum(mine[on], 1e-3)) / PX
        tool, hw = next(((t, h) for t, h in BRUSHES if h >= thick * 0.95), BRUSHES[-1])
        comps, n = ndimage.label(ndimage.binary_closing(on, iterations=int(0.4 * PX) or 1))
        boxes = ndimage.find_objects(comps)
        sizes = ndimage.sum(on, comps, range(1, n + 1)) / PX ** 2
        order, at = [], None
        # (...a patch of it on its own is laid however small a share it is: one left out is a hole down to what is under it)
        left = [q for q in range(n) if sizes[q] > max(1.5, 0.004 * sizes.sum())]
        mids = {q: np.array([(boxes[q][1].start + boxes[q][1].stop) / 2,
            (boxes[q][0].start + boxes[q][0].stop) / 2]) for q in left}
        while left:
            q = max(left, key=lambda j: sizes[j]) if at is None else min(left, key=lambda j: np.linalg.norm(mids[j] - at))
            left.remove(q)
            order.append(q)
            at = mids[q]
        laid = 0
        for q in order:
            comp = comps == q + 1
            place = comp & R
            deep = depth[place].max() / PX
            brink = place & (depth <= 1.5)
            crisp = bool(brink.any() and (dt[brink] <= 0.8 * PX).mean() > 0.35)
            ys, xs = np.nonzero(place)
            ev, evec = np.linalg.eigh(np.cov(np.stack([xs, ys]).astype(float)) + np.eye(2))
            long_, across = 4 * np.sqrt(ev[1]) / PX, 4 * np.sqrt(ev[0]) / PX
            # rows along it where it is long; else the diagonal a wrist draws
            way = evec[:, 1] if long_ > 1.5 * across else np.array([0.83, -0.56])
            # ...along a band of it, never through one into the next: the way its paint changes least
            gy, gx = np.gradient(blur(self.wanted(color, boxes[q]), 2.0))
            inner = (depth[boxes[q]] > min(0.3 * deep, 2.5) * PX) & place[boxes[q]]
            if inner.sum() > 9 * PX ** 2 and across > 3.0 * hw:
                gv, gvec = np.linalg.eigh(np.cov(np.stack([gx[inner], gy[inner]]),
                    bias=True) + np.outer(*[np.array([gx[inner].mean(), gy[inner].mean()])] * 2))
                if gv[1] > 1.6 * gv[0] + 1e-9:
                    way = gvec[:, 0]
            way = way * (1 if way[0] >= 0 else -1)
            # (...its length read off it with its rim smoothed: the specks round a mottled patch run a skeleton long, and a patch
            # is no thread)
            even = blur(np.pad(place[boxes[q]], 3).astype(float), THREAD_EVEN) > 0.5
            run = lines_mod._thin(even if even.any() else np.pad(place[boxes[q]], 3)).sum() * 1.15 / PX
            if place.sum() / PX ** 2 / max(run, 0.1) < 1.9 and run > 3.0 and not self.smear:
                laid += self._thread(place, want, depth, color, nm, tool, T_lab)
                continue
            if long_ < 8.0 and crisp and across > 0.6 * long_:
                c = np.array([xs.mean() + 0.5, ys.mean() + 0.5]) / PX
                a = float(want[place].mean())
                laid += self.lay(self.press(c, max(np.sqrt(place.sum() / np.pi) / PX, 0.5) + 0.1, min(a * 1.15, 1.0), color, nm,
                    tool,
                                            "dab", 0.2), T_lab, 0.0)
                continue
            if not crisp and not self.soft:
                pulled, round_ = self._streaks(place, want, color, nm, tool, T_lab)
                if pulled:
                    # (...what is left of it lies round them)
                    laid += pulled
                    want = self.wants(color, R, 0.35)
                    place = place & round_
                    if place.sum() < PX ** 2:
                        continue
            # (...no wider than what changes across it: a streak is pulled with the brush's edge)
            fine, reach = blur(want, 0.3), 1.0
            while reach > 0.25 and np.abs(blur(want, 0.6 * reach * min(hw, deep * 0.75)) - fine)[place].mean() > 0.07:
                reach *= 0.75
            for share in (reach, 0.45 * reach, 0.3 * reach):
                if share == 0.45 * reach and crisp and deep > 2.5:
                    # (...its edge drawn round, where the rows left it short)
                    laid += self._edge(R & comp, dt, min(max(hw * TIP, 0.5), deep * 0.5), color, nm, tool, T_lab, None)
                w = float(np.clip(min(hw, max(deep * 0.75, 0.5)) * share, max(hw * TIP, 0.35), hw))
                now = self.wants(color, place, w * 0.3)
                if (now > 0.18).sum() < max(0.03 * place.sum(), PX ** 2) and share < reach:
                    break
                laid += self._hatch(place, dt, now if share < reach else want * place, w, way if share == reach else turned(way,
                    12.0), color, nm, tool, T_lab, crisp,
                                    SHOWS[0] if share == reach else SHOWS[1], min(0.5 * long_, 4.0))
        return laid

    def _line_pot(self, core):
        """The pot a line is drawn in, its middle's colors `core` (sRGB) on a picture whose pixels are as wide as it is: what over
        the skin comes to them - a black hairline looks brown there, and is black."""
        skin = self.skin
        # (...the half of it most its own: nearest the one paint named for it, or else furthest from the skin)
        far = -np.linalg.norm((lab_of(core) - lab_of(self.colors[self.asked[0]])) * WEIGHT,
            axis=-1) if len(self.asked) == 1 else np.linalg.norm(lab_of(core) - lab_of(skin), axis=-1)
        core = core[far >= np.quantile(far, 0.5)]
        def off(c):
            got, a = mixed(c, np.broadcast_to(skin, core.shape), core)
            return np.median(np.linalg.norm((lab_of(got) - lab_of(core)) * WEIGHT, axis=-1)) + 6.0 * max(0.45 - np.median(a), 0.0)
        among = [nm for a in self.asked for nm in self.kin(a)] or list(self.parts)
        # (...the paint its words name, the less let into it the better: a fine line's hue is half its edges')
        return min(among, key=lambda nm: off(self.colors[nm]) + self._new(nm) * 0.8 + (12.0 * (1.0 - max(self.parts[nm].get(a,
            0.0) for a in self.asked)) if self.asked else 0.0))

    def lines(self, thin, L_rgb, hidden=None):
        """A layer's lines, `thin` (bool) where its own picture (`L_rgb`) has them - whole, nothing over them yet: each followed
        from end to end, a branching one a thing in one paint. -> [(pot, path (mm), half width, how thick)]."""
        if thin.sum() < PX:
            return []
        L_lab = lab_of(L_rgb)
        # (...a break in a line healed, never the paler gap between two dark strokes side by side: a fringe of lashes stays apart)
        closed = ndimage.binary_closing(np.pad(thin, 12), structure=disc(0.7))[12:-12, 12:-12]
        L0 = lab_of(blur(L_rgb, 0.05))[..., 0]
        dark = ndimage.grey_closing(L0, footprint=disc(INK_WIDE * 0.5)) - L0 > INK_DARK * 0.5
        joined = thin | (closed & (dark | ~grown(thin & dark, INK_NEAR)))
        # (...how much of a line each point is: as like the one paint named for it, or as far from the skin, as any near it)
        off = np.linalg.norm(blur(L_lab, 0.12) - lab_of(self.skin), axis=-1)
        ink = off * (joined | grown(thin, 0.4))
        if len(self.asked) == 1:
            like = np.linalg.norm((blur(L_lab, 0.12) - lab_of(self.colors[self.asked[0]])) * WEIGHT, axis=-1)
            ink = np.clip(1.0 - like / np.maximum(np.linalg.norm((lab_of(self.skin) - lab_of(self.colors[self.asked[0]])) * WEIGHT), 1.0), 0, 1) * (ink > 0)
        most = ndimage.maximum_filter(ink, int(2.4 * PX) | 1)
        body = ndimage.binary_closing(np.pad(joined & (ink > 0.5 * most), 12), structure=disc(0.5))[12:-12, 12:-12]
        inside = ndimage.distance_transform_edt(body)
        found = lines_mod._follow(lines_mod._thin(joined), np.maximum(inside, 0.5), L_lab, np.ones(thin.shape), PX)
        comps, n = ndimage.label(grown(joined, 0.8))
        at = lambda p: (np.clip((p[:, 1] * PX).astype(int), 0, thin.shape[0] - 1), np.clip((p[:, 0] * PX).astype(int), 0,
            thin.shape[1] - 1))
        by = {}
        for l in found:
            by.setdefault(int(comps[at(l["pts"])][0]), []).append(l)
        todo = {}
        kept = []
        over_ = np.linalg.norm(lab_of(self.shown()) - lab_of(self.skin), axis=-1) > 2.0 * MAKEUP
        broad_ = ndimage.binary_opening(over_, structure=disc(1.3))
        over_ = grown(over_ if hidden is None else over_ | hidden, 0.4)
        for ls in by.values():
            if sum(length(l["pts"]) for l in ls) >= 2.5:
                kept.append(bridged([(l["pts"], l["half"]) for l in ls if length(l["pts"]) > 0.9], over=over_))
        # one pot for all of them where the words name one; else each thing its own
        wide = ndimage.maximum_filter(inside, int(1.0 * PX) | 1)
        ride = lambda pts: ridden(mk.resample(pts, 0.5)[0], ink)
        kept = [[(path, np.maximum(wide[at(path)] - 0.5, 0.5) / PX) for path in (ride(pts) for pts, _ in ls)] for ls in kept]
        if len(self.asked) == 1 and kept:
            kept = [bridged([l for ls in kept for l in ls], over=over_)]
        for ls in kept:
            if not ls:
                continue
            nm = self._line_pot(L_rgb[at(np.concatenate([mk.resample(pts, 0.4)[0] for pts, _ in ls]))])
            self._sourced([nm])
            for pts, half in ls:
                dense, s, k = mk.resample(pts, 0.5)
                w = mk.along(half, k)
                # (...a bead on it is no width of its own)
                w = ndimage.gaussian_filter1d(np.minimum(w, 1.6 * np.median(w)), 1.6) * 0.95
                path = turns(dense)
                if np.median(self.rim[at(path)]) < 3.0:
                    continue
                # (...as thick as it is there: a broad one broken where it is, one over another line only where the picture has
                # it)
                under = enc(self.cv.shown())[at(path)]
                over = np.linalg.norm(lab_of(under) - lab_of(self.skin), axis=-1) > 2.0 * MAKEUP
                _, a = mixed(self.colors[nm], np.broadcast_to(self.skin, (len(dense), 3)), L_rgb[at(dense)])
                _, b = mixed(self.colors[nm], under, L_rgb[at(dense)])
                # (...and as wide as the approved picture has it: its own picture often draws it finer)
                wide_, off_, share = broad_as(path, self.colors[nm], self.skin, self.approved)
                there = np.isfinite(wide_)
                crossing = over.mean() > 0.5 and broad_[at(path)].mean() < 0.5
                if there.mean() > 0.3:
                    usual = np.median(wide_[there])
                    k_ = np.arange(len(path))
                    wide_ = np.interp(k_, k_[there], np.minimum(wide_[there], 1.5 * usual))
                    off_ = np.interp(k_, k_[there], np.where(wide_[there] < 1.6 * usual, off_[there], 0.0))
                    if crossing:
                        w = np.clip(ndimage.gaussian_filter1d(wide_, 0.6), 0.3, 1.1)
                    else:
                        w = ndimage.gaussian_filter1d(ndimage.median_filter(wide_, 9, mode="nearest"), 2.0)
                        path = path + across_of(path) * np.clip(ndimage.gaussian_filter1d(off_, 6.0), -0.3, 0.3)[:, None]
                solid = np.where(w > 0.75, np.clip(ndimage.gaussian_filter1d(a, 3.0) * 1.1, 0.25, 0.97), 0.97)
                # (...one over another line, in beads: whole where the picture has it, the line under it left to show between)
                th = np.clip((ndimage.gaussian_filter1d(ndimage.maximum_filter1d(share, 3), 0.7) - 0.3) / 0.2, 0.0,
                    0.97) if crossing else solid
                if nm not in self.pots:
                    self.pots.append(nm)
                w = np.clip(w, LINE_LEAST, 3.0)
                # (...left off where the approved picture, with nothing over it there, has none: a glow beside it, no line)
                seen = np.ones(len(path), bool) if hidden is None else ~hidden[at(path)]
                none = ndimage.binary_opening((share < 0.4) & seen,
                    structure=np.ones(7)) if len(self.asked) == 1 and not crossing else np.zeros(len(path), bool)
                lab, k = ndimage.label(~none)
                for j in range(1, k + 1):
                    q = np.nonzero(lab == j)[0]
                    if len(q) > 3:
                        todo.setdefault(nm, []).append((path[q], w[q], th[q]))
        return [(nm, *l) for nm in todo for l in todo[nm]]

    def specks(self, nm, where, target):
        """Glitter `nm` pressed on over `where` with a fine brush's tip: a speck wherever the picture has a glint or a grain of
        it, the boldest first, then in the order a hand goes along them. -> how many."""
        col = self.colors[nm]
        glint = np.asarray(self.finishes[nm].get("color2", col), float)
        bright = lab_of(target)[..., 0] - lab_of(blur(target, 1.2))[..., 0]
        hue = np.linalg.norm((lab_of(blur(target, 0.15)) - lab_of(col)) * np.array([0.6, 1.6, 1.6]), axis=-1)
        shown = np.linalg.norm(lab_of(self.shown()) - lab_of(col), axis=-1)
        score = blur(np.where(grown(where, 0.5), (np.clip(1.4 - hue / 18.0, 0, 1) + 0.5) * np.clip(bright / 10.0, 0,
            1) * np.clip(shown / 8.0, 0.3, 1), 0.0), 0.2)
        peak = (score == ndimage.maximum_filter(score, int(1.1 * PX) | 1)) & (score > 0.15) & (self.rim > 3.0)
        # (...its flakes as bright as the picture's glints are)
        dark, pale = lab_of(col)[0], lab_of(glint)[0]
        lit = np.clip((ndimage.maximum_filter(lab_of(blur(target, 0.1))[..., 0], int(0.6 * PX) | 1) - dark) / max(pale - dark,
            1.0), 0.0, 1.0)
        ys, xs = np.nonzero(peak)
        best = np.argsort(-score[ys, xs])[:SPECKS]
        at = [(np.array([xs[q] + 0.5, ys[q] + 0.5]) / PX, score[ys[q], xs[q]]) for q in best]
        here, laid = None, 0
        while at:
            c, k = at.pop(0 if here is None else min(range(len(at)), key=lambda q: np.linalg.norm(at[q][0] - here)))
            here = c
            m = self.press(c, 0.3 + 0.5 * min(k, 1.0), 0.95, col + (glint - col) * lit[int(c[1] * PX), int(c[0] * PX)], nm,
                "liner", "dot", 0.35, pores=0.4, seed=int(self.rng.integers(1 << 20)))
            if m is not None:
                self.put(m)
                laid += 1
        return laid

    def film(self, nm, where):
        """A clear coat `nm` over the places `where`, in rows along each: it lays no color, only what it does to the light. ->
        rows."""
        R = ndimage.binary_opening(ndimage.binary_closing(where, structure=disc(1.0)), structure=disc(1.2))
        lab, n = ndimage.label(R)
        laid = 0
        for q, bx in enumerate(ndimage.find_objects(lab)):
            part = lab[bx] == q + 1
            if part.sum() < 12 * PX ** 2:
                continue
            ys, xs = np.nonzero(part)
            P_ = np.stack([xs + bx[1].start + 0.5, ys + bx[0].start + 0.5], 1) / PX
            way = np.linalg.eigh(np.cov(P_.T) + np.eye(2))[1][:, 1]
            way = way * (1 if way[0] >= 0 else -1)
            across = np.array([-way[1], way[0]])
            hw = min(3.0, max(ndimage.distance_transform_edt(np.pad(part, 1)).max() / PX * 0.7, 0.8))
            u, v = P_ @ way, P_ @ across
            last = None
            for k, o in enumerate(np.arange(v.min() + hw * 0.6, v.max(), hw * 1.3)):
                on = np.abs(v - o) < 0.4
                if on.sum() < 3 or np.ptp(u[on]) < 2.0:
                    continue
                ends = np.array([u[on].min() + 0.5, u[on].max() - 0.5])
                us = np.linspace(*ends, max(int(np.ptp(ends)), 3))
                pts = us[:, None] * way + o * across
                pts = pts if pulled(pts, self.frame) else pts[::-1]
                m = self.pull(pts, np.full(len(pts), hw), np.full(len(pts), 0.95), self.colors[nm], nm, "round", "sweep", 0.4,
                              last is not None and np.linalg.norm(pts[0] - last) < 3 * hw)
                if m is None:
                    continue
                # (...what is under it, as it is)
                film = m.rec.pop("cov") * R[m.sl]
                m.rec.pop("color")
                m.pre, m.alp, m.rec["film"] = self.cv.pre[m.sl].copy(), self.cv.alp[m.sl].copy(), film
                self.laid.append((m, self.layer))
                last = pts[-1]
                laid += 1
        return laid

    def highlights(self, nm, where, target):
        """The bright lights on what shines (`where`), touched in with paint `nm`, each along its length. -> how many."""
        T, C = lab_of(blur(target, 0.15)), lab_of(blur(self.shown(), 0.3))
        R = ndimage.binary_opening(where & (T[..., 0] - C[..., 0] > 9.0) & (T[..., 0] - lab_of(blur(target, 3.0))[..., 0] > 5.0),
            structure=disc(0.3))
        lab, n = ndimage.label(R)
        laid, was, self.T = 0, self.T, target
        for q in range(1, n + 1):
            place = lab == q
            if place.sum() > 1.0 * PX ** 2:
                laid += self._thread(place, self.wants(self.colors[nm], place, 0.3), ndimage.distance_transform_edt(place),
                    self.colors[nm], nm, "liner", T_lab=T)
        self.T = was
        return laid

    def strings(self, found):
        """Lines `found` ([lines]) drawn, a pot at a time, each from the end nearest where the last was left. -> words."""
        said = []
        for nm in dict.fromkeys(l[0] for l in found):
            left = [l[1:] for l in found if l[0] == nm]
            # (...one brush for all of them: a finer line is the same brush held lighter)
            wide = np.average([np.median(l[1]) for l in left], weights=[length(l[0]) + 0.1 for l in left])
            tool = "liner" if wide <= 1.1 else "round"
            laid, here = 0, None
            while left:
                ends = lambda l: min(np.linalg.norm(l[0][0] - here), np.linalg.norm(l[0][-1] - here))
                path, w, th = left.pop(max(range(len(left)), key=lambda j: length(left[j][0])) if here is None
                                       else min(range(len(left)), key=lambda j: ends(left[j])))
                if here is not None and np.linalg.norm(path[-1] - here) < np.linalg.norm(path[0] - here):
                    path, w, th = path[::-1], w[::-1], th[::-1]
                s = np.linspace(0, length(path), len(path))
                # (...come down on its tip and lifted off it)
                w = w * (np.clip(np.minimum(s, s[-1] - s) / 2.5, 0, 1) * 0.5 + 0.5)
                m = self.pull(path, w, th, self.colors[nm], nm, tool, "line",
                              0.3 if th.mean() > 0.85 else 0.75, dry=float(np.clip(1.0 - th.mean(), 0, 0.6)))
                if m is not None:
                    far = np.linalg.norm((lab_of(self.skin) - lab_of(self.colors[nm])) * WEIGHT)
                    seen = np.linalg.norm((lab_of(self.approved[m.sl]) - lab_of(self.colors[nm])) * WEIGHT, axis=-1) < 0.5 * far
                    self.drawn[m.sl] |= (m.rec["cov"] > 0.5) & seen
                    self.put(m)
                    laid += 1
                    here = path[-1]
            if laid:
                said.append("%s line %d" % (nm, laid))
        return said


def pores(rng, n=1024):
    """A tile of what a tool's pores leave: specks and gaps about [PORE] across, some run together, evenly spread. Mean 0, 1
    rms."""
    noise = lambda s: ndimage.gaussian_filter(rng.normal(size=(n, n)), s * PX, mode="wrap")
    unit = lambda a: (a - a.mean()) / a.std()
    return unit(unit(noise(PORE)) + 0.55 * unit(noise(2.2 * PORE)) + 0.3 * unit(noise(5 * PORE)))


def mixed(c, base, want):
    """`base` with as much of `c` over it as brings it nearest `want` (sRGB, (N, 3)). -> (what it comes to, how much)."""
    to = np.asarray(c) - base
    n2 = (to * to).sum(-1)
    a = np.where(n2 > APART ** 2, np.clip(((want - base) * to).sum(-1) / np.maximum(n2, 1e-6), 0, 1), 0.0)
    return base + to * a[..., None], a


def turned(way, degrees):
    c, s = np.cos(np.radians(degrees)), np.sin(np.radians(degrees))
    return np.array([c * way[0] - s * way[1], s * way[0] + c * way[1]])


def length(pts):
    return float(np.linalg.norm(np.diff(np.asarray(pts), axis=0), axis=1).sum())


# A layer's lines as its own picture's ink ([inked]): a stroke up to this wide (mm), darker than round it by this much and than
# the picture before by this much (OKLab x100), within this far of the lines found on the coarse grid, or of all it changed (mm);
# and what of those lines this near the ink is the ink's (mm).
INK_WIDE = 2.6
INK_DARK = 9.0
INK_NEW = 5.0
INK_REACH = 3.5
INK_NEAR = 1.2


def inked(pic, before, where):
    """The ink a layer's picture `pic` draws its lines in, `where` it may: every stroke up to `INK_WIDE` across that is darker
    than round it and darker than `before` (the picture under it, a pixel aside allowed). The lines found where a layer changed
    its picture lie on the pictures' coarse grid ([steps]), which runs a fringe of lashes together and loses their tips; a pale
    line, or one only of another hue, has no ink. -> (h, w) bool."""
    L = lab_of(blur(pic, 0.05))[..., 0]
    was = ndimage.grey_erosion(lab_of(blur(before, 0.05))[..., 0], size=(3, 3))
    hat = ndimage.grey_closing(L, footprint=disc(INK_WIDE * 0.5)) - L
    ink = (hat > INK_DARK) & (was - L > INK_NEW) & where
    lab, n = ndimage.label(ink, np.ones((3, 3)))
    if n == 0:
        return ink
    return ink & np.concatenate([[False], ndimage.sum(ink, lab, range(1, n + 1)) >= 0.6 * PX ** 2])[lab]


def lines_of(on):
    """What of mask `on` is lines - each of its things that is long and thin all over, and what stands out thin from a broad one -
    and what is places. A bead on a line is both: the line runs on under it. -> (lines, places)."""
    lab, n = ndimage.label(on, np.ones((3, 3)))
    thin, both = np.zeros(on.shape, bool), np.zeros(on.shape, bool)
    for q, bx in enumerate(ndimage.find_objects(lab)):
        part = np.pad(lab[bx] == q + 1, 2)
        run = lines_mod._thin(part).sum() * 1.15 / PX
        half = part.sum() / PX ** 2 / max(run, 0.1) * 0.5
        if half < 1.25 and run > 7.0 * half:
            # (...but a bead on it: round, and far wider than it is)
            beads, k = ndimage.label(ndimage.binary_opening(part, structure=disc(max(1.0, 1.7 * half))))
            mine = part
            for j in range(1, k + 1):
                bead = beads == j
                ys, xs = np.nonzero(bead)
                if max(np.ptp(ys), np.ptp(xs)) < 1.7 * min(np.ptp(ys) + 1, np.ptp(xs) + 1) and max(np.ptp(ys),
                        np.ptp(xs)) < 9 * PX:
                    both[bx] |= (grown(bead, 0.25) & part)[2:-2, 2:-2]
        else:
            # (...a tail or a tendril out of it, never the ragged rim an opening leaves)
            body = grown(ndimage.binary_opening(part, structure=disc(1.1)), 0.5)
            mine = np.zeros(part.shape, bool)
            bits, k = ndimage.label(part & ~body, np.ones((3, 3)))
            for j in range(1, k + 1):
                bit = bits == j
                if ndimage.distance_transform_edt(~body)[bit].max() > 3.0 * PX:
                    mine |= bit
        thin[bx] |= mine[2:-2, 2:-2]
    return thin, (on & ~thin) | both


def smeared(on):
    """The things of mask `on` that are a smear - streaks so close that together they are a place - each filled in."""
    pad = int(3 * PX)
    closed = ndimage.binary_closing(np.pad(on, pad), structure=disc(1.8))
    lab, n = ndimage.label(closed)
    out = np.zeros(closed.shape, bool)
    for q, bx in enumerate(ndimage.find_objects(lab)):
        part = np.pad(lab[bx] == q + 1, 2)
        if ndimage.binary_opening(part, structure=disc(1.7)).sum() > 0.5 * part.sum():
            out[bx] |= part[2:-2, 2:-2]
    return out[pad:-pad, pad:-pad]


def bridged(paths, most=6.0, over=None):
    """Lines `paths` ((path, half widths)) with those that go on from one another joined: ends within `most` (mm) that point at
    each other - a line lost where it crosses a dark one is one line still. `over` (bool, the canvas): what may hide one, a gap
    wider than a line's own breaks bridged only over that."""
    paths = [(np.asarray(p, float), np.asarray(w, float)) for p, w in paths]
    def out_of(p):      # the way it leaves its last point
        back = p[max(len(p) - 1 - max(int(2.0 / max(length(p) / (len(p) - 1), 1e-3)), 1), 0)]
        d = p[-1] - back
        return d / max(np.linalg.norm(d), 1e-6)
    while True:
        best = None
        for i, j in itertools.combinations(range(len(paths)), 2):
            for a, b in itertools.product((0, 1), (0, 1)):
                p = paths[i][0][::-1] if a else paths[i][0]
                q = paths[j][0] if b else paths[j][0][::-1]      # (...joined by its last point too)
                g = q[-1] - p[-1]
                d = float(np.linalg.norm(g))
                if d > most or (best and d >= best[0]):
                    continue
                if over is not None and d > 1.5:
                    on = (np.linspace(p[-1], q[-1], 12) * PX).astype(int)
                    if over[np.clip(on[:, 1], 0, over.shape[0] - 1), np.clip(on[:, 0], 0, over.shape[1] - 1)].mean() < 0.6:
                        continue
                if d < 0.5 and out_of(p) @ -out_of(q) > 0.6 or d >= 0.5 and min(out_of(p) @ g, out_of(q) @ -g) > 0.8 * d:
                    best = (d, i, j, a, b)
        if best is None:
            return paths
        _, i, j, a, b = best
        (p, v), (q, w) = paths[i], paths[j]
        p, v = (p[::-1], v[::-1]) if a else (p, v)
        q, w = (q[::-1], w[::-1]) if b else (q, w)
        paths = [x for k, x in enumerate(paths) if k not in (i, j)] + [(np.concatenate([p, q]), np.concatenate([v, w]))]


def ridden(pts, ink, most=0.7):
    """Path `pts` (evenly spaced) moved aside, at most `most` mm, onto the ridge of `ink` it runs along."""
    if len(pts) < 4:
        return pts
    way = np.gradient(ndimage.gaussian_filter1d(pts, 1.5, axis=0), axis=0)
    side = np.stack([-way[:, 1], way[:, 0]], 1) / np.maximum(np.linalg.norm(way, axis=1), 1e-6)[:, None]
    by = np.linspace(-most, most, 15)
    at = pts[:, None] + side[:, None] * by[None, :, None]
    got = ndimage.map_coordinates(ink, [at[..., 1] * PX - 0.5, at[..., 0] * PX - 0.5], order=1, mode="nearest")
    got = got / max(got.max(), 1e-6) - 0.35 * (by / most) ** 2
    # (...the way along it that gains the most and swerves the least: two ridges side by side are never hopped between)
    swerve = 12.0 * (by[:, None] - by[None, :]) ** 2
    best, came = got[0].copy(), np.zeros(got.shape, int)
    for k in range(1, len(got)):
        to = best[None, :] - swerve
        came[k] = to.argmax(1)
        best = to.max(1) + got[k]
    at_ = [int(best.argmax())]
    for k in range(len(got) - 1, 0, -1):
        at_.append(int(came[k][at_[-1]]))
    return pts + side * ndimage.gaussian_filter1d(by[at_[::-1]], 2.0)[:, None]


def broad_as(pts, color, skin, target):
    """How wide the approved picture has the line of `color` that path `pts` runs along: at each point the run of it across the
    path nearest its middle. -> (half width (mm), how far aside its middle lies (mm), how much of it is there 0-1), nan where it
    is not."""
    side = across_of(pts)
    by = np.arange(-2.4, 2.41, 0.1)
    at = pts[:, None] + side[:, None] * by[None, :, None]
    rgb = np.stack([ndimage.map_coordinates(target[..., c], [at[..., 1] * PX - 0.5, at[..., 0] * PX - 0.5], order=1,
        mode="nearest") for c in range(3)], -1)
    far = max(np.linalg.norm((lab_of(skin) - lab_of(color)) * WEIGHT), 1.0)
    like = np.clip(1.0 - np.linalg.norm((lab_of(rgb) - lab_of(color)) * WEIGHT, axis=-1) / far, 0, 1)
    half, aside_, share = np.full(len(pts), np.nan), np.full(len(pts), np.nan), np.zeros(len(pts))
    near = np.abs(by) <= 0.75
    for k, row in enumerate(like):
        mid = int(np.argmax(np.where(near, row - 0.1 * np.abs(by), -1.0)))
        share[k] = row[mid]
        if row[mid] < 0.45:
            continue
        # (...its edge half way to the least like it close by)
        a = b = mid
        edge = (row[mid] + row[max(mid - 15, 0):mid + 16].min()) / 2
        while a > 0 and row[a - 1] > edge:
            a -= 1
        while b < len(by) - 1 and row[b + 1] > edge:
            b += 1
        half[k], aside_[k] = (b - a + 1) * 0.05, (by[a] + by[b]) / 2
    return half, aside_, share


def across_of(pts):
    """The unit way across path `pts` at each point of it."""
    way = np.gradient(ndimage.gaussian_filter1d(pts, 2.0, axis=0), axis=0)
    return np.stack([-way[:, 1], way[:, 0]], 1) / np.maximum(np.linalg.norm(way, axis=1), 1e-6)[:, None]


def turns(pts):
    """Path `pts` as a hand would go: a curve evened out, a crack's corners kept - where the way it bends is more than a pixel's
    steps make of it."""
    even, near = smooth(pts, 0.8, False), smooth(pts, 0.4, False)
    off = ndimage.gaussian_filter1d(np.linalg.norm(even - near, axis=1), 4.0)
    k = np.clip((off - 0.05) / 0.08, 0, 1)[:, None]
    return even * (1 - k) + near * k


def smooth(pts, mm, resampled=True):
    """Path `pts` with the pixel's steps taken out of it, its ends kept - its points every quarter millimeter, or (`resampled`
    off) as many as they were."""
    pts = np.asarray(pts, float)
    # (...a straight one is its two ends)
    dense = mk.resample(pts, 0.25)[0] if resampled and len(pts) > 1 else pts
    if len(dense) < 4:
        return dense
    closed = np.linalg.norm(pts[0] - pts[-1]) < 0.6
    out = ndimage.gaussian_filter1d(dense, mm / max(length(dense) / (len(dense) - 1), 0.02), axis=0,
        mode="wrap" if closed else "nearest")
    if not closed:
        out[0], out[-1] = dense[0], dense[-1]
    return out


def paint(target, face, bare, paints, layers, pics, log=print, seed=1, only=None, canvas=None, pots=(), finishes=None,
        stones=None):
    """The whole face: `target` the approved picture, `pics` each of `layers`' own. `only`: that layer alone (from 0), over
    `canvas` ((pre, alp)) as those before it left it, with `pots` already mixed. `finishes`: what is laid for its shine ({name:
    {color, kind}}), `stones`: what is set on it ({name, color}). -> (painter, where each layer's marks begin in its list, where
    each layer changes its picture)."""
    p = Painter(target, face, bare, paints, seed, log, finishes)
    light = max(paints, key=lambda n: lab_of(np.asarray(paints[n]))[0])
    pics = list(pics)
    ways = redrawn(pics, face)
    changed = steps(pics, face, ways)
    made = makeup(target, face, paints[light], bare)
    # (...every picture brought onto the approved one: a thing lies millimeters aside on them, and is painted where it is
    # approved)
    way = aside(pics[-1], target, face)
    for n in range(len(pics) - 1, -1, -1):
        pics[n], changed[n] = moved(pics[n], way), moved(changed[n], way) & face
        if ways[n] is not None:
            way = way + np.stack([moved(q, way) for q in ways[n]])
    every = np.any(changed, axis=0)
    whole = [c.copy() for c in changed]
    # (...a pale one only on makeup already there: a highlight, never a halo)
    stood = np.zeros(face.shape, bool)
    for n in range(1, len(pics)):
        # (...nor is a broad change toward none of the paints its words name: the picture drawn again)
        named = [lab_of(np.asarray(paints[a])) for a in asked_of(layers[n].get("add", ""), paints)]
        if named:
            was, now = (lab_of(blur(q, 0.2)) for q in (pics[n - 1], pics[n]))
            nearer = np.max([np.linalg.norm((was - a) * WEIGHT, axis=-1) - np.linalg.norm((now - a) * WEIGHT,
                axis=-1) for a in named], axis=0)
            broad = ndimage.binary_opening(changed[n], structure=disc(1.5))
            changed[n] &= ~broad | grown(ndimage.binary_opening(nearer > 4.0), 0.35)
        changed[n] &= grown(made, 1.5) & (grown(laid_on(pics[n], every, face), 0.25) | stood)
        stood |= ndimage.binary_erosion(ndimage.binary_closing(changed[n], structure=disc(0.5)), structure=disc(0.4))
    # (...a finish is no color over what it is laid on: it hides nothing, and only its stones are things of their own)
    finishes = {nm: dict(d) for nm, d in (finishes or {}).items()}
    worn = [finish_of(l.get("add", ""), finishes) for l in layers]
    skin = np.median(target[face & ~grown(made, 2.0)], axis=0)
    made_by = claimed([np.zeros(face.shape, bool) if w else c for c, w in zip(changed, worn)], made, target, skin)
    changed = [c if w else m for c, m, w in zip(changed, made_by, worn)]
    set_in = {n: stones_in(whole[n], target, skin) for n,
        l in enumerate(layers) if worn[n] and stones and stones["name"].lower() in l.get("add", "").lower()}
    hides = [np.zeros(face.shape, bool) if w else c for c, w in zip(changed, worn)]
    over = {(n, nm): said_over(nm, n, layers, changed, paints) for n in range(1, len(layers)) for nm in worn[n]}
    for n, ss in set_in.items():
        hides[n] = hides[n] | discs(face.shape, ss)
    hidden = [np.any(hides[n + 1:], axis=0) if n + 1 < len(hides) else np.zeros(face.shape, bool) for n in range(len(hides))]
    if canvas is not None:
        p.cv.pre[:], p.cv.alp[:] = canvas
    p.pots = list(dict.fromkeys([light, *(nm for nm in pots if nm in p.colors)]))
    starts = []
    if only in (None, 0):
        starts.append(0)
        _ground(p, target, made | hidden[0], light)
        log("  %s: %s, %d presses" % (layers[0]["name"], " then ".join(p.pots), len(p.laid)))
    p.read_grain(target)
    p.approved = target
    p.skin = skin
    for n in range(1, len(layers)):
        if only not in (None, n):
            continue
        p.layer = n
        p.asked = asked_of(layers[n].get("add", ""), p.paints)
        for nm in p.asked:
            p.tunings(nm)
        starts.append(len(p.laid))
        if worn[n]:
            said = _finish(p, target, {nm: over[(n, nm)] for nm in worn[n]}, set_in.get(n, []), worn[n], stones)
        else:
            said = _layer(p, target, pics[n], changed[n], hidden[n], bool(layers[n].get("soft")), pics[n - 1])
        log("  %s: %s" % (layers[n]["name"], ", ".join(said) or "nothing that shows"))
    log("  %d pots: %s" % (len(p.pots), ", ".join(p.pots)))
    # (...what it was painting, whole: the approved ground, each layer's places over it)
    goal = p.ground_T.copy() if hasattr(p, "ground_T") else target.copy()
    for n in range(1, len(layers)):
        goal = np.where((changed[n] & hidden[n])[..., None], graded(pics[n], target, changed[n] & ~hidden[n]), goal)
        goal = np.where((changed[n] & ~hidden[n])[..., None], target, goal)
    p.T = goal
    return p, starts, changed


def finish_of(words, finishes):
    """The finishes a layer's words name that are laid in strokes, in the order they are said - a powder is the ground's own."""
    low = words.lower()
    return sorted((nm for nm, d in finishes.items() if d["kind"] != "powder" and nm.lower() in low),
        key=lambda nm: low.index(nm.lower()))


def said_over(nm, n, layers, changed, paints):
    """Where layer `n` lays finish `nm`: over the last layer before it whose name has the first word said of it that any has
    ("along the gold cracks, down the left side": the cracks), else where its own picture changed."""
    stems = lambda text: [w[:5] for w in re.findall(r"[a-z]{4,}", text.lower())]
    colors = set(stems(" ".join(paints))) | set(stems(nm))
    said = " ".join(q for q in re.split(r"(?<=[.!?:;])\s", layers[n].get("add", "")) if nm.lower() in q.lower()).lower()
    for word in stems(said[said.find(nm.lower()) + len(nm):] if said else ""):
        for k in range(n - 1, 0, -1):
            if word not in colors and word in stems(layers[k].get("name", "")):
                return changed[k]
    return changed[n]


def stones_in(where, target, skin):
    """The stones a layer sets (`where` it changed its picture), each where the approved picture has it: a disc that stands off
    the skin, little round it that does, and cut - light and dark close together. -> [(x, y, half width)] mm."""
    L = lab_of(blur(target, 0.12))
    off = np.linalg.norm(L - lab_of(skin), axis=-1) > 1.6 * MAKEUP
    # (...its light facets are as pale as the skin: filled in)
    holes, n = ndimage.label(~ndimage.binary_closing(np.pad(off, 12), structure=disc(0.35))[12:-12, 12:-12])
    small = np.bincount(holes.ravel(), minlength=n + 1) < 12 * PX ** 2
    small[0] = True
    # (...and the line it is strung on left out)
    off = ndimage.binary_opening(small[holes], structure=disc(0.9)).astype(float)
    # (...its own facets, never its edge against the skin)
    core = ndimage.binary_erosion(off > 0, structure=disc(0.35)).astype(float)
    within = lambda a: blur(a * core, 0.9) / np.maximum(blur(core, 0.9), 1e-3)
    sparkle = np.sqrt(within((L[..., 0] - within(L[..., 0])) ** 2)) * (core > 0)
    found = []
    mean = lambda a, d: signal.fftconvolve(a, d / d.sum(), mode="same")
    for r in np.arange(1.7, 4.6, 0.2):
        d, out = disc(r).astype(float), disc(r + 0.9).astype(float)
        k = (out.shape[0] - d.shape[0]) // 2
        out[k:k + d.shape[0], k:k + d.shape[1]] -= d
        # (...a larger one over as good a smaller one)
        full = mean(off, d)
        score = np.where((full > 0.85) & (mean(where.astype(float), d) > 0.3) & (mean(sparkle, d) > 5.0), full - 1.2 * mean(off,
            out) + 0.02 * r, 0.0)
        for y, x in zip(*np.nonzero((score == ndimage.maximum_filter(score, int(2.5 * PX))) & (score > 0.3))):
            found.append((score[y, x], (x + 0.5) / PX, (y + 0.5) / PX, float(r)))
    kept = []
    for _, x, y, r in sorted(found, reverse=True):
        if all(np.hypot(x - q[0], y - q[1]) > 1.3 * (r + q[2]) for q in kept):
            kept.append((float(x), float(y), r))
    return kept


def discs(shape, stones):
    y, x = np.mgrid[0:shape[0], 0:shape[1]]
    out = np.zeros(shape, bool)
    for cx, cy, r in stones:
        out |= np.hypot((x + 0.5) / PX - cx, (y + 0.5) / PX - cy) < r
    return out


def _finish(p, target, over, set_in, worn, stones):
    """A layer laid for its shine: a glitter pressed on in specks where the picture sparkles, a gloss in one coat over the place,
    its highlights touched in where they are still wanted - and its stones, each set where the picture has it. -> words."""
    said = []
    away = ~grown(discs(p.face.shape, set_in), 0.6) & p.face
    for nm in worn:
        if p.finishes[nm]["kind"] == "glitter":
            said.append("%s %d" % (nm, p.specks(nm, over[nm] & away, target)))
        else:
            said.append("%s %d" % (nm, p.film(nm, over[nm] & away)))
            light = max(p.paints, key=lambda q: lab_of(p.paints[q])[0])
            said.append("%s %d" % (light, p.highlights(light, over[nm] & away, target)))
    if set_in:
        # (...of the color the picture has them: between its facets' light and their shade)
        at = target[discs(p.face.shape, [(x, y, r * 0.7) for x, y, r in set_in])]
        lit = lab_of(at)[:, 0]
        p.stones.append((p.layer, stones["name"], set_in, np.median(at[(lit > np.quantile(lit, 0.4)) & (lit < np.quantile(lit,
            0.85))], axis=0)))
        said.append("%d stones" % len(set_in))
    return said


def _ground(p, target, made, light):
    """The ground under everything, the makeup's place filled from what is round it: in the lightest paint, then a warmer one let
    down with it where the skin wants it."""
    hole = grown(made, 1.0) | ~p.face
    keep = (~hole).astype(float)
    num, den = np.zeros_like(target), np.zeros(p.face.shape)
    for mm in (2.0, 6.0, 18.0, 50.0):
        wt = blur(keep, mm)
        fresh = np.clip(1 - den / 0.2, 0, 1) * (wt > 1e-3)
        num += blur(target * keep[..., None], mm) / np.maximum(wt, 1e-6)[..., None] * fresh[..., None]
        den += fresh
    under = np.clip(np.where(hole[..., None], num / np.maximum(den, 1e-6)[..., None], target), 0, 1)
    p.read_grain(under)
    p.ground(light, under)
    tinted = p.tint([nm for nm in p.colors if light in nm and nm != light], under)
    if tinted:
        p.pots.append(tinted)
    p.stippled([tinted, light] if tinted else [light], under)


def _layer(p, target, pic, changed, hidden, soft, before=None):
    """One layer laid, where `changed`: its lines, then its places - `before` the picture of the layer under it. -> words."""
    # (...a smear's streaks are one place, not so many lines)
    if not soft:
        changed = changed | smeared(changed)
    thin, broad = (np.zeros(changed.shape, bool), changed) if soft else lines_of(changed)
    if not soft and before is not None:
        # (...its lines as the ink its own picture draws them in: the strokes of a layer that is mostly places are lines still - a
        # moon's outline round its shading)
        ink = inked(pic, before, grown(thin if thin.sum() >= 0.5 * changed.sum() else changed, INK_REACH)) & p.face
        if thin.sum() < 0.5 * changed.sum():
            thin, broad = ink, changed
        elif ink.any():
            thin = (thin & ~grown(ink, INK_NEAR)) | ink
    elif thin.sum() < 0.5 * changed.sum():
        thin, broad = np.zeros(changed.shape, bool), changed
    # (...among lines only what is far wider than one, a bead on it)
    R = ndimage.binary_opening(broad, structure=disc(1.6 if thin.any() else 0.6))
    # (...nothing that only follows the surface's edge: a picture's own rim)
    lab, k = ndimage.label(R)
    if k:
        R &= np.concatenate([[False], ndimage.median(p.rim, lab, range(1, k + 1)) > 3.0])[lab]
    # (...nor over a line already drawn that the approved picture still shows - but up to it, where no bare skin shows between)
    p.smear = False
    if not soft and R.any():
        off = np.linalg.norm(lab_of(blur(target, 0.2)) - lab_of(p.skin), axis=-1) > MAKEUP
        turn = ndimage.gaussian_gradient_magnitude(lab_of(target)[..., 0], 0.25 * PX) * PX
        lab, k = ndimage.label(R)
        edge = R & ~ndimage.binary_erosion(R, structure=disc(0.4)) & (p.rim > 3.0)
        # (...a smear, its own edges soft: a crisp place ends at its line)
        turns_ = ndimage.median(ndimage.maximum_filter(turn, int(0.8 * PX) | 1), np.where(edge & ~grown(p.drawn, 0.8), lab, 0),
            range(1, k + 1))
        along = ndimage.mean(grown(p.drawn, 0.8), np.where(edge, lab, 0), range(1, k + 1))
        fades = np.concatenate([[False], (np.asarray(turns_) < 38.0) & (np.asarray(along) < 0.5)])[lab]
        # (...a bead's bed is no smear, however soft its picture)
        p.smear = bool(fades.sum() > 0.5 * R.sum() and np.bincount(lab[fades], minlength=1).max(initial=0) > 40 * PX ** 2)
        R |= grown(fades, 2.5) & grown(p.drawn, 2.5) & off & ~hidden
    R &= ~p.drawn
    # its lines first, what sits on them after (...as the approved picture has them, but where something later covers them: where
    # it shows less of their paint than theirs does)
    covered = hidden
    if len(p.asked) == 1:
        like = lambda q: np.linalg.norm((lab_of(blur(q, 0.12)) - lab_of(p.colors[p.asked[0]])) * WEIGHT, axis=-1)
        covered = hidden & (blur(like(target), 0.5) > blur(like(pic), 0.5) + 5.0)
    p.soft = soft
    said = p.strings(p.lines(thin, np.where(covered[..., None], pic, target), hidden))
    if R.any():
        # (...where a line or a later layer is over it, the approved picture says nothing of its shade)
        own = R & ~hidden & (ndimage.binary_opening(R, structure=disc(1.0)) | ~grown(thin, 0.5))
        p.T = np.where(own[..., None], target, graded(pic, target, own))
        sharp = lab_of(p.T)
        # (...up to a crisp edge, the shade a little inside it: what the line round it blurs into it is the line's)
        inner = ndimage.binary_erosion(R, structure=disc(0.9))
        if not soft and inner.any():
            even = blur(inner.astype(float), 0.8)
            into = blur(p.T * inner[..., None], 0.8) / np.maximum(even, 1e-3)[..., None]
            p.T = np.where((R & (even > 0.02))[..., None], into, p.T)
        said = p.areas(R, lab_of(p.T), own, sharp) + said
    return said
