#!/usr/bin/env bash
# named_things.sh - every script of src/ named for a made thing or a show: its class, its file or its header's first sentence has
# a noun of next/consolidation.md's section 5 (test 1), or names a format or a pipeline. Largest first, with its lines, where the
# word is (name, or header alone) and the words. Information: nothing fails on it.
#
#   scripts/named_things.sh              every script
#   scripts/named_things.sh --names      those whose class or file has the word
#   scripts/named_things.sh FOLDER...    those of these folders of src/
cd "$(dirname "$0")/.." || exit 2
exec python3 - "$@" <<'PY'
import glob, json, os, re, sys

NOUNS = {"card", "deck", "box", "phone", "handset", "tablet", "terminal", "radar", "receiver", "clock", "printer", "book", "page", "pen",
         "pad", "desk", "table", "die", "dice", "piece", "map"}
# a word of the language or the engine, not the thing: said beside it, it names nothing made
PLAIN = [r"\bbounding box(es)?\b", r"\bkey ?map\b", r"\bon the (one|same) page\b", r"\bshow clock\b"]
SHOWS = {os.path.basename(p).split(".")[0] for kind in ("formats", "pipelines") for p in glob.glob(f"data/{kind}/*.json")}
SHOWS -= {"table", "desk", "book", "page"}


def words(text):
    text = re.sub(r"([a-z0-9])([A-Z])", r"\1 \2", text)
    return [w.lower() for w in re.findall(r"[A-Za-z]+", text)]


def named(text):
    out = []
    for w in words(text):
        for form in (w, w[:-1] if w.endswith("s") else w, w[:-2] if w.endswith("xes") else w):
            if form in NOUNS or form in SHOWS:
                out.append(form)
                break
    return sorted(set(out))


args = sys.argv[1:]
only = [a for a in args if not a.startswith("--")]
rows = []
for path in sorted(glob.glob("src/**/*.gd", recursive=True)):
    folder = path.split("/")[1]
    if only and folder not in only:
        continue
    text = open(path, encoding="utf-8").read()
    cls = (re.search(r"^class_name (\w+)", text, re.M) or [None, ""])[1]
    doc = re.search(r"(?:^##.*\n)+", text, re.M)
    said = re.sub(r"\s+", " ", re.sub(r"^##", "", doc[0], flags=re.M)).strip() if doc else ""
    said = re.sub(r"^\w+ - ", "", said)
    first = re.split(r"(?<=[a-z\])])[.:](?:\s|$)", said, maxsplit=1)[0]
    bare = re.sub(r"\[[^\]]*\]|\([^)]*\)", " ", first)
    for p in PLAIN:
        bare = re.sub(p, " ", bare)
    by_name = named(cls + " " + os.path.basename(path)[:-3].replace("_", " "))
    by_header = [w for w in named(bare) if w not in by_name]
    if by_name or (by_header and "--names" not in args):
        rows.append((text.count("\n"), path[4:], by_name, by_header))
rows.sort(reverse=True)
for n, path, a, b in rows:
    print(f"{n:6}  {path:44} {'name: ' + ', '.join(a) if a else ''}{'; ' if a and b else ''}{'header: ' + ', '.join(b) if b else ''}")
print(f"{len(rows)} scripts, {sum(r[0] for r in rows)} lines; {sum(1 for r in rows if r[2])} by name", file=sys.stderr)
PY
