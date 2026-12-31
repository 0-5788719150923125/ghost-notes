extends RefCounted
class_name Surroundings

## Surroundings - what is round a scene ([EnvironmentCard]): a list of elements, each a kind of thing
## ([constant KINDS]) - the light the scene is in, shafts of light through its haze, something drifting in its air, something
## heard round it, fog lying low or filling the air - with a number of its own and the properties a person set on it. A property
## never set is drawn from the element's number inside its field's bounds ([Roll]), so a new number is another variant of the same
## thing. The Dex offers every kind, each light preset and a few looks of shafts, beams and fog ([method offers]), and what a
## person keeps ([EnvironmentLibrary]).
##
## The note's `environment:` block: `elements` (each `{kind, seed, name, off, own, <its fields>}` - `name` where it was kept under
## one, `off` while it is set aside, `own` the words of the host it came from, a table's [SetSurroundings]), `lights` (how
## strongly each thing in the scene that throws light throws it, by the name its scene gives it: a share) and `heard` (how loud
## each thing that makes a sound of its own is). [method sanitize] makes it safe; a host reads it through [method light_of],
## [method brightness], [method rays], [method effects_of], [method sound_of] and [method fog_for]. A scene with no element of a
## kind keeps its own (its own light, its own shaft, no air, silence).
##
## Every light preset is a row of numbers each host reads as it can: a desk its lamp, candles and the room's light through a
## window ([DressedTop]); the Dispatch desk its hollow's ambient, the shaft that falls through its ceiling and its lamp
## ([OwnLightsPart]). A row with no `weight` is only ever chosen: a desk drawing its own light from its number never draws it.

## The kinds of element: `group` the Dex's shelf it stands on ([constant GROUPS]); `one` whether a scene has at most one (another
## added takes its place); for what drifts, the [Effects] effect it is (`effect`, over a region every host names - `far` past the
## work, `near` round it, `room` everywhere, faint - `count` at Amount 1); for what is heard, the [Soundscape] part it is (`part`)
## and its words there (`spec`). `host` names the format part that shows a kind the rig does not ([method hosted]): City lights
## are the city's ([CityLights], read by [DistributedPart]), and a scene without that part keeps it unseen.
const KINDS := {
	"light": {"label": "Light",
		"blurb": "The light the scene is in - lamplight, candlelight, daylight, dusk, moonlight or none - and how bright.",
		"group": "light", "one": true},
	"sky": {"label": "The room's fill",
		"blurb": "The light filling the room from its sky and its walls - a dim blue at night, pale by day - its color and how strong; with none the room fills with nothing.",
		"group": "light", "one": true},
	"sun": {"label": "Sun or moon",
		"blurb": "The sun or the moon falling through the room's window across the work, the window's bars in its light, clouds and birds passing it.",
		"group": "light", "one": true},
	"city_lights": {"label": "City lights",
		"blurb": "The lights of a city seen from above: how many of its lamps flicker and how, windows lit on its buildings, and beams of light running down its streets.",
		"group": "light", "one": true, "host": "distributed"},
	"skybox": {"label": "Sky",
		"blurb": "The sky over a city seen from above and the light it gives: the episode's own, or another, its light, haze and clouds more or less, turned round it.",
		"group": "light", "one": true, "host": "sky"},
	"cumulus": {"label": "Billowing clouds",
		"blurb": "Great billowing clouds heaped over a city seen from above, flat-bottomed and towering, drifting on one wind: lit by the moon on their tops and by the city's lights on their bellies, their shadows passing over the streets, the middle of the city kept clearer.",
		"group": "light", "one": true, "host": "cumulus"},
	"cloudscape": {"label": "Cloudscape",
		"blurb": "A whole sky of cloud out to the horizon, at whatever scale: fair heaps, thunderheads kilometers tall, a broken deck, long rows, high ice. Add several, each its own kind and size, and they hang one behind another.",
		"group": "light", "one": false, "host": "cloudscape"},
	"sun_rays": {"label": "Sun rays",
		"blurb": "God rays: the sun coming through gaps in the clouds far off, in shafts that open from it, cut by what stands before it. Seen looking toward the sun.",
		"group": "light", "one": true, "host": "sun_air"},
	"rainbow": {"label": "Rainbow",
		"blurb": "A rainbow standing opposite the sun, in rain some way off. Seen with the sun behind, and only while it is low.",
		"group": "light", "one": true, "host": "sun_air"},
	"fireworks": {"label": "Fireworks",
		"blurb": "Fireworks over a city now and then: one or two shells sent up every so often from its streets, and once in a while a short volley of many - peonies, chrysanthemums trailing sparks, rings, drooping golden willows and crossettes - each lighting the city beneath it for a moment.",
		"group": "light", "one": true, "host": "fireworks"},
	"room_lamp": {"label": "A light in the room",
		"blurb": "A light out of the shot - a screen, a street lamp, a fire, candles, a lantern - from a side of the room.",
		"group": "light", "one": false},
	"shafts": {"label": "Light shafts", "blurb": "Shafts of light through the haze - through a window, a crack, the leaves: each a column as wide as the gap it came through, landing in a bright patch its own size.",
		"group": "light", "one": false},
	"beams": {"label": "Colored beams", "blurb": "Beams of colored light from fixtures hung high over the scene, as a stage's or a club's: some hold still and some sweep, each keeps a color a while and moves on to another, some strobe.",
		"group": "light", "one": false},
	"haze": {"label": "Haze",
		"blurb": "A bank of haze far off, out of focus behind the work: the room's depth, and what light shafts fall through.",
		"group": "air", "one": false,
			"effect": {"kind": "fog", "where": "far", "density": 0.45, "rolls": 0.4, "drift": 0.15, "height": 60.0,
			"grain": 40.0}},
	"fog": {"label": "Fog", "blurb": "Fog through the scene - lying low on the ground or filling the air, one even sheet or patches with clear air between, still, carried on a wind or swaying to and fro.",
		"group": "air", "one": false,
			"effect": {"kind": "fog", "where": "room", "density": 0.5, "rolls": 0.35, "drift": 0.0, "height": 40.0,
			"grain": 30.0}},
	"low_fog": {"label": "Low fog",
		"blurb": "Fog lying low over everything seen from far off - through the streets and out over the land to the horizon, filling the hollows, in drifting banks or one sheet, lit from beneath by what glows in it.",
		"group": "air", "one": false, "effect": {"kind": "layer", "where": "room"}},
	"clouds": {"label": "Clouds",
		"blurb": "Clouds drifting below the eye, between it and the ground: scattered puffs or a broken deck, what is under them seen through their gaps.",
		"group": "air", "one": false, "effect": {"kind": "layer", "where": "room"}},
	"showers": {"label": "Showers",
		"blurb": "Rain seen falling from far off: grey streaked curtains hanging under the clouds here and there, drifting across.",
		"group": "air", "one": false, "effect": {"kind": "layer", "where": "room"}},
	"dust": {"label": "Dust", "blurb": "Motes of dust drifting through the light, barely there.",
		"group": "air", "one": false,
			"effect": {"kind": "motes", "look": "dust", "where": "around", "count": 160, "glow": 0.8, "speed": 0.3, "size": 2.2}},
	"pixies": {"label": "Pixies",
		"blurb": "Tiny bright points of colored light that dart and drift, alone or in twos and threes: magic in the air.",
		"group": "air", "one": false,
			"effect": {"kind": "motes", "look": "pixie", "where": "near", "count": 7, "glow": 0.7, "speed": 0.6}},
	"fireflies": {"label": "Fireflies", "blurb": "Slow, low sparks that blink on for a moment and off for longer.",
		"group": "air", "one": false,
			"effect": {"kind": "motes", "look": "firefly", "where": "far", "count": 10, "glow": 0.7, "speed": 0.4}},
	"wisps": {"label": "Wisps", "blurb": "Large, faint, slow glows that hang and drift in the distance.",
		"group": "air", "one": false,
			"effect": {"kind": "motes", "look": "wisp", "where": "far", "count": 4, "glow": 0.5, "speed": 0.3}},
	"embers": {"label": "Embers", "blurb": "Sparks rising from somewhere below, flickering, winking out.",
		"group": "air", "one": false,
			"effect": {"kind": "motes", "look": "ember", "where": "far", "count": 10, "glow": 0.7, "speed": 0.5}},
	"falling": {"label": "Rain and snow",
		"blurb": "Rain or snow at every distance from the eye at once: drops close by, the air full of them over the streets, and whole curtains of it far off, thick here and thin there. Add several, each at a scale of its own.",
		"group": "air", "one": false, "host": "falling"},
	"snow": {"label": "Snow", "blurb": "Flakes falling slowly, drifting as they fall - snow, ash, pollen.",
		"group": "air", "one": false,
			"effect": {"kind": "motes", "look": "snow", "where": "room", "count": 22, "glow": 0.4, "speed": 0.35}},
	"rain": {"label": "Rain", "blurb": "Rain falling outside, or on what is over the scene.", "group": "sound", "one": true,
		"part": "rain", "spec": {"on": "window", "strength": 0.45}},
	"wind": {"label": "Wind", "blurb": "A wind, gentle or hard, steady or gusting: heard round the scene, and as much of it as gets in leaning the flames that burn there, their light and shadows moving with them.", "group": "sound", "one": true,
		"part": "wind", "spec": {"through": "eaves", "level": 0.6}},
	"fire": {"label": "Fire", "blurb": "A fire burning nearby, crackling - a hearth, a stove.", "group": "sound", "one": false,
		"part": "fire", "spec": {"size": 0.45, "distance": 0.5}},
	"insects": {"label": "Insects", "blurb": "Crickets in the grass, chirp after chirp, or cicadas swelling in the trees.",
		"group": "sound", "one": true,
		"part": "insects", "spec": {"kind": "crickets", "strength": 0.4}},
	"stream": {"label": "Stream", "blurb": "Running water - a brook, a fountain, a gutter after rain.", "group": "sound",
		"one": false,
		"part": "stream", "spec": {"size": 0.35, "distance": 0.6}},
	"static": {"label": "Static", "blurb": "A set left between stations, a loose wire, a speaker somewhere off - a hiss that swells and fades, and crackles in fits.",
		"group": "sound", "one": false,
		"part": "static", "spec": {"size": 0.35, "distance": 0.5}},
	"hum": {"label": "Hum", "blurb": "A city's hum - traffic and machines far off, run together, swelling and easing slowly.",
		"group": "sound", "one": false,
		"part": "hum", "spec": {"size": 0.45, "distance": 0.8}},
	"drone": {"label": "Drone",
		"blurb": "A deep sub-bass drone, a little apart in each ear so the two beat inside the head, swelling and ebbing - best on headphones.",
		"group": "sound", "one": true,
		"part": "drone", "spec": {"size": 0.6}},
	"drips": {"label": "Drips", "blurb": "Water dripping, a few places each at its own slow beat.", "group": "sound",
		"one": false,
		"part": "drips", "spec": {"size": 0.4, "often": 0.4, "distance": 0.4}},
	"creaks": {"label": "Creaks", "blurb": "Wood, rope, ice or a rind giving under a weight, now and then.", "group": "sound",
		"one": false, "part": "creaks", "spec": {"size": 0.5, "often": 0.4, "distance": 0.4}},
	"throng": {"label": "A multitude", "blurb": "Hundreds of winds, rains or stands of leaves heard at once, from near to far: a whole country's wind beside one room's.",
		"group": "sound",
		"one": false, "part": "throng", "spec": {"kind": "winds", "many": 200.0, "size": 0.5, "distance": 0.5}},
	"works": {"label": "Machines", "blurb": "Machines keeping time: ticks, clacks, thuds and steam on one beat.",
		"group": "sound",
		"one": false, "part": "works", "spec": {"size": 0.5, "beat": 2.0, "distance": 0.4}},
	"sea": {"label": "Sea", "blurb": "Waves on a shore some way off, against a hull, round a dock.", "group": "sound",
		"one": false,
		"part": "water", "spec": {"kind": "shore", "size": 0.35, "distance": 0.6}},
	"bells": {"label": "A bell",
		"blurb": "A bell in a tower somewhere off: a few strokes and their long hum, then quiet a while.",
		"group": "sound", "one": false, "part": "bells", "spec": {"size": 0.8, "distance": 0.7}},
	"morse": {"label": "Morse", "blurb": "A message in Morse, sent over and over from somewhere off.", "group": "sound",
		"one": false, "part": "morse", "spec": {"size": 0.5, "distance": 0.8}},
	"creature": {"label": "A creature", "blurb": "An animal heard and never seen, made of numbers rather than a kind: how big, how breathy, the calls it makes, how many and how lively.",
		"group": "sound", "one": false, "part": "creatures", "spec": {"calls": ["chirp"], "awake": [0.5, 0.5]}},
	"ride": {"label": "The ride", "blurb": "What the scene is aboard, heard - a train's rumble and its wheels knocking, a cart jolting: heard only where the scene moves.",
		"group": "sound", "one": true, "part": "ride", "spec": {"level": 0.6}},
	"flies": {"label": "Flies", "blurb": "Dark specks that zip about in zig-zags, hover a moment and fly off - flies, gnats.",
		"group": "air", "one": false,
			"effect": {"kind": "motes", "look": "fly", "where": "near", "count": 6, "glow": 0.9, "speed": 1.0}},
}
## What of a host's own words an element keeps beside its properties, by kind (its `own`): where a sound is heard from, a wind's
## own gusts, a creature's name and calls, where motes fly and fog lies at a table and what else its effect said. An element with
## `own` is a host's as written: a property it does not set is its host's own default, never drawn ([method values_of]), so Roll
## leaves it as it is.
const OWN := {
	"wind": ["from", "strength", "gusts", "every", "level"],
	"ride": ["level"],
	"creature": ["name", "calls", "awake", "over"],
	"haze": ["name", "where", "height", "grain", "glow", "color", "shape", "settle", "patches", "patch", "chaos", "wind", "turn",
		"gusts",
		"stretch", "sway", "pace", "breathe", "sight"],
	"motes": ["name", "where", "count", "colors", "away", "light"],
}
## The most an element's `own` holds of a list, and of a word.
const OWN_LIST := 8
const OWN_TEXT := 80
## The Dex's shelves for what is offered built in, by an element's `group`.
const GROUPS := {
	"light": {"label": "Light", "blurb": "The light a scene is in, and shafts of light through its haze."},
	"air": {"label": "In the air", "blurb": "What drifts in the air round the scene."},
	"sound": {"label": "Heard", "blurb": "What is heard round the scene, under the voice."},
}
## The light presets: `weight` how often a desk's number draws it (0: only chosen); `lamp` the share of a working lamp that is on;
## `candles` how many burn on a desk ([least, most]) and whether one lights the page (`leads`); `ambient` the room's own light
## (its color, and `ambient_energy`, a share of the scene's own); `key` what the light comes from where it comes through something
## - "sun", "moon", or "" (a shaft through a crack, a lamp's) - its color (`key_color`) and strength (`key_strength`, a share of
## the scene's own); `fog` the haze's color in it.
const LIGHTS := {
	"lamplight": {"label": "Lamplight", "blurb": "Night: a lamp lights the work, the room dark round it - a screen's glow, a street lamp, a fire, the moon in a window.",
		"weight": 4.0, "lamp": 1.0, "candles": [0, 1], "leads": false, "ambient": "#2e3340", "ambient_energy": 1.0, "key": "",
		"key_color": "#9eb0d0", "key_strength": 1.0, "fog": "#1c1f26"},
	"candlelight": {"label": "Candlelight",
		"blurb": "Night with the lamp off: candles light the work, their shadows moving with their flames.",
		"weight": 2.5, "lamp": 0.0, "candles": [1, 2], "leads": true, "ambient": "#3a2a1e", "ambient_energy": 0.75, "key": "",
		"key_color": "#ffb066", "key_strength": 0.45, "fog": "#241a12"},
	"daylight": {"label": "Daylight",
		"blurb": "Day: the sun falls through a window across the work, the bars' shadows over it, the sky filling the room.",
		"weight": 2.0, "lamp": 0.0, "candles": [0, 0], "leads": false, "ambient": "#8c96a6", "ambient_energy": 2.4, "key": "sun",
		"key_color": "#fff1dc", "key_strength": 1.8, "fog": "#9aa3ad"},
	"dusk": {"label": "Dusk", "blurb": "Evening: a low gold sun through the window, long shadows, and the lamp on.",
		"weight": 1.5, "lamp": 0.6, "candles": [0, 1], "leads": false, "ambient": "#5a4a5e", "ambient_energy": 1.5, "key": "sun",
		"key_color": "#ffb070", "key_strength": 1.4, "fog": "#4a3a40"},
	"moonlight": {"label": "Moonlight",
		"blurb": "Night with every lamp off: the moon through a window, white and cold, bright enough to see by.",
		"weight": 0.0, "lamp": 0.0, "candles": [0, 0], "leads": false, "ambient": "#28324a", "ambient_energy": 0.9, "key": "moon",
		"key_color": "#e4ebff", "key_strength": 1.3, "fog": "#232a38"},
	"darkness": {"label": "No light",
		"blurb": "Dark: no lamp, no candle, no light in the room - only what burns or shines there of its own.",
		"weight": 0.0, "lamp": 0.0, "candles": [0, 0], "leads": false, "ambient": "#15171c", "ambient_energy": 0.0, "key": "",
		"key_color": "#7d8aa6", "key_strength": 0.3, "fog": "#101216"},
}
## Looks of light shafts the Dex offers beside the kind as it rolls: each with some of its properties set ([constant
## SHAFT_FIELDS]).
const SHAFT_LOOKS := {
	"leaves": {"label": "Through leaves",
		"blurb": "Many thin shafts through a canopy, of every width, shimmering as the leaves move.",
		"set": {"count": 18, "width": 0.22, "inner": 0, "variety": -0.8, "flicker": 0.45, "spread": 6.0}},
	"window": {"label": "Through a window", "blurb": "Two broad, still beams, a few narrower shafts bright inside each.",
		"set": {"count": 2, "width": 0.65, "inner": 3, "variety": 0.25, "flicker": 0.0, "spread": 0.0}},
	"crack": {"label": "Through a crack", "blurb": "One narrow shaft from high up, a thinner, brighter one down its middle.",
		"set": {"count": 1, "width": 0.18, "inner": 1, "variety": 0.0, "flicker": 0.0, "spread": 0.0}},
}

