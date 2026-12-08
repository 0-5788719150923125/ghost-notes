# Audit: the data model and the path to a small framework

Measured at `c40adcf8` by reading the files and counting with scripts. Nothing was run from the test suite and nothing was
changed but this file. Where a claim is an estimate or was not verified, it says so.

## 1. Verdict

**The direction is sound. The order of work is not.** Data-driven is right for this system wherever the data describes a
THING: a prop, a set, a state, a sound's recipe, a format's assembly, a type. That half works today and is the best code
in the repo: `StatesPart` (376 lines) plays a lamp, a switch and the grid from 64 lines of rows; `Types` is 111 lines; a
format is a list of parts.

It goes wrong in three ways, all visible now:

1. **Data that describes control flow.** When a file says when, for each, depends on, or call this, it is a program, and
   JSON is a poor language for one. `data/steps/table.json` names 64 GDScript methods from 48 rows.
   `data/scenes/orbits.json:36-73` has `repeat`, three-deep `if/else`, and variables that read each other.
2. **Tables moved before their engine was generic.** A table that mirrors one script's methods is that script's index.
   Moving it to JSON loses typing, comments and go-to-definition and gains nothing, because no row can be added without new
   code. All eight step files and both catalogs have exactly one reader. `data/steps/actor.json` is 530 lines for what was
   a 106-line const; its section comments were lost.
3. **Lines that move instead of going away.** The two conversion commits added 4,258 lines and deleted 2,817.
   `src/world/` (the generic engines) is 96,388 lines in 181 scripts, already larger than `src/legacy/bespoke/` (82,045
   in 151). `LEGACY_MOST` counts scripts (`scripts/autodoc/maps.py:142`), so a conversion that moves 500 lines into
   `world/` and 500 into `data/` passes it.

**What would make it fail** is the inner platform: every engine growing its own small notation for "a value that is
computed", each parsed by hand and documented in a script header. There are already seven (section 4, A). The fix is not
less data. It is one schema, one value notation, and a hard line: data holds nouns and numbers, code holds behavior, and
they meet only at named primitives.

**The rule that fixes the order: generic first, data second.** Make the engine generic in code. When no row needs a method
of its own, the table has earned a file. Never the table first.

### Warning signs that data is turning into code

Each is something a reviewer can see in a diff. The rule that prevents it is in section 2.

| Sign | Seen at | Rule |
| --- | --- | --- |
| A file cannot be read without knowing an order of evaluation or a scope (`let`, `item`, `K`) | `data/scenes/orbits.json:36`, `src/scene/scene_play.gd:41-44` | 1 |
| A reader calls `find(" if ")`, `begins_with("@")`, `ends_with(":K")`, `get_slice` or `split` on a data string | `src/note/step_rows.gd:96-109` | 2 |
| A check exists to confirm that two fields agree | `src/note/step_rows.gd:227` (`:K` against `each`) | 3 |
| One field takes a number, or a name, or a list, or an object | `data/formats/studio.json:75` (`at`), `src/world/layout.gd:9-11` | 2, 7 |
| A field grows conditional twins: `needs_when`, `maker_when`, `rules_when`, `by_else`, `unless` | `src/note/step_rows.gd:33-34` | 1 |
| Data names a method or a path, and the reader uses `call(String(...))` | `src/note/step_rows.gd:90,173,179,186,196,203` | 5 |
| The widest schema type is `map` or `data` ("anything else, written as JSON") | `data/types.json:52-53`; 50 of 259 part settings | 4 |
| A data file changes only in commits that change its one reader | all of `data/steps/` | 6 |
| A conversion's diff adds more than it deletes, or the file lost comments it needed | `c40adcf8`: `actor.json` | 6 |
| The meaning of a file is in a script's header | `src/legacy/bespoke/sticker_poses.gd:20-25`, `desk_look.gd:33-42` | 4 |
| An interpreter gains an operator to port one file | `hue_at`, `wrap`, `is` in `scene_play.gd` | 1 |
| One idea has two spellings in two kinds | `roll` and `draw`; `{"of": x}` and `"@x"` | 7 |

## 2. The data rules

Nine rules for every file under `data/` and every definition an agent or a person writes. Each names what holds it. They
go into `scripts/autodoc/design.json` under `contract` (plan, step 1).

1. **Data describes things; code describes behavior.** A data file says which, how many, how big, where, what color,
   which named primitive and its numbers. It holds no condition, loop, definition, dependency rule or call. A row may name
   ONE primitive in a field; the moment two must be combined (and, or, not, else, nested), that is a new named primitive
   in code. *Held by:* the schema has no type for control flow (rule 4), so such a field cannot validate; docs.py
   `check_data_language` fails the keys `if`, `then`, `else`, `let`, `repeat`, `each`, `unless` and any key ending
   `_when` or `_else` in `data/`, outside a short `FROZEN` list that only shrinks (`data/scenes/`).
2. **One fact per field, and no grammar in a string.** A string is words for a person, or one key, or a color. Two facts
   are two fields: never `a:K`, `x if p`, `pose@view`, `part.field`, `kept:name`, `file.key`, `-name` or `lo..hi`. A key is
   opaque: no reader splits it. *Held by:* schema types `ref` and `choice` (the value must be a listed key); docs.py
   `check_data_language` fails, in any data string not typed `text` or `told`, the characters `@ * | $ { } < > =`, the
   sequences ` if ` and `..`, and a leading `-`.
3. **A fact is written once.** No field restates what its key, its folder or another field says. A row never writes its
   schema's default. A block two files share is one named thing both name. *Held by:* docs.py `check_row_repeats`
   (exists for types; extended to every schema); a new docs.py check fails two files of one kind holding the same subtree
   of 8 lines or more.
4. **One schema per kind, checked once where it enters, by one loader.** Every file under `data/` is of a kind (its
   folder). Each kind has one schema. `Data.read` parses, checks, fills defaults and freezes. An unknown field, a wrong
   type, a missing required field or a key that names nothing is an error that says the file, the path inside it, and what
   is allowed there. Nothing else parses a file in `data/`. *Held by:* `tests/core/data_unit.gd` reads every file of every
   kind (its control: a fixture with a misspelled field must fail); docs.py fails `JSON.parse_string` of a `res://data`
   path outside `src/core/data.gd`; a dev launch logs `Data.problems()`.
