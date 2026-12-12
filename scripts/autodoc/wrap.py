"""The project's line width: comment lines held to WIDTH columns (tabs as 4), and reflowed to it by `python3 docs.py --wrap`.

A comment block is the run of lines with one prefix (its indent and `#` or `##`); its paragraphs, separated by a line of the
prefix alone, are reflowed only where one runs past WIDTH. Kept as written: a table (`|`), a fenced or `[codeblock]` block, a
line indented past the prefix's one space (code in a comment), a heading, and anything inside a triple-quoted string (a shader's
`#define` lines in a GDScript string are no comment). A list item (`- `, `* `, `1. `) is reflowed with its continuation lines
under its text.

Nobody wraps a line by hand: a development launch does (`AutoDocs`, `docs.py --wrap-settled`), in each file edited since the last
pass and untouched for SETTLED seconds, so one someone is in the middle of waits for a later launch. `docs.py --check` names the
files still to be wrapped and fails for none of them.
"""

from __future__ import annotations

import os
import re
import shutil
import time
from pathlib import Path
from typing import List, Tuple

from autodoc.base import ROOT, warn

WIDTH = 130
## How long a file has been left alone (seconds) before [method wrap_settled] touches it.
SETTLED = 600.0
## The moment the last settled pass reached: every file last written before it has been looked at.
STAMP = ROOT / "dist" / "wrapped_to"
GLOBS = ("src/**/*.gd", "tests/**/*.gd", "scripts/**/*.py", "hosts/**/*.py", "docs.py")
_COMMENT = re.compile(r"^(\s*)(##?)( ?)(.*)$")
_ITEM = re.compile(r"^((?:[-*]|\d+\.) )(.*)$")
## A test's run line, read as written by scripts/check.sh: never wrapped, and allowed past the width.
_RUN = re.compile(r"(?:^|\s)(?:timeout \d+ )?(?:GHOST_\w+=\S+ )?(?:godot |tests/run_\w+\.sh )|\\\s*$")
## What marks an indented comment line as code or a command, kept as written.
_CODE = re.compile(r"godot |scripts/|\.sh\b|:=|\bfunc |\bvar |=>|\$ |`\w+\(|^\s+[\[{]")


## What [method _over] stops at outside a string, and inside one begun by each quote: an escape, or its end.
_STOPS = re.compile(r"\"\"\"|'''|[\"'#()\[\]{}]")
_ESCAPED = {q: re.compile(r"\\.?|" + q) for q in ('"', "'", '"""', "'''")}


def width(line: str) -> int:
    return len(line.expandtabs(4))


def files() -> List[Path]:
    out: List[Path] = []
    for g in GLOBS:
        out += [p for p in ROOT.glob(g) if p.is_file() and "__pycache__" not in p.parts and "dist" not in p.parts]
    return sorted(set(out))


def comment_lines(text: str) -> List[Tuple[int, str]]:
    """Each comment line of [param text] outside a triple-quoted string: `(index, line)`."""
    out: List[Tuple[int, str]] = []
    quote = ""
    for i, line in enumerate(text.split("\n")):
        if not quote and _COMMENT.match(line) and line.lstrip().startswith("#"):
            out.append((i, line))
        _depth, quote = _over(line, 0, quote)
    return out


def _over(line: str, depth: int = 0, quote: str = "") -> Tuple[int, str]:
    """The bracket depth and the open string's quote ("" outside one) after [param line], begun at [param depth] inside
    [param quote]: a string may run over lines, triple-quoted or continued with a `\\`. A comment is not read."""
    i = 0
    while True:
        if quote:
            while True:
                m = _ESCAPED[quote].search(line, i)
                if not m:
                    return depth, quote
                i = m.end()
                if m.group() == quote:
                    break
            quote = ""
            continue
        m = _STOPS.search(line, i)
        if not m or m.group() == "#":
            return depth, quote
        c = m.group()
        i = m.end()
        if c in "([{":
            depth += 1
        elif c in ")]}":
            depth -= 1
        else:
            quote = c


