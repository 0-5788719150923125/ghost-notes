# The docs

**Status.** Under way. The docs tool is `scripts/autodoc/` behind docs.py; every page is an entry of `scripts/autodoc/pages.json`
(sections a header, a registry's rows, its entries, or a named source), the design page from `scripts/autodoc/design.json`; every
header opens `## Name - what it is` (`check_headers`).

## Next

- Each named source's intro prose (components, stage, surroundings, masking, environment, agents, formats, scenes) moved into
  its script's `Use:`, and the sources down to their joins; the scenes' add-a-scene guide into `GhostScene`'s `Use:`.
- Guides for people, one per card or workflow (the Props card and the Dex, the Environment card, Refine, a table show, export and
  upload): the card's rows and its script's `Use:`.
- Primitives for agents, one per part or engine (Format and its parts, `SetPart`, `Work`, `PropRig`, `EnvironmentRig`, `Files`,
  `LiveDocument`, the stack): its `Use:`, `Why:`, `Traps:` and `Test:`.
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
  ## Test: tests/x/y_check.gd
  ```

  The summary line required, only these labels taken, at most 15 lines; capitals only for a one-line rule the part holds; present
  tense, American English, " - ", plain words, no history.
- next/ is where Ghost Notes is going; what it has is the auto-docs'.
- CLAUDE.md is the agent's own: nothing in the repository reads it.
