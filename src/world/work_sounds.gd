extends RefCounted
class_name WorkSounds

## WorkSounds - the work, heard, quietly under the voice: a thing set down on what it stands on, a pestle going
## round in its mortar, a pot at the boil, a pour landing.
##
## Made from the work itself ([Work]), at the moment it happens: what is set down when its carry ends `down`, how heavy it is and
## what it is made of ([method Work.set_down]); what is pressed onto something, whether it touches it now, and how fast it goes
## ([method Work.pressed]); how hard a liquid boils, its `boil` ([method Work.boiling]); and, from its members, where a pour's
## stream lands and each piece a pestle breaks off ([method WorkPhysics.breaks_in]), crunched as it breaks however the grinding
## was written, and what the assembly and a game hit ([method WorkAssembly.sounds_in], [method WorkGame.sounds_in]). The member
## that brings it plays it ([method WorkMember.work_heard]), as the set's picture is drawn (live, a frame at a time; in a render,
## the frames Movie Maker records, which records the sound too), so they keep the reading's own time as the work does.
##
## What it hears is this script's ([method look]: each control step, what is begun and what the scrape and the hiss want); how
## each sounds is a recipe of the table's sound set, played by the one synthesizer ([Synth], data/sounds/table.json): a thing set
## down, a molded piece, a hit, a crunch, a bubble (Minnaert's), the scrape (FoleyAutomatic's) and the hiss under a boil or a
## pour.
##
## Subdued: the voice speaks at about [constant VoiceFX.PAD_VOICE_REF] RMS; nothing here peaks past
## [constant PEAK_MOST], a heavy pot set down about that, a jar a third of it, a slip of paper nothing,
## and what goes on (grinding, a boil) stays far under the voice ([constant GRIND], [constant SIMMER]).

## The sample rate made at and the samples a control step (the table's sound set's), and the most anything here peaks at.
const RATE := 22050
const STEP := 256
const PEAK_MOST := 0.06
## Grinding: how loud its scrape is at a brisk round (GRIND_SPEED meters a second), and how near its
## surface a pressed point is touching it (meters, past the gap it is held at); the most crunches a
## second of what it breaks.
const GRIND := 0.0025
const GRIND_SPEED := 0.12
const TOUCH := 0.0025
const CRUNCHES := 7.0
## A piece broken off this big (meters, a sphere's radius) crunches at its loudest and lowest; a speck, faint and high.
const BREAK_BIG := 0.004
## A boil ([Boil]'s bubbles): the peak of the biggest a rolling boil breaks, and the hiss under them at a rolling boil.
const BUBBLE := 0.009
const SIMMER := 0.0015
## A pour: bubbles a second where it lands at full flow, their peak, and its hiss.
const POUR_BUBBLES := 30.0
const POUR_BUBBLE := 0.005
const POUR_HISS := 0.002

## The work it hears (weak: what plays it outlives no set).
var work: Work:
	get:
		return null if _work_ref == null else _work_ref.get_ref() as Work
	set(v):
		_work_ref = null if v == null else weakref(v)
var _work_ref: WeakRef = null
## What plays it: the table's sound set on the one synthesizer.
var synth: Synth
var still: StillClock:
	get:
		return synth.still
var _pressed_was := {}            # work -> where its pressed point was a step ago
var _due := {}                    # what is spawned at a rate -> how much of the next one is due
var _broke := {}                  # the biggest piece broken off since the last crunch, and when that crunch was
var _crunched := -INF


func _init(w: Work) -> void:
	work = w
	synth = Synth.new("table", null, Tables.ORIGIN.x)
	synth.look = look
	synth.on_restart = _restarted


## The show at [param t]: the sound kept ahead of it in a player under [param host] ([Synth]).
func tick(t: float, host: Node) -> void:
	synth.tick(t, host)


## Let go: the player stopped and taken off its host.
func stop() -> void:
	synth.stop()


## Begin again at show time [param t]: nothing sounding.
func restart(t: float) -> void:
	synth.restart(t)


func _restarted(_t: float) -> void:
	_pressed_was = {}
	_due = {}
	_broke = {}
	_crunched = -INF


## The next [param n] SAMPLES from where the sound is, the show's time going on with them: stereo.
func render(n: int) -> PackedVector2Array:
	return synth.render(n)


