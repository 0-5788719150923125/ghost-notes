extends RefCounted
class_name TablePreview

## TablePreview - a table described but not yet set, seen: each thing alone in a studio, and the whole table standing on the
## episode's own cloth, photographed from the camera's own place. It is what the set dresser looks through ([SetDresserTools]).
##
## The studio ([PropStudio]) shows a thing as it is built: one thing from four sides (front, its right, above, and as the
## episode's camera looks down at the table), or several side by side, one tile each, each captioned.
##
## The table is the show's own: a [CardsPart] built on the episode's seed and pictures - its camera, its lamp, where the deck
## sits, the spread the cards are laid in (face down: the set dresser knows no card) - with the description being tried standing
## in for the episode's table. Where a thing stands, what is made smaller or left off for want of room, which light leads: the
## answers are the show's own code's. So is the opening ([method opening]): the show's name over the same table, thrown out of
## focus. The format is loaded by its class name when a table is stood, and only where ghost's autoloads run (it reads the
## Director): naming it here would stop the tests that build prompts from compiling, and a command-line process cannot stand a
## table anyway ([method can_set]).
##
## Rendered in this process, off screen: a SubViewport per stage, drawn only while a picture is being taken, then stopped. A
## process with no renderer (headless) takes no pictures ([method can_see]), and the tools work from their reports alone.
##
## The table is built off the main thread ([method _stand]): a fresh stage and format are built on a worker thread outside the
## scene tree and swapped in once built; nothing the main thread touches is shared with the build while it runs (rebuilding the
## stage in the tree would free its old nodes on the main thread under the worker). Its report and picture match a main-thread
## build's, pixel for pixel.
##
## So is what is in things ([method _bake]): the work's physics is baked on a worker too, and a table stood again with other acts
## takes up what the last one baked, as far as their plans agree ([method WorkPhysics.carry]).

## The size of every picture handed back.
const SHEET := Vector2i(1280, 720)
## How far off what is built the four views of it stand (meters): near enough to see each piece.
const MODEL_NEAR := 0.5
## Frames drawn before a picture of the table is read back: its reflections settle in a few.
const TABLE_FRAMES := 6
## The moment of a reading the air is shown at: some way in, its fog rolled and its motes about.
const AIR_AT := 40.0
## The moment the opening is shown at: the show's name up, the deck not yet shuffled.
const OPENING_AT := 2.0
## The episode's format, by its key: made from its definition when it is needed ([method Format.make]: its parts loaded by path,
## never compiled in - the table needs ghost's autoloads, and so would anything naming it; see the class note).
const MEDIUM := "table"
## The table the format standing now was stood with, as written ([method _stand]): "" while none stands with acts.
var _stood := ""
## What the last [method work_checks] spent standing the table, baking and checking (ms) - a probe's.
var timing := {}
## The pictures of the episode the table is built on - copied beside the description being tried, never its card faces (the set
## dresser knows no card) - and the other files the table reads from its folder that an earlier step made: the designs painted on
## it (`skin.json`, [WorkPaint]), and the face painted first that they were copied from, with where it lies (`face_ref.png`,
## `face.json`). The face is never laid itself; it says where each operation's paint is still wanted ([PaintLayers],
## WorkPaint._from_picture). Left out, a preview's acts would be laid as the shapes say and the show's would not.
const PICTURES := ["surface.png", "height.png", "height.json", "backdrop.png", "backdrop.json", "back.png", "skin.json",
	"face_ref.png", "face.json"]
## The studio's four sides of one thing: a direction from its middle toward the camera, and a caption.
const SIDES := [["front", Vector3(0.0, 0.14, 1.0)], ["its right side", Vector3(1.0, 0.14, 0.0)],
	["from above (its front at the bottom)", Vector3(0.0, 1.0, 0.0)], ["as the camera sees it", Vector3.ZERO]]


## What the table format reads its episode from - the captions it is bound to, in a reading.
class Doc:
	extends RefCounted
	var document := {}


var episode: TableEpisode
var plan: Dictionary
## The show's name and byline, set over the table at the opening ([method opening]).
var show_name := ""
var byline := ""
var _dir := ""                   # the description being tried, beside copies of the episode's pictures
var _pitch := 38.0                # the episode's camera, looking down (degrees)

var _studio: PropStudio = null   # each thing alone ([method things], [method thing])

var _table: SubViewport = null
var _format: CardsPart = null             # the table's part (a CardsPart, made from its definition by key)
var _doc: Doc
var _releases := 0               # how many times it was given back ([method release]): a table built across one is dropped
var _reworking := -1             # the worker binding the table standing to other acts ([method _stand]), -1 when none
var _halted := false             # a bake under way given up ([method halt])


## [param dir]: the folder the preview keeps its copies in (inside the job's own). [param name] and
## [param line]: the show's name and byline.
func _init(ep: TableEpisode, episode_plan: Dictionary, dir: String, name := "", line := "") -> void:
	episode = ep
	plan = episode_plan
	_dir = dir
	show_name = name
	byline = line
	_pitch = float(CardsLook.layout_of(ep.seed, CardsLook.game_of(episode_plan))["pitch"])


## Whether this process can take a picture at all.
static func can_see() -> bool:
	return DisplayServer.get_name() != "headless"


## Whether it can stand the episode's table: a picture, and ghost's autoloads for the format.
static func can_set() -> bool:
	return can_see() and _tree().root.has_node("Director")


## Give back everything this preview built - and, when a table is being built, the stage it is built on
## once it is done ([method _stand]).
func release() -> void:
	_releases += 1
	# ...a table being bound to other acts on a worker is waited for, never freed under it
	if _reworking >= 0:
		WorkerThreadPool.wait_for_task_completion(_reworking)
		_reworking = -1
	if _studio != null:
		_studio.release()
	if _table != null and is_instance_valid(_table):
		_table.queue_free()
	_studio = null
	_table = null
	_format = null


## A bake under way given up ([method _bake]): the tools closed while it ran. The call it was for answers with an
## error, and nothing is baked after.
func halt() -> void:
	_halted = true
	if _format != null and is_instance_valid(_format) and _format._work != null and _format._tw.physics != null:
		_format._tw.physics.halt()


# --- the studio -------------------------------------------------------------------------------------

