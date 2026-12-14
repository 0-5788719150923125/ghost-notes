{{! THE TABLE SEEN, IN WORDS - what the table described but not yet set says as it is photographed (StoodAside, TriedAside) to whoever looks
through it: the captions of a thing's four sides, what a moving part of the light is shown doing, and why a picture or a table
could not be had, each filled in by the code with what it found. The set dresser and the puppeteer read them in their tools'
answers (their own replies wrap the faults), and the person in the log.

The captions of a thing's four sides in the studio's sheet (PropStudio.thing). }}
# side_front

front

# side_right

its right side

# side_above

from above (its front at the bottom)

# side_camera

as the camera sees it

{{! Where the deck sits on the table stood (EpisodeSetPart.told_aside). }}
# deck_right

front right

# deck_left

front left

{{! A moving part of the light, photographed four times (Lights.moment_of): what the pictures show of the light named
{{name}}, {{at}} seconds in, for the {{secs}} it lasts; or why it cannot be shown. }}
# gust

The strongest gust of the first five minutes, {{at}} s in: before it, rising, at its height, dying away.

# covered

The sky is covered: the sun is behind cloud all the while, four seconds apart.

# cloud

A cloud passing over the sun, {{at}} s in: the sun out, the cloud coming over it, under it, the sun back (it
is in cloud for {{secs}} s).

# bird

A bird's shadow crossing the table, {{at}} s in - over it for {{secs}} s.

# stirring

"{{name}}" stirring, a second and a half apart.

# swinging

"{{name}}" swinging, six tenths of a second apart.

# turning

"{{name}}" turning, an eighth of a second apart.

# rippling

"{{name}}" rippling, a quarter of a second apart.

# failing

"{{name}}" failing at {{at}} s: before, at its deepest sag, later in the spell, and after.

# passing

"{{name}}" at {{at}} s: before, and as it passes.

# flashing

"{{name}}" at {{at}} s: before, at its brightest flickers, and after.

# sweeping

"{{name}}" sweeping across the table.

# cutting

"{{name}}" through its cuts, two and a half seconds apart.

# flickering

"{{name}}" flickering, a third of a second apart.

# fault_no_light

the table has no light of its own

# fault_no_wind

the light has no wind, or it never gusts

# fault_no_clouds

the sky has no clouds

# fault_no_cloud

no cloud crosses the sun in the first twenty minutes - give the clouds more cover

# fault_no_bird

no bird's shadow crosses the table in the episode

# fault_still

"{{name}}" does not move: set shows it

# fault_still_shadow

"{{name}}" does not move: set shows its shadow

# fault_steady

"{{name}}" is steady: set shows it

# fault_never

"{{name}}" never comes in the episode

# fault_not_light

nothing called "{{name}}" moves in the light

{{! Why the table, an effect, an act or a picture could not be had: an effect by its {{name}} (StoodAside.look); an act by its
{{name}}, and the work's {{notes}} on what it could not keep (work_watch, model_views); this process with or without a renderer
that can `see` (_stand). }}
# fault_no_effect

no effect called "{{name}}" can be built

# fault_no_picture

no picture could be taken

# fault_no_act

no act called "{{name}}" was kept{{#notes}}: {{notes}}{{/notes}}

# fault_no_assembly

this table has no assembly

# fault_closed_baked

the work's tools were closed while it was baked

# fault_closed_checked

the work's tools were closed while it was checked

# fault_unstood

this process cannot stand the table ({{#see}}no ghost session{{/see}}{{^see}}no renderer{{/see}})

# fault_given_back_acts

the table's stage was given back while its acts were bound

# fault_given_back

the table's stage was given back while it was built

# fault_no_format

the table format could not be loaded

{{! WHAT IS WRITTEN ON A TOP'S PLAN FROM ABOVE (TopPlan): its heading and the note under it, which side is near, what lies on it
(EpisodeSetPart.plan_of), and the key along its foot. }}
# plan_heading

THE TABLE FROM ABOVE - centimeters from the middle of the reading (+): x to the reader's right, z toward the reader.

# plan_note

A thing's number is the one put gives it; its tick points to its front; one resting on another is dashed, its number in a double ring. The room is at the top.

# plan_near

THE READER

# plan_pile

deck

# plan_kept

the cards' room

# plan_spot

the work's spot

# plan_hands

the reader's hands

# plan_flames

flames stand behind this line

# plan_box

box

# plan_key_hatch

the cards' room: nothing stands there

# plan_key_gray

unseen by the camera

# plan_key_height

the tallest a thing there is seen whole (taller: its top is cut)

# plan_key_dots

the reader's hands

# plan_key_warm

a lit thing

# plan_key_edge

a thing's foot stays inside this line

# plan_key_moved

where a thing was written, when it had to move

# plan_key_red

a thing taller than its spot shows

# fault_no_look

There is no look called "{{name}}" here.

# unkept

"{{name}}" could not be kept.

# unplayed

"{{name}}" could not be played: {{error}}

{{! What TeX could not lay out of what the acts write, in its own words. }}
# untypeset

TeX could not lay out what is written: {{error}}

# unset

TeX could not set "{{tex}}": {{error}} - write it so that it sets
