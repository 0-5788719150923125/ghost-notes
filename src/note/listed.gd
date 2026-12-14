extends RefCounted
class_name Listed

## Listed - what a show's brief lists under a heading of its own, and the order a show's number puts it in.
##
## One a list item, each with an optional numeral and what it means:
##
##     ## Cards
##
##     ### Major Arcana
##     - XVI. The Tower: sudden upheaval, a structure that was never sound.
##     - 0. The Fool: ...
##
## A `###` heading inside names the group those under it belong to, and what is indented under one says more of it. Prose there is
## kept as instructions; only the list is what is listed. A brief that lists none leaves them to whoever plans the show ([method
## chooses]).
##
## THE ORDER IS NEVER AN AGENT'S: it is a seeded shuffle ([method shuffled]), its number taken from the OS's cryptographic
## randomness as the show is made ([method true_seed]) and kept, so it can be made again.
##
## Use: Dealt.listed("cards").of(brief). Pure. Test: tests/world/cards_check.gd, tests/note/script_marks_unit.gd,
## tests/world/dealt_part_unit.gd.

const ITEM := "^\\s*(?:[-*+]|\\d+[.)])\\s+(.+)$"
## One's own numeral, ahead of its name: `0.`, `XVI.`, `12)`.
const NUMERAL := "^(0|[IVXLCDM]+|\\d+)[.)]\\s+(.+)$"
## What ends a name: a colon, or a spaced dash of any length.
const ENDS := [": ", " - ", " — ", " – "]

var heading := ""
var told := ""
var salt := ""
var upside := 0.0


## Those in region [param region] of a brief ([constant ScriptMarks.REGIONS]), [param of_told] said in the list's place (`%d`: how
## many), put in order by [param of_salt], [param of_upside] of them upside down where any may be.
func _init(region: String, of_told: String, of_salt: String, of_upside: float) -> void:
	heading = String(ScriptMarks.REGIONS.get(region, ""))
	told = of_told
	salt = of_salt
	upside = of_upside


static func _rx(p: String) -> RegEx:
	var r := RegEx.new()
	r.compile(p)
	return r


## What [param body] lists, in order - `{key, name, numeral, group, meaning}` each; empty where it lists none.
func of(body: String) -> Array:
	var span := _section(body)
	if span.is_empty():
		return []
	var item := _rx(ITEM)
	var numeral := _rx(NUMERAL)
	var sub := _rx("^(#{1,6})\\s+(.+?)\\s*$")
	var out: Array = []
	var keys := {}
	var group := ""
	for l: String in span["lines"] as PackedStringArray:
		var h := sub.search(l)
		if h != null:
			group = h.get_string(2).strip_edges()
			continue
		var m := item.search(l)
		if m == null or _indented(l):
			# more of the one above, a nested bullet under it included
			if not out.is_empty() and _indented(l) and not l.strip_edges().is_empty():
				var last: Dictionary = out[-1]
				var more := m.get_string(1).strip_edges() if m != null else l.strip_edges()
				last["meaning"] = (String(last["meaning"]) + " " + more).strip_edges()
			continue
		var text := m.get_string(1).replace("**", "").replace("__", "").strip_edges()
		var num := ""
		var nm := numeral.search(text)
		if nm != null:
			num = nm.get_string(1)
			text = nm.get_string(2)
		var name := text
		var meaning := ""
		var cut := -1
		var cut_len := 0
		for sep: String in ENDS:
			var at := text.find(sep)
			if at > 0 and (cut < 0 or at < cut):
				cut = at
				cut_len = sep.length()
		if cut > 0:
			name = text.substr(0, cut)
			meaning = text.substr(cut + cut_len)
		name = name.strip_edges().trim_suffix(":")
		if name.is_empty():
			continue
		var key := Manuscript.slug(name)
		var k := key
		var n := 2
		while keys.has(k):
			k = "%s-%d" % [key, n]
			n += 1
		keys[k] = true
		out.append({"key": k, "name": name, "numeral": num, "group": group, "meaning": meaning.strip_edges()})
	return out


## Whether [param body] lists none: what they are is then each show's plan's to say, and its number still decides which come out.
func chooses(body: String) -> bool:
	return of(body).is_empty()


## [param body] as the agents are handed it: the list taken out (what one means reaches a writer only once it comes out), its
## prose kept, and [member told] in its place.
func strip(body: String) -> String:
	var span := _section(body)
	if span.is_empty() or chooses(body):
		return body
	var item := _rx(ITEM)
	var kept := PackedStringArray()
	var listed := false
	for l: String in span["lines"] as PackedStringArray:
		if item.search(l) != null and not _indented(l):
			listed = true
			continue
		if _indented(l) and listed:
			continue
		kept.append(l)
	var mid := "\n".join(kept).strip_edges()
	var section := String(span["head"]) + "\n\n" + ((mid + "\n\n") if not mid.is_empty() else "") + told % of(body).size() + "\n"
	return String(span["before"]) + section + String(span["after"])


static func _indented(l: String) -> bool:
	return l.begins_with("  ") or l.begins_with("\t")


func _section(body: String) -> Dictionary:
	return Manuscript.section(body, heading) if not heading.is_empty() else {}


# --- the order ------------------------------------------------------------------------------------

## [param list] in the order number [param seed] puts it in: copies, each with whether it comes out upside down (`reversed`),
## which only where they [param may].
func shuffled(list: Array, seed: int, may: bool) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, salt])
	var order: Array = list.duplicate()
	# (Array.shuffle() draws from the global stream)
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap: Variant = order[i]
		order[i] = order[j]
		order[j] = swap
	var out: Array = []
	for c: Dictionary in order:
		var one := c.duplicate()
		one["reversed"] = may and rng.randf() < upside
		out.append(one)
	return out


## A fresh number for a show, from the operating system's cryptographic randomness.
static func true_seed() -> int:
	return int(Crypto.new().generate_random_bytes(4).decode_u32(0) % 999999) + 1
