extends "res://tests/check_case.gd"

## dispatch_audit_check - the Dispatch desk's show audited ([ShowAudit], sampled by [RigSamples]): a fixture night that calls,
## texts, lifts the mug and picks up the tablet ([constant NIGHT]), read at a steady voice and driven over its whole time
## headless, 30 frames a second. It holds:
##
## - the desk answers the audit ([LaidTopPart]): every thing on it and every phone sampled, the eye its
##   camera; a phone held while at the ear, read or on its way, the mug while lifted, the tablet while carried, and nothing held
##   before the first of them (control: a plain node gives no frame);
## - the fixture night breaks none of [constant HELD];
## - each phone's moves follow one another, none begun before the one before it is done, and the tablet lying tucked under the
##   radar's edge on this desk is slid out before it is lifted (control: lifted straight up there, it meets the edge);
## - controls that must fail, laid over the same frames: the mug lowered into the desk while it is lifted is found (`through`), a
##   phone held still at the ear is found (`still`), and the night played twice as fast is found too fast (`speed`).
##
## With `--note <note .md>` (after `--`), a real note read at the same steady voice instead: its findings said, nothing held (a
## probe).
##
##   godot --headless --path . --script tests/legacy/bespoke/dispatch_audit_check.gd

## The fixture night.
const Desk := preload("res://tests/legacy/bespoke/dispatch_kit.gd")
const NIGHT := """<!-- speaker: Control -->

One two three four five six, the quiet hours again tonight, and nobody on the line.

<!-- call: AISLE -->

<!-- speaker: Aisle -->

Aisle here, standing by the coffee, and nothing is moving at all yet.

<!-- speaker: Control -->

Good. Stay where you are and keep your eyes on the door for me.

<!-- /call -->

<!-- lift: mug -->

A long sip, and the room is quiet again for a little while now.

<!-- text: VAN | on the corner -->

He says he is on the corner, and the light there is out again tonight.

<!-- tablet -->

```page
url: a.example

# A Site

One two three four five, and the corner with its light out.
```

Let me look at what it says about the corner and the light tonight.

<!-- /tablet -->

That is all for now, and the night goes on without him for a while.
"""
## The rules the fixture night holds.
const HELD := ["through", "eye", "speed", "accel", "reverse", "pop", "still", "unison"]
## How far the mug is lowered into the desk in the control (m).
const SUNK := 0.03
const RATE := 30.0


