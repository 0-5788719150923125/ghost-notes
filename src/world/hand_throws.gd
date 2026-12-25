extends RefCounted
class_name HandThrows

## HandThrows - solids thrown by hand by people sat round a top ([SatRound]), as a row ([constant SCHEMA]) says: each person's lie
## at their place; a throw's rise from there, are shaken, go where its record has them ([ThrownBake]: real bodies, the same record
## for a render and a live show), lie until the next throw or a while passes, and go home. Each is turned once so what came up is
## on the face it lands on ([method CutSolid.turn_for]).
##
## Its owner hands it who keeps what ([method keep]) and every throw ([method add]), says when each was reached ([member when]),
## and ticks it: a pure function of show time once the record is there. THE RECORD IS MADE BY ANOTHER PROCESS ([method begin]),
## named by all it depends on and kept, so a note opened again costs nothing; a show waits only until it lands ([method behind]).
##
## Test: tests/world/hand_throws_unit.gd, tests/world/table_game_check.gd.

const SCHEMA := {"type": "record", "fields": {
	"solid": {"type": "text", "required": true,
		"blurb": "The prop a kind is (data/props/), `%d` its number: a solid with flat faces ([CutSolid])."},
	"kept": {"type": "list", "of": {"type": "count"}, "default": [], "blurb": "What each person keeps at their place, by kind."},
	"rise": {"type": "number", "min": 0.01, "max": 10.0, "default": 0.28,
		"blurb": "How long they take up out of where they lay (seconds)."},
	"shake": {"type": "number", "min": 0.01, "max": 10.0, "default": 0.42, "blurb": "How long they are shaken (seconds)..."},
	"shaken": {"type": "number", "min": 0.0, "max": 1.0, "default": 0.012, "blurb": "...how far round (meters)..."},
	"shake_rate": {"type": "number", "min": 0.0, "max": 60.0, "default": 6.5, "blurb": "...and how many times a second."},
	"lies": {"type": "number", "min": 0.0, "max": 600.0, "default": 9.0,
		"blurb": "How long they lie before going home, if nothing else is thrown (seconds)."},
	"home_takes": {"type": "number", "min": 0.01, "max": 60.0, "default": 0.6, "blurb": "How long going home takes (seconds)."},
	"home_high": {"type": "number", "min": 0.0, "max": 5.0, "default": 0.04, "blurb": "How high it carries them (meters)."},
	"home_up": {"type": "number", "min": 0.0, "max": 1.0, "default": 0.03,
		"blurb": "How high over the top a throw is picked up (meters)."},
	"heap": {"type": "number", "min": 0.0, "max": 1.0, "default": 0.018,
		"blurb": "How far apart a throw's are in the hand (meters)."},
	"heap_size": {"type": "list", "of": {"type": "number"}, "default": [0.05, 0.012, 0.03],
		"blurb": "Half the size of what lies at each place, as a throw may hit it (meters)."},
	"apart": {"type": "number", "min": 0.0, "max": 1.0, "default": 0.024, "blurb": "How far apart those kept lie (meters)."},
	"stray": {"type": "number", "min": 0.0, "max": 1.0, "default": 0.012, "blurb": "How far out of their row (meters)."},
	"over": {"type": "number", "min": 0.0, "max": 1.0, "default": 0.0, "blurb": "How high over the top they lie (meters)."},
	"rattle": {"type": "record", "default": {}, "blurb": "What is heard while they are shaken.", "fields": {
		"rate": {"type": "number", "min": 0.1, "max": 100.0, "default": 11.0, "blurb": "How many knocks a second."},
		"hard": {"type": "number", "min": 0.0, "max": 10.0, "default": 0.28, "blurb": "How hard (m/s)."},
		"size": {"type": "number", "min": 0.001, "max": 1.0, "default": 0.018, "blurb": "How big what knocks sounds (meters)."},
		"weight": {"type": "fraction", "default": 0.4, "blurb": "How heavy, a share of one's own."}}}}}

## The record is in.
signal landed

## A record's name changes when this does.
const BAKE_VERSION := 3
const BAKES := "user://game_bakes"
const PROBE_BAKES := "res://dist/game_bakes"
## Where records are kept; a test sets it, and a show that plays while its record is made waits for it.
static var bake_root := ""
static var live_in_tests := false

