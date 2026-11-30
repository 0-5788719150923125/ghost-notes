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


# --- the synthesizer --------------------------------------------------------------------------------

## One filtered noise: a source (white, or brown - white integrated), a state-variable filter (Simper's, stable under modulation),
## a level for each ear eased across the block, an envelope struck by events (a difference of two exponentials - an attack and a
## decay) and an optional pulse (a flap, a buzz).
class Band:
	var part := ""         # the part of the place it sounds for ([member _gains]: its volume)
	var src := 0           # 0 white, 1 brown
	var leak := BROWN      # brown's leak and its input (see BROWN)
	var leak_in := BROWN_IN
	var mode := 1          # 0 low-pass, 1 band-pass (unit peak), 2 high-pass, 3 band-pass (peak = q)
	var fc := 1000.0
	var tone := 1.0        # its part's tone: what its filter's center is moved by ([constant TONE])
	var q := 0.7
	var wide := false      # its own noise and filter for each ear
	var gl := 0.0          # each ear's level this block (eased from the last)
	var gr := 0.0
	var _gl0 := 0.0
	var _gr0 := 0.0
	var steady := 1.0      # the bed's share: a band that only rings when struck has 0
	var e1 := 0.0          # the struck envelope: e1 - e2
	var e2 := 0.0
	var k1 := 0.999        # its decay and its attack, per sample
	var k2 := 0.9
	var am_rate := 0.0     # a pulse over it (Hz; 0 none), how deep, and its phase
	var am_depth := 0.0
	var am_ph := 0.0
	var s := PackedFloat64Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0])   # svf L (2), svf R (2), brown L, brown R

	func strike(amount: float, decay: float, attack: float, sr: float) -> void:
		k1 = exp(-1.0 / maxf(1.0, decay * sr))
		k2 = exp(-1.0 / maxf(1.0, attack * sr))
		# the peak of e1 - e2 struck at 1 is under 1: scaled so `amount` is the peak
		var tp := log(k2 / k1) / (log(k2) - log(k1)) if absf(log(k2) - log(k1)) > 1e-9 else 0.0
		var peak := maxf(0.05, pow(k1, tp) - pow(k2, tp))
		e1 += amount / peak
		e2 += amount / peak

	## Struck to a peak: as [method strike], with [param peak] the height the envelope really reaches. ([method strike]'s own
	## scale is the envelope one sample after the strike, floored at 0.05 - so its `amount` is a fraction of the peak, about a
	## fourteenth for a slap. This one is for a level worked out, not tuned.)
	func hit(peak: float, decay: float, attack: float, sr: float) -> void:
		k1 = exp(-1.0 / maxf(1.0, decay * sr))
		k2 = exp(-1.0 / maxf(1.0, attack * sr))
		var l1 := log(k1)
		var l2 := log(k2)
		var top := 1.0
		if l1 - l2 > 1e-9:
			var tp := log(l2 / l1) / (l1 - l2)
			top = maxf(0.05, pow(k1, tp) - pow(k2, tp))
		e1 += peak / top
		e2 += peak / top


## One eddy of the wind's body: pink noise, a 24 dB low-pass (two state-variable stages), its own slow drift of cutoff and level
## and its own place.
class Eddy:
	var share := 1.0       # its cutoff, beside the wind's (EDDIES)
	var tau := 2.0         # how slowly it drifts (EDDY_DRIFT)
	var drift := 0.0       # its course, smoothed noise of unit size
	var place := 0.0       # where it wanders, -1 to 1
	var fc := 600.0
	var tone := 1.0        # the wind's tone ([constant TONE])
	var gl := 0.0
	var gr := 0.0
	var gl0 := 0.0
	var gr0 := 0.0
	var s := PackedFloat64Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])   # two svf stages, three pink poles


## One call sounding ([method _run_call]): its source - a tone (a sine with a little of its octave: chirps, trills, squeaks), a
## voice (a sawtooth with its edges smoothed so a high one does not alias: coos, croaks) or breath (noise: huffs, purrs, snores) -
## through two formants, its pitch and its level each a closed form of the call's own time, and its ears. Its own dice ([member
## rng]), so a call sounds the same whatever else is sounding.
class Call:
	var kind := ""
	var start := 0           # the sample it starts on, counted from the soundscape's first
	var dur := 0.0
	var parts := PackedFloat32Array()   # a purr's breaths; a snore's breath in, out and rest, again
	var f0 := 440.0          # its pitch at the start (Hz), and how far it slides over the call
	var glide := 1.0
	var fm := 0.0            # a trill's warble (Hz), and how deep
	var fm_depth := 0.0
	var am := 0.0            # a purr's or a snore's rattle (Hz)
	var tone := 1.0          # how much of it is the tone or the voice, and how much breath
	var air := 0.0
	var voiced := false      # a sawtooth, else a sine
	var tonal := false       # its first formant follows its pitch: a whistle
	var jitter := 0.0        # a croak's roughness: each period its own length and level
	var f1 := 500.0
	var q1 := 2.0
	var f2 := 1500.0
	var q2 := 3.0
	var g2 := 0.0
	var amp := 0.3
	var attack := 0.01
	var release := 0.05
	var dull := 0.5          # a one-pole low-pass for distance, per sample
	var gl := 0.5
	var gr := 0.5
	var ph := 0.0            # the source's phase, 0-1
	var am_ph := 0.0
	var per_amp := 1.0       # this period's level and length beside the pitch (a croak's jitter)
	var per_len := 1.0
	var rng := 1
	var s := PackedFloat64Array([0.0, 0.0, 0.0, 0.0, 0.0])   # two svf (two each), the low-pass


var _sr := 22050.0
var _t0 := 0.0
var _n := 0                       # samples rendered, whole blocks
var _rng := 0x9e3779b9
var _sound := {}
var _wind := {}
var _bands: Array[Band] = []
var _ol := PackedFloat32Array()   # rendered and not yet handed out
var _or := PackedFloat32Array()
var _oat := 0
var _bl := PackedFloat32Array()   # this block
var _br := PackedFloat32Array()
var _gain := 0.0                  # the dial: level, how hard the moving parts hit, brightness
var _gain0 := 0.0
var _contrast := 1.0
var _snap := 1.0
var _bright := 1.0
var _lp := Vector2.ZERO
var _limit := 1.0
var _wet := 0.3                   # how much of the place is its space (SPACE_WET)
var _lines: Array[PackedFloat32Array] = []
var _line_at := PackedInt32Array()
var _line_g := PackedFloat32Array()
var _line_lp := PackedFloat32Array()
var _line_a := 0.5
var _floor := 0.3                 # how far a place may ebb below its typical loudness (see _ebb)
var _task := -1                   # the worker rendering ahead ([method prefetch]), or -1
var _fresh_l := PackedFloat32Array()
var _fresh_r := PackedFloat32Array()
var _duck := 0.0
var _speed := 0.0                 # the wind heard, 0 still to ~1.3 a strong gust (eased per block)
var _gust := 0.0                  # how much of it is gust, 0-1
var _turb := 0.0                  # the air's slow raggedness, about -1 to 1
var _drift := 0.0                 # its two smoothed noises (see _air)
var _shimmer := 0.0
var _held := -1.0                 # the wind heard (m/s): quick to rise, slow to let go
var _log1 := INF                  # its two smoothing stages, in the log of the speed
var _log2 := INF
var _breath := Vector3.ZERO       # the phases of the sound's own slow swells
var _lag := 0.0                   # the leaves' wind: a moment behind the air's
var _side := 0.0                  # where the air comes from now: -1 the reader's left, 1 their right
# the sine voices (bubbles, chirps): phase step, its glide, envelope, ears
const VOICES := 32
var _vw := PackedFloat64Array()
var _vg := PackedFloat64Array()
var _ve1 := PackedFloat64Array()
var _ve2 := PackedFloat64Array()
var _vk1 := PackedFloat64Array()
var _vk2 := PackedFloat64Array()
var _vph := PackedFloat64Array()
var _vl := PackedFloat64Array()
var _vr := PackedFloat64Array()

# each layer's bands and its own state
var _w := {}
var _wa := {}
var _ra := {}
var _fi := {}
var _st := {}
var _in := {}
var _ride := {}                   # the table's ride (Rides.plan), heard when the sound names it
var _ri := {}
var _seed := 0                    # the place's seed, as made: the creatures' plan is drawn from it
var _cr: Array = []               # the creatures heard: [{c, ci, bodies, next_k, queue}]
# each part's volume, linear (its `volume`, dB): what its bands, eddies, bubbles and calls are scaled by
var _gains := {}
# each part's tone, as a ratio (its `tone`): what its bands', eddies' and bubbles' frequencies are moved by
var _tones := {}
var _making := ""                 # the part whose bands and bubbles are being made now
var _calls: Array[Call] = []      # their calls sounding now
var _crng := 1                    # the creatures' own dice: a creature added changes nothing else in a place

static var _noise := PackedFloat32Array()
static var _noise_lock := Mutex.new()


## A soundscape for [param sound] ([method sanitize]d, as [method of_table] gives it) with the wind
## [param wind] ([method Winds.plan], or `{}`) and the ride [param ride] ([method Rides.plan], or `{}`), at
## [param sample_rate], its first sample at show time [param t0]. [param seed] makes the same place sound
## the same every time it is played.
func _init(sound: Dictionary, wind: Dictionary, seed: int, sample_rate: int, t0 := 0.0, ride := {}) -> void:
	_sr = float(maxi(8000, sample_rate))
	_t0 = t0
	_sound = sound
	_wind = wind
	_ride = ride
	_rng = (hash([seed, "sound"]) & 0x7FFFFFFF) | 1
	_seed = seed
	_crng = (hash([seed, "creatures"]) & 0x7FFFFFFF) | 1
	_breath = Vector3(_rand() * TAU, _rand() * TAU, _rand() * TAU)
	_bl.resize(CR)
	_br.resize(CR)
	# one by one: a packed array put in an Array literal is a copy, and resizing it there resizes nothing
	_vw.resize(VOICES)
	_vg.resize(VOICES)
	_ve1.resize(VOICES)
	_ve2.resize(VOICES)
	_vk1.resize(VOICES)
	_vk2.resize(VOICES)
	_vph.resize(VOICES)
	_vl.resize(VOICES)
	_vr.resize(VOICES)
	_table()
	_space()
	_setup()
	set_level(0.5)


## Whether there is anything to hear.
func active() -> bool:
	return not _bands.is_empty() or _in.has("crickets") or not _cr.is_empty()


## A part's tone [param tone] ([constant TONE]) as the ratio its frequencies are moved by: 1 at 0, exactly.
static func tone_ratio(tone: float) -> float:
	return pow(2.0, clampf(tone, TONE.x, TONE.y) * TONE_OCTAVES)


## The dial's level at [param d], 0-1, in dB over the layers' own ([constant LEVEL_DB]).
static func level_db(d: float) -> float:
	return lerpf(LEVEL_DB.x, LEVEL_DB.y, clampf(d, 0.0, 1.0))


