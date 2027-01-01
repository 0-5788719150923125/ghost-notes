extends RefCounted
class_name Cuts

## Cuts - the turns a show's cameras take ([Cameras], [method Cameras.turn_starts]) as a person reads them: each when it begins
## and HOW IT COMES IN, a cut or a transition and how long that takes. An entry of the list keeps how it hands over to the one
## after it (`transition`, `glide`); here that is said of the one it brings in, which is where it is seen.
##
## A hand's own of them ([constant TUNED], an episode's: shot key -> `{from, comes, over, lens, bokeh}` and [Thirds]'s, what is
## unset as written) is laid over a list by [method over], whoever wrote it: the ways an episode is filmed by ([Passes]), as
## written or as flown.
##
## An episode's are registered with the show as it opens ([method filmed], [method ShowFeed.see_shots]), which is how the Camera
## card lists every one of them ([CameraList]).
##
## Pure. Test: tests/motion/cuts_unit.gd.

## The part of the document a show reads a hand's own from, and the row an episode keeps it under ([EpisodeOwn]).
const KEY := "shots"
const TUNED := "camera.shots"
## The ways one comes in; `cut` is any transition of no length.
const CUT := "cut"
const COMES := {"cut": "Cut", "dissolve": "Dissolve", "black": "Through black", "fly": "Fly there"}
const SAYS := {"cut": "Cuts in", "dissolve": "Dissolves in over %s s", "black": "Through black, over %s s",
	"fly": "Flies in over %s s"}
## How long a transition put in place of a cut takes until it is said (s).
const OVER := 1.5
## A way's lens where it says none (degrees), as [Passes] has it.
const LENS := 62.0
## The least a shot lasts where one beside it is moved (s).
const LEAST := 0.5


## One turn: the entry [member index] of its list, from [member begins] to [member ends] (s), brought in as [member comes] over
## [member over] (s). The first comes from nothing.
class Shot:
	extends RefCounted
	var index := 0
	var key := ""
	var begins := 0.0
	var ends := 0.0
	var comes := Cuts.CUT
	var over := 0.0
	var first := false
	## The entry whose hand-over brings it in, -1 for the first.
	var before := -1

	## How it comes in, a line; "" for the first.
	func line() -> String:
		if first:
			return ""
		return String(Cuts.SAYS[comes]) % String.num(over, 1) if comes != Cuts.CUT else String(Cuts.SAYS[comes])


## How an episode whose world is [param world] as written, drawn with [param seed] and kept in [param folder], is filmed: `ways`,
## its own shots as written; `only`, whether by those alone; `ribbon`, whether its ground is one, which cameras see it
## ([method Cameras.over]); and its `seed` and `folder`. {} for no world yet.
static func filmed(world: Dictionary, seed: int, folder: String) -> Dictionary:
	if world.is_empty():
		return {}
	var said: Dictionary = world["passes"] if world.get("passes") is Dictionary else {}
	var ways: Array = []
	for w: Variant in said["ways"] if said.get("ways") is Array else []:
		if w is Dictionary:
			var e := {"sort": "pass", "key": String((w as Dictionary).get("key", "")), "lens": LENS, "bokeh": 1.0}
			for k: String in ["from", "transition", "glide", "lens", "bokeh"]:
				if (w as Dictionary).has(k):
					e[k] = w[k]
			ways.append(e)
	return {"ways": ways, "only": said.get("only") == true and not ways.is_empty(), "ribbon": world.get("ribbon") is Dictionary,
		"seed": seed, "folder": folder}


## The turns of [param list] in a show [param length] seconds long, drawn with [param seed], in the order they come.
static func of(list: Array, length: float, seed := 0) -> Array[Shot]:
	var out: Array[Shot] = []
	var starts := Cameras.turn_starts(list, length, seed)
	for i in starts.size():
		var s := Shot.new()
		s.index = int((starts[i] as Array)[1])
		s.key = String((list[s.index] as Dictionary).get("key", ""))
		s.begins = float((starts[i] as Array)[0])
		s.ends = float((starts[i + 1] as Array)[0]) if i + 1 < starts.size() else length
		s.first = i == 0
		if i > 0:
			s.before = out[i - 1].index
			var going: Dictionary = list[s.before]
			s.over = Cameras.value(going, "glide")
			s.comes = Cameras.choice(going, "transition") if s.over > 0.0 else CUT
		out.append(s)
	return out


## [param list] with a hand's own of its shots laid over it ([param how]); the very list where that says nothing of it.
static func over(list: Array, how: Dictionary) -> Array:
	if not list.any(func(e: Dictionary) -> bool: return how.get(String(e.get("key", ""))) is Dictionary):
		return list
	var out: Array = list.map(func(e: Dictionary) -> Dictionary: return e.duplicate())
	for e: Dictionary in out:
		var mine: Variant = how.get(String(e.get("key", "")))
		for k: String in ["from", "lens", "bokeh"] if mine is Dictionary else []:
			if (mine as Dictionary).has(k):
				e[k] = float(mine[k])
	# (a second long: only the order counts)
	for s in of(out, 1.0):
		var mine: Variant = how.get(s.key)
		if not s.first and mine is Dictionary:
			brought(out[s.before], s, (mine as Dictionary).get("comes"), (mine as Dictionary).get("over"))
	return out


## Entry [param going] told to bring in [param s] as [param comes] over [param secs] seconds, null for as it is.
static func brought(going: Dictionary, s: Shot, comes: Variant, secs: Variant) -> void:
	if comes == null and secs == null:
		return
	var way := String(comes) if comes != null else s.comes
	if way == CUT or not COMES.has(way):
		going["glide"] = 0.0
		return
	going["transition"] = way
	going["glide"] = maxf(float(secs), 0.0) if secs != null else s.over if s.over > 0.0 else OVER