def _fill(prefix: str, lead: str, hang: str, words: List[str]) -> List[str]:
    """[param words] laid as lines no wider than WIDTH: the first after [param lead], the rest after [param hang]."""
    out: List[str] = []
    cur = prefix + lead
    empty = True
    for w in words:
        cand = cur + ("" if empty else " ") + w
        if width(cand) > WIDTH and not empty:
            out.append(cur)
            cur = prefix + hang + w
        else:
            cur = cand
        empty = False
    out.append(cur)
    return [x.rstrip() for x in out]


def reflow(text: str) -> str:
    """[param text] with every comment paragraph that runs past WIDTH reflowed to it."""
    lines = text.split("\n")
    comments = dict(comment_lines(text))
    i = 0
    out: List[str] = []
    while i < len(lines):
        if i not in comments:
            out.append(lines[i])
            i += 1
            continue
        m = _COMMENT.match(lines[i])
        indent, hashes = m.group(1), m.group(2)
        prefix = f"{indent}{hashes} "
        # the block: following comment lines with the same indent and hashes
        j = i
        block: List[str] = []
        while j < len(lines) and j in comments:
            mm = _COMMENT.match(lines[j])
            if mm.group(1) != indent or mm.group(2) != hashes:
                break
            block.append(lines[j])
            j += 1
        out += _reflow_block(block, prefix, indent + hashes)
        i = j
    return "\n".join(out)


def _reflow_block(block: List[str], prefix: str, bare: str) -> List[str]:
    out: List[str] = []
    k = 0
    fence = False
    while k < len(block):
        body = block[k][len(prefix):] if block[k].startswith(prefix) else ""
        raw = block[k]
        if raw.strip() == bare.strip() or not block[k].startswith(prefix):
            out.append(raw)
            k += 1
            continue
        if body.startswith("```") or "[codeblock]" in body or "[/codeblock]" in body:
            fence = not fence if body.startswith("```") or "[codeblock]" in body else False
            out.append(raw)
            k += 1
            continue
        if not fence and re.fullmatch(r"-{3,}.*|.*-{6,}", body):
            # a banner stands alone, its dashes cut to the width
            out.append(raw[:len(raw) - (width(raw) - WIDTH)].rstrip() if width(raw) > WIDTH else raw)
            k += 1
            continue
        deep = re.match(r"^( +)((?:[-*]|\d+\.) )?(\S.*)$", body) if not fence else None
        if deep and not _CODE.search(body) and any(width(x) > WIDTH for x in block[k:k + 1]):
            # a nested item or an indented run (a field's words under its name): reflowed at its own indent
            pad, mark = deep.group(1), deep.group(2) or ""
            lead, hang = pad + mark, pad + " " * len(mark)
            para = [deep.group(3)]
            k2 = k + 1
            while k2 < len(block) and block[k2].startswith(prefix + hang) and not block[k2][len(prefix + hang):].startswith(" ") \
                    and block[k2][len(prefix + hang):].strip() and not _ITEM.match(block[k2][len(prefix + hang):]):
                para.append(block[k2][len(prefix + hang):])
                k2 += 1
            out += _fill(prefix, lead, hang, " ".join(para).split())
            k = k2
            continue
        if fence or body.startswith(" ") or body.startswith("|") or body.startswith("#") or body.startswith("\t"):
            out.append(raw)
            k += 1
            continue
        # a paragraph or a list item, with its continuation lines
        item = _ITEM.match(body)
        lead = item.group(1) if item else ""
        hang = " " * len(lead)
        para = [item.group(2) if item else body]
        k2 = k + 1
        while k2 < len(block) and block[k2].startswith(prefix):
            nb = block[k2][len(prefix):]
            if not nb.strip() or _ITEM.match(nb) or nb.startswith(("```", "|", "#", "\t", "---")) or "[codeblock]" in nb:
                break
            if item:
                if not nb.startswith(hang) or nb[len(hang):].startswith(" "):
                    break
                para.append(nb[len(hang):])
            else:
                if nb.startswith(" "):
                    break
                para.append(nb)
            k2 += 1
        span = block[k:k2]
        if any(width(x) > WIDTH for x in span):
            words = " ".join(p.strip() for p in para).split()
            out += _fill(prefix, lead, hang, words)
        else:
            out += span
        k = k2
    return out


