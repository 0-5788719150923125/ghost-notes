extends WorkMember
class_name WorkWriting

## WorkWriting - what is written on a set's sheets, a member of a format's work ([WorkMember], next/formats_as_data.md step 4),
## made and joined with the work by the member that wants it (the table's): each sheet's writes laid out in the order they are
## written (one write of words fitted to its sheet, more a page, [SheetWriting]), what each point points at found on its page, and
## the `pen` and `point` laws - a pen seen on the ink as it goes down, or by what it points at, leaning as a hand holds it. What
## is written is this member's (`_writing`), handed to the physics' twin as its own plan field ([method work_plan_state]).
##
## A pen a hand keeps holding through writes on one sheet (one write after another on its channel, nothing else taking it between)
## walks the desk pen's way through them ([PenWay], [SheetWay]): it settles beside what it wrote, settles further through a long
## wait, parks off the sheet's edge before the sheet moves, and reaches the next write's first stroke as its ink begins - walked
## on between the writes' acts ([method work_between], which the physics holds it by) and never brought again by the hand ([method
## work_held_on]). The writes keep the times the `beats` part gave their acts: the way is answered from them. Where another act
## takes the pen between two writes, the work holds and carries it as any tool.
##
## What it reads is the work's and what its members answer: what TeX laid out and the hand's seed ([method Work.ink]), and the
## physics' bend of a sheet ([WorkPhysics]).
##
## Test: tests/world/page_writing_check.gd, tests/world/page_ink_unit.gd.

## The engine it is a member of (weak: the work holds this as a member).
var work: Work:
	get:
		return null if _work_ref == null else _work_ref.get_ref() as Work
	set(v):
		_work_ref = null if v == null else weakref(v)
var _work_ref: WeakRef = null

## Sheet -> what is written on it ([method _order_writing]): one write's words, or a page of them, and once drawn their skin.
var _writing := {}
var _written_of := {}         # sheet -> its writing as a frame reads it ([Written], [method _written_view])


## A sheet's writing ([member _writing]) as a frame reads it ([method _written]): its channel and, once drawn, the material its
## words are shown through.
class Written:
	var wr: Dictionary = {}
	var ch := ""
	var mat: ShaderMaterial = null

## What the bake's twin ([method Work.twin]) is handed of this member's own, declared as [constant Work.PLAN_FIELDS] declares the
## engine's: the pages' layouts, made for the twin ([method pages_for_twin]).
const PLAN_FIELDS := {"_writing": ["bound", "rebuilt"]}


func _init(w: Work) -> void:
	work = w


## The laws it poses in the work ([WorkMember]): a pen on what it writes, a point at what it points to.
const WORK_LAWS := ["pen", "point"]
## A pen a hand keeps holding between writes ([SheetWay]): how fast its nib travels over the page from one to the next (meters a
## second) and the least that takes (seconds), as the desk's pen does; how far right of the sheet's edge it waits while the sheet
## moves (meters), and how far down the page (a share of its height).
const REACH_SPEED := 0.2
const REACH_EASE := 0.45
const PARK_OFF := 0.03
const PARK_DOWN := 0.3

## Each pen channel's ways ([SheetWay]): `{list (its entries as they were found), n, ways (entry -> [way, its write in it])}`,
## found again for each plan.
var _ways := {}
## The parts that are pens a hand writes with: posed every frame, as their way goes on between writes.
var _pens := {}


func work_laws() -> PackedStringArray:
	return PackedStringArray(WORK_LAWS)


## Where a pen is seen on the ink as it goes down, or one pointing by what it points at, leaning as a hand holds it - on a sheet
## that is written on; elsewhere where it was.
func work_pose(e: Dictionary, tau: float, d: float, T: float, from: Transform3D, x0: Transform3D, _q0: Vector3) -> Transform3D:
	var tr: Dictionary = e["track"]
	if String(tr["law"]) == "pen":
		var pose: Variant = _pen_pose(e, T, x0)
		return pose if pose != null else from
	var nib := _point_nib(tr, tau, d)
	if not nib.is_empty() and _writing.has(int(nib["sheet"])):
		return _held_by_tip(tr, nib, _point_nib(tr, tau - Pen.MOTION_DT, d), T, x0)
	return from


## A pen a hand keeps holding from write [param e] to [param next], the next on its channel: on its way between them ([SheetWay]).
func work_between(ch: String, e: Dictionary, next: Dictionary, t: float) -> Variant:
	if String((e["track"] as Dictionary)["law"]) != "pen" or String((next["track"] as Dictionary)["law"]) != "pen":
		return null
	var at := _way_of(e)
	if at.is_empty():
		return null
	var way: SheetWay = at[0]
	var i := int(at[1])
	if i + 1 >= way.entries.size() or not is_same(way.entries[i + 1], next):
		return null
	return _pen_pose(e, t, work._rest.get(ch, Transform3D.IDENTITY))


