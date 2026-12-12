extends "res://tests/probe_case.gd"

## set_flames_check - whatever burns on a set is lit and listed, whoever brought it ([SetFlames], [method SetPart.burning_of],
## [method Props.lights_of]). Every format whose definition mounts a `set` of its own is swept (data/formats/; the card table
## lights its own: tests/legacy/bespoke/table_light_check.gd, and lists it: tests/app/episode_props_check.gd), a kept candle of
## two wicks played into it every way that format takes a thing:
##
## - each role its definition writes (an episode's things, the studio's) and each thing of its generator's that a make can play:
##   mounted, the set says it burns, a flame stands on each of its wicks and it throws light;
## - the Props section that lists it says it throws light and burns, by the name the scene tunes it by: its share at 0 puts its
##   light out, back at 1 it burns again;
## - moved and hidden, its flames go with it, upright.
##
## Controls: the same candle with no wick burns nowhere and is listed nowhere; a thing that lights by a part's own `light` is
## listed, with no flicker.
##
##   tests/run_boot_probe.sh tests/world/set_flames_check.gd 560

const ROOT := "user://set_flames_check"
const CANDLE := {"name": "two wick candle", "parts": [
	{"name": "wax", "shape": "lathe", "profile": [[0, 0], [3, 0], [3, 8], [0, 8]], "material": "wax", "wicks": 2}]}
const WAX := {"wax": {"kind": "wax", "color": "#e8dcc0"}}


