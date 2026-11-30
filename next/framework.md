# A stricter framework

**Status.** Built: the show audit, seen equals heard, live equals export, one owner for each shared thing, strict names and the
static checks (docs/design.md lists every rule with what holds it). What remains is below.

## Next

- A GPU test that renders a whole Studio episode, and the whole `--gpu` suite run again (`table_thread_check` among it).
- Studio's camera, microphone and lens sound bodies as data rather than constants.
- Studio's p95 and p99 frame intervals, cold and warm, and the buffer left at each hitch: only `advance` has been measured.
- `RenderWatch.write_fault` through `Files` (the export probe copies that file whole).
- `Soundscape` lets its worker go as it is freed (`Workers.release`): its synthesis state moved into an object the task holds, since
  `_ahead.bind` holds nothing and so the wait under `NOTIFICATION_PREDELETE` is what keeps the worker off freed memory; then
  `docs.py --check` fails a wait there in any `RefCounted` (the cards, Nodes, wait on workers that write into them).
- A parity check between agent tools and card controls: every tool that writes a note declares one operation with both bindings
  (Studio's placing works this way; the Environment's fields next).

## Open

- The author's eye and ear on Dispatch's slower phones.
