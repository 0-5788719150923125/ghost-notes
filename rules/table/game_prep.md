{{! THE GAME MASTER'S PREPARATION, ITS TOOLS - what the game master has alone, before anyone sits down (data/toolsets/preparation.json): real dice for
what the game's rules roll when a character is made, and handing the preparation in. What it is told to prepare is
game_master.md's `prep`.

NO GAME IS NAMED HERE: how dice are written is the code's to fill in ({{notations}}), as no rules file names a die a game is known by.

Its tools' words, what it answers and what it has (`tools`, `replies`, `instructions`) are read for it by [DraftTools], which gives each
reply its names; `problems` is what a preparation lacks, a line for each flag the code sets. }}
# tools.roll.label

Roll

# tools.roll.blurb

Real dice, now. Written as players write them: {{notations}}. What comes up stands. Say what it is for.

# tools.submit_prep.label

Hand in

# tools.submit_prep.blurb

Hand in the whole preparation, in the shape you were shown. Answered with what is missing, if anything.

{{! What the preparation's tools are, told beside them. }}
# instructions

Real dice, for what the rules roll when a character is made, and handing your preparation in.

{{! What they answer, each by the name its file asks for it. }}
# replies.closed

This preparation is handed in.

# replies.no_tool

No tool called {{name}}.

# replies.unwritten

could not write it

# replies.handed_in

Handed in. Your work is done.

{{! What a preparation lacks (PlayedKind.prep_lacks): only what the table reads is required - every player a sheet and a want. Each is
said alone, its flag the only one set; {{who}} is the player. }}
# problems

{{#not_object}}
the preparation is an object
{{/not_object}}
{{#no_start}}
`starts`: the situation they are dropped into
{{/no_start}}
{{#no_people}}
`people`: each player's character, sheet and want
{{/no_people}}
{{#no_one}}
`people`: nothing for {{who}}
{{/no_one}}
{{#no_sheet}}
{{who}} has no `sheet`
{{/no_sheet}}
{{#no_wants}}
{{who}} has no `wants`
{{/no_wants}}

# refused.few_voices

a game needs a game master and a player: give the show at least two voices

{{! What it lacks, each on a line of its own, where it is handed in. }}
# replies.lacking

{{lacks}}
