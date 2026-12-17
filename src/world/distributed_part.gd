extends FormatPart
class_name DistributedPart

## DistributedPart - an episode's distributions drawn: the rows of its `distributions.json` ([Distribution]) worked over the
## things of the set that play its members, every copy of each drawn by instancing ([InstancedProps]) - a whole city, a wood, a
## swarm.
##
## Its members are things of the format's set in the role `member`, drawn by this part (the set's `drawn_by`): designed, kept,
## padlocked and listed as any thing of the set is, never stood by the set. A distribution names one by the key the set plays it
## under (`member`, `member_2`... in the order the episode's plan adds them); a key the set plays no make under is found by the
## plan's words for it, where a make carried from an episode before was brought for them.
##
## Built on a worker with the show held till it lands ([method ShowFeed.wait_for]; at once where pictures wait for what is built,
## [method ShowFeed.render_waits]), and again whenever the episode's file or the set's makes change; put in the format's world in
## place of what stood before. What stands answers `stood_box` (the box most of it fills, meters): what a camera circles; and
## `streets` (the streets its layouts cut, each a line along the ground, meters: [method streets_of]): what a camera goes down.
##
## IT STANDS ON ITS LAND AND IS SEEN THROUGH ITS AIR ([AirField]): the land the file's `seen.land` names ([Landform], level out
## to the city's own reach) is drawn in place of the floor and handed to fog as its heights; the air `seen.air` names (else one
## drawn by the episode's number) is handed to the format's Environment beside the note's own ([method environment_inputs]),
## with the light beneath it - what the copies glow, seen from above, blurred into pools ([method glow_of]) - which lights fog
## lying in the streets.
##
## ITS READER IS TOLD WHAT THE SHOW IS ([method reader_rules]): the rules its `reader` setting names, beside the show's own.
##
## Test: tests/world/distributed_part_unit.gd.

const FIELDS := {
	"file": {"label": "File", "type": "key", "default": "distributions.json",
		"blurb": "The episode's file its distributions are read from."},
	"role": {"label": "Role", "type": "ref", "to": "roles", "default": "member",
		"blurb": "The role the things it draws play on the set."},
	"reader": {"label": "Reader's rules", "type": "key", "default": "table/city.reader",
		"blurb": "What its reader is told of the show beside the show's own (a part of rules/)."},
	"floor": {"label": "Floor", "type": "color", "default": "#000000",
		"blurb": "The ground round what stands, out to the fog: matte, its color (black: no floor)."},
	"floor_reach": {"label": "Floor's reach", "type": "meters", "max": 80.0, "default": 20.0,
		"blurb": "How far the floor reaches from the middle (m)."},
	"air": {"label": "Air", "type": "toggle", "default": true,
		"blurb": "Whether the episode is seen through the air its distributions name (else one drawn by its number)."},
}
## The light beneath the air: its picture's pixels along a side, how far past what stands it reaches (a share of its size), and
## the blurs that spread a copy's light (pixels: near, wide) and how much of it the wide one holds.
const GLOW_GRID := 160
const GLOW_PAST := 0.35
const GLOW_BLURS := Vector2i(2, 9)
const GLOW_WIDE := 0.45
## The land's mesh: every how many of its grid points; its color where its file says none.
const LAND_EVERY := 2
## How long a piece of a street is, each end on the ground found there (cm); the cells the ground is found in, and the widest a
## copy may be and still stand on it (cm): a slab the city stands on is not its streets' ground.
const STREET_PIECE := 10.0
const GROUND_CELL := 4.0
const GROUND_WIDEST := 30.0
const LAND_COLOR := "#151922"

## Who holds the show while it is built ([method ShowFeed.wait_for]).
const WAIT_FOR := "distributed"
## A test's: built on a worker even where pictures wait for what is built.
static var away_in_tests := false

## What stands: `{root, box, count, problems}`, {} before.
var stood := {}
var _task := -1
var _box := {}
static var _drop_lock := Mutex.new()
## What stands was built for: the episode's folder, its file's and plan's stamps, the makes and the seed.
var _for := ""
## The episode's folder its file and plan are watched in ([FileWatch]), and its seed.
var _dir := ""
var _seed := 0
## Something it is built from changed: built again at the next frame.
var _due := true
var _lights := CityLights.new()   # its lights as the environment has them now
var _env := {}                    # the environment as it stands (made safe)


