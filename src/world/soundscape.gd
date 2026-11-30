extends SoundBed
class_name Soundscape

## Soundscape - what a place sounds like behind the reader - the wind, the sea, rain, a fire, a stream, the insects of a summer
## night. The set dresser writes it as the table's `sound`, beside its `light` ([method describe], [method sanitize]); the reading
## mixes it under the voice, live and in the exported take alike ([ReadingPanel], the Environment dial).
##
## Everything is synthesized from noise and a few sines - no recordings (the method is Farnell's, "Designing Sound", 2010):
##   - Wind is noise through band-pass filters whose center and level follow the wind's speed - a rush that brightens and swells
##     in a gust
##     - with what it blows through on top: leaves hiss a moment after a gust reaches them, rigging sings (an Aeolian tone rises
##       in
##     proportion to the speed), eaves moan, canvas flaps.
##   - Nothing out of doors pulses. A noise chopped by a sine reads as a machine (a fan): cloth flaps as events (each its own
##     thump, strength and pitch, the waits between them uneven, [method _wind_block]); the slosh after a slap on a hull is a
##     plain wash under its slap, the gurgle being the bubbles' ([method _water_block]); an eaves' moan is broad, a cicada chorus
##     shallow. Only an insect keeps a pulse, far too fast to hear as one.
##   - The sea is a wave's envelope over filtered noise - the swell gathering low, the break opening the filter, the wash fizzing
##     away for seconds - or, against a hull or a piling, slaps (a short thump of band-passed noise), the slosh after them and a
##     few bubbles.
##   - A bubble is a sine whose pitch rises as it decays (Minnaert's resonance of a closing bubble): the plunk of a lapping wave,
##     the babble of a stream, the plink of rain falling on water.
##   - Rain is a hiss and many drops, each a click through a resonance tuned by what it falls on.
##   - Fire is a low roar, a flickering hiss and crackles - very short bursts, often in clusters.
##   - A cricket is a few short tone pulses, chirp after chirp; cicadas a chorus - several broad bands of noise, each pulsing
##     shallowly at its own rate, so the pulses blur into a shimmer.
##   - The ride ([Rides], the table's `ride`) is a rumble through the floor (low noise, steady) and the roll of the wheels, and
##     every jolt the table feels struck as it is felt, from the same plan - a wheel over a rail joint a thump and a steel tick, a
##     cart's wheel over a stone a clack, a hard bump a thud and a rattle after it ([method _ride_block]). Struck events, never a
##     pulse.
##
## The wind is the table's own ([Winds], the light's `wind`, planned on the same seed as [TableFormat]): its speed is read at
## every block of samples from the same closed-form plan the leaves, the swinging shadows and the drifting petals read, so a gust
## is heard as it is seen. The fire roars and the rain thickens in a gust too; the sea slaps harder.
##
## Its level ([method set_level], the Environment's [constant Surroundings.BED_LEVEL] for every note and table): how present the
## place is. Low is far and steady - a bed behind the voice, its gusts and breakers flattened and dulled; high is close and vivid
## - louder, brighter, every gust and crash and crackle hitting harder. Each sound in it is tuned on its own (its level, strength
## or size on the Environment card). It ducks a little under speech ([constant DUCK]).
##
## Rendered in whole blocks of [constant CR] samples from the moment it starts, so the samples are the same however the caller
## slices its calls - live, a buffer at a time; in an export, the whole take.

