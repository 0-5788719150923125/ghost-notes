extends RefCounted
class_name DeckBox

## DeckBox - the box the deck is kept in, when an episode has one: stood in its own place on the table, the deck's
## unseen cards filed in it in uneven piles or on edge (the drawn ones on top), the small things kept with them, and
## the cards a search lifts or draws part of the way up.
##
## A part of the table, cut along its banners: it builds the box once per episode and holds what it
## built - [member box] (its node, its inside, where each card is filed, where a search looks), [member file],
## [member searched] - which the poses read through the format's `_box_part`; everything else it reads through `format`.

## The [CardsPart] this is a part of: everything read through it is what this part is handed.
var format: CardsPart

## A show's own box where its set dresser made none, and a shoebox's lid (data/props/).
const BOX := "res://data/props/card_box.prop.json"
const LID := "res://data/props/box_lid.prop.json"
## How thick a box's walls are taken to be where its own cannot be found (meters).
const BOX_WALL := 0.006
var stood := {}                        # the box the cards are kept in, stood: {node, at, inner (AABB, world), upright, lie}
var out := DrawnOut.new(Schema.whole({}, {"type": "record", "fields": DrawnOut.FIELDS}))   # how a card is taken out of it and put back
var files: Array = []                 # the cards filed in it: MultiMeshInstance3D, one per printing
var objects: Array = []          # optional small keepsakes inside the box
var searched: Array = []            # the box's own cards a search looks at, one in each place (`stood["search"]`)
var looking: MeshInstance3D         # the one being looked at at the moment posed, or null
var move := Transform3D.IDENTITY      # how the box and its contents are moved from where they rest, at the moment posed

# --- the things on the table ------------------------------------------------------------------

