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

{{> progress}}

{{! An interrupted run picked up where it stopped, on its own session. }}
# resume

The previous run was interrupted before finishing.{{#extra}} The user has additional context:
"{{extra}}"{{/extra}} Please pick up exactly where you left off and complete the work.

{{> progress}}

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
