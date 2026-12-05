extends WorkMember
class_name WorkAir

## WorkAir - what rises and bursts over a format's work, a member of it ([WorkMember], next/formats_as_data.md step 4), made and
## joined by the member that wants it (the table's): each part's plume of what it `emits` (puffs born in turn and rising in closed
## form, as hot as what they rise from), the acts' cue bursts ([Effects] air at each act's moment and point), the puffs the
## painter raises ([WorkPaint]) and the creatures' huffs ([method Soundscape.seen_calls]). Made with the work, told as it takes
## its parts, plans and steps, and let go with it.
##
## What it reads is the work's (its node, seed and eye) and what its members answer: the stage its bursts are drawn on ([method
## Work.air_stage]), the wind ([method Work.wind]) and the box of what the set stands on ([method Work.ground_box]).
##
## Test: tests/world/table_work_check.gd, tests/world/paint_check.gd (the powder a tool raises, as a cue's bursts are placed).

## The engine it is a member of (weak: the work holds this as a member, and a set freed lets both go).
var w: Work:
	get:
		return null if _work_ref == null else _work_ref.get_ref() as Work
	set(v):
		_work_ref = null if v == null else weakref(v)
var _work_ref: WeakRef = null

## The creatures seen as they are heard ([method Soundscape.seen_calls]): how far into a video their
## huffs are looked for (seconds), and where a huff's puff of smoke rises - past the far edge of what the set stands on,
## this far behind it (meters) at its nearest and how much further when it is far, and that box where no member hands one.
const HUFFS_UNTIL := 3600.0
const HUFF_BEHIND := Vector2(0.06, 0.35)
const GROUND := AABB(Vector3(-0.95, -0.05, -0.4), Vector3(1.9, 0.05, 0.85))
## What rises from what is at the lens is not seen (a cup at the mouth: its steam would cross the whole picture): from how near it
## fades, and to how near it is gone (meters).
const PLUME_LENS := Vector2(0.55, 0.3)
## ...and cooler steam rises slower, lives less and is smaller, at the least by these shares of its own ([method _tick_plume]).
const STEAM_COOL_RISE := 0.55
const STEAM_COOL_LIFE := 0.6
const STEAM_COOL_SIZE := 0.7
var _plumes: Array = []       # [Plume]
var _air: Effects.Air = null               # the w.acts' cue bursts (Effects.Air), or null
var _cues: Array = []         # [{act, at, every, where, name}]
var _paint_bursts: Array = [] # what the painting throws: "dust" (a powder's puffs), "mist" (a spray's) - [WorkPaint]
var _huffs: Array = []        # the creatures' huffs, heard and seen ([method Soundscape.seen_calls])
var _sound := {}              # what is heard round the set, its creatures' huffs seen ([method _build_cues])


func _init(work: Work) -> void:
	w = work


## A part's plume as a frame steps it ([method _tick_plume]): its pool of puffs and what they are born with, typed, made once as
## the part is taken ([method _plume]).
class Plume:
	var wi := 0
	var node: Node3D = null
	var e: Dictionary = {}
	var look: Dictionary = {}
	var rise := 0.0
	var size := 0.0
	var cools := false
	var mm: MultiMesh = null
	var mat: ShaderMaterial = null
	var rate := 0.0
	var thick := 0.0
	var life := 0.0
	var n := 0
	var slots := PackedInt64Array()
	var lives := PackedVector2Array()   # each puff's birth and life as given it: a headless run's MultiMesh hands back nothing
	var salt := 0
	var phase := 0.0
	var across := 0.0
	var boils := PackedStringArray()    # the channels of its thing's works that boil it ([method _plume_heat])
	var emit := ""                      # its channel of how hard it smokes
	var point := Vector3.ZERO
	var color := Color.WHITE
	var strength := 0.0


## What it does in the work ([WorkMember]): the work's sound kept for the huffs, a plume for each part that emits, the cues worked
## out as the acts are taken and placed as each plan is made, the plumes and the bursts stepped each frame, the bursts let go
## as the acts are taken again and everything with the set. It stays a member across sets.
func work_build_first(sound: Dictionary) -> void:
	_sound = sound


func work_part(wi: int) -> void:
	var made: Dictionary = (w.works[wi] as Dictionary)["w"]
	if made.get("emits") is Dictionary:
		_plumes.append(_plume(wi, made["emits"]))


