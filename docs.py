#!/usr/bin/env python3
"""The docs and the repository's checks, from the source of record (stdlib only; scripts/autodoc/ is the tool).

    python docs.py            write docs/, the README's generated blocks, and keep next/roadmap.md's open items first
    python docs.py --check    write nothing; exit 1 if a generated file is stale or a check found anything (scripts/check.sh)
    python docs.py --folders  the stack of src/, bottom first (scripts/check.sh --for)

Every development launch of the app runs it (`AutoDocs`, src/app/auto_docs.gd). The tool is a stack, each module naming only
those below it: `base` (the repository, warnings, a check's control, writing only what changed), `maps` (what a parser cannot
know: the stack, the layout, the subsystems), `gd` (reading GDScript without Godot: headers, classes, any constant as data),
`kit` (a page is a list of blocks), `render` (pages as data: scripts/autodoc/pages.json, each section a header, a registry's rows,
its entries or a named source), `pages` (the sources and the pages not yet written as data) and `checks` (each run after its
control). The design page's rules are scripts/autodoc/design.json.
"""

from __future__ import annotations

import sys
from pathlib import Path
from typing import Dict

sys.path.insert(0, str(Path(__file__).resolve().parent / "scripts"))

from autodoc.base import CHECK, DOCS, ROOT, SCENES_DIR, SCRIPTS, STALE, WARNINGS, _patch_readme_block, _write_if_changed, warn
from autodoc.maps import FOLDERS
from autodoc.gd import class_index, find, format_definitions, format_parts
from autodoc.pages import (
    _sort_roadmap, agents_page, cli_page, collect_scenes, components_page, environment_page, formats_page, index_page,
    masking_page, parts_page, readme_blocks, scan_flags, scenes_page, stage_page, structure_page, surroundings_page,
)
from autodoc.checks import (
    check_boot, check_design, check_fields, check_framework, check_headers, check_registries, check_rules, check_structure,
    check_user_dir,
)
from autodoc.render import Pages, pages as page_specs
from autodoc.pages import design_source, shelves_source

