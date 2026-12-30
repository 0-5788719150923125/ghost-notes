extends RefCounted
class_name Effects

## Effects - air that moves and light that bursts: fog that rolls through a stretch of the scene, motes that wander about it
## (pixies, fireflies, flies, embers, dust) and leave and come back, and bursts of sparks, glitter, embers, flame, smoke or stars
## at a moment - and what the wind carries, drifting down and across, settling and carried off again ([Drifts]). An agent
## describes them as data (the registries' words are what it reads, [method describe]), [method sanitize] makes whatever it wrote
## buildable, and [method build] makes the nodes. Generic: a host names its regions (boxes in its own space) and its moments (a
## time, how long, and where the emitter is through it); the card table is the first host.
##
## Everything is a function of show time ([method Air.tick]): a mote's place, a spark's flight and the fog's roll are computed
## from the time and the seed, never stepped frame by frame, so a render and a scrub see the same picture. The fog is Godot's own
## volumetric fog (a FogVolume per stretch, [constant FOG_SHADER]): lights in it light it, so candles glow through it, and a mote
## that carries a light makes a colored glow in the fog around it. A fog can be told more than a bank is ([constant FOG_MORE]):
## how low it lies, patches of it, its own gusting wind ([method fog_run]) and a slow sway and breathing, how irregular it all is,
## and the curve its noise becomes fog through ([constant FOG_SHAPES]) - the Environment's fog tells it all ([Surroundings]); a
## fog that says none of it is a bank as it always was. Fog seen from far off lies in layers instead (a `layer`, [FogLayers]: low
## fog over a land, clouds, showers), each pixel's line of sight followed through it. Sparks fly on the GPU from where and when
## they were born ([constant SPRITE_SHADER]); motes are placed on the CPU, which also moves their lights - but motes that only
## drift (dust: no light, no visits, no wind, [method drifts]) wander on the GPU too, from their homes and ways of wandering, so
## there can be hundreds of them for nothing.
##
## The wind moves the air ([Winds], the stage's `wind`, when the light wrote one - [method Winds.blows]): what rides the air
## (dust, snow, embers) is carried through the shot and tossed in its eddies, and the shot keeps about as many as it had, each
## gone downwind coming in again upwind; what flies (a pixie, a firefly, a wisp, a fly) holds its place against it as hard as it
## can fly ([method Winds.pushed]), trembling as it works, and a gust past its strength carries it off for a moment before it
## flies home; a burst's sparks and smoke are carried off downwind as the air slows them (in closed form on the GPU: the air's run
## since each was born); fog rolls along with it. Still air moves nothing.

const FOG_SHADER := preload("res://shaders/effect_fog.gdshader")
const SPRITE_SHADER := preload("res://shaders/effect_sprite.gdshader")
const SMOKE_SHADER := preload("res://shaders/effect_smoke.gdshader")
const SPECK_SHADER := preload("res://shaders/effect_speck.gdshader")

## The kinds of effect, and what each is for.
const KINDS := {
	"fog": "a bank or a layer of fog or smoke, rolling slowly through one stretch of the scene, lit by the lights in it",
	"motes": "a few points of light or dust that wander about one stretch of the scene, now and then leaving it and coming back",
	"burst": "a burst of particles at a moment of the reading - sparks, glitter, embers, flame, smoke or stars - thrown from where that moment happens",
	"drift": "what the wind carries - petals, leaves, seeds, keys, feathers - now and then falling from overhead or blown across, more in a gust, settling on the table and carried off it again by a gust",
}

## What a mote can be: its shape, its size (millimeters - its core; its halo is wider) and the range an agent may set it in
## (`sizes`), how brightly it glows over `glow` 0-1 (`glows`: brighter than 1 blooms; a dark speck's is how dark), how fast and
## far it wanders and how it flies (`flight`: "drift" a slow wander, "dart" with sudden swerves, "zigzag" a fly's - [method
## _flight_plan], which `hover`s and `drift`s for those shares of what it does next), whether it blinks (fireflies), flickers
## (embers), rises (embers) or falls (snow, ash), whether it carries a little light (so fog glows round it and the table takes its
## color) and its color when none is given. A "speck" is dark: laid over what is behind it, never added to it, and never lit. In a
## wind ([method _blown]): `airspeed`, how hard it flies against it (m/s - a house fly's two, a firefly's half; none, it rides the
## air), and `back`, how quickly it flies home once a gust has passed (the share of the way a second).
const MOTES := {
	"pixie": {"about": "tiny bright points of colored light that dart and drift, alone or in twos and threes", "shape": "orb",
		"size": 3.0, "sizes": Vector2(1.5, 8.0), "glows": Vector2(0.4, 1.3), "speed": 1.0, "wander": 1.0, "blink": 0.0,
		"flicker": 0.15, "rise": 0.0, "light": true, "flight": "dart", "airspeed": 1.2, "back": 0.8, "color": "#ffe9a8"},
	"firefly": {"about": "slow, low-flying sparks that blink on for a moment and off for longer, yellow-green", "shape": "orb",
		"size": 2.5, "sizes": Vector2(1.2, 6.0), "glows": Vector2(0.6, 1.8), "speed": 0.45, "wander": 0.7, "blink": 1.0,
		"flicker": 0.0, "rise": 0.0, "light": true, "flight": "drift", "airspeed": 0.5, "back": 0.5, "color": "#d8ff6e"},
	"wisp": {"about": "large, faint, slow glows that hang and drift like will-o'-the-wisps", "shape": "orb",
		"size": 14.0, "sizes": Vector2(6.0, 40.0), "glows": Vector2(0.3, 1.0), "speed": 0.25, "wander": 0.8, "blink": 0.0,
		"flicker": 0.3, "rise": 0.0, "light": true, "flight": "drift", "airspeed": 0.25, "back": 0.3, "color": "#a8e6ff"},
	"ember": {"about": "sparks rising from a fire, flickering, winking out at the top", "shape": "orb",
		"size": 1.6, "sizes": Vector2(0.8, 4.0), "glows": Vector2(0.8, 2.2), "speed": 0.6, "wander": 0.3, "blink": 0.0,
		"flicker": 0.8, "rise": 1.0, "light": false, "flight": "drift", "airspeed": 0.0, "back": 0.0, "color": "#ff9a3c"},
	"dust": {"about": "motes of dust drifting through the light, barely there", "shape": "orb",
		"size": 1.0, "sizes": Vector2(0.5, 3.0), "glows": Vector2(0.15, 0.5), "speed": 0.15, "wander": 0.5, "blink": 0.0,
		"flicker": 0.2, "rise": 0.0, "light": false, "flight": "drift", "airspeed": 0.0, "back": 0.0, "color": "#fff1d6"},
	"snow": {"about": "flakes falling slowly, drifting as they fall - snow, ash, pollen", "shape": "flake",
		"size": 3.0, "sizes": Vector2(1.5, 8.0), "glows": Vector2(0.3, 0.8), "speed": 0.35, "wander": 0.4, "blink": 0.0,
		"flicker": 0.0, "rise": -1.0, "light": false, "flight": "drift", "airspeed": 0.0, "back": 0.0, "color": "#f4f6ff"},
	"fly": {"about": "dark specks that zip about in sudden zig-zags, stop to hover a moment, drift, fly off and come back - flies, gnats; a market's, a summer room's. Past the table they are out of focus, as the room is", "shape": "speck",
		"size": 5.0, "sizes": Vector2(1.5, 9.0), "glows": Vector2(0.8, 1.0), "speed": 1.0, "wander": 1.0, "blink": 0.0,
		"flicker": 0.0, "rise": 0.0, "light": false, "flight": "zigzag", "hover": 0.2, "drift": 0.08, "airspeed": 1.8,
			"back": 1.2, "color": "#16130f"},
}

## How a fog's swirls become fog and clear air - the curve its noise passes through (`effect_fog.gdshader`'s `shape`, numbered in
## this order; [method fog_activation] is the same curve): `fill` the share of a fog's space it leaves thick, which its density is
## made up for. Billows is a bank's own.
const FOG_SHAPES := {
	"billows": {"label": "Billows", "blurb": "Billows with clear gaps between them.", "fill": 0.45},
	"smooth": {"label": "Smooth", "blurb": "Soft and nearly even, thicker and thinner but never clear.", "fill": 0.75},
	"wisps": {"label": "Wisps", "blurb": "Thin strands and veils, clear air round them.", "fill": 0.3},
	"sharp": {"label": "Sharp-edged", "blurb": "Clumps with hard edges, clear air between.", "fill": 0.45},
	"folds": {"label": "Folds", "blurb": "Bands folded over one another, as poured smoke lies.", "fill": 0.35},
}
## What a fog can be told past a bank's, each `Vector3(default, least, most)`: how low it lies (`settle`: 0.7 thick to a quarter
## of its height, a bank's), patches and their size (m), how irregular (`chaos`), its own wind (a share of [constant FOG_WIND]),
## which way (degrees round from left to right, 90 toward the viewer), its gusts, how far its swirls are drawn out along it, its
## sway (a share of [constant FOG_SWAY]) and how long a swing takes (s), how much it breathes, and how far a line of sight crosses
## it (m; 0 its region's own depth). Kept only where written: a fog that says none of them is a bank as it always was.
const FOG_MORE := {"settle": Vector3(0.7, 0.0, 1.0), "patches": Vector3(0.0, 0.0, 1.0), "patch": Vector3(1.5, 0.1, 20.0),
	"chaos": Vector3(0.0, 0.0, 1.0), "wind": Vector3(0.0, 0.0, 1.0), "turn": Vector3(0.0, -180.0, 180.0),
		"gusts": Vector3(0.0, 0.0, 1.0),
	"stretch": Vector3(0.0, 0.0, 1.0), "sway": Vector3(0.0, 0.0, 1.0), "pace": Vector3(14.0, 1.0, 120.0),
		"breathe": Vector3(0.0, 0.0, 1.0),
	"sight": Vector3(0.0, 0.0, 20.0)}
## A fog's fastest wind (m/s) and farthest sway (m, to either side); how much slower than a swing it breathes; the wind's gusts,
## each `[period s, share]` (the last a share of its chaos), so the wind never runs backward.
const FOG_WIND := 0.5
const FOG_SWAY := 0.6
const FOG_BREATH := 1.618
const FOG_GUSTS := [[9.0, 0.6], [23.0, 0.4], [3.7, 0.5]]
const FOG_PROFILE_STEPS := 32

## What a burst can be: its sprite's shape, how many, how fast they leave (m/s), how widely (the
## cone's half-angle, degrees), what pulls on them (m/s2: below 0 they fall, above 0 they rise), how
## soon the air slows them, how long they live (s), their size (mm) and the range an agent may set it
## in, how brightly they glow over `glow` 0-1, how they grow, waver and twinkle.
const BURSTS := {
	"sparks": {"about": "bright streaks thrown out fast, arcing down and dying - a sparkler's", "shape": "streak",
		"count": 160, "speed": 0.5, "spread": 70.0, "gravity": -1.2, "drag": 4.0, "life": 0.6, "size": 2.0,
		"sizes": Vector2(1.0, 5.0), "glows": Vector2(0.7, 2.0), "grow": 0.0, "waver": 0.0, "twinkle": 0.25, "color": "#ffb347",
		"stretch": 0.05, "burst": 3.0},
	"glitter": {"about": "tiny flakes that glint as they drift down slowly", "shape": "star",
		"count": 110, "speed": 0.22, "spread": 180.0, "gravity": -0.08, "drag": 2.8, "life": 2.4, "size": 2.6,
		"sizes": Vector2(1.0, 6.0), "glows": Vector2(0.5, 1.8), "grow": 0.0, "waver": 0.012, "twinkle": 1.0, "color": "#ffe6a0"},
	"embers": {"about": "glowing bits that float up, flicker and wink out", "shape": "orb",
		"count": 60, "speed": 0.18, "spread": 110.0, "gravity": 0.16, "drag": 1.6, "life": 2.0, "size": 2.0,
		"sizes": Vector2(1.0, 5.0), "glows": Vector2(0.7, 2.2), "grow": 0.0, "waver": 0.03, "twinkle": 0.7, "color": "#ff8a33"},
	"flames": {"about": "tongues of fire that leap up and are gone", "shape": "flame",
		"count": 42, "speed": 0.16, "spread": 35.0, "gravity": 0.45, "drag": 2.6, "life": 0.7, "size": 9.0,
		"sizes": Vector2(4.0, 25.0), "glows": Vector2(0.6, 1.8), "grow": 0.6, "waver": 0.03, "twinkle": 0.2, "color": "#ff7a2a"},
	"smoke": {"about": "a soft puff that billows out, rises and thins away", "shape": "puff",
		"count": 26, "speed": 0.1, "spread": 120.0, "gravity": 0.05, "drag": 1.6, "life": 3.2, "size": 26.0,
		"sizes": Vector2(10.0, 60.0), "glows": Vector2(0.0, 0.0), "grow": 2.5, "waver": 0.015, "twinkle": 0.0,
			"color": "#b9b4ad"},
	"powder": {"about": "a faint cloud of fine powder lifting off where something is patted or brushed, billowing out a little and sinking - a powder puff's, flour's, chalk's", "shape": "puff",
		"count": 30, "speed": 0.12, "spread": 160.0, "gravity": -0.15, "drag": 3.0, "life": 1.8, "size": 2.0,
		"sizes": Vector2(0.8, 12.0), "glows": Vector2(0.0, 0.0), "grow": 2.6, "waver": 0.0, "twinkle": 0.0, "color": "#f2ede6",
		"torn": 0.0, "thick": 0.07},
	"mist": {"about": "a fine spray of droplets thrown out in a cone and drifting down - a setting spray, an atomizer, a plant mister", "shape": "orb",
		"count": 140, "speed": 0.35, "spread": 28.0, "gravity": -0.25, "drag": 3.5, "life": 1.4, "size": 0.9,
		"sizes": Vector2(0.4, 3.0), "glows": Vector2(0.0, 0.3), "grow": 0.2, "waver": 0.01, "twinkle": 0.15, "color": "#f4f8ff"},
	"stars": {"about": "little four-pointed stars bursting out, turning and fading", "shape": "star",
		"count": 46, "speed": 0.3, "spread": 180.0, "gravity": 0.0, "drag": 3.2, "life": 1.3, "size": 6.0,
		"sizes": Vector2(3.0, 12.0), "glows": Vector2(0.6, 1.9), "grow": 0.0, "waver": 0.0, "twinkle": 0.8, "color": "#ffe9b0"},
}

