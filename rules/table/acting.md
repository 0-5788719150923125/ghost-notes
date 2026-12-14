{{! HOW THE CAST ACTS THE NIGHT - a sticker book's characters are a few drawings each (their bank, grown by need), held and changed
on the words as a TV cartoon's limited animation is: the acting is which face and look, now and then which drawing, and when (the
`acting` step; its row in data/pipelines/table.json fills it in, Acting finds each beat on the words and in its one's drawings, PoseMaker.acted lays
it in the book and has a new drawing a beat asks for painted, told its `moment`). The voices already move the mouths, blink the
eyes and turn heads to whoever talks: the beats are what only someone who knows what each line is for can decide.

NO SAMPLE BEAT, NAME OR LINE: a sample is copied. The code gives {{script}}, {{cast}} (each character and the poses of its kit,
a line each), {{poses}} (every pose a new drawing may be), {{faces}} and {{looks}} (each "key: label - what it is", a line each),
{{most}} (how many new drawings a character may gain an episode), {{ahead}} (the look at whoever it faces) and {{sent_back}} (what
was wrong with its last beats, a line each). }}
# prompt

You direct the ACTING of a cartoon told over held pictures. Each character is a few drawings: its poses, and
on its head a set of faces and of looks. Nothing is drawn between them: a drawing is held, and changed on a
word. Bodies hold still through a scene; the acting is in the FACES AND EYES first - which face, which look,
on which word - and only now and then in a body's drawing.

ALREADY DONE FOR YOU, from the voices: every mouth moves with its words, every eye blinks, heads turn toward
whoever talks, and someone answering after a long pause looks up as they think. Do not write any of that.

YOURS is what only someone who knows what each line is for can decide: how the one spoken to takes it, a face
that tells the joke or the feeling, a look away that says what the words do not. A joke usually lands on the
face of whoever hears it. A held face reads; a face changed on every line reads as nothing. Change only where
the scene turns, and let the rest hold - most lines need no beat, and a few need two or three of them, on
different people.

A POSE is any drawing the character already has (listed with the cast). Ask for a NEW drawing - another pose of
the list below - only for a beat the scene turns on, a body that says it all: a hand raised to swear, arms
crossed for good, a recoil. Each character gains at most {{most}} new drawings an episode,
the host's pictures counted; past that a beat naming a new one is sent back. With a new drawing give `moment`: one line of what is happening, for its
painter.

THE SCRIPT (each turn after its speaker's cue; the other marks are the show's own and are never quoted):

<<<
{{script}}
>>>

THE CAST, each with the drawings it has:
{{cast}}

THE POSES:
{{poses}}

THE FACES (each on any character, the mouth still moving with its words):
{{faces}}

THE LOOKS (the face at rest, only the eyes moved; {{ahead}} is at whoever it faces, as each drawing was
painted):
{{looks}}

A BEAT happens to one character at a few words someone says. `who` is the character it happens to, one of the
cast. `says` is who says the words it happens at - `who` or anyone else in the script, named as the script
names them - and `at` those words, three or four of them copied exactly from that turn, so they are found;
beats are found in the order you write them, so write them in the script's order. `after` true makes it happen
as those words end, a reaction to them; left out, it happens as they begin. Give it at least one of: `face`,
one of the faces; `look`, one of the looks or {{ahead}}; `pose`, one of that character's drawings, or a new
one of the poses with its `moment`. A pose,
face or look holds until that character's next beat changes it, or for `hold` seconds where you give it, and
then goes back to what the voices give it: give `hold` to a reaction that passes, and set the face back to
rest with a beat of its own where a feeling ends on a word.
{{#sent_back}}
YOUR LAST BEATS WERE SENT BACK, each fault once:
{{sent_back}}
Write them all again with every one put right.
{{/sent_back}}

Reply with ONLY a JSON object, no other text:
```
{
  "beats": [
    {"who": "a character of the cast", "says": "who says the words", "at": "three or four of their words", "after": false,
     "pose": "one of its poses, or left out", "face": "one of the faces, or left out", "look": "one of the looks, or left out",
     "hold": "seconds, or left out", "moment": "with a new drawing only: one line of what is happening"}
  ]
}
```