## A write after another on its sheet's way: the pen is there already, walked from the last.
func work_held_on(e: Dictionary) -> bool:
	if String((e["track"] as Dictionary)["law"]) != "pen":
		return false
	var at := _way_of(e)
	return not at.is_empty() and int(at[1]) > 0


## A plan made: the ways found again from its entries.
func work_planned() -> void:
	_ways = {}


func work_kept() -> bool:
	return true


func work_plan_fields() -> Dictionary:
	return PLAN_FIELDS


## This member's fields handed at [param when]: the pages made for the twin here.
func work_plan_state(when: Array) -> Dictionary:
	var out := Work.plan_values(self, PLAN_FIELDS, when)
	if out.has("_writing"):
		out["_writing"] = pages_for_twin()
	return out


## This member's fields of [param state] taken up by the twin's writer.
func work_adopt_plan(state: Dictionary) -> void:
	for f: Variant in state:
		if PLAN_FIELDS.has(f):
			set(f, state[f])


## The physics among the work's members ([WorkPhysics]; null: none).
func _physics() -> WorkPhysics:
	for m in work.members:
		if m is WorkPhysics:
			return m
	return null


## A write by a pen seen brings the pen with it: its nib on the ink as it goes down ([method _pen_nib]).
func work_more_tracks(act: Dictionary, kept: Array) -> Array:
	var out: Array = []
	for tr: Variant in kept:
		if String((tr as Dictionary)["law"]) == "write" and (tr as Dictionary).has("with"):
			var pen: Dictionary = _pen_track(act, tr as Dictionary)
			if not pen.is_empty():
				out.append(pen)
	return out


## Every act taken: what is written on each sheet laid out, and which parts are pens.
func work_acts_read() -> void:
	_order_writing()
	_ways = {}
	_pens = {}
	for a: Variant in work.acts:
		for t: Variant in (a as Dictionary)["tracks"]:
			if String((t as Dictionary).get("law", "")) == "pen" and (t as Dictionary).has("_wi"):
				_pens[int((t as Dictionary)["_wi"])] = true


## A sheet written on changes as its words are written, and a pen as it goes its way.
func work_restless(wi: int) -> bool:
	return _writing.has(wi) or _pens.has(wi)


## A sheet posed: the words written on it as far as the pen has got.
func work_pose_part(wi: int, t: float, _kept: float) -> void:
	if _writing.has(wi):
		_written(wi, t)


## Words written on sheet [param wi] ([SheetWriting]) as far as the pen has got at [param t] - drawn the first time any
## of them is.
func _written(wi: int, t: float) -> void:
	var wv := _written_view(wi)
	var got := float(work.value(wv.ch, t))
	if wv.mat == null:
		if got <= 0.0:
			return
		_draw_writing(wi, wv.wr)
		wv.mat = (wv.wr["node"] as MeshInstance3D).material_override as ShaderMaterial
	wv.mat.set_shader_parameter("written", got)


## Sheet [param wi]'s writing as a frame reads it ([Written]), made again when its writing is another.
func _written_view(wi: int) -> Written:
	var wr: Dictionary = _writing[wi]
	var wv: Written = _written_of.get(wi)
	if wv == null or not is_same(wv.wr, wr):
		wv = Written.new()
		wv.wr = wr
		wv.ch = "w%d:written" % wi
		if wr.has("node"):
			wv.mat = (wr["node"] as MeshInstance3D).material_override as ShaderMaterial
		_written_of[wi] = wv
	return wv


## The words of sheet [param wi] ([param wr], its writing) drawn, the first time any of them is: its node made, on its sheet,
## bent as the sheet is.
func _draw_writing(wi: int, wr: Dictionary) -> void:
	var wk: Dictionary = work.works[wi]
	if wr.has("page"):
		wr["node"] = SheetWriting.page_node((wk["w"] as Dictionary)["sheet"], wr["page"], Color.html(String(wr["ink"])))
	else:
		wr["node"] = SheetWriting.node((wk["w"] as Dictionary)["sheet"], String(wr["text"]), String(wr["hand"]),
			Color.html(String(wr["ink"])),
			int(work.ink().get("seed", 0)) + wi)
	(wk["node"] as Node3D).add_child(wr["node"])
	var physics := _physics()
	if physics != null and physics.bends(wi):
		var skin: Dictionary = physics.loose[int(physics._loose_of[wi])]["surface"]
		SheetWriting.conform(wr["node"], (wk["w"] as Dictionary)["sheet"], skin["vertices"], skin["triangles"],
			physics.loose_built(wi).affine_inverse())
	# Ink made after the sheet first appeared follows the same baked bend as its paper ([member WorkPhysics.sheet_bends]).
	if physics != null and physics.bends(wi) and physics.sheet_bends.has(wi):
		var built := physics.loose_built(wi) * work._world_of(wk["node"]).affine_inverse()
		var skin: Dictionary = physics.loose[int(physics._loose_of[wi])]["surface"]
		var bend := SheetBend.of(wr["node"], built * work._world_of(wr["node"]), physics.sheet_points(wi), skin)
		if bend != null:
			(physics.sheet_bends[wi] as Array).append(bend)


