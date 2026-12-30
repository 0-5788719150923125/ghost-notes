extends RefCounted
class_name SetTold

## SetTold - a set as an agent is told it: where each thing stands and what stands there now, its lights, its air, its sound, what
## rides on what and where it is seen from, and the language each is written in. Each is a gatherer a step's prompt asks by name
## ([constant Pipeline.ASKS]).


## Set [param raw] as a picture shows it: every thing but those not yet placed, for which a place found would pass for one that
## was written.
static func as_placed(raw: Dictionary, of: Dictionary) -> Dictionary:
	var off := LayoutPlacer.unplaced(raw, of)
	return raw.merged({"things": (raw.get("things", []) as Array).filter(func(t: Dictionary) -> bool: return not off.has(String(t.get("name", ""))))}, true)


## Each thing's number on set [param raw], by name: its place in the order written.
static func numbered(raw: Dictionary) -> Dictionary:
	var out := {}
	for t: Dictionary in raw.get("things", []):
		out[String(t.get("name", ""))] = out.size() + 1
	return out


## Every thing of set [param raw] on its plan, in words, numbered in the order written: where it stands, how it is turned, its
## foot and height against what its spot shows - and what moved it, kept it off, or has yet to place it. [param got]: where each
## stood ([method LayoutPlacer.told]); empty, where each was written.
static func plan_told(raw: Dictionary, of: Dictionary, got: Dictionary) -> PackedStringArray:
	var w := LayoutPlacer.Written.new(raw, of)
	var out := PackedStringArray()
	var by_name := {}
	for s: Variant in got.get("stood", []):
		by_name[String((s as Dictionary)["name"])] = s
	var left: Array = got.get("left_off", [])
	var why: Dictionary = got.get("left_why", {})
	for i in w.things.size():
		var t: Dictionary = w.things[i]
		var nm := String(t.get("name", ""))
		var head := "%d. %s" % [i + 1, nm]
		if not w.places(t):
			out.append("%s: %s" % [head, LayoutPlacer._stands_by(t)])
			continue
		if not w.placed(t):
			out.append(Rules.say(LayoutPlacer.WRITTEN + "plan_unplaced",
				{"head": head, "on": String(t.get("on", "")) if t.get("on") is String else ""}))
			continue
		var built := w.made(nm)
		if built.is_empty():
			out.append(Rules.say(LayoutPlacer.WRITTEN + "plan_unbuilt", {"head": head}))
			continue
		if left.has(nm):
			out.append(Rules.say(LayoutPlacer.WRITTEN + "plan_left_off", {"head": head, "where": w.where(built),
				"most": roundi(LayoutPlacer.limits(String(of["key"])).moved * 100.0), "rests": built.has("on"),
					"known": why.has(nm),
				"why": String(why.get(nm, ""))}))
			continue
		var k := float(built.get("scale", 1.0))
		var d: Dictionary = by_name.get(nm, {})
		if not d.is_empty():
			d["worked"] = ShotReach.worked(t.get("parts"))
		var said := {"head": head, "where": w.where(built), "scaled": absf(k - 1.0) > 0.005, "scale": roundi(k * 100.0),
			"rests": d.has("on"), "on": String(d.get("on", "")),
			"up": PropStudio.cm(float(d.get("base", 0.0)) * 0.01) if d.has("on") else "",
			"seen": d.has("foot"), "carded": of["carded"]}
		if d.has("foot"):
			var notes := ""
			for n: Variant in LayoutPlacer.notes_of(d)["lines"]:
				notes += "; " + String(n)
			said.merge({"x": PropStudio.cm(float((d["foot"] as Vector2).x) * 0.01),
				"z": PropStudio.cm(float((d["foot"] as Vector2).y) * 0.01), "height": PropStudio.cm(float(d["height"]) * 0.01),
				"room": LayoutPlacer._shows(float(d["room"]) * 0.01), "notes": notes, "hands": bool(d.get("hands", false))})
		else:
			said["room"] = LayoutPlacer._shows(w.room(built))
		out.append(Rules.say(LayoutPlacer.WRITTEN + "plan", said))
	return out


## Spot [param at] (x by z, meters) as a thing's `at` is written, whole centimeters; null for none.
static func spot_told(at: Variant) -> Variant:
	return null if not (at is Vector2) \
		else [roundi(((at as Vector2).x - BuiltTop.ORIGIN.x) * 100.0), roundi(((at as Vector2).y - BuiltTop.ORIGIN.y) * 100.0)]


