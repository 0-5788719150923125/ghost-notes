class_name LeafLeap
extends RefCounted

## LeafLeap - a bound book opened far from where it lay: the leaves between go over as one HEAP, swung about the spine from the
## block they lay on onto the other, and the last few are FANNED one by one to the page wanted - never the book lying at another
## page from one frame to the next. What the bound book ([member OpenBook.leap]) keeps of a leap under way, and where everything
## lies through it ([method lies]): pure, from how thick the two blocks were and are ([BookSection]).
##
## THE HEAP IS A THICK LEAF: its upper face is the page that lay open on the block it leaves, its under face the page that lies
## open once it has landed, each a leaf swung as a turning leaf is (a roll off the spine, an angle about it), and between them
## its edges ([method body]). The block it leaves lies as thick as it will be from the first, the block it lands on as thick as
## it was until it lands. A leap to an earlier page is the same heap played from its end.
##
## Where the wanted page has leaves before it in what is typeset the heap lands those short of it, and they are fanned on; where
## it has none (a section's first spread) it lands past it and they are fanned back.
##
## Test: tests/world/leaf_leap_unit.gd.

## How long the heap takes to go over, and each leaf fanned after it (seconds).
const HEAP_SECS := 1.15
const FAN_SECS := 0.24
## The most leaves fanned after the heap.
const FAN_MOST := 3
## How far over the leaves they pass a heap's faces lie (the book's units), and how much it bows as it goes over (a leaf's
## own: 1).
const OVER := 0.003
const BOW := 0.25
## The thinnest heap that shows edges (the book's units): thinner, it is a leaf.
const EDGE_LEAST := 0.004
## How far short of the spine a leaf starts along its own flat ([LeafLine]'s `PAST_SPINE`), and how many stretches a heap's
## edges are cut in along a page.
const PAST_SPINE := 0.006
const CUTS := 28

var asked := false                       # a leap is coming: the pages open are to be kept as they are drawn
var held := false                        # ...and they are (the book's pages may be typeset again from the next frame)
var within := INF                        # how long the leap may take (seconds: the next word read off the page it lands on)
var t := -1.0                            # seconds into the heap going over, under 0 where none is
var secs := HEAP_SECS                    # ...how long it takes
var fan_secs := FAN_SECS                 # ...and each leaf fanned after it
var back := false                        # to an earlier page: the heap goes from the left block onto the right
var was := Vector2.ZERO                  # the blocks as it began, left and right (the book's units)
var to := Vector2.ZERO                   # ...and as it ends
var at := 0                              # the spread the book lies at as the heap lands
var fanning := false                     # the heap has landed and leaves are fanned on to the page wanted


## Where everything lies part way through a heap going over: heights over the boards, a page 1 wide.
class Lies:
	extends RefCounted
	var left := 0.0                      # how thick the left block lies, and the right
	var right := 0.0
	var crest_l := 0.0                   # where the page open on each meets the spine
	var crest_r := 0.0
	var angle := 0.0                     # how far about the spine the heap has swung (0 on the right block, PI on the left)
	var bow := 0.0                       # ...and how it bows
	var roll_up := Vector4.ZERO          # the face that is up while it lies on the right block: its roll, and where it meets
	var spine_up := 0.0                  # the spine
	var roll_under := Vector4.ZERO       # ...and the face that is up once it lies on the left
	var spine_under := 0.0
	var thick := 0.0                     # how thick the heap is


## A leap begun: from blocks [param from] thick to [param onto], to spread [param target] of a book whose last is [param
## last], back to an earlier page where [param goes_back]. Where it has less time than it takes ([member within]) fewer
## leaves are fanned, then all of it goes quicker, to twice as quick.
func begin(from: Vector2, onto: Vector2, target: int, last: int, goes_back: bool) -> void:
	was = from
	to = onto
	back = goes_back
	var most := FAN_MOST
	while most > 1 and HEAP_SECS + FAN_SECS * float(most) > within:
		most -= 1
	var ahead := back
	var n := mini(most, last - target if ahead else target)
	if n == 0:
		ahead = not ahead
		n = mini(most, last - target if ahead else target)
	at = target + n if ahead else target - n
	var quicker := clampf(within / (HEAP_SECS + FAN_SECS * float(n)), 0.5, 1.0)
	secs = HEAP_SECS * quicker
	fan_secs = FAN_SECS * quicker
	t = 0.0
	asked = false
	held = false
	within = INF
	fanning = false


## Whether the heap is going over.
func running() -> bool:
	return t >= 0.0


## Whether a leap is coming or under way: asked, its heap going over, or its last leaves fanned.
func busy() -> bool:
	return asked or held or t >= 0.0 or fanning


## The heap carried on by [param delta]: whether it has landed (the leaves are fanned on from there).
func on(delta: float) -> bool:
	t += delta
	if t < secs:
		return false
	t = -1.0
	fanning = true
	return true


## A leap dropped where it is: the book lies at the page wanted.
func drop() -> void:
	t = -1.0
	asked = false
	held = false
	within = INF
	fanning = false


## A leaf fanned over, no heap before it or after one: how long it takes (seconds).
func fan() -> float:
	if not fanning:
		fan_secs = FAN_SECS
	fanning = true
	return fan_secs