## What a light can be told ([Roll]'s rows): its preset ("own" the scene's own), how bright the whole scene is, and whether the
## lamp at the work is on ([method lamp_of]) - never drawn: as its light has it until it is set.
const LIGHT_FIELDS := {
	"preset": {"label": "Light", "blurb": "The light the scene is in; its own, as the scene lights itself.", "type": "choice",
		"options": ["own", "lamplight", "candlelight", "daylight", "dusk", "moonlight", "darkness"], "default": "own",
		"roll": ["lamplight", "candlelight", "daylight", "dusk", "moonlight"]},
	"brightness": {"label": "Brightness", "blurb": "How bright the whole scene is, over its light's own: 1 as the light is.",
		"type": "number",
		"min": 0.25, "max": 2.5, "default": 1.0, "roll": [0.85, 1.25, 0.05]},
	"lamp": {"label": "Lamp", "blurb": "Whether the lamp at the work is on: as the light has it (moonlight, daylight and candlelight put it out), or switched on or off whatever the light.",
		"type": "choice", "options": ["light", "on", "off"], "labels": {"light": "As the light has it", "on": "On", "off": "Off"},
			"default": "light"},
}
## What a room's fill can be told ([method room_of], [Lights]' `sky`): its color, how strong, and how much of it falls
## from above rather than all round.
const SKY_FIELDS := {
	"color": {"label": "Color", "blurb": "The color of the light filling the room.", "type": "color", "default": "#8f9bb0"},
	"strength": {"label": "Strength", "blurb": "How strongly it fills the room: 0 dark.", "type": "fraction", "default": 0.3,
		"roll": [0.08, 0.5]},
	"shadows": {"label": "From above", "blurb": "How much of it falls from above, shadowing what is under things: 0 all round.",
		"type": "fraction", "default": 0.0, "roll": [0.0, 0.6, 0.05]},
}
## What a sun or moon through the window can be told ([Lights]' `sun`, through the scene's window where it has one): which it is,
## where it comes from (degrees round) and how high, how strong, its color (unset, its own), how soft its shadows, how much cloud
## passes over it and what birds fly past.
const SUN_FIELDS := {
	"look": {"label": "Sun or moon", "blurb": "Whether it is the sun or the moon.", "type": "choice", "options": ["sun", "moon"],
		"labels": {"sun": "The sun", "moon": "The moon"}, "default": "sun"},
	"from": {"label": "From", "blurb": "Where round the room it comes from (degrees).", "type": "degrees", "default": 270.0,
		"roll": [200.0, 340.0, 1.0]},
	"height": {"label": "Height", "blurb": "How high it stands (degrees above the horizon).", "type": "number", "min": 5.0,
		"max": 85.0, "default": 40.0, "roll": [12.0, 55.0, 1.0]},
	"strength": {"label": "Strength", "blurb": "How strongly it falls on the work: 0 dark.", "type": "fraction", "default": 0.8,
		"roll": [0.5, 0.9]},
	"color": {"label": "Color", "blurb": "Its color; unset, the sun's or the moon's own.", "type": "color", "default": ""},
	"softness": {"label": "Softness", "blurb": "How soft the edges of its shadows are.", "type": "fraction", "default": 0.2,
		"roll": [0.1, 0.35]},
	"clouds": {"label": "Clouds", "blurb": "How much cloud passes over it: 0 a clear sky.", "type": "fraction", "default": 0.0,
		"roll": [0.0, 0.4, 0.05]},
	"birds": {"label": "Birds", "blurb": "Birds whose shadows cross it now and then, or none.", "type": "choice",
		"options": ["none", "pigeon", "crow", "gull", "swallow"], "default": "none"},
}
## What a light in the room can be told ([Lights]' `lamps`): what it is, where round the room it is, and how strong.
const ROOM_LAMP_FIELDS := {
	"look": {"label": "What it is", "blurb": "What the light is.", "type": "choice",
		"options": ["screen", "street lamp", "candles", "fire", "lantern"], "default": "street lamp"},
	"from": {"label": "From", "blurb": "Where round the room it is (degrees).", "type": "degrees", "default": 180.0,
		"roll": [0.0, 360.0, 1.0]},
	"strength": {"label": "Strength", "blurb": "How strongly it lights the room: 0 dark.", "type": "fraction", "default": 0.5,
		"roll": [0.3, 0.7]},
}
## Looks of colored beams the Dex offers beside the kind as it rolls ([constant BEAM_FIELDS]).
const BEAM_LOOKS := {
	"disco": {"label": "Disco",
		"blurb": "A dozen beams in the club's colors, most of them sweeping, changing color every second or two, a few strobing.",
		"set": {"count": 12, "palette": "club", "moving": 0.75, "sweep": 32.0, "speed": 0.45, "hold": 1.6, "variety": 0.7,
			"strobe": 0.25, "width": 0.3}},
	"stage": {"label": "Stage", "blurb": "Six broad, still beams, each holding its warm color a long while.",
		"set": {"count": 6, "palette": "warm", "moving": 0.0, "hold": 9.0, "variety": 0.5, "strobe": 0.0, "width": 0.7,
			"spread": 9.0, "blend": 0.6}},
	"lasers": {"label": "Lasers", "blurb": "Many thin beams that barely open, sweeping quickly, in every hue.",
		"set": {"count": 20, "palette": "rainbow", "moving": 0.9, "sweep": 40.0, "speed": 0.75, "hold": 1.0, "variety": 0.4,
			"strobe": 0.1, "width": 0.0, "spread": 0.5, "blend": 0.0}},
}

## What colored beams can be told ([StageBeams]): how many, how wide at the lens and how much each opens, the colors they draw
## from (or one color), how many sweep and how far and fast, how long each keeps a color and how much their holds differ, how
## quickly a color changes, how many strobe and how fast, how strong, and where round the scene their fixtures hang.
## What a city's lights can be told ([method city_lights_of], [DistributedPart]): its lamps' flicker, its windows, its beams.
const CITY_LIGHT_FIELDS := {
	"flicker": {"label": "Flicker", "blurb": "How many of its lamps, bars and dots flicker: 0 none, 1 every one.",
		"type": "fraction",
		"default": 0.15, "roll": [0.05, 0.35, 0.01]},
	"depth": {"label": "Flicker depth", "blurb": "How far a flickering light dips: a little, to going out.", "type": "fraction",
		"default": 0.7, "roll": [0.4, 0.95, 0.01]},
	"rate": {"label": "Flicker rate", "blurb": "How often a flickering light changes, a second.", "type": "hertz", "default": 3.0,
		"roll": [1.5, 6.0, 0.1]},
	"windows": {"label": "Windows lit",
		"blurb": "How many of its buildings' windows are lit: 0 none, 1 every one. Whole floors stay dark now and then.",
		"type": "fraction", "default": 0.2, "roll": [0.08, 0.35, 0.01]},
	"floor": {"label": "Floor height",
		"blurb": "How tall a floor of its buildings is, so how many rows of windows they have.",
		"type": "length", "min": 0.001, "default": 3.4, "roll": [2.8, 4.2, 0.05]},
	"width": {"label": "Window width", "blurb": "How wide a window is, so how many to a floor.", "type": "length",
		"min": 0.001, "default": 1.5, "roll": [1.0, 2.4, 0.05]},
	"warm": {"label": "Warm windows", "blurb": "How many lit windows are warm, lamp-lit, and how many cool, screen-lit.",
		"type": "fraction", "default": 0.6, "roll": [0.3, 0.9, 0.01]},
	"window_glow": {"label": "Window glow", "blurb": "How brightly a lit window shines.", "type": "number", "min": 0.0,
		"max": 8.0,
		"default": 1.3, "roll": [0.8, 2.0, 0.1]},
	"beams": {"label": "Beams", "blurb": "How many beams of light run down its streets at once: 0 none.", "type": "whole",
		"min": 0,
		"max": 160, "default": 24, "roll": [10, 48, 1]},
	"speed": {"label": "Beam speed",
		"blurb": "How fast a beam runs down its street; each a little faster or slower.",
		"type": "speed", "default": 30.0, "roll": [15.0, 50.0, 0.5]},
	"length": {"label": "Beam length", "blurb": "How long a beam's streak is.", "type": "length", "min": 0.001,
		 "default": 12.0, "roll": [6.0, 20.0, 0.5]},
	"beam_glow": {"label": "Beam glow", "blurb": "How brightly a beam shines.", "type": "number", "min": 0.0, "max": 12.0,
		"default": 4.0, "roll": [2.5, 6.0, 0.1]},
	"color": {"label": "Beam color", "blurb": "The beams' color; unset, each its own neon by its number.", "type": "color",
		"default": ""},
}
## What the sky over a city can be told ([SkyPart], [SkyField]): which it is, the episode's own where none is chosen, and each of
## what it gives so many times as much.
const SKYBOX_FIELDS := {
	"sky": {"label": "Which", "blurb": "The sky it is: the episode's own, or another in its place.", "type": "choice",
		"options": ["episode"], "labels": {"episode": "The episode's own"}, "default": "episode"},
	"brightness": {"label": "Light", "blurb": "How strong its light is, times its own.", "type": "times", "min": 0.0,
		"max": 3.0, "default": 1.0},
	"haze": {"label": "Haze", "blurb": "How soon the land is lost in its haze, times its own: 0.5 one sees twice as far.",
		"type": "times", "min": 0.1, "default": 1.0},
	"clouds": {"label": "Clouds", "blurb": "How much of it its high clouds cover, times its own.", "type": "times", "min": 0.0,
		"max": 3.0, "default": 1.0},
	"bloom": {"label": "Bloom", "blurb": "How much what shines under it bleeds into what is round it, times its own.",
		"type": "times", "min": 0.0, "default": 1.0},
	"aurora": {"label": "Aurora", "blurb": "Slow curtains of light hung high in it, a brighter shade of its color overhead, added to its own: 0.4 a faint drape, 1 a full display.",
		"type": "fraction", "default": 0.0},
	"turn": {"label": "Turned (°)", "blurb": "How far round the city its sun is turned from where it stands.", "type": "angle",
		"default": 0.0},
}
## What billowing clouds can be told ([CumulusPart], [Cumulus]): how many, how high their bases stand, how wide each is and how
## high it heaps, how clear the middle stays, how fast they drift, their color, how solid they are and how much they billow, how
## much the city's lights color their bellies, and whether they shadow it.
const CUMULUS_FIELDS := {
	"shape": {"label": "Kind",
		"blurb": "What kind of cloud they are (data/billows/): how they heap, how they are strewn, how they look.",
		"type": "choice", "options": ["cumulus"], "default": "cumulus"},
	"count": {"label": "Clouds", "blurb": "How many clouds there are.", "type": "whole", "min": 1, "max": 16, "default": 12,
		"roll": [10, 14]},
	"height": {"label": "Height", "blurb": "How high over the ground their flat bases stand.", "type": "length",
		"min": 0.001, "default": 450.0, "roll": [400.0, 550.0, 10.0]},
	"size": {"label": "Size", "blurb": "About how wide a cloud is.", "type": "length", "min": 0.001,
		"default": 450.0, "roll": [380.0, 550.0, 10.0]},
	"heap": {"label": "Heaped", "blurb": "How high a cloud heaps over its base, a share of its width.", "type": "fraction",
		"default": 0.5, "roll": [0.4, 0.65]},
	"clear": {"label": "Clear middle", "blurb": "How far round the middle of the city the sky stays clear, a share of its width, so the camera circling above sees the middle past them: 0 clouds anywhere.",
		"type": "fraction", "default": 0.14, "roll": [0.1, 0.18]},
	"drift": {"label": "Drift", "blurb": "How fast they drift.", "type": "speed",
		"default": 8.0, "roll": [4.0, 12.0, 0.5]},
	"color": {"label": "Color", "blurb": "Their own color, under the moon's light.", "type": "color", "default": "#d4dbea"},
	"density": {"label": "Solid", "blurb": "How solid they are: 0 a veil, 1 a wall.", "type": "fraction", "default": 0.85,
		"roll": [0.75, 0.95]},
	"billow": {"label": "Billows", "blurb": "How much their surfaces heap into rounded billows.", "type": "fraction",
		"default": 0.35, "roll": [0.25, 0.45]},
	"underlight": {"label": "Lit from below", "blurb": "How much the city's lights color their bellies.", "type": "fraction",
		"default": 0.6, "roll": [0.4, 0.8]},
	"shadows": {"label": "Shadows", "blurb": "Whether they shadow the city in the moon's light.", "type": "toggle",
		"default": true},
	"shade": {"label": "Shade", "blurb": "How dark the city is under a cloud, its moonlight and skylight alike; what glows there stays lit. 0: no shade but the moon's shadow.",
		"type": "fraction", "default": 0.5, "roll": [0.4, 0.6]},
	"falls": {"label": "Rain or snow",
		"blurb": "How many of the clouds have a patch of rain or snow falling under them, a share: 0 none, 0.15 a few.",
		"type": "fraction", "default": 0.0},
	"cold": {"label": "Cold",
		"blurb": "Where what falls is snow: 0 nowhere, 0.5 over land as high as its own snow lies, 1 everywhere; rain elsewhere.",
		"type": "fraction", "default": 0.5},
}
## What rain or snow at every distance can be told ([FallingPart], [Falling]), its lengths true meters.
const FALLING_FIELDS := {
	"what": {"label": "What falls",
		"blurb": "Rain or snow, or under water bubbles rising, or threads: curled strings of slime hanging in dirty water.",
		"type": "choice", "options": ["rain", "snow", "bubbles", "threads"],
		"labels": {"rain": "Rain", "snow": "Snow", "bubbles": "Bubbles", "threads": "Threads"},
		"default": "rain"},
	"amount": {"label": "How hard", "blurb": "How hard it comes down: 0.1 a few drops, 1 a downpour.", "type": "fraction",
		"default": 0.5,
		"roll": [0.35, 0.7, 0.05]},
	"near": {"label": "Close by", "blurb": "How much of it is drops close to the eye, across the whole picture.",
		"type": "fraction",
		"default": 0.5},
	"middle": {"label": "Over the streets", "blurb": "How much of it fills the air over what is near.", "type": "fraction",
		"default": 0.6},
	"far": {"label": "Far off", "blurb": "How much it closes in with distance, as curtains that hide what is behind them.",
		"type": "fraction",
		"default": 0.55},
	"scale": {"label": "Scale", "blurb": "How large its drops are, times true ones: 3 great wet flakes.", "type": "times",
		"min": 0.2,
		"max": 8.0, "default": 1.0},
	"speed": {"label": "Speed", "blurb": "How fast it falls, times rain's or snow's own.", "type": "times", "min": 0.05,
		"default": 1.0},
	"patches": {"label": "Patches", "blurb": "How patchy its curtains are: 0 everywhere alike, 1 a few far apart.",
		"type": "fraction",
		"default": 0.45, "roll": [0.3, 0.6, 0.05]},
	"patch": {"label": "Patch size", "blurb": "How wide a curtain is.", "type": "number", "min": 20.0, "max": 8000.0,
		"step": 10.0,
		"length": "m", "default": 600.0, "roll": [350.0, 900.0, 50.0]},
	"reach": {"label": "Reaches", "blurb": "How far off its last curtain is.", "type": "number", "min": 200.0, "max": 20000.0,
		"step": 50.0,
		"length": "m", "default": 2500.0},
	"strays": {"label": "Strays", "blurb": "How much each wanders from the others on its way down.", "type": "fraction",
		"default": 0.5},
}
## What a sky of cloud can be told ([CloudscapePart], [Cloudscape]): which kind, and how that kind's own size, height and cover
## are changed.
const CLOUDSCAPE_FIELDS := {
	"shape": {"label": "Kind", "blurb": "What kind of sky it is (data/cloudscapes/): how its clouds stand, pile and billow.",
		"type": "choice", "options": ["towers"], "default": "towers"},
	"scale": {"label": "Scale",
		"blurb": "How large its clouds are, times that kind's own size in life: 0.2 small puffs, 3 clouds that fill the sky.",
		"type": "times", "min": 0.05, "max": 12.0, "default": 1.0, "roll": [0.8, 1.3]},
	"cover": {"label": "Cover", "blurb": "How much of the sky they cover, times its kind's own.", "type": "times", "min": 0.0,
		"max": 3.0, "default": 1.0, "roll": [0.85, 1.15]},
	"height": {"label": "Height", "blurb": "How high their bases are, times its kind's own.", "type": "times", "min": 0.05,
		"max": 8.0, "default": 1.0, "roll": [0.9, 1.15]},
	"density": {"label": "Solid", "blurb": "How solid they are, times cloud's own: 0.2 a veil.", "type": "times", "min": 0.02,
		"default": 1.0},
	"billow": {"label": "Billows", "blurb": "How much they heap into rounded billows, times its kind's own.", "type": "times",
		"min": 0.0, "max": 2.5, "default": 1.0, "roll": [0.9, 1.15]},
	"bright": {"label": "Bright", "blurb": "How bright the light on them is, times the sky's own.", "type": "times", "min": 0.0,
		"max": 3.0, "default": 1.0},
	"drift": {"label": "Drift", "blurb": "How fast they go of themselves, over what the wind carries them.", "type": "speed",
		"default": 12.0, "roll": [6.0, 20.0, 1.0]},
	"turn": {"label": "Direction (°)", "blurb": "Which way they go, and which way rows and veils are drawn out.", "type": "angle",
		"default": 0.0, "roll": [-180.0, 180.0, 5.0]},
}
## What fireworks can be told ([FireworksPart], [Fireworks]): which show of them (data/fireworks/), how often a shell or two goes
## up and how often a volley of many, how many in a volley, the band they burst in, how wide a burst opens and how bright, the
## colors they draw from (a palette of the show's) and whether a burst lights the city beneath it. The shows and palettes offered
## are those in data ([method Fireworks.offered]).
const FIREWORK_FIELDS := {
	"show": {"label": "Show", "blurb": "Which fireworks are sent up: their shells, how their launches and volleys are timed and the colors they draw from.",
		"type": "choice", "default": "festive"},
	"often": {"label": "How often", "blurb": "About how many seconds from one launch of a shell or two to the next.",
		"type": "seconds", "min": 2.0, "max": 120.0, "default": 11.0, "roll": [8.0, 15.0, 0.5]},
	"pairs": {"label": "Two at once", "blurb": "How many launches send up two shells a moment apart, not one.",
		"type": "fraction", "default": 0.3, "roll": [0.2, 0.45, 0.01]},
	"volley_often": {"label": "Volleys", "blurb": "About how many seconds from one volley of many shells to the next.",
		"type": "seconds", "min": 15.0, "max": 600.0, "default": 80.0, "roll": [65.0, 100.0, 1.0]},
	"volley": {"label": "In a volley", "blurb": "How many shells go up in a volley, over a few seconds, the last few together.",
		"type": "whole", "min": 2, "max": 30, "default": 14, "roll": [10, 18]},
	"low": {"label": "Lowest burst", "blurb": "How high over the ground the lowest burst is, never down among what stands.",
		"type": "length", "min": 0.001, "default": 110.0, "roll": [90.0, 130.0, 1.0]},
	"high": {"label": "Highest burst", "blurb": "How high over the ground the highest burst is, never up in the clouds.",
		"type": "length", "min": 0.001, "default": 220.0, "roll": [190.0, 260.0, 1.0]},
	"size": {"label": "Size", "blurb": "How wide a burst opens, across; each a little wider or narrower.",
		"type": "length", "min": 0.001, "default": 100.0, "roll": [80.0, 130.0, 0.5]},
	"glow": {"label": "Brightness", "blurb": "How brightly they burn.", "type": "number", "min": 0.0, "max": 8.0,
		"default": 1.8, "roll": [1.5, 2.2, 0.05]},
	"palette": {"label": "Colors", "blurb": "The colors the shells draw from, as the show has them; willows are always gold.",
		"type": "choice", "default": "festive", "roll": ["festive", "festive", "neon", "gold", "warm"]},
	"lights_city": {"label": "Lights the city",
		"blurb": "Whether a burst lights the city beneath it, a flash fading with its stars.",
		"type": "toggle", "default": true},
}
const BEAM_FIELDS := {
	"count": {"label": "Beams", "blurb": "How many beams there are.", "type": "whole", "min": 1, "max": 24, "default": 8,
		"roll": [5, 14]},
	"width": {"label": "Width", "blurb": "How wide each beam is at its lens, from a laser's to a floodlight's.",
		"type": "fraction",
		"default": 0.3, "roll": [0.15, 0.5]},
	"spread": {"label": "Spread", "blurb": "How much each beam opens as it goes (degrees): 0 a column, more a cone.",
		"type": "number",
		"min": 0.0, "max": 15.0, "default": 4.0, "roll": [1.5, 7.0, 0.5]},
	"palette": {"label": "Colors", "blurb": "The colors the beams draw from.", "type": "choice",
		"options": ["club", "rainbow", "warm", "cool", "ice", "one"], "default": "club",
			"roll": ["club", "rainbow", "warm", "cool"]},
	"color": {"label": "Color", "blurb": "One color for every beam; unset, the palette's.", "type": "color", "default": ""},
	"moving": {"label": "Moving", "blurb": "How many of the beams sweep: 0 all hold still, 1 all move.", "type": "fraction",
		"default": 0.6, "roll": [0.35, 0.85, 0.05]},
	"sweep": {"label": "Sweep", "blurb": "How far a moving beam swings (degrees).", "type": "number", "min": 0.0, "max": 70.0,
		"default": 28.0, "roll": [14.0, 45.0, 1.0]},
	"speed": {"label": "Speed", "blurb": "How fast the moving beams swing: a slow sway to a quick sweep.", "type": "fraction",
		"default": 0.35, "roll": [0.2, 0.6, 0.05]},
	"hold": {"label": "Hold", "blurb": "How long a beam keeps a color before it changes (seconds).", "type": "number", "min": 0.2,
		"max": 20.0, "default": 2.5, "roll": [1.2, 5.0, 0.1]},
	"variety": {"label": "Variety", "blurb": "How much the beams' holds differ: 0 all change together; 1 some keep theirs four times as long, some change four times as often.",
		"type": "fraction", "default": 0.6, "roll": [0.3, 0.9, 0.05]},
	"blend": {"label": "Blend", "blurb": "How a color gives way to the next: 0 at once, 1 eased over the whole hold.",
		"type": "fraction",
		"default": 0.15, "roll": [0.0, 0.4, 0.05]},
	"strobe": {"label": "Strobe", "blurb": "How many of the beams strobe, in bursts.", "type": "fraction", "default": 0.15,
		"roll": [0.0, 0.3, 0.05]},
	"rate": {"label": "Strobe rate", "blurb": "How many times a second a strobing beam flashes.", "type": "number", "min": 1.0,
		"max": 15.0,
		"default": 5.0, "roll": [3.0, 8.0, 0.5]},
	"strength": {"label": "Strength", "blurb": "How strongly they light the haze, and the patches where they land.",
		"type": "fraction",
		"default": 0.6, "roll": [0.45, 0.8, 0.05]},
	"turn": {"label": "Direction",
		"blurb": "Where round the scene their fixtures hang, turned from where its own light comes from (degrees).",
		"type": "angle", "default": 0.0, "roll": [-40.0, 40.0, 1.0]},
}
## What light shafts can be told: how many beams, how wide (a share of what the scene allows: a pencil's width to a window's,
## [constant LightShafts.WIDTH]), how many narrower shafts inside each, how wide a stretch they land over and where its middle
## is ([method LightShafts.spread_of]), which way they come from and how steeply (turned from the
## scene's own light), how far each beam's way strays from the rest, how strong, how much they differ, how much they shimmer,
## their color.
const SHAFT_FIELDS := {
	"count": {"label": "Beams", "blurb": "How many beams fall.", "type": "whole", "min": 1, "max": 30, "default": 4,
		"roll": [3, 14]},
	"width": {"label": "Width",
		"blurb": "How wide each beam is: 0 a pencil's width, 1 a window's, and on past it to a whole wall of light.",
		"type": "number", "min": 0.0, "max": 12.0, "default": 0.3, "roll": [0.1, 0.55]},
	"inner": {"label": "Inner shafts",
		"blurb": "How many narrower shafts fall inside each beam, twice as bright where they cross it.", "type": "whole",
		"min": 0, "max": 3, "default": 1, "roll": [0, 2]},
	"turn": {"label": "Direction", "blurb": "Which way they come from, turned round from the scene's own light (degrees).",
		"type": "angle",
		"default": 0.0, "roll": [-60.0, 60.0, 1.0]},
	"steep": {"label": "Steepness",
		"blurb": "How steeply they fall, over the scene's own light: below 0 lower, as a sun near setting (degrees).",
		"type": "number", "min": -40.0, "max": 30.0, "default": 0.0, "roll": [-20.0, 12.0, 1.0]},
	"area": {"label": "Area",
		"blurb": "How wide a stretch the beams land over: 1 what the scene works on (a desk's top), more out across the room, less gathered to its middle.",
		"type": "number", "min": 0.1, "max": 12.0, "default": 1.0},
	"x": {"label": "Across",
		"blurb": "Where the middle of the beams lands, left or right of the scene's own (a share of how far they fall).",
		"type": "number", "min": -2.0, "max": 2.0, "default": 0.0},
	"z": {"label": "Depth",
		"blurb": "Where the middle of the beams lands, farther or nearer than the scene's own (a share of how far they fall).",
		"type": "number", "min": -2.0, "max": 2.0, "default": 0.0},
	"spread": {"label": "Spread", "blurb": "How far each beam's way strays from the others' (degrees): 0 all parallel, as through one window; more, as through leaves.",
		"type": "number", "min": 0.0, "max": 25.0, "default": 0.0, "roll": [0.0, 9.0, 0.5]},
	"strength": {"label": "Strength", "blurb": "How strongly they light the haze, and the patches where they land.",
		"type": "fraction",
		"default": 0.5, "roll": [0.3, 0.7, 0.05]},
	"variety": {"label": "Variety", "blurb": "How the beams' widths stray from the Width: 0 all alike; above 0 some much fatter, below 0 some much skinnier; and how much they differ in brightness.",
		"type": "signed", "default": 0.0, "roll": [-0.6, 0.6, 0.05]},
	"flicker": {"label": "Flicker", "blurb": "How much they shimmer, as light through moving leaves does.", "type": "fraction",
		"default": 0.0, "roll": [0.0, 0.3, 0.05]},
	"color": {"label": "Color", "blurb": "Their color; unset, the light's own.", "type": "color", "default": ""},
}
## What drifting motes can be told; a kind's own size (its effect's, else its look's), glow, speed and color are its defaults,
## drawn near them ([method fields_of]).
const MOTE_FIELDS := {
	"count": {"label": "How many", "blurb": "How many of them there are: a few, to a cloud of them.", "type": "whole", "min": 1,
		"max": 600,
		"default": 16, "log": true},
	"size": {"label": "Size", "blurb": "How big each is (mm): 0 too small to see.", "type": "number"},
	"glow": {"label": "Glow", "blurb": "How brightly each glows.", "type": "fraction"},
	"speed": {"label": "Speed", "blurb": "How fast they wander.", "type": "fraction"},
	"color": {"label": "Color", "blurb": "Their color.", "type": "color"},
}
## ...and motes in the air round the camera ([constant Effects.AROUND]), which a wind carries.
const DRAFT_FIELD := {"label": "Draft", "blurb": "How much they ride the room's air: picking up as a gust comes in and a long while slowing after it, rarely still. 0 still air, whatever blows.", "type": "fraction",
	"default": 0.3, "roll": [0.1, 0.5, 0.05]}