## The box the cards are kept in, for a show whose cards come from one ([member _cards_from] `box`): the set dresser's
## thing that `holds_cards` - taken out of [param things] and [param built] - or, when it made none, a plain box of the
## deck's own stock. An open box stands by the deck; a shoebox settles across the center. Both are scaled to their
## allotted space, with their contents built inside ([method _build_file]). An open box's written `at` places it at that center;
## otherwise it uses its default place. A shoebox always settles in the middle. A box on a table whose cards come from a
## deck is a thing like any other.
func build(things: Array, built: Array) -> void:
	for f: Variant in files:
		(f as Node).queue_free()
	files = []
	for c: Variant in searched:
		(c as Node).queue_free()
	searched = []
	looking = null
	for o: Variant in objects:
		(o as Node).queue_free()
	objects = []
	stood = {}
	out = DrawnOut.new(Schema.whole({}, {"type": "record", "fields": DrawnOut.FIELDS}))
	move = Transform3D.IDENTITY
	if format._plan.cards_from != "box":
		return
	var t := {}
	var b := {}
	for i in things.size():
		if bool((things[i] as Dictionary).get("holds_cards", false)):
			t = things[i]
			b = built[i]
			things.remove_at(i)
			built.remove_at(i)
			break
	var shoebox := String(format._plan.staging.get("box_style", "open")) == "shoebox"
	var card_wh := TableLook.card_size(format._plan.look)
	if t.is_empty():
		var stock := Colors.color(String((format._plan.look.get("frame", {}) as Dictionary).get("stock", "#c9b38a")))
		# an open box as wide as its cards stand, and more
		var own := PropMakes.to_build(BOX, {"wide": 22.0 if shoebox else maxf(9.6, (card_wh.x * 1.03 + 0.012) * 100.0),
			"deep": 33.0 if shoebox else 17.0, "tall": 11.0 if shoebox else 9.0, "stock": "#" + stock.to_html(false)})
		t = (own["thing"] as Dictionary).merged({"place": "by the deck", "holds_cards": true})
		b = Props.build(t, own["materials"], hash([format._plan.seed_value, "card box"]))
	var size: AABB = b["size"]
	if size.size.x <= 0.0 or size.size.z <= 0.0:
		return
	var across := size.size.z > size.size.x
	var turn := (PI * 0.5 if across else 0.0) if shoebox \
		else (0.0 if across or is_equal_approx(size.size.x, size.size.z) else PI * 0.5)
	var w := size.size.z if turn != 0.0 else size.size.x
	var d := size.size.x if turn != 0.0 else size.size.z
	var most := TableLook.box_most(format._plan.look, shoebox)
	var k := minf(1.0, minf(most.x / w, minf(most.z / d, most.y / maxf(size.size.y, 0.001))))
	# Its own inside ([method Filed.room_in]); an open box is never stood so small its cards no longer stand in it
	var own := Filed.room_in(b)
	if not shoebox and own.has_volume():
		k = maxf(k, minf(1.0, card_wh.x * 1.03 / (own.size.z if turn != 0.0 else own.size.x)))
	var basis := Basis(Vector3.UP, turn).scaled(Vector3(k, k, k))
	var written := t.has("at") and not shoebox
	var want := format._plan.box_center() if shoebox or written else TableLook.box_at(format._plan.deck_base)
	# its own place in the room kept for it, the open box's toward the spread
	var place := RandomNumberGenerator.new()
	place.seed = hash([format._plan.seed_value, "box place"])
	if not written:
		want = FlatLay.stood_in(want, Vector2(w, d) * k, Vector2(most.x, most.z),
			0.0 if shoebox else -signf(want.x), place)
	var mid := basis * size.get_center()
	var at := Vector2(want.x - mid.x, want.z - mid.z)
	var shape := Geo.moved(Geo.turned(b["outline"], basis), at)
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for q in shape:
		lo = lo.min(q)
		hi = hi.max(q)
	var corners := PackedVector3Array()
	for cx: Variant in [size.position.x, size.end.x]:
		for cy: Variant in [size.position.y, size.end.y]:
			for cz: Variant in [size.position.z, size.end.z]:
				corners.append(basis * Vector3(cx, cy, cz))
	var lens := Cameras.lens(format._cam.fov)
	var rect := Cameras.screen_rect(corners, Vector3(at.x, 0.0, at.y), format._plan.cam_base.affine_inverse(), lens)
	format._things_part.put(t, b, {"at": at, "outline": shape, "bb": Rect2(lo, hi - lo), "rect": rect}, basis, "#the box")
	var world := Transform3D(basis, Vector3(at.x, 0.0, at.y)) * size
	var inner := Transform3D(basis, Vector3(at.x, 0.0, at.y)) * own if own.has_volume() else \
		AABB(world.position + Vector3(BOX_WALL, BOX_WALL, BOX_WALL), world.size
			- Vector3(BOX_WALL * 2.0, BOX_WALL, BOX_WALL * 2.0))
	stood = {"node": b["node"], "inner": inner, "world": world, "local_bounds": size,
		"rest": (b["node"] as Node3D).transform}
	# The box walls are real occluders. Its contact decal only darkens the cloth at
	# the foot; it cannot cast the long shadow away from a candle or lamp.
	if shoebox:
		var lid := Node3D.new()
		var made := PropMakes.to_build(LID, {"wide": size.size.x * 100.0 + 1.6, "deep": size.size.z * 100.0 + 1.6,
			"stock": String((format._plan.look.get("frame", {}) as Dictionary).get("stock", "#c9b38a"))})
		var top := Props.build(made["thing"], made["materials"], 0)
		(top["node"] as Node3D).position.y = 0.0015 - (top["size"] as AABB).end.y
		for m: MeshInstance3D in top["meshes"]:
			m.layers = TablePart.THING_LAYER
		lid.add_child(top["node"])
		(b["node"] as Node3D).add_child(lid)
		stood["lid"] = lid
		stood["lid_rest"] = Vector3(size.get_center().x, size.end.y + 0.009, size.get_center().z)
		stood["shadow"] = format._light_part.contact_shadow(shape)
		stood["lid_shadow"] = format._light_part.contact_shadow(shape)
	_build_file()
	_build_box_objects()
	if shoebox:
		# A card passing close to these walls throws a large, stair-stepped shadow
		# across them in the positional atlas. The box keeps its soft tabletop shade.
		for card: Variant in format._cards:
			(card as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The cards in the box, as `data/stocks/card_box.json` keeps them ([Stocked]): an open box of cards on edge and a shoebox fill out
## their printings with physical copies, so each reads as a collection accumulated over time. The drawn cards have their own places
## near the accessible top. Undrawn cards share one MultiMesh per printing and card ([method _unseen_kinds]). [method contents] says
## what the box was built with: a plan asking for piles in a box with room for one may be filed instead.
func _build_file() -> void:
	var inner: AABB = stood["inner"]
	var content := String(format._plan.staging.get("contents", "file"))
	var size := TableLook.card_size(format._plan.look)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([format._plan.seed_value, "card file"])
	var shoebox := stood.has("lid")
	var backs := PackedByteArray()
	for k in format._cards.size():
		backs.append(1 if put_back(k) else 0)
	var stock := Stocked.of("card_box", inner, size, CardsPart.CARD_T, shoebox)
	var way := stock.way_for(content in ["piles", "loose"], backs)
	if way != "piles":
		content = "file"
	stood["contents"] = content
	stood["upright"] = way == "upright"
	stood["lie"] = way == "sideways"
	stood["at_k"] = []
	if way == "flat":
		# a shallow tin: the deck lies flat on its floor
		stood["flat"] = true
		out = DrawnOut.around(stock, Stocked.Kept.new(), stood["world"])
		return
	var undrawn := _file_inventory(stock.wanted(way, backs.size()), shoebox or way != "piles")
	var count := backs.size() + undrawn.size()
	stood["count"] = count
	# On edge, face to the reader, as a collection stands in its owner's box: a card comes up out of the file showing
	# what every card left in it shows - a front ([method _unseen_fronts]), so the drawn card does not change picture
	var stand := Basis(Vector3(1, 0, 0), PI * 0.5) * Dealt.FACE_UP
	var kept := stock.kept(way, count, backs, stand, rng, content == "loose")
	for k in kept.taken.size():
		(stood["at_k"] as Array).append(_waits(k, kept.taken[k]))
	out = DrawnOut.around(stock, kept, stood["world"], backs.count(1))
	stood["search"] = kept.looked
	stood["search_kept"] = kept.looked_kept
	if kept.piled:
		stood["return_at"] = kept.back_at
		stood["return_turn"] = kept.back_turn
	# One MultiMesh per printing and card, its cards shared out among them and their places kept (`filed`): a
	# MultiMesh hands no instance's transform back under the dummy renderer of a headless run
	var per := {}
	for n: Variant in format._backs:
		per[n] = []
	stood["filed"] = []
	for xf in kept.rest:
		if not undrawn.is_empty():
			var name: String = undrawn.pop_at(rng.randi_range(0, undrawn.size() - 1))
			(per[name] as Array).append(xf)
			(stood["filed"] as Array).append(xf)
	for n: Variant in per:
		var kinds := format._unseen_kinds(String(n))
		for which in kinds.size():
			var list: Array = []
			for i in (per[n] as Array).size():
				if i % kinds.size() == which:
					list.append((per[n] as Array)[i])
			if list.is_empty():
				continue
			var mesh := format._mesh_for((format._backs[n] as Dictionary)["canvas"].printing.look).duplicate() as ArrayMesh
			# each a card nobody drew, its own front and back
			mesh.surface_set_material(0, (kinds[which] as Array)[0])
			mesh.surface_set_material(1, (kinds[which] as Array)[1])
			mesh.surface_set_material(2, format._edge_mat)
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = mesh
			mm.instance_count = list.size()
			for i in list.size():
				mm.set_instance_transform(i, list[i])
			var inst := MultiMeshInstance3D.new()
			inst.multimesh = mm
			if shoebox:
				inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			format._root3.add_child(inst)
			files.append(inst)
	_keep_searched(shoebox)
	# The highest point of any card in the box, which a card taken out, put back or turned over keeps above: the cards
	# of an open box's file stand over its rim, and a card raised only to the rim is turned with its foot still in view
	# (box_clip_check)
	stood["top_y"] = maxf(inner.position.y, kept.top(size, CardsPart.CARD_T))


## The cards a search looks at are the box's own, one kept in each of its places (`stood["search"]`, when
## `search_kept`): there before the search and after it, each a different card nobody drew, front and back ([method
## _unseen_all], through every printing in turn), so no card appears on a pile as the look begins.
func _keep_searched(shoebox: bool) -> void:
	if not bool(stood.get("search_kept", false)):
		return
	var kinds := format._unseen_all()
	var seats: Array = stood.get("search", [])
	for i in seats.size():
		var card := MeshInstance3D.new()
		card.mesh = format._mesh_for(format._plan.look)
		card.set_surface_override_material(0, (kinds[i % kinds.size()] as Array)[0])
		card.set_surface_override_material(1, (kinds[i % kinds.size()] as Array)[1])
		card.set_surface_override_material(2, format._edge_mat)
		if shoebox:
			card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		card.transform = seats[i]
		format._root3.add_child(card)
		searched.append(card)


## Drawn card [param k]'s place [param xf] in the box, as it waits there: a half turn in its own plane, about its
## middle, when it comes out upside down (reversed, or righted in the hand), so it is pulled out the way it comes up
## ([DrawnOut]). It fills the same room in the file or on the pile either way up.
func _waits(k: int, xf: Transform3D) -> Transform3D:
	var card: Dictionary = (format._plan.pay["cards"] as Array)[k]
	if bool(card.get("reversed", false)) or bool(card.get("righted", false)):
		xf.basis = xf.basis * Basis(Vector3.UP, PI)
	return xf


## A few ordinary small keepsakes rest in the open space at the back of the container.
## They are not cards, so they never enter the draw or the file's inventory.
func _build_box_objects() -> void:
	var inner: AABB = stood["inner"]
	stood["objects_rest"] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([format._plan.seed_value, "box keepsakes"])
	for item: Variant in format._plan.staging.get("keepsakes", []) if format._plan.staging.get("keepsakes") is Array else []:
		var own := PropMakes.to_build("res://data/props/%s.prop.json" % item)
		if own.is_empty():
			continue
		var obj: Node3D = Props.build(own["thing"], own["materials"], hash([format._plan.seed_value, item]))["node"]
		var x := inner.get_center().x + rng.randf_range(-0.28, 0.28) * inner.size.x
		var z := inner.position.z + inner.size.z * rng.randf_range(0.07, 0.13)
		obj.position = Vector3(x, inner.position.y + 0.001, z)
		obj.rotation.y = rng.randf_range(-0.25, 0.25)
		format._root3.add_child(obj)
		objects.append(obj)
		(stood["objects_rest"] as Array).append(obj.transform)


## The planned cards still in the box, by printing. A shoebox repeats those printings to fill
## the physical container - [param want] cards with the drawn ones - without asking the producer to
## enumerate every unseen card.
func _file_inventory(want: int, pad: bool) -> Array:
	var plan: Dictionary = format._plan.pay.get("plan", {}) if format._plan.pay.get("plan") is Dictionary else {}
	var names: Array = []
	var deck: Array = plan.get("deck", []) if plan.get("deck") is Array else []
	if not deck.is_empty():
		for card: Variant in deck:
			if card is Dictionary:
				names.append(TableLook.series_of(format._plan.look, card as Dictionary))
	else:
		var inventory: Dictionary = plan.get("inventory", {}) if plan.get("inventory") is Dictionary else {}
		var counts: Dictionary = inventory.get("printings", {}) if inventory.get("printings") is Dictionary else {}
		for name: Variant in counts:
			for i in maxi(0, int(counts[name])):
				names.append(String(name))
	if names.is_empty():
		for card: Variant in format._plan.pay.get("cards", []) if format._plan.pay.get("cards") is Array else []:
			if card is Dictionary:
				names.append(TableLook.series_of(format._plan.look, card as Dictionary))
	if pad and not names.is_empty():
		var printings := names.duplicate()
		while names.size() < want:
			names.append(printings[names.size() % printings.size()])
	for card: Variant in format._plan.pay.get("cards", []) if format._plan.pay.get("cards") is Array else []:
		if not (card is Dictionary) or names.is_empty():
			continue
		var name := TableLook.series_of(format._plan.look, card as Dictionary)
		var at := names.find(name)
		names.remove_at(at if at >= 0 else 0)
	return names


## What the box holds its cards as, built: `file`, `piles` or `loose` ([constant TableLook.BOX_CONTENTS]) -
## the plan's, unless a box of one pile was filed instead ([method Stocked.way_for]).
func contents() -> String:
	return String(stood.get("contents", format._plan.staging.get("contents", "file")))


## Whether drawn card [param i] goes back in the box after it is shown (its position's `destination`).
func put_back(i: int) -> bool:
	var cards: Array = format._plan.pay.get("cards", []) if format._plan.pay.get("cards") is Array else []
	if i < 0 or i >= cards.size() or not (cards[i] is Dictionary):
		return false
	var p: Variant = (cards[i] as Dictionary).get("position", {})
	return p is Dictionary and String((p as Dictionary).get("destination", "")) == "box"


## Where drawn card [param i] goes when it is put back ([method put_back]): the place it waited in - or, off a pile, on the pile the
## returns go to, each on the last, set down a little off true.
func back_at(i: int) -> Transform3D:
	var cards: Array = format._plan.pay.get("cards", [])
	var placed: Transform3D = (stood["at_k"] as Array)[i]
	if stood.has("return_at"):
		var before := range(i).filter(put_back).size()
		var off := (float(hash([format._plan.seed_value, i, "put back"]) % 1000) / 1000.0 - 0.5) * 0.14
		return Transform3D(Basis(Vector3.UP, float(stood.get("return_turn", 0.0)) + off),
			(stood["return_at"] as Vector3) + Vector3(0.0, float(before) * CardsPart.CARD_T * 1.1, 0.0))
	if contents() != "file":
		var inner: AABB = stood["inner"]
		placed.origin.y = minf(inner.end.y - CardsPart.CARD_T, placed.origin.y + CardsPart.CARD_T * 2.0)
	if bool((cards[i] as Dictionary).get("righted", false)):
		# it waited there upside down ([method _waits]) and goes back the way the hand turned it
		placed.basis = placed.basis * Basis(Vector3.UP, PI)
	return placed


## The cards come out of a box they are filed in (on edge, not lying flat in a tin).
func filed_on_edge() -> bool:
	return not stood.is_empty() and not bool(stood.get("flat", false)) and (stood.get("at_k", []) as Array).size() > 0