## How far over the heap is, eased: 0 as it lifts, 1 landed.
func over() -> float:
	return smoothstep(0.0, 1.0, clampf(t / secs, 0.0, 1.0)) if t >= 0.0 else 0.0


## Where everything lies with the heap [param k] over ([method over]). Pure.
func lies(k: float) -> Lies:
	var out := Lies.new()
	# (the block the heap leaves lies as thick as it will be, the one it lands on as thick as it was)
	out.left = minf(was.x, to.x)
	out.right = minf(was.y, to.y)
	var high_l := maxf(was.x, to.x)
	var high_r := maxf(was.y, to.y)
	out.thick = high_r - out.right
	var c0 := BookSection.crest_of(was.x, was.y)
	var c1 := BookSection.crest_of(to.x, to.y)
	var mid := BookSection.crest_of(out.left, out.right)
	var crest := lerpf(c0, mid, smoothstep(0.0, 0.35, k)) if k < 0.5 else lerpf(mid, c1, smoothstep(0.65, 1.0, k))
	out.crest_l = minf(crest, out.left)
	out.crest_r = minf(crest, out.right)
	# as a leaf's turn: from lying on the right block (0) to lying on the left (1)
	var kk := 1.0 - k if back else k
	var on_right := c1 if back else c0
	var on_left := c0 if back else c1
	out.angle = PI * kk
	out.bow = BOW * sin(out.angle)
	var up0 := BookSection.roll_of(high_r, on_right)
	var up1 := BookSection.roll_of(out.left, on_left)
	out.roll_up = up0.lerp(BookSection.turned(up1), kk)
	# (the face that is up lies a hair over the other, on either block)
	out.spine_up = lerpf(high_r - BookSection.rise(up0), out.left - BookSection.rise(up1), kk) + OVER * lerpf(1.0, 0.5, kk)
	var under0 := BookSection.roll_of(out.right, on_right)
	var under1 := BookSection.roll_of(high_l, on_left)
	out.roll_under = under0.lerp(BookSection.turned(under1), kk)
	out.spine_under = lerpf(out.right - BookSection.rise(under0), high_l - BookSection.rise(under1), kk) \
		+ OVER * lerpf(0.5, 1.0, kk)
	return out


## Where the paper [param s] along a leaf lies, (across from the spine, up over the boards): rolled as [param roll], bowed by
## [param bow], swung [param angle] about the spine it meets [param spine] high - as the leaves' shader lays a leaf
## ([LeafLine]).
static func leaf_at(s: float, roll: Vector4, bow: float, angle: float, spine: float) -> Vector2:
	var l := BookSection.line(s, roll, bow) - Vector2(PAST_SPINE, 0.0)
	return Vector2(l.x * cos(angle) - l.y * sin(angle), l.x * sin(angle) + l.y * cos(angle) + spine)


## A point of the heap lying as [param lie]: [param s] along its leaves from the spine, [param deep] through it from its upper
## face (0) to its under face (1).
static func heap_at(lie: Lies, s: float, deep: float) -> Vector2:
	return leaf_at(s, lie.roll_up, lie.bow, lie.angle, lie.spine_up).lerp(
		leaf_at(s, lie.roll_under, lie.bow, lie.angle, lie.spine_under), deep)


## The heap's edges lying as [param lie], between its two faces: its head and its tail at either end of a page [param half]
## deep each way, and its fore-edge - over boards [param floor] high (the book's units), each face flat. Null where it is
## thinner than shows ([constant EDGE_LEAST]). Pure.
static func body(lie: Lies, half: float, floor: float) -> ArrayMesh:
	if lie.thick < EDGE_LEAST:
		return null
	var up := PackedVector2Array()
	var under := PackedVector2Array()
	for i in CUTS + 1:
		# (cut finer toward the spine, where the faces roll)
		var s := pow(float(i) / float(CUTS), 1.6)
		up.append(heap_at(lie, s, 0.0) + Vector2(0.0, floor))
		under.append(heap_at(lie, s, 1.0) + Vector2(0.0, floor))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for z: float in [-half, half]:
		for i in CUTS:
			_quad(st, Vector3(under[i].x, under[i].y, z), Vector3(under[i + 1].x, under[i + 1].y, z),
				Vector3(up[i + 1].x, up[i + 1].y, z), Vector3(up[i].x, up[i].y, z), Vector3(0.0, 0.0, signf(z)))
	var a := up[CUTS]
	var b := under[CUTS]
	var out_way := (a + b) * 0.5 - (up[CUTS - 1] + under[CUTS - 1]) * 0.5
	_quad(st, Vector3(a.x, a.y, -half), Vector3(b.x, b.y, -half), Vector3(b.x, b.y, half), Vector3(a.x, a.y, half),
		Vector3(out_way.x, out_way.y, 0.0))
	st.generate_normals()
	return st.commit()


## A quad into [param st], wound to face [param toward] (Godot's front faces wind clockwise as seen).
static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, toward: Vector3) -> void:
	var ccw := (c - a).cross(d - b).dot(toward) > 0.0
	var pts := [a, c, b, a, d, c] if ccw else [a, b, c, a, c, d]
	for p: Vector3 in pts:
		st.set_uv(Vector2(p.x, p.z))
		st.add_vertex(p)