## The things in [param spec] (a sanitized table: `things`, `materials`) named in [param names] - or
## all of them - side by side, a tile each, from the camera's angle, each captioned with its number
## ([param numbers]: name -> number, the caller's; else its place here), name and size. null when no
## picture can be taken.
func things(spec: Dictionary, names: Array = [], numbers: Dictionary = {}) -> Image:
	if not can_see():
		return null
	var list: Array = []
	for t: Variant in spec.get("things", []):
		if names.is_empty() or names.has(String((t as Dictionary).get("name", ""))):
			list.append(t)
	if list.is_empty():
		return null
	_studio_up()
	var cols := clampi(ceili(sqrt(float(list.size()) * 1.6)), 1, list.size())
	var rows := ceili(float(list.size()) / float(cols))
	var tile := Vector2i(SHEET.x / cols, SHEET.y / rows)
	var sheet := Image.create(SHEET.x, SHEET.y, false, Image.FORMAT_RGB8)
	sheet.fill(Color(0.06, 0.06, 0.07))
	for i in list.size():
		var t: Dictionary = list[i]
		var box := _studio.hold(t, spec.get("materials", {}), hash([episode.seed, i, "preview"]))
		var cap := "%d. %s\n%s" \
			% [int(numbers.get(String(t.get("name", "")), i + 1)), String(t.get("name", "")), PropStudio.size_text(box)]
		var img := await _studio.shot(box, _camera_side(), tile - Vector2i(2, 2), cap)
		if img != null:
			sheet.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()),
				Vector2i((i % cols) * tile.x + 1, (i / cols) * tile.y + 1))
	_studio.clear()
	return sheet


## One thing from four sides ([constant SIDES]), in a sheet of four. null when no picture can be taken.
func thing(spec: Dictionary, name: String) -> Image:
	if not can_see():
		return null
	var t := {}
	for x: Variant in spec.get("things", []):
		if String((x as Dictionary).get("name", "")) == name:
			t = x
			break
	if t.is_empty():
		return null
	_studio_up()
	var box := _studio.hold(t, spec.get("materials", {}), hash([episode.seed, 0, "preview"]))
	var tile := Vector2i(SHEET.x / 2, SHEET.y / 2)
	var sheet := Image.create(SHEET.x, SHEET.y, false, Image.FORMAT_RGB8)
	sheet.fill(Color(0.06, 0.06, 0.07))
	for i in SIDES.size():
		var side: Vector3 = SIDES[i][1]
		if side == Vector3.ZERO:
			side = _camera_side()
		var cap := "%s\n%s - %s" % [String(t.get("name", "")), PropStudio.size_text(box), String(SIDES[i][0])] if i == 0 \
			else String(SIDES[i][0])
		var img := await _studio.shot(box, side, tile - Vector2i(2, 2), cap)
		if img != null:
			sheet.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i((i % 2) * tile.x + 1, (i / 2) * tile.y + 1))
	_studio.clear()
	return sheet


## From the episode's camera: looking down across the table at its pitch.
func _camera_side() -> Vector3:
	var p := deg_to_rad(_pitch)
	return Vector3(0.0, sin(p), cos(p))


func _studio_up() -> void:
	if _studio == null:
		_studio = PropStudio.new()
	_studio.ensure()


# --- the table --------------------------------------------------------------------------------------

## The whole table: [param raw] (the description as written) standing on the episode's table, the
## cards laid face down in their spread and the deck beside it, its air (fog, motes) as it is some way
## into a reading, from the camera's place.
## `{image, stood: [{name, place, at, k, tall}], left_off: [names], key, held_down: [names], cards,
## deck}` - `at` in centimeters from the cloth's middle (x to the reader's right, z toward them), `k`
## how far it was made smaller (1 = not at all), `tall` its share of the picture's height. `error`
## when the table cannot be stood here. With [param numbers] (name -> number), each thing carries its
## number in the picture, as the blueprint numbers it ([Tags]).
func table(raw: Dictionary, numbers: Dictionary = {}) -> Dictionary:
	var err: String = await _stand(raw)
	if not err.is_empty():
		return {"error": err}
	# The table as it mostly is: its light with the sun out and no bird crossing ([method Lights.Rig.quiet_near])
	_pose_spread()
	_air_at(AIR_AT)
	_format._tick_ride(AIR_AT)
	var out := _placed(CardsLook.sanitize_table(raw,
		CardsLook.sanitize_look(plan.get("look", {}) if plan.get("look") is Dictionary else {})))
	var tags: Tags = null
	if not numbers.is_empty():
		tags = Tags.new()
		var cam: Transform3D = _format._plan.cam_base
		var fov: float = (_format._cam as Camera3D).fov
		for th: Variant in _format._things_part.on_table:
			var box: AABB = (th as Dictionary)["box"]
			var top: Variant = Cameras.project(cam, fov, Vector3(box.get_center().x, box.end.y, box.get_center().z))
			var n: Variant = numbers.get(String((th as Dictionary)["name"]))
			if top != null and n != null:
				tags.marks.append({"at": (top as Vector2) * Vector2(SHEET) - Vector2(0.0, 14.0), "text": str(n)})
		_table.add_child(tags)
	out["image"] = await PropStudio.render(_table, TABLE_FRAMES)
	if tags != null and is_instance_valid(tags):
		tags.queue_free()
	return out


## The numbers over a table's things ([method table]): each a small tag just over the thing's top.
class Tags:
	extends Node2D
	var marks: Array = []

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		for m: Variant in marks:
			var at: Vector2 = (m as Dictionary)["at"]
			var text := String((m as Dictionary)["text"])
			var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
			var r := Rect2(at - Vector2(w * 0.5 + 5.0, 10.0), Vector2(w + 10.0, 19.0))
			draw_rect(r, Color(0.98, 0.98, 0.96, 0.85))
			draw_rect(r, Color(0.08, 0.08, 0.08), false, 1.5)
			draw_string(font, Vector2(at.x - w * 0.5, at.y + 5.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15,
				Color(0.08, 0.08, 0.08))


## One effect in motion: the effect named [param name] in [param raw]'s `effects`, on the episode's
## table, photographed four times - a burst a moment after the thing it marks happens (a card leaping
## from the deck, one held up and twirled, one laid down...: [constant CardsLook.MOMENTS], staged
## here as the table stages them), fog or motes a few seconds apart, so their roll and their wander
## show. A sheet of four, `{image, frames: [seconds after]}`; `error` when it cannot be shown.
func watch(raw: Dictionary, name: String) -> Dictionary:
	var err: String = await _stand(raw)
	if not err.is_empty():
		return {"error": err}
	var air := _format._air
	var fx := {}
	for e: Variant in (CardsLook.sanitize_table(raw,
		CardsLook.sanitize_look(plan.get("look", {}) if plan.get("look") is Dictionary else {}))["effects"] as Array):
		if String((e as Dictionary).get("name", "")) == name:
			fx = e
	if fx.is_empty() or (air == null and String(fx["kind"]) in ["burst", "drift"]):
		return {"error": "no effect called \"%s\" can be built" % name}
	var burst := String(fx["kind"]) == "burst"
	var on := String(fx.get("on", ""))
	var steps: Array = [0.08, 0.3, 0.6, 1.0] if burst else [0.0, 3.0, 6.0, 9.0]
	if String(fx["kind"]) == "drift":
		# What drifts, through the strongest gust of the next two minutes: falling as it comes, lifted, carried
		var g := _strongest_gust(_format._wind, AIR_AT, AIR_AT + 120.0)
		steps = [0.0, 0.8, 1.6, 2.4] if g.x < 0.0 else [g.x - 1.0 - AIR_AT, g.z - AIR_AT, g.z + 1.0 - AIR_AT, g.x + g.y - AIR_AT]
	var moment := _staged(on) if burst else {}
	if burst:
		air.plan({on: moment["moments"]})
	var sheet := Image.create(SHEET.x, SHEET.y, false, Image.FORMAT_RGB8)
	sheet.fill(Color(0.06, 0.06, 0.07))
	for i in steps.size():
		var t := AIR_AT + float(steps[i])
		_pose_moment(on, moment, t)
		_air_at(t)
		var img: Image = await PropStudio.render(_table, TABLE_FRAMES)
		if img == null:
			return {"error": "no picture could be taken"}
		img.resize(SHEET.x / 2 - 2, SHEET.y / 2 - 2, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()),
			Vector2i((i % 2) * (SHEET.x / 2) + 1, (i / 2) * (SHEET.y / 2) + 1))
	return {"image": sheet, "frames": steps, "burst": burst}