def wrap(paths: List[Path]) -> int:
    """Reflow the comments of [param paths] in place, and break their long code lines; how many files changed. A file is replaced
    whole, so a program reading it never meets half of one, and left as it is if it was written while this worked on it."""
    n = 0
    for p in paths:
        try:
            read_at = p.stat().st_mtime_ns
            text = p.read_text()
            new = _formatted(p, text)
            if new == text:
                continue
            # not named .gd: the editor would take its class_name
            beside = p.with_name(f".{p.name}.{os.getpid()}.wrap")
            try:
                beside.write_text(new)
                shutil.copymode(p, beside)
                if p.stat().st_mtime_ns != read_at:
                    continue
                os.replace(beside, p)
            finally:
                beside.unlink(missing_ok=True)
        except (OSError, UnicodeDecodeError) as e:
            print(f"[ghost-docs] not wrapped: {p.name} ({e})")
            continue
        print(f"[ghost-docs] wrapped {p.relative_to(ROOT)}")
        n += 1
    return n


def wrap_settled() -> int:
    """[method wrap] over the files written since the last pass and left alone for SETTLED seconds (every file, where no pass is
    recorded); how many changed. A file written later than that is the next pass's."""
    try:
        since = float(STAMP.read_text())
    except (OSError, ValueError):
        since = 0.0
    upto = time.time() - SETTLED
    due: List[Path] = []
    for p in files():
        try:
            if _settled(p.stat().st_mtime, since, upto):
                due.append(p)
        except OSError:   # taken away since it was listed
            continue
    n = wrap(due)
    STAMP.parent.mkdir(parents=True, exist_ok=True)
    STAMP.write_text(repr(upto))
    return n


def _settled(written: float, since: float, upto: float) -> bool:
    return since < written <= upto


def _formatted(p: Path, text: str) -> str:
    """[param text] (the file at [param p]) as `--wrap` leaves it: comments reflowed, and GDScript's long code lines broken, or
    Python's docstrings refilled and its long code lines broken - a file whose code would change is left whole."""
    new = reflow(text)
    if p.suffix == ".gd":
        new = wrap_code(new)
        if new == text:
            return text
        was = _statements(text)
        return new if was and _statements(new) == was else text
    if p.suffix == ".py":
        new = wrap_python(reflow_docstrings(new))
        try:
            return new if _tree_of(new, True) == _tree_of(text, True) else text
        except SyntaxError:
            return text
    return new


def _statements(text: str) -> List[str]:
    """[param text]'s GDScript as statements, each its indent and its code with no space, `\\` or comment: what wrapping must
    leave the same. Empty where its brackets or strings do not close (a file half edited, or one this cannot read)."""
    out: List[str] = []
    depth = 0
    quote = ""
    more = False
    for line in text.split("\n"):
        inside = bool(quote)
        joined = inside or depth > 0 or more
        at = -1 if inside else _scan(line)[0]
        depth, quote = _over(line, depth, quote)
        if depth < 0:
            return []
        code = (line if at < 0 or quote else line[:at]).rstrip()
        if not code.strip():
            continue
        more = code.endswith("\\")
        squashed = re.sub(r"[\s\\]", "", code)
        if joined and out:
            out[-1] += squashed
        else:
            out.append(code[:len(code) - len(code.lstrip())] + squashed)
    return [] if depth or quote else out