## Where each thing [param got] ([method LayoutPlacer.told], with what was `laid` out of what it was built into) has stands, and
## what was left off: `{lines, faults, idle}` - how many were left off, moved from where they were written or stand taller than
## their spot shows, and the names of those out of the shot for nobody. One made smaller to fit is said at the size it is shown,
## no fault. Set [param raw] is what was written; [param numbers]: each one's number, by name.
static func stood_told(raw: Dictionary, of: Dictionary, got: Dictionary, numbers: Dictionary) -> Dictionary:
	var w := LayoutPlacer.Written.new(raw, of)
	var idle: Array = []
	for d: Dictionary in got.get("stood", []):
		var i := w.index(String(d["name"]))
		d["worked"] = i >= 0 and ShotReach.worked((w.things[i] as Dictionary).get("parts"))
		if ShotReach.idles(d):
			idle.append(String(d["name"]))
	var lines := PackedStringArray()
	var faults := 0
	for d: Dictionary in got["stood"]:
		var at: Vector2 = d["at"]
		if d.get("written") == null:
			var k := float(d["k"])
			lines.append(Rules.say(LayoutPlacer.WRITTEN + "stood_placed", {"name": String(d["name"]), "place": String(d["place"]),
				"x": roundi(absf(at.x)), "right": at.x >= 0.0, "z": roundi(absf(at.y)), "near": at.y >= 0.0,
				"tall": roundi(float(d["tall"]) * 100.0), "shrunk": k < 0.995, "size": roundi(k * 100.0)}))
			continue
		var notes := LayoutPlacer.notes_of(d)
		faults += int(notes["faults"])
		lines.append(Rules.say(LayoutPlacer.WRITTEN + "stood_written",
			{"number": LayoutPlacer._number(numbers, String(d["name"])), "name": String(d["name"]),
			"rests": d.has("on"), "on": String(d.get("on", "")),
			"up": PropStudio.cm(float(d.get("base", 0.0)) * 0.01) if d.has("on") else "", "at": LayoutPlacer._cm(at),
			"tall": roundi(float(d["tall"]) * 100.0), "notes": "; ".join(notes["lines"])}))
	var why: Dictionary = got.get("left_why", {})
	for n: Variant in got["left_off"]:
		if why.has(String(n)):
			lines.append(Rules.say(LayoutPlacer.WRITTEN + "left_off_why",
				{"number": LayoutPlacer._number(numbers, String(n)), "name": String(n),
				"most": roundi(LayoutPlacer.limits(String(of["key"])).moved * 100.0), "why": String(why[n])}))
		else:
			lines.append(Rules.say(LayoutPlacer.WRITTEN + "left_off", {"name": String(n), "carded": of["carded"]}))
	for l: Dictionary in got.get("laid", []):
		lines.append(Rules.say(LayoutPlacer.WRITTEN + ("laid_out" if bool(l.get("laid", false)) else "laid_through"),
			{"what": String(l["what"]), "mm": Effects._mm(float(l["deep"])), "in": String(l["in"])}))
	return {"lines": Array(lines), "faults": faults + (got["left_off"] as Array).size(), "idle": idle}


## Set [param raw] as a whole against how many lit things its look asked for ([param asked]): those lit, and the others.
static func tally_told(raw: Dictionary, of: Dictionary, asked: int) -> String:
	var things: Array = LayoutPlacer.Written.new(raw, of).built()["things"]
	var most := LayoutPlacer.limits(String(of["key"]))
	var lit := things.filter(func(t: Dictionary) -> bool:
		return (t.get("parts", []) as Array).any(func(p: Dictionary) -> bool: return Props.flames_of(p) > 0)).size()
	var want := clampi(asked, 0, most.lit)
	return Rules.say(LayoutPlacer.WRITTEN + "tally",
		{"lit": lit, "one_lit": lit == 1, "asked": want, "others": things.size() - lit, "one_other": things.size() - lit == 1,
		"most": most.things - want})


## One block per thing of set [param raw] named: its place, its size, its flames - and everything the builder could not make as
## written.
static func things_told(raw: Dictionary, of: Dictionary, names: Array) -> PackedStringArray:
	var w := LayoutPlacer.Written.new(raw, of)
	var seed := int(of["seed"])
	var out := PackedStringArray()
	for nm: Variant in names:
		var at := LayoutPlacer._exactly(w.things, String(nm))
		if at < 0:
			continue
		var t: Dictionary = w.things[at]
		var troubles := LayoutPlacer.wrong(w, t)
		var built := w.made(String(nm))
		if built.is_empty():
			out.append(Rules.say(LayoutPlacer.WRITTEN + "unbuilt_thing",
				{"number": at + 1, "name": String(nm), "troubles": "; ".join(troubles)}))
			continue
		var b := Props.build(built, w.built()["materials"], hash([seed, at, "describe"]))
		var box: AABB = b["size"]
		var node: Node3D = b["node"]
		var shrunk := node.get_child_count() > 0 and (node.get_child(0) as Node3D).scale.x < 0.999
		var flames := (b["wicks"] as Array).size()
		var moves := Rides.moves_told(b, raw, seed)
		var over := int(b.get("over", 0))
		var top := Resting.top_of(node)
		node.free()
		var group := String(built.get("group", ""))
		var count := Props.parts_in(built.get("parts", []))
		var k0 := float(built.get("scale", 1.0))
		out.append(Rules.say(LayoutPlacer.WRITTEN + "thing",
			{"number": at + 1, "name": String(nm), "where": w.where(built), "group": group,
			"size": PropStudio.size_text(box), "parts": count, "one": count == 1, "lit": flames > 0, "flames": flames,
			"one_flame": flames == 1, "top": bool(top["holds"]),
			"top_w": PropStudio.cm((top["size"] as Vector2).x * k0), "top_d": PropStudio.cm((top["size"] as Vector2).y * k0),
			"top_up": PropStudio.cm(float(top["up"]) * k0)}))
		if not moves.is_empty():
			out.append(Rules.say(LayoutPlacer.WRITTEN + "moves", {"moves": moves}))
		if shrunk:
			troubles.append(Rules.say(LayoutPlacer.WRITTEN + "shrunk", {"cm": roundi(Props.MAX_SIZE)}))
		if over > 0:
			troubles.append(Rules.say(LayoutPlacer.WRITTEN + "triangles",
				{"most": Props.MAX_TRIANGLES, "over": over, "one": over == 1}))
		var wrote := 0
		for p: Variant in t.get("parts", []) if t.get("parts") is Array else []:
			if p is Dictionary:
				wrote += Props.flames_written(p as Dictionary)
		if wrote > flames:
			troubles.append(Rules.say(LayoutPlacer.WRITTEN + "unlit",
				{"unlit": wrote - flames, "things": LayoutPlacer.limits(String(of["key"])).lit,
				"flames": Props.MAX_FLAMES}))
		var k := float(built.get("scale", 1.0))
		var room := w.room(built)
		if box.size.y * k > room + 0.005:
			troubles.append(Rules.say(LayoutPlacer.WRITTEN + "too_tall",
				{"height": PropStudio.cm(box.size.y * k), "room": PropStudio.cm(room)}))
		for tr in troubles:
			out.append("   - " + tr)
	return out