var row := {}
var sat: SatRound
var seed_value := 0
## Where each sits (degrees), and whose are what: `{material, color, ink, size}`.
var seats := {}
var sets := {}
## What the top rings as.
var top := "wood"
## When throw `id` is reached (seconds); what stands on the top as triangles ([constant ThrownBake.REQUEST] `solids`); and whether
## a show waits whole for the record.
var when := func(_id: int) -> float: return INF
var solids := func() -> Array: return []
var waits := func() -> bool: return true
var throws: Array[Throw] = []
var homes: Array[Kept] = []
## Each throw's record by its id ([ThrownBake]); empty until it lands.
var record := {}
var failed := false
var _path := ""
var _pid := -1
var _begun := false


## One of a throw: its node, which face came up, its printing's turn and its keys once the record has them, and which of those
## kept at its person's place it is.
class Thrown:
	var node: MeshInstance3D
	var kind := 0
	var face := 0
	var turn := Basis.IDENTITY
	var keys := PackedFloat32Array()
	var key := ""


## A throw: whose, unseen by the rest or not, what stood in its way, where its things lie at home, and until when they are off it.
class Throw:
	var id := 0
	var who := ""
	var hidden := false
	var ways: Array = []
	var things: Array[Thrown] = []
	var home := Vector3.ZERO
	var size := 1.0
	var dur := 2.0
	var gone := INF


## One lying at its person's place.
class Kept:
	var node: MeshInstance3D
	var who := ""
	var kind := 0
	var key := ""


func _init(of_row: Dictionary, round_: SatRound, seed_of: int) -> void:
	row = Schema.whole(of_row, SCHEMA)
	sat = round_
	seed_value = seed_of


func _n(key: String) -> float:
	return float(row[key])


## The prop's file and the solid kind [param kind] is.
func file_of(kind: int) -> String:
	return "res://data/props/%s.prop.json" % (String(row["solid"]) % kind)


func solid_of(kind: int) -> PropPart:
	return PropMakes.solid_of(file_of(kind))


## How long from when a throw is reached until it leaves the hand.
func in_hand() -> float:
	return _n("rise") + _n("shake")


func _size_of(who: String) -> float:
	return float((sets.get(who, {}) as Dictionary).get("size", 1.0))


func _home(who: String) -> Vector2:
	return sat.at(float(seats.get(who, 0.0)), sat.home)


# --- standing them


func _node(kind: int, printed: Array, who: String, root: Node3D) -> MeshInstance3D:
	var set: Dictionary = sets.get(who, {})
	var n := MeshInstance3D.new()
	n.mesh = CutSolid.mesh(solid_of(kind), printed)
	n.set_surface_override_material(0, Substances.look(String(set.get("material", "")),
		Color.from_string(String(set.get("color", "")), Color(0.5, 0.14, 0.14))))
	if n.mesh.get_surface_count() > 1:
		var ink := StandardMaterial3D.new()
		ink.albedo_color = Color.from_string(String(set.get("ink", "")), Color(0.95, 0.92, 0.82))
		ink.roughness = 0.5
		ink.cull_mode = BaseMaterial3D.CULL_DISABLED
		n.set_surface_override_material(1, ink)
	n.scale = Vector3.ONE * _size_of(who)
	root.add_child(n)
	return n


## Throw [param id] by [param who] of [param things] (`{kind, face, printed}` each), hidden until wanted; [param ways] stands in
## its way ([method SatRound.throw_from]).
func add(id: int, who: String, things: Array, hidden: bool, ways: Array, root: Node3D) -> void:
	var r := Throw.new()
	r.id = id
	r.who = who
	r.hidden = hidden
	r.ways = ways
	r.size = _size_of(who)
	var home := _home(who)
	r.home = Vector3(home.x, _n("home_up"), home.y)
	for th: Dictionary in things:
		var d := Thrown.new()
		d.kind = int(th["kind"])
		d.face = int(th["face"])
		d.key = "%s %d" % [who, d.kind]
		d.node = _node(d.kind, th["printed"], who, root)
		d.node.visible = false
		r.things.append(d)
	throws.append(r)


