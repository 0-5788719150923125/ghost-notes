{{! THE WORK, IN WORDS - what the work (Work) says of the things it moves to whoever writes its acts: what on the set can be worked
(`parts_report` lines), what an act does in numbers (`check` lines), and what of an act could not be kept, each a fault the code
fills in with what it found. The puppeteer reads them in its prompt and its tools' answers, and the person in the log. Its laws and
its spots are the registries' (Motions): the code fills them in.

What on the set can be worked (Work.parts_report): the work's spot at [{{x}}, 0, {{z}}] cm and its words ({{spot}}); each
{{thing}}, where it stands, its {{w}} x {{h}} x {{d}} cm and whether it is `lit`; and each of its parts, its {{name}} and its
{{bits}}, each a line below. }}
# spot

THE WORK'S SPOT, "work" in any place a law takes (`to`, `around`, `at`): [{{x}}, 0, {{z}}] cm - {{spot}}.

# thing

- "{{thing}}": stands at [{{x}}, {{z}}] cm, {{w}} x {{h}} x {{d}} cm{{#lit}} - it holds a flame and is never
moved whole{{/lit}}

# collection

COLLECTION, with no fixed carrier: name the individual part you need in each move. A whole-collection move
takes one trip per part, in sequence.

# part

- {{#name}}part "{{name}}"{{/name}}{{^name}}an unnamed part{{/name}}: {{bits}}{{^bits}}it only changes (fill,
grow, tint, glow, shown){{/bits}}

{{! ...a part's bits: its {{n}} copies by their {{name}}, each copy's middle {{at}} (`more`: past those shown); its joint's {{kind}}
and {{range}}; its {{points}}, a part with copies its first's; how it {{start}}s, the {{laws}} it runs, the {{kind}} it emits and
the {{minutes}} it goes on; a sheet, a blade, a thing on its side and the {{x}}, {{y}}, {{z}} turn that stands it up; loose. }}
# part_copies

{{n}} copies - "{{name}}" works them all as one, "{{name}} 1" to "{{name}} {{n}}" one alone; each copy's
middle: {{at}}{{#more}}, ...{{/more}}

# part_joint

{{kind}} joint{{#range}} range {{range}}{{/range}}

# part_points

points {{#copies}}(of copy 1) {{/copies}}{{points}}

# part_starts

starts {{start}}

# part_runs

runs {{laws}}

# part_emits

emits {{kind}}

# part_cold

left alone it has gone cold and stopped about {{minutes}} minutes into the video

# part_sheet

a sheet, blank: words can be written on it (`write`)

# part_blade

a BLADE: what soft loose thing it is brought down through, it cuts

# part_side

lies on its side as built: a carry's `turn` [{{x}}, {{y}}, {{z}}] stands it upright, as it was made to stand

# part_loose

LOOSE

{{! What an act does, in numbers (Work.check): an act {{name}} not kept, and the {{notes}} that say why; its {{beat}}, its {{secs}}
seconds and whether it is `under`; that nothing in it moves; and each mover, by its {{label}} ({{n}} copies moved as one), how
far it goes in {{cm}} and how fast at the most, {{through}} of its points passing through something - {{first}} where, at
{{secs}} into it - and {{seated}} of them seated in something as it begins. }}
# no_act

no act called "{{name}}" could be played ({{notes}}{{^notes}}none was kept{{/notes}})

# runs

"{{name}}" (beat {{beat}}) runs {{secs}} s{{#under}} here ("under": as long as its words leave it){{/under}}.

# still

Nothing in it moves from its place: it changes what things are (their fill, size, color, glow).

# mover_copies

{{label}} (all {{n}}, as one)

# hit_top

through the table's top {{secs}} s in

# hit_inside

inside something else {{secs}} s in, at [{{x}}, {{y}}, {{z}}] cm

# travels

- {{label}} travels {{cm}} cm, at most {{fastest}} cm a second. {{#through}}PASSES THROUGH: {{through}} of its
points at the moments looked at - first {{first}}. Fix it: move it clear, `press` it onto the surface, or lift
it.{{/through}}{{^through}}Nothing passes through anything.{{/through}}{{#seated}} It starts seated in
something ({{seated}} of its points, as it was built or left): coming out of it is not counted.{{/seated}}

{{! What of an act could not be kept, each said after the act's name: the {{act}}; a {{thing}}, its {{part}} and its {{parts}}; a
{{name}} that names nothing; the {{law}} a track is; a part's {{kind}} of joint; which {{end}} of an aim, the {{key}} it names
and {{why}} that names nothing; a {{place}}, its {{point}} and the {{points}} there are; how many parts a thing has in {{n}}. }}
# fault_no_grip

{{act}}: "{{thing}}" has nothing fixed to it and no free part to carry: a hand finds nothing of it to move

# fault_trips

{{act}}: "{{thing}}" has nothing that holds its {{n}} parts together ({{parts}}) - moved one at a time, with
time for each trip

# fault_no_part

"{{thing}}" has no part called "{{part}}" (its parts: {{parts}})

# fault_no_thing

no thing in the set is called "{{name}}"

# no_parts

none

# fault_untracked

{{act}}: none of its tracks found anything on the table to move

# fault_no_assembly

this table has no `assembly` for it to work on

# fault_sprinkle

a sprinkle names neither a thing nor where it falls from (`at`)

# fault_unnamed_part

a {{law}} names no part of "{{thing}}" - name one (its parts: {{parts}})

# fault_lit

"{{thing}}" holds a flame, which stays where it was lit: it is never moved whole

# fault_no_working_part

"{{thing}}" has no part called "{{part}}" that works (its working parts: {{parts}})

# fault_no_sheet

"{{part}}" of "{{thing}}" is not a sheet: only a sheet (a slip, a label, a page) is written on

# fault_loose_grow

"{{part}}" of "{{thing}}" is loose: its size is its own, never grown or shrunk - to grind it, bring a tool's
point down onto it, pressed into what holds it (an `aim` whose point `press`es the mortar, going round over
it), and it breaks into pieces and powder by itself

# fault_not_free

"{{part}}" of "{{thing}}" is {{#kind}}a {{kind}}{{/kind}}{{^kind}}not jointed{{/kind}}, not free: it cannot be
carried, aimed or circled (move the whole thing, or give the part a free joint)

# fault_no_turn

"{{part}}" of "{{thing}}" has no hinge or slide for a {{law}} to turn, and the track names no `state`

# fault_named

its {{#end}}{{end}}'s {{/end}}`{{key}}` - {{why}}

# fault_no_point_named

"{{place}}" names no point - write "thing.point", or "thing/part.point" for a part's own

# fault_no_point

"{{thing}}" has no point called "{{point}}" (its points: {{points}})

# fault_no_liquid

{{act}}: "{{thing}}" has no liquid with a `name` in it: it is drunk from, and nothing goes down

# fault_runs

{{act}}: {{part}} already runs all the time (its `runs`) - its {{law}} is left out
