extends RefCounted
class_name PageStaging

## PageStaging - where a page's cast stands on its set and what its frame holds, as a row of `data/stagings/` ([constant SCHEMA])
## says.
##
## A SET IS A STAGE, its height one unit, its eye level `horizon` down it: a figure stands with its feet on the floor at a depth -
## at the middle depth its feet `feet` down and a person of `person_cm` `person` tall, nearer lower and bigger, farther higher and
## smaller. An angle the set is seen from may say its own ([member CutoutWords.ANGLES]). The cast stands left to right as the page
## lists it, round where on the set the page is (`where`, else where the last page on the set was); a row too wide for the frame
## stands closer, overlapping, and only then steps back as a whole. A wide page frames everyone in it; a close one frames who or
## what it is close on, as close as its shot ([member CutoutWords.SHOTS]).
##
## Pure: a page, how big each of its cast is drawn and the pages before it in, a [StickerPage] out ([method lay]).
## Test: tests/world/page_staging_unit.gd.

const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What it is."},
	"blurb": {"type": "text", "required": true, "blurb": "How it stands and frames them, in a sentence."},
	"horizon": {"type": "fraction", "required": true, "blurb": "Eye level, a share of the set's height from its top."},
	"feet": {"type": "number", "min": 0.0, "max": 3.0, "required": true,
		"blurb": "The middle depth's floor, a share of the set's height."},
	"person": {"type": "number", "min": 0.01, "max": 3.0, "required": true,
		"blurb": "How tall a person stands there, a share of the set's height..."},
	"person_cm": {"type": "number", "min": 1.0, "max": 1000.0, "default": 175.0, "blurb": "...one this tall (centimeters)."},
	"near": {"type": "number", "min": 0.1, "max": 5.0, "required": true, "blurb": "How much bigger one who is near stands."},
	"far": {"type": "number", "min": 0.1, "max": 5.0, "required": true, "blurb": "How much smaller one who is far stands."},
	"gap": {"type": "number", "min": 0.0, "max": 2.0, "default": 0.05, "blurb": "The room between two of a row (set heights)."},
	"row_most": {"type": "fraction", "default": 0.86, "blurb": "The most of the widest frame a row takes."},
	"overlap": {"type": "fraction", "default": 0.3,
		"blurb": "The most of the narrower of two neighbors the other covers, over the row."},
	"back_rank": {"type": "number", "min": 0.1, "max": 5.0, "default": 0.86, "blurb": "The depth of a second rank..."},
	"ranks_from": {"type": "count", "default": 3,
		"blurb": "...which this many people or more stand in, the taller half of them behind, each between two in front."},
	"where": {"type": "map", "of": {"type": "fraction"}, "required": true,
		"blurb": "Where on a set each `where` of a page is, a share of its width."},
	"frame_least": {"type": "number", "min": 0.01, "max": 2.0, "default": 0.46,
		"blurb": "The tightest a page framing everyone is (set heights)."},
	"room": {"type": "record", "required": true, "blurb": "What it leaves round them, shares of what it frames.", "fields": {
		"head": {"type": "number", "min": 0.0, "max": 3.0, "required": true, "blurb": "Above the heads."},
		"side": {"type": "number", "min": 0.0, "max": 3.0, "required": true, "blurb": "At the sides."},
		"foot": {"type": "number", "min": 0.0, "max": 3.0, "required": true, "blurb": "Below the feet."}}},
	"close": {"type": "record", "required": true, "blurb": "A close page.", "fields": {
		"usual": {"type": "key", "required": true,
			"blurb": "The shot of one that says none: on a body, its frame's height is `body`."},
		"body": {"type": "number", "min": 0.01, "max": 3.0, "required": true,
			"blurb": "The frame's height on a body, a share of their standing height."},
		"thing": {"type": "number", "min": 0.1, "max": 20.0, "required": true,
			"blurb": "The frame's height on a thing, of the thing's."},
		"behind": {"type": "number", "min": 0.01, "max": 3.0, "required": true,
			"blurb": "The height of the set framed behind a face, a share of their standing height."},
		"wide": {"type": "number", "min": 0.01, "max": 10.0, "required": true,
			"blurb": "A drawing wider than this share of its height is framed whole: its head may be at either end."},
		"eyes_off": {"type": "fraction", "required": true,
			"blurb": "How far off the eyes an extreme close sits toward where they look, a share of its width."}}},
	"push": {"type": "fraction", "default": 0.04, "blurb": "How far in the slow push of a page ends, a share of its frame."},
	"push_takes": {"type": "number", "min": 0.1, "max": 600.0, "default": 7.0, "blurb": "How long most of it takes (seconds)."},
	"shown": {"type": "record", "default": {}, "fields": CutoutBook.SHOWN, "blurb": "How a page is shown ([CutoutBook])."}}}