# --- building ---------------------------------------------------------------------------------

## What is written on each sheet, in the order it is written: the acts' writes taken a sheet at a time by
## beat, then as listed. One write of words is the sheet's alone, fitted to it ([method
## SheetWriting.node]); more than one, or a formula or a drawing, is a page ([method SheetWriting.page])
## - write K of N taking the sheet's `written` from K/N to (K+1)/N, and its picture made here, on the
## worker the set is built on, never on the frame that first shows it.
func _order_writing() -> void:
	for wr: Variant in _writing.values():
		if (wr as Dictionary).has("node") and is_instance_valid((wr as Dictionary)["node"]):
			((wr as Dictionary)["node"] as Node).queue_free()
	_writing = {}
	var ink := work.ink()
	var ink_doc: Dictionary = ink.get("doc", {})
	var ink_seed := int(ink.get("seed", 0))
	var order: Array = range(work.acts.size())
	order.sort_custom(func(a: int, b: int) -> bool:
		var ra := Work._beat_rank((work.acts[a] as Dictionary).get("beat"))
		var rb := Work._beat_rank((work.acts[b] as Dictionary).get("beat"))
		return ra < rb or (ra == rb and a < b))
	var on := {}
	var named := {}       # work -> the act that wrote each of its writes, in order
	var points: Array = []
	for i: Variant in order:
		for t: Variant in ((work.acts[i] as Dictionary)["tracks"] as Array):
			var tr: Dictionary = t
			if String(tr.get("law", "")) == "point":
				points.append([String((work.acts[i] as Dictionary)["name"]), tr])
			if String(tr.get("law", "")) == "write" and tr.has("_wi"):
				if not on.has(int(tr["_wi"])):
					on[int(tr["_wi"])] = []
					named[int(tr["_wi"])] = []
				(on[int(tr["_wi"])] as Array).append(tr)
				(named[int(tr["_wi"])] as Array).append(String((work.acts[i] as Dictionary)["name"]))
	for wi: Variant in on:
		var list: Array = on[wi]
		var n := list.size()
		for k in n:
			(list[k] as Dictionary)["value"] = float(k + 1) / float(n)
			# ...and which of the sheet's writes it is, for the pen that writes it ([method _pen_nib])
			(list[k] as Dictionary)["_sheet"] = int(wi)
			(list[k] as Dictionary)["_k"] = k
			(list[k] as Dictionary)["_n"] = n
		var first: Dictionary = list[0]
		var wr := {"text": first["text"], "hand": first["hand"], "ink": first["ink"]}
		# (...a page also wherever a pen seen writes, which follows the page's layout)
		if n > 1 or not WorkInk.item_of_track(first).is_empty() or list.any(func(t: Dictionary) -> bool: return t.has("with")):
			var items: Array = []
			var unset := 0
			for tr: Variant in list:
				# ...a line crossed out: the earlier write it names on this sheet, by its act
				if (tr as Dictionary).has("strike"):
					var target := (named[wi] as Array).find(String((tr as Dictionary)["strike"]))
					if target < 0 or target >= items.size():
						work.notes.append("%s: nothing written on it before is called \"%s\", so nothing is crossed out (its writes: %s)" % [
							String((work.works[wi] as Dictionary)["name"]), String((tr as Dictionary)["strike"]),
								", ".join(PackedStringArray(named[wi]))])
					items.append({"strike": target if target >= 0 and target < items.size() else -1})
					continue
				var it := WorkInk.item_of_track(tr as Dictionary)
				if it.is_empty():
					items.append({"text": String((tr as Dictionary)["text"]), "hand": String((tr as Dictionary)["hand"])})
					continue
				var rec := WorkInk.record_in(ink_doc, it)
				if rec.is_empty():
					unset += 1
					items.append({"text": " ", "hand": String((tr as Dictionary)["hand"])})
				else:
					items.append({"rec": rec})
			var sheet: Dictionary = ((work.works[wi] as Dictionary)["w"] as Dictionary)["sheet"]
			wr["page"] = SheetWriting.page(items, SheetWriting.room_of(sheet), ink_seed, ink_doc.get("fonts", {})
				if ink_doc.get("fonts") is Dictionary else {})
			var name := String((work.works[wi] as Dictionary)["name"])
			# (...none laid out at all is the ink step still to come, which is no fault: only what TeX refused is said)
			if unset > 0 and not ink_doc.is_empty():
				work.notes.append("%s: TeX could not set %d of its %d writes, so they are left blank - write them so they set"
					% [name, unset, n])
			if bool((wr["page"] as Dictionary)["shrunk"]):
				work.notes.append("%s: its %d writes run off the sheet, so they are written smaller to fit - write the rest on another sheet" % [name, n])
			var laid: Array = ((wr["page"] as Dictionary)["layout"] as Dictionary)["items"]
			for k in mini(laid.size(), (named[wi] as Array).size()):
				(laid[k] as Dictionary)["act"] = String(named[wi][k])
		_writing[wi] = wr
	# What each point points at, found on its page now the pages are laid ([method _point_nib]) - or said, while it can be put
	# right
	for pair: Variant in points:
		if (pair[1] as Dictionary).has("_ch") and not (pair[1] as Dictionary).has("_tip"):
			_tool_ends(pair[1] as Dictionary)
		var why := _find_pointed(pair[1] as Dictionary)
		if not why.is_empty():
			work.notes.append("%s: %s" % [String(pair[0]), why])


