{{! THE REFERENCES - the characters, places and things an episode is made with, written from the brief (and the author's direction,
given beside it) before the episode is planned (TableProducer._make_references, References): kept in the episode, shown on the
note's Reference card, and told to every agent after it (show.md `references`).

The code gives {{kinds}} (each kind's key, then what it is), {{kept}} (the entries the author locked, kept as they are; empty
for none) and {{shown}} (how many pictures of the look the author attached on the Pictures card, each labeled `style_picture`;
0 for none). Only what the brief or the direction names is written: nothing invented, so no character, place or scene is made
that was never asked for. The pictures go to this writer alone: every agent after works from the words written here.

`shows` is told to the painter of a picture that shows other entries (a beat's panel, a place's things; References.pictures_of),
after its own words: `shown` each entry it names, a line each, its title and its words.

What each attached picture of the look is labeled ({{n}} its number). }}
# style_picture

The look the author wants, picture {{n}}

# prompt

Write this episode's REFERENCES: the characters, places and things it is made with, each as the painters will
draw it and every writer after you will keep to it. Write only what the brief or the author's direction names
or plainly means: the show's regular characters, and the places, things and other characters this episode
uses. Invent nothing, and leave out what this episode does not use. A reference is only for what its pictures
show: whoever the brief says is never seen in them - one who only narrates, or the people outside the story
who play or tell it - is no character here.

THE KINDS (the key, then what it is):
{{kinds}}
A character is written as it looks - its height and build first, then its face, hair, clothes, colors, what it
carries and its manner - in the brief's own words where it gives them. Its height is in feet and inches and
set against the others where there are others (whose waist, chest or shoulder it comes up to), its build with
its weight in pounds and, for anything not built as a grown person is, its proportions (how big its head is
against its body, how long its legs): where the brief gives none, the height and build its kind plainly has,
so every painter draws the cast at one scale. A thing is written with its size against a person's hand or
height. A place is what is there, its light and where people stand. The show's look, where the brief sets one,
is one entry of the look kind: how every picture is drawn - its line, light and color, what is left out - and
it names no character, place or thing. A beat is a moment of this episode's story, in the order it is told,
and is written only where the direction sets out what happens; its title is its name alone, unnumbered, since
its place in the order numbers it.
{{#shown}}
THE LOOK, SHOWN: the author attached {{shown}} pictures of the look they want every picture of the show drawn
in, which say it better than words can. Write the look entry from them: how they are drawn - the line, the
light and shadow, the color, the texture, what is left out - in words a painter can follow without seeing
them, and never what they show. Where the brief sets this show's look apart from them, its words win on that
point and the pictures on the rest. Frames, borders and lettering round them are no part of the look unless
the brief asks for them. Nothing they show is a character, place or thing of this show.
{{/shown}}
{{#kept}}
KEPT AS THEY ARE (the author locked these: they stay as written, and are not written again):
{{kept}}
{{/kept}}
Each entry's "called" lists the shorter names it goes by in the words - a character's first name, a place or
thing as it is mostly said - so a painter given those words is given its pictures too; an empty list where its
title is all it is called by.

Reply with JSON only, nothing before or after it: {"references": [{"kind": "<a key from the kinds>", "title":
"<its name>", "called": ["<a shorter name>"], "text": "<its words>"}]}.

# shows

WHO AND WHAT IT SHOWS, as their own words have them: draw each exactly as its sheet shows it - face, build and
proportions - and where these words and a sheet differ, the sheet is right. The words set only what no sheet
drawn alone can show: how tall each stands against the others.
{{shown}}