## ...of the thing of set [param raw] called [param name], in a line.
static func wrong_told(raw: Dictionary, of: Dictionary, name: String) -> String:
	var w := LayoutPlacer.Written.new(raw, of)
	var at := LayoutPlacer._exactly(w.things, name)
	return "; ".join(LayoutPlacer.wrong(w, w.things[at])) if at >= 0 else ""


## The vocabulary, as an agent reads it.
static func lights_language() -> String:
	var lines := PackedStringArray()
	lines.append("THE LIGHT (`light`): {\"why\", \"sky\", \"sun\", \"through\", \"clouds\", \"wind\", \"birds\", \"lamps\", \"shadows\"} - every part may be left out. Light never shows in the picture as a thing: only what it does to the table.")
	lines.append("- why: a few words - what lights this table, where, and when.")
	lines.append("- sky: {\"color\": \"#rrggbb\", \"strength\" 0-1, \"shadows\" 0-1, \"from\", \"height\"} - the light that fills everything. Outdoors the open sky: by day bright (0.5 to 1), its color the sky's - pale blue, white under cloud, apricot at dawn. Within a room the room's own light: dim (0.1 to 0.4), the color of its walls. At night 0 to 0.1. shadows: the DIFFUSE shadow of a big soft light - an overcast day, the shade of a tree or a porch, a room lit by a big window on a gray day: everything on the table sits in a soft pool of shade, darkest where it meets the cloth and blurring away a hand's width out; 0 none (the sky fills everything evenly, as it does at night or in a lamp-lit room), 1 deep. A sun's shadows are crisp beside them. from and height: where most of that light comes from - the open sky overhead (height 70 to 90, the default), a big window's or a doorway's side (height 20 to 45).")
	lines.append("- sun: {\"look\", \"from\", \"height\", \"color\", \"strength\" 0-1, \"softness\" 0-1} - the light that throws the shadows. Leave it out for a table no sun reaches: an overcast day (the sky alone), a room lit by its lamps, night. look:")
	for k: Variant in Lights.SUNS:
		lines.append("  - %s: %s" % [k, String((Lights.SUNS[k] as Dictionary)["about"])])
	lines.append("  from: where it is - front (behind the reader, over their shoulder), front right, right, back right, back (across the table, toward the camera: the shadows fall toward the viewer), back left, left, front left; or degrees round the table from front (0) through right (90). height: degrees above the horizon - 5, the first or last light, golden, every shadow long, to 85, noon in the tropics, the shadows short. softness: 0 crisp (clear dry air) to 1 soft (haze).")
	lines.append("- through: [what the sun falls through on its way to the table - at most %d], each {\"name\", \"kind\", ...}:"
		% Lights.MAX_SCREENS)
	for k: Variant in Lights.SCREENS:
		lines.append("  - %s: %s" % [k, String((Lights.SCREENS[k] as Dictionary)["about"])])
	lines.append("  A window, blinds or a lattice: {\"at\": [x, z] (cm from the middle of the reading - where the middle of its patch of sun lands), \"size\": [width, height] (cm, the opening), and for a window \"panes\": [across, up] and \"bars\" (cm); for blinds \"slats\" (cm apart), \"open\" 0-1 and \"turn\" (0 slats across, 90 upright); for a lattice \"pattern\" (%s), \"cell\" (cm) and \"bars\" (cm)}. Its wall stands on the sun's side: a low sun throws a long patch, a high one a short one; a sun through a wall stands no higher than %d." % [", ".join(PackedStringArray(Lights.LATTICES.keys())), int(Lights.WALL_SUN)])
	lines.append("  Any of them may be soft: \"soft\" 0-1 - how diffuse its shade is: a tree's crown high overhead throws soft, blurred dapples (0.5 to 1); a trellis, slats or blinds close by crisp ones (0 to 0.2); a window's bars a little soft (0.1 to 0.3). Left out, a canopy is soft (leaves %.1f, fronds %.1f, branches %.2f) and the rest crisp." % [float(Lights.SOFT["leaves"]), float(Lights.SOFT["fronds"]), float(Lights.SOFT["branches"])])
	lines.append("  Leaves, fronds or branches: {\"cover\" 0-1 (how much of the sun they hold back), \"size\" (cm - a cluster of leaves, a blade, how far apart the twigs are), \"sway\" 0-1 (how much they stir: 0 not at all, 1 a lot - and a gust of the `wind` stirs them harder)}. Slats: {\"slats\" (cm apart), \"open\" 0-1, \"turn\" (degrees, their run: 0 side to side)}. An awning: {\"cover\" 0-1 (how much of the table you see lies in its shade - 1 all of it), \"turn\" (degrees: its edge's line), \"edge\" (\"straight\" or \"scalloped\"), \"color\" (its canvas, which tints the light under it), \"sway\" 0-1}. A parasol: {\"at\" (the middle of its shade), \"size\" (cm across), \"ribs\", \"color\", \"sway\"}.")
	lines.append("- clouds: {\"cover\" 0-1 (how much of the sky they fill: 0.1 a few passing, 0.5 broken, 0.9 heavy with breaks the sun comes through, 1 overcast), \"size\" 0-1 (small puffs to great banks: how long each passing lasts), \"speed\" 0-1 (drifting to racing), \"thickness\" 0-1 (a thin veil the shadows soften under, to a thick cloud they vanish under)}. As a cloud passes over the sun the whole table dims over a few seconds, its shadows softening and fading, then the sun comes back - what a real cloud does to a table. Leave clouds out for a clear sky.")
	lines.append(Winds.describe())
	lines.append("- birds: {\"look\", \"every\" (seconds between them, about), \"flock\" (how many fly together), \"speed\" 0-1, \"from\" (where they mostly fly from; left out, anywhere)} - now and then a bird's shadow flicks across the table and is gone; the bird is never seen. looks:")
	for k: Variant in Lights.BIRDS:
		lines.append("  - %s: %s" % [k, String((Lights.BIRDS[k] as Dictionary)["about"])])
	lines.append("- lamps: [lights round the table, out of the shot - at most %d], each {\"name\", \"look\", \"from\", \"distance\" (cm from the middle of the table), \"height\" (cm above it), \"color\", \"strength\" 0-1, \"shadows\" true or false (at most %d cast), \"every\" (seconds, for what comes and goes), \"failing\"} - never seen, only felt: their light, its color and flicker and, when they cast them, their shadows across the table. A lamp the camera could see is moved up out of the shot. An electric light - a lamp, a hanging lamp, a street lamp, fluorescent tubes, a neon sign - is steady. `failing` true is one that is really failing in this place: steady for minutes, then for a few seconds it sags unevenly - dimmer, a bulb warmer, one tube of a bank or one stroke of a sign gone - and comes back, very rarely all but out for a moment; `every` is then about how many seconds between its bad spells (%d when left out). Leave it out unless the plan says this light is failing: never for the mood. looks:" % [Lights.MAX_LAMPS, Lights.MAX_SHADOWED, roundi(Lights.FAIL_EVERY.x)])
	for k: Variant in Lights.LAMPS:
		lines.append("  - %s: %s" % [k, String((Lights.LAMPS[k] as Dictionary)["about"])])
	lines.append("- shadows: [things out of the shot that throw a shadow on the table - at most %d], each {\"name\", \"what\", \"parts\", \"shadow\": [x, z] (cm from the middle of the reading - where the middle of its shadow falls), \"height\" (cm over the table - how high its middle is: a roof beam 200, a lantern on its chain 120), \"turn\" (degrees about the upright), \"by\" (\"sun\", or the name of a lamp that casts: whose shadow it is - the sun when left out), \"around\" (the name of a lamp it hangs round - a chandelier round its candles, a pierced lantern round its flame: that lamp's own light throws its shadow, from the origin [0, 0, 0] of its parts, so draw the thing round the flame: what hangs below it - a hoop, arms, a cage's bars - throws its shadow down on the table), \"move\": {\"kind\", \"amount\" 0-1, \"speed\" 0-1}} - never seen, only its shadow: a beam's bar of shade, a pillar's long stripe, a rope swinging across the cloth, a chandelier's arms spread over the table. It is set up its light's ray, out of the shot and clear of the table, so its shadow falls where it is aimed." % Lights.MAX_CASTERS)
	lines.append("  Its parts are silhouettes in centimeters, at most %d: each {\"shape\", \"at\": [x, y, z] (where its middle goes), \"turn\" ([x, y, z] degrees, or one number about the upright), \"copies\"} - or a group {\"parts\": [...], \"at\", \"turn\", \"copies\"}, two deep at most. \"copies\": {\"around\": {\"count\", \"radius\"}} repeats it round the upright (a chandelier's arms, a fan's blades), {\"line\": {\"count\", \"step\": [x, y, z]}} in a row (beams across a ceiling, a railing's posts, laundry on a line). Up is +y; a hanging thing hangs from its highest point. shapes:" % Lights.MAX_CASTER_PARTS)
	for k: Variant in Lights.CASTER_SHAPES:
		lines.append("  - %s: %s" % [k, String(Lights.CASTER_SHAPES[k])])
	lines.append("  move:")
	for k: Variant in Lights.CASTER_MOVES:
		lines.append("  - %s: %s" % [k, String(Lights.CASTER_MOVES[k])])
	lines.append("The candles on the table burn in this light whatever it is: by day small and warm, at dusk and at night they lead.")
	return "\n".join(lines)