## What point [param tr] points at, found on its page: its sheet (`on`) and the box there of what it names
## (`at`: a formula's part written as `\pin{name}{...}`, a drawing's element by its id, or the act that
## wrote the line), kept as `_pointed` - "" found, else why not, naming what can be pointed at.
func _find_pointed(tr: Dictionary) -> String:
	tr.erase("_pointed")
	var on := String(tr["on"])
	var cut := on.find("/")
	var ti := work._thing_named(on.substr(0, cut) if cut >= 0 else on)
	if ti < 0:
		return "it points at \"%s\", and no thing in the set is called that" % on
	var wi := -1
	if cut >= 0:
		wi = int(work._part_of(ti, on.substr(cut + 1))["wi"])
	else:
		for w: Variant in (work.things[ti] as Dictionary)["works"]:
			if ((work.works[w] as Dictionary)["w"] as Dictionary).has("sheet"):
				wi = int(w)
				break
	if wi < 0 or not _writing.has(wi) or not (_writing[wi] as Dictionary).has("page"):
		return "it points at \"%s\", where nothing is written by then" % on
	var at := String(tr["at"]).strip_edges()
	var names := PackedStringArray()
	for it: Variant in (((_writing[wi] as Dictionary)["page"] as Dictionary)["layout"] as Dictionary)["items"]:
		var d: Dictionary = it
		for nm: Variant in (d["anchors"] as Dictionary):
			names.append(String(nm))
			if String(nm).to_lower() == at.to_lower():
				tr["_pointed"] = {"sheet": wi, "box": (d["anchors"] as Dictionary)[nm]}
				return ""
		if d.has("act"):
			names.append(String(d["act"]))
			if String(d["act"]).to_lower() == at.to_lower():
				tr["_pointed"] = {"sheet": wi, "box": Rect2(float(d["x"]), float(d["y"]), float(d["w"]), float(d["h"]))}
				return ""
	return "nothing written on \"%s\" is called \"%s\" (what can be pointed at there: %s)" \
		% [on, at, ", ".join(names) if not names.is_empty() else "nothing yet"]


## Where a pen's nib is at show time [param T] as it writes ([param tr], a write's pen, [method
## _pen_track]): `{sheet, at (the page's TeX points), lift (meters), still}` - or `{}`. On its sheet's way
## ([method _pen_nib_of]); a pen the plan has no entry for writes it alone ([method _pen_nib_alone]).
func _pen_nib(tr: Dictionary, T: float) -> Dictionary:
	var e := _entry_of(tr, T)
	return _pen_nib_of(e, T) if not e.is_empty() else _pen_nib_alone(tr, T)


## The pen of entry [param e] (a write's pen on its channel) posed at [param T] with its nib on its way, held by its tip (null:
## nowhere written on).
func _pen_pose(e: Dictionary, T: float, x0: Transform3D) -> Variant:
	var nib := _pen_nib_of(e, T)
	if nib.is_empty() or not _writing.has(int(nib["sheet"])):
		return null
	return _held_by_tip(e["track"], nib, _pen_nib_of(e, T - Pen.MOTION_DT), T, x0)


## Where the nib of entry [param e]'s pen is at [param T]: on the way through its sheet's writes the hand keeps holding ([method
## SheetWay.nib]) - or, not found among the plan's entries yet, writing its write alone.
func _pen_nib_of(e: Dictionary, T: float) -> Dictionary:
	var at := _way_of(e)
	if at.is_empty():
		return _pen_nib_alone(e["track"], T)
	return (at[0] as SheetWay).nib(T)


## The plan's entry for pen track [param tr]: the latest begun by [param T] ({} where the plan has none).
func _entry_of(tr: Dictionary, T: float) -> Dictionary:
	var out := {}
	for e: Variant in work._chan.get(String(tr.get("_ch", "")), []):
		if is_same((e as Dictionary)["track"], tr) and (out.is_empty() or float((e as Dictionary)["s0"]) <= T):
			out = e
	return out


