extends RefCounted
class_name Cameras

## Cameras - the cameras a show sees through, as a list (the Camera card's Cameras, [CameraList]): each entry one camera of a
## [constant REGISTRY] sort with its own settings, as the Props card lists props. EACH SORT IS ONE FORMAT'S (its row's `format`):
## only that format reads it, and the card lists the cameras of the format in use alone ([method of]). The list is in priority
## order: where two cameras both want a moment, the one higher in the list has it. A sort left off the list is never used, save
## one a format always sees through (its row's `kept`: why it stays).
##
## What a camera wants a moment for and how it frames it is the format's to work out from what it is handed ([PlayedTop] reads a
## game's turns, throws, marches and long narration; the Dispatch desk sees from its chair, and puts what stands behind it on a
## screen; a page someone reads or writes is seen by the page camera, [FlatCameraPart], moving by its format's row - the novel's,
## the notebook's, the pop-up book's, the comic's `panels`, the tablet's, the Letter's and the desk's). Each entry is `{sort,
## ...fields}`; a field unset stands at its row's default ([method value]). A CAMERA IS LISTED ONLY WHERE IT IS USED ([method
## seen]): a sort a format always sees through (`kept`), or one the show registers ([method ShowFeed.see_cameras]: a game at the
## table registers its dice, marching, seat and drifting cameras; a reading registers none).
##
## A camera with a Sway is held by a hand, not a tripod: its aim wanders off what it looks at by three slow waves that never line
## up ([method sway_at]), a function of show time, so a render sways as the live show did. Such a sort's row is `held`, and it
## declares the whole of [constant HELD]; the creator's head sways by its own performance ([HeadPlan]), never by [method sway_at].
##
## CAMERAS THAT TAKE TURNS ([method turns_at]): a sort that declares `from` sees the show for a turn of it - from where its Takes
## over at puts it, a share of the show's length (drawn either way by its Drawn ± and the episode's number), until the next one's
## turn begins - cut to, or flown to over its `glide`. Such a sort is seen wherever its format is ([method seen]) and may be
## listed more than once, each entry a turn of its own (the city's: overhead, over a district, in a street).
##
## WHERE THE STORY MOVES to other people ([member ShowFeed.story]) a turn begins there, over the part of the place that is theirs
## ([method story_turns]), by a sort that sees a part of it (its row's `part`); the turns drawn go on between.
##
## AN UNKNOWN NAME IS AN ERROR: a field its sort does not declare, or an entry of no known sort, is reported once ([method value],
## [method sway_at]) and reads 0; docs.py holds every literal key read to some sort's fields, and [constant HELD] whole.
##
## Test: tests/motion/cameras_unit.gd.

