"""What a setting is, by inheritance: `data/types.json` read as `src/core/types.gd` reads it. A row names a type and writes only
what is its own; `resolve` gives it every inherited key it leaves out, its `range` read as `min` and `max`, and `type` its
type's own name (an alias followed). The checks and pages read rows through it, so a row that leaves a value to its type is
read as the app reads it."""

from __future__ import annotations

import json
from functools import lru_cache
from typing import Any, Dict

from autodoc.base import ROOT, warn

PATH = ROOT / "data" / "types.json"
# What a row may write that a type holds (`Types.INHERITED`).
INHERITED = ("control", "default", "min", "max", "step", "suffix", "whole", "log", "between")


@lru_cache(maxsize=1)
def rows() -> Dict[str, Dict[str, Any]]:
    """Every type as written, by name."""
    try:
        return json.loads(PATH.read_text())
    except (OSError, ValueError) as e:
        warn(f"data/types.json: {e}")
        return {}


def known(name: Any) -> bool:
    return isinstance(name, str) and name in rows()


@lru_cache(maxsize=None)
def _merged(name: str, seen: tuple = ()) -> Dict[str, Any]:
    row = rows().get(name)
    if row is None or name in seen:
        return {}
    if "alias" in row:
        return _merged(row["alias"], seen + (name,))
    out = dict(_merged(row["is"], seen + (name,))) if "is" in row else {}
    out.update({k: v for k, v in row.items() if k != "is"})
    out["type"] = name
    return out


def of(name: Any) -> Dict[str, Any]:
    """Type [name] with its chain merged; {} for a name the tree does not have."""
    return dict(_merged(name)) if known(name) else {}


def resolve(row: Dict[str, Any]) -> Dict[str, Any]:
    """[row] over its type's chain (`Types.resolve`): a row with no type, or an unknown one, gains only its `range` as bounds."""
    out = dict(row)
    rng = row.get("range")
    if isinstance(rng, list) and len(rng) == 2:
        out.setdefault("min", rng[0])
        out.setdefault("max", rng[1])
    base = of(row.get("type"))
    if not base:
        out.setdefault("control", "data")
        return out
    out["type"] = base["type"]
    for k in INHERITED:
        if k not in out and k in base:
            out[k] = base[k]
    return out


def control(name: Any) -> str:
    """How type [name] is drawn: "" for an unknown name."""
    return str(of(name).get("control", ""))
