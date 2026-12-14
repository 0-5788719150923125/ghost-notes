#!/usr/bin/env python3
"""pose_diff.py A B - two records of one show (tests/show/pose_record_probe.gd) held against each other: for each thing the
largest gap in meters and in degrees and when, for each feed, face and sound how many samples differ and the first; `SAME`
where nothing does. `--over=0.002,1` says only the things past that many meters or degrees (the rest counted).

Two records of what episodes are made from (tests/note/made_record_probe.gd, a line of JSON a step) are held step by step: the
steps and their order, each field, and each prompt word for word, blank lines and indentation folded.

Two records of scenes (tests/scene/scene_record_probe.gd, a line of JSON a moment) are held loosely, scene by scene, those only
one record has named and not held: the same node classes, framing, lifecycle and morphs, every setting kept, the same shaders
and parameters by name; how many nodes, meshes, faces and batched triangles, and where what is drawn ends in the frame, within
a quarter.
What each setting came out as, a parameter's value, whether it has finished, the layers and the forms it holds are said in
brackets, never held."""
import json
import math
import sys
from collections import defaultdict


def read(path):
    out = defaultdict(list)
    for line in open(path, encoding="utf-8"):
        f = line.rstrip("\n").split("\t")
        if len(f) > 3:
            out[(f[0], f[2])].append((float(f[1]), f[3:]))
    return out


def gap(a, b):
    a, b = [float(x) for x in a], [float(x) for x in b]
    chord = min(math.dist(a[3:], b[3:]), math.dist(a[3:], [-x for x in b[3:]]))
    return math.dist(a[:3], b[:3]), math.degrees(4.0 * math.asin(min(1.0, chord * 0.5)))


def steps_of(path):
    with open(path, encoding="utf-8") as f:
        rows = [json.loads(line) for line in f if line.strip()]
    return {(r["episode"], r["step"]): r for r in rows}


def words(text):
    return str(text).split()


def made(one, two):
    """Two made records: what differs, a line each, the first words that do."""
    a, b = steps_of(one), steps_of(two)
    said = 0
    for key in [*a, *(k for k in b if k not in a)]:
        name = "%s %s" % key
        if key not in a or key not in b:
            print(f"{name}: only in {one if key in a else two}")
            said += 1
            continue
        x, y = a[key], b[key]
        for field in sorted(x.keys() | y.keys()):
            p, q = x.get(field), y.get(field)
            if field in ("prompt", "system"):
                p, q = words(p), words(q)
            if p == q:
                continue
            said += 1
            if field not in ("prompt", "system"):
                print(f"{name}: {field} {json.dumps(p)[:160]} against {json.dumps(q)[:160]}")
                continue
            at = next((i for i, (m, n) in enumerate(zip(p, q)) if m != n), min(len(p), len(q)))
            print(f"{name}: {field} differs at word {at}: ...{' '.join(p[max(0, at - 6):at + 8])} / ...{' '.join(q[max(0, at - 6):at + 8])}")
    print(f"{len(a.keys() | b.keys())} steps, {said} differences" if said else f"SAME ({len(a)} steps)")
    return 1 if said else 0


def near(a, b):
    """Two counts within a quarter of the larger."""
    return abs(a - b) <= 0.25 * max(a, b)


# Half the recorded frame, 16 by 9, its short side 1: past it nothing is seen, and one point thrown far would be the bounds.
FRAME = (8.0 / 9.0, 0.5)


def shown(edges):
    """The part of bounds [left, top, right, bottom] inside the frame."""
    return [max(-half, min(half, e)) for e, half in zip(edges, FRAME * 2)]


def edges_near(a, b):
    """Two bounds as the frame shows them: each edge within a quarter of the larger one's size that way."""
    if not a or not b:
        return bool(a) == bool(b)
    a, b = shown(a), shown(b)
    across = max(a[2] - a[0], b[2] - b[0])
    down = max(a[3] - a[1], b[3] - b[1])
    return all(abs(p - q) <= 0.25 * side for p, q, side in zip(a, b, (across, down, across, down)))


