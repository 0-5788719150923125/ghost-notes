extends "res://tests/unit_ok_case.gd"

## A bound book opened far from where it lay ([LeafLeap]), its blocks a scripture's, forward to a later page and back:
##
##   Where it lands: a leap lands a few leaves short of the page wanted and they are fanned on the way the heap went - past it,
##   fanned back, where the page has none before it; never more than [constant LeafLeap.FAN_MOST]; and with less time than it
##   takes it fans fewer and goes quicker, to twice as quick. Control: a leap with all the time it wants takes its own time.
##
##   The heap lies on the blocks at its ends: as it lifts its upper face lies where the page open lay and its under face on the
##   block it leaves, and landed its under face is the page open on the other block - a hair over each. The blocks lie as the
##   heap leaves them, and with it they are the whole book. Control: the heap half way over lies on neither.
##
##   The heap keeps its thickness: half way over its faces stand apart by about what its leaves are thick, and nothing of it
##   goes under the boards. A leap back is the leap forward played from its end.
##
##   Its edges: a heap thick enough to show them has a body between its faces, from the spine to its fore-edge. Control: a heap
##   of a few leaves has none.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=leaf_leap_unit`)

const WAS := Vector2(0.055, 0.125)
const TO := Vector2(0.09, 0.09)


func _init() -> void:
	print("leaf_leap_unit")
	_lands()
	_ends()
	_thick()
	_edges()
	quit(1 if _fails > 0 else 0)


func _lands() -> void:
	var leap := LeafLeap.new()
	leap.begin(WAS, TO, 6, 9, false)
	_ok(leap.at == 6 - LeafLeap.FAN_MOST and leap.running() and not leap.fanning,
		"a leap on lands %d leaves short of the page wanted (at %d of 6)" % [LeafLeap.FAN_MOST, leap.at])
	leap.begin(TO, WAS, 6, 9, true)
	_ok(leap.at == 9, "a leap back lands past it, as far as there are leaves (at %d of 6, the last 9)" % leap.at)
	leap.begin(WAS, TO, 0, 9, false)
	_ok(leap.at == LeafLeap.FAN_MOST, "a page with none before it is landed past and fanned back to (at %d of 0)" % leap.at)
	leap.begin(WAS, TO, 0, 0, false)
	_ok(leap.at == 0, "...and a book of one spread is landed on")
	var own := leap.secs
	leap.within = 0.9
	leap.begin(WAS, TO, 6, 9, false)
	_ok(leap.at == 5 and leap.secs < own and leap.secs >= LeafLeap.HEAP_SECS * 0.5 - 1e-6,
		"with less time than it takes it fans one leaf and goes quicker, never past twice as quick (%.2f s)" % leap.secs)
	_ok(is_equal_approx(own, LeafLeap.HEAP_SECS) and is_inf(leap.within), "control: a leap with all its time takes its own")
	var landed := false
	for i in 200:
		if leap.on(0.02):
			landed = true
			break
	_ok(landed and not leap.running() and leap.fanning and leap.busy(), "the heap lands, and its last leaves are fanned")
	leap.drop()
	_ok(not leap.busy(), "...and a leap dropped is over")


func _ends() -> void:
	var leap := LeafLeap.new()
	leap.begin(WAS, TO, 6, 9, false)
	var lift := leap.lies(0.0)
	var land := leap.lies(1.0)
	var mid := leap.lies(0.5)
	var s := 0.8
	var up0 := LeafLeap.heap_at(lift, s, 0.0)
	var under0 := LeafLeap.heap_at(lift, s, 1.0)
	_ok(absf(up0.y - WAS.y) < LeafLeap.OVER * 1.5 and absf(under0.y - TO.y) < LeafLeap.OVER * 1.5 and up0.x > 0.7,
		"as it lifts its upper face lies where the right page lay and its under face on the block left (%.3f, %.3f)"
		% [up0.y, under0.y])
	var up1 := LeafLeap.heap_at(land, s, 0.0)
	var under1 := LeafLeap.heap_at(land, s, 1.0)
	_ok(absf(under1.y - TO.x) < LeafLeap.OVER * 1.5 and absf(up1.y - WAS.x) < LeafLeap.OVER * 1.5 and under1.x < -0.7
		and under1.y > up1.y,
		"landed its under face is the page open on the left block, over its upper face (%.3f, %.3f)" % [under1.y, up1.y])
	_ok(is_equal_approx(lift.left, WAS.x) and is_equal_approx(lift.right, TO.y)
		and is_equal_approx(lift.left + lift.right + lift.thick, WAS.x + WAS.y)
		and lift.crest_l <= lift.left and lift.crest_r <= lift.right,
		"the blocks lie as the heap leaves them, and with it they are the whole book")
	var up_mid := LeafLeap.heap_at(mid, s, 0.0)
	_ok(up_mid.y > WAS.y + 0.3 and absf(up_mid.x) < 0.3, "control: half way over it stands over the spine (%s)" % up_mid)


func _thick() -> void:
	var leap := LeafLeap.new()
	leap.begin(WAS, TO, 6, 9, false)
	var back := LeafLeap.new()
	back.begin(Vector2(TO.x, TO.y), Vector2(WAS.x, WAS.y), 2, 9, true)
	var thick := WAS.y - TO.y
	var low := INF
	var same := true
	for i in 21:
		var k := float(i) / 20.0
		var lie := leap.lies(k)
		var other := back.lies(1.0 - k)
		for j in 11:
			var s := float(j) / 10.0
			for deep: float in [0.0, 0.5, 1.0]:
				var p := LeafLeap.heap_at(lie, s, deep)
				low = minf(low, p.y)
				same = same and p.distance_to(LeafLeap.heap_at(other, s, deep)) < 1e-4
	var mid := leap.lies(0.5)
	var apart := LeafLeap.heap_at(mid, 0.8, 0.0).distance_to(LeafLeap.heap_at(mid, 0.8, 1.0))
	_ok(apart > thick * 0.6 and apart < thick * 1.6,
		"half way over its faces stand about its leaves' thickness apart (%.3f of %.3f)" % [apart, thick])
	_ok(low >= 0.0, "nothing of it goes under the boards (lowest %.4f)" % low)
	_ok(same, "a leap back is the leap forward played from its end")


func _edges() -> void:
	var leap := LeafLeap.new()
	leap.begin(WAS, TO, 6, 9, false)
	var lie := leap.lies(0.3)
	var body := LeafLeap.body(lie, 0.7, -0.04)
	var box := body.get_aabb() if body != null else AABB()
	var tip := LeafLeap.heap_at(lie, 1.0, 0.0)
	_ok(body != null and absf(box.size.z - 1.4) < 1e-4 and box.end.x >= tip.x - 0.01 and box.position.x < 0.01,
		"a thick heap has a body between its faces, from the spine to its fore-edge and from head to tail")
	var few := LeafLeap.new()
	few.begin(TO, TO + Vector2(0.001, -0.001), 6, 9, false)
	_ok(LeafLeap.body(few.lies(0.3), 0.7, -0.04) == null, "control: a heap of a few leaves shows none")
