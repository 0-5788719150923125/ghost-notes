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

{{! An interrupted run picked up where it stopped, on its own session. }}
# resume

The previous run was interrupted before finishing.{{#extra}} The user has additional context:
"{{extra}}"{{/extra}} Please pick up exactly where you left off and complete the work.