## Whether [param name] is a part of light [param light] (made safe): "clouds", "birds", "wind", or what the sun falls through, a
## lamp or a shadow, by name.
static func has_part(light: Dictionary, name: String) -> bool:
	if light.is_empty():
		return false
	if name.to_lower() == "clouds":
		return not (light["clouds"] as Dictionary).is_empty()
	if name.to_lower() == "birds":
		return not (light["birds"] as Dictionary).is_empty()
	if name.to_lower() == "wind":
		return not (light["wind"] as Dictionary).is_empty()
	for key: Variant in ["through", "lamps", "shadows"]:
		for e: Variant in light[key]:
			if String((e as Dictionary)["name"]) == name:
				return true
	return false


## Light [param light] (made safe) in a line, beside a still picture of its set: what it is, and what moves in it that the picture
## does not show; null for none.
static func lights_line(light: Dictionary) -> Variant:
	if light.is_empty():
		return null
	var clouds := not (light["clouds"] as Dictionary).is_empty()
	var birds := not (light["birds"] as Dictionary).is_empty()
	var moving := ", ".join(Lights.moving(light))
	return Rules.say(Lights.WRITTEN + "light_line", {"light": Lights.summary(light), "still": clouds or birds, "sun_out": clouds,
		"both": clouds and birds, "no_bird": birds, "moving": moving, "many": moving.contains(",")})


## [method moving] as it is said: the names, or that nothing does.
static func moving_told(light: Dictionary) -> String:
	var out := Lights.moving(light)
	return ", ".join(out) if not out.is_empty() else Rules.say(Lights.WRITTEN + "still_light")