## The sprite shapes, as the sprite shader numbers them.
const SHAPES := {"orb": 0, "streak": 1, "flame": 2, "puff": 3, "star": 4, "flake": 5, "speck": 6}

## The most of each: effects in all (as many as an environment holds, [constant Surroundings.MOST]), fogs, motes in one population
## and in all, lit motes (each a light), and particles a burst makes over all its moments. Motes that only drift ([method drifts])
## are posed on the GPU and cost no frame: up to [constant MAX_ADRIFT] in one population, none of them counted in [constant
## MAX_MOTES_ALL].
const MAX_EFFECTS := 12
const MAX_ADRIFT := 600
## A mote's home where the camera turns round the scene (stage `around`): never nearer the lens than this (m).
const AROUND_CLEAR := 0.45
## Where motes that only drift may be besides a place of the scene (`where`): the air round the camera, a box held before the
## lens that they fill wherever it goes (`effect_sprite.gdshaderinc`'s `around`). The box reaches [constant AROUND_REACH] of the
## way from the camera to the scene's near air (within [constant AROUND_FAR], m), from [constant AROUND_NEAR] before the lens,
## [constant AROUND_WIDE] of the picture's width across; it holds [constant AROUND_MORE] motes for each one asked, most of them
## beside the picture. THEIR DRAFT IS HOW MUCH THEY RIDE THE ROOM'S AIR: at a `draft` of 1 a gust carries them [constant
## DRAFT_GUST] of its own run, given as a room's air moves ([method Winds.stirred]: picking up, then a long while dying away,
## never a start or a stop), over the breeze's [constant DRAFT_STEADY] of its (less of it where the wind is heard to die
## between gusts, the stage's `draft.steady`).
const AROUND := "around"
const AROUND_REACH := 0.75
const AROUND_FAR := Vector2(0.6, 2.0)
const AROUND_NEAR := 0.12
const AROUND_WIDE := 1.1
const AROUND_MORE := 3
## AN EYE THAT COMES DOWN CLOSE HAS AN AIR OF ITS OWN SIZE THERE ([method Air.comes_near]): the same motes over again, each air
## [constant CLOSER] times finer than the one before, down to the nearest it comes; the two about its size show, one handing over
## to the next as it comes nearer ([method Air.looks_from]). The coarsest is for one this far off what it looks at, or farther
## (m).
const CLOSER := 4.0
const CLOSER_FROM := 1.0
const CLOSER_MOST := 8
const DRAFT_GUST := 0.6
const DRAFT_STEADY := 0.1
const MAX_FOG := 3
const MAX_MOTES := 40
const MAX_MOTES_ALL := 96
const MAX_LIGHTS := 12
const MAX_PARTICLES := 2400
## The time a moment's particles are born over, when the moment is an instant (seconds).
const BIRTH := 0.12

## A mote's light is for the fog: [constant MOTE_LIGHT] is what the fog round it sees at full brightness and middle glow (the
## color bleeding through), and a surface sees [constant MOTE_TINT] of that. A brighter light this small a few centimeters off the
## cloth blooms into a blot many times the mote's size.
const MOTE_LIGHT := 0.03
const MOTE_TINT := 1.0 / 15.0
## How far a mote keeps above the top of anything it flies over (the stage's `occluders`: the table,
## the things on it) - a lit one further, so its light never burns a spot (meters) - and how that floor
## falls away round a thing's edge: a cone rounded over its top ([constant FLOOR_ROUND], meters),
## falling [constant FLOOR_SLOPE] meters a meter out - so a mote is lifted over a thing as it comes near
## and never rises or drops faster than it crosses: never through it, never in a jump.
const CLEAR := 0.004
const LIT_CLEAR := 0.04
const FLOOR_SLOPE := 1.0
const FLOOR_ROUND := 0.05
## A fly's flight ([method _flight_plan]): planned over [constant ZIG_PLAN] seconds and looped, between
## spots up to [constant ZIG_REACH] wander steps from where it is about, flown at about
## [constant ZIG_SPEED] (m/s, at speed 1); [constant ZIG_STOPS] of its legs end in a moment's stop, the
## rest turning sharply and flying on - and the shutter a dark speck smears over as it zips (seconds: a
## bright day's, short, so a zipping fly is a dark dash and not a gray smudge).
const ZIG_PLAN := 240.0
const ZIG_REACH := 3.0
const ZIG_SPEED := 1.2
const ZIG_STOPS := 0.15
## The share of leavings that are off into the distance - away from the camera, shrinking as they go
## (a dark speck blurring too) - rather than out of a side of the picture: a fly's, each time it
## leaves, and any other mote's.
const AWAY_DEEP := 0.4
## A fly's legs: flown through, still (a hover or a stop), a slow drift, and gone out of the picture.
const LEG_FLY := 0
const LEG_STILL := 1
const LEG_DRIFT := 2
const LEG_OUT := 3
const SPECK_SHUTTER := 1.0 / 500.0
## In a wind ([method _blown]): the share of the wind it beats that a flier still gives way to (none holds
## perfectly still in a breeze); how far the eddies toss what rides the air, a second of their churn at
## most [constant TOSS] meters; and the stretch of air a carried mote goes round in ([method _stretch]) -
## the picture at its depth, this much wider, and a little more - faded out and in at its ends.
const GIVE := 0.12
const TOSS := 0.12
const WRAP := 1.15
const WRAP_MORE := 0.15


## ...in the air [param air] of some places ([member NamedPlaces.air]), each stretch by what it is `about`.
static func language(air: Dictionary, moments: Dictionary) -> String:
	var about := {}
	for r: String in air:
		about[r] = String((air[r] as Dictionary)["about"])
	return describe(about, moments)


## The vocabulary, as an agent reads it. [param regions] and [param moments] are the host's names:
## where an effect may be, and when a burst may happen - each with a few words about it.
static func describe(regions: Dictionary, moments: Dictionary) -> String:
	var lines := PackedStringArray()
	lines.append("KINDS (an effect's `kind`):")
	for k: Variant in KINDS:
		lines.append("- %s: %s" % [k, KINDS[k]])
	lines.append("")
	lines.append("WHERE an effect is (`where`, for fog and motes):")
	for r: Variant in regions:
		lines.append("- \"%s\": %s" % [r, String(regions[r])])
	lines.append("- \"%s\": the air round the camera itself, as full wherever it looks - motes that only drift (dust), with a \"draft\" 0-1: how much a wind carries them" % AROUND)
	lines.append("")
	lines.append("FOG: {\"name\", \"kind\": \"fog\", \"where\", \"color\", \"density\" 0-1 (a whisper of haze to a thick bank), \"rolls\" 0-1 (how much it billows and turns over), \"drift\" -1..1 (its slow drift in still air, left to right - in the light's wind it rolls along with that instead), \"height\" (centimeters it reaches above its floor), \"grain\" (centimeters: the size of its swirls), \"glow\" 0-1 (light of its own, for fog that should show without a light in it)}.")
	lines.append("")
	lines.append("MOTES: {\"name\", \"kind\": \"motes\", \"look\", \"where\", \"count\" 1-%d, \"colors\" [\"#rrggbb\", ...] (each mote takes one), \"size\" (millimeters: the look's own unless given, kept within its range), \"glow\" 0-1 (how bright - for a dark look, how dark - within the look's range), \"speed\" 0-1, \"away\" 0-1 (how much of the time each is gone from the scene), \"light\" true or false (a lit mote glows in the fog round it and tints what it passes; a dark one never does)}. In the light's wind dust, snow and embers are carried through the shot, and pixies, fireflies, wisps and flies hold their place against it until a gust too strong for them pushes them off a while. Looks, each with its size and the sizes it can be:" % MAX_MOTES)
	for k: Variant in MOTES:
		var mo: Dictionary = MOTES[k]
		lines.append("- %s: %s (%s mm, %s to %s)" % [k, String(mo["about"]), _mm(float(mo["size"])),
			_mm((mo["sizes"] as Vector2).x), _mm((mo["sizes"] as Vector2).y)])
	lines.append("")
	lines.append("BURSTS: {\"name\", \"kind\": \"burst\", \"look\", \"on\" (the moment), \"colors\" [\"#rrggbb\", ...], \"count\", \"size\" (millimeters, within the look's range), \"speed\" 0-1, \"spread\" (degrees round the way they are thrown), \"life\" (seconds), \"glow\" 0-1 (within the look's range), \"which\" (the times its moment happens it marks: \"every\", \"first\", \"last\", or a list like [2] counted in the order they happen - a moment that comes with every card is marked at every card unless this says otherwise)}. Looks, each with its size and the sizes it can be:")
	for k: Variant in BURSTS:
		var bo: Dictionary = BURSTS[k]
		lines.append("- %s: %s (%s mm, %s to %s)" % [k, String(bo["about"]), _mm(float(bo["size"])),
			_mm((bo["sizes"] as Vector2).x), _mm((bo["sizes"] as Vector2).y)])
	lines.append("")
	lines.append_array(Drifts.describe())
	lines.append("")
	lines.append("MOMENTS a burst can be `on`:")
	for m: Variant in moments:
		lines.append("- \"%s\": %s" % [m, String(moments[m])])
	lines.append("")
	lines.append("At most %d effects, %d of them fog and %d drifts; leave out any field to take the look's own."
		% [MAX_EFFECTS, MAX_FOG, Drifts.MAX_DRIFTS])
	return "\n".join(lines)


# --- sanitizing -----------------------------------------------------------------------------