## THE DIAL, 0-1: the level, how hard what moves strikes, and how bright it is - distance, in one.
func set_level(d: float) -> void:
	d = clampf(d, 0.0, 1.0)
	_gain = 0.0 if d <= 0.0 else db_to_linear(level_db(d)) * smoothstep(0.0, FADE_IN, d)
	_contrast = lerpf(0.55, 1.5, d)
	_snap = lerpf(0.4, 1.25, d)
	# the floor sinks as the dial rises - more contrast, never silence: -6 dB low, -11 dB at the top
	_floor = db_to_linear(lerpf(FLOOR_DB.x, FLOOR_DB.y, d))
	_wet = lerpf(SPACE_WET.x, SPACE_WET.y, d)
	var fc := lerpf(2400.0, 12000.0, d)
	_bright = 1.0 - exp(-TAU * minf(fc, _sr * 0.45) / _sr)
	if _n == 0:
		_gain0 = _gain


## The voice with the place under it: [param voice] with this many samples of the soundscape added, ducked under speech, and the
## next call carrying on where this one stopped.
func mix(voice: PackedVector2Array) -> PackedVector2Array:
	var n := voice.size()
	_fill(n)
	var out := PackedVector2Array()
	out.resize(n)
	var d := _duck
	var ka := 1.0 - exp(-1.0 / (DUCK_ATTACK * _sr))
	var kr := 1.0 - exp(-1.0 / (DUCK_RELEASE * _sr))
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
## alone touches the synthesis while it runs; [method mix] waits for it before going on.
func prefetch(seconds := 1.5) -> void:
	_collect(false)
	if _task < 0 and _ol.size() - _oat < int(seconds * _sr):
		_task = WorkerThreadPool.add_task(_ahead.bind(int(seconds * _sr)), false, "soundscape")


## Wait for the worker, if one is running - before this is let go.
func finish() -> void:
	_collect(true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)


func _ahead(n: int) -> void:
	var l := PackedFloat32Array()
	var r := PackedFloat32Array()
	for i in ceili(float(n) / float(CR)):
		_block()
		l.append_array(_bl)
		r.append_array(_br)
	_fresh_l = l
	_fresh_r = r


func _collect(wait: bool) -> void:
	if _task < 0 or (not wait and not WorkerThreadPool.is_task_completed(_task)):
		return
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	_ol.append_array(_fresh_l)
	_or.append_array(_fresh_r)
	_fresh_l = PackedFloat32Array()
	_fresh_r = PackedFloat32Array()


func _fill(n: int) -> void:
	if _ol.size() - _oat < n:
		_collect(true)
	while _ol.size() - _oat < n:
		_block()
		_ol.append_array(_bl)
		_or.append_array(_br)


static func _table() -> PackedFloat32Array:
	_noise_lock.lock()
	if _noise.is_empty():
		var r := RandomNumberGenerator.new()
		r.seed = 0x5ca9e
		var t := PackedFloat32Array()
		t.resize(_NM + 1)
		for i in t.size():
			t[i] = r.randf_range(-1.0, 1.0) * 1.7320508     # unit variance
		_noise = t
	_noise_lock.unlock()
	return _noise


func _rand() -> float:
	var x := _rng
	x ^= (x << 13) & 0xFFFFFFFF
	x ^= x >> 17
	x ^= (x << 5) & 0xFFFFFFFF
	_rng = x
	return float(x) / 4294967296.0


func _range(a: float, b: float) -> float:
	return a + (b - a) * _rand()


## Log-normal around 1: how hard a drop, a crackle or a slap is.
func _hard(spread: float) -> float:
	var u := maxf(1e-6, _rand())
	return exp(spread * sqrt(-2.0 * log(u)) * cos(TAU * _rand()) - 0.5 * spread * spread)


func _band(src: int, mode: int, fc: float, q: float, wide: bool) -> Band:
	var b := Band.new()
	b.src = src
	b.mode = mode
	b.fc = fc
	b.q = q
	b.wide = wide
	b.part = _making
	b.tone = float(_tones.get(_making, 1.0))
	_bands.append(b)
	return b


## Constant-power ears for a sound at [param from] degrees (90 the reader's right), never hard to one side.
static func _ears(from: float, width := 0.8) -> Vector2:
	return _pan(sin(deg_to_rad(from)) * width)


## The ears for a balance [param p], -1 the left to 1 the right: the far ear never more than [constant MOST_APART] dB under the
## near one, and the power the same wherever it is. A sound to one side is heard in both ears, quieter in the far one - the head
## shadows it by some 6-10 dB, not wholly. The voice's own Lean holds the same line (never past 70/30, [VoiceFX]).
static func _pan(p: float) -> Vector2:
	p = clampf(p, -1.0, 1.0)
	var far := db_to_linear(-MOST_APART * absf(p))
	var near := sqrt(2.0 / (1.0 + far * far))
	far *= near
	return Vector2(far, near) if p >= 0.0 else Vector2(near, far)


func _setup() -> void:
	for part in LAYERS:
		if _sound.get(part) is Dictionary:
			_gains[part] = db_to_linear(float((_sound[part] as Dictionary).get("volume", 0.0)))
			_tones[part] = tone_ratio(float((_sound[part] as Dictionary).get("tone", 0.0)))
	_making = "wind"
	if _sound.get("wind") is Dictionary and not _wind.is_empty():
		var w: Dictionary = _sound["wind"]
		var through := String(w["through"])
		# This wind's typical gust, as the sound reckons speed: its breeze and an average gust over it
		var peaks: PackedFloat32Array = _wind["peaks"]
		var mean := 0.0
		for p in peaks:
			mean += p
		mean = mean / float(peaks.size()) * 0.75 if not peaks.is_empty() else 0.0
		_w = {"level": float(w["level"]), "through": through, "at": w.get("from"),
			"ref": maxf(0.03, (float(_wind["breeze"]) + mean) / Winds.FULL),
			"low": _band(1, 0, 200.0, 0.7, false)}
		var eddies: Array = []
		for i in EDDIES.size():
			var e := Eddy.new()
			e.share = float(EDDIES[i])
			e.tone = float(_tones.get("wind", 1.0))
			e.tau = float(EDDY_DRIFT[i])
			e.place = _rand() * 2.0 - 1.0
			eddies.append(e)
		_w["eddies"] = eddies
		match through:
			"trees", "grass":
				_w["leaves"] = _band(0, 1, 3000.0, 0.6 if through == "trees" else 0.7, true)
				_w["fl"] = Vector2.ZERO
			"rigging":
				var tones: Array = []
				for i in 3:
					var b := _band(0, 3, 800.0, 38.0, false)
					tones.append([b, _range(420.0, 1500.0), [-0.55, 0.0, 0.55][i]])
				_w["tones"] = tones
			"tunnel":
				var f0 := _range(55.0, 95.0)
				_w["modes"] = [[_band(0, 3, f0, 6.0, false), f0, 0.05], [_band(0, 3, f0 * 2.0, 7.0, false), f0 * 2.0, 0.035],
					[_band(0, 3, f0 * 3.07, 8.0, false), f0 * 3.07, 0.02]]
			"eaves":
				# broad enough not to beat: a narrower moan whirrs like something spinning
				_w["moan"] = _band(0, 3, 220.0, 3.5, false)
				_w["gap"] = _band(0, 3, 900.0, 16.0, false)
			"canvas":
				# struck, never steady, and two of each in turn: a flap's tail is still sounding
				# when the next one lands
				_w["flaps"] = [_band(0, 1, 230.0, 1.2, false), _band(0, 1, 230.0, 1.2, false)]
				_w["snaps"] = [_band(0, 1, 1500.0, 1.4, false), _band(0, 1, 1500.0, 1.4, false)]
				for b in (_w["flaps"] as Array) + (_w["snaps"] as Array):
					(b as Band).steady = 0.0
				_w["flap_in"] = _range(0.2, 1.2)
				_w["flap_k"] = 0
				_w["flap_back"] = 0.0
	_making = "water"
	if _sound.get("water") is Dictionary:
		var x: Dictionary = _sound["water"]
		var kind := String(x["kind"])
		_wa = {"kind": kind, "size": float(x["size"]), "from": float(x["from"]), "ears": _ears(float(x["from"])),
			"far": float(x["distance"]),
			"next": _range(0.5, 3.0), "waves": [], "ph": Vector2(_rand() * TAU, _rand() * TAU), "plinks": []}
		if kind == "shore":
			_wa["body"] = _band(0, 1, 500.0, 0.7, true)
			_wa["roar"] = _band(1, 0, 300.0, 0.7, false)
			_wa["fizz"] = _band(0, 1, 5000.0, 0.6, true)
		else:
			_wa["swell"] = _band(1, 0, 220.0, 0.7, false)
			_wa["wash"] = _band(0, 1, 500.0, 0.8, true)
			_wa["slaps"] = [_band(0, 1, 400.0, 1.4, false), _band(0, 1, 400.0, 1.4, false)]
			# broad and unpulsed: the water running back off the hull, not a sound of its own
			_wa["sloshes"] = [_band(0, 1, 800.0, 0.8, false), _band(0, 1, 800.0, 0.8, false)]
			for b in (_wa["slaps"] as Array) + (_wa["sloshes"] as Array):
				(b as Band).steady = 0.0
			var spray := _band(0, 1, 5500.0, 0.5, true)
			spray.steady = 0.0
			_wa["spray"] = spray
			_wa["k"] = 0
	_making = "rain"
	if _sound.get("rain") is Dictionary:
		var r: Dictionary = _sound["rain"]
		var on: Dictionary = RAINS[String(r["on"])]
		_ra = {"on": String(r["on"]), "strength": float(r["strength"]), "spec": on, "next": 0.0, "k": 0,
			"hiss": _band(0, 1, float(on["hiss"]), 0.5, true), "drops": []}
		if String(r["on"]) != "water":
			for i in 4:
				var b := _band(0, 1, float(on["fc"]), float(on["q"]), false)
				b.steady = 0.0
				(_ra["drops"] as Array).append(b)
		else:
			# drops on water: a small splash each, and the plink of its bubble
			for i in 2:
				var b := _band(0, 1, 3000.0, 1.0, false)
				b.steady = 0.0
				(_ra["drops"] as Array).append(b)
	_making = "fire"
	if _sound.get("fire") is Dictionary:
		var f: Dictionary = _sound["fire"]
		_fi = {"size": float(f["size"]), "from": float(f["from"]), "ears": _ears(float(f["from"]), 0.7),
			"far": float(f["distance"]),
			"roar": _band(1, 0, 200.0, 0.7, false), "hiss": _band(0, 1, 3500.0, 0.5, true), "flame": 0.0, "flick": 0.0,
			"next": _range(0.05, 0.5), "k": 0, "crackles": [], "follow": 0}
		for i in 4:
			var b := _band(0, 1, 3000.0, 2.5, false)
			b.steady = 0.0
			(_fi["crackles"] as Array).append(b)
	_making = "stream"
	if _sound.get("stream") is Dictionary:
		var s: Dictionary = _sound["stream"]
		_st = {"size": float(s["size"]), "from": float(s["from"]), "ears": _ears(float(s["from"]), 0.7),
			"far": float(s["distance"]),
			"burble": _band(0, 1, 700.0, 0.6, true), "low": _band(1, 0, 350.0, 0.7, false), "next": 0.0, "mod": 0.0}
	_making = "ride"
	if _sound.get("ride") is Dictionary and not _ride.is_empty():
		var on := String(_ride["on"])
		var tone: Dictionary = RIDE_TONES[on]
		_ri = {"level": float((_sound["ride"] as Dictionary)["level"]), "tone": tone, "row": Rides.ON[on],
			"rumble": _band(1, 0, float(tone["rumble"]), 0.7, false), "k": 0, "rattle": []}
		if float(tone["roll"]) > 0.0:
			_ri["roll"] = _band(0, 1, float(tone["roll"]), 0.6, true)
		# struck, in turn, so a tail still rings when the next knock lands
		for part in ["thumps", "ticks"]:
			var bs: Array = []
			for i in 3:
				var b := _band(0, 1, float(tone["thump"] if part == "thumps" else maxf(float(tone["tick"]), 1000.0)),
					1.3 if part == "thumps" else 1.8, false)
				b.steady = 0.0
				bs.append(b)
			_ri[part] = bs
		var thud := _band(1, 0, float(tone["thump"]) * 0.55, 0.9, false)
		thud.steady = 0.0
		_ri["thud"] = thud
	_making = "insects"
	if _sound.get("insects") is Dictionary:
		var i: Dictionary = _sound["insects"]
		var kind := String(i["kind"])
		var strength := float(i["strength"])
		# how many (none told: as drawn), how high (an octave and a half round their own) and how quickly (a third to three times)
		var amount := float(i.get("amount", -1.0))
		var pitch := pow(2.0, (float(i.get("pitch", 0.5)) - 0.5) * 1.6)
		var pace := pow(3.0, (float(i.get("pace", 0.5)) - 0.5) * 2.0)
		if kind == "crickets":
			var crickets: Array = []
			var n := 3 + int(_rand() * 3.0)
			if amount >= 0.0:
				n = maxi(1, roundi(lerpf(1.0, float(CRICKETS_MOST), amount)))
			# many sing as a field does, not louder for each one more
			var each := sqrt(4.0 / float(n)) if amount >= 0.0 else 1.0
			for c in n:
				crickets.append({"f": _range(3900.0, 5200.0) * pitch, "every": _range(0.5, 1.1) / pace, "pulses": 3
					+ int(_rand() * 2.0),
					"gap": _range(0.026, 0.038) / sqrt(pace), "amp": _range(0.35, 1.0) * each,
						"ears": _ears(_range(0.0, 360.0), 0.85),
					"next": _range(0.0, 1.0), "sing": _range(4.0, 20.0)})
			_in = {"crickets": crickets, "strength": strength}
		else:
			# A chorus in the trees, never two whines: each of two groups swelling and fading in turn is several cicadas at once,
			# each its own broad band and its own shallow pulse, so the pulses blur into the shimmer of a chorus some way off (two
			# narrow bands chopped at one rate screech).
			var bands: Array = []
			var voices_n := CICADAS if amount < 0.0 else maxi(1, roundi(lerpf(1.0, float(CICADAS * 3), amount)))
			for c in 2:
				var from := _range(0.0, 360.0)
				var voices: Array = []
				for v in voices_n:
					var b := _band(0, 1, _range(4000.0, 6500.0) * pitch, _range(1.4, 2.2), false)
					b.am_rate = _range(110.0, 420.0) * pace
					b.am_depth = _range(0.25, 0.45)
					voices.append({"band": b, "ears": _ears(from + _range(-40.0, 40.0), 0.8)})
				bands.append({"voices": voices, "t": _range(-8.0, 0.0), "rise": 3.0 / pace,
					"hold": _range(4.0, 10.0) / pace, "fall": 2.5 / pace, "rest": _range(5.0, 18.0) / pace})
			_in = {"cicadas": bands, "strength": strength}
	if _sound.get("creatures") is Array:
		# each creature's plan from the window that could still be sounding when the soundscape starts
		var cs: Array = _sound["creatures"]
		for ci in cs.size():
			_cr.append({"c": cs[ci], "ci": ci, "bodies": _bodies(cs[ci], _seed, ci),
				"next_k": floori((_t0 - LONGEST_CALL) / CREATURE_WINDOW), "queue": []})


