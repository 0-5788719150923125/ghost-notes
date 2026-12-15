{{! WHAT A LEDGER ANSWERS (Ledger, CutoutStills): what is so at a game's table, told to whoever runs the game in the call that asked, and a
refusal in the call that got it wrong. `data/ledgers/game.json` names this file. The code gives each part the names it uses. }}
# needed

It needed {{need}}{{#counted}} successes{{/counted}}, and came to {{came}}: it {{#made}}SUCCEEDS{{/made}}{{^made}}FAILS{{/made}}

# needs.or_less

{{n}} or less

# needs.more_than

more than {{n}}

# needs.less_than

less than {{n}}

# needs.exactly

exactly {{n}}

# needs.or_more

{{n}} or more

# extreme

The die that counted came up {{face}}, its {{which}} face

# changed

{{who}}'s {{field}}: {{was}} -> {{to}}

# map

{{name}} is on the table, {{width}} x {{depth}} {{unit}}s{{#off}}; off the table: {{off}}{{/off}}

# placed

{{figure}} stands at {{at}}{{#shared}}, on the same spot as {{shared}}{{/shared}}

# moved

{{figure}} goes {{far}} {{unit}}s, {{from}} to {{to}}{{#shared}}, onto the same spot as {{shared}}{{/shared}}

# fall

{{figure}}: fall

# rise

{{figure}}: rise

# remove

{{figure}}: remove

# reveal

{{name}} is held up

# board

the view is back on the table

# turn

{{who}}'s turn

# over

the game is over

{{! EVERYTHING AS IT STANDS: `people` ({who, fields}), {{map}} with {{width}}, {{depth}} and {{unit}} where one is down (`mapped`), `figures`
on it ({figure, at, down, owner}), and the names of the sets and of who and what has been drawn. }}
# state

SHEETS
{{#each people}}
- {{who}}: {{fields}}
{{/each}}
{{^mapped}}
NO MAP on the table yet
{{/mapped}}
{{#mapped}}
THE MAP: {{map}}, {{width}} x {{depth}} {{unit}}s, (0, 0) at its far left and x to the right, y toward the viewer
{{#each figures}}
- {{figure}} at {{at}}{{#down}} (down){{/down}}{{#owner}} ({{owner}}'s){{/owner}}
{{/each}}
{{/mapped}}
{{#sets}}
SETS DRAWN SO FAR: {{sets}}
{{/sets}}
{{#drawn}}
DRAWN SO FAR: {{drawn}}
{{/drawn}}
{{#over}}
THE GAME IS OVER: {{how}}
{{/over}}

# refused.needs

could not read what it needs, "{{said}}": write a number it must reach (15), a comparison (<=40, >3), or none. Nothing was thrown.

# refused.no_field

a change names who and which field

# refused.no_number

{{who}}'s {{field}} is {{have}}, not a number

# refused.not_held

{{who}}'s {{field}} holds no "{{what}}": {{list}}

# refused.no_change

a change says by, to, add or remove

# refused.no_map_name

a map needs a name

# refused.no_figure_name

a figure needs a name

# refused.no_map

no map is on the table yet: lay one first

# refused.on_already

{{figure}} is on the map already, at {{at}}

# refused.no_figure

no figure called "{{figure}}" is on the map: {{figures}}

# refused.down

{{figure}} is down already

# refused.up

{{figure}} is standing

# refused.no_picture

a picture needs a name and what it shows

# refused.no_place

a place on the map is [x, y]

# refused.off_map

{{at}} is off the map, which runs 0 to {{across}} across and 0 to {{down}} down

{{! A PAGE of cut-out drawings (CutoutStills). }}
# page.shown

the picture is up: {{set}}{{#angle}} ({{angle}}){{/angle}}{{#cast}}, with {{cast}}{{/cast}}{{^cast}}, empty{{/cast}}{{#new_set}}; a new set, painted from your words{{/new_set}}{{#fresh}}; drawn for the first time: {{fresh}}{{/fresh}} ({{count}} pictures so far tonight)

# page.refused.no_set

a picture is set somewhere: `set`, the place's name. Nothing was shown.

# page.refused.new_set

{{set}} is a new set: `looks` says what the place itself looks like, empty, for the painter (sets so far: {{#sets}}{{sets}}{{/sets}}{{^sets}}none{{/sets}}). Nothing was shown.

# page.refused.crowd

{{n}} in one picture is a crowd: at most {{most}}, the rest are off it. Nothing was shown.

# page.refused.no_cast

each of the cast is {who, pose} or {thing}. Nothing was shown.

# page.refused.no_name

each of the cast is {who, pose} or {thing}: one has no name. Nothing was shown.

# page.refused.twice

{{name}} is in this picture twice. Nothing was shown.

# page.refused.not_drawn

{{name}} has not been drawn yet tonight: say `looks` (what {{name}} looks like, for the painter) and `height` in centimeters. Drawn so far: {{#drawn}}{{drawn}}{{/drawn}}{{^drawn}}none{{/drawn}}. Nothing was shown.

# page.refused.not_there

the camera is close on someone or something in the picture: {{name}} is not in its cast. Nothing was shown.