## Whatever an agent wrote, as something [method build] can make: known kinds, looks, regions and
## moments only, every number in range, every color a color (the [param palette]'s when none is
## given). [param regions] and [param moments] are the host's names. Unknown entries are dropped.
static func sanitize(raw: Variant, palette: Array, regions: Array, moments: Array) -> Array:
	var out: Array = []
	var fogs := 0
	var layers := 0
	var motes := 0
	var drifts := 0
	var pal: Array = palette if not palette.is_empty() else ["#ffe9a8"]
	for e: Variant in (raw if raw is Array else []):
		if out.size() >= MAX_EFFECTS:
			break
		if not (e is Dictionary):
			continue
		var d: Dictionary = e
		var kind := String(d.get("kind", "")).strip_edges().to_lower()
		var fx := {"kind": kind, "name": Props._text(d.get("name", kind), 80)}
		match kind:
			"fog":
				if fogs >= MAX_FOG:
					continue
				var where := _pick(d.get("where", ""), regions)
				if where.is_empty():
					continue
				fogs += 1
				fx["where"] = where
				fx["color"] = Props._color(d.get("color", ""), String(pal[pal.size() - 1]))
				fx["density"] = Props._num(d.get("density"), 0.35, 0.0, 1.0)
				fx["rolls"] = Props._num(d.get("rolls"), 0.5, 0.0, 1.0)
				fx["drift"] = Props._num(d.get("drift"), 0.2, -1.0, 1.0)
				fx["height"] = Props._num(d.get("height"), 25.0, 1.0, 200.0)
				fx["grain"] = Props._num(d.get("grain"), 25.0, 3.0, 200.0)
				fx["glow"] = Props._num(d.get("glow"), 0.0, 0.0, 1.0)
				for k: Variant in FOG_MORE:
					if d.has(k):
						var r: Vector3 = FOG_MORE[k]
						fx[k] = Props._num(d[k], r.x, r.y, r.z)
				if FOG_SHAPES.has(String(d.get("shape", ""))):
					fx["shape"] = String(d["shape"])
			"layer":
				if layers >= FogLayers.MOST:
					continue
				var where := _pick(d.get("where", ""), regions)
				if where.is_empty():
					continue
				layers += 1
				fx = FogLayers.sanitize(d, where, String(pal[pal.size() - 1]))
			"motes":
				var look := String(d.get("look", "")).strip_edges().to_lower()
				var where := _pick(d.get("where", ""), regions)
				if not MOTES.has(look):
					continue
				var base: Dictionary = MOTES[look]
				var lit := Props._flag(d.get("light"), bool(base["light"])) and String(base["shape"]) != "speck"
				var adrift := drifts(base, lit)
				# round the camera: motes that only drift
				if adrift and d.get("where") is String and String(d["where"]).strip_edges().to_lower() == AROUND:
					where = AROUND
					fx["draft"] = Props._num(d.get("draft"), 0.0, 0.0, 1.0)
				if where.is_empty():
					continue
				var n := int(Props._num(d.get("count"), 8.0, 1.0, float(MAX_ADRIFT if adrift else MAX_MOTES)))
				if not adrift:
					n = mini(n, MAX_MOTES_ALL - motes)
				if n <= 0:
					continue
				if not adrift:
					motes += n
				fx["look"] = look
				fx["where"] = where
				fx["count"] = n
				fx["colors"] = _colors(d.get("colors", d.get("color")), [String(base["color"])])
				# (down to nothing: a look's `sizes` are what reads as that look, an agent's guide, never a floor)
				fx["size"] = Props._num(d.get("size"), float(base["size"]), 0.0, (base["sizes"] as Vector2).y)
				fx["glow"] = Props._num(d.get("glow"), 0.5, 0.0, 1.0)
				fx["speed"] = Props._num(d.get("speed"), 0.5, 0.0, 1.0)
				fx["away"] = Props._num(d.get("away"), 0.3, 0.0, 0.9)
				# a dark speck carries no light
				fx["light"] = lit
			"burst":
				var look := String(d.get("look", "")).strip_edges().to_lower()
				var on := _pick(d.get("on", ""), moments)
				if not BURSTS.has(look) or on.is_empty():
					continue
				var base: Dictionary = BURSTS[look]
				fx["look"] = look
				fx["on"] = on
				fx["colors"] = _colors(d.get("colors", d.get("color")), [String(base["color"])])
				fx["count"] = int(Props._num(d.get("count"), float(base["count"]), 1.0, 400.0))
				fx["size"] = Props._num(d.get("size"), float(base["size"]), (base["sizes"] as Vector2).x,
					(base["sizes"] as Vector2).y)
				fx["speed"] = Props._num(d.get("speed"), 0.5, 0.0, 1.0)
				fx["spread"] = Props._num(d.get("spread"), float(base["spread"]), 0.0, 180.0)
				fx["life"] = Props._num(d.get("life"), float(base["life"]), 0.15, 6.0)
				fx["glow"] = Props._num(d.get("glow"), 0.6, 0.0, 1.0)
				fx["which"] = _which(d.get("which", "every"))
			"drift":
				if drifts >= Drifts.MAX_DRIFTS:
					continue
				fx = Drifts.sanitize(d)
				if fx.is_empty():
					continue
				drifts += 1
			_:
				continue
		out.append(fx)
	return out


## Whether motes of look [param look] (a [constant MOTES] row), carrying a light or not ([param lit]), only drift - wander about
## their homes, never rising, falling, blinking or zig-zagging, and carrying no light - so the GPU can pose them ([constant
## MAX_ADRIFT]) where nothing else moves them (no wind, no visits).
static func drifts(look: Dictionary, lit: bool) -> bool:
	return String(look["flight"]) == "drift" and float(look["rise"]) == 0.0 and float(look["blink"]) == 0.0 and not lit \
		and String(look["shape"]) != "speck"


## Which times a moment happens a burst marks, made safe: "every", "first", "last", or a list of times
## counted from 1 in the order they happen.
static func _which(v: Variant) -> Variant:
	if v is Array:
		var nums: Array = []
		for x: Variant in v:
			if (x is float or x is int) and int(x) >= 1 and not nums.has(int(x)) and nums.size() < 12:
				nums.append(int(x))
		return nums if not nums.is_empty() else "every"
	if v is float or v is int:
		return [int(v)] if int(v) >= 1 else "every"
	var w := String(v if v is String else "").strip_edges().to_lower()
	return w if w in ["first", "last"] else "every"


## The times of [param moments] a burst marks ([method _which]).
static func picked(moments: Array, which: Variant) -> Array:
	if which is Array:
		var out: Array = []
		for i in moments.size():
			if (which as Array).has(i + 1):
				out.append(moments[i])
		return out
	match String(which):
		"first":
			return moments.slice(0, 1)
		"last":
			return moments.slice(moments.size() - 1) if not moments.is_empty() else []
	return moments


## [param n] of mote look [param look], as a report writes it: "1 pixie", "7 flies".
static func count_of(look: String, n: int) -> String:
	if n == 1:
		return "1 " + look
	var ies := look.length() > 1 and look.ends_with("y") and not "aeiou".contains(look[look.length() - 2])
	return "%d %s" % [n, look.left(-1) + "ies" if ies else look + "s"]


## Millimeters as the vocabulary writes them: whole above ten, one decimal below.
static func _mm(v: float) -> String:
	return str(roundi(v)) if v >= 10.0 or is_equal_approx(v, roundf(v)) else str(snappedf(v, 0.1))


## [param v] as one of [param names] (case and spaces forgiven), or "".
static func _pick(v: Variant, names: Array) -> String:
	var s := String(v).strip_edges().to_lower() if v is String else ""
	for n: Variant in names:
		if String(n).to_lower() == s:
			return String(n)
	return ""


static func _col(s: String) -> Color:
	return Color.html(s.strip_edges()) if Props._is_color(s) else Color(0.8, 0.8, 0.8)


static func _colors(v: Variant, fallback: Array) -> Array:
	var out: Array = []
	for c: Variant in (v if v is Array else ([v] if v is String else [])):
		if Props._is_color(c):
			out.append(String(c).strip_edges())
	return (out if not out.is_empty() else fallback).slice(0, 8)


# --- the stage it is built on ---------------------------------------------------------------

## The environment's volumetric fog, on for a scene with fog in it ([param on]) and off otherwise:
## the volumes alone make it (no fog everywhere), over the few meters a tabletop scene spans.
static func fog_environment(env: Environment, on: bool) -> void:
	env.volumetric_fog_enabled = on
	if not on:
		return
	env.volumetric_fog_density = 0.0
	env.volumetric_fog_albedo = Color(1, 1, 1)
	env.volumetric_fog_emission = Color(0, 0, 0)
	env.volumetric_fog_anisotropy = 0.35
	env.volumetric_fog_length = 7.0
	env.volumetric_fog_detail_spread = 2.0
	env.volumetric_fog_gi_inject = 0.0
	env.volumetric_fog_ambient_inject = 0.6
	env.volumetric_fog_sky_affect = 0.0
	env.volumetric_fog_temporal_reprojection_enabled = true
	env.volumetric_fog_temporal_reprojection_amount = 0.8


## Build [param effects] (sanitized) for a host whose [param stage] is `{regions: {name: AABB}, camera: Transform3D, fov: float
## (the frame's short side, degrees: [method Cameras.lens]), aspect: float, occluders: [AABB], sharp: Vector2, defocus: float,
## deep: float, around: bool}` - the occluders being what stands in the air (a table, the things on it); `sharp` the depths the
## lens has in focus (meters along its axis), `defocus` how fast a thing past them blurs (its blur, a share of the frame's width,
## is `defocus` times the difference of the reciprocal depths), `deep` how far the air goes before the room's picture, and
## `around` a camera that turns round the scene: each mote's home anywhere in its region, never only where this one picture sees.
## [param seed] varies everything sampled. An [Air] to add to the scene and tick.
##
## The Environment's light in the air is built here too ([method Surroundings.rays]): a `shafts` effect is a shafts element's
## properties ([LightShafts]) and a `beams` one a beams element's ([StageBeams]), each with its `seed` and `key`, laid out by the
## stage's `toward` (the way to the scene's light), `over` (the boxes they land on), `reach` (m) and `ray_color` (a shaft's where
## its own is unset) - all under the air's root, each element's level its own ([method Air.tick]).
static func build(effects: Array, stage: Dictionary, seed: int) -> Air:
	var air := Air.new()
	air.root = Node3D.new()
	air.root.name = "Air"
	air.stage = stage
	var wind: Dictionary = stage.get("wind", {}) if stage.get("wind") is Dictionary else {}
	air.wind = wind if Winds.blows(wind) else {}
	# the wind that reaches what has a draft: the scene's own, else as much of the Environment's as gets in (`draft`)
	if not air.wind.is_empty():
		air.draft_wind = air.wind
		air.draft_share = 1.0
	else:
		air.take_draft(stage.get("draft", {}) if stage.get("draft") is Dictionary else {})
		air.ebb = stage.get("ebb") as Ebb
	var lights := 0
	var shafts: Array = []
	var beams: Array = []
	var layers: Array = []
	for i in effects.size():
		var fx: Dictionary = effects[i]
		var salt := hash([seed, i, String(fx.get("name", ""))])
		match String(fx["kind"]):
			"fog":
				air.fogs.append(_fog(fx, stage, air.root, salt))
			"layer":
				layers.append(fx)
			"motes":
				var m := _motes(fx, stage, salt, air.root, MAX_LIGHTS - lights)
				lights += (m["lights"] as Array).size()
				air.motes.append(m)
				# MORE THAN THE CPU AFFORDS: motes that visit, ride the wind or carry a light are posed here, MAX_MOTES of them;
				# the rest of their count drift round them on the GPU, as they would with nothing moving them - so how many a host
				# asks for is how thick the air is, never a few dozen whatever it says
				var look: Dictionary = MOTES[String(fx["look"])]
				var rest := mini(int(fx["count"]) - MAX_MOTES, MAX_ADRIFT)
				if not bool(m["drifting"]) and rest > 0 and drifts(look, false):
					var more := fx.duplicate(true)
					more["count"] = rest
					more["light"] = false
					more["away"] = 0.0
					air.motes.append(_motes(more, stage, hash([salt, "more"]), air.root, 0, true))
			"burst":
				air.bursts.append(_burst(fx, salt, air.root))
			"drift":
				var pop := Drifts.build(fx, stage, salt, air.root)
				air.drifts.append(pop)
				air.drift_states.append(pop["state"])
			"shafts":
				shafts.append(fx)
			"beams":
				beams.append(fx)
	if not layers.is_empty():
		air.layers = FogLayers.build(layers, stage, air.root, hash([seed, "layers"]))
	if not shafts.is_empty() or not beams.is_empty():
		var toward: Vector3 = stage["toward"]
		LightShafts.build(shafts, stage.get("ray_color", Color.WHITE), toward, stage["over"], float(stage["reach"]), air.root)
		if not beams.is_empty():
			StageBeams.build(beams, toward, stage["over"], float(stage["reach"]), air.root)
	return air


## The host's region [param name]: `{box: AABB, floor: the height fog lies on, sight: how much of it a
## line of sight crosses, meters}` - a bare AABB is a box with its bottom for floor.
static func _info(stage: Dictionary, name: String) -> Dictionary:
	var r: Variant = (stage.get("regions", {}) as Dictionary).get(name)
	if r is AABB:
		return {"box": r, "floor": (r as AABB).position.y, "sight": maxf((r as AABB).size.z, 0.05), "motes": r}
	if r is Dictionary and (r as Dictionary).get("box") is AABB:
		var box: AABB = (r as Dictionary)["box"]
		return {"box": box, "floor": float((r as Dictionary).get("floor", box.position.y)),
			"sight": float((r as Dictionary).get("sight", maxf(box.size.z, 0.05))),
			"motes": (r as Dictionary)["motes"] if (r as Dictionary).get("motes") is AABB else box}
	var dflt := AABB(Vector3(-0.5, 0.0, -0.5), Vector3(1.0, 0.3, 1.0))
	return {"box": dflt, "floor": 0.0, "sight": 1.0, "motes": dflt}