5. **Data names code only by a registry key.** Never a `res://` path, a method, a class or a constant. The registry row
   (its `label` and `blurb`) sits in code beside the primitive, and the schema's `ref` points at the registry. *Held by:*
   the schema (`ref` resolves or fails); docs.py fails `res://` or `.gd` in a data string, and fails
   `.call(String(` / `.callv(String(` in `src/` outside an allow-list that only shrinks.
6. **A file earns its place in `data/`.** A table is data when a new row works with no code change, AND at least one of:
   a person or an agent authors instances of it (props, sets, formats, sounds); a second process or language reads it
   (the Python hosts read `data/sounds/`, `data/delivery/`, `data/dolls/`); it is a catalog of many instances of one
   schema (scenes, layouts, types). Otherwise it is a typed `const` in the script that reads it. *Held by:* each kind's
   row in `Data.KINDS` says `why` (`authored`, `shared` or `catalog`); docs.py `check_data_readers` fails a data file named
   by exactly one script and no host whose kind is not `authored` or `catalog`.
7. **One value notation.** Where a number may be drawn or worked out, it is written one of three ways and no other: a
   number; `{"roll": [lo, hi]}`, drawn once per instance from its seed; `{"formula": "..."}`, arithmetic over the names its
   schema row lists, compiled once by `Formula`. A formula has no definitions, loops or state. *Held by:* schema type
   `value` (a formula is compiled as the file is read; an unknown name is an error that names it); docs.py reports a
   formula over 60 characters as a primitive waiting for a name.
8. **Units by type; absent means none.** A length, a time or an angle uses its unit's type (`meters`, `centimeters`,
   `seconds`, `degrees` exist in `data/types.json`). "No limit" is the field left out, never `1000000000.0` or `9.0`. A
   color is `#rrggbb` everywhere. *Held by:* the schema (a `color` must match `#rrggbb`); docs.py `check_layer_bounds`
   extended to fail a number at or past 1e6 in `data/`.
9. **A key that reaches the disk or seeds a draw is frozen.** A salt, a scene's file name, a step's name, a part's key,
   a role: renamed only with a one-time migration of notes and episodes, and a salt never. *Held by:* docs.py writes every
   `salt` and `air_salt` in `data/` to `docs/salts.md`; `--check` fails when a salt listed there is no longer in the data
   (the list only gains lines; taking one out by hand is the deliberate act).

**The test for "this belongs in data"** (concern 2), as one question: *could a new row be added, and work, with no code
change?* If each new row needs a new method, the table is the code's index and stays beside the code.

## 3. Format and schema

### JSON stays. No database.

- **JSON for structure.** Agents write it reliably, Godot and the Python hosts parse it natively, MCP tool arguments are
  already JSON, and it diffs.
- **YAML for words only**: `rules/`, front matter, the defaults snapshot. Long prose reads well there. That split is
  already the practice; rule it.
- **No SQLite or other database.** The data is 15,588 lines (about 8,600 after the layout step below), authored by hand
  and by agents, reviewed as diffs. Nothing measured needs a query or an index. A database adds a GDExtension dependency
  and binary diffs, and removes none of the findings in section 4.
- **No third syntax** (JSON5, TOML): each is a new parser. `MiniYaml` is already 580 hand-written lines.

Two things JSON lacks, fixed without leaving it:

- **Comments.** Every row has a `blurb`, and the schema describes every field. Where a maintainer's note is still
  needed, any object may carry `"//": "..."`; `Data.read` drops `//` keys before checking. (Not `note`: a part's row
  already uses `note` to mean "a note may set this".)
- **Layout.** 45 files are written one scalar per line: a box is eight lines (`data/formats/desk.json:62-69`). One
  formatter writes a value on one line when it fits in 130 columns, else one member per line, tabs, key order kept
  (order is meaning: steps are made in row order). Measured with that rule: **11,112 lines become 4,165** across those 45
  files, with no change in meaning. `docs.py --check` then fails a file not in the layout.

### One schema mechanism: rows, as a part's `FIELDS` already are

Do not import JSON Schema. The system already has a schema language used by 259 rows in 57 parts, by layers, forces and
facets: a row with a `type` from `data/types.json`, a `label`, a `blurb` and a `default`. It lacks three things, and that
lack is why 50 part settings are `map` or `list` with their shape written as prose in a blurb:

| Missing | Added to a row |
| --- | --- |
| Nested shapes | `"type": "record"` with `fields`; `"type": "list"` or `"map"` with `of` (the shape of each element) |
| References | `"type": "ref"` with `to` (a catalog: `roles`, `parts`, `cameras`, `layouts`, `sounds`, `rules`, ...) |
| Variants | `"type": "one_of"` with `by` (the field that says which) and `shapes` (a synth sound by its `play`) |

Plus `required`, `"type": "value"` with `names` (rule 7), and `"type": "told"` for words an agent reads (question Q5).

**Where a schema lives:** in code, as a `const` beside the engine that reads the kind, exactly as `FIELDS` is. By rule 6
a schema changes only when its engine does, so it is code. `Data.KINDS` (in `src/core/data.gd`) names each kind's folder
and its schema's script by path, which contract 11 allows a registry row to do.

**The validator:** `src/core/schema.gd`, about 200 lines, pure:

```gdscript
## What is wrong with [param value] against [param shape], each problem naming its path from [param at]. [param catalogs]:
## name -> the keys a `ref` to it may be.
static func problems(value: Variant, shape: Dictionary, at: String, catalogs: Dictionary) -> PackedStringArray
## [param value] with every default its shape gives filled in.
static func filled(value: Variant, shape: Dictionary) -> Variant
```

**What it documents:** docs.py already renders `FIELDS` rows into `docs/parts.md`. Nested `fields` render as nested
tables, one page per kind. An agent is handed the same rows through `ThingsTools.describe`. Later, one function turns a
shape into JSON Schema for an MCP tool's arguments (`next/typed_data.md`, "Open"), so a tool's words and its check cannot
drift.

**Records stay** (`next/typed_data.md`): the schema checks the dictionary at the edge, `X.of(dict)` makes the typed
record. One unit test per record asserts its fields are its schema's fields (`get_script_property_list`).

### Sketch: a schema and a file that conforms

Today `StatesPart` has a third dialect: `FIELDS` says `states` is a `map`, and a separate `ROW` dictionary with comments
gives the real shape (`src/world/states_part.gd:14-41`). As one schema:

