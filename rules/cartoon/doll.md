{{! A PAPER DOLL'S SHEETS - a character taken apart into the pieces of a jointed paper puppet (next/animation_study.md, rig.py `doll`),
each piece drawn whole and apart on a flat magenta ground, so the code can cut them off it and peg them together at their joints.
Three sheets, each from the character's own drawing: its body's pieces, its left hand four ways, its head with its mouth and eyes
changed. The code reads each sheet in rows, each row left to right, and refuses one with another count of pieces.

The code gives: {{file}}. The first reference is always the character's own drawing, the second (hands, heads) its body sheet. }}
# body

{{> start}}
The first attached picture is a character; the second is the drawing it was made from, by its maker. Draw this
same character taken apart into the pieces of a jointed paper puppet, by the same hand: the same character in
every particular - its shapes, colors, markings and clothes - drawn in the same outlines and colors, every
piece facing us.

NINE PIECES, apart, none touching, in two rows. THE TOP ROW, left to right: 1. its HEAD alone, its mouth
closed and its eyes open, ending at its chin, with no neck; 2. its BODY from its neck to its waist - the neck,
the shoulders and the chest, with whatever it wears there - with no arms and no head; 3. its HIPS, from the
waist to where the legs begin, with no legs. THE BOTTOM ROW, left to right, its LEFT arm and leg only, each
hanging straight down: 4. its UPPER ARM, shoulder to elbow; 5. its FOREARM, elbow to wrist; 6. its HAND,
relaxed, the fingers down; 7. its THIGH, hip to knee; 8. its SHIN, knee to ankle; 9. its FOOT.
{{> joints}}
Whatever it carries that is no part of its body (a bag, a staff, a weapon) is left off. Whatever it wears
stays on the piece it covers: a sleeve on the arm's pieces, a cloak on the body.
{{> ground}}
FORMAT: LANDSCAPE 3:2 (1536x1024). No text, no numbers, no lettering, no border, no watermark, no signature.

# hands

{{> start}}
The first attached picture is a character; the second shows its pieces as a jointed paper puppet. Draw FOUR
drawings of its LEFT HAND - the hand on the second picture, by the same hand, the same size, colors and
outline, with whatever it wears there - apart, none touching, in one row, each hanging with its wrist at the
top and its thumb toward the picture's left, left to right: 1. RELAXED, the fingers loosely together and
down; 2. OPEN, the palm toward us and the fingers spread; 3. a FIST, the knuckles toward us; 4. POINTING, the first
finger straight down and the others curled.

EACH ENDS AT THE WRIST IN A FULL ROUND CAP, drawn as if the forearm's end lay under it: never cut flat.
{{> ground}}
FORMAT: LANDSCAPE 3:2 (1536x1024). No text, no numbers, no lettering, no border, no watermark, no signature.

# heads

{{> start}}
The first attached picture is a character; the second shows its pieces as a jointed paper puppet. Draw FOUR
drawings of its HEAD alone - the head on the second picture, by the same hand, facing us, ending at its chin,
with no neck - the same size, apart, none touching, in one row, left to right: 1. its mouth CLOSED, its eyes
open; 2. its mouth OPEN partway, as in the middle of a word; 3. its mouth WIDE open, as if shouting; 4. its
EYES SHUT, its mouth closed.

NOTHING ELSE CHANGES between the four: the same hair, outline, tilt, size and colors, line for line, so one
laid over another differs only in its mouth or its eyes.
{{> ground}}
FORMAT: LANDSCAPE 3:2 (1536x1024). No text, no numbers, no lettering, no border, no watermark, no signature.

# start

Use your image generation tool to make one picture, then save it in the current directory as {{file}}.

# joints

EVERY JOINT END IS ROUND: where a piece meets the next it ends in a full round cap, drawn as if the next
piece's end lay under it - the top of the upper arm, both ends of the forearm, the top of the hand, both ends
of the thigh and the shin, the top of the foot, the hips' sides where the thighs join, the body's shoulders
and the top of its neck - so turned at that point it never shows a gap. What the next piece would hide is
drawn whole: no piece is cut flat, and none has a hole where another covered it.

Every piece at the same scale as the others, as they would fit together, each as big as the rows allow with
magenta between them.

# ground

ON A FLAT MAGENTA GROUND: everything round the pieces is one flat, even, pure bright magenta (#FF00FF), edge
to edge, like a chroma-key screen - no paper texture, no shadow, no floor, no other thing. Each piece is drawn
exactly in the hand above, its own colors and its own paper inside its outline; only the ground round it is
magenta. That magenta appears nowhere in the character itself.
