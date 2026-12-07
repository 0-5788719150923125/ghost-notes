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
## A heading or a rule is never said, and a mark's own words are never spoken. Pure. Gate: tests/reading/head_lane_unit.gd.

## A head mark: group 1 its words.
const MARK := "<!--\\s*head\\s*:\\s*([^>]*?)\\s*-->"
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


## [param body]'s head marks and its spoken words: `{marks: [{after, words}], spoken}` - `after` how many spoken words come before
## it.
static func read(body: String) -> Dictionary:
	var src := Manuscript.strip_frontmatter(body)
	var mark := _rx(MARK)
	var marks: Array = []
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
			marks.append({"after": spoken.size(), "words": m.get_string(1)})
		spoken.append_array(words_of(line.substr(at)))
	return {"marks": marks, "spoken": spoken}


## Whether [param body] places the head at all.
static func has_marks(body: String) -> bool:
	return _rx(MARK).search(body) != null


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
## a mark whose word is not heard yet, left out: `[{at, name}]`.
static func timed(body: String, words: Array) -> Array:
	var d := read(body)
	var marks: Array = d["marks"]
	if marks.is_empty():
		return []
	var f := ReadingFollower.new()
	f.reset(d["spoken"])
	f.extend(words)
	var out: Array = []
	var n := f.said0.size()
	for m: Variant in marks:
		var k := int((m as Dictionary)["after"])
		var at := ReadingFollower.NO_TIME
		# the word after it, or (a mark at the very end) the end of the last
		if k < n and f.said0[k] != ReadingFollower.NO_TIME:
			at = f.said0[k]
		elif k >= n and n > 0 and f.st1[n - 1] != ReadingFollower.NO_TIME:
			at = f.st1[n - 1]
		if at != ReadingFollower.NO_TIME:
			out.append({"at": at, "name": String((m as Dictionary)["words"]).strip_edges().to_lower()})
	return out


## The head performed for [param body] as [param words] say it, from the show's [param bank] ([HeadPlan]), as gently as [param
## feel] says ([method HeadPlan.feel_of]); {} where the show has no bank. [param targets]: where a move's `look` looks.
static func plan(body: String, words: Array, bank: Array, targets := {}, feel := {}) -> Dictionary:
	if bank.is_empty() or words.is_empty():
		return {}
	var how := feel
	if feel.get("hands") is Dictionary:
		how = feel.duplicate()
		how["near"] = near(body, words, feel["hands"])
		how["shows"] = shows(body, words, feel["hands"])
	return HeadPlan.make(timed(body, words), words, bank, SEED, targets, -1.0, how, whole(body, words))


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
static func near(body: String, words: Array, hands: Dictionary) -> Array:
	var acts := _acts_of(body, hands)
	if acts.is_empty():
		return []
	var f := ReadingFollower.new()
	f.reset(read(body)["spoken"])
	f.extend(words)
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
static func shows(body: String, words: Array, hands: Dictionary) -> Array:
	var acts := _acts_of(body, hands)
	if acts.is_empty():
		return []
	var f := ReadingFollower.new()
	f.reset(read(body)["spoken"])
	f.extend(words)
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
static func whole(body: String, words: Array) -> bool:
	var spoken: PackedStringArray = read(body)["spoken"]
	if spoken.is_empty():
		return true
	var f := ReadingFollower.new()
	f.reset(spoken)
	f.extend(words)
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
