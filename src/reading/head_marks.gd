extends RefCounted
class_name HeadMarks

## HeadMarks - the speaker's head as a script and a take have it: the phrases the script calls (`<!-- head: NAME
## -->`, a phrase of the show's bank, [HeadBank]), each timed at the word after it as the take says it - the script's spoken words
## matched to the take's own by the follower the Studio reads with ([ReadingFollower]) - and the head performed on the take's
## words from them and the bank ([method plan], [HeadPlan]). The take's voice is placed by it ([method lane], [VoiceFX] `place`)
## and the Studio's camera moves by it (the studio, data/formats/studio.json), from the same words, bank and number ([constant
## SEED]), so they are one performance. A show with no bank places nothing.
##
## THE HEAD STAYS WITHIN REACH OF WHAT THE HANDS WORK: where the show's hands work a thing only a near head reaches (its row's
## `reach`, m: the windscreen, the microphone's body - [method reach_rows]), each act on it holds the head that near from a moment
## before its hand lands to where it ends ([method near], [method HeadPlan.reach_at]) - the script's acts read as the hands read
## them ([ActMarks]), so the voice and the camera keep the same head.
##
## THE EYES GO WHERE THE SCRIPT LOOKS: `<!-- look: WHERE[ to WHERE][, SECONDS] -->` takes them, from the word after it, to a
## thing on the set as the head sees it from the chair (its `sights`, measured with the set: a thing's name, and a part of it as
## seen - left, right, top, bottom, middle, or two together, top-left) or a way given in degrees from facing the camera (`30
## left, 20 up`), and with `to` sweeps them over to a second (`dressing, top-left to top-right`, the name said once) - for SECONDS
## (else [constant LOOK_SECS]) ([method looks], [method look_of], [method HeadPlan._marked_look]).
##
## A READING STARTED PART WAY (a scrub: its words from there, timed from 0, `start` - its first words, about where they are and
## how far into the whole reading, [method ReadingStream.start_time]) is matched from where it begins, its marks before it left
## out, and performed on the whole reading's clock ([method HeadPlan.make]'s `since`): never an opening at every scrub.
##
## A heading or a rule is never said, and a mark's own words are never spoken. Pure. Gate: tests/reading/head_lane_unit.gd.

## A head mark: group 1 its words.
const MARK := "<!--\\s*head\\s*:\\s*([^>]*?)\\s*-->"
## A look mark: group 1 its words.
const LOOK := "<!--\\s*look\\s*:\\s*([^>]*?)\\s*-->"
## Either: group 1 which (`head` or `look`), group 2 its words.
const EITHER := "<!--\\s*(head|look)\\s*:\\s*([^>]*?)\\s*-->"
## How long a look the script marks holds where it names no seconds, and the most it may (s).
const LOOK_SECS := 4.0
const LOOK_MOST := 60.0
## How far a way given in degrees is looked (m from the eyes): far enough that where the head is makes no difference.
const LOOK_FAR := 3.0
## How far from the point of a thing nearest the side a look asks another point of it may be and still be looked at, the one
## the head turns least to being taken (degrees).
const NEAR_SIDE := 15.0
## The words naming a part of a thing as seen, each the side of it they take: `x` -1 its left, 1 its right; `y` -1 its bottom, 1
## its top; 0 its middle.
const PARTS := {"left": Vector2(-1.0, 0.0), "right": Vector2(1.0, 0.0), "top": Vector2(0.0, 1.0), "bottom": Vector2(0.0, -1.0),
	"middle": Vector2.ZERO, "center": Vector2.ZERO, "centre": Vector2.ZERO}
## Every head plan's own number: the same script moves the same in the voice and in the picture.
const SEED := 1
## How long before an act's first word its hand reaches the thing (s): the head is near by then.
const REACH_LEAD := 2.5
## The acts of each script read for [method near], held by the script's hash and the hands' (a few kept), under a lock: plans are
## made on workers as the words arrive.
const HELD_ACTS := 4
static var _acts_held := {}
static var _acts_lock := Mutex.new()


