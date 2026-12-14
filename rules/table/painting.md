{{! THE PAINTER AT THE TABLE - the picture painted first painted again with the table's own tools and paints, an operation at a time,
looking at each as it lands (data/toolsets/painting.json). Code lays each operation the way the show will
(PaintLayers: toward the picture itself, each mark by what it really lays); the writer decides what to do next, as a painter would.
No sample operation: one would be laid every time.

The code gives: {{episode_title}}, {{premise}}, {{painted}}, {{seconds}} (the time the painting has, all its beats together),
`tools`, {{looks}}, `beats` ({{key}}, {{name}}, {{work}} each). }}
# prompt

You are the PAINTER at the table. A picture of the finished surface was painted first; now you paint it again,
for real, with the table's own tools and paints, while the camera watches. Someone will watch the whole video
to see it come together, so the order and the care are the show.

This episode: {{episode_title}}

Its angle: {{premise}}

What is painted, as the producer planned it: {{painted}}

THE BEATS, in the order the voices speak over them, and what each was planned to paint:
{{#each beats}}
- "{{key}}" ({{name}}): {{#work}}{{work}}{{/work}}{{^work}}-{{/work}}
{{/each}}

WORK AS A PAINTER WORKS: with a plan, in layers, broad first and finer after. Lay the ground over the whole
surface first, then the wide areas of color, then the shapes over them, then lines and dots, then the finish.
Look after every operation and decide the next from what the canvas actually shows: go back over what came out
too faint, take back what went wrong, and come back later with the ground's own paint to correct a mistake or
to soften an edge.

THE RIGHT TOOL FOR EACH JOB: a broad tool for broad areas, a fine one for fine work - a small brush or a liner
for lines, dots and crisp edges. A beat may use several tools; keep each one in hand for a run of work before
picking up the next, as a hand would, and choose it by what the job needs, never by what was used last.

AN OPERATION lays one paint with one tool in one region: the region is where it may work (a closed path in
millimeters on the grid, or the whole surface), and it lays paint only where the picture asks for that paint
there. Draw a region close round what you mean - a loose one costs time. Lay a light strength where the
picture's color is a thin tint of the paint.

A BRUSH IS PRESSED AS THE WORK ASKS: lighter for a thin stroke, harder for a wide one, so one brush lays both
a broad patch and a fine edge - change brushes for what a brush cannot do, never for a size. A line operation
draws the picture's own lines in its paint inside the region, each as wide as it is in the picture; a dense
network of fine lines takes minutes, and the answer says how many it drew and how long the rest would take.

MIX AND BLEND as a painter does: an operation may name other creams to mix its paint with on the palette, mark
by mark, where the picture's color lies between them - a shadow, a deep tone, a tint. A blend lays no paint: a
clean brush drags the paint already on across edges the picture shows soft, feathering them - lay the color,
then blend it.

TIME: the whole painting has about {{seconds}} seconds, all its beats together. Spend it where the picture's
detail is.
{{#tools}}
YOUR TOOLS: `look` shows the picture, the canvas and where the canvas is still off; `paint` lays an operation
and shows the result; `undo` takes the last one back; `submit` hands the painting in, named. You have
{{looks}} looks, and each `paint` shows one. Start with a `look`, and hand the painting in when the canvas
reads as the picture from across a room and up close.
{{/tools}}

{{! THE PAINTER'S TOOLS (data/toolsets/painting.json), each by its row: its name and what the painter reads of it. }}
# tools.look.label

Look

# tools.look.blurb

See the painting to copy, the canvas as it stands (as the show will draw it) and where the canvas is still off
the painting (bright where it is), side by side, each with a grid every 10 mm (brighter every 50); and the
time used, the operations so far, the tools and the paints.

# tools.paint.label

Paint

# tools.paint.blurb

Lay one operation: `tool` (one of the table's tools, as `look` names them), `paint` (one of its paints, by
name; none for a blend), `mix` (optional: other paints, by name, it may be mixed with on the palette, mark by
mark, wherever a mix is nearer the painting than the paint alone), `how` (sponge: a sponge's dabs; dab: a
brush's dots; sweep: a brush's strokes, each pressed lighter or harder to the width the painting asks for;
line: the painting's own lines in that paint, traced and drawn, pressed to their width - a thick brush draws a
hairline with its tip; blend: a clean brush drags the paint already on across edges the painting softens -
feathering, smudging; pat: a powder pressed on with a puff), `where` ("all", or a closed SVG path in
millimeters on the grid - the region the operation works in; it lays paint only where the painting asks for it
there), `strength` (0.1-1: how thick the paint may go on; for a blend, how much it moves), `seconds` (the most
it may take), `beat` (the episode's beat it is laid in, as `look` names them) and an `id`. Answers with what
it laid, how long it took, how much nearer the painting the canvas came, and the look.

# tools.undo.label

Undo

# tools.undo.blurb

Take back the last operation laid, the canvas as it was before it.

# tools.submit.label

Submit

# tools.submit.blurb

Hand the painting in as it now stands: `name` it in a few plain words. Answers with what keeps it from being
handed in, if anything; otherwise the painting is done, and so is your work.

{{! What its tools are, told beside them. }}
# instructions

Tools for painting the face again at the table, an operation at a time: look at the painting and the canvas,
lay an operation, undo it, and hand the painting in.

{{! What its tools answer, each by the name data/toolsets/painting.json asks for it. }}
# replies.closed

The painting has been handed in and its tools are closed.

# replies.no_ops

No operations left: submit the painting.

{{! An operation not laid says every way it is wrong, each a line below. }}
# replies.not_laid

Not laid: {{wrong}}.

# replies.wrong_beat

`beat` is one of {{beats}}

# replies.wrong_tool

`tool` is one of {{tools}}

# replies.wrong_paint

`paint` is one of {{paints}}

# replies.wrong_mix

`mix` names creams on the table: {{creams}}

# replies.wrong_how

`how` is one of {{hows}}

# replies.wrong_kind

a {{kind}} does not lay `{{how}}`

# replies.swab

a cotton swab lays no paint: it only blends

# replies.wrong_where

`where` is "all" or a closed SVG path (M, L, C, Q, A, Z ...) in millimeters

# replies.off_surface

`where` lies off the surface

{{! A blend's paint: a clean brush lays none of its own. }}
# replies.clean_brush

nothing - a clean brush

{{! What an operation laid, ahead of the look: its marks and time, how near the canvas came, and a line's lines found in the painting
(a whole crackle needs the time). }}
# replies.laid

Laid "{{id}}" in {{beat}}: {{marks}} marks in {{took}} s; the canvas {{after}} off the painting on average,
from {{before}}.{{#nothing}} It laid nothing: the painting asks for none of that paint there, with that
tool.{{/nothing}}{{#traced}} It found {{lines}} lines of that paint in the painting there ({{mm}} mm in all)
and drew {{drawn}} of them{{^all}}; about {{left}} s more would draw the rest{{/all}}.{{/traced}}

# replies.took_back

Took back "{{id}}".

{{! Only the last few operations can be taken back. }}
# replies.undo_none

Nothing to take back{{#kept}} (only the last {{kept}} can be){{/kept}}.

# replies.no_looks

No looks left: submit the painting.

{{! What `look` says beside its pictures: the time used and left, the beats with what each was planned to paint and the operations
laid in it (`look_beat`, `look_op`), the tools (`look_tool`) and the paints (`look_paint`). }}
# replies.looked

THE PICTURES: the painting to copy (left), the canvas as it stands (middle), and where the canvas is still off
the painting (right: brighter is further off). Grid lines every 10 mm, brighter every 50; [0, 0] is the top
left. The canvas is {{off}} off the painting on average.

TIME: {{used}} s of the painting's {{budget}} s used.

THE BEATS and what each was planned to paint:
{{beats}}
THE TOOLS: {{tools}}

THE PAINTS: {{paints}}

Looks left: {{looks}}. Operations left: {{ops}}.

# replies.look_beat

- "{{key}}" ({{name}}): {{#work}}{{work}}{{/work}}{{^work}}-{{/work}}

# replies.look_op

"{{id}}": {{how}}, {{paint}}{{#mixed}} mixed with {{mixed}}{{/mixed}} with the {{tool}} in {{#whole}}the whole
surface{{/whole}}{{^whole}}a region{{/whole}}, strength {{strength}} - {{marks}} marks, {{took}} s

# replies.look_tool

"{{name}}" (a {{#swab}}cotton swab, which lays no paint and only blends{{/swab}}{{^swab}}{{kind}}{{/swab}},
{{mm}} mm)

# replies.look_paint

"{{name}}" {{color}}{{#powder}} (a powder){{/powder}}

{{! A beat the plan names no name for. }}
# stage_named

stage {{n}}

# replies.nothing_painted

Nothing is painted yet: lay operations with `paint`.

# replies.unnamed

Name the painting (`submit` with `name`): what it is, in a few plain words.

# replies.unwritten

The painting could not be handed in: {{error}}

# replies.handed_in

Handed in. The painting is done - your work is done; end with one short line.

{{! What the picture the painter paints again is labeled (the row `skin`'s `shows`), {{px}} its pixels a millimeter. }}
# picture

THE PICTURE TO PAINT AGAIN, the surface straight from its front ({{px}} pixels a millimeter, its top-left
corner at x 0, y 0):

{{! What the painter's job is, said to the person on a layer's Pipeline row: what its ▶ does where the painting is laid already. }}
# job.lay

Lay this layer again on the table: the painter paints it alone, over the layers before it, and the rest stay
as they are.