var row := {}
## The frame's width over its height.
var aspect := 16.0 / 9.0
var _horizon := 0.0
var _feet := 0.0
var _person := 0.0
var _person_cm := 175.0
var _gap := 0.0
var _push := 0.0
var _push_takes := 1.0
var _close := {}


func _init(of_row: Dictionary, frame_aspect := 16.0 / 9.0) -> void:
	row = Schema.whole(of_row, SCHEMA)
	aspect = maxf(frame_aspect, 0.1)
	_horizon = float(row["horizon"])
	_feet = float(row["feet"])
	_person = float(row["person"])
	_person_cm = float(row["person_cm"])
	_gap = float(row["gap"])
	_push = float(row["push"])
	_push_takes = float(row["push_takes"])
	_close = row["close"]


static func of(key: String, frame_aspect := 16.0 / 9.0) -> PageStaging:
	return PageStaging.new(Data.read("stagings", key), frame_aspect)


# --- the stage


## The stage a set is seen as from angle [param angle] ([member CutoutWords.ANGLES]): `{horizon, feet, person}`, shares of the
## set's height.
func stage_of(angle: String) -> Dictionary:
	var said: Dictionary = CutoutWords.ANGLES.get(angle, {})
	return {"horizon": float(said.get("horizon", _horizon)), "feet": float(said.get("feet", _feet)),
		"person": float(said.get("person", _person))}


## A diagram of the stage of angle [param angle] ([method stage_of]) for the painter, [param px] wide at 3:2: eye level a gray
## line across it, the floor below shaded with lines where it recedes (on a side view, its far edge and the line walked along),
## and the middle depth's floor a darker line. Lines and flat fills only, so it is drawn at once.
func stage_guide(angle: String, px := 768) -> Image:
	var w := px
	var h := px * 2 / 3
	var st := stage_of(angle)
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	img.fill(Color(1, 1, 1))
	var hy := clampi(roundi(float(st["horizon"]) * h), 0, h - 1)
	var fy := clampi(roundi(float(st["feet"]) * h), 0, h - 1)
	img.fill_rect(Rect2i(0, hy, w, h - hy), Color(0.86, 0.86, 0.86))
	if not bool((CutoutWords.ANGLES.get(angle, {}) as Dictionary).get("travel", false)):
		# ...the floor receding toward eye level: a line at each of these distances, the middle depth's at 1
		for z: float in [6.0, 3.5, 2.2, 1.5, 0.75, 0.55, 0.42]:
			var y := roundi(hy + (fy - hy) / z)
			if y > hy and y < h:
				img.fill_rect(Rect2i(0, y, w, 1), Color(0.62, 0.62, 0.62))
	img.fill_rect(Rect2i(0, maxi(hy - 1, 0), w, 3), Color(0.45, 0.45, 0.45))
	img.fill_rect(Rect2i(0, maxi(fy - 2, 0), w, 5), Color(0.2, 0.2, 0.2))
	return img


## How tall one of [param cm] stands at depth [param depth], where a person stands [param person] (set heights).
func stands(cm: float, person: float, depth: float) -> float:
	return person * cm / _person_cm * depth