## What the work does from [param t0] to [param t1]: what is begun in it (`[[sample in the step, recipe, fields]]`) and what goes
## on through it set.
func look(t0: float, t1: float) -> Array:
	var spawn: Array = []
	var dt := t1 - t0
	# A thing set down
	for d: Variant in work.set_down(t0, t1):
		spawn.append([int((float((d as Dictionary)["t"]) - t0) * float(RATE)), "set_down", d])
	# A point pressed onto something, touching it and moving over it: its scrape
	var pace := 0.0
	var seen := {}
	for p: Variant in work.pressed(t0):
		var pd: Dictionary = p
		var wi := int(pd["wi"])
		seen[wi] = true
		var at: Vector3 = pd["at"]
		var was: Variant = _pressed_was.get(wi)
		_pressed_was[wi] = at
		if was == null or float(pd["touch"]) > TOUCH:
			continue
		var speed := (at - (was as Vector3)).length() / maxf(dt, 1e-4)
		if speed / GRIND_SPEED > pace:
			pace = minf(speed / GRIND_SPEED, 1.3)
			synth.hold("scrape",
				{"ears": synth.ears(at), "speed": minf(speed, GRIND_SPEED * 1.3), "kind": String(pd.get("kind", "stone")),
				"size": float(pd.get("size", 0.12))})
	for wi: Variant in _pressed_was.keys():
		if not seen.has(wi):
			_pressed_was.erase(wi)
	# ...louder the faster, as the grain it reads is struck harder and oftener
	synth.hold("scrape", {"want": GRIND * sqrt(pace)})
	# A piece broken off, as the physics broke it: a crunch, the bigger the piece the lower and louder - no
	# more than CRUNCHES a second however many break at once (a lump crushed splits into dozens in a
	# moment), each as big as the biggest since the last
	var physics := _physics()
	if physics != null:
		for b: Variant in physics.breaks_in(t0, t1):
			var bd: Dictionary = b
			if float(bd["size"]) > float(_broke.get("size", 0.0)):
				_broke = bd
		if not _broke.is_empty() and t0 - _crunched >= 1.0 / CRUNCHES:
			var big := clampf(float(_broke["size"]) / BREAK_BIG, 0.25, 1.0)
			spawn.append([clampi(int((maxf(float(_broke["t"]), t0) - t0) * float(RATE)), 0, STEP - 1),
				"crunch", {"big": big, "ears": synth.ears(_broke["at"]), "f": lerpf(1800.0, 700.0, big)}])
			_crunched = t0
			_broke = {}
	# A BOIL, and A POUR LANDING
	var hiss := 0.0
	for b: Variant in work.boiling(t0):
		var bd: Dictionary = b
		var wi := int(bd["wi"])
		var ch := "w%d:boil" % wi
		var at_t := func(T: float) -> float: return float(work.value(ch, T))
		var across := float(bd["size"])
		var s := Boil.share(float(bd["boil"]))
		# ...each bubble the table draws breaking ([Boil]): its own ring, the pitch its size gives, as loud as
		# it is big - a simmer a quiet fizz of small quick ticks, a rolling boil a busy low bubbling
		for bb: Variant in Boil.bubbles(wi, t0, t1, at_t, across):
			var r := float((bb as Dictionary)["r"])
			var at2: Vector2 = (bb as Dictionary)["at"]
			var spot := (bd["at"] as Vector3) + Vector3(at2.x, 0.0, at2.y) * across * 0.5
			var big := r / Boil.R_ROLLING
			spawn.append([clampi(int((float((bb as Dictionary)["t"]) - t0) * float(RATE)), 0, STEP - 1),
				"bubble", {"f": Boil.pitch(r), "amp": BUBBLE * sqrt(big) * lerpf(0.35, 1.0, s), "ears": synth.ears(spot),
					"life": lerpf(0.006, 0.035, sqrt(big))}])
		if SIMMER * s * 2.0 > hiss:
			hiss = SIMMER * s * 2.0
			synth.hold("hiss", {"ears": synth.ears(bd["at"])})
	var pour := _pouring(t0)
	if not pour.is_empty():
		var flow := float(pour["flow"])
		_due["pour"] = float(_due.get("pour", synth.rand())) + POUR_BUBBLES * flow * dt
		while float(_due["pour"]) >= 1.0:
			_due["pour"] = float(_due["pour"]) - 1.0
			spawn.append([int(synth.rand() * float(STEP)), "bubble",
					{"f": lerpf(900.0, 2400.0, synth.rand()), "amp": POUR_BUBBLE * lerpf(0.4, 1.0, synth.rand()),
					"ears": synth.ears(pour["at"])}])
		if POUR_HISS * flow > hiss:
			hiss = POUR_HISS * flow
			synth.hold("hiss", {"ears": synth.ears(pour["at"])})
	synth.hold("hiss", {"want": hiss})
	# What is built: each press, knock and clatter as the assembly has it, at its own moment ([method Assembly.sounds_in])
	for m in work.members:
		if not (m is WorkAssembly):
			continue
		for e: Variant in (m as WorkAssembly).sounds_in(t0, t1):
			var ed: Dictionary = e
			spawn.append([clampi(int((float(ed["t"]) - t0) * float(RATE)), 0, STEP - 1), String(ed["kind"]), ed])
	# ...And dice ([WorkGame]): each hit as the record has it, and the rattle in a hand
	for m in work.members:
		if not (m is WorkGame):
			continue
		for e: Variant in (m as WorkGame).sounds_in(t0, t1):
			var ed: Dictionary = e
			spawn.append([clampi(int((float(ed["t"]) - t0) * float(RATE)), 0, STEP - 1), String(ed["kind"]), ed])
	spawn.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
	return spawn


## Where a pour lands at [param t] and how hard it flows there, 0-1 (`{}` for none): the physics' frame then.
func _pouring(t: float) -> Dictionary:
	var physics := _physics()
	if physics == null:
		return {}
	var f: Variant = physics.frame_at(t)
	if f == null:
		return {}
	var liq: PackedFloat32Array = (f as Dictionary)["liq"]
	var best := 0.0
	var at := Vector3.ZERO
	for k in range(0, liq.size() - 15, 16):
		if liq[k + 15] > best:
			best = liq[k + 15]
			at = Vector3(liq[k + 12], liq[k + 13], liq[k + 14])
	# a stream's landing is told as at most 0.0012 ([WorkPhysics]'s `hit`)
	return {} if best <= 1e-5 else {"flow": clampf(best / 0.0012, 0.0, 1.0), "at": at}


## The physics among the work's members ([WorkPhysics]; null: none).
func _physics() -> WorkPhysics:
	for m in work.members:
		if m is WorkPhysics:
			return m
	return null


## How loud a hit is: [param v] m/s of a change in a piece's speed, a piece of [param weight], against [param against].
static func hit_level(v: float, weight: float, against: String) -> float:
	return SynthKinds.hit_level(Synth.sound("table", "hit"), v, weight, against)


## The two ears' gains for something at [param at] (the table's space): to the side it is on, at equal power.
static func _ears(at: Vector3) -> Vector2:
	return Synth.ears_in("table", at, Tables.ORIGIN.x)
