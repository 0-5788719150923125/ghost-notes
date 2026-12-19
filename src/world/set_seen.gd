extends RefCounted
class_name SetSeen

## SetSeen - a format's set as it stands on a note, for an agent arranging it or refining a thing on it: how it looks, measured
## and pictured from the makes and places the note has ([method look]) - through the show's own eye where the video stands, and a
## moment it is put to ([method eyes_of]) - where each thing's middle is ([method middles]), and several placed at once ([method
## place_all]).
##
## Over what plays each thing ([SetMakes]) and where each is moved ([SetMoves]); [SetRoles] hands it to a Refine ([SceneTools]). A
## generated set is stood from what its show handed it ([constant ShowAsked.SEEN]), and cannot be where that show is not up.
##
## Test: tests/studio/role_choice_check.gd; in the app, tests/format/book_look_probe.gd.

## How long a jump of the video is waited for (ms), and how many frames it is let settle once there.
const JUMP_WAIT := 4000
const JUMP_SETTLE := 6

var makes: SetMakes
var moves: SetMoves


func _init(of: SetMakes, at: SetMoves) -> void:
	makes = of
	moves = at


## Whether its set can be stood off the tree now from [param handed], what its generator was given by the show standing it
## ([method SetPart.handed]; {} where the show up is not this format's): a written set always, a generated one only from that.
func stands(handed: Dictionary) -> bool:
	return not Format.part_settings(makes.key, "set").has("generator") or not handed.is_empty()


## The set as it stands, for an agent placing [param role] (a name a place is written under; "": the whole of it): `{report,
## views}`, the pictures saved in [param dir] ([SceneLook]) - a set's with cameras of its own through them, any other's
## through the show's own eye as the video stands and, with [param at], [param at] seconds into it ([method eyes_of]); {} where it
## cannot be stood now ([method stands]). With [param draft] (`{name, thing, materials}`) [param role] plays that draft of its
## prop ([method PropMakes.drafting]), not the version kept.
func look(role: String, dir: String, at := -1.0, draft := {}) -> Dictionary:
	var played := makes.make_of_all() if draft.is_empty() else PropMakes.drafting(makes.make_of_all(), role, draft)
	var show := await ShowAsked.ask(ShowAsked.SEEN, {"key": makes.key} if SceneLook.recorded(makes.key)
		else {"key": makes.key, "at": at})
	var handed: Dictionary = show.get("handed", {})
	if not stands(handed):
		return {}
	return await SceneLook.look(makes.key, played, moves.places_all(), handed, role, dir, show.get("eyes", []))


## The eye of format [param key]'s show up here for [SceneLook] (`{name, moment, length, xf, fov, aspect}`, [method
## Format.show_eye]): as the video stands now and, with [param at] (seconds into the video, on its bar), there too - THE VIDEO IS
## PUT THERE AS A HAND ON ITS BAR PUTS IT, looked through, and put back where it stood, only while it is paused (an eye that could
## not be had says `why`: a key of rules/table/scene.md's `why`). None where this format's show is not the one up. A reading still
## streamed goes to the sentence a moment is in, and comes back to the start of the one it stood in.
static func eyes_of(key: String, at: float) -> Array:
	var out: Array = []
	var shown := Director.shown_format()
	if shown == null or shown.key != key or shown.show_eye().is_empty():
		return out
	var length := Clock.text(Spectrum.scrub_length())
	var was := Spectrum.scrub_position()
	out.append(shown.show_eye().merged({"name": "now", "moment": Clock.text(was), "length": length}))
	if at < 0.0 or absf(at - was) < 0.5:
		return out
	var asked := {"name": "at", "moment": Clock.text(at), "length": length}
	if not Spectrum.seekable():
		out.append(asked.merged({"why": "fixed"}))
		return out
	if not Spectrum.paused:
		out.append(asked.merged({"why": "playing"}))
		return out
	var tree := Engine.get_main_loop() as SceneTree
	Spectrum.seek(clampf(at, 0.0, Spectrum.scrub_length()))
	var t0 := Time.get_ticks_msec()
	while absf(Spectrum.scrub_position() - was) < 0.25 and Time.get_ticks_msec() - t0 < JUMP_WAIT:
		await tree.process_frame
	for i in JUMP_SETTLE:
		await tree.process_frame
	var there := Spectrum.scrub_position()
	shown = Director.shown_format()
	if absf(there - was) < 0.25 or shown == null or shown.key != key or shown.show_eye().is_empty():
		out.append(asked.merged({"why": "unmoved"}))
	else:
		out.append(shown.show_eye().merged({"name": "at", "moment": Clock.text(there), "length": length}))
	Spectrum.seek(was)
	for i in JUMP_SETTLE:
		await tree.process_frame
	return out


## Things placed by an agent arranging the scene, [param why] said in the log: [param places] `{name: place}`, each holding only
## what changes (the rest of the thing's place stays; {} puts it back where the set stands it) - a place as [constant
## SetPlaces.FACET] writes it, or with `to` (`[x, z]`, centimeters) where the thing's middle is to stand, worked out as how far
## it is moved from where it stands now (the set stood once off the tree to measure it). `{placed: [name], failed: [{name,
## why}]}`. Awaited.
func place_all(places: Dictionary, why: String) -> Dictionary:
	var out := {"placed": [], "failed": []}
	var mids := {}
	if places.values().any(func(p: Variant) -> bool: return p is Dictionary and (p as Dictionary).get("to") is Array):
		mids = await middles()
		if not is_instance_valid(makes.kept):
			return out
	for k: Variant in places:
		var name := String(k)
		var given: Dictionary = places[k]
		var p := moves.place_of(name) if not given.is_empty() else {}
		for f: Variant in given:
			if String(f) == "to":
				continue
			if given[f] == null:
				p.erase(f)
			else:
				p[f] = given[f]
		var to: Variant = given.get("to")
		if to is Array and (to as Array).size() >= 2:
			if not mids.has(name):
				(out["failed"] as Array).append({"name": name, "why": "it does not stand in %s yet" % makes.place()})
				continue
			var mid: Vector2 = mids[name]
			p["x"] = snappedf(float(p.get("x", 0.0)) + float(to[0]) - mid.x, SetMoves.SLID_STEP)
			p["z"] = snappedf(float(p.get("z", 0.0)) + float(to[1]) - mid.y, SetMoves.SLID_STEP)
		var err := moves.set_place(name, p, why)
		if err.is_empty():
			(out["placed"] as Array).append(name)
		else:
			(out["failed"] as Array).append({"name": name, "why": err})
	return out


## Where each thing's middle stands now, by the name it is placed by: across and toward the viewer, centimeters - the set stood
## off the tree with the note's makes and places; {} where it cannot be stood now.
func middles() -> Dictionary:
	var show := await ShowAsked.ask(ShowAsked.SEEN, {"key": makes.key})
	var inputs: Dictionary = show.get("handed", {})
	if not stands(inputs):
		return {}
	var fmt := makes.key
	var played := makes.make_of_all()
	var places := moves.places_all()
	return await Workers.away(func() -> Dictionary:
		var built := SetPart.build_of(fmt, played, places, inputs)
		var out := {}
		for k: Variant in (built.get("rigs", {}) as Dictionary):
			var b := SetPlaces.box_of(((built["rigs"] as Dictionary)[k] as PropRig).node)
			out[String(k)] = Vector2(b.get_center().x, b.get_center().z) * 100.0
		var root: Node = built.get("root")
		if root != null:
			root.free()
		return out, "a set measured", {})