## The light of set [param raw] in words, as it will be built, [param safe] the set made safe: what it is and everything that had
## to change; where the sun falls - how much of the top the camera sees, and of where the cards lie, it reaches through what it
## falls through; how the weather runs in the first ten minutes; every lamp moved up out of the shot and every shadow thrown in
## from outside it. [param of]: the set's `seed`, `places` ([NamedPlaces]), `camera`, `fov`, and whether it is `carded`.
static func lights_told(raw: Dictionary, safe: Dictionary, of: Dictionary) -> Array:
	var notes := PackedStringArray()
	var light := Lights.sanitize(raw.get("light"), notes)
	var out: Array = [Rules.say(Lights.WRITTEN + "no_light") if light.is_empty()
		else Rules.say(Lights.WRITTEN + "light", {"light": Lights.summary(light)})]
	for n in notes:
		out.append("  - " + n)
	if light.is_empty():
		return out
	var seed := hash([int(of["seed"]), "light"])
	var places := NamedPlaces.of(String(of["places"]))
	var cam: Transform3D = of["camera"]
	var fov := float(of["fov"])
	var middle := Vector3(BuiltTop.ORIGIN.x, 0.0, BuiltTop.ORIGIN.y)
	var seen := TopView.seen_points(cam, fov, safe["top"], places.seen, places.seen_by)
	var sun: Dictionary = light["sun"]
	if not sun.is_empty() and not (light["through"] as Array).is_empty():
		var geom := Lights.screens_of(light, middle, AABB(Vector3(-1.2, -0.1, -0.9), Vector3(2.4, 0.8, 1.8)), seen, seed)
		var s := Lights.sun_dir(sun)
		out.append(Rules.say(Lights.WRITTEN + "sun_reach",
			{"seen": roundi(Lights.coverage(geom, s, seen, 0.0) * 100.0), "carded": of["carded"],
			"cards": roundi(Lights.coverage(geom, s, TopView.points(BuiltTop.HOLDS, Vector2i(18, 12)), 0.0) * 100.0)}))
	var w := Lights.weather(light, seed)
	if not (light["clouds"] as Dictionary).is_empty():
		if float(w["cloud"]) >= 0.99:
			out.append(Rules.say(Lights.WRITTEN + "clouds_over"))
		elif int(w["passings"]) == 0:
			out.append(Rules.say(Lights.WRITTEN + "clouds_none", {"cloud": roundi(float(w["cloud"]) * 100.0)}))
		else:
			var last: Array = w["lasting"]
			out.append(Rules.say(Lights.WRITTEN + "clouds",
				{"cloud": roundi(float(w["cloud"]) * 100.0), "passings": int(w["passings"]),
				"one": int(w["passings"]) == 1, "range": roundi(float(last[0])) != roundi(float(last[1])),
				"least": roundi(float(last[0])), "most": roundi(float(last[1]))}))
	if not (light["birds"] as Dictionary).is_empty():
		out.append(Rules.say(Lights.WRITTEN + "birds",
			{"birds": int(w["birds"]), "one": int(w["birds"]) == 1, "over": "%.1f" % float(w["over"])}))
	out.append_array(Winds.told(light.get("wind", {}), safe.get("effects", []), int(of["seed"])))
	var in_shot := func(at: Vector3) -> bool: return Cameras.in_shot(cam, fov, at)
	var lamps_at := {}
	for l: Variant in light["lamps"]:
		var place := Lights.lamp_place(l, middle, in_shot)
		lamps_at[String((l as Dictionary)["name"])] = place["at"]
		if bool(place["moved"]):
			out.append(Rules.say(Lights.WRITTEN + "lamp_moved", {"name": String((l as Dictionary)["name"]),
				"cm": roundi((place["at"] as Vector3).y * 100.0)}))
	out.append_array(Lights._shadows_told(light, lamps_at, in_shot, seen, bool(of["carded"])))
	return out


## The air [param effects] (made safe) in a line, beside a still picture of its set: what is in it, and that a burst is watched;
## null for none.
static func effects_line(effects: Array) -> Variant:
	var parts := PackedStringArray()
	var bursts := 0
	for d: Dictionary in effects:
		match String(d["kind"]):
			"fog":
				parts.append(Rules.say(Effects.WRITTEN + "air_fog", {"name": String(d["name"]), "where": String(d["where"])}))
			"motes":
				parts.append("%s (%s, %s)"
					% [String(d["name"]), Effects.count_of(String(d["look"]), int(d["count"])), String(d["where"])])
			"burst":
				bursts += 1
			"drift":
				parts.append(Rules.say(Effects.WRITTEN + "air_drift", {"name": String(d["name"]), "look": String(d["look"]),
					"every": roundi(float(d["every"])), "lies": int(d["lying"]) > 0, "lying": int(d["lying"])}))
	if parts.is_empty() and bursts == 0:
		return null
	return Rules.say(Effects.WRITTEN + "air_line", {"still": ", ".join(parts), "bursts": bursts, "one": bursts == 1})


## One block per effect of [param raw] named, [param safe] they as made safe, in the air of [param places]: what it is, where or
## when - and anything the builder could not use.
static func effects_told(raw: Array, safe: Array, names: Array, places: String, jumps: bool) -> PackedStringArray:
	var out := PackedStringArray()
	for nm: Variant in names:
		var written := Effects._named(raw, String(nm))
		if written.is_empty():
			continue
		var built := Effects._named(safe, String(nm))
		var troubles := Effects.wrong(written, places, jumps)
		if built.is_empty():
			out.append(Rules.say(Effects.WRITTEN + "unbuilt_air", {"name": String(nm), "troubles": "; ".join(troubles)}))
			continue
		var what := ""
		match String(built["kind"]):
			"fog":
				what = Rules.say(Effects.WRITTEN + "fog",
					{"where": String(built["where"]), "density": "%.2f" % float(built["density"]),
					"height": roundi(float(built["height"]))})
			"motes":
				what = Rules.say(Effects.WRITTEN + "motes",
					{"count": Effects.count_of(String(built["look"]), int(built["count"])),
					"where": String(built["where"]), "size": Effects._mm(float(built["size"])), "lit": bool(built["light"])})
			"burst":
				var which: Variant = built.get("which", "every")
				what = Rules.say(Effects.WRITTEN + "burst",
					{"look": String(built["look"]), "on": String(built["on"]), "listed": which is Array,
					"times": ", ".join(PackedStringArray((which as Array).map(func(x: Variant) -> String: return str(x))))
						if which is Array else "",
					"which": "" if which is Array else String(which), "count": int(built["count"]),
					"size": Effects._mm(float(built["size"]))})
			"drift":
				what = Rules.say(Effects.WRITTEN + "drift",
					{"look": String(built["look"]), "above": String(built["from"]) == "above",
					"every": roundi(float(built["every"])), "shake": roundi(float(built["shake"])),
					"size": Effects._mm(float(built["size"])), "settle": roundi(float(built["settle"]) * 100.0),
					"grip": "%.1f" % float(built["grip"]), "lies": int(built["lying"]) > 0, "lying": int(built["lying"])})
		out.append("- %s: %s" % [String(nm), what])
		for tr in troubles:
			out.append("   - " + tr)
	return out