## Samples per control block: the wind is read, the waves stepped and the events placed this often.
const CR := 64
const _NM := 65535
## How far a place ebbs below its typical gust or wave, at most (dB): at the bottom of the dial and the top. A wind or a sea is
## never silent between its gusts and its breakers.
const FLOOR_DB := Vector2(-6.0, -11.0)
## The wind heard holds (seconds): it rises toward a gust this fast and lets go of it this slowly, so a gust is held near its
## height and the air falls back only part way before the next (the plan's own gusts ([Winds]) rise and fall in a few seconds,
## right for a leaf but abrupt heard).
##
## In decibels, on an S-curve: the log of the speed is smoothed, through two stages (a rise starts from no slope at all, swells,
## and eases into its height, as a fade does), and no rise may be faster than [constant RISE_MOST] (smoothing the speed itself
## starts every gust with a jump). Each stage's time.
const HOLD := Vector2(0.45, 1.8)
## The fastest the wind heard may grow, in its log per second: 0.4 keeps a gust's entry, and everything that follows the wind
## together (the rush's level and its widening band, the rumble), near 6 dB a second at the dial's middle - a fade's pace, not a
## jump.
const RISE_MOST := 0.4
## Heard a moment ahead (seconds): the plan is known before it blows, so the slow fade into a gust starts this much before it is
## seen and reaches its height as the leaves and the petals do, as a real gust is heard coming through the trees before it
## arrives.
const LEAD := 0.8
## Its own slow swells: periods (seconds) that never line up, and how deep they are together - the aperiodic rise and fall a wind
## and a sea have between gusts and sets.
const BREATHS := [7.3, 17.9, 41.0]
const BREATH := 0.15
## How long a place takes to fade in when it starts (seconds) - never a hard edge.
const FADE := 1.5
## Brown noise, white integrated - with a leak, so its corner is about 80 Hz at the voice's rate (a lower corner puts most of its
## power near subsonic, and a rumble made of it churns).
const BROWN := 0.977
const BROWN_IN := 0.2
## The wind's body is eddies, never one band: real wind is many uncorrelated eddies arriving from a little apart, and one band of
## noise with a moving center is the "filtered noise sweep" an ear knows for a synthesizer. Each eddy is pink noise through a
## steep (24 dB) low-pass, its cutoff and level drifting on its own slow random course (seconds), at its own slowly wandering
## place. Their cutoffs, as fractions of the wind's. (None very low: a low-passed noise with a low cutoff is a narrow band, and a
## narrow band's loudness wobbles.)
const EDDIES := [1.0, 1.6, 2.6]
## How long each eddy takes to drift (seconds), and how far its place wanders.
const EDDY_DRIFT := [2.0, 3.5, 6.0]
const EDDY_WANDER := 0.45
## The space: every place heard in a little of its own room - a short, dark, diffuse tail (a feedback delay network: four lines
## mixed into each other), wetter as the dial comes down (further away). Dry, a sound arrives at the ears as no outdoor sound
## does. Its tail (seconds to fall 60 dB), its darkness (Hz), and how wet it is at the dial's bottom and top.
const SPACE_TAIL := 1.1
const SPACE_DARK := 2600.0
const SPACE_WET := Vector2(0.5, 0.22)
const SPACE_LINES := [1031, 1327, 1523, 1801]
## The most one ear is under the other (dB), for a sound wholly to one side.
const MOST_APART := 7.0
## How far the place is pulled down under speech, at most (a gain of 1 - DUCK).
const DUCK := 0.42
## The duck's follower: how fast it closes on a word and how slowly it lets go (seconds).
const DUCK_ATTACK := 0.03
const DUCK_RELEASE := 0.9
## The dial's level: dB at its bottom and its top, over the layers' own levels, and a straight line between them ([method
## level_db]) - a step of the dial (0.05) is 2.5 dB wherever it is. The top is a place about as loud as the reader; the middle is
## 8 dB under it, and the bottom 30.
const LEVEL_DB := Vector2(-60.0, -10.0)
## The loudest a place gets, alone (linear): a gust at the top of the dial, a breaker, a downpour are held under it by a slow
## limiter, so the place never reaches the voice's own peaks.
const CEILING := 0.56
## How fast the limiter lets go again (seconds).
const LIMIT_RELEASE := 1.2
## ...faded in over this much of its travel, so 0 is a clean off and not a step.
const FADE_IN := 0.05
## How far a part's own volume turns it down or up over how it is made (dB): a person's, on the Environment card.
const VOLUME := Vector2(-30.0, 30.0)
## A part's own tone, -1 to 1 ([constant Surroundings.TONE_FIELD]): every band, eddy, bubble and call formant it makes moved down
## or up by as many octaves as this at either end. 0 is the part as it is made, sample for sample.
const TONE := Vector2(-1.0, 1.0)
const TONE_OCTAVES := 1.5

