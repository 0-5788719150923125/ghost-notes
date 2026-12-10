{{! A CHARACTER'S KEY POSES - a character painted over plain stick figures that hold its poses, as an animator draws over a rough
(next/animation_study.md): each pose the character drawn whole, apart on a flat magenta ground for the code to cut off. The
figure gives the pose, the place and the height; the body, its build and proportions, is the character's drawing's.

The code gives: {{file}}, {{count}} the figures on the guide (one to three, side by side), {{many}} whether more than one,
{{one}}, {{two}} or {{three}} which, for the sheet's shape, and {{close}} whether its one figure is a close: its head to its
hips, cut off by the sheet's bottom edge (PoseMaker.BUST_CELL). A sheet's first reference is the guide, the second the character's
own drawing; every sheet after the first (`sheet_more`) and the heads have a third, the first sheet as painted. }}
# sheet

{{> cartoon/doll.start}}
The first attached picture is a guide: {{#many}}{{count}} plain white stick figures side by side, each holding
a pose{{/many}}{{^many}}a plain white stick figure holding a pose{{/many}}. The second is a character, drawn
by its maker. PAINT THE CHARACTER OVER {{#many}}EACH FIGURE{{/many}}{{^many}}THE FIGURE{{/many}}, as an
animator draws over a rough: the same character in every particular - its face, hair, build, proportions,
shapes, colors, markings and clothes - in the same hand, outlines and colors as its drawing, standing where
the figure stands, its feet on the figure's feet and its head where the figure's head is, turned the same way,
and SEEN FROM WHERE THE FIGURE IS SEEN: from the front, the side, behind, below or above, the character turned
and foreshortened exactly as the figure is, its face hidden where the figure's is.
{{#close}}
THIS IS A CLOSE: the figure fills the picture from the top of its head to its hips, and the picture's bottom
edge cuts it off there. Paint the character exactly as large, cut off by the bottom edge at the same place,
its head at the top where the figure's is: this drawing is shown filling the screen, so its face, hair and
clothes are drawn with all the care and detail a close-up of this character deserves, in the same hand and
colors as its drawing.
{{/close}}
THE POSE IS THE FIGURE'S, LIMB BY LIMB: the head turned and tilted as the figure's; each arm where the
figure's is - in front of the body where it is in front, behind it where it goes behind, crossed where it
crosses; each hand shaped as the figure's (a fist, open, relaxed), and EMPTY: what the character carries is
slung, belted or strapped where it would keep it (a staff or a shield across its back, a sword or a book at
its belt), never in a hand, even where its drawing holds it; the legs and feet as the figure stands, sits,
crouches or kneels. Nothing is moved or straightened. What the character wears falls over the pose as cloth
would: a cloak over the arms, the arms coming out from under it. A plain gray block under a figure is what it
sits on: paint something plain that fits the character's world in its place (a crate, a stone, a step), in the
same hand.

THE BODY IS THE DRAWING'S, NEVER THE FIGURE'S. The figure is only thin limbs with round joints, a small oval
for the ribs and one for the hips: it shows where each part goes and which way it turns, never how big or
thick it is. Its proportions are a guess from the character's words and may be off. Wherever they differ from
the drawing, the drawing is right: give the character its own head, body, arms, legs, hands and feet - their
size, length, bulk and breadth - as its drawing has them, bent into the figure's pose, and correct anything
the figure gets wrong by your own eye for this character.

The lines on a figure's face only show which way its face turns: the character's own face is drawn there,
turned that way.

ON A FLAT MAGENTA GROUND: everything round the painted figures is one flat, even, pure bright magenta
(#FF00FF), edge to edge, like a chroma-key screen - no paper texture, no shadow, no floor, no other thing.
Each figure is painted exactly in the character's hand, its own colors and its own paper inside its outline;
only the ground round it is magenta. That magenta appears nowhere in the character itself.

FORMAT: {{#three}}LANDSCAPE 3:2 (1536x1024){{/three}}{{#two}}SQUARE (1024x1024){{/two}}{{#one}}PORTRAIT 2:3
(1024x1536){{/one}}, the guide's own shape. No text, no numbers, no lettering, no border, no watermark, no
signature.

# sheet_more

{{> cartoon/poses.sheet}}
The third attached picture is this same character already painted over other figures, in this same hand. Paint
it here in exactly its colors there: its hair, skin, clothes and everything it carries the same hue, shade and
brightness, so the two sheets set side by side look painted in one sitting.

# heads

{{> cartoon/doll.start}}
The first attached picture is a guide: four plain white heads in one row, all turned the same way. The second
is a character, drawn by its maker; the third is that character painted over plain figures. PAINT THE
CHARACTER'S HEAD OVER EACH HEAD ON THE GUIDE, as the third picture paints it - the same face, hair and colors,
in the same hand - exactly where each guide head is, as big and turned the same way, in exactly its colors
there, ending at its chin with no neck, left to right: 1. its mouth CLOSED, its eyes open; 2. its mouth OPEN
partway, as in the middle of a word; 3. its mouth WIDE open, as if shouting; 4. its EYES SHUT, its mouth
closed.

NOTHING ELSE CHANGES between the four: the same hair, outline, tilt, size and colors, line for line, so one
laid over another differs only in its mouth or its eyes.

The lines on a guide head only show which way its face turns: the character's own face is drawn there, turned
that way.
{{> cartoon/doll.ground}}
FORMAT: LANDSCAPE 3:2 (1536x1024). No text, no numbers, no lettering, no border, no watermark, no signature.

{{! A character's mouths (PoseMaker, PoseBank.MOUTHS): its own head as cut from each view's painting, repeated across a row, each copy
painted with one mouth. {{rows}} how many rows, {{views}} what each row is seen from in order; the columns are in the order
PoseMaker.MOUTH_COLUMNS gives them, each said by its `mouth_<key>` below. }}
# mouths

{{> cartoon/doll.start}}
The first attached picture is a sheet of ONE CHARACTER'S HEAD: {{rows}} row(s), each row one head repeated
eight times across it, all eight copies the same drawing ({{views}}, top to bottom). The second is the
character as its maker drew it; the third is the character painted over plain figures, its colors and hand.
PAINT THE SHEET AGAIN, EVERY COPY EXACTLY AS IT IS - the same head, hair, everything above or round the head,
outline, tilt, size, place and colors, line for line - changing ONLY THE MOUTH, OR THE EYES, as its column
says, left to right:
{{#each columns}}
{{n}}. {{says}}
{{/each}}
Draw each mouth as this character's own mouth would make that shape, seen from the way that row's head is
turned, in the same hand and line as the rest of the face: a real mouth shape a cartoonist would draw for that
sound, clear at a glance, said in an ordinary speaking voice - nothing shouted, gasped or pulled into an
expression. NOTHING ELSE CHANGES from copy to copy, so one laid over another differs only in its mouth or its
eyes.
{{> cartoon/doll.ground}}
FORMAT: LANDSCAPE 3:2 (1536x1024). No text, no numbers, no lettering, no border, no watermark, no signature.

{{! THE LOOK AT A SHEET (PoseMaker._look): a sheet just painted, shown to a writer beside its painter's brief word for word ({{brief}})
and the images the painter was given ({{given}}, `many`), attached after the sheet in the brief's order; its reply keeps the sheet
or sends it back with its faults, said to the painter of the next (`sent_back`). }}
# look_who

You are the art director of an animated show, checking a character's drawings before the animators use them.

# look_painting

THE SHEET to check:

# look_given

Image {{n}} its painter was given:

# look

A sheet of one character's drawings has just been painted. Every drawing on it is cut out and used in every
show this character is in, so nothing on it is used until you pass it.

THE FIRST ATTACHED IMAGE is the sheet to check.
{{#many}}
The {{given}} after it are the images its painter was given, in the order its brief names them.
{{/many}}
{{#given}}{{^many}}
The one after it is the image its painter was given.
{{/many}}{{/given}}

WHAT ITS PAINTER WAS TOLD, word for word:

<<<
{{brief}}
>>>

LOOK BEFORE YOU JUDGE. Go through the brief an instruction at a time and find each one on the sheet - where it
is, and whether it is as asked. Then take each drawing in turn and look at it part by part, beside the guide
under it and the character as its maker drew it: the face, the hair, everything worn, carried or round the
head, each hand and limb, the outline, the colors, the ground round it.

SEND IT BACK FOR ANY FAULT AN ANIMATOR OR A VIEWER WOULD NOTICE:

1. AN INSTRUCTION NOT MET: anything the brief asks that the sheet does not do, or does otherwise.
2. NOT THIS CHARACTER: a drawing whose face, build, proportions, hair, clothes, colors or things carried
differ from the character as its maker drew it, or from the other drawings on the sheet. A guide's figure is a
stick figure whose proportions are a guess: a drawing built as the character's maker drew it is right where it
differs from the figure, and one built as the figure is, where the maker's drawing is otherwise, is this
fault.
3. NOT ITS GUIDE: a drawing not standing where its guide stands (its feet off the figure's feet, its head far
from the figure's), not in its pose or not turned its way; a copy meant to be the same as another that is not,
beyond the one change it was asked for.
4. BROKEN: a body not whole or not right, a hand or a face drawn wrong, a part cut off by the edge of its
place or the sheet, something round the head cropped or missing, a ragged or broken outline, the flat ground
not clean round a drawing, text or marks.

A fault you are unsure of is still a fault: say it. Never keep a sheet because most of it is right, and never
send one back for taste alone. A sheet with nothing anyone would notice is kept.

Reply with ONLY a JSON object, no other text:
```
{
  "verdict": "keep or repaint",
  "faults": ["when repaint: one fault per line, said to the painter - which drawing, what is wrong, and what it must be instead"]
}
```

{{! SENT BACK (PoseMaker._looked): what the art director found wrong with this sheet's earlier paintings, each fault once, said after
the brief. }}
# sent_back

THIS SHEET WAS PAINTED BEFORE, and the art director sent it back for:
{{#each sent_back}}
- {{it}}
{{/each}}
Paint it again with every one of these put right, and everything else as asked.

{{! THE NEAREST DRAWING (PoseMaker._nearest): a sheet asked for after the character's bank began is handed, as its last
reference ({{n}}), the drawing of it the bank already holds that is nearest what this sheet draws - for a close ({{close}}) its
close at rest, else its standing. }}
# nearest

The last attached picture (picture {{n}}) is this same character already painted, cut out from an earlier sheet:
the same person in the same clothes, carrying the same things, at the same size{{#close}}, from the head to the
hips{{/close}}. Draw them again exactly so - face, hair, build, clothes, colors and hand - with only the pose
changed to the guide's.

{{! THE MOMENT (PoseMaker.moments): a drawing an acting beat asked for, told that beat's one line of what is happening. }}
# moment

It is for this moment of the story: {{moment}} Let the pose and the body carry it, within what the guide
gives.

{{! A CLOSE'S FACES (PoseMaker._lay_view, PoseBank.FACES, PoseBank.LOOKS): one view's head as painted on its close, repeated
{{across}} across and {{down}} down, the first copy as it is and each other changed in one way. {{count}} copies, {{view}} the
view, {{columns}} what each is painted with, in order across each row and then down, each said by its column's own rule below
(`mouth_<key>`, `face_<key>`, `look_<key>`). }}
# faces

{{> cartoon/doll.start}}
The first attached picture is a sheet of ONE CHARACTER'S HEAD, {{view}}: the same head repeated {{count}}
times, {{across}} to a row, all the copies the same drawing. The second is the character as its maker drew it;
the third is the character painted over plain figures, its colors and hand. PAINT THE SHEET AGAIN, EVERY COPY
EXACTLY WHERE AND AS BIG AS IT IS - the same head, hair, everything above or round the head, outline, tilt,
size, place and colors, line for line - changing in each ONLY WHAT ITS NUMBER SAYS, counting across each row
from the top left, then down:
{{#each columns}}
{{n}}. {{says}}
{{/each}}
Each change is this character's own face doing it, seen from the way the head is turned, in the same hand and
line as the rest of the face, clear at a glance in a cartoon - an animator's model sheet for this character,
played straight, never pulled into a grimace. NOTHING ELSE CHANGES from copy to copy: the head does not turn,
tilt, move or grow, so one laid over another differs only in what its number says.
{{> cartoon/doll.ground}}
FORMAT: LANDSCAPE 3:2 (1536x1024). No text, no numbers, no lettering, no border, no watermark, no signature.

{{! What each expression and look of a close's face sheet is painted with (PoseBank.FACES, PoseBank.LOOKS): the eyes open and looking
where the pose painted them unless it says, the mouth at rest unless it says. }}
# face_pleased

PLEASED: a small closed-mouth smile, the eyes a little softened - content, agreeing, a little proud.

# face_grin

GRINNING: a wide grin showing the teeth, the cheeks pushed up and the eyes narrowed by it - delighted,
mischievous.

# face_annoyed

ANNOYED: the brows pulled down and together, the mouth pressed into a flat line - irritated, impatient.

# face_worried

WORRIED: the brows raised in the middle, the mouth tight and turned down a little - anxious, unsure.

# face_surprised

SURPRISED: the brows high, the eyes wide open, the mouth dropped a little open - startled, caught out.

# face_smug

SMUG: one corner of the mouth raised, the eyelids half lowered - pleased with itself, knowing better.

# face_unimpressed

UNIMPRESSED: the eyelids lowered flat across the eyes, the brows level, the mouth flat - deadpan, unmoved.

# face_sad

SAD: the brows raised in the middle, the eyelids heavy, the corners of the mouth turned down - let down,
sorry.

# look_aside

LOOKING ASIDE: the face at rest, only the eyes turned away from where they looked, toward the viewer's side.

# look_down

LOOKING DOWN: the face at rest, only the eyes lowered, looking down at something low in front of it.

# look_up

LOOKING UP: the face at rest, only the eyes raised, looking up and away as if thinking.

{{! What each column of the mouths sheet is painted with (PoseBank.MOUTHS, and the eyes). }}
# mouth_rest

exactly as it is: the mouth at rest, the eyes open.

# mouth_closed

the lips pressed together, as for P, B or M.

# mouth_teeth

the teeth together and showing, the lips parted and drawn back a little, as for S, T, K or EE.

# mouth_open

the mouth half open, relaxed, as in the middle of a word, as for EH or UH.

# mouth_wide

the mouth open as far as it goes in ordinary talk, as for a long AH: open, never a shout or a gasp.

# mouth_round

the lips rounded into a small O, as for OH, OO or W, as small as a word makes them.

# mouth_fv

the lower lip tucked under the upper front teeth, as for F or V.

# mouth_eyes_shut

the mouth at rest as in the first, both EYES SHUT.

{{! What making a character's key poses is, said to the person on its Pipeline row ({{name}} the character): what its ⟳ does, and
what that throws away. }}
# job.again

Paint {{name}}'s key poses again over its stand-in, every sheet and its heads, and cut them.

# job.asks

Throws {{name}}'s painted poses away and paints them again.
