extends RefCounted
class_name Massing

## Massing - how a building is put together out of blocks, so a street of one house is not one house many times: a thing's own
## materials and size, its blocks drawn anew by a seed. A block stands on the ground and more stand on it, again and again until
## it is as tall as its variant goes: one set back, a pair side by side (both alike, or one left a terrace while the other goes on
## up), a corner turret, a row of small ones all alike, wings round a court - or nothing, a flat roof. Each block has its parapet,
## its roof and its windows, and the lowest its door.
##
## A member of a distribution asks for it with `massing` ([Distribution]), a record of [constant SCHEMA]: how many storeys, and
## how common each way of going on is beside the others. Its variants run from the fewest storeys to the most, so a law's
## `variant` may follow how tall a copy is.
##
## The parts are named materials the thing has ([constant ROLES]): one it lacks is made of its walls, and has no windows or door
## without those.
##
## Use: [method of] on a thing as [Props] builds one; pure, on any thread. Test: tests/geometry/massing_unit.gd.

## What a block's parts are made of, by the material's name, the first the thing has.
const ROLES := {"wall": ["wall", "base", "stone"], "roof": ["roof", "wall"], "trim": ["trim", "wall"], "window": ["window"],
	"door": ["door"]}
## The most blocks one building has.
const BLOCKS_MOST := 14

const SCHEMA := {"type": "record", "fields": {
	"storeys": {"type": "vec2", "default": [1.0, 5.0],
		"blurb": "The fewest and the most storeys, the first variant to the last."},
	"plain": {"type": "number", "min": 0.0, "max": 20.0, "default": 1.0,
		"blurb": "How common it is, beside the others, that nothing more stands on a block: a flat roof."},
	"back": {"type": "number", "min": 0.0, "max": 20.0, "default": 2.0,
		"blurb": "...one smaller block set back on it, to a side."},
	"pair": {"type": "number", "min": 0.0, "max": 20.0, "default": 3.0,
		"blurb": "...two side by side, one going on up farther than the other."},
	"twins": {"type": "number", "min": 0.0, "max": 20.0, "default": 1.5, "blurb": "...two side by side, alike in everything."},
	"corner": {"type": "number", "min": 0.0, "max": 20.0, "default": 1.0, "blurb": "...a narrow turret at one corner, tall."},
	"row": {"type": "number", "min": 0.0, "max": 20.0, "default": 0.7, "blurb": "...three or four small ones in a row, alike."},
	"wings": {"type": "number", "min": 0.0, "max": 20.0, "default": 1.0,
		"blurb": "...two long ones meeting at a corner, a terrace between."}}}

const WAYS := ["plain", "back", "pair", "twins", "corner", "row", "wings"]


## What one building is made with as it is put together.
class Making:
	var mats := {}
	var parts: Array = []
	var weights := {}
	var storey := 2.0
	var blocks := 0
	var top := 0          # the storeys it goes to


## [param thing] with its parts made anew: as wide and deep as [param size] (cm, its own box), [param told] ([constant SCHEMA])
## read at [param f] (0 the fewest storeys to 1 the most), drawn with [param seed]. As it was where it has no walls to build with.
static func of(thing: Dictionary, materials: Dictionary, size: Vector3, told: Dictionary, f: float, seed: int) -> Dictionary:
	var said: Dictionary = Schema.filled(told, SCHEMA)
	var m := Making.new()
	for role: String in ROLES:
		for name: String in ROLES[role]:
			if materials.has(name) and not m.mats.has(role):
				m.mats[role] = name
	if not m.mats.has("wall") or size.x <= 0.0 or size.y <= 0.0 or size.z <= 0.0:
		return thing
	var range_of: Array = said["storeys"]
	m.top = maxi(roundi(lerpf(float(range_of[0]), float(range_of[1]), clampf(f, 0.0, 1.0))), 1)
	m.storey = size.y / maxf(float(range_of[0]) + float(range_of[1]), 2.0) * 2.0
	for way: String in WAYS:
		m.weights[way] = float(said[way])
	var dice := RandomNumberGenerator.new()
	dice.seed = seed
	var ground := Rect2(-size.x * 0.5, -size.z * 0.5, size.x, size.z)
	# (its foot is now and then two bodies at once, of two heights)
	if m.top > 1 and dice.randf() < 0.3:
		var split := _halves(ground, dice.randf_range(0.36, 0.64), 0.0)
		var low := dice.randi_range(0, 1)
		for k in 2:
			_block(m, split[k], 0.0, 0 if k != low else maxi(m.top - dice.randi_range(1, 2), 0), dice, k == 0)
	else:
		_block(m, ground, 0.0, 0, dice, true)
	var out := thing.duplicate(false)
	out["parts"] = m.parts
	return out


