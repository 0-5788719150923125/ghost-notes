#!/usr/bin/env python3
"""ghost voice conversion - a take said by one voice, given another's: Kanade (a speech tokenizer whose content tokens are said
again under another speaker's embedding) and the Vocos vocoder, run in the voice_convert_venv environment
(requirements_convert.txt).

A HOST, as host.py is: newline-delimited JSON on stdin and stdout, `id` echoed, stdout the protocol alone, one request at a time.

  <- {"event": "ready", "device": "cpu"}
  -> {"id": 1, "op": "convert", "wav": "/take.wav", "out": "/converted.wav", "reference": "/reference.wav",
      "lines": [{"wav": "/recording.wav", "t0": 1.2, "t1": 4.0}]}
  <- {"id": 1, "ok": true, "wav": "/converted.wav", "sample_rate": 24000, "duration": 4.2, "seconds": 1.3}
  -> {"id": 2, "op": "cancel", "ids": [3]}      a request still in line is never made, and answers `cancelled`
  -> {"op": "shutdown"}

`reference` is a file: where it is missing it is made first from `lines`, the actor's bank (`choose`), and kept there.

FROM THE COMMAND LINE, one take:

  <voice_convert_venv python> convert.py --models <ghost's models folder> --wav in.wav --out out.wav
      (--reference ref.wav | --bank actor.json --streams <ghost's streams folder> --reference ref.wav) [--gpu]

THE LENGTH IS THE TAKE'S, TO THE SAMPLE, and every word stays where it was: the take is made whole frames long before and cut
after (`whole_frames`). The level is the take's too, and where the take is silent so is what comes out (`held_quiet`): a vocoder
breathes in a rest.

THE PITCH IS THE ACTOR'S. The model leans a deep voice back to a common one, whatever pitch it is given, so a take that comes out
off its reference (`apart`) is made again from the take played that much quicker or slower, and played back at its own length.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import sys
import threading
import time
import traceback
import wave
from collections import deque
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import measure  # noqa: E402

RATE = 24000
FRAME = 256            # samples a frame of the model's mel holds
LONGEST = 10.0         # the longest piece converted at once (seconds): the positions of the model's mel end at 1024 frames
JOIN = 0.03            # two pieces are crossed over this long, at the quietest place near the cut (seconds)
# The reference: lines this long, up to this much of them in all (seconds), this far apart.
LINE_LEAST, LINE_MOST = 1.6, 12.0
REF_LEAST, REF_MOST = 9.0, 14.0
REF_GAP = 0.12
WEIGHED = 90           # how many of a bank's cleaner half have their pitch weighed, spread evenly over it
VOICED_LEAST = 0.2     # a line voiced for this share of it has a pitch to weigh
CLEAN_ENOUGH = 45.0    # a rest this far under the voice is clean (dB): a cut to nothing is no cleaner than a quiet room
STEP = 0.01
# A voice's pitch (`pitch_of`): looked for between these (Hz), in frames this long (seconds) at least this alike a period on.
PITCH_LEAST, PITCH_MOST = 42.0, 400.0
PITCH_FRAME = 0.06
PITCH_ALIKE = 0.4
NEAR_ENOUGH = 0.04     # a take this near its reference's pitch is left as it came
MOVED_MOST = 1.28      # the furthest one is moved; past APART_MOST of it the two were measured an octave apart, and it is left
APART_MOST = 1.6
REST_UNDER, REST_OVER = 34.0, 8.0  # a rest in the take: this far under its loudest (dB), wholly one this much further
REST_NEAR = 5                      # ...with nothing louder this many steps either side


# --- sound in and out ---------------------------------------------------------------------------


def read(path: str, t0: float = 0.0, t1: float | None = None):
    """A WAV's sound from t0 to t1 seconds: (mono float32, its rate)."""
    import numpy as np

    with wave.open(str(path)) as w:
        sr, ch, width = w.getframerate(), w.getnchannels(), w.getsampwidth()
        if width != 2:
            raise ValueError("%s is not a 16-bit WAV" % path)
        a = min(max(int(t0 * sr), 0), w.getnframes())
        b = w.getnframes() if t1 is None else min(max(int(t1 * sr), a), w.getnframes())
        w.setpos(a)
        raw = w.readframes(b - a)
    return (np.frombuffer(raw, "<i2").astype(np.float32) / 32768.0).reshape(-1, ch).mean(axis=1), sr