## The depth of one said to stand [param said] (`near`, `far`), [param unsaid] where neither.
func depth_of(said: String, unsaid: float) -> float:
	return float(row[said]) if said in ["near", "far"] else unsaid


# --- laying a page out


## Page [param p] laid out on a set [param wide] as wide as high, its members left to right with their closes for the talk over
## it. [param before]: the last page laid there, null for none. [param tall]: how tall one of its cast is (centimeters), by its
## entry. [param made]: one of its cast ready to lay, its drawing's size at the middle depth, `(entry, the depth it stands at
## where it says none, how tall a person is, the angle, whether it stands at the middle depth whatever it says) -> StickerMember`,
## null for no drawing. [param apart_step]: a walker's step from the next one's (seconds).
func lay(p: Dictionary, wide: float, before: StickerPage, tall: Callable, made: Callable, apart_step := 0.0) -> StickerPage:
	var angle := Registry.key_in(CutoutWords.ANGLES, p.get("angle"), CutoutPages.WIDE)
	var seen: Dictionary = CutoutWords.ANGLES[angle]
	var stage := stage_of(angle)
	var person := float(stage["person"])
	var out := StickerPage.new()
	out.fx = p.get("fx", []) if p.get("fx") is Array else []
	out.close = String(p.get("close", ""))
	out.shot = String(p.get("shot", ""))
	out.horizon = float(stage["horizon"])
	out.feet = float(stage["feet"])
	out.travel = bool(seen.get("travel", false))
	out.wide = wide
	out.whole = bool(seen.get("whole", false))
	out.apart = bool(seen.get("apart", false))
	out.parallax = float(seen.get("parallax", 1.0))
	var level := out.travel or out.apart
	var members: Array[StickerMember] = []
	for placed in _ranked(p.get("cast", []) if p.get("cast") is Array else [], tall, level):
		var m: StickerMember = made.call(placed.entry, float(row["back_rank"]) if placed.behind else 1.0, person, angle, level)
		if m != null:
			m.behind = placed.behind
			members.append(m)
	var rects := _row(members, out, String(p.get("where", "")), before)
	if out.apart:
		rects = _apart(members, out, person)
	_face(members, rects, out, apart_step)
	out.frame = _frame_of(out)
	for d in out.members:
		if not d.thing and not d.face:
			var sized := {}
			for size: String in CutoutWords.SHOTS:
				sized[size] = _frame_on(d, wide, size)
			out.closes[d.key] = sized
	# ...a cast standing apart has no shot of the whole: it is laid on its first one's single
	if out.apart:
		for d in out.members:
			if out.closes.has(d.key):
				var single: Array = out.closes[d.key][_close["usual"]]
				out.frame = single[0]
				out.subject = single[1]
				break
	return out


## One of a page's cast as it is listed, and whether it stands in the back rank.
class Placed:
	var entry := {}
	var behind := false

	func _init(of_entry: Dictionary, back: bool) -> void:
		entry = of_entry
		behind = back


# A page's cast [param raw] in the order it stands: of those whose depth the page leaves unsaid, where they are enough for two
# ranks and not all on one [param level], the taller half behind, each after the one in front it stands beside, in the places the
# unsaid stood in the list; the rest as listed.
func _ranked(raw: Array, tall: Callable, level: bool) -> Array[Placed]:
	var out: Array[Placed] = []
	var unsaid: Array[int] = []
	var height := {}
	for j in raw.size():
		var d: Dictionary = raw[j]
		out.append(Placed.new(d, false))
		if not d.has("thing") and String(d.get("depth", "")).is_empty():
			height[j] = float(tall.call(d))
			unsaid.append(j)
	if level or unsaid.size() < int(row["ranks_from"]):
		return out
	var by_height := unsaid.duplicate()
	by_height.sort_custom(func(a: int, b: int) -> bool:
		return float(height[a]) > float(height[b]) or (is_equal_approx(float(height[a]), float(height[b])) and a < b))
	var back := by_height.slice(0, unsaid.size() / 2)
	var fronts := unsaid.filter(func(j: int) -> bool: return not back.has(j))
	var backs := unsaid.filter(func(j: int) -> bool: return back.has(j))
	var seq: Array[int] = []
	for f in fronts.size():
		seq.append(fronts[f])
		if f < backs.size():
			seq.append(backs[f])
	for q in unsaid.size():
		out[unsaid[q]] = Placed.new(raw[seq[q]], back.has(seq[q]))
	return out


