{{! WHAT IS BUILT, IN WORDS - what the assembly (Assembly) and its model (AssemblyModel) say to whoever writes for them: the parts and
steps a puppeteer stages a build in (`steps`), what a set dresser writes of the stock (`stock`), the language a modeler designs in
(`model_language`), and what each of them could not use, each a fault the code fills in with what it found. Every one is read by
the agent that wrote what it is about, in a tool's answer or the next prompt, and by the person in the log.

The kinds of part, the steps, the shapes and their fields are the registries' (Assembly.KINDS, Assembly.OPS, AssemblyModel.SHAPES,
AssemblyModel.ANY_SHAPE): the code fills them in, so this file names no kind of part. {{example}} and {{another}} are parts as
written ("<kind> <across>x<deep> <color>"), and {{plain}} the plain kind, its first.

The steps of a build, as a puppeteer reads them (Assembly.describe). The code gives {{example}}, {{another}}, `kinds` ({{kind}},
{{blurb}}, {{sizes}} each), `steps` ({{step}}, {{seconds}}, {{blurb}} and {{fields}}, its fields' lines, each) and `model`: the
show has a model designed. }}
# steps

PARTS (a `part` is written "<kind> <across>x<deep> <color>": "{{example}}", "{{another}}" - the colors are the
table's):
{{#each kinds}}
- {{kind}}: {{blurb}}. Made in {{sizes}}.
{{/each}}

THE STEPS OF A BUILD (each {"do": its name, and its fields}), and about how long each takes at an easy pace:
{{#each steps}}
- {{step}} ({{seconds}} s): {{blurb}}.{{fields}}
{{/each}}
{{#model}}
In `try` and `look`, leave out `at` and it is the place of the next part the model wants; leave out `part` and
it is that part (in a `try`, a near miss for it: another size, or another color).
{{/model}}

{{! What a set dresser writes of the assembly (Assembly.describe_stock). The code gives {{colors}} (the most colors), the plate's
{{least}} to {{most}} studs and its {{size}} unless written, {{stocks}} (the most places), {{kinds}} and {{plain}}. }}
# stock

`assembly`, beside `things` and `light`: what is built on this table, and where the pieces wait. {

"colors": {"its name": "#rrggbb", ...} - every color the pieces come in, up to {{colors}}, named as the work
will name them;

"base": {"size": [across, deep] studs, {{least}} to {{most}} (left out: {{size}}), "color": a color's name,
"at": [x, z] cm where its middle stands (left out: the middle of the picture), "turn": degrees} - what the
build grows on;

"stock": [each place the pieces wait, up to {{stocks}} - {"name": what the work calls it, and where it is:
"thing": the name of a hollow thing you built, an open tub, box, crate or tray, and it is filled ("fill" 0-1,
how full; left out: 0.85), or "at": [x, z] cm and "radius": cm, a loose pile on the table itself; "count": how
many pieces at most (left out: as many as it takes), "colors": {a color's name: how common} (left out: all
alike), "kinds": {a kind's name: how common} (left out: a mixed lot, as {{kinds}})}]

}. Where the show has a model designed, its plate's size and color and its colors are already the model's and
need not be written: say where the plate stands and where the pieces wait. The pieces are drawn for you, as
real as the things are: you never make a thing for a {{plain}}. A container must be really hollow, its inside
wide and open (a thing with a `lathe` or walls of `box` parts, and no lid), and it stays where it stands. What
is dug in is half of what is watched: stand the stock it comes from so its open top is whole in the picture,
near enough to see into, and if that leaves too little room for the plate, write a smaller plate. The plate
turns: nothing stands where its corners swing, which the blueprint keeps clear. What is asked for later is
added to the stock by itself, so a stock is a look and a feel: a mixed tub, a pile, a tray of one color.

{{! What of a table's `assembly` could not be used (Assembly.sanitize): {{most}}, a color's or a stock's {{name}}, a {{stock}}'s, and
the {{names}} or {{kinds}} there are. }}
# fault_colors_most

more than {{most}} colors: the rest left out

# fault_color

the color "{{name}}" is not {name: "#rrggbb"}: left out

# fault_stocks_most

more than {{most}} stocks: the rest left out

# fault_stock_name

a stock needs a name of its own ("{{name}}")

# fault_stock_color

{{stock}}'s colors: no color is called "{{name}}" ({{names}})

# fault_stock_kind

{{stock}}: no kind of part is called "{{name}}" ({{kinds}})

# fault_stock_place

the stock "{{name}}" is neither in a `thing` nor `at` a place: left out

{{! A part that is no part (Assembly.parse_part): the {{text}} written, its {{kind}} and {{color}}, the {{kinds}}, {{colors}} and
{{sizes}} there are. }}
# fault_part_written

a part is written "{{example}}"

# fault_not_part

"{{text}}" is not a part: write "<kind> <across>x<deep> <color>", the kinds {{kinds}}

# fault_part_color

"{{text}}": no color is called "{{color}}" ({{colors}})

# fault_part_size

"{{text}}": a {{kind}} is made in {{sizes}}

{{! An act's steps that could not be used (Assembly.sanitize_ops). }}
# fault_steps_most

an act writes at most {{most}} steps: the rest left out

# fault_step

"{{step}}" is not a step (the steps: {{steps}})

{{! What a step could not do, said after "COULD NOT:" (Assembly.perform): a {{part}} as written, the stud [{{x}}, {{z}}] it was
written at, and what was in the way. }}
# fault_below

a part cannot go below the plate

# fault_taken

stud [{{x}}, {{z}}] at level {{level}} is taken by a {{by}}

# fault_unheld

nothing would hold it {{#level}}at level {{level}}{{/level}}{{^level}}on the plate{{/level}}: no stud meets it
there

# fault_from

no stock is called "{{name}}" ({{stocks}}): it comes from another

# fault_at

`at` is [x, z] or [x, z, level]

# fault_put

{{part}} at [{{x}}, {{z}}] could not go on: {{why}}

# fault_one_stud

{{part}} at [{{x}}, {{z}}] holds by a single stud (it stays, but it would swing)

# fault_none_in

{{part}}: there is none in "{{stock}}"

# fault_unfit

{{part}} at [{{x}}, {{z}}] does not fit, so it is only held there

# fault_no_dig

there is no stock to dig in

# fault_section

no section is called "{{name}}" ({{sections}})

# fault_no_model

there is no model to build: `put` what goes on

# fault_stuck

{{parts}} parts of it have nothing to hold on to yet: what they stand on is not there

# fault_no_wrong

there is no model to get wrong

# fault_few_wrong

only {{done}} of them could go on wrong: nothing near would hold them

# fault_no_undo

there is nothing to take off

# fault_take

nothing stands at [{{x}}, {{z}}] to take

# fault_to

no stock is called "{{name}}": it goes to another

# fault_wreck

nothing stands there to come down

# fault_turn

the plate could not turn by {{degrees}} degrees: it would swing into {{what}}

# pile

the pile "{{name}}"

# fault_wall

a wall is {part, from: [x, z], to: [x, z]}

# fault_wall_bent

a wall runs straight along x or along z: [{{x0}}, {{z0}}] to [{{x1}}, {{z1}}] does neither

# fault_wall_end

the wall's last {{left}} studs have no {{kind}} to close them

# fault_fill

a fill is {part, from: [x, z], to: [x, z]}

# fault_fill_wide

a {{kind}} is not made {{wide}} wide

# fault_fill_end

the fill's last {{left}} studs have no {{kind}} to cover them

{{! What an act comes to (Assembly.report_of): what it {{did}}, its {{steps}}, its {{natural}} and {{least}} seconds, each thing it
could not do, and the model as it leaves it. }}
# report

It does: {{did}}{{^did}}nothing{{/did}}. {{steps}} steps; about {{natural}} s at an easy pace ({{least}} s at
the quickest it can go).

# could_not

COULD NOT: {{what}}

{{! The model as it stands, level by level (Assembly.model_text), a letter a cell under each level. }}
# plate_empty

The plate is empty.

# plate

{{pieces}} pieces, x {{x0}} to {{x1}}, z {{z0}} to {{z1}} (far to near), up to level {{top}}:

# plate_level

level {{level}}:

{{! How far a designed model stands (Assembly.progress_text): {{standing}} of its {{parts}}, {{left}} to go in about {{minutes}},
`sections` ({{section}}, {{up}} of {{count}} each), and {{wrongly}}. }}
# progress

The model now stands at {{standing}} of {{parts}} parts ({{left}} still to go, about {{minutes}} minutes at
the rhythm):
{{#each sections}}
{{section}}: {{up}} of {{count}}
{{/each}}
{{#wrongly}}
and {{wrongly}} on it wrongly, which must come off.
{{/wrongly}}

{{! THE MODEL'S LANGUAGE, as a modeler reads it (AssemblyModel.describe). The code gives the plate's {{least}} to {{most}} studs,
{{colors}} and {{sections}} (the most of each), {{plain}}, `shapes` ({{shape}}, {{blurb}} and {{fields}}, its fields' lines,
each), {{any}} (what any shape takes, a line each), {{funcs}}, and the {{lo}} to {{hi}} parts aimed for, {{over}} too many. }}
# model_language

A MODEL IS {"name": what it is in plain words, "size": [across, deep] studs of its plate, {{least}} to
{{most}}, "colors": {a name: "#rrggbb", up to {{colors}}}, "base_color": the plate's color, "sections": [each
{"name", "about": a short phrase, "shapes": [...]}, in the order they are built, up to {{sections}}]}.

THE GRID: a cell is one stud across and one level up. x runs left to right, z from far to near, both from 0 on
the plate, and y up from 0 on the plate. A level is thin: 3 levels are a {{plain}}'s height, and a stud is
about as wide as 2.5 levels are tall, so a cube is about 8 cells across, 8 deep and 20 up, and a door a figure
could use is 2 across and 12 up.

THE SHAPES, painted into it in the order written, each {"shape": its name, and its fields} (a later one over
an earlier one wins):
{{#each shapes}}
- {{shape}}: {{blurb}}.{{fields}}
{{/each}}
ANY SHAPE ALSO TAKES:
{{any}}
A FORMULA: numbers, x, z and y, + - * / % ^, parentheses, and {{funcs}}. patch(a, b) is smooth noise from 0
to 1, even about a half (noise2(a, b) the same from -3 to 1): scale what goes into it to set how broad its lumps are.

WHAT IT COMES TO: you say the shapes, and the real parts are worked out for you: the fewest that will do, each
course's joints off the last's, hollow inside where nobody can see. Aim for {{lo}} to {{hi}} parts in all:
about five seconds each, so that is most of an hour's work. Over {{over}} is too many. What costs parts is
edge, not size: a wide floor is a few big plates, and a rough shoreline is many small ones. A heavy color
change a level at a time costs a plate each; on whole courses of 3 levels it costs nothing.

{{! What of a model could not be used (AssemblyModel.make), beside a color's `fault_color` and a part's faults above: {{most}}, a
{{name}}, a {{shape}} and its {{key}}, {{formula}} and {{error}}, and the {{shapes}} and {{colors}} there are. }}
# model_fault_object

a model is an object: {name, size, colors, sections}

# model_fault_colors_most

more than {{most}} colors: "{{name}}" left out

# model_fault_no_colors

no colors: a model needs {"colors": {"its name": "#rrggbb"}}

# model_fault_base_color

base_color "{{name}}" is none of the colors

# model_fault_sections_most

more than {{most}} sections: the rest left out

# model_fault_shapes_most

more than {{most}} shapes: the rest left out

# model_fault_shape_object

a shape is {"shape": ..., ...}

# model_fault_no_sections

no sections: a model needs {"sections": [{"name", "shapes"}]}

# model_fault_shape

"{{shape}}" is not a shape ({{shapes}})

# model_fault_color

a {{shape}}'s color "{{name}}" is none of the colors ({{colors}})

# model_fault_formula

a {{shape}}'s {{key}} "{{formula}}": {{error}}

# model_fault_box

a box needs `from` and `to`, each [x, z, y]

# model_fault_round

a round needs `at` [x, z], `radius` and `y` [from, to]

# model_fault_ball

a ball needs `at` [x, z, y] and `radius`

# model_fault_land

land needs `height`, a formula of x and z

# model_fault_where_if

where needs `if`, a formula of x, z and y

# model_fault_where

a where needs `from` and `to`, each [x, z, y]: where to look

# model_fault_line

a line needs `points`, at least two

# model_fault_roof

a roof needs `from` and `to`, each [x, z]

# model_fault_part

a part could not be read

# model_fault_part_at

a part needs `at` [x, z, level]

{{! ...and a part that holds on to nothing: the {{part}}, its cell and its {{section}}. }}
# model_floating

{{part}} at [{{x}}, {{z}}, {{level}}] of "{{section}}"

{{! What a model comes to, as the modeler reads it back (AssemblyModel.report): its {{name}}, {{parts}}, plate, {{top}} and {{cm}};
`sections` ({{section}} and {{count}}, laid out in columns, and {{about}}, each); one of `too_many` ({{over}}), `few` and `long`
({{lo}} to {{hi}}); {{floating}} and {{some}} of them; and its `notes`. }}
# model_report

"{{name}}": {{parts}} parts, on a plate of {{across}} x {{deep}} studs, {{top}} levels tall ({{cm}} cm).
{{#each sections}}
{{section}} {{count}} parts{{about}}
{{/each}}
{{#too_many}}
THAT IS TOO MANY: at most {{over}}. Use `step` 3 on land, fewer small things, wider sizes.
{{/too_many}}
{{#few}}
That is few for what the time allows: {{lo}} to {{hi}} is the aim. It can be bigger, and it can have more in
it.
{{/few}}
{{#long}}
That is more than the aim of {{lo}} to {{hi}}, and it may run long.
{{/long}}
{{#floating}}
{{floating}} PARTS HOLD ON TO NOTHING, no stud joining them to the plate: most often a thing standing in the
air over ground lower than you thought, or parts side by side with nothing across them, for what lies beside
another is not joined to it. Run it down to the ground, or lay another course across. For one: {{some}}.
{{/floating}}
{{#each notes}}
NOTE: {{it}}
{{/each}}

{{! The model from straight above (AssemblyModel.plan_text), a row of letters under it for each z. }}
# model_plan

From straight above, z from far (top) to near, each stud's highest color by its first letter (. nothing):