## Every sort of camera. `fields` are its settings, as [SchemaForm] draws them, each a row naming its [Types] type (its bounds
## and step the type's where it writes none); `held` a camera held by a hand ([constant HELD]).
const REGISTRY := {
	"table": {"format": "table", "label": "At the table",
		"kept": "The table is seen from here whenever no other camera wants the moment.", "held": true,
		"blurb": "Looks down at the table from where it is read or played from, and holds there whenever no other camera wants the moment. Its sway is every camera's at this table.",
		"fields": {
			"sway": {"label": "Sway", "type": "share", "max": 3.0, "step": 0.05, "default": 0.0,
				"blurb": "How unsteady it is, as a camera held by someone sitting still and breathing: 0 a tripod, never moving; 1 as the Dispatch desk's chair has it; more is restless."},
			"sway_speed": {"label": "Sway speed", "type": "times", "step": 0.05, "default": 1.0,
				"blurb": "How quickly it wanders: 1 a slow breath, about nine seconds a sway."},
			"lens": {"label": "Lens (°)", "type": "degrees", "max": 90.0, "default": 0.0,
				"blurb": "How much it takes in, up the frame: 0 the episode's own lens (about 42); more takes in more of the table round what it looks at, and nothing on the table moves."},
		}},
	"dice": {"format": "table", "label": "Dice", "blurb": "Eases in on the dice as they land, from over the shoulder of whoever threw them, and back out once the words go on.",
		"fields": {
			"far": {"label": "Distance", "type": "centimeters", "min": 15.0, "max": 120.0, "step": 1.0, "default": 48.0,
				"blurb": "How far from the dice it comes to rest."},
			"holds": {"label": "Holds (s)", "type": "seconds", "max": 8.0, "default": 1.6,
				"blurb": "How long it stays on the dice after they stop."},
			"reach": {"label": "Arrives", "type": "fraction", "min": 0.1, "step": 0.05, "default": 0.75,
				"blurb": "How much of the way to the dice it goes: below 1 a head turning to look, gently, and from far off only part of the way; 1 all the way from anywhere, in the time the throw gives it - a cut in, quicker than any other move."},
			"rise": {"label": "Angle (°)", "type": "degrees", "min": 5.0, "max": 89.0, "default": 52.0,
				"blurb": "How high over the dice it looks from as they land: low is down among them on the table, 89 straight down."},
			"top": {"label": "Rises to (°)", "type": "degrees", "min": 5.0, "max": 89.0, "default": 52.0,
				"blurb": "The angle it rises to while it holds on them, so the face that landed reads: the same as Angle stays where it is."},
			"lens": {"label": "Lens (°)", "type": "degrees", "max": 70.0, "default": 0.0,
				"blurb": "How much it takes in, up the frame: 0 the table's own lens."},
			"miniature": {"label": "Miniature", "type": "fraction", "step": 0.05, "default": 0.4,
				"blurb": "How much it looks like a tilt-shift photograph of a model: a narrow band in focus where it looks, everything nearer and farther soft. 0 sharp throughout."},
		}},
	"march": {"format": "table", "label": "Marching", "blurb": "Low and close on the model, beside a figure as it walks across it: what the party sees as it goes, under the words.",
		"fields": {
			"low": {"label": "Height", "type": "centimeters", "min": 1.0, "max": 30.0, "default": 4.5,
				"blurb": "How high over the ground the lens is: 3-5 is a figure's own eye line."},
			"back": {"label": "Behind", "type": "centimeters", "min": 5.0, "max": 80.0, "step": 1.0, "default": 20.0,
				"blurb": "How far behind and beside the walkers it follows."},
			"side": {"label": "Beside", "type": "number", "min": -2.0, "max": 2.0, "step": 0.05, "default": 0.45,
				"blurb": "How far round to their side it stands: 0 straight behind, 1 square to their right, -1 their left, 2 or -2 ahead of them, looking back at them as they come."},
			"lens": {"label": "Lens (°)", "type": "degrees", "min": 12.0, "max": 70.0, "default": 38.0,
				"blurb": "How much it takes in, up the frame."},
			"lingers": {"label": "Lingers (s)", "type": "seconds", "max": 20.0, "step": 0.5, "default": 3.0,
				"blurb": "How long it stays with them once they arrive."},
			"miniature": {"label": "Miniature", "type": "fraction", "step": 0.05, "default": 0.45,
				"blurb": "How much it looks like a tilt-shift photograph of a model: a narrow band in focus where it looks, everything nearer and farther soft. 0 sharp throughout."},
		}},
	"seat": {"format": "table", "label": "Their seat", "blurb": "Moves round the table to whoever's turn it is and looks from where they sit, over their shoulder: their roll seen from their side.",
		"fields": {
			"height": {"label": "Height", "type": "centimeters", "min": 15.0, "max": 120.0, "step": 1.0, "default": 46.0,
				"blurb": "How high over the table: a person sitting has their eyes about 45 cm over it."},
			"back": {"label": "Behind", "type": "centimeters", "max": 80.0, "step": 1.0, "default": 22.0,
				"blurb": "How far back from the table's edge it stands."},
			"lens": {"label": "Lens (°)", "type": "degrees", "min": 12.0, "max": 70.0, "default": 30.0,
				"blurb": "How much it takes in, up the frame."},
			"holds": {"label": "Holds (s)", "type": "seconds", "min": 2.0, "step": 0.5, "default": 22.0,
				"blurb": "The longest it stays at a seat with no new turn: after it, back to the table as a whole."},
			"miniature": {"label": "Miniature", "type": "fraction", "step": 0.05, "default": 0.5,
				"blurb": "How much it looks like a tilt-shift photograph of a model: a narrow band in focus where it looks, everything nearer and farther soft. 0 sharp throughout."},
		}},
	"drift": {"format": "table", "label": "Drifting",
		"blurb": "Circles the model slowly while nothing else wants the moment: long narration over the land itself.",
		"fields": {
			"height": {"label": "Height", "type": "centimeters", "min": 5.0, "max": 200.0, "step": 1.0, "default": 60.0,
				"blurb": "How high over the table it circles."},
			"reach": {"label": "Distance", "type": "centimeters", "min": 20.0, "max": 400.0, "step": 1.0, "default": 165.0,
				"blurb": "How far from the model's middle."},
			"speed": {"label": "Speed (°/s)", "type": "number", "min": 0.1, "max": 12.0, "step": 0.1, "default": 1.6,
				"blurb": "How fast it goes round."},
			"after": {"label": "After (s)", "type": "seconds", "step": 0.5, "default": 6.0,
				"blurb": "How long nothing else must want the moment before it starts."},
			"miniature": {"label": "Miniature", "type": "fraction", "step": 0.05, "default": 0.7,
				"blurb": "How much it looks like a tilt-shift photograph of a model: a narrow band in focus where it looks, everything nearer and farther soft. 0 sharp throughout."},
			"lens": {"label": "Lens (°)", "type": "degrees", "min": 12.0, "max": 70.0, "default": 34.0,
				"blurb": "How much it takes in, up the frame."},
		}},
	"circle": {"format": "city", "label": "Circling", "kept": "The city is always seen from here.",
		"blurb": "Circles the city lazily from high above, the whole of it in view, rising and falling a little and drawing nearer and farther as it goes.",
		"fields": {
			"from": {"label": "Starts", "type": "fraction", "default": 0.0,
				"blurb": "How far into the show its turn begins: 0 the first frame, 0.5 halfway. The cameras take turns in the order their turns begin, each until the next takes over."},
			"drawn": {"label": "Drawn ±", "type": "fraction", "max": 0.25, "default": 0.0,
				"blurb": "How far its turn may begin from its Starts, either way, a share of the show: drawn by the episode's number, so another episode cuts at another moment. 0 exactly there."},
			"transition": {"label": "Transition", "type": "choice", "options": ["fly", "dissolve", "black"],
				"labels": {"fly": "Fly there", "dissolve": "Dissolve", "black": "Through black"}, "default": "fly",
				"blurb": "How it hands over to the camera after it: the camera itself flying there in one unbroken move, slowing out of the one shot and settling into the other, past whatever stands between; the one shot dissolving into the other; or fading to black and back. A flight with far too little time for how far it goes dissolves. A Transition over of 0 is a cut."},
			"glide": {"label": "Transition over (s)", "type": "seconds", "max": 20.0, "step": 0.5, "default": 2.5,
				"blurb": "How long its Transition to the next camera takes, eased: 0 a cut. A flight across a long way takes longer, so it never rushes."},
			"height": {"label": "Height", "type": "share", "min": 0.1, "step": 0.05, "default": 1.2,
				"blurb": "How high it circles, in widths of the city."},
			"reach": {"label": "Distance", "type": "share", "min": 0.2, "max": 3.0, "step": 0.05, "default": 0.85,
				"blurb": "How far out from the city's middle, in widths of the city."},
			"speed": {"label": "Speed (°/s)", "type": "number", "min": 0.0, "max": 12.0, "step": 0.1, "default": 1.5,
				"blurb": "How fast it goes round: 1.5 is once round in four minutes."},
			"ease_in": {"label": "Eases in (s)", "type": "seconds", "max": 120.0, "step": 1.0, "default": 25.0,
				"blurb": "How long it takes to come up to its Speed from still, gently, once its turn begins: 0 at speed from the first frame."},
			"nearer": {"label": "Nearer", "type": "fraction", "max": 0.6, "default": 0.2,
				"blurb": "How much nearer the city's middle it comes over Comes in over, a share of its Distance, still looking at the same place: 0 it holds its distance."},
			"lower": {"label": "Lower", "type": "fraction", "max": 0.7, "default": 0.35,
				"blurb": "How much lower it comes over Comes in over, a share of its Height: the lower it comes, the more it tilts up to keep looking at the same place, the city seen more from its side."},
			"over": {"label": "Comes in over (s)", "type": "seconds", "min": 1.0, "max": 300.0, "step": 1.0, "default": 90.0,
				"blurb": "Over how many seconds of its turn it comes Nearer and Lower, eased at both ends; then it holds there."},
			"start": {"label": "Starts at (°)", "type": "degrees", "default": 35.0,
				"blurb": "Where round the city it begins."},
			"wander": {"label": "Wander", "type": "fraction", "step": 0.05, "default": 0.35,
				"blurb": "How much it rises, falls, nears and draws back as it goes round: 0 a perfect circle."},
			"out": {"label": "Looks out", "type": "fraction", "step": 0.05, "default": 0.2,
				"blurb": "Where the world goes on past the place, how far it tilts up from it to take in the land and the sky: 0 it looks down at the place alone, 1 at the horizon. A place with nothing past it is always looked down at."},
			"miniature": {"label": "Miniature", "type": "fraction", "step": 0.05, "default": 0.75,
				"blurb": "How much it looks like a tilt-shift photograph of a model: a narrow band in focus where it looks, everything nearer and farther soft. 0 sharp throughout."},
			"lens": {"label": "Lens (°)", "type": "degrees", "min": 8.0, "max": 70.0, "default": 30.0,
				"blurb": "How much it takes in, across the frame's short side."},
		}},
	"aerial": {"format": "city", "label": "Over a district", "ground": "level", "part": true,
		"blurb": "Lower and nearer: circles one district of the city slowly, the streets and roofs round it filling the frame, the rest of the city beyond.",
		"fields": {
			"from": {"label": "Starts", "type": "fraction", "default": 0.34,
				"blurb": "How far into the show its turn begins: 0 the first frame, 0.5 halfway. The cameras take turns in the order their turns begin, each until the next takes over."},
			"drawn": {"label": "Drawn ±", "type": "fraction", "max": 0.25, "default": 0.04,
				"blurb": "How far its turn may begin from its Starts, either way, a share of the show: drawn by the episode's number, so another episode cuts at another moment. 0 exactly there."},
			"transition": {"label": "Transition", "type": "choice", "options": ["fly", "dissolve", "black"],
				"labels": {"fly": "Fly there", "dissolve": "Dissolve", "black": "Through black"}, "default": "fly",
				"blurb": "How it hands over to the camera after it: the camera itself flying there in one unbroken move, slowing out of the one shot and settling into the other, past whatever stands between; the one shot dissolving into the other; or fading to black and back. A flight with far too little time for how far it goes dissolves. A Transition over of 0 is a cut."},
			"glide": {"label": "Transition over (s)", "type": "seconds", "max": 20.0, "step": 0.5, "default": 2.5,
				"blurb": "How long its Transition to the next camera takes, eased: 0 a cut. A flight across a long way takes longer, so it never rushes."},
			"off": {"label": "Off the middle", "type": "share", "max": 0.5, "default": 0.2,
				"blurb": "How far from the city's middle the district it circles is, in widths of the city: which way is drawn by the episode's number."},
			"height": {"label": "Height", "type": "share", "min": 0.05, "max": 1.5, "default": 0.3,
				"blurb": "How high it circles, in widths of the city."},
			"reach": {"label": "Distance", "type": "share", "min": 0.05, "max": 1.5, "default": 0.28,
				"blurb": "How far out from the district's middle, in widths of the city."},
			"speed": {"label": "Speed (°/s)", "type": "number", "min": 0.0, "max": 12.0, "step": 0.1, "default": 2.4,
				"blurb": "How fast it goes round."},
			"wander": {"label": "Wander", "type": "fraction", "step": 0.05, "default": 0.3,
				"blurb": "How much it rises, falls, nears and draws back as it goes round: 0 a perfect circle."},
			"out": {"label": "Looks out", "type": "fraction", "step": 0.05, "default": 0.7,
				"blurb": "Where the world goes on past the place, how far it tilts up from it to take in the land and the sky: 0 it looks down at the place alone, 1 at the horizon. A place with nothing past it is always looked down at."},
			"miniature": {"label": "Miniature", "type": "fraction", "step": 0.05, "default": 0.8,
				"blurb": "How much it looks like a tilt-shift photograph of a model: a narrow band in focus where it looks, everything nearer and farther soft. 0 sharp throughout."},
			"lens": {"label": "Lens (°)", "type": "degrees", "min": 8.0, "max": 70.0, "default": 34.0,
				"blurb": "How much it takes in, across the frame's short side."},
		}},
	"street": {"format": "city", "label": "In a street", "ground": "level", "part": true,
		"blurb": "Down in one of the city's streets between its towers, over its lights, drifting slowly along it and looking along it, the towers rising either side and the street running off to its end.",
		"fields": {
			"from": {"label": "Starts", "type": "fraction", "default": 0.67,
				"blurb": "How far into the show its turn begins: 0 the first frame, 0.5 halfway. The cameras take turns in the order their turns begin, each until the next takes over."},
			"drawn": {"label": "Drawn ±", "type": "fraction", "max": 0.25, "default": 0.04,
				"blurb": "How far its turn may begin from its Starts, either way, a share of the show: drawn by the episode's number, so another episode cuts at another moment. 0 exactly there."},
			"transition": {"label": "Transition", "type": "choice", "options": ["fly", "dissolve", "black"],
				"labels": {"fly": "Fly there", "dissolve": "Dissolve", "black": "Through black"}, "default": "fly",
				"blurb": "How it hands over to the camera after it: the camera itself flying there in one unbroken move, slowing out of the one shot and settling into the other, past whatever stands between; the one shot dissolving into the other; or fading to black and back. A flight with far too little time for how far it goes dissolves. A Transition over of 0 is a cut."},
			"glide": {"label": "Transition over (s)", "type": "seconds", "max": 20.0, "step": 0.5, "default": 2.5,
				"blurb": "How long its Transition to the next camera takes, eased: 0 a cut. A flight across a long way takes longer, so it never rushes."},
			"core": {"label": "Near the middle", "type": "fraction", "min": 0.05, "step": 0.05, "default": 0.5,
				"blurb": "How near the city's middle its street runs: 0.5 one in the middle half; which one is drawn by the episode's number."},
			"height": {"label": "Height", "type": "length", "min": 0.001, "default": 4.0,
				"blurb": "How high over the street the lens is (4 m in a place at a scale of 100; unset, it goes with its place's): low, it is among the street's lights and in its fog; higher, over them, the street runs off clear between the towers."},
			"speed": {"label": "Speed", "type": "speed", "default": 0.6,
				"blurb": "How fast it drifts along the street; it stops short of the street's end."},
			"rise": {"label": "Looks up (°)", "type": "degrees", "min": -30.0, "max": 60.0, "default": 8.0,
				"blurb": "How far up from level it looks: more takes in the towers' tops."},
			"miniature": {"label": "Miniature", "type": "fraction", "step": 0.05, "default": 0.2,
				"blurb": "How much it looks like a tilt-shift photograph of a model: a narrow band in focus where it looks, everything nearer and farther soft. 0 sharp throughout."},
			"lens": {"label": "Lens (°)", "type": "degrees", "min": 8.0, "max": 90.0, "default": 52.0,
				"blurb": "How much it takes in, across the frame's short side."},
		}},
	"ride": {"format": "city", "label": "Along the ribbon", "ground": "ribbon", "part": true,
		"blurb": "In a world laid on a ribbon: flies along it as it bends and rolls, over the ground of its inside or over its back, its up the ribbon's own. Over level ground it takes no turn.",
		"fields": {
			"from": {"label": "Starts", "type": "fraction", "default": 0.5,
				"blurb": "How far into the show its turn begins: 0 the first frame, 0.5 halfway. The cameras take turns in the order their turns begin, each until the next takes over."},
			"drawn": {"label": "Drawn ±", "type": "fraction", "max": 0.25, "default": 0.04,
				"blurb": "How far its turn may begin from its Starts, either way, a share of the show: drawn by the episode's number, so another episode cuts at another moment. 0 exactly there."},
			"transition": {"label": "Transition", "type": "choice", "options": ["fly", "dissolve", "black"],
				"labels": {"fly": "Fly there", "dissolve": "Dissolve", "black": "Through black"}, "default": "fly",
				"blurb": "How it hands over to the camera after it: the camera itself flying there in one unbroken move, slowing out of the one shot and settling into the other, past whatever stands between; the one shot dissolving into the other; or fading to black and back. A flight with far too little time for how far it goes dissolves. A Transition over of 0 is a cut."},
			"glide": {"label": "Transition over (s)", "type": "seconds", "max": 20.0, "step": 0.5, "default": 2.5,
				"blurb": "How long its Transition to the next camera takes, eased: 0 a cut. A flight across a long way takes longer, so it never rushes."},
			"along": {"label": "Begins at", "type": "length", "min": -100000.0, "slide": [-20000.0, 20000.0], "default": -300.0,
				"blurb": "How far along the ribbon from its middle it begins, below 0 the other way."},
			"speed": {"label": "Speed", "type": "speed", "min": -100000.0, "slide": [-60.0, 60.0], "step": 0.5, "default": 9.0,
				"blurb": "How fast it flies along; below 0 the other way."},
			"height": {"label": "Height", "type": "length", "min": -100000.0, "slide": [-800.0, 800.0], "default": 60.0,
				"blurb": "How high over the ground it flies; below 0 out over its back, so far off its outer face."},
			"side": {"label": "Aside", "type": "length", "min": -100000.0, "slide": [-800.0, 800.0], "default": 0.0,
				"blurb": "How far to the right of the ribbon's middle line it flies (left below 0)."},
			"drift": {"label": "Drifts aside", "type": "speed", "min": -100000.0, "slide": [-30.0, 30.0], "step": 0.5,
				"default": 0.0,
				"blurb": "How fast it moves to the right of where Aside puts it as it flies (left below 0)."},
			"climb": {"label": "Climbs", "type": "speed", "min": -100000.0, "slide": [-60.0, 60.0], "step": 0.5, "default": 0.0,
				"blurb": "How fast it rises away from the ground under it as it flies, from where Height puts it, so what is below grows smaller and more of it shows (down toward it below 0)."},
			"faces": {"label": "Faces", "type": "choice", "options": ["going", "back"],
				"labels": {"going": "The way it goes", "back": "Back the way it came"}, "default": "going",
				"blurb": "Which way along the ribbon it looks: the way it flies, pushing on; or back the way it came, pulling away from what it looks at."},
			"ahead": {"label": "Looks ahead", "type": "length", "min": 0.001, "slide": [10.0, 1500.0], "default": 220.0,
				"blurb": "How far ahead of it along the ribbon the ground it looks at is: near, it looks down; far, along the ribbon as it climbs away."},
			"miniature": {"label": "Miniature", "type": "fraction", "step": 0.05, "default": 0.2,
				"blurb": "How much it looks like a tilt-shift photograph of a model: a narrow band in focus where it looks, everything nearer and farther soft. 0 sharp throughout."},
			"lens": {"label": "Lens (°)", "type": "degrees", "min": 8.0, "max": 90.0, "default": 50.0,
				"blurb": "How much it takes in, across the frame's short side."},
		}},
	"pass": {"format": "city", "label": "A way through", "ground": "written", "listed": false,
		"blurb": "Goes the way its world was written to be gone through: along a passage, round a hall, in at a door. Written with the episode's distributions, never on this card.",
		"fields": {
			"from": {"label": "Starts", "type": "fraction", "default": 0.0,
				"blurb": "How far into the show its turn begins."},
			"drawn": {"label": "Drawn ±", "type": "fraction", "max": 0.25, "default": 0.0,
				"blurb": "How far either way its turn is drawn."},
			"transition": {"label": "Transition", "type": "choice", "options": ["fly", "dissolve", "black"],
				"labels": {"fly": "Fly there", "dissolve": "Dissolve", "black": "Through black"}, "default": "fly",
				"blurb": "How it hands over to the camera after it: flying there in one unbroken move, dissolving, or through black."},
			"glide": {"label": "Transition over (s)", "type": "seconds", "max": 20.0, "step": 0.5, "default": 2.5,
				"blurb": "How long its Transition to the next camera takes, eased: 0 a cut. A flight across a long way takes longer, so it never rushes."},
		}},
	"chair": {"format": "dispatch", "label": "From the chair", "kept": "The desk is seen from the chair.", "held": true,
		"blurb": "Sits in the chair and turns to what is active: a phone ringing, the terminal, the radar, the tablet. How it turns is the rows above.",
		"fields": {
			"sway": {"label": "Sway", "type": "share", "max": 3.0, "step": 0.05, "default": 1.0,
				"blurb": "How unsteady it is, as someone sitting in the chair and breathing: 0 a tripod, never moving; 1 the desk's own; more is restless."},
			"sway_speed": {"label": "Sway speed", "type": "times", "step": 0.05, "default": 1.0,
				"blurb": "How quickly it wanders: 1 a slow breath, about nine seconds a sway."},
		}},
	"behind": {"format": "dispatch", "label": "Behind the chair",
		"kept": "What a `live` mark puts on a screen is this camera's picture.",
		"blurb": "Stands back behind the chair and looks over it at the desk, never moving: its picture is what a `live` mark puts on a screen.",
		"fields": {
			"side": {"label": "Beside", "type": "centimeters", "min": -150.0, "max": 150.0, "step": 1.0, "default": 32.0,
				"blurb": "How far to the right of the chair it stands (left below 0)."},
			"height": {"label": "Height", "type": "centimeters", "min": 60.0, "max": 250.0, "step": 1.0, "default": 148.0,
				"blurb": "How high over the floor the lens is: a person standing has their eyes about 160 cm up."},
			"back": {"label": "Behind", "type": "centimeters", "min": 60.0, "max": 400.0, "step": 1.0, "default": 195.0,
				"blurb": "How far back from the desk it stands."},
			"lens": {"label": "Lens (°)", "type": "degrees", "min": 12.0, "max": 90.0, "default": 46.0,
				"blurb": "How much it takes in, up the frame."},
		}},
	"panels": {"format": "comic", "label": "Over the panels", "kept": "The comic's pages are seen through it.",
		"blurb": "Flies over the open book from panel to panel as the show cuts, a shot a cut, framed on the panel read; wide on the spread while the leaf turns.",
		"fields": {
			"close": {"label": "Close", "type": "number", "min": 0.3, "max": 2.5, "step": 0.05, "default": 1.15,
				"blurb": "How much of the frame's height the panel read fills at the tightest shot: 1 top to bottom; more crops into it."},
			"open": {"label": "Open", "type": "number", "min": 0.2, "max": 2.0, "step": 0.05, "default": 0.7,
				"blurb": "How much at the loosest: under 1 shows the panels round it."},
			"swing": {"label": "Swing (°)", "type": "degrees", "max": 40.0, "step": 0.5, "default": 9.0,
				"blurb": "How far round the page each shot may turn from the last, at Camera 1: it never strays more than twice this."},
			"lens": {"label": "Lens (°)", "type": "degrees", "min": 12.0, "max": 70.0, "default": 34.0,
				"blurb": "How much it takes in, up the frame: wide is nearer, and the page rakes away more."},
			"turn": {"label": "Turn (°)", "type": "degrees", "max": 30.0, "step": 0.1, "default": 14.4,
				"blurb": "How far round each page is seen from its own angle, either way: a page's own set-up, held while it is up."},
			"roll": {"label": "Roll (°)", "type": "degrees", "max": 10.0, "step": 0.1, "default": 4.0,
				"blurb": "How far each page's own set-up rolls the frame, either way."},
			"tilt": {"label": "Tilt (°)", "type": "degrees", "max": 10.0, "step": 0.1, "default": 4.0,
				"blurb": "How much higher or lower each page is seen from, either way."},
			"wander": {"label": "Wander (°)", "type": "degrees", "max": 10.0, "step": 0.1, "default": 3.0,
				"blurb": "How far its turn drifts over minutes."},
			"wander_roll": {"label": "Wander roll (°)", "type": "degrees", "max": 10.0, "step": 0.1, "default": 1.5,
				"blurb": "How far its roll drifts over minutes."},
			"wander_tilt": {"label": "Wander tilt (°)", "type": "degrees", "max": 10.0, "step": 0.1, "default": 1.8,
				"blurb": "How far it drifts higher and lower over minutes."},
			"breathe": {"label": "Breathe", "type": "fraction", "max": 0.1, "step": 0.001, "default": 0.0,
				"blurb": "How much nearer and farther it drifts, a share of how far it stands."},
			"near": {"label": "Near", "type": "fraction", "step": 0.05, "default": 1.0,
				"blurb": "How much of the way from the wide look to the close one it comes, at Camera 1."},
			"near_dial": {"label": "Near by dial", "type": "fraction", "step": 0.05, "default": 0.0,
				"blurb": "How much more of that way each step of the Camera dial brings it."},
			"pace": {"label": "Pace by dial", "type": "fraction", "max": 0.9, "step": 0.05, "default": 0.4,
				"blurb": "How much quicker a severe Camera dial makes its springs, and slower a gentle one."},
			"dial": {"label": "Camera dial", "type": "fraction", "step": 0.05, "default": 1.0,
				"blurb": "How much the Camera dial reaches it at all: 0 it keeps its own wander, pace and closeness."},
		}},
	"book": {"format": "book", "label": "Over the book", "kept": "The novel is seen through it.",
		"blurb": "Looks down at the open book through a long lens: wide on the spread, closing in on the lines being read and back out before the leaf turns, each spread seen from its own angle.",
		"fields": {
			"turn": {"label": "Turn (°)", "type": "degrees", "max": 30.0, "step": 0.1, "default": 9.0,
				"blurb": "How far round each page is seen from its own angle, either way: a page's own set-up, held while it is up."},
			"roll": {"label": "Roll (°)", "type": "degrees", "max": 10.0, "step": 0.1, "default": 2.5,
				"blurb": "How far each page's own set-up rolls the frame, either way."},
			"tilt": {"label": "Tilt (°)", "type": "degrees", "max": 10.0, "step": 0.1, "default": 2.5,
				"blurb": "How much higher or lower each page is seen from, either way."},
			"wander": {"label": "Wander (°)", "type": "degrees", "max": 10.0, "step": 0.1, "default": 3.0,
				"blurb": "How far its turn drifts over minutes."},
			"wander_roll": {"label": "Wander roll (°)", "type": "degrees", "max": 10.0, "step": 0.1, "default": 1.5,
				"blurb": "How far its roll drifts over minutes."},
			"wander_tilt": {"label": "Wander tilt (°)", "type": "degrees", "max": 10.0, "step": 0.1, "default": 2.3,
				"blurb": "How far it drifts higher and lower over minutes."},
			"breathe": {"label": "Breathe", "type": "fraction", "max": 0.1, "step": 0.001, "default": 0.015,
				"blurb": "How much nearer and farther it drifts, a share of how far it stands."},
			"near": {"label": "Near", "type": "fraction", "step": 0.05, "default": 0.85,
				"blurb": "How much of the way from the wide look to the close one it comes, at Camera 1."},
			"near_dial": {"label": "Near by dial", "type": "fraction", "step": 0.05, "default": 0.3,
				"blurb": "How much more of that way each step of the Camera dial brings it."},
			"pace": {"label": "Pace by dial", "type": "fraction", "max": 0.9, "step": 0.05, "default": 0.4,
				"blurb": "How much quicker a severe Camera dial makes its springs, and slower a gentle one."},
			"dial": {"label": "Camera dial", "type": "fraction", "step": 0.05, "default": 1.0,
				"blurb": "How much the Camera dial reaches it at all: 0 it keeps its own wander, pace and closeness."},
		}},
	"study": {"format": "study", "label": "Over the open book", "kept": "The book is seen through it.",
		"blurb": "Looks down at the thick book lying open through a long lens: wide on its two pages, closing in on the verses being read and back out before a leaf turns, each pair of pages seen from its own angle.",
		"fields": {
			"turn": {"label": "Turn (°)", "type": "degrees", "max": 30.0, "step": 0.1, "default": 9.0,
				"blurb": "How far round each page is seen from its own angle, either way: a page's own set-up, held while it is up."},
			"roll": {"label": "Roll (°)", "type": "degrees", "max": 10.0, "step": 0.1, "default": 2.5,
				"blurb": "How far each page's own set-up rolls the frame, either way."},
			"tilt": {"label": "Tilt (°)", "type": "degrees", "max": 10.0, "step": 0.1, "default": 2.5,
				"blurb": "How much higher or lower each page is seen from, either way."},
			"wander": {"label": "Wander (°)", "type": "degrees", "max": 10.0, "step": 0.1, "default": 3.0,
				"blurb": "How far its turn drifts over minutes."},
			"wander_roll": {"label": "Wander roll (°)", "type": "degrees", "max": 10.0, "step": 0.1, "default": 1.5,
				"blurb": "How far its roll drifts over minutes."},
			"wander_tilt": {"label": "Wander tilt (°)", "type": "degrees", "max": 10.0, "step": 0.1, "default": 2.3,
				"blurb": "How far it drifts higher and lower over minutes."},
			"breathe": {"label": "Breathe", "type": "fraction", "max": 0.1, "step": 0.001, "default": 0.015,
				"blurb": "How much nearer and farther it drifts, a share of how far it stands."},
			"near": {"label": "Near", "type": "fraction", "step": 0.05, "default": 0.85,
				"blurb": "How much of the way from the wide look to the close one it comes, at Camera 1."},
			"near_dial": {"label": "Near by dial", "type": "fraction", "step": 0.05, "default": 0.3,
				"blurb": "How much more of that way each step of the Camera dial brings it."},
			"pace": {"label": "Pace by dial", "type": "fraction", "max": 0.9, "step": 0.05, "default": 0.4,
				"blurb": "How much quicker a severe Camera dial makes its springs, and slower a gentle one."},
			"dial": {"label": "Camera dial", "type": "fraction", "step": 0.05, "default": 1.0,
				"blurb": "How much the Camera dial reaches it at all: 0 it keeps its own wander, pace and closeness."},
		}},
	"notebook": {"format": "notebook", "label": "Over the notebook", "kept": "The notebook is seen through it.",
		"blurb": "Looks down at the open notebook: wide on the spread, closing in on the line the pen writes and back out before the leaf turns.",
		"fields": {
			"turn": {"label": "Turn (°)", "type": "degrees", "max": 30.0, "step": 0.1, "default": 9.0,
				"blurb": "How far round each page is seen from its own angle, either way: a page's own set-up, held while it is up."},
			"roll": {"label": "Roll (°)", "type": "degrees", "max": 10.0, "step": 0.1, "default": 2.5,
				"blurb": "How far each page's own set-up rolls the frame, either way."},
			"tilt": {"label": "Tilt (°)", "type": "degrees", "max": 10.0, "step": 0.1, "default": 2.5,
				"blurb": "How much higher or lower each page is seen from, either way."},
			"wander": {"label": "Wander (°)", "type": "degrees", "max": 10.0, "step": 0.1, "default": 3.0,
				"blurb": "How far its turn drifts over minutes."},
			"wander_roll": {"label": "Wander roll (°)", "type": "degrees", "max": 10.0, "step": 0.1, "default": 1.5,
				"blurb": "How far its roll drifts over minutes."},
			"wander_tilt": {"label": "Wander tilt (°)", "type": "degrees", "max": 10.0, "step": 0.1, "default": 2.3,
				"blurb": "How far it drifts higher and lower over minutes."},
			"breathe": {"label": "Breathe", "type": "fraction", "max": 0.1, "step": 0.001, "default": 0.015,
				"blurb": "How much nearer and farther it drifts, a share of how far it stands."},
			"near": {"label": "Near", "type": "fraction", "step": 0.05, "default": 0.85,
				"blurb": "How much of the way from the wide look to the close one it comes, at Camera 1."},
			"near_dial": {"label": "Near by dial", "type": "fraction", "step": 0.05, "default": 0.3,
				"blurb": "How much more of that way each step of the Camera dial brings it."},
			"pace": {"label": "Pace by dial", "type": "fraction", "max": 0.9, "step": 0.05, "default": 0.4,
				"blurb": "How much quicker a severe Camera dial makes its springs, and slower a gentle one."},
			"dial": {"label": "Camera dial", "type": "fraction", "step": 0.05, "default": 1.0,
				"blurb": "How much the Camera dial reaches it at all: 0 it keeps its own wander, pace and closeness."},
		}},
	"popup": {"format": "popup", "label": "Over the pop-up book", "kept": "The pop-up book is seen through it.",
		"blurb": "A reading camera over the pop-up book: close on the page being read, fitted to the frame, panning to the facing page as the reading crosses, and wide on the whole spread, low at its scene and high at a bare one, from before each turn until the new scene has stood.",
		"fields": {
			"turn": {"label": "Turn (°)", "type": "degrees", "max": 30.0, "step": 0.1, "default": 4.05,
				"blurb": "How far round each page is seen from its own angle, either way: a page's own set-up, held while it is up."},
			"roll": {"label": "Roll (°)", "type": "degrees", "max": 10.0, "step": 0.1, "default": 1.125,
				"blurb": "How far each page's own set-up rolls the frame, either way."},
			"tilt": {"label": "Tilt (°)", "type": "degrees", "max": 10.0, "step": 0.1, "default": 1.125,
				"blurb": "How much higher or lower each page is seen from, either way."},
			"wander": {"label": "Wander (°)", "type": "degrees", "max": 10.0, "step": 0.1, "default": 3.0,
				"blurb": "How far its turn drifts over minutes."},
			"wander_roll": {"label": "Wander roll (°)", "type": "degrees", "max": 10.0, "step": 0.1, "default": 1.5,
				"blurb": "How far its roll drifts over minutes."},
			"wander_tilt": {"label": "Wander tilt (°)", "type": "degrees", "max": 10.0, "step": 0.1, "default": 2.3,
				"blurb": "How far it drifts higher and lower over minutes."},
			"breathe": {"label": "Breathe", "type": "fraction", "max": 0.1, "step": 0.001, "default": 0.015,
				"blurb": "How much nearer and farther it drifts, a share of how far it stands."},
			"near": {"label": "Near", "type": "fraction", "step": 0.05, "default": 1.0,
				"blurb": "How much of the way from the wide look to the close one it comes, at Camera 1."},
			"near_dial": {"label": "Near by dial", "type": "fraction", "step": 0.05, "default": 0.3,
				"blurb": "How much more of that way each step of the Camera dial brings it."},
			"pace": {"label": "Pace by dial", "type": "fraction", "max": 0.9, "step": 0.05, "default": 0.4,
				"blurb": "How much quicker a severe Camera dial makes its springs, and slower a gentle one."},
			"dial": {"label": "Camera dial", "type": "fraction", "step": 0.05, "default": 1.0,
				"blurb": "How much the Camera dial reaches it at all: 0 it keeps its own wander, pace and closeness."},
			"page_fill": {"label": "Page fills", "type": "fraction", "min": 0.5, "default": 0.98,
				"blurb": "How much of the frame the page read and what stands on it fill, close, turned as far as its set-up, wander and breath ever take it: across a portrait frame's width, up a landscape frame's height."},
			"spread_fill": {"label": "Spread fills", "type": "fraction", "min": 0.4, "default": 0.94,
				"blurb": "How much of the frame the whole spread and what stands on it, or the closed cover, fill in the wide look, on the side that holds it, turned as far as its set-up, wander and breath ever take it."},
			"out_before": {"label": "Out before (s)", "type": "seconds", "min": 0.5, "max": 10.0, "default": 8.0,
				"blurb": "How long before the leaf lifts it starts pulling out to the whole spread: long enough for the spread to be seen settled first."},
			"in_after": {"label": "In after (s)", "type": "seconds", "max": 5.0, "default": 0.4,
				"blurb": "How long the spread is held after the leaf lies down (or the cover lies open) before it pushes in on the new left page."},
		}},
	"tablet": {"format": "tablet", "label": "Over the tablet", "kept": "The tablet is seen through it.",
		"blurb": "Looks down at the tablet on the desk: wide on the whole slab while the hand works, closer on the band the words are read in, turned a quarter round it as the tablet turns to landscape.",
		"fields": {
			"turn": {"label": "Turn (°)", "type": "degrees", "max": 30.0, "step": 0.1, "default": 2.2,
				"blurb": "How far round each page is seen from its own angle, either way: a page's own set-up, held while it is up."},
			"roll": {"label": "Roll (°)", "type": "degrees", "max": 10.0, "step": 0.1, "default": 0.8,
				"blurb": "How far each page's own set-up rolls the frame, either way."},
			"tilt": {"label": "Tilt (°)", "type": "degrees", "max": 10.0, "step": 0.1, "default": 3.0,
				"blurb": "How much higher or lower each page is seen from, either way."},
			"wander": {"label": "Wander (°)", "type": "degrees", "max": 10.0, "step": 0.1, "default": 0.9,
				"blurb": "How far its turn drifts over minutes."},
			"wander_roll": {"label": "Wander roll (°)", "type": "degrees", "max": 10.0, "step": 0.1, "default": 0.4,
				"blurb": "How far its roll drifts over minutes."},
			"wander_tilt": {"label": "Wander tilt (°)", "type": "degrees", "max": 10.0, "step": 0.1, "default": 1.4,
				"blurb": "How far it drifts higher and lower over minutes."},
			"breathe": {"label": "Breathe", "type": "fraction", "max": 0.1, "step": 0.001, "default": 0.012,
				"blurb": "How much nearer and farther it drifts, a share of how far it stands."},
			"near": {"label": "Near", "type": "fraction", "step": 0.05, "default": 0.85,
				"blurb": "How much of the way from the wide look to the close one it comes, at Camera 1."},
			"near_dial": {"label": "Near by dial", "type": "fraction", "step": 0.05, "default": 0.3,
				"blurb": "How much more of that way each step of the Camera dial brings it."},
			"pace": {"label": "Pace by dial", "type": "fraction", "max": 0.9, "step": 0.05, "default": 0.25,
				"blurb": "How much quicker a severe Camera dial makes its springs, and slower a gentle one."},
			"dial": {"label": "Camera dial", "type": "fraction", "step": 0.05, "default": 1.0,
				"blurb": "How much the Camera dial reaches it at all: 0 it keeps its own wander, pace and closeness."},
		}},
	"letter": {"format": "letter", "label": "Over the letter", "kept": "The letter is seen through it.",
		"blurb": "Looks down at the pad from the chair: the whole pad as a page opens, closer on the writing as it gets under way, let go before the turn.",
		"fields": {
			"turn": {"label": "Turn (°)", "type": "degrees", "max": 30.0, "step": 0.1, "default": 4.0,
				"blurb": "How far round each page is seen from its own angle, either way: a page's own set-up, held while it is up."},
			"roll": {"label": "Roll (°)", "type": "degrees", "max": 10.0, "step": 0.1, "default": 1.0,
				"blurb": "How far each page's own set-up rolls the frame, either way."},
			"tilt": {"label": "Tilt (°)", "type": "degrees", "max": 10.0, "step": 0.1, "default": 1.5,
				"blurb": "How much higher or lower each page is seen from, either way."},
			"wander": {"label": "Wander (°)", "type": "degrees", "max": 10.0, "step": 0.1, "default": 1.5,
				"blurb": "How far its turn drifts over minutes."},
			"wander_roll": {"label": "Wander roll (°)", "type": "degrees", "max": 10.0, "step": 0.1, "default": 0.5,
				"blurb": "How far its roll drifts over minutes."},
			"wander_tilt": {"label": "Wander tilt (°)", "type": "degrees", "max": 10.0, "step": 0.1, "default": 0.8,
				"blurb": "How far it drifts higher and lower over minutes."},
			"breathe": {"label": "Breathe", "type": "fraction", "max": 0.1, "step": 0.001, "default": 0.012,
				"blurb": "How much nearer and farther it drifts, a share of how far it stands."},
			"near": {"label": "Near", "type": "fraction", "step": 0.05, "default": 1.0,
				"blurb": "How much of the way from the wide look to the close one it comes, at Camera 1."},
			"near_dial": {"label": "Near by dial", "type": "fraction", "step": 0.05, "default": 0.0,
				"blurb": "How much more of that way each step of the Camera dial brings it."},
			"pace": {"label": "Pace by dial", "type": "fraction", "max": 0.9, "step": 0.05, "default": 0.0,
				"blurb": "How much quicker a severe Camera dial makes its springs, and slower a gentle one."},
			"dial": {"label": "Camera dial", "type": "fraction", "step": 0.05, "default": 0.0,
				"blurb": "How much the Camera dial reaches it at all: 0 it keeps its own wander, pace and closeness."},
		}},
	"desk": {"format": "desk", "label": "Over the pad", "kept": "The desk is seen through it.",
		"blurb": "Looks down at the pad from the chair: wide while the desk is seen and as a page turns, close on the line the pen writes.",
		"fields": {
			"turn": {"label": "Turn (°)", "type": "degrees", "max": 30.0, "step": 0.1, "default": 4.0,
				"blurb": "How far round each page is seen from its own angle, either way: a page's own set-up, held while it is up."},
			"roll": {"label": "Roll (°)", "type": "degrees", "max": 10.0, "step": 0.1, "default": 1.0,
				"blurb": "How far each page's own set-up rolls the frame, either way."},
			"tilt": {"label": "Tilt (°)", "type": "degrees", "max": 10.0, "step": 0.1, "default": 1.5,
				"blurb": "How much higher or lower each page is seen from, either way."},
			"wander": {"label": "Wander (°)", "type": "degrees", "max": 10.0, "step": 0.1, "default": 1.5,
				"blurb": "How far its turn drifts over minutes."},
			"wander_roll": {"label": "Wander roll (°)", "type": "degrees", "max": 10.0, "step": 0.1, "default": 0.5,
				"blurb": "How far its roll drifts over minutes."},
			"wander_tilt": {"label": "Wander tilt (°)", "type": "degrees", "max": 10.0, "step": 0.1, "default": 0.8,
				"blurb": "How far it drifts higher and lower over minutes."},
			"breathe": {"label": "Breathe", "type": "fraction", "max": 0.1, "step": 0.001, "default": 0.012,
				"blurb": "How much nearer and farther it drifts, a share of how far it stands."},
			"near": {"label": "Near", "type": "fraction", "step": 0.05, "default": 1.0,
				"blurb": "How much of the way from the wide look to the close one it comes, at Camera 1."},
			"near_dial": {"label": "Near by dial", "type": "fraction", "step": 0.05, "default": 0.0,
				"blurb": "How much more of that way each step of the Camera dial brings it."},
			"pace": {"label": "Pace by dial", "type": "fraction", "max": 0.9, "step": 0.05, "default": 0.0,
				"blurb": "How much quicker a severe Camera dial makes its springs, and slower a gentle one."},
			"dial": {"label": "Camera dial", "type": "fraction", "step": 0.05, "default": 0.0,
				"blurb": "How much the Camera dial reaches it at all: 0 it keeps its own wander, pace and closeness."},
		}},
	"creator": {"format": "studio", "label": "The creator's head", "kept": "The studio is seen through the creator's eyes.",
		"blurb": "The creator's own eyes: the head moves as a person's does, phrase by phrase, and the voice is heard from where the mouth is - the same performance. How far, how much it turns and how often are the rows below.",
		"fields": {
			"reach": {"label": "Reach", "type": "share", "max": 1.5, "step": 0.05, "default": 1.0,
				"blurb": "How far each move goes round the microphone: 0 sat still at home, 1 the show's own. The voice goes with it, from ear to ear and near or far."},
			"turns": {"label": "Turns", "type": "share", "max": 1.5, "step": 0.05, "default": 1.0,
				"blurb": "How far the head turns, tips and leans: 0 always facing the microphone, 1 the show's own. A turning eye is the hardest to watch."},
			"pace": {"label": "Pace", "type": "share", "min": 0.05, "max": 1.5, "step": 0.05, "default": 1.0,
				"blurb": "How often it moves: 1 the show's own; 0.5 each move twice as long, and half as many."},
			"sway": {"label": "Sway", "type": "share", "max": 3.0, "step": 0.05, "default": 1.0,
				"blurb": "How unsteady it is at rest, between moves - drifting, breathing, wavering: 0 still, 1 the show's own; more is restless."},
			"tilt": {"label": "Tilt (°)", "type": "angle", "min": -30.0, "max": 30.0, "step": 0.5, "default": 0.0,
				"blurb": "Where the eyes rest, up (down, less than 0), in degrees, under every move. Only the eyes: the voice is heard from where it is."},
			"pan": {"label": "Pan (°)", "type": "angle", "min": -30.0, "max": 30.0, "step": 0.5, "default": 0.0,
				"blurb": "Where the eyes rest, to the right (left, less than 0), in degrees, under every move. Only the eyes: the voice is heard from where it is."},
		}},
}
## How long a cut between two cameras takes (seconds): every change of camera is a move, never a jump.
const EASE := 1.8
## The fastest a cut moves the eye in a straight line, at its quickest (meters a second): a longer move takes longer than
## [constant EASE]. Going round the table rather than across it, the eye travels a share more.
const SPEED := 0.65
## How far a camera's aim wanders at Sway 1 (meters, at what it looks at, each axis) and how often (cycles a second at Sway speed
## 1). SWAY_REACH is how far the aim is for it (meters): the Dispatch desk's chair from its whole desk.
const SWAY := Vector3(0.010, 0.006, 0.006)
const SWAY_RATE := 0.11
const SWAY_REACH := 1.0
## The fields of a camera held by a hand, read by [method sway_at]: a `held` sort declares every one of them, and no other sort
## declares its speed.
const HELD := ["sway", "sway_speed"]

