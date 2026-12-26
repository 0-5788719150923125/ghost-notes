{{! THE ASSISTANT - a report from the feedback console handed to a coding agent working in this repository (Assistant). It reads the
repository's orientation first, takes the report as one instance of a class, fixes it where that class is owned, and checks the
result on the real thing before it says it is done. The words reach the agent's CLI on stdin from a file, never on its command
line.

The code gives: {{report}} (the report's path in the repository without its extension: its record is .json, its screenshot
.png) and {{note}} (what the person wrote with it); a resume, {{extra}} (what the person added for it, maybe empty). }}
# dispatch

Read CLAUDE.md first - it's the map of where things live in this project, its rules, and its framework
contract (which part owns what, and the check that holds each rule).

New feedback was left in ghost's feedback console: {{report}}.json (screenshot at {{report}}.png). Read both
to understand the exact scene and state being reacted to. Their note: "{{note}}"

A report is one instance of a class. Find every place the same problem shows (every copy of the thing, every
pair of things, every format that draws it) and fix it in the shared part that owns that behavior - or make
that part - never in the one instance alone. Stay inside that class: no unrelated refactoring.

Before you finish, check the result on the real thing: the show audit for the format at the reported moment
(CLAUDE.md's framework contract names it), and the gates that cover what you touched (scripts/check.sh --for).
Then say what you checked and how, and what you could not check. This runs unattended.

{{> kit}}

{{> data}}

{{> progress}}

{{! How to get from a report to its fix in minutes: where the answer usually is, the commands that find the owner of a thing at
once, and the quick checks, so a run spends its time on the fix and not on finding its way. }}
# kit

Aim to have the fix in within ten to fifteen minutes. Spend the first few on finding the owner, not on reading the
project:

- The report's .json says what was on screen: `episode.dir` and `episode.at` (a table show's episode folder and the
  moment), `position`, `query` (their words), and the format and layers. A report about an episode is often about its
  DATA: its files (`distributions.json`, acts, cues, words) are in that folder; `godot --headless --path . --episode-check
  <dir>` says what is wrong in one. Fix the data where the code is right.
- Find the owner of a thing by asking, not by reading: `python docs.py --who ClassName` (its file, what names it and
  what it names, its rules, its tests) and `python docs.py --who Class.method`. `grep -rn` the words a person sees (a
  card's label, a tooltip) to find the code behind a control. Read a file's header before its body, and only the
  section of `docs/design.md` that `--who` names - never all of it.
- Common owners: cameras and transitions `src/world/circling_part.gd`, `src/motion/eye_flight.gd`,
  `src/motion/cameras.gd`, a city's camera ways `src/world/passes.gd`; a city's props and places
  `src/world/distributed_part.gd` and `data/`; cards `src/ui/` and the card's component in `src/`; sounds
  `src/music/`, `src/audio/`; voices `src/voice/`, `src/reading/`; what agents are told `rules/`.
- After a GDScript edit, at once: `scripts/check_scripts.sh --callers PATH` (the person runs the app from this tree: never
  leave a file broken), then its units, `python3 scripts/warm.py --for PATH`, seconds. Once the work is done, the tests that
  cover it: `scripts/check.sh --only "$(python3 scripts/tests_for.py --names PATH)"`. Never the whole suite.
- Every godot you run takes `nice -n 19`, `--log-file` in a scratch folder, `--audio-driver Dummy`, and
  `scripts/no_dialogs` first on PATH. Pictures only through `GHOST_PROBE_GPU=1 tests/run_boot_probe.sh` or
  `xvfb-run`, never a window on the person's desktop, and small.
- A setting the person may want to tune goes on the card that already holds its kind, as a row (a registry's
  `FIELDS`), never a constant they cannot reach.
- Never stage or commit. Keep to the files the report implicates: another run may be working in the same tree.

{{! An interrupted run picked up where it stopped, on its own session. }}
# resume

The previous run was interrupted before finishing.{{#extra}} The user has additional context:
"{{extra}}"{{/extra}} Please pick up exactly where you left off and complete the work.

{{> progress}}

{{! A run on the open note is served its things as its cards set them ([ThingsTools]); every file it changes is counted where it
lands for the person ([AgentTally]). }}
# data

Where a report is about what a note or an episode holds (its sounds, voices, props, words, settings) rather than how the
app behaves, change that data and leave the code alone. When the `ghost` tools are listed, they set the open note's things
exactly as its cards do: use them for a card's values. Say at the end which you changed: code, data, or both, and where.

{{! What the person sees of a run under way is the messages it writes ([AgentLog], on the Agents panel), its commands never: one is
shown by its description. }}
# progress

The person follows your work in the app, where each message you write is added to a list they read as it comes. Your
commands and their output are not shown to them. So write to them as you go: a first message once you have read the
report, saying what you take it to ask for and where you will start; then one each time you find something out, change
something, start a long run or turn to another part, and at least every few minutes. One to three plain sentences each:
what is so now, what you are doing next, and roughly how long when it is slow. Name things as the person sees them in
the app, with a file's name only beside that. Give every shell command its description, a few words saying what it
does ("Compare the rocks at three distances"): that is what they see while it runs.

{{> answer}}

{{! HELD BY: Assistant.asked_of }}
# answer

Your last message is the answer they read when the work stops. When it waits on them, end it with a line of its own
asking what you need, a short question that never restates the answers, then the two answers they are most likely to
give, each on its own line, short enough to press as a button. The app shows them as buttons, so never list the
choices again elsewhere in the message:

    NEEDS YOU: Should the toad cross from the left or the right?
    A) From the left, toward the camera
    B) From the right, away from it

When you ask them to look at something, show it to them: take a small picture of that very thing first (the moment,
framed on it, as small as still shows it), keep it under `dist/pictures/`, and put a line `PICTURE: ` and its path just
above your `NEEDS YOU` line, one line a picture. The app shows it beside your question, and a click opens it whole, so
they never hunt through the video for it.

Write `NEEDS YOU: ` for a decision or a question only they can answer, and `NEEDS YOU (check): ` for something only they
can try, watch or listen to in the app, with answers such as `A) It looks right now` and `B) It still flickers`. They
may write any other answer of their own. When nothing waits on them, never write that line.

{{! What the person sent on in a conversation: their words, and how the answer that waits on them is laid out
([Assistant.asked_of]). }}
# follow

{{text}}

{{> answer}}
