{{! THE SCENE AS AN AGENT PLACING ITS THINGS READS IT (SceneLook): a set measured, and what each picture of it is. Read by a
designer refining one prop where it stands (PropTools `scene`) and by the one refining the whole scene (SceneTools `scene`).

THE NUMBERS ARE WHAT A PLACE IS WRITTEN FROM: an agent that sees only pictures guesses distances, so every thing is given as a
box and a footprint in the same centimeters a place moves it by, and what is wrong (things in each other, off the top, in a
stretch the show keeps clear) is said outright.

WHAT THE VIDEO SHOWS IS SAID FROM THE SHOW'S OWN CAMERA (`sight`, one for each moment looked through): which things are in
its frame, and what stretch of each top. An agent told only where things stand places them where no camera looks.

The code gives: {{place}} ("the study"); {{sights}} (each `sight` or `no_sight` below, said; `has_sights`); the lists `tops`
({name, y, x0, x1, z0, z1}), `clear` ({x0, x1, z0, z1}),
`things` ({n, name, what, middle, size, x0, x1, z0, z1, foot, top; `has_asked` {{asked}}; `has_moved` {{moved}}; `placed`: a
place can move it; `focus`: the one asked about}), `into` ({a, b, by}), `near` ({other, by; `into`, `touching`, `apart`}); the
texts {{off}} and {{kept}}; {{focus}}; and a `has_` flag for each. }}
# report

{{place}}, in centimeters: x toward the viewer's right, y up, z toward the viewer. The viewer looks down on it from the near
side (greater z), so what stands nearer hides what lies behind it.
{{#has_tops}}

THE TOPS things stand on:
{{#each tops}}
- {{name}}: its top at y {{y}}, reaching x {{x0}} to {{x1}} and z {{z0}} to {{z1}}
{{/each}}
{{/has_tops}}
{{#has_clear}}

KEPT CLEAR - the show lays its own thing here (in the pictures, a plain pale slab), and nothing else stands in it:
{{#each clear}}
- x {{x0}} to {{x1}}, z {{z0}} to {{z1}}
{{/each}}
{{/has_clear}}
{{#has_sights}}

{{sights}}
{{/has_sights}}
{{^has_sights}}

THE SHOW'S CAMERA IS NOT KNOWN HERE: the note's show is not up in the app, so nothing in this report says what the video sees.
Say so to whoever asked before placing anything by what is seen.
{{/has_sights}}
{{#has_things}}

EVERY THING, numbered as the pictures number it - the name a place is written under, what it is, its middle, its size (across,
tall, deep), and the footprint it stands on:
{{#each things}}
- [{{n}}] {{name}} - {{what}}: middle {{middle}}, size {{size}}, standing on x {{x0}} to {{x1}} and z {{z0}} to {{z1}}, from y {{foot}} up to {{top}}{{#has_moved}}; moved from where the set stands it by {{moved}}{{/has_moved}}{{^placed}}; the set's own: no place moves it{{/placed}}{{#focus}}; THE ONE ASKED ABOUT{{/focus}}
{{/each}}
{{/has_things}}
{{^has_things}}

Nothing stands in it yet.
{{/has_things}}
{{#has_into}}

IN EACH OTHER - each pair's boxes pass into each other by this much, and one of the two must move:
{{#each into}}
- {{a}} and {{b}}: {{by}} cm
{{/each}}
{{/has_into}}
{{^has_into}}
{{#has_things}}

No two things pass into each other.
{{/has_things}}
{{/has_into}}
{{#has_off}}

NOT WHOLLY ON A TOP (part of its footprint hangs over the edge): {{off}}
{{/has_off}}
{{#has_kept}}

STANDING IN A STRETCH KEPT CLEAR: {{kept}}
{{/has_kept}}
{{#has_focus}}
{{#has_near}}

{{focus}} MEASURED AGAINST WHAT IS NEAR IT:
{{#each near}}
- {{other}}: {{#into}}into each other by {{by}} cm{{/into}}{{#touching}}touching{{/touching}}{{#apart}}{{by}} cm apart{{/apart}}
{{/each}}
{{/has_near}}
{{/has_focus}}
{{#asked_focus}}
{{^has_focus}}

{{focus}} does not stand in it yet.
{{/has_focus}}
{{/asked_focus}}

{{! What the show's own camera sees at one moment (SceneLook.sight): {{moment}} into the video of {{length}}, `now` where the
video stands there; the list `tops` ({name; `none`, or {{corners}} the stretch of it in the frame, reaching {{x0}} to {{x1}} and
{{z0}} to {{z1}}}), `has_whole` {{whole}} (things wholly in the frame), `has_cut` the list `cut` ({n, name, edges, share, fixed}),
`has_unseen` the list `unseen` ({n, name, off, fixed}); `fixed` the set's own, which no place moves. }}
# sight

THROUGH THE SHOW'S CAMERA{{#now}} AS THE VIDEO STANDS NOW{{/now}}, {{moment}} into the video (it is {{length}} long) - the frame
the video shows at that moment. The camera moves through the video: this is one moment of it.
{{#each tops}}
- of {{name}} it takes in {{#none}}nothing{{/none}}{{^none}}the stretch with corners {{corners}} (x {{x0}} to {{x1}}, z {{z0}} to {{z1}} at its widest; narrower toward the viewer){{/none}}
{{/each}}
{{#has_whole}}
- wholly in the frame: {{whole}}
{{/has_whole}}
{{#has_cut}}
- CUT OFF BY THE FRAME'S EDGE:
{{#each cut}}
  - [{{n}}] {{name}}: runs past the frame's {{edges}}, {{share}}% of it in the frame{{#fixed}} (the set's own: it stays){{/fixed}}
{{/each}}
{{/has_cut}}
{{#has_unseen}}
- NOT IN THE FRAME AT ALL:
{{#each unseen}}
  - [{{n}}] {{name}}: {{off}}{{#fixed}} (the set's own: it stays){{/fixed}}
{{/each}}
{{/has_unseen}}
What stands behind something taller may still be hidden: the picture through the camera shows it.

{{! A moment the camera could not be looked through: {{moment}}, {{why}} (a `why` part below, said). }}
# no_sight

THE SHOW'S CAMERA {{moment}} INTO THE VIDEO could not be looked through: {{why}}

{{! Why a moment could not be jumped to. }}
# why.playing

the video is playing, and it is only jumped while it is paused. The camera as it stands now is above.

# why.fixed

the video cannot be moved to another moment now (it has not been played yet, or its sound is still being made). The
camera as it stands now is above.

# why.unmoved

the video did not move there in time. Ask again in a moment.

{{! What each picture is, written on it. }}
# shot.above

From straight above: the viewer is at the bottom edge, each thing numbered as in the report

# shot.front

From the viewer's side, the whole of it{{#has_eyes}}: more than the show's camera takes in{{/has_eyes}}

# shot.camera

Through the show's camera{{#now}} as the video stands now,{{/now}} {{moment}} into the video: the frame the video shows then

# shot.side

From the right of {{focus}}

# shot.over

From above {{focus}}