## The kinds of burst there are, as they are named.
static func burst_names() -> String:
	return ", ".join(PackedStringArray(Effects.BURSTS.keys()))


## The vocabulary, as an agent reads it (`rules/table/set_dresser.md`, `{{rides}}`).
static func rides_language() -> String:
	var lines := PackedStringArray()
	lines.append("THE RIDE (`ride`): {\"on\", \"rough\" 0-1, \"speed\" 0-1, \"why\"} - what the table is aboard, when the reading is somewhere that moves. Leave it out for a table standing still. on:")
	for k: Variant in Rides.ON:
		lines.append("- %s: %s" % [k, String((Rides.ON[k] as Dictionary)["about"])])
	lines.append("rough: how hard it shakes - 0 smooth (a modern express on welded rail, a calm sea, a new road), 1 hard (an old branch line, a rutted track, a rough sea); 0.4 when left out. speed: how fast it goes - 0 standing (its engine running), 1 its full speed; 0.6 when left out. A boat moored in a harbor rocks gently at speed 0.")
	lines.append("The camera is fixed to the table and rides with it: what the viewer sees of the ride is a faint buzz in the frame and a quick jolt at a bump - and whatever on the table would really move with it, each given a `move` (MOVING PARTS, under the shapes). The ride is heard only when the sound has a `ride`.")
	return "\n".join(lines)


## What set [param raw], numbered [param seed], is aboard, in words, as it will be felt: what it is and how it shakes - the
## knocks, how often a hard jolt comes - what had to change, and what of [param things] (made safe) moves with it.
static func rides_told(raw: Dictionary, things: Array, seed: int) -> Array:
	var notes := PackedStringArray()
	var ride := Rides.sanitize(raw.get("ride"), notes)
	var out: Array = []
	if ride.is_empty():
		out.append(Rules.say(Rides.WRITTEN + "no_ride"))
	else:
		var p := Rides.plan(ride, hash([seed, "ride"]))
		var jolts := (p["starts"] as PackedFloat32Array).size()
		var how := PackedStringArray()
		if float(p["period"]) > 0.0:
			how.append(Rules.say(Rides.WRITTEN + "knock", {"s": str(snappedf(float(p["period"]), 0.1))}))
		if (p["patter"] as Vector2).x > 0.0:
			how.append(Rules.say(Rides.WRITTEN + "patter", {"n": str(snappedf((p["patter"] as Vector2).x, 0.1))}))
		how.append(Rules.say(Rides.WRITTEN + "jolt", {"s": roundi(Lights.HORIZON / float(maxi(jolts, 1)))}) if jolts > 0
			else Rules.say(Rides.WRITTEN + "no_jolt"))
		out.append(Rules.say(Rides.WRITTEN + "ride", {"ride": Rides.summary(ride), "how": ", ".join(how)}))
	var moving := PackedStringArray()
	for t: Dictionary in things:
		var kinds := Rides._moves_in(t.get("parts", []))
		if not kinds.is_empty():
			moving.append("%s (%s)" % [String(t.get("name", "")), ", ".join(kinds)])
	if not moving.is_empty():
		out.append(Rules.say(Rides.WRITTEN + "moving", {"moving": "; ".join(moving)}))
	elif not ride.is_empty():
		out.append(Rules.say(Rides.WRITTEN + "none_moving"))
	if not ride.is_empty() and not DataPath.record(raw.get("sound")).has("ride"):
		out.append(Rules.say(Rides.WRITTEN + "ride_unheard"))
	for n in notes:
		out.append("  - " + n)
	return out


