extends WorkMember
class_name TableWriting

## TableWriting - what is written on the table's sheets, a member of its work ([WorkMember], next/formats_as_data.md step 4): each
## sheet's writes laid out in the order they are written (one write of words fitted to its sheet, more a page, [SheetWriting]),
## what each point points at found on its page, and the `pen` and `point` laws - a pen seen on the ink as it goes down, or by
## what it points at, leaning as a hand holds it. What is written is the work's own (`_writing`, which the physics' twin copies);
## this lays it out and poses by it.
##
## Test: tests/table/page_writing_check.gd.

## The [TableWork] this is a part of: everything read through it is something this part
## is handed, and the list of them is what it depends on.
var tw: TableWork:
	get:
		return null if _work_ref == null else _work_ref.get_ref() as TableWork
	set(v):
		_work_ref = null if v == null else weakref(v)
## ...and the engine it is a part of.
var work: Work:
	get:
		return tw.work if tw != null else null
var _work_ref: WeakRef = null           # (weak: the work holds this as a member)


func _init(owner: TableWork) -> void:
	tw = owner


## The laws it poses in the work ([WorkMember]): a pen on what it writes, a point at what it points to.
const WORK_LAWS := ["pen", "point"]


func work_laws() -> PackedStringArray:
	return PackedStringArray(WORK_LAWS)


## Where a pen is seen on the ink as it goes down, or one pointing by what it points at, leaning as a hand holds it - on a sheet
## that is written on; elsewhere where it was.
func work_pose(e: Dictionary, tau: float, d: float, T: float, from: Transform3D, x0: Transform3D, _q0: Vector3) -> Transform3D:
	var tr: Dictionary = e["track"]
	var writes := String(tr["law"]) == "pen"
	var nib := _pen_nib(tr, T) if writes else _point_nib(tr, tau, d)
	if not nib.is_empty() and tw._writing.has(int(nib["sheet"])):
		var before := _pen_nib(tr, T - Pen.MOTION_DT) if writes else _point_nib(tr, tau - Pen.MOTION_DT, d)
		return _held_by_tip(tr, nib, before, T, x0)
	return from


func work_kept() -> bool:
	return true


## A write by a pen seen brings the pen with it: its nib on the ink as it goes down ([method _pen_nib]).
func work_more_tracks(act: Dictionary, kept: Array) -> Array:
	var out: Array = []
	for tr in kept:
		if String((tr as Dictionary)["law"]) == "write" and (tr as Dictionary).has("with"):
			var pen: Dictionary = _pen_track(act, tr as Dictionary)
			if not pen.is_empty():
				out.append(pen)
	return out


## Every act taken: what is written on each sheet laid out.
func work_acts_read() -> void:
	_order_writing()


## A sheet written on changes as its words are written.
func work_restless(wi: int) -> bool:
	return tw._writing.has(wi)


## A sheet posed: the words written on it as far as the pen has got.
func work_pose_part(wi: int, t: float, _kept: float) -> void:
	if tw._writing.has(wi):
		_written(wi, t)