func work_cues() -> void:
	_build_cues()
	plan_cues()


func work_planned() -> void:
	plan_cues()


func work_tick_after(t: float) -> void:
	for p: Variant in _plumes:
		_tick_plume(p, t)
	if _air != null:
		_air.tick(t)


func work_rebind_first() -> void:
	_cues = []
	_let_air_go(true)


func work_clear() -> void:
	_let_air_go(false)
	_plumes = []
	_cues = []
	_huffs = []


func work_kept() -> bool:
	return true


## The painter among the work's members ([WorkPaint]; null: none).
func _paint() -> WorkPaint:
	for m in w.members:
		if m is WorkPaint:
			return m
	return null


## The bursts' air let go ([param freed]: its node freed too, as the acts are taken again).
func _let_air_go(freed: bool) -> void:
	if _air != null:
		if freed and _air.root != null and is_instance_valid(_air.root):
			_air.root.queue_free()
		_air.release()
	_air = null

# --- building ---------------------------------------------------------------------------------

## The bursts the acts' cues throw, and the creatures' huffs as they are heard ([member _sound]) - a rebind's made again.
func _build_cues() -> void:
	# The bursts an act's cues throw
	var fxs: Array = []
	var moments: Array = []
	for a: Variant in w.acts:
		for ci in (a["cues"] as Array).size():
			var c: Dictionary = (a["cues"] as Array)[ci]
			var nm := "cue %d" % _cues.size()
			var fx: Dictionary = (c["burst"] as Dictionary).duplicate(true)
			fx["kind"] = "burst"
			fx["name"] = nm
			fx["on"] = nm
			fxs.append(fx)
			moments.append(nm)
			_cues.append({"act": String(a["name"]), "cue": c, "name": nm})
	# The creatures, seen as they are heard: their huffs' times from the sound's own plan
	_huffs = Soundscape.seen_calls(_sound, w.seed, 0.0, HUFFS_UNTIL) if _sound.get("creatures") is Array \
		else []
	if not _huffs.is_empty():
		fxs.append({"kind": "burst", "name": "huffs", "on": "huffs", "look": "smoke", "count": 10, "size": 24.0,
			"speed": 0.35, "spread": 35.0, "life": 2.6, "glow": 0.0, "colors": ["#8f8b86", "#a6a29c"]})
		moments.append("huffs")
	# The puffs a powder raises as it is patted on and swept off ([WorkPaint])
	_paint_bursts = []
	var paint := _paint()
	if paint != null and paint.raises("mist"):
		_paint_bursts.append("mist")
		fxs.append({"kind": "burst", "name": "paint mist", "on": "paint mist", "look": "mist", "count": 120, "size": 0.9,
			"speed": 0.5, "spread": 22.0, "life": 1.2, "glow": 0.0, "colors": ["#f4f8ff", "#e8eef4"]})
		moments.append("paint mist")
	if paint != null and paint.raises("dust"):
		_paint_bursts.append("dust")
		# (one faint cloud of many soft puffs laid over each other, never a few bright ones, nor puffs that
		# wander in loops: it billows out a little and sinks)
		fxs.append({"kind": "burst", "name": "paint dust", "on": "paint dust", "look": "powder", "count": 20, "size": 9.0,
			"speed": 0.08, "spread": 150.0, "life": 3.0, "glow": 0.0, "colors": ["#f4efe8", "#e6dfd6"]})
		moments.append("paint dust")
	if not fxs.is_empty():
		var made_fx := Effects.sanitize(fxs, [], [], moments)
		if not made_fx.is_empty():
			_air = Effects.build(made_fx, w.air_stage(), hash([w.seed, "work cues"]))
			w.node.add_child(_air.root)


# --- what smokes and pours --------------------------------------------------------------------