## Rect [param r] cut in two across its longer side, the first [param share] of it, [param gap] (cm) between them.
static func _halves(r: Rect2, share: float, gap: float) -> Array[Rect2]:
	if r.size.x >= r.size.y:
		var w := r.size.x * share
		return [Rect2(r.position, Vector2(w - gap * 0.5, r.size.y)),
			Rect2(r.position + Vector2(w + gap * 0.5, 0.0), Vector2(r.size.x - w - gap * 0.5, r.size.y))]
	var d := r.size.y * share
	return [Rect2(r.position, Vector2(r.size.x, d - gap * 0.5)),
		Rect2(r.position + Vector2(0.0, d + gap * 0.5), Vector2(r.size.x, r.size.y - d - gap * 0.5))]


## A block over [param r] standing at [param y] (cm), [param from] storeys up already, and what stands on it; [param front]: the
## door is in it.
static func _block(m: Making, r: Rect2, y: float, from: int, dice: RandomNumberGenerator, front := false) -> void:
	if m.blocks >= BLOCKS_MOST or minf(r.size.x, r.size.y) < m.storey * 0.4:
		return
	m.blocks += 1
	var left := m.top - from
	var tall := mini(1 + (1 if left > 2 and dice.randf() < 0.45 else 0), maxi(left, 1))
	var h := m.storey * float(tall) * dice.randf_range(0.92, 1.06)
	var mid := r.get_center()
	var lip := m.storey * 0.16
	_box(m, "wall", Vector3(mid.x, y, mid.y), Vector3(r.size.x, h, r.size.y))
	_box(m, "roof", Vector3(mid.x, y + h, mid.y), Vector3(r.size.x - lip, lip * 0.5, r.size.y - lip))
	m.parts.append({"shape": "extrude", "outline": "rect", "material": m.mats["trim"], "name": "parapet %d" % m.blocks,
		"at": [mid.x, y + h - lip * 0.4, mid.y], "size": [r.size.x + lip * 0.6, r.size.y + lip * 0.6], "height": lip * 1.7,
		"wall": lip})
	_openings(m, r, y, tall, dice, front)
	left -= tall
	if left <= 0:
		return
	var on := y + h
	var up := from + tall
	var edge := m.storey * 0.2
	var inner := r.grow(-edge)
	if minf(inner.size.x, inner.size.y) < m.storey * 0.6:
		return
	match _way(m, inner, dice, up == tall and m.top > 1):
		"back":
			var keep := Vector2(dice.randf_range(0.5, 0.82), dice.randf_range(0.5, 0.82))
			var size := inner.size * keep
			_block(m,
				Rect2(inner.position + (inner.size - size) * Vector2(dice.randi_range(0, 1), dice.randi_range(0, 2) * 0.5), size),
				on, up, dice)
		"pair":
			var halves := _halves(inner, dice.randf_range(0.38, 0.62), m.storey * dice.randf_range(0.15, 0.6))
			var goes := dice.randi_range(0, 1)
			_block(m, halves[goes], on, up, dice)
			_block(m, halves[1 - goes], on, maxi(m.top - 1, up), dice)
		"twins":
			var halves := _halves(inner, 0.5, m.storey * dice.randf_range(0.3, 0.9))
			var seed := dice.randi()
			for half in halves:
				dice.seed = seed
				_block(m, half, on, up, dice)
		"corner":
			var side := minf(minf(inner.size.x, inner.size.y) * 0.42, m.storey * 1.5)
			var size := Vector2(side, side)
			_block(m, Rect2(inner.position + (inner.size - size) * Vector2(dice.randi_range(0, 1), dice.randi_range(0, 1)), size),
				on, up,
				dice)
		"row":
			var n := dice.randi_range(3, 4)
			var along := inner.size.x >= inner.size.y
			var step := (inner.size.x if along else inner.size.y) / float(n)
			var deep := dice.randf_range(0.45, 0.8)
			var seed := dice.randi()
			for k in n:
				dice.seed = seed
				var size := Vector2(step * 0.78, inner.size.y * deep) if along else Vector2(inner.size.x * deep, step * 0.78)
				_block(m,
					Rect2(inner.position + (Vector2(step * float(k), 0.0) if along else Vector2(0.0, step * float(k))), size), on,
					m.top - 1, dice)
		"wings":
			var wide := inner.size * Vector2(dice.randf_range(0.34, 0.46), dice.randf_range(0.34, 0.46))
			var right := dice.randi_range(0, 1)
			_block(m, Rect2(inner.position, Vector2(inner.size.x, wide.y)), on, up, dice)
			_block(m, Rect2(inner.position + Vector2((inner.size.x - wide.x) * float(right), wide.y),
				Vector2(wide.x, inner.size.y - wide.y)), on, maxi(m.top - 1, up), dice)


