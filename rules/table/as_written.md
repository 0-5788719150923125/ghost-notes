{{! THE SET AS IT IS WRITTEN - what the engines say of a set somebody wrote: what was built of it, what could not be, where its things stand and what
moves in it. Each part by the name its engine asks for it. }}

{{! --- Where things stand, as somebody wrote them and as they came to stand ([LayoutPlacer]) }}
{{! Where each thing stood. A thing the table made smaller to fit is said at the size it is shown, never as a fault. }}
# stood_placed

- {{name}} ({{place}}): {{x}} cm {{#right}}right{{/right}}{{^right}}left{{/right}} of the middle, {{z}} cm
{{#near}}toward the camera{{/near}}{{^near}}back{{/near}}; {{tall}}% of the picture's height{{#shrunk}} -
shown at {{size}}% of its size, to fit (as it may be){{/shrunk}}

# stood_written

- {{number}}{{name}}: {{#rests}}on {{on}} ({{up}} cm up) {{/rests}}at {{at}}; {{tall}}% of the picture's
height{{#notes}} - {{notes}}{{/notes}}

# left_off_why

- {{number}}{{name}}: LEFT OFF - nowhere within {{most}} cm of where it was written may it stand ({{why}})

# left_off

- {{name}}: LEFT OFF - no room for it in its place, clear of {{#carded}}the cards{{/carded}}{{^carded}}the
work's room{{/carded}}, in the shot and not in front of another group

{{! What is wrong with a thing written where it stands. Out of the shot for the work or for what it gives, or partly cut off by the
frame's side, is no fault: a full table runs off the sides. }}
# moved

MOVED {{cm}} cm from where it was written, {{written}}: {{why}}

# cut_top

{{height}} cm tall where the frame shows {{room}} cm: its top is cut off - stand it nearer the host, or make
it shorter

# out_giving

out of the shot, giving the picture {{gives}}

# out_worked

out of the shot, waiting there for the work to bring it in

# out_idle

NOT IN THE SHOT and giving the picture nothing - no light, no shadow, nothing rising into it: move it in, or
take it off

# part_shown

only {{shown}}% of it is in the shot

{{! A free part or loose thing built into what is round it. }}
# laid_out

- {{what}} was built {{mm}} mm into {{in}}, and is laid out of it as a hand would set it down: write it
resting there

# laid_through

- {{what}} stands {{mm}} mm through {{in}}, which has no room for it: give it room (a hole, a ring, a box with
`wall`) or stand it elsewhere

# odd_entry

an entry that is not {name, at, turn, scale} - left out

# unput

nothing called "{{name}}" has been put - make it with put first

# fixed_stands

"{{name}}" is one of the show's own props: it stands where the brief puts it - build round it

# fixed_size

"{{name}}" stands at the size the brief writes - its scale is not changed

# unplaceable

"{{name}}" {{where}} - not placed

{{! Where a thing never placed stands: the cards' box where the table keeps it, a strand along its path. }}
# stands_by

{{#box}}stands where the table keeps the cards' box{{/box}}{{^box}}lies where its path is written{{/box}}

# bad_at

"{{name}}": `at` is two numbers, [x, z] in centimeters - not moved

# not_number

"{{name}}": `{{key}}` is a number - unchanged

# no_rest

"{{name}}": nothing called "{{on}}" has been put for it to rest on - it stays where it was

# self_rest

"{{name}}" cannot rest on itself - it stays where it was

{{! Every thing on the blueprint, in words, numbered as put numbers it. }}
# plan_unplaced

{{head}}: NOT YET PLACED - give it `at`{{#on}} ("{{on}}", which it is `on`, is not on the table){{/on}}

# plan_unbuilt

{{head}}: nothing the builder can make

# plan_left_off

{{head}}: LEFT OFF - written {{where}}, and nowhere within {{most}} cm of it may it
{{#rests}}rest{{/rests}}{{^rests}}stand{{/rests}} ({{#known}}{{why}}{{/known}}{{^known}}no room{{/known}})

# plan

{{head}}: {{where}}{{#scaled}}, at {{scale}}% of its size{{/scaled}}{{#rests}}; resting on {{on}}, {{up}} cm
up{{/rests}}{{#seen}}; foot {{x}} x {{z}} cm, {{height}} cm tall - its spot shows {{room}}
cm{{notes}}{{#hands}}; it stands in the host's hands{{#carded}}, in front of the
cards{{/carded}}{{/hands}}{{/seen}}{{^seen}}; its spot shows {{room}} cm{{/seen}}

{{! A height a spot shows where the frame's top never comes down over it. }}
# any_height

any height

{{! Where a thing is written to stand, and on what it rests. }}
# where

{{#box}}by the deck{{/box}}{{#draped}}draped{{/draped}}{{#over}}on {{on}}, over its
middle{{/over}}{{#loose}}not yet placed{{/loose}}{{#at}}{{#on}}on {{on}} {{/on}}at {{at}}{{#turn}}, turned
{{turn}}{{/turn}}{{/at}}

# unbuilt_thing

{{number}}. {{name}}: NOTHING BUILT - {{#troubles}}{{troubles}}{{/troubles}}{{^troubles}}it has no part the
builder can make{{/troubles}}

# thing

{{number}}. {{name}} ({{where}}{{#group}}, group {{group}}{{/group}}): {{size}}, {{parts}}
part{{^one}}s{{/one}}{{#lit}}, {{flames}} flame{{^one_flame}}s{{/one_flame}}{{/lit}}{{#top}}; its top holds
what is set on it, {{top_w}} x {{top_d}} cm and {{top_up}} cm up{{/top}}{{^top}}; its top holds nothing set on
it{{/top}}

# shrunk

larger than {{cm}} cm across: built smaller, whole

# triangles

past the {{most}} triangles a thing may be built of: its last {{over}} part{{^one}}s{{/one}} left out - fewer
points, sides or copies make room

# unlit

{{unlit}} of its flames stay unlit: a table lights at most {{things}} things, {{flames}} flames on one

# too_tall

{{height}} cm tall, and where it stands the frame shows only {{room}} cm: its top will be cut off

# not_place

"{{place}}" is not a place: it will stand at the back

# at_unplaced

its `at` is not [x, z] in centimeters: it is not placed

# rests_on_nothing

nothing called "{{on}}" has been put for it to rest on: it stands on the table

{{! The table as a whole against what the look asked for: lit things, and the others. }}
# tally

The table: {{lit}} lit thing{{^one_lit}}s{{/one_lit}} ({{asked}} asked for), {{others}} other
thing{{^one_other}}s{{/one_other}} (at most {{most}}).

{{! --- What cannot be built of a thing or a material ([Props]) }}
{{! What the builder cannot make of a thing as written, one line each. }}
# no_parts

it has no parts

# past_parts

part {{part}} and the rest: past the {{most}} parts a thing may have - left out

# not_part

part {{part}} is not a part - left out

# too_deep

group {{part}} is more than {{most}} groups deep - left out, with everything in it

# not_shape

part {{part}}: "{{shape}}" is not a shape - left out

# lathe_short

part {{part}}: a lathe's profile needs two [radius, height] points or more - left out

# tube_short

part {{part}}: a tube's path needs two [x, y, z] points or more - left out

# sculpt_bare

part {{part}}: a sculpt needs `strokes`, each with `points` [[x, y, z, r], ...] - left out

{{! A rod thinner than the sculpt is cut comes out broken: said before it is built, with how thick to make it. }}
# sculpt_thin

part {{part}}: stroke {{stroke}} is {{thick}} cm thick at its thinnest, finer than this sculpt is cut (about
{{cell}} cm) - it may come out broken or vanish: make it thicker, or the sculpt smaller

# part_note

part {{part}}: {{note}}

# flame_still

part {{part}}: a part with a flame never moves - its move is left out

# warp_bad

part {{part}}: its warp is not {"bend": ..., ...} - not warped

# warp_unknown

part {{part}}: "{{warp}}" is not a warp - ignored

# warps_wrong

the thing's warps: {{problem}} - built as the rest of them say

# no_material

part {{part}} names no material - painted in the episode's colors

# unknown_material

part {{part}}: "{{material}}" is not one of the table's materials - painted in the episode's colors

{{! What the builder cannot make of a material as written. }}
# material_not

"{{name}}" is not a material {kind, color, ...} - painted

# material_kind

"{{name}}": "{{kind}}" is not a kind of material - painted

# material_color

"{{name}}": its color is not #rrggbb - one of the episode's colors

# material_play

"{{name}}": "{{play}}" is not a play of light - none

{{! --- A prop put from the library ([ThingLibrary]) }}
# kept_none

nothing called "{{name}}" is kept in the library - search it with library

# kept_fixed

"{{name}}" is one of the show's own props, which stand already

{{! --- The top and its layers ([BuiltTop]) }}
# table

The table: {{table}}.

# no_layers

(No layers are put yet, so the painting lies on it as a 120 x 72 cm cloth, as on every table before. Put
`layers` to lay your own, or `layers: []` for a bare top.)

{{! --- What is built on it ([Assembly]) }}
# assembly

The assembly: {{#none}}none{{/none}}{{^none}}a plate of {{size}} studs, stock: {{stock}}{{/none}}.
{{#each said}}
- {{it}}
{{/each}}

{{! What is built is in the picture whole, by the end. }}
# model_cut

THE MODEL WOULD BE CUT OFF: where its plate stands, its top rises {{cm}} cm past the top of the picture. Bring
the plate toward the host until all of it is seen (`base` `at`: the larger its z, the nearer).

# model_whole

All of the model is in the picture where its plate stands, with {{cm}} cm to spare at its tallest.

{{! --- The light, and what moves in it ([Lights]) }}
# no_light

The light: none of its own - the table is lit as every table was, by a lamp over it and candles in the room.

# light

The light: {{light}}.

# sun_reach

The sun reaches {{seen}}% of the table the camera sees{{#carded}}, and {{cards}}% of where the cards lie (the
deck, the shuffle, the spread){{/carded}}.

# clouds_over

Clouds: the sun is behind them all the while - the sky is covered, the sun a glow through it.

# clouds_none

Clouds: none crosses the sun in the first ten minutes ({{cloud}}% of the time in cloud) - give them more
cover, or bigger ones.

# clouds

Clouds: the sun is behind cloud {{cloud}}% of the first ten minutes - {{passings}} passing{{^one}}s{{/one}}
over it, {{#range}}each {{least}} to {{most}} s{{/range}}{{^range}}{{most}} s{{/range}}.

# birds

Birds: {{birds}} crossing{{^one}}s{{/one}} in the first ten minutes, each shadow over the table for about
{{over}} s.

# lamp_moved

- "{{name}}" would be seen where it was put: moved up out of the shot, to {{cm}} cm over the table.

# shadows

Shadows out of the shot:

{{! Where a shadow out of the shot falls: how much of what the camera sees and of where the cards lie, and whether it was raised
along its light's ray to stay out of the shot. }}
# shadow

- "{{name}}" ({{kind}}, {{#around}}round {{by}}{{/around}}{{^around}}{{#sun}}the
sun's{{/sun}}{{^sun}}{{by}}'s{{/sun}}{{/around}}): {{#misses}}its shadow misses the table the camera sees -
aim it nearer the middle, or let it hang lower{{/misses}}{{^misses}}its shadow covers {{seen}}% of the table
the camera sees, {{where}}{{#carded}}, and {{cards}}% of where the cards lie{{/carded}}{{/misses}}{{#raised}};
raised along its light to {{cm}} cm, out of the shot and clear of the table{{/raised}}.

{{! Where on the table a point is. }}
# over

over {{#far}}far {{/far}}{{#near}}near {{/near}}{{#left}}the left{{/left}}{{#right}}the
right{{/right}}{{#middle}}the middle{{/middle}}

{{! The light in a line, for the table's own picture: what moves in it that a still picture does not show. }}
# light_line

The light in this picture: {{light}}{{#still}} - photographed with {{#sun_out}}the sun
out{{/sun_out}}{{#both}} and {{/both}}{{#no_bird}}no bird crossing{{/no_bird}}{{/still}}{{#moving}}; watch
{{moving}} to see {{#many}}them{{/many}}{{^many}}it{{/many}} move{{/moving}}.

{{! What moves in the light where nothing does. }}
# still_light

nothing that moves

{{! --- The wind ([Winds]) }}
# wind

The wind{{^written}} (none written: still air, a faint breath){{/written}}: {{gusts}} gust{{^one}}s{{/one}} in
the first ten minutes, the strongest {{most}} m/s over a breeze of {{breeze}}.

# held_fast

- "{{name}}": nothing lying is ever lifted (grip 1).

# lifts

- "{{name}}": {{lifts}} of those gusts blow hard enough ({{lift}} m/s) to lift what lies on the
cloth{{^lifts}} - none will: lower its grip, or give the wind more gusts{{/lifts}}.

{{! --- The sound ([Soundscape]) }}
# no_sound

The sound: none - the host alone, in a quiet room.

# sound

The sound: {{sound}}.

# wind_silent

- the light's wind blows silently: give the sound a `wind` if it should be heard

# ride_unheard

- the ride is felt and never heard: give the sound a `ride` if it should be heard

# ride_silent

- the sound's `ride` is silent: the table has no `ride`

{{! --- What it is aboard, and what moves with it ([Rides]) }}
# no_ride

The ride: none - the table stands still.

# ride

The ride: {{ride}} - {{how}}. The camera rides with the table: a faint buzz, a quick jolt at a bump.

# knock

a wheel knocks over a rail joint every {{s}} s

# patter

small jolts {{n}} times a second

# jolt

a hard jolt about every {{s}} s

# no_jolt

no hard jolt

# moving

What moves with it: {{moving}}.

# none_moving

Nothing on the table moves with it yet: give a part or a group that would really move a `move`.

{{! What a moving part does, by its move's kind. }}
# move_kind

{{#sway}}sways{{/sway}}{{#tremble}}trembles{{/tremble}}{{#swing}}swings{{/swing}}{{#needle}}a
needle{{/needle}}{{#rock}}rocks{{/rock}}{{#slosh}}a liquid that sloshes{{/slosh}}

# moves

moves: {{moves}}

{{! What moves in a built thing: each kind, how many, where it is held and how fast it rings on the ride. }}
# mover

{{kind}}{{#many}} x{{n}}{{/many}}, held at [{{x}}, {{y}}, {{z}}]{{#hz}}, {{hz}} times a second{{/hz}}

# movers

{{movers}}{{#still}} - nothing moves it yet: the table has no ride and no wind{{/still}}

{{! --- The air ([Effects]) }}
# unbuilt_air

- {{name}}: NOT BUILT - {{#troubles}}{{troubles}}{{/troubles}}{{^troubles}}there is more air than a table
holds{{/troubles}}

# fog

fog {{where}}, density {{density}}, reaching {{height}} cm

# motes

{{count}} {{where}}, {{size}} mm{{#lit}}, lit{{/lit}}

# burst

{{look}} on {{on}} ({{#listed}}times {{times}}{{/listed}}{{^listed}}{{which}}{{/listed}}), {{count}} of them,
{{size}} mm

# drift

{{look}} {{#above}}falling from overhead{{/above}}{{^above}}blown in on the wind{{/above}}, one every
{{every}} s or so and up to {{shake}} a gust, {{size}} mm, {{settle}}% settling, grip {{grip}}{{#lies}},
{{lying}} lying at the start{{/lies}}

# air_kind

"{{kind}}" is not a kind of effect ({{kinds}})

# air_where

"{{where}}" is not a place in the air: {{places}}

# air_look

"{{look}}" is not a look of {{kind}}: {{looks}}

# air_size

a {{look}} is {{least}} to {{most}} mm: its size was kept within that

# air_speck

a {{look}} is a dark speck and carries no light: it was left unlit

# drift_look

"{{look}}" is not a look of drift: {{looks}}

# drift_size

{{look}} are {{least}} to {{most}} mm: their size was kept within that

# drift_from

"{{from}}" is not where a drift comes from ({{froms}}): above

# air_moment

"{{on}}" is not a moment: {{moments}}

# air_jumper

no card leaps out of the deck in this episode: a burst on "jumper" would never be seen

{{! The air in a line, for the table's own picture: what is in it, and that a burst is watched. }}
# air_fog

{{name}} (fog, {{where}})

# air_drift

{{name}} ({{look}}, one every {{every}} s or so{{#lies}}, {{lying}} lying{{/lies}})

# air_line

The air in this picture: {{#still}}{{still}}{{/still}}{{^still}}none still{{/still}}.{{#bursts}} Its
{{bursts}} burst{{^one}}s{{/one}} only show at {{#one}}its{{/one}}{{^one}}their{{/one}} moment - watch
{{#one}}it{{/one}}{{^one}}each{{/one}}.{{/bursts}}

{{! --- A set as it is handed in ([SetPart]) }}
# no_set

the format has no table of its own

# not_json

the table was not JSON

# not_built

nothing on the table could be built
