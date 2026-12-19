"""What tests/render/edges_probe.gd wrote, scored against the frames drawn with many samples a pixel.

  python3 tests/render/edges_probe.py dist/edges [WIDTHxHEIGHT]

Over the pixels that lie on an edge: `moving` and `held`, how far a frame is from the reference (RMS, of 255), and `shimmer`,
how much that error changes from one moving frame to the next. `sharp` is the frame's edge strength over the reference's: under 1
it is blurred, over 1 it is jagged or sharpened. Lower is better but for sharp, best at 1.
"""
import glob
import os
import sys

import numpy as np

d = sys.argv[1]
w, h = map(int, (sys.argv[2] if len(sys.argv) > 2 else "1920x1080").split("x"))


def read(name):
    return np.fromfile(os.path.join(d, name + ".rgb"), np.uint8).reshape(h, w, 3).astype(np.float32)


def mean(names):
    """The mean of frames as light, back as a picture."""
    return 255 * np.mean([(read(n) / 255) ** 2.2 for n in names], axis=0) ** (1 / 2.2)


def grad(a):
    g = a.mean(axis=2)
    return np.hypot(np.diff(g, axis=1, prepend=g[:, :1]), np.diff(g, axis=0, prepend=g[:1]))


def names(pattern):
    return sorted(os.path.basename(p)[:-4] for p in glob.glob(os.path.join(d, pattern + ".rgb")))


ref = {i: mean(names("ref_%02d_*" % i)) for i in (19, 20)}
on = grad(ref[20]) > 12
print("%d edge pixels of %d" % (on.sum(), on.size))
rms = lambda e: float(np.sqrt((e[on] ** 2).mean()))


def score(way, m19, m20, held):
    e = m20 - ref[20]
    print("%-14s moving %5.2f  held %5.2f  shimmer %5.2f  sharp %4.2f" % (
        way, rms(e), rms(held - ref[20]), rms(e - (m19 - ref[19])), grad(m20)[on].mean() / grad(ref[20])[on].mean()))


for way in [os.path.basename(p)[:-8] for p in sorted(glob.glob(os.path.join(d, "*_m20.rgb")))]:
    score(way, read(way + "_m19"), read(way + "_m20"), read(way + "_h15"))
if names("fuzz_*"):
    run = ["fuzz_m%02d" % i for i in range(13, 21)]
    score("fuzz mean of 4", mean(run[3:7]), mean(run[4:8]), mean(names("fuzz_h*")))
for n in (4, 8, 16):
    print("nudge x%-2d (held) %5.2f" % (n, rms(mean(names("nudge_20_*")[:n]) - ref[20])))