## A plume of work [param wi]'s `emits`: a pool of puffs ([constant Motions.MAX_PUFFS] at most), each born
## in turn from its point and rising - in closed form, the k-th puff born at k over its rate - and as
## thick as the part's `emit` says (so how hard it smokes can change and stay a function of time). A
## trail, never tufts: puffs are born at least half a puff's size apart as they rise, and a plume asked
## for fewer is fainter, never broken. Each plume draws its puffs from its own `salt` and is born on its own
## `phase` of its rate, so plumes side by side rise apart; only the set's wind is shared.
func _plume(wi: int, e: Dictionary) -> Plume:
	var look: Dictionary = Motions.EMITS[String(e["kind"])]
	var trail := float(look["rise"]) / (float(look["size"]) * 0.001 * 0.5)
	var rate := maxf(float(e["rate"]), trail)
	var thick := clampf(float(e["rate"]) / rate, Motions.TRAIL_THIN, 1.0)
	var life := float(look["life"])
	var n := mini(Motions.MAX_PUFFS, int(ceil(rate * life * 1.25)) + 2)
	var layer := Effects._sprites(n, Effects.SMOKE_SHADER, w.node)
	var mat: ShaderMaterial = layer["mat"]
	mat.set_shader_parameter("posed", false)
	mat.set_shader_parameter("shape", int(Effects.SHAPES["puff"]))
	mat.set_shader_parameter("glow", 0.0)
	mat.set_shader_parameter("gravity", Vector3(0.0, 0.03, 0.0))
	mat.set_shader_parameter("drag", 1.2)
	mat.set_shader_parameter("grow", float(look["grow"]))
	mat.set_shader_parameter("waver", 0.012)
	mat.set_shader_parameter("twinkle", 0.0)
	var mm: MultiMesh = layer["mm"]
	var slots := PackedInt64Array()
	slots.resize(n)
	# ...and each puff's birth and life as given it: a headless run's MultiMesh hands back nothing it was given
	var lives := PackedVector2Array()
	lives.resize(n)
	for i in n:
		slots[i] = -1
		lives[i] = Vector2(-1.0e6, 0.01)
		mm.set_instance_custom_data(i, Color(-1.0e6, 0.01, 0.0, 0.0))
	var at := String(e.get("at", ""))
	var box_w: AABB = (w.works[wi] as Dictionary)["w"]["box"]
	var salt := hash(["plume", wi, String((w.works[wi] as Dictionary).get("name", ""))])
	var out := Plume.new()
	out.wi = wi
	out.node = (w.works[wi] as Dictionary)["node"]
	out.e = e
	out.look = look
	out.rise = float(look["rise"])
	out.size = float(look["size"])
	out.cools = bool(look.get("cools", false))
	out.mm = mm
	out.mat = mat
	out.rate = rate
	out.thick = thick
	out.life = life
	out.n = n
	out.slots = slots
	out.lives = lives
	out.salt = salt
	out.phase = w._hash01(0, 1, salt)
	out.across = maxf(box_w.size.x, box_w.size.z)
	for k: Variant in w._works_of_thing_with(wi):
		out.boils.append("w%d:boil" % int(k))
	out.emit = "w%d:emit" % wi
	out.point = w._point_local(wi, at) if not at.is_empty() else Vector3(box_w.get_center().x, box_w.end.y, box_w.get_center().z)
	out.color = Color.html(String(e["color"])).srgb_to_linear()
	return out


## How much of its steam a plume gives at [param t], by how hot what it rises from is ([method Motions.temperature]): all of it
## while that boils, and all of what does not cool.
func _plume_heat(p: Plume, t: float) -> float:
	if not p.cools:
		return 1.0
	for ch in p.boils:
		if float(w.value(ch, t)) > 0.01:
			return 1.0
	return Motions.steam_share(Motions.temperature(p.e, p.across, t + w.since))


