extends RefCounted
class_name ActorSteps

## ActorSteps - what an actor is made of, step by step: one row a step, in the order an actor is built - rows
## of the walk every show made in steps reads ([StepRows], [method walk]). The Actor card lists them, [ActorBuilder] runs them
## through the generic loop ([ShowProducer]), and [ActorFolder] keeps what each made.
##
##   label     the step's row on the card
##   each      what one run of it covers, as the [ActorFolder] method listing them: `ticked` (each ticked video, its step
##             `<step>:<video>`) or `chosen_sets` (the chosen set: where the pixels come from - its still, its rig, its library;
##             `<step>:<set>`); none for the actor (all of them at once)
##   needs     the steps whose outputs it reads, as the walk reads them: `X:K` of the same video or set, `X:*` of every
##             ticked video, `X` the actor's own
##   runs      how: "download" (yt-dlp), "probe" (ffprobe), "python" (hosts/face/actor.py), "local"
##             (ghost itself), "agent" (a writer shown pictures) or "train" (on the graphics card,
##             hosts/voice/train/train.py - a lane of its own, beside the processor's)
##   env       what it runs on that ghost installs, as [Deps] keys
##   voice     a step of their own voice: on a machine that cannot
##             train one ([method ActorBuilder.cannot_train]) it is left alone and its row says why
##   renderer  the one renderer it is made for ([constant RENDERERS]), absent when both play from it: the
##             Actor card shows and makes the note's renderer's steps alone
##   person    the one kind of person it is made for ([method ActorFolder.kind]), absent when both are: an actor's
##             voice is Piper's, a voice alone's Kokoro's
##   outputs   the files it makes, in its folder: the video's, the actor's or the set's
##   settings  the [constant SETTINGS] it is made under: one changed makes it stale
##   version   bumped when what the step makes changes, which makes every one made before stale
##   blurb     what it does, for the row's tooltip
##
## No row names a maker: [ActorBuilder] makes every step as a run of phases by its name.
##
## A video that came from a folder has nothing to fetch: its `fetch` is moot ([method ActorFolder.moot]), and a step that
## needs it reads the file where it is; one with no captions link has no `captions` to fetch either (a linked video's
## come with it).
static var REGISTRY: Dictionary = Registry.rows_at("res://data/steps/actor.json#steps")

## The renderers an actor is played with (the note's `renderer`): what each needs of an actor to play them.
const RENDERERS := {
	"2d": {"label": "2D", "plays": ["motion", "stills", "rig", "library"],
		"blurb": "Their still, warped: the head turned through its points, the mouth and eyes drawn from real frames of theirs for each sound."},
	"gaussian": {"label": "Gaussian", "plays": ["motion", "visemes", "stills", "rig", "avatar", "fit"],
		"blurb": "Them as 3D Gaussian splats: their head learned from every video at once, in the set's look, and their body fitted to the set's still - moved by their face's expressions and their body's bones - over the set's room."},
}

## The settings an actor is built under, on the card's Advanced fold: each a row, as a layer's FIELDS are (`label`,
## `type`, `default`, `min`, `max`, `step`, `blurb`).
const SETTINGS := {
	"survey_interval": {"label": "Survey every", "type": "seconds", "default": 0.2, "min": 0.1, "max": 1.0, "step": 0.05,
		"blurb": "Seconds between the survey's looks: enough to find cuts and sets, their range of mouth shapes and their head's motion."},
	"shortest_shot": {"label": "Shortest shot", "type": "seconds", "default": 3.0, "min": 1.0, "max": 20.0, "step": 0.5,
		"blurb": "Seconds: a jump cut shorter than this is dropped."},
	"set_threshold": {"label": "Set likeness", "type": "number", "default": 0.55, "min": 0.1, "max": 2.0, "step": 0.05,
		"blurb": "How different two shots' rooms may be and still be one set. Lower splits more."},
	"listen_minutes": {"label": "Listen", "type": "number", "default": 20.0, "min": 2.0, "max": 120.0, "step": 1.0,
		"blurb": "The most minutes of each video Transcribe listens to (where it has no captions): enough of their speech to learn their mouth for every sound."},
	"articulation": {"label": "Articulation", "type": "number", "default": 2.0, "min": 1.0, "max": 3.0, "step": 0.1,
		"blurb": "How much clearer than their own each sound's mouth is: their mouth is mostly near closed while they talk, so their own shapes read as nothing on a still. 1 is as they are. Both renderers play it: the 2D library's mouths, the head of splats' sounds (never past their own 99th percentile of each score)."},
	"voice_steps": {"label": "Voice lessons", "type": "count", "default": 6000, "min": 1000, "max": 60000, "step": 500,
		"blurb": "How many lessons their voice is taught, each a batch of 16 of their sentences - however many sentences they gave. More is closer to them and longer on the graphics card (about half a second each: 6,000 is under an hour); raised after it is made, ▶ goes on from where it stopped."},
	"head_videos": {"label": "Head videos", "type": "count", "default": 10, "min": 1, "max": 200,
		"renderer": "gaussian",
		"blurb": "How many of their videos their head of splats learns from: those with the most of them facing the camera - or of those pinned \"head\" in the videos' list, the pinned alone. More is their face in more lights and moods, and longer on the graphics card (Head steps each); a video it does not learn from takes their usual look."},
	"kokoro_steps": {"label": "Lessons", "type": "count", "default": 1000, "min": 500, "max": 40000, "step": 500,
		"person": "voice",
		"blurb": "How many lessons Kokoro is taught their voice, each six 1.5 s stretches of their sentences - about a second each on a 16 GB graphics card (1,000 is about a quarter of an hour, and what was measured: on 4.6 minutes of their speech, their sound most of the way and 4.8% of unseen words misheard). More is closer to them; from a few minutes of their speech, too many learns those sentences rather than them (the held-out sentences, said every 1,000, tell which). Raised after it is made, ▶ goes on from where it stopped."},
	"head_steps": {"label": "Head steps", "type": "count", "default": 6000, "min": 1000, "max": 30000, "step": 500,
		"renderer": "gaussian",
		"blurb": "How many moments of each Head video their head of splats is shown while it learns, one at a time: more is sharper and longer on the graphics card (about a tenth of a second each - 6,000 for each of 10 videos is under two hours)."},
}