## The vocabulary, as an agent reads it (`rules/table/set_dresser.md`, `{{sounds}}`).
static func soundscape_language() -> String:
	var lines := PackedStringArray()
	lines.append("THE SOUND (`sound`): {\"why\", \"wind\", \"water\", \"rain\", \"fire\", \"stream\", \"insects\", \"creatures\"} - what the place sounds like behind the reader's voice, every part optional. Leave `sound` out, or a part of it, for a quiet room: the reader alone, as every earlier table was.")
	lines.append("- why: a few words - where this is, heard.")
	lines.append("- wind: {\"through\", \"level\" 0-1, \"lulls\" 0-1 (0 a constant wind, 1 dying away to nothing between its gusts), \"from\"} - %s. through:" % String(Soundscape.LAYERS["wind"]))
	for k: Variant in Soundscape.THROUGH:
		lines.append("  - %s: %s" % [k, String(Soundscape.THROUGH[k])])
	lines.append("  level: how loud it is beside the rest (0.7 when left out). A table whose light has a wind is heard only if `wind` is here: give it whenever the wind moving the table should be heard. WHERE IT IS HEARD: out in the open the wind is louder on the side it blows from, and the balance moves as a gust veers - nothing to write. Within walls it is heard where it gets in: give \"from\" for that opening (an open window on the reader's right is \"right\"), and it stays there. With NO wind in the light - the table in still air - a wind given here is one outside, felt by nothing on the table: give it \"strength\" 0-1, \"gusts\" 0-1 and \"every\" (seconds) as the light's wind takes them (a storm beyond the shutters, a gale round a lighthouse).")
	lines.append("- water: {\"kind\", \"size\" 0-1 (calm to rough), \"from\", \"distance\" 0-1, \"width\" 0-1, \"lag\", \"travel\" 0-1} - %s. travel: how far each breaker runs along the shore as it breaks, heard crossing from one side toward the other (0 every wave in one place; %s when left out). kind:"
		% [String(Soundscape.LAYERS["water"]), str(Soundscape.TRAVEL)])
	for k: Variant in Soundscape.WATERS:
		lines.append("  - %s: %s" % [k, String(Soundscape.WATERS[k])])
	lines.append("- rain: {\"on\", \"strength\" 0-1 (a few drops to a downpour)} - %s. on:" % String(Soundscape.LAYERS["rain"]))
	for k: Variant in Soundscape.RAINS:
		lines.append("  - %s: %s" % [k, String((Soundscape.RAINS[k] as Dictionary)["about"])])
	lines.append("- bells: {\"size\" 0-1 (a handbell to the great bell of a cathedral), \"from\", \"distance\" 0-1, \"every\" [least, most] (seconds from one peal to the next), \"strokes\" [least, most] (how many to a peal), \"gap\" (seconds between two strokes)} - %s." % String(Soundscape.LAYERS["bells"]))
	lines.append("- fire: {\"size\" 0-1 (a few embers to a roaring blaze), \"from\", \"distance\" 0-1, \"width\" 0-1, \"lag\"} - %s: it roars, hisses and crackles, and a gust fans it." % String(Soundscape.LAYERS["fire"]))
	lines.append("- stream: {\"size\" 0-1 (a trickle to a rushing brook), \"from\", \"distance\" 0-1, \"width\" 0-1, \"lag\"} - %s."
		% String(Soundscape.LAYERS["stream"]))
	lines.append("- static: {\"size\" 0-1 (a faint hiss to a loud crackling set), \"from\", \"distance\" 0-1, \"width\" 0-1, \"lag\"} - %s."
		% String(Soundscape.LAYERS["static"]))
	lines.append("- hum: {\"size\" 0-1 (a far murmur of traffic to a city's roar), \"from\", \"distance\" 0-1, \"width\" 0-1, \"lag\"} - %s."
		% String(Soundscape.LAYERS["hum"]))
	for k: String in ["drips", "creaks"]:
		lines.append("- %s: {\"size\" 0-1 (%s), \"often\" 0-1, \"from\", \"distance\" 0-1, \"width\" 0-1} - %s."
			% [k, "one place to many" if k == "drips" else "a small squeak to a long low groan", String(Soundscape.LAYERS[k])])
	for kind: Array in [["drips", Soundscape.DRIPS], ["works", Soundscape.WORKINGS]]:
		lines.append("  - %s of another `kind`: %s" % [kind[0], "; ".join(PackedStringArray((kind[1] as Dictionary).keys().map(
			func(k: String) -> String: return "`%s`, %s" % [k, kind[1][k]])))])
	lines.append("- throng: {\"kind\", \"many\" 2-1000, \"size\" 0-1, \"from\", \"distance\" 0-1, \"width\" 0-1} - %s. kind:"
		% String(Soundscape.LAYERS["throng"]))
	for k: Variant in Soundscape.THRONGS:
		lines.append("  - %s: %s" % [k, String(Soundscape.THRONGS[k])])
	lines.append("- works: {\"size\" 0-1 (a few machines to a hall of them), \"beat\" (seconds, the one they all keep), \"from\", \"distance\" 0-1, \"width\" 0-1} - %s."
		% String(Soundscape.LAYERS["works"]))
	lines.append("- morse: {\"says\" (the words), \"speed\" %d-%d (words a minute), \"pitch\" %d-%d (Hz), \"rest\" (seconds before it is sent again), \"size\" 0-1, \"from\", \"distance\" 0-1} - %s."
		% [int(Soundscape.SENT_SPEED.x), int(Soundscape.SENT_SPEED.y), int(Soundscape.SENT_PITCH.x), int(Soundscape.SENT_PITCH.y),
			String(Soundscape.LAYERS["morse"])])
	lines.append("  WHERE THE WATER AND THE FIRE ARE HEARD: `from` puts each on the side of the picture it is on (the sea on the left of the painting is \"left\", or \"front left\"); \"front\" and \"back\" are the middle. `width` is how wide it spreads across the ears, each ear hearing its own: 0 a point (a small fire, a fountain), 1 the whole view (a shore from end to end) - %s for the sea, %s a fire and %s a stream when left out. `lag` is how many milliseconds later one ear hears it, -%d to %d: above 0 the right ear later, below 0 the left (0 when left out) - the ear that hears first is the side it seems to come from, so a sea on the left lags a little on the right (0.3 to 1 the width of a head; 5 to 15 a fuller, roomier sound). Each of water, fire, stream, static, hum and bells may be a LIST of up to %d, each a layer heard where it is - near surf on the left and a far sea across the back, two fires at either end of a hall - most places need one."
		% [str(Soundscape.PLACED["water"]["width"]), str(Soundscape.PLACED["fire"]["width"]),
			str(Soundscape.PLACED["stream"]["width"]), int(Soundscape.LAG_MOST),
			int(Soundscape.LAG_MOST), Soundscape.LAYERS_MOST])
	lines.append("- insects: {\"kind\", \"strength\" 0-1, \"amount\" 0-1 (a lone one to a field of them), \"pitch\" 0-1 (low to high), \"pace\" 0-1 (slow to quick), \"rests\" 0-1 (0 they sing all the way through, 1 each stops after every song)} - %s. kind:" % String(Soundscape.LAYERS["insects"]))
	for k: Variant in Soundscape.INSECTS:
		lines.append("  - %s: %s" % [k, String(Soundscape.INSECTS[k])])
	lines.append("- ride: {\"level\" 0-1} - %s. Heard only on a table with a `ride`: give it whenever the ride should be heard - a train's rumble and its wheels knocking, a cart's jolting, an airplane's drone (0.6 when left out)." % String(Soundscape.LAYERS["ride"]))
	lines.append("- WHEN A PART IS HEARD: the whole show, unless it says. Any part takes \"starts\" (seconds into the show it comes in; a bell has `first`) and \"lasts\" (seconds it is heard for, 0 the rest of the show).")
	lines.append("- creatures: [{\"name\", \"size\" 0-1, \"breath\" 0-1, \"calls\", \"count\" 1-%d, \"rate\", \"side\" -1..1, \"near\" 0-1, \"awake\" [start, end], \"over\"}, ...] - %s; at most %d. What it sounds like is its numbers: `size` from small, quick and high (0) to large, slow and deep (1); `breath` from clear (0) to breathy (1); `calls`, the sounds it makes, any of:" % [Soundscape.MAX_BODIES, String(Soundscape.LAYERS["creatures"]), Soundscape.MAX_CREATURES])
	for k: Variant in Soundscape.CALLS:
		lines.append("  - %s: %s" % [k, String((Soundscape.CALLS[k] as Dictionary)["about"])])
	lines.append("  count: how many of them there are, each its own voice; rate: about how many calls a minute each makes when lively, fewer when drowsy, in uneven bunches; side: where they are, -1 the reader's far left to 1 the far right; near: 0 far off to 1 close by the table - quieter and duller far off; awake: how lively they are at the start and at the end, 0 fast asleep (snores and purrs) to 1 wide awake (chirps and squeaks), reached over `over` seconds (900 when left out). They are heard only - nothing on the table shows them.")
	lines.append("  from: where a sound is, as a sun's `from` (front, right, back left, ... or degrees). distance: 0 at the table's edge, 1 far off - quieter and duller.")
	lines.append("A sound belongs to the place the room's painting and the light show: the sea where the sea is, rain where the sky is gray, no fire where none burns. Most places have one or two sounds; a quiet room none.")
	return "\n".join(lines)