static var _told := {}           # "sort|key" -> true: each unknown name reported once ([method _unknown])


## The sorts of format [param fmt], in the registry's order: the list a note with none of its own has.
static func of(fmt: String) -> Array:
	var out: Array = []
	for k: Variant in REGISTRY:
		if String(Registry.field(REGISTRY, k, "format", "")) == fmt and bool(Registry.field(REGISTRY, k, "listed", true)):
			out.append(String(k))
	return out


## The list [param raw] made safe: each entry a known sort, its fields within their rows, a field at its default dropped. Given a
## format [param fmt], its sorts alone, those it always sees through added where missing, and - where [param fill] says so - an
## empty list standing for every one of them ([method of]).
static func sanitize(raw: Variant, fill := false, fmt := "") -> Array:
	var out: Array = []
	if raw is Array:
		for e: Variant in raw:
			if not (e is Dictionary) or not REGISTRY.has(String((e as Dictionary).get("sort", ""))):
				continue
			var sort := String(e["sort"])
			if not fmt.is_empty() and String(Registry.field(REGISTRY, sort, "format", "")) != fmt:
				continue
			var entry := {"sort": sort}
			var fields: Dictionary = Registry.field(REGISTRY, sort, "fields", {})
			for k: Variant in fields:
				var v: Variant = (e as Dictionary).get(k)
				var row: Dictionary = fields[k]
				if String(row.get("type", "")) == "choice":
					if v is String and (row["options"] as Array).has(v) and v != row["default"]:
						entry[k] = v
					continue
				if not (v is float or v is int):
					continue
				var lo := float(Registry.field(fields, String(k), "min"))
				var f := clampf(float(v), lo, float(Registry.field(fields, String(k), "max")))
				if not is_equal_approx(f, float((fields[k] as Dictionary)["default"])):
					entry[k] = f
			out.append(entry)
	if fmt.is_empty():
		return out
	if out.is_empty() and fill:
		for s: Variant in of(fmt):
			out.append({"sort": s})
	for s: Variant in of(fmt):
		if not kept(s).is_empty() and rank(out, s) < 0:
			out.append({"sort": s})
	return out


