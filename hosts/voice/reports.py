"""What a voice host tells the app as it works, for the inference host and the training scripts alike (hosts/voice/train/): a line
it says, prefixed with what is speaking, and how far along it is - a number written to a file the app reads, written whole (a
temporary file renamed over it) so the app never reads half a number. Standard library only: every environment imports it."""

import os


def teller(prefix: str):
    """A `say(*parts)` that prints a line beginning [prefix], flushed (the app reads the host's output as it comes)."""
    def say(*parts) -> None:
        print(prefix, *parts, flush=True)
    return say


def progress(path: str, frac: float) -> None:
    """How far along it is, 0-1, written whole to [path] ("" for none)."""
    if not path:
        return
    tmp = path + ".part"
    with open(tmp, "w") as f:
        f.write("%.4f" % max(0.0, min(1.0, frac)))
    os.replace(tmp, path)