static func _region(stage: Dictionary, name: String) -> AABB:
	return _info(stage, name)["box"]


static func _fog(fx: Dictionary, stage: Dictionary, root: Node3D, salt: int) -> Dictionary:
	var info := _info(stage, String(fx["where"]))
	var box: AABB = info["box"]
	var vol := FogVolume.new()
	vol.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
	vol.size = box.size
	vol.position = box.get_center()
	var mat := ShaderMaterial.new()
	mat.shader = FOG_SHADER
	var c := _col(String(fx["color"]))
	# a Color, so the shader's source_color takes it from sRGB (a Vector3 would be read as linear)
	mat.set_shader_parameter("color", c)
		# The density an agent writes is how much the fog hides, looked through: 0-1 over the stretch a line of sight crosses
		# there (its `sight`), so a layer two centimeters thick and a bank three meters deep at one density look as thick as each
		# other. The fog's swirls fill about half of it.
	var hides := 0.9 * float(fx["density"])
	var more := func(k: String) -> float: return float(fx.get(k, (FOG_MORE[k] as Vector3).x))
	var shape := String(fx.get("shape", "billows"))
	var settle := float(more.call("settle"))
	var through := float(more.call("sight"))
	if through > 0.0:
		# Looked through its own depth (a low layer looked down through), as thick as its profile and its shape leave it
		mat.set_shader_parameter("density", -log(1.0 - hides) / maxf(minf(through, float(info["sight"])), 0.02)
			/ fog_profile(settle) / float((FOG_SHAPES[shape] as Dictionary)["fill"]))
	else:
		mat.set_shader_parameter("density", -log(1.0 - hides) / maxf(float(info["sight"]), 0.02) / 0.45)
	mat.set_shader_parameter("rolls", float(fx["rolls"]))
	# Its own slow drift in still air; in a wind it goes with the wind ([member Air.wind]), rising as slowly
	var blown := Winds.blows(stage.get("wind", {}))
	mat.set_shader_parameter("wind", Vector3(0.0, 0.012, 0.0) if blown \
		else Vector3(float(fx["drift"]) * 0.12, 0.012, -0.02 * absf(float(fx["drift"]))))
	var a := deg_to_rad(float(more.call("turn")))
	var way := Vector3(cos(a), 0.0, sin(a))
	var pace := maxf(float(more.call("pace")), 1.0)
	mat.set_shader_parameter("settle", settle)
	mat.set_shader_parameter("shape", FOG_SHAPES.keys().find(shape))
	mat.set_shader_parameter("patches", float(more.call("patches")))
	mat.set_shader_parameter("patch_size", float(more.call("patch")))
	mat.set_shader_parameter("way", Vector2(way.x, way.z))
	mat.set_shader_parameter("stretch", float(more.call("stretch")))
	mat.set_shader_parameter("sway", float(more.call("sway")) * FOG_SWAY)
	mat.set_shader_parameter("sway_rate", TAU / pace)
	mat.set_shader_parameter("breathe", float(more.call("breathe")))
	mat.set_shader_parameter("breath_rate", TAU / (pace * FOG_BREATH))
	mat.set_shader_parameter("chaos", float(more.call("chaos")))
	mat.set_shader_parameter("grain", float(fx["grain"]) * 0.01)
	mat.set_shader_parameter("floor_y", float(info["floor"]))
	# a layer thinner than the fog's own grain cannot be seen: a few centimeters at least
	mat.set_shader_parameter("height", maxf(float(fx["height"]) * 0.01, 0.05))
	mat.set_shader_parameter("glow", float(fx["glow"]) * 0.6)
	mat.set_shader_parameter("edge", clampf(minf(box.size.x, box.size.z) * 0.25, 0.04, 0.4))
	vol.material = mat
	root.add_child(vol)
	# its own wind, gusting (none where the light's wind carries it): each gust's phase its number's
	var r := RandomNumberGenerator.new()
	r.seed = hash([salt, "fog gusts"])
	var gusts: Array = []
	for i in FOG_GUSTS.size():
		var g: Array = FOG_GUSTS[i]
		var share := float(g[1]) * (float(more.call("chaos")) if i == FOG_GUSTS.size() - 1 else 1.0)
		gusts.append([TAU / float(g[0]), share, r.randf() * TAU])
	var run := {"way": way, "speed": 0.0 if blown else float(more.call("wind")) * FOG_WIND, "gusts": float(more.call("gusts")),
		"waves": gusts}
	return {"fx": fx, "node": vol, "mat": mat, "run": run}


## How far a fog's own wind ([param run], as [method _fog] keeps it) has carried it by show time [param t] (m): its speed, coming
## and going by its gusts - a sum of waves whose shares add to one, so at the lull it is still, never blown back - in closed form,
## so a scrub and a render see it where it is.
static func fog_run(run: Dictionary, t: float) -> Vector3:
	var speed := float(run.get("speed", 0.0))
	if speed <= 0.0:
		return Vector3.ZERO
	var waves: Array = run["waves"]
	var total := 0.0
	for w: Variant in waves:
		total += float(w[1])
	var gone := t
	var g := float(run["gusts"]) / maxf(total, 1e-6)
	for w: Variant in waves:
		var om := float(w[0])
		var ph := float(w[2])
		gone += g * float(w[1]) * (cos(ph) - cos(om * t + ph)) / om
	return (run["way"] as Vector3) * speed * gone


## A fog's share of its thickness at [param up] of its height, as low lying as [param settle] says (`effect_fog.gdshader`'s
## profile): 0 even to near its top, 0.7 thick to a quarter of it and thinning to its top (a bank's), 1 thinning fast from the
## ground.
static func fog_layer(settle: float, up: float) -> float:
	var h := clampf(up, 0.0, 2.0)
	return (1.0 - smoothstep((1.0 - settle) / 1.2, 1.0, h)) * exp(-5.0 * maxf(settle - 0.7, 0.0) / 0.3 * h)


## The share of a fog's height its profile fills ([method fog_layer] over it, in [constant FOG_PROFILE_STEPS]), so a low lying
## fog's density is made up for its thinning.
static func fog_profile(settle: float) -> float:
	var s := 0.0
	for i in FOG_PROFILE_STEPS:
		s += fog_layer(settle, (float(i) + 0.5) / float(FOG_PROFILE_STEPS))
	return maxf(s / float(FOG_PROFILE_STEPS), 0.02)


## How thick a fog of shape [param shape] ([constant FOG_SHAPES]) is where its noise is [param n] (`v` in the shader: the noise
## and its lift toward the floor) and its bare noise [param bare] (the wisps' ridge): 0 clear to 1 thick. The shader's curves, for
## its picture.
static func fog_activation(shape: String, n: float, bare: float) -> float:
	match shape:
		"smooth":
			return lerpf(0.35, 1.0, smoothstep(0.25, 0.8, n))
		"wisps":
			return smoothstep(0.72, 0.96, 1.0 - absf(2.0 * bare - 1.0) + (n - bare) * 0.5)
		"sharp":
			return smoothstep(0.5, 0.53, n)
		"folds":
			return smoothstep(0.3, 0.55, n) * (0.5 + 0.5 * cos(n * 30.0))
	return smoothstep(0.44, 0.72, n)


## A sprite layer: [param count] quads in one MultiMesh, drawn by [param shader], never culled (its
## sprites are moved by the shader, so its bounds would lie).
static func _sprites(count: int, shader: Shader, root: Node3D) -> Dictionary:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	mm.mesh = q
	mm.instance_count = count
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.custom_aabb = AABB(Vector3(-20, -20, -20), Vector3(40, 40, 40))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mi.material_override = mat
	root.add_child(mi)
	return {"mm": mm, "node": mi, "mat": mat}


# --- motes ------------------------------------------------------------------------------------

## A population of motes: each its own home in view inside its region, its own wander, visits and
## blinking, sampled once from [param salt]; up to [param lights_left] of them carry a light.
static func _motes(fx: Dictionary, stage: Dictionary, salt: int, root: Node3D, lights_left: int, drift := false) -> Dictionary:
	var look: Dictionary = MOTES[String(fx["look"])]
	var box: AABB = _info(stage, String(fx["where"]))["motes"]
	var stage_wind: Dictionary = stage.get("wind", {}) if stage.get("wind") is Dictionary else {}
	# posed on the GPU where it only drifts: no light, no visits, no wind to ride; otherwise on the CPU, as many as it can afford
	var around := String(fx["where"]) == AROUND
	var adrift := drift or around \
		or (drifts(look, bool(fx["light"])) and float(fx.get("away", 0.0)) <= 0.0 and not Winds.blows(stage_wind))
	var n := int(fx["count"]) if adrift else mini(int(fx["count"]), MAX_MOTES)
	if around:
		n = mini(n * AROUND_MORE, MAX_ADRIFT)
	var rng := RandomNumberGenerator.new()
	rng.seed = salt
	var speck := String(look["shape"]) == "speck"
	var layer := _sprites(n, SPECK_SHADER if speck else SPRITE_SHADER, root)
	var mat: ShaderMaterial = layer["mat"]
	mat.set_shader_parameter("posed", not adrift)
	mat.set_shader_parameter("drifting", adrift)
	mat.set_shader_parameter("flicker", float(look["flicker"]))
	mat.set_shader_parameter("shape", int(SHAPES[String(look["shape"])]))
	if speck:
		# its body is a third of its quad, so the quad smears three times as far as the body moves
		mat.set_shader_parameter("stretch", 3.0 * SPECK_SHUTTER)
		mat.set_shader_parameter("sharp", stage.get("sharp", Vector2(0.01, 1000.0)))
		mat.set_shader_parameter("defocus", float(stage.get("defocus", 0.0)))
	var glows: Vector2 = look["glows"]
	mat.set_shader_parameter("glow", lerpf(glows.x, glows.y, float(fx["glow"])))
	var speed := float(look["speed"]) * lerpf(0.35, 1.8, float(fx["speed"]))
	var wander := float(look["wander"])
	var size := float(fx["size"]) * 0.001
	var colors: Array = fx["colors"]
	var each: Array = []
	var lights: Array = []
	var cam: Transform3D = stage.get("camera", Transform3D.IDENTITY)
	var lens := _lens(stage)
	# round the camera: the box before the lens, as the camera sees it (half its width, half its height, how far it reaches)
	var held := Vector3.ZERO
	if around:
		var far := clampf(cam.origin.distance_to(_region(stage, "near").get_center()) * AROUND_REACH, AROUND_FAR.x, AROUND_FAR.y)
		held = Vector3(far * lens.x * AROUND_WIDE, far * lens.y * AROUND_WIDE, far)
		mat.set_shader_parameter("around", held)
		mat.set_shader_parameter("around_near", AROUND_NEAR)
	for i in n:
		# (round the camera, a home is a place in the box: across, up, and before the lens)
		var home := Vector3(rng.randf_range(-held.x, held.x), rng.randf_range(-held.y, held.y),
			-rng.randf_range(AROUND_NEAR, held.z)) if around else _in_view(box, stage, rng)
		# A mote wanders across a share of the picture round a home in it - measured on screen at its own
		# depth, across and up as the camera sees, with a little depth - so a mote past the table stays
		# in the strip of room the camera sees there, and one near the lens does not fill it
		var depth := -home.z if around else maxf(-(cam.affine_inverse() * home).z, 0.1)
		var frame_h := 2.0 * depth * lens.y
		# built here and handed over whole: appended through the dictionary, a packed array grows a copy
		var w := PackedFloat32Array()
		var ph := PackedFloat32Array()
		for k in 8:
			w.append(rng.randf_range(0.05, 0.3) * speed * TAU)
			ph.append(rng.randf() * TAU)
		var m := {
			"home": home,
			"ax": cam.basis.x * 2.0 * depth * lens.x * 0.08 * wander,
			"ay": cam.basis.y * frame_h * 0.05 * wander,
			"az": -cam.basis.z * depth * 0.1 * wander,
			"w": w, "ph": ph,
			"period": rng.randf_range(22.0, 60.0) / maxf(speed, 0.2),
			"off": rng.randf(),
			"exit": _exit_of(home, stage, rng),
			"blink": Vector3(rng.randf_range(2.5, 6.0), rng.randf_range(0.35, 0.9), rng.randf()),
			"seed": rng.randf() * 100.0,
			"lift": rng.randf(),
			"color": _col(String(colors[i % colors.size()])),
			"dart": rng.randf_range(0.6, 1.0) if String(look["flight"]) == "dart" else 0.0,
			"zig": (rng.randi() & 0xFFFFFF) if String(look["flight"]) == "zigzag" else 0,
			"zip": ZIG_SPEED * speed,
		}
		# Some leave into the distance, away from the camera - on dice of their own, so the population's
		# other draws stay as they were
		var deep := RandomNumberGenerator.new()
		deep.seed = hash([salt, i, "deep"])
		if deep.randf() < AWAY_DEEP:
			var far: Variant = _deep_of(stage, deep)
			if far != null:
				m["exit"] = far
		# Its share of the wind ([method _blown]), on dice of its own too: how strong a flier it is against
		# its look's own and how closely it rides the air - and, riding it, the stretch of air it goes round
		var gust := RandomNumberGenerator.new()
		gust.seed = hash([salt, i, "wind"])
		m["strong"] = gust.randf_range(0.6, 1.4)
		m["carry"] = gust.randf_range(0.85, 1.15)
		m.merge(_stretch(home, depth, frame_h, stage))
		if String(look["flight"]) == "zigzag":
			m.merge(_flight_plan(m, look, float(fx["away"]), stage))
		each.append(m)
		var mm: MultiMesh = layer["mm"]
		# the quad holds the mote's halo as well as its core: three times the core's size
		var quad := size * 3.0 * rng.randf_range(0.8, 1.2)
		mm.set_instance_custom_data(i, Color(0, 0, 0, quad))
		if adrift:
			# its home and ways of wandering in its transform, its own number and speed in its custom data: the GPU poses it
			mm.set_instance_transform(i, Transform3D(Basis(m["ax"], m["ay"], m["az"]), home))
			mm.set_instance_custom_data(i, Color(float(m["seed"]), speed, 0.0, quad))
			var lc := (m["color"] as Color).srgb_to_linear()
			mm.set_instance_color(i, Color(lc.r, lc.g, lc.b, 1.0))
		if bool(fx["light"]) and lights.size() < lights_left:
			var l := OmniLight3D.new()
			l.light_color = m["color"]
			# A small light: a glow in the fog round the mote, a tint on what it passes - never a lamp
			l.omni_range = 0.12
			l.omni_attenuation = 2.0
			l.shadow_enabled = false
			l.light_volumetric_fog_energy = 1.0 / MOTE_TINT
			l.light_specular = 0.2
			root.add_child(l)
			lights.append({"light": l, "mote": i})
	# The air's floor is the lowest of the stage's regions (the room's), not this one's: what stands in
	# the air lifts motes over itself, and past a table's edge a mote leaving into the room may go down
	var floor_y := minf(_air_floor(stage), box.position.y)
	var wind: Dictionary = stage.get("wind", {}) if stage.get("wind") is Dictionary else {}
	return {"fx": fx, "look": look, "box": box, "each": each, "layer": layer, "lights": lights, "drifting": adrift,
		"draft": float(fx.get("draft", 0.0)) if around else 0.0,
		"glow": float(fx["glow"]), "away": float(fx["away"]), "under": stage.get("occluders", []),
		"clear": LIT_CLEAR if bool(fx["light"]) else CLEAR, "floor": floor_y,
		"wind": wind if Winds.blows(wind) else {}, "felt": {}}