# --- what the reader is told ----------------------------------------------------------------------

## What the reader of format [param key]'s episodes is told of its show, beside the show's own rules: its `reader` setting's
## words.
static func reader_rules(key: String, _told: Dictionary = {}) -> String:
	var at := String(Format.part_settings(key, "distributed").get("reader", default_of("distributed", "reader")))
	return Rules.say(at)


## Whether format [param key] draws distributions: its episodes write them (the pipeline's `distribution` step).
static func distributes(_key: String) -> int:
	return 1


## Whether format [param key]'s place is heard with a crowd of its own people: its episodes write one (the pipeline's `crowd`
## step, [method Crowd.landed]).
static func crowded(_key: String) -> int:
	return 1


# --- the members ---------------------------------------------------------------------------------

## The things a distribution may name, in the order the plan [param adds] them (`{thing, words}` each, those of role [param
## role]): each `{key, words}` under the key the set plays it by.
static func members_of(adds: Array, role := "member") -> Array:
	var out: Array = []
	for a: Variant in adds:
		if a is Dictionary and String((a as Dictionary).get("thing", "")) == role:
			var n := out.size() + 1
			out.append({"key": role if n == 1 else "%s_%d" % [role, n], "words": String((a as Dictionary).get("words", ""))})
	return out


## The members of the plan's [param adds] as the distributor is told them, a line each: its key and the plan's words.
static func members_told(adds: Variant, role := "member") -> String:
	var lines := PackedStringArray()
	for m: Dictionary in members_of(adds if adds is Array else [], role):
		lines.append("- `%s`: %s" % [String(m["key"]), String(m["words"])])
	return "\n".join(lines)


## The make playing member [param key] among the set's [param makes] (`{key: choice}`): the one brought for the plan's words for
## it ([param adds]) wherever it stands - a make carried from an episode before moves the keys the rest stand by - else its key's;
## {} for none.
static func make_for(key: String, makes: Dictionary, adds: Array, role := "member") -> Dictionary:
	for m: Dictionary in members_of(adds, role):
		if String(m["key"]) != key:
			continue
		for k: Variant in makes:
			var c: Variant = makes[k]
			if c is Dictionary and not (c as Dictionary).is_empty() and PropMakes.valid(c) \
				and String((c as Dictionary).get("asked", "")) == String(m["words"]):
				return c
	if makes.get(key) is Dictionary and not (makes[key] as Dictionary).is_empty() and PropMakes.valid(makes[key]):
		return makes[key]
	return {}


## The distributions a [param reply] writes, made sure of, for the episode whose plan adds [param adds]: the file to keep, or
## `{"error": why}` naming each problem.
static func distributions_kept(reply: String, adds: Variant) -> Dictionary:
	var d: Variant = WrittenJson.read(reply)
	var keys := PackedStringArray()
	for m: Dictionary in members_of(adds if adds is Array else []):
		keys.append(String(m["key"]))
	var wrong := Distribution.problems(d, keys)
	if not wrong.is_empty():
		return {"error": Rules.say("table/distributor.wrong", {"problems": "\n".join(wrong.slice(0, 12))})}
	return d


## What each distribution may be written with, as its writer is told: every layout with its numbers and the names it hands, every
## name a law is handed and every name read back; the fields of sound it may be heard in, and of air and land it may be seen
## through and stand on.
static func language() -> String:
	var layouts: Array = []
	for k: Variant in Layouts.REGISTRY:
		var row: Dictionary = Layouts.REGISTRY[k]
		var fields := PackedStringArray()
		for f: Variant in row["fields"]:
			var fd: Dictionary = (row["fields"] as Dictionary)[f]
			var told := "`%s` %s" % [f, String(fd.get("blurb", ""))]
			if fd.get("options") is Array:
				told += " (one of %s)" % ", ".join(PackedStringArray((fd["options"] as Array).map(
					func(o: Variant) -> String: return "`%s`" % o)))
			fields.append(told)
		var names := PackedStringArray()
		for nm: Variant in row["names"]:
			names.append("`%s` %s" % [nm, String((row["names"] as Dictionary)[nm])])
		layouts.append({"key": k, "blurb": String(row["blurb"]), "fields": "; ".join(fields), "names": "; ".join(names)})
	var handed: Array = []
	for k: Variant in Distribution.HANDED:
		handed.append({"name": k, "what": String(Distribution.HANDED[k])})
	var reads: Array = []
	for k: Variant in Distribution.READS:
		reads.append({"name": k, "what": String(Distribution.READS[k])})
	return Rules.say("table/distributor.language", {"layouts": layouts, "handed": handed, "reads": reads,
		"warps": Deforms.told(), "funcs": ", ".join(PackedStringArray(Formula.FUNCS.keys())), "fields": SoundField.told(),
		"airs": AirField.told(), "lands": AirField.told(AirField.LAND_PREFIX)})


