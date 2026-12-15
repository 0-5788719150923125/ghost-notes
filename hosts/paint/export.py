"""What the painter laid, as the show plays it: the marks cut into elements - a run of one
layer's marks with one tool in one paint, as a hand works - and each element's program and maps, on one clock, so
the tool the show moves and the paint that appears under it cannot drift apart.

The program is the show's own (src/world/skins.gd, `Skins._Prog.done()`): keys `[t, x, y, lift, press, where]`
(millimeters over the surface's frame; `where` 1 back at the pot) and strokes `{pts, t, r, load, press}` (a
press's also `side`, "face" or "corner"), at the show's own pace - the constants below are `Skins`', line for
line. The maps are what skin_paint.gdshader draws an element from (PaintLayers.render's): what each point holds
after each of its first seven marks and after its last (`built`, `built_when`, 0-1 of the element's time), when
it is first reached (`when`), what it comes to (`cover`), and its color (`tint`) - the times half floats - and
the canvas before and after the element, so the element laid over what is under it comes to exactly what the
painter's canvas did.
"""
import json
from pathlib import Path

import numpy as np

from canvas import PX
from color import enc
from tools import TOOLS

# --- Skins' pace, line for line (src/world/skins.gd)
# -------------------------------------------------------------------------------
LINE_SPEED = 7.0
SWEEP_SPEED = 14.0
BLEND_SPEED = 16.0
CRACK_SPEED = 16.0
DOWN, UP, HOVER = 0.5, 0.45, 4.0
TRAVEL, TRAVEL_LEAST = 60.0, 0.35
# A look back at the work: how long, how far the brush is lifted for it, and after how long at work (seconds) - as a place is
# done, never between two rows of one
LOOK, LOOK_LIFT, LOOK_AFTER = 1.1, 7.0, 14.0
PULL_DOWN, PULL_UP, PULL_LIFT = 0.22, 0.2, 1.2
NEAR_MM = 12.0         # the next pull begun this near: the brush hardly lifted
DAB, DAB_LIFT, DAB_MOVE = (0.16, 0.1, 0.16), 2.5, 70.0
RELOAD, RELOAD_LINE, RELOAD_SWEEP, RELOAD_DABS = 3.4, 110.0, 260.0, 16
# A load only runs out: a pull laying more than the last did (of a whole stroke's strength) by this much, with this much of the
# load gone (mm), goes back to the pot first. Less is pressure.
LOAD_HEAVIER = 0.35
LOAD_GONE = 100.0
PRESS_NARROW = 0.12
NEVER = 1000.0
DAB_MEETS = 0.18
SLOTS = 8

# A stone set (seconds): picked from its dish, carried over, pressed on (Skins.PICK, TRAVEL, PLACE)
STONE_TAKES = 6.0
# ...and how much of the disc the picture has it in it fills: the rest is the rim it sits in
STONE_FILLS = 0.9

STROKES = {"sweep": SWEEP_SPEED, "glaze": SWEEP_SPEED, "shade": SWEEP_SPEED, "lipstick": SWEEP_SPEED, "dry_brush": SWEEP_SPEED,
           "scumble": SWEEP_SPEED, "line": LINE_SPEED, "pencil": LINE_SPEED, "crack": CRACK_SPEED, "flick": CRACK_SPEED,
           "feather": BLEND_SPEED, "wet_blend": BLEND_SPEED, "smudge": BLEND_SPEED, "lift": BLEND_SPEED, "soften": BLEND_SPEED}
PRESSES = ("pat", "stipple", "dab", "dot", "spatter", "sponge_blend", "blot")
# how the show names what an element does (Skins.PAINTER_HOWS' keys)
HOW = {"line": "line", "pencil": "line", "crack": "line", "flick": "line", "dab": "dab", "dot": "dab", "pat": "sponge",
       "stipple": "sponge", "spatter": "sponge", "sponge_blend": "sponge", "feather": "blend", "wet_blend": "blend",
           "smudge": "blend",
       "lift": "blend", "soften": "blend", "blot": "dab"}


# a paint's kind -> the finish the show wears it in (Skins.FINISHES)
FINISH = {"glitter": "glitter", "gloss": "gloss"}


