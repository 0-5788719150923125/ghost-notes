# A stricter framework

**Status.** Built: the show audit, seen equals heard, live equals export, one owner for each shared thing, strict names and the
static checks (docs/design.md lists every rule with what holds it). What remains is below, and the rules that make a format's
data as checkable as code ("Data checked as code").

## Next

- A GPU test that renders a whole Studio episode, and the whole `--gpu` suite run again (`table_thread_check` among it).
- Studio's camera, microphone and lens sound bodies as data rather than constants.
- Studio's p95 and p99 frame intervals, cold and warm, and the buffer left at each hitch: only `advance` has been measured.
- `RenderWatch.write_fault` through `Files` (the export probe copies that file whole).
- A parity check between agent tools and card controls: every tool that writes a note declares one operation with both bindings
  (Studio's placing works this way; the Environment's fields next).

## Data checked as code

A format made of parts trades the compiler's checks for strings: a question asked by name (`Format.asked`), a part reached by
key (`Format.part_by`), dictionaries with string keys, and behavior that follows a definition's order. Each of these should be
as checkable as the script it replaced. The rules, each with what would hold it:

- AN UNANSWERED QUESTION IS AN ERROR - built at run time: `Format.asked` says once an ask of a question with no row, with the
  wrong count, or required (`optional: false`) and answered by nothing; an optional one takes the asker's fallback. Held by
  `strict_names_unit` (and every literal ask in src/ has a row).
- EVERY QUESTION IS A ROW - the registry built (`Format.QUESTIONS`: each question's `label`, `blurb`, `args` and whether it is
  `optional`), and `docs.py --check` fails before anything runs an ask of a question with no row, a required one a part of a
  definition asks that no part of it answers, and two parts of one definition answering a question asked (`check_framework`).
  Next: the rows say who answers and whether two may, an answer's arity checked against its row; `docs/parts.md` lists them. The questions a part asks by `Format.answerer` (the book's `book_*`, the desk's
  `desk_*`, the pen's `page_*`, the format's `the_*`) are rows too, their counts the asker's own.
- ORDER IS WRITTEN, NEVER IMPLIED. Where a definition's order decides something - who answers first, whose card the Format card
  shows, which part's frame runs before another's - the definition says it (an `answers` or `card` naming the part, a `before`
  or `after`), and `docs.py --check` fails two parts that would answer one question with no order written. Holds it:
  `check_framework` over `data/formats/`.
- THE HOT PATH IS TYPED. What is worked out every frame reads typed objects and packed arrays, built once from the data; rows
  describe what to build, never what runs per frame (no Dictionary lookups by string, no `Callable` made, no formula
  interpreted in a frame function). A law as formula terms (`VerbLaws`) is compiled once to its evaluator. Built: `docs.py`'s
  `check_hot_path` reads the frame functions `FRAME_HOOKS` names (`_process` and `_physics_process` but a panel's, a part's
  `advance` and `pose`, `Work.tick` and its members', a scene's and a layer's `update` and draw, the rigs a part ticks) and
  every function of their class they call outside what runs only as data arrives (a change test, a memo's hit or fill, a slot
  taken and emptied, a `while` or a `for` draining what is pending, a cut or a seek), and fails a read by a string literal
  (`d["k"]`, `.get("k")`, `.has("k")`, `"k" in d`, `setting("k")`) of anything but a dictionary the function built, a `Callable`
  made and a parse (`Expression`, `Formula.compile`, `JSON.parse_string`). What a frame still reads by name is `HOT_PATH` in
  `scripts/autodoc/maps.py`, each function with its count, and the list only shrinks; most of it is `world/`'s, an act's entry
  read by its keys (`Work`, its members, `Drifts`). Next: a cost budget per part on `tests/work_clock.gd`; a call followed into
  another class by its typed receiver, as the rigs are now by a row.
- DATA EARNS ITS KEEP. A row, a question or a part exists where more than one thing reads it or an agent writes it; one with a
  single reader and a single writer stays code in the part that owns it.

## Open

- The author's eye and ear on Dispatch's slower phones.
- Which of the remaining data-checked-as-code rules comes next: the registry's static check catches a second answerer and a
  definition missing a part before anything runs.
