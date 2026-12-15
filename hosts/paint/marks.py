"""A mark, and what one is worked out with: the canvas's new paint over the box it touched (`pre`, `alp`), not yet laid, and what
the show needs to play it again (`Mark`); noise with no grid in it (`vnoise`, `fbm`); where a mark reaches (`box`, `grid`); a path
a point every so far, and how far along it and off it each place lies (`resample`, `along`, `path_field`); and a brush's pull, its
belly thinner toward its edges, its tail narrowing (`brush_stroke`).

Millimeters throughout; the canvas is canvas.PX pixels a millimeter.
"""
from dataclasses import dataclass, field

import numpy as np
from scipy.spatial import cKDTree

from canvas import PX, Canvas


@dataclass
class Mark:
    kind: str                      # the behavior: how it is worked (export.STROKES, PRESSES)
    tool: str
    sl: tuple                      # the box it touched (rows, columns)
    pre: np.ndarray                # the canvas's paint there after it
    alp: np.ndarray
    pts: np.ndarray                # its path (millimeters), a point for a press
    length: float = 0.0            # how far the tool moved on the surface
    presses: int = 0               # how many times it came down
    paint: str = ""                # what it carried ("" a clean tool)
    rec: dict = field(default_factory=dict)


# --- noise: value noise, each octave turned from the last, no grid in it
# ---------------------------------------------------------

def _hash(ix, iy, seed):
    h = (ix.astype(np.uint64) * np.uint64(374761393) + iy.astype(np.uint64) * np.uint64(668265263)
         + np.uint64(seed & 0xffffffff) * np.uint64(2246822519)) & np.uint64(0xffffffff)
    h = ((h ^ (h >> np.uint64(13))) * np.uint64(1274126177)) & np.uint64(0xffffffff)
    return ((h ^ (h >> np.uint64(16))) & np.uint64(0xffffff)).astype(np.float64) / 16777216.0


def vnoise(x, y, seed=0):
    ix = np.floor(x).astype(np.int64)
    iy = np.floor(y).astype(np.int64)
    fx = x - ix
    fy = y - iy
    ux = fx * fx * (3 - 2 * fx)
    uy = fy * fy * (3 - 2 * fy)
    ix = ix + (1 << 20)
    iy = iy + (1 << 20)
    a = _hash(ix, iy, seed)
    b = _hash(ix + 1, iy, seed)
    c = _hash(ix, iy + 1, seed)
    d = _hash(ix + 1, iy + 1, seed)
    return (a + (b - a) * ux) + ((c + (d - c) * ux) - (a + (b - a) * ux)) * uy


def fbm(x, y, seed=0, octaves=4):
    s = 0.0
    w = 0.5
    for o in range(octaves):
        s = s + w * vnoise(x, y, seed + o * 101)
        x, y = 0.8 * x - 0.6 * y + 3.1, 0.6 * x + 0.8 * y + 1.7
        x, y = x * 2.03, y * 2.03
        w *= 0.5
    return s / (1 - 0.5 ** octaves)