def check_width() -> None:
    """Names the files `python3 docs.py --wrap` would change: a comment paragraph, Python docstring paragraph or code line past
    WIDTH columns where the formatter can break it (a line long only by one string, an inline lambda, a table, an indented run or
    a test's run line is left as written). A note, never a failure: the next development launch wraps them.

    The formatter's controls, run first, do fail: a long comment paragraph must be reflowed under the width, its words kept in
    order, a long line inside a triple-quoted string left as it is, and a long call broken after a comma, its code the same. After
    a string continued over lines a statement broken outside brackets takes its `\\`; a break without one is another statement; a
    file whose brackets do not close is left whole; and a file just written is not settled.
    """
    from autodoc.base import control
    long_words = " ".join(f"word{i}" for i in range(60))
    sample = f"## {long_words}\nconst S := \"\"\"\n#define {long_words}\n\"\"\"\n"
    done = reflow(sample)
    call = "\tvar x := f(" + ", ".join(f"argument_{i}" for i in range(16)) + ")"
    broken = wrap_code(call)
    control("check_width", all(width(x) <= WIDTH for x in done.split("\n")[:-4])
            and " ".join(w for x in done.split("\n") if x.startswith("##") for w in x[3:].split()) == long_words
            and f"#define {long_words}" in done
            and broken != call and all(width(x) <= WIDTH for x in broken.split("\n"))
            and re.sub(r"\s", "", broken) == re.sub(r"\s", "", call))
    py = "def f():\n    return g(" + ", ".join(f"argument_{i}" for i in range(16)) + ")\n"
    py_done = _formatted(Path("x.py"), py)
    control("check_width's Python", py_done != py and all(width(x) <= WIDTH for x in py_done.split("\n"))
            and _tree_of(py_done, False) == _tree_of(py, False))
    test = "if " + " or ".join(f"argument_{i} > {i}" for i in range(12)) + ":"
    over = "const A := {\"a\": \"one (\\\ntwo) it's\"}\nfunc f() -> void:\n\t" + test + "\n\t\tpass\n"
    over_done = _formatted(Path("x.gd"), over)
    lost = over_done.replace(" \\\n", "\n")
    control("check_width's statements", over_done != over and " \\\n\t\t" in over_done
            and _statements(over_done) == _statements(over) and _statements(lost) != _statements(over))
    half = over.replace("func f() -> void:", "func f( -> void:")
    control("check_width's half-edited file", _formatted(Path("x.gd"), half) == half)
    control("check_width's settled files", _settled(5.0, 1.0, 9.0) and not _settled(9.5, 1.0, 9.0) and not _settled(1.0, 1.0,
        9.0))
    long = []
    for p in files():
        text = p.read_text()
        if _formatted(p, text) != text:
            long.append(p.relative_to(ROOT).as_posix())
    if long:
        print(f"[ghost-docs] note: past {WIDTH} columns, wrapped by a development launch: {', '.join(long)}")


# --- code lines ---------------------------------------------------------------------------------------------------------------

def _breaks(line: str, depth: int = 0) -> List[int]:
    """Where [param line] (GDScript) may be broken: after each `, ` at bracket depth one or more, outside strings and the trailing
    comment - the index just past the comma."""
    out: List[int] = []
    q = ""
    i = 0
    while i < len(line):
        c = line[i]
        if q:
            if c == "\\":
                i += 2
                continue
            if c == q:
                q = ""
        elif c in "\"'":
            q = c
        elif c == "#":
            break
        elif c in "([{":
            depth += 1
        elif c in ")]}":
            depth -= 1
        elif c == "," and depth > 0 and i + 1 < len(line) and line[i + 1] == " ":
            out.append(i + 1)
        i += 1
    return out


def _scan(line: str, depth: int = 0) -> Tuple[int, List[Tuple[int, int, str]]]:
    """Where [param line]'s trailing comment begins (-1 none), and each operator a line may be broken before: `(index, depth, op)`
    for ` and `, ` or `, ` + ` outside strings."""
    ops: List[Tuple[int, int, str]] = []
    q = ""
    i = 0
    while i < len(line):
        c = line[i]
        if q:
            if c == "\\":
                i += 2
                continue
            if c == q:
                q = ""
        elif c in "\"'":
            q = c
        elif c == "#":
            return i, ops
        elif c in "([{":
            depth += 1
        elif c in ")]}":
            depth -= 1
        else:
            for op in (" and ", " or ", " + "):
                if line.startswith(op, i):
                    ops.append((i, depth, op))
        i += 1
    return -1, ops


def _depth_at(text: str, depth: int = 0) -> int:
    """The bracket depth after [param text], begun at [param depth], strings and a trailing comment left out."""
    return _over(text, depth)[0]


