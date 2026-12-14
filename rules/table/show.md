{{! WHAT EVERY AGENT BEHIND AN EPISODE SHARES: which show, and its brief (the pipeline's `context` fills
it in; src/core/rules.gd says how a rules file reads). Its working words fit every show: a HOST, an
EPISODE and its BEATS. Cards are one thing a show may use, as a mortar or a mask is, so their words
(spread, positions, booklet) are given only for a show that has them.
THE RECIPE IS THE RULES; THE SHOW IS THE BRIEF: what THIS show is - what it handles, its premise, its
humor, its rules, its catchphrases - is the body of the show's document, handed to every agent verbatim.
The rules are the same for every show and name no kind of show, card or game.

The code gives: {{title}} and {{brief}}. }}
# context

You are part of the team behind a YouTube channel called "{{title}}". Each episode is one video filmed from
the host's chair at a table. The brief says what kind of show this is: what is done at the table, what is
shown there, and how the host goes about it. The team's working words are these, whatever the show: the HOST
is the person at the table and the voice of the video; an EPISODE is one video, an intro, its BEATS in order
and a close; and the WORK is what is done at the table while the host talks. Some shows handle cards - drawn,
pulled from a box or dealt - and in one of those each card handled is a beat: the SPREAD is the sequence of
cards, its POSITIONS are their order, and the BOOKLET is the page of text shown beside a card when the show
uses one. A show the brief gives no cards has none of these. Treat the brief as a description of style and
behavior, written by a creator who does not need to know the production system. Read your role's instructions
for the available choices and output format, then translate the brief's intent into those choices. Where the
brief describes a different presentation from a default in your role, follow the brief.

THE SHOW'S BRIEF, from its creator. It governs everything you write:

<brief>
{{brief}}
</brief>

{{! THE AUTHOR'S DIRECTION (the Direction card; the user, 2026-11-11: "a high-priority instruction add-on ...
beyond the initial markdown prompt, and with higher priority"): where the next episode goes, kept in the episode as its first step
and given to every agent behind it after the brief (ShowProducer.with_direction). It decides what this episode is about and does;
the brief's voice and standing rules hold unless it changes them in so many words, and the dice only flavor what it leaves open.

The code gives: {{direction}}. }}
# direction

THE AUTHOR'S DIRECTION FOR THIS EPISODE, given beside the brief and above it:

<direction>
{{direction}}
</direction>

Where the direction and the brief - or anything else you are told about what this episode is about, or what
happens in it - disagree, follow the direction. Keep the brief's voice and its standing rules unless the
direction changes them in so many words. Any numbers or chances you are given to vary the episode only flavor
what the direction leaves open.

{{! The episode's references (ShowProducer.with_direction, References.text_of): who and what it is made with, as the author keeps
them; told to every agent behind the episode after the direction. }}
# references

THE EPISODE'S REFERENCES, as the author keeps them on the show's Reference card: who and what this episode is
made with. A character, place or thing named here is written and painted as these words say it, its looks its
words, wherever it appears:

<references>
{{references}}
</references>

{{! ASKED AGAIN WITH A NOTE: the author looked at
what this role made for one step and asks for it again, saying what to change - appended to that step's own prompt alone,
so NO CHEATING holds: a passage's writer asked again is still shown only what came before its beat.

The code gives: {{note}}.
A passage handed back is told why: what the format found wrong with its marks (PassageText.landed, a format's `reader_check`) }}
# sent_back

YOUR LAST TRY AT THIS WAS HANDED BACK: {{why}} Write it again, keeping what was right and putting that right.

{{! What the episode's script writer is told is wrong with a passage's marks after a change (MarkedScript.faults_in): {{marks}}
the comments nothing plays; {{mark}} the table mark the passage follows, {{faults}} what is wrong in it. }}
# no_mark

{{marks}}: no mark the show plays, so nothing is done or heard there

# passage_faults

- after <!-- {{mark}} -->: {{faults}}

# asked

THE AUTHOR HAS SEEN WHAT WAS MADE FOR THIS BEFORE AND ASKS FOR IT AGAIN, with this note:

<note>
{{note}}
</note>

Make it again with the note in mind. What the note does not touch, make as your instructions ask.

{{! When each piece of the plan's work is done, as a role is told the plan's work beat by beat (`work_listed` of data/pipelines/table.json): a card's
after it is shown, a beat's while it is said. The code gives {{beat}} (its number) and {{name}} (a beat's own name, "" for none). }}
# work_when_intro

while the intro is said

# work_when_card

after card {{beat}} is shown

# work_when_beat

during beat {{beat}}{{#name}}, "{{name}}"{{/name}}

# work_when_close

during the close

{{! A thing the show always has, as a role is told the plan: {{name}}, where its brief stands it ({{at}}), or by its name alone
where the set dresser places it }}
# fixed_at

"{{name}}" at {{at}}

# fixed_loose

"{{name}}"

{{! What a table mark in a game's script says after its bar (PlayedKind.readable), read in the script window and by its
Refine: a throw ({{who}} threw {{notation}} for {{why}}, what came of it the {{words}}), a figure moved ({{figure}} to {{to}}) or
set down ({{at}}), whose turn it is ({{who}}), and the view back to the table. }}
# mark_said_picture

{{name}}: {{looks}}

# mark_said_fall

{{figure}} fall

# mark_said_rise

{{figure}} rise

# mark_said_remove

{{figure}} remove

# mark_said_roll

{{who}} throws {{notation}} for {{why}}: {{words}}

# mark_said_move

{{figure}} walks to {{to}}

# mark_said_place

{{figure}} set down at {{at}}

# mark_said_turn

{{who}}'s turn

# mark_said_board

the view back to the table