## What haze can be told: how thick, how much it rolls, which way and how fast it drifts.
const HAZE_FIELDS := {
	"density": {"label": "Density", "blurb": "How thick the haze is.", "type": "fraction", "default": 0.45,
		"roll": [0.3, 0.6, 0.05]},
	"rolls": {"label": "Rolls", "blurb": "How much it rolls and billows.", "type": "fraction", "default": 0.4,
		"roll": [0.2, 0.6, 0.05]},
	"drift": {"label": "Drift", "blurb": "Which way it drifts, and how fast.", "type": "signed", "default": 0.15,
		"roll": [-0.3, 0.3, 0.05]},
}
## What fog can be told ([method Effects.fog_run], `effect_fog.gdshader`): how thick and how high, how much it lies low (full to
## its top, or thick on the ground and thin above), one sheet or patches, its swirls and the curve that turns them into fog and
## clear air (`activation`, [constant Effects.FOG_SHAPES]), how irregular it all is (`chaos`), the wind that carries it and its
## gusts, a slow sway to and fro along the wind's way and a slower breathing, its own glow and its color.
const FOG_FIELDS := {
	"density": {"label": "Density", "blurb": "How thick it is: a whisper of mist to fog nothing is seen through.",
		"type": "fraction", "default": 0.5, "roll": [0.35, 0.7, 0.05]},
	"height": {"label": "Height", "blurb": "How high it reaches above the ground.", "type": "number", "length": true, "min": 5.0,
		"max": 300.0, "default": 40.0, "roll": [20.0, 90.0, 5.0]},
	"settle": {"label": "Low lying", "blurb": "How it lies: 0 as thick at its top as on the ground, filling all it reaches; 1 thick on the ground and thinning fast above it.",
		"type": "fraction", "default": 0.8, "roll": [0.55, 0.95, 0.05]},
	"patches": {"label": "Patches", "blurb": "0 one even sheet; toward 1 patches of fog with clear air between them.",
		"type": "fraction", "default": 0.3, "roll": [0.0, 0.6, 0.05]},
	"patch": {"label": "Patch size", "blurb": "How big each patch is.", "type": "number", "length": "m", "min": 0.2, "max": 8.0,
		"default": 1.5,
		"roll": [0.8, 3.0, 0.1]},
	"grain": {"label": "Swirls", "blurb": "How big its swirls and billows are.", "type": "number", "length": true, "min": 3.0,
		"max": 200.0,
		"default": 30.0, "roll": [15.0, 60.0, 1.0]},
	"activation": {"label": "Activation", "blurb": "The curve that turns its swirls into fog and clear air: smooth, billows with gaps, thin wisps, sharp-edged clumps, or folds like poured smoke.",
		"type": "choice", "default": "smooth", "roll": ["smooth", "billows", "wisps"]},
	"chaos": {"label": "Chaos", "blurb": "How irregular it all is: 0 even - its sway and gusts regular, its swirls as drawn; 1 wild - swings and gusts of every length, swirls folded into themselves, thick and thin from place to place.",
		"type": "fraction", "default": 0.25, "roll": [0.1, 0.45, 0.05]},
	"rolls": {"label": "Rolls", "blurb": "How much it rolls and turns over as it goes.", "type": "fraction", "default": 0.35,
		"roll": [0.15, 0.6, 0.05]},
	"wind": {"label": "Wind", "blurb": "How fast a wind carries it: 0 still air, 1 a stiff breeze.", "type": "fraction",
		"default": 0.2, "roll": [0.05, 0.35, 0.05]},
	"turn": {"label": "Wind direction", "blurb": "Which way it blows (degrees): 0 left to right as the scene is first seen, 90 toward the viewer, -90 away, 180 right to left.",
		"type": "angle", "default": 0.0, "roll": [-60.0, 60.0, 5.0]},
	"gusts": {"label": "Gusts", "blurb": "How much the wind comes and goes: 0 steady; 1 from a lull to gusts twice as strong.",
		"type": "fraction",
		"default": 0.3, "roll": [0.1, 0.5, 0.05]},
	"stretch": {"label": "Streaks", "blurb": "How far its swirls are drawn out along the wind: 0 round, 1 long streaks.",
		"type": "fraction",
		"default": 0.3, "roll": [0.1, 0.6, 0.05]},
	"sway": {"label": "Sway", "blurb": "How far it swings back and forth along the wind's way, in slow waves passing through it.",
		"type": "fraction",
		"default": 0.2, "roll": [0.0, 0.4, 0.05]},
	"pace": {"label": "Sway pace", "blurb": "How long one swing takes (seconds); it breathes a little slower.", "type": "number",
		"min": 2.0,
		"max": 60.0, "default": 14.0, "roll": [9.0, 22.0, 0.5]},
	"breathe": {"label": "Breathe", "blurb": "How much it rises and sinks, thinning as it rises and thickening as it sinks.",
		"type": "fraction",
		"default": 0.15, "roll": [0.0, 0.35, 0.05]},
	"glow": {"label": "Glow", "blurb": "Light of its own, so it shows where no light falls on it.", "type": "fraction",
		"default": 0.1, "roll": [0.0, 0.2, 0.05]},
	"color": {"label": "Color", "blurb": "Its color; unset, the light's fog.", "type": "color", "default": ""},
}
## What fog seen from far off lying in a layer can be told ([FogLayers]): the fog's own words, and how far above the ground it
## lies, how far it rides the land, how much it falls as streaks and how much the light beneath it lights it. Each kind's defaults
## and rolls are its own ([constant LAYER_KINDS]).
const LAYER_FIELDS := {
	"density": {"label": "Density", "blurb": "How much it hides of what is under it, looked straight down through.",
		"type": "fraction", "default": 0.6},
	"lift": {"label": "Above the ground", "blurb": "How far above the ground it lies: 0 on it.", "type": "number", "length": "m",
		"min": 0.0,
		"max": 10.0, "default": 0.0},
	"height": {"label": "Depth", "blurb": "How deep it is, from its floor to its top.", "type": "number", "length": true,
		"min": 0.5,
		"max": 400.0, "default": 8.0},
	"settle": {"label": "Low lying",
		"blurb": "How it lies: 0 as thick at its top as at its floor; 1 thick at its floor and thinning fast above it.",
		"type": "fraction", "default": 0.7},
	"follows": {"label": "Follows the land", "blurb": "How far it rides the land: 1 a sheet over hill and hollow alike; 0 a level the hills rise out of, filling the hollows.",
		"type": "fraction", "default": 0.5},
	"patches": {"label": "Patches", "blurb": "0 one even sheet; toward 1 patches with clear air between them.",
		"type": "fraction",
		"default": 0.3},
	"patch": {"label": "Patch size", "blurb": "How big each patch is.", "type": "number", "length": "m", "min": 0.05, "max": 20.0,
		"default": 1.0},
	"grain": {"label": "Swirls", "blurb": "How big its swirls are.", "type": "number", "length": true, "min": 1.0, "max": 300.0,
		"default": 12.0},
	"activation": {"label": "Activation", "blurb": "The curve that turns its swirls into fog and clear air: smooth, billows with gaps, thin wisps, sharp-edged clumps, or folds.",
		"type": "choice", "default": "smooth"},
	"chaos": {"label": "Chaos",
		"blurb": "How irregular it all is: 0 even; 1 wild, its swirls folded into themselves and its gusts of every length.",
		"type": "fraction", "default": 0.25},
	"wind": {"label": "Wind", "blurb": "How fast its wind carries it: 0 still air, 1 a stiff breeze.", "type": "fraction",
		"default": 0.15},
	"turn": {"label": "Wind direction",
		"blurb": "Which way it blows (degrees): 0 left to right as the scene is first seen, 90 toward the viewer.",
		"type": "angle", "default": 0.0},
	"gusts": {"label": "Gusts", "blurb": "How much the wind comes and goes: 0 steady.", "type": "fraction", "default": 0.3},
	"stretch": {"label": "Streaks", "blurb": "How far its swirls are drawn out along the wind: 0 round, 1 long streaks.",
		"type": "fraction", "default": 0.3},
	"fall": {"label": "Falling", "blurb": "How much its swirls are drawn down into falling streaks: 0 none, 1 rain pouring.",
		"type": "fraction", "default": 0.0},
	"lit": {"label": "Lit from below", "blurb": "How much what glows beneath it lights it: 0 none, 1 as it glows.",
		"type": "number", "min": 0.0, "max": 3.0, "default": 0.6},
	"rolls": {"label": "Rolls",
		"blurb": "How much its swirls roll and churn as it drifts: 0 they hold their shapes, 1 a bank turning over and over.",
		"type": "fraction", "default": 0.4},
	"from": {"label": "Begins at", "blurb": "How far from the camera it begins: 0 everywhere; at 3 m what is nearer stands clear and only what is past it is in fog. It goes where the camera goes.",
		"type": "number", "length": "m", "min": 0.0, "max": 60.0, "default": 0.0},
	"reach": {"label": "Reach", "blurb": "How far from the middle of what stands it lies: 0 as far as the land goes.",
		"type": "number", "length": "m", "min": 0.0, "max": 200.0, "default": 0.0},
	"square": {"label": "Square",
		"blurb": "How square the ground it lies over is: 0 round, 1 a square twice its reach across (a top, a slab).",
		"type": "fraction", "default": 0.0},
	"spills": {"label": "Spills",
		"blurb": "How far it pours over the edge of its reach and falls, as a heavy vapor off a cold top: 0 it fades there.",
		"type": "fraction", "default": 0.0},
	"outward": {"label": "Flows out",
		"blurb": "How fast its swirls flow out from its middle, every way at once (patch widths a second): 0, as its wind carries it.",
		"type": "number", "min": 0.0, "max": 2.0, "default": 0.0},
	"most": {"label": "Most hidden", "blurb": "The most of what is behind it it may hide, however far a line of sight runs through it: lower, a camera near it still sees the city through it; 1 it may close to white.",
		"type": "number", "min": 0.2, "max": 1.0, "default": 0.6},
	"glow": {"label": "Glow", "blurb": "Light of its own, so it shows where no light falls on it.", "type": "fraction",
		"default": 0.1},
	"color": {"label": "Color", "blurb": "Its color; unset, the light's fog.", "type": "color", "default": ""},
}
## Each kind of layer's own defaults over [constant LAYER_FIELDS], and the ranges Roll draws each in: `[least, most, step]`, or
## the choices it picks from.
const LAYER_KINDS := {
	"low_fog": {"set": {"density": 0.65, "lift": 0.0, "height": 6.0, "settle": 0.75, "follows": 0.5, "patches": 0.3, "patch": 1.0,
			"grain": 10.0, "activation": "smooth", "wind": 0.15, "stretch": 0.4, "fall": 0.0, "lit": 0.8, "glow": 0.08},
		"rolls": {"density": [0.45, 0.85, 0.05], "height": [3.0, 12.0, 0.5], "settle": [0.55, 0.9, 0.05],
			"follows": [0.2, 0.8, 0.05], "patches": [0.1, 0.5, 0.05], "patch": [0.5, 2.0, 0.1], "grain": [5.0, 20.0, 1.0],
			"activation": ["smooth", "billows", "wisps"], "chaos": [0.1, 0.45, 0.05], "wind": [0.05, 0.3, 0.05],
			"turn": [-60.0, 60.0, 5.0], "gusts": [0.1, 0.5, 0.05], "stretch": [0.2, 0.6, 0.05], "lit": [0.5, 1.4, 0.1],
			"glow": [0.02, 0.15, 0.01]}},
	"clouds": {"set": {"density": 0.55, "lift": 1.3, "height": 30.0, "settle": 0.3, "follows": 0.0, "patches": 0.6, "patch": 1.2,
			"grain": 25.0, "activation": "billows", "wind": 0.2, "stretch": 0.2, "fall": 0.0, "lit": 0.15, "glow": 0.05},
		"rolls": {"density": [0.35, 0.75, 0.05], "lift": [0.9, 1.8, 0.05], "height": [15.0, 50.0, 1.0],
			"settle": [0.1, 0.5, 0.05],
			"patches": [0.45, 0.85, 0.05], "patch": [0.6, 2.0, 0.1], "grain": [12.0, 40.0, 1.0],
			"activation": ["billows", "smooth", "sharp"], "chaos": [0.15, 0.5, 0.05], "wind": [0.1, 0.4, 0.05],
			"turn": [-60.0, 60.0, 5.0], "gusts": [0.1, 0.4, 0.05], "stretch": [0.1, 0.5, 0.05], "lit": [0.0, 0.3, 0.05],
			"glow": [0.0, 0.1, 0.01]}},
	"showers": {"set": {"density": 0.4, "lift": 0.0, "height": 120.0, "settle": 0.2, "follows": 1.0, "patches": 0.7, "patch": 1.0,
			"grain": 6.0, "activation": "wisps", "wind": 0.15, "stretch": 0.0, "fall": 0.8, "lit": 0.3, "glow": 0.02},
		"rolls": {"density": [0.25, 0.6, 0.05], "height": [80.0, 160.0, 5.0], "patches": [0.55, 0.85, 0.05],
			"patch": [0.6, 1.6, 0.1], "grain": [3.0, 10.0, 0.5], "activation": ["wisps", "smooth"], "chaos": [0.1, 0.4, 0.05],
			"wind": [0.05, 0.3, 0.05], "turn": [-60.0, 60.0, 5.0], "gusts": [0.1, 0.4, 0.05], "fall": [0.6, 1.0, 0.05],
			"lit": [0.1, 0.5, 0.05]}},
}
## A fog's color unset ([method fog_albedo]): this pale, tinted this much by the light's fog.
const FOG_PALE := Color(0.82, 0.84, 0.87)
const FOG_TINT := 0.3
## Looks of fog the Dex offers beside the kind as it rolls ([constant FOG_FIELDS]).
const FOG_LOOKS := {
	"ground": {"label": "Ground fog",
		"blurb": "A low layer lying on the ground, thinning fast above it, carried gently on a breeze and swaying slowly.",
		"set": {"density": 0.6, "height": 35.0, "settle": 0.9, "patches": 0.3, "patch": 2.0, "activation": "smooth", "wind": 0.15,
			"gusts": 0.3, "stretch": 0.5, "sway": 0.25, "pace": 16.0, "breathe": 0.3, "chaos": 0.25}},
	"thick": {"label": "Thick fog", "blurb": "Fog filling all the air, as thick high up as on the ground, barely moving.",
		"set": {"density": 0.7, "height": 300.0, "settle": 0.1, "patches": 0.0, "activation": "smooth", "wind": 0.05, "sway": 0.0,
			"breathe": 0.0, "chaos": 0.1}},
	"patchy": {"label": "Patchy mist", "blurb": "Islands of mist with clear air between them, drifting slowly.",
		"set": {"density": 0.55, "height": 80.0, "settle": 0.6, "patches": 0.75, "patch": 1.6, "activation": "billows",
			"wind": 0.12,
			"sway": 0.1, "chaos": 0.35}},
	"rolling": {"label": "Rolling bank",
		"blurb": "A bank rolling in on a gusting wind, billowing and turning over, drawn out in streaks.",
		"set": {"density": 0.65, "height": 120.0, "settle": 0.5, "patches": 0.2, "activation": "billows", "rolls": 0.8,
			"wind": 0.5,
			"gusts": 0.6, "stretch": 0.6, "chaos": 0.5}},
}
## What a placed sound's From and Width say (the sea, a fire, a stream). Their defaults are [constant Soundscape.PLACED]'s and
## [constant Soundscape.TRAVEL]'s, the same numbers (environment_check holds them so).
const HEARD_FROM := "Where it is heard from, round the listener: 270 the left, 90 the right, 0 ahead and 180 behind (both the middle) - the side of the picture it is on."
const HEARD_WIDTH := "How wide it spreads across the ears, each ear hearing its own: 0 a point, 1 the whole view (a shore from end to end)."
## How much later one ear hears a placed sound than the other ([constant Soundscape.LAG_MOST]): never drawn, 0 until set.
const HEARD_LAG := {"label": "Lag",
	"blurb": "How many milliseconds later one ear hears it: above 0 the right ear later, below 0 the left. The ear that hears it first is the side it seems to come from - under 1 the width of a head, 5 to 15 fuller and roomier.",
	"type": "number", "min": -20.0, "max": 20.0, "step": 0.1, "suffix": " ms", "default": 0.0}
