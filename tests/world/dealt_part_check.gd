extends SceneTree

## Test for things dealt in a format of any kind ([DealtPart]): a definition of two parts - a world, and what is dealt in it -
## with no table, no light and nobody of its own to plan it, handed what is dealt ([Dealt]) as any show's plan hands it. Square
## slips of paper (tests/fixtures/dealt/slips.json) are the fixture; a table's cards stand in the same two parts beside them.
##
## - THE SLIPS: a heap mixed by cuts, three turned up at once in a row, face up, each where it was given; the heap is three
##   shorter. No page and no hollow thing is made (CONTROL: the cards, kept in a box of the set, lie in it and make a page).
## - THEY ARE ASKED THROUGH THE FORMAT: what lies at a point (a slip, the heap, nothing beside them) and the moments a burst can
##   mark, by the names their row gives them (CONTROL: the cards' names are others).
## - NO STATE: a moment posed after a later one is posed as it was.
##
##     godot --headless --path . --script tests/world/dealt_part_check.gd

const SLIPS := "res://tests/fixtures/dealt/slips.json"

var _fails := 0
var _formats: Array[Format] = []


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	_fails += 0 if cond else 1


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	_slips()
	_cards()
	for f in _formats:
		f.release()
	print("dealt_part_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


## A format of two parts, dealing as row [param of] says, mounted on a small stage.
func _stood(of: String, more: Array = []) -> Format:
	var vp := SubViewport.new()
	vp.size = Vector2i(160, 90)
	vp.own_world_3d = true
	root.add_child(vp)
	var f := Format.assemble({"label": "Dealt alone", "parts": [{"part": "world"}] + more
		+ [{"part": "dealt", "settings": {"of": of}}]})
	f.mount(vp)
	_formats.append(f)
	return f


## Three of them given, off a pile of [param many] at [param at].
func _given(f: Format, many: int, at: Vector3, size: Vector2) -> Dealt:
	var g: Dealt = f.asked("to_deal")
	g.seed = 31
	g.eye = Transform3D(Basis(Vector3.RIGHT, -0.9), Vector3(0.0, 0.6, 0.5))
	g.prints[""] = PrintedCard.new(PrintedCard.row_of("card"), {}, size)
	g.backs[""] = "back.png"
	g.left[""] = []
	for k in 3:
		var one := Dealt.Thing.new()
		one.says = {"key": "s%d" % k, "name": "Slip %d" % (k + 1)}
		one.picture = "slip_%d.png" % k
		g.things.append(one)
		g.places.append({"pos": Vector3(-0.1 + 0.1 * float(k), 0.0, 0.05), "yaw": 0.0})
	g.pile.count = many
	for i in many + 1:
		g.pile.off_true.append(Vector3.ZERO)
	g.pile.middle = at
	g.pile.side = at
	g.pile.far = at
	g.picture = func(_path: String) -> Texture2D: return null
	g.picture_key = func(_path: String) -> Vector2: return Vector2.ZERO
	return g


func _slips() -> void:
	var f := _stood(SLIPS)
	var g := _given(f, 12, Vector3(0.3, 0.0, 0.0), Vector2(0.05, 0.05))
	g.source = "heap"
	g.piled = true
	f.asked("dealt_made", [g])
	_ok(f.asked("stands_in_air", []) == [], "nothing is stood for them")
	f.asked("dealt_round", [6.0, GroupLaws.Worked.LAZILY])
	f.asked("dealt_pictures", ["res://nowhere"])
	g.acts = [{"a": {"kind": "mix"}, "t0": 0.0, "s": 1.0}, {"a": {"kind": "turn", "slip": 1, "last": 3}, "t0": 6.0, "s": 1.0},
		{"a": {"kind": "done"}, "t0": 9.0, "s": 1.0}]
	var part := f.part_by("dealt") as DealtPart
	var still := _poses(f, part, 5.9)
	var stirred := false
	for t in range(1, 50):
		stirred = stirred or str(_poses(f, part, float(t) * 0.1)) != str(still)
	_ok(stirred and part.dealt.mixes.links.all(func(m: GroupLaws.Link) -> bool: return m.kind == "cut"), "the heap is mixed, by cuts alone")
	f.asked("pose_dealt", [5.9])
	_ok(part.things.all(func(m: MeshInstance3D) -> bool: return not m.visible) and part.pile.all(func(m: MeshInstance3D) -> bool: return m.visible),
		"none is seen until it is taken, and the heap is whole")
	f.asked("pose_dealt", [6.4])
	_ok(part.things.all(func(m: MeshInstance3D) -> bool: return m.visible), "the three are on their way at once")
	var down := _poses(f, part, 8.5)
	var lies := true
	for k in 3:
		var xf := part.things[k].transform
		lies = lies and Vector2(xf.origin.x, xf.origin.z).distance_to(Vector2(g.places[k]["pos"].x, g.places[k]["pos"].z)) \
			< 0.002 \
			and xf.basis.is_equal_approx(Dealt.FACE_UP)
	_ok(lies, "each lies where it was given, its face up, in a row")
	_ok(part.pile.filter(func(m: MeshInstance3D) -> bool: return m.visible).size() == 9, "the heap is three shorter")
	_ok(part.page == null and part.kept_in == null, "no page goes beside them and nothing holds them")
	_ok(float(f.asked("covered", [Vector2(0.0, 0.05), 8.5, 0.0])) > 0.0
		and float(f.asked("covered", [Vector2(0.3, 0.0), 8.5, 0.0])) > 0.0
		and float(f.asked("covered", [Vector2(0.0, -0.3), 8.5, 0.0])) == -INF,
			"a slip and the heap cover what is under them, and nothing else is covered")
	var marks: Dictionary = f.asked("dealt_moments")
	_ok((marks["mixed"] as Array).size() == 1 and (marks["turned_up"] as Array).size() == 3 and not marks.has("shuffle"),
		"their moments go by their own names (%s)" % ", ".join(marks.keys()))
	_poses(f, part, 12.0)
	_ok(str(_poses(f, part, 8.5)) == str(down) and str(_poses(f, part, 5.9)) == str(still), "a moment posed again is as it was")


func _poses(f: Format, part: DealtPart, t: float) -> Array:
	f.asked("pose_dealt", [t])
	return (part.things + part.pile).map(func(m: MeshInstance3D) -> Array: return [true, m.transform] if m.visible else [false])


## The control: cards kept in an open box, a thing of a listed set like another, one of them held up.
func _cards() -> void:
	var f := _stood("cards", [{"part": "set", "settings": {"things": [
		{"key": "box", "prop": "card_box", "told": {"wide": 11, "deep": 17, "tall": 9}, "at": [0.35, 0.0, 0.0]}]}}])
	var g := _given(f, 0, Vector3(0.3, 0.0, 0.0), Vector2(0.07, 0.12))
	g.source = "box"
	g.hollow = true
	f.asked("dealt_made", [g])
	var part := f.part_by("dealt") as DealtPart
	(f.part_by("set") as SetPart).restand({})
	_ok(part.kept_in != null and part.dealt.out.kept.taken.size() == 3 and (f.asked("stands_in_air", []) as Array).size() == 1,
		"control: cards kept in a box of the set lie in it, each waiting there")
	f.asked("dealt_round", [INF, GroupLaws.Worked.LAZILY])
	g.acts = [{"a": {"kind": "open"}, "t0": 0.0, "s": 1.0}, {"a": {"kind": "draw", "card": 1}, "t0": 2.0, "s": 1.0}]
	f.asked("pose_dealt", [12.0])
	_ok(part.page != null and part.page.visible, "control: a page goes beside the one held up")
	var marks: Dictionary = f.asked("dealt_moments")
	_ok((marks["reveal"] as Array).size() == 1 and not marks.has("turned_up"), "control: their moments go by other names")