## The vocabulary: what each part of `sound` is, as an agent reads it.
const LAYERS := {
	"wind": "the wind, heard - the table's own wind (the light's `wind`) when it has one, every gust heard as it moves the light and the air",
	"water": "the sea, a lake or a harbor, close by",
	"rain": "rain falling round the table, or on what is over it",
	"fire": "a fire burning nearby - a hearth, a campfire, a brazier, a stove",
	"stream": "running water - a brook, a fountain, a gutter after rain",
	"insects": "insects of a warm evening or a summer day",
	"ride": "the ride, heard - the table's own `ride`: a rumble through the floor and the roll of the wheels, every knock and jolt heard as it shakes the table",
	"creatures": "animals heard and never seen, each made of numbers rather than a kind - a hatchling dragon dozing by the hearth, a cat asleep on a chair, frogs at the pond's edge, pigeons roosting under the eaves, an owl out in the yard, a puppy in its basket",
}
## The ride heard, by what the table is aboard ([method _ride_block]): the rumble's corner (Hz) and level, the wheels' roll (its
## middle, Hz - 0 none - and level), a jolt's thump and its tick (Hz - 0 none), and whether the patter is heard (a cart's wheels
## over stones; a road's grain is in its roll).
const RIDE_TONES := {
	"rails": {"rumble": 140.0, "low": 0.4, "roll": 950.0, "rolls": 0.18, "thump": 190.0, "tick": 2400.0, "patter": false},
	"road": {"rumble": 110.0, "low": 0.36, "roll": 420.0, "rolls": 0.22, "thump": 150.0, "tick": 0.0, "patter": false},
	"track": {"rumble": 90.0, "low": 0.25, "roll": 0.0, "rolls": 0.0, "thump": 240.0, "tick": 1400.0, "patter": true},
	"water": {"rumble": 70.0, "low": 0.35, "roll": 0.0, "rolls": 0.0, "thump": 85.0, "tick": 0.0, "patter": false},
	"air": {"rumble": 160.0, "low": 0.36, "roll": 620.0, "rolls": 0.26, "thump": 130.0, "tick": 1700.0, "patter": false},
}
## How hard each jolt is struck (an envelope's peak per unit of the ride's own hardest), and how long its
## parts ring (seconds): a knock's thump and tick, a patter's clack, a bump's thud, and its rattle's ticks.
const KNOCK := Vector2(1.1, 0.22)
const KNOCK_RING := Vector2(0.07, 0.012)
const PATTER := Vector2(0.35, 0.16)
const BUMP := Vector2(2.4, 0.18)
const BUMP_RING := Vector2(0.2, 0.015)
## What the wind blows through, which is most of what it sounds like.
const THROUGH := {
	"open": "open air - a rush that swells and brightens in each gust",
	"trees": "leaves overhead or round about - they hiss and patter, a moment after each gust reaches them",
	"grass": "long grass, reeds, a field of grain - a softer, lower hiss",
	"rigging": "ropes, wires, a mast's rigging, a fence - a few thin tones that sing and rise in the gusts",
	"eaves": "a wind outside, heard from within a room - a muffled rush that moans round the eaves in a gust",
	"canvas": "an awning, a tent, a sail - it flaps and snaps in the gusts",
	"tunnel": "a tunnel, an alley, a gorge, a stairwell, a cave mouth - the air hollow and booming, a low howl in the gusts",
}
## The water, by where the table is.
const WATERS := {
	"shore": "waves breaking on a beach or rocks below - the swell gathering, the crash, the long hiss of the wash",
	"hull": "aboard a boat - the sea slapping and gurgling against the hull, the deep wash of the swell under it",
	"dock": "a dock, a jetty, a quay, a lakeshore - small waves lapping and plunking round pilings and stones, the sea further out",
}
## What the rain falls on: each drop's center (Hz), how many octaves either side, its resonance, its
## ring (seconds), and the hiss's center.
const RAINS := {
	"leaves": {"about": "leaves and foliage - a soft, dense patter", "fc": 3000.0, "spread": 0.8, "q": 1.1, "ring": 0.010,
		"hiss": 4200.0},
	"roof": {"about": "a roof overhead - tiles or tin, pinging and drumming", "fc": 1500.0, "spread": 0.6, "q": 3.0,
		"ring": 0.025, "hiss": 2400.0},
	"canvas": {"about": "an awning, a tent, an umbrella - dull thuds on taut cloth", "fc": 380.0, "spread": 0.5, "q": 1.4,
		"ring": 0.035, "hiss": 1500.0},
	"window": {"about": "a window of the room - ticks on the glass, the rest muffled outside", "fc": 4200.0, "spread": 0.5,
		"q": 2.5, "ring": 0.008, "hiss": 3200.0},
	"ground": {"about": "the ground, stones, a street - a broad, fine patter", "fc": 2600.0, "spread": 0.9, "q": 0.8,
		"ring": 0.006, "hiss": 3000.0},
	"water": {"about": "water - a pond, the sea, a puddle: drops plinking as they land", "fc": 2500.0, "spread": 0.6, "q": 1.0,
		"ring": 0.008, "hiss": 3500.0},
}
## Cicadas in each of the two groups that swell and fade in turn, and their level at full strength:
## a chorus some way off, under the voice (see the cicadas in [method _init]).
const CICADAS := 4
## The most crickets a field of them is ([code]amount[/code] 1).
const CRICKETS_MOST := 14
const CICADA_GAIN := 0.2
const INSECTS := {
	"crickets": "crickets in the grass - chirp after chirp, each at its own pace",
	"cicadas": "cicadas in the trees - a dry buzz that swells and fades",
}
## The creatures' calls ([method _creatures_block]): what each is, as an agent reads it, and how awake a body is when it makes it
## (`awake`, 0 asleep to 1 lively: a dozing body snores and purrs, a lively one chirps and squeaks). A call is made of the
## creature's numbers - its size, its breath - and never of a species.
const CALLS := {
	"chirp": {"about": "a short bright note, sliding up or down", "awake": 0.7},
	"trill": {"about": "a quick warbling run of notes", "awake": 0.8},
	"purr": {"about": "a low rattling hum running on through slow breaths in and out", "awake": 0.25},
	"huff": {"about": "a short breathy puff, through the nose or the mouth", "awake": 0.5},
	"snore": {"about": "a slow rattling breath in and a soft breath out, again and again", "awake": 0.0},
	"squeak": {"about": "a tiny high note, over almost as soon as it starts", "awake": 0.9},
	"coo": {"about": "a low round note that swells and falls", "awake": 0.4},
	"croak": {"about": "a rough low buzz, a rattle in the throat", "awake": 0.55},
}
## The most creatures one place has, the most bodies one creature is (`count`), and the most calls sounding
## at once (a new one waits for room, as a crowded voice would).
const MAX_CREATURES := 4
const MAX_BODIES := 6
const MAX_CALLS := 12
## The creatures' plan is made a window at a time (seconds), each window from its own dice ([method _calls_in]): the calls between
## any two moments are the same whoever asks - the sound, and whatever shows a huff's breath ([method seen_calls]) - and however
## the samples are sliced. A call, or a bunch of them, may run on past its window, at most this long (seconds).
const CREATURE_WINDOW := 8.0
const LONGEST_CALL := 24.0
## The calls that are seen as well as heard: a huff's breath, a puff of smoke past the table's edge.
const SEEN_CALLS := ["huff"]
## Each call's level, beside the rest of a place (measured alone: tests/table/creatures_check.gd).
const CALL_LEVEL := {"chirp": 0.19, "trill": 0.14, "purr": 0.22, "huff": 0.65, "snore": 0.33, "squeak": 0.13,
	"coo": 0.38, "croak": 0.5}


