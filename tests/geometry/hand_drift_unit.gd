extends "res://tests/unit_ok_case.gd"

## hand_drift_unit - writing that wanders off its lines ([HandDrift]): a child's chalk on a board, against a hand that keeps to
## its lines.
##
## - A line climbs or falls as its row says, smoothly, its neighbors alike, and the next cluster of lines otherwise (control: a
##   row of nothing keeps to its line).
## - Letters lean the way the row does, each a hair differently; the same letter is written the same again, another seed's not.
## - A line drawn under the writing rides its drift, never quite straight (control: a row with no `bar` is the drift alone).
##
##   a unit of tests/geometry/geometry_units_check.gd (`-- --only=hand_drift_unit`)

const CHALK := {"slope": 0.04, "slope_vary": 0.02, "cluster": 2.0, "wave": 6.0, "wave_long": 60.0, "slant": -0.2,
	"slant_vary": 0.1,
	"size": 0.2, "lean": 0.08, "tremor": 3.0, "bar": 4.0, "bar_falls": 0.0}
const STILL := {"slope": 0.0, "slope_vary": 0.0, "wave": 0.0, "slant": 0.0, "slant_vary": 0.0, "size": 0.0, "lean": 0.0,
	"tremor": 0.0,
	"bar": 0.0, "bar_falls": 0.0}


func _init() -> void:
	var chalk := HandDrift.new(CHALK, 3, 90.0, 40.0)
	var still := HandDrift.new(STILL, 3, 90.0, 40.0)
	var falls := 0
	var jump := 0.0
	var off := 0.0
	for line in 12:
		var y := 90.0 * float(line + 1)
		falls += int(chalk.off(0, 1800.0, y) - chalk.off(0, 40.0, y) > 20.0)
		for x in range(40, 1800, 8):
			jump = maxf(jump, absf(chalk.off(0, float(x) + 8.0, y) - chalk.off(0, float(x), y)))
			off = maxf(off, absf(still.off(0, float(x), y)))
	_ok(falls == 12 and jump < 2.0 and off == 0.0,
		"every line falls as its row says, smoothly (%d of 12, at most %.2f px in 8; control: none, on its line)" % [falls, jump])
	var first := chalk.letter(2, 1, Vector2(500, 450), 0)
	_ok(first == HandDrift.new(CHALK, 3, 90.0, 40.0).letter(2, 1, Vector2(500, 450), 0)
		and first != HandDrift.new(CHALK, 4, 90.0, 40.0).letter(2, 1, Vector2(500, 450), 0),
		"a letter is written the same again (control: another seed's)")
	var left := 0
	var sizes := {}
	for k in 100:
		var xf := chalk.letter(k, 0, Vector2(300, 90.0 * float(k % 9)), 0)
		left += int(xf.basis_xform(Vector2.UP).x < 0.0)
		sizes[snappedf(xf.get_scale().x, 0.001)] = true
	_ok(left == 100 and sizes.size() > 40, "letters lean the way the row does, each a size of its own (%d, %d)"
		% [left, sizes.size()])
	var bar := chalk.bar(Vector2(100, 460), 900.0, 0, 450.0, ["under", 2])
	var strays := 0.0
	for p in bar:
		strays = maxf(strays, absf(p.y - 460.0 - chalk.off(0, p.x, 450.0)))
	var flat := still.bar(Vector2(100, 460), 900.0, 0, 450.0, ["under", 2])
	_ok(strays > 0.1 and strays <= 4.0 and is_equal_approx(bar[-1].x, 1000.0)
		and Array(flat).all(func(p: Vector2) -> bool: return p.y == 460.0),
		"a line drawn rides the drift, not quite straight (%.2f px off it; control: straight)" % strays)
	quit(0 if _fails == 0 else 1)