## What each sound can be told, by its [Soundscape] part: how loud it is, and what it is like (a choice's options are the part's
## own, [method fields_of]).
const SOUND_FIELDS := {
	"rain": {"strength": {"label": "Strength", "blurb": "How hard it rains.", "type": "fraction", "roll": [0.3, 0.6, 0.05]},
		"on": {"label": "On", "blurb": "What it falls on.", "type": "choice", "roll": ["window", "roof", "leaves"]}},
	"wind": {"through": {"label": "Through", "blurb": "What it blows through.", "type": "choice",
		"roll": ["eaves", "trees", "open"]},
		"strength": {"label": "Strength", "blurb": "How hard it blows: 0.2 a breath, 0.5 a breeze, 1 a strong wind.",
			"type": "fraction", "roll": [0.2, 0.5, 0.05]},
		"gusts": {"label": "Gusts", "blurb": "How gusty it is: 0 a steady wind, 1 every gust far over the breeze.",
			"type": "fraction",
			"roll": [0.3, 0.7, 0.05]},
		"lulls": {"label": "Lulls", "blurb": "How far it dies away between its gusts: 0 a constant wind, 1 falling to nothing before the next gust swells.",
			"type": "fraction", "roll": [0.3, 0.6, 0.05]},
		"draft": {"label": "Draft", "blurb": "How much of it gets in where a flame burns, leaning it and moving its light and its shadows: 0 a wind only heard, 1 the open air.",
			"type": "fraction", "roll": [0.25, 0.6, 0.05]},
		# over a world built small, a city ([Weather]): which way it blows there, and the weather it brings over the show
		"turn": {"label": "Wind direction",
			"blurb": "Which way it blows over a city seen from above (degrees): 0 left to right as the city is first seen, 90 toward the viewer. Its clouds, fog, rain and fireworks' smoke all go this way.",
			"type": "angle", "default": 0.0, "roll": [-180.0, 180.0, 5.0]},
		"change": {"label": "Weather",
			"blurb": "How much the weather over a city changes through the show: 0 one steady wind; more, calm stretches, breezier ones and gusty spells of squalls in turn, a shower passing now and then.",
			"type": "fraction", "default": 0.5, "roll": [0.3, 0.7, 0.05]},
		"showers": {"label": "Showers",
			"blurb": "How much a passing shower thickens the rain over a city, and a dry spell thins it: 0 the rain as it is.",
			"type": "fraction", "default": 0.5, "roll": [0.3, 0.7, 0.05]}},
	"fire": {"size": {"label": "Size", "blurb": "How big the fire is.", "type": "fraction", "roll": [0.3, 0.6, 0.05]},
		"distance": {"label": "Distance", "blurb": "How far off it burns.", "type": "fraction", "roll": [0.3, 0.7, 0.05]},
		"from": {"label": "From", "blurb": HEARD_FROM, "type": "degrees", "default": 315.0},
		"width": {"label": "Width", "blurb": HEARD_WIDTH, "type": "fraction", "default": 0.25, "roll": [0.1, 0.4, 0.05]},
		"lag": HEARD_LAG},
	"insects": {"strength": {"label": "Strength", "blurb": "How loud they are.", "type": "fraction", "roll": [0.25, 0.55, 0.05]},
		"sort": {"label": "Kind", "blurb": "Which insects sing.", "type": "choice", "roll": ["crickets", "cicadas"]},
		"amount": {"label": "How many", "blurb": "A lone cricket to a whole field of them; a few cicadas to a chorus.",
			"type": "fraction",
			"default": 0.25, "roll": [0.1, 0.5, 0.05]},
		"pitch": {"label": "Pitch", "blurb": "How high they sing.", "type": "fraction", "default": 0.5,
			"roll": [0.3, 0.7, 0.05]},
		"pace": {"label": "Pace", "blurb": "How quickly each chirps, or the chorus swells and fades.", "type": "fraction",
			"default": 0.5, "roll": [0.3, 0.7, 0.05]},
		"rests": {"label": "Rests",
			"blurb": "How much of the time each falls quiet: 0 they sing all the way through, 1 each stops after every song.",
			"type": "fraction", "default": 0.0}},
	"stream": {"size": {"label": "Size", "blurb": "How much water runs.", "type": "fraction", "roll": [0.25, 0.5, 0.05]},
		"distance": {"label": "Distance", "blurb": "How far off it runs.", "type": "fraction", "roll": [0.4, 0.8, 0.05]},
		"from": {"label": "From", "blurb": HEARD_FROM, "type": "degrees", "default": 90.0},
		"width": {"label": "Width", "blurb": HEARD_WIDTH, "type": "fraction", "default": 0.4, "roll": [0.25, 0.6, 0.05]},
		"lag": HEARD_LAG},
	"static": {"size": {"label": "Size", "blurb": "How loud the set crackles.", "type": "fraction", "roll": [0.2, 0.5, 0.05]},
		"distance": {"label": "Distance", "blurb": "How far off it is.", "type": "fraction", "roll": [0.3, 0.8, 0.05]},
		"from": {"label": "From", "blurb": HEARD_FROM, "type": "degrees", "default": 60.0},
		"width": {"label": "Width", "blurb": HEARD_WIDTH, "type": "fraction", "default": 0.15, "roll": [0.05, 0.3, 0.05]},
		"lag": HEARD_LAG},
	"hum": {"size": {"label": "Size", "blurb": "How much of a city is humming.", "type": "fraction", "roll": [0.3, 0.6, 0.05]},
		"distance": {"label": "Distance", "blurb": "How far off it is.", "type": "fraction", "roll": [0.6, 0.95, 0.05]},
		"from": {"label": "From", "blurb": HEARD_FROM, "type": "degrees", "default": 0.0},
		"width": {"label": "Width", "blurb": HEARD_WIDTH, "type": "fraction", "default": 1.0, "roll": [0.7, 1.0, 0.05]},
		"lag": HEARD_LAG},
	"drone": {"size": {"label": "Strength", "blurb": "How hard it hits.", "type": "fraction", "default": 0.6,
			"roll": [0.4, 0.8, 0.05]},
		"pitch": {"label": "Pitch", "blurb": "Its root (Hz): 30 felt more than heard, 60 a low organ note.", "type": "number",
			"min": 25.0, "max": 110.0, "step": 1.0, "suffix": " Hz", "default": 42.0, "roll": [32.0, 55.0, 1.0]},
		"beat": {"label": "Beat",
			"blurb": "How far apart the two ears' tones are (Hz), the slow throb heard inside the head on headphones: 0 none, 2-4 slow, 8-12 quick.",
			"type": "number", "min": 0.0, "max": 16.0, "step": 0.1, "suffix": " Hz", "default": 4.0, "roll": [2.0, 7.0, 0.1]},
		"swell": {"label": "Swell", "blurb": "How long one swell takes, from its height through its ebb and back.",
			"type": "number",
			"min": 2.0, "max": 120.0, "step": 0.5, "suffix": " s", "default": 14.0, "roll": [8.0, 24.0, 0.5]},
		"ebb": {"label": "Ebb", "blurb": "How far it falls away between its swells: 0 steady, 1 to almost nothing.",
			"type": "fraction", "default": 0.6, "roll": [0.4, 0.8, 0.05]},
		"circle": {"label": "Circle",
			"blurb": "How long it takes to go once round the head, its pace speeding and slowing unevenly; 0 holds it still in the middle.",
			"type": "number", "min": 0.0, "max": 120.0, "step": 0.5, "suffix": " s", "default": 12.0, "roll": [6.0, 20.0, 0.5]},
		"orbit": {"label": "Orbit",
			"blurb": "How far it swings as it circles: 0 in the middle, 1 wholly into each ear, duller behind.",
			"type": "fraction", "default": 0.7, "roll": [0.5, 0.9, 0.05]},
		"steps": {"label": "Steps",
			"blurb": "How often it moves to another note - the fifth, the fourth, a third, the octave below, home to its root: a slow glide, then a hold, each its own length; 0 never, 1 a hold of a few seconds.",
			"type": "fraction", "default": 0.6, "roll": [0.2, 0.6, 0.05]}},
	"throng": {"sort": {"label": "Of", "blurb": "What there are so many of.", "type": "choice", "roll": ["winds", "leaves"]},
		"many": {"label": "How many",
			"blurb": "How many of them there are: 5 are told apart, 500 run together into one great breath.",
			"type": "number", "min": 2.0, "max": 1000.0, "step": 1.0, "default": 200.0},
		"size": {"label": "Size", "blurb": "How hard they blow or fall.", "type": "fraction", "roll": [0.35, 0.65, 0.05]},
		"distance": {"label": "Distance",
			"blurb": "How far off they are on the whole: the near ones nearer, the far ones farther.",
			"type": "fraction", "roll": [0.35, 0.8, 0.05]},
		"from": {"label": "From", "blurb": HEARD_FROM, "type": "degrees", "default": 0.0},
		"width": {"label": "Width", "blurb": HEARD_WIDTH, "type": "fraction", "default": 1.0, "roll": [0.7, 1.0, 0.05]},
		"lag": HEARD_LAG},
	"drips": {"size": {"label": "Size", "blurb": "How many places drip, and how big the drops are.", "type": "fraction",
			"roll": [0.2, 0.7, 0.05]},
		"often": {"label": "Often", "blurb": "How quickly each place drips.", "type": "fraction", "roll": [0.2, 0.7, 0.05]},
		"distance": {"label": "Distance", "blurb": "How far off it is.", "type": "fraction", "roll": [0.2, 0.7, 0.05]},
		"from": {"label": "From", "blurb": HEARD_FROM, "type": "degrees", "default": 120.0},
		"width": {"label": "Width", "blurb": HEARD_WIDTH, "type": "fraction", "default": 0.6, "roll": [0.3, 1.0, 0.05]}},
	"creaks": {"size": {"label": "Size", "blurb": "From a small thing's squeak to a great one's long low groan.",
		"type": "fraction",
			"roll": [0.2, 0.9, 0.05]},
		"often": {"label": "Often", "blurb": "How often it gives.", "type": "fraction", "roll": [0.2, 0.6, 0.05]},
		"distance": {"label": "Distance", "blurb": "How far off it is.", "type": "fraction", "roll": [0.2, 0.7, 0.05]},
		"from": {"label": "From", "blurb": HEARD_FROM, "type": "degrees", "default": 250.0},
		"width": {"label": "Width", "blurb": HEARD_WIDTH, "type": "fraction", "default": 0.5, "roll": [0.2, 0.9, 0.05]}},
	"works": {"size": {"label": "Size", "blurb": "From a few of them to a whole hall.", "type": "fraction",
		"roll": [0.2, 0.9, 0.05]},
		"beat": {"label": "Beat", "blurb": "How long the beat they all keep is (s).", "type": "number", "min": 0.25, "max": 16.0,
			"step": 0.25,
			"default": 2.0, "roll": [1.0, 4.0, 0.5]},
		"distance": {"label": "Distance", "blurb": "How far off they are.", "type": "fraction", "roll": [0.2, 0.7, 0.05]},
		"from": {"label": "From", "blurb": HEARD_FROM, "type": "degrees", "default": 0.0},
		"width": {"label": "Width", "blurb": HEARD_WIDTH, "type": "fraction", "default": 0.8, "roll": [0.4, 1.0, 0.05]}},
	"morse": {"says": {"label": "Says", "blurb": "The words it sends, translated as they are typed.", "type": "text",
		"line": true,
			"default": "CQ CQ"},
		"speed": {"label": "Speed", "blurb": "How fast it is sent (words a minute): 5 a beginner, 20 a good hand.",
			"type": "number",
			"min": 3.0, "max": 40.0, "step": 1.0, "suffix": " wpm", "default": 12.0, "roll": [9.0, 18.0, 1.0]},
		"pitch": {"label": "Pitch", "blurb": "How high it beeps (Hz).", "type": "number", "min": 150.0, "max": 1500.0,
			"step": 10.0,
			"suffix": " Hz", "default": 560.0, "roll": [420.0, 760.0, 10.0]},
		"rest": {"label": "Rest", "blurb": "How long it is quiet before it is sent again (seconds).", "type": "number",
			"min": 0.0,
			"max": 300.0, "step": 0.5, "suffix": " s", "default": 5.0, "roll": [2.0, 12.0, 0.5]},
		"size": {"label": "Strength", "blurb": "How strong the signal is.", "type": "fraction", "default": 0.5},
		"distance": {"label": "Distance", "blurb": "How far off it is.", "type": "fraction", "roll": [0.5, 0.95, 0.05]},
		"from": {"label": "From", "blurb": HEARD_FROM, "type": "degrees", "default": 300.0}},
	"bells": {"size": {"label": "Size",
		"blurb": "From a handbell to the great bell of a cathedral: lower, and longer dying away.",
		"type": "fraction", "roll": [0.4, 0.95, 0.05]},
		"distance": {"label": "Distance", "blurb": "How far off it hangs.", "type": "fraction", "roll": [0.5, 0.9, 0.05]},
		"from": {"label": "From", "blurb": HEARD_FROM, "type": "degrees", "default": 300.0},
		"first": {"label": "First at", "blurb": "How many seconds into the show it first rings.", "type": "number", "min": 0.0,
			"max": 600.0,
			"default": 8.0, "roll": [4.0, 30.0, 1.0]},
		"gap": {"label": "Between strokes", "blurb": "How long from one stroke to the next (seconds).", "type": "number",
			"min": 0.4,
			"max": 12.0, "default": 2.6, "roll": [1.2, 3.6, 0.1]},
		"uneven": {"label": "Uneven", "blurb": "How unevenly it is rung: a clock's strokes to a rope pulled by hand.",
			"type": "fraction",
			"default": 0.25, "roll": [0.0, 0.6, 0.05]},
		"clang": {"label": "Clang", "blurb": "How much of the strike is heard over the hum.", "type": "fraction", "default": 0.5,
			"roll": [0.2, 0.8, 0.05]}},
	"water": {"size": {"label": "Size", "blurb": "How big the waves are.", "type": "fraction", "roll": [0.25, 0.5, 0.05]},
		"distance": {"label": "Distance", "blurb": "How far off the water is.", "type": "fraction", "roll": [0.4, 0.8, 0.05]},
		"sort": {"label": "Kind", "blurb": "What the water is.", "type": "choice", "roll": ["shore", "dock"]},
		"from": {"label": "From", "blurb": HEARD_FROM, "type": "degrees", "default": 180.0},
		"width": {"label": "Width", "blurb": HEARD_WIDTH, "type": "fraction", "default": 0.7, "roll": [0.5, 0.9, 0.05]},
		"lag": HEARD_LAG,
		"travel": {"label": "Travel",
			"blurb": "How far each wave runs along the shore as it breaks, heard crossing from one side toward the other: 0 every wave in one place (on a shore).",
			"type": "fraction", "default": 0.5, "roll": [0.3, 0.7, 0.05]}},
	"creatures": {"size": {"label": "Size", "blurb": "From small, quick and high to large, slow and deep.", "type": "fraction",
		"default": 0.3, "roll": [0.1, 0.7, 0.05]},
		"breath": {"label": "Breath", "blurb": "From a clear voice to a breathy one.", "type": "fraction", "default": 0.4,
			"roll": [0.2, 0.7, 0.05]},
		"count": {"label": "How many", "blurb": "How many of them there are, each a voice of its own.", "type": "whole", "min": 1,
			"max": Soundscape.MAX_BODIES, "default": 1, "roll": [1, 3]},
		"rate": {"label": "Calls", "blurb": "About how many calls a minute when lively, fewer when drowsy.", "type": "number",
			"min": 0.2,
			"max": 40.0, "default": 6.0, "roll": [2.0, 10.0, 0.2]},
		"side": {"label": "Side", "blurb": "Where they are: the far left to the far right.", "type": "signed", "default": 0.0,
			"roll": [-0.7, 0.7, 0.05]},
		"near": {"label": "Near", "blurb": "How close: far off, quieter and duller, to close by.", "type": "fraction",
			"default": 0.5, "roll": [0.3, 0.7, 0.05]}},
	"ride": {},
}
## ONE DIAL SAYS HOW LOUD A SOUND IS, its Level ([constant VOLUME_FIELD]): a kind whose part has a loudness word of its own
## (`level`, 0-1; the kind -> how its loudness follows it, a power) keeps that word as its host wrote it ([constant OWN]), and an
## element once told one as a property is told the Level it came to ([method element]).
const OWN_LEVEL := {"wind": 0.6, "ride": 1.0}
## How loud a sound is over how it is made (dB), every sound's: never drawn, 0 until set ([constant Soundscape.VOLUME]).
const VOLUME_FIELD := {"label": "Level",
	"blurb": "How loud it is, over how it is made (dB): 0 as it is, below quieter, above louder.",
	"type": "number", "min": -30.0, "max": 30.0, "default": 0.0}