## [param sorts] (a format's: entries or their sorts) the show up uses: those it always sees through, and those it registered
## ([param registered]). Nothing registered, its kept ones alone.
static func seen(sorts: Array, registered: PackedStringArray) -> Array:
	return sorts.filter(func(e: Variant) -> bool:
		var sort := String((e as Dictionary).get("sort", "")) if e is Dictionary else String(e)
		return not kept(sort).is_empty() or registered.has(sort) or takes_turns(sort))


## Those of [param list] that see ground as it lies, bent onto a ribbon ([param ribbon]) or level: a sort says which it is for
## (`ground`), and one that says neither sees both. With none for it, the whole list.
static func over(list: Array, ribbon: bool) -> Array:
	var not_for := "level" if ribbon else "ribbon"
	var out := list.filter(func(e: Variant) -> bool:
		return String(Registry.field(REGISTRY, String((e as Dictionary).get("sort", "")), "ground", "")) != not_for)
	return list if out.is_empty() else out


## Whether cameras of [param sort] take turns over the show ([method turns_at]): it declares `from`.
static func takes_turns(sort: String) -> bool:
	return declares(sort, "from")


## A camera's turn: its entry and its place in the list, when the turn began (show seconds), and the turn before it (its entry,
## place and start; an empty entry for the first), for a turn that flies in.
class Turn:
	var entry := {}
	var index := -1
	var t0 := 0.0
	var before := {}
	var before_index := -1
	var before_t0 := 0.0


