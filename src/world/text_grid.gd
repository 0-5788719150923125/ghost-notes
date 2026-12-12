extends RefCounted
class_name TextGrid

## TextGrid - a grid of letters played from a list of events: lines printed down a region (a run of dots before a held pause
## filling as a progress bar), text typed in a key at a time, a row changed in place (what differs backspaced and typed
## again), a region cleared or swapped whole. A grid is rows (data/grids/, [constant SCHEMA]): its columns and rows and its
## named regions, each a band of rows at its `top` that shows its last `rows` lines (a full region scrolls).
##
## Pure, and a moment is the events up to it: [method step] plays one event on a region's lines as they stood, [method at]
## plays a list of them over every region, [method lines] sets the regions in the grid's rows. An event is a map with its
## time `t` (seconds), its `region` and its `op`:
##
##     print     `text`, `segs` ([method filled]: `[column, seconds after t]` each - shown up to that column from then)
##     type      `text` (a line break a new row), `times` (each character's moment)
##     retype    `row`, `old`, `new`, `p` and `s` (how much the two share at each end), `back` and `keys` (each key's moment:
##               [method retyped])
##     clear     the region emptied
##     swap      `lines`, the region's lines whole
##
## Test: tests/world/text_grid_unit.gd (a pager's two lines, tests/fixtures/grids/pager.json).

const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "blurb": "What the grid is called."},
	"blurb": {"type": "text", "blurb": "What it shows, in a sentence."},
	"columns": {"type": "whole", "required": true, "blurb": "How many letters wide it is."},
	"rows": {"type": "whole", "required": true, "blurb": "How many rows tall it is."},
	"regions": {"type": "map", "required": true, "blurb": "Its bands of rows by name, each showing its last lines.",
		"of": {"type": "record", "fields": {
			"top": {"type": "whole", "required": true, "blurb": "Its first row, from 0 at the grid's top."},
			"rows": {"type": "whole", "default": 1, "blurb": "How many rows it shows (when full, it scrolls)."}}}},
	"fill": {"type": "record",
		"blurb": "How a run of one mark ending a line is typed a mark at a time across the pause after it; left out, all at once.",
		"fields": {
			"mark": {"type": "text", "required": true, "blurb": "The mark a run is made of (one character)."},
			"least": {"type": "whole", "default": 2, "blurb": "How many of it end a line before they are typed one at a time."},
			"wait": {"type": "number", "default": 0.35, "blurb": "Each mark's least wait, beside a draw from 0 to 1 (shares)."},
			"end": {"type": "number", "default": 0.88, "blurb": "How much of the pause the run takes to fill."},
			"end_spread": {"type": "number", "default": 0.0, "blurb": "How much that varies either way."},
			"freeze": {"type": "number", "default": 0.0, "blurb": "How often a mark stops a while."},
			"freeze_more": {"type": "number", "default": 1.0, "blurb": "How many times longer a stop is."},
			"burst": {"type": "number", "default": 0.0, "blurb": "How often a mark comes with the one before it."}}}}}


## The regions of [param grid] (a [constant SCHEMA] row) [param r] seconds into [param events] (in time order), played on
## [param start] (region -> lines; none: empty). [param joined]: a character code typed whole with its neighbors that share it.
static func at(grid: Dictionary, events: Array, r: float, start := {}, joined := Callable()) -> Dictionary:
	var out := {}
	for k: Variant in grid.get("regions", {}):
		out[k] = (start.get(k, PackedStringArray()) as PackedStringArray).duplicate()
	for ev: Dictionary in events:
		if float(ev["t"]) > r:
			break
		var k := String(ev.get("region", ""))
		if out.has(k):
			out[k] = step(out[k], ev, r, joined)
	return out