def _points(line: str, depth: int) -> List[Tuple[int, int, int]]:
    """Where [param line] (begun at bracket [param depth]) may be broken: `(index, depth, after)` - after a `, ` inside brackets
    (`after` 1: the break follows the comma) or before an ` and `, ` or `, ` + `, a ternary's ` if ` and ` else `, or another
    binary operator (`after` 0), outside strings and the comment."""
    out: List[Tuple[int, int, int]] = []
    q = ""
    i = 0
    while i < len(line):
        c = line[i]
        if q:
            if c == "\\":
                i += 2
                continue
            if c == q:
                q = ""
        elif c in "\"'":
            q = c
        elif c == "#":
            break
        elif c in "([{":
            depth += 1
        elif c in ")]}":
            depth -= 1
        elif c == "," and depth > 0 and line.startswith(", ", i):
            out.append((i + 1, depth, 1))
        else:
            for op in (" and ", " or ", " + ", " if ", " else ", " - ", " * ", " / ", " % ", " == ", " != ", " >= ", " <= ",
                    " < ", " > "):
                if line.startswith(op, i) and line[:i].strip():
                    out.append((i, depth, 0))
        i += 1
    return out


def wrap_code_line(line: str, depth: int = 0, base: int = 0) -> List[str]:
    """[param line] broken until each piece fits WIDTH - at the shallowest point that fits, then the rightmost: after a comma
    inside brackets, or before an `and`, `or` or `+` (with a `\\` where no bracket holds the line together) - each continuation a
    tab deeper; left whole where it cannot all fit (one long string) or holds an inline lambda, whose body is line by line."""
    if re.search(r"\bfunc\s*\(", line):
        return [line]
    indent = line[:len(line) - len(line.lstrip("\t"))]
    cont = indent + "\t"
    out: List[str] = []
    rest = line
    while width(rest) > WIDTH:
        fits = [(d, i, after) for i, d, after in _points(rest, depth) if d >= base
                and width(rest[:i]) + (2 if d == base else 0) <= WIDTH and i > len(cont) and not (after and d == base)]
        if not fits:
            break
        d, i, after = min(fits, key=lambda f: (f[0], -f[1]))
        head = rest[:i].rstrip() + (" \\" if d == base and not after else "")
        tail = cont + rest[i:].lstrip()
        if width(tail) >= width(rest):
            break
        out.append(head)
        depth = _depth_at(rest[:i], depth)
        rest = tail
    out.append(rest)
    if any(width(x) > WIDTH for x in out):
        return [line]
    return out


def wrap_code(text: str) -> str:
    """Every GDScript code line of [param text] past WIDTH broken where it can be ([method wrap_code_line]); comments, and lines
    in a string that runs over lines, left alone. A break carries its bracket depth to the next piece (an `and` still inside
    brackets takes no `\\`) and keeps out of an inline lambda, whose body is line by line."""
    out: List[str] = []
    quote = ""
    carry = 0   # the bracket depth a line begins at: what the lines before it left open
    lambdas: List[Tuple[int, int]] = []   # each open lambda body: (its opener's indent, the depth its statements stand at)
    for line in text.split("\n"):
        starts_in = quote
        start = carry
        depth, quote = _over(line, carry, quote)
        carry = max(depth, 0)
        if starts_in or quote or line.lstrip().startswith("#"):
            out.append(line)
            continue
        tabs = len(line) - len(line.lstrip("\t"))
        while lambdas and line.strip() and lambdas[-1][0] >= tabs:
            lambdas.pop()
        base = lambdas[-1][1] if lambdas else 0
        code_part = line[:_scan(line)[0]] if _scan(line)[0] >= 0 else line
        if re.search(r"\bfunc\s*\(.*\)\s*(->\s*[\w\[\]]+\s*)?:\s*$", code_part.rstrip()) and carry > base:
            lambdas.append((tabs, carry))
        if width(line) <= WIDTH:
            out.append(line)
            continue
        # a trailing comment too long for its line goes on a line of its own above it
        at, _ops = _scan(line)
        if at > 0 and line[:at].strip() and not (out and out[-1].rstrip().endswith("\\")):
            indent = line[:len(line) - len(line.lstrip("\t"))]
            out.append(indent + line[at:].strip())
            line = line[:at].rstrip()
        out += wrap_code_line(line, start, base)
    return "\n".join(out)


# --- Python code lines ---------------------------------------------------------------------------------------------------------

_BLOCK = re.compile(r"^\s*(async\s+def|def|class|if|elif|while|for|with|except)\b")


def wrap_python(text: str) -> str:
    """[param text]'s Python lines past WIDTH broken after a comma inside brackets (found by Python's own tokenizer: never in a
    string, a comment or an f-string's field), the rest indented four more - eight on a block's own line, so it stands apart
    from the body. A line no such comma brings under stays as it is; a file that would parse to another tree is left whole."""
    import ast
    try:
        before = ast.dump(ast.parse(text))
    except SyntaxError:
        return text
    new = text
    for _ in range(8):
        step = _python_pass(new)
        if step == new:
            break
        new = step
    try:
        return new if ast.dump(ast.parse(new)) == before else text
    except SyntaxError:
        return text


def _python_pass(text: str) -> str:
    """One pass of [method wrap_python]: each long line broken once, at the last comma that leaves its head within WIDTH."""
    import io
    import tokenize
    lines = text.split("\n")
    try:
        toks = list(tokenize.generate_tokens(io.StringIO(text).readline))
    except (tokenize.TokenError, SyntaxError):
        return text
    fstart = getattr(tokenize, "FSTRING_START", -1)
    fend = getattr(tokenize, "FSTRING_END", -1)
    depth = 0
    fdepth = 0
    commas: dict = {}
    for t in toks:
        if t.type == fstart:
            fdepth += 1
        elif t.type == fend:
            fdepth -= 1
        elif fdepth == 0 and t.type == tokenize.OP:
            if t.string in "([{":
                depth += 1
            elif t.string in ")]}":
                depth -= 1
            elif t.string == "," and depth >= 1:
                commas.setdefault(t.start[0], []).append(t.start[1])
    for row in sorted(commas, reverse=True):
        line = lines[row - 1]
        if width(line) <= WIDTH:
            continue
        fit = [c for c in commas[row] if width(line[:c + 1]) <= WIDTH and line[c + 1:].strip()]
        if not fit:
            continue
        c = fit[-1]
        indent = line[:len(line) - len(line.lstrip())]
        hang = indent + (" " * 8 if _BLOCK.match(line) else " " * 4)
        lines[row - 1:row] = [line[:c + 1].rstrip(), hang + line[c + 1:].lstrip()]
    return "\n".join(lines)


_PROSE_BREAK = re.compile(r"^\s*([-*>|]|\d+\.\s|>>>|\.\. |[A-Z][\w ]*:\s*$)")
_HEAD_BREAK = re.compile(r"^\s*([>|]|>>>|\.\. |[A-Z][\w ]*:\s*$)")


def _docstring_rows(tree) -> List[Tuple[int, int]]:
    """Each docstring of a parsed module [param tree] (its module's, a class's, a function's): its first and last row."""
    import ast
    out = []
    for node in ast.walk(tree):
        if isinstance(node, (ast.Module, ast.ClassDef, ast.FunctionDef, ast.AsyncFunctionDef)) and node.body:
            first = node.body[0]
            if isinstance(first, ast.Expr) and isinstance(first.value, ast.Constant) and isinstance(first.value.value, str):
                out.append((first.value.lineno, first.value.end_lineno))
    return out


def _tree_of(text: str, loose_docs: bool) -> str:
    """[param text]'s syntax tree as text; [param loose_docs], each docstring's whitespace collapsed to single spaces first."""
    import ast
    tree = ast.parse(text)
    if loose_docs:
        for node in ast.walk(tree):
            if isinstance(node, (ast.Module, ast.ClassDef, ast.FunctionDef, ast.AsyncFunctionDef)) and node.body:
                first = node.body[0]
                if isinstance(first, ast.Expr) and isinstance(first.value, ast.Constant) and isinstance(first.value.value, str):
                    first.value.value = " ".join(first.value.value.split())
    return ast.dump(tree)


def reflow_docstrings(text: str) -> str:
    """[param text]'s Python docstrings with each paragraph that runs past WIDTH refilled to it: a paragraph is prose written at
    the docstring's own indent; one with a line indented further, a list item, a table or a heading keeps its lines. A file
    whose tree would change beyond its docstrings' whitespace is left whole."""
    import ast
    try:
        tree = ast.parse(text)
    except SyntaxError:
        return text
    lines = text.split("\n")
    for a, b in sorted(_docstring_rows(tree), reverse=True):
        lines[a - 1:b] = _refill_doc(lines[a - 1:b])
    new = "\n".join(lines)
    try:
        return new if _tree_of(new, True) == _tree_of(text, True) else text
    except SyntaxError:
        return text


def _refill_doc(doc: List[str]) -> List[str]:
    """Docstring [param doc] (its lines, quotes and all) with its long prose paragraphs refilled ([method reflow_docstrings])."""
    head = doc[0]
    indent = head[:len(head) - len(head.lstrip())]
    m = re.match(r"^\s*([rRuU]?)(\"\"\"|\'\'\')", head)
    if not m:
        return doc
    q = m.group(1) + m.group(2)
    close = m.group(2)
    body = [head[len(indent) + len(q):]] + doc[1:]
    if not body[-1].rstrip().endswith(close):
        return doc
    inline_close = body[-1].strip() != close
    body[-1] = body[-1].rstrip()[:-len(close)]
    if not inline_close:
        body = body[:-1]
    groups: List[Tuple[str, List[str]]] = []
    for line in body:
        if not line.strip():
            groups.append(("blank", [line]))
        elif groups and groups[-1][0] == "para":
            groups[-1][1].append(line)
        else:
            groups.append(("para", [line]))
    out: List[str] = []
    if not groups or groups[0][0] == "blank":
        out.append(indent + q)
        if groups:
            groups = groups[1:]
    for k, (kind, para) in enumerate(groups):
        if kind == "blank":
            out.append(para[0])
            continue
        lead = indent + q if not out else ""
        last = k == len(groups) - 1
        out += _refill_para(para, lead, indent, len(close) if last and inline_close else 0)
    if inline_close:
        out[-1] = out[-1] + close
    else:
        out.append(indent + close)
    return out


_MARK = re.compile(r"^([-*] |\d+\. )")


def _refill_para(para: List[str], lead: str, indent: str, room: int) -> List[str]:
    """Docstring paragraph [param para] (its lines, the first after [param lead]) refilled where a line runs past WIDTH: prose at
    the docstring's [param indent], or list items - each a marker's line and the lines hung under it - each refilled under its
    hang. A line indented past that, a table, a heading or a doctest keeps the paragraph's lines. [param room]: columns kept
    free on its last line (the closing quotes)."""
    shown = [lead + para[0]] + para[1:]
    if not any(width(x) > WIDTH for x in shown) and width(shown[-1]) + room <= WIDTH:
        return shown
    if any(_HEAD_BREAK.match(x.strip()) for x in para):
        return shown
    items: List[List[str]] = []
    for i, x in enumerate(para):
        body = x if i == 0 else x[len(indent):] if x.startswith(indent) else None
        if body is None:
            return shown
        if not items or _MARK.match(body):
            items.append([body])
        else:
            items[-1].append(body)
    out: List[str] = []
    for j, item in enumerate(items):
        m = _MARK.match(item[0])
        hang = " " * len(m.group(1)) if m else ""
        # each later line at the docstring's indent, or exactly under the item's text; anything else is kept as written
        if not all(not x.startswith((" ", "\t")) or (hang and x.startswith(hang) and not x[len(hang):].startswith((" ", "\t")))
                   for x in item[1:]):
            return shown
        first = lead if j == 0 and lead else indent
        words = " ".join(x.strip() for x in item).split()
        rest = room if j == len(items) - 1 else 0
        if not any(width((first if n == 0 else indent) + x) > WIDTH for n, x in enumerate(item)) and not rest:
            out += [first + item[0]] + [indent + x for x in item[1:]]
            continue
        hung = bool(hang) and (len(item) == 1 or any(x.startswith(hang) for x in item[1:]))
        cont = indent + (hang if hung else "")
        out += _fill_words(words, first, cont, rest)
    return out


def _fill_words(words: List[str], lead: str, hang: str, room: int) -> List[str]:
    """[param words] filled greedily to WIDTH, the first line after [param lead], the rest after [param hang]; [param room] more
    columns kept free on the last line."""
    out: List[str] = []
    cur = lead
    begun = False
    for w in words:
        trial = cur + " " + w if begun else cur + w
        if begun and width(trial) > WIDTH:
            out.append(cur)
            cur = hang + w
        else:
            cur = trial
        begun = True
    out.append(cur)
    if room and width(out[-1]) + room > WIDTH and " " in out[-1].strip():
        head, tail = out[-1].rsplit(" ", 1)
        out[-1] = head
        out.append(hang + tail)
    return out