## A moving part of the light ([Lights]) photographed four times on the episode's table: "clouds" as one
## passes over the sun - the sun out, the cloud coming over it, under it, the sun back; "birds" as a
## shadow crosses the table; something the sun falls through as it stirs; a lamp as it flickers, fails,
## cuts, passes or flashes. `{image, frames: [seconds], what}`; `error` when it cannot be shown.
func watch_light(raw: Dictionary, name: String) -> Dictionary:
	var err: String = await _stand(raw)
	if not err.is_empty():
		return {"error": err}
	var m := _format
	var rig := m._light_part._rig
	if rig == null:
		return {"error": "the table has no light of its own"}
	var plan := _light_moment(rig, name)
	if plan.has("error"):
		return plan
	var steps: Array = plan["times"]
	var sheet := Image.create(SHEET.x, SHEET.y, false, Image.FORMAT_RGB8)
	sheet.fill(Color(0.06, 0.06, 0.07))
	for i in steps.size():
		var t := float(steps[i])
		_pose_spread(t)
		m._tick_ride(t)
		m._light_part.tick_props(t)
		_air_at(t)
		var img: Image = await PropStudio.render(_table, TABLE_FRAMES)
		if img == null:
			return {"error": "no picture could be taken"}
		img.resize(SHEET.x / 2 - 2, SHEET.y / 2 - 2, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()),
			Vector2i((i % 2) * (SHEET.x / 2) + 1, (i / 2) * (SHEET.y / 2) + 1))
	return {"image": sheet, "frames": steps, "what": plan["what"]}


## The strongest gust of [param wind] ([method Winds.plan]) between [param t0] and [param t1]: its start, how
## long it blows and its peak's time - x below 0 when none blows.
static func _strongest_gust(wind: Dictionary, t0: float, t1: float) -> Vector3:
	if wind.is_empty():
		return Vector3(-1.0, 0.0, 0.0)
	var starts: PackedFloat32Array = wind["starts"]
	var peaks: PackedFloat32Array = wind["peaks"]
	var best := -1
	for i in range(starts.bsearch(t0), starts.bsearch(t1)):
		if best < 0 or peaks[i] > peaks[best]:
			best = i
	return Winds.gust_span(wind, best) if best >= 0 else Vector3(-1.0, 0.0, 0.0)