def smoothstep(a, b, x):
    t = np.clip((x - a) / np.where(np.abs(b - a) < 1e-9, 1e-9, b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)


# --- where a mark reaches
# -----------------------------------------------------------------------------------------------------------

def box(pts, reach, h, w):
    """The canvas box (row and column slices) round points `pts` (mm) out to `reach` (mm); None off the canvas."""
    lo = (pts.min(axis=0) - reach) * PX
    hi = (pts.max(axis=0) + reach) * PX
    x0, y0 = max(int(np.floor(lo[0])), 0), max(int(np.floor(lo[1])), 0)
    x1, y1 = min(int(np.ceil(hi[0])) + 1, w), min(int(np.ceil(hi[1])) + 1, h)
    if x1 <= x0 or y1 <= y0:
        return None
    return (slice(y0, y1), slice(x0, x1))


def grid(sl):
    """The millimeter positions of the pixel centers in box `sl`: X, Y (h, w)."""
    ys = (np.arange(sl[0].start, sl[0].stop) + 0.5) / PX
    xs = (np.arange(sl[1].start, sl[1].stop) + 0.5) / PX
    return np.meshgrid(xs, ys)


def resample(pts, ds):
    """Path `pts` (N, 2) as points `ds` apart: (M, 2), how far along each is (M,), and the share of the way each came from
    (M,)."""
    pts = np.asarray(pts, dtype=float)
    if len(pts) < 2:
        return pts.copy(), np.zeros(1), np.zeros(1)
    seg = np.linalg.norm(np.diff(pts, axis=0), axis=1)
    s = np.concatenate([[0.0], np.cumsum(seg)])
    total = s[-1]
    if total < 1e-6:
        return pts[:1].copy(), np.zeros(1), np.zeros(1)
    n = max(int(np.ceil(total / ds)), 1)
    sn = np.linspace(0.0, total, n + 1)
    x = np.interp(sn, s, pts[:, 0])
    y = np.interp(sn, s, pts[:, 1])
    k = np.interp(sn, s, np.arange(len(pts), dtype=float))
    return np.stack([x, y], axis=1), sn, k


def along(values, k):
    """Per-point `values` (N,) at fractional point indices `k`."""
    values = np.asarray(values, dtype=float)
    if values.ndim == 0 or len(values) == 1:
        return np.full(len(k), float(np.ravel(values)[0]))
    return np.interp(k, np.arange(len(values)), values)


def path_field(dense, sl):
    """For each pixel of box `sl`: its distance to path `dense` (mm), the nearest point's index, and which side it lies on (+1
    left)."""
    X, Y = grid(sl)
    q = np.stack([X.ravel(), Y.ravel()], axis=1)
    if len(dense) == 1:
        d = np.linalg.norm(q - dense[0], axis=1)
        return d.reshape(X.shape), np.zeros(X.shape, dtype=int), np.ones(X.shape)
    d, i = cKDTree(dense).query(q)
    tang = np.gradient(dense, axis=0)
    tang /= np.maximum(np.linalg.norm(tang, axis=1, keepdims=True), 1e-9)
    rel = q - dense[i]
    side = np.sign(tang[i, 0] * rel[:, 1] - tang[i, 1] * rel[:, 0])
    return d.reshape(X.shape), i.reshape(X.shape), side.reshape(X.shape)


# --- laying broad color
# -------------------------------------------------------------------------------------------------------------


BELLY = 0.5          # the outer share of a brush's half width its paint thins out over
TAIL = 0.25          # the last share of a pull that narrows and pales
TAIL_NARROW = 0.75
TAIL_LEFT = 0.55
DRY_LEAST = 0.55     # what a pull all but run dry still lays
LOAD_MM = 260.0      # a brush's load lasts about this far along its pulls (mm)


def brush_stroke(cv, pts, half_w, color, paint, th=1.0, load=1.0, kind="sweep", tool="round", edge=0.25, belly=BELLY,
                 streak=(0.12, 0.9, 0.8), streak_across=0.3, streak_along=6.0, tail=TAIL, load_mm=LOAD_MM, color2=None, seed=0,
                 coverage=None):
    """A BRUSH PULLED along `pts`, `half_w` wide at each point (pressure made width): thickest along its middle, thinning to its
    edges (`belly`); narrowing and paling over its `tail`; its load falling along it (`load_mm`), the bristles' streaks opening as
    it runs dry; `th` how thick the paint is (a glaze thin). `color2`: loaded with two paints, one on each side (double loading) -
    the color runs from one to the other across it. `coverage`: a dry brush's - only that share of the surface catches it."""
    pts = np.asarray(pts, dtype=float)
    hw = np.broadcast_to(np.asarray(half_w, dtype=float), (len(pts),))
    ds = max(min(float(hw.min()) * 0.25, 0.25), 0.05)
    dense, s, k = resample(pts, ds)
    w_d = along(hw, k)
    # (...as thick as `th` says at each point, where it is given one a point: a touch of a dark paint laid heavier where the
    # picture is darker, fading out where it is not)
    th_d = along(th, k) if np.ndim(th) > 0 else None
    total = max(s[-1], 1e-6)
    u = s / total
    tl = smoothstep(1 - tail, 1.0, u) if tail > 0 else np.zeros_like(u)
    w_d = w_d * (1 - (1 - TAIL_NARROW) * tl)
    ld = load * np.exp(-s / load_mm)
    reach = float(w_d.max()) + edge
    sl = box(dense, reach, cv.h, cv.w)
    if sl is None:
        return None
    d, i, side = path_field(dense, sl)
    w = w_d[i]
    core = w * (1 - belly)
    a = 1 - smoothstep(core - edge * 0.5, w + edge * 0.5, d) if belly > 0 else np.clip((w - d) / edge + 0.5, 0, 1)
    lp = ld[i]
    dry = np.clip(1 - lp, 0, 1)
    X, Y = grid(sl)
    # (...its bristles: streaks along the way it is pulled - across it by the side it lies on and how far out, along it by how
    # far)
    across = side * d / streak_across
    n = vnoise(across + seed * 0.13, s[i] / streak_along + seed * 0.71, seed)
    amount = np.clip(streak[0] + dry * streak[1], 0, streak[2])
    a = a * (1 - amount + amount * smoothstep(0.25, 0.65, n)) * (1 - (1 - TAIL_LEFT) * tl[i]) * (DRY_LEAST + (1 - DRY_LEAST) * lp)
    if coverage is not None:
        # (...A DRY BRUSH: only the surface's high points and the bristles' paths catch it - fewer as it runs out)
        tooth = 0.5 * fbm(X / 0.25 + seed, Y / 0.25, seed + 3) + 0.5 * vnoise(across * 1.5 + seed, s[i] / (streak_along * 2),
            seed + 5)
        cv_ = np.clip(coverage * lp, 0.05, 1.0)
        a = a * smoothstep(1 - cv_ - 0.08, 1 - cv_ + 0.08, tooth)
    a = np.clip(a * (th_d[i] if th_d is not None else th), 0, 1)
    if color2 is not None:
        t = smoothstep(-1.0, 1.0, side * d / np.maximum(w, 1e-6))[..., None]
        col = np.asarray(color) * (1 - t) + np.asarray(color2) * t
    else:
        col = np.asarray(color)
    pre, alp = Canvas.over(cv.pre[sl], cv.alp[sl], a, col)
    return Mark(kind, tool, sl, pre, alp, pts, float(total), 1, paint, {"pts": pts.tolist(), "half_w": hw.tolist(),
                "th": np.asarray(th).tolist(), "load": load})
