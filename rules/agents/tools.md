{{! THE TOOLS EVERY AGENT IS SERVED - what is said the same whatever the role (AgentToolset, AgentTools, TextTools).
The text's own tools are this file's `tools`, `instructions` and `replies` (TextTools): every writer works on its text with them,
and a designer's toolset stands beside them (a sound's, an ornament's, a delivery's). The parts after them are said by every
toolset (`unknown_tool`, AgentToolset) and by ghost's tool server (AgentTools), before a call reaches a toolset or after it.

The code gives: `has_note` (the text stands beside the note's words: `read_note` is offered), `has_actors` with {{actors}} (the
text is spoken and the Dex keeps actors: `actor_lines` is offered) and {{actor}} (the first of them); the rest each part's own
comment says.

THE TEXT'S OWN TOOLS (TextTools), each by its row. }}
# tools.read.label

Read

# tools.read.blurb

The text as it stands now, whole. The author may have changed it since you last saw it.

# tools.edit.label

Edit

# tools.edit.blurb

Change one part of the text: `old` copied exactly from the text as it stands, and `new` to put in its place
(empty to take it out). `old` must be in the text once - copy more around it if it is there more than once -
unless `every` is true, which changes every place it is.

# tools.write.label

Write

# tools.write.blurb

Replace the whole text with `text`. Only for a change to most of it: a change to a part is an edit.

# tools.read_note.label

Read the note

# tools.read_note.blurb

The note's own words as they stand now. Not yours to change.

# tools.actor_lines.label

An actor's lines

# tools.actor_lines.blurb

What an actor said in their own recordings, a numbered line each, in the order they said them: at most 300 at
a time, from line `from` on, or only the lines holding every one of `words`.

# tools.actor_lines.args.actor

The actor's name, as the instructions list them.

# tools.actor_lines.args.words

Words each line shown must hold (any case), to find a passage; leave it out to read in order.

# tools.actor_lines.args.from

The number of the first line to show (1 for the start).

{{! What the text is, told beside its tools; a designer's toolset adds its own after it. }}
# instructions

The text you and the author are working on. read shows it as it stands now; edit changes a part of it, copied
exactly; write replaces it whole. Every change shows to the author at once.{{#has_note}} read_note shows the
note it stands beside, which is not yours to change.{{/has_note}}{{#most}} It holds at most {{most}} characters: a
change that would make it longer is refused, so keep it within that.{{/most}}
{{#has_actors}}

The actors - people whose own recordings can say a voice's lines: {{actors}}. A voice cued by an actor's name
(`<!-- speaker: {{actor}} -->`) is said in that actor's recording: each of its lines is found among
the lines they said, so write every one of them as one of their lines, word for word, read with actor_lines -
or as a few words of one, two at the least, in a row and just as they said them: they are cut out of it, and
come out best where the actor paused either side. End each with a full stop, so that it is said on its own.
A line they never said is silent, unless the author has set that voice's Other lines (the Voice card) to be said: then it is
made for them, so keep to their own lines all the same and make one only where the story has a gap. When the author names one of them, they mean the actor.
{{/has_actors}}

{{! What the text's own tools answer, each by the name TextTools asks for it. }}
# replies.closed

The text is closed: the author has left it. Stop here.

# replies.no_tool

no tool '{{name}}'

# replies.empty

(The text is empty.)

# replies.no_words

(The note has no words.)

{{! An edit refused, so a change never lands where it was not meant: {{count}} how many times the part is there. }}
# replies.old_empty

old is empty: copy the part to change from the text, or write the whole text.

# replies.same

old and new are the same: nothing to change.

# replies.not_found

That part is not in the text as it stands. read it again and copy the part exactly, spaces and line breaks
included.

# replies.many

That part is in the text {{count}} times. Copy more around it so it is there once, or set every to change all
{{count}}.

{{! A change refused for the text's limit (TextTools.most): {{most}} the limit, {{would}} how long it would be, {{over}} by how much. }}
# replies.too_long

Nothing was changed: that would make the text {{would}} characters, and it holds at most {{most}}. Say it in {{over}} fewer.

# replies.changed

Changed {{#one}}1 place{{/one}}{{^one}}{{count}} places{{/one}}.

# replies.unchanged

The text already reads so: nothing changed.

# replies.written

Written whole.

{{! An actor's lines (TextTools.actor_lines): {{actor}} the name, {{count}} how many lines in all, {{said}} what the bank holds
in a line, {{last}} the number of the last line shown. }}
# replies.lines

{{actor}}'s lines ({{said}}), numbered as their bank keeps them, through line {{last}} of {{count}}:

{{! ...past the most shown at once: {{from}} the line to go on from. }}
# replies.more_lines

(More: ask again with from {{from}}.)

{{! ...none holding the words asked for. }}
# replies.no_lines

{{actor}} never said a line with "{{words}}" in it. Try fewer or other words, or read their lines in order.

{{! No actor of that name: {{actors}} the ones there are. }}
# replies.no_actor

There is no actor called "{{actor}}". The actors are: {{actors}}.

{{! After a change, what the text's own check finds in its marks as it now stands (TextTools.check): {{faults}}, a line each. }}
# replies.faults

As the text now stands, its marks do not all play as written:
{{faults}}
Put right what you wrote. Where what the author asked is beyond the marks, say so to the author plainly.

{{! What any toolset answers a call to a tool it does not offer now (AgentToolset): {{name}} the tool called, {{tools}} the ones it
offers, said as a list ("" for none). }}
# unknown_tool

There is no tool called "{{name}}": {{#tools}}{{tools}} are the tools{{/tools}}{{^tools}}there are none
now{{/tools}}.

{{! What the tool server answers in place of a toolset (AgentTools): a job past its most calls ({{most}}), a call whose arguments
were refused ({{why}}: one of the three below), a toolset that answered nothing, and a job whose tools were closed while it waited. }}
# calls_spent

No calls left: this job has made {{most}}. Stop here.

# undone

{{why}} Nothing was done.

# answered_nothing

the tool returned nothing

# job_closed

This job's tools are closed.

{{! An argument of the wrong shape, refused before a toolset sees it (AgentTools.typed): {{at}} where it is in the call ("" the call
itself); what it was given - `list`, `map`, or else {{given}} (the kind of value; a number's own `word`, its first 40 characters). }}
# not_text

{{#at}}`{{at}}`{{/at}}{{^at}}the call{{/at}} is text; it was given a
{{#list}}list{{/list}}{{#map}}map{{/map}}{{given}}.

# not_number

{{#at}}`{{at}}`{{/at}}{{^at}}the call{{/at}} is a number; it was given {{#list}}a list{{/list}}{{#map}}a
map{{/map}}{{#word}}"{{given}}"{{/word}}.

# not_flag

{{#at}}`{{at}}`{{/at}}{{^at}}the call{{/at}} is true or false; it was given a
{{#list}}list{{/list}}{{^list}}map{{/list}}.

{{! A call answered whose progress could not be kept for its job to resume from ({{why}}), told after its answer. }}
# unsaved

Progress could not be saved for resuming: {{why}}

{{! The picture of the app's window every job is served beside its own tools (AgentTools.SCREEN); {{size}} its pixels. }}
# screen.blurb

Look at the app's window as it is right now: what the author sees, with the show playing in it at its current
moment. Use it to see what a report is about before and after a change, instead of guessing.

# screen.seen

The app's window as it is now, {{size}} pixels.

# screen.none

The app's window could not be pictured just now (no window is drawn in this session).

{{! The report every job is served beside its own tools (AgentTools): what it could not do, kept as feedback for the author with
the pictures it chooses, never handed to another agent on its own. `told` follows the toolset's instructions; {{most}} the
most pictures a report keeps; {{index}} the report's number. }}
# report.told

When the job needs something your tools cannot do - a shape, a control, a view, a setting that is not there,
or a tool that answers wrongly - call report and say so, then carry on as well as the tools allow. Never build
it wrong in silence: a report is how the tools get what they lack. One report for each thing missing.

# report.blurb

Report to the author what you could not do and what you needed for it, kept as a bug report they read later:
what you were making, what was missing or went wrong, and what would have let you do it right. It changes
nothing in the work.

# report.args.what

What you were making, what you could not do or what went wrong (the tool, what you gave it, what it answered),
and what you needed instead.

# report.args.pictures

How many of the last pictures you were shown to keep with it (up to {{most}}), newest last: a render that
shows the problem. 0 for none.

# report.args.screen

If true, a picture of the app's window as it is now is kept with it too.

# report.made

Reported as feedback #{{index}}: the author will read it. Carry on with the job as well as the tools allow.

# report.empty

Say what you could not do: what is empty.

# report.unwritten

The report could not be kept in this session. Carry on with the job.

{{! What every job is asked for as it ends, beside the report (AgentTools): what would make the next such job better, kept as a
line in one list for the author, never handed to another agent on its own. `told` follows the report's. }}
# suggest.told

LAST OF ALL, once the work is done and before your closing words, call suggest once: what would you have had different about
this job? What took the most calls for the least gain, what the instructions left you to guess or said two ways, which number
or picture a tool should have given you, what a tool should do in one call that took many. Name the tool, the field or the
line. Two or three sentences, the one thing that would help the next job most first. Where nothing would, leave it uncalled.

# suggest.blurb

Tell the author, as the job ends, what would make the next one like it quicker or better: the tools, the
instructions, what you were given. Kept as a line in a list they read later. It changes nothing in the work; what
you could not do at all goes to report instead.

# suggest.args.what

What should be different, naming the tool, the field or the instruction it is about.

# suggest.made

Kept: thank you. End the job as you would have.

# suggest.empty

Say what should be different: what is empty.

{{! A job resumed after its run stopped part way, told in place of its prompt's end (AgentResume.continuation): {{calls}} the calls
it made already, {{looks}} whether its role counts its pictures ({{used}} of {{most}}, {{left}} left), {{draft}} what its tools
hold (JSON), and {{made}} its last calls, each its tool, what it was given and what it answered. }}
# resumed

RESUME THE INTERRUPTED WORK. Your tools already hold the saved draft below. Continue from it; do not start
over or repeat completed calls just to reconstruct it. The original task still applies. The look budget and
tool-call budget have NOT reset ({{calls}} calls already used). Only the call interrupted by the stop may need
repeating. Use the saved observations to decide what remains, then submit through your tools.

{{#looks}}
Looks already used: {{used}} of {{most}}. Looks remaining: {{left}}.

{{/looks}}
SAVED DRAFT:
{{draft}}

RECENT COMPLETED CALLS (earlier changes are already in the saved draft):

{{made}}

{{! A job resumed after its run stopped part way (ShowProducer.resume, AgentResume), told after its prompt: the notes the writer
left so far ({{notes}}), and the label of each picture it looked at before the stop. }}
# resumed_notes

PREVIOUS WRITER'S NOTES:
{{notes}}

# resumed_observation

Saved observation from the interrupted run

{{! What a writer whose loop runs inside the app (TextGen's Bedrock) is told: a tool's answer with no words, and where its model takes
no picture inside an answer, the pictures it returned ({{count}}, {{one}} for one), sent after the turn's answers. }}
# said_nothing

(The tool said nothing.)

# pictures_after

{{#one}}The picture this tool returned follows{{/one}}{{^one}}The {{count}} pictures this tool returned
follow{{/one}} the answers.
