extends RefCounted
class_name RoomDrawn

## RoomDrawn - the room's light as a number draws it, where nobody has chosen one: which light it is ([constant
## Surroundings.LIGHTS], by their weights), and what of the room makes it - the sky's fill, a sun or a moon through a window, a
## lamp out of the shot ([Lights]) - drawn as rows of a file of data/draws/ (its `light`, handed the `mood` and whatever names its
## rows read). What it draws can be set out as entries of the note's Environment, so a hand finds every light there to change
## ([method entries]).
##
## Pure. Test: tests/world/dressed_top_unit.gd, tests/legacy/bespoke/desk_light_check.gd.

## What of a draws file is the room's light, and the mood that asks it for the window alone: its sun, whatever the light.
const LIGHT := "light"
const WINDOW := "window"


## The light number [param seed] draws for itself ([constant Surroundings.LIGHTS]' weights), by file [param draws].
static func mood_of(draws: String, seed: int) -> String:
	var weights: Array = []
	for k: Variant in Surroundings.LIGHTS:
		weights.append([k, float((Surroundings.LIGHTS[k] as Dictionary)["weight"])])
	return String(Draws.picked(Draws.rng_of(draws, seed, "mood"), weights))


## The room's light under [param mood] (or its [constant WINDOW] alone), as file [param draws] writes it, handed [param names];
## {} where the file draws no light.
static func of(draws: String, seed: int, mood: String, names := {}) -> Dictionary:
	if not Draws.gives(draws, LIGHT):
		return {}
	var got: Variant = Draws.of(draws, LIGHT, seed, names.merged({"mood": mood}))
	return got if got is Dictionary else {}


## Environment block [param env] with number [param seed]'s own light set out as entries, once (the block marked `rooms` after):
## where its light is the scene's own (`own`) the mood the number draws takes its place, and the room's light its mood draws is
## placed beside it - its sky's fill, its sun or moon, a lamp out of the shot. Any already there is kept. A block set out before,
## or with no light, is only marked.
static func entries(env: Variant, draws: String, seed: int, names := {}) -> Dictionary:
	var d: Dictionary = (env as Dictionary).duplicate(true) if env is Dictionary else {}
	if bool(d.get("rooms", false)):
		return d
	d["rooms"] = true
	var els: Array = d.get("elements", []) if d.get("elements") is Array else []
	var at := -1
	for i in els.size():
		if els[i] is Dictionary and String((els[i] as Dictionary).get("kind", "")) == "light":
			at = i
	if at < 0:
		return d
	var mood := String((els[at] as Dictionary).get("preset", "own"))
	if not Surroundings.LIGHTS.has(mood):
		mood = mood_of(draws, seed)
		(els[at] as Dictionary)["preset"] = mood
	var have := {}
	for e: Variant in els:
		if e is Dictionary:
			have[String((e as Dictionary).get("kind", ""))] = true
	var light := Lights.sanitize(of(draws, seed, mood, names))
	var add: Array = []
	if not have.has("sky") and not light.is_empty():
		var sky: Dictionary = light["sky"]
		add.append({"kind": "sky", "seed": seed, "color": sky["color"], "strength": sky["strength"], "shadows": sky["shadows"]})
	if not have.has("sun") and not (light.get("sun", {}) as Dictionary).is_empty():
		var sun: Dictionary = light["sun"]
		add.append({"kind": "sun", "seed": seed, "look": sun["look"], "from": sun["from"], "height": sun["height"],
			"strength": sun["strength"], "color": sun["color"], "softness": sun["softness"],
			"clouds": float((light.get("clouds", {}) as Dictionary).get("cover", 0.0)),
			"birds": String((light.get("birds", {}) as Dictionary).get("look", "none"))})
	if not have.has("room_lamp"):
		for l: Variant in light.get("lamps", []):
			add.append({"kind": "room_lamp", "seed": seed, "look": (l as Dictionary)["look"], "from": (l as Dictionary)["from"],
				"strength": (l as Dictionary)["strength"]})
	els.append_array(add)
	d["elements"] = els
	return d


## Whether what was chosen [param now] differs from [param was] in the room's light alone (its `room`, given both times): what
## relights a set without standing it again.
static func alone(now: Dictionary, was: Dictionary) -> bool:
	if not (now.get("room") is Dictionary) or not (was.get("room") is Dictionary) or now["room"] == was["room"]:
		return false
	var a := now.duplicate()
	var b := was.duplicate()
	a.erase("room")
	b.erase("room")
	return a == b