# Where each of [param members] stands in a row on [param out], whose middle it sets: the front row at the middle depth, closer
# where it is too wide for any frame and only then stepped back as a whole, and the back rank between them. Each is a rect and how
# far it stepped back.
func _row(members: Array[StickerMember], out: StickerPage, where: String, before: StickerPage) -> Array[Rect2]:
	var front := members.filter(func(m: StickerMember) -> bool: return not m.behind)
	var row_w := 0.0
	var tight := 0.0
	for j in front.size():
		row_w += front[j].w
		if j > 0:
			tight += float(row["overlap"]) * minf(front[j].w, front[j - 1].w)
	var gaps := float(maxi(front.size() - 1, 0))
	# ...the widest a frame can be on this set at its full height, and so the widest row
	var room := float(row["row_most"]) * minf(out.wide, aspect)
	var gap := _gap
	if row_w + gap * gaps > room and gaps > 0.0:
		gap = maxf(gap - (row_w + gap * gaps - room) / gaps, -tight / gaps)
	row_w += gap * gaps
	out.back = minf(1.0, room / maxf(row_w, 0.001))
	row_w *= out.back
	var places: Dictionary = row["where"]
	var center := out.wide * 0.5
	if places.has(where):
		center = out.wide * float(places[where])
	elif before != null:
		center = before.center
	out.center = clampf(center, minf(row_w * 0.5, out.wide * 0.5), maxf(out.wide - row_w * 0.5, out.wide * 0.5))
	var rects: Array[Rect2] = []
	rects.resize(members.size())
	var x := out.center - row_w * 0.5
	for j in members.size():
		if not members[j].behind:
			rects[j] = _standing(members[j], x + members[j].w * out.back * 0.5, out)
			x += (members[j].w + gap) * out.back
	for j in members.size():
		if not members[j].behind:
			continue
		var left := j > 0
		var right := j + 1 < members.size()
		var mid := out.center
		if left and right:
			mid = (rects[j - 1].get_center().x + rects[j + 1].get_center().x) * 0.5
		elif left:
			mid = rects[j - 1].end.x
		elif right:
			mid = rects[j + 1].position.x
		rects[j] = _standing(members[j], mid, out)
	return rects


# Where each of [param members] stands a single's frame from the next ([StandApart]), never stepped back.
func _apart(members: Array[StickerMember], out: StickerPage, person: float) -> Array[Rect2]:
	out.back = 1.0
	var middles := StandApart.middles(members.size(), out.wide, minf(person * float(_close["body"]), _tallest(out.wide)) * aspect)
	var rects: Array[Rect2] = []
	for j in members.size():
		rects.append(_standing(members[j], float(middles[j]), out))
	return rects


# Where [param m]'s drawing stands, its middle at [param x].
static func _standing(m: StickerMember, x: float, out: StickerPage) -> Rect2:
	var size := Vector2(m.w, m.h) * out.back
	return Rect2(x - size.x * 0.5, out.horizon + (out.feet - out.horizon) * out.back * m.depth - size.y, size.x, size.y)


# [param members] laid on [param out] at [param rects], each facing as it says, else in toward the rest, and alone toward the
# middle of the set. A travelling page's people all go one way, its first one's, else to the right; a cast standing apart always
# faces in.
func _face(members: Array[StickerMember], rects: Array[Rect2], out: StickerPage, apart_step: float) -> void:
	var middle := (float(members.size()) - 1.0) * 0.5
	for j in members.size():
		var facing := members[j].facing
		var inward := "right" if float(j) <= middle else "left"
		if out.travel:
			facing = "left" if members[0].facing == "left" else "right"
		if out.apart and members.size() > 1:
			facing = inward
		if facing.is_empty():
			facing = inward if members.size() > 1 else "right" if rects[j].get_center().x <= out.wide * 0.5 else "left"
		out.members.append(members[j].laid(rects[j], out.back, facing, apart_step * float(j)))