# --- a block ------------------------------------------------------------------------------------------

func _block() -> void:
	var t := _t0 + float(_n) / _sr
	var dt := float(CR) / _sr
	_bl.fill(0.0)
	_br.fill(0.0)
	for b in _bands:
		b._gl0 = b.gl
		b._gr0 = b.gr
	_air(t, dt)
	if not _w.is_empty():
		_making = "wind"
		_wind_block(dt)
	if not _wa.is_empty():
		_making = "water"
		_water_block(t, dt)
	if not _ra.is_empty():
		_making = "rain"
		_rain_block(t, dt)
	if not _fi.is_empty():
		_making = "fire"
		_fire_block(t, dt)
	if not _st.is_empty():
		_making = "stream"
		_stream_block(dt)
	if not _in.is_empty():
		_making = "insects"
		_insects_block(t, dt)
	if not _ri.is_empty():
		_making = "ride"
		_ride_block(t, dt)
	if not _cr.is_empty():
		_making = "creatures"
		_creatures_block(t, dt)
	for b in _bands:
		_run(b)
	if _w.has("eddies"):
		for e in _w["eddies"]:
			_run_eddy(e)
	_run_voices()
	_run_space()
	# the dial: level eased across the block, then the brightness of distance
	# the dial's level, and the fade in at the start (a smoothstep, eased across the block)
	var fn := FADE * _sr
	var f0 := smoothstep(0.0, fn, float(_n))
	var f1 := smoothstep(0.0, fn, float(_n + CR))
	var g0 := _gain0 * f0
	var dg := (_gain * f1 - _gain0 * f0) / float(CR)
	var a := _bright
	var lp := _lp
	var peak := 0.0
	for i in CR:
		var g := g0 + dg * float(i)
		lp.x += a * (_bl[i] * g - lp.x)
		lp.y += a * (_br[i] * g - lp.y)
		_bl[i] = lp.x
		_br[i] = lp.y
		peak = maxf(peak, maxf(absf(lp.x), absf(lp.y)))
	_lp = lp
	# THE LIMITER: closes on a block that would pass the ceiling (eased in across it), opens slowly
	var lim0 := _limit
	var lim := minf(lim0 + (1.0 - lim0) * (1.0 - exp(-dt / LIMIT_RELEASE)), CEILING / maxf(peak, 1e-9))
	if lim < 1.0 or lim0 < 1.0:
		var dl := (lim - lim0) / float(CR)
		for i in CR:
			var l := minf(lim0 + dl * float(i), CEILING / maxf(1e-9, maxf(absf(_bl[i]), absf(_br[i]))))
			_bl[i] *= l
			_br[i] *= l
	_limit = lim
	_gain0 = _gain
	_n += CR
	# On a worker, a breath now and then: GDScript calls in a tight worker loop can starve the main thread (TableFormat._breathe).
	if (_n / CR) % 16 == 0 and OS.get_thread_caller_id() != OS.get_main_thread_id():
		OS.delay_usec(0)


## The wind heard at [param t]: the table's plan, with the quick turbulence real air has over it (the plan's breeze and gusts are
## seconds long; a gust is ragged within).
func _air(t: float, dt: float) -> void:
	if _wind.is_empty():
		return
	var s := Winds.speed_at(_wind, t + LEAD)
	var breeze := Winds.breeze_at(_wind, t + LEAD)
	# Real air is ragged - slowly: a drift over a second or two and a little shimmer, each a smoothed noise scaled back to unit
	# size (a faster, deeper noise moves the level and the rush's pitch and churns in a gust).
	var k1 := 1.0 - exp(-dt / 1.5)
	var k2 := 1.0 - exp(-dt / 0.35)
	_drift += (_rand() * 2.0 - 1.0 - _drift) * k1
	_shimmer += (_rand() * 2.0 - 1.0 - _shimmer) * k2
	var drift := clampf(_drift / sqrt(k1 / 6.0), -2.0, 2.0)
	var shimmer := clampf(_shimmer / sqrt(k2 / 6.0), -2.0, 2.0)
	_turb = drift * 0.5
	var target := log(maxf(0.01, s * (1.0 + 0.12 * drift + 0.04 * shimmer)))
	if _log2 == INF:
		_log1 = target
		_log2 = target
	var k := 1.0 - exp(-dt / (HOLD.x if target > _log2 else HOLD.y))
	_log1 += (target - _log1) * k
	var was := _log2
	_log2 += (_log1 - _log2) * k
	# the dial's contrast steepens the loudness a speed makes: the limit is on the loudness, at every setting
	_log2 = minf(_log2, was + RISE_MOST / maxf(1.0, _contrast) * dt)
	_held = exp(_log2)
	var breath := 1.0 + BREATH * (0.5 * sin(TAU * t / float(BREATHS[0]) + _breath.x)
		+ 0.3 * sin(TAU * t / float(BREATHS[1]) + _breath.y) + 0.2 * sin(TAU * t / float(BREATHS[2]) + _breath.z))
	var w := maxf(0.0, _held / Winds.FULL * breath)
	_speed = w
	_gust = clampf((_held - breeze) / Winds.FULL, 0.0, 1.0)
	_lag += (w - _lag) * (1.0 - exp(-dt / 0.35))
	# Which way it blows now: the breeze's way and each gust's own, by how hard each blows - so a gust that veers moves the
	# balance with it. The air comes from the opposite way it goes.
	var v: Vector2 = (_wind["dir"] as Vector2) * breeze
	var span := Winds._blowing(_wind, t)
	var dirs: PackedVector2Array = _wind["dirs"]
	var peaks: PackedFloat32Array = _wind["peaks"]
	for i in range(span.x, span.y):
		v += dirs[i] * peaks[i] * Winds.swell(_wind, i, t)
	var side := -v.x / v.length() if v.length() > 1e-5 else 0.0
	_side += (side - _side) * (1.0 - exp(-dt / 0.3))


## A place ebbs and flows, never to nothing: [param rel] is how hard it is now beside how hard it usually is (1 its typical gust
## or wave), shaped by [param e] (the dial's contrast), with a floor [param f] under it - the two added as powers, so the floor is
## a soft knee and not a corner. (A loudness that is a power of the wind's speed alone falls silent between gusts, since a breeze
## is a quarter of a gust's speed.)
##
## Above its typical gust a place swells more gently than below it (a square root of the excess), so the strongest gust of a show
## stands out without leaping 20 dB over the rest.
static func _ebb(rel: float, e: float, f: float) -> float:
	var r := clampf(rel, 0.0, 3.0)
	if r > 1.0:
		r = 1.0 + sqrt(r - 1.0) * 0.45
	return sqrt(pow(r, 2.0 * e) + f * f)


## The wind heard, by what it blows through. Its loudness follows the wind beside the wind's own typical gust (`ref`, from its
## plan), so a light breeze ebbs and swells as much as a gale does; how strong the wind is sets the place's level only gently (its
## square root), and the agent's `level` is the volume. What sounds only in a gust (a moan, rigging singing, canvas flapping)
## waits for this wind's gusts, not for some absolute speed a breeze never reaches. The pitches follow the real speed.
func _wind_block(dt: float) -> void:
	# the agent's level, gently: 0.3 is quieter than the rest, not a tenth as loud
	var lvl := pow(float(_w["level"]), 0.6) * 2.6
	var w := _speed
	var c := _contrast
	var ref := float(_w["ref"])
	var rel := w / ref
	var size := sqrt(minf(ref, 1.3))
	var through := String(_w["through"])
	var low: Band = _w["low"]
	# Where it is heard: at the opening it gets in by, or louder on the side it blows from
	var at: Variant = _w.get("at")
	var ears := _ears(float(at), 0.85) if at != null else _pan(0.55 * _side)
	var rg := lvl * 0.3 * size * _ebb(rel, 0.9 * c, _floor)
	# the wind's cutoff: brighter as it blows harder, darker through walls and in a passage
	var curve := Vector2(380.0, 900.0)
	if through == "eaves":
		curve = Vector2(260.0, 380.0)
	elif through == "tunnel":
		curve = Vector2(220.0, 450.0)
	elif through in ["trees", "grass"]:
		rg *= 0.6
	var fw := curve.x + curve.y * minf(w, 1.3)
	# A gust brightens as much as it swells: a low-pass on pink noise passes more as its cutoff rises, so the eddies give some of
	# that back, or a gust's brightening would come in as loudness on top of its own
	rg *= pow(fw / (curve.x + curve.y * minf(ref, 1.3)), -0.35)
	# The eddies: each drifting on its own course round the wind's cutoff and level, at its own place round where the wind is
	# heard
	var centre := (float(at) if at != null else 0.0)
	for e in _w["eddies"]:
		var ed: Eddy = e
		var k := 1.0 - exp(-dt / ed.tau)
		ed.drift += (_rand() * 2.0 - 1.0 - ed.drift) * k
		var m := clampf(ed.drift / sqrt(k / 6.0), -2.0, 2.0)
		ed.place = clampf(ed.place + (_rand() * 2.0 - 1.0) * sqrt(dt) * 0.25, -1.0, 1.0)
		# slow and shallow: a quick, deep drift is itself a gust
		ed.fc = fw * ed.share * pow(2.0, 0.35 * m)
		var eg := rg * 0.45 / sqrt(float(EDDIES.size())) * (1.0 + 0.15 * m)
		var pe := _pan(clampf(0.55 * _side + EDDY_WANDER * ed.place, -1.0, 1.0)) if at == null \
			else _pan(clampf(sin(deg_to_rad(centre)) * 0.85 + 0.15 * ed.place, -1.0, 1.0))
		ed.gl = eg * pe.x
		ed.gr = eg * pe.y
	# The rumble: under the rush, and up only in a real gust
	low.fc = 220.0 + 160.0 * minf(w, 1.3)
	var lg := lvl * (0.16 if through == "tunnel" else 0.09) * size * _ebb(rel, 1.3 * c, _floor * 0.3)
	low.gl = lg * ears.x
	low.gr = lg * ears.y
	match through:
		"trees", "grass":
			var leaves: Band = _w["leaves"]
			var trees := through == "trees"
			# the leaves clatter: each ear's own flutter, sparse in a breath and dense in a gust
			var fl: Vector2 = _w["fl"]
			var k := 0.45 if trees else 0.2
			fl.x += (_rand() * _rand() * 2.2 - fl.x) * k
			fl.y += (_rand() * _rand() * 2.2 - fl.y) * k
			_w["fl"] = fl
			var lw := minf(_lag, 1.4)
			var lrel := _lag / ref
			leaves.fc = (2400.0 + 2400.0 * lw) if trees else (1600.0 + 1300.0 * lw)
			var depth := clampf(0.8 - 0.35 * lrel, 0.2, 0.8)
			var base := lvl * (0.3 if trees else 0.25) * size * _ebb(lrel, 1.1 * c, _floor)
			# leaves are all round: they lean with the wind, but less
			var le := _pan(0.3 * _side) if at == null else ears
			leaves.gl = base * (1.0 - depth + depth * fl.x) * le.x
			leaves.gr = base * (1.0 - depth + depth * fl.y) * le.y
		"rigging":
			for tone in _w["tones"]:
				var b: Band = tone[0]
				b.fc = float(tone[1]) * (0.5 + 0.7 * minf(w, 1.3)) * (1.0 + 0.01 * _turb)
				var tg := lvl * 0.04 * size * pow(smoothstep(0.6, 1.6, rel), 2.0 * c)
				var e := _pan(float(tone[2]) + 0.3 * _side) if at == null else ears
				b.gl = tg * e.x
				b.gr = tg * e.y
		"eaves":
			var moan: Band = _w["moan"]
			var gap: Band = _w["gap"]
			moan.fc = 150.0 + 230.0 * minf(w, 1.3)
			var mg := lvl * 0.1 * size * pow(smoothstep(0.4, 1.5, rel), 1.5 * c)
			moan.gl = mg * ears.x
			moan.gr = mg * ears.y
			gap.fc = 760.0 + 420.0 * minf(w, 1.3)
			var gg := lvl * 0.028 * size * pow(smoothstep(0.9, 1.8, rel), 2.0 * c)
			gap.gl = gg * ears.x
			gap.gr = gg * ears.y
		"canvas":
			# Cloth flaps one flap at a time: each a thump of its own strength and pitch, the gaps between them uneven, now and
			# then the cloth filling and holding (a lull), now and then coming straight back (a double). Quicker and harder as the
			# wind rises.
			var fg := lvl * 0.6 * size * pow(smoothstep(0.35, 1.2, rel), 1.4 * c)
			var sg := lvl * 0.18 * _snap * size * pow(smoothstep(0.8, 1.7, rel), 1.6 * c)
			var left := float(_w["flap_in"]) - dt
			if left <= 0.0:
				var k := int(_w["flap_k"])
				_w["flap_k"] = k + 1
				var back := float(_w["flap_back"])
				var hit := (back if back > 0.0 else _range(0.3, 1.0) * _range(0.5, 1.0))
				# as loud at its hardest as a pulse's own peaks would be (twice its level)
				if fg * hit > 1e-5:
					var flap: Band = (_w["flaps"] as Array)[k % 2]
					flap.fc = _range(170.0, 330.0)
					flap.gl = ears.x
					flap.gr = ears.y
					flap.hit(2.0 * fg * hit, _range(0.05, 0.13), _range(0.005, 0.012), _sr)
				if hit > 0.6 and sg * hit > 1e-5:
					var snap: Band = (_w["snaps"] as Array)[k % 2]
					snap.fc = _range(1200.0, 2200.0)
					snap.gl = ears.x
					snap.gr = ears.y
					snap.hit(2.0 * sg * hit, _range(0.015, 0.04), 0.001, _sr)
				var rate := (1.8 + 5.5 * minf(w, 1.3)) * (1.0 + 0.25 * _turb)
				# the wait for the next: never at once, and as likely short as long (an exponential
				# wait, as of things that happen by chance) - its long ones are the cloth filling
				# and holding
				left = (0.3 + 0.8 * -log(maxf(_rand(), 1e-4))) / rate
				_w["flap_back"] = 0.0
				if back <= 0.0 and _rand() < 0.25:
					left = _range(0.06, 0.16)                  # ...and straight back, softer
					_w["flap_back"] = hit * _range(0.35, 0.7)
			_w["flap_in"] = left
		"tunnel":
			# A hollow: the passage's own modes, a low howl that rises with the air and booms in a gust
			for mode in _w["modes"]:
				var b: Band = mode[0]
				b.fc = float(mode[1]) * (1.0 + 0.06 * minf(w, 1.3) + 0.01 * _turb)
				var tg := lvl * float(mode[2]) * 0.7 * size * pow(smoothstep(0.25, 1.4, rel), 1.8 * c)
				b.gl = tg * ears.x
				b.gr = tg * ears.y


func _water_block(t: float, dt: float) -> void:
	var kind := String(_wa["kind"])
	var size := float(_wa["size"])
	var e: Vector2 = _wa["ears"]
	var far := float(_wa["far"])
	var near := lerpf(1.0, 0.35, far)
	var dull := lerpf(1.0, 0.35, far)
	var c := _contrast
	var rough := size * (0.85 + 0.3 * _gust)
	if kind == "shore":
		# Waves: each gathers, breaks, and washes away; the next often arrives before the last is gone
		var waves: Array = _wa["waves"]
		if t >= float(_wa["next"]):
			var amp := _range(0.5, 1.0) * (0.45 + 0.55 * size)
			if _rand() < 0.15:
				amp = minf(1.2, amp * 1.35)
			waves.append({"t0": t, "build": _range(1.3, 2.4), "brk": _range(0.25, 0.55), "wash": _range(2.8, 5.5)
				* (0.8 + 0.4 * size), "amp": amp})
			_wa["next"] = t + lerpf(11.0, 6.5, size) * _range(0.7, 1.3)
		var body := 0.0
		var bright := 0.0
		var fizz := 0.0
		var keep: Array = []
		for wv in waves:
			var d: Dictionary = wv
			var tau := t - float(d["t0"])
			var a := float(d["amp"])
			var build := float(d["build"])
			var brk := float(d["brk"])
			var wash := float(d["wash"])
			if tau < build:
				var u := tau / build
				body += a * 0.45 * u * u
				bright += a * 0.15 * u
			elif tau < build + brk:
				var v := (tau - build) / brk
				body += a * (0.45 + 0.55 * v)
				bright += a * (0.15 + 0.85 * v)
				fizz += a * 0.7 * v
			else:
				var x := tau - build - brk
				body += a * exp(-x / (wash * 0.3))
				bright += a * exp(-x / (wash * 0.22))
				fizz += a * 0.7 * exp(-x / wash)
				if x > wash * 4.0:
					continue
			keep.append(d)
		_wa["waves"] = keep
		# A breaker holds: the water heard follows the waves up at once and lets go slowly, so a wash falls back to half or so
		# before the next set rather than to the bed
		var held := float(_wa.get("held", body))
		held += (body - held) * (1.0 - exp(-dt / (0.25 if body > held else 2.2)))
		_wa["held"] = held
		body = held
		var bed := 0.12 + 0.18 * size
		var ph: Vector2 = _wa["ph"]
		bed *= 1.0 + 0.2 * sin(0.21 * t + ph.x) + 0.12 * sin(0.53 * t + ph.y) + 0.1 * sin(0.083 * t + ph.x * 1.7)
		var bb: Band = _wa["body"]
		var rr: Band = _wa["roar"]
		var fz: Band = _wa["fizz"]
		bb.fc = (300.0 + 1700.0 * minf(bright, 1.2)) * dull
		# beside a typical breaker, and never below the floor between them
		var typical := 0.75 * (0.45 + 0.55 * size)
		var bg := 0.55 * near * typical * _ebb((body + bed) / typical, c, _floor * 1.4)
		bb.gl = bg * e.x
		bb.gr = bg * e.y
		var rg := 0.3 * near * typical * _ebb((body * 0.8 + bed) / typical, c, _floor * 1.4)
		rr.gl = rg * e.x
		rr.gr = rg * e.y
		fz.fc = 4800.0 * dull
		var fg := 0.25 * near * _snap * pow(minf(fizz, 1.2), c) * (0.7 + 0.6 * _rand())
		fz.gl = fg * (0.6 + 0.4 * e.x)
		fz.gr = fg * (0.6 + 0.4 * e.y)
		# the wash's bubbles, a few for every fizz
		var rate := 60.0 * fizz * near
		if _rand() < rate * dt:
			_bubble(_range(1500.0, 3800.0) * dull, _range(0.003, 0.008), _range(0.1, 0.3), 0.06 * near * _hard(0.6),
				_ears(float(_wa["from"]) + _range(-40.0, 40.0), 0.8))
		return
	# Against a hull or a piling: the swell under it, and slaps as each wave meets it
	var hull := kind == "hull"
	var ph2: Vector2 = _wa["ph"]
	# the swell rises and falls on three periods that never line up, and drifts besides
	var sdrift := float(_wa.get("drift", 0.0))
	sdrift += (_rand() * 2.0 - 1.0 - sdrift) * (1.0 - exp(-dt / 4.0))
	_wa["drift"] = sdrift
	var swell := 0.6 + 0.2 * sin(TAU * t / 8.5 + ph2.x) + 0.12 * sin(TAU * t / 5.3 + ph2.y) + 0.08 \
		* sin(TAU * t / 13.7 + ph2.x * 2.3) \
		+ 0.1 * clampf(sdrift / sqrt((1.0 - exp(-dt / 4.0)) / 6.0), -2.0, 2.0) * 0.5
	var sw: Band = _wa["swell"]
	var wash: Band = _wa["wash"]
	sw.fc = 200.0 if hull else 260.0
	var sg := (0.4 if hull else 0.25) * near * (0.4 + 0.6 * rough) * 0.6 * _ebb(swell / 0.6, c, _floor * 1.4)
	sw.gl = sg
	sw.gr = sg
	wash.fc = (500.0 if hull else 650.0) * dull
	var wg := (0.12 if hull else 0.09) * near * (0.3 + 0.7 * rough) * 0.5 * _ebb(swell / 0.6, 1.5 * c, _floor * 1.4)
	wash.gl = wg * (0.7 + 0.3 * e.x)
	wash.gr = wg * (0.7 + 0.3 * e.y)
	if t >= float(_wa["next"]):
		var amp := _range(0.35, 1.0) * (0.45 + 0.55 * rough)
		var k := int(_wa["k"])
		_wa["k"] = k + 1
		var slap: Band = (_wa["slaps"] as Array)[k % 2]
		var slosh: Band = (_wa["sloshes"] as Array)[k % 2]
		var side := _ears(float(_wa["from"]) + _range(-60.0, 60.0), 0.9)
		slap.fc = _range(260.0, 520.0) * (1.0 if hull else 1.4) * dull
		slap.gl = side.x
		slap.gr = side.y
		slap.strike(amp * _snap * (0.14 if hull else 0.1) * near, _range(0.1, 0.2) if hull else _range(0.06, 0.12), 0.006, _sr)
		# The wash after it, under it: the slap's real peak is about twice `amp * near` (see [method Band.strike]), and this comes
		# to about half of that once its wider band is counted
		slosh.fc = _range(550.0, 1000.0) * dull
		slosh.gl = side.x
		slosh.gr = side.y
		slosh.hit(amp * 0.5 * near, _range(0.3, 0.7), _range(0.06, 0.1), _sr)
		# ...and the gurgle: bubbles through the next second, each its own pitch
		var plinks: Array = _wa["plinks"]
		var count := (3 + int(_rand() * 4.0)) if hull else (3 + int(_rand() * 5.0))
		for j in count:
			plinks.append([t + _range(0.04, 0.9), side])
		if hull and amp > 0.8 and size > 0.5:
			var spray: Band = _wa["spray"]
			spray.gl = 1.0
			spray.gr = 1.0
			spray.strike(0.04 * near * amp, 0.7, 0.05, _sr)
		var gap := (_range(1.2, 3.8) if hull else _range(0.7, 2.6)) / (0.7 + 0.6 * size) / (1.0 + 0.5 * _gust)
		_wa["next"] = t + gap
	var due: Array = []
	for p in _wa["plinks"]:
		if t >= float(p[0]):
			_bubble(_range(450.0, 1500.0) * (1.0 if hull else 1.3), _range(0.012, 0.035), _range(0.15, 0.4),
				0.075 * near * _hard(0.5), p[1])
		else:
			due.append(p)
	_wa["plinks"] = due


func _rain_block(t: float, dt: float) -> void:
	var on := String(_ra["on"])
	var spec: Dictionary = _ra["spec"]
	var strength := float(_ra["strength"])
	var hiss: Band = _ra["hiss"]
	var hg := 0.22 * pow(strength, 0.8) * (1.0 + 0.4 * _gust) * (0.5 if on == "window" else 1.0)
	hiss.gl = hg
	hiss.gr = hg
	var rate := (12.0 + 380.0 * pow(strength, 1.4)) * (1.0 + 0.6 * _gust)
	var next := float(_ra["next"])
	if next <= 0.0:
		next = t
	var drops: Array = _ra["drops"]
	var struck := 0
	while next < t + dt and struck < drops.size():
		var k := int(_ra["k"])
		_ra["k"] = k + 1
		var b: Band = drops[k % drops.size()]
		var e := _ears(_range(0.0, 360.0), 0.9)
		var hard := _hard(0.5) * _snap
		if on == "water":
			b.fc = _range(2500.0, 6000.0)
			b.gl = e.x
			b.gr = e.y
			b.strike(0.015 * hard, 0.004, 0.0004, _sr)
			if _rand() < 0.5:
				_bubble(_range(1800.0, 4200.0), _range(0.004, 0.012), _range(0.15, 0.45), 0.02 * hard, e)
		else:
			b.fc = float(spec["fc"]) * pow(2.0, _range(-1.0, 1.0) * float(spec["spread"]))
			b.gl = e.x
			b.gr = e.y
			var amt := 0.03 * hard
			b.strike(amt, float(spec["ring"]) * _range(0.7, 1.4), 0.0003, _sr)
		struck += 1
		next += -log(maxf(1e-6, _rand())) / rate
	_ra["next"] = maxf(next, t + dt) if struck >= drops.size() else next


func _fire_block(t: float, dt: float) -> void:
	var size := float(_fi["size"])
	var e: Vector2 = _fi["ears"]
	var far := float(_fi["far"])
	var near := lerpf(1.0, 0.35, far)
	var dull := lerpf(1.0, 0.45, far)
	var fan := 1.0 + 0.8 * _gust
	var flame := float(_fi["flame"]) + (_rand() * 2.0 - 1.0 - float(_fi["flame"])) * 0.03
	var flick := float(_fi["flick"]) + (_rand() - float(_fi["flick"])) * 0.25
	_fi["flame"] = flame
	_fi["flick"] = flick
	var roar: Band = _fi["roar"]
	roar.fc = (150.0 + 120.0 * size) * (1.0 + 0.3 * _gust)
	var rg := 0.45 * near * size * fan * (0.7 + 0.5 * flame)
	roar.gl = rg * e.x
	roar.gr = rg * e.y
	var hiss: Band = _fi["hiss"]
	hiss.fc = 3500.0 * dull
	var hg := 0.06 * near * (0.3 + 0.7 * size) * (0.3 + 1.4 * flick * flick) * fan
	hiss.gl = hg * (0.5 + 0.5 * e.x)
	hiss.gr = hg * (0.5 + 0.5 * e.y)
	var crackles: Array = _fi["crackles"]
	var struck := 0
	while t >= float(_fi["next"]) and struck < crackles.size():
		var k := int(_fi["k"])
		_fi["k"] = k + 1
		var b: Band = crackles[k % crackles.size()]
		var pop := _rand() < 0.06
		b.fc = (_range(600.0, 1000.0) if pop else exp(_range(log(1300.0), log(5500.0)))) * dull
		b.q = 2.0 if pop else 2.6
		var side := _ears(float(_fi["from"]) + _range(-25.0, 25.0), 0.8)
		b.gl = side.x
		b.gr = side.y
		var amt := (0.05 if pop else 0.03) * near * _snap * _hard(0.7)
		b.strike(amt, _range(0.012, 0.02) if pop else _range(0.0012, 0.004), 0.0002, _sr)
		struck += 1
		# Crackles come in clusters: a split log often fires again a few tens of milliseconds later
		var follow := int(_fi["follow"])
		if follow > 0:
			_fi["follow"] = follow - 1
			_fi["next"] = t + _range(0.008, 0.06)
		else:
			if _rand() < 0.35:
				_fi["follow"] = 1 + int(_rand() * 3.0)
			var rate := (1.5 + 12.0 * size) * fan
			_fi["next"] = t + -log(maxf(1e-6, _rand())) / rate


## The ride heard at [param t]: the rumble and the roll, steady at how hard and how fast it goes, and every jolt of the plan in
## this block struck where it falls - the same jolts that move the camera and the table's things ([method Rides.jolts]).
func _ride_block(t: float, dt: float) -> void:
	var lv := float(_ri["level"])
	var tone: Dictionary = _ri["tone"]
	var row: Dictionary = _ri["row"]
	var speed := float(_ride["speed"])
	var shake := sqrt(float(_ride["buzz"]) / float(row["buzz"]))
	var rumble: Band = _ri["rumble"]
	var rg := float(tone["low"]) * lv * (0.3 + 0.7 * shake)
	rumble.gl = rg
	rumble.gr = rg
	if _ri.has("roll"):
		var roll: Band = _ri["roll"]
		var og := float(tone["rolls"]) * lv * speed * (0.5 + 0.5 * shake)
		roll.gl = og
		roll.gr = og
	var thumps: Array = _ri["thumps"]
	var ticks: Array = _ri["ticks"]
	for j in Rides.jolts(_ride, t, t + dt):
		var kind := int(j[2])
		var s := (j[1] as Vector3).length()
		var k := int(_ri["k"])
		_ri["k"] = k + 1
		var thump: Band = thumps[k % thumps.size()]
		var tick: Band = ticks[k % ticks.size()]
		var side := _pan(_range(-0.25, 0.25))
		for b in [thump, tick]:
			(b as Band).gl = side.x
			(b as Band).gr = side.y
		thump.fc = float(tone["thump"]) * _range(0.85, 1.15)
		match kind:
			1:
				# A wheel over a rail joint: a thump and a steel tick
				var a := lv * minf(s / maxf(float(row["knock"]), 1e-4), 1.5)
				thump.hit(KNOCK.x * a, KNOCK_RING.x, 0.002, _sr)
				if float(tone["tick"]) > 0.0:
					tick.fc = float(tone["tick"]) * _range(0.8, 1.2)
					tick.hit(KNOCK.y * a, KNOCK_RING.y, 0.0005, _sr)
			2:
				# A wheel over a stone: a clack
				if bool(tone["patter"]):
					var a := lv * minf(s / maxf((row["patter"] as Vector2).y, 1e-4), 1.5)
					thump.hit(PATTER.x * a, 0.04, 0.002, _sr)
					tick.fc = float(tone["tick"]) * _range(0.7, 1.4)
					tick.hit(PATTER.y * a, 0.01, 0.0005, _sr)
			_:
				# A hard jolt: a thud through the floor, and what is loose rattling after it
				var a := lv * minf(s / maxf((row["bump"] as Vector2).y, 1e-4), 1.5)
				var thud: Band = _ri["thud"]
				thud.gl = side.x
				thud.gr = side.y
				thud.hit(BUMP.x * a, BUMP_RING.x, 0.004, _sr)
				thump.hit(KNOCK.x * a * 0.8, KNOCK_RING.x * 1.4, 0.002, _sr)
				# the impact itself, sharp, before the rattle
				tick.fc = maxf(float(tone["tick"]), 900.0) * _range(0.8, 1.2)
				tick.hit(BUMP.y * a * 1.3, BUMP_RING.y * 1.5, 0.0004, _sr)
				var at := t
				for i in 2 + int(_rand() * 3.0 * minf(a / maxf(lv, 1e-3), 1.0)):
					at += _range(0.02, 0.09)
					(_ri["rattle"] as Array).append([at, BUMP.y * a * pow(0.7, float(i)) * _hard(0.4)])
	# the rattle's ticks, each in its block
	var left: Array = []
	for r in _ri["rattle"]:
		if float(r[0]) >= t + dt:
			left.append(r)
			continue
		var k := int(_ri["k"])
		_ri["k"] = k + 1
		var tick: Band = ticks[k % ticks.size()]
		tick.fc = maxf(float(tone["tick"]), 1200.0) * _range(0.7, 1.5)
		tick.hit(float(r[1]), BUMP_RING.y, 0.0004, _sr)
	_ri["rattle"] = left


func _stream_block(dt: float) -> void:
	var size := float(_st["size"])
	var e: Vector2 = _st["ears"]
	var near := lerpf(1.0, 0.35, float(_st["far"]))
	var mod := float(_st["mod"]) + (_rand() * 2.0 - 1.0 - float(_st["mod"])) * 0.06
	_st["mod"] = mod
	var bb: Band = _st["burble"]
	bb.fc = 650.0 + 400.0 * size + 150.0 * mod
	var bg := 0.22 * near * (0.3 + 0.7 * size) * (0.75 + 0.5 * mod)
	bb.gl = bg * (0.4 + 0.6 * e.x)
	bb.gr = bg * (0.4 + 0.6 * e.y)
	var low: Band = _st["low"]
	var lg := 0.18 * near * size
	low.gl = lg * e.x
	low.gr = lg * e.y
	# The babble: bubbles, many a second, each its own size
	var rate := (30.0 + 170.0 * size) * near
	var n := 0
	var p := rate * dt
	while _rand() < p and n < 4:
		n += 1
		p *= 0.8
		var f := exp(_range(log(450.0), log(2400.0))) * (1.15 - 0.35 * size)
		_bubble(f, _range(0.006, 0.025), _range(0.15, 0.5), 0.07 * near * _hard(0.6),
			_ears(float(_st["from"]) + _range(-35.0, 35.0), 0.8))


func _insects_block(t: float, dt: float) -> void:
	var strength := float(_in["strength"])
	if _in.has("crickets"):
		for c in _in["crickets"]:
			var d: Dictionary = c
			# each sings a while, then rests
			if t >= float(d["sing"]):
				d["sing"] = t + _range(4.0, 22.0)
				d["rest_until"] = t + (_range(1.5, 8.0) if _rand() < 0.45 else 0.0)
			if t < float(d.get("rest_until", 0.0)):
				continue
			if t >= float(d["next"]):
				var f := float(d["f"]) * (1.0 + 0.004 * (_rand() - 0.5))
				var queue: Array = d.get("queue", [])
				for p in int(d["pulses"]):
					queue.append(t + float(d["gap"]) * float(p))
				d["queue"] = queue
				d["next"] = t + float(d["every"]) * _range(0.92, 1.08)
				d["f_now"] = f
			var q: Array = d.get("queue", [])
			var left: Array = []
			for at in q:
				if t >= float(at):
					_bubble(float(d.get("f_now", d["f"])), 0.009, 0.0, 1.4 * strength * float(d["amp"]), d["ears"], 0.003)
				else:
					left.append(at)
			d["queue"] = left
	if _in.has("cicadas"):
		for c in _in["cicadas"]:
			var d: Dictionary = c
			var u := t - float(d["t"])
			var rise := float(d["rise"])
			var hold := float(d["hold"])
			var fall := float(d["fall"])
			var g := 0.0
			if u < 0.0:
				g = 0.0
			elif u < rise:
				g = smoothstep(0.0, 1.0, u / rise)
			elif u < rise + hold:
				g = 1.0
			elif u < rise + hold + fall:
				g = 1.0 - smoothstep(0.0, 1.0, (u - rise - hold) / fall)
			elif u > rise + hold + fall + float(d["rest"]):
				d["t"] = t
				d["hold"] = _range(4.0, 10.0)
				d["rest"] = _range(5.0, 18.0)
			var voices: Array = d["voices"]
			var gg := CICADA_GAIN * strength * g / sqrt(float(voices.size()))
			for v in voices:
				var e: Vector2 = (v as Dictionary)["ears"]
				var b: Band = (v as Dictionary)["band"]
				b.gl = gg * e.x
				b.gr = gg * e.y


## A sine that rises as it dies: [param f] Hz, decaying over [param decay] seconds while its pitch climbs by [param rise] (a
## fraction) over that time - a bubble closing (Minnaert). A chirp is one that does not rise.
func _bubble(f: float, decay: float, rise: float, amp: float, ears: Vector2, attack := 0.0004) -> void:
	amp *= float(_gains.get(_making, 1.0))
	f *= float(_tones.get(_making, 1.0))
	if f >= _sr * 0.45 or amp <= 0.0:
		return
	# The quietest voice is taken, never one still sounding: cut short mid-ring, a bubble clicks
	var i := 0
	var least := INF
	for v in VOICES:
		if _ve1[v] < least:
			least = _ve1[v]
			i = v
	_vw[i] = TAU * f / _sr
	_vg[i] = pow(1.0 + rise, 1.0 / maxf(1.0, decay * _sr))
	_vk1[i] = exp(-1.0 / maxf(1.0, decay * _sr))
	_vk2[i] = exp(-1.0 / maxf(1.0, attack * _sr))
	_ve1[i] = amp
	_ve2[i] = amp
	_vph[i] = 0.0
	_vl[i] = ears.x
	_vr[i] = ears.y


## One eddy over the block: pink noise (two of Kellet's poles), a high-pass at ~60 Hz, two low-pass stages, its ears eased. Pink
## noise is heaviest at the very bottom and a low-pass keeps all of that, so the darkest eddy is high-passed (without it, it is
## near-subsonic and churns).
func _run_eddy(e: Eddy) -> void:
	if maxf(maxf(e.gl, e.gr), maxf(e.gl0, e.gr0)) < 1e-7:
		e.gl0 = e.gl
		e.gr0 = e.gr
		return
	var g := tan(PI * clampf(e.fc * e.tone, 20.0, _sr * 0.45) / _sr)
	var k := 1.0 / 0.75           # a little resonance: hollow, never a whistle
	var a1 := 1.0 / (1.0 + g * (g + k))
	var a2 := g * a1
	var a3 := g * a2
	var s := e.s
	var s1 := s[0]
	var s2 := s[1]
	var s3 := s[2]
	var s4 := s[3]
	var p0 := s[4]
	var p1 := s[5]
	var p2 := s[6]
	var vol := float(_gains.get("wind", 1.0))
	var gl := e.gl0 * vol
	var gr := e.gr0 * vol
	var dgl := (e.gl - e.gl0) * vol / float(CR)
	var dgr := (e.gr - e.gr0) * vol / float(CR)
	var nz := _noise
	var o := int(_rand() * 65536.0)
	var obl := _bl
	var obr := _br
	var hk := 1.0 - exp(-TAU * 60.0 / _sr)
	for i in CR:
		var x := nz[(o + i) & _NM]
		p1 = 0.96300 * p1 + x * 0.2965164
		p2 = 0.57000 * p2 + x * 1.0526913
		x = (p1 + p2 + x * 0.1848) * 0.42
		p0 += hk * (x - p0)
		x -= p0
		var v3 := x - s2
		var v1 := a1 * s1 + a2 * v3
		var v2 := s2 + a2 * s1 + a3 * v3
		s1 = 2.0 * v1 - s1
		s2 = 2.0 * v2 - s2
		var w3 := v2 - s4
		var w1 := a1 * s3 + a2 * w3
		var w2 := s4 + a2 * s3 + a3 * w3
		s3 = 2.0 * w1 - s3
		s4 = 2.0 * w2 - s4
		obl[i] += w2 * gl
		obr[i] += w2 * gr
		gl += dgl
		gr += dgr
	s[0] = s1
	s[1] = s2
	s[2] = s3
	s[3] = s4
	s[4] = p0
	s[5] = p1
	s[6] = p2
	e.gl0 = e.gl
	e.gr0 = e.gr


func _space() -> void:
	var scale := _sr / 22050.0
	for n in SPACE_LINES:
		var line := PackedFloat32Array()
		line.resize(maxi(16, int(float(n) * scale)))
		_lines.append(line)
		_line_at.append(0)
		_line_g.append(pow(10.0, -3.0 * float(line.size()) / (_sr * SPACE_TAIL)))
		_line_lp.append(0.0)
	_line_a = 1.0 - exp(-TAU * SPACE_DARK / _sr)


## The space over the block: four delay lines, each fed back through a mix of all four (a Hadamard matrix - every line hears every
## other, so the tail is dense and never rings) and darkened on the way; the left feeds two lines and the right two, and each ear
## hears its own two back, so even a sound at one point comes back from round about.
func _run_space() -> void:
	var wet := _wet
	if wet <= 0.0:
		return
	var l0: PackedFloat32Array = _lines[0]
	var l1: PackedFloat32Array = _lines[1]
	var l2: PackedFloat32Array = _lines[2]
	var l3: PackedFloat32Array = _lines[3]
	var n0 := l0.size()
	var n1 := l1.size()
	var n2 := l2.size()
	var n3 := l3.size()
	var i0 := _line_at[0]
	var i1 := _line_at[1]
	var i2 := _line_at[2]
	var i3 := _line_at[3]
	var g0 := _line_g[0]
	var g1 := _line_g[1]
	var g2 := _line_g[2]
	var g3 := _line_g[3]
	var d0 := _line_lp[0]
	var d1 := _line_lp[1]
	var d2 := _line_lp[2]
	var d3 := _line_lp[3]
	var a := _line_a
	var obl := _bl
	var obr := _br
	for i in CR:
		# what each line gives back, darkened
		d0 += a * (l0[i0] - d0)
		d1 += a * (l1[i1] - d1)
		d2 += a * (l2[i2] - d2)
		d3 += a * (l3[i3] - d3)
		var x := obl[i]
		var y := obr[i]
		var h0 := d0 + d1
		var h1 := d0 - d1
		var h2 := d2 + d3
		var h3 := d2 - d3
		l0[i0] = (h0 + h2) * 0.5 * g0 + x * 0.5
		l1[i1] = (h1 + h3) * 0.5 * g1 + x * 0.5
		l2[i2] = (h0 - h2) * 0.5 * g2 + y * 0.5
		l3[i3] = (h1 - h3) * 0.5 * g3 + y * 0.5
		obl[i] = x + wet * (d0 + d2)
		obr[i] = y + wet * (d1 + d3)
		i0 = (i0 + 1) % n0
		i1 = (i1 + 1) % n1
		i2 = (i2 + 1) % n2
		i3 = (i3 + 1) % n3
	_line_at[0] = i0
	_line_at[1] = i1
	_line_at[2] = i2
	_line_at[3] = i3
	_line_lp[0] = d0
	_line_lp[1] = d1
	_line_lp[2] = d2
	_line_lp[3] = d3


func _run_voices() -> void:
	var obl := _bl
	var obr := _br
	for v in VOICES:
		var e1 := _ve1[v]
		if e1 < 2e-4:
			continue
		var e2 := _ve2[v]
		var k1 := _vk1[v]
		var k2 := _vk2[v]
		var w := _vw[v]
		var ph := _vph[v]
		var l := _vl[v]
		var r := _vr[v]
		# a phasor turned each sample - no sin() per sample; the glide is stepped per block
		var cw := cos(w)
		var sw := sin(w)
		var x := cos(ph)
		var y := sin(ph)
		for i in CR:
			var a := y * (e1 - e2)
			var nx := x * cw - y * sw
			y = x * sw + y * cw
			x = nx
			e1 *= k1
			e2 *= k2
			obl[i] += a * l
			obr[i] += a * r
		_ve1[v] = e1
		_ve2[v] = e2
		_vw[v] = minf(w * pow(_vg[v], float(CR)), PI * 0.9)
		_vph[v] = fmod(ph + w * float(CR), TAU)


## One band over the block: noise, the filter, the bed eased from the last block's level, the struck envelope, the pulse. The
## filter's output is a mix of its three taps - low-pass, band-pass, and the input for the high-pass - so the loop carries no
## branch on the mode.
func _run(b: Band) -> void:
	var steady := b.steady
	var e1 := b.e1
	var e2 := b.e2
	if steady <= 0.0 and e1 < 1e-6:
		b.e1 = 0.0
		b.e2 = 0.0
		return
	if steady > 0.0 and maxf(maxf(b.gl, b.gr), maxf(b._gl0, b._gr0)) < 1e-7 and e1 < 1e-6:
		return
	var g := tan(PI * clampf(b.fc * b.tone, 20.0, _sr * 0.45) / _sr)
	var k := 1.0 / maxf(0.05, b.q)
	var a1 := 1.0 / (1.0 + g * (g + k))
	var a2 := g * a1
	var a3 := g * a2
	# the taps: input, band, low
	var mx := 0.0
	var m1 := 0.0
	var m2 := 1.0
	match b.mode:
		1:
			m1 = k
			m2 = 0.0
		2:
			mx = 1.0
			m1 = -k
			m2 = -1.0
		3:
			m1 = 1.0
			m2 = 0.0
	var nz := _noise
	var s := b.s
	var s1 := s[0]
	var s2 := s[1]
	var s3 := s[2]
	var s4 := s[3]
	var bl := s[4]
	var brn := s[5]
	var k1 := b.k1
	var k2 := b.k2
	var vol := float(_gains.get(b.part, 1.0))
	var gl := b._gl0 * steady * vol
	var gr := b._gr0 * steady * vol
	var dgl := (b.gl - b._gl0) * steady * vol / float(CR)
	var dgr := (b.gr - b._gr0) * steady * vol / float(CR)
	# a struck envelope's ears ease across the block too: moved at a stroke under a ringing tail, they click
	var el := b._gl0 * vol
	var er := b._gr0 * vol
	var del := (b.gl - b._gl0) * vol / float(CR)
	var der := (b.gr - b._gr0) * vol / float(CR)
	var o1 := int(_rand() * 65536.0)
	var o2 := int(_rand() * 65536.0)
	var brown := b.src == 1
	var lk := b.leak
	var lki := b.leak_in
	var obl := _bl
	var obr := _br
	# the pulse over the block, as a gain per sample (a flap, a buzz, a gurgle), or none
	var am := PackedFloat32Array()
	if b.am_rate > 0.0 and b.am_depth > 0.0:
		am.resize(CR)
		var aw := TAU * b.am_rate / _sr
		var ad := b.am_depth
		var aph := b.am_ph
		for i in CR:
			var u := 0.5 + 0.5 * sin(aph)
			u *= u
			am[i] = 1.0 - ad + ad * u * u * 2.0
			aph += aw
		b.am_ph = fmod(aph, TAU)
	var pulsed := not am.is_empty()
	if not b.wide:
		for i in CR:
			var x := nz[(o1 + i) & _NM]
			if brown:
				bl = bl * lk + x * lki
				x = bl
			var v3 := x - s2
			var v1 := a1 * s1 + a2 * v3
			var v2 := s2 + a2 * s1 + a3 * v3
			s1 = 2.0 * v1 - s1
			s2 = 2.0 * v2 - s2
			var y := mx * x + m1 * v1 + m2 * v2
			var env := e1 - e2
			e1 *= k1
			e2 *= k2
			if pulsed:
				y *= am[i]
			obl[i] += y * (gl + env * el)
			obr[i] += y * (gr + env * er)
			gl += dgl
			gr += dgr
			el += del
			er += der
	else:
		for i in CR:
			var x := nz[(o1 + i) & _NM]
			var xr := nz[(o2 + i) & _NM]
			if brown:
				bl = bl * lk + x * lki
				x = bl
				brn = brn * lk + xr * lki
				xr = brn
			var v3 := x - s2
			var v1 := a1 * s1 + a2 * v3
			var v2 := s2 + a2 * s1 + a3 * v3
			s1 = 2.0 * v1 - s1
			s2 = 2.0 * v2 - s2
			var w3 := xr - s4
			var w1 := a1 * s3 + a2 * w3
			var w2 := s4 + a2 * s3 + a3 * w3
			s3 = 2.0 * w1 - s3
			s4 = 2.0 * w2 - s4
			var env := e1 - e2
			e1 *= k1
			e2 *= k2
			var m := am[i] if pulsed else 1.0
			obl[i] += (mx * x + m1 * v1 + m2 * v2) * (gl + env * el) * m
			obr[i] += (mx * xr + m1 * w1 + m2 * w2) * (gr + env * er) * m
			gl += dgl
			gr += dgr
			el += del
			er += der
	s[0] = s1
	s[1] = s2
	s[2] = s3
	s[3] = s4
	s[4] = bl
	s[5] = brn
	b.e1 = e1
	b.e2 = e2


# --- the creatures ------------------------------------------------------------------------------------

## The creatures' own dice: an xorshift of their own, so a creature added to a place moves no draw of the rest.
func _cr_rand() -> float:
	var x := _crng
	x ^= (x << 13) & 0xFFFFFFFF
	x ^= x >> 17
	x ^= (x << 5) & 0xFFFFFFFF
	_crng = x
	return float(x) / 4294967296.0


## A call's own dice ([member Call.rng]).
static func _call_rand(v: Call) -> float:
	var x := v.rng
	x ^= (x << 13) & 0xFFFFFFFF
	x ^= x >> 17
	x ^= (x << 5) & 0xFFFFFFFF
	v.rng = x
	return float(x) / 4294967296.0


## The creatures over the block: every window of their plan that has begun planned ([method _calls_in]), and every call that
## begins before the block ends started where it begins - joined part way when it began before the soundscape did - while there is
## room for it.
func _creatures_block(t: float, dt: float) -> void:
	for d in _cr:
		var cd: Dictionary = d
		var c: Dictionary = cd["c"]
		var q: Array = cd["queue"]
		while float(int(cd["next_k"])) * CREATURE_WINDOW < t + dt:
			q.append_array(_calls_in(c, int(cd["ci"]), int(cd["next_k"]), _seed))
			cd["next_k"] = int(cd["next_k"]) + 1
			q.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["t"]) < float(b["t"]))
		while not q.is_empty() and float((q[0] as Dictionary)["t"]) < t + dt:
			var e: Dictionary = q.pop_front()
			if float(e["t"]) + float(e["dur"]) > t and _calls.size() < MAX_CALLS:
				_calls.append(_voice_of(c, (cd["bodies"] as Array)[int(e["body"])], e))
	var left: Array[Call] = []
	for v in _calls:
		if not _run_call(v):
			left.append(v)
	_calls = left


## A call made ready to sound, from its creature [param c], its body and its moment in the plan [param e]: its source, its pitch
## and formants by the creature's size (formants move less than the pitch: a body's throat is not its voice), its breath, and
## where it is heard - quieter and duller the further off.
func _voice_of(c: Dictionary, body: Dictionary, e: Dictionary) -> Call:
	var v := Call.new()
	var kind := String(e["call"])
	var size := float(c["size"])
	var breath := float(c["breath"])
	var sf := pow(2.0, lerpf(1.2, -1.2, size)) * float(body["pitch"]) * float(e["pitch"])
	var root := sqrt(sf)
	var r := RandomNumberGenerator.new()
	r.seed = int(e["salt"])
	v.kind = kind
	v.start = int(round((float(e["t"]) - _t0) * _sr))
	v.dur = float(e["dur"])
	v.parts = e["parts"]
	v.rng = (int(e["salt"]) & 0x7FFFFFFF) | 1
	v.amp = float(CALL_LEVEL[kind]) * float(e["amp"]) * db_to_linear(float(c.get("volume", 0.0)))
	match kind:
		"chirp":
			v.tonal = true
			v.f0 = 2600.0 * sf
			v.glide = r.randf_range(1.25, 1.6) if r.randf() < 0.4 else r.randf_range(0.6, 0.8)
			v.air = 0.35 * breath
			v.attack = 0.006
			v.release = 0.03
		"trill":
			v.tonal = true
			v.f0 = 2000.0 * sf
			v.glide = r.randf_range(0.85, 1.15)
			v.fm = r.randf_range(14.0, 26.0) * lerpf(1.2, 0.8, size)
			v.fm_depth = r.randf_range(0.06, 0.14)
			v.air = 0.3 * breath
			v.attack = 0.02
			v.release = 0.06
		"squeak":
			v.tonal = true
			v.f0 = 3800.0 * sf
			v.glide = r.randf_range(1.15, 1.4)
			v.air = 0.15 * breath
			v.attack = 0.004
			v.release = 0.02
		"coo":
			v.voiced = true
			v.f0 = 320.0 * sf
			v.tone = 1.0 - 0.5 * breath
			v.air = 0.3 * breath
			v.f1 = 650.0 * root
			v.q1 = 2.0
			v.f2 = 1500.0 * root
			v.q2 = 3.0
			v.g2 = 0.35
			v.attack = 0.06
			v.release = 0.15
		"croak":
			v.voiced = true
			v.f0 = 140.0 * sf
			v.jitter = 0.15
			v.tone = 1.0 - 0.3 * breath
			v.air = 0.25 * breath
			v.f1 = 520.0 * root
			v.q1 = 3.0
			v.f2 = 1500.0 * root
			v.q2 = 4.0
			v.g2 = 0.6
			v.attack = 0.015
			v.release = 0.05
		"purr":
			v.voiced = true
			v.am = (26.0 - 6.0 * size) * r.randf_range(0.95, 1.05)
			v.f0 = v.am * 2.0
			v.tone = 0.25 * (1.0 - breath)
			v.air = 1.0
			v.f1 = 380.0 * root
			v.q1 = 1.4
			v.f2 = 1100.0 * root
			v.q2 = 2.5
			v.g2 = 0.5
		"snore":
			v.voiced = true
			v.am = r.randf_range(30.0, 45.0)
			v.f0 = 70.0 * sf
			v.tone = 0.15
			v.air = 1.0
			v.f1 = 320.0 * root
			v.q1 = 1.5
			v.f2 = 950.0 * root
			v.q2 = 2.5
			v.g2 = 0.5
		_:
			# a huff: breath, and a little of a grunt under it
			v.voiced = true
			v.f0 = 110.0 * sf
			v.tone = 0.25 * (1.0 - breath)
			v.air = 1.0
			v.f1 = 700.0 * root
			v.q1 = 1.1
			v.f2 = 1900.0 * root
			v.q2 = 1.5
			v.g2 = 0.4
			v.attack = 0.012
			v.release = 0.06
	var tn := tone_ratio(float(c.get("tone", 0.0)))
	v.f1 *= tn
	v.f2 *= tn
	var near := float(c["near"])
	var ears := _pan(float(body["side"]))
	var g := lerpf(0.3, 1.0, near)
	v.gl = ears.x * g
	v.gr = ears.y * g
	v.dull = 1.0 - exp(-TAU * minf(lerpf(2200.0, 10000.0, near), _sr * 0.45) / _sr)
	return v


## The pitch of call [param v] at [param tau] seconds into it (Hz), never near the top of the band.
func _pitch_at(v: Call, tau: float) -> float:
	var u := clampf(tau / maxf(v.dur, 1e-3), 0.0, 1.0)
	var f := v.f0
	match v.kind:
		"chirp":
			f = v.f0 * pow(v.glide, u)
		"squeak":
			f = v.f0 * pow(v.glide, minf(u / 0.7, 1.0)) * (1.0 - 0.08 * smoothstep(0.7, 1.0, u))
		"trill":
			f = v.f0 * pow(v.glide, u) * (1.0 + v.fm_depth * sin(TAU * v.fm * tau))
		"coo":
			# a hump: it rises a little, then falls away
			f = v.f0 * (1.0 + 0.08 * smoothstep(0.0, 0.35, u) - 0.2 * smoothstep(0.35, 1.0, u))
		"croak":
			f = v.f0 * (1.0 - 0.1 * u)
	return clampf(f, 20.0, _sr * 0.42)


## Which part of a purr's or a snore's [member Call.parts] [param tau] falls in, and how far through it:
## `Vector2(index, 0-1)`, or index -1 past the last.
static func _part_at(v: Call, tau: float) -> Vector2:
	var acc := 0.0
	for j in v.parts.size():
		var l := v.parts[j]
		if tau < acc + l:
			return Vector2(float(j), (tau - acc) / maxf(l, 1e-3))
		acc += l
	return Vector2(-1.0, 1.0)


## The level of call [param v] at [param tau] seconds into it, 0-1. A purr breathes: louder breathing out than in (5 dB), falling
## almost away where a breath turns, and faded in and out as a whole - its rattle is a pulse, the one a place keeps, and a steady
## pulse is a machine. A snore is its breath in, louder and rattling, its breath out, soft, and a rest.
func _level_at(v: Call, tau: float) -> float:
	if tau < 0.0 or tau >= v.dur:
		return 0.0
	var u := tau / maxf(v.dur, 1e-3)
	match v.kind:
		"purr":
			var pa := _part_at(v, tau)
			if pa.x < 0.0:
				return 0.0
			var e := 0.08 + 0.92 * smoothstep(0.0, 0.25, pa.y) * (1.0 - smoothstep(0.7, 1.0, pa.y))
			return e * (1.0 if int(pa.x) % 2 == 0 else 0.55) * smoothstep(0.0, 0.5, tau) \
				* (1.0 - smoothstep(v.dur - 0.6, v.dur, tau))
		"snore":
			var pa := _part_at(v, tau)
			match int(pa.x) % 3 if pa.x >= 0.0 else 2:
				0:
					return pow(sin(PI * pa.y), 0.8)
				1:
					return 0.45 * sin(PI * pa.y)
			return 0.0
	var e := smoothstep(0.0, v.attack, tau) * (1.0 - smoothstep(v.dur - v.release, v.dur, tau))
	match v.kind:
		"chirp":
			e *= 1.0 - 0.6 * u
		"huff":
			e *= pow(1.0 - u, 1.6)
		"trill":
			# its notes: the level rises and falls with the warble
			e *= 0.55 + 0.45 * (0.5 + 0.5 * cos(TAU * v.fm * tau))
	return e


## How deep call [param v]'s rattle is at [param tau]: a purr's all through, a snore's only breathing in.
static func _rattle_at(v: Call, tau: float) -> float:
	match v.kind:
		"purr":
			return 0.85
		"snore":
			var pa := _part_at(v, tau)
			return 0.6 if pa.x >= 0.0 and int(pa.x) % 3 == 0 else 0.05
	return 0.0


## How far call [param v]'s formants stand from their own at [param tau]: a huff's falls as the breath empties,
## a purr breathing in and a snore breathing out are a little higher and airier.
static func _formant_at(v: Call, tau: float) -> float:
	match v.kind:
		"huff":
			return 1.0 - 0.35 * clampf(tau / maxf(v.dur, 1e-3), 0.0, 1.0)
		"purr":
			return 1.1 if int(_part_at(v, tau).x) % 2 == 1 else 1.0
		"snore":
			return 1.5 if int(_part_at(v, tau).x) % 3 == 1 else 1.0
	return 1.0


## One call over the block, from the sample it starts on (or the block's first) to the block's end or its own: the source, its
## rattle, the two formants (Simper's state-variable band-passes, unit peak, as [method _run]'s), the low-pass of distance, and
## its level eased across the block. True when it is over.
func _run_call(v: Call) -> bool:
	var i0 := maxi(0, v.start - _n)
	if i0 >= CR:
		return false
	var tau0 := float(_n + i0 - v.start) / _sr
	var tau1 := float(_n + CR - v.start) / _sr
	var span := float(CR - i0)
	var l0 := _level_at(v, tau0) * v.amp
	var l1 := _level_at(v, tau1) * v.amp
	var p0 := _pitch_at(v, tau0)
	var p1 := _pitch_at(v, tau1)
	var mid := (tau0 + tau1) * 0.5
	var depth := _rattle_at(v, mid)
	var fm := _formant_at(v, mid)
	var dl := (l1 - l0) / span
	var rr := pow(p1 / p0, 1.0 / span)
	# the formants: a whistle's first follows its pitch
	var fa := clampf(sqrt(p0 * p1) if v.tonal else v.f1 * fm, 30.0, _sr * 0.45)
	var fb := clampf(v.f2 * fm, 30.0, _sr * 0.45)
	var qa := 3.0 if v.tonal else v.q1
	var ga := tan(PI * fa / _sr)
	var ka := 1.0 / qa
	var a1 := 1.0 / (1.0 + ga * (ga + ka))
	var a2 := ga * a1
	var a3 := ga * a2
	var gb := tan(PI * fb / _sr)
	var kb := 1.0 / v.q2
	var b1 := 1.0 / (1.0 + gb * (gb + kb))
	var b2 := gb * b1
	var b3 := gb * b2
	var g2 := v.g2
	var s := v.s
	var s1 := s[0]
	var s2 := s[1]
	var s3 := s[2]
	var s4 := s[3]
	var lp := s[4]
	var dull := v.dull
	var nz := _noise
	var o := int(_call_rand(v) * 65536.0)
	var obl := _bl
	var obr := _br
	var gl := v.gl
	var gr := v.gr
	var lvl := l0
	var f := p0
	var ph := v.ph
	var aph := v.am_ph
	var aw := v.am / _sr
	var tone := v.tone
	var air := v.air
	var voiced := v.voiced
	var per_amp := v.per_amp
	var per_len := v.per_len
	var jitter := v.jitter
	for i in range(i0, CR):
		var w := f / _sr / per_len
		ph += w
		if ph >= 1.0:
			ph -= 1.0
			if jitter > 0.0:
				per_len = 1.0 + jitter * (_call_rand(v) * 2.0 - 1.0)
				per_amp = maxf(0.2, 1.0 + 2.0 * jitter * (_call_rand(v) * 2.0 - 1.0))
		var src := 0.0
		if voiced:
			# a sawtooth, its jump smoothed over a sample either side (polyBLEP)
			src = 2.0 * ph - 1.0
			if ph < w:
				var x := ph / w
				src -= x + x - x * x - 1.0
			elif ph > 1.0 - w:
				var x := (ph - 1.0) / w
				src -= x * x + x + x + 1.0
			src *= per_amp
		else:
			var sn := sin(TAU * ph)
			src = sn + 0.3 * sn * cos(TAU * ph)
		var x := tone * src + air * nz[(o + i) & _NM]
		if depth > 0.0:
			aph += aw
			if aph >= 1.0:
				aph -= 1.0
			var pu := 0.5 - 0.5 * cos(TAU * aph)
			x *= 1.0 - depth + depth * pu * pu * 2.67
		var v3 := x - s2
		var v1 := a1 * s1 + a2 * v3
		var v2 := s2 + a2 * s1 + a3 * v3
		s1 = 2.0 * v1 - s1
		s2 = 2.0 * v2 - s2
		var y := ka * v1
		if g2 > 0.0:
			var w3 := x - s4
			var w1 := b1 * s3 + b2 * w3
			var w2 := s4 + b2 * s3 + b3 * w3
			s3 = 2.0 * w1 - s3
			s4 = 2.0 * w2 - s4
			y += g2 * kb * w1
		lp += dull * (y - lp)
		var out := lp * lvl
		obl[i] += out * gl
		obr[i] += out * gr
		lvl += dl
		f *= rr
	s[0] = s1
	s[1] = s2
	s[2] = s3
	s[3] = s4
	s[4] = lp
	v.ph = ph
	v.am_ph = aph
	v.per_amp = per_amp
	v.per_len = per_len
	return tau1 >= v.dur
