#!/usr/bin/env python3
"""pose_diff.py A B - two records of one show (tests/show/pose_record_probe.gd) held against each other: for each thing the
largest gap in meters and in degrees and when, for each feed, face and sound how many samples differ and the first; `SAME`
where nothing does. `--over=0.002,1` says only the things past that many meters or degrees (the rest counted)."""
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


def main():
    paths = [a for a in sys.argv[1:] if not a.startswith("--")]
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
