extends SceneTree

## Test for a voiced cartoon ([AnimationPart]): the Animation format made from its definition and mounted on a small stage, its
## cast Ann, the made rig of tests/stage/puppet_fixture.gd handed in, and Bo, the made paper doll of tests/stage/doll_fixture.gd
## found where his name points (both made in a scratch folder, nothing read from the library), before a made 3:2 set, and the
## words of Ann's long line and Bo's answer handed as a reading's are.
##
## - A CARTOON WITH NO CAST SAYS SO: no characters on the Reference card, a line says where to add them.
## - A CHARACTER WITH A PAPER DOLL IS PLAYED BY IT: Bo's doll stands for him, and his keys are a doll's -
##   where each hand is put, which drawing each hand shows (CONTROL: Ann, a rigged drawing, has neither).
## - THE KEYS ARE A WORKER'S: the first frame after the words starts them away from the app's thread, the show held while
##   they are made, and a later one takes them and lets the show go on; more words heard, they are made again. A render
##   makes them on its first frame, on its own thread.
## - THE STAGE IS THE KEYS': Ann stands left of Bo; Bo, a step back, is drawn first. While the group shot is up the frame holds
##   both; close on Ann well into her line, the set is drawn bigger and Ann is a little left of the middle, the room on the side
##   of Bo, whom she talks to.
## - THE FRAME NEVER SHOWS PAST THE SET, sampled across the show (CONTROL: the set's own picture is narrower than the frame, so
##   the group shot is held in from the set's whole height).
## - NO STATE: a moment drawn after a seek back is drawn as it was the first time.
## - KEY POSES CUT WHILE IT PLAYS TAKE A CHARACTER'S PLACE: Bo's poses cut in his folder, his doll gives way to them and the keys
##   are made again (CONTROL: Ann's puppet is untouched).
##
##     godot --headless --path . --script tests/world/animation_part_check.gd

const PuppetFixture := preload("res://tests/stage/puppet_fixture.gd")
const DollFixture := preload("res://tests/stage/doll_fixture.gd")
const AREA := Vector2(320, 180)
const SET := Vector2(1536, 1024)


class Holding extends ShowFeed:
	var held := {}

	func wait_for(who: String, on: bool) -> void:
		held[who] = on


class Subs extends RefCounted:
	var words: Array = []
	var phones: Array = []
	var t := 0.0
	var document := {}

	func now() -> float:
		return t


