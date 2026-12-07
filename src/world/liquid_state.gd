extends RefCounted
class_name LiquidState

## LiquidState - a liquid as a bake steps it ([member WorkPhysics._liq]): how much is in it (`v`, cubic meters), its surface's
## tilt and how fast it tilts (`d`, `dd`), how it swirls and how far it has turned, where its middle was the last two steps (for
## how it is pushed), its color, the fill its work last set (`f`, -1 for none), a stream's landing on it (`hit`), its waves, the
## vessel whose surface it shares (`dipped`, -1 for none) and what was asked of it as it was last left. Once stepped: its
## surface's middle and normal (`c`, `n`), how high it stands, and its last step's answer (`lw`).

var v := 0.0
var d := Vector2.ZERO
var dd := Vector2.ZERO
var swirl := 0.0
var angle := 0.0
var c1 := Vector3.INF
var c2 := Vector3.INF
var color := Color.WHITE
var f := -1.0
var hit := Vector4.ZERO
var w: Dictionary = {}                # its waves ([method SurfaceWaves.fresh])
var dipped := -1
var core := 0.0
var was := Vector2(-1.0, 0.0)
var has_c := false
var c := Vector3.ZERO                 # its surface's middle, once stepped
var n := Vector3.UP
var q := 0.0
var r2 := 0.0
var sunk := false
var has_lw := false
var lw: Dictionary = {}               # its last step's answer ([method WorkPhysics._liquids_step])


## A copy of its own (a checkpoint): its waves and last answer copied too.
func copy() -> LiquidState:
	var out := LiquidState.new()
	out.v = v
	out.d = d
	out.dd = dd
	out.swirl = swirl
	out.angle = angle
	out.c1 = c1
	out.c2 = c2
	out.color = color
	out.f = f
	out.hit = hit
	out.w = w.duplicate(true)
	out.dipped = dipped
	out.core = core
	out.was = was
	out.has_c = has_c
	out.c = c
	out.n = n
	out.q = q
	out.r2 = r2
	out.sunk = sunk
	out.has_lw = has_lw
	out.lw = lw.duplicate(true)
	return out


## Written out by name, what it was given first and then what a step has set (the number a table's physics is: no object in
## it, whose hash would be its own).
func to_dict() -> Dictionary:
	var out := {"v": v, "d": d, "dd": dd, "swirl": swirl, "angle": angle, "c1": c1, "c2": c2, "color": color, "f": f, "hit": hit,
		"w": w, "dipped": dipped, "core": core, "was": was}
	if has_c:
		out["c"] = c
		out["n"] = n
		out["q"] = q
	if r2 != 0.0:
		out["r2"] = r2
	if sunk:
		out["sunk"] = sunk
	if has_lw:
		out["lw"] = lw
	return out