## When to photograph [param name] of [param rig]'s light: `{times: [four seconds], what}`, or `{error}`.
func _light_moment(rig: Lights.Rig, name: String) -> Dictionary:
	var low := name.to_lower()
	if low == "wind":
		var g := _strongest_gust(rig.wind, AIR_AT, AIR_AT + 300.0)
		if g.x < 0.0:
			return {"error": "the light has no wind, or it never gusts"}
		return {"times": [maxf(g.x - 0.5, 0.0), g.x + (g.z - g.x) * 0.5, g.z, g.z + (g.x + g.y - g.z) * 0.6],
			"what": "The strongest gust of the first five minutes, %.0f s in: before it, rising, at its height, dying away."
				% g.x}
	if low == "clouds":
		var field: Dictionary = rig.field
		if field.is_empty():
			return {"error": "the sky has no clouds"}
		if float(field["thr"]) < -0.5:
			return {"times": [AIR_AT, AIR_AT + 4.0, AIR_AT + 8.0, AIR_AT + 12.0],
				"what": "The sky is covered: the sun is behind cloud all the while, four seconds apart."}
		# the first cloud over the sun from a clear sky: the last clear moment, half way in, deepest, back out
		var t := 0.0
		var clear_at := -1.0
		while t < 1200.0:
			var c := Lights.cloud_at(field, t)
			if c < 0.02:
				clear_at = t
			elif c > 0.98 and clear_at >= 0.0:
				var into := t
				var out := into
				while out < into + 300.0 and Lights.cloud_at(field, out) > 0.02:
					out += 0.25
				var mid := (clear_at + into) * 0.5
				return {"times": [maxf(clear_at - 1.0, 0.0), mid, minf(into + 3.0, (into + out) * 0.5), out + 1.0],
					"what": "A cloud passing over the sun, %.0f s in: the sun out, the cloud coming over it, under it, the sun back (it is in cloud for %.0f s)." % [into, out - mid]}
			t += 0.25
		return {"error": "no cloud crosses the sun in the first twenty minutes - give the clouds more cover"}
	if low == "birds":
		var flights: Array = rig.flights
		for c: Variant in flights:
			var tc := float((c as Dictionary)["t"])
			var over: Array = []
			var tt := tc - 2.0
			var until := tc + (float((c as Dictionary)["dur"]) + 2.0 if String((c as Dictionary)["path"]) == "circle" else 2.0)
			var middle: Vector3 = rig.stage.get("middle", Vector3.ZERO)
			while tt < until:
				for b: Variant in Lights.birds_at(flights, rig.bird_look, tt):
					var at: Vector2 = (b as Dictionary)["at"]
					# over the table where the sun reaches it: a shadow inside a shade is not seen
					if absf(at.x) < 0.55 and at.y > -0.55 and at.y < 0.35 \
							and Lights.sunlit(rig.geom, rig.sun_vec, middle + Vector3(at.x, 0.0, at.y), tt):
						over.append(tt)
						break
				tt += 0.01
			if over.size() >= 4:
				var a := float(over[0])
				var z := float(over[over.size() - 1])
				return {"times": [a, lerpf(a, z, 0.33), lerpf(a, z, 0.66), z],
					"what": "A bird's shadow crossing the table, %.1f s in - over it for %.2f s." % [a, z - a]}
		return {"error": "no bird's shadow crosses the table in the reading"}
	for g: Variant in rig.screens:
		var sc: Dictionary = ((g as Dictionary)["g"] as Dictionary)["screen"]
		if String(sc["name"]) == name:
			if not bool((g as Dictionary)["moves"]):
				return {"error": "\"%s\" does not move: set shows it" % name}
			return {"times": [AIR_AT, AIR_AT + 1.5, AIR_AT + 3.0, AIR_AT + 4.5],
				"what": "\"%s\" stirring, a second and a half apart." % name}
	for c: Variant in rig.casters:
		var cs: Dictionary = (c as Dictionary)["spec"]
		if String(cs["name"]) != name:
			continue
		match String((c as Dictionary)["kind"]):
			"swing":
				return {"times": [AIR_AT, AIR_AT + 0.6, AIR_AT + 1.2, AIR_AT + 1.8],
					"what": "\"%s\" swinging, six tenths of a second apart." % name}
			"spin":
				return {"times": [AIR_AT, AIR_AT + 0.12, AIR_AT + 0.24, AIR_AT + 0.36],
					"what": "\"%s\" turning, an eighth of a second apart." % name}
			"flutter":
				return {"times": [AIR_AT, AIR_AT + 0.25, AIR_AT + 0.5, AIR_AT + 0.75],
					"what": "\"%s\" rippling, a quarter of a second apart." % name}
		return {"error": "\"%s\" does not move: set shows its shadow" % name}
	for l: Variant in rig.lamps:
		var spec: Dictionary = (l as Dictionary)["spec"]
		if String(spec["name"]) != name:
			continue
		var fk: Dictionary = (l as Dictionary)["fk"]
		var style := String((Lights.LAMPS[String(spec["look"])] as Dictionary)["flicker"])
		if fk.has("spells"):
			# A failing light through its first bad spell: before it, at its deepest sag, later in it, and after
			for k in (fk["spells"] as PackedFloat32Array).size():
				var s0 := float((fk["spells"] as PackedFloat32Array)[k])
				if s0 < AIR_AT:
					continue
				var length := float((fk["spell_lens"] as PackedFloat32Array)[k])
				var deep := s0
				var least := INF
				var t := s0
				while t < s0 + length:
					var b := float(Lights.flicker(String(spec["look"]), fk, t)["bright"])
					if b < least:
						least = b
						deep = t
					t += 1.0 / 60.0
				return {"times": [s0 - 0.5, deep, s0 + length * 0.75, s0 + length + 1.5],
					"what": "\"%s\" failing at %.1f s: before, at its deepest sag, later in the spell, and after." % [name, s0]}
		match style:
			"pass":
				for e in (fk["events"] as PackedFloat32Array):
					if e >= 1.0:
						return {"times": [e - 0.5, e + 0.64, e + 1.6, e + 2.56],
							"what": "\"%s\" at %.1f s: before, and as it passes." % [name, e]}
				return {"error": "\"%s\" never comes in the reading" % name}
			"lightning":
				var m := Lights.flash_moments(fk, 1.0)
				if m.is_empty():
					return {"error": "\"%s\" never comes in the reading" % name}
				return {"times": [float(m[0]) - 0.5, m[1], m[2], float(m[2]) + 0.5],
					"what": "\"%s\" at %.1f s: before, at its brightest flickers, and after." % [name, float(m[0])]}
			"beam":
				var every := float(fk["every"])
				var t0 := (floorf(AIR_AT / every + float(fk["seed"])) + 0.5 - float(fk["seed"])) * every
				if t0 < AIR_AT:
					t0 += every
				return {"times": [t0 - 0.3, t0 - 0.1, t0 + 0.1, t0 + 0.3], "what": "\"%s\" sweeping across the table." % name}
			"steady":
				return {"error": "\"%s\" is steady: set shows it" % name}
			"screen":
				return {"times": [AIR_AT, AIR_AT + 2.5, AIR_AT + 5.0, AIR_AT + 7.5],
					"what": "\"%s\" through its cuts, two and a half seconds apart." % name}
			_:
				return {"times": [AIR_AT, AIR_AT + 0.3, AIR_AT + 0.6, AIR_AT + 0.9],
					"what": "\"%s\" flickering, a third of a second apart." % name}
	return {"error": "nothing called \"%s\" moves in the light" % name}


## The table from straight above - its top, its edge and its layers as they are laid, the things on it
## and the cards in their spread, the reader at the bottom - with the stretch the camera sees outlined:
## a plan, for laying a runner square or a cloth as a diamond. Lit as the show lights it. `{image}`;
## `error` when the table cannot be stood here.
func overhead(raw: Dictionary) -> Dictionary:
	var err: String = await _stand(raw)
	if not err.is_empty():
		return {"error": err}
	_pose_spread()
	var m := _format
	var bounds: AABB = (m._furniture as Dictionary).get("bounds", AABB(Vector3(-0.95, 0.0, -0.4), Vector3(1.9, 0.05, 0.85)))
	var mid := bounds.get_center()
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	var aspect := float(SHEET.x) / float(SHEET.y)
	cam.size = maxf(bounds.size.z, bounds.size.x / aspect) * 1.08
	cam.near = 0.05
	cam.far = 6.0
	cam.environment = (m._cam as Camera3D).environment
	(m._root3 as Node3D).add_child(cam)
	cam.transform = Transform3D(Basis.looking_at(Vector3.DOWN, Vector3(0.0, 0.0, -1.0)), Vector3(mid.x, 2.0, mid.z))
	var seen := _frame_on_table(m)
	seen.position.y = 0.002
	(m._root3 as Node3D).add_child(seen)
	cam.make_current()
	var img: Image = await PropStudio.render(_table, TABLE_FRAMES)
	(m._cam as Camera3D).make_current()
	cam.queue_free()
	seen.queue_free()
	if img == null:
		return {"error": "no picture could be taken"}
	return {"image": img}