```gdscript
const FIELDS := {
	"states": {"label": "States", "type": "map", "blurb": "Each state, by the act and mark that set it.",
		"of": {"type": "record", "fields": {
			"role": {"type": "ref", "to": "roles", "blurb": "The thing it is fed to, heard from and looked at."},
			"feed": {"type": "key", "blurb": "The name its value is fed to its role by; none: nothing is fed."},
			"values": {"type": "map", "of": {"type": "number"}, "required": true,
				"blurb": "Each word it may be said in and that word's value."},
			"other": {"type": "number", "blurb": "The value of a word `values` does not list; none: such a word is an error."},
			"rest": {"type": "key", "blurb": "The word it stands at before any act; none: the first of `values`."},
			"at": {"type": "seconds", "default": 0.0, "blurb": "How far into its act it changes."},
			"fade": {"type": "seconds", "default": 0.1, "blurb": "How long it takes to change."},
			"ease": {"type": "choice", "options": ["linear", "out"], "default": "linear", "blurb": "How it changes."},
			"sounds": {"type": "map", "of": {"type": "ref", "to": "sounds"}, "blurb": "The sound heard as it changes to a word."},
			"grid": {"type": "toggle", "default": false, "blurb": "It is the world's power."},
			"battery": {"type": "list", "of": {"type": "ref", "to": "roles"}, "blurb": "With `grid`: roles on their own power."}
		}}},
}
```

```json
{"part": "states", "settings": {"states": {
	"lamp": {"role": "lamp", "feed": "lit", "values": {"on": 1, "off": 0}, "rest": "on", "at": 0.3, "fade": 0.18,
		"ease": "out", "sounds": {"on": "lamp", "off": "lamp"}},
	"power": {"role": "keyboard", "values": {"on": 1, "off": 0}, "rest": "on", "at": 0.25, "fade": 0.45,
		"sounds": {"on": "power_on", "off": "breaker"}, "grid": true, "battery": ["tablet"]}
}}}
```

A misspelled `"fade_"` reads: `data/formats/dispatch.json: parts[states].states.lamp has the field 'fade_', which a state
has not (role, feed, values, other, rest, at, fade, ease, sounds, grid, battery)`. The `*` wildcard key in today's
`values` and `sounds` is a grammar inside a key (rule 2); `other` is its field.

## 4. Findings

Counts are from scripts over `data/` at `c40adcf8`.

### A. Languages in data (rules 1, 2, 7)

There are seven notations for "a value that is worked out", and one for control flow:

| # | Where | Notation | Count | Parsed at |
| --- | --- | --- | --- | --- |
| A1 | `data/steps/*.json` | `X:K`, `X:K-1`, `X:*`, `@name`, `X if P`, `[[pred, value]]` | below | `src/note/step_rows.gd:82-112` |
| A2 | `data/scenes/*.json` | `{"of"}`, `{"roll"}`, `if/then/else`, `let`, `repeat/each`, `times/over/plus/wrap/min/max` | `of` 374, `roll` 135, `let` 63, `if` 30, `repeat` 5 | `src/scene/scene_play.gd` (472 lines), `src/motion/show_value.gd` (269) |
| A3 | `data/sounds/dispatch.json`, `table.json` | `"@name"`, `{"draw"}`, `{"times": [..]}`, `{"plus": [..]}`, `{"of", "else"}` | `@` 16, `draw` 9, `times` 6 | `src/world/synth.gd:16-19, 504` |
| A4 | `data/layouts/*.json` | a term is a number, a name, `"-name"`, or a list summed in order; `null` is unbounded; `9.0` is far | 23 negated names among about 140 strings | `src/world/layout.gd:9-11, 59` |
| A5 | `data/types.json:30-31, 41-42` | `sampled`: a range written as the string `lo..hi` | 54 rows typed `sampled` in `src/` | `src/ui/schema_form.gd:243` |
| A6 | acts an agent writes | `Formula`: infix arithmetic in a string | - | `src/motion/formula.gd` (304 lines) |
| A7 | `Roll` rows | `roll: [least, most]` | - | `src/core/roll.gd` |

`Formula` (A6) is the only one with a real parser, a closed function list, a token cap and errors that say why
(`formula.gd:17-24`). It becomes the one notation for arithmetic (rule 7); A3, A4 and A5 are rewritten into it and `roll`;
A2 is frozen.

**A1. The step tables.** `data/steps/table.json`, 1,012 lines, 48 rows:

- It names **64 distinct GDScript methods**: 25 makers (private ones, `_make_*`), 19 predicates, 5 `each` listers and 15
  `@` lists. `StepRows` reaches them with `Object.call` on a string (`step_rows.gd:90,173,179,186,189,196,203`).
- Grammar strings: `:K` on 23 keys; of the 107 strings in `needs`, `needs_when` and `with`, 20 end in `:K`, 2 in `K-1`,
  6 in `:*`, 16 are `@name` and 15 are `X if P`; and 8 rows carry a `*_when` pair list.
- Duplicate facts: the `:K` on a key and the `each` field (16 rows; `step_rows.gd:227` exists to check they agree);
  `"shapes": ["game"]` on 21 rows and the other four shapes listed on 9; `maker`, `takes`, `by`, `rules` identical on 17
  painter rows; `again` on all 48.
- Five `res://src/...` paths (`table.json:122,143,269,402,430`), against contract 5.
- One reader (`src/legacy/bespoke/step_graph.gd:17-19`). The grammar predates the JSON: it was a 271-line script before
  `53fd94a5`. The move kept the grammar and lost the typing.

*New shape:* back to code (plan, step 2), then the graph as a typed function and the grammar deleted (step 10). It
returns to data when the producer is generic (section 6, Pipelines), as rows with no method in them:
`{"by": "painter", "rules": "table/painter", "work": "paint", "per": "cards", "reads": ["plan"]}`.

**A1b. `data/steps/actor.json`**, 530 lines, 28 rows. One reader (`src/likeness/actor_steps.gd:34`). Its keys have no
`:K` while its `needs` do, so `_keyed()` (`actor_steps.gd:103-108`) rewrites every key at load to add the `:K` the walk
wants. Defaults written out: `"settings": []` 20 times, `"version": 1` 14 times, `"env": []` 3 times. The three section
comments of the const are gone. *New shape:* the const it was (step 2).