## A feed at a moment of its own.
class At extends ShowFeed:
	var now := 4.0

	func show_time() -> float:
		return now


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var was := Library.root
	Library.root = ROOT
	ThingLibrary.keep(CANDLE, WAX, "a candle")
	var bare: Dictionary = CANDLE.duplicate(true)
	bare["name"] = "unlit candle"
	(bare["parts"][0] as Dictionary).erase("wicks")
	ThingLibrary.keep(bare, WAX, "a candle with no wick")
	_judged(bare)
	var swept := 0
	for key: String in Format.REGISTRY:
		var spec := Format.part_settings(key, "set")
		if spec.is_empty() or String(spec.get("generator", "")) == "table":
			continue
		swept += 1
		await _format(key, spec)
	_ok(swept >= 7, "every format with a set is swept (%d)" % swept)
	await _listed()
	_copied()
	Library.root = was
	Files.remove_tree(ROOT)
	print("set_flames_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(0 if _fails == 0 else 1)


func _judged(bare: Dictionary) -> void:
	var lamp := {"parts": [{"parts": [{"shape": "ball", "light": {"energy": 1.0}}]}]}
	_ok(Props.lights_of(CANDLE) == {"burns": true} and Props.lights_of(lamp) == {"burns": false}
		and Props.lights_of(bare).is_empty() and Props.lights_of({}).is_empty(),
		"a flame throws light and burns, a part's light throws it and does not, a candle with no wick throws none (control)")
	var part: Dictionary = (Props.sanitize({"things": [CANDLE], "materials": WAX}, [])["things"] as Array)[0]["parts"][0]
	var lit := Props.flames_written(part)
	Props.unlit(part)
	_ok(lit == 2 and Props.flames_written(part) == 0, "a part put out asks for no flame")


## The Props card's section for a set's things lists each that throws light (control: none with no wick), and one of many - a
## desk's second thing - by the very name its set burns it by.
func _listed() -> void:
	for key: String in ["studio", "study"]:
		var role := "dressing" if key == "studio" else "desk_thing"
		var rows := WorldRows.for_note({"format": key})
		rows.choose(role, {"kept": "unlit candle"})
		rows.choose(role + "_2", {"kept": "two wick candle"})
		var props := WorldProps.new(rows)
		var lit := props.lit()
		_ok(lit.size() == 1 and String(lit[0]["key"]) == role + "_2" and bool(lit[0]["burns"])
			and String(lit[0]["name"]) == "two wick candle", "%s: its card lists the candle, burning, alone (%s)"
				% [key, str(lit)])
		props.settle()
		rows.free()
		var f := await _stood(key, role + "_2", "two wick candle")
		var burns := (f.world_set.get("burning", []) as Array).map(func(t: Dictionary) -> String: return t["key"])
		_ok(lit.size() == 1 and burns == [String(lit[0]["key"])], "%s: listed and burned by one name (%s)" % [key, str(burns)])
		_gone(f)


## A second thing of one make burns by its own wax, never the first's.
func _copied() -> void:
	var b := PropMakes.made("mug", {"kept": "two wick candle"}, 1)
	var rig := PropRig.new(b)
	var twin := rig.copy()
	var own := (twin.built["meshes"] as Array).all(func(m: Node) -> bool: return twin.node.is_ancestor_of(m))
	_ok(own and (twin.built["glows"] as Array)[0] != null and (twin.built["glows"] as Array)[0] != (b["glows"] as Array)[0],
		"a copy burns by its own meshes and wax")
	rig.node.free()
	twin.node.free()


## Format [param key] with the candle, then the candle with no wick, in each thing it can be played into.
func _format(key: String, spec: Dictionary) -> void:
	for role in _roles(key, spec):
		var f := await _stood(key, role, "two wick candle")
		var mine := _burning(f, role)
		var th: SetFlames.Thing = _thing(f, role)
		_ok(mine == 1 and th != null and th.flames.size() == 2 and _light(th) > 0.0,
			"%s: a candle played as %s burns, a flame on each wick (%d said to burn, %d flames)"
				% [key, role, mine, th.flames.size() if th != null else 0])
		if th != null:
			_tuned(f, key, role, th)
			_carried(f, key, role, th)
		_gone(f)
		var plain := await _stood(key, role, "unlit candle")
		_ok(_burning(plain, role) == 0 and _thing(plain, role) == null, "%s: control: with no wick, %s burns nowhere"
			% [key, role])
		_gone(plain)


## What of format [param key] a candle is played into: each thing its definition has an episode bring, and one its generator
## stands from the note's rows.
func _roles(key: String, spec: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for th: Dictionary in spec.get("things", []):
		if bool(th.get("asked", false)):
			out.append(String(th.get("role", th.get("key", ""))))
	match String(spec.get("generator", "")):
		"desk": out.append(DeskLook.KEPT)
		"dispatch": out.append("mug")
	return out


## Format [param key] mounted, prop [param kept] playing [param role] (its note's document as the cards write it), its set stood.
func _stood(key: String, role: String, kept: String) -> Format:
	var stage := SubViewport.new()
	stage.size = Vector2i(320, 180)
	stage.own_world_3d = true
	add_child(stage)
	var f := Format.make(key)
	f.mount(stage)
	f.feed = At.new()
	var choice := {role: {"kept": kept}}
	var parts := {"set": {"makes": choice}}
	var on_desk: Array = [DeskLook.KEPT + kept] if role == DeskLook.KEPT else []
	if role == DeskLook.KEPT:
		parts = {"desk_look": {"things": on_desk}}
	var subs: Subtitles = preload("res://src/show/subtitles.gd").new()
	subs.words = [{"text": "Hello.", "t0": 1.0, "t1": 1.4, "sentence": 0, "emph": 0, "speaker": ""}]
	subs.document = {"source": "Hello.", "title": "Flames", "format": {"use": key}, "parts": parts,
		"letter": {"things": on_desk}, "dispatch": {"seed": 3, "things": choice}}
	stage.add_child(subs)
	f.bind_captions(subs)
	for i in 240:
		f.advance(null, 1.0 / 30.0, 1.0)
		if f.world_rigs.keys().any(func(k: String) -> bool: return _plays(k, role)):
			break
		await get_tree().process_frame
	f.advance(null, 1.0 / 30.0, 1.0)
	return f


static func _plays(name: String, role: String) -> bool:
	return name.begins_with(DeskLook.KEPT) if role == DeskLook.KEPT else name == role


## How many of format [param f]'s things playing [param role] its set says burn.
func _burning(f: Format, role: String) -> int:
	return (f.world_set.get("burning", []) as Array).filter(func(t: Dictionary) -> bool:
		return _plays(String(t["key"]), role)).size()


## The thing playing [param role] as its format burns it - its set's own flames or its desk's - null where nothing burns it.
func _thing(f: Format, role: String) -> SetFlames.Thing:
	for flames in _flames_of(f):
		for th in flames.things:
			if _plays(th.candles[0].kind, role):
				return th
	return null


func _flames_of(f: Format) -> Array[SetFlames]:
	var out: Array[SetFlames] = [(f.part_by("set") as SetPart)._flames]
	for p in f.parts:
		var dressed: Variant = p.get("_desk")
		if dressed is DeskDress:
			out.append((dressed as DeskDress).light.flames)
		if p is DeskPart:
			out.append((p as DeskPart)._light.flames)
	return out


static func _light(th: SetFlames.Thing) -> float:
	var out := 0.0
	for cd in th.candles:
		out += cd.light.light_energy
	return out


## Its light put out and lit again by the name its set burns it by, as the Environment card writes it.
func _tuned(f: Format, key: String, role: String, th: SetFlames.Thing) -> void:
	var name := th.candles[0].kind
	for flames in _flames_of(f):
		flames.tune(Surroundings.sanitize({"lights": {name: 0.0}}))
		flames.tick(4.0)
	var out := _light(th)
	for flames in _flames_of(f):
		flames.tune(Surroundings.sanitize({}))
		flames.tick(4.0)
	_ok(out == 0.0 and _light(th) > 0.0, "%s: %s's share puts its light out, and lights it again (%s)" % [key, role, name])


## Moved, its flames stand on its wicks wherever its holders put it, upright; hidden, they are hidden with it.
func _carried(f: Format, key: String, role: String, th: SetFlames.Thing) -> void:
	var was := th.node.transform
	var before := th.flames[0].base
	th.node.transform = Transform3D(Basis(Vector3.RIGHT, 0.5) * was.basis, was.origin + Vector3(0.1, 0.05, 0.0))
	for flames in _flames_of(f):
		flames.tick(4.0)
	var frame := th.holder.get_parent_node_3d().global_transform
	var wick := frame.affine_inverse() * th.node.global_transform * th.wicks[0]
	var flat := Vector2(th.flames[0].base.x - wick.x, th.flames[0].base.z - wick.z).length()
	var up := th.flames[0].mesh.transform.basis.y.normalized().dot(Vector3.UP)
	th.node.visible = false
	for flames in _flames_of(f):
		flames.tick(4.0)
	_ok(before.distance_to(th.flames[0].base) > 0.05 and flat < 1e-4 and up > 0.9999 and not th.holder.visible,
		"%s: moved, %s's flames stand on its wicks, upright; hidden, they are hidden" % [key, role])
	th.node.visible = true
	th.node.transform = was


func _gone(f: Format) -> void:
	var stage := f.get_parent()
	stage.get_parent().remove_child(stage)
	stage.free()