## The way entry [param e] is on, and which of its writes it is: `[SheetWay, index]`, or `[]` for an entry that is no write's pen
## or that the plan does not hold yet. An entry is its track begun when it begins: the physics poses a copy of its own, begun from
## where it has the pen ([method WorkPhysics._held_pose]).
func _way_of(e: Dictionary) -> Array:
	var ch := String(e.get("ch", ""))
	var list: Array = work._chan.get(ch, [])
	var j := -1
	for k in list.size():
		if is_same(list[k], e) or (is_same((list[k] as Dictionary)["track"], e["track"])
				and float((list[k] as Dictionary)["s0"]) == float(e["s0"])):
			j = k
			break
	if j < 0:
		return []
	var kept: Dictionary = _ways.get(ch, {})
	if kept.is_empty() or not is_same(kept["list"], list) or int(kept["n"]) != list.size():
		kept = {"list": list, "n": list.size(), "ways": _ways_over(list)}
		_ways[ch] = kept
	return (kept["ways"] as Dictionary).get(j, [])


## The ways on a pen's channel ([param list], its entries in order): each run of writes' pens one after another on one sheet, each
## begun once the last has ended. `{entry index: [SheetWay, its index in it]}`.
func _ways_over(list: Array) -> Dictionary:
	var out := {}
	var run: Array = []
	for j in list.size() + 1:
		var e: Dictionary = list[j] if j < list.size() else {}
		var sheet := _pen_sheet(e)
		if not run.is_empty():
			var last: Dictionary = list[run[-1]]
			if sheet >= 0 and sheet == _pen_sheet(last) and float(e["s0"]) >= float(last["s1"]) - 1e-4:
				run.append(j)
				continue
			var way := SheetWay.new(self, _pen_sheet(last), run.map(func(k: int) -> Dictionary: return list[k]))
			for i in run.size():
				out[run[i]] = [way, i]
		run = [j] if sheet >= 0 else []
	return out


## The sheet entry [param e]'s pen writes on, its page laid out (-1: no write's pen, or nothing laid out for it).
func _pen_sheet(e: Dictionary) -> int:
	if e.is_empty() or String((e["track"] as Dictionary)["law"]) != "pen":
		return -1
	var w: Dictionary = (e["track"] as Dictionary)["_write"]
	var wi := int(w.get("_sheet", -1))
	if wi < 0 or not _writing.has(wi) or not (_writing[wi] as Dictionary).has("page"):
		return -1
	var laid: Array = (((_writing[wi] as Dictionary)["page"] as Dictionary)["layout"] as Dictionary)["items"]
	return wi if int(w["_k"]) < laid.size() else -1


## How much of its write entry [param e]'s pen has done at [param T], lead and tail with it (0 to 1): the sheet's `written`.
func _write_share(e: Dictionary, T: float) -> float:
	var w: Dictionary = (e["track"] as Dictionary)["_write"]
	return clampf(float(work.value("w%d:written" % int(w["_sheet"]), T)) * float(w["_n"]) - float(w["_k"]), 0.0, 1.0)


## When entry [param e]'s write has done [param share] of itself ([method _write_share]): found within its act's stretch.
func _written_by(e: Dictionary, share: float) -> float:
	var lo := float(e["s0"])
	var hi := float(e["s1"])
	if _write_share(e, hi) < share:
		return hi
	for _i in 32:
		var mid := (lo + hi) * 0.5
		if _write_share(e, mid) < share:
			lo = mid
		else:
			hi = mid
	return hi


## When sheet [param wi] moves between show times [param a] and [param b] - an act moving it, its group, the parts it hangs from
## or its thing: `Vector2(first, last)` within them, or INF for not at all.
func _sheet_moved(wi: int, a: float, b: float) -> Vector2:
	var chans: Array = ["w%d:pose" % wi, "t%d:pose" % int((work.works[wi] as Dictionary)["thing"])]
	if work._group_of.has(wi):
		chans.append("g%d:pose" % int(work._group_of[wi]))
	var c := int(work._parent_work.get(wi, -1))
	while c >= 0:
		chans.append("w%d:pose" % c)
		c = int(work._parent_work.get(c, -1))
	var out := Vector2(INF, -INF)
	for ch: Variant in chans:
		for e: Variant in work._chan.get(ch, []):
			if float((e as Dictionary)["s1"]) > a and float((e as Dictionary)["s0"]) < b:
				out = Vector2(minf(out.x, maxf(float((e as Dictionary)["s0"]), a)),
					maxf(out.y, minf(float((e as Dictionary)["s1"]), b)))
	return out if out.x < INF else Vector2(INF, INF)