## When a sound is heard, every sound's: never drawn, the whole show until set ([constant Soundscape.SPAN_MOST]).
const STARTS_FIELD := {"label": "Begins at", "blurb": "How many seconds into the show it comes in: 0 from the top.",
	"type": "number", "min": 0.0, "max": 600.0, "step": 0.5, "suffix": " s", "default": 0.0}
const LASTS_FIELD := {"label": "Lasts",
	"blurb": "How many seconds it is heard for, from when it comes in: 0 the rest of the show.",
	"type": "number", "min": 0.0, "max": 600.0, "step": 0.5, "suffix": " s", "default": 0.0}
## How dark or bright a sound is over how it is made, every sound's: every filter, ring and resonance of it moved down or up
## together ([constant Soundscape.TONE_OCTAVES] at either end); never drawn, 0 until set.
const TONE_FIELD := {"label": "Tone",
	"blurb": "How dark or bright it is, over how it is made: below 0 duller and deeper, above 0 brighter and thinner.",
	"type": "signed", "default": 0.0}
## What a sound's own words beside its properties say ([constant OWN]), as its designer is told them ([EnvironmentSoundDesign]).
const HEARD_WORDS := {
	"from": {"label": "From", "blurb": "Where it is heard from: front, right, back left and the like, or degrees (0 ahead, 90 the right, 270 the left). Left out, the wind leans with the wind itself."},
	"strength": {"label": "Its own wind", "blurb": "How strong a wind of its own blows, 0 a breath to 1 a gale: heard where nothing else plans the wind, as round a note's own scene."},
	"gusts": {"label": "Gusts", "blurb": "How gusty its own wind is, 0 steady to 1 wild."},
	"every": {"label": "Every", "blurb": "About how many seconds apart its own wind's gusts come, 4 to 600."},
	"name": {"label": "Name", "blurb": "What the creature is called, in a few words."},
	"calls": {"label": "Calls", "blurb": "The sounds the creature makes: a list of its calls, each one of those listed."},
	"awake": {"label": "Awake", "blurb": "How lively it is at the start and at the end, [start, end]: 0 fast asleep (snores and purrs) to 1 wide awake (chirps and squeaks)."},
	"over": {"label": "Over",
		"blurb": "How many seconds it takes to go from how lively it starts to how lively it ends, 30 to 7200."},
}
## The block's keys and what each is when it says nothing.
const KNOBS := {"elements": [], "lights": {}, "heard": {}}
## The most elements a scene has, and the keys of an element that are no property of it.
const MOST := 12
const OWN_KEYS := ["kind", "seed", "name", "off", "own"]
## How strongly a thing throws its light, and how loud it is, over how it is made.
const LIGHT_SHARE := Vector2(0.0, 3.0)
const HEARD_SHARE := Vector2(0.0, 2.0)
## How much a burning thing's light and shadows flicker and stray with its flame, over how it burns (the block's `flicker`, by
## the thing's name; kept only where one is set).
const FLICKER_SHARE := Vector2(0.0, 3.0)
## The Environment's own Level over everything heard round the scene, least and most (dB).
const LEVEL_LEAST := -30.0
const LEVEL_MOST := 12.0
## WHAT STANDS IN A PLACE OF ANY SIZE HAS TRUE LENGTHS (next/true_size.md), in meters, and is drawn in its place's model ([method
## staged]): each kind's, and the least and the most its maker draws there (the model's centimeters). What is true and past the
## most is held to it, what is under the least is as small as can be drawn.
const STAGE := {
	"city_lights": {"floor": [0.1, 20.0], "width": [0.06, 20.0], "speed": [0.0, 200.0], "length": [0.01, 100.0]},
	"cumulus": {"height": [0.0, 300.0], "size": [0.1, 300.0], "drift": [0.0, 10.0]},
	"fireworks": {"low": [0.1, 300.0], "high": [0.1, 300.0], "size": [0.1, 120.0]}}
## An element's picture, on its row and the Dex (pixels); a fog's picture is a room this many centimeters tall, drawn in blocks
## this many pixels square.
const PICTURE := Vector2i(176, 132)
const PICTURE_ROOM := 200.0
const PICTURE_BLOCK := 4


## The block [param raw] made safe: its elements each a kind it knows with a number and the properties its fields allow, a kind
## there may be one of kept once (the first), at most [constant MOST]; a lit or heard thing's share kept by its name, held to its
## range.
static func sanitize(raw: Variant) -> Dictionary:
	var d: Dictionary = raw if raw is Dictionary else {}
	var out := {"elements": [], "lights": _shares(d.get("lights"), LIGHT_SHARE), "heard": _shares(d.get("heard"), HEARD_SHARE)}
	# (whether a format's starting entries were placed in it, [method placed])
	if bool(d.get("placed", false)):
		out["placed"] = true
	# (whether a desk's own light was set out as entries in it, [method DressedTop.lights_of])
	if bool(d.get("rooms", false)):
		out["rooms"] = true
	# (a burning thing's flicker only where one is set: a block never given one is written as it was)
	var flickers := _shares(d.get("flicker"), FLICKER_SHARE)
	if not flickers.is_empty():
		out["flicker"] = flickers
	# (its Level only where it is set: a block never given one is written as it was)
	var lv: Variant = d.get("level")
	if (lv is float or lv is int) and absf(float(lv)) > 0.001:
		out["level"] = clampf(float(lv), LEVEL_LEAST, LEVEL_MOST)
	var seen := {}
	for e: Variant in ((d["elements"] as Array) if d.get("elements") is Array else []):
		var el := element(e)
		if el.is_empty() or (out["elements"] as Array).size() >= MOST:
			continue
		var kind := String(el["kind"])
		if bool((KINDS[kind] as Dictionary)["one"]) and seen.has(kind):
			continue
		seen[kind] = true
		(out["elements"] as Array).append(el)
	return out


## One element made safe from [param raw]: `{kind, seed}`, its `name` and `off` where it has them, and what it sets of its kind's
## fields ([method Roll.clean]); {} for a kind it does not know. An element with no number is given its kind's own.
static func element(raw: Variant) -> Dictionary:
	if not (raw is Dictionary):
		return {}
	var d: Dictionary = raw
	var kind := String(d.get("kind", "")).strip_edges().to_lower() if d.get("kind") is String else ""
	if not KINDS.has(kind):
		return {}
	var seed := int(d["seed"]) if typeof(d.get("seed")) in [TYPE_INT, TYPE_FLOAT] else absi(hash(kind)) % 1000000
	var out := {"kind": kind, "seed": seed}
	var name := Props._text(d.get("name", ""), 60)
	if not name.is_empty():
		out["name"] = name
	if d.get("off") == true:
		out["off"] = true
	# where a sea, a fire or a stream is heard from, once one of its host's words, is its property
	var fields := fields_of(kind)
	if d.get("own") is Dictionary and fields.has("from") and (d["own"] as Dictionary).has("from") and not d.has("from"):
		d = d.duplicate()
		d["from"] = Lights._from((d["own"] as Dictionary)["from"], float((fields["from"] as Dictionary)["default"]), "",
			PackedStringArray())
	if d.get("own") is Dictionary:
		out["own"] = _own(kind, d["own"])
	# a sound once told a level of its own beside its Level is told the Level it came to
	if OWN_LEVEL.has(kind) and typeof(d.get("level")) in [TYPE_INT, TYPE_FLOAT]:
		var base := float(((KINDS[kind] as Dictionary)["spec"] as Dictionary)["level"])
		var more := 20.0 * float(OWN_LEVEL[kind]) * log(clampf(float(d["level"]), 0.03, 1.0) / base) / log(10.0)
		d = d.duplicate()
		d["volume"] = snappedf((float(d["volume"]) if typeof(d.get("volume")) in [TYPE_INT, TYPE_FLOAT] else 0.0) + more, 0.1)
		d.erase("level")
	# drifting motes once told an amount (a share of their kind's count, or their host's) are told the count it came to
	if fields.has("count") and not d.has("count") and typeof(d.get("amount")) in [TYPE_INT, TYPE_FLOAT]:
		var own: Dictionary = out.get("own", {})
		var was := float(own["count"]) if typeof(own.get("count")) in [TYPE_INT, TYPE_FLOAT] \
			else float((fields["count"] as Dictionary)["default"])
		d = d.duplicate()
		d["count"] = maxi(1, roundi(was * float(d["amount"])))
	out.merge(Roll.clean(fields, d))
	return out


## What of [param raw] a [param kind] keeps as its host's own words ([constant OWN]): plain numbers, words, flags and short lists
## of them, each bounded; its host makes them safe as it reads them.
static func _own(kind: String, raw: Dictionary) -> Dictionary:
	var out := {}
	for k: Variant in own_keys(kind):
		var v: Variant = raw.get(k)
		match typeof(v):
			TYPE_INT, TYPE_FLOAT, TYPE_BOOL:
				out[k] = v
			TYPE_STRING:
				out[k] = String(v).left(OWN_TEXT)
			TYPE_ARRAY:
				var list: Array = []
				for x: Variant in (v as Array).slice(0, OWN_LIST):
					if typeof(x) in [TYPE_INT, TYPE_FLOAT, TYPE_BOOL]:
						list.append(x)
					elif x is String:
						list.append(String(x).left(OWN_TEXT))
				out[k] = list
	return out


## The keys of a host's own words a kind keeps ([constant OWN]): motes of any look keep the motes' own.
static func own_keys(kind: String) -> Array:
	if OWN.has(kind):
		return OWN[kind]
	var fx: Dictionary = (KINDS.get(kind, {}) as Dictionary).get("effect", {})
	return OWN["motes"] if String(fx.get("kind", "")) == "motes" else []


## What element [param el] sets of its fields: the element without its kind, number, name and whether it is set aside.
static func set_of(el: Dictionary) -> Dictionary:
	var out := el.duplicate(true)
	for k: Variant in OWN_KEYS:
		out.erase(k)
	return out


## The fields a kind [param kind] can be told ([Roll]'s rows): a light's, shafts', haze's, fog's, motes' (their own size, glow,
## speed and color its defaults), or a sound's (its part's own choices). A shaft's or a fog's color unset is [param color] (""
## where it follows the scene's).
static func fields_of(kind: String, color := "") -> Dictionary:
	var row: Dictionary = KINDS.get(kind, {})
	if kind == "light":
		var out := LIGHT_FIELDS.duplicate(true)
		var labels := {"own": "The scene's own"}
		for k: Variant in LIGHTS:
			labels[k] = Registry.label(LIGHTS, k)
		(out["preset"] as Dictionary)["labels"] = labels
		return out
	if kind == "sky":
		return SKY_FIELDS.duplicate(true)
	if kind == "sun":
		return SUN_FIELDS.duplicate(true)
	if kind == "room_lamp":
		return ROOM_LAMP_FIELDS.duplicate(true)
	if kind == "city_lights":
		return CITY_LIGHT_FIELDS.duplicate(true)
	if kind == "skybox":
		var out := SKYBOX_FIELDS.duplicate(true)
		var skies := SkyField.files()
		var which: Dictionary = out["sky"]
		for k: Variant in skies:
			(which["options"] as Array).append(k)
			(which["labels"] as Dictionary)[k] = skies[k]
		return out
	if kind == "cumulus":
		var out := CUMULUS_FIELDS.duplicate(true)
		var kinds := Array(Data.keys("billows"))
		var labels := {}
		for k: Variant in kinds:
			labels[k] = String(Data.read("billows", String(k)).get("label", k))
		(out["shape"] as Dictionary)["options"] = kinds
		(out["shape"] as Dictionary)["labels"] = labels
		return out
	if kind == "falling":
		return FALLING_FIELDS.duplicate(true)
	if kind == SunAir.RAYS:
		return SunAir.RAY_FIELDS.duplicate(true)
	if kind == SunAir.BOW:
		return SunAir.BOW_FIELDS.duplicate(true)
	if kind == "cloudscape":
		var out := CLOUDSCAPE_FIELDS.duplicate(true)
		var kinds := Array(Data.keys("cloudscapes"))
		var labels := {}
		for k: Variant in kinds:
			labels[k] = String(Data.read("cloudscapes", String(k)).get("label", k))
		(out["shape"] as Dictionary)["options"] = kinds
		(out["shape"] as Dictionary)["labels"] = labels
		return out
	if kind == "fireworks":
		return Fireworks.offered(FIREWORK_FIELDS.duplicate(true))
	if kind == "shafts":
		var out := SHAFT_FIELDS.duplicate(true)
		(out["color"] as Dictionary)["default"] = color
		return out
	if kind == "beams":
		var out := BEAM_FIELDS.duplicate(true)
		var labels := {}
		for k: Variant in StageBeams.PALETTES:
			labels[k] = Registry.label(StageBeams.PALETTES, k)
		(out["palette"] as Dictionary)["labels"] = labels
		return out
	if row.has("effect"):
		var fx: Dictionary = row["effect"]
		if String(fx["kind"]) == "layer":
			var out := LAYER_FIELDS.duplicate(true)
			var shape: Dictionary = out["activation"]
			shape["options"] = Effects.FOG_SHAPES.keys()
			var labels := {}
			for k: Variant in Effects.FOG_SHAPES:
				labels[k] = Registry.label(Effects.FOG_SHAPES, k)
			shape["labels"] = labels
			var own: Dictionary = LAYER_KINDS.get(kind, {})
			for k: Variant in own.get("set", {}):
				(out[k] as Dictionary)["default"] = own["set"][k]
			for k: Variant in own.get("rolls", {}):
				(out[k] as Dictionary)["roll"] = own["rolls"][k]
			(out["color"] as Dictionary)["default"] = color
			return out
		if kind == "fog":
			var out := FOG_FIELDS.duplicate(true)
			var shape: Dictionary = out["activation"]
			shape["options"] = Effects.FOG_SHAPES.keys()
			var labels := {}
			for k: Variant in Effects.FOG_SHAPES:
				labels[k] = Registry.label(Effects.FOG_SHAPES, k)
			shape["labels"] = labels
			(out["color"] as Dictionary)["default"] = color
			return out
		if String(fx["kind"]) == "fog":
			return HAZE_FIELDS.duplicate(true)
		var base: Dictionary = Effects.MOTES[String(fx["look"])]
		var out := MOTE_FIELDS.duplicate(true)
		# how many: the kind's own, up to as many as it can lay (one that only drifts is posed on the GPU, hundreds; one that
		# lights or visits is the CPU's, a few dozen)
		var many := int(fx.get("count", 16))
		var most := Effects.MAX_ADRIFT if Effects.drifts(base, bool(base["light"])) else Effects.MAX_MOTES
		(out["count"] as Dictionary).merge({"default": mini(many, most), "max": most,
			"roll": [maxi(1, roundi(many * 0.7)), mini(most, roundi(many * 1.5))]}, true)
		var sizes: Vector2 = base["sizes"]
		var size := float(fx.get("size", base["size"]))
		(out["size"] as Dictionary).merge({"min": 0.0, "max": sizes.y, "default": size,
			"roll": [maxf(sizes.x, size * 0.75), minf(sizes.y, size * 1.35), 0.02]})
		for k: Variant in ["glow", "speed"]:
			var v := float(fx[k])
			(out[k] as Dictionary).merge({"default": v, "roll": [maxf(0.0, v - 0.15), minf(1.0, v + 0.15), 0.05]})
		out["color"]["default"] = String(base["color"])
		if String(fx.get("where", "")) == Effects.AROUND:
			out["draft"] = DRAFT_FIELD.duplicate()
		return out
	if row.has("part"):
		var part := String(row["part"])
		var out: Dictionary = (SOUND_FIELDS.get(part, {}) as Dictionary).duplicate(true)
		out["volume"] = VOLUME_FIELD.duplicate()
		out["tone"] = TONE_FIELD.duplicate()
		if not out.has("first"):
			out["starts"] = STARTS_FIELD.duplicate()
		out["lasts"] = LASTS_FIELD.duplicate()
		var spec: Dictionary = row["spec"]
		for k: Variant in out:
			var f: Dictionary = out[k]
			var fallback: Variant = Types.resolve(f).get("min", 0.0)
			if String(Types.resolve(f).get("control", "")) == "choice":
				f["options"] = _heard_table(part, k).keys()
				fallback = (f["options"] as Array)[0]
			f["default"] = spec.get(_heard_key(k), f.get("default", fallback))
		return out
	return {}