class Program:
    """A hand's program as `Skins._Prog` writes one: where the tool is, lifted or down, pressed how hard; back to the pot."""

    def __init__(self):
        self.t = 0.0
        self.keys = []
        self.strokes = []
        self.at = None
        self.marks = 0
        self.used_mm = 0.0
        self.used_presses = 0
        self.looked = 0.0
        self.last_strength = None    # what the last pull since the brush was loaded laid (LOAD_HEAVIER)

    def key(self, x, lift, press, where=0):
        self.keys.append([round(self.t, 4), float(x[0]), float(x[1]), float(lift), float(press), int(where)])

    def go(self, x, lift):
        if self.at is None:
            self.at = np.asarray(x, float)
            self.key(x, lift, 0.0)
            return
        d = float(np.linalg.norm(np.asarray(x) - self.at))
        if self.keys and self.keys[-1][3] < lift:
            self.t += UP
            self.key(self.at, lift, 0.0)
        self.t += max(d / TRAVEL, TRAVEL_LEAST)
        self.at = np.asarray(x, float)
        self.key(x, lift, 0.0)

    def trip_back(self):
        x = self.at if self.at is not None else np.zeros(2)
        self.t += UP
        self.key(x, HOVER * 3.0, 0.0)
        self.key(x, HOVER * 3.0, 0.0, 1)
        self.t += RELOAD
        self.key(x, HOVER * 3.0, 0.0, 1)
        self.t += 0.01
        self.key(x, HOVER * 3.0, 0.0)
        self.used_mm = 0.0
        self.used_presses = 0
        self.last_strength = None

    def stroke(self, pts, speed, r, press, reload_mm, clean, strength=None, join=False):
        """A pull along `pts` at `speed`, pressed `press` a point, laying `strength` (its paint's, 0-1; None unknown): its points'
        times. Back to the pot first when its load would have run out by then - by the way it has gone, or by laying more than the
        last pull could have left on it (LOAD_HEAVIER). `join`: a fill's next row, the hand down between them."""
        pts = np.asarray(pts, float)
        length = float(np.linalg.norm(np.diff(pts, axis=0), axis=1).sum())
        heavier = strength is not None and self.last_strength is not None and strength > self.last_strength + LOAD_HEAVIER \
            and self.used_mm > LOAD_GONE
        if not clean and self.marks > 0 and (self.used_mm + length > reload_mm or heavier):
            self.trip_back()
            join = False
        if join and self.at is not None:
            # (...round from the end of the last, the brush never off the face: the lift that ended it taken back)
            while self.keys and self.keys[-1][0] > self.down_t:
                self.keys.pop()
            self.t = self.down_t + max(float(np.linalg.norm(pts[0] - self.at)) / speed, 0.12)
            self.key(pts[0], 0.0, press[0])
        else:
            near = self.at is not None and float(np.linalg.norm(pts[0] - self.at)) < NEAR_MM
            self.go(pts[0], PULL_LIFT * 2.0 if near else HOVER)
            self.t += PULL_DOWN
            self.key(pts[0], 0.0, press[0])
        ts = [self.t]
        along = 0.0
        for k in range(1, len(pts)):
            d = float(np.linalg.norm(pts[k] - pts[k - 1]))
            u = (along + d * 0.5) / max(length, 1e-3) if not join else 0.5
            along += d
            self.t += d / (speed * ((0.55 + 0.45 * np.sin(np.pi * u)) / 0.84))
            self.key(pts[k], 0.0, press[k])
            ts.append(self.t)
        self.strokes.append({"pts": pts.tolist(), "t": [round(v, 4) for v in ts], "r": float(r), "load": [1.0] * len(pts),
                             "press": [float(v) for v in press]})
        self.at = pts[-1]
        self.used_mm += length
        self.marks += 1
        if strength is not None:
            self.last_strength = float(strength)
        self.down_t = self.t
        look = self.t - self.looked > LOOK_AFTER
        self.t += UP if look else PULL_UP
        self.key(self.at, HOVER if look else PULL_LIFT, 0.0)
        if look:
            self.looked = self.t
            self.t += LOOK
            self.key(self.at, LOOK_LIFT, 0.0)
        return ts

    def press(self, c, r, press, per_load, clean, side="face"):
        """A press at `c` by the tool's `side` ("face" or "corner"): when it comes down."""
        if not clean and self.used_presses >= per_load and self.marks > 0:
            self.trip_back()
        c = np.asarray(c, float)
        if self.at is None:
            self.key(c, DAB_LIFT, 0.0)
        else:
            self.t += max(float(np.linalg.norm(c - self.at)) / DAB_MOVE, 0.08)
            self.key(c, DAB_LIFT, 0.0)
        self.at = c
        self.t += DAB[0]
        self.key(c, 0.0, press)
        t_down = self.t
        self.strokes.append({"pts": [c.tolist()], "t": [round(t_down, 4)], "r": float(r), "load": [1.0], "press": [float(press)],
            "side": side})
        self.t += DAB[1]
        self.key(c, 0.0, press)
        self.t += DAB[2]
        self.key(c, DAB_LIFT, 0.0)
        self.used_presses += 1
        self.marks += 1
        return t_down

    def done(self):
        if not self.keys:
            self.key((0.0, 0.0), HOVER, 0.0)
        return {"keys": self.keys, "strokes": self.strokes, "stones": [], "pats": [], "mists": [], "natural": max(self.t, 0.1)}