## What [param who] keeps, lying at their place, which is where a throw is seen to begin.
func keep(who: String, root: Node3D) -> void:
	var home := _home(who)
	var size := _size_of(who)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, "game-home", who])
	var kinds: Array = row["kept"]
	for k in kinds.size():
		var h := Kept.new()
		h.kind = int(kinds[k])
		h.who = who
		h.key = "%s %d" % [who, h.kind]
		var solid := solid_of(h.kind)
		h.node = _node(h.kind, solid.printed, who, root)
		var faces := CutSolid.convex(solid).faces
		var lying := Basis(Quaternion(faces[rng.randi_range(0, faces.size() - 1)].normal, Vector3.DOWN))
		var at := home + Vector2((float(k) - float(kinds.size() - 1) * 0.5) * _n("apart") * size,
			rng.randf_range(-_n("stray"), _n("stray")))
		h.node.transform = Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * lying * Basis.from_scale(Vector3.ONE * size),
			Vector3(at.x, CutSolid.lift(solid) * size + _n("over"), at.y))
		homes.append(h)


# --- the record


## Every throw as [ThrownBake] is handed them, each from where its person sits, with what is theirs and what stands in its way.
func request(stands: Array, out := "") -> Dictionary:
	var list: Array = []
	for r in throws:
		var material := String((sets.get(r.who, {}) as Dictionary).get("material", "plastic"))
		list.append(sat.throw_from(r.id, float(seats.get(r.who, 0.0)), r.things.map(func(d: Thrown) -> Dictionary:
			return {"solid": file_of(d.kind), "size": r.size, "material": material}), r.ways, seed_value))
	# the top itself, and a low heap where each keeps theirs
	var boxes: Array = [sat.ground()]
	var half: Array = row["heap_size"]
	for who: String in seats:
		var home := _home(who)
		boxes.append({"at": Vector3(home.x, float(half[1]), home.y),
			"half": Vector3(float(half[0]), float(half[1]), float(half[2])),
			"friction": 0.4, "bounce": 0.3})
	return {"out": out, "seed": seed_value, "within": sat.landing(), "throws": list, "solids": stands, "boxes": boxes}


func ready() -> bool:
	return throws.is_empty() or not record.is_empty()


## Whether a show has to wait for the record, begun if it is not.
func behind() -> bool:
	if ready():
		return false
	begin()
	if not live_in_tests and bool(waits.call()):
		wait_whole()
		return false
	land()
	return record.is_empty() and not failed


## A render waits whole: it never plays what has not landed.
func wait_whole() -> void:
	begin()
	while record.is_empty() and not failed:
		land()
		if not record.is_empty() or _pid <= 0 or not Subprocess.alive(_pid):
			break
		OS.delay_msec(50)
	land()


func begin() -> void:
	if _begun or failed or not record.is_empty():
		return
	_begun = true
	var root := ProjectSettings.globalize_path(bake_root if not bake_root.is_empty()
		else (PROBE_BAKES if Asking.jobs().read_only() and not Files.made_writable() else BAKES))
	DirAccess.make_dir_recursive_absolute(root)
	var stands: Array = solids.call()
	var req := request(stands)
	_path = root.path_join("%016x.bin" % hash([BAKE_VERSION, str(req["throws"]), req["seed"], stands.size(), _faces_key(stands)]))
	if FileAccess.file_exists(_path):
		_read()
		return
	req["out"] = _path
	var asked := _path.trim_suffix(".bin") + ".request"
	if not Files.write_bytes(asked, var_to_bytes(req)).is_empty():
		failed = true
		return
	_pid = Subprocess.start(OS.get_executable_path(), Subprocess.own_log("thrown_bake") + WorkAssembly._project_args()
		+ PackedStringArray(["--headless", "--fixed-fps", str(ThrownBake.TICKS), "--script", "res://src/world/thrown_bake.gd",
			"--", asked]),
		"throws")
	if _pid <= 0:
		push_warning("throws: nothing could be thrown")
		failed = true
		return
	WarmUp.offer("throws", func() -> String: return "being worked out" if Subprocess.alive(_pid) else "")