var _fails: Array = []


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(AREA)
	root.add_child(vp)
	var part := Format.make("animation").part_by("animation") as AnimationPart
	_check(part != null, "the Animation format is made of its part")
	if part == null:
		_end()
		return
	part.format.feed = Holding.new()
	part.away_in_tests = true
	part.format.mount(vp)
	var subs := Subs.new()
	part.format.bind_captions(subs)
	part.took_document({}, PackedStringArray([References.KEY]))
	part.advance(null, 0.016, 1.0)
	_check(part._note.visible and part._note.text.contains("Reference card"), "a cartoon with no cast says where to add them")

	var refs := {"entries": [
		{"id": "character_a", "kind": "character", "title": "Ann", "text": "Tall."},
		{"id": "character_b", "kind": "character", "title": "Bo", "text": "Short."},
		{"id": "place_a", "kind": "place", "title": "The mill", "text": "Stone."}]}
	part.took_document({References.KEY: refs}, PackedStringArray([References.KEY]))
	var scratch := DirAccess.create_temp("ghost-animation-part-check")
	var dir := scratch.get_current_dir().path_join("ann")
	PuppetFixture.make(dir)
	var rig := PuppetRig.read_now(dir)
	var kp := KeyPuppet.new(rig)
	part._puppets["ann"] = kp
	part._cast_layer.add_child(kp.build())
	var bo_dir := scratch.get_current_dir().path_join("bo")
	DollFixture.make(bo_dir)
	Doll.read_now(bo_dir.path_join(Doll.DIR))
	part._names["bo"] = bo_dir
	var img := Image.create(int(SET.x), int(SET.y), false, Image.FORMAT_RGBA8)
	img.fill(Color(0.5, 0.6, 0.4))
	part._set_tex = ImageTexture.create_from_image(img)
	part._back.texture = part._set_tex
	part._set_file = "a set"
	part._look()
	part._looked_ms = Time.get_ticks_msec() + 3600000
	_check(part._puppets.get("bo") is DollPuppet and part._puppets.get("ann") is KeyPuppet,
		"Bo's paper doll stands for him, Ann's rigged drawing for her")

	_say(subs, "Ann", 1.0, 12)
	_say(subs, "Bo", 5.4, 8)
	part.advance(null, 0.016, 1.0)
	_check(part._task >= 0 and part._keys == null, "the first frame after the words starts the keys on a worker")
	_check(bool((part.format.feed as Holding).held.get(AnimationPart.WAIT_FOR, false)), "the show is held while they are made")
	_settle(part)
	_check(part._keys != null and part._keys.errors.is_empty(), "a later frame takes them: %s"
		% [part._keys.errors if part._keys != null else "none"])
	_check(not bool((part.format.feed as Holding).held.get(AnimationPart.WAIT_FOR, true)), "and the show goes on")
	var made := part._made_for
	var bo_keys: Dictionary = part._keys._cast.get("bo", {}) if part._keys != null else {}
	var ann_keys: Dictionary = part._keys._cast.get("ann", {}) if part._keys != null else {}
	_check(bo_keys.has("at.hand_l") and bo_keys.has("draw.hand_l") and bo_keys.has("draw.hand_r"),
		"Bo's keys are a doll's: where each hand is put, each hand's drawing")
	_check(not ann_keys.is_empty() and not ann_keys.has("at.hand_l") and not ann_keys.has("draw.hand_l"),
		"CONTROL: Ann's, a rigged drawing's, have neither")

	subs.t = 0.8
	part.advance(null, 0.016, 1.0)
	var ann := (part._puppets["ann"] as StagePuppet).node
	var bo := (part._puppets["bo"] as StagePuppet).node
	var at_ann := part._root.transform * ann.position
	var at_bo := part._root.transform * bo.position
	_check(at_ann.x < at_bo.x, "Ann stands left of Bo (%.0f, %.0f)" % [at_ann.x, at_bo.x])
	_check(bo.get_index() < ann.get_index(), "Bo, a step back, is drawn first")
	_check(at_ann.x > 0.0 and at_bo.x < AREA.x, "the group shot holds both")
	var group_k := part._root.scale.x
	subs.t = 3.5
	part.advance(null, 0.016, 1.0)
	at_ann = part._root.transform * ann.position
	_check(part._root.scale.x > group_k * 1.5 and at_ann.x < AREA.x * 0.5 and at_ann.x > AREA.x * 0.3,
		"close on Ann into her line: drawn %.1fx bigger, Ann a little left of the middle, the room on Bo's side (%.0f of %.0f)"
		% [part._root.scale.x / group_k, at_ann.x, AREA.x])

	var inside := true
	for i in 120:
		subs.t = float(i) * 0.1
		part.advance(null, 0.016, 1.0)
		var k := part._root.scale.x
		var p := part._root.position
		inside = inside and p.x <= 0.01 and p.y <= 0.01 and p.x + SET.x * k >= AREA.x - 0.01 and p.y + SET.y * k >= AREA.y - 0.01
	_check(inside, "the frame never shows past the set")
	_check(group_k * SET.y > AREA.y * 1.05, "CONTROL: a set narrower than the frame holds the group shot in from its height")

	subs.t = 6.0
	part.advance(null, 0.016, 1.0)
	var first := _drawn(part)
	subs.t = 9.0
	part.advance(null, 0.016, 1.0)
	subs.t = 6.0
	part.advance(null, 0.016, 1.0)
	_check(_drawn(part) == first, "a moment drawn after a seek back is drawn as it was")

	_say(subs, "Ann", 9.5, 4)
	part.advance(null, 0.016, 1.0)
	_settle(part)
	_check(part._made_for != made, "more words heard, the keys are made again")

	# KEY POSES CUT WHILE IT PLAYS TAKE A CHARACTER'S PLACE
	var ann_was: Variant = part._puppets.get("ann")
	_poses(bo_dir.path_join(PoseBank.DIR))
	PoseBank.read_now(bo_dir.path_join(PoseBank.DIR))
	var keyed := part._made_for
	part._poses_cut(ProjectSettings.globalize_path(PoseBank.folder_of(bo_dir).path_join(PoseBank.FILE)))
	part._look()
	part._looked_ms = Time.get_ticks_msec() + 3600000
	_check(part._puppets.get("bo") is CelPuppet, "Bo's key poses, cut while he plays, take his doll's place")
	_check(part._puppets.get("ann") == ann_was, "CONTROL: Ann's puppet is untouched")
	part.advance(null, 0.016, 1.0)
	_settle(part)
	_check(part._made_for != keyed and part._keys != null and part._keys.errors.is_empty(), "and the keys are made again")

	# a render's: the keys made on the first frame, on its own thread
	var vp2 := SubViewport.new()
	vp2.size = Vector2i(AREA)
	root.add_child(vp2)
	var now := Format.make("animation").part_by("animation") as AnimationPart
	now.format.feed = Holding.new()
	now.format.mount(vp2)
	now.format.bind_captions(subs)
	now.took_document({References.KEY: refs}, PackedStringArray([References.KEY]))
	now._looked_ms = Time.get_ticks_msec() + 3600000
	now.advance(null, 0.016, 1.0)
	_check(now._keys != null and now._task < 0, "a render makes them on the first frame, on its own thread")

	part.format.release()
	now.format.release()
	vp.queue_free()
	vp2.queue_free()
	_end()


