# The docs

**Status.** Under way. The docs tool is `scripts/autodoc/` behind docs.py; the design, filters, script marks, delivery, layers, forces,
table and props pages are data (`scripts/autodoc/pages.json`); every header opens `## Name - what it is` (`check_headers`).

## Next

- The remaining pages as data - scenes, formats, parts, stage, surroundings, masking, components, environment, agents, cli,
  structure - each page's intro moved into its script's `Use:`, and `pages.py` down to the few named sources.
- One line width, 130 columns, held by a check in the docs tool (a line may run long only inside one string literal), with our own
  formatter (`python3 docs.py --wrap`: comment blocks reflowed, code broken inside brackets after a comma or with `\` before an
  `and`/`or`), and Godot's editor guideline at 130.
- Guides for people, one per card or workflow (the Props card and the Dex, the Environment card, Refine, a table show, export and
  upload): the card's rows and its script's `Use:`.
- Primitives for agents, one per part or engine (Format and its parts, `SetPart`, `Work`, `PropRig`, `EnvironmentRig`, `Files`,
  `LiveDocument`, the stack): its `Use:`, `Why:`, `Traps:` and `Gate:`.
- Every header to its full shape, folder by folder, the check holding each folder as it lands.
- Coverage: every `Components` row, `FormatPart.PARTS` row, card and `Format.REGISTRY` entry on a page, or `docs.py --check` fails;
  every next/ note a Status and a Next.

## Decided

- A page's own words live in its script's header; no prose lives in the docs tool.
- The header's shape:

  ```
  ## Name - what it is, in one line.
  ##
  ## Use: how a caller or an author uses it.
  ## Why: the decision behind it, and what it rules out.
  ## Traps: what still bites.
  ## Gate: tests/x/y_check.gd
  ```

  The summary line required, only these labels taken, at most 15 lines; capitals only for a one-line rule the part holds; present
  tense, American English, " - ", plain words, no history.
- next/ is where Ghost Notes is going; what it has is the auto-docs'.
- CLAUDE.md is the agent's own: nothing in the repository reads it.