## A pen's nib writing [param tr] alone at [param T]: `{sheet, at, lift}` - or `{}`. It follows the sheet's
## own `written`, so it is always where the ink is going down: coming down to the first stroke in the
## write's lead, on each stroke as far along it as the ink is, lifted between strokes, and lifted clear
## to the right of what it wrote in the tail ([constant SheetWriting.PEN_LEAD]).
func _pen_nib_alone(tr: Dictionary, T: float) -> Dictionary:
	var w: Dictionary = tr["_write"]
	var wi := int(w.get("_sheet", -1))
	if wi < 0 or not _writing.has(wi) or not (_writing[wi] as Dictionary).has("page"):
		return {}
	var laid: Array = (((_writing[wi] as Dictionary)["page"] as Dictionary)["layout"] as Dictionary)["items"]
	var k := int(w["_k"])
	if k >= laid.size():
		return {}
	var it: Dictionary = laid[k]
	var g := clampf(float(work.value("w%d:written" % wi, T)) * float(w["_n"]) - float(k), 0.0, 1.0)
	var lead := float(it["lead"])
	var ink := float(it["ink"])
	var first := _stroke_point(it, 0.0)
	var last := _stroke_point(it, float(it["seconds"]))
	# (the pen's way, [PenWay]: brought over the first point by its hand, it comes down; it writes; it settles beside the end)
	if g < lead:
		var down := PenWay.approach({"p": first["at"], "lift": Pen.REST_LIFT}, first["at"], 0.0,
			smoothstep(0.0, 1.0, g / maxf(lead, 1e-6)))
		return {"sheet": wi, "at": down["p"], "lift": float(down["lift"])}
	if g <= lead + ink:
		var at := _stroke_point(it, (g - lead) / maxf(ink, 1e-6) * float(it["seconds"]))
		return {"sheet": wi, "at": at["at"], "lift": float(at["lift"])}
	var s := smoothstep(0.0, 1.0, (g - lead - ink) / maxf(1.0 - lead - ink, 1e-6))
	var rest := PenWay.settling(last["at"], Pen.rest_near(last["at"]), 0.0, Pen.REST_LIFT, s)
	return {"sheet": wi, "at": rest["p"], "lift": float(rest["lift"])}


## Where the hand's nib is [param t] seconds into item [param it]'s writing ([method SheetWriting.page]'s layout): `{at (the
## page's TeX points), lift}` - on its strokes as [method Pen.on_strokes] has it, and along a line of words in a hand.
static func _stroke_point(it: Dictionary, t: float) -> Dictionary:
	var strokes: Array = it.get("strokes", [])
	if strokes.is_empty():
		# words in a hand: line by line, left to right, as their picture is put down
		var lines := maxi(int(it.get("lines", 1)), 1)
		var f := clampf(t / maxf(float(it["seconds"]), 1e-6), 0.0, 0.999) * float(lines)
		var li := floori(f)
		return {"at": Vector2(float(it["x"]) + (f - float(li)) * float(it["w"]), float(it["y"]) + (float(li) + 0.78)
			* float(it["h"]) / float(lines)),
			"lift": 0.0}
	var nib := Pen.on_strokes(strokes, t)
	return {"at": Vector2(float(it.get("ox", 0.0)), float(it.get("oy", 0.0))) + (nib["at"] as Vector2),
		"lift": float(nib["lift"])}


## Where a point holds the nib [param tau] of [param d] seconds into its act: along [method Pen.point_path] of what it
## points at, swept once the hand has brought it there ([constant BLEND_IN]). `{sheet, at, lift}`, or `{}` for a point that
## found nothing ([method _find_pointed]).
func _point_nib(tr: Dictionary, tau: float, d: float) -> Dictionary:
	if not (tr.get("_pointed") is Dictionary):
		return {}
	var pointed: Dictionary = tr["_pointed"]
	return {"sheet": int(pointed["sheet"]),
		"at": Pen.pointing(Pen.point_path(pointed["box"]), tau - Work.BLEND_IN, d - Work.BLEND_IN),
		"lift": Pen.POINT_LIFT}


## A point of sheet [param wi]'s page ([param at], TeX points from the head of its room) in the set's
## space at show time [param T], [param lift] meters off the paper - on the sheet as it lies, bent and
## folded, wherever it has been moved to.
func _page_world(wi: int, at: Vector2, lift: float, T: float) -> Vector3:
	var sheet: Dictionary = ((work.works[wi] as Dictionary)["w"] as Dictionary)["sheet"]
	var scale := float((((_writing[wi] as Dictionary)["page"] as Dictionary)["layout"] as Dictionary)["scale"])
	var room := SheetWriting.room_of(sheet)
	var w := float(sheet["w"])
	var l := float(sheet["l"])
	var x := float(sheet["x0"]) - room.x * 0.5 + at.x * scale
	var z := float(sheet["z0"]) + l * 0.5 - room.y * 0.5 + at.y * scale
	var y := float(sheet["thick"]) + SheetWriting.ABOVE + Props.sheet_lift(x - float(sheet["x0"]), z - float(sheet["z0"]), w, l,
		float(sheet["bend"]), float(sheet["fold"]))
	var place: Transform3D = sheet["place"]
	var world := work._work_world(wi, T)
	return world * (place * Vector3(x, y, z)) + (world.basis * place.basis * Vector3.UP).normalized() * lift


