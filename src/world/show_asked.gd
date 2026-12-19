extends RefCounted
class_name ShowAsked

## ShowAsked - what a panel or an agent asks of the show that is up, wherever it plays: in this process, or in the one the window
## has it drawn by ([member Director.away]). Every answer is plain data, awaited, {} where no such show is up.
##
##   var got := await ShowAsked.ask(ShowAsked.PLAN, {"dir": episode.dir})
##
## [constant SEEN] - how a set of format `key` stands: `handed` (what its generator was given), and `eyes` (the show's own eye now
## and
##   `at` seconds in, [method SetSeen.eyes_of]).
## [constant PLAN] - the set standing of the episode in folder `dir` from above: `plan` ([method EpisodeSetPart.plan_of]), and
## whether
##   its eye can be let go of for a free look (`eye`) and is (`free`).
## [constant FREE] - that eye let go of, or given back (`on`); [constant TURN] - turned while it is ([method TripodPart.look_by]:
## `yaw`,
##   `pitch`, `reach`).
## [constant PICTURE] - `thing` of `materials`, whose hash is `hash`, photographed alone ([method PropStudio.picture]): `png`,
## `size`.
##   Asked through [method picture]; it needs no show up.
##
## Test: tests/app/stage_front_check.gd; on a real show, tests/app/stage_apart_probe.gd.

const SEEN := "seen"
const PLAN := "plan"
const FREE := "free"
const TURN := "turn"
const PICTURE := "picture"


## [param what] asked with [param args], of whichever process has the show.
static func ask(what: String, args := {}) -> Dictionary:
	if Director.away != null:
		return await Director.away.asked(&"ask", {"what": what, "args": args})
	return await answer(what, args)


## [method PropStudio.picture], taken by the process the show is drawn by: a thing's first picture makes the graphics card's
## programs for what it is of, which holds up whoever draws it. Taken here where that one is gone.
static func picture(thing: Dictionary, materials: Dictionary, h: String, store := true) -> Dictionary:
	var have := PropStudio.cached(h)
	if not have.is_empty() or Director.away == null:
		return have if not have.is_empty() else await PropStudio.picture(thing, materials, h, store)
	var got := await ask(PICTURE, {"thing": thing, "materials": materials, "hash": h})
	if not got.get("png") is PackedByteArray:
		return await PropStudio.picture(thing, materials, h, store)
	var img := Image.new()
	if img.load_png_from_buffer(got["png"]) != OK:
		return {}
	if store:
		PropStudio.keep(img, String(got["size"]), h)
	return {"image": img, "size": String(got["size"])}


## ...answered by the show up here.
static func answer(what: String, args: Dictionary) -> Dictionary:
	if what == PICTURE:
		var took := await PropStudio.picture(args["thing"], args["materials"], String(args["hash"]), false)
		return {"png": (took["image"] as Image).save_png_to_buffer(), "size": took["size"]} if not took.is_empty() else {}
	var shown := Director.shown_format()
	if shown == null:
		return {}
	match what:
		SEEN:
			var key := String(args["key"])
			if shown.key != key:
				return {}
			var set_part := shown.part_by("set") as SetPart
			return {"handed": set_part.handed() if set_part != null else {},
				"eyes": await SetSeen.eyes_of(key, float(args["at"])) if args.has("at") else []}
		PLAN:
			var of := shown.part_by("episode_set") as EpisodeSetPart
			if of == null or of.standing_dir() != String(args["dir"]):
				return {}
			var eye := shown.part_by("tripod") as TripodPart
			return {"plan": of.plan_of(), "eye": eye != null, "free": eye != null and eye.looking_freely()}
		FREE:
			var eye := shown.part_by("tripod") as TripodPart
			if eye != null:
				eye.free_look(bool(args["on"]))
		TURN:
			var eye := shown.part_by("tripod") as TripodPart
			if eye != null and eye.looking_freely():
				eye.look_by(float(args["yaw"]), float(args["pitch"]), float(args["reach"]))
	return {}