## The stretch of air a mote at [param home] goes round as it rides the wind ([method _blown]): the
## picture at its depth ([param depth], [param frame_h] tall), seen from above - as wide as the frame
## across, and as deep as the frame's height reaches over the ground looking down - measured along the
## wind's way and across it, [constant WRAP] times that and [constant WRAP_MORE] more, its middle the
## picture's middle at that depth. `{spans: Vector2 (along, across), mid: Vector2 (the home from that
## middle, along and across)}`; `{}` in still air.
static func _stretch(home: Vector3, depth: float, frame_h: float, stage: Dictionary) -> Dictionary:
	var wind: Dictionary = stage.get("wind", {}) if stage.get("wind") is Dictionary else {}
	if not Winds.blows(wind):
		return {}
	var cam: Transform3D = stage.get("camera", Transform3D.IDENTITY)
	var fwd := -cam.basis.z
	var right := Vector2(cam.basis.x.x, cam.basis.x.z).normalized()
	var ahead := Vector2(fwd.x, fwd.z).normalized() if Vector2(fwd.x, fwd.z).length() > 1e-4 else Vector2(0.0, -1.0)
	var wide := frame_h * float(stage.get("aspect", 16.0 / 9.0))
	var deep := frame_h / maxf(-fwd.y, 0.3)
	var d: Vector2 = wind["dir"]
	var side := Vector2(-d.y, d.x)
	var spans := Vector2.ZERO
	for k in 2:
		var u := d if k == 0 else side
		spans[k] = (absf(u.dot(right)) * wide + absf(u.dot(ahead)) * deep) * WRAP + WRAP_MORE
	var mid := cam.origin + fwd * depth
	var off := Vector2(home.x - mid.x, home.z - mid.z)
	return {"spans": spans, "mid": Vector2(off.dot(d), off.dot(side))}


## A home for a mote, spread over the picture rather than the region's volume: a spot on screen, and a
## depth along that line of sight where it is inside [param box], nearer than anything the stage
## `occluders` put in its way (a table), not past where the air ends (`deep`: the room's picture is
## there) and not right at the lens - so motes are where they can be seen, as many near as far. Tried a
## few times before taking the middle of the box.
static func _in_view(box: AABB, stage: Dictionary, rng: RandomNumberGenerator) -> Vector3:
	var cam: Transform3D = stage.get("camera", Transform3D.IDENTITY)
	if bool(stage.get("around", false)):
		# a camera that turns: anywhere in the region, never right at the lens
		for i in 64:
			var p := box.position + Vector3(rng.randf(), rng.randf(), rng.randf()) * box.size
			if p.distance_to(cam.origin) > AROUND_CLEAR:
				return p
		return box.get_center()
	var lens := _lens(stage)
	for i in 64:
		var sx := rng.randf_range(0.06, 0.94)
		var sy := rng.randf_range(0.03, 0.92)
		var dir := (cam.basis * Vector3((sx * 2.0 - 1.0) * lens.x, (1.0 - sy * 2.0) * lens.y, -1.0)).normalized()
		var span := _ray_box(cam.origin, dir, box)
		var near := maxf(span.x, 0.2)
		var far := minf(span.y, float(stage.get("deep", INF)) / maxf(dir.dot(-cam.basis.z), 0.1))
		for o: Variant in stage.get("occluders", []):
			var hit := _ray_box(cam.origin, dir, o as AABB)
			if hit.x <= hit.y and hit.x > 0.0:
				far = minf(far, hit.x - 0.01)
		if far > near:
			return cam.origin + dir * rng.randf_range(near, far)
	return box.get_center()


## Where a ray from [param from] along [param dir] is inside [param box]: (entering, leaving) distances,
## the first larger than the second when it misses.
static func _ray_box(from: Vector3, dir: Vector3, box: AABB) -> Vector2:
	var t0 := -INF
	var t1 := INF
	for a in 3:
		var o := from[a]
		var d := dir[a]
		var lo := box.position[a]
		var hi := box.end[a]
		if absf(d) < 1e-9:
			if o < lo or o > hi:
				return Vector2(1.0, -1.0)
			continue
		var ta := (lo - o) / d
		var tb := (hi - o) / d
		t0 = maxf(t0, minf(ta, tb))
		t1 = minf(t1, maxf(ta, tb))
	return Vector2(t0, t1) if t1 >= maxf(t0, 0.0) else Vector2(1.0, -1.0)


## Whether something at [param p] is behind one of the stage's `occluders` from the camera.
static func _hidden(stage: Dictionary, p: Vector3) -> bool:
	var eye: Vector3 = (stage.get("camera", Transform3D.IDENTITY) as Transform3D).origin
	for o: Variant in stage.get("occluders", []):
		if (o as AABB).intersects_segment(eye, p.lerp(eye, 0.002)):
			return true
	return false


## Where a mote goes when it leaves: well out of the picture, to one side and up.
static func _exit_of(home: Vector3, stage: Dictionary, rng: RandomNumberGenerator) -> Vector3:
	var cam: Transform3D = stage.get("camera", Transform3D.IDENTITY)
	# Off to a side and up: away from the camera would keep it in a picture that widens with distance
	var side := cam.basis.x * (1.0 if rng.randf() < 0.5 else -1.0)
	var dir := (side + Vector3.UP * rng.randf_range(0.2, 0.7)).normalized()
	var out := home
	for i in 24:
		out = home + dir * (0.3 + 0.25 * float(i))
		var s: Variant = _screen(stage, out)
		if s == null or (s as Vector2).x < -0.15 or (s as Vector2).x > 1.15 or (s as Vector2).y < -0.15 or (s as Vector2).y \
			> 1.15:
			break
	return out


## Where a mote goes when it flies off into the distance: a spot on screen past everything that stands
## (a camera looking down at a table sees past it only near the top of the picture), as deep as the
## air goes (`deep`, meters along the camera's axis) or down to the air's floor - so on its way it
## shrinks and, a dark speck, blurs away past the lens's sharp band ([method speck_ink]). Null when no
## line of sight gets past what stands.
static func _deep_of(stage: Dictionary, rng: RandomNumberGenerator) -> Variant:
	var cam: Transform3D = stage.get("camera", Transform3D.IDENTITY)
	var lens := _lens(stage)
	var deep := float(stage.get("deep", 6.0))
	var floor_y := _air_floor(stage) + 0.05
	for i in 96:
		var dir := (cam.basis
			* Vector3(rng.randf_range(-0.9, 0.9) * lens.x, rng.randf_range(-0.2, 0.95) * lens.y, -1.0)).normalized()
		var reach := deep / maxf(dir.dot(-cam.basis.z), 0.1)
		if dir.y < 0.0 and cam.origin.y > floor_y:
			reach = minf(reach, (floor_y - cam.origin.y) / dir.y)
		if reach * dir.dot(-cam.basis.z) < deep * 0.5:
			continue
		var clear := true
		for o: Variant in stage.get("occluders", []):
			var hit := _ray_box(cam.origin, dir, o as AABB)
			clear = clear and not (hit.x <= hit.y and hit.x > 0.0 and hit.x < reach)
		if clear:
			return cam.origin + dir * reach
	return null


## The air's floor: the lowest of the stage's regions (a room's floor), which no mote goes under.
static func _air_floor(stage: Dictionary) -> float:
	var floor_y := INF
	for r: Variant in (stage.get("regions", {}) as Dictionary):
		floor_y = minf(floor_y, (_info(stage, String(r))["box"] as AABB).position.y)
	return floor_y if floor_y < INF else 0.0


## How much of a dark speck whose body is [param size] across (meters) shows at [param pos]: all of it
## in the lens's sharp band (the stage's `sharp`), less as it blurs past it (`defocus`) - the speck
## shader's own reckoning, without the shutter's smear.
static func speck_ink(stage: Dictionary, pos: Vector3, size: float) -> float:
	var cam: Transform3D = stage.get("camera", Transform3D.IDENTITY)
	var z := maxf(-(cam.affine_inverse() * pos).z, 0.01)
	var sharp: Vector2 = stage.get("sharp", Vector2(0.01, 1000.0))
	var coc := float(stage.get("defocus", 0.0)) * (maxf(0.0, 1.0 / sharp.y - 1.0 / z) + maxf(0.0, 1.0 / z - 1.0 / sharp.x))
	var blur := coc * 2.0 * z * _lens(stage).x
	return pow(size / maxf(size + blur, 1e-6), 2.0)


## Where [param p] is in the picture, 0..1 across and down; null behind the camera.
static func _screen(stage: Dictionary, p: Vector3) -> Variant:
	var cam: Transform3D = stage.get("camera", Transform3D.IDENTITY)
	var l: Vector3 = cam.affine_inverse() * p
	if l.z > -0.01:
		return null
	var k := _lens(stage)
	return Vector2(0.5 + l.x / (-l.z * k.x) * 0.5, 0.5 - l.y / (-l.z * k.y) * 0.5)


## What the stage's camera sees at a distance of one, half across and half up: its `fov` and the `aspect` of the frame it is shown
## in ([method Cameras.lens]).
static func _lens(stage: Dictionary) -> Vector2:
	return Cameras.lens(float(stage.get("fov", 42.0)), float(stage.get("aspect", 16.0 / 9.0)))


## Mote [param m] of a population ([param pop]) at show time [param t]: `{pos, bright, presence}` ([method mote]). Pure.
static func mote_at(pop: Dictionary, m: Dictionary, t: float) -> Dictionary:
	var at := mote(pop, m, t)
	return {"pos": at.pos, "bright": at.bright, "presence": at.presence}


## Where a mote is and how bright ([method mote]): its place, its brightness, and how much of it is here (0 away, 1 here).
class Mote:
	var pos := Vector3.ZERO
	var bright := 1.0
	var presence := 1.0