static func _faces_key(stands: Array) -> int:
	var n := 0
	for s: Dictionary in stands:
		var faces: PackedVector3Array = s["faces"]
		n = hash([n, faces.size(), faces[0] if not faces.is_empty() else Vector3.ZERO])
	return n


## The record taken up, if it has landed.
func land() -> void:
	if not record.is_empty() or _path.is_empty():
		return
	if FileAccess.file_exists(_path):
		_read()
	elif _pid > 0 and not Subprocess.alive(_pid):
		push_warning("throws: thrown, and nothing was written")
		failed = true


func _read() -> void:
	var f := FileAccess.open(_path, FileAccess.READ)
	var got: Variant = bytes_to_var(f.get_buffer(f.get_length())) if f != null else null
	if got is Dictionary and (got as Dictionary).get("throws") is Dictionary:
		take(got["throws"])
	else:
		failed = true


## Record [param got] taken: each throw's keys, and its printing turned so what came up is on the face it came to rest on.
func take(got: Dictionary) -> void:
	record = got
	for r in throws:
		var rec: Dictionary = record.get(r.id, {})
		var list: Array = rec.get("things", [])
		r.dur = float(rec.get("dur", 2.0))
		for k in mini(list.size(), r.things.size()):
			var d := r.things[k]
			d.turn = CutSolid.turn_for(solid_of(d.kind), d.face, int((list[k] as Dictionary)["face"]))
			d.keys = (list[k] as Dictionary)["keys"]
	landed.emit()


func clear() -> void:
	if _pid > 0 and Subprocess.alive(_pid):
		Subprocess.stop(_pid)
	_pid = -1


## What came to rest, of those seen, reached and no more than [param most] at once: what a camera may go to.
func rested(most: int) -> Array[FilmedTop.Rested]:
	var out: Array[FilmedTop.Rested] = []
	for r in throws:
		if r.hidden or r.things.size() > most or is_inf(float(when.call(r.id))) or not record.has(r.id):
			continue
		var list: Array = (record[r.id] as Dictionary)["things"]
		if list.is_empty():
			continue
		var at := Vector3.ZERO
		for d: Dictionary in list:
			var k: PackedFloat32Array = d["keys"]
			if k.size() >= 8:
				at += Vector3(k[k.size() - 7], k[k.size() - 6], k[k.size() - 5])
		var rest := FilmedTop.Rested.new()
		rest.at = at / float(list.size())
		rest.who = r.who
		rest.thrown = float(when.call(r.id)) + in_hand()
		rest.stops = rest.thrown + r.dur
		out.append(rest)
	return out


# --- at a moment


func tick(t: float) -> void:
	if record.is_empty() and not throws.is_empty():
		land()
	var out := {}
	for i in throws.size():
		var r := throws[i]
		var at := float(when.call(r.id))
		# ...home as the next throw begins, or once it has lain a while
		var going := at + in_hand() + r.dur + _n("lies")
		if i + 1 < throws.size():
			going = minf(going, float(when.call(throws[i + 1].id)))
		r.gone = going + _n("home_takes")
		for k in r.things.size():
			var d := r.things[k]
			d.node.visible = t >= at and t < r.gone
			if d.node.visible:
				var xf := _at(r, k, t, at, going)
				d.node.transform = Transform3D(xf.basis.orthonormalized() * d.turn * Basis.from_scale(Vector3.ONE * r.size),
					xf.origin)
			if at <= t and t <= r.gone:
				out[d.key] = true
	# ...one in the air is not lying at home too
	for h in homes:
		h.node.visible = not out.has(h.key)


func _at(r: Throw, k: int, t: float, at: float, going: float) -> Transform3D:
	var spread := Vector3(cos(float(k) * 2.4), 0.0, sin(float(k) * 2.4)) * _n("heap") * sqrt(float(k))
	var home := Transform3D(Basis(Vector3(0.3, 1.0, 0.1).normalized(), float(k) * 1.7), r.home + spread)
	var thrown := at + in_hand()
	if t < thrown:
		return _shaken(r.things[k].keys, t - at, home, k)
	var xf := keyed(r.things[k].keys, t - thrown)
	if t < going:
		return xf
	var u := Hands.smooth(clampf((t - going) / _n("home_takes"), 0.0, 1.0))
	var along := xf.origin.lerp(home.origin, u)
	along.y += 4.0 * u * (1.0 - u) * _n("home_high")
	return Transform3D(xf.basis.orthonormalized().slerp(home.basis, u), along)