## The vocabulary, as an agent reads it ([TablePrompts.set_dresser], `insert: sounds`).
static func describe() -> String:
	var lines := PackedStringArray()
	lines.append("THE SOUND (`sound`): {\"why\", \"wind\", \"water\", \"rain\", \"fire\", \"stream\", \"insects\", \"creatures\"} - what the place sounds like behind the reader's voice, every part optional. Leave `sound` out, or a part of it, for a quiet room: the reader alone, as every earlier table was.")
	lines.append("- why: a few words - where this is, heard.")
	lines.append("- wind: {\"through\", \"level\" 0-1, \"from\"} - %s. through:" % String(LAYERS["wind"]))
	for k in THROUGH:
		lines.append("  - %s: %s" % [k, String(THROUGH[k])])
	lines.append("  level: how loud it is beside the rest (0.7 when left out). A table whose light has a wind is heard only if `wind` is here: give it whenever the wind moving the table should be heard. WHERE IT IS HEARD: out in the open the wind is louder on the side it blows from, and the balance moves as a gust veers - nothing to write. Within walls it is heard where it gets in: give \"from\" for that opening (an open window on the reader's right is \"right\"), and it stays there. With NO wind in the light - the table in still air - a wind given here is one outside, felt by nothing on the table: give it \"strength\" 0-1, \"gusts\" 0-1 and \"every\" (seconds) as the light's wind takes them (a storm beyond the shutters, a gale round a lighthouse).")
	lines.append("- water: {\"kind\", \"size\" 0-1 (calm to rough), \"from\", \"distance\" 0-1} - %s. kind:"
		% String(LAYERS["water"]))
	for k in WATERS:
		lines.append("  - %s: %s" % [k, String(WATERS[k])])
	lines.append("- rain: {\"on\", \"strength\" 0-1 (a few drops to a downpour)} - %s. on:" % String(LAYERS["rain"]))
	for k in RAINS:
		lines.append("  - %s: %s" % [k, String((RAINS[k] as Dictionary)["about"])])
	lines.append("- fire: {\"size\" 0-1 (a few embers to a roaring blaze), \"from\", \"distance\" 0-1} - %s: it roars, hisses and crackles, and a gust fans it." % String(LAYERS["fire"]))
	lines.append("- stream: {\"size\" 0-1 (a trickle to a rushing brook), \"from\", \"distance\" 0-1} - %s."
		% String(LAYERS["stream"]))
	lines.append("- insects: {\"kind\", \"strength\" 0-1, \"amount\" 0-1 (a lone one to a field of them), \"pitch\" 0-1 (low to high), \"pace\" 0-1 (slow to quick)} - %s. kind:" % String(LAYERS["insects"]))
	for k in INSECTS:
		lines.append("  - %s: %s" % [k, String(INSECTS[k])])
	lines.append("- ride: {\"level\" 0-1} - %s. Heard only on a table with a `ride`: give it whenever the ride should be heard - a train's rumble and its wheels knocking, a cart's jolting, an airplane's drone (0.6 when left out)." % String(LAYERS["ride"]))
	lines.append("- creatures: [{\"name\", \"size\" 0-1, \"breath\" 0-1, \"calls\", \"count\" 1-%d, \"rate\", \"side\" -1..1, \"near\" 0-1, \"awake\" [start, end], \"over\"}, ...] - %s; at most %d. What it sounds like is its numbers: `size` from small, quick and high (0) to large, slow and deep (1); `breath` from clear (0) to breathy (1); `calls`, the sounds it makes, any of:" % [MAX_BODIES, String(LAYERS["creatures"]), MAX_CREATURES])
	for k in CALLS:
		lines.append("  - %s: %s" % [k, String((CALLS[k] as Dictionary)["about"])])
	lines.append("  count: how many of them there are, each its own voice; rate: about how many calls a minute each makes when lively, fewer when drowsy, in uneven bunches; side: where they are, -1 the reader's far left to 1 the far right; near: 0 far off to 1 close by the table - quieter and duller far off; awake: how lively they are at the start and at the end, 0 fast asleep (snores and purrs) to 1 wide awake (chirps and squeaks), reached over `over` seconds (900 when left out). They are heard only - nothing on the table shows them.")
	lines.append("  from: where a sound is, as a sun's `from` (front, right, back left, ... or degrees). distance: 0 at the table's edge, 1 far off - quieter and duller.")
	lines.append("A sound belongs to the place the room's painting and the light show: the sea where the sea is, rain where the sky is gray, no fire where none burns. Most places have one or two sounds; a quiet room none.")
	return "\n".join(lines)


