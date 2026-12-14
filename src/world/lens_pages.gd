extends RefCounted
class_name LensPages

## LensPages - a book's pages shown over the frame while its words go on, as a row ([constant SCHEMA]) says: each comes up when it
## is reached and stays until the next, or until the eye is called back to what is behind it ([member calls]) once it has had its
## least. A painted page is a sheet before the lens covering the frame whatever its shape, pushed in slowly, what it loses off its
## height taken from its foot: heads are in a picture's upper part. A book that draws its own pages ([CutoutBook]) has one sheet,
## and goes on from one page to the next without the top between ([method hold]).
##
## Its owner adds each page in order, hands over the calls and what nothing may show before ([method time]), and ticks it with the
## shot it is seen through. A pure function of show time. Test: tests/world/lens_pages_unit.gd.

const SCHEMA := {"type": "record", "fields": {
	"far": {"type": "number", "min": 0.01, "max": 10.0, "default": 0.25,
		"blurb": "How far in front of the lens one hangs (meters)."},
	"fade": {"type": "number", "min": 0.01, "max": 30.0, "default": 0.9,
		"blurb": "How long one takes to come and to go (seconds)."},
	"least": {"type": "number", "min": 0.0, "max": 600.0, "default": 4.5,
		"blurb": "How long one stays before the eye may be called back (seconds)."},
	"hold": {"type": "number", "min": 0.1, "max": 3600.0, "default": 45.0,
		"blurb": "The longest one is pushed in over (seconds): one with no end yet is pushed as one held this long."},
	"push": {"type": "number", "min": 0.0, "max": 5.0, "default": 0.1, "blurb": "How far in it is pushed, a share of it..."},
	"drift": {"type": "number", "min": 0.0, "max": 1.0, "default": 0.012,
		"blurb": "...drifting this far aside (of how far it hangs)."},
	"from_foot": {"type": "fraction", "default": 0.85,
		"blurb": "How much of what it loses off the frame's height comes off its foot: 0 evenly, 1 all of it."}}}

var row := {}
var pages: Array[Page] = []
## When the eye is wanted behind the pages (seconds).
var calls := PackedFloat64Array()
var book: CutoutBook = null
## Those that show, in the order they come up ([method time]).
var shown: Array[Page] = []
var _sheet: MeshInstance3D = null


## A page: the event it is and which of the book's it is (1 up); its sheet (a painted one's) and its picture's width over its
## height; when it was reached, and when it comes up and goes.
class Page:
	var event := 0
	var pic := 0
	var node: MeshInstance3D = null
	var aspect := 1.0
	var reached := INF
	var at := INF
	var going := NAN


func _init(of_row: Dictionary) -> void:
	row = Schema.whole(of_row, SCHEMA)


func _n(key: String) -> float:
	return float(row[key])


static func _sheet_of(tex: Texture2D, over: float, root: Node3D) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	node.mesh = quad
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = tex
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.no_depth_test = true
	mat.render_priority = 100
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# ...a later page always over an earlier one as it fades in: they hang at one depth, and the sort would flip between them
	node.sorting_offset = over
	node.visible = false
	root.add_child(node)
	return node


## Page [param pic] (1 up), which event [param event] shows: [param painted] on a sheet of its own, or none (one not painted yet,
## or a book's own).
func add(event: int, pic: int, painted: Texture2D, root: Node3D) -> void:
	var p := Page.new()
	p.event = event
	p.pic = pic
	if painted != null:
		p.node = _sheet_of(painted, float(pic) * 0.01, root)
		p.aspect = float(painted.get_width()) / maxf(float(painted.get_height()), 1.0)
	pages.append(p)


## The pages drawn by [param b].
func hold(b: CutoutBook, root: Node3D) -> void:
	book = b
	root.add_child(book.viewport)
	_sheet = _sheet_of(book.viewport.get_texture(), 0.0, root)