**A1c. The six small step files** (`audit`, `episode_desk`, `illustrations`, `popup`, `sound`, `world`: 157 lines, 14
rows, one reader each). Their `each`, `when`, `needs` and `asks` name methods of that reader. *New shape:* consts beside
their readers (step 2).

**A2. `data/scenes/orbits.json:36-73`** is a program: `repeat` over `n`, a row that reads its own earlier fields
(`item.p`, `item.terms.0.f`), `if/else` nested three deep, four times. The other 15 scenes are mostly declarative (a
layer, its numbers as ranges, a table to pick from). *New shape:* `curves` becomes a named primitive in code that takes
the `figure` row; the declaration keeps its `fields`, `tables` and layers. The language is frozen: no new operator, and
`repeat`/`each` go once orbits no longer needs them. `next/small_core.md` already found the boundary ("Groups C, D, F and
G stay code, because a port of each adds lines"); this makes it a rule.

**A3, A4, A5.** *New shapes:*

| Now | New |
| --- | --- |
| `"amp": {"times": [0.03, "@hard"]}` (`data/sounds/dispatch.json`, `key`) | `"amp": {"formula": "0.03 * hard"}` |
| `"burst": {"draw": [2400, 3300]}` | `"burst": {"roll": [2400, 3300]}` |
| `"decay": {"times": [{"of": "secs", "else": 0.11}, 0.9]}` | `"decay": {"formula": "secs * 0.9"}`, `secs` defaulting to 0.11 in the play's schema |
| `["-pad_half_w", "-pad_room", "-rad"]` (`data/layouts/desk.json:8`) | `{"formula": "-pad_half_w - pad_room - rad"}` |
| `"z": [null, ["pad_half_h", "pad_room", "rad"]]` | `"z": {"from": {"formula": "pad_half_h + pad_room + rad"}}` (no `to`: unbounded) |
| `[[-9.0, ...], [9.0, 9.0]]` (`desk.json:29-30`) | the side left out |
| `"tall": ["flat", [...]]` (`desk.json:27`: a box list that may hold another list's name) | `"tall": {"with": "flat", "boxes": [...]}` |
| a `sampled` value stored as `"0.2..0.5"` | `{"roll": [0.2, 0.5]}`; the form may still accept `0.2..0.5` typed |

**A8. Two facts in one string** (rule 2):

| Where | Now | New |
| --- | --- | --- |
| `data/figures/kit.json` (8) | `"stand@front"` | `{"pose": "stand", "view": "front"}` |
| `data/formats/desk.json:17-23`, `studio.json` (8) | `"desk_look.seed"`, `"things.placed"` | `{"part": "desk_look", "field": "seed"}`, `{"facet": "placed"}` |
| `data/formats/studio.json:75` | `"at": "camera.foot"` where `at` is elsewhere `[x, y, z]` | `"at": {"of": "camera", "point": "foot"}`, the shape `hands.listener` already has |
| `data/formats/studio.json:590` | `"rules": "table/studio.reader"` | `{"file": "table/studio", "key": "reader"}` |
| `data/formats/letter.json`, `studio.json` | `"agent:writer"`, `"python:music"` in `capabilities` | `{"agent": "writer"}`, `{"python": "music"}` |
| a note's `desk_look.things` (`src/legacy/bespoke/desk_look.gd:44-46`, 17 code sites) | `"kept:<name>"` | `{"kept": "<name>"}`; stored in notes, so a migration: do it with the Sets conversion |
| step keys (`image:back`, `say:close`) | compound names | unchanged: they are file names in every episode on disk (rule 9). They stay opaque, composed and read only by code |

### B. Code named by path or method (rule 5)

- `data/steps/table.json:122,143,269,402,430`: `"resumes": "res://src/legacy/bespoke/..._tools.gd"`. *New:* a key of the
  tool sets' registry.
- `data/facets/camera.json:8`: `{"script": "res://src/motion/camera_follow.gd", "constant": "FIELDS"}`: data reaching into
  a script's constant by name. `data/cards/camera.json:1`: `"panel": "res://src/show/camera_list.gd"`.
  `data/facets/look.json:12,14`: `"rows": "res://data/filters.json#filters"`, a path with a `#` grammar. *New:* keys, the
  paths kept in a const beside `Facets`, as `Format.SCRIPTED` keeps them for formats (`src/format/format.gd:92-103`).
- Every `maker`, predicate and lister in A1.
- **About 38 of the 42 `text` settings are a reference or a choice typed as free text**: `role` (13 parts), `face` (6),
  `camera` (5), and `pace`, `generator`, `layout`, `rules`, `paper`, `surface`. A misspelled `"role": "keybord"` is found
  only when the show plays. *New:* `"type": "ref"` or `"choice"`.
- `docs/design.md` contract 5 says it is "held by docs.py's `format_definitions`". That function reads the definitions
  (`scripts/autodoc/gd.py:356`); it checks nothing. No check fails a path in a definition today.

### C. Structure nothing checks (rule 4)

- **50 of 259 part settings are `map` (41) or `list` (9)**, their shape in prose. The largest in the format files:
  `hands.things` (188 lines of `data/formats/studio.json`), `set.things` (171), `states.states` (64), `hands.takes` (43),
  `set.lights` (41).
- **A format's top-level fields** are documented in 60 lines of header prose (`src/format/format.gd:25-83`) and
  `_read_all` (`format.gd:110-126`) checks only that a definition has a `label` and a `blurb`. A misspelled `"frams"`
  is silent.
- **At least eight ways a kind checks itself:** `Types` rows; `StepRows.FIELDS` and `problems()` (`step_rows.gd:33,
  212-294`); `StatesPart.ROW`; `Format`'s header; `Synth.PLAYS` and its header; `Layout`'s header; `ScenePlay`'s
  `error`; the 47 `sanitize` functions. And `src/` reads a JSON file directly in 133 places.
- **`Registry.rows_at`** reads the disk on every call (`src/core/registry.gd:42`) and, for a path or key that is not
  there, pushes an engine error and returns `{}` (`registry.gd:46-48`). An engine `ERROR:` fails no test (CLAUDE.md), so
  a mistyped path gives an app with an empty table and a green suite.
- **Field documentation far from the data:** `data/figures/sticker_book.json`'s fields are explained in
  `src/legacy/bespoke/sticker_poses.gd:20-25`; `data/sets/desk.json`'s in `desk_look.gd:33-42`.

### D. Conversions judged by rule 6

| File | Lines | Readers | Verdict |
| --- | --- | --- | --- |
| `data/steps/table.json` | 1,012 | 1 | **Back to code.** Each row needs a method. |
| `data/steps/actor.json` | 530 | 1 | **Back to code.** Restore the const and its comments. |
| `data/steps/{audit,episode_desk,illustrations,popup,sound,world}.json` | 157 | 1 each | **Back to code.** |
| `data/figures/sticker_book.json` | 407 | 1 | **Stays**: a catalog (a new pose is a row and a painting, no code), and agents are told its rows. Needs a schema; its 41 `ask` strings are agent words outside `rules/` (Q5). |
| `data/sets/desk.json` | 107 | 1 | **Stays**: a new desk thing is a row and a prop file. It is the first piece of the Sets conversion; needs a schema. |
| `Glass.canvas`, `PageShot.arc`, `Manuscript.SENTENCE_END`, `PenPace` | - | - | **Good, keep.** One implementation each, in code where behavior belongs. |

### E. Facts written twice (rule 3)

- The `world` and `environment` parts of `data/formats/desk.json` (lines 33-112) and `data/formats/letter.json`
  (lines 32-111) have identical settings, 68 lines. `book.json` and `notebook.json` share a 27-line `world`. *New:* the
  place is a set (`data/sets/desk.json` gains `world`, `environment` and `lights`), and each format names it:
  `"set": "desk"`.
- "Which face of which thing" is spelled per device: `clock.role/face`, `radar.role/face`, `tablet.role/face`,
  `browsing.role/face`, `screen.role/face/point`, `terminal.screen/role`, `receiver.role/sdr_role`. *New:* one shape,
  `{"of": role, "face": face}`, owned by the Screens engine.
- **How long the voice takes over a word is five constants with four values:** 0.38
  (`src/legacy/bespoke/episode_desk_part.gd:91`), 0.32 (`book_hand_part.gd:491`), 0.38
  (`src/reading/reading_plan.gd:54`), 0.45 (`src/world/pen_pace.gd:38`), 0.52 (`src/legacy/bespoke/table_prompts.gd:397`).
  This is the "voice's rests" item, wider than the two the request names.

### F. Units and sentinels (rule 8)

- `"plan_ahead": 1000000000.0` at `data/formats/desk.json:117`, `letter.json:115`, `notebook.json:82`.
- Colors: 181 written `#rrggbb` (as `data/types.json:35` says), 25 written `[r, g, b]` under `color`, `ink`, `ambient`,
  `background` in the formats.
- 90 of 259 part settings are a bare `number`; many are meters, seconds or degrees by their blurb.
- Centimeters and meters in one file: `episode_desk.table.things[].at` is centimeters (`desk.json:165-168`; its row's
  blurb says so, `src/legacy/bespoke/episode_desk_part.gd:41`), the `world` beside it meters.

### G. What the ratchet misses

`LEGACY_MOST` counts scripts. Nothing reports lines in `legacy/bespoke`, `world/` or `data/`, so "each conversion deletes
more than it adds" (`next/bespoke.md`) is unmeasured. `next/small_core.md` rules out line caps on folders; a REPORT is not
a cap (plan, step 1).

## 5. The plan

### Questions for the author first

The executor stops at each of these before the step that depends on it. Recommendations are given; the plan below assumes
them.

- **Q1. Do the step tables go back to code now** (step 2), returning to data only when the producer is generic?
  *Recommended: yes.* It reverses part of this morning's commits. The alternative keeps 1,699 lines of JSON that name 64
  methods.
- **Q2. Does the step graph become a typed function** (step 10) instead of the string grammar? *Recommended: yes.* It is
  the grammar the author found hard to read. Fallback: keep the consts and the grammar as they were before `53fd94a5`.
- **Q3. One value notation, `roll` and `formula`** (step 9), with `Formula` moved to `core/`? *Recommended: yes*, one
  family at a time, each judged by its own tests sample for sample. Scenes are frozen, not rewritten.
- **Q4. Schemas as rows in code beside each engine**, not JSON Schema and not files in `data/`? *Recommended: yes.*
- **Q5. Agent words inside data rows** (`ask` in `sticker_book.json`, 48 strings; `next/bespoke.md` leaves the deck's
  catalogs "still to be decided"). *Recommended:* the row stays whole in `data/`, the field is typed `told`, and
  `check_words` reads `told` fields as it reads `rules/`. Splitting a row between `data/` and `rules/` makes parallel
  tables keyed alike, which `Registry`'s header forbids.
- **Q6. Reformat every data file once** (step 3)? A 45-file diff with no change in meaning. *Recommended: yes, as its own
  commit*, so every later diff is readable.
- **Q7. `LEGACY_MOST` by lines as well as scripts**, and a lines report in `docs/structure.md`? *Recommended: yes.* No cap
  on any other folder.
- **Q8. The voice's pace: which number?** Five constants, four values (finding E). *Recommended:* one constant on the
  spine, read by all five, starting at 0.32 for sizing rests (the quick reader is the safe side of "never behind") and
  the kept voice's measured pace (`SpineState.kept_pace`) once words are heard. The `--audit` matrix decides; if it moves
  the wrong way at 0.32, stop and ask.

### Rules for the executor, every step

- No git writes. Each step ends in a state worth one commit; say so and stop for the author to commit.
- After every GDScript edit: `compile_check`. After a new `class_name`: `parse`. At a step's end: the tests it names, then
  `python docs.py` and `python docs.py --check`.
- Never rename a salt, a scene's file, a step's name or a part's key. If a step seems to need it, stop and ask.
- A change to what a note or an episode stores on disk needs a one-time migration; stop and ask before writing one.
- Parity before deletion: where a step replaces a reader, a scratch probe runs old and new over the same inputs and
  compares, and only then is the old deleted. The probe is not kept.
- If a step's diff adds more lines than it deletes and the step does not say it will, stop and say so.

### Steps

**Step 1. The rules and the measure.**
- *Files:* `scripts/autodoc/design.json`, `scripts/autodoc/maps.py`, `scripts/autodoc/checks.py`, `next/bespoke.md`.
- *Done:* the nine rules of section 2 added to `contract`, each `held` by nothing yet (design.md then prints "review
  keeps it"); each later step fills in its check. `LEGACY_MOST` holds lines beside scripts (`{"legacy/bespoke": [151,
  82045]}`), both only falling. `docs/structure.md` gains three numbers: lines in `legacy/bespoke`, `world`, `data`.
  `next/bespoke.md` gains "generic first, data second" and rule 6's question in "How a family is converted".
- *Deleted:* nothing. This step adds about 60 lines; say so.
- *Checks:* `python docs.py --check`; the control of `_legacy_problems` extended to lines.
- *Ask:* Q7.

**Step 2. The step tables back to code.**
- *Files:* `src/likeness/actor_steps.gd`, `src/legacy/bespoke/step_graph.gd`, `src/export/audit_steps.gd`,
  `src/legacy/bespoke/episode_desk_rows.gd`, `src/format/illustration_panel.gd`, `src/legacy/bespoke/popup_rows.gd`,
  `src/music/sound_card.gd`, `src/legacy/bespoke/world_rows.gd`, `data/steps/*` (deleted), `next/bespoke.md`.
- *Done:* each `static var X: Dictionary = Registry.rows_at(...)` becomes `const X := {...}` again. For the actor, take
  the const as it was, comments included: `git show c40adcf8^:src/likeness/actor_steps.gd` (a read; no git write). For
  the table and the six small files, the rows have changed since (`again`, `shown`, paths), so write the const from the
  JSON as it is now, a row on one to three lines, 130 columns. `StepGraph.shown()` reads a const `SHOWN`. The five
  `resumes` paths stay paths: in code a path is allowed.
- *Deleted:* 8 files, 1,699 lines of JSON. Added: about 430 lines of const. Net about -1,270.
- *Checks:* `compile_check`; `tests/legacy/bespoke/step_graph_unit.gd`, `tests/likeness/actor_steps_unit.gd`,
  `tests/note/made_steps_unit.gd`, `tests/export/audit_steps_check.gd`; `docs.py --check`.
- *Ask:* Q1 first. Stop if any row of a JSON file differs from what its reader expects once it is a const (a `const`
  container is read-only, as `rows_at` made it; if a reader writes into one, that is a bug to report, not to work round).

**Step 3. One layout for every data file.**
- *Files:* a formatter in `scripts/autodoc/` reached as `python docs.py --format-data`; every `data/**/*.json`.
- *Done:* the layout of section 3: tabs; a value on one line when the line fits 130 columns, else one member per line;
  key order kept; numbers written as they were (never `1.0` to `1`); `ensure_ascii` off. `--check` fails a file not in
  the layout. Run it over `data/`.
- *Deleted:* about 6,900 lines (11,112 to about 4,165 across the 45 expanded files, less what step 2 already removed).
- *Checks:* a scratch script loads every file before and after and compares the parsed values for equality: zero
  differences. `docs.py --check`. `scripts/check.sh --for` the change.
- *Ask:* Q6. Stop if any file's parsed value differs.

**Step 4. `Schema` and `Data`.**
- *Files:* new `src/core/schema.gd`, `src/core/data.gd`, `tests/core/schema_unit.gd`, `tests/core/data_unit.gd`;
  `src/core/registry.gd`, `src/format/format.gd`, `scripts/autodoc/checks.py`, `scripts/autodoc/pages.py`.
- *Done:* `Schema.problems` and `Schema.filled` (section 3) over the types of `data/types.json` plus `record`, `list`,
  `map`, `ref`, `choice`, `one_of`, `key`, `told`. `Data.KINDS`, `Data.read(kind, key)`, `Data.keys(kind)`,
  `Data.problems()`; read once and held, `//` keys dropped. `Format._read_all` and `Format.assemble` go through them: a
  `const SCHEMA` for a definition's top level (the header prose of `format.gd:25-83` becomes its rows' blurbs), and each
  part's settings checked against its `FIELDS`. Every remaining `Registry.rows_at` caller (`filters`, `tonemaps`,
  `delivery`, `sticker_book`, `sets/desk`, `facets`) moves to `Data.read` and `rows_at` is deleted. docs.py renders a page
  per kind.