## When each turn-taking entry of [param list] begins in a show [param length] seconds long, drawn with [param seed]: `[[start,
## index]]` in the order they begin, the first at 0 whatever it says. An entry of no turn-taking sort is left out.
static func turn_starts(list: Array, length: float, seed: int) -> Array:
	var out: Array = []
	for i in list.size():
		var e: Dictionary = list[i]
		if not takes_turns(String(e.get("sort", ""))):
			continue
		var drawn := value(e, "drawn")
		var r := Roll.unit(seed, "camera turn %d" % i) * 2.0 - 1.0
		# (as finely as a list of times holds it: a start a hair later than its copies has one frame of the shot before, with what
		# is seen only in the next)
		var at := PackedFloat32Array([clampf((value(e, "from") + r * drawn) * length, 0.0, maxf(length, 0.0))])
		out.append([at[0], i])
	out.sort_custom(func(a: Array, b: Array) -> bool:
		return float(a[0]) < float(b[0]) or (float(a[0]) == float(b[0]) and int(a[1]) < int(b[1])))
	if not out.is_empty():
		out[0][0] = 0.0
	return out


## The turns of a show ([method story_turns]): its cameras, a turn each where the story moves ([member list]), when each begins
## ([member starts], as [method turn_starts] has them, into that list), and of each its place in the list as written
## ([member of]) and which part of the place it sees ([member places]) - both empty for a story that stays put.
class Turns:
	var list: Array = []
	var starts: Array = []
	var of := PackedInt32Array()
	var places := PackedInt32Array()
	## The longest the camera before may take to hand over to each (s; INF: as long as it says).
	var overs := PackedFloat32Array()
	## The show's length as [method turns_at] is to be told it.
	var length := 0.0