## The blueprint ([TableBlueprint]): [param raw] stood on the episode's own table and drawn from above as
## a plan, each thing numbered by [param numbers] (name -> number). `{image, placed}` - `placed` as
## [method table] says where each thing stood - or `error` when the table cannot be stood here.
func blueprint(raw: Dictionary, numbers: Dictionary) -> Dictionary:
	var err: String = await _stand(raw)
	if not err.is_empty():
		return {"error": err}
	var data: Dictionary = _format._things_part.blueprint()
	data["numbers"] = numbers
	# The work's spot, where the show has work: where each thing is brought to be worked, clear of what stands - so what
	# is worked where it stands can be set beside it ([method CardsPlan.work_spot])
	if not TablePrompts.work_lines(plan).is_empty():
		var feet: Array = []
		for th: Variant in data["things"]:
			if (th as Dictionary).get("rect") is Rect2 and ((th as Dictionary)["rect"] as Rect2).has_area():
				feet.append((th as Dictionary)["rect"])
		var spot: Vector3 = _format._plan.work_spot(_format._top_o, feet)
		data["work"] = Vector2(spot.x, spot.z)
	var placed := _placed(CardsLook.sanitize_table(raw,
		CardsLook.sanitize_look(plan.get("look", {}) if plan.get("look") is Dictionary else {})))
	var vp := SubViewport.new()
	vp.size = TableBlueprint.SHEET
	vp.transparent_bg = false
	vp.msaa_2d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var paper := TableBlueprint.new()
	paper.data = data
	vp.add_child(paper)
	_tree().root.add_child(vp)
	var img: Image = await PropStudio.render(vp, 2)
	if is_instance_valid(vp):
		vp.queue_free()
	if img == null:
		return {"error": "no picture could be taken"}
	return {"image": img, "placed": placed, "work": data.get("work")}


## The stretch of the table the episode's camera sees, as a thin line laid on it.
func _frame_on_table(m: Variant) -> MeshInstance3D:
	var pts := TableBlueprint.seen(m._plan.cam_base, (m._cam as Camera3D).fov)
	pts.append(pts[0])
	var im := ImmediateMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.85, 0.2)
	im.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, mat)
	for q in pts:
		im.surface_add_vertex(Vector3(q.x, 0.0, q.y))
	im.surface_end()
	var mi := MeshInstance3D.new()
	mi.mesh = im
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## The opening - the video's first seconds, and its thumbnail - over this table: the deck squared in
## the middle, the flames lit, the whole frame thrown out of focus as the intro throws it, and the
## show's name over it in the color [param raw]'s `title` names. `{image, contrast}`: `contrast` is
## the WCAG contrast between that color and the table behind the name - the worst of the left,
## middle and right of its lines - read off the same frame without the name. `error` when the table
## cannot be stood here.
func opening(raw: Dictionary) -> Dictionary:
	var err: String = await _stand(raw)
	if not err.is_empty():
		return {"error": err}
	var m := _format
	m._pose(OPENING_AT)
	m._tick_camera(0.0)
	m._light_part.tick_props(OPENING_AT)
	m._light_part.tick(_quiet(OPENING_AT))
	_air_at(OPENING_AT)
	(m._env as Environment).adjustment_brightness = 1.0
	_lens(0.0)
	var title := (m.format.part_by("opening") as OpeningPart).title()
	title.alpha = 0.0
	title.queue_redraw()
	var bare: Image = await PropStudio.render(_table, TABLE_FRAMES)
	if bare == null or not is_instance_valid(title):
		return {"error": "no picture could be taken"}
	title.alpha = 1.0
	title.queue_redraw()
	var img: Image = await PropStudio.render(_table, TABLE_FRAMES)
	if not is_instance_valid(title):
		return {"error": "no picture could be taken"}
	title.alpha = 0.0
	title.queue_redraw()
	_lens(1.0)
	if img == null or bare == null:
		return {"error": "no picture could be taken"}
	var lay := TitleCard.layout(title.face, title.italic, String(title.channel), String(title.byline), Vector2(SHEET))
	return {"image": img, "contrast": title_contrast(bare, title.ink, lay, title.face)}


