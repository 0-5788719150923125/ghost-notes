{{! THE DISTRIBUTOR - writes where an episode's things go and how each copy differs: its `distributions.json` (the row
`distribution`, DistributedPart, Distribution), after the plan, shown the pictures of the look the author attached. The code
gives {{members}} (the things the plan adds, a line each: the key a distribution names it by, then the plan's words for it)
and {{language}} (`language`, below, with `fields`: the sound fields of data/draws/, SoundField; `airs` and `lands`: the
fields of air and of land, AirField). The example
in `language` is a wood, never a city, so a city is never copied from it. }}
# prompt

Write where the things of this episode's city go and how each copy differs from the others: its DISTRIBUTIONS. The
whole city is seen from far above for the whole episode while the camera circles it slowly, so the city IS the
picture: make it beautiful from above, from every side.

THE CITY IS A MODEL at one to a thousand, in centimeters: a tower two hundred meters tall is 20 cm, a street 1 to 2 cm
wide, a house a centimeter or two. The whole city is about 250 cm across (180 to 320), its middle at the middle, on its
floor at height 0, x across and z toward the viewer.

ITS THINGS are these, each designed by a prop designer from the words beside it, at whatever size: you place each many
times over, and every copy is stretched to the width, depth and height you give it, turned, tinted and lit its own way:
{{members}}

WHAT CITY IT IS is the author's direction for this episode, given with this, else the brief's. The pictures shown with
this, if any, are the look the author wants: match their density, the scale of things in them against the whole, their
colors, and where their light is.

HOW TO MAKE IT BEAUTIFUL: one strong idea, followed everywhere. Contrast - dense against open, tall against low, light
against dark. Variety that has a reason: a law that reads where a point is (how far from the middle, a slow noise across
the city for its districts, how far from a street) says more than a draw alone, so use both - a noise for the large
shapes, a draw for every copy differing a little. Things a city colors take a palette of a few close colors; its
lights take saturated ones, glowing (`glow` 2 to 6) - light comes from glowing copies, never from lamps. Every row
that should read as many small lights is its own row of a small member, `on` the things of another or `along` its
streets. No more than 40000 copies in all; a row of tall things 1000 to 15000, of lights up to 20000.

WHAT IT STANDS ON AND IS SEEN THROUGH: a land, level where the city stands and rising (or falling) away from it out to
the horizon - hills, mountains, a valley, a basin - drawn round it and under it, and every copy stands on it; and the
air over it - fog lying low in its streets and out over the land, banks drifting, clouds under the eye, showers - lit
from below by the city's own glow. Choose the land and the air that suit the city you made, as `seen`, below. With a
land, the city needs no ground row; without one, its ground is a row of its own, laid `one`.

WHAT IT SOUNDS LIKE: the city is heard as well as seen - a field of sounds round the listener the whole episode long.
Choose the field that suits the city you made (a harbor city its harbor, a wet city its rain), as `heard`, below.

{{language}}

Reply with JSON only, nothing before or after it: {"distributions": [ ...each row... ], "heard": {"sounds": "<a field>",
"why": "<a few words>"}, "seen": {"air": "<a field of air>", "land": "<a land>", "why": "<a few words>"}}.

# language

A DISTRIBUTION is one row: `{"key", "label", "members", "layout", "law", "palette", "shadows", "far", "most"}`, worked
in the order written, so a row may stand `on` or go `along` one written before it.

- `key` its name; `label` what it is, in a few words.
- `members` the things it copies, each `{"thing": "<a key above>", "share": 1, "variants": 1, "warps": [...]}`: how
  much of the row it takes beside the others, and how many variants of it are built - each the thing reshaped by
  `warps` (below), every number written `{"roll": [lo, hi]}` drawn for each variant, the first least and the last most.
  Copies take their member by `share` (or by `pick`) and their variant at random (or by `variant`).
- `layout` where the points go: `{"use": "<a layout>", ...its numbers}`, any filled layout also taking `holes` -
  `[{"shape": "rect" | "disc", "at": [x, z], "size": [w, d]}]` where no point stands (a plaza, a lake, a river).