## How near a move of the story a drawn turn is left out (s): one new shot at a time.
const STORY_CLEAR := 10.0
## The longest a move of the story takes to come to the new place (s), where the quiet before its people speak and [constant
## STORY_PAST] more is no longer: theirs is the place seen as they begin.
const STORY_OVER := 1.5
const STORY_PAST := 0.5


## The turns [param list] takes in a show [param length] seconds long drawn with [param seed], whose story goes as [param story]
## says among [param places] places ([member ShowFeed.story]). One that stays put has [method turn_starts]' own, untouched.
## Where it moves a turn begins, always by the same camera for the same place; a turn drawn well between two moves is taken where
## the story is. While the length is not known, the moves heard of are the turns.
static func story_turns(list: Array, length: float, seed: int, story: PackedVector3Array, places: int) -> Turns:
	var out := Turns.new()
	out.length = length
	var drawn := turn_starts(list, length, seed)
	if places < 2 or story.size() < 2 or drawn.is_empty():
		out.list = list
		out.starts = drawn
		return out
	var seers := PackedInt32Array()
	var any := PackedInt32Array()
	for i in list.size():
		var e: Dictionary = list[i]
		var sort := String(e.get("sort", ""))
		if not takes_turns(sort):
			continue
		any.append(i)
		# (one out over a ribbon's back sees none of the people there)
		if bool(Registry.field(REGISTRY, sort, "part", false)) and value(e, "height") > 0.0:
			seers.append(i)
	if seers.is_empty():
		seers = any
	var turns: Array = []         # [when, which entry, where, whether the story moves there, the longest it takes]
	for k in range(1, story.size()):
		var place := int(story[k].y)
		turns.append([story[k].x, seers[posmod(place - 1, seers.size())], place, true,
			maxf(STORY_OVER, story[k].z - story[k].x + STORY_PAST)])
	for k in drawn.size() if length > 0.0 else 1:
		var t := float(drawn[k][0])
		var place := int(story[0].y)
		var clear := true
		for s in story.slice(1):
			clear = clear and (k == 0 or absf(s.x - t) >= STORY_CLEAR)
			if s.x <= t:
				place = int(s.y)
		if clear:
			turns.append([t, int(drawn[k][1]), place, false, INF])
	turns.sort_custom(func(a: Array, b: Array) -> bool:
		return float(a[0]) < float(b[0]) or (float(a[0]) == float(b[0]) and bool(b[3]) and not bool(a[3])))
	for turn: Array in turns:
		# (a drawn turn of the camera already there is none)
		if not bool(turn[3]) and not out.of.is_empty() and out.of[out.of.size() - 1] == int(turn[1]):
			continue
		out.starts.append([float(turn[0]), out.list.size()])
		out.list.append(list[int(turn[1])])
		out.of.append(int(turn[1]))
		out.places.append(int(turn[2]))
		out.overs.append(float(turn[4]))
	if length <= 0.0:
		out.length = float(out.starts[out.starts.size() - 1][0]) + 1.0
	return out