## Whatever an agent wrote as `sound`, made safe: `{}` when nothing was written. Every part kept is complete. What had to change
## is said in [param notes].
static func sanitize(raw: Variant, notes: PackedStringArray = PackedStringArray()) -> Dictionary:
	if raw == null:
		return {}
	if not (raw is Dictionary):
		notes.append("the sound was not an object {why, wind, water, rain, fire, stream, insects} - a quiet room")
		return {}
	var d: Dictionary = raw
	var out := {}
	for k in d:
		if not LAYERS.has(String(k)) and String(k) != "why":
			notes.append("the sound has no part \"%s\" (%s) - left out"
				% [String(k), ", ".join(PackedStringArray(LAYERS.keys()))])
	var w: Variant = d.get("wind")
	if w is Dictionary:
		var wd: Dictionary = w
		var wind := {"through": _kind(wd.get("through"), THROUGH, "open", "the wind's `through`", notes),
			"level": Props._num(wd.get("level"), 0.7, 0.0, 1.0)}
		# heard from an opening, fixed there; left out, it leans with the wind itself
		if wd.get("from") != null:
			wind["from"] = Lights._from(wd.get("from"), 90.0, "the wind's opening", notes)
		# a wind of its own, outside: only used where the light has none. Kept in the words it was
		# written in, so a sound made safe reads the same made safe again
		if wd.get("strength") != null:
			var own := Winds.sanitize({"strength": wd.get("strength"), "gusts": wd.get("gusts"), "every": wd.get("every")}, notes)
			wind["strength"] = own["strength"]
			wind["gusts"] = own["gusts"]
			wind["every"] = own["every"]
		out["wind"] = wind
	elif w != null:
		notes.append("the wind was not an object {through, level} - left out")
	var wa: Variant = d.get("water")
	if wa is Dictionary:
		var x: Dictionary = wa
		out["water"] = {"kind": _kind(x.get("kind"), WATERS, "shore", "the water's `kind`", notes),
			"size": Props._num(x.get("size"), 0.4, 0.0, 1.0), "from": Lights._from(x.get("from"), 180.0, "the water", notes),
			"distance": Props._num(x.get("distance"), 0.3, 0.0, 1.0)}
	elif wa != null:
		notes.append("the water was not an object {kind, size, from, distance} - left out")
	var r: Variant = d.get("rain")
	if r is Dictionary:
		out["rain"] = {"on": _kind((r as Dictionary).get("on"), RAINS, "ground", "the rain's `on`", notes),
			"strength": Props._num((r as Dictionary).get("strength"), 0.4, 0.0, 1.0)}
	elif r != null:
		notes.append("the rain was not an object {on, strength} - left out")
	for key in ["fire", "stream"]:
		var v: Variant = d.get(key)
		if v is Dictionary:
			out[key] = {"size": Props._num((v as Dictionary).get("size"), 0.5 if key == "fire" else 0.4, 0.0, 1.0),
				"from": Lights._from((v as Dictionary).get("from"), 315.0 if key == "fire" else 90.0, "the " + key, notes),
				"distance": Props._num((v as Dictionary).get("distance"), 0.4, 0.0, 1.0)}
		elif v != null:
			notes.append("the %s was not an object {size, from, distance} - left out" % key)
	var rd: Variant = d.get("ride")
	if rd is Dictionary:
		out["ride"] = {"level": Props._num((rd as Dictionary).get("level"), 0.6, 0.0, 1.0)}
	elif rd != null:
		notes.append("the ride was not an object {level} - left out")
	var ins: Variant = d.get("insects")
	if ins is Dictionary:
		out["insects"] = {"kind": _kind((ins as Dictionary).get("kind"), INSECTS, "crickets", "the insects' `kind`", notes),
			"strength": Props._num((ins as Dictionary).get("strength"), 0.5, 0.0, 1.0)}
		# how many sing, how high and how quickly: each only where it is told (left out, drawn as the insects always were)
		for k in ["amount", "pitch", "pace"]:
			if typeof((ins as Dictionary).get(k)) in [TYPE_INT, TYPE_FLOAT]:
				out["insects"][k] = Props._num((ins as Dictionary)[k], 0.5, 0.0, 1.0)
	elif ins != null:
		notes.append("the insects were not an object {kind, strength} - left out")
	var cr: Variant = d.get("creatures")
	if cr is Dictionary:
		cr = [cr]
	if cr is Array:
		var kept: Array = []
		for c in cr:
			if not (c is Dictionary):
				notes.append("a creature was not an object {name, size, breath, calls, ...} - left out")
			elif kept.size() >= MAX_CREATURES:
				notes.append("more than %d creatures - the rest left out" % MAX_CREATURES)
				break
			else:
				kept.append(_creature(c, notes))
		if not kept.is_empty():
			out["creatures"] = kept
	elif cr != null:
		notes.append("the creatures were not a list of objects {name, size, breath, calls, ...} - left out")
	if out.is_empty():
		return {}
	# how loud each part is over how it is made (dB), and how dark or bright, where a person set it ([constant VOLUME], [constant
	# TONE])
	for part in out:
		if out[part] is Dictionary and d.get(part) is Dictionary:
			if typeof((d[part] as Dictionary).get("volume")) in [TYPE_INT, TYPE_FLOAT]:
				(out[part] as Dictionary)["volume"] = clampf(float((d[part] as Dictionary)["volume"]), VOLUME.x, VOLUME.y)
			if typeof((d[part] as Dictionary).get("tone")) in [TYPE_INT, TYPE_FLOAT]:
				(out[part] as Dictionary)["tone"] = clampf(float((d[part] as Dictionary)["tone"]), TONE.x, TONE.y)
	out["why"] = Props._text(d.get("why", ""), 200)
	return out


static func _kind(v: Variant, table: Dictionary, fallback: String, what: String, notes: PackedStringArray) -> String:
	var s := String(v).strip_edges().to_lower() if v is String else ""
	if table.has(s):
		return s
	if v != null:
		notes.append("%s: \"%s\" is not one of %s - %s" % [what, str(v), ", ".join(PackedStringArray(table.keys())), fallback])
	return fallback


## The sound in a line, for the set dresser's answer and an episode's archive. "" for none.
static func summary(sound: Dictionary) -> String:
	var parts := PackedStringArray()
	if sound.get("wind") is Dictionary:
		var w: Dictionary = sound["wind"]
		parts.append("the wind through %s%s%s"
			% ["open air" if String(w["through"]) == "open" else ("the " + String(w["through"])),
			(", heard from the " + Lights.from_name(float(w["from"]))) if w.has("from") else "", ", silent" if float(w["level"])
				< 0.01 else ""])
	if sound.get("water") is Dictionary:
		var x: Dictionary = sound["water"]
		parts.append("%s (%s)"
			% [{"shore": "waves on a shore", "hull": "the sea against a hull",
			"dock": "water lapping at a dock"}[String(x["kind"])],
			"calm" if float(x["size"]) < 0.3 else ("rough" if float(x["size"]) > 0.7 else "moderate")])
	if sound.get("rain") is Dictionary:
		parts.append("rain on %s" % ("the " + String((sound["rain"] as Dictionary)["on"])))
	if sound.get("fire") is Dictionary:
		parts.append("a fire")
	if sound.get("stream") is Dictionary:
		parts.append("a stream")
	if sound.get("insects") is Dictionary:
		parts.append(String((sound["insects"] as Dictionary)["kind"]))
	if sound.get("ride") is Dictionary:
		parts.append("the ride%s" % (", silent" if float((sound["ride"] as Dictionary)["level"]) < 0.01 else ""))
	if sound.get("creatures") is Array:
		for c in sound["creatures"]:
			var nm := String((c as Dictionary)["name"])
			parts.append("%s (%s)"
				% [nm if not nm.is_empty() else "a creature", ", ".join(PackedStringArray((c as Dictionary)["calls"]))])
	return ", ".join(parts)