# --- standing --------------------------------------------------------------------------------------

## The box most of what stands fills (meters, [method most_stand_in]), an empty box before anything does: what a camera circles.
func stood_box() -> AABB:
	return stood.get("framed", AABB()) if not stood.is_empty() else AABB()


## What glows in what stands seen from above ([method glow_of]: `{image, rect}`), {} before anything stands or where nothing
## glows.
func glow_below() -> Dictionary:
	var glow: Variant = stood.get("glow") if not stood.is_empty() else null
	return glow if glow is Dictionary else {}


## What glows below seen from above, its picture ([method glow_below]'s `image`), null before anything stands.
func glow_image() -> Image:
	return glow_below().get("image") as Image


## ...and the ground it covers (m), empty before anything stands.
func glow_rect() -> Rect2:
	var r: Variant = glow_below().get("rect")
	return r if r is Rect2 else Rect2()


## How high what stands reaches over each place, smoothed ([Skyline]); null before anything stands.
func skyline() -> Skyline:
	return stood.get("skyline") as Skyline if not stood.is_empty() else null


## The streets what stands was laid along ([method streets_of]), none before anything stands.
func streets() -> Array:
	return stood.get("streets", []) if not stood.is_empty() else []


## The episode up now (its `table` block's folder and seed) or the note's makes changed: its file and plan watched, and what
## stands built again.
func took_document(doc: Dictionary, changed: PackedStringArray) -> void:
	# its lights as the Environment card has them, at once
	if changed.has("environment") or _env.is_empty():
		_env = Surroundings.sanitize(doc.get("environment", {}))
		_lights.lit(Surroundings.city_lights_of(_env), _env.get("lights", {}))
	if not (changed.has("table") or changed.has("parts") or changed.has("format")):
		return
	var told := EpisodePlan.handed(doc, "table")
	# a document that says nothing of the episode (one handed again as the show is sought) leaves the city standing as it is
	if not told.has("dir"):
		return
	_seed = int(told.get("seed", _seed))
	var dir := String(told.get("dir", ""))
	if dir != _dir:
		FileWatch.unwatch("", self)
		_dir = dir
		if not dir.is_empty():
			for f: String in [String(setting("file")), "plan.json"]:
				FileWatch.watch(dir.path_join(f), self, func(_path: String) -> void: _due = true)
	_due = true


func settings_changed() -> void:
	_due = true


func advance(_features: Variant, _delta: float, _bookend: float) -> void:
	_land()
	if _due:
		_due = false
		_restand()
	_lights.tick(format.feed.show_time() if format.feed != null else 0.0)


## Built again from the episode's file as it is now, where anything it is built from changed since it last was.
func _restand() -> void:
	var path := _dir.path_join(String(setting("file"))) if not _dir.is_empty() else ""
	var plan := _dir.path_join("plan.json") if not _dir.is_empty() else ""
	var set_part := format.part_by("set")
	var makes: Variant = set_part.setting("makes") if set_part != null else {}
	var key := str([path, FileWatch.stamp(path) if not path.is_empty() else "", FileWatch.stamp(plan) if not plan.is_empty()
		else "", makes, _seed])
	if key == _for:
		return
	_for = key
	if path.is_empty() or not FileAccess.file_exists(path):
		_put({})
		return
	_build(path, plan, makes if makes is Dictionary else {}, _seed)


func release() -> void:
	_let_go()
	FileWatch.unwatch("", self)
	_for = ""
	_dir = ""
	if _floor != null and is_instance_valid(_floor):
		_floor.queue_free()
	_floor = null


func _exit_tree() -> void:
	_let_go()
	FileWatch.unwatch("", self)