## The turn at show time [param t] of the turn-taking entries of [param list], in a show [param length] seconds long (0 while it
## is not known: the first turn alone), drawn with [param seed]: null where none of them takes turns. [param starts] is [method
## turn_starts]' answer where the caller keeps it.
static func turns_at(list: Array, t: float, length: float, seed: int, starts: Array = []) -> Turn:
	if starts.is_empty():
		starts = turn_starts(list, length, seed)
	if starts.is_empty():
		return null
	var at := 0
	if length > 0.0:
		for k in starts.size():
			if float(starts[k][0]) <= t:
				at = k
	var turn := Turn.new()
	turn.index = int(starts[at][1])
	turn.entry = list[turn.index]
	turn.t0 = float(starts[at][0])
	if at > 0:
		turn.before_index = int(starts[at - 1][1])
		turn.before = list[turn.before_index]
		turn.before_t0 = float(starts[at - 1][0])
	return turn


## Where [param entry]'s aim has wandered to at show time [param t] (meters, off what it looks at): its Sway over [constant SWAY],
## on three waves at [constant SWAY_RATE] times its Sway speed. Zero for a camera that is not `held`, or one set at 0; an entry of
## no known sort, or of one whose Sway is its own performance (the creator's head), is reported.
static func sway_at(t: float, entry: Dictionary) -> Vector3:
	var sort := String(entry.get("sort", ""))
	if not bool(Registry.field(REGISTRY, sort, "held", false)):
		if not REGISTRY.has(sort):
			_unknown(sort, "", "is no sort of camera")
		elif (Registry.field(REGISTRY, sort, "fields", {}) as Dictionary).has("sway"):
			_unknown(sort, "sway", "is no hand's: its Sway is performed by what reads it, never by Cameras.sway_at")
		return Vector3.ZERO
	var k := value(entry, "sway")
	if k <= 0.0:
		return Vector3.ZERO
	var r := SWAY_RATE * value(entry, "sway_speed") * TAU
	return Vector3(sin(t * r + 1.3) * SWAY.x, sin(t * r * 0.77) * SWAY.y, sin(t * r * 0.53 + 2.1) * SWAY.z) * k


## Camera [param xf] turned as [param entry]'s Sway has it at [param t], its aim [param reach] meters ahead: the aim moved by
## [method sway_at] scaled to that reach, so it turns by the angle the Dispatch desk's chair does on its whole desk wherever it
## looks.
static func swayed(xf: Transform3D, t: float, entry: Dictionary, reach: float) -> Transform3D:
	var by := sway_at(t, entry)
	if by == Vector3.ZERO or reach <= 0.0:
		return xf
	var fwd := -xf.basis.z
	var aim := xf.origin + fwd * reach + by * (reach / SWAY_REACH)
	return Transform3D(Basis.looking_at(aim - xf.origin, xf.basis.y), xf.origin)


## Why [param sort] stays on its format's list, "" where it can be taken off.
static func kept(sort: String) -> String:
	return String(Registry.field(REGISTRY, sort, "kept", ""))


## A field of [param entry]: what it sets, or its row's default. A key its sort does not declare, or an entry of no known sort, is
## reported and reads 0.
static func value(entry: Dictionary, key: String) -> float:
	var sort := String(entry.get("sort", ""))
	var fields: Dictionary = Registry.field(REGISTRY, sort, "fields", {})
	if not fields.has(key):
		_unknown(sort, key, "is no sort of camera" if not REGISTRY.has(sort) else "has no field `%s`" % key)
		return 0.0
	var v: Variant = entry.get(key)
	if v is float or v is int:
		return float(v)
	return float((fields[key] as Dictionary).get("default", 0.0))


