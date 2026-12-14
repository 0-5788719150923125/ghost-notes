{{! A SET WITH ITS OWN CAMERAS, AS AN AGENT PLACING ONE OF ITS THINGS READS IT (SceneLook, for a set whose definition names this
file as its `scene`): what records it, every thing's box where it stands and where it falls through each camera, the faces of what it stands in,
and the one asked about measured against the rest.

The code gives what rules/table/scene.md is given, and: {{ear}} (where the sound is heard) and {{shelf}} (how high its worked things
rest); {{eye}}, {{look}}, {{fov}}, {{wide}} (the viewer's eye), {{aside}}, {{nearest}} and {{highest}} (how far the show moves it);
`has_lens` {{lens}}, {{toward}}, {{lens_fov}} (the camera's own); each thing's {{under}} (its foot), {{through}} (the `seen` lines
below, said) and `copy` (one of several); {{faces}} (`faces` below, said for each thing it stands in); the list `relations` (each
`rests` below, said). }}
# report

THE STUDIO, in centimeters: x toward the viewer's right, y up from the floor, z toward the viewer (the camera is at -z). The microphone's capsule (where the sound is heard) is at {{ear}}; the side table the worked things rest on is {{shelf}} cm up. A box is a thing's outer bounds: one standing in another's opening (a camera inside a ring) shows as passing into it.

THE CAMERAS - what the show is recorded through, and what to place things for:
- THE VIEWER'S EYE records the show: at {{eye}}, looking at {{look}}, its lens {{fov}} degrees tall and {{wide}} wide (16:9). It is the creator's head: it rests there, and the show moves it - leaning up to {{aside}} cm to either side of the microphone, as near as {{nearest}} cm to its capsule and up to {{highest}} cm above it, turning to look along the windscreen. What must be seen belongs in its frame from where it rests; what is near the microphone is seen closest.
{{#has_lens}}
- THE CAMERA'S LENS is a second camera, its picture on the flip screen the viewer sees: at {{lens}}, looking toward {{toward}}, {{lens_fov}} degrees tall (3:2). Behind the viewer it sees the green screen, and nobody.
{{/has_lens}}

EVERY THING, its box where it stands (its middle, its size, its foot) and what of it each camera sees (across from -1, the frame's left edge, to 1, its right; up from -1, its bottom, to 1, its top; how much of the frame's height it fills):
{{#each things}}
- {{called}} ({{what}}{{#copy}}, one of two{{/copy}}): middle {{middle}}, size {{size}}, foot {{under}}{{#has_moved}}; moved from where the studio stands it by {{moved}}{{/has_moved}}{{through}}
{{/each}}
{{#has_faces}}

{{faces}}
{{/has_faces}}
{{^has_focus}}

The {{focus}} is not in the studio yet.
{{/has_focus}}
{{#has_focus}}

THE {{focus_loud}} MEASURED AGAINST THE REST (a gap of 0 is touching; "into" is how far their boxes pass into each other):
{{#each near}}
- {{one}} and {{named}}: {{#into}}into each other by {{by}} cm{{/into}}{{#touching}}touching{{/touching}}{{#apart}}{{by}} cm apart{{/apart}}
{{/each}}
{{#each relations}}
- {{it}}
{{/each}}
{{/has_focus}}

{{! Where one thing falls through one camera: `eye` or `lens`; out of view, {{off}}, or the share of the frame it covers. }}
# seen

; {{#eye}}the viewer's eye{{/eye}}{{#lens}}the lens{{/lens}}: {{#out}}out of view, {{off}} ({{dist}} cm away){{/out}}{{^out}}seen across {{x0}} to {{x1}} and up {{y0}} to {{y1}}{{#has_cut}} (cut off at the frame's {{cut}}){{/has_cut}}, filling {{tall}}% of its height, {{dist}} cm away{{/out}}

{{! The faces of what the set stands in ({{of}}), for a thing hung round one: the list `faces` ({name, middle, w, h, facing}). }}
# faces

THE {{of}}'S OWN FACES (its windows), each its middle, its size across and up, and the way it faces:
{{#each faces}}
- {{name}}: middle {{middle}}, {{w}} cm across by {{h}} cm up, facing {{facing}}
{{/each}}

{{! A thing that stands on a point of another ({{one}}'s {{point}} on {{other}}'s {{by}}): how far off it, and across it. }}
# rests

the {{one}}'s {{point}} is {{#above}}{{cm}} cm above{{/above}}{{#below}}{{cm}} cm below{{/below}}{{#on}}on{{/on}} the {{other}}'s {{#top}}head{{/top}}{{^top}}{{by}}{{/top}} ({{across}} cm across)

{{! What each picture is, written on it. }}
# shot.eye

From the viewer's eye

# shot.lens

Through the camera's lens: its flip screen's picture

# shot.side

From the right of the {{focus}}

# shot.over

From above the {{focus}}