## What is being built let go, never waited for ([Workers.release]): the worker frees what it built once nobody is left to take
## it.
func _let_go() -> void:
	if _task >= 0:
		var root: Variant = null
		_drop_lock.lock()
		_box["dropped"] = true
		if _box.has("city"):
			root = (_box["city"] as Dictionary).get("root")
		_drop_lock.unlock()
		if root is Node and is_instance_valid(root):
			(root as Node).free()
		Workers.release(_task)
	_task = -1
	if format != null and format.feed != null:
		format.feed.wait_for(WAIT_FOR, false)


func _build(path: String, plan: String, makes: Dictionary, seed: int) -> void:
	if _task >= 0:
		_let_go()
	_box = {}
	var box := _box
	var role := String(setting("role"))
	var made := func() -> void:
		var city := built(path, plan, makes, seed, role)
		_drop_lock.lock()
		box["city"] = city
		var gone := box.has("dropped")
		_drop_lock.unlock()
		if gone and city.get("root") is Node:
			(city["root"] as Node).free()
	if (ShowFeed.render_waits() and not away_in_tests) or not format.is_inside_tree():
		made.call()
		_task = -2
		_land()
		return
	format.feed.wait_for(WAIT_FOR, true)
	_task = WorkerThreadPool.add_task(made, true, "distributions")


## The distributions of the file at [param path] built off the tree for the episode whose plan is at [param plan], each member
## played by its make among [param makes], drawn with [param seed]: `{root, box, count, problems}`. A worker's.
static func built(path: String, plan: String, makes: Dictionary, seed: int, role := "member") -> Dictionary:
	var file: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	var plan_d: Variant = JSON.parse_string(FileAccess.get_file_as_string(plan)) if FileAccess.file_exists(plan) else null
	var adds: Array = (plan_d as Dictionary).get("adds", []) if plan_d is Dictionary \
		and (plan_d as Dictionary).get("adds") is Array else []
	var problems := Distribution.problems(file)
	var rows := Distribution.rows_of(file) if problems.is_empty() else []
	var notes := PackedStringArray()
	var land_spec := AirField.land_of(file, seed, LAND_COLOR, notes)
	var root := Node3D.new()
	root.name = "Distributed"
	var builds := {}
	var boxes := {}
	var names := {}
	var variants := Distribution.variants_of(rows)
	for vk: String in variants:
		var v: Dictionary = variants[vk]
		var choice := make_for(String(v["thing"]), makes, adds, role)
		var sp := PropMakes.spec(role, choice, seed) if not choice.is_empty() else {}
		if sp.is_empty():
			continue
		var thing: Dictionary = (sp["thing"] as Dictionary).duplicate(true)
		thing["warps"] = ((thing.get("warps", []) as Array) if thing.get("warps") is Array else []) + (v["warps"] as Array)
		var safe := Props.sanitize({"things": [thing], "materials": InstancedProps.drawable(sp["materials"])}, ["#ffffff"])
		if (safe["things"] as Array).is_empty():
			continue
		var b := Props.build((safe["things"] as Array)[0], safe["materials"], hash([seed, vk]))
		if InstancedProps.meshes_of(b).is_empty():
			problems.append("%s: %s has no part a copy can draw" % [vk.get_slice("#", 0), v["thing"]])
		builds[vk] = b
		boxes[vk] = b["size"]
		names[vk] = String(thing.get("name", ""))
	var land: Landform = null
	if not land_spec.is_empty():
		land = Landform.of(land_spec, seed, city_reach(Distribution.work(rows, boxes, seed)))
	var placed := Distribution.work(rows, boxes, seed, land)
	var box := AABB()
	var first := true
	var count := 0
	var lows := PackedVector3Array()
	var highs := PackedVector3Array()
	for i in placed.size():
		var p: Distribution.Placed = placed[i]
		var row: Dictionary = rows[i]
		for msg in p.problems:
			problems.append("%s: %s" % [p.key, msg])
		for vk: String in p.copies:
			var node := InstancedProps.drawn(builds[vk], p.copies[vk], bool(row.get("shadows", true)), float(row.get("far", 0.0)))
			node.name = "%s %s %s" % [p.key, vk.get_slice("#", 1), vk.get_slice("#", 2)]
			# what its lights are told by: the member it plays, its make's name, its brightest copy, how many ([CityLights])
			var copies: InstancedProps.Copies = p.copies[vk]
			var brightest := 0.0
			for g in copies.glow:
				brightest = maxf(brightest, g)
			node.set_meta("member", vk.get_slice("#", 1))
			node.set_meta("name", names.get(vk, ""))
			node.set_meta("glow", brightest)
			node.set_meta("copies", copies.count())
			root.add_child(node)
		for j in p.count():
			var lo := Vector3((p.at[j].x - p.size[j].x * 0.5) * 0.01, p.bottom[j] * 0.01, (p.at[j].y - p.size[j].z * 0.5) * 0.01)
			var b := AABB(lo, Vector3(p.size[j].x, p.size[j].y, p.size[j].z) * 0.01)
			box = b if first else box.merge(b)
			first = false
			lows.append(b.position)
			highs.append(b.end)
		count += p.count()
	for vk: String in builds:
		((builds[vk] as Dictionary)["node"] as Node).free()
	problems.append_array(notes)
	for msg in problems:
		push_warning("ghost: DistributedPart - %s" % msg)
	var framed := most_stand_in(lows, highs)
	var out := {"root": root, "box": box, "framed": framed, "count": count, "problems": problems,
		"air": AirField.elements_of(file, seed), "glow": glow_of(placed, framed),
		"skyline": Skyline.of(lows, highs, framed, framed.position.y),
			"streets": streets_of(placed, framed.position.y)}
	if land != null:
		root.add_child(land_node(land))
		out["land"] = {"image": land.image(), "rect": land.rect_m(), "low": land.low * 0.01, "high": land.high * 0.01}
	return out