## The [Soundscape] table a sound part [param part]'s choice [param field] picks from: rain's `on`, the wind's `through`, the
## insects' or the water's `sort`; {} for a field that is no choice.
static func _heard_table(part: String, field: String) -> Dictionary:
	match field:
		"on":
			return Soundscape.RAINS
		"through":
			return Soundscape.THROUGH
		"sort":
			return Soundscape.INSECTS if part == "insects" else (Soundscape.THRONGS if part == "throng" else Soundscape.WATERS)
	return {}


## What each option of sound kind [param kind]'s choice [param field] is, in words: option -> what it sounds like ({} for a field
## that is no choice).
static func heard_choices(kind: String, field: String) -> Dictionary:
	var out := {}
	var table := _heard_table(String((KINDS.get(kind, {}) as Dictionary).get("part", "")), field)
	for k: Variant in table:
		out[k] = String((table[k] as Dictionary).get("about", "")) if table[k] is Dictionary else String(table[k])
	return out


## Every property of element [param el]: what it sets, the rest drawn by its number ([method Roll.values]) - or, for a host's as
## written (its `own`), the rest its field's default ([method Roll.own_or_drawn]). A shaft's color unset is "" (the scene's).
static func values_of(el: Dictionary) -> Dictionary:
	var fields := fields_of(String(el.get("kind", "")))
	if el.has("own"):
		return Roll.own_or_drawn(fields, set_of(el))
	return Roll.values(fields, set_of(el), int(el.get("seed", 0)))


## Element [param el] as it is drawn in a place at [param scale] (true meters to a meter of its model, [TrueLengths]; 0, a place
## that names none, as at 100): its true lengths ([constant STAGE]), what it sets and what its number draws, in the model's
## centimeters. What it does not set is as its place says it is ([param said], in the model's already). Any other kind as it is.
static func staged(el: Dictionary, said: Dictionary, scale: float) -> Dictionary:
	var lengths: Dictionary = STAGE.get(String(el.get("kind", "")), {})
	if lengths.is_empty():
		return el
	var by := 100.0 / scale if scale > 0.0 else 1.0
	var true_ones := values_of(el)
	var out := el.merged(said)
	for k: String in lengths:
		var v := float(said[k]) if said.has(k) and not el.has(k) else float(true_ones[k]) * by
		out[k] = clampf(v, float(lengths[k][0]), float(lengths[k][1]))
	return out


## What a place says of its [param kind] ([param raw], its file's `seen`): the kind's fields it sets, made safe.
static func said_of(kind: String, raw: Variant) -> Dictionary:
	return Roll.clean(fields_of(kind), raw as Dictionary) if raw is Dictionary else {}


## The fields of element [param el] as its entry shows them ([method Roll.shown], [method Roll.shown_for] for a host's as
## written), a shaft's or a fog's color unset [param color].
static func shown_of(el: Dictionary, color := "") -> Dictionary:
	var fields := fields_of(String(el.get("kind", "")), color)
	if el.has("own"):
		return Roll.shown_for(fields, set_of(el))
	return Roll.shown(fields, set_of(el), int(el.get("seed", 0)))


## How many motes element [param el] (a kind that drifts) is at its Amount ([param v], its values): its kind's own count, or its
## host's as written (`own`'s `count`), times its Amount.
static func mote_count(el: Dictionary, v: Dictionary) -> int:
	if typeof(v.get("count")) in [TYPE_INT, TYPE_FLOAT]:
		return maxi(1, int(v["count"]))
	var own: Dictionary = el.get("own", {})
	var fx: Dictionary = (KINDS.get(String(el.get("kind", "")), {}) as Dictionary).get("effect", {})
	return maxi(1, int(own["count"]) if typeof(own.get("count")) in [TYPE_INT, TYPE_FLOAT] else int(fx.get("count", 1)))


## The elements of [param spec] in use (none set aside), of group [param group] ("" every group).
static func in_use(spec: Dictionary, group := "") -> Array:
	var out: Array = []
	for el: Dictionary in (spec.get("elements", []) as Array):
		if el.get("off") == true:
			continue
		if not KINDS.has(String(el.get("kind", ""))):
			continue
		if group.is_empty() or String((KINDS[String(el["kind"])] as Dictionary)["group"]) == group:
			out.append(el)
	return out


## The block [param raw] with a format's starting entries [param start] placed in it, once: a block not yet `placed` gains each
## entry whose kind it has none of, and is marked placed; after that what its `elements` hold is all that is round the scene - an
## entry taken away stays away. Pure.
static func placed(raw: Variant, start: Array) -> Dictionary:
	var d: Dictionary = (raw as Dictionary).duplicate(true) if raw is Dictionary else {}
	if bool(d.get("placed", false)):
		return d
	var els: Array = d.get("elements", []) if d.get("elements") is Array else []
	var have := {}
	for e: Variant in els:
		if e is Dictionary:
			have[String((e as Dictionary).get("kind", ""))] = true
	var add: Array = []
	for e: Variant in start:
		if e is Dictionary and not have.has(String((e as Dictionary).get("kind", ""))):
			add.append((e as Dictionary).duplicate(true))
	d["elements"] = add + els
	d["placed"] = true
	return d


## The light element in use, or {} where the scene keeps its own.
static func light_element(spec: Dictionary) -> Dictionary:
	for el: Variant in in_use(spec, "light"):
		if String((el as Dictionary)["kind"]) == "light":
			return el
	return {}


## The format part that shows kind [param kind] where the rig does not (its row's `host`), "" for one the rig shows.
static func hosted(kind: String) -> String:
	return String((KINDS.get(kind, {}) as Dictionary).get("host", ""))


## The values of block [param spec]'s city lights in use ([constant CITY_LIGHT_FIELDS]), {} where it has none, as a place at
## [param scale] that says [param said] of them draws them ([method staged]).
static func city_lights_of(spec: Dictionary, said := {}, scale := 0.0) -> Dictionary:
	for el: Variant in in_use(spec, "light"):
		if String((el as Dictionary)["kind"]) == "city_lights":
			return values_of(staged(el, said, scale))
	return {}


## The kinds of element that light the room itself ([method room_of]).
const ROOM_KINDS := ["sky", "sun", "room_lamp"]


## The room's light the block [param spec] (made safe) gives, as [Lights]' spec: the sky's fill from its `sky` entry, the sun or
## the moon from its `sun` (through [param window], a [Lights] `through` entry: the scene's window, {} the open sky; clouds and
## birds passing as it says), each lamp out of the shot from a `room_lamp`; with no sky the room fills with nothing, and with no
## such entry it gives none ({}: the scene's own). Pure.
static func room_of(spec: Dictionary, window := {}) -> Dictionary:
	var out := {}
	var any := false
	var sky := {"strength": 0.0}
	var lamps: Array = []
	for el: Variant in in_use(spec, "light"):
		var kind := String((el as Dictionary)["kind"])
		if not kind in ROOM_KINDS:
			continue
		any = true
		var v := values_of(el)
		match kind:
			"sky":
				sky = {"color": v["color"], "strength": v["strength"], "shadows": v["shadows"]}
			"sun":
				out["sun"] = {"look": v["look"], "from": v["from"], "height": v["height"], "strength": v["strength"],
					"softness": v["softness"]}
				if not String(v["color"]).is_empty():
					out["sun"]["color"] = v["color"]
				if not window.is_empty():
					out["through"] = [window.duplicate(true)]
				if float(v["clouds"]) > 0.001:
					out["clouds"] = {"cover": v["clouds"], "size": 0.5, "speed": 0.35}
				if String(v["birds"]) != "none":
					out["birds"] = {"look": v["birds"], "every": 80.0}
			"room_lamp":
				lamps.append({"name": "the room's light", "look": v["look"], "from": v["from"], "strength": v["strength"]})
	if not any:
		return {}
	out["sky"] = sky
	if not lamps.is_empty():
		out["lamps"] = lamps
	return out


## The light preset the block [param spec] chooses (made safe here, so a document's own will do), "" where it chooses none (the
## scene's own).
static func preset_of(spec: Variant) -> String:
	var el := light_element(sanitize(spec))
	if el.is_empty():
		return ""
	var p := String(values_of(el)["preset"])
	return p if LIGHTS.has(p) else ""


## The preset row of the light [param spec] chooses, or the row a scene's own light is nearest to ([param own]) where it chooses
## none.
static func light_of(spec: Dictionary, own := "lamplight") -> Dictionary:
	var k := preset_of(spec)
	return LIGHTS[k] if LIGHTS.has(k) else LIGHTS.get(own, LIGHTS["lamplight"])


## How bright the whole scene is over its light's own: the light element's, 1 with none.
static func brightness(spec: Dictionary) -> float:
	var el := light_element(spec)
	return float(values_of(el)["brightness"]) if not el.is_empty() else 1.0


## How strongly the thing a scene calls [param name] throws its light ([constant KNOBS] `lights`): 1 where the block says nothing.
static func share_of(spec: Dictionary, name: String) -> float:
	return float((spec.get("lights", {}) as Dictionary).get(name, 1.0))


## How much the light and shadows of the burning thing a scene calls [param name] flicker and stray with its flame (the block's
## `flicker`, [method Flame.strayed]): 1 where the block says nothing.
static func flicker_of(spec: Dictionary, name: String) -> float:
	return float((spec.get("flicker", {}) as Dictionary).get(name, 1.0))


## How much of [param spec]'s wind gets in where the scene's flames burn (its wind element's Draft): 0 with no wind in use.
static func draft_of(spec: Dictionary) -> float:
	for e: Variant in in_use(spec, "sound"):
		if String((e as Dictionary)["kind"]) == "wind":
			var v := set_of(e) if (e as Dictionary).has("own") else values_of(e)
			return clampf(float(v.get("draft", 0.0)), 0.0, 1.0) if typeof(v.get("draft", 0.0)) in [TYPE_INT, TYPE_FLOAT] else 0.0
	return 0.0


## What plans the wind of [param sound] ([method sound_of]): how hard it blows, how gusty, how often and where from - [] with no
## wind. A wind changed in nothing else (how loud, how bright, what it blows through) keeps its gusts.
static func wind_words(sound: Dictionary) -> Array:
	if not (sound.get("wind") is Dictionary):
		return []
	var w: Dictionary = sound["wind"]
	return [w.get("strength"), w.get("gusts"), w.get("every"), w.get("from")]


## What the elements of [param spec] in use are heard as round a note's scene: `{sound, wind, ride, seed, key}` - the sound, a
## wind planned for it as a table with no wind of its own plans one (its own, or a breath: [method Soundscape.of_table]) on what
## plans it alone ([method wind_words]), its seed the sound's own, and `key` the sound as one value to tell a change by. The wind
## heard is the wind that blows on the scene's flames ([method draft_of]): a gust is heard as it leans them.
static func heard(spec: Dictionary) -> Dictionary:
	var sound := sound_of(spec)
	var key := JSON.stringify(sound)
	var made := Soundscape.of_table({"sound": sound}, hash(key))
	if sound.has("wind"):
		made["wind"] = Soundscape.of_table({"sound": {"wind": sound["wind"]}}, hash(wind_words(sound)))["wind"]
	made["seed"] = hash(key)
	made["key"] = key
	return made


## How loud everything heard round the scene is over how it is made (dB, the block's `level`): 0 where it says nothing.
static func level_of(spec: Dictionary) -> float:
	return float(spec.get("level", 0.0))


## How loud the thing a scene calls [param name] is in what it makes of its own ([constant KNOBS] `heard`): 1 where the block says
## nothing.
static func heard_of(spec: Dictionary, name: String) -> float:
	return float((spec.get("heard", {}) as Dictionary).get(name, 1.0))


## Whether [param spec] has shafts of light in use: a scene's own shaft then gives way to them.
static func has_shafts(spec: Dictionary) -> bool:
	return in_use(spec, "light").any(func(el: Dictionary) -> bool: return String(el["kind"]) == "shafts")


## Every shafts and beams element in use in [param spec], the light in its air ([method Effects.build]: [LightShafts],
## [StageBeams]): falling [param reach] (m) from [param toward] (the way to their light) onto [param over] (boxes in the host's
## space, each's top where they land), a shaft [param color] where its own is unset. Its root's meta `levels`: each element's
## place in the spec's `elements` -> its materials and strength, which [method Effects.Air.tick] scales. Null where there are
## none.
static func rays(spec: Dictionary, color: Color, toward: Vector3, over: Array, reach: float) -> Effects.Air:
	var items: Array = []
	var all: Array = spec.get("elements", [])
	for el: Variant in in_use(spec, "light"):
		var kind := String((el as Dictionary)["kind"])
		if kind != "shafts" and kind != "beams":
			continue
		var v := values_of(el)
		v["seed"] = int((el as Dictionary)["seed"])
		v["key"] = all.find(el)
		v["kind"] = kind
		items.append(v)
	if items.is_empty():
		return null
	var air := Effects.build(items, {"toward": toward, "over": over, "reach": reach, "ray_color": color}, 0)
	air.root.name = "Rays"
	return air


## The elements of [param spec] that [param name] names: those of that kind, or kept under that name (either in any case); for a
## scene that switches them on and off as it plays (a script's `environment:`, [EnvironmentPart]). Their places in the spec's
## `elements`.
static func named(spec: Dictionary, name: String) -> PackedInt32Array:
	var out := PackedInt32Array()
	var want := name.strip_edges().to_lower()
	var all: Array = spec.get("elements", [])
	for i in all.size():
		var el: Dictionary = all[i]
		if String(el.get("kind", "")) == want or String(el.get("name", "")).to_lower() == want:
			out.append(i)
	return out


## What drifts in the air ([param spec]'s air elements) as [Effects] effects over a host's regions `far`, `near` and `room` (or
## the one an element's own words name where it is among [param places], the host's: a table's), each as many as its Amount says
## (those round the work [param near] times as many, for a host whose region round it is larger), its fog the color of [param fog]
## (a fog's own Color where it has one): made safe by [method Effects.sanitize]. A mote never goes away on a visit: its exit is
## out of the picture the air was built for, and a host's camera moves on to another, where the motes leaving and waiting there
## would stand in a line. Each element's number places its own motes and its own fog's gusts. A fog lies on the floor of the room
## round the scene, as thick as its Density says looked down through it (`sight`: its height and a half again, a line of sight's
## slant), pale where its Color is unset ([method fog_albedo]).
static func effects_of(spec: Dictionary, fog: Color, near := 1.0, places: Array = []) -> Array:
	var raw: Array = []
	for el: Dictionary in in_use(spec, "air"):
		if not hosted(String(el["kind"])).is_empty():
			continue
		var v := values_of(el)
		var fx: Dictionary = ((KINDS[String(el["kind"])] as Dictionary)["effect"] as Dictionary).duplicate(true)
		# a host's own words first (a table's), then its properties over them; where it is, only where this host has that place
		var own: Dictionary = el.get("own", {})
		for k: Variant in own:
			if k != "where" and k != "name":
				fx[k] = own[k]
		if String(own.get("where", "")) in ["far", "near", "room", Effects.AROUND] or String(own.get("where", "")) in places:
			fx["where"] = String(own["where"])
		fx["name"] = "%s %d" % [String(el["kind"]), int(el["seed"])]
		if String(fx["kind"]) == "motes":
			fx["count"] = maxi(1, roundi(float(mote_count(el, v)) * (near if String(fx.get("where", "")) == "near" else 1.0)))
			fx["size"] = v["size"]
			fx["glow"] = v["glow"]
			fx["speed"] = v["speed"]
			fx["colors"] = own_colors(own, String(v["color"]))
			fx["away"] = float(own.get("away", 0.0))
			if v.has("draft"):
				fx["draft"] = v["draft"]
		elif String(fx["kind"]) == "layer":
			for k: Variant in FogLayers.FIELDS:
				if v.has(k):
					fx[k] = v[k]
			fx["shape"] = v["activation"]
			fx["color"] = String(v["color"]) if Color.html_is_valid(String(v["color"])) else "#" + fog_albedo(fog).to_html(false)
		elif String(el["kind"]) == "fog":
			for k: Variant in ["density", "rolls", "height", "grain", "settle", "patches", "patch", "chaos", "wind", "turn",
				"gusts",
				"stretch",
					"sway", "pace", "breathe", "glow"]:
				fx[k] = v[k]
			fx["shape"] = v["activation"]
			fx["sight"] = float(v["height"]) * 0.025
			fx["color"] = String(v["color"]) if Color.html_is_valid(String(v["color"])) else "#" + fog_albedo(fog).to_html(false)
		else:
			fx["density"] = v["density"]
			fx["rolls"] = v["rolls"]
			fx["drift"] = v["drift"]
			if not Color.html_is_valid(String(own.get("color", ""))):
				fx["color"] = "#" + fog.to_html(false)
		raw.append(fx)
	return Effects.sanitize(raw, ["#" + fog.to_html(false)], ["far", "near", "room"] + places, [])


## The colors motes of color [param color] take, given their host's own words [param own]: its own list where it led with that
## color (each mote takes one), else that color alone.
static func own_colors(own: Dictionary, color: String) -> Array:
	var had: Array = own.get("colors", []) if own.get("colors") is Array else []
	if not had.is_empty() and Color.html_is_valid(String(had[0])) \
		and Color.html(String(had[0])).is_equal_approx(Color.html(color)):
		return had.duplicate()
	return [color]