## [param list] as a place at [param scale] (true meters to a meter of its model, [TrueLengths]; 0, one that names none, as at
## 100) is seen by it: the true lengths an entry sets, in the model's centimeters. One it does not set is the model's already: a
## camera left alone stands as it does in a place of any size.
static func staged(list: Array, scale: float) -> Array:
	if scale <= 0.0 or scale == 100.0:
		return list
	return list.map(func(e: Dictionary) -> Dictionary:
		var fields: Dictionary = Registry.field(REGISTRY, String(e.get("sort", "")), "fields", {})
		var out := e.duplicate()
		for k: Variant in e:
			if fields.has(k) and String((fields[k] as Dictionary)["type"]) in ["length", "speed"]:
				out[k] = float(e[k]) * 100.0 / scale
		return out)


## Whether a camera of [param sort] has field [param key]: asked before [method value] by what is seen by cameras of several
## sorts.
## The option [param entry] picks for its choice field [param key], or the field's default.
static func choice(entry: Dictionary, key: String) -> String:
	var fields: Dictionary = Registry.field(REGISTRY, String(entry.get("sort", "")), "fields", {})
	if not fields.has(key):
		_unknown(String(entry.get("sort", "")), key, "has no field `%s`" % key)
		return ""
	var row: Dictionary = fields[key]
	var v: Variant = entry.get(key)
	return String(v) if v is String and (row.get("options", []) as Array).has(v) else String(row["default"])


static func declares(sort: String, key: String) -> bool:
	return (Registry.field(REGISTRY, sort, "fields", {}) as Dictionary).has(key)


## Whether [param sort]'s [param key] (or the sort itself, "") has been reported unknown: what [method _unknown] said.
static func told(sort: String, key := "") -> bool:
	return _told.has("%s|%s" % [sort, key])


## An unknown name reported, once for each sort and key: [param why] what is wrong with it.
static func _unknown(sort: String, key: String, why: String) -> void:
	var k := "%s|%s" % [sort, key]
	if _told.has(k):
		return
	_told[k] = true
	push_error("Cameras: the camera sort \"%s\" %s" % [sort, why])


## Where [param sort] stands in [param list] (0 the first, wins every moment it wants), or -1 where it is not on it.
static func rank(list: Array, sort: String) -> int:
	for i in list.size():
		if String((list[i] as Dictionary).get("sort", "")) == sort:
			return i
	return -1


## The entry of [param sort] in [param list], or {} where it is not on it.
static func entry_of(list: Array, sort: String) -> Dictionary:
	var i := rank(list, sort)
	return list[i] if i >= 0 else {}


## The entry of one sort in force, as a frame asks it: [method entry_of] the list [method sanitize] makes of [param raw], filled,
## for format [param fmt] - kept by who asks (one each, never shared across threads), made again only when the list, the format or
## the sort is another. What it hands back is never changed by who asks.
class InForce:
	var _raw: Array = []
	var _fmt := ""
	var _sort := ""
	var _entry := {}
	var _made := false

	func entry(raw: Array, fmt: String, sort: String) -> Dictionary:
		_take(raw, fmt, sort)
		return _entry

	## The format's whole list in force ([method Cameras.sanitize], filled), as [method entry] keeps it.
	func list(raw: Array, fmt: String) -> Array:
		_take(raw, fmt, _sort)
		return _list

	var _list: Array = []

	func _take(raw: Array, fmt: String, sort: String) -> void:
		if not _made or sort != _sort or fmt != _fmt or raw != _raw:
			_list = Cameras.sanitize(raw, true, fmt)
			_entry = Cameras.entry_of(_list, sort)
			_raw = raw.duplicate(true)
			_fmt = fmt
			_sort = sort
			_made = true


## A shot `{eye, at, fov}` (meters, degrees) as a camera transform.
static func transform_of(shot: Dictionary) -> Transform3D:
	return transform_at(shot["eye"], shot["at"])


## A camera at [param eye] looking at [param at], as a transform ([method transform_of]).
static func transform_at(eye: Vector3, at: Vector3, over := Vector3.UP) -> Transform3D:
	var d := at - eye
	if d.length() < 0.0001:
		d = Vector3(0, -1, -0.01)
	var up := over if absf(d.normalized().dot(over)) < 0.995 else Vector3.BACK if absf(over.z) < 0.9 else Vector3.UP
	return Transform3D(Basis.looking_at(d, up), eye)


## [param a] toward [param b] by [param w]: round [param center] rather than through it, so a move from one seat to another
## goes round the table and never through what stands on it. Where it looks at, its height and its lens go straight.
static func blend(a: Dictionary, b: Dictionary, w: float, center := Vector3.ZERO) -> Dictionary:
	if w <= 0.0:
		return a
	if w >= 1.0:
		return b
	return {"eye": blend_eye(a["eye"], b["eye"], w, center), "at": (a["at"] as Vector3).lerp(b["at"], w),
		"fov": lerpf(float(a["fov"]), float(b["fov"]), w),
		"mini": lerpf(float(a.get("mini", 0.0)), float(b.get("mini", 0.0)), w)}


## An eye at [param a] toward one at [param b] by [param w], round [param center] ([method blend]).
static func blend_eye(a: Vector3, b: Vector3, w: float, center := Vector3.ZERO) -> Vector3:
	var ea: Vector3 = a - center
	var eb: Vector3 = b - center
	var ra := Vector2(ea.x, ea.z).length()
	var rb := Vector2(eb.x, eb.z).length()
	var aa := atan2(ea.x, ea.z)
	var ab := atan2(eb.x, eb.z)
	var ang := lerp_angle(aa, ab, w)
	var r := lerpf(ra, rb, w)
	# ...a move between two far sides of the table rises a little over it, as a hand-held camera would carry
	var arc := absf(angle_difference(aa, ab)) / PI
	var y := lerpf(ea.y, eb.y, w) + arc * 4.0 * w * (1.0 - w) * 0.12
	return center + Vector3(sin(ang) * r, y, cos(ang) * r)


## What a table's camera with [param fov] (degrees) sees at a distance of one, as half the frame across and half up, in a frame
## [param aspect] wide for its height. A table's lens is its frame's SHORT side - its height in landscape and 4:3, its width in
## portrait ([method keep]) - so a portrait frame sees what a landscape one does, turned on end, and a die framed to fill a
## landscape picture's height fills a portrait one's width.
static func lens(fov: float, aspect := 16.0 / 9.0) -> Vector2:
	var k := tan(deg_to_rad(fov * 0.5))
	return Vector2(k * maxf(aspect, 1.0), k / clampf(aspect, 0.01, 1.0))


## Where [param at] lands in the picture of a camera at [param cam] with [param fov], in a frame [param aspect] wide for its
## height ([method lens]), 0..1 across and down; null behind the camera.
static func project(cam: Transform3D, fov: float, at: Vector3, aspect := 16.0 / 9.0) -> Variant:
	var l: Vector3 = cam.affine_inverse() * at
	if l.z > -0.001:
		return null
	var k := lens(fov, aspect)
	return Vector2(0.5 + l.x / (-l.z * k.x) * 0.5, 0.5 - l.y / (-l.z * k.y) * 0.5)


## The rectangle in the picture that [param corners] (a thing's box, turned and sized) cover
## standing at [param at], for a camera whose inverse is [param cam_inv] and whose lens spreads
## [param lens] (tangents across and up); one wider than the frame when any lies behind the lens.
static func screen_rect(corners: PackedVector3Array, at: Vector3, cam_inv: Transform3D, lens: Vector2) -> Rect2:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for c in corners:
		var l: Vector3 = cam_inv * (c + at)
		if l.z > -0.001:
			return Rect2(-1.0, -1.0, 3.0, 3.0)
		var sp := Vector2(0.5 + l.x / (-l.z * lens.x) * 0.5, 0.5 - l.y / (-l.z * lens.y) * 0.5)
		lo = lo.min(sp)
		hi = hi.max(sp)
	return Rect2(lo, hi - lo)


## Whether [param at] is in the picture of a camera at [param cam] with [param fov] (a 16:9 frame, the one a table is dressed for,
## [constant ShotReach.ASPECT]), with a margin of a tenth all round - a light there would light the table from where nothing is
## seen burning.
static func in_shot(cam: Transform3D, fov: float, at: Vector3) -> bool:
	var sp: Variant = project(cam, fov, at)
	if sp == null:
		return false
	var v: Vector2 = sp
	return v.x > -0.1 and v.x < 1.1 and v.y > -0.1 and v.y < 1.1


## How a table's camera holds its lens in a frame [param aspect] wide for its height ([method lens]).
static func keep(aspect: float) -> Camera3D.KeepAspect:
	return Camera3D.KEEP_HEIGHT if aspect >= 1.0 else Camera3D.KEEP_WIDTH