## The streets the layouts of [param placed] cut, each a line along the ground (meters): a point every [constant STREET_PIECE],
## each as high as the lowest copy standing near it (none near: [param floor_y]), so a street over a hill climbs it.
static func streets_of(placed: Array[Distribution.Placed], floor_y: float) -> Array:
	var low := {}
	for p in placed:
		for j in p.count():
			if maxf(p.size[j].x, p.size[j].z) > GROUND_WIDEST:
				continue
			var c := Vector2i(floori(p.at[j].x / GROUND_CELL), floori(p.at[j].y / GROUND_CELL))
			low[c] = minf(float(low.get(c, INF)), p.bottom[j])
	var out: Array = []
	for p in placed:
		for k in p.streets.size() / 2:
			var a := p.streets[k * 2]
			var b := p.streets[k * 2 + 1]
			var n := maxi(1, ceili(a.distance_to(b) / STREET_PIECE))
			var line := PackedVector3Array()
			for i in n + 1:
				var q := a.lerp(b, float(i) / float(n))
				var c := Vector2i(floori(q.x / GROUND_CELL), floori(q.y / GROUND_CELL))
				var y := INF
				for dx in range(-1, 2):
					for dz in range(-1, 2):
						y = minf(y, float(low.get(c + Vector2i(dx, dz), INF)))
				line.append(Vector3(q.x * 0.01, y * 0.01 if y < INF else floor_y, q.y * 0.01))
			out.append(line)
	return out


## How far the city [param placed] reaches from its middle (cm), to the corners of the box most of its copies stand in - never the
## one far larger than the rest.
static func city_reach(placed: Array[Distribution.Placed]) -> float:
	var lows := PackedVector3Array()
	var highs := PackedVector3Array()
	for p in placed:
		for j in p.count():
			var half := Vector3(p.size[j].x, 0.0, p.size[j].z) * 0.5
			var at := Vector3(p.at[j].x, 0.0, p.at[j].y)
			lows.append(at - half)
			highs.append(at + half)
	var box := most_stand_in(lows, highs)
	return Vector2(maxf(absf(box.position.x), absf(box.end.x)), maxf(absf(box.position.z), absf(box.end.z))).length() * 1.05


## The land [param land] as it is drawn: its mesh, lit as the scene is, in its colors. A worker's.
static func land_node(land: Landform) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = "Land"
	node.mesh = land.mesh(LAND_EVERY)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 1.0
	mat.metallic_specular = 0.1
	node.material_override = mat
	return node