- *Deleted:* `Registry.rows_at` and `_freeze` (20 lines), `assemble`'s own unknown-setting loop, the header prose now in
  rows. This step adds about 350 lines and deletes about 120: it is the one investment, repaid by steps 5, 6 and 12.
- *Checks:* `schema_unit` (each type, each with a control that must fail); `data_unit` (every file of every kind has no
  problem; control: a fixture with a misspelled field, a wrong type and a dangling `ref` each fail);
  `tests/format/format_parts_check.gd`; `compile_check`; `docs.py --check`.
- *Ask:* Q4. Stop and list, without fixing, every problem `Data.problems()` finds in the shipped files: each is a
  latent bug the author should see.

**Step 5. Part settings get their shapes.**
- *Files:* the 57 part scripts' `FIELDS` (`src/world/*_part.gd`, `src/legacy/bespoke/*_part.gd`), `data/formats/*.json`,
  `src/world/states_part.gd`.
- *Done, in this order, a commit each:* (a) the `text` rows that are references or choices become `ref` with their
  catalog or `choice` with their options; (b)
  the 50 `map` and `list` rows get `of` and `fields`, largest first (`hands.things`, `set.things`, `states.states`,
  `set.lights`, `hands.takes`); `StatesPart.ROW` is deleted for the shape; (c) section 4's A8 rows that live only in
  definitions (`episode_own`, `at`, `rules`, `capabilities`); (d) section F: `plan_ahead` left out where it is 1e9 with
  "none" meaning no limit, the 25 `[r, g, b]` colors as `#rrggbb`, bare `number` rows given their unit's type.