# Key poses made at [param folder]: one standing painting and no stickers.
func _poses(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder.path_join("cels"))
	var img := Image.create_empty(40, 100, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.6, 0.4, 0.3))
	img.save_png(folder.path_join("cels/stand.png"))
	var bank := {"tall": 90, "cels": {"stand": {"image": "cels/stand.png", "ground": [20, 95],
		"head": {"at": [20, 15], "up": [0, -1], "size": 10}, "face": {"at": [20, 15], "scale": 0.5, "turn": 0.0, "fits": false}}},
		"face": {"anchor": [10, 10], "stickers": {}}}
	FileAccess.open(folder.path_join(PoseBank.FILE), FileAccess.WRITE).store_string(JSON.stringify(bank))


# Frames stepped until the part has taken what its worker made (never waited on here: its task is the part's).
func _settle(part: AnimationPart) -> void:
	for i in 3000:
		if part._task < 0:
			return
		OS.delay_msec(2)
		part.advance(null, 0.016, 1.0)


# [param n] words by [param who] from [param at], each a closed lip and an open vowel.
func _say(subs: Subs, who: String, at: float, n: int) -> void:
	var t := at
	for i in n:
		var t0 := t
		for s: String in ["m", "a"]:
			var d := 0.06 if s == "m" else 0.18
			subs.phones.append({"p": s, "t0": t, "t1": t + d})
			t += d
		subs.words.append({"text": "ma", "t0": t0, "t1": t, "speaker": who})
		t += 0.06


func _drawn(part: AnimationPart) -> String:
	var out := [part._root.transform]
	for k: String in part._puppets:
		_nodes((part._puppets[k] as StagePuppet).node, out)
	return str(out)


# Every node under [param n] as drawn: where it is, whether it shows, and its picture.
func _nodes(n: Node, out: Array) -> void:
	if n is Node2D:
		out.append([n.name, (n as Node2D).transform, (n as Node2D).visible, n.get(&"texture")])
	for c in n.get_children():
		_nodes(c, out)


func _end() -> void:
	if _fails.is_empty():
		print("animation_part_check: ALL OK")
		quit(0)
	else:
		for f in _fails:
			print("animation_part_check: FAIL  " + f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		_fails.append(what)
