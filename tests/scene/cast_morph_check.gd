extends "res://tests/probe_case.gd"

## cast_morph_check - declared scenes that morph, and one that plays once, through the Director: a written board walked by its own
## schedule and animation steps over a made-up beat, nothing heard and nothing waited for.
##
##   tests/run_boot_probe.sh tests/scene/cast_morph_check.gd 120 --seed 11
##
## - eye, two_eyes, eye_prism, two_prisms, prism_swarm: each is swapped for the next at its hold with no blend, and the next
##   begins from what the last handed: the eye's color and gaze, then the same living bodies, one after the other, to the swarm's
##   lead.
## - A scene is warmed before it is up, and none of its track is spent there.
## - Two eyes begin as the one at the middle and end apart. Control: cut to from a prism, they are apart from the first.
## - A declared oneshot leaves when its track has played, and not before. Control: the same scene told to loop may leave before.

const DT := 1.0 / 30.0
const CHAIN := ["eye", "two_eyes", "eye_prism", "two_prisms", "prism_swarm"]
## A declared scene's name for the oneshot made here to stand in under, in this process alone.
const STAND_IN := "snowfall"

var _t := 0.0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Director.set_process(false)
	Spectrum.set_process(false)
	Spectrum.set_physics_process(false)
	_chain()
	_cut()
	_once(true)
	_once(false)
	Director._current.queue_free()
	Director._current = null
	print("cast_morph_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(1 if _fails > 0 else 0)


## The show begun on the entries [param sequence].
func _show(sequence: Array) -> void:
	if Director._current != null:
		Director._current.queue_free()
	Director.clear_storyboard()
	_t = 0.0
	_step()
	_ok(Director.load_board(Storyboard.from_data({"loop": false, "sequence": sequence}, "this test")), "the board loads")
	Director.attach(self)


## One frame of the show: the song's, then the Director's schedule and animation.
func _step(drive := false) -> void:
	_t += DT
	var f := AudioFeatures.new()
	f.energy = 0.5
	f.beat = 1.0 if fmod(_t, 0.5) < DT else 0.0
	f.time = _t
	f.bands.resize(AudioFeatures.BAND_COUNT)
	f.bands.fill(0.4)
	Spectrum.current = f
	if drive:
		Director._tick_schedule(DT)
		Director._tick_animation(DT)


func _cast() -> CastLayer:
	return Director._current.layers[0] as CastLayer


## Plays until the scene up is another, [param most] seconds at most: how long that took.
func _until_next(most: float) -> float:
	var was := Director._current
	var began := _t
	while Director._current == was and _t - began < most:
		_step(true)
	return _t - began


func _chain() -> void:
	var sequence: Array = []
	for i in CHAIN.size():
		sequence.append({"scene": CHAIN[i], "hold": 3.0, "seed": 40 + i})
	_show(sequence)
	var up: PackedStringArray = [Director._current.scene_name]
	var morphs := 0
	var left := {}
	var bodies: Array = []
	for i in CHAIN.size() - 1:
		for j in roundi(3.0 / DT) - 3:
			_step(true)
		var last := _cast()
		var handed := last.morph_payload()
		if i == 0:
			left = {"hue": handed["hue"], "size": handed["size"], "gaze": handed["gaze"]}
		elif i == 1:
			bodies = [(handed["left"] as Cast.Actor).body]
		elif i >= 2:
			bodies.append((handed["blue"] as Cast.Actor).body)
		_until_next(1.0)
		up.append(Director._current.scene_name)
		morphs += 0 if Director._transitioning else 1
		var now := _cast()
		_ok((Director._current.get("_play") as ScenePlay).error.is_empty() and now._arrived and now._played <= 2.0 * DT,
			"%s grows out of %s, its track at its start" % [CHAIN[i + 1], CHAIN[i]])
		match CHAIN[i + 1]:
			"two_eyes":
				var a := now.acts.actor("left")
				var b := now.acts.actor("right")
				_ok(absf(a.pos.x - b.pos.x) < 0.05 and is_equal_approx(a.get_param("hue"), left["hue"])
					and absf(a.scale - float(left["size"])) < 0.02 and is_equal_approx(b.get_param("hue"), left["hue"])
					and (a.body as DiscBall).aim.distance_to(left["gaze"]) < 0.15,
					"...both the one eye, at the middle, in its color and size, looking its way")
			"eye_prism":
				_ok(now.acts.actor("eye").body == bodies[0], "...the left eye living on")
			"two_prisms":
				_ok(now.acts.actor("blue").body == bodies[1] and not now.acts.flashes.is_empty()
					and is_equal_approx(now.acts.actor("blue").hue, (handed["blue"] as Cast.Actor).hue),
					"...the prism living on in its color, the red one bursting in")
			"prism_swarm":
				_ok((now.acts.actor("swarm") as Cast.SwarmActor)._blue[0] == bodies[2], "...that prism leading the swarm")
	_ok(up == PackedStringArray(CHAIN) and morphs == CHAIN.size() - 1, "each is swapped for the next with no blend (%s)"
		% ", ".join(up))


func _cut() -> void:
	_show([{"scene": "eye", "hold": 3.0, "seed": 40}, {"scene": "two_eyes", "hold": 3.0, "seed": 41}])
	_until_next(4.0)
	for j in roundi(2.6 / DT):
		_step(true)
	var apart := _cast().acts.actor("right").pos.x - _cast().acts.actor("left").pos.x
	_ok(apart > 0.5, "grown out of the one eye, two end apart (%.2f)" % apart)
	_show([{"scene": "prism", "hold": 1.0, "seed": 40}, {"scene": "two_eyes", "hold": 3.0, "seed": 41}])
	_until_next(2.0)
	var first := _cast().acts.actor("right").pos.x - _cast().acts.actor("left").pos.x
	_ok(not _cast()._arrived and is_equal_approx(first, apart), "control: cut to from a prism they are apart from the first")


## A scene of three seconds made here, [param once] or not.
func _once(once: bool) -> void:
	var held := GhostScene.declaration_named(STAND_IN)
	GhostScene._declarations[STAND_IN] = {"label": "Once", "blurb": "This test's scene.", "framing": "plane", "view": false,
		"tables": {"boards": {"blurb": "A prism that grows for three seconds.", "rows": [{"cast": [{"id": "p", "kind": "prism"}],
			"track": {"nominal": 3, "spans": [{"from": 0, "to": 3, "action": "ramp", "args": {"param": "scale", "to": 0.6}}]}}]}},
		"steps": [{"let": "board", "pick": "boards"}, {"layer": "cast", "set": {"board": {"of": "board"}, "once": once}}]}
	_show([{"scene": STAND_IN, "min_hold": 0.5, "max_hold": 9.0, "exit": "beat", "seed": 5},
		{"scene": "eye", "hold": 3.0, "seed": 40}])
	while _t < 1.0:
		_step(true)
	var early := Director._ready_to_exit(Director._current.exit_spec)
	if once:
		var ran := 1.0 + _until_next(12.0)
		_ok(not early and Director._current.scene_name == "eye" and _t >= 3.0 and _t < 9.0,
			"a declared oneshot leaves once its track has played, on a beat (%.1f s)" % ran)
	else:
		_ok(early, "control: told to loop it may leave once its least hold is past, its track half played")
	GhostScene._declarations[STAND_IN] = held