- *Deleted:* `StatesPart.ROW` and its merge; each part's hand checks of its own maps as the schema takes them over; the
  `get_slice`/`split` readers of the rewritten strings. Expect a small net fall per commit; report each.
- *Checks:* `data_unit`; `tests/world/states_unit.gd`; `tests/format/format_parts_check.gd`; the checks of each format
  touched (`tests/legacy/bespoke/dispatch_check.gd`, the Studio and desk checks by `scripts/tests_for.py`).
- *Ask:* stop at any color whose `[r, g, b]` has a component over 1 (an HDR value `#rrggbb` cannot hold): leave those and
  list them. Stop before changing `kept:` (it is in notes on disk).

**Step 6. Paths out of data.**
- *Files:* `data/facets/camera.json`, `data/facets/look.json`, `data/cards/camera.json`, `src/core/facets.gd`,
  `src/show/facet_card.gd`.
- *Done:* `script`+`constant`, `panel` and `rows: "res://...#key"` become keys; the paths live in one const beside
  `Facets`. docs.py `check_data_language` lands here with rules 2 and 5's patterns, its `FROZEN` list holding
  `data/scenes/`, `data/sounds/` and `data/layouts/` until steps 9 and 11.
- *Deleted:* the `#` splitting in `Facets` (`src/core/facets.gd:74-75`).
- *Checks:* the facet and card tests (`tests/core`, `tests/show` by `tests_for.py`); `docs.py --check` with the new
  check's control.

**Step 7. The pen's paces as one pace** (agreed).
- *How the rules shape it:* the pace's numbers are typed rows of the pen part (`ahead` in words, `blank` in seconds,
  `travel`), each with its unit. A difference that is behavior is a `choice` among named primitives, never a flag that
  names a format: `due: "as_said" | "ahead" | "gated"`, not `is_letter`. If the three paces do not reduce to one
  algorithm with numbers and two or three such choices, keep the piece that differs as a named primitive in
  `src/world/pen_pace.gd` and say so; do not grow a table of conditions. `"pace": "episode"` and `PenPart.PACES`
  (`src/legacy/bespoke/pen_part.gd:34, 45-50`) go: the key that picks a script is gone with the scripts.
- *Files:* `src/world/pen_pace.gd`, `src/legacy/bespoke/pen_part.gd`, `data/formats/{desk,letter,notebook}.json`;
  `desk_pace.gd`, `episode_pace.gd`, `letter_pace.gd` deleted.
- *Deleted:* 417 lines in three scripts; `LEGACY_MOST` to 148.
- *Checks:* `tests/legacy/bespoke/episode_desk_check.gd`, `letter_check.gd`, `tests/format/notebook_check.gd`, and
  `episode_desk_look_probe.gd --audit 1` before and after: never behind, never ahead, never lurching.
- *Ask:* stop if the audit matrix worsens on any row, with the before and after.
- *Order:* independent of steps 4 to 6. It may run first if the author wants it sooner; it needs only step 3 behind it.

**Step 8. The voice's rests as one rule** (agreed).
- *Done:* one constant for the voice's seconds a word, on the spine, read by the five sites of finding E. One model of
  the nib's travel between writes: the book hand's, which times each way; the desk's `voiced`
  (`episode_desk_part.gd:312`) and the book hand's (`book_hand_part.gd:503`) both hand their writes to `PenPace.rests`
  through one function of the spine.
- *Deleted:* one `voiced` body's rest sizing and four constants.
- *Checks:* the same tests and audit as step 7, plus the pop-up book's (`PopupPart.voiced` reads rests through
  `FormatWalk`).
- *Ask:* Q8.

**Step 9. One value notation.**
- *Files:* `src/motion/formula.gd` moved to `src/core/` (the author gives the `git mv`), `src/core/schema.gd` (type
  `value`), `src/world/layout.gd`, `data/layouts/*.json`, `src/world/synth.gd`,
  `data/sounds/{dispatch,table,environment}.json`, `src/ui/schema_form.gd`, `data/types.json`.
- *Done, a commit each:* (a) `Formula` to `core/`, type `value` in `Schema`; (b) layouts: terms become formulas, `null`
  and `9.0` sides are left out, `Layout.value` compiles once per recipe; (c) sounds: `@name`, `draw`, `times`, `plus`,
  `of/else` become `roll` and `formula`, compiled as the set is read, draws kept in the order written; (d) `sampled`
  stored as `{"roll": [lo, hi]}`.
- *Deleted:* `Layout.value`'s term walk, `Synth._val`'s cases (`synth.gd:504`), the `..` parse in the store.
- *Checks:* `tests/world/layout_unit.gd`; `tests/legacy/bespoke/dispatch_sounds_unit.gd` and
  `tests/audio/synth_voices_unit.gd` sample for sample; the desk, Dispatch and table set checks. A parity probe per
  commit: every term and every recipe number worked out the old way and the new, equal to the last bit.
- *Ask:* Q3. Before (c), read `hosts/music/sound_sets.py`: if a Python host works out any of these notations, stop and
  ask (a grep found no `@` there; `draw` and `times` were not checked). Before (d), stop: `lo..hi` strings are stored in
  notes, so it needs a migration.

**Step 10. The step graph as typed code.**
- *Files:* `src/note/step_rows.gd` (replaced by a small `StepPlan`: a list of `Step` records, each a name, its row's key,
  its needs), `src/legacy/bespoke/step_graph.gd`, `table_episode.gd`, `table_producer.gd`, `src/likeness/actor_steps.gd`,
  `src/note/made_steps.gd` and the six small users.
- *Done:* each show has one function that lists its steps for an episode, in order, each with what it needs: an `if` for
  `when`, a `for` for `each`, a list built in code for `needs`. The producer makes a step by a `match` on its row's key
  that calls the maker directly. The rows keep only what describes a step: `label`, `blurb`, `group`, `by`, `rules`,
  `again`, `shown`, `local`, `resumes`.