def write(path: str, y, sr: int = RATE) -> None:
    import numpy as np

    pcm = (np.clip(y, -1.0, 1.0) * 32767.0).astype("<i2")
    Path(path).parent.mkdir(parents=True, exist_ok=True)
    tmp = "%s.%d.part" % (path, os.getpid())
    with wave.open(tmp, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(sr)
        w.writeframes(pcm.tobytes())
    os.replace(tmp, path)


def at_rate(y, sr: int, to: int = RATE):
    if sr == to:
        return y
    import torch
    import torchaudio

    return torchaudio.functional.resample(torch.from_numpy(y), sr, to, lowpass_filter_width=32).numpy()


def loudness(y, sr: int):
    """dB of each STEP of y."""
    import numpy as np

    hop = int(STEP * sr)
    n = max(1, y.size // hop)
    f = np.pad(y, (0, max(0, n * hop - y.size)))[:n * hop].reshape(n, hop)
    return 10.0 * np.log10(np.mean(f * f, axis=1) + 1e-12)


def pitch_of(y, sr: int) -> float:
    """The middle pitch of a voice (Hz), a deep one in fry too; 0 where none is heard."""
    import numpy as np

    y = at_rate(np.asarray(y, dtype=np.float32), sr, 8000).astype(np.float64)
    win, lo, hi = int(PITCH_FRAME * 8000), int(8000 / PITCH_MOST), int(8000 / PITCH_LEAST)
    count = (y.size - win) // (win // 2)
    if count < 1:
        return 0.0
    f = y[np.arange(win)[None, :] + (win // 2) * np.arange(count)[:, None]]
    level = np.sqrt(np.mean(f * f, axis=1))
    f = (f - f.mean(axis=1, keepdims=True))[level > max(0.2 * float(level.max()), 1e-5)]
    spec = np.abs(np.fft.rfft(f, 2 * win)) ** 2
    spec[:, np.fft.rfftfreq(2 * win, 1.0 / 8000) > 600.0] = 0.0
    r = np.fft.irfft(spec)[:, :hi + 2]
    # (each lag weighed by how much of the frame it is heard over, so a long period is not the quieter for being long)
    r = r / np.maximum(r[:, :1], 1e-12) / (1.0 - np.arange(hi + 2) / win)
    out = []
    for x in r:
        best = float(x[lo:hi + 1].max())
        if best < PITCH_ALIKE:
            continue
        for k in range(lo, hi + 1):
            if x[k] >= 0.88 * best and x[k] >= x[k - 1] and x[k] >= x[k + 1]:
                out.append(8000.0 / k)
                break
    return float(np.median(out)) if len(out) >= 3 else 0.0


def apart(made: float, real: float) -> float:
    """What a take of pitch `made` is moved by to be at `real`: 1 where it is near enough, or one of them was not heard."""
    if made <= 0.0 or real <= 0.0:
        return 1.0
    by = real / made
    if abs(by - 1.0) < NEAR_ENOUGH or not 1.0 / APART_MOST < by < APART_MOST:
        return 1.0
    return min(max(by, 1.0 / MOVED_MOST), MOVED_MOST)


# --- the reference ------------------------------------------------------------------------------


def clean(y, sr: int) -> dict:
    """How clean a line is: `under`, how far its quietest tenth is under its voice (dB), and `level`; {} where it clips."""
    import numpy as np

    lv = loudness(y, sr)
    if lv.size < 20 or float(np.mean(np.abs(y) > 0.985)) > 0.0002:
        return {}
    voice = float(np.percentile(lv, 85))
    return {"under": min(voice - float(np.percentile(lv, 8)), CLEAN_ENOUGH), "level": voice}


def picked(weighed: list) -> list:
    """Which of `weighed` ([{seconds, under, level, pitch, voiced}]) are the reference, as indices in the bank's order: lines
    clean beside the bank's own and said as most of it is - as voiced (one who whispers is heard whispering), near its usual
    pitch and level, never a character put on, a shout or an aside - the best first until REF_LEAST seconds stand, never past
    REF_MOST."""
    import numpy as np

    can = [i for i, w in enumerate(weighed) if w]
    if not can:
        return []
    share = {i: weighed[i]["voiced"] / max(weighed[i]["seconds"], 0.1) for i in can}
    usual = float(np.median(list(share.values())))
    pitches = [weighed[i]["pitch"] for i in can if share[i] >= VOICED_LEAST and weighed[i].get("pitch") is not None]
    mid = float(np.median(pitches)) if pitches else 0.0
    level = float(np.median([weighed[i]["level"] for i in can]))

    def cost(i: int) -> float:
        w = weighed[i]
        # (a whisper's pitch is noise: it is weighed only of a line with a voice in it)
        pitch = abs(w["pitch"] - mid) * 0.8 if share[i] >= VOICED_LEAST and w.get("pitch") is not None else 0.0
        return pitch + abs(share[i] - usual) * 8.0 + abs(w["level"] - level) / 5.0 - w["under"] / 12.0

    out, total = [], 0.0
    for i in sorted(can, key=cost):
        if total >= REF_LEAST:
            break
        if total + weighed[i]["seconds"] > REF_MOST:
            continue
        out.append(i)
        total += weighed[i]["seconds"]
    return sorted(out) if out else [min(can, key=cost)]


def choose(lines: list):
    """The reference cut from a bank's `lines` ([{wav, t0, t1}]): (its sound at RATE, the lines it is)."""
    import numpy as np

    held = []
    for l in lines:
        secs = float(l["t1"]) - float(l["t0"])
        if LINE_LEAST <= secs <= LINE_MOST and os.path.exists(l["wav"]):
            held.append(l)
    if not held:
        held = [l for l in lines if os.path.exists(l["wav"])]
    if not held:
        raise ValueError("no recording of this actor is kept here")
    first = []
    for l in held:
        y, sr = read(l["wav"], float(l["t0"]), float(l["t1"]))
        first.append(clean(y, sr))
    half = float(np.median([f["under"] for f in first if f])) if any(first) else 0.0
    order = [i for i in range(len(held)) if first[i] and first[i]["under"] >= half]
    order = order[::max(1, -(-len(order) // WEIGHED))]
    weighed: list = [{} for _ in held]
    for i in order:
        y, sr = read(held[i]["wav"], float(held[i]["t0"]), float(held[i]["t1"]))
        f0, _ = measure.track(at_rate(y, sr, 16000).astype(np.float64), 16000)
        f0 = f0[~np.isnan(f0)]
        weighed[i] = {**first[i], "seconds": y.size / float(sr), "voiced": f0.size * measure.HOP,
            "pitch": float(np.median(12.0 * np.log2(f0 / 100.0))) if f0.size >= 3 else None}
    took = picked(weighed) or [max(range(len(held)), key=lambda i: float(held[i]["t1"]) - float(held[i]["t0"]))]
    gap = np.zeros(int(REF_GAP * RATE), dtype=np.float32)
    parts = []
    for i in took:
        y, sr = read(held[i]["wav"], float(held[i]["t0"]), float(held[i]["t1"]))
        y = at_rate(y, sr)[:int(REF_MOST * RATE)].copy()
        f = min(240, y.size // 2)
        y[:f] *= np.linspace(0.0, 1.0, f, dtype=np.float32)
        y[-f:] *= np.linspace(1.0, 0.0, f, dtype=np.float32)
        parts += [y, gap]
    return np.concatenate(parts[:-1]), [{**held[i], **weighed[i]} for i in took]


# --- the take, kept as it was -------------------------------------------------------------------


def whole_frames(n: int) -> int:
    """n samples made whole frames of the model's mel."""
    return -(-n // FRAME) * FRAME


def pieces(y, sr: int = RATE, longest: float = LONGEST) -> list:
    """Where y is cut to be converted, [(a, b)] in samples, each no longer than `longest` seconds: at the quietest STEP of the
    last third of each piece, a piece crossed JOIN into the next."""
    import numpy as np

    out, a, most, over = [], 0, int(longest * sr), int(JOIN * sr)
    hop = int(STEP * sr)
    while y.size - a > most:
        lv = loudness(y[a:a + most - over], sr)
        k = lv.size * 2 // 3
        cut = a + (k + int(np.argmin(lv[k:]))) * hop
        out.append((a, cut + over))
        a = cut
    out.append((a, y.size))
    return out


def joined(parts: list, spans: list, n: int):
    """The converted `parts` of `spans` laid back end to end, n samples in all."""
    import numpy as np

    out = np.zeros(n, dtype=np.float32)
    for i, (p, (a, b)) in enumerate(zip(parts, spans)):
        p = p[:b - a].copy()
        if i > 0:
            k = min(spans[i - 1][1] - a, p.size)
            p[:k] *= np.linspace(0.0, 1.0, k, dtype=np.float32)
        if i + 1 < len(spans):
            k = min(b - spans[i + 1][0], p.size)
            p[-k:] *= np.linspace(1.0, 0.0, k, dtype=np.float32)
        out[a:a + p.size] += p
    return out


def held_quiet(y, took, sr: int = RATE):
    """`y` at the level of the take it was made from, and in its rests no louder than the take is there: a vocoder fills a rest
    with breath, and a rest of nothing is left nothing."""
    import numpy as np

    lt, ly = loudness(took, sr), loudness(y, sr)
    n = min(lt.size, ly.size)
    lt, ly = lt[:n], ly[:n]
    top = float(lt.max())
    said = lt > top - 30.0
    if top < -90.0:
        return y * 0.0
    db = 10.0 * np.log10(np.mean(10.0 ** (lt[said] / 10.0))) - 10.0 * np.log10(np.mean(10.0 ** (ly[said] / 10.0)))

    def near(v):
        # (the loudest within REST_NEAR steps, so no word's end is taken for a rest)
        return np.max(np.stack([np.roll(np.pad(v, REST_NEAR, constant_values=-120.0), k)[REST_NEAR:-REST_NEAR]
            for k in range(-REST_NEAR, REST_NEAR + 1)]), axis=0)

    rest = np.clip((top - REST_UNDER - near(lt)) / REST_OVER, 0.0, 1.0)
    down = rest * np.clip(near(lt) - (near(ly) + db), -90.0, 0.0)
    gain = np.interp((np.arange(y.size) / sr / STEP) - 0.5, np.arange(n), down)
    out = y * (10.0 ** ((gain + db) / 20.0)).astype(np.float32)
    peak = float(np.abs(out).max())
    return out * (0.97 / peak) if peak > 0.97 else out


# --- the model ----------------------------------------------------------------------------------


class Kanade:
    """The model warm on its device, and the last reference heard as the embedding it is."""

    def __init__(self, models: str, gpu: bool = False):
        root = Path(models) / "kanade"
        os.environ["TORCH_HOME"] = str(root / "torch")
        sys.path.insert(0, str(root / "source"))
        import torch
        from kanade_tokenizer.model import KanadeModel
        from vocos.heads import ISTFTHead
        from vocos.models import VocosBackbone

        # (half the machine: the show is drawn on the rest)
        torch.set_num_threads(max(1, (os.cpu_count() or 2) // 2))
        self.torch = torch
        self.why = ""
        self.device = "cuda" if gpu and torch.cuda.is_available() else "cpu"
        if gpu and self.device == "cpu":
            self.why = "PyTorch finds no graphics card it can use"
        self.model = self._built(KanadeModel, root).eval().to(self.device)
        # Vocos as its 24 kHz weights were trained, built from its parts: its package asks for one ghost cannot install
        self.vocoder = torch.nn.ModuleDict({"backbone": VocosBackbone(input_channels=100, dim=512, intermediate_dim=1536,
            num_layers=8), "head": ISTFTHead(dim=512, n_fft=1024, hop_length=FRAME, padding="center")})
        weights = torch.load(root / "vocos.bin", map_location="cpu", weights_only=True)
        self.vocoder.load_state_dict({k: v for k, v in weights.items() if not k.startswith("feature_extractor.")})
        self.vocoder = self.vocoder.eval().to(self.device)
        self._heard: dict = {}

    @staticmethod
    def _built(kind, root: Path):
        """The model as its settings describe it, with its weights: Kanade's own way asks jsonargparse for a method it has
        dropped."""
        import jsonargparse
        from safetensors.torch import load_file

        parser = jsonargparse.ArgumentParser(exit_on_error=False)
        parser.add_argument("--model", type=kind)
        model = parser.instantiate(parser.parse_path(str(root / "config.yaml"))).model
        model.load_state_dict(load_file(str(root / "model.safetensors"), device="cpu"), strict=False)
        return model

    def _tensor(self, y):
        import numpy as np

        return self.torch.from_numpy(np.ascontiguousarray(y / (np.abs(y).max() + 1e-8), dtype=np.float32)).to(self.device)

    def heard(self, reference: str):
        """The embedding of who speaks in the file `reference`."""
        key = (reference, os.path.getmtime(reference), os.path.getsize(reference))
        if self._heard.get("key") != key:
            y, sr = read(reference)
            y = at_rate(y, sr)[:int(REF_MOST * RATE)]
            got = self.model.encode(self._tensor(y), return_content=False).global_embedding
            self._heard = {"key": key, "is": got, "pitch": pitch_of(y, RATE)}
        return self._heard["is"]

    def convert(self, y, reference: str):
        """The sound y (mono, at RATE) said by who speaks in `reference`, at their pitch: as many samples as it came with."""
        import numpy as np

        who = self.heard(reference)
        made = self._said(y, who)
        by = apart(pitch_of(made, RATE), self._heard["pitch"])
        if by != 1.0:
            # (the take at `to` samples a second is that much quicker or slower at RATE, and what is made of it is played back so;
            # to a hundredth, which two rates resample between in short steps)
            to = round(by * 100) * RATE // 100
            made = at_rate(self._said(at_rate(y, RATE, to), who), to, RATE)
            made = np.pad(made, (0, max(0, y.size - made.size)))[:y.size]
        return held_quiet(made, y)

    def _said(self, y, who):
        """y made again in the voice `who` embeds."""
        import numpy as np

        n = y.size
        spans = pieces(y)
        made = []
        for a, b in spans:
            y1 = np.pad(y[a:b], (0, whole_frames(b - a) - (b - a)))
            src = self._tensor(y1)
            said = self.model.encode(src, return_global=False)
            mel = self.model.decode(content_embedding=said.content_embedding, global_embedding=who, target_audio_length=y1.size)
            with self.torch.inference_mode():
                wav = self.vocoder["head"](self.vocoder["backbone"](mel.float().unsqueeze(0)))
            made.append(np.pad(wav.squeeze().float().cpu().numpy(), (0, FRAME))[:y1.size])
        return joined(made, spans, n)


def do(model: Kanade, req: dict) -> dict:
    import numpy as np

    t0 = time.monotonic()
    ref = str(req["reference"])
    out: dict = {}
    if not os.path.exists(ref):
        y, took = choose(req.get("lines", []))
        write(ref, y)
        out["took"] = took
    y, sr = read(req["wav"])
    if y.size == 0:
        raise ValueError("the take is empty")
    got = at_rate(model.convert(at_rate(y, sr), ref), RATE, sr)
    got = np.pad(got, (0, max(0, y.size - got.size)))[:y.size]
    write(req["out"], got, sr)
    return {**out, "wav": str(req["out"]), "sample_rate": sr, "duration": y.size / sr, "seconds": time.monotonic() - t0}


# --- the host -----------------------------------------------------------------------------------


class Host:
    """Requests read on a thread of their own into a line, so a cancel reaches those still waiting (as host.py's do)."""

    def __init__(self, models: str, gpu: bool):
        self.out = os.fdopen(os.dup(1), "w", buffering=1, encoding="utf-8")
        os.dup2(2, 1)
        sys.stdout = sys.stderr
        self.models, self.gpu = models, gpu
        self.line: deque = deque()
        self.there = threading.Condition()
        self.done = False
        self.writing = threading.Lock()

    def say(self, msg: dict) -> None:
        with self.writing:
            self.out.write(json.dumps(msg) + "\n")
            self.out.flush()

    def listen(self) -> None:
        for raw in sys.stdin:
            try:
                req = json.loads(raw)
            except ValueError:
                continue
            if req.get("op") == "cancel":
                ids = set(req.get("ids", []))
                with self.there:
                    gone = [r for r in self.line if r.get("id") in ids]
                    self.line = deque(r for r in self.line if r.get("id") not in ids)
                for r in gone:
                    self.say({"id": r.get("id"), "ok": False, "cancelled": True})
                continue
            if req.get("op") == "shutdown":
                break
            with self.there:
                self.line.append(req)
                self.there.notify()
        with self.there:
            self.done = True
            self.line.clear()
            self.there.notify()

    def run(self) -> int:
        threading.Thread(target=self.listen, daemon=True).start()
        model = Kanade(self.models, self.gpu)
        self.say({"event": "ready", "device": "gpu" if model.device == "cuda" else "cpu", "device_why": model.why})
        while True:
            with self.there:
                while not self.line and not self.done:
                    self.there.wait()
                if self.done:
                    return 0
                req = self.line.popleft()
            try:
                self.say({"id": req.get("id"), "ok": True, **do(model, req)})
            except Exception as e:  # noqa: BLE001 - one bad take never ends the host
                traceback.print_exc()
                self.say({"id": req.get("id"), "ok": False, "error": str(e) or type(e).__name__})


def bank_lines(bank: str, streams: str) -> list:
    """A bank file's lines (SampleBank), each with the recording it is in as ghost keeps it (MediaFeed.key_of)."""
    out = []
    for address, s in json.loads(Path(bank).read_text()).get("sources", {}).items():
        wav = str(Path(streams) / (hashlib.sha256(address.strip().encode()).hexdigest()[:16] + ".wav"))
        out += [{"wav": wav, "t0": l["t0"], "t1": l["t1"], "text": l.get("text", "")} for l in s.get("lines", [])]
    return out


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--models", required=True)
    ap.add_argument("--gpu", action="store_true")
    ap.add_argument("--check", action="store_true", help="the model made and a moment converted, and nothing written")
    ap.add_argument("--wav")
    ap.add_argument("--out")
    ap.add_argument("--reference")
    ap.add_argument("--bank")
    ap.add_argument("--streams")
    a = ap.parse_args()
    if a.check:
        import numpy as np

        model = Kanade(a.models)
        y = (0.3 * np.sin(2 * np.pi * 150.0 * np.arange(RATE) / RATE)).astype(np.float32)
        return 0 if model._said(y, model.model.encode(model._tensor(y),
            return_content=False).global_embedding).size == y.size else 1
    if not a.wav:
        return Host(a.models, a.gpu).run()
    req = {"wav": a.wav, "out": a.out, "reference": a.reference, "lines": bank_lines(a.bank, a.streams) if a.bank else []}
    print(json.dumps(do(Kanade(a.models, a.gpu), req), indent=1))
    return 0


if __name__ == "__main__":
    import logging
    import warnings

    warnings.filterwarnings("ignore")
    logging.disable(logging.WARNING)
    raise SystemExit(main())