## Mote [param m] of a population ([param pop]) at show time [param t], as a frame reads it. Pure.
static func mote(pop: Dictionary, m: Dictionary, t: float) -> Mote:
	var look: Dictionary = pop["look"]
	var w: PackedFloat32Array = m["w"]
	var ph: PackedFloat32Array = m["ph"]
	var ax: Vector3 = m["ax"]
	var ay: Vector3 = m["ay"]
	var az: Vector3 = m["az"]
	var box: AABB = pop["box"]
	var zig := String(look["flight"]) == "zigzag"
	var p: Vector3 = m["home"]
	# a fly's patch of the picture moves slowly: its own flight is its motion
	var tw := t * 0.25 if zig else t
	p += ax * (0.65 * sin(w[0] * tw + ph[0]) + 0.35 * sin(w[1] * tw + ph[1])) \
		+ ay * (0.65 * sin(w[2] * tw + ph[2]) + 0.35 * sin(w[3] * tw + ph[3])) \
		+ az * (0.65 * sin(w[4] * tw + ph[4]) + 0.35 * sin(w[5] * tw + ph[5]))
	# A pixie darts: now and then a quick swerve, between long drifts
	var dart := float(m["dart"])
	if dart > 0.0:
		var env := pow(maxf(0.0, sin(w[6] * 0.35 * t + ph[6])), 6.0)
		p += (ax * sin(w[7] * 4.0 * t + ph[7]) + ay * 0.6 * cos(w[7] * 3.1 * t) + az * 0.8 * sin(w[7] * 2.3 * t + ph[6])) * 0.7 \
			* dart * env
	# A fly zig-zags about where it is - and leaves the picture now and then by flying out of it
	var gone := false
	if zig:
		var f := _zigzag(m, t)
		p += f["at"] as Vector3
		gone = bool(f["out"])
	# Rising or falling: up (or down) through the region and round again
	var rise := float(look["rise"])
	if rise != 0.0:
		var span := maxf(box.size.y, 0.05)
		var v := absf(rise) * float(look["speed"]) * 0.08 * (0.7 + 0.6 * float(m["lift"]))
		var u := fposmod(float(m["lift"]) + v * t / span, 1.0)
		p.y = box.position.y + (u if rise > 0.0 else 1.0 - u) * span
	var bright := 1.0
	if rise != 0.0:
		var u2 := fposmod(float(m["lift"]) + absf(rise) * float(look["speed"]) * 0.08 * (0.7 + 0.6 * float(m["lift"])) * t
			/ maxf(box.size.y, 0.05), 1.0)
		bright *= smoothstep(0.0, 0.12, u2) * (1.0 - smoothstep(0.75, 1.0, u2))
	# In the wind: carried along it, or holding its place against it
	if not (pop.get("wind", {}) as Dictionary).is_empty():
		var bl := _blown(pop, m, t)
		p += bl["off"] as Vector3
		bright *= float(bl["fade"])
	# Visits: here for most of its round, then away out of the picture and back (a fly flies its own)
	var away := float(pop["away"])
	var presence := 1.0
	if zig:
		presence = 0.0 if gone else 1.0
	elif away > 0.0:
		var period := float(m["period"])
		var c := fposmod(t / period + float(m["off"]), 1.0)
		var here := 1.0 - away
		var ramp := minf(4.0 / period, here * 0.45)
		presence = smoothstep(0.0, ramp, c) * (1.0 - smoothstep(here - ramp, here, c))
		if rise != 0.0:
			# a rising or falling mote is not off anywhere: it thins out where it is
			bright *= presence
		else:
			var e := presence * presence * (3.0 - 2.0 * presence)
			p = (m["exit"] as Vector3).lerp(p, e)
			bright *= lerpf(0.35, 1.0, presence)
	# Never under its floor - the air's, or the top of what stands under it - a soft floor, which it
	# glides along and lifts off, never stopping or bouncing at it
	var fl := _floor_at(pop, p)
	var soft := 0.012
	var over := (p.y - fl) / soft
	p.y = fl + soft * (over if over > 20.0 else log(1.0 + exp(maxf(over, -40.0))))
	var blink := float(look["blink"])
	if blink > 0.0:
		var b: Vector3 = m["blink"]
		var c2 := fposmod(t / b.x + b.z, 1.0)
		var on := c2 / (b.y / b.x)
		var pulse := sin(PI * on) if on < 1.0 else 0.0
		bright *= lerpf(1.0 - blink, 1.0, 0.04 + 0.96 * pulse * pulse)
	var flicker := float(look["flicker"])
	if flicker > 0.0:
		var s := float(m["seed"])
		bright *= 1.0 - flicker * 0.5 * (0.5 + 0.5 * sin(t * 11.0 + s)) * (0.5 + 0.5 * sin(t * 6.7 + s * 2.3))
	var out := Mote.new()
	out.pos = p
	out.bright = bright
	out.presence = presence
	return out


## What the wind does to mote [param m] of [param pop] at [param t]: `{off: Vector3 (meters, from where it would be in still air),
## fade, strain}`. A look with no `airspeed` rides the air: carried along it ([method Winds.carried], as closely as the mote's
## `carry`) and tossed in the eddy it rides in ([method Winds.eddy], the big swirls); round a stretch of air as wide as the
## picture at its depth and more ([method _stretch], along the wind and across it), so as it goes out of the shot downwind it
## comes in again upwind - faded out and in at the stretch's ends, which lie out of the picture - and the shot keeps about as many
## as it held. A look that flies holds its place against the wind as hard as it can ([method Winds.pushed], its look's `airspeed`
## times its own `strong`): a breeze it beats barely moves it, a gust past it carries it off, and it flies home after; the harder
## it works, the more it trembles (`strain`, 0 at ease to 1 flat out), and the small eddies it does not fight jostle it.
static func _blown(pop: Dictionary, m: Dictionary, t: float) -> Dictionary:
	var wind: Dictionary = pop["wind"]
	var look: Dictionary = pop["look"]
	var home: Vector3 = m["home"]
	var airspeed := float(look.get("airspeed", 0.0)) * float(m["strong"])
	if airspeed <= 0.0:
		var c := Winds.carried(wind, t) * float(m["carry"])
		var d: Vector2 = wind["dir"]
		var side := Vector2(-d.y, d.x)
		var spans: Vector2 = m["spans"]
		var mid: Vector2 = m["mid"]
		# from the stretch's middle, carried and come round: where it is, and how far it was carried
		var r := Vector2(fposmod(mid.x + c.dot(d) + spans.x * 0.5, spans.x) - spans.x * 0.5,
			fposmod(mid.y + c.dot(side) + spans.y * 0.5, spans.y) - spans.y * 0.5)
		var v := Winds.velocity_at(wind, t).length()
		var toss := Winds.eddy(wind, t, home + Vector3(c.x, 0.0, c.y), false) * minf(Winds.TURBULENCE * v, TOSS)
		var flat := d * (r.x - mid.x) + side * (r.y - mid.y)
		return {"off": Vector3(flat.x, 0.0, flat.y) + toss, "strain": 0.0,
			"fade": (1.0 - smoothstep(0.8, 1.0, absf(r.x) / (spans.x * 0.5)))
				* (1.0 - smoothstep(0.8, 1.0, absf(r.y) / (spans.y * 0.5)))}
	var back := float(look["back"])
	var felt: PackedVector2Array = (pop["felt"] as Dictionary).get(t, PackedVector2Array())
	if felt.is_empty():
		felt = Winds.memory(wind, t, back)
	var push := Winds.pushed(felt, back, airspeed, GIVE)
	var now := Winds.velocity_at(wind, t).length()
	var strain := clampf(now / airspeed, 0.0, 1.0)
	var sd := float(m["seed"])
	var tremble := ((m["ax"] as Vector3) * sin(t * 23.0 + sd) + (m["ay"] as Vector3) * cos(t * 19.0 + sd * 1.3)) * 0.1 * strain \
		* strain
	var jostle := Winds.eddy(wind, t, home) * Winds.TURBULENCE * now * GIVE
	return {"off": Vector3(push.x, 0.0, push.y) + tremble + jostle, "strain": strain, "fade": 1.0}


## A fly's flight, planned once and then read by time ([method _zigzag]): [constant ZIG_PLAN] seconds,
## looped (it ends where it began), of zig-zags - legs between spots in its patch of the picture, each
## as long as the way takes at about its own speed (`zip`), with sharp turns between and now and then a
## moment's stop - and among them hovers of a fraction of a second and rarer short drifts (the look's
## `hover` and `drift` shares): a fly is hardly ever still. If it is ever [param away], now and then it
## flies out of the picture, stays gone a while and flies back in somewhere else. `{zt: when each leg
## starts, zp: where, zk: its kind, zb: its bow}`; the last time and place close the loop.
static func _flight_plan(m: Dictionary, look: Dictionary, away: float, stage: Dictionary) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(m["zig"])
	var plan: Array = [[], [], [], []]
	var zip := float(m["zip"])
	var home: Vector3 = m["home"]
	var start := _spot(m, rng)
	var here := start
	var t := 0.0
	while t < ZIG_PLAN:
		var stint := rng.randf_range(3.0, 12.0)
		var end := t + stint
		while t < end:
			var r := rng.randf()
			if r < float(look["hover"]):
				t = _leg(plan, t, here, LEG_STILL, 0.0, rng.randf_range(0.1, 0.4))
			elif r < float(look["hover"]) + float(look["drift"]):
				var to := _spot(m, rng)
				t = _leg(plan, t, here, LEG_DRIFT, rng.randf_range(-0.5, 0.5),
					clampf(here.distance_to(to) / rng.randf_range(0.1, 0.25), 0.4, 1.2))
				here = to
			else:
				for i in rng.randi_range(3, 8):
					var to := _spot(m, rng)
					t = _leg(plan, t, here, LEG_FLY, rng.randf_range(-0.15, 0.15),
						maxf(here.distance_to(to) / (zip * rng.randf_range(0.75, 1.3)), 0.05))
					here = to
					if rng.randf() < ZIG_STOPS:
						t = _leg(plan, t, here, LEG_STILL, 0.0, rng.randf_range(0.05, 0.2))
		if away > 0.0:
			var far: Variant = _deep_of(stage, rng) if rng.randf() < AWAY_DEEP else null
			var out := ((far as Vector3) if far != null else _exit_of(home, stage, rng)) - home
			t = _leg(plan, t, here, LEG_FLY, 0.0, maxf(here.distance_to(out) / zip, 0.05))
			t = _leg(plan, t, out, LEG_OUT, 0.0, stint * away / (1.0 - away) * rng.randf_range(0.6, 1.4))
			here = _spot(m, rng)
			t = _leg(plan, t, out, LEG_FLY, 0.0, maxf(out.distance_to(here) / zip, 0.05))
	t = _leg(plan, t, here, LEG_FLY, 0.0, maxf(here.distance_to(start) / zip, 0.05))
	(plan[0] as Array).append(t)
	(plan[1] as Array).append(start)
	return {"zt": PackedFloat32Array(plan[0]), "zp": PackedVector3Array(plan[1]), "zk": PackedByteArray(plan[2]),
		"zb": PackedFloat32Array(plan[3])}


## One leg onto [param plan]: from [param from] at time [param t], of [param kind], bowed [param bow]
## to one side, lasting [param dur]. When it ends.
static func _leg(plan: Array, t: float, from: Vector3, kind: int, bow: float, dur: float) -> float:
	(plan[0] as Array).append(t)
	(plan[1] as Array).append(from)
	(plan[2] as Array).append(kind)
	(plan[3] as Array).append(bow)
	return t + dur


## A spot in a fly's patch of the picture: up to [constant ZIG_REACH] of its wander steps across, up and
## in depth from where it is about.
static func _spot(m: Dictionary, rng: RandomNumberGenerator) -> Vector3:
	return ((m["ax"] as Vector3) * rng.randf_range(-1.0, 1.0) + (m["ay"] as Vector3) * rng.randf_range(-1.0, 1.0)
		+ (m["az"] as Vector3) * rng.randf_range(-1.0, 1.0)) * ZIG_REACH