def scene_gaps(x, y):
    """One moment of a scene in two records: {what differs: its words} and {what is said and not held: its words}."""
    held, told = {}, {}

    def hold(what, so, p, q):
        if not so:
            held[what] = f"{json.dumps(p)[:140]} against {json.dumps(q)[:140]}"

    def say(what, p, q):
        if p != q:
            told[what] = f"{json.dumps(p)[:100]} against {json.dumps(q)[:100]}"

    for kind in sorted(x["nodes"].keys() | y["nodes"].keys()):
        p, q = x["nodes"].get(kind, 0), y["nodes"].get(kind, 0)
        hold(f"nodes {kind}", p and q and near(p, q), p, q)
    hold("bounds", edges_near(x["bounds"], y["bounds"]), x["bounds"], y["bounds"])
    hold("meshes", near(len(x["meshes"]), len(y["meshes"])), len(x["meshes"]), len(y["meshes"]))
    p, q = (sorted(len(m) for m in r["meshes"]) for r in (x, y))
    if len(p) == len(q):
        hold("surfaces a mesh", p == q, p, q)
    p, q = (sum(s[1] for m in r["meshes"] for s in m) for r in (x, y))
    hold("mesh faces", near(p, q), p, q)
    p, q = (sorted([m["of"], sorted(m["params"])] for m in r["materials"]) for r in (x, y))
    hold("materials", [m[0] for m in p] == [m[0] for m in q], [m[0] for m in p], [m[0] for m in q])
    if [m[0] for m in p] == [m[0] for m in q]:
        for m, n in zip(p, q):
            hold(f"parameters of {m[0]}", m[1] == n[1], sorted(set(m[1]) - set(n[1])), sorted(set(n[1]) - set(m[1])))
        say("parameter values", x["materials"], y["materials"])
    say("finished", x["told"]["finished"], y["told"]["finished"])
    for k in sorted((x["told"].keys() | y["told"].keys()) - {"finished"}):
        hold(k, x["told"].get(k) == y["told"].get(k), x["told"].get(k), y["told"].get(k))
    lost = sorted(set(x["settings"]) - set(y["settings"]))
    if lost:
        held["settings"] = f"{', '.join(lost)} gone"
    say("new settings", [], sorted(set(y["settings"]) - set(x["settings"])))
    if "batch" in x and "batch" in y:
        hold("batched triangles", near(x["batch"]["tris"], y["batch"]["tris"]), x["batch"]["tris"], y["batch"]["tris"])
        hold("batch bounds", edges_near(x["batch"]["bounds"], y["batch"]["bounds"]), x["batch"]["bounds"], y["batch"]["bounds"])
    else:
        say("a batch", "batch" in x, "batch" in y)
    for k in ("chosen", "layers", "forms"):
        say(k, x[k], y[k])
    return held, told


def scenes(one, two):
    """Two scene records: a line for each thing that differs in a scene, how many of its moments, and the first."""
    a, b = ({(r["scene"], r["behavior"], r["seed"], r["t"]): r for r in map(json.loads, open(p, encoding="utf-8"))}
            for p in (one, two))
    rows = [list(dict.fromkeys(k[:2] for k in r)) for r in (a, b)]
    both = [r for r in rows[0] if r in rows[1]]
    for path, mine in ((one, rows[0]), (two, rows[1])):
        alone = [" ".join(r) for r in mine if r not in both]
        if alone:
            print(f"only in {path}, not held: {len(alone)} ({', '.join(alone[:8])}{', ...' if len(alone) > 8 else ''})")
    if not both:
        print("no scene is in both")
        return 1
    said = 0
    for row in both:
        keys = sorted(k for k in a.keys() | b.keys() if k[:2] == row)
        held, told = defaultdict(list), defaultdict(list)
        for k in keys:
            if k not in a or k not in b:
                held["moments"].append((k, f"only in {one if k in a else two}"))
                continue
            for into, got in zip((held, told), scene_gaps(a[k], b[k])):
                for what, how in got.items():
                    into[what].append((k, how))
        for what, at in held.items():
            print(f"{' '.join(row)}: {what} in {len(at)} of {len(keys)}, first at seed {at[0][0][2]}, {at[0][0][3]:g} s: {at[0][1]}")
            said += 1
        for what, at in told.items():
            print(f"  ({' '.join(row)}: {what} in {len(at)} of {len(keys)}, not held: {at[0][1]})")
    print(f"{len(both)} scenes, {said} differences" if said else f"SAME ({len(both)} scenes, loosely)")
    return 1 if said else 0


def main():
    paths = [a for a in sys.argv[1:] if not a.startswith("--")]
    with open(paths[0], encoding="utf-8") as f:
        first = f.readline()
        if first.startswith("{"):
            return (scenes if "scene" in json.loads(first) else made)(*paths[:2])
    over = next((a.split("=")[1] for a in sys.argv if a.startswith("--over=")), "0.0001,0.3").split(",")
    meters, degrees = float(over[0]), float(over[1])
    a, b = read(paths[0]), read(paths[1])
    said = 0
    for key in sorted(a.keys() | b.keys()):
        x, y = a.get(key, []), b.get(key, [])
        kind, name = key
        if len(x) != len(y):
            print(f"{kind} {name}: {len(x)} samples against {len(y)}")
            said += 1
        if kind == "P":
            far = max(((*gap(p[1], q[1]), p[0]) for p, q in zip(x, y)), key=lambda g: g[0], default=(0, 0, 0))
            turned = max(((*gap(p[1], q[1]), p[0]) for p, q in zip(x, y)), key=lambda g: g[1], default=(0, 0, 0))
            if far[0] > meters or turned[1] > degrees:
                print(f"P {name}: {far[0]:.4f} m at {far[2]:.1f} s, {turned[1]:.2f} degrees at {turned[2]:.1f} s")
                said += 1
        else:
            off = [p[0] for p, q in zip(x, y) if p[1] != q[1] or abs(p[0] - q[0]) > 0.0011]
            if off:
                print(f"{kind} {name}: {len(off)} of {len(x)} differ, first at {off[0]:.1f} s")
                said += 1
    print(f"{len(a.keys() | b.keys())} keys, {said} differ" if said else f"SAME ({len(a)} keys)")
    return 1 if said else 0


if __name__ == "__main__":
    sys.exit(main())
