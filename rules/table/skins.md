{{! THE PAINTED SURFACE, IN WORDS - what Skins says to whoever designs or paints a skin: the language a design is written in
(`language`), a surface as a designer is told it (`told`), each element as it reads it back (`summary`), and what of a design or a
painting could not be used, each a fault the code fills in with what it found. The decorator reads them in its prompt and its
tools' answers, the puppeteer reads a design's summary, the painter of the face is sent its fault, and the person reads each in
the log. The finishes and the manners a tool lays paint in are the registries' (Skins.FINISHES, Skins.MANNERS): the code fills
them in.

The language of a design (Skins.describe). The code gives {{soft}} (the most softness), a line's {{least}} and {{most}} width,
{{dots}} and {{stones}} (the most of each), a smear's {{smear}} width, `finishes` ({{finish}}, {{blurb}} each) and {{manners}}
(each manner and its words). }}
# language

A DESIGN is {"name", "elements": [...]}: its ELEMENTS in the order they go on - what goes on later lies over
what went on before. Every place is in MILLIMETERS on the surface as it is seen straight from the front: x
from its left edge to the right, y from its top edge down. Each element is {"id" (a short name of its own),
"stage" (which stage of the work it belongs to, a word or two), "paint": "#rrggbb", "finish", "opacity"
(0.05-1: how much of what is under it shows through, left out: the finish's), "soft" (millimeters its edge is
softened, 0-{{soft}}: a blended shadow or a glow), and its shape - one of:

- "fill": a closed SVG path (M, L, H, V, C, S, Q, T, A, Z - absolute or relative), filled - or "all", the
whole surface (a base color). "rule": "evenodd" cuts holes where it crosses itself.
- "line": an SVG path drawn along with "width" (millimeters, {{least}}-{{most}}), rounded at its ends -
outlines, brows, cracks, filigree. Each subpath is drawn in its own strokes.
- "dots": [[x, y, r], ...] millimeters, each set with one press - up to {{dots}}.
- "stones": [[x, y, r], ...] - small gems carried from their dish and pressed on one at a time, up to
{{stones}}; "paint" is their color.
- "smear": the id of an element listed before it, and "line" the path that paint is dragged along with "width"
(left out: {{smear}}): one pressed stroke that takes the paint from where it starts and thins and streaks it
as it goes - a smudged edge, a dragged tear, a mouth smeared past its corner. It takes that element's paint
and finish unless it says its own.
- "mist": "all" or a closed path - a fine spray that lays no color, only a wet sheen over what is there, which
dries to a soft glow in about a minute (a setting spray, last).

FINISHES:
{{#each finishes}}
- {{finish}}: {{blurb}}
{{/each}}
HOW EACH IS LAID, by the tool the work gives it: {{manners}}.

{{! A surface as a designer is told it (Skins.told): its {{name}}, {{across}} and {{down}} millimeters, its bare {{color}} and
{{shape}}, its {{outline}}, and `landmarks` ({{mark}} at [{{x}}, {{y}}] each, and a `span` from [{{x0}}, {{y0}}] to [{{x1}},
{{y1}}] or, where it has one and no span, how {{wide}} it is). }}
# told

"{{name}}": {{across}} mm across and {{down}} mm down, painted from its front over a bare {{color}} {{shape}}.
{{#outline}}
Its outline (where the surface ends - paint past it is on nothing): {{outline}}
{{/outline}}
{{#landmarks}}
Its landmarks (millimeters, left and right as you look at it):
{{/landmarks}}
{{#each landmarks}}
- {{mark}}: [{{x}}, {{y}}]{{#span}} from [{{x0}}, {{y0}}] to [{{x1}}, {{y1}}]{{/span}}{{#has_wide}}, about
{{wide}} mm across{{/has_wide}}
{{/each}}

{{! An element as a decorator reads it back (Skins.summary): its {{id}} and {{stage}}, its {{kind}}, a line's {{width}}, its
{{paint}} and {{finish}}, and its {{w}} x {{h}} millimeters at [{{x}}, {{y}}]. }}
# summary

- "{{id}}" ({{stage}}{{^stage}}no stage{{/stage}}): a {{kind}}{{#line}} {{width}} mm wide{{/line}} in
{{paint}}, {{finish}}, {{w}} x {{h}} mm at [{{x}}, {{y}}]

{{! What of a design could not be used, or was laid otherwise (Skins.sanitize): the element's {{id}}, {{most}}, the name it was
{{renamed}}, how much of the surface a base covered in {{percent}}, the element a smear names {{from}}, the {{finish}} written and
the {{finishes}} there are. }}
# fault_most

more than {{most}} elements: the rest are left out

# fault_twice

two elements are called "{{id}}": the second is "{{renamed}}"

# fault_base

{{id}}: a base covers all of its surface - laid to its edges (it covered {{percent}}%)

# fault_smear_from

{{id}}: a smear drags the paint of an element laid before it (`smear`: its id) - "{{from}}" is none - left out

# fault_smear_line

{{id}}: a smear's `line` is the path it is dragged along - left out

# fault_mist

{{id}}: a `mist` is "all" or a closed path it lands on - left out

# fault_finish

{{id}}: "{{finish}}" is not a finish ({{finishes}}) - matte

# fault_stones

{{id}}: its stones are [[x, y, r], ...] millimeters - left out

# fault_paint

{{id}}: no `paint` ("#rrggbb") - left out

# fault_dots

{{id}}: its dots are [[x, y, r], ...] millimeters - left out

# fault_line

{{id}}: its `line` is not a path (SVG's M, L, H, V, C, S, Q, T, A, Z) - left out

# fault_fill

{{id}}: its `fill` is not a closed path (SVG's M, L, C, Q, A, Z ...) or "all" - left out

# fault_shape

{{id}}: an element is a `fill`, a `line`, `dots` or `stones` - left out

{{! What is wrong with a painting of the surface (Skins.face_fit): said to the painter, who paints it again. }}
# fault_dark

nothing is painted: the picture is dark

# fault_moved

the face is not where the bare surface is in the attached picture: moved, grown, shrunk or cropped

# fault_spilled

it is painted past the surface's edge, onto the black around it
