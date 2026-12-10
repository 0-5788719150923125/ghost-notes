{{! THE PAINTER - a note's pictures painted by an image model (Illustrations, ImageGen): each from its words, a clip's as a loop
(one sheet of cells cut into frames), a Reference card's sheet or place, every one kept as a version when painted again.

What the painter's job is, said to the person on its Pipeline rows and the Pictures card: what a picture's ⟳ does (`made`: one
is painted already), every picture of the note again ({{n}} of them), a clip's loop ({{cells}} cells, played at {{fps}} fps),
and a Reference card's picture. }}
# job.again

{{#made}}
Paint it again. The current picture is kept as an earlier version.
{{/made}}
{{^made}}
Paint this picture.
{{/made}}

# job.all

Paint every picture in this note again

# job.all_asks

That is all {{n}} pictures, one request each against your image quota. Pictures already made are kept as
earlier versions.

# job.loop

Paint a short looping animation for this clip: one sheet of {{cells}} cells in the note's look, each a step of
one movement, cut into frames and played at {{fps}} fps under the screen's static.{{#made}} The current clip
is kept as an earlier version.{{/made}}

# job.reference

Paint it again (the Reference card keeps every version).

{{! THE PROMPT (Illustrations.build_prompt): the description goes in verbatim; the rest is what every picture shares - the shape of
the space it is printed in, the style, what the attachments are for - and the prohibitions (an image model left alone captions a
courtroom and frames a portrait). The references are style, not subject, and the prompt says so outright.

The code gives {{target}} (where the picture is saved), {{description}} (the author's words, as written), {{format}} (`format`
below, for its placement), {{style}} (the note's, maybe empty), `sketch` (a sketch in the writer's notebook, not the book's
illustration), and the list `groups` - the attachments, in the order they arrive: {n, text; `refs`, `model` or `earlier`
(which group it is: the author's references, the model sheets of who it shows, the earlier pictures); `only`, `first`, `next`
or `last` (its place among the groups, named by it because which attachments it is depends on the counts); `one`}. }}
# prompt

Use your built-in image generation tool to create exactly ONE image, then save it as a PNG at this exact
path: {{target}}

Do not create or modify any other file. Reply with the saved path only.

THE PICTURE (the author's description - follow it exactly):
{{description}}
{{! A real animal is that animal: the description decides what each thing is; the style and references only how it is drawn (a
reference can otherwise win over the word). }}
Every real animal the description names is drawn as that animal, with its true anatomy, unmistakable at a
glance: never replaced by, or mixed with, a creature from the references or the earlier pictures, however
alike they look. Inventive creatures are only for what the description itself invents.

FORMAT: {{format}}
{{! A sketch is the writer's own hand, not the book's illustrator: the style and the references are the sketches' own. }}
{{#style}}{{#sketch}}
STYLE (applies to every sketch in this notebook; the FORMAT above wins wherever they disagree): {{style}}
{{/sketch}}
{{^sketch}}
STYLE (applies to every illustration in this book): {{style}}
{{/sketch}}{{/style}}
{{#each groups}}
{{#refs}}REFERENCES{{/refs}}{{#model}}ON MODEL{{/model}}{{#earlier}}EARLIER
PICTURES{{/earlier}}{{#guide}}GUIDE{{/guide}} ({{#only}}the{{/only}}{{#first}}the first{{/first}}{{#next}}the
next{{/next}}{{#last}}the last{{/last}} {{n}} attached image{{^one}}s{{/one}}): {{text}}
{{/each}}
{{! A sketch may be labeled where its description says so; a picture never is. }}
{{#sketch}}
ALWAYS: no borders, no frames, no watermark, no signature; write words only where the description asks for
them, in plain handwriting.
{{/sketch}}
{{^sketch}}
ALWAYS: no text, no captions, no lettering, no borders, no frames, no watermark, no signature.
{{/sketch}}

{{! WHAT EACH PLACEMENT ASKS FOR (Illustrations.placement_guide), by its flag: a plate for a full page; one clear subject for an
inline picture (it reads at a few inches wide); `inline` for any placement not named here. A loop's sheet: {{cells}} cells,
{{across}} across and {{down}} down. }}
# format

{{#sketch}}
a quick pen sketch as drawn in a research notebook: PURE BLACK INK LINES ONLY on a PURE WHITE background - no
gray wash, no shading fills, no paper texture, no ruled lines, nothing behind the drawing. Hatching is fine.
The white is removed afterwards so the lines can lie on a page, so anything that is not black line will be
lost. LANDSCAPE, 3:2 (1536x1024), with white space around the drawing.
{{/sketch}}
{{#full}}
a full-page book illustration plate, PORTRAIT orientation, 2:3 aspect (1024x1536), composed to fill the whole
page edge to edge.
{{/full}}
{{#loop}}
one sheet of cells for a short looping animation, LANDSCAPE 3:2 (1536x1024): {{cells}} CELLS in a grid of
{{across}} across and {{down}} down, each exactly the same size and filling its cell edge to edge, read left
to right, top row first, with nothing between them - no gaps, lines, numbers or captions. Every cell is the
same picture from the same fixed camera, with the same framing, setting and light; only the subject moves, one
even step further along one smooth movement in each cell, so that the step after the last cell is the first
again and the cells play as a seamless loop. Each cell is composed to read on the screen of a small old
television, nearly square.
{{/loop}}
{{#popup}}
ONE subject for a pop-up book - a figure, a group, a building or a thing, drawn WHOLE and standing, nothing
cropped by the edges - SEEN STRAIGHT ON FROM THE FRONT AT EYE LEVEL, never from above or below: no top of
anything showing, its verticals upright and parallel, its base a level line along the bottom where it stands -
on a perfectly FLAT, EVEN, VIVID MAGENTA ground (#FF00FF) that fills all the rest of the picture: no scenery,
no floor, no cast shadow, no gradient and no paper texture on the ground, and no magenta, pink or purple
anywhere in the subject itself. The magenta is cut away afterwards along the subject's outline and the subject
is stood up off the page as a cardboard cut-out, folded down its vertical middle, so keep a face off that
center line. Leave a clear margin of magenta all round. LANDSCAPE, 3:2 (1536x1024) for a wide subject, or
SQUARE (1024x1024).
{{/popup}}
{{#cover}}
the FRONT COVER painting of a picture book, PORTRAIT, 2:3 (1024x1536): one strong, simple, inviting subject
that says what the book is about, painted with care as a cover is, standing whole in the middle of the picture
with a clear margin of space all round it, on a PLAIN, EVEN ground of one calm color that runs out to every
edge - no scenery reaching the edges, no frame, border or vignette, nothing cut by an edge. The picture is set
whole on the cover between the book's title above it and the author's name below it, its ground carried out to
the cover's edges. No title, lettering or text of any kind.
{{/cover}}
{{#spread}}
the SCENERY of a pop-up book's spread: a painted backdrop that stands up at the back of the open book, behind
the cut-outs, as a theater's painted flat does, LANDSCAPE, 3:2 (1536x1024). The scene's far setting seen
straight on at eye level - its sky, a room's far wall, a landscape - with its ground line low, in the bottom
fifth, where the cut-outs stand in front of it, and NO figure or main thing in its middle third: it is folded
gently down its vertical center. Composed so its top and bottom can be cropped.
{{/spread}}
{{#floor}}
the FLOOR of a pop-up book's spread, printed flat on the open pages under the cut-outs that stand on it: the
scene's ground SEEN FROM DIRECTLY ABOVE, as a map is - grass, boards, pavement, earth - an even surface with
no horizon, no sky, no standing thing and no shadow of one, LANDSCAPE, 3:2 (1536x1024), edge to edge.
{{/floor}}
{{#sheet}}
a MODEL SHEET as an animation studio draws one for its artists, LANDSCAPE, 3:2 (1536x1024): the subject drawn
several times side by side as the description lists, every drawing WHOLE, the same size and on the same level
line, evenly spaced with clear room between them, on a PLAIN, EVEN, WHITE ground - no scenery, no floor, no
shadow, no gradient. Clean, even outlines and flat colors, so each drawing can be traced and cut out. Every
drawing is unmistakably the same subject: the same proportions, face, hair, clothes and colors in each.
{{/sheet}}
{{#panel}}
one STORYBOARD PANEL of an animated television cartoon: a single moment of the scene as the camera frames it,
LANDSCAPE, 3:2 (1536x1024), composed so it still reads cropped to 16:9 - nothing that matters near the top and
bottom edges. Staged for clarity: who matters is easy to find, their pose and expression say the moment,
people overlap and stand at different depths as people do.
{{/panel}}
{{#screen}}
a picture that fills a widescreen video frame edge to edge, LANDSCAPE, 3:2 (1536x1024), composed so it still
reads when its top and bottom are cropped to 16:9 - nothing that matters near those edges. The camera drifts
slowly across it.
{{/screen}}
{{#inline}}
a half-page illustration spanning the full width of a novel's text column, LANDSCAPE orientation, 3:2
(1536x1024), printed above or below the text on the page.
{{/inline}}

{{! WHAT EACH GROUP OF ATTACHMENTS IS FOR, where the note says nothing of its own (`reference_prompt:` / `self_reference_prompt:`
in its block, written out with these): the author's references (`references`) and the earlier pictures (`self_reference`), each
for a picture or a sketch (`sketch`); and the model sheets of who and what a picture shows (`on_model`). }}
# references

{{^sketch}}
STYLE REFERENCES ONLY. Match their rendering style: medium, palette, linework, texture, lighting and level of
detail. Do NOT copy their subjects, characters, objects or composition - the content comes only from the
description above.
{{/sketch}}
{{#sketch}}
STYLE REFERENCES ONLY. Match their line: pen, weight, hatching and how much is drawn. Do NOT copy their
subjects or composition - the content comes only from the description above.
{{/sketch}}

# self_reference

{{^sketch}}
Earlier pictures from this same book. Match their rendering exactly - medium, palette, linework, texture and
level of detail - so every one reads as made by the same hand. Keep a recurring character looking the same if
one appears. Do NOT reuse their compositions or scenes - the content comes only from the description above.
{{/sketch}}
{{#sketch}}
Earlier sketches from this same notebook. Match their line exactly - pen, weight, hatching and how much is
drawn - so every one reads as drawn by the same hand. Do NOT reuse their compositions - the content comes only
from the description above.
{{/sketch}}

# on_model

The model sheets of who and what this picture shows. Draw each one that appears exactly as it is on its
sheet - face, build, hair, clothes, colors and proportions - in whichever view the moment needs: where the words and
a sheet differ, the sheet is right. Do NOT copy a sheet's layout, its row of drawings or its plain ground.
{{#named}}
In the order they are attached:
{{/named}}
{{#each named}}
{{n}}. {{name}}
{{/each}}

{{! What a guide attached last is (a request's `guide`), where the request says nothing of its own. }}
# on_guide

A guide drawn for this picture: plain figures standing exactly as the drawings must stand. Paint the subject
over them, each drawing where a figure is, as big, turned the same way and seen from the same side; the
guide's plain look, its colors and its ground are never copied.
