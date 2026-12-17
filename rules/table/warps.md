{{! A THING'S WARPS - the chain of nonlinear transforms worked on a whole thing ([Deforms]), as whoever designs a prop reads it.
Each step is a row of Deforms.STEPS: its key, its numbers and what it does. }}
# told

THING WARPS: a whole thing - every part of it that holds still, as one shape - can be reshaped by its own `warps`, a list of
steps beside its `parts`, worked in order, each on what the one before made: heights measured from the thing's base, and the
middle it narrows, twists and bends about the middle of the whole thing seen from above. Lengths are centimeters, turns
degrees. A part's `warp` reshapes that part alone; a thing's `warps` reshape everything together, so a tower of many parts
narrows, twists or sways as one. Each step is `{"use": ..., its numbers}`:

{{#each steps}}
- `{{key}}` ({{fields}}): {{blurb}}
{{/each}}

A tower that narrows and turns as it rises is `[{"use": "taper", "by": 0.4}, {"use": "twist", "by": 60}]`; a trunk that sways is
a `curve` whose points shift a little each way; a bulb or a waist is a `curve` of widths.
