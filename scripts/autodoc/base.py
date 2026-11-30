"""What every part of the docs tool shares: where the repository is, the warnings and stale files of a run, a check's control, and
writing a file only when it changes."""

from __future__ import annotations

import sys
from pathlib import Path
from typing import List


ROOT = Path(__file__).resolve().parents[2]
SCRIPTS = ROOT / "src"
SCENES_DIR = SCRIPTS / "scenes"
DOCS = ROOT / "docs"

WARNINGS: List[str] = []
## --check: report what would be rewritten instead of rewriting it.
CHECK = "--check" in sys.argv[1:]
STALE: List[str] = []


def warn(msg: str) -> None:
    WARNINGS.append(msg)
    print(f"[ghost-docs] WARNING: {msg}", file=sys.stderr)


# ---------------------------------------------------------------------------
# The checks. Each runs its CONTROL first - planted wrongs it must report, and planted rights it
# must not: a check whose control does not fail as it should has not been run.
# ---------------------------------------------------------------------------


def control(check: str, held: bool) -> None:
    if not held:
        warn(f"{check}: its control did not fail - the check proves nothing")


# ---------------------------------------------------------------------------
# Output plumbing, and main
# ---------------------------------------------------------------------------


def _write_if_changed(path: Path, content: str) -> None:
    if path.exists() and path.read_text() == content:
        return
    if CHECK:
        STALE.append(str(path.relative_to(ROOT)))
        return
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(content)
    print(f"[ghost-docs] wrote {path.relative_to(ROOT)}")


def _patch_readme_block(name: str, body: str) -> None:
    readme = ROOT / "README.md"
    if not readme.exists():
        return
    current = readme.read_text()
    begin, end = f"<!-- AUTODOC:{name}:BEGIN -->", f"<!-- AUTODOC:{name}:END -->"
    if begin not in current or end not in current:
        warn(f"README.md missing AUTODOC:{name} markers - block not patched")
        return
    before, _, rest = current.partition(begin)
    _, _, after = rest.partition(end)
    _write_if_changed(readme, f"{before}{begin}\n\n{body.rstrip()}\n\n{end}{after}")