## The pen held by its tip with its nib at [param nib] (`{sheet, at, lift, still}`) at show time [param T], [param before] where
## it was [constant Pen.MOTION_DT] earlier: its tip and grip as a tool's are found ([method _tool_ends]), its body leaning from
## the nib as a writer's hand holds it ([method Pen.lean]) and drifting while it is lifted ([method Pen.drift]), both stiller as
## the hand settles - [param x0] its rest.
func _held_by_tip(tr: Dictionary, nib: Dictionary, before: Dictionary, T: float, x0: Transform3D) -> Transform3D:
	var wi := int(nib["sheet"])
	var lift := float(nib["lift"])
	var still := float(nib.get("still", 0.0))
	var seed := int(tr.get("_hand", 0))
	var A := _page_world(wi, nib["at"], lift, T)
	var motion := Vector3.ZERO
	if not before.is_empty() and int(before["sheet"]) == wi:
		motion = (A - _page_world(wi, before["at"], float(before["lift"]), T - Pen.MOTION_DT)) / Pen.MOTION_DT
	var pt: Vector2 = (((_writing[wi] as Dictionary)["page"] as Dictionary)["layout"] as Dictionary)["pt"]
	var up := Pen.lean(Pen.UP, T, seed, clampf((nib["at"] as Vector2).x / maxf(pt.x, 1e-6), 0.0, 1.0), motion, still)
	return Pen.held(x0, tr.get("_tip", Vector3.ZERO), tr.get("_grip", Vector3.UP * 0.1), A + Pen.drift(T, seed, lift, still), up)


## What is written, for the bake's twin ([WorkPhysics]): each page's layout - made once and never
## written again - in dictionaries of its own, so the pen and what points are posed alike on the twin, and
## the app's thread, which adds each page's skin to the work's own when it is first drawn, shares nothing
## it writes with the bake.
func pages_for_twin() -> Dictionary:
	var out := {}
	for wi: Variant in _writing:
		if (_writing[wi] as Dictionary).has("page"):
			out[wi] = {"page": {"layout": ((_writing[wi] as Dictionary)["page"] as Dictionary)["layout"]}}
	return out


## The pen that writes [param tr] (its `with`, "thing" or "thing/part"), as a track of act [param act] on
## the pen's own pose - its nib where the ink goes down ([method _pen_nib]) - or `{}`, said, where there
## is no such pen.
func _pen_track(act: Dictionary, tr: Dictionary) -> Dictionary:
	var said := String(tr["with"])
	var cut := said.find("/")
	var pen := {"law": "pen", "thing": said.substr(0, cut) if cut >= 0 else said, "between": tr.get("between", Vector2(0.0, 1.0)),
		"_write": tr}
	if cut >= 0:
		pen["part"] = said.substr(cut + 1)
	var why: String = work._resolve(pen)
	if not why.is_empty():
		work.notes.append("%s: its pen - %s" % [String(act["name"]), why])
		return {}
	pen.erase("_copies")
	_tool_ends(pen)
	return pen


## A held tool's ends, found once as the set is built and kept on its track [param tr] (`_tip`, `_grip`:
## its node's space) - by a painter of its own ([method WorkPaint.tool_of]: its points `tip` and `grip`,
## else the ends of its length), so the bake's twin, which poses it on another thread, never reads the
## tool's nodes while the app's thread moves them.
func _tool_ends(tr: Dictionary) -> void:
	var tool := WorkPaint.new(work).tool_of(String(tr["_ch"]), tr)
	tr["_tip"] = tool.get("tip", Vector3.ZERO)
	tr["_grip"] = tool.get("grip", Vector3.UP * 0.1)
	# ...a whole thing held by a point one of its parts names (a pen's nib on its body): that point, in the thing's own space
	if tr.has("_ti") and not tr.has("_wi"):
		var ti := int(tr["_ti"])
		var inv := work._world_of((work.things[ti] as Dictionary)["node"]).affine_inverse()
		for wi: Variant in (work.things[ti] as Dictionary)["works"]:
			var pts: Dictionary = ((work.works[wi] as Dictionary)["w"] as Dictionary).get("points", {})
			for k: Variant in pts:
				if String(k).to_lower() in ["tip", "grip"]:
					tr["_" + String(k).to_lower()] = inv \
						* (work._world_of((work.works[wi] as Dictionary)["node"]) * (pts[k] as Vector3))