## The lines [param rows] with event [param ev] played [param r] seconds in (INF: all of it); an event not begun leaves them.
static func step(rows: PackedStringArray, ev: Dictionary, r: float, joined := Callable()) -> PackedStringArray:
	var t := float(ev["t"])
	if t > r:
		return rows
	var out := rows.duplicate()
	match String(ev["op"]):
		"print":
			var text := String(ev["text"])
			var segs: Array = ev["segs"]
			if t + float((segs[0] as Array)[1]) > r:
				return out
			var shown := text
			for sg: Variant in segs:
				if t + float((sg as Array)[1]) > r:
					break
				shown = text.substr(0, int((sg as Array)[0]))
			out.append(shown)
		"type":
			var text := String(ev["text"])
			out.append_array(text.substr(0, typed_n(ev["times"], r, text, joined)).split("\n"))
		"retype":
			var row := int(ev["row"])
			if row < out.size():
				var old := String(ev["old"])
				var new := String(ev["new"])
				var pre := int(ev["p"])
				var suf := int(ev["s"])
				var back: PackedFloat32Array = ev["back"]
				var keys: PackedFloat32Array = ev["keys"]
				var gone := 0
				while gone < back.size() and back[gone] <= r:
					gone += 1
				var put := typed_n(keys, r, new.substr(pre, new.length() - pre - suf), joined)
				var mid := old.substr(pre, back.size() - gone) if put == 0 else new.substr(pre, put)
				out[row] = old.substr(0, pre) + mid + old.substr(old.length() - suf)
				if put >= keys.size() and gone >= back.size():
					out[row] = new
		"clear":
			out = PackedStringArray()
		"swap":
			out = (ev["lines"] as PackedStringArray).duplicate()
	return out


## Whether event [param ev] has played to its end [param r] seconds in.
static func done(ev: Dictionary, r: float) -> bool:
	return end_of(ev) <= r


## How many of [param text]'s characters are typed [param r] seconds in, each at its moment in [param times]: a run of
## characters [param joined] says share it comes whole from its first key.
static func typed_n(times: PackedFloat32Array, r: float, text: String, joined := Callable()) -> int:
	var n := 0
	while n < times.size() and times[n] <= r:
		n += 1
	if joined.is_valid():
		while n > 0 and n < text.length() and bool(joined.call(text.unicode_at(n - 1))) \
				and bool(joined.call(text.unicode_at(n))):
			n += 1
	return mini(n, text.length())


## [param rows] lines of the regions [param regions] (name -> lines) set in [param grid]: each region's last `rows` lines from
## its `top`, [param shift] columns in from the left, cut at the grid's width; a row nothing is in is "".
static func lines(grid: Dictionary, regions: Dictionary, shift := 0) -> PackedStringArray:
	var out := PackedStringArray()
	out.resize(int(grid["rows"]))
	var lead := " ".repeat(maxi(shift, 0))
	var defs: Dictionary = grid["regions"]
	for k: Variant in regions:
		if not defs.has(k):
			continue
		var shown: PackedStringArray = regions[k]
		var from := first_shown(grid, String(k), shown.size())
		var top := int((defs[k] as Dictionary)["top"])
		for i in range(from, shown.size()):
			var row := top + i - from
			if row < out.size() and not String(shown[i]).is_empty():
				out[row] = (lead + String(shown[i])).substr(0, int(grid["columns"]))
	return out


## The first of [param count] lines region [param region] of [param grid] shows (the rest scrolled off its top).
static func first_shown(grid: Dictionary, region: String, count: int) -> int:
	return maxi(0, count - int((grid["regions"][region] as Dictionary).get("rows", 1)))


## Region [param region]'s first row in [param grid].
static func top(grid: Dictionary, region: String) -> int:
	return int((grid["regions"][region] as Dictionary)["top"])


## How many rows region [param region] of [param grid] shows.
static func rows_of(grid: Dictionary, region: String) -> int:
	return int((grid["regions"][region] as Dictionary).get("rows", 1))


# --- events made ------------------------------------------------------------------------------------------------------

## A print's `segs` for [param text] drawn from column [param from], [param start] seconds into its line, with a pause of
## [param held] after it: `[column, seconds]` each. A run of the grid's [param fill] mark ending it (its `fill` row) is drawn a
## mark at a time across the pause, unevenly as the row says - spurts, freezes, two at once - by [param salt]; else, or with
## no `fill`, the whole of it at once.
static func filled(text: String, from: int, start: float, held: float, salt: int, fill: Dictionary = {}) -> Array:
	var mark := String(fill.get("mark", ""))
	var tail := text.substr(from)
	var n := 0
	while not mark.is_empty() and n < tail.length() and tail[tail.length() - 1 - n] == mark[0]:
		n += 1
	if n < int(fill.get("least", 2)) or n == 0 or held <= 0.0:
		return [[text.length(), start]]
	var first := text.length() - n
	var waits := PackedFloat32Array()
	var sum := 0.0
	for k in n:
		var w := float(fill.get("wait", 0.35)) + unit(salt, k)
		var roll := unit(salt, k + 1000)
		if k > 0 and roll < float(fill.get("burst", 0.0)):
			w = 0.0
		elif roll > 1.0 - float(fill.get("freeze", 0.0)):
			w *= float(fill.get("freeze_more", 1.0))
		waits.append(w)
		sum += w
	var span := held * (float(fill.get("end", 0.88)) + float(fill.get("end_spread", 0.0)) * (unit(salt, -1) * 2.0 - 1.0))
	var out: Array = [[first, start]]
	var t := 0.0
	for k in n:
		t += waits[k] / maxf(sum, 1e-6) * span
		out.append([first + k + 1, start + t])
	return out


