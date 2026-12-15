#!/usr/bin/env python3
"""THE PAINTER AT THE TABLE, AS A HOST: an episode's approved picture painted on its bare surface with real marks, a layer at a
time (painter.py) - what goes on when read off its layers (`layer_K.png`) - and written as the show plays it (export.py): each
element's program and maps.

    run.py <spec.json>

The spec is JSON, never argv: {"out": folder, "face": face.png (the picture approved), "bare_image": face_bare.png, "at": [x, y],
"size": [w, h] (the surface's place in the bare picture, pixels), "px": its pixels a millimeter, "bare": "#rrggbb" (the surface's
own color), "paints": {name: "#rrggbb"} (the table's creams), "finishes": {name: {color, color2, kind: "glitter", "gloss" or
"powder"}} (what is laid for its shine), "stones": {name, color} (what is set on it, if the table has any), "layers": [{name, add
(its words: what it is laid in, named as the table names it), soft}], "images": [layer_1.png, ...]} - and, to paint ONE layer
again, "only": its index from 0 and "keep": the folder of the elements as they stand (its own painted again over the canvas the
layers before it leave, the rest kept). Writes into `out`: `elements.json`, `maps/`, and `done.json` ({ok, elements, minutes} or
{ok: false, error}). Progress goes to stdout, a line a step.
"""
import json
import sys
import time
import traceback
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

# (...run isolated - `python -I`, as every host is - its own folder's modules found by name all the same)
sys.path.insert(0, str(Path(__file__).resolve().parent))


def _filled(rgba):
    """Picture `rgba` (uint8) with every point not wholly covered given the color of the nearest point that is, its cover kept."""
    out = rgba.copy()
    clear = rgba[..., 3] < 250
    if clear.any() and (~clear).any():
        _, (iy, ix) = ndimage.distance_transform_edt(clear, return_indices=True)
        out[..., :3] = rgba[iy, ix, :3]
    return out


class FromSpec:
    """The surface a spec describes: its picture at the canvas's size, its face, its bare color and the table's paints."""

    def __init__(self, spec, last_rgba):
        from canvas import PX
        from color import dec, hex_rgb, oklab
        self.name = "episode"
        self.paints = {n: hex_rgb(c) for n, c in spec["paints"].items()}
        self.bare = hex_rgb(spec.get("bare", "#c89e80"))
        px = float(spec.get("px", 3.0))
        w, h = spec["size"]
        self.frame = (w / px, h / px)
        img = Image.fromarray(_filled((np.clip(last_rgba, 0, 1) * 255).astype(np.uint8)))
        self.hi = np.asarray(img).astype(float) / 255.0
        self.hi_px = px
        self.w = int(round(self.frame[0] * PX))
        self.h = int(round(self.frame[1] * PX))
        big = np.asarray(img.resize((self.w, self.h), Image.BICUBIC)).astype(float) / 255.0
        self.face = big[..., 3] > 0.5
        self.srgb = np.clip(big[..., :3], 0, 1)
        self.lab = oklab(dec(self.srgb))


def as_reference(painted_path, bare_path, at, size, skin):
    """A painted layer as the reference is made from the painted face (Skins.face_reference): cut to the surface's frame, the
    mask's own lighting divided out, clear where the bare surface is dark. -> RGBA floats."""
    p = Image.open(painted_path).convert("RGB")
    b = Image.open(bare_path).convert("RGB")
    if p.size != b.size:
        p = p.resize(b.size, Image.BILINEAR)
    p = np.asarray(p).astype(float) / 255.0
    b = np.asarray(b).astype(float) / 255.0
    lum = lambda c: 0.2126 * c[..., 0] + 0.7152 * c[..., 1] + 0.0722 * c[..., 2]
    bc = np.array([int(skin[i:i + 2], 16) / 255.0 for i in (1, 3, 5)])
    x0, y0 = (int(round(v)) for v in at)
    w, h = (int(round(v)) for v in size)
    pc, bb = p[y0:y0 + h, x0:x0 + w], b[y0:y0 + h, x0:x0 + w]
    lit = np.clip(lum(bb) / max(lum(bc), 0.05), 0.62, 1.0)[..., None]
    rgb = np.minimum(pc / lit, 1.0)
    a = (lum(bb) > 0.08).astype(float)[..., None]
    return np.concatenate([rgb, a], axis=-1)


def main():
    spec = json.loads(Path(sys.argv[1]).read_text())
    out = Path(spec["out"])
    out.mkdir(parents=True, exist_ok=True)
    done = out / "done.json"
    if done.exists():
        done.unlink()
    t0 = time.time()
    try:
        layers = spec["layers"]
        images = spec["images"]
        if len(images) != len(layers) or not layers:
            raise ValueError("%d layers but %d pictures" % (len(layers), len(images)))
        refs = [as_reference(p, spec["bare_image"], spec["at"], spec["size"], spec.get("bare", "#c89e80")) for p in images]
        ref = FromSpec(spec, as_reference(spec["face"], spec["bare_image"], spec["at"], spec["size"], spec.get("bare",
            "#c89e80")))
        pics = []
        for r in refs:
            img = Image.fromarray(_filled((np.clip(r, 0, 1) * 255).astype(np.uint8)))
            big = np.asarray(img.resize((ref.w, ref.h), Image.BICUBIC)).astype(float) / 255.0
            pics.append(np.clip(big[..., :3], 0, 1))
        from color import hex_rgb
        from painter import paint
        say = lambda s: print(s, flush=True)
        finishes = {n: dict(d, **{k: hex_rgb(d[k]) for k in ("color", "color2") if d.get(k)}) for n, d in spec.get("finishes",
            {}).items()}
        painted = lambda **more: paint(ref.srgb, ref.face, ref.bare, ref.paints, layers, pics, say, finishes=finishes,
                                       stones=spec.get("stones") or None, **more)
        from export import export
        only = spec.get("only")
        if only is not None:
            # One layer again: over the canvas the layers before it left (their maps, as kept), its
            # elements alone made and put among the rest - the others' as they were
            only = int(only)
            keep = Path(spec["keep"])
            kept = json.loads((keep / "elements.json").read_text())["elements"]
            from canvas import PX as _px
            from export import recompose, merge_layer
            under = [i for i, e in enumerate(kept) if int(e["layer"]) < only]
            canvas = recompose(kept, keep, (ref.h, ref.w), under)
            print("  layer %d of %d again, over %d elements kept; painting" % (only + 1, len(layers), len(under)), flush=True)
            p, starts, _ = painted(only=only, canvas=canvas, pots=[e["paint"] for e in kept if e["paint"]])
            fresh = out / "fresh"
            fresh_els = export(p, starts, layers, fresh, log=say, canvas=canvas,
                base_layer=0 if only == 0 else -1)
            # (export counts the layers it was handed marks for from 0: these are layer `only`'s)
            for e in fresh_els:
                e["layer"] = only
                e["layer_name"] = layers[only].get("name", "")
            els = merge_layer(kept, keep, fresh_els, fresh, only, out)
        else:
            print("  %d layers, %d paints; painting" % (len(layers), len(ref.paints)), flush=True)
            p, starts, _ = painted()
            els = export(p, starts, layers, out, log=say)
        done.write_text(json.dumps({"ok": True, "elements": len(els), "minutes": sum(e["seconds"] for e in els) / 60,
                                    "seconds_to_solve": round(time.time() - t0, 1)}))
    except Exception as e:
        traceback.print_exc()
        done.write_text(json.dumps({"ok": False, "error": "%s: %s" % (type(e).__name__, e)}))
        sys.exit(1)


if __name__ == "__main__":
    main()
