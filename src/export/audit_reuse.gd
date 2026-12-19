extends RefCounted
class_name AuditReuse

## AuditReuse - how much of an episode's last show audit still holds: what an audit is made from, as a record kept beside it
## ([method made_of]), and the moment from which a changed episode has to be played again ([method holds_to]), so one line
## rewritten near the end plays the end alone.
##
## WHAT COUNTS IS WHAT CAN MOVE A THING ([method told]): the note's blocks but [constant IDLE], the plan's fields but [constant
## UNSEEN], the other files whole, the laws themselves ([constant ShowAudit.RULES]). A title, a tag, a look or a level moves
## nothing. The script and its times are told apart by moment: what comes [constant AHEAD] before the first word that changed
## stands. Any other change is the whole show's.
##
## THE MOMENT IS A GUESS, AND IS CHECKED: the run that plays on from it finds everything standing where the kept audit had it
## ([method RenderAudit.onto]) or the whole show is played.
##
## Pure. Test: tests/export/audit_reuse_unit.gd.

## The note's `ghost:` blocks that move nothing a show's hands work.
const IDLE := ["youtube", "tiktok", "look", "voice", "sound", "copies", "direction", "agents", "illustrations", "references",
	"distributions"]
## ...and the plan's.
const UNSEEN := ["description", "tags", "episode_title", "hook", "brainstorm", "audience", "minutes", "topic", "premise",
	"running_bit",
	"reader_mood"]
## A show knows this much of what is coming (s): a hand starts for a thing before its word.
const AHEAD := 12.0
## The moments a run may begin again at are this far apart (s).
const EVERY := 15.0


## What an audit is made from: `{whole (a digest), source (the script), words ([[seconds, word]...])}` - [param whole] each thing
## that counts for all of it ([method told]), [param take] the take's sidecar.
static func made_of(whole: Array, take: Dictionary) -> Dictionary:
	var words: Array = []
	for w: Variant in take.get("words", []) if take.get("words") is Array else []:
		if w is Dictionary:
			words.append([snappedf(float((w as Dictionary).get("t0", 0.0)), 0.001), String((w as Dictionary).get("text", ""))])
	var book: Dictionary = take.get("book", {}) if take.get("book") is Dictionary else {}
	var all := whole + [take.get("opening"), take.get("bookend"), take.get("cut"), ShowAudit.RULES]
	# (numbers as a file reads them back, so a record read again is the one written)
	return {"whole": JSON.stringify(JSON.parse_string(JSON.stringify(all)), "", true).sha256_text().left(16),
		"source": String(book.get("source", "")), "words": words}


## What of [param fields] counts, [param idle] left out.
static func told(fields: Dictionary, idle: Array) -> Dictionary:
	var out := {}
	for k: Variant in fields:
		if not String(k) in idle:
			out[k] = fields[k]
	return out


## The moment up to which an audit made of [param was] holds for [param now] (both [method made_of]'s): INF all of it, 0 none.
static func holds_to(was: Dictionary, now: Dictionary) -> float:
	if String(was.get("whole", "")) != String(now["whole"]) or not (was.get("words") is Array):
		return 0.0
	var a: Array = was["words"]
	var b: Array = now["words"]
	var n := mini(a.size(), b.size())
	var same := 0
	while same < n and String(a[same][1]) == String(b[same][1]) and absf(float(a[same][0]) - float(b[same][0])) < 0.0015:
		same += 1
	var src_a := String(was.get("source", ""))
	var src_b := String(now["source"])
	if src_a != src_b:
		same = mini(same, _words_before(src_b, _first_difference(src_a, src_b), b))
	elif same == a.size() and same == b.size():
		return INF
	if same == 0:
		return 0.0
	return maxf(float(b[same - 1][0]) - AHEAD, 0.0)


## The first place [param a] and [param b] differ.
static func _first_difference(a: String, b: String) -> int:
	var low := 0
	var high := mini(a.length(), b.length())
	while low < high:
		var mid := (low + high + 1) / 2
		if a.left(mid) == b.left(mid):
			low = mid
		else:
			high = mid - 1
	return low


## How many of [param words] are written whole before character [param at] of [param source]: each found after the one before,
## none counted past the first that is not found near where it should be.
static func _words_before(source: String, at: int, words: Array) -> int:
	var from := 0
	for i in words.size():
		var w := String(words[i][1])
		var found := source.find(w, from)
		if found < 0 or found + w.length() >= at:
			return i
		from = found + w.length()
	return words.size()


## The moment a run may begin again at so that all before [param upto] of audit [param got] stands: a multiple of [constant EVERY]
## it kept the things' places at (its `marks`), with nothing it found going on over it; 0 for the start.
static func begin_at(got: Dictionary, upto: float) -> float:
	var marks: Dictionary = got.get("marks", {}) if got.get("marks") is Dictionary else {}
	var t := floorf(minf(upto, float(got.get("to", 0.0))) / EVERY) * EVERY
	while t > 0.0:
		var over := false
		for f: Variant in got.get("findings", []):
			over = over or (float((f as Dictionary).get("t0", 0.0)) <= t + ShowAudit.GAP
				and float((f as Dictionary).get("t1", 0.0)) >= t - ShowAudit.GAP)
		if marks.has(str(int(t))) and not over:
			return t
		t -= EVERY
	return 0.0