## What is heard ([param spec]'s sound elements) as a [Soundscape]'s `sound`, made safe; {} for silence. A creature each is one of
## its `creatures`, and a second sea, fire or stream a layer beside the first ([constant Soundscape.LAYERED]); a host's as written
## (its `own`) is its words with what it sets over them, its host's own default where it sets nothing. What had to change to make
## it safe is said in [param notes] ([method Soundscape.sanitize]).
static func sound_of(spec: Dictionary, notes: PackedStringArray = PackedStringArray()) -> Dictionary:
	var raw := {}
	for el: Dictionary in in_use(spec, "sound"):
		var row: Dictionary = KINDS[String(el["kind"])]
		var part: Dictionary = (row["spec"] as Dictionary).duplicate(true)
		part.merge(el.get("own", {}), true)
		var v := set_of(el) if el.has("own") else values_of(el)
		for k: Variant in v:
			part[_heard_key(String(k))] = v[k]
		var key := String(row["part"])
		if key == "creatures":
			if not raw.has("creatures"):
				raw["creatures"] = []
			(raw["creatures"] as Array).append(part)
		elif key in Soundscape.LAYERED and raw.has(key):
			# another of a layered part: a layer beside the first, where it is
			if raw[key] is Dictionary:
				raw[key] = [raw[key]]
			(raw[key] as Array).append(part)
		else:
			raw[key] = part
	return Soundscape.sanitize(raw, notes) if not raw.is_empty() else {}


## A sound's field [param k] as [Soundscape] names it: its `sort` is the soundscape's `kind` (an element's own `kind` is what it
## is).
static func _heard_key(k: String) -> String:
	return "kind" if k == "sort" else k


## A fog's color where its own is unset: pale, as fog is (the light on it is what colors it), tinted by the light's fog [param
## fog] - never that color itself, the dark a scene fades into far off, which a fog of would only darken the room.
static func fog_albedo(fog: Color) -> Color:
	return FOG_PALE.lerp(fog, FOG_TINT)


## How much of the lamp at the work is on in what [param spec] chooses: [param share] as its light has it (a preset's `lamp`, or
## the scene's own), unless its light switches the lamp on or off ([constant LIGHT_FIELDS] `lamp`).
static func lamp_of(spec: Dictionary, share: float) -> float:
	var el := light_element(spec)
	if el.is_empty():
		return share
	match String(values_of(el).get("lamp", "light")):
		"on":
			return 1.0
		"off":
			return 0.0
	return share


## Whether fog of any kind is in use in [param spec]: a bank of haze, or a fog.
static func hazy(spec: Dictionary) -> bool:
	return in_use(spec, "air").any(func(el: Dictionary) -> bool:
		return hosted(String(el["kind"])).is_empty() \
			and String(((KINDS[String(el["kind"])] as Dictionary)["effect"] as Dictionary)["kind"]) == "fog")


## The volumetric fog a scene's environment [param env] wants for what [param spec] chooses: on where a bank of haze or a fog lies
## (a fog volume needs it), at the scene's own density [param own] (0 a scene with none, whose fog is then off), colored as the
## light's fog.
static func fog_for(env: Environment, spec: Dictionary, own: float) -> void:
	var row := light_of(spec)
	env.volumetric_fog_enabled = own > 0.0 or hazy(spec)
	env.volumetric_fog_density = own
	env.volumetric_fog_albedo = Color.html(String(row["fog"])).lerp(Color(0.75, 0.76, 0.8), 0.5)


## The way to light [param from] (degrees round the scene, [constant Lights.FROM]'s: 0 from behind the viewer, 90 their right) at
## [param height] degrees up: a direction in a scene's own space (x right, y up, z toward the viewer).
static func toward(from: float, height: float) -> Vector3:
	var a := deg_to_rad(from)
	var h := deg_to_rad(height)
	return Vector3(sin(a) * cos(h), sin(h), cos(a) * cos(h))


# --- what the Dex offers -------------------------------------------------------------------------------------------------

## Every element offered built in, by its key on the Dex: each light preset (`preset:<key>`), light shafts, colored beams and fog
## as they roll (`kind:shafts`, `kind:beams`, `kind:fog`) and in each of their looks (`look:<key>`, on their kind's shelf), and
## every other kind (`kind:<key>`) - each `{label, blurb, group, element}`, its element with a fixed number (a new one is drawn
## when it is added). The ride is never offered: it is heard only from a moving table's own plan.
static func offers() -> Dictionary:
	var out := {}
	for k: Variant in LIGHTS:
		out["preset:" + k] = {"label": Registry.label(LIGHTS, k), "blurb": Registry.blurb(LIGHTS, k), "group": "light",
			"element": {"kind": "light", "seed": absi(hash(k)) % 1000000, "preset": k}}
	for k: Variant in KINDS:
		if k == "light" or k == "ride":
			continue
		out["kind:" + k] = {"label": Registry.label(KINDS, k), "blurb": Registry.blurb(KINDS, k),
			"group": String((KINDS[k] as Dictionary)["group"]),
			"element": {"kind": k, "seed": absi(hash(k)) % 1000000}}
		var looks: Dictionary = {"shafts": SHAFT_LOOKS, "beams": BEAM_LOOKS, "fog": FOG_LOOKS}.get(k, {})
		for look: Variant in looks:
			var el := {"kind": k, "seed": absi(hash(look)) % 1000000}
			el.merge((looks[look] as Dictionary)["set"])
			out["look:" + look] = {"label": Registry.label(looks, look), "blurb": Registry.blurb(looks, look),
				"group": String((KINDS[k] as Dictionary)["group"]), "element": el}
	return out


## What element [param el] is, in a line: its kind's properties that say most ("7 beams, wide, flickering"; "110% as bright as it
## is").
static func line_of(el: Dictionary) -> String:
	var v := values_of(el)
	match String(el.get("kind", "")):
		"light":
			return "%s%% as bright as it is" % str(roundi(float(v["brightness"]) * 100.0))
		"shafts":
			var parts := PackedStringArray(["%d beam%s" % [int(v["count"]), "" if int(v["count"]) == 1 else "s"]])
			parts.append(["thin", "narrow", "wide", "broad"][clampi(int(float(v["width"]) * 4.0), 0, 3)])
			if int(v["inner"]) > 0:
				parts.append("%d inside each" % int(v["inner"]))
			if float(v["flicker"]) >= 0.1:
				parts.append("flickering")
			return ", ".join(parts)
		"beams":
			var parts := PackedStringArray(["%d beam%s" % [int(v["count"]), "" if int(v["count"]) == 1 else "s"]])
			var colors := String(v["color"])
			parts.append("one color" if Color.html_is_valid(colors) and not colors.is_empty()
				else Registry.label(StageBeams.PALETTES, String(v["palette"])).to_lower())
			parts.append("%d%% moving" % roundi(float(v["moving"]) * 100.0))
			parts.append("a color %ss" % str(snappedf(float(v["hold"]), 0.1)))
			if float(v["strobe"]) >= 0.05:
				parts.append("strobing")
			return ", ".join(parts)
		"fog":
			var parts := PackedStringArray(["%s%% thick" % str(roundi(float(v["density"]) * 100.0))])
			parts.append(("low, %s" if float(v["settle"]) >= 0.5 else "%s deep") % Measure.said(float(v["height"]) * 0.01))
			if float(v["patches"]) >= 0.4:
				parts.append("in patches")
			if float(v["wind"]) >= 0.05:
				parts.append("drifting")
			if float(v["sway"]) >= 0.1:
				parts.append("swaying")
			return ", ".join(parts)
		"skybox":
			var which := String(v["sky"])
			var line := String(SkyField.files().get(which, "the episode's own"))
			if absf(float(v["brightness"]) - 1.0) > 0.02:
				line += ", its light %s times" % str(snappedf(float(v["brightness"]), 0.05))
			if absf(float(v["haze"]) - 1.0) > 0.02:
				line += ", its haze %s times" % str(snappedf(float(v["haze"]), 0.05))
			return line
		"cumulus":
			return "%d clouds, %s wide, their bases %s up%s" % [int(v["count"]), Measure.said(float(v["size"])),
				Measure.said(float(v["height"])), (", drifting" if float(v["drift"]) > 0.0 else "")
					+ (", rain or snow under some" if float(v.get("falls", 0.0)) > 0.0 else "")]
		"falling":
			return "%s, %s, closing in by %s" % [String(v["what"]), ("a few drops" if float(v["amount"]) < 0.2 else
				("light" if float(v["amount"]) < 0.45 else ("steady" if float(v["amount"]) < 0.75 else "heavy"))),
				Measure.said(float(v["reach"]) * 100.0)]
		"cloudscape":
			var sky := Cloudscape.stands(v, 0)
			return "%s, about %s km across, %s km up" % [String(sky.kind["label"]).to_lower(), str(snappedf(sky.size, 0.1)),
				str(snappedf(sky.height, 0.1))]
		"sun_rays":
			return "%s, each about %s wide" % ["a few" if float(v["gaps"]) < 0.35 else ("many" if float(v["gaps"]) < 0.65
				else "most of the sun"), Measure.said(float(v["wide"]) * SunAir.GAPS_KM * 1000.0)]
		"rainbow":
			return "%s, %s off" % ["two, one outside the other" if float(v["second"]) > 0.1 else "one",
				Measure.said(float(v["rain"]) * SunAir.RAIN_KM * 1000.0)]
		"fireworks":
			return "a shell or two about every %d s, a volley of %d about every %d s" % [roundi(float(v["often"])),
				int(v["volley"]), roundi(float(v["volley_often"]))]
	if String(el.get("kind", "")) == "creature":
		var calls: Array = (el.get("own", {}) as Dictionary).get("calls", (KINDS["creature"] as Dictionary)["spec"]["calls"])
		var n := int(v["count"])
		var near := float(v["near"])
		var line := "%s, %s, %s, %s a minute %s" % ["one" if n == 1 else "%d of them" % n, " and ".join(PackedStringArray(calls)),
			"close by" if near > 0.66 else ("some way off" if near > 0.33 else "far off"), str(snappedf(float(v["rate"]), 0.1)),
			"each" if n > 1 else "or so"]
		var turned := _turned(v)
		return line + (", " + turned if not turned.is_empty() else "")
	var kind_row: Dictionary = KINDS.get(String(el.get("kind", "")), {})
	if kind_row.has("effect"):
		if String((kind_row["effect"] as Dictionary)["kind"]) == "layer":
			var parts := PackedStringArray(["%s%% thick" % str(roundi(float(v["density"]) * 100.0))])
			if float(v["lift"]) >= 0.05:
				parts.append("%s up" % Measure.said(float(v["lift"])))
			parts.append("%s deep" % Measure.said(float(v["height"]) * 0.01))
			if float(v["patches"]) >= 0.4:
				parts.append("in patches")
			if float(v["fall"]) >= 0.3:
				parts.append("falling")
			if float(v["wind"]) >= 0.05:
				parts.append("drifting")
			return ", ".join(parts)
		if String((kind_row["effect"] as Dictionary)["kind"]) == "fog":
			return "%s%% thick" % str(roundi(float(v["density"]) * 100.0))
		return "%d of them, %s mm" % [mote_count(el, v), str(snappedf(float(v["size"]), 0.1))]
	return _heard_line(String(el.get("kind", "")), v)


## What sound [param kind] is, in a line, from its values [param v]: what it is like, how far off, and its volume where it is
## turned up or down.
static func _heard_line(kind: String, v: Dictionary) -> String:
	var how := func(x: float, words: Array) -> String: return String(words[clampi(int(x * float(words.size())), 0, words.size() - 1)])
	var off := func(d: float) -> String: return how.call(d, ["close by", "some way off", "far off"])
	var parts := PackedStringArray()
	match kind:
		"wind":
			parts.append("through the %s" % String(v.get("through", "")) if String(v.get("through", "")) != "open"
				else "in the open")
			if typeof(v.get("strength")) in [TYPE_INT, TYPE_FLOAT] and float(v["strength"]) > 0.0:
				parts.append(how.call(float(v["strength"]), ["a breath", "a light breeze", "a breeze", "a strong wind"]))
		"rain":
			parts.append("on the %s" % String(v.get("on", "")))
			parts.append(how.call(float(v.get("strength", 0.5)), ["a few drops", "light", "steady", "a downpour"]))
		"fire":
			parts.append(how.call(float(v.get("size", 0.5)), ["embers", "a small fire", "a good fire", "a blaze"]))
			parts.append(off.call(float(v.get("distance", 0.5))))
		"stream":
			parts.append(how.call(float(v.get("size", 0.5)), ["a trickle", "a brook", "a stream", "a rush"]))
			parts.append(off.call(float(v.get("distance", 0.5))))
		"static":
			parts.append(how.call(float(v.get("size", 0.5)), ["a faint hiss", "a hiss", "crackling", "loud crackling"]))
			parts.append(off.call(float(v.get("distance", 0.5))))
		"hum":
			parts.append(how.call(float(v.get("size", 0.5)), ["a far murmur", "a hum", "a rumble", "a roar"]))
			parts.append(off.call(float(v.get("distance", 0.5))))
		"drone":
			parts.append("%d Hz" % int(v.get("pitch", 42.0)))
			parts.append("beating %.1f Hz" % float(v.get("beat", 4.0)))
		"throng":
			parts.append("%d %s" % [int(v.get("many", 200.0)), String(v.get("sort", "winds"))])
			parts.append(off.call(float(v.get("distance", 0.5))))
		"drips":
			parts.append(how.call(float(v.get("size", 0.5)), ["one drip", "a few drips", "dripping", "dripping everywhere"]))
			parts.append(off.call(float(v.get("distance", 0.5))))
		"creaks":
			parts.append(how.call(float(v.get("size", 0.5)), ["squeaks", "creaks", "low creaks", "groans"]))
			parts.append(off.call(float(v.get("distance", 0.5))))
		"works":
			parts.append(how.call(float(v.get("size", 0.5)), ["a few of them", "a row of them", "a hall of them"]))
			parts.append(off.call(float(v.get("distance", 0.5))))
		"morse":
			parts.append("\"%s\"" % String(v.get("says", "")))
			parts.append("%d words a minute" % roundi(float(v.get("speed", 12.0))))
			parts.append(off.call(float(v.get("distance", 0.5))))
		"sea":
			parts.append(String(v.get("sort", "")))
			parts.append(how.call(float(v.get("size", 0.5)), ["calm", "moderate", "rough"]))
			parts.append(off.call(float(v.get("distance", 0.5))))
		"insects":
			parts.append(String(v.get("sort", "")))
			parts.append(how.call(float(v.get("amount", 0.25)), ["a lone one", "a few", "many", "a field of them"]))
	# where a placed sound leans, and whether it spreads wide
	if typeof(v.get("from")) in [TYPE_INT, TYPE_FLOAT] \
		and kind in ["fire", "stream", "sea", "static", "hum", "drips", "creaks", "works", "throng", "morse"]:
		var side := sin(deg_to_rad(float(v["from"])))
		if absf(side) >= 0.3:
			parts.append("on the left" if side < 0.0 else "on the right")
		if float(v.get("width", 0.0)) >= 0.6:
			parts.append("wide")
	var turned := _turned(v)
	if not turned.is_empty():
		parts.append(turned)
	return ", ".join(parts)


## How a sound of values [param v] is turned from how it is made, in a few words: its volume and its tone where they are moved (""
## for neither).
static func _turned(v: Dictionary) -> String:
	var parts := PackedStringArray()
	for k: String in ["starts", "lasts"]:
		if float(v.get(k, 0.0)) > 0.0:
			parts.append(("from %s s" if k == "starts" else "for %s s") % String.num(float(v[k]), 1))
	var vol := float(v.get("volume", 0.0))
	if absf(vol) >= 0.5:
		parts.append("%+d dB" % roundi(vol))
	var tone := float(v.get("tone", 0.0))
	if absf(tone) >= 0.05:
		parts.append(("brighter" if tone > 0.0 else "darker") if absf(tone) < 0.5
			else ("much brighter" if tone > 0.0 else "much darker"))
	return ", ".join(parts)


# --- an element's picture ------------------------------------------------------------------------------------------------

## Element [param el] drawn small, as it would be under the light [param spec] chooses: a light its sky over its room, shafts
## their beams over the dark (narrower ones bright inside each, their patches where they land), what drifts as its motes or its
## haze, what is heard as its sound's shape. Drawn in boxes alone, so it is quick on any thread.
static func picture(el: Dictionary, spec: Dictionary, size := PICTURE) -> Image:
	var img := Image.create(size.x, size.y, false, Image.FORMAT_RGB8)
	var kind := String(el.get("kind", ""))
	var v := values_of(el)
	var row := light_of(spec)
	var dark := Color.html(String(row["ambient"])).darkened(0.6)
	img.fill(dark)
	var r := RandomNumberGenerator.new()
	r.seed = hash([int(el.get("seed", 0)), kind, "picture"])
	match String((KINDS.get(kind, {}) as Dictionary).get("group", "")):
		"light":
			if kind == "light":
				_sky(img, v)
			elif kind in ["sky", "sun", "room_lamp"]:
				_room_light(img, kind, v)
			elif kind == "beams":
				_fixtures(img, v, r)
			elif kind == "city_lights":
				_city_lights(img, v, r)
			elif kind == "skybox":
				_skybox(img, v, r)
			elif kind == "cumulus":
				_cumulus(img, v, r)
			elif kind == "cloudscape":
				_cumulus(img, {"color": "#e9dfe2", "count": 12, "heap": clampf(Cloudscape.stands(v, 0).tall / 5.0, 0.2, 1.6)}, r)
			elif kind == "fireworks":
				_fireworks(img, v, r)
			elif kind == SunAir.RAYS:
				_sun_rays(img, v, r)
			elif kind == SunAir.BOW:
				_rainbow(img, v)
			else:
				_beams(img, v, Color.html(String(v["color"])) if Color.html_is_valid(String(v["color"]))
					else Color.html(String(row["key_color"])), r)
		"air" when kind == "falling":
			_falling(img, v, r)
		"air":
			var fx: Dictionary = (KINDS[kind] as Dictionary)["effect"]
			if kind == "fog" or String(fx["kind"]) == "layer":
				var own := Color.html(String(v["color"])) if Color.html_is_valid(String(v["color"])) \
					else fog_albedo(Color.html(String(row["fog"])))
				_fog_picture(img, v, dark, own, r)
			elif String(fx["kind"]) == "fog":
				var fog := Color.html(String(row["fog"])).lerp(Color(0.75, 0.76, 0.8), 0.5)
				for y in size.y:
					var a := float(v["density"]) * (0.25 + 0.75 * float(y) / float(size.y)) \
						* (0.85 + 0.15 * sin(float(y) * 0.21 + r.randf()))
					img.fill_rect(Rect2i(0, y, size.x, 1), dark.lerp(fog, clampf(a, 0.0, 1.0)))
			else:
				var c := Color.html(String(v["color"]))
				var n := mini(mote_count(el, v), 400)
				var px := clampi(roundi(float(v["size"]) * 1.2), 1, 7)
				for i in n:
					var at := Vector2i(r.randi_range(2, size.x - px - 2), r.randi_range(2, size.y - px - 2))
					img.fill_rect(Rect2i(at, Vector2i(px, px)),
						dark.lerp(c, clampf(0.35 + float(v["glow"]) * r.randf_range(0.5, 1.0), 0.0, 1.0)))
		"sound":
			_sound_shape(img, kind, v, r)
	return img