## A pen a hand keeps holding through writes on one sheet, one after another: its nib's way through them ([PenWay]), the times and
## points of the writes its owner ([WorkWriting]) found - each write's ink from when it begins to when it ends, where its first
## and last strokes are, and the sheet's moves before it (it parks off the sheet's edge before the sheet moves, goes with it as a
## hand near it does, and reaches the next write once it lies still). A pure function of the show's time and the work's plan, so
## the work and the bake's twin pose it alike: the page is read as the sheet lies now, the only moment the twin has it.
class SheetWay extends RefCounted:
	## The sheet written on, the pen's entries (one a write), each write's laid item, when its ink begins and ends (show time),
	## and the sheet's moves before it (`Vector2(start, end)`, INF for none).
	var wi := -1
	var entries: Array = []
	var items: Array = []
	var starts := PackedFloat64Array()
	var ends := PackedFloat64Array()
	var moves: Array = []
	## Where the nib waits off the sheet while it moves (the page's points).
	var park := Vector2.ZERO
	## The moment asked ([method nib]): what the strokes have the nib at as it writes ([method way_during]).
	var now := 0.0
	var _scale := 1.0
	var _writer: WeakRef = null

	func _init(writer: WorkWriting, sheet: int, list: Array) -> void:
		_writer = weakref(writer)
		wi = sheet
		entries = list
		var page: Dictionary = (writer._writing[wi] as Dictionary)["page"]
		var layout: Dictionary = page["layout"]
		_scale = float(layout["scale"])
		var laid: Array = layout["items"]
		for e: Variant in entries:
			var w: Dictionary = ((e as Dictionary)["track"] as Dictionary)["_write"]
			var it: Dictionary = laid[int(w["_k"])]
			items.append(it)
			var lead := float(it["lead"])
			starts.append(writer._written_by(e, lead))
			ends.append(writer._written_by(e, lead + float(it["ink"])))
		for i in entries.size():
			moves.append(writer._sheet_moved(wi, ends[i - 1], starts[i]) if i > 0 else Vector2(INF, INF))
		var sheet_d: Dictionary = ((writer.work.works[wi] as Dictionary)["w"] as Dictionary)["sheet"]
		var room := SheetWriting.room_of(sheet_d)
		var pt: Vector2 = layout["pt"]
		park = Vector2((room.x * 0.5 + float(sheet_d["w"]) * 0.5 + WorkWriting.PARK_OFF) / maxf(_scale, 1e-9),
			pt.y * WorkWriting.PARK_DOWN)

	## The nib's way through the writes, this answering it - made for each question, so nothing holds this but its owner.
	func walk() -> PenWay:
		var way := PenWay.new()
		way.src = self
		way.rest_lift = Pen.REST_LIFT
		way.settled_lift = Pen.SETTLED_LIFT
		way.park = park
		# (a sheet's moves are timed whole: the nib comes back once they are over)
		way.turn_secs = 0.0
		way.park_back = 1.0
		return way

	## How long the nib takes from write [param last] to write [param next] ([method PenWay.reach]).
	func reach(last: int, next: int) -> float:
		return walk().reach(last, next)

	## Where the nib is at [param t]: `{sheet, at, lift, still}`.
	func nib(t: float) -> Dictionary:
		now = t
		var at: Dictionary = walk().at(t)
		return {"sheet": wi, "at": at["p"], "lift": float(at["lift"]), "still": float(at.get("still", 0.0))}

	# what the nib's way asks ([PenWay]): the writes, when each is inked and where, and the way between them
	func way_count() -> int:
		return entries.size()

	func way_skip(_i: int) -> bool:
		return false

	func way_start(i: int) -> float:
		return starts[i]

	func way_end(i: int) -> float:
		return ends[i]

	func way_point(i: int, first: bool) -> Vector2:
		var it: Dictionary = items[i]
		return WorkWriting._stroke_point(it, 0.0 if first else float(it["seconds"]))["at"]

	func way_down(_i: int) -> float:
		return 0.0

	func way_turn(i: int) -> bool:
		return (moves[i] as Vector2).x < INF

	func way_turn_at(i: int) -> float:
		return (moves[i] as Vector2).y

	func way_parks(_last: int, next: int) -> bool:
		return next >= 0 and way_turn(next)

	func way_travel(pt: float) -> float:
		return maxf(pt * _scale / WorkWriting.REACH_SPEED, WorkWriting.REACH_EASE)

	func way_rest_near(p: Vector2) -> Vector2:
		return Pen.rest_near(p)

	func way_during(i: int, _start: float) -> Dictionary:
		var it: Dictionary = items[i]
		var writer: WorkWriting = _writer.get_ref()
		var g := writer._write_share(entries[i], now) if writer != null else 0.0
		var at := WorkWriting._stroke_point(it, clampf((g - float(it["lead"])) / maxf(float(it["ink"]), 1e-6), 0.0, 1.0)
			* float(it["seconds"]))
		return {"p": at["at"], "lift": float(at["lift"]), "still": 0.0}

	func way_before() -> Dictionary:
		return {"p": way_point(0, true), "lift": Pen.REST_LIFT}