## Each page's moments worked out from when each was reached and the calls: none comes up before [param opens] (INF or -INF:
## nothing is held), and of two that were reached by then only the latest does.
func time(opens: float) -> void:
	shown = []
	for p in pages:
		p.at = maxf(p.reached, opens) if is_finite(p.reached) and is_finite(opens) else p.reached
	for p in pages:
		p.going = _end(p) if p.at != INF else NAN
		if p.at != INF and p.going > p.at:
			shown.append(p)
	shown.sort_custom(func(a: Page, b: Page) -> bool: return a.at < b.at)


func _end(p: Page) -> float:
	var going := INF
	for o in pages:
		if o.at > p.at or (o.at == p.at and o.event > p.event):
			going = minf(going, o.at)
	for c in calls:
		if c > p.at:
			going = minf(going, maxf(c, p.at + _n("least")))
	return going


## How big one [param aspect] wide for its height stands to cover a frame [param frame] wide for its height at [param lens]: a
## wide page in a tall frame shows its middle.
func size_of(aspect: float, lens: float, frame: float) -> Vector2:
	var f := Cameras.lens(lens, frame) * 2.0 * _n("far")
	return Vector2(maxf(f.x, f.y * aspect), maxf(f.y, f.x / maxf(aspect, 0.01)))


func _faded(p: Page, t: float) -> float:
	return 1.0 - Hands.smooth(clampf((t - p.going) / _n("fade"), 0.0, 1.0))


func _come(p: Page, t: float) -> float:
	return Hands.smooth(clampf((t - p.at) / _n("fade"), 0.0, 1.0))


## The pages at [param t], before shot [param s] in a frame [param frame] wide for its height; [param lens] is the top's own.
func tick(t: float, s: EyeShot, lens: float, frame: float) -> void:
	# ...as wide as the shot's lens sees now
	var k := tan(deg_to_rad(s.fov * 0.5)) / tan(deg_to_rad(lens * 0.5))
	if book != null:
		_tick_book(t, s, Cameras.lens(lens, frame) * 2.0 * _n("far") * k)
		return
	for p in pages:
		if p.node == null:
			continue
		p.node.visible = p.at != INF and t >= p.at and t < p.going + _n("fade") and p.going > p.at
		if not p.node.visible:
			continue
		(p.node.material_override as StandardMaterial3D).albedo_color = Color(1, 1, 1, _come(p, t) * _faded(p, t))
		# ...over its own time where its end is placed already, else over a long hold's
		var u := clampf((t - p.at) / maxf(minf(p.going, p.at + _n("hold")) + _n("fade") - p.at, 0.1), 0.0, 1.0)
		var push := 1.0 + _n("push") * u
		var size := size_of(p.aspect, lens, frame)
		var cut := maxf((size.y * push - Cameras.lens(lens, frame).y * 2.0 * _n("far")) * 0.5, 0.0)
		p.node.transform = s.transform() * Transform3D(Basis.from_scale(Vector3(size.x, size.y, 1.0) * push * k),
			Vector3(sin(float(p.pic) * 2.3) * _n("drift") * u * _n("far"), -cut * _n("from_foot") * k, -_n("far")))


## The page up now (or the last, fading as the view goes back), drawn from the one before it where they come back to back.
func _tick_book(t: float, s: EyeShot, size: Vector2) -> void:
	var cur := -1
	for j in shown.size():
		if shown[j].at <= t and t < shown[j].going + _n("fade"):
			cur = j
	_sheet.visible = cur >= 0
	book.show(cur >= 0)
	if cur < 0:
		return
	var now := shown[cur]
	var before: Page = shown[cur - 1] if cur > 0 else null
	var on := before != null and absf(before.going - now.at) < 0.05
	book.pose_at(t, now.pic - 1, now.at, before.pic - 1 if on else -1, before.at if before != null else 0.0,
		now.going if is_finite(now.going) else INF)
	(_sheet.material_override as StandardMaterial3D).albedo_color = Color(1, 1, 1, (1.0 if on else _come(now, t))
		* _faded(now, t))
	_sheet.transform = s.transform() * Transform3D(Basis.from_scale(Vector3(size.x, size.y, 1.0)), Vector3(0.0, 0.0, -_n("far")))