## A retype of row [param row] in region [param region] from [param old] to [param new], begun [param t] and its first key
## [param wait] after: from where the two differ to where they agree again, the old backspaced from its end back at
## [param back_rate] keys a second, then the new typed a key each [param each] seconds give or take [param jitter] of it (by
## [param salt]).
static func retyped(region: String, row: int, old: String, new: String, t: float, wait: float, back_rate: float, each: float,
		jitter: float, salt: int) -> Dictionary:
	var p := 0
	while p < old.length() and p < new.length() and old[p] == new[p]:
		p += 1
	var s := 0
	while s < old.length() - p and s < new.length() - p and old[old.length() - 1 - s] == new[new.length() - 1 - s]:
		s += 1
	var back := PackedFloat32Array()
	var tk := t + wait
	for c in old.length() - p - s:
		tk += 1.0 / back_rate
		back.append(tk)
	var keys := PackedFloat32Array()
	for c in new.length() - p - s:
		tk += each * (1.0 + jitter * (unit(hash([new, salt]), c) * 2.0 - 1.0))
		keys.append(tk)
	return {"op": "retype", "t": t, "region": region, "row": row, "old": old, "new": new, "p": p, "s": s, "back": back,
		"keys": keys}


## The moment event [param ev] ends: its last key or dot, or its start where it has none.
static func end_of(ev: Dictionary) -> float:
	var last := float(ev["t"])
	match String(ev["op"]):
		"print":
			last += float(((ev["segs"] as Array).back() as Array)[1])
		"type":
			for k: float in ev["times"]:
				last = maxf(last, k)
		"retype":
			for k: float in (ev["back"] as PackedFloat32Array) + (ev["keys"] as PackedFloat32Array):
				last = maxf(last, k)
	return last


# --- text set in columns ----------------------------------------------------------------------------------------------

## [param text]'s lines wrapped at words to [param width] columns (a word longer than a line is cut); only a plain space is a
## place to wrap.
static func wrapped(text: String, width: int) -> PackedStringArray:
	var out := PackedStringArray()
	for line in text.split("\n"):
		var s := String(line)
		if s.length() <= width:
			out.append(s)
			continue
		var cur := ""
		for w in s.split(" ", true):
			var word := String(w)
			while word.length() > width:
				if not cur.is_empty():
					out.append(cur)
					cur = ""
				out.append(word.substr(0, width))
				word = word.substr(width)
			if cur.is_empty():
				cur = word
			elif cur.length() + 1 + word.length() <= width:
				cur += " " + word
			else:
				out.append(cur)
				cur = word
		out.append(cur)
	return out


## [param labels] spread evenly across [param width] columns, the first at the left edge and the last at the right.
static func spread(labels: PackedStringArray, width: int) -> String:
	if labels.is_empty():
		return ""
	if labels.size() == 1:
		return labels[0]
	var total := 0
	for l in labels:
		total += String(l).length()
	var room := width - total
	if room < labels.size() - 1:
		return " ".join(labels)
	var out := ""
	var gaps := labels.size() - 1
	for k in labels.size():
		out += labels[k]
		if k < gaps:
			out += " ".repeat(room / gaps + (1 if k < room % gaps else 0))
	return out


## [param left] at the left of [param width] columns and [param right] at the right (the left cut where they would meet).
static func ends(left: String, right: String, width: int) -> String:
	if right.is_empty():
		return left.substr(0, width)
	var room := width - right.length() - 1
	if room <= 0:
		return right.substr(0, width)
	var l := left.substr(0, room)
	return l + " ".repeat(width - l.length() - right.length()) + right


## A number from 0 to 1 for [param seed] and [param k], the same every time.
static func unit(seed: int, k: int) -> float:
	return float(absi(hash([seed, k])) % 100003) / 100003.0