## The light beneath the air of the city [param placed], seen from above over [param framed] and past it: each copy's own light
## (its glow in its tint, more for a wider thing) spread into pools, its brightest made 1 - `{image, rect}` (linear colors, a
## float picture; meters), {} where nothing glows.
static func glow_of(placed: Array[Distribution.Placed], framed: AABB) -> Dictionary:
	if framed.size.x <= 0.0 or framed.size.z <= 0.0:
		return {}
	var grow := Vector2(framed.size.x, framed.size.z) * GLOW_PAST
	var rect := Rect2(Vector2(framed.position.x, framed.position.z) - grow, Vector2(framed.size.x, framed.size.z) + grow * 2.0)
	var n := GLOW_GRID
	var r := PackedFloat32Array()
	var g := PackedFloat32Array()
	var b := PackedFloat32Array()
	for a: PackedFloat32Array in [r, g, b]:
		a.resize(n * n)
	var any := false
	for p in placed:
		for j in mini(p.count(), p.glow.size()):
			var lit := p.glow[j]
			if lit <= 0.0:
				continue
			var at := (Vector2(p.at[j].x, p.at[j].y) * 0.01 - rect.position) / rect.size * float(n - 1)
			if at.x < 0.0 or at.y < 0.0 or at.x > float(n - 1) or at.y > float(n - 1):
				continue
			var c := p.tint[j].srgb_to_linear()
			var w := lit * maxf(sqrt(p.size[j].x * p.size[j].z), 0.5)
			var k := int(at.y) * n + int(at.x)
			r[k] += c.r * w
			g[k] += c.g * w
			b[k] += c.b * w
			any = true
	if not any:
		return {}
	var out := PackedFloat32Array()
	out.resize(n * n * 3)
	var near: Array = []
	var wide: Array = []
	for a: PackedFloat32Array in [r, g, b]:
		near.append(_blurred(a, n, GLOW_BLURS.x))
		wide.append(_blurred(near[near.size() - 1], n, GLOW_BLURS.y))
	var lums := PackedFloat32Array()
	lums.resize(n * n)
	for k in n * n:
		for ch in 3:
			out[k * 3 + ch] = lerpf((near[ch] as PackedFloat32Array)[k], (wide[ch] as PackedFloat32Array)[k], GLOW_WIDE)
		lums[k] = out[k * 3] * 0.2126 + out[k * 3 + 1] * 0.7152 + out[k * 3 + 2] * 0.0722
	lums.sort()
	var top := maxf(lums[int(float(lums.size() - 1) * 0.98)], 1e-6)
	for k in out.size():
		out[k] /= top
	return {"image": Image.create_from_data(n, n, false, Image.FORMAT_RGBF, out.to_byte_array()), "rect": rect}


## [param a] (an [param n] by [param n] picture) blurred by a box [param r] pixels each way, twice over.
static func _blurred(a: PackedFloat32Array, n: int, r: int) -> PackedFloat32Array:
	var cur := a
	for _pass in 2:
		var tmp := PackedFloat32Array()
		tmp.resize(n * n)
		for y in n:
			var s := 0.0
			for x in range(-r, n + r):
				if x + r < n:
					s += cur[y * n + clampi(x + r, 0, n - 1)] if x + r >= 0 else 0.0
				if x - r - 1 >= 0:
					s -= cur[y * n + x - r - 1]
				if x >= 0 and x < n:
					tmp[y * n + x] = s / float(2 * r + 1)
		var out := PackedFloat32Array()
		out.resize(n * n)
		for x in n:
			var s := 0.0
			for y in range(-r, n + r):
				if y + r < n and y + r >= 0:
					s += tmp[(y + r) * n + x]
				if y - r - 1 >= 0:
					s -= tmp[(y - r - 1) * n + x]
				if y >= 0 and y < n:
					out[y * n + x] = s / float(2 * r + 1)
		cur = out
	return cur


## The box most copies stand in (meters), from each copy's lowest corner [param lows] and highest [param highs]: on each axis from
## past the lowest [param trim] share of the lows to short of the highest share of the highs, so that one thing far bigger than
## the rest (a ground under the whole city) is not what is framed. Every copy where there are too few to leave one out.
static func most_stand_in(lows: PackedVector3Array, highs: PackedVector3Array, trim := 0.02) -> AABB:
	var n := mini(lows.size(), highs.size())
	if n == 0:
		return AABB()
	var cut := int(trim * float(n))
	var lo := Vector3()
	var hi := Vector3()
	var a := PackedFloat32Array()
	var b := PackedFloat32Array()
	a.resize(n)
	b.resize(n)
	for axis in 3:
		for i in n:
			a[i] = lows[i][axis]
			b[i] = highs[i][axis]
		a.sort()
		b.sort()
		lo[axis] = a[cut]
		hi[axis] = maxf(b[n - 1 - cut], a[cut])
	return AABB(lo, hi - lo)