static func _rx(pattern: String) -> RegEx:
	return RegEx.create_from_string(pattern)


## [param body]'s head marks, its look marks and its spoken words: `{marks: [{after, words}], looks: [{after, words}], spoken}` -
## `after` how many spoken words come before it.
static func read(body: String) -> Dictionary:
	var src := Manuscript.strip_frontmatter(body)
	var mark := _rx(EITHER)
	var marks: Array = []
	var looks: Array = []
	var spoken := PackedStringArray()
	for raw_line in src.split("\n"):
		var line := String(raw_line)
		var stripped := line.strip_edges()
		if stripped.begins_with("#") or stripped == "---" or stripped == "***":
			continue
		var at := 0
		for m in mark.search_all(line):
			spoken.append_array(words_of(line.substr(at, m.get_start() - at)))
			at = m.get_end()
			(marks if m.get_string(1) == "head" else looks).append({"after": spoken.size(), "words": m.get_string(2)})
		spoken.append_array(words_of(line.substr(at)))
	return {"marks": marks, "looks": looks, "spoken": spoken}


## Whether [param body] places the head at all.
static func has_marks(body: String) -> bool:
	return _rx(MARK).search(body) != null


## A follower of [param body]'s spoken words ([param d], its [method read]) that has heard [param words] - from where a reading
## started part way begins ([param start]: `{words, index}`, its first words and about where they are), its words before that in
## the far past ([method ReadingFollower.reset]). `{f, from}`, `from` -1 for a reading from the top.
static func heard(d: Dictionary, words: Array, start: Dictionary) -> Dictionary:
	var spoken: PackedStringArray = d["spoken"]
	var sw: Variant = start.get("words")
	var from := WordMatch.find_run(spoken, sw, int(start.get("index", -1))) \
		if sw is PackedStringArray and not (sw as PackedStringArray).is_empty() else -1
	var f := ReadingFollower.new()
	f.reset(spoken, from)
	f.extend(words)
	return {"f": f, "from": from}


## When the word after a mark [param k] words in begins on follower [param f] ([method heard]) - the end of the last for one at
## the very end - or [constant ReadingFollower.NO_TIME] where it is not heard yet, or was said before a reading started part
## way ([param from] past 0: the far past).
static func said_at(f: ReadingFollower, k: int, from: int) -> float:
	var n := f.said0.size()
	var at := ReadingFollower.NO_TIME
	if k < n and f.said0[k] != ReadingFollower.NO_TIME:
		at = f.said0[k]
	elif k >= n and n > 0 and f.st1[n - 1] != ReadingFollower.NO_TIME:
		at = f.st1[n - 1]
	return ReadingFollower.NO_TIME if from > 0 and k < from else at