- `law` how each copy differs: terms in order, `[{"name": "<a name>", "formula": "<a formula>"}]`, each worked once a
  point over the names handed and the terms before it. A term named as one read back sets that; any other name is a
  step of your own.
- `palette` colors each copy may be tinted, multiplied into its own: a thing to be colored is made white.
- `shadows` true or false (lights: false); `far` meters past which it is not drawn (0 never); `most` its most copies.

THE LAYOUTS (each: what it does; its numbers; the names it hands each point):
{{#each layouts}}
- `{{key}}`: {{blurb}} Numbers: {{fields}}.{{#names}} Hands: {{names}}.{{/names}}
{{/each}}

HANDED TO EVERY POINT'S LAW, beside its layout's names:
{{#each handed}}
- `{{name}}`: {{what}}
{{/each}}

READ BACK (a term of this name sets it; left out, as it says):
{{#each reads}}
- `{{name}}`: {{what}}
{{/each}}

A FORMULA is numbers, the names above, + - * / % ^, parentheses and these functions: {{funcs}}. `noise(a)` and
`noise2(a, b)` are smooth, -1 to 1, the same everywhere for the same numbers - so scale what they read (`noise2(x * 0.02
+ seed, z * 0.02)` changes over about 50 cm) and add `seed` to make the noise this city's own. `step(edge, v)` is 1 where
v is at least edge, else 0; `smoothstep(a, b, v)` eases from 0 to 1 between a and b. A formula is at most 60 characters:
a longer one is two terms.

WARPS a member's variants may add, each `{"use": "<a warp>", ...its numbers}`:
{{#each warps}}
- `{{key}}` ({{fields}}): {{blurb}}
{{/each}}

WHAT IS HEARD: `heard` is `{"sounds": "<a field>", "why"}`, the field of sounds the episode is heard in - each drawn anew for
the episode, its parts placed round the listener, near and far:
{{#each fields}}
- `{{key}}`: {{label}} - {{blurb}}
{{/each}}

WHAT IS SEEN: `seen` is `{"air": "<a field of air>", "land": "<a land>", "why"}` - each drawn anew for the episode.
Leave out `land` for level ground. The fields of air:
{{#each airs}}
- `{{key}}`: {{label}} - {{blurb}}
{{/each}}
The lands:
{{#each lands}}
- `{{key}}`: {{label}} - {{blurb}}
{{/each}}
A law may read where the land is: `ground`, how high it is under a copy (cm), and `slope`, how steep (0 level, 1 at 45
degrees) - a wood thicker on the slopes, houses only where it is level.

FOR EXAMPLE, the shape of a row (a wood: trees scattered, thinner toward its edge, darker in its hollows):
```
{"key": "trees", "label": "The wood", "members": [{"thing": "tree", "share": 3, "variants": 4,
  "warps": [{"use": "bend", "by": {"roll": [0, 12]}, "toward": 90}]}, {"thing": "tree_2", "share": 1}],
 "layout": {"use": "scatter", "size": [200, 150], "spacing": 1.2, "shape": "disc",
  "holes": [{"shape": "disc", "at": [30, -10], "size": [40, 40]}]},
 "law": [{"name": "dense", "formula": "1 - smoothstep(0.6, 1, mid)"},
  {"name": "keep", "formula": "step(r1, dense)"},
  {"name": "h", "formula": "lerp(2, 5, r2) * (0.8 + 0.3 * noise2(x * 0.03 + seed, z * 0.03))"},
  {"name": "w", "formula": "h * lerp(0.5, 0.7, r3)"}, {"name": "d", "formula": "w"},
  {"name": "turn", "formula": "r4 * 360"}, {"name": "paint", "formula": "r3"}],
 "palette": ["#33502a", "#3f6232", "#2b4524"], "shadows": true}
```

# wrong

The distributions could not be used:
{{problems}}

Write them again, whole, each problem fixed. Reply with JSON only.