func _tick_plume(p: Plume, t: float) -> void:
	var mm := p.mm
	var mat := p.mat
	var blowing := w.wind()
	var wind: Dictionary = blowing if Winds.blows(blowing) else {}
	mat.set_shader_parameter("show_time", t)
	if not wind.is_empty():
		var c := Winds.carried(wind, t)
		var v := Winds.velocity_at(wind, t)
		mat.set_shader_parameter("air_carried", Vector3(c.x, 0.0, c.y))
		mat.set_shader_parameter("air_vel", Vector3(v.x, 0.0, v.y))
	var rate := p.rate
	var life := p.life
	var n := p.n
	var slots := p.slots
	var lives := p.lives
	var hidden := not p.node.visible
	var heat := _plume_heat(p, t)
	var strength := float(w.value(p.emit, t)) * heat
	var from := w._world_of(p.node) * p.point
	if w.eye.origin != Vector3.ZERO:
		strength *= smoothstep(PLUME_LENS.y, PLUME_LENS.x, from.distance_to(w.eye.origin))
	p.strength = strength
	var phase := p.phase
	var salt := p.salt
	var k_hi := int(floor(t * rate - phase))
	var k_lo := maxi(int(ceil((t - life * 1.2) * rate - phase)), k_hi - n + 1)
	for k in range(k_lo, k_hi + 1):
		var slot := posmod(k, n)
		if slots[slot] == k:
			continue
		slots[slot] = k
		if hidden or strength <= 0.005:
			mm.set_instance_custom_data(slot, Color(-1.0e6, 0.01, 0.0, 0.0))
			lives[slot] = Vector2(-1.0e6, 0.01)
			continue
		var born := (float(k) + phase) / rate
		var side := Vector3(w._hash01(k, 2, salt) - 0.5, 0.0, w._hash01(k, 3, salt) - 0.5) * 0.02
		var vel := Vector3(side.x, p.rise * lerpf(0.7, 1.25, w._hash01(k, 4, salt)) * lerpf(STEAM_COOL_RISE, 1.0, heat), side.z)
		var pos := from + Vector3(w._hash01(k, 5, salt) - 0.5, 0.0, w._hash01(k, 6, salt) - 0.5) * 0.01
		mm.set_instance_transform(slot, Effects.particle_xform_of(born, pos, vel, wind))
		# as thick as it smokes when it is born: the sprite fades by its color's alpha
		var c := p.color
		mm.set_instance_color(slot, Color(c.r, c.g, c.b, clampf(strength, 0.0, 1.0) * p.thick))
		lives[slot] = Vector2(born, life * lerpf(0.75, 1.2, w._hash01(k, 7, salt)) * lerpf(STEAM_COOL_LIFE, 1.0, heat))
		mm.set_instance_custom_data(slot, Color(lives[slot].x, lives[slot].y, w._hash01(k, 8, salt),
			p.size * 0.001 * lerpf(0.7, 1.3, w._hash01(k, 9, salt)) * lerpf(STEAM_COOL_SIZE, 1.0, heat)))
	p.slots = slots
	p.lives = lives


## The cues' moments, when the schedule is made: each burst at its act's moment, at its point as it is then.
func plan_cues() -> void:
	if _air == null:
		return
	var moments := {}
	for c: Variant in _cues:
		moments[String(c["name"])] = []
	var paint := _paint()
	if paint != null:
		for look: Variant in ["dust", "mist"]:
			if not _paint_bursts.has(look):
				continue
			var puffs: Array = []
			for dd: Variant in paint.dust(look):
				puffs.append({"t": float(dd["t"]), "dur": 0.12 if look == "dust" else 0.3, "from": "point", "card": -1,
					"path": [[float(dd["t"]), Transform3D(dd["basis"] as Basis, dd["p"] as Vector3)]]})
			moments["paint " + look] = puffs
	if not _huffs.is_empty():
		# each where its body is: to its side, past the far edge, further when it is far
		var ground: Variant = w.ground_box()
		var bounds: AABB = ground if ground is AABB else GROUND
		var huffs: Array = []
		for h: Variant in _huffs:
			var hd: Dictionary = h
			var p := Vector3(bounds.get_center().x + float(hd["side"]) * bounds.size.x * 0.4, 0.03,
				bounds.position.z - lerpf(HUFF_BEHIND.y, HUFF_BEHIND.x, float(hd["near"])))
			huffs.append({"t": float(hd["t"]), "dur": 0.25, "from": "point", "card": -1,
				"path": [[float(hd["t"]), Transform3D(Basis.IDENTITY, p)]]})
		moments["huffs"] = huffs
	for r: Variant in w.runs:
		var a: Dictionary = w.acts[int(r["i"])]
		for c: Variant in _cues:
			if String(c["act"]) != String(a["name"]):
				continue
			var cue: Dictionary = c["cue"]
			var t0 := float(r["t0"])
			var t1 := float(r["t1"])
			var at: Array = []
			if cue.has("every"):
				var step := float(cue["every"])
				var tt := t0 + step * 0.5
				while tt < t1 and at.size() < 60:
					at.append(tt)
					tt += step
			else:
				at.append(lerpf(t0, t1, float(cue["at"])))
			for tt: Variant in at:
				var p := w.place_of(cue["where"], Vector3.ZERO, tt)
				(moments[String(c["name"])] as Array).append({"t": tt, "dur": 0.15, "from": "point", "card": -1,
					"path": [[tt, Transform3D(Basis.IDENTITY, p)]]})
	_air.plan(moments)