## Words written on sheet [param wi] ([SheetWriting]) as far as the pen has got at [param t] - drawn the first time any
## of them is.
func _written(wi: int, t: float) -> void:
	var wr: Dictionary = tw._writing[wi]
	var got := float(work.value("w%d:written" % wi, t))
	if not wr.has("node"):
		if got <= 0.0:
			return
		var wk: Dictionary = work.works[wi]
		if wr.has("page"):
			wr["node"] = SheetWriting.page_node((wk["w"] as Dictionary)["sheet"], wr["page"], Color.html(String(wr["ink"])))
		else:
			wr["node"] = SheetWriting.node((wk["w"] as Dictionary)["sheet"], String(wr["text"]), String(wr["hand"]),
				Color.html(String(wr["ink"])),
				tw.ink_seed + wi)
		(wk["node"] as Node3D).add_child(wr["node"])
		if tw.physics != null and tw.physics.bends(wi):
			var skin: Dictionary = tw.physics.loose[int(tw.physics._loose_of[wi])]["surface"]
			SheetWriting.conform(wr["node"], (wk["w"] as Dictionary)["sheet"], skin["vertices"], skin["triangles"],
				tw.physics.loose_built(wi).affine_inverse())
		# Ink made after the sheet first appeared follows the same baked bend as its paper.
		if tw.physics != null and tw.physics.bends(wi) and tw._sheet_bends.has(wi):
			var built := tw.physics.loose_built(wi) * work._world_of(wk["node"]).affine_inverse()
			var skin: Dictionary = tw.physics.loose[int(tw.physics._loose_of[wi])]["surface"]
			var bend := SheetBend.of(wr["node"], built * work._world_of(wr["node"]), tw.physics.sheet_points(wi), skin)
			if bend != null:
				(tw._sheet_bends[wi] as Array).append(bend)
	((wr["node"] as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("written", got)


# --- building ---------------------------------------------------------------------------------

## What is written on each sheet, in the order it is written: the acts' writes taken a sheet at a time by
## beat, then as listed. One write of words is the sheet's alone, fitted to it ([method
## SheetWriting.node]); more than one, or a formula or a drawing, is a page ([method SheetWriting.page])
## - write K of N taking the sheet's `written` from K/N to (K+1)/N, and its picture made here, on the
## worker the table is built on, never on the frame that first shows it.
func _order_writing() -> void:
	for wr in tw._writing.values():
		if (wr as Dictionary).has("node") and is_instance_valid((wr as Dictionary)["node"]):
			((wr as Dictionary)["node"] as Node).queue_free()
	tw._writing = {}
	var order: Array = range(work.acts.size())
	order.sort_custom(func(a: int, b: int) -> bool:
		var ra := Work._beat_rank((work.acts[a] as Dictionary).get("beat"))
		var rb := Work._beat_rank((work.acts[b] as Dictionary).get("beat"))
		return ra < rb or (ra == rb and a < b))
	var on := {}
	var named := {}       # work -> the act that wrote each of its writes, in order
	var points: Array = []
	for i in order:
		for t in ((work.acts[i] as Dictionary)["tracks"] as Array):
			var tr: Dictionary = t
			if String(tr.get("law", "")) == "point":
				points.append([String((work.acts[i] as Dictionary)["name"]), tr])
			if String(tr.get("law", "")) == "write" and tr.has("_wi"):
				if not on.has(int(tr["_wi"])):
					on[int(tr["_wi"])] = []
					named[int(tr["_wi"])] = []
				(on[int(tr["_wi"])] as Array).append(tr)
				(named[int(tr["_wi"])] as Array).append(String((work.acts[i] as Dictionary)["name"]))
	for wi in on:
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
		if n > 1 or not TableInk.item_of_track(first).is_empty() or list.any(func(t: Dictionary) -> bool: return t.has("with")):
			var items: Array = []
			var unset := 0
			for tr in list:
				# ...a line crossed out: the earlier write it names on this sheet, by its act
				if (tr as Dictionary).has("strike"):
					var target := (named[wi] as Array).find(String((tr as Dictionary)["strike"]))
					if target < 0 or target >= items.size():
						work.notes.append("%s: nothing written on it before is called \"%s\", so nothing is crossed out (its writes: %s)" % [
							String((work.works[wi] as Dictionary)["name"]), String((tr as Dictionary)["strike"]),
								", ".join(PackedStringArray(named[wi]))])
					items.append({"strike": target if target >= 0 and target < items.size() else -1})
					continue
				var it := TableInk.item_of_track(tr as Dictionary)
				if it.is_empty():
					items.append({"text": String((tr as Dictionary)["text"]), "hand": String((tr as Dictionary)["hand"])})
					continue
				var rec := TableInk.record_in(tw.ink_doc, it)
				if rec.is_empty():
					unset += 1
					items.append({"text": " ", "hand": String((tr as Dictionary)["hand"])})
				else:
					items.append({"rec": rec})
			var sheet: Dictionary = ((work.works[wi] as Dictionary)["w"] as Dictionary)["sheet"]
			wr["page"] = SheetWriting.page(items, SheetWriting.room_of(sheet), tw.ink_seed, tw.ink_doc.get("fonts", {})
				if tw.ink_doc.get("fonts") is Dictionary else {})
			var name := String((work.works[wi] as Dictionary)["name"])
			# (...none laid out at all is the ink step still to come, which is no fault: only what TeX refused is said)
			if unset > 0 and not tw.ink_doc.is_empty():
				work.notes.append("%s: TeX could not set %d of its %d writes, so they are left blank - write them so they set"
					% [name, unset, n])
			if bool((wr["page"] as Dictionary)["shrunk"]):
				work.notes.append("%s: its %d writes run off the sheet, so they are written smaller to fit - write the rest on another sheet" % [name, n])
			var laid: Array = ((wr["page"] as Dictionary)["layout"] as Dictionary)["items"]
			for k in mini(laid.size(), (named[wi] as Array).size()):
				(laid[k] as Dictionary)["act"] = String(named[wi][k])
		tw._writing[wi] = wr
	# What each point points at, found on its page now the pages are laid ([method _point_nib]) - or said, while it can be put
	# right
	for pair in points:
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
		for w in (work.things[ti] as Dictionary)["works"]:
			if ((work.works[w] as Dictionary)["w"] as Dictionary).has("sheet"):
				wi = int(w)
				break
	if wi < 0 or not tw._writing.has(wi) or not (tw._writing[wi] as Dictionary).has("page"):
		return "it points at \"%s\", where nothing is written by then" % on
	var at := String(tr["at"]).strip_edges()
	var names := PackedStringArray()
	for it in (((tw._writing[wi] as Dictionary)["page"] as Dictionary)["layout"] as Dictionary)["items"]:
		var d: Dictionary = it
		for nm in (d["anchors"] as Dictionary):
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
## _pen_track]): `{sheet, at (the page's TeX points), lift (meters)}` - or `{}`. It follows the sheet's
## own `written`, so it is always where the ink is going down: coming down to the first stroke in the
## write's lead, on each stroke as far along it as the ink is, lifted between strokes, and lifted clear
## to the right of what it wrote in the tail ([constant SheetWriting.PEN_LEAD]).
func _pen_nib(tr: Dictionary, T: float) -> Dictionary:
	var w: Dictionary = tr["_write"]
	var wi := int(w.get("_sheet", -1))
	if wi < 0 or not tw._writing.has(wi) or not (tw._writing[wi] as Dictionary).has("page"):
		return {}
	var laid: Array = (((tw._writing[wi] as Dictionary)["page"] as Dictionary)["layout"] as Dictionary)["items"]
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


## A point of sheet [param wi]'s page ([param at], TeX points from the head of its room) in the table's
## space at show time [param T], [param lift] meters off the paper - on the sheet as it lies, bent and
## folded, wherever it has been moved to.
func _page_world(wi: int, at: Vector2, lift: float, T: float) -> Vector3:
	var sheet: Dictionary = ((work.works[wi] as Dictionary)["w"] as Dictionary)["sheet"]
	var scale := float((((tw._writing[wi] as Dictionary)["page"] as Dictionary)["layout"] as Dictionary)["scale"])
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


## The pen held by its tip with its nib at [param nib] (`{sheet, at, lift}`) at show time [param T], [param before] where it
## was [constant Pen.MOTION_DT] earlier: its tip and grip as a tool's are found ([method _tool_ends]), its body leaning from
## the nib as a writer's hand holds it ([method Pen.lean]) and drifting while it is lifted ([method Pen.drift]) - [param x0]
## its rest.
func _held_by_tip(tr: Dictionary, nib: Dictionary, before: Dictionary, T: float, x0: Transform3D) -> Transform3D:
	var wi := int(nib["sheet"])
	var lift := float(nib["lift"])
	var seed := int(tr.get("_hand", 0))
	var A := _page_world(wi, nib["at"], lift, T)
	var motion := Vector3.ZERO
	if not before.is_empty() and int(before["sheet"]) == wi:
		motion = (A - _page_world(wi, before["at"], float(before["lift"]), T - Pen.MOTION_DT)) / Pen.MOTION_DT
	var pt: Vector2 = (((tw._writing[wi] as Dictionary)["page"] as Dictionary)["layout"] as Dictionary)["pt"]
	var up := Pen.lean(Pen.UP, T, seed, (nib["at"] as Vector2).x / maxf(pt.x, 1e-6), motion)
	return Pen.held(x0, tr.get("_tip", Vector3.ZERO), tr.get("_grip", Vector3.UP * 0.1), A + Pen.drift(T, seed, lift), up)


## What is written, for the bake's twin ([TablePhysics]): each page's layout - made once and never
## written again - in dictionaries of its own, so the pen and what points are posed alike on the twin, and
## the app's thread, which adds each page's skin to the work's own when it is first drawn, shares nothing
## it writes with the bake.
func pages_for_twin() -> Dictionary:
	var out := {}
	for wi in tw._writing:
		if (tw._writing[wi] as Dictionary).has("page"):
			out[wi] = {"page": {"layout": ((tw._writing[wi] as Dictionary)["page"] as Dictionary)["layout"]}}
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


## A held tool's ends, found once as the table is built and kept on its track [param tr] (`_tip`, `_grip`:
## its node's space) - by a painter of its own ([method TablePaint.tool_of]: its points `tip` and `grip`,
## else the ends of its length), so the bake's twin, which poses it on another thread, never reads the
## tool's nodes while the app's thread moves them.
func _tool_ends(tr: Dictionary) -> void:
	var tool := TablePaint.new(tw).tool_of(String(tr["_ch"]), tr)
	tr["_tip"] = tool.get("tip", Vector3.ZERO)
	tr["_grip"] = tool.get("grip", Vector3.UP * 0.1)
	# ...a whole thing held by a point one of its parts names (a pen's nib on its body): that point, in the thing's own space
	if tr.has("_ti") and not tr.has("_wi"):
		var ti := int(tr["_ti"])
		var inv := work._world_of((work.things[ti] as Dictionary)["node"]).affine_inverse()
		for wi in (work.things[ti] as Dictionary)["works"]:
			var pts: Dictionary = ((work.works[wi] as Dictionary)["w"] as Dictionary).get("points", {})
			for k in pts:
				if String(k).to_lower() in ["tip", "grip"]:
					tr["_" + String(k).to_lower()] = inv \
						* (work._world_of((work.works[wi] as Dictionary)["node"]) * (pts[k] as Vector3))