## A feed whose clock the test drives.
class DrivenFeed extends ShowFeed:
	var at := 0.0

	func show_time() -> float:
		return at

	func wait_for(_who: String, _on: bool) -> void:
		pass


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var note := String(args[args.find("--note") + 1]) if args.find("--note") >= 0 and args.find("--note") + 1 < args.size() \
		else ""
	var body: String = NIGHT if note.is_empty() else String(FrontMatter.split(FileAccess.get_file_as_string(note))["body"])
	var st := SubViewport.new()
	st.size = Vector2i(320, 180)
	st.own_world_3d = true
	root.add_child(st)
	var md: Desk = Desk.made()
	var feed := DrivenFeed.new()
	md.feed = feed
	md.format.mount(st)
	(md.script() as ScriptPart).load_note(body, {"seed": 3})
	(md.script() as ScriptPart).now = 0.0
	var words := SteadyVoice.words(ScriptWalk.read(body, {}, {}, "dispatch"), 0.32)
	md.format.take_words(words)
	for i in 600:
		md.format.advance(null, 0.0, 1.0)
		if md.top != null:
			break
		await process_frame
	var plain := Node.new()
	_ok(md.top != null and RigSamples.answers(md.format) and RigSamples.new().frame(plain, 0.0).is_empty(),
		"the desk stands and answers the audit (control: a plain node does not)")
	plain.free()
	if md.top == null:
		_end(st)
		return
	var end: Variant = float((words[words.size() - 1] as Dictionary)["t1"]) + (md.spine() as SpinePart).state.after_last() + 2.0
	var samples := RigSamples.new()
	var audit := ShowAudit.new()
	var frames: Array = []
	var first_held := INF
	var first_act := INF
	for i in (md.script() as ScriptPart).acts.size():
		if String(((md.script() as ScriptPart).acts[i] as Dictionary)["kind"]) in ["call", "text", "lift", "tablet"] \
			and (md.script() as ScriptPart).t0[i] < INF:
			first_act = minf(first_act, (md.script() as ScriptPart).t0[i])
	var held_kinds := {}
	var n := int(ceil(end * RATE))
	for i in n + 1:
		var t := float(i) / RATE
		feed.at = t
		md.format.advance(null, 1.0 / RATE, 1.0)
		var f := samples.frame(md.format, t)
		audit.add(f)
		frames.append(f)
		for k: Variant in (f.get("things", {}) as Dictionary):
			var d: Dictionary = f["things"][k]
			if bool(d["held"]):
				first_held = minf(first_held, t)
				held_kinds[String(d["kind"])] = true
	print(audit.report())
	if not note.is_empty():
		_end(st)
		return
	var things: Dictionary = (frames[0] as Dictionary).get("things", {})
	_ok(things.has("mug") and things.has("tablet") and things.has("phone AISLE") and things.has("phone VAN")
		and (frames[0] as Dictionary).has("eye"),
		"every thing on the desk and every phone is sampled, the eye its camera (%d things)" % things.size())
	_ok(held_kinds.has("phone") and held_kinds.has("mug") and held_kinds.has("tablet") and first_held >= first_act - 0.01,
		"a phone, the mug and the tablet are each held while a hand has them, nothing before the first act (%.1f s, the first act %.1f s; held %s)"
			% [first_held, first_act, str(held_kinds.keys())])
	for rule: Variant in HELD:
		var found := audit.of(rule)
		_ok(found.is_empty(), "the night breaks no `%s`%s" % [rule, "" if found.is_empty() else ": " + str(found.slice(0, 3))])
	var overlaps := 0
	var free := {}
	for mv in (md.phones() as HandsetPart).moves():
		overlaps += int(mv.t0 < float(free.get(mv.thing, -INF)) - 0.001)
		free[mv.thing] = mv.ends()
	var lies: Transform3D = md.top.taken.home
	var drawn := md.top.taken.drawn()
	var tucked := not md.top.on.slab_clear(md.top.taken.body, lies, [lies.translated(Vector3.UP * 0.03)],
		float((Desk.recipe()["tablet"] as Dictionary)["gap"]),
		["tablet"], false)
	_ok(overlaps == 0 and (md.phones() as HandsetPart).moves().size() >= 5 and tucked
		and not drawn.origin.is_equal_approx(lies.origin)
		and md.top.taken.clear(drawn, md.top.taken.route(drawn)),
		"each phone's moves follow one another (%d moves, %d begun early), and the tablet tucked under an edge is slid out %.1f cm before it is lifted (the control: lifted straight up, it meets the edge: %s)"
			% [(md.phones() as HandsetPart).moves().size(), overlaps, drawn.origin.distance_to(lies.origin) * 100.0,
				tucked])
	# controls: the same frames with the mug lowered into the desk while held, a phone at the ear held still, and all of it twice
	# as fast
	var sunk := ShowAudit.new()
	var frozen := ShowAudit.new()
	var hurried := ShowAudit.new()
	var ear_xf := {}
	for f: Variant in frames:
		var fs: Dictionary = (f as Dictionary).duplicate(true)
		var mug: Dictionary = (fs["things"] as Dictionary).get("mug", {})
		if bool(mug.get("held", false)):
			mug["xf"] = (mug["xf"] as Transform3D).translated(Vector3.DOWN
				* (SUNK + (mug["xf"] as Transform3D).origin.y - (md.top.on.things["mug"] as Node3D).transform.origin.y))
		sunk.add(fs)
		var ff: Dictionary = (f as Dictionary).duplicate(true)
		var ph: Dictionary = (ff["things"] as Dictionary).get("phone AISLE", {})
		if bool(ph.get("held", false)):
			if ear_xf.is_empty():
				ear_xf["xf"] = ph["xf"]
			ph["xf"] = ear_xf["xf"]
		frozen.add(ff)
		var fh: Dictionary = (f as Dictionary).duplicate()
		fh["t"] = float(fh["t"]) * 0.5
		hurried.add(fh)
	_ok(not sunk.of("through").is_empty(), "the control: the mug lowered into the desk while lifted is found (%d through)"
		% sunk.of("through").size())
	_ok(not frozen.of("still").is_empty(), "the control: a phone held still at the ear is found (%d frozen)"
		% frozen.of("still").size())
	var phones_hurried := hurried.of("speed").filter(func(x: Dictionary) -> bool: return String((x["things"] as Array)[0]).begins_with("phone"))
	_ok(not phones_hurried.is_empty(), "the control: the night played twice as fast, its phones are found too fast (%d)"
		% phones_hurried.size())
	_end(st)


func _end(st: SubViewport) -> void:
	st.queue_free()
	print("dispatch_audit_check: %s (%d failure%s)" % ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	quit(1 if _fails > 0 else 0)