## The spoken words of [param text], normalized as the follower matches them: its marks, a delivery's terms and brackets left out.
static func words_of(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	var plain := Manuscript._rx(Manuscript.COMMENT).sub(text, " ", true)
	plain = _rx("\\{[^}]*\\}").sub(plain, "", true)
	plain = plain.replace("[", "").replace("]", "")
	for w in plain.split(" ", false):
		for piece in String(w).split("\n", false):
			var n := WordMatch.norm(piece)
			if not n.is_empty():
				out.append(n)
	return out


## [param body]'s head marks timed on [param words] (a take's: each `{text, t0, t1}`), each at the start of the word after it - or
## a mark whose word is not heard yet, or was said before a reading started part way ([param start], [method heard]), left out:
## `[{at, name}]`.
static func timed(body: String, words: Array, start := {}) -> Array:
	var d := read(body)
	var marks: Array = d["marks"]
	if marks.is_empty():
		return []
	var h := heard(d, words, start)
	var out: Array = []
	for m: Variant in marks:
		# the word after it, or (a mark at the very end) the end of the last
		var at := said_at(h["f"], int((m as Dictionary)["after"]), int(h["from"]))
		if at != ReadingFollower.NO_TIME:
			out.append({"at": at, "name": String((m as Dictionary)["words"]).strip_edges().to_lower()})
	return out


## [param body]'s look marks timed on [param words] (from where a reading started part way begins, [param start]), each where the
## head sees [param sights] ([method look_of]): `[[t0, t1, from, to], ...]` as [method HeadPlan._marked_look] takes them - from
## the word after it for its seconds, its points in the listener frame. A mark whose word is not heard yet, or that names nothing
## the head sees, is left out.
static func looks(body: String, words: Array, sights: Dictionary, start := {}) -> Array:
	var d := read(body)
	var marks: Array = d["looks"]
	if marks.is_empty():
		return []
	var h := heard(d, words, start)
	var out: Array = []
	for m: Variant in marks:
		var at := said_at(h["f"], int((m as Dictionary)["after"]), int(h["from"]))
		if at == ReadingFollower.NO_TIME:
			continue
		var l := look_of(String((m as Dictionary)["words"]), sights)
		if l.has("from"):
			out.append([at, at + float(l["secs"]), l["from"], l["to"]])
	return out


## A look mark's words [param words] where the head sees [param sights] (`{eyes, things: {name: {lo, hi, far}}}`: where the eyes
## rest, listener frame, and each thing as seen from there - its leftmost and lowest way and its rightmost and highest, degrees
## round from facing the camera, positive right, and up - and how far off it is, m): `{from, to, secs}`, listener-frame points;
## or `{why}`, the words it does not know.
static func look_of(words: String, sights: Dictionary) -> Dictionary:
	var parts := Array(words.to_lower().split(",", false)).map(func(w: String) -> String: return w.strip_edges()) \
		.filter(func(w: String) -> bool: return not w.is_empty())
	var secs := LOOK_SECS
	if not parts.is_empty() and String(parts.back()).is_valid_float():
		secs = clampf(float(parts.pop_back()), 1.0, LOOK_MOST)
	var joined := _swept(", ".join(parts))
	var ways := joined.split(" to ", false, 1)
	if ways.is_empty():
		return {"why": words}
	var a := _sight_of(String(ways[0]), "", sights)
	if a.has("why"):
		return a
	var b := _sight_of(String(ways[1]), String(a.get("name", "")), sights) if ways.size() > 1 else a
	if b.has("why"):
		return b
	return {"from": a["at"], "to": b["at"], "secs": secs}


## Two opposite sides of [constant PARTS] joined in [param words] ("left-right", "top bottom"): the sweep from one to the other,
## "left to right".
static func _swept(words: String) -> String:
	for pair: Array in [["left", "right"], ["right", "left"], ["top", "bottom"], ["bottom", "top"]]:
		words = _rx("\\b%s[- ]%s\\b" % pair).sub(words, "%s to %s" % pair, true)
	return words


## One way of a look mark, [param spec] (a thing and a part of it, or degrees; [param name] the thing the way before it named, for
## a part alone) where the head sees [param sights]: `{at, name}`, a listener-frame point, or `{why}`.
static func _sight_of(spec: String, name: String, sights: Dictionary) -> Dictionary:
	var eyes: Vector3 = sights.get("eyes", HeadPlan.HOME + HeadPlan.EYES)
	var things: Dictionary = sights.get("things", {})
	var bits := Array(spec.split(",", false)).map(func(w: String) -> String: return w.strip_edges().replace("_", " ")) \
		.filter(func(w: String) -> bool: return not w.is_empty())
	if bits.is_empty():
		return {"why": spec}
	# degrees from facing the camera: "30 left, 20 up", or "ahead"
	var deg := _rx("^(\\d+(?:\\.\\d+)?)\\s*(?:degrees?\\s+)?(left|right|up|down)$")
	var way := Vector2.ZERO
	var all_ways := true
	for b: String in bits:
		var m := deg.search(b)
		if m != null:
			var v := float(m.get_string(1))
			match m.get_string(2):
				"left": way.x = -v
				"right": way.x = v
				"up": way.y = v
				"down": way.y = -v
		elif b != "ahead" and b != "straight ahead":
			all_ways = false
	if all_ways:
		return {"at": eyes + _way(clampf(way.x, -HeadPlan.LOOK_ROUND, HeadPlan.LOOK_ROUND), clampf(way.y, -80.0, 80.0))
			* LOOK_FAR, "name": ""}
	# a thing as seen, and a part of it
	var thing := String(bits[0])
	if things.has(thing):
		bits.pop_front()
	elif not name.is_empty() and _part(thing) != null:
		thing = name
	else:
		return {"why": thing}
	var seen: Dictionary = things[thing]
	var lo: Vector2 = seen["lo"]
	var hi: Vector2 = seen["hi"]
	var side := Vector2.ZERO
	for b: String in bits:
		var p: Variant = _part(b)
		if p == null:
			return {"why": b}
		side += p as Vector2
	var at := Vector2(lerpf(lo.x, hi.x, (clampf(side.x, -1.0, 1.0) + 1.0) * 0.5),
		lerpf(lo.y, hi.y, (clampf(side.y, -1.0, 1.0) + 1.0) * 0.5))
	# (on the thing itself, never the box's hollow - a string of lights round a window is looked at where its lights are: of the
	# points of it near that side of its box, the one the head turns least to, as a calm head looks)
	var on: PackedVector3Array = seen.get("pts", PackedVector3Array())
	var nearest := INF
	for w in on:
		nearest = minf(nearest, Vector2(w.x, w.y).distance_to(at))
	var best := -1
	for i in on.size():
		if Vector2(on[i].x, on[i].y).distance_to(at) <= nearest + NEAR_SIDE and (best < 0
				or Vector2(on[i].x, on[i].y).length() < Vector2(on[best].x, on[best].y).length()):
			best = i
	if best >= 0:
		return {"at": eyes + _way(on[best].x, on[best].y) * on[best].z, "name": thing}
	return {"at": eyes + _way(at.x, at.y) * float(seen.get("far", 1.0)), "name": thing}


## The side of a thing a part's words [param words] name ([constant PARTS]: one, or two joined, "top-left", "top left"), null
## where they name none or two opposite.
static func _part(words: String) -> Variant:
	var side := Vector2.ZERO
	var any := false
	var sides := Vector2.ZERO
	for w: String in words.replace("-", " ").split(" ", false):
		if not PARTS.has(w):
			return null
		var p: Vector2 = PARTS[w]
		# (left and right together, or top and bottom, is no side: a sweep is written "left to right")
		if (p.x != 0.0 and sides.x != 0.0 and signf(p.x) != signf(sides.x)) or (p.y != 0.0 and sides.y != 0.0
				and signf(p.y) != signf(sides.y)):
			return null
		sides += p
		side += p
		any = true
	return side if any else null


## The way [param aside] degrees round from facing the camera (positive right) and [param up] degrees up, a unit vector in the
## listener frame (the camera's side is -z).
static func _way(aside: float, up: float) -> Vector3:
	var h := deg_to_rad(aside)
	var p := deg_to_rad(up)
	return Vector3(sin(h) * cos(p), sin(p), -cos(h) * cos(p))


## The words of [param body]'s look marks that name nothing in [param sights] ([method look_of]).
static func unseen(body: String, sights: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for m: Variant in read(body)["looks"]:
		var l := look_of(String((m as Dictionary)["words"]), sights)
		if l.has("why") and not out.has(String(l["why"])):
			out.append(String(l["why"]))
	return out


## The head performed for [param body] as [param words] say it, from the show's [param bank] ([HeadPlan]), as gently as [param
## feel] says ([method HeadPlan.feel_of]); {} where the show has no bank. [param targets]: where a move's `look` looks; the feel's
## `sights` ([method look_of]): what the script's look marks look at. [param start]: where a reading started part way begins
## (`{words, index, time}`, [method heard]; {} from the top) - performed on the whole reading's clock.
static func plan(body: String, words: Array, bank: Array, targets := {}, feel := {}, start := {}) -> Dictionary:
	if bank.is_empty() or words.is_empty():
		return {}
	var how := feel.duplicate()
	if feel.get("hands") is Dictionary:
		how["near"] = near(body, words, feel["hands"], start)
		how["shows"] = shows(body, words, feel["hands"], start)
	if feel.get("sights") is Dictionary:
		how["looks"] = looks(body, words, feel["sights"], start)
	var since := maxf(float(start.get("time", 0.0)), 0.0) if not start.is_empty() else 0.0
	return HeadPlan.make(timed(body, words, start), words, bank, SEED, targets, -1.0, how, whole(body, words, start), since)


## The hands' rows of format [param key] where any thing they work says how near the head must be to reach it (its `reach`, m):
## `{things, takes, tools}` as [ActMarks] reads them; {} where none does.
static func reach_rows(key: String) -> Dictionary:
	if key.is_empty():
		return {}
	var told := Format.part_settings(key, "hands")
	var things: Dictionary = told.get("things", {}) if told.get("things") is Dictionary else {}
	for k: Variant in things:
		if things[k] is Dictionary and (things[k] as Dictionary).has("reach"):
			return {"things": things, "takes": told.get("takes", {}), "tools": told.get("tools", {})}
	return {}


## Where the hands of [param hands] ([method reach_rows]) work a thing only a near head reaches, as [param body]'s acts go on and
## [param words] (a take's) time them: `[[t0, t1, most], ...]` - from [constant REACH_LEAD] before the act's first word to the
## word it ends at (its seconds, or on to the end), within its thing's `reach` m. An act whose first word is not heard yet is left
## out.
static func near(body: String, words: Array, hands: Dictionary, start := {}) -> Array:
	var acts := _acts_of(body, hands)
	if acts.is_empty():
		return []
	var f: ReadingFollower = heard(read(body), words, start)["f"]
	var n := f.said0.size()
	var things: Dictionary = hands.get("things", {})
	var out: Array = []
	for a: Variant in acts:
		var row: Variant = things.get(String((a as Dictionary)["thing"]))
		if not (row is Dictionary) or not (row as Dictionary).has("reach"):
			continue
		var k := int((a as Dictionary)["after"])
		if k >= n or f.said0[k] == ReadingFollower.NO_TIME:
			continue
		var t0 := f.said0[k]
		var t1 := INF
		var e := int((a as Dictionary).get("end", -1))
		if e >= 0 and e < n and f.said0[e] != ReadingFollower.NO_TIME:
			t1 = f.said0[e]
		elif e < 0 and String((a as Dictionary).get("ends", "")) == "secs":
			t1 = t0 + float((a as Dictionary)["secs"])
		elif e >= 0:
			# (its end not heard yet: as far as the words go)
			t1 = float((words[words.size() - 1] as Dictionary)["t1"])
		out.append([t0 - REACH_LEAD, t1, float((row as Dictionary)["reach"])])
	return out


## Where the hands of [param hands] bring a thing out to hold up in view (its row's kind `held`: a piece), as [param body]'s acts
## go on and [param words] time them: `[[t0, t1, thing], ...]` - from the act's first word to the word it ends at (its seconds, or
## on to the end), the thing's key the name of its place among the plan's targets ([method HeadPlan._shown_look]). An act whose
## first word is not heard yet is left out.
static func shows(body: String, words: Array, hands: Dictionary, start := {}) -> Array:
	var acts := _acts_of(body, hands)
	if acts.is_empty():
		return []
	var f: ReadingFollower = heard(read(body), words, start)["f"]
	var n := f.said0.size()
	var things: Dictionary = hands.get("things", {})
	var out: Array = []
	for a: Variant in acts:
		var thing := String((a as Dictionary)["thing"])
		var row: Variant = things.get(thing)
		if not (row is Dictionary) or String((row as Dictionary).get("kind", "")) != "held":
			continue
		var k := int((a as Dictionary)["after"])
		if k >= n or f.said0[k] == ReadingFollower.NO_TIME:
			continue
		var t0 := f.said0[k]
		var t1 := float((words[words.size() - 1] as Dictionary)["t1"])
		var e := int((a as Dictionary).get("end", -1))
		if e >= 0 and e < n and f.said0[e] != ReadingFollower.NO_TIME:
			t1 = f.said0[e]
		elif e < 0 and String((a as Dictionary).get("ends", "")) == "secs":
			t1 = t0 + float((a as Dictionary)["secs"])
		out.append([t0, t1, thing])
	return out


## [param body]'s acts as [param hands] read them ([method ActMarks.parse]), held a while: a plan is made again as each word
## arrives.
static func _acts_of(body: String, hands: Dictionary) -> Array:
	var key := hash([body, hands])
	_acts_lock.lock()
	var held: Variant = _acts_held.get(key)
	_acts_lock.unlock()
	if held is Array:
		return held
	var acts: Array = ActMarks.new(hands).parse(body)["acts"]
	_acts_lock.lock()
	if _acts_held.size() >= HELD_ACTS:
		_acts_held.clear()
	_acts_held[key] = acts
	_acts_lock.unlock()
	return acts


## Whether [param words] reach the last word [param body] says: the whole reading heard, its close known.
static func whole(body: String, words: Array, start := {}) -> bool:
	var d := read(body)
	if (d["spoken"] as PackedStringArray).is_empty():
		return true
	var f: ReadingFollower = heard(d, words, start)["f"]
	var n := f.st1.size()
	return n > 0 and f.st1[n - 1] != ReadingFollower.NO_TIME


## Where the mouth is round the capsule (listener frame, m) every [constant VoiceFX.PLACE_STEP] frames from frame [param a] to
## [param b] of [param head_plan] at [param sr]: what [member VoiceFX.ears_at] hears it from.
static func mouths(head_plan: Dictionary, a: int, b: int, sr: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	if head_plan.is_empty() or b <= a:
		return out
	var k := 0
	while true:
		var f := a + k * VoiceFX.PLACE_STEP
		out.append(HeadPlan.pose_at(head_plan, float(f) / float(sr))["mouth"])
		if f >= b:
			break
		k += 1
	return out


## The names [param body] calls that [param bank] has no phrase for.
static func unknown(body: String, bank: Array) -> PackedStringArray:
	var names := {}
	for p: Variant in bank:
		names[String((p as Dictionary).get("name", ""))] = true
	var out := PackedStringArray()
	for m: Variant in read(body)["marks"]:
		var n := String((m as Dictionary)["words"]).strip_edges().to_lower()
		if not names.has(n) and not out.has(n):
			out.append(n)
	return out


## The voice's place for frames [param a] to [param b] at [param sr] a second (take frames: the take's seconds are the show's)
## from [param head_plan]: `(pan, near, muffle)` every [constant VoiceFX.PLACE_STEP] frames from [param a], reaching [param b] or
## past it, as [member VoiceFX.place] takes it.
static func lane(head_plan: Dictionary, a: int, b: int, sr: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	if head_plan.is_empty() or b <= a:
		return out
	var k := 0
	while true:
		var f := a + k * VoiceFX.PLACE_STEP
		out.append(HeadPlan.lane_at(head_plan, float(f) / float(sr)))
		if f >= b:
			break
		k += 1
	return out