## How a block goes on, drawn by how common each way is: never a flat roof where [param must], and no way that has no room on
## [param r].
static func _way(m: Making, r: Rect2, dice: RandomNumberGenerator, must: bool) -> String:
	var long := maxf(r.size.x, r.size.y)
	var short := minf(r.size.x, r.size.y)
	var open: Array[String] = []
	var total := 0.0
	for way: String in WAYS:
		if way == "plain" and must or way in ["pair", "twins"] and long < m.storey * 2.0 or way == "row" and long < m.storey \
			* 3.2 \
				or way == "wings" and short < m.storey * 2.4:
			continue
		open.append(way)
		total += float(m.weights[way])
	var at := dice.randf() * total
	for way in open:
		at -= float(m.weights[way])
		if at < 0.0:
			return way
	return "back"


static func _box(m: Making, role: String, at: Vector3, size: Vector3) -> void:
	m.parts.append({"shape": "box", "round": 0.0, "material": m.mats[role], "name": "%s %d" % [role, m.blocks],
		"at": [at.x, at.y, at.z],
		"size": [size.x, size.y, size.z]})


## The windows of a block over [param r], [param tall] storeys from [param y] up, on the sides drawn, and the door of the front.
static func _openings(m: Making, r: Rect2, y: float, tall: int, dice: RandomNumberGenerator, front: bool) -> void:
	var mid := r.get_center()
	var pane := m.storey * 0.3
	for side in 4:
		var wide := r.size.x if side % 2 == 0 else r.size.y
		var out := (r.size.y if side % 2 == 0 else r.size.x) * 0.5
		var turn := float(side) * 90.0
		var away := Vector2(sin(deg_to_rad(turn)), cos(deg_to_rad(turn)))
		var along := Vector2(away.y, -away.x)
		var door := -1.0
		if side == 0 and front and m.mats.has("door"):
			door = dice.randf_range(0.25, 0.75)
			var p := mid + away * out + along * (door - 0.5) * wide
			m.parts.append({"shape": "box", "round": 0.0, "material": m.mats["door"], "name": "door", "at": [p.x, y, p.y],
				"size": [minf(m.storey * 0.46, wide * 0.4), m.storey * 0.66, m.storey * 0.12]})
		if not m.mats.has("window"):
			continue
		var n := clampi(int(wide / (m.storey * 1.15)), 1, 4)
		for level in tall:
			for k in n:
				var f := (float(k) + 0.5) / float(n)
				if dice.randf() < 0.45 or level == 0 and door >= 0.0 and absf(f - door) * wide < m.storey * 0.6:
					continue
				var p := mid + away * (out + m.storey * 0.02) + along * (f - 0.5) * wide
				m.parts.append({"shape": "face", "outline": "rect", "material": m.mats["window"], "lit": 0.9,
					"name": "window %d %d %d %d" % [m.blocks, side, level, k],
						"at": [p.x, y + m.storey * (float(level) + 0.56), p.y],
					"size": [pane, pane * 1.05], "turn": [0.0, turn, 0.0]})