## What a table sounds like: its `sound` made safe, and the wind it hears planned exactly as [TableFormat] plans the light's (the
## episode's [param seed]), and its ride as the table plans it ([Rides]: `{}` unless the sound hears it). `{sound, wind, ride}`;
## `sound` is `{}` for a quiet table. The agent decides: a light with a wind and a sound with none is silent - the wind is heard
## only where the set dresser wrote it into the sound.
static func of_table(table: Dictionary, seed: int) -> Dictionary:
	var sound := sanitize(table.get("sound"))
	var light: Dictionary = Lights.sanitize(table["light"]) if table.get("light") is Dictionary else {}
	var written: Dictionary = light.get("wind", {}) if light.get("wind") is Dictionary else {}
	var plan := {}
	var ride := Rides.plan(Rides.sanitize(table.get("ride")), hash([seed, "ride"])) if sound.has("ride") else {}
	if not sound.has("wind"):
		return {"sound": sound, "wind": plan, "ride": ride}
	if not written.is_empty():
		plan = Winds.plan(written, hash([seed, "wind"]))
	elif sound.get("wind") is Dictionary and (sound["wind"] as Dictionary).has("strength"):
		var own: Dictionary = sound["wind"]
		plan = Winds.plan({"from": own.get("from", 90.0), "strength": own["strength"], "gusts": own["gusts"],
			"every": own["every"]},
			hash([seed, "wind outside"]))
	elif sound.has("wind"):
		# a wind with no light's and none of its own: a breath, heard
		plan = Winds.plan({}, hash([seed, "wind outside"]))
	return {"sound": sound, "wind": plan, "ride": ride}


# --- the creatures' plan ------------------------------------------------------------------------------

## ONE CREATURE, made safe ([method sanitize]): every field there, its calls the ones [constant CALLS] knows.
static func _creature(c: Dictionary, notes: PackedStringArray) -> Dictionary:
	var calls: Array = []
	var raw: Variant = c.get("calls")
	if raw is String:
		raw = [raw]
	if raw is Array:
		for k in raw:
			var s := String(k).strip_edges().to_lower() if k is String else ""
			if CALLS.has(s):
				if not calls.has(s):
					calls.append(s)
			else:
				notes.append("a creature's call \"%s\" is not one of %s - left out"
					% [str(k), ", ".join(PackedStringArray(CALLS.keys()))])
	if calls.is_empty():
		if raw != null:
			notes.append("a creature with no call it can make - it chirps")
		calls = ["chirp"]
	var aw: Variant = c.get("awake")
	var awake := [0.5, 0.5]
	if aw is Array and (aw as Array).size() >= 2:
		awake = [Props._num(aw[0], 0.5, 0.0, 1.0), Props._num(aw[1], 0.5, 0.0, 1.0)]
	elif aw != null:
		var a := Props._num(aw, 0.5, 0.0, 1.0)
		awake = [a, a]
	return {"name": Props._text(c.get("name", ""), 60), "size": Props._num(c.get("size"), 0.3, 0.0, 1.0),
		"breath": Props._num(c.get("breath"), 0.4, 0.0, 1.0), "calls": calls,
		"count": int(Props._num(c.get("count"), 1.0, 1.0, float(MAX_BODIES))), "rate": Props._num(c.get("rate"), 6.0, 0.2, 40.0),
		"side": Props._num(c.get("side"), 0.0, -1.0, 1.0), "near": Props._num(c.get("near"), 0.5, 0.0, 1.0),
		"awake": awake, "over": Props._num(c.get("over"), 900.0, 30.0, 7200.0)}.merged(
			{"volume": clampf(float(c["volume"]), VOLUME.x, VOLUME.y)} if typeof(c.get("volume")) in [TYPE_INT, TYPE_FLOAT]
				else {}).merged(
			{"tone": clampf(float(c["tone"]), TONE.x, TONE.y)} if typeof(c.get("tone")) in [TYPE_INT, TYPE_FLOAT] else {})


## How lively creature [param c] is at show time [param t], 0 asleep to 1 wide awake: from its `awake` at the start to its end
## over its `over` seconds, eased, with a slow wander of its own about that - a dozing body stirs and settles again. [param salt]
## is the creature's own.
static func _awake_at(c: Dictionary, t: float, salt: int) -> float:
	var aw: Array = c["awake"]
	var a := lerpf(float(aw[0]), float(aw[1]), smoothstep(0.0, 1.0, clampf(t / float(c["over"]), 0.0, 1.0)))
	var ph := float(salt & 0xFFFF) / 65536.0 * TAU
	return clampf(a + 0.12 * sin(TAU * t / 97.0 + ph) + 0.06 * sin(TAU * t / 41.0 + 2.3 * ph), 0.0, 1.0)