## What set [param raw], numbered [param seed], sounds like, in words, as it will be heard: what it is, everything that had to
## change, and the wind it follows - the light's, heard in open air where the sound says nothing of it - and the ride.
static func soundscape_told(raw: Dictionary, seed: int) -> Array:
	var notes := PackedStringArray()
	var sound: Dictionary = DataPath.record(raw.get("sound"))
	Soundscape.sanitize(sound, notes)
	var light: Dictionary = DataPath.record(raw.get("light"))
	var made: Dictionary = Soundscape.of_table({"sound": sound, "light": light}, seed)["sound"]
	var out: Array = [Rules.say(Soundscape.WRITTEN + "no_sound") if made.is_empty()
		else Rules.say(Soundscape.WRITTEN + "sound", {"sound": Soundscape.summary(made)})]
	if not sound.has("wind") and not light.is_empty() and not DataPath.record(Lights.sanitize(light).get("wind")).is_empty():
		out.append(Rules.say(Soundscape.WRITTEN + "wind_silent"))
	var rides := not Rides.sanitize(raw.get("ride")).is_empty()
	if rides != sound.has("ride"):
		out.append(Rules.say(Soundscape.WRITTEN + ("ride_unheard" if rides else "ride_silent")))
	for n in notes:
		out.append("  - " + n)
	return out


## ...as its painter is told it: the lens and its `tilt`, how high the eye is, how far off the floor, and where in the picture
## (per cent down) the horizon and the band the camera sees past the table fall.
static func view_told(place: String, seed: int) -> Dictionary:
	var v := RoomPart.seen_from(place, seed)
	var band: Array = v.get("band", [15.0, 25.0])
	return {"lens": int(float(v.get("lens_mm", RoomPart.LENS))), "tilt": roundi(float(v.get("tilt", 0.0))),
		"eye_cm": int(v.get("eye_cm", 110)),
		"floor_m": "%.1f" % float(v.get("floor_m", 3.0)), "horizon": clampi(roundi(TopView.down_picture(v, 0.0) * 100.0), 0, 100),
		"band_from": clampi(roundi(TopView.down_picture(v, float(band[0])) * 100.0), 0, 100),
		"band_to": clampi(roundi(TopView.down_picture(v, float(band[1])) * 100.0), 0, 100)}


## How large a cloth's picture is painted, as its painter is told it ([constant BuiltTop.CLOTH_PICTURE]).
static func picture_told() -> Dictionary:
	return {"width": int(BuiltTop.CLOTH_PICTURE.x), "height": int(BuiltTop.CLOTH_PICTURE.y)}


## The top and layers of set [param raw] as they will be built, in words, its things' colors of [param palette] - and whatever had
## to change on the way.
static func built_top_told(raw: Dictionary, palette: Array) -> Array:
	var notes := PackedStringArray()
	var safe := BuiltTop.sanitize(raw.get("top"), raw.get("layers"), Props.sanitize(raw, palette)["materials"], palette, notes)
	var out: Array = [Rules.say(BuiltTop.WRITTEN + "table", {"table": BuiltTop.summary(safe)})]
	if not raw.has("layers"):
		out.append(Rules.say(BuiltTop.WRITTEN + "no_layers"))
	for n in notes:
		out.append("  - " + n)
	return out


## Whether [param name] is one of the things [param fixed] stands, in any case.
static func carried_props_holds(fixed: Dictionary, name: String) -> bool:
	return CarriedProps.names(fixed).has(name.strip_edges().to_lower())


## The show's own props [param fixed] stands that whoever sets the table places (no `at` written), lower-cased.
static func unplaced(fixed: Dictionary) -> Array:
	var out: Array = []
	for t: Variant in fixed.get("things", []):
		if t is Dictionary and not (t as Dictionary).has("at"):
			out.append(String((t as Dictionary).get("name", "")).strip_edges().to_lower())
	return out