- *Deleted:* the grammar and the reflection: `needs_of`, `_applies`, `_keeps`, `_ask`, `_chosen`, `maker_of`,
  `problems` (about 250 of `step_rows.gd`'s 306 lines); `ActorSteps._keyed`; from the rows, `shapes`, `when`, `unless`,
  `each`, `of`, `keep`, `with`, `needs`, `needs_when`, `maker`, `maker_when`, `takes`, `finish`, `rules_when`.
- *Checks:* a parity probe first: for a fixture episode of each of the five shapes and an actor folder, the old walk's
  steps and each step's needs equal the new function's, in order. Then `step_graph_unit`, `actor_steps_unit`,
  `made_steps_unit`, `tests/scene/timeline_check.gd`, `--episode-check` on a kept episode.
- *Ask:* Q2. Stop at any step whose order or needs differ.

**Step 11. Scenes: one primitive, and the language frozen.**
- *Files:* `data/scenes/orbits.json`, `src/scene/layer.gd` or the elements layer that draws `harmonograph`,
  `src/scene/scene_play.gd`, `scripts/autodoc/checks.py`.
- *Done:* orbits' `curves` are made by a named primitive handed the `figure` row, drawing from the generator in the
  order the declaration drew. `repeat`/`each` and `item` leave `ScenePlay` if nothing else uses them (starfield or
  voxel_blocks may: count first). docs.py fails an operator in `data/scenes/` that is not in the list as it stands.
- *Deleted:* 40 lines of `orbits.json`; `ScenePlay`'s repeat if unused.
- *Checks:* `tests/scene/scene_play_unit.gd`; `tests/legacy/scenes/declared_match_probe.gd` for orbits at three seeds:
  the same params and layers as before.
- *Ask:* stop if a seed draws differently: the same seed must play the same show.

**Step 12 on. The families**, each by `next/bespoke.md`'s four steps plus rule 6's question, smallest proof first:

| Order | Family | Lines in `legacy/bespoke` | Why here |
| --- | --- | --- | --- |
| 12 | Sets: the desk as a set file both formats name | part of 10,869 | Removes finding E's 68 duplicated lines; `data/sets/desk.json` already exists |
| 13 | Screens: a face's program from a registry | 16,022 (Dispatch and its devices) | Six devices differing by nouns and numbers: the best ratio of deletion to risk |
| 14 | Sheets, as a part shape of a thing | part of 8,174 and 10,869 | Three shaders, one curl |
| 15 | Cards: each format's own rows onto `PartRows` and the schema | 3,385 in nine `*_rows.gd` scripts | Possible only after step 5 gives settings their shapes; judge each file |
| 16 | Acts: cards, deck, dice, hands as laws | 15,005 | Mostly moves code; see section 6 |
| 17 | Pipelines: the producer generic, then its steps return to data | 19,439 | Largest and last; rule 6 is met only when no row needs a maker |

Each family's step ends with the lines report of step 1 in its commit message for the author: legacy down, and `world`
plus `data` up by less.

## 6. The engines

**The interface already exists: it is `FormatPart`** (`src/format/format_part.gd`). An engine is a part in `world/` whose
`FIELDS` is a whole schema, which compiles its rows once into typed records, and whose frame reads fields. What is missing
is not an interface: 28 of the 57 parts are particular things. So the unified interface every engine exposes is three
things, and no more:

| What | How |
| --- | --- |
| What its data may say | `const FIELDS` (a schema: section 3), rendered to its docs page and handed to agents |
| Its data compiled once | `X.of(checked: Dictionary) -> Record` where it enters, as `StatesPart.State` is made |
| Its part of a frame | the `FormatPart` hooks it needs (`took_parts`, `took_document`, `advance`), a function of show time |

**The line between data and code.** Data: which thing, how many, how big, where, what color, when (a mark in the script),
which primitive, its numbers. Code: how it moves, solves, lays out, sounds; anything with a branch, a loop or state. They
meet at a registry of named primitives and at a formula over named numbers, nowhere else. **A mechanism becomes an engine
when three uses differ only by nouns and numbers** (three paces, three sheets, six screens). With two, leave it.

| Category | Verdict | Its data | What it exposes | Expect |
| --- | --- | --- | --- | --- |
| **Things** | Keep. | A prop file; one schema with `one_of` by shape | `Props.build`, `PropRig.feed(name, value)`, `where(point)`, `face(name)` | `props.gd` is 6,182 lines: `Props.sanitize` shrinks as the schema takes its checks |
| **Sheets** | **Merge into Things.** A sheet is a part shape with a bend law, not an engine and not a kind of data. | A part's `shape: "sheet"` and its `bend` numbers | One shader, one bend function | Three shaders to one |
| **Sets** | Keep. It takes the fixed table, the catalogs, the light recipes, and a place's `world` and `environment`. | `data/sets/KEY.json`: things, a layout recipe, lights, air | `SetPart.stand(set, seed) -> Stood` | Fixes finding E |
| **States** | Keep as it is. It is the model for the rest: 376 lines, rows in, a record out. | A format's `states` | `feeds(t)`, `sounds`, `looks_for` | Done |
| **Acts** | Keep, and be honest: a law is code. Moving the shuffle (`deck_shuffle.gd`, 2,909 lines) into `world/` as a law deletes nothing. What becomes data is the vocabulary: verb to law and numbers. | A format's verbs (`hands.takes`), an episode's acts | `Work` laws, `WorkMember` | Small. Convert a family only when a second show needs its law |
| **Writing** | Keep. One pace (step 7). | The pen part's numbers | `PenPace.path`, `PenWay` | 417 lines |
| **Screens** | Keep. A screen is a thing's face running a program from a registry (text grid, scope, flaps, waterfall, browser, live view). | On the thing: `face -> {program, its numbers}` | `Glass.canvas`, a program's `draw(t, feeds)` | Largest clean win: about 7,700 lines of device parts |
| **The eye** | Keep. | Camera rows, `sights` | `CameraFollow`, `PageShot` | Small |
| **The spine** | Keep. It owns the voice's rests and pace (step 8) and hands marks to the others. | A part's marks | `ScriptGrammar`, `marks_named`, one `rests` | One `voiced`, not four |
| **Sound** | Keep. One value notation (step 9). | `data/sounds/KEY.json`, `one_of` by `play` | `Synth`, `PLAYS` | `_val` gone |
| **Pipelines** | Keep, last. Generic means a step is `{by, rules, work, per, reads, writes}` with `work` one of a few kinds (write, paint, check, a named local primitive) and no maker of its own. | Then, and only then, `data/pipelines/KEY.json` | `ShowProducer`, `KeptSteps` | The 25 makers the rows name in `table_producer.gd` (3,825 lines) to a few kinds |
| **Cards** | Keep. With nested schemas one form can draw what nine `*_rows.gd` scripts draw. | `data/cards/`, facets | `SchemaForm.bound`, `PartRows` | Up to 3,385 lines, judged per file |
| **Data** (new) | **Add**: it is the missing engine under all the others. | - | `Schema`, `Data`, `Formula` in `core/`, about 600 lines with `Formula` | Replaces 133 direct reads over time |

Twelve categories become eleven engines and one foundation. The total falls only if `world/` grows by less than
`legacy/bespoke/` shrinks, which is why step 1 reports all three numbers and why Acts and Pipelines come last: they are
where code would move without shrinking.