## The bodies creature [param ci] of a place is (its `count`): `[{side, pitch}]` - each a little apart from the rest round the
## creature's `side`, and each its own voice, a little higher or lower.
static func _bodies(c: Dictionary, seed: int, ci: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash([seed, "bodies", ci])
	var n := int(c["count"])
	var out: Array = []
	for b in n:
		var spread := 0.0 if n == 1 else r.randf_range(-0.22, 0.22)
		out.append({"side": clampf(float(c["side"]) + spread, -1.0, 1.0), "pitch": exp(r.randf_range(-0.06, 0.06))})
	return out


## Which of [param calls] a body as lively as [param aw] makes next: the ones nearest how awake it is, most often.
static func _pick_call(calls: Array, aw: float, r: RandomNumberGenerator) -> String:
	var weights := PackedFloat32Array()
	var total := 0.0
	for k in calls:
		var d := (float((CALLS[String(k)] as Dictionary)["awake"]) - aw) / 0.4
		weights.append(exp(-d * d) + 0.02)
		total += weights[weights.size() - 1]
	var u := r.randf() * total
	for i in calls.size():
		u -= weights[i]
		if u <= 0.0:
			return String(calls[i])
	return String(calls[calls.size() - 1])


## The calls creature [param ci] (made safe, [param c]) begins in window [param k] ([constant CREATURE_WINDOW]): `[{t, call, body,
## dur, parts, pitch, amp, salt}]`, in order. A body makes one call at a time: a call is left out while its body is still making
## one - one of this window's kept before it, or any the windows before drew that is still sounding ([method _drawn_in], as drawn:
## so this stays a closed form of the window, never a chain back to the first).
static func _calls_in(c: Dictionary, ci: int, k: int, seed: int) -> Array:
	var busy: Array = []
	for j in range(maxi(1, ceili(LONGEST_CALL / CREATURE_WINDOW)), 0, -1):
		busy.append_array(_drawn_in(c, ci, k - j, seed))
	var out: Array = []
	for e in _drawn_in(c, ci, k, seed):
		var t := float(e["t"])
		var free := true
		for b in busy:
			if int(b["body"]) == int(e["body"]) and t < float(b["t"]) + float(b["dur"]) and t + float(e["dur"]) > float(b["t"]):
				free = false
				break
		if free:
			out.append(e)
			busy.append(e)
	return out


## The calls drawn for window [param k] from its own dice, before [method _calls_in] keeps a body to one at a time. They come in
## bunches
## - a run of chirps, two coos - more and closer together the livelier it is, the waits between the bunches uneven (a Poisson
##   count of
## them in the window, each at its own moment); a long call (a purr, a snore) ends its bunch. A purr's `parts` are its breaths, a
## snore's its breath in, breath out and rest, again (seconds).
static func _drawn_in(c: Dictionary, ci: int, k: int, seed: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash([seed, "creature", ci, k])
	var w0 := float(k) * CREATURE_WINDOW
	var aw := _awake_at(c, w0 + CREATURE_WINDOW * 0.5, hash([seed, "awake", ci]))
	var bunch := 1.0 + 1.6 * aw
	var lam := float(c["rate"]) / 60.0 * CREATURE_WINDOW * lerpf(0.3, 1.0, aw) / bunch * float(int(c["count"]))
	# a Poisson count, by inversion
	var n := 0
	var p := exp(-lam)
	var s := p
	var u := r.randf()
	while u > s and n < 40:
		n += 1
		p *= lam / float(n)
		s += p
	var starts: Array = []
	for i in n:
		starts.append(w0 + r.randf() * CREATURE_WINDOW)
	starts.sort()
	var calls: Array = c["calls"]
	var df := lerpf(0.75, 1.5, float(c["size"]))
	var out: Array = []
	for st in starts:
		var t := float(st)
		var body := r.randi_range(0, int(c["count"]) - 1)
		var m := 1
		while m < 6 and r.randf() < (bunch - 1.0) / bunch:
			m += 1
		for j in m:
			var kind := _pick_call(calls, aw, r)
			var parts := PackedFloat32Array()
			var dur := 0.0
			match kind:
				"purr":
					var breath := r.randf_range(1.1, 2.0) * sqrt(df)
					for b in r.randi_range(2, 5):
						parts.append(breath * r.randf_range(0.9, 1.1))
				"snore":
					for b in r.randi_range(2, 3):
						parts.append(r.randf_range(1.2, 1.8) * sqrt(df))
						parts.append(r.randf_range(1.4, 2.2) * sqrt(df))
						parts.append(r.randf_range(0.3, 0.9))
				"chirp":
					dur = r.randf_range(0.06, 0.16) * df
				"trill":
					dur = r.randf_range(0.3, 0.8) * df
				"squeak":
					dur = r.randf_range(0.04, 0.12) * df
				"coo":
					dur = r.randf_range(0.35, 0.8) * df
				"croak":
					dur = r.randf_range(0.2, 0.5) * df
				_:
					dur = r.randf_range(0.25, 0.6) * df
			for x in parts:
				dur += x
			out.append({"t": t, "call": kind, "body": body, "dur": dur, "parts": parts, "pitch": exp(r.randf_range(-0.08, 0.08)),
				"amp": exp(0.25 * r.randfn()) * lerpf(0.75, 1.1, aw), "salt": r.randi()})
			if kind == "purr" or kind == "snore":
				break
			t += dur + r.randf_range(0.08, 0.6) * (1.6 - aw)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["t"]) < float(b["t"]))
	return out


## The calls that are seen between show times [param t0] and [param t1] ([constant SEEN_CALLS]: a huff's breath), from the same
## plan the sound plays - for [param sound] as [method sanitize] gives it and the [param seed] the soundscape was made with: `[{t,
## call, side, near, size, name}]`, in order of `t`. For the format, to put a puff of smoke past the table's edge on that side as
## each huff is heard.
static func seen_calls(sound: Dictionary, seed: int, t0: float, t1: float) -> Array:
	var out: Array = []
	var cs: Array = sound["creatures"] if sound.get("creatures") is Array else []
	for ci in cs.size():
		var c: Dictionary = cs[ci]
		var bodies := _bodies(c, seed, ci)
		for k in range(floori((t0 - LONGEST_CALL) / CREATURE_WINDOW), floori(t1 / CREATURE_WINDOW) + 1):
			for e in _calls_in(c, ci, k, seed):
				var t := float(e["t"])
				if t >= t0 and t < t1 and SEEN_CALLS.has(String(e["call"])):
					out.append({"t": t, "call": String(e["call"]), "side": float((bodies[int(e["body"])] as Dictionary)["side"]),
						"near": float(c["near"]), "size": float(c["size"]), "name": String(c["name"])})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["t"]) < float(b["t"]))
	return out