def groups(p, starts):
    """The painter's marks cut into elements: each run of one layer's marks with one tool in one paint, in order."""
    out = []
    bounds = list(starts) + [len(p.laid)]
    for li in range(len(starts)):
        cur = None
        for idx in range(bounds[li], bounds[li + 1]):
            m = p.laid[idx][0]
            key = (li, m.tool, m.paint or "")
            if cur is None or cur["key"] != key:
                cur = {"key": key, "layer": li, "tool": m.tool, "paint": m.paint or "", "marks": []}
                out.append(cur)
            cur["marks"].append(idx)
    return out


def _press_of(hw, r):
    return np.clip((np.asarray(hw, float) / max(r, 1e-3) - PRESS_NARROW) / (1.0 - PRESS_NARROW), 0.0, 1.0)


def _pixel_times(m, sl, ts_pts, pts):
    """Each pixel of `sl`'s time along stroke `pts` (its points' times `ts_pts`): its nearest point's, along the way."""
    from marks import grid, path_field, resample
    pts = np.asarray(pts, float)
    if len(pts) < 2:
        X, _ = grid(sl)
        return np.full(X.shape, ts_pts[0])
    dense, s, k = resample(pts, 0.2)
    td = np.interp(k, np.arange(len(pts)), ts_pts)
    _, i, _ = path_field(dense, sl)
    return td[i]


def recompose(els, root, shape, order=None):
    """The elements' maps laid in `order` (all of them, as listed, by default) as the shader lays them: color over what is under
    it by coverage (pre-multiplied). -> (pre, alp): the canvas they leave - what a layer painted again alone is painted over
    (run.py)."""
    pre = np.zeros(tuple(shape) + (3,))
    alp = np.zeros(tuple(shape))
    for i in (range(len(els)) if order is None else order):
        e = els[i]
        if not e.get("maps") or e.get("clear"):
            continue
        m = e["maps"]
        w, h = m["w"], m["h"]
        x0, y0 = int(round(e["rect"][0] * PX)), int(round(e["rect"][1] * PX))
        a = np.fromfile(Path(root) / m["cover"], np.uint8).reshape(h, w) / 255.0
        c = np.fromfile(Path(root) / m["tint"], np.uint8).reshape(h, w, 3) / 255.0
        box = (slice(y0, y0 + h), slice(x0, x0 + w))
        pre[box] = c * a[..., None] + pre[box] * (1 - a[..., None])
        alp[box] = a + alp[box] * (1 - a)
    return pre, alp


def merge_layer(kept, kept_root, fresh, fresh_root, layer, out):
    """One layer painted again, put among the rest:
    `kept` the elements as they stood (their maps under `kept_root`), `fresh` the layer's new ones (under
    `fresh_root`); the kept layer's own go, the new take their place between the layers before and after it, each new one an id
    past every kept one (and its maps renamed with it), every kept one's maps copied as they were. Writes `out/elements.json`. ->
    the list."""
    import shutil
    out = Path(out)
    (out / "maps").mkdir(parents=True, exist_ok=True)
    before = [e for e in kept if int(e["layer"]) < layer]
    after = [e for e in kept if int(e["layer"]) > layer]
    for e in before + after:
        for tag, f in e.get("maps", {}).items():
            if isinstance(f, str) and (Path(kept_root) / f).resolve() != (out / f).resolve():
                shutil.copyfile(Path(kept_root) / f, out / f)
    top = max([int(str(e["id"]).split("_")[-1]) for e in kept if str(e["id"]).split("_")[-1].isdigit()] + [-1])
    renamed = []
    for k, e in enumerate(fresh):
        e = json.loads(json.dumps(e))
        name = "el_%03d" % (top + 1 + k)
        for tag, f in list(e.get("maps", {}).items()):
            if isinstance(f, str):
                nf = "maps/%s_%s.bin" % (name, tag)
                shutil.copyfile(Path(fresh_root) / f, out / nf)
                e["maps"][tag] = nf
        e["id"] = name
        renamed.append(e)
    els = before + renamed + after
    (out / "elements.json").write_text(json.dumps({"px": PX, "elements": els}))
    return els