## Up out of where it lay and shaken, to where its first key begins.
func _shaken(keys: PackedFloat32Array, tau: float, home: Transform3D, k: int) -> Transform3D:
	var first := keyed(keys, 0.0) if keys.size() >= 8 else home
	var rise := _n("rise")
	var p := home.origin.lerp(first.origin, Hands.smooth(clampf(tau / rise, 0.0, 1.0)))
	var phase := tau * _n("shake_rate") * TAU + float(k) * 1.3
	p += Vector3(cos(phase), sin(phase * 1.3) * 0.5, sin(phase)) * _n("shaken") \
		* clampf((tau - rise * 0.5) / (rise * 0.5), 0.0, 1.0)
	var b := Basis(Vector3(sin(phase * 0.4 + float(k)), 1.0, cos(phase * 0.3)).normalized(), phase * 0.7)
	return Transform3D(b.slerp(first.basis, Hands.smooth(clampf((tau - rise) / _n("shake"), 0.0, 1.0))), p)


## Where [param keys] (eight numbers each: time, place, turn) has it at [param tau].
static func keyed(keys: PackedFloat32Array, tau: float) -> Transform3D:
	var n := keys.size() / 8
	if n == 0:
		return Transform3D.IDENTITY
	if tau <= keys[0]:
		return _key_at(keys, 0)
	if tau >= keys[(n - 1) * 8]:
		return _key_at(keys, n - 1)
	var lo := 0
	var hi := n - 1
	while hi - lo > 1:
		var mid := (lo + hi) / 2
		if keys[mid * 8] <= tau:
			lo = mid
		else:
			hi = mid
	return _key_at(keys, lo).interpolate_with(_key_at(keys, hi), (tau - keys[lo * 8]) / maxf(keys[hi * 8] - keys[lo * 8], 0.0001))


static func _key_at(keys: PackedFloat32Array, i: int) -> Transform3D:
	var j := i * 8
	return Transform3D(Basis(Quaternion(keys[j + 4], keys[j + 5], keys[j + 6], keys[j + 7]).normalized()),
		Vector3(keys[j + 1], keys[j + 2], keys[j + 3]))


# --- heard


## Every hit between two moments, as a work's sounds ring them ([method WorkMember.work_heard]): real ones where the record has
## them, and a few quick soft knocks while they are shaken.
func sounds_in(t0: float, t1: float) -> Array:
	var out: Array = []
	var rattle: Dictionary = row["rattle"]
	for r in throws:
		var at := float(when.call(r.id))
		if at >= t1 or at == INF:
			continue
		var thrown := at + in_hand()
		var shaken := at + _n("rise")
		var material := Substances.of(String((sets.get(r.who, {}) as Dictionary).get("material", "")))
		var rings := String(material["sound"])
		var weight := float(material["mass"])
		if shaken < t1 and thrown > t0 and not r.things.is_empty():
			var rate := float(rattle["rate"])
			for k in range(ceili(maxf(t0 - shaken, 0.0) * rate), floori(minf(t1 - shaken, _n("shake")) * rate) + 1):
				var t := shaken + float(k) / rate
				if t >= t0 and t < t1:
					out.append({"t": t, "kind": "hit", "against": rings, "at": r.home, "strength": float(rattle["hard"])
						* (0.7 + 0.3 * sin(float(k) * 1.9)), "size": float(rattle["size"]), "weight": weight
							* float(rattle["weight"])})
		var rec: Dictionary = record.get(r.id, {})
		if rec.is_empty():
			continue
		var hits: PackedFloat32Array = rec["hits"]
		var against: PackedStringArray = rec["against"]
		for k in against.size():
			var j := k * 6
			var t := thrown + hits[j]
			if t >= t0 and t < t1:
				out.append({"t": t, "kind": "hit", "against": rings if against[k] == "thing" else top,
					"at": Vector3(hits[j + 1], hits[j + 2], hits[j + 3]), "strength": hits[j + 4], "size": hits[j + 5],
						"weight": weight})
	return out