def main() -> int:
    if "--folders" in sys.argv[1:]:
        # the stack, bottom first, one a line: what scripts/check.sh --for reads
        print("\n".join(folder for folder, _t, _d in FOLDERS))
        return 0
    seen: Dict[str, str] = {}
    for p in sorted(SCRIPTS.glob("*/*.gd")):
        rel = p.relative_to(ROOT).as_posix()
        if p.parent != SCENES_DIR and seen.setdefault(p.stem, rel) != rel:
            warn(f"two scripts are named {p.stem}.gd: {seen[p.stem]} and {rel}")
    s = find
    scenes, groups = collect_scenes()
    edges = check_structure()
    boot = check_boot()
    check_rules()
    check_user_dir()
    check_fields()
    check_framework()
    check_registries()
    check_design()
    check_headers()

    def count(stem: str, name: str = "REGISTRY") -> int:
        return len(s(stem).const(name, {}))

    # The registry-backed pages: (slug, title, count, one line). One source for docs/index.md
    # and the README's FEATURES block, every count read from the registry it names.
    features = [
        ("components", "Components", f"{count('components')} components, {count('components', 'WORKSPACES')} workspaces",
         "what a note can carry, the room each part takes, which panel runs it, and what each part asks of the "
         "platform."),
        ("scenes", "Scenes", str(sum(1 for sc in scenes.values() if sc.behaviors)),
         "the visualizer scenes in the rotation, each from its own doc comment."),
        ("formats", "Formats", str(len(format_definitions())), "what a note is shown in."),
        ("parts", "Format parts", str(len(format_parts())), "what a format's definition is made of, by key, and each part's settings."),
        ("filters", "Look filters", str(count("filters")), "the post-process over the whole picture."),
        ("layers", "Layers", str(count("layer")), "the visual components scenes compose - weather, skies, atmosphere."),
        ("forces", "Forces", str(count("primitives")), "the physics primitives particles compose."),
        ("stage", "Stage actors and verbs", f"{count('cast')} actors, {count('actions')} verbs",
         "what a storyboard's `stage` entries are made of."),
        ("table", "Table", f"{count('motions', 'LAWS')} laws",
         "a table show's data as rows: what a person may set of an act, a thing and a part, and every law a track "
         "may move its thing by."),
        ("props", "Props and the library",
         f"{count('props', 'SHAPES')} shapes, {count('props', 'MATERIALS')} materials, "
         f"{count('prop_makes', 'ROLES')} roles",
         "the library of props and voices, the Dex, the Props card, roles any make can play, refining a prop into "
         "versions, and what every prop is made of."),
        ("surroundings", "The Environment",
         f"{count('surroundings', 'KINDS')} kinds, {count('surroundings', 'LIGHTS')} lights",
         "what is round the scene a note is shown in, a list of elements: its light, shafts through its haze, what drifts "
         "in its air, what is heard - each with properties a person sets or Roll draws - and how strongly each lit thing shines."),
        ("masking", "Masking effects", str(count("mask_session", "MASK_EFFECTS")),
         "the video effects editor: its model, its effects and its headless tools."),
        ("script", "Script marks", str(count("script_marks")),
         "every mark a script may carry - the script editor's palette."),
        ("delivery", "Delivery", f"{count('delivery_bank', 'BANK')} deliveries, {count('delivery_bank', 'ACTS')} acts",
         "how a script says its words are said: expressions, axes, ramps, shapes and word acts, on words, stretches and "
         "paragraphs."),
        ("agents", "Agents",
         f"{count('text_gen')} writers, {count('image_gen')} painters, {count('assistant_backends')} assistants",
         "the AI command-line tools Ghost Notes hands its words, pictures and fixes to: which does what, how each "
         "is run, and how to install one."),
    ]
    pages = {
        "components": lambda: components_page(s("components"), s("capabilities")),
        "scenes": lambda: scenes_page(scenes, groups),
        "stage": lambda: stage_page(s("cast"), s("actions"), s("track"), s("storyboard")),
        "surroundings": lambda: surroundings_page(s("environment_card"), s("surroundings")),
        "masking": lambda: masking_page(s("mask_session"), s("mask_editor")),
        "formats": lambda: formats_page(s("format")),
        "parts": lambda: parts_page(),
        "environment": lambda: environment_page(s("deps")),
        "agents": lambda: agents_page(s("text_gen"), s("image_gen"), s("assistant_backends"), s("deps")),
        "structure": lambda: structure_page(edges, boot),
        "cli": lambda: cli_page(scan_flags()),
        "index": lambda: index_page(scenes, features),
    }
    # the pages written as data (scripts/autodoc/pages.json) in place of their builders, and their lines in the index's
    classes = class_index()
    drawn = Pages(classes, {"shelves": lambda: shelves_source(classes), "design": lambda: design_source(classes)})
    for spec in page_specs():
        pages[spec["page"]] = lambda spec=spec: drawn.page(spec)
        for i, f in enumerate(features):
            if f[0] == spec["page"]:
                features[i] = (spec["page"], spec["title"].split(":")[0], drawn.counted(spec) or f[2], spec["line"])
    for slug, build in pages.items():
        _write_if_changed(DOCS / f"{slug}.md", build())
    for name, body in readme_blocks(features).items():
        _patch_readme_block(name, body)
    _sort_roadmap()

    print(f"[ghost-docs] done: {len(scenes)} scenes, {len(seen)} scripts, {len(WARNINGS)} warning(s).")
    if CHECK:
        for path in STALE:
            print(f"[ghost-docs] STALE {path} - run `python docs.py`")
        return 1 if STALE or WARNINGS else 0
    return 0


if __name__ == "__main__":
    sys.exit(main())