## How far [param ink] stands out from [param frame] behind the name's lines in [param lay] (set in
## [param face]): the WCAG contrast against the mean color of the left, middle and right third of
## each line's capitals - the lowest of them.
static func title_contrast(frame: Image, ink: Color, lay: Dictionary, face: Font) -> float:
	var worst := INF
	for l: Variant in lay.get("lines", []):
		var d: Dictionary = l
		if bool(d["italic"]):
			continue
		var size := int(d["size"])
		var w := face.get_string_size(String(d["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var top := float(d["y"]) - size * TitleCard.CAP
		for third in 3:
			var x0 := (frame.get_width() - w) * 0.5 + w * third / 3.0
			var r := Rect2i(Vector2i(roundi(x0), roundi(top)), Vector2i(roundi(w / 3.0), roundi(size * TitleCard.CAP)))
			r = r.intersection(Rect2i(Vector2i.ZERO, frame.get_size()))
			if r.size.x <= 0 or r.size.y <= 0:
				continue
			worst = minf(worst, Colors.contrast(ink, _mean(frame, r)))
	return worst if worst < INF else 0.0


## The mean color of [param img] over [param r], read every few pixels.
static func _mean(img: Image, r: Rect2i) -> Color:
	var sum := Color(0, 0, 0, 0)
	var n := 0
	for y in range(r.position.y, r.end.y, 3):
		for x in range(r.position.x, r.end.x, 3):
			sum += img.get_pixel(x, y)
			n += 1
	return Color(sum.r / n, sum.g / n, sum.b / n) if n > 0 else Color.BLACK


## The episode's table built over [param raw] on a stage of its own, built on a worker thread and swapped
## in for the last one (see the class note): "" when it stands. Awaited. [param acts]: the work done on it
## (`acts.json` as written, [CardsWork]) - none for a table only set.
func _stand(raw: Dictionary, acts: Variant = null) -> String:
	if not can_set():
		return "this process cannot stand the table (%s)" % ("no renderer" if not can_see() else "no ghost session")
	_sync_pictures()
	var spec := JSON.stringify(raw, "\t")
		# the table already standing, other acts: bound to them again, nothing built again - its bake kept as far as the acts
		# agree ([method CardsPart.rework]; next/table_work.md)
	if acts != null and spec == _stood and _format != null and is_instance_valid(_format) and _format._work != null \
			and _format._tw.physics != null:
		var e := Files.write_text(_dir.path_join("acts.json"), JSON.stringify(acts, "\t"))
		if not e.is_empty():
			return e
				# on a worker, out of the tree as a table built aside is ([method CardsPart._build_away]): the acts' paint holds
				# alone are seconds of work
		var table := _table
		var parent := table.get_parent()
		var at := table.get_index()
		var m := _format
		m._away = true
		parent.remove_child(table)
		var releases := _releases
		_reworking = WorkerThreadPool.add_task(func() -> void: m.rework(acts), false, "the puppeteer's acts")
		while not WorkerThreadPool.is_task_completed(_reworking):
			await _tree().process_frame
			if _reworking < 0:
				break
		if _reworking >= 0:
			WorkerThreadPool.wait_for_task_completion(_reworking)
			_reworking = -1
		m._away = false
		# (given back meanwhile, the table went with it - [method release])
		if _releases != releases or not is_instance_valid(table):
			return "the table's stage was given back while its acts were bound"
		if is_instance_valid(parent):
			parent.add_child(table)
			parent.move_child(table, mini(at, parent.get_child_count() - 1))
		return ""
	var err := Files.write_text(_dir.path_join("table.json"), spec)
	if not err.is_empty():
		return err
	if acts != null:
		err = Files.write_text(_dir.path_join("acts.json"), JSON.stringify(acts, "\t"))
		if not err.is_empty():
			return err
	elif FileAccess.file_exists(_dir.path_join("acts.json")):
		DirAccess.remove_absolute(_dir.path_join("acts.json"))
	var cards: Array = []
	for i in episode.card_count():
		cards.append({"key": "card %d" % (i + 1), "name": "", "numeral": "", "reversed": false, "jumper": false,
			"position": {}, "booklet": {}, "art": ""})
	var images := {}
	for k: Variant in ["back", "surface", "backdrop"]:
		if FileAccess.file_exists(_dir.path_join(k + ".png")):
			images[k] = _dir.path_join(k + ".png")
	var doc := Doc.new()
	# the show's name stands over the table only at the opening: its alpha is 0 for every other picture
	doc.document = {"source": "", "title": show_name, "byline": byline, "table": {"show": episode.show, "seed": episode.seed,
		"dir": _dir, "plan": plan, "images": images, "cards": cards}}
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.size = SHEET
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var made := Format.make(MEDIUM)
	var m := made.part_by("cards") as CardsPart if made != null else null
	if m == null:
		vp.free()
		return "the table format could not be loaded"
		# the pictures already decoded are handed on: decoding the cloth and the room again is seconds of work
	if _format != null and is_instance_valid(_format):
		m._textures = (_format._textures as Dictionary).duplicate()
		m._mtimes = (_format._mtimes as Dictionary).duplicate()
	m.aside = true
	# ...photographed in the frame it is dressed for, whatever frame the show is in (a portrait one: next/cards.md)
	m.previewed = true
	# its acts are still being written: nothing out of the shot is hidden ([method CardsPart.hide_idle])
	m.hides_idle = false
	# What the last table baked goes on to this one ([method WorkPhysics.carry]): stood over the same table, it bakes
	# only from where the two plans part - with acts only (a table only set has no plan to carry)
	var carried: Variant = null
	if acts != null and _format != null and is_instance_valid(_format) and _format._work != null and _format._tw.physics \
		!= null:
		carried = _format._tw.physics.carry()
	var build := func() -> void:
		made.mount(vp)
		made.bind_captions(doc)
		m._key = ""
		m._ensure_doc()
	var releases := _releases
	var task := WorkerThreadPool.add_task(build, false, "the set dresser's table")
	while not WorkerThreadPool.is_task_completed(task):
		await _tree().process_frame
	WorkerThreadPool.wait_for_task_completion(task)
	if _releases != releases:
		vp.free()
		return "the table's stage was given back while it was built"
	if carried != null and m._work != null and m._tw.physics != null:
		m._tw.physics.adopt(carried)
	_tree().root.add_child(vp)
	if _table != null and is_instance_valid(_table):
		_table.queue_free()
	_table = vp
	_format = m
	_doc = doc
	# ...and what is round it: its fog and motes, the Environment's from the table's own elements ([EnvironmentPart])
	var env := m.format.part_by("environment") as EnvironmentPart
	if env != null:
		env.dress(null)
	# ...the table it stands, so the next acts on it need not stand it again - a table only set keeps none
	_stood = spec if acts != null else ""
	return ""


## The table's air at show time [param t]: its own staging (bursts, what the wind carries) and what is round it (its fog and
## motes, [EnvironmentPart]).
func _air_at(t: float) -> void:
	_format._tick_air(t)
	var env := _format.format.part_by("environment") as EnvironmentPart
	if env != null and env.rig() != null:
		env.rig().tick(t, {})


## A moment staged for a burst `on` [param on], at [constant AIR_AT], the way the table stages it: where
## its emitter is through it (`moments`, as [method CardsPart._air_moments] gives them) and how the
## card in it moves (`card`: `[[t, Transform3D], ...]`, empty for none).
func _staged(on: String) -> Dictionary:
	var m := _format
	var consts := (m.get_script() as Script).get_script_constant_map()
	var t0 := AIR_AT
	var card: Array = []
	var moments: Array = []
	match on:
		"shuffle":
			m._cur_base = m._plan.mid
			moments.append({"t": t0, "dur": 0.5, "from": "point",
				"path": [[t0, Transform3D(Basis.IDENTITY, (m._plan.mid as Vector3) + Vector3(0.0, 0.03, 0.0))]]})
		"jumper":
			# a card springing off the deck in the middle and flying to land, as a jumper does
			m._cur_base = m._plan.mid
			var fly: Vector2 = consts.get("JUMP_FLY", Vector2(1.15, 2.25))
			var path: Array = []
			for i in 9:
				var u := lerpf(fly.x, fly.y, float(i) / 8.0)
				path.append([t0 + (u - fly.x), m._card_poses._jump_xf(0, u, Transform3D.IDENTITY)])
			card = path
			moments.append({"t": t0, "dur": fly.y - fly.x, "from": "card", "path": path})
		"reveal":
			var xf: Transform3D = m._card_poses._present_xf(0, t0)
			card = [[t0, xf]]
			moments.append({"t": t0, "dur": 0.3, "from": "card", "path": card})
		"pirouette":
			# a card held up and twirled round three times, winding down as a hand's flourish does
			var held: Transform3D = m._card_poses._present_xf(0, t0)
			var up: Vector3 = (m._plan.cam_base as Transform3D).basis.y
			var path: Array = []
			for i in 17:
				var u := float(i) / 16.0
				var turn := PI + 5.0 * PI * (1.0 - pow(1.0 - u, 2.2))
				path.append([t0 + u * 1.8, Transform3D(Basis(up, turn) * held.basis, held.origin)])
			card = path
			moments.append({"t": t0, "dur": 1.8, "from": "card", "path": path})
		"lay":
			card = [[t0, m._slot_xf(0)]]
			moments.append({"t": t0, "dur": 0.2, "from": "card", "path": card})
		"close":
			for k in (m._cards as Array).size():
				moments.append({"t": t0, "dur": 0.8, "from": "card", "path": [[t0, m._slot_xf(k)]]})
	return {"moments": moments, "card": card}


## The table as it is at [param t] in a staged moment ([method _staged]): the spread laid and the deck
## at its side - or, for a shuffle or a jumper, the deck in the middle - and the moment's card where
## the moment has it.
func _pose_moment(on: String, moment: Dictionary, t: float) -> void:
	var m := _format
	_pose_spread()
	if on == "shuffle" or on == "jumper":
		m._cur_base = m._plan.mid
		for i in (m._deck as Array).size():
			(m._deck[i] as MeshInstance3D).transform = m._rest_xf(i)
		for k in (m._cards as Array).size():
			(m._cards[k] as MeshInstance3D).visible = false
	var card: Array = moment.get("card", [])
	if not card.is_empty() and (m._cards as Array).size() > 0:
		var c: MeshInstance3D = m._cards[0]
		c.visible = true
		c.transform = Effects._along(card, t)


## The work on the table ([CardsWork], next/table_work.md), for the puppeteer: the table [param raw] stood
## with [param acts] - `{parts (what on it can be worked, in words), notes (what of the acts could not be
## kept), acts (the names kept)}`, or `{error}`.
func work(raw: Dictionary, acts: Variant) -> Dictionary:
	var err: String = await _stand(raw, acts)
	if not err.is_empty():
		return {"error": err}
	var w := _format._work
	return {"parts": w.parts_report(), "notes": Array(w.notes), "acts": (w.acts as Array).map(func(a: Dictionary) -> String: return String(a["name"]))}


## ACTS [param names] of [param acts] played on the table [param raw], in numbers ([method Work.check]) - one
## table stood for them all, and what is in things baked once through the last of them: `{texts: {name: text},
## notes}` (what of the acts could not be kept), or `{error}`.
func work_checks(raw: Dictionary, acts: Variant, names: Array) -> Dictionary:
	var c0 := Time.get_ticks_msec()
	var err: String = await _stand(raw, acts)
	if not err.is_empty():
		return {"error": err}
	var c1 := Time.get_ticks_msec()
	var w := _format._work
	if not names.is_empty() and not await _bake(WorkPhysics.checks_reach(w.rehearsed(), names)):
		return {"error": "the work's tools were closed while it was baked"}
	var c2 := Time.get_ticks_msec()
	var texts := {}
	for nm: Variant in names:
		texts[String(nm)] = String((w.check(String(nm)) as Dictionary)["text"])
		# ...the app drawing between one act's check and the next's
		await _tree().process_frame
		if _halted:
			return {"error": "the work's tools were closed while it was checked"}
	timing = {"stand": c1 - c0, "bake": c2 - c1, "checks": Time.get_ticks_msec() - c2}
	return {"texts": texts, "notes": Array(w.notes)}


## ACT [param name] of [param acts] played on the table [param raw] and photographed from the camera's place
## [param n] times through it, start to end: a sheet, `{image, frames: [seconds into it]}`, or `{error}`.
func work_watch(raw: Dictionary, acts: Variant, name: String, n := 6) -> Dictionary:
	var err: String = await _stand(raw, acts)
	if not err.is_empty():
		return {"error": err}
	var m := _format
	var times: Dictionary = m._work.rehearsed()
	if not times.has(name):
		return {"error": "no act called \"%s\" was kept%s"
			% [name, (": " + "; ".join(m._work.notes)) if not (m._work.notes as PackedStringArray).is_empty() else ""]}
	var t0 := float((times[name] as Array)[0])
	var t1 := float((times[name] as Array)[1])
	if not await _bake(t1):
		return {"error": "the work's tools were closed while it was baked"}
	var cols := 3
	var rows := int(ceil(float(n) / float(cols)))
	var sheet := Image.create(SHEET.x, SHEET.y, false, Image.FORMAT_RGB8)
	sheet.fill(Color(0.06, 0.06, 0.07))
	var tw := SHEET.x / cols - 2
	var th := SHEET.y / rows - 2
	var frames: Array = []
	for i in n:
		var t := lerpf(t0, t1, float(i) / float(maxi(n - 1, 1)))
		frames.append(t - t0)
		_pose_spread(t)
		m._tick_ride(t)
		m._work.tick(t)
		m._light_part.tick_props(t)
		_air_at(t)
		var img: Image = await PropStudio.render(_table, TABLE_FRAMES)
		if img == null:
			return {"error": "no picture could be taken"}
		img.resize(tw, th, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()),
			Vector2i((i % cols) * (SHEET.x / cols) + 1, (i / cols) * (SHEET.y / rows) + 1))
	return {"image": sheet, "frames": frames}


## What is built as act [param name] leaves it ([WorkAssembly]), from four sides close to, by the table's own light - an agent
## cannot judge a shape from the chair, and a build's far side is only ever seen when the plate is turned. A sheet: `{image}` or
## `{error}`.
func model_views(raw: Dictionary, acts: Variant, name: String) -> Dictionary:
	var err: String = await _stand(raw, acts)
	if not err.is_empty():
		return {"error": err}
	var m := _format
	var times: Dictionary = m._work.rehearsed()
	if not times.has(name):
		return {"error": "no act called \"%s\" was kept" % name}
	if m._tw.assembly == null:
		return {"error": "this table has no assembly"}
	var t := float((times[name] as Array)[1]) + 0.05
	if not await _bake(t):
		return {"error": "the work's tools were closed while it was baked"}
	_pose_spread(t)
	m._work.tick(t)
	m._light_part.tick_props(t)
	var cam: Camera3D = m._cam
	var was := cam.transform
	var log: Assembly = m._tw.assembly.log
	var step: int = log.step_at(t)
	var c: Vector3 = (log.base_xf(log.yaw_at(t, step)) as Transform3D).origin + Vector3(0.0, 0.03, 0.0)
	var sheet := Image.create(SHEET.x, SHEET.y, false, Image.FORMAT_RGB8)
	var tw := SHEET.x / 2 - 2
	var th := SHEET.y / 2 - 2
	for i in 4:
		var dir := Basis(Vector3.UP, TAU * float(i) / 4.0) * Vector3(0.0, 0.62, 0.78)
		cam.transform = Transform3D(Basis.looking_at(-dir.normalized(), Vector3.UP), c + dir.normalized() * MODEL_NEAR)
		var img: Image = await PropStudio.render(_table, TABLE_FRAMES)
		if img == null:
			cam.transform = was
			return {"error": "no picture could be taken"}
		img.resize(tw, th, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()),
			Vector2i((i % 2) * (SHEET.x / 2) + 1, (i / 2) * (SHEET.y / 2) + 1))
	cam.transform = was
	return {"image": sheet}


## What is in things baked through rehearsal time [param t] ([method WorkPhysics.bake_until]) on a worker, the app's own
## thread drawing on while it waits: false when it was given up ([method halt]) or the preview given back. What is
## asked of the table after finds it baked.
func _bake(t: float) -> bool:
	var ph: Variant = _format._tw.physics if _format != null and _format._work != null else null
	if ph == null or _halted:
		return not _halted
	var releases := _releases
	var task := WorkerThreadPool.add_task(Callable(ph, "bake_until").bind(t, true), false, "what is in things, baked")
	while not WorkerThreadPool.is_task_completed(task):
		await _tree().process_frame
	WorkerThreadPool.wait_for_task_completion(task)
	return not _halted and _releases == releases and _format != null


## The episode's pictures beside the description, copied again when the episode's change (the room
## may still be being painted while the table is set).
func _sync_pictures() -> void:
	DirAccess.make_dir_recursive_absolute(_dir)
	for f: Variant in PICTURES:
		var src := episode.dir.path_join(String(f))
		var dst := _dir.path_join(String(f))
		if FileAccess.file_exists(src):
			if not FileAccess.file_exists(dst) or FileAccess.get_modified_time(src) > FileAccess.get_modified_time(dst):
				Files.copy(src, dst)
		elif FileAccess.file_exists(dst):
			DirAccess.remove_absolute(dst)


## The table at the end of a reading: every card down in the spread, face down; the deck squared at
## its side; the flames burning; its light at [param light_at] - or, unless told, as it mostly is (the sun
## out, no bird crossing); the channel's title off.
func _pose_spread(light_at := -1.0) -> void:
	var m := _format
	var card_t := float((m.get_script() as Script).get_script_constant_map().get("CARD_T", 0.0007))
	m._cur_base = m._plan.deck_base
	for i in (m._deck as Array).size():
		(m._deck[i] as MeshInstance3D).transform = m._rest_xf(i)
	for k in (m._cards as Array).size():
		var s: Dictionary = m._plan.slots[k]
		var card: MeshInstance3D = m._cards[k]
		card.visible = true
		card.transform = Transform3D(Basis(Vector3.UP, float(s["yaw"])), (s["pos"] as Vector3) + Vector3(0.0, card_t * 0.5, 0.0))
	(m._page as Node3D).visible = false
	m._tick_camera(0.0)
	m._light_part.tick_props(30.0)
	m._light_part.tick(light_at if light_at >= 0.0 else _quiet(AIR_AT))
	(m._env as Environment).adjustment_brightness = 1.0
	_lens(1.0)


## The table's lens at [param pull] of the opening's focus pull (0 the intro's blur, 1 sharp), as its opening part draws it.
func _lens(pull: float) -> void:
	ShowOpening.lens(pull, (_format.format.part_by("opening") as OpeningPart).blur(), _format._attrs)


## A moment at or after [param t] when the table's light is as it mostly is: the sun out, no bird
## crossing - [param t] itself for a table with no light of its own.
func _quiet(t: float) -> float:
	var rig := _format._light_part._rig if _format != null else null
	return rig.quiet_near(t) if rig != null else t


## What the format made of [param spec] (the table made safe): where each thing stood, what found no
## room, which light leads.
func _placed(spec: Dictionary) -> Dictionary:
	var m := _format
	var stood: Array = []
	var used := {}
	var left_off: Array = []
	var left_why := {}
	var by_light := {}
	for u: Variant in m._things_part.unstood:
		left_why[String((u as Dictionary)["name"])] = String((u as Dictionary)["why"])
	var cam: Transform3D = m._plan.cam_base
	var fov: float = (m._cam as Camera3D).fov
	for t: Variant in spec.get("things", []):
		var name := String((t as Dictionary).get("name", ""))
		var found := -1
		for i in (m._things_part.on_table as Array).size():
			if not used.has(i) and String((m._things_part.on_table[i] as Dictionary)["name"]) == name:
				found = i
				break
		if found < 0:
			left_off.append(name)
			continue
		used[found] = true
		var th: Dictionary = m._things_part.on_table[found]
		var node: Node3D = th["node"]
		var rect: Rect2 = th["rect"]
		var entry := {"name": name, "place": String(th["place"]),
			"at": Vector2((node.position.x - Tables.ORIGIN.x) * 100.0, (node.position.z - Tables.ORIGIN.y) * 100.0),
			"k": node.transform.basis.get_scale().x, "tall": rect.size.y}
		# resting on another: what, and how high its foot is
		if not String(th.get("on", "")).is_empty():
			entry["on"] = String(th["on"])
			entry["base"] = float(th.get("base", 0.0)) * 100.0
		# Written where it stands: where, how far it had to move and why, its foot and height against what
		# its spot shows, and how much of it the frame keeps
		var written: Variant = th.get("written")
		if written != null:
			var bb: Rect2 = th["bb"]
			entry["written"] = ((written as Vector2) - Tables.ORIGIN) * 100.0
			entry["moved"] = float(th.get("moved", 0.0)) * 100.0
			entry["why"] = String(th.get("why", ""))
			entry["foot"] = bb.size * 100.0
			entry["height"] = (th["box"] as AABB).end.y * 100.0
			entry["room"] = CardsLook.headroom_at(cam, fov, Vector2(node.position.x, node.position.z)) * 100.0
			entry["shown"] = rect.intersection(Rect2(0.0, 0.0, 1.0, 1.0)).get_area() / maxf(rect.get_area(), 1e-9)
			# ...and, out of the shot, what it still gives the picture
			if float(entry["shown"]) < ShotReach.OUT:
				entry["gives"] = ShotReach.gives(t as Dictionary, Transform3D.IDENTITY, th["box"],
					not (th.get("lights", []) as Array).is_empty(), m._root3, cam, fov)
			entry["hands"] = bb.intersects((m._things_part as CardsThings).workspace())
		stood.append(entry)
		for li: Variant in th.get("lights", []):
			by_light[int(li)] = name
	var key: String = m._light_part.lead_name(by_light)
	var held: Array = []
	for i in (m._lights as Array).size():
		var l: Dictionary = m._lights[i]
		var full := (SetLight.KEY_ENERGY if i == int(m._light_part._key_flame) else SetLight.FILL_ENERGY) \
			* float((l["flames"] as Array).size())
		if float(l["energy"]) < full * 0.9 and by_light.has(i):
			held.append(by_light[i])
	var deck: Vector3 = m._plan.deck_base
	# ...and each free part or loose thing built into what is round it, laid out of it or left through it ([method
	# WorkPhysics.lay_loose])
	var laid: Array = []
	var w := m._work
	var ph: Variant = m._tw.physics if m._tw != null else null
	if w != null and ph != null:
		for l: Variant in ph.laid:
			var wi := int((l as Dictionary).get("wi", -1))
			if wi < 0 or wi >= (w.works as Array).size():
				continue
			var ti := int((w.works[wi] as Dictionary)["thing"])
			laid.append({"what": "%s's %s" % [String((w.things[ti] as Dictionary)["name"]), w._part_label(wi)],
				"in": String((l as Dictionary)["in"]),
				"deep": float((l as Dictionary)["deep"]) * 1000.0, "laid": bool((l as Dictionary)["laid"])})
	# (no deck at all in a show that draws no cards)
	return {"stood": stood, "left_off": left_off, "left_why": left_why, "key": key, "held_down": held, "laid": laid,
		"cards": (m._cards as Array).size(), "deck": "" if String(m._plan.cards_from) == "none"
			else ("front right" if deck.x > 0.0 else "front left")}


# --- the shutter ------------------------------------------------------------------------------------

static func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree
