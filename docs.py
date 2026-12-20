#!/usr/bin/env python3
"""The docs and the repository's checks, from the source of record (stdlib only; scripts/autodoc/ is the tool).

    python docs.py            write docs/, the README's generated blocks, and keep next/roadmap.md's open items first
    python docs.py --check    write nothing; exit 1 if a check found anything (scripts/check.sh). A generated file that
                              is stale is a note, never a failure: the next development launch writes it
    python docs.py --folders  the stack of src/, bottom first (scripts/check.sh --for)
    python docs.py --wrap     every comment reflowed to the project's 130 columns (scripts/autodoc/wrap.py)
    python docs.py --wrap-settled  what a development launch runs: the files edited since the last pass and left alone ten minutes
                              wrapped first, then the docs written
    python docs.py --format-data  every JSON file under data/ in its one layout (scripts/autodoc/data_layout.py; every run
                              writes it)
    python docs.py --who X    a class, method (`Class.method`) or script as the code and the data reach it (scripts/autodoc/who.py)

Every development launch of the app runs it (`AutoDocs`, src/app/auto_docs.gd). The tool is a stack, each module naming only
those below it: `base` (the repository, warnings, a check's control, writing only what changed), `data_layout` (one layout for
the JSON under data/), `maps` (what a parser cannot know: the stack, the layout, the subsystems), `gd` (reading GDScript without
Godot: headers, classes, any constant as data), `kit` (a page is a list of blocks), `render` (pages as data:
scripts/autodoc/pages.json, each section a header, a registry's rows, its entries or a named source), `pages` (the sources and
the pages not yet written as data), `checks` (each run after its control) and `who` (one class as the code and the data reach
it). The design page's rules are scripts/autodoc/design.json.
"""

from __future__ import annotations

import os
import sys
from pathlib import Path
from typing import Dict

sys.path.insert(0, str(Path(__file__).resolve().parent / "scripts"))

from autodoc.base import CHECK, DOCS, ROOT, SCRIPTS, STALE, script_paths, WARNINGS, _patch_readme_block, _write_if_changed, warn
from autodoc.maps import FOLDERS
from autodoc.gd import class_index, find
from autodoc.pages import (
    _sort_roadmap, agents_source, cli_source, collect_scenes, components_source, design_source, setup_source,
    formats_source, index_page, masking_source, parts_source, readme_blocks, scan_flags, scenes_source, shelves_source,
    core_source, data_source, stage_source, structure_source, surroundings_source,
)
from autodoc.checks import (
    check_boot, check_design, check_fields, check_no_format_scripts, check_note_rows, check_framework, check_headers,
        check_hot_path, check_registries, check_rules, check_tools, check_words,
        check_structure,
    check_one_form, check_removals, check_row_repeats, check_user_dir, check_layer_bounds, check_data_language,
    check_scene_language,
)
from autodoc.laws import check_laws, laws_source
from autodoc.render import Pages, pages as page_specs
from autodoc.wrap import check_width, files as wrap_files, wrap, wrap_settled
from autodoc.data_layout import format_data

def main() -> int:
    if "--who" in sys.argv[1:]:
        # one class, method or script as the code and the data reach it (scripts/autodoc/who.py)
        from autodoc.who import who
        names = [a for a in sys.argv[sys.argv.index("--who") + 1:] if not a.startswith("--")]
        print("\n\n".join(who(n) for n in names) if names else "docs.py --who Name [Class.method] [path]")
        return 0 if names else 2
    if "--wrap" in sys.argv[1:]:
        # every comment reflowed to the project's width (scripts/autodoc/wrap.py)
        print(f"[ghost-docs] wrapped {wrap(wrap_files())} file(s)")
        return 0
    if "--format-data" in sys.argv[1:]:
        # every data file in its one layout (scripts/autodoc/data_layout.py)
        format_data()
        print(f"[ghost-docs] data laid out, {len(WARNINGS)} warning(s)")
        return 1 if WARNINGS else 0
    if "--folders" in sys.argv[1:]:
        # the stack, bottom first, one a line: what scripts/check.sh --for reads
        print("\n".join(folder for folder, _t, _d in FOLDERS))
        return 0
    launch = "--wrap-settled" in sys.argv[1:]
    if launch:
        # beside the app as it opens: out of its way, and before the docs, which count lines
        if hasattr(os, "nice"):
            os.nice(19)
        wrap_settled()
    seen: Dict[str, str] = {}
    for p in script_paths():
        rel = p.relative_to(ROOT).as_posix()
        if seen.setdefault(p.stem, rel) != rel:
            warn(f"two scripts are named {p.stem}.gd: {seen[p.stem]} and {rel}")
    s = find
    scenes = collect_scenes()
    edges = check_structure()
    boot = check_boot()
    check_rules()
    check_user_dir()
    check_fields()
    check_note_rows()
    check_one_form()
    check_row_repeats()
    check_data_language()
    check_scene_language()
    check_layer_bounds()
    check_no_format_scripts()
    check_framework()
    check_removals()
    check_hot_path()
    check_registries()
    check_tools()
    check_words()
    check_design()
    check_headers()
    if not launch:
        check_width()
    format_data()
    if CHECK:
        from autodoc.who import check_who
        for problem in check_who():
            warn(problem)

    classes = class_index()
    check_laws(classes)
    sources = {
        "laws": lambda: laws_source(),
        "shelves": lambda: shelves_source(classes),
        "design": lambda: design_source(classes),
        "components": lambda: components_source(s("components"), s("capabilities")),
        "scenes": lambda: scenes_source(scenes),
        "stage": lambda: stage_source(s("cast"), s("actions"), s("track"), s("storyboard")),
        "surroundings": lambda: surroundings_source(s("environment_card"), s("surroundings")),
        "masking": lambda: masking_source(s("mask_session"), s("mask_editor")),
        "formats": lambda: formats_source(s("format")),
        "parts": lambda: parts_source(),
        "setup": lambda: setup_source(s("deps")),
        "agents": lambda: agents_source(s("text_gen"), s("image_gen"), s("assistant_backends"), s("deps")),
        "structure": lambda: structure_source(edges, boot),
        "core": lambda: core_source(),
        "data": lambda: data_source(),
        "cli": lambda: cli_source(scan_flags()),
    }
    # every page as pages.json writes it; the index lists the registry pages and the subsystems apart
    drawn = Pages(classes, sources)
    specs = page_specs()
    for spec in specs:
        _write_if_changed(DOCS / f"{spec['page']}.md", drawn.page(spec))
    def listed(sp: dict) -> str:
        name = sp["title"].split(":")[0].removeprefix("The ")
        return name[0].upper() + name[1:]

    specs = sorted(specs, key=lambda sp: listed(sp).lower())
    features = [(sp["page"], listed(sp), drawn.counted(sp), sp["line"]) for sp in specs if not sp.get("subsystem")]
    subsystems = [(listed(sp), f"docs/{sp['page']}.md", sp["line"]) for sp in specs if sp.get("subsystem")]
    _write_if_changed(DOCS / "index.md", index_page(scenes, features, subsystems))
    for name, body in readme_blocks(features, subsystems).items():
        _patch_readme_block(name, body)
    _sort_roadmap()

    print(f"[ghost-docs] done: {len(scenes)} scenes, {len(seen)} scripts, {len(WARNINGS)} warning(s).")
    if CHECK:
        if STALE:
            print(f"[ghost-docs] note: stale, written by the next development launch: {', '.join(STALE)}")
        return 1 if WARNINGS else 0
    return 0


if __name__ == "__main__":
    sys.exit(main())