## A fly at show time [param t], read off its plan ([method _flight_plan]) - the leg holding the time
## found by a binary search: `{at: where it is from where it is about, out: whether it is gone}`.
static func _zigzag(m: Dictionary, t: float) -> Dictionary:
	var times: PackedFloat32Array = m["zt"]
	var points: PackedVector3Array = m["zp"]
	var tt := fposmod(t, times[times.size() - 1])
	var s := clampi(times.bsearch(tt, false) - 1, 0, times.size() - 2)
	var u := clampf((tt - times[s]) / maxf(times[s + 1] - times[s], 1e-5), 0.0, 1.0)
	var kind: int = (m["zk"] as PackedByteArray)[s]
	var a := points[s]
	var b := points[s + 1]
	# flown through, a leg eases only a little into the turn at its end; a drift glides
	var e := u
	if kind == LEG_FLY:
		e = lerpf(u, u * u * (3.0 - 2.0 * u), 0.35)
	elif kind == LEG_DRIFT:
		e = u * u * u * (u * (u * 6.0 - 15.0) + 10.0)
	var side := (b - a).cross(m["az"] as Vector3).normalized() * (b - a).length()
	var at := a.lerp(b, e) + side * (m["zb"] as PackedFloat32Array)[s] * sin(PI * u)
	# and a buzz, always: a fly is never quite still
	var sd := float(m["seed"])
	at += (m["ax"] as Vector3) * 0.03 * sin(t * 37.0 + sd) + (m["ay"] as Vector3) * 0.04 * sin(t * 29.0 + sd * 1.7)
	return {"at": at, "out": kind == LEG_OUT}


## The floor under [param p] for population [param pop]: the air's (`floor`), or over what stands
## there its top and the population's clearance ([constant CLEAR], [constant LIT_CLEAR]), falling away
## round it ([constant FLOOR_SLOPE], [constant FLOOR_ROUND]) - so the floor never steps.
static func _floor_at(pop: Dictionary, p: Vector3) -> float:
	var fl := float(pop.get("floor", (pop["box"] as AABB).position.y)) + CLEAR
	for b: AABB in pop.get("under", []):
		var out := maxf(maxf(maxf(b.position.x - p.x, p.x - b.end.x), maxf(b.position.z - p.z, p.z - b.end.z)), 0.0)
		fl = maxf(fl, b.end.y + float(pop["clear"]) - FLOOR_SLOPE * (sqrt(out * out + FLOOR_ROUND * FLOOR_ROUND) - FLOOR_ROUND))
	return fl


# --- bursts -----------------------------------------------------------------------------------

static func _burst(fx: Dictionary, salt: int, root: Node3D) -> Dictionary:
	var look: Dictionary = BURSTS[String(fx["look"])]
	var smoke := String(look["shape"]) == "puff"
	var layer := _sprites(1, SMOKE_SHADER if smoke else SPRITE_SHADER, root)
	var mat: ShaderMaterial = layer["mat"]
	mat.set_shader_parameter("posed", false)
	mat.set_shader_parameter("shape", int(SHAPES[String(look["shape"])]))
	var glows: Vector2 = look["glows"]
	mat.set_shader_parameter("glow", lerpf(glows.x, glows.y, float(fx["glow"])))
	mat.set_shader_parameter("gravity", Vector3(0.0, float(look["gravity"]), 0.0))
	mat.set_shader_parameter("drag", float(look["drag"]))
	mat.set_shader_parameter("grow", float(look["grow"]))
	mat.set_shader_parameter("waver", float(look["waver"]))
	mat.set_shader_parameter("twinkle", float(look["twinkle"]))
	mat.set_shader_parameter("stretch", float(look.get("stretch", 0.022)))
		# A puff's edge and how thick it is: smoke torn and billowing; powder a soft round haze, barely there (a torn billow a few
		# millimeters across, lit by the lamp against the dark, draws a little bright star)
	if smoke:
		mat.set_shader_parameter("torn", float(look.get("torn", 1.0)))
		mat.set_shader_parameter("thick", float(look.get("thick", 0.42)))
	(layer["mm"] as MultiMesh).instance_count = 0
	return {"fx": fx, "look": look, "layer": layer, "salt": salt, "planned": ""}


## Births for a burst over its [param moments] (`[{t, dur, path: [[t, Transform3D], ...], from}]`):
## each particle's birth time and place (on the emitter as it was at that time - a point, or the edge
## of a card for `from` "card"), its velocity, color, life and size. Pure: the same moments give the
## same particles. `[{born, pos, vel, color, life, size, seed}]`.
static func births(fx: Dictionary, moments: Array, salt: int) -> Array:
	var look: Dictionary = BURSTS[String(fx["look"])]
	var out: Array = []
	if moments.is_empty():
		return out
	var per := mini(int(fx["count"]), maxi(1, MAX_PARTICLES / moments.size()))
	var speed := float(look["speed"]) * lerpf(0.4, 1.7, float(fx["speed"]))
	var spread := deg_to_rad(float(fx["spread"]))
	var colors: Array = fx["colors"]
	var size := float(fx["size"]) * 0.001
	var life := float(fx["life"])
	for mi in moments.size():
		var mo: Dictionary = moments[mi]
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([salt, mi, snappedf(float(mo["t"]), 0.001)])
		var t0 := float(mo["t"])
		var dur := maxf(float(mo.get("dur", 0.0)), BIRTH)
		var path: Array = mo["path"]
		var card := String(mo.get("from", "point")) == "card"
		for i in per:
			# Most at the start: a burst throws most of itself as its moment begins, and trails off
			var u := (float(i) + rng.randf()) / float(per)
			var born := t0 + dur * pow(u, float(look.get("burst", 2.0)))
			var xf := _along(path, born)
			var local := Vector3.ZERO
			var out_dir := Vector3.UP
			if card:
				# a point on the card's edge (70 x 120 mm, in its own x-z plane), thrown out from it
				var a := rng.randf() * TAU
				var e := Vector2(cos(a) * 0.035, sin(a) * 0.06)
				var k := minf(0.035 / maxf(absf(e.x), 1e-4), 0.06 / maxf(absf(e.y), 1e-4))
				local = Vector3(e.x * minf(k, 1.0), 0.0, e.y * minf(k, 1.0))
				out_dir = (xf.basis * Vector3(local.x, 0.0, local.z)).normalized()
				out_dir = (out_dir + (xf.basis.y.normalized() * (1.0 if rng.randf() < 0.5 else -1.0)) * 0.35).normalized()
			else:
				local = Vector3(rng.randf_range(-1, 1), rng.randf_range(0, 1), rng.randf_range(-1, 1)) * 0.008
				# ...thrown up, or the way its moment's own up points (a spray's mist toward what it is sprayed at)
				out_dir = xf.basis.y.normalized() if xf.basis.y.length() > 1e-6 else Vector3.UP
			var dir := _cone(out_dir, spread, rng)
			var v := dir * speed * rng.randf_range(0.45, 1.15)
			out.append({"born": born, "pos": xf * local, "vel": v,
				"color": _col(String(colors[rng.randi_range(0, colors.size() - 1)])),
				"life": life * rng.randf_range(0.6, 1.2), "size": size * rng.randf_range(0.7, 1.3), "seed": rng.randf()})
	return out


## A particle born of [param p] ([method births]) as its sprite holds it: its place, its velocity in the
## transform's first column, which nothing else uses, and in its second how far [param wind] had carried
## the air when it was born (none in still air, `{}`) - the shader carries it by the air's run since.
static func particle_xform(p: Dictionary, wind: Dictionary) -> Transform3D:
	return particle_xform_of(float(p["born"]), p["pos"], p["vel"], wind)


## [method particle_xform] of a particle born at [param born] at [param pos], thrown at [param vel].
static func particle_xform_of(born: float, pos: Vector3, vel: Vector3, wind: Dictionary) -> Transform3D:
	var c0 := Winds.carried(wind, born) if not wind.is_empty() else Vector2.ZERO
	return Transform3D(Basis(vel, Vector3(c0.x, 0.0, c0.y), Vector3.BACK), pos)


## The emitter at [param t] along [param path] (`[[t, Transform3D], ...]`): between two samples, its
## place and turn eased between them.
static func _along(path: Array, t: float) -> Transform3D:
	if path.size() == 1 or t <= float(path[0][0]):
		return path[0][1]
	for i in range(1, path.size()):
		if t <= float(path[i][0]):
			var a: Array = path[i - 1]
			var b: Array = path[i]
			var u := (t - float(a[0])) / maxf(float(b[0]) - float(a[0]), 1e-6)
			return (a[1] as Transform3D).interpolate_with(b[1] as Transform3D, u)
	return path[path.size() - 1][1]