## What the worker built, once it has: put in the format's world in place of what stood before.
func _land() -> void:
	if _task == -1 or (_task >= 0 and not WorkerThreadPool.is_task_completed(_task)):
		return
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	format.feed.wait_for(WAIT_FOR, false)
	_put(_box.get("city", {}))


func _put(city: Dictionary) -> void:
	if not stood.is_empty() and is_instance_valid(stood.get("root")):
		(stood["root"] as Node).queue_free()
	stood = city
	if not city.is_empty() and format.world_root != null:
		format.world_root.add_child(city["root"])
		_lights.laid(city["root"], city.get("streets", []), _seed)
		_lights.lit(Surroundings.city_lights_of(_env), _env.get("lights", {}))
	_lay_floor()
	var env := format.part_by("environment")
	if env != null and env.has_method("redress"):
		env.call("redress")


# --- what is round it ------------------------------------------------------------------------------

## What it hands the format's Environment ([EnvironmentPart]): the elements of the air its episode is seen through, and for fog
## lying in layers ([FogLayers]) the land, the light beneath, the light falling on it and the world's own fog; nothing before
## anything stands.
func environment_inputs(_doc: Dictionary = {}) -> Dictionary:
	if stood.is_empty():
		return {}
	if not stood.has("layer_light"):
		stood["layer_light"] = layer_light(format.world_env, format.world_root)
	var stage := {"layer_light": stood["layer_light"]}
	if format.world_env != null and format.world_env.fog_enabled:
		var f := format.world_env.fog_light_color.srgb_to_linear()
		stage["air_fog"] = Color(f.r, f.g, f.b, format.world_env.fog_density)
	if stood.get("land") is Dictionary:
		stage["land"] = stood["land"]
	if stood.get("glow") is Dictionary and not (stood["glow"] as Dictionary).is_empty():
		stage["glow"] = stood["glow"]
	return {"elements": stood.get("air", []) if bool(setting("air")) else [], "stage": stage}


## The light falling on what lies in the air of a world seen through [param env] with its lights under [param root]: its ambient,
## and each sun's color at its strength by how high it stands (linear).
static func layer_light(env: Environment, root: Node) -> Color:
	var out := Color(0.0, 0.0, 0.0)
	if env != null:
		var a := env.ambient_light_color.srgb_to_linear()
		out += Color(a.r, a.g, a.b) * env.ambient_light_energy
	if root != null:
		for n in root.find_children("*", "DirectionalLight3D", true, false):
			var sun := n as DirectionalLight3D
			if not sun.visible:
				continue
			var up := maxf(sun.global_transform.basis.z.y, 0.0)
			var c := sun.light_color.srgb_to_linear()
			out += Color(c.r, c.g, c.b) * sun.light_energy * up
	return Color(out.r, out.g, out.b) if out.get_luminance() > 0.0 else Color.WHITE


var _floor: MeshInstance3D = null


## The floor round what stands (`floor`), a plain matte plane at the bottom of what stands, under it all; none where it stands on
## a land of its own.
func _lay_floor() -> void:
	var color := as_color(setting("floor"))
	if _floor != null and is_instance_valid(_floor):
		_floor.visible = not stood.has("land")
	if color == Color.BLACK or format.world_root == null or stood.has("land"):
		return
	if _floor == null or not is_instance_valid(_floor):
		_floor = MeshInstance3D.new()
		_floor.name = "Floor"
		var plane := PlaneMesh.new()
		_floor.mesh = plane
		var mat := StandardMaterial3D.new()
		mat.roughness = 1.0
		mat.metallic_specular = 0.1
		_floor.material_override = mat
		_floor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		format.world_root.add_child(_floor)
	var reach := float(setting("floor_reach"))
	(_floor.mesh as PlaneMesh).size = Vector2(reach, reach) * 2.0
	(_floor.material_override as StandardMaterial3D).albedo_color = color
	var box := stood_box()
	var all: AABB = stood.get("box", AABB()) if not stood.is_empty() else AABB()
	_floor.position = Vector3(box.get_center().x, all.position.y - 0.0005, box.get_center().z) if box.size.length() > 0.0 \
		else Vector3(0.0, -0.0005, 0.0)