## The fields the rows add to the walk's, which the walk does not read.
const OWN_FIELDS := ["runs", "env", "voice", "renderer", "person", "outputs", "settings", "version"]

## What a row's `each` covers, as [method per] names it.
const EACH := {"ticked": "video", "chosen_sets": "set"}

## The order steps are made in: the rows'.
static var ORDER: Array = REGISTRY.keys()
## The rows as the walk reads them: a row made once each of a video or a set keyed `<step>:K`.
static var STEPS: Dictionary = _keyed()


## The one walk over the rows ([StepRows]): the steps an actor has and what each reads ([method ActorFolder.steps], [method
## ActorFolder.needs]) - made the first time it is asked for, whatever order classes' static fields are made in.
static func walk() -> StepRows:
	if _walk == null:
		_walk = StepRows.new(_keyed(), {}, OWN_FIELDS, false)
	return _walk


static var _walk: StepRows = null


static func _keyed() -> Dictionary:
	var out := {}
	for k: Variant in REGISTRY:
		var row: Dictionary = REGISTRY[k]
		out[String(k) + ":K" if row.has("each") else String(k)] = row
	return out


## What [param renderer] needs of an actor to play them: the chosen set's steps and the actor's own.
static func plays(renderer: String) -> Array:
	return Registry.field(RENDERERS, renderer if RENDERERS.has(renderer) else "2d", "plays", []) as Array


## The renderer [param step] is made for, "" when every renderer plays from it.
static func renderer_of(step: String) -> String:
	return String(Registry.field(REGISTRY, step, "renderer", ""))


## Is [param step] one [param renderer] is played from, or made from?
static func serves(step: String, renderer: String) -> bool:
	var r := renderer_of(step)
	return r.is_empty() or r == renderer


## Is [param setting] one of [param renderer]'s (or every renderer's), and of a person of [param kind]?
static func setting_serves(setting: String, renderer: String, kind := "actor") -> bool:
	var r := String(Registry.field(SETTINGS, setting, "renderer", ""))
	var k := String(Registry.field(SETTINGS, setting, "person", ""))
	return (r.is_empty() or r == renderer) and (k.is_empty() or k == kind)


## Is [param step] made for a person of [param kind] ("actor", or "voice" for a voice alone)?
static func of_kind(step: String, kind: String) -> bool:
	var k := String(Registry.field(REGISTRY, step, "person", ""))
	return k.is_empty() or k == kind


## Is [param step] taught on the graphics card, or made only for one that is - their voice, a head of splats?
static func trains(step: String) -> bool:
	return is_voice(step) or renderer_of(step) == "gaussian"


## What one run of [param step] covers: "video" (each ticked video), "set" (the chosen set) or "actor" (all of them at once).
static func per(step: String) -> String:
	return String(EACH.get(String(Registry.field(REGISTRY, step, "each", "")), "actor"))


## Is [param step] one of their own voice's?
static func is_voice(step: String) -> bool:
	return bool(Registry.field(REGISTRY, step, "voice", false))


## Their voice and what it is made from, in order: all a voice alone is made of ([method ActorFolder.sound_only], the
## Voice training card) - fetched, measured, heard, cut into sentences and Kokoro taught them.
static func voice_chain() -> Array:
	return with_needs("kokoro_voice")


## The steps [param step] reads, by name: its row's `needs` without the video or set each is of.
static func needs(step: String) -> Array:
	return (Registry.field(REGISTRY, step, "needs", []) as Array).map(func(n: String) -> String: return n.get_slice(":", 0))


static func outputs(step: String) -> Array:
	return Registry.field(REGISTRY, step, "outputs", []) as Array


## The steps made from [param step], directly or not, in order.
static func dependents(step: String) -> Array:
	var out: Array = []
	for s: Variant in ORDER:
		if s == step:
			continue
		var todo: Array = needs(s).duplicate()
		var seen := {}
		while not todo.is_empty():
			var n := String(todo.pop_back())
			if seen.has(n):
				continue
			seen[n] = true
			if n == step:
				out.append(s)
				break
			todo.append_array(needs(n))
	return out


## [param step] and every step it is made from, in order: what ▶ on its row makes.
static func with_needs(step: String) -> Array:
	var want := {step: true}
	var todo: Array = [step]
	while not todo.is_empty():
		for n: Variant in needs(String(todo.pop_back())):
			if not want.has(n):
				want[n] = true
				todo.append(n)
	return ORDER.filter(func(s: String) -> bool: return want.has(s))


## The settings a [param stored] block holds, every one there: its own values where it has them and
## they are sound, the defaults elsewhere.
static func settings_of(stored: Variant) -> Dictionary:
	var out := {}
	var d: Dictionary = stored if stored is Dictionary else {}
	for k: Variant in SETTINGS:
		var row := Types.resolve(SETTINGS[k] as Dictionary)
		var v: Variant = d.get(k, row["default"])
		if not (v is float or v is int):
			v = row["default"]
		var f := clampf(float(v), float(row["min"]), float(row["max"]))
		out[k] = int(round(f)) if bool(row.get("whole", false)) else f
	return out