# --- the bed ---------------------------------------------------------------------------------------

var _synth: SoundscapeSynth       # everything rendered from, and what renders it ([SoundscapeSynth])
var _ol := PackedFloat32Array()   # rendered and not yet handed out
var _or := PackedFloat32Array()
var _oat := 0
var _task := -1                   # the worker rendering ahead ([method prefetch]), or -1
var _made := {}                   # what it renders into: `out`, `[left, right]`, once done
var _duck := 0.0


## A soundscape for [param sound] ([method sanitize]d, as [method of_table] gives it) with the wind
## [param wind] ([method Winds.plan], or `{}`) and the ride [param ride] ([method Rides.plan], or `{}`), at
## [param sample_rate], its first sample at show time [param t0]. [param seed] makes the same place sound
## the same every time it is played.
func _init(sound: Dictionary, wind: Dictionary, seed: int, sample_rate: int, t0 := 0.0, ride := {}) -> void:
	_synth = SoundscapeSynth.new(sound, wind, seed, sample_rate, t0, ride)


## Whether there is anything to hear.
func active() -> bool:
	return _synth.active()


## A part's tone [param tone] ([constant TONE]) as the ratio its frequencies are moved by: 1 at 0, exactly.
static func tone_ratio(tone: float) -> float:
	return pow(2.0, clampf(tone, TONE.x, TONE.y) * TONE_OCTAVES)


## The dial's level at [param d], 0-1, in dB over the layers' own ([constant LEVEL_DB]).
static func level_db(d: float) -> float:
	return lerpf(LEVEL_DB.x, LEVEL_DB.y, clampf(d, 0.0, 1.0))


## THE DIAL, 0-1: the level, how hard what moves strikes, and how bright it is - distance, in one ([method
## SoundscapeSynth.set_level]).
func set_level(d: float) -> void:
	_synth.set_level(d)


## The voice with the place under it: [param voice] with this many samples of the soundscape added, ducked under speech, and the
## next call carrying on where this one stopped.
func mix(voice: PackedVector2Array) -> PackedVector2Array:
	var n := voice.size()
	_fill(n)
	var out := PackedVector2Array()
	out.resize(n)
	var d := _duck
	var sr := _synth._sr
	var ka := 1.0 - exp(-1.0 / (DUCK_ATTACK * sr))
	var kr := 1.0 - exp(-1.0 / (DUCK_RELEASE * sr))
	var ol := _ol
	var orr := _or
	var at := _oat
	var lift := db_to_linear(gain_db)
	for i in n:
		var v := voice[i]
		var a := maxf(absf(v.x), absf(v.y))
		d += (a - d) * (ka if a > d else kr)
		var g := (1.0 - DUCK * minf(1.0, d * 5.0)) * lift
		var x := v.x + ol[at + i] * g
		var y := v.y + orr[at + i] * g
		# a soft knee above 0.9, so a crash under a loud word bends rather than clips
		if absf(x) > 0.9:
			x = signf(x) * (0.9 + 0.1 * tanh((absf(x) - 0.9) * 10.0))
		if absf(y) > 0.9:
			y = signf(y) * (0.9 + 0.1 * tanh((absf(y) - 0.9) * 10.0))
		out[i] = Vector2(x, y)
	_duck = d
	_oat += n
	if _oat >= 8192:
		_ol = _ol.slice(_oat)
		_or = _or.slice(_oat)
		_oat = 0
	return out


## The soundscape alone, [param n] samples of it (for a probe, and a test).
func render(n: int) -> PackedVector2Array:
	var silent := PackedVector2Array()
	silent.resize(n)
	var keep := _duck
	var out := mix(silent)
	_duck = keep
	return out


## Render ahead on a worker, so the main thread only copies: called every frame by whoever plays it, it keeps [param seconds]
## rendered past what has been handed out. The synthesis is GDScript, sample by sample, too costly for the main thread. The worker
## alone touches the synthesis while it runs (it holds it, and renders into a box of its own); [method mix] waits for it before
## going on.
func prefetch(seconds := 1.5) -> void:
	_collect(false)
	var n := int(seconds * _synth._sr)
	if _task < 0 and _ol.size() - _oat < n:
		var synth := _synth
		var box := {}
		_made = box
		_task = WorkerThreadPool.add_task(func() -> void: box["out"] = synth.render_ahead(n), false, "soundscape")


## Wait for the worker, if one is running - before what it made is wanted whole.
func finish() -> void:
	_collect(true)


## Let go while the worker runs: never waited for here ([Workers]) - it holds the synthesizer and its box.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		Workers.release(_task)


func _collect(wait: bool) -> void:
	if _task < 0 or (not wait and not WorkerThreadPool.is_task_completed(_task)):
		return
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	var got: Array = _made.get("out", [PackedFloat32Array(), PackedFloat32Array()])
	_made = {}
	_ol.append_array(got[0])
	_or.append_array(got[1])


func _fill(n: int) -> void:
	if _ol.size() - _oat < n:
		_collect(true)
	var short := n - (_ol.size() - _oat)
	if short > 0:
		var got := _synth.render_ahead(short)
		_ol.append_array(got[0])
		_or.append_array(got[1])