# --- framing


# The tallest a frame can be on a set [param wide] wide (set heights).
func _tallest(wide: float) -> float:
	return minf(1.0, wide / aspect)


# A frame [param tall] high round [param at].
func _round(at: Vector2, tall: float) -> Rect2:
	return Rect2(at.x - tall * aspect * 0.5, at.y - tall * 0.5, tall * aspect, tall)


## [param f] moved (and made no bigger than the set allows) so it lies wholly on a set [param wide] wide.
func inside(f: Rect2, wide: float) -> Rect2:
	var out := _round(f.get_center(), minf(f.size.y, _tallest(wide)))
	out.position.x = clampf(out.position.x, 0.0, maxf(wide - out.size.x, 0.0))
	out.position.y = clampf(out.position.y, 0.0, maxf(1.0 - out.size.y, 0.0))
	return out


# [param box] with the row's room round it, [param foot] below.
func _roomed(box: Rect2, foot: float) -> Rect2:
	var side := float(row["room"]["side"])
	var head := float(row["room"]["head"])
	return Rect2(box.position.x - box.size.x * side, box.position.y - box.size.y * head, box.size.x * (1.0 + 2.0 * side),
		box.size.y * (1.0 + head + foot))


# The frame a laid-out page [param l] is seen in (set units): everyone in it, or who or what it is close on, which its subject is
# set to.
func _frame_of(l: StickerPage) -> Rect2:
	var tallest := _tallest(l.wide)
	var on: StickerMember = null
	for m in l.members:
		if not l.close.is_empty() and m.key.get_slice(":", 1) == l.close.to_lower():
			on = m
	if on != null:
		if on.face:
			l.face = on.key
		var got := _frame_on(on, l.wide, l.shot)
		l.subject = got[1]
		return got[0]
	l.subject = Vector2(l.center, l.horizon)
	if l.members.is_empty():
		return inside(Rect2(l.center - tallest * aspect * 0.5, 1.0 - tallest, tallest * aspect, tallest), l.wide)
	var box := _seen(l.members[0].rect)
	for m in l.members:
		box = box.merge(_seen(m.rect))
	var first := l.members[0].rect
	if l.whole:
		# ...a page seen from far off holds the place whole, those in it as small as it painted them
		l.subject = Vector2(box.get_center().x, first.position.y)
		return inside(_round(Vector2(box.get_center().x, 0.5), tallest), l.wide)
	l.subject = Vector2(first.get_center().x, first.position.y + first.size.y * 0.15)
	var grown := _roomed(box, float(row["room"]["foot"]))
	return inside(_round(grown.get_center(),
		clampf(maxf(grown.size.y, grown.size.x / aspect), minf(float(row["frame_least"]), tallest), tallest)),
		l.wide)


# What is seen of one standing in [param r]: never below the set's bottom.
static func _seen(r: Rect2) -> Rect2:
	return Rect2(r.position, Vector2(r.size.x, minf(r.end.y, 1.0) - r.position.y))