## A direction within [param spread] (radians) of [param axis].
static func _cone(axis: Vector3, spread: float, rng: RandomNumberGenerator) -> Vector3:
	var ax := axis.normalized()
	var other := Vector3.RIGHT if absf(ax.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD
	var u := ax.cross(other).normalized()
	var w := ax.cross(u)
	var cz := lerpf(1.0, cos(minf(spread, PI)), rng.randf())
	var r := sqrt(maxf(0.0, 1.0 - cz * cz))
	var phi := rng.randf() * TAU
	return (ax * cz + u * r * cos(phi) + w * r * sin(phi)).normalized()


## AIR: an effects scene as built - its fogs, mote populations and bursts - posed from show time.
class Air:
	extends RefCounted

	var root: Node3D
	var stage := {}
	var fogs: Array = []
	var layers := {}                    # its fog lying in layers ([method FogLayers.build]), {} none
	var motes: Array = []
	var bursts: Array = []
	var drifts: Array = []              # what the wind carries ([Drifts])
	var drift_states: Array[Drifts.State] = []    # ...as a frame poses them, one a drift
	var wind := {}                      # the light's wind ([method Winds.plan]) when it wrote one, else {}: still air
	var draft_wind := {}                # the wind that carries what has a draft ([method Effects.build]), and how much gets in
	## The water its motes round the camera go with ([method Ebb.afloat]); null for none.
	var ebb: Ebb = null
	var draft_share := 0.0
	var draft_steady := 1.0             # ...and how much of its breeze blows between gusts


	## The wind that gets in from outside the scene, [param draft] `{wind, share, steady}` ({} none), from now on: an air with
	## no wind of its own takes it as it changes, standing as built.
	func take_draft(draft: Dictionary) -> void:
		if not wind.is_empty():
			return
		var blows: bool = draft.get("wind") is Dictionary and Winds.blows(draft["wind"])
		draft_wind = draft["wind"] if blows else {}
		draft_share = clampf(float(draft.get("share", 0.0)), 0.0, 1.0) if blows else 0.0
		draft_steady = clampf(float(draft.get("steady", 1.0)), 0.0, 1.0)
	var _fog_views: Array = []          # [AirFog] of [member fogs], as [method tick] reads them
	var _burst_mats: Array[ShaderMaterial] = []
	var _mote_views: Variant = null              # [AirMotes] of [member motes], or null: made with the others on the first tick
	var _drafts := false                # whether a wind carries any of them by its draft

	func has_fog() -> bool:
		return not fogs.is_empty()

	## The moments each burst is `on` have changed (or are first known): its particles are born again
	## from [param moments] (`{name: [{t, dur, path, from}]}`) - only where its own moments changed: a
	## time, a length, or the path its emitter rides (a card's pose can move while its moment's time
	## stands).
	func plan(moments: Dictionary) -> void:
		# what lies where a card comes down goes aside first, and what lies where the wash's cards slide
		# is shoved by them ([method Drifts.laid])
		for d: Variant in drifts:
			Drifts.laid(d, moments.get("lay", []), moments.get("sweep", []))
		for b: Dictionary in bursts:
			var fx: Dictionary = b["fx"]
			var mine: Array = Effects.picked(moments.get(String(fx["on"]), []), fx.get("which", "every"))
			var key := str(mine.map(func(m: Dictionary) -> String: return "%.3f/%.3f/%d" % [float(m["t"]), float(m.get("dur", 0.0)), hash(m.get("path", []))]))
			if key == String(b["planned"]):
				continue
			b["planned"] = key
			b["plans"] = int(b.get("plans", 0)) + 1
			var born := Effects.births(fx, mine, int(b["salt"]))
			var mm: MultiMesh = (b["layer"] as Dictionary)["mm"]
			mm.instance_count = born.size()
			for i in born.size():
				var p: Dictionary = born[i]
				mm.set_instance_transform(i, Effects.particle_xform(p, wind))
				# sprite colors are read as linear: an agent's colors are sRGB
				mm.set_instance_color(i, (p["color"] as Color).srgb_to_linear())
				mm.set_instance_custom_data(i, Color(float(p["born"]), float(p["life"]), float(p["seed"]), float(p["size"])))

	## The air as fine as it is at the nearest the eye comes to what it looks at ([param nearest], m): none finer where that is
	## far.
	func comes_near(nearest: float) -> void:
		if _mote_views == null:
			_views_made()
		var many := clampi(ceili(log(CLOSER_FROM / maxf(nearest, 1e-7)) / log(CLOSER)), 0, CLOSER_MOST) if nearest < CLOSER_FROM \
			* 0.1 \
			else 0
		for pop: AirMotes in _mote_views:
			for fine in pop.closer:
				fine.queue_free()
			pop.closer.clear()
			pop.mat.set_shader_parameter("around_shown", 1.0)
			for k in many if pop.around else 0:
				var fine := MultiMeshInstance3D.new()
				fine.multimesh = pop.mm
				fine.custom_aabb = pop.node.custom_aabb
				fine.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var mat := pop.mat.duplicate() as ShaderMaterial
				mat.set_shader_parameter("around_scale", pow(CLOSER, -(k + 1.0)))
				fine.material_override = mat
				fine.visible = false
				root.add_child(fine)
				pop.closer.append(fine)

	## How many finer airs its motes have, and how many of those show now.
	func finer() -> Vector2i:
		var out := Vector2i.ZERO
		for pop: AirMotes in _mote_views if _mote_views != null else []:
			for fine in pop.closer:
				out += Vector2i(1, int(fine.visible))
		return out

	## The eye is [param off] m from what it looks at now: the airs of about that size shown.
	func looks_from(off: float) -> void:
		if _mote_views == null:
			return
		var at := log(CLOSER_FROM / maxf(off, 1e-7)) / log(CLOSER)
		for pop: AirMotes in _mote_views:
			if pop.closer.is_empty():
				continue
			pop.mat.set_shader_parameter("around_shown", clampf(1.0 - at, 0.0, 1.0))
			for k in pop.closer.size():
				var past := at - (k + 1.0)
				var shown := clampf(1.0 - absf(past), 0.0, 1.0) if past < 0.0 or k < pop.closer.size() - 1 else 1.0
				pop.closer[k].visible = shown > 0.0
				(pop.closer[k].material_override as ShaderMaterial).set_shader_parameter("around_shown", shown)

	## Everything as it is at show time [param t]; its shafts and beams each at its share of itself in [param levels] (its `key`
	## -> 0 to 1; one not there whole), hidden at none.
	func tick(t: float, levels := {}) -> void:
		if root != null and root.has_meta("levels"):
			Effects.tick_rays(root, t, levels)
		if _mote_views == null:
			_views_made()
		# The air's run and its speed now, for the fog it rolls and the particles it carries
		var run := Vector3.ZERO
		var vel := Vector3.ZERO
		if not wind.is_empty():
			var c := Winds.carried(wind, t)
			var v := Winds.velocity_at(wind, t)
			run = Vector3(c.x, 0.0, c.y)
			vel = Vector3(v.x, 0.0, v.y)
		for f: AirFog in _fog_views:
			f.mat.set_shader_parameter("show_time", t)
			f.mat.set_shader_parameter("carried", run + Effects.fog_run(f.run, t))
		if not layers.is_empty():
			FogLayers.tick(layers, t, run)
		for bm in _burst_mats:
			bm.set_shader_parameter("show_time", t)
			bm.set_shader_parameter("air_carried", run)
			bm.set_shader_parameter("air_vel", vel)
		for st in drift_states:
			Drifts.tick(st, t)
		var drafted := Vector3.ZERO
		if _drafts:
			var went := Winds.carried_by_breeze(draft_wind, t) * Effects.DRAFT_STEADY * draft_steady \
				+ Winds.stirred(draft_wind, t) * Effects.DRAFT_GUST
			drafted = Vector3(went.x, 0.0, went.y) * draft_share
		var gone := 1.0 - ebb.afloat(t) if ebb != null else 0.0
		for pop: AirMotes in _mote_views:
			if pop.drifting:
				pop.mat.set_shader_parameter("show_time", t)
				pop.mat.set_shader_parameter("thinned", gone if pop.around else 0.0)
				if pop.draft > 0.0 and _drafts:
					pop.mat.set_shader_parameter("air_carried", drafted * pop.draft)
				for fine in pop.closer:
					if fine.visible:
						var its := fine.material_override as ShaderMaterial
						its.set_shader_parameter("show_time", t)
						its.set_shader_parameter("air_carried", drafted * pop.draft)
				continue
			var mm := pop.mm
			var each := pop.each
			var speck := pop.speck
			# The wind a flier feels, once for the population (and a shutter before, for a speck's smear)
			var felt := pop.felt
			felt.clear()
			if pop.feels:
				felt[t] = Winds.memory(pop.wind, t, pop.back)
				if speck:
					felt[t - Effects.SPECK_SHUTTER] = Winds.memory(pop.wind, t - Effects.SPECK_SHUTTER, pop.back)
			var lit := pop.lit
			for i in each.size():
				var m: Dictionary = each[i]
				var at := Effects.mote(pop.pop, m, t)
				var pos := at.pos
				var bright := at.bright
				var basis := Basis.IDENTITY
				if speck:
					# how far it went over the shutter, for its smear: the first column carries it (see the
					# sprite shader)
					var was := Effects.mote(pop.pop, m, t - Effects.SPECK_SHUTTER).pos
					basis = Basis((pos - was) / Effects.SPECK_SHUTTER, Vector3.UP, Vector3.BACK)
				mm.set_instance_transform(i, Transform3D(basis, pos))
				var lc := pop.colors[i]
				mm.set_instance_color(i, Color(lc.r, lc.g, lc.b, bright))
				if lit.has(i):
					var light: OmniLight3D = lit[i]
					light.position = pos
					light.light_energy = MOTE_LIGHT * MOTE_TINT * bright * lerpf(0.4, 1.6, pop.glow)

	## What [method tick] reads of the fogs, the bursts and the motes, typed: made once, from them as they were built.
	func _views_made() -> void:
		_fog_views = []
		for f: Variant in fogs:
			var fv := AirFog.new()
			fv.mat = (f as Dictionary)["mat"]
			fv.run = (f as Dictionary)["run"]
			_fog_views.append(fv)
		_burst_mats = []
		for b: Variant in bursts:
			_burst_mats.append(((b as Dictionary)["layer"] as Dictionary)["mat"])
		var out: Array = []
		_drafts = false
		for p: Variant in motes:
			out.append(AirMotes.of(p))
			_drafts = _drafts or (float((p as Dictionary).get("draft", 0.0)) > 0.0 and not draft_wind.is_empty()
				and draft_share > 0.0)
		_mote_views = out

	func release() -> void:
		if root != null and is_instance_valid(root):
			root.queue_free()
		root = null


## A fog of an [Air] as its tick reads it: its material and how it rolls ([method fog_run]).
class AirFog:
	var mat: ShaderMaterial = null
	var run: Dictionary = {}


## A mote population of an [Air] ([method _motes]) as its tick poses it, typed: made once from the population, which its motes
## are still posed from ([method mote_at]) - the wind they feel each frame kept on it as `felt`.
class AirMotes:
	var pop: Dictionary = {}
	var drifting := false
	var mat: ShaderMaterial = null
	var mm: MultiMesh = null
	var each: Array = []
	var colors := PackedColorArray()   # each mote's color, linear
	var speck := false
	var back := 0.0
	var feels := false                 # in a wind, a look that flies against it
	var wind: Dictionary = {}
	var felt: Dictionary = {}
	var lit: Dictionary = {}           # a mote's index -> its light
	var glow := 0.0
	var draft := 0.0                   # round the camera: how much a wind carries it
	var around := false
	var node: MultiMeshInstance3D = null
	var closer: Array[MultiMeshInstance3D] = []      # ...and the finer airs of it, each finer than the last

	static func of(p: Dictionary) -> AirMotes:
		var out := AirMotes.new()
		var look: Dictionary = p["look"]
		var layer: Dictionary = p["layer"]
		out.pop = p
		out.drifting = bool(p.get("drifting", false))
		out.draft = float(p.get("draft", 0.0))
		out.mat = layer["mat"]
		out.mm = layer["mm"]
		out.node = layer["node"]
		out.around = String((p["fx"] as Dictionary).get("where", "")) == AROUND
		out.each = p["each"]
		for m: Variant in out.each:
			out.colors.append(((m as Dictionary)["color"] as Color).srgb_to_linear())
		out.speck = String(look["shape"]) == "speck"
		out.back = float(look.get("back", 0.0))
		out.wind = p["wind"]
		out.feels = not out.wind.is_empty() and float(look.get("airspeed", 0.0)) > 0.0
		p["felt"] = out.felt
		for l: Variant in p["lights"]:
			out.lit[int((l as Dictionary)["mote"])] = (l as Dictionary)["light"]
		out.glow = float(p["glow"])
		return out


## The shafts and beams under [param root] ([method build]) as they are at show time [param t], each element at its share of
## itself in [param levels] (its `key` -> 0 to 1; one not there is whole), and hidden at none.
static func tick_rays(root: Node3D, t: float, levels: Dictionary) -> void:
	LightShafts.tick(root, t)
	StageBeams.tick(root, t)
	var by: Dictionary = root.get_meta("levels", {})
	for key: Variant in by:
		var lv := clampf(float(levels.get(key, 1.0)), 0.0, 1.0)
		var row: Dictionary = by[key]
		for m: Variant in (row["mats"] as Array):
			(m as ShaderMaterial).set_shader_parameter("strength", float(row["strength"]) * lv)
	if not by.is_empty():
		for n in root.get_children():
			var mi := n as MeshInstance3D
			if mi != null and mi.material_override != null:
				mi.visible = float((mi.material_override as ShaderMaterial).get_shader_parameter("strength")) > 1e-5


## The rules file what is said of a set as it is written is in.
const WRITTEN := "table/as_written."


static func _named(effects: Array, name: String) -> Dictionary:
	for e: Dictionary in effects:
		if String(e.get("name", "")) == name:
			return e
	return {}


## What cannot be used of effect [param e] as written, in the air of [param places] ([param jumps]: a card leaps out there): one
## line each.
static func wrong(e: Dictionary, places: String, jumps: bool) -> PackedStringArray:
	var out := PackedStringArray()
	var kind := String(e.get("kind", "")).strip_edges().to_lower()
	if not KINDS.has(kind):
		out.append(Rules.say(WRITTEN + "air_kind", {"kind": kind, "kinds": ", ".join(PackedStringArray(KINDS.keys()))}))
		return out
	if kind == "fog" or kind == "motes":
		var where := String(e.get("where", "")).strip_edges().to_lower()
		if not NamedPlaces.of(places).air.has(where):
			out.append(Rules.say(WRITTEN + "air_where",
				{"where": where, "places": ", ".join(PackedStringArray(NamedPlaces.of(places).air.keys()))}))
	if kind == "motes" or kind == "burst":
		var look := String(e.get("look", "")).strip_edges().to_lower()
		var looks: Dictionary = MOTES if kind == "motes" else BURSTS
		if not looks.has(look):
			out.append(Rules.say(WRITTEN + "air_look",
				{"look": look, "kind": kind, "looks": ", ".join(PackedStringArray(looks.keys()))}))
		elif e.has("size") and (e["size"] is float or e["size"] is int):
			var r: Vector2 = (looks[look] as Dictionary)["sizes"]
			if float(e["size"]) < r.x or float(e["size"]) > r.y:
				out.append(Rules.say(WRITTEN + "air_size", {"look": look, "least": _mm(r.x), "most": _mm(r.y)}))
		if kind == "motes" and looks.has(look) and String((looks[look] as Dictionary)["shape"]) == "speck" \
			and Props._flag(e.get("light"), false):
			out.append(Rules.say(WRITTEN + "air_speck", {"look": look}))
	if kind == "drift":
		var look := String(e.get("look", "")).strip_edges().to_lower()
		if not Drifts.LOOKS.has(look):
			out.append(Rules.say(WRITTEN + "drift_look",
				{"look": look, "looks": ", ".join(PackedStringArray(Drifts.LOOKS.keys()))}))
		elif e.has("size") and (e["size"] is float or e["size"] is int):
			var r: Vector2 = (Drifts.LOOKS[look] as Dictionary)["sizes"]
			if float(e["size"]) < r.x or float(e["size"]) > r.y:
				out.append(Rules.say(WRITTEN + "drift_size", {"look": look, "least": _mm(r.x), "most": _mm(r.y)}))
		var from := String(e.get("from", "above")).strip_edges().to_lower()
		if not Drifts.FROMS.has(from):
			out.append(Rules.say(WRITTEN + "drift_from",
				{"from": from, "froms": ", ".join(PackedStringArray(Drifts.FROMS.keys()))}))
	if kind == "burst":
		var on := String(e.get("on", "")).strip_edges().to_lower()
		if not NamedPlaces.of(places).moments.has(on):
			out.append(Rules.say(WRITTEN + "air_moment",
				{"on": on, "moments": ", ".join(PackedStringArray(NamedPlaces.of(places).moments.keys()))}))
		elif on == "jumper" and not jumps:
			out.append(Rules.say(WRITTEN + "air_jumper"))
	return out