## A light's picture: its sky's color over its room's, brighter as it is.
static func _sky(img: Image, v: Dictionary) -> void:
	var p := String(v["preset"])
	var row: Dictionary = LIGHTS.get(p, {"ambient": "#30343c", "key_color": "#8a8f99"})
	var sky := Color.html(String(row["key_color"]))
	var room := Color.html(String(row["ambient"]))
	var b := clampf(float(v["brightness"]), 0.25, 2.5)
	var h := img.get_height()
	for y in h:
		var k := float(y) / float(h - 1)
		var c := sky.lerp(room, smoothstep(0.0, 0.8, k))
		img.fill_rect(Rect2i(0, y, img.get_width(), 1), Color(c.r * b, c.g * b, c.b * b).clamp())



## City lights [param v] as a picture: lit windows scattered on dark towers, a beam streaking along a street.
static func _city_lights(img: Image, v: Dictionary, r: RandomNumberGenerator) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var warm := Color(1.0, 0.68, 0.36)
	var cool := Color(0.55, 0.78, 1.0)
	for i in 6:
		var x0 := r.randi_range(0, w - 8)
		var top := r.randi_range(h / 5, h * 3 / 4)
		for y in range(top, h - 3, 3):
			for x in range(x0, mini(x0 + 8, w), 3):
				if r.randf() < float(v["windows"]) * 1.5:
					img.set_pixel(x, y, warm if r.randf() < float(v["warm"]) else cool)
	var c := Color.html(String(v["color"])) if Color.html_is_valid(String(v["color"])) else Color(0.16, 0.9, 1.0)
	if int(v["beams"]) > 0:
		var y := h - 2
		for x in range(w / 4, w * 3 / 4):
			img.set_pixel(x, y, c.lerp(Color.BLACK, 1.0 - float(x - w / 4) / float(w / 2)))


## A sky [param v] as a picture: its colors from overhead to the horizon with its sun in them, over dark ground; the episode's
## own, which no picture here knows, as a plain day.
static func _skybox(img: Image, v: Dictionary, r: RandomNumberGenerator) -> void:
	var sky := SkyField.of(String(v["sky"]), r.randi() % 1000)
	if sky.is_empty():
		sky = SkyField.sanitize({})
	var w := img.get_width()
	var h := img.get_height()
	var level := h * 3 / 4
	for y in level:
		img.fill_rect(Rect2i(0, y, w, 1), Color.html(String(sky["top"])).lerp(Color.html(String(sky["horizon"])),
			pow(float(y) / float(level), 1.6)))
	if float(sky["sun_size"]) > 0.0:
		var at := Vector2i(w * 2 / 3, int(float(level) * (1.0 - float(sky["sun_height"]) / 90.0)) - 2)
		img.fill_rect(Rect2i(at, Vector2i(4, 4)), Color.html(String(sky["sun"])))


## Billowing clouds [param v] as a picture: a few heaps of round puffs in their color on one flat base each, over a dark ground.
static func _cumulus(img: Image, v: Dictionary, r: RandomNumberGenerator) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var c := Color.html(String(v["color"])) if Color.html_is_valid(String(v["color"])) else Color(0.83, 0.86, 0.92)
	for k in clampi(int(v["count"]) / 4 + 1, 1, 4):
		var cx := r.randf_range(0.15, 0.85) * float(w)
		var base := r.randf_range(0.45, 0.8) * float(h)
		var size := float(w) * r.randf_range(0.18, 0.3)
		for i in 7:
			var rad := size * r.randf_range(0.18, 0.3)
			var px := cx + r.randf_range(-0.4, 0.4) * size
			var py := base - rad * 0.6 - r.randf_range(0.0, 0.5) * size * float(v["heap"])
			for y in range(maxi(int(py - rad), 0), mini(int(minf(py + rad, base)), h)):
				var dy := float(y) - py
				var half := sqrt(maxf(rad * rad - dy * dy, 0.0))
				var shade := c.lerp(Color.BLACK, clampf(dy / rad, 0.0, 1.0) * 0.35)
				img.fill_rect(Rect2i(int(px - half), y, maxi(int(half * 2.0), 1), 1), shade)


## The sun's rays [param v] as a picture: shafts opening from a low sun.
static func _sun_rays(img: Image, v: Dictionary, r: RandomNumberGenerator) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var sun := Vector2(float(w) * 0.7, float(h) * 0.3)
	var turns := PackedFloat32Array()
	for k in 24:
		turns.append(1.0 if r.randf() < 0.25 + 0.6 * float(v["gaps"]) else 0.0)
	for y in h:
		for x in w:
			var off := Vector2(x, y) - sun
			var way := fposmod(off.angle() / TAU, 1.0) * float(turns.size())
			var lit := lerpf(turns[int(way) % turns.size()], turns[(int(way) + 1) % turns.size()],
				smoothstep(0.3, 0.7, way - floorf(way)))
			var near := exp(-off.length() / (float(w) * 0.35))
			img.set_pixel(x, y,
				img.get_pixel(x, y).lerp(Color(1.0, 0.86, 0.62), clampf(near * (0.35 + lit * float(v["strength"]) * 1.3),
				0.0, 1.0)))


## A rainbow [param v] as a picture: its arch over the ground, and the second outside it.
static func _rainbow(img: Image, v: Dictionary) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var mid := Vector2(float(w) * 0.5, float(h) * 1.05)
	var wide := float(h) * 0.16
	for y in h:
		for x in w:
			var off := mid.distance_to(Vector2(x, y))
			var one := (float(h) * 0.78 - off) / wide
			var two := (off - float(h) * 0.92) / wide
			var much := float(v["strength"]) * 1.5
			var at := one
			if one < 0.0 or one > 1.0:
				at = two
				much *= float(v["second"]) * 0.5
			if at >= 0.0 and at <= 1.0:
				img.set_pixel(x, y,
					img.get_pixel(x, y).lerp(Color.from_hsv(at * 0.78, 0.75, 1.0), clampf(much * sin(at * PI), 0.0, 0.9)))


## Rain or snow [param v] as a picture: streaks or dots, many small and faint and a few large.
static func _falling(img: Image, v: Dictionary, r: RandomNumberGenerator) -> void:
	var snow := String(v["what"]) == "snow"
	for k in int(60.0 + 160.0 * float(v["amount"])):
		var near := r.randf() * r.randf()
		var p := Vector2i(r.randi() % img.get_width(), r.randi() % img.get_height())
		var size := Vector2i(1, 1) * (1 + int(near * 4.0)) if snow else Vector2i(1 + int(near * 2.0), 3 + int(near * 22.0))
		var c := Color(0.8, 0.86, 0.95)
		img.fill_rect(Rect2i(p, size), img.get_pixelv(p).lerp(c, 0.25 + 0.6 * near))


## Fireworks [param v] as a picture: a few bursts of stars in their palette's colors over a dark skyline, one rising on its trail.
static func _fireworks(img: Image, v: Dictionary, r: RandomNumberGenerator) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var colors: Array = Fireworks.palette_of(v)
	for k in 3:
		var c := Color.html(String(colors[r.randi() % colors.size()]))
		var mid := Vector2(float(w) * (0.22 + 0.28 * float(k)), float(h) * r.randf_range(0.25, 0.45))
		var reach := float(h) * r.randf_range(0.14, 0.22)
		for i in 28:
			var a := TAU * float(i) / 28.0 + r.randf() * 0.1
			for j in 5:
				var p := mid + Vector2(cos(a), sin(a)) * reach * (0.35 + 0.16 * float(j))
				if Rect2(Vector2.ZERO, Vector2(w - 2, h - 2)).has_point(p):
					img.fill_rect(Rect2i(Vector2i(p), Vector2i(2, 2)), c.lerp(Color.BLACK, 0.55 - 0.1 * float(j)))
	var x := roundi(float(w) * 0.85)
	for y in range(roundi(float(h) * 0.5), h - 8, 2):
		img.set_pixel(x, y, Color(1.0, 0.7, 0.35).lerp(Color.BLACK, float(y) / float(h)))
	for i in 10:
		var bw := r.randi_range(6, 16)
		var bh := r.randi_range(6, 26)
		img.fill_rect(Rect2i(r.randi_range(0, w - bw), h - bh, bw, bh), Color(0.05, 0.06, 0.09))

## A room light's picture ([constant SKY_FIELDS], [constant SUN_FIELDS], [constant ROOM_LAMP_FIELDS]): the room's fill its color
## over the whole of it at its strength; a sun or moon its disc high where it stands, its light falling below; a light in the room
## a warm glow low at the side it comes from.
static func _room_light(img: Image, kind: String, v: Dictionary) -> void:
	var w := img.get_width()
	var h := img.get_height()
	match kind:
		"sky":
			var c := Color.html(String(v["color"])) if Color.html_is_valid(String(v["color"])) else Color(0.56, 0.6, 0.69)
			var k := clampf(float(v["strength"]) * 2.0, 0.0, 1.0)
			img.fill(Color(c.r * k, c.g * k, c.b * k))
		"sun":
			var moon := String(v["look"]) == "moon"
			var c := Color.html(String(v["color"])) if Color.html_is_valid(String(v["color"])) \
				else (Color(0.8, 0.85, 1.0) if moon else Color(1.0, 0.94, 0.8))
			var k := clampf(float(v["strength"]), 0.0, 1.0)
			var cx := int(fposmod(float(v["from"]), 360.0) / 360.0 * float(w))
			var cy := int((1.0 - float(v["height"]) / 90.0) * float(h) * 0.7)
			var rad := maxi(3, h / 6)
			for y in h:
				for x in w:
					var d := Vector2(x - cx, y - cy).length()
					var f := 1.0 if d < rad else k * 0.35 * exp(-(d - rad) / float(h)) * (1.0 if y > cy else 0.4)
					var was := img.get_pixel(x, y)
					img.set_pixel(x, y, (was + c * f * (k if d < rad else 1.0)).clamp())
		"room_lamp":
			var c := Color(1.0, 0.7, 0.4) if String(v["look"]) in ["candles", "fire", "lantern"] else Color(0.75, 0.82, 1.0)
			var k := clampf(float(v["strength"]), 0.0, 1.0)
			var cx := int(fposmod(float(v["from"]), 360.0) / 360.0 * float(w))
			for y in h:
				for x in w:
					var d := Vector2(x - cx, y - h * 0.75).length() / float(h)
					var was := img.get_pixel(x, y)
					img.set_pixel(x, y, (was + c * k * exp(-d * 2.5)).clamp())


## Shafts' picture: each beam a band down the picture, a narrower band inside it adding to it, a patch where it lands.
static func _beams(img: Image, v: Dictionary, color: Color, r: RandomNumberGenerator) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var floor := h - 14
	var light := PackedFloat32Array()
	light.resize(w)
	var n := int(v["count"])
	var variety := float(v["variety"])
	for i in n:
		var rad := clampf(lerpf(1.0, 18.0, float(v["width"])) * pow(LightShafts.VARIETY_MOST, variety * r.randf()), 0.7, 40.0)
		var mid := (float(i) + r.randf_range(0.25, 0.75)) / float(n) * float(w)
		var bright := 0.75 * (1.0 + r.randf_range(-0.45, 0.25) * absf(variety))
		_band(light, mid, rad, bright)
		for j in int(v["inner"]):
			var ir := rad * r.randf_range(LightShafts.INNER.x, LightShafts.INNER.y)
			_band(light, mid + r.randf_range(-1.0, 1.0) * (rad - ir) * 0.9, ir, 0.75)
	var base := img.get_pixel(0, 0)
	var s := float(v["strength"])
	for x in w:
		var l := light[x]
		img.fill_rect(Rect2i(x, 0, 1, floor), base.lerp(color, clampf(l * s * 0.55, 0.0, 1.0)))
		img.fill_rect(Rect2i(x, floor, 1, h - floor), base.lightened(0.08).lerp(color, clampf(l * s * 1.4, 0.0, 1.0)))


## Colored beams' picture: each a line of its color fanning down from a lens along the top, wider as it opens, a still one
## straight, a moving one leaning as far as it sweeps.
static func _fixtures(img: Image, v: Dictionary, r: RandomNumberGenerator) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var colors := StageBeams.colors_of(v)
	var n := int(v["count"])
	var base := img.get_pixel(0, 0)
	var s := clampf(float(v["strength"]), 0.1, 1.0)
	for i in n:
		var x0 := (float(i) + 0.5) / float(n) * float(w)
		var lean := 0.0
		if r.randf() < float(v["moving"]):
			lean = r.randf_range(-1.0, 1.0) * float(v["sweep"]) / 70.0
		var c: Color = colors[r.randi() % colors.size()]
		var x1 := x0 + lean * float(h) + r.randf_range(-0.15, 0.15) * float(w) / float(n) * 4.0
		var rad0 := lerpf(0.5, 2.5, float(v["width"]))
		var rad1 := rad0 + float(v["spread"]) * 0.5
		for y in h:
			var u := float(y) / float(h - 1)
			var cx := lerpf(x0, x1, u)
			var rad := lerpf(rad0, rad1, u)
			for x in range(maxi(0, floori(cx - rad - 1.0)), mini(w, ceili(cx + rad + 1.0))):
				var d := absf(float(x) - cx) / maxf(rad, 0.5)
				if d < 1.0:
					var was := img.get_pixel(x, y)
					var a := clampf((1.0 - d * d) * s * (1.0 - 0.45 * u), 0.0, 1.0)
					img.set_pixel(x, y, Color(minf(was.r + c.r * a, 1.0), minf(was.g + c.g * a, 1.0), minf(was.b + c.b * a, 1.0)))
	for i in n:
		img.fill_rect(Rect2i(roundi((float(i) + 0.5) / float(n) * float(w)) - 2, 0, 4, 3), base.lightened(0.5))


## A fog's picture: the ground along its bottom, the fog over it as high as its Height says of a room [constant PICTURE_ROOM] cm
## tall, as low lying as it is, broken into patches and swirls shaped by its Activation, drawn out by its Streaks - in blocks of
## [constant PICTURE_BLOCK] pixels.
static func _fog_picture(img: Image, v: Dictionary, dark: Color, fog: Color, r: RandomNumberGenerator) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var ground := h - 10
	img.fill_rect(Rect2i(0, ground, w, h - ground), dark.lightened(0.12))
	var noise := FastNoiseLite.new()
	noise.seed = r.randi()
	noise.frequency = 1.0
	var top := clampf(float(v["height"]) / PICTURE_ROOM, 0.04, 1.0) * float(ground)
	var settle := float(v["settle"])
	var swirl := maxf(float(v["grain"]) / PICTURE_ROOM * float(ground), 3.0)
	var patch := maxf(float(v["patch"]) * 100.0 / PICTURE_ROOM * float(ground), 6.0)
	var long := 1.0 + 3.0 * float(v["stretch"])
	var shape := String(v["activation"])
	var b := PICTURE_BLOCK
	for y in range(0, ground, b):
		var layer := Effects.fog_layer(settle, float(ground - y) / maxf(top, 1.0))
		if layer <= 0.001:
			continue
		var up := minf(float(ground - y) / maxf(top, 1.0), 1.0)
		for x in range(0, w, b):
			var n := 0.5 + 0.5 * noise.get_noise_2d(float(x) / swirl / long, float(y) / swirl)
			var a := Effects.fog_activation(shape, n + 0.15 * (1.0 - up), n)
			if float(v["patches"]) > 0.0:
				var pn := 0.5 + 0.5 * noise.get_noise_2d(float(x) / patch + 40.0, float(y) / patch * 0.3 + 40.0)
				var cut := lerpf(0.22, 0.68, float(v["patches"]))
				a *= smoothstep(cut - 0.1, cut + 0.1, pn)
			var d := clampf(float(v["density"]) * 1.4 * layer * a, 0.0, 1.0)
			img.fill_rect(Rect2i(x, y, b, b), dark.lerp(fog, d))


static func _band(light: PackedFloat32Array, mid: float, rad: float, bright: float) -> void:
	for x in range(maxi(0, floori(mid - rad)), mini(light.size(), ceili(mid + rad) + 1)):
		var d := (float(x) - mid) / maxf(rad, 0.5)
		if absf(d) < 1.0:
			light[x] += bright * sqrt(1.0 - d * d)


## A sound's picture: bars in its shape - rain many and quick, wind a slow swell, fire crackling, insects in pulses, water in
## waves.
static func _sound_shape(img: Image, kind: String, v: Dictionary, r: RandomNumberGenerator) -> void:
	var colors := {"rain": "#8fa8c8", "wind": "#c8d0d8", "fire": "#ff9a4a", "insects": "#a8d878", "stream": "#78c8c0",
		"static": "#d0d0e0", "hum": "#8890a0", "drone": "#6a5a9a", "drips": "#8ac0e0", "creaks": "#b09068", "works": "#c0a878",
			"morse": "#e8d070",
			"throng": "#b8c8d0",
		"sea": "#6898d8",
		"creature": "#d8b888", "ride": "#a89888"}
	var c := Color.html(String(colors.get(kind, "#cccccc")))
	var w := img.get_width()
	var h := img.get_height()
	var loud := clampf(float(v.get("strength", v.get("level", v.get("size", 0.5)))), 0.05, 1.0)
	var bars := 44
	var bw := maxi(1, w / bars - 1)
	for i in bars:
		var x := float(i) / float(bars)
		var a := 0.5
		match kind:
			"rain":
				a = r.randf_range(0.2, 1.0)
			"wind":
				a = 0.35 + 0.65 * (0.5 + 0.5 * sin(x * TAU * 1.3))
			"fire":
				a = 0.3 + (0.7 if r.randf() < 0.18 else 0.2 * r.randf())
			"insects":
				a = 0.9 if (i % 6) < 2 else 0.1
			"creature":
				a = 0.8 if r.randf() < 0.12 else 0.06
			"ride":
				a = 0.45 + (0.5 if i % 11 == 0 else 0.05 * r.randf())
			_:
				a = 0.4 + 0.6 * (0.5 + 0.5 * sin(x * TAU * 2.2)) * r.randf_range(0.7, 1.0)
		var bh := maxi(2, roundi(a * loud * float(h) * 0.8))
		img.fill_rect(Rect2i(i * (bw + 1) + 1, (h - bh) / 2, bw, bh), c)


## A thing's name -> its share, made safe from [param v]: names kept short, shares held to [param range], at most 32.
static func _shares(v: Variant, range: Vector2) -> Dictionary:
	var out := {}
	if v is Dictionary:
		for k: Variant in (v as Dictionary):
			var key := Props._text(k, 60)
			if not key.is_empty() and out.size() < 32:
				out[key] = Props._num((v as Dictionary)[k], 1.0, range.x, range.y)
	return out