def _coat(marks, times, natural, box, pre, alp, bare):
    """A clear coat's maps ([painter.film]): what its rows have covered after each, its color what is under it. -> (cover, color,
    times, shares) as an element's are."""
    from canvas import Canvas
    y0, x0 = box[0].start, box[1].start
    shape = (box[0].stop - y0, box[1].stop - x0)
    has, k = np.zeros(shape), np.zeros(shape, np.int32)
    st_t = np.full(shape + (SLOTS,), NEVER, np.float32)
    st_c = np.zeros(shape + (SLOTS,), np.float32)
    for m, tm in zip(marks, times):
        sl = slice(m.sl[0].start - y0, m.sl[0].stop - y0), slice(m.sl[1].start - x0, m.sl[1].stop - x0)
        film = m.rec["film"]
        on = film > 1e-3
        has[sl] += film * (1 - has[sl])
        u = (_pixel_times(m, m.sl, tm[1], tm[2]) / natural).astype(np.float32)
        for j in range(SLOTS - 1):
            sel = on & (k[sl] == j)
            st_t[sl][..., j][sel] = u[sel]
            st_c[sl][..., j][sel] = has[sl][sel]
        st_t[sl][..., SLOTS - 1][on] = u[on]
        k[sl] += on
    for j in range(1, SLOTS - 1):
        st_t[..., j] = np.where(k <= j, st_t[..., j - 1], st_t[..., j])
        st_c[..., j] = np.where(k <= j, st_c[..., j - 1], st_c[..., j])
    st_c[..., SLOTS - 1] = has
    return has, np.clip(enc(Canvas.shown_of(pre[box], alp[box], bare)), 0, 1), st_t, st_c


def _path_through(stones):
    """Stones in the order a hand sets them: each the nearest left to the last, from the topmost."""
    left = sorted(stones, key=lambda c: c[1])
    out = [left.pop(0)]
    while left:
        out.append(left.pop(min(range(len(left)), key=lambda j: np.hypot(left[j][0] - out[-1][0], left[j][1] - out[-1][1]))))
    return out


def set_stones(p, els, steps):
    """The stones the painter set ([painter.stones_in]), each layer's an element of its own after what that layer paints: `stones`
    [[x, y, half width]] (mm), no maps and no program - they are things, and the show places them by its own hand."""
    for q, (layer, name, stones, color) in enumerate(p.stones):
        at = [[round(float(x), 2), round(float(y), 2), round(float(r) * STONE_FILLS, 2)] for x, y, r in _path_through(stones)]
        lo, hi = np.min([[x - r, y - r] for x, y, r in at], axis=0), np.max([[x + r, y + r] for x, y, r in at], axis=0)
        after = max([i for i, e in enumerate(els) if e["layer"] <= layer] + [-1]) + 1
        els.insert(after, {"id": "el_%03d" % (900 + q), "layer": int(layer), "layer_name": steps[layer].get("name", ""),
            "tool": "tweezers",
                           "paint": "", "stone": name,
                               "color": "#%02x%02x%02x" % tuple(int(round(v * 255)) for v in np.clip(color, 0, 1)),
                           "how": "place", "rect": [float(lo[0]), float(lo[1]), float(hi[0] - lo[0]), float(hi[1] - lo[1])],
                           "marks": len(at), "seconds": round(STONE_TAKES * len(at), 2), "stones": at})