# The frame close on member [param on] of a laid-out page (set units) on a set [param wide] wide, as close as shot [param size]
# ([member CutoutWords.SHOTS]), and what in it the camera is pushed toward: `[frame, subject]`. A face's frame is the set behind
# it, the face laid over it; a close on someone's head is held on where their painting has it, an extreme close on their eyes, off
# them toward where they look - only where the painting's face was found, else a close.
func _frame_on(on: StickerMember, wide: float, size: String) -> Array:
	var tallest := _tallest(wide)
	var r := on.rect
	var mid := r.get_center()
	if on.face:
		var behind := minf(on.stand * float(_close["behind"]), tallest)
		return [inside(Rect2(mid.x - behind * aspect * 0.5, r.end.y - on.stand - behind * 0.1, behind * aspect, behind), wide),
			Vector2(mid.x, r.end.y - on.stand * 0.85)]
	if on.thing or r.size.x > r.size.y * float(_close["wide"]):
		var most := float(_close["thing"])
		return [inside(_round(mid, maxf(clampf(r.size.y * most, 0.08, tallest), r.size.x * most / aspect)), wide), mid]
	if size == String(_close["usual"]) or not CutoutWords.SHOTS.has(size):
		var body := minf(on.stand * float(_close["body"]), tallest)
		return [inside(Rect2(mid.x - body * aspect * 0.5, r.position.y - body * 0.08, body * aspect, body), wide),
			Vector2(mid.x, r.position.y + on.stand * 0.12)]
	# ...an extreme close only on eyes found on the painting: anywhere else it would be a blur of whatever is there
	var shot := "close" if size == "extreme" and not on.eyes else size
	var hh := minf(on.stand * float((CutoutWords.SHOTS[shot] as Dictionary)["tall"]), tallest)
	var head := _head_of(on)
	var frame := Rect2(head.x - hh * aspect * 0.5, r.position.y - hh * 0.06, hh * aspect, hh)
	if shot == "extreme":
		frame = _round(Vector2(head.x + (-1.0 if on.flip else 1.0) * hh * aspect * float(_close["eyes_off"]), head.y), hh)
	return [inside(frame, wide), head]


## The two of page [param l] keyed [param keys] from the waist up, side by side, as `[frame, subject]`; the page's own for none.
func frame_both(l: StickerPage, keys: PackedStringArray) -> Array:
	var box := Rect2()
	for k in keys:
		var m := l.member(k)
		if m != null:
			var top := Rect2(m.rect.position, Vector2(m.rect.size.x, minf(m.stand * float(_close["body"]), m.rect.size.y)))
			box = top if box.size.y <= 0.0 else box.merge(top)
	if box.size.y <= 0.0:
		return [l.frame, l.subject]
	var grown := _roomed(box, 0.0)
	var mid := grown.get_center()
	return [inside(_round(mid, minf(maxf(grown.size.y, grown.size.x / aspect), _tallest(l.wide))), l.wide), mid]


# Where member [param on]'s eyes are on the set (set units): where its painting has its head, else a fifteenth of its height down
# its drawing's middle.
static func _head_of(on: StickerMember) -> Vector2:
	if on.head.x < 0.0:
		return Vector2(on.rect.get_center().x, on.rect.position.y + on.stand * 0.07)
	return on.rect.position + on.rect.size * Vector2((1.0 - on.head.x) if on.flip else on.head.x, on.head.y)


## Frame [param f] [param since] seconds after it was cut to, pushed in toward [param s] - unless it is held [param still].
func pushed(f: Rect2, s: Vector2, still: bool, since: float) -> Rect2:
	if still:
		return f
	var u := _push * (1.0 - exp(-maxf(since, 0.0) / _push_takes * 2.0))
	return Rect2(f.position + (s.clamp(f.position, f.end) - f.position) * u, f.size * (1.0 - u))


## What a painter is told of stage [param key] seen from [param angle]: what that angle is asked for as, and how far down its
## picture (per cent) the eye's level, the line figures stand on and how tall one is.
static func told(key: String, angle: String) -> Dictionary:
	var stage := of(key).stage_of(angle)
	var out := {"angle": String(Registry.field(CutoutWords.ANGLES, angle, "ask", ""))}
	for slot: Array in [["eye_level", "horizon"], ["stand_line", "feet"], ["person_tall", "person"]]:
		out[slot[0]] = "%d%%" % roundi(float(stage[slot[1]]) * 100.0)
	return out


## The guide a picture on it is painted over ([method stage_guide]).
static func guide(key: String, angle: String) -> Image:
	return of(key).stage_guide(angle)