def export(p, starts, steps, out, log=print, canvas=None, base_layer=0):
    """THE ELEMENTS, written to `out`: `elements.json` and each one's maps (`maps/`), replaying the painter's marks on a fresh
    canvas - or on `canvas` ((pre, alp)), where only some of the layers were painted again over the ones before them
    (painter.paint)."""
    out = Path(out)
    (out / "maps").mkdir(parents=True, exist_ok=True)
    H, W = p.cv.h, p.cv.w
    pre = np.zeros((H, W, 3)) if canvas is None else np.array(canvas[0], float)
    alp = np.zeros((H, W)) if canvas is None else np.array(canvas[1], float)
    els = []
    for gi, g in enumerate(groups(p, starts)):
        marks = [p.laid[i][0] for i in g["marks"]]
        tool = g["tool"]
        r = TOOLS.get(tool, {"mm": 6.0})["mm"] * 0.5
        clean = not g["paint"]
        # (...its program, on the show's pace)
        prog = Program()
        times = []
        kinds = []
        for m in marks:
            kinds.append(m.kind)
            rec = m.rec
            if m.kind in PRESSES or "pts" not in rec:
                c = rec.get("c", m.pts[0] if len(m.pts) else (0.0, 0.0))
                rr = float(rec.get("r", r))
                per = 26 if tool == "sponge" else RELOAD_DABS
                # (...by the side it was pressed with, which the show holds it by - a face print patted flat, never tipped onto a
                # corner)
                side = "corner" if rec.get("corner") else "face"
                times.append(("press", prog.press(c, rr, float(rec.get("press", 1.0)), per, clean, side)))
            else:
                pts = np.asarray(rec["pts"], float)
                hw = rec.get("half_w", r)
                hw = np.broadcast_to(np.asarray(hw, float), (len(pts),
                    )) if np.ndim(hw) == 0 or len(np.ravel(hw)) != len(pts) else np.asarray(hw)
                speed = STROKES.get(m.kind, SWEEP_SPEED)
                reload_mm = RELOAD_LINE if speed in (LINE_SPEED, CRACK_SPEED) else RELOAD_SWEEP
                # (...as strong as the painter laid it: its paint's thickness, times what was on the brush - LOAD_HEAVIER)
                th = rec.get("th")
                strength = float(np.mean(th)) * float(rec.get("load", 1.0)) if th is not None and np.size(th) > 0 else None
                ts = prog.stroke(pts, speed, r, _press_of(hw, r), reload_mm, clean, strength, bool(rec.get("join")))
                times.append(("stroke", ts, pts))
        program = prog.done()
        natural = program["natural"]
        # (...its maps: the canvas before it and after, each point's marks counted, then laid again a mark at a time)
        y0 = min(m.sl[0].start for m in marks)
        y1 = max(m.sl[0].stop for m in marks)
        x0 = min(m.sl[1].start for m in marks)
        x1 = max(m.sl[1].stop for m in marks)
        box = (slice(y0, y1), slice(x0, x1))
        clear = all("film" in m.rec for m in marks)
        pre0, alp0 = pre[box].copy(), alp[box].copy()
        n = np.zeros((y1 - y0, x1 - x0), np.int32)
        for m in marks:
            sy, sx = slice(m.sl[0].start - y0, m.sl[0].stop - y0), slice(m.sl[1].start - x0, m.sl[1].stop - x0)
            ch = (np.abs(m.pre - pre[m.sl]).sum(-1) + np.abs(m.alp - alp[m.sl])) > 1e-3
            n[sy, sx] += ch
            pre[m.sl], alp[m.sl] = m.pre, m.alp
        pre1, alp1 = pre[box].copy(), alp[box].copy()
        pre[box], alp[box] = pre0, alp0
        d, dal = pre1 - pre0, alp1 - alp0
        dd = (d * d).sum(-1)
        st_t = np.full((y1 - y0, x1 - x0, SLOTS), NEVER, np.float32)
        st_c = np.zeros((y1 - y0, x1 - x0, SLOTS), np.float32)
        k = np.zeros((y1 - y0, x1 - x0), np.int32)
        for m, tm in zip(marks, times):
            sy, sx = slice(m.sl[0].start - y0, m.sl[0].stop - y0), slice(m.sl[1].start - x0, m.sl[1].stop - x0)
            ch = (np.abs(m.pre - pre[m.sl]).sum(-1) + np.abs(m.alp - alp[m.sl])) > 1e-3
            pre[m.sl], alp[m.sl] = m.pre, m.alp
            if ch.any():
                if tm[0] == "press":
                    tpx = np.full(ch.shape, tm[1] + DAB_MEETS)
                else:
                    tpx = _pixel_times(m, m.sl, tm[1], tm[2])
                u = (tpx / natural).astype(np.float32)
                kk = k[sy, sx]
                # (...each mark's share of the element's change is what the painter's canvas holds after it, projected onto
                # that change: shared out by how many marks touch a point, a pull's first pass over a point a second would
                # cross showed half the element's color. Where the color hardly changes, the coverage's share; where
                # neither does, the count's.)
                dj, ddj, dalj = d[sy, sx], dd[sy, sx], dal[sy, sx]
                by_color = np.clip(((pre[m.sl] - pre0[sy, sx]) * dj).sum(-1) / np.maximum(ddj, 1e-6), 0, 1)
                by_cover = np.clip((alp[m.sl] - alp0[sy, sx]) / np.maximum(dalj, 1e-6), 0, 1)
                by_count = (kk + 1) / np.maximum(n[sy, sx], 1)
                share = np.where(ddj > 1e-4, by_color, np.where(dalj > 1e-3, by_cover, by_count))
                for j in range(SLOTS - 1):
                    sel = ch & (kk == j)
                    st_t[sy, sx, j][sel] = u[sel]
                    st_c[sy, sx, j][sel] = share[sel]
                st_t[sy, sx, SLOTS - 1][ch] = u[ch]
                k[sy, sx] += ch
        # (...what it comes to, and its color: laid over what was under it, exactly the painter's canvas)
        dpre = np.abs(pre1 - pre0).max(-1)
        a_alpha = np.where(alp0 < 0.999, np.clip((alp1 - alp0) / np.maximum(1 - alp0, 1e-6), 0, 1), 0.0)
        a_color = np.clip((dpre - 0.004) / 0.03, 0, 1)
        # (...the color's own change counted only over paint all but whole: over a thin coat it would stand in for
        # the coverage, and a half laid white would come out a whole grey)
        a = np.where(alp0 < 0.95, a_alpha, np.maximum(a_alpha, a_color))
        a = np.where(n > 0, a, 0.0)
        col = np.where(a[..., None] > 1e-4, (pre1 - pre0 * (1 - a[..., None])) / np.maximum(a[..., None], 1e-4), 0.0)
        col = np.clip(col, 0, 1)
        # (...slots no mark filled are the one before; the last what it holds at the end, at its last mark)
        for j in range(1, SLOTS - 1):
            empty = k <= j
            st_t[..., j] = np.where(empty, st_t[..., j - 1], st_t[..., j])
            st_c[..., j] = np.where(empty, st_c[..., j - 1], st_c[..., j])
        st_c *= a[..., None]
        st_c[..., SLOTS - 1] = a
        if clear:
            a, col, st_t, st_c = _coat(marks, times, natural, box, pre, alp, p.cv.bare_lin)
        first = st_t[..., 0]
        when = np.stack([first, np.ones_like(first), np.full_like(first, NEVER)], -1).astype(np.float32)
        name = "el_%03d" % gi
        h, w = y1 - y0, x1 - x0
        maps = {"w": int(w), "h": int(h)}

        def put(tag, arr):
            f = "maps/%s_%s.bin" % (name, tag)
            arr.astype(arr.dtype).tofile(out / f)
            maps[tag] = f

        put("cover", (np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8))
        put("when", when.astype(np.float16))
        put("built0", (np.clip(st_c[..., :4], 0, 1) * 255 + 0.5).astype(np.uint8))
        put("built1", (np.clip(st_c[..., 4:], 0, 1) * 255 + 0.5).astype(np.uint8))
        put("built_when0", st_t[..., :4].astype(np.float16))
        put("built_when1", st_t[..., 4:].astype(np.float16))
        put("tint", (col * 255 + 0.5).astype(np.uint8))
        # (...what most of its marks are)
        hows = [HOW.get(kd, "sweep") for kd in kinds]
        how = max(dict.fromkeys(hows), key=hows.count)
        # (...the base pressed on with a sponge - `base_layer`, which of `steps` it is: none where only later layers are
        # painted again)
        if g["layer"] == base_layer:
            how = "sponge"
        color = p._color(g["paint"]) if g["paint"] else np.array([1.0, 1.0, 1.0])
        els.append({"id": name, "layer": int(g["layer"]), "layer_name": steps[g["layer"]].get("name", ""), "tool": tool,
                    "paint": g["paint"], "from": p.source.get((g["layer"], g["paint"]), ""),
                    "finish": FINISH.get(p.finishes.get(g["paint"], {}).get("kind", ""), "matte"), "clear": clear,
                        "color": "#%02x%02x%02x" % tuple(int(round(v * 255)) for v in np.clip(color, 0, 1)),
                    "how": how, "rect": [x0 / PX, y0 / PX, w / PX, h / PX], "marks": len(marks), "seconds": round(natural, 2),
                    "maps": maps, "program": program})
    set_stones(p, els, steps)
    (out / "elements.json").write_text(json.dumps({"px": PX, "elements": els}))
    log("  exported %d elements, %.1f min of painting" % (len(els), sum(e["seconds"] for e in els) / 60))
    return els
