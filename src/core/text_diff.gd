extends RefCounted
class_name TextDiff

## TextDiff - what changed from one text to another, line by line as a code editor shows it ([method rows]): the lines only the
## first has, the lines only the second has, and in each the words that differ from its counterpart.
##
## Lines are matched by those that stand once in both, in order, then between each two of them again ([method matched]); words the
## same way. Pure, and slow enough on a long text to be a worker's.
##
## Test: tests/core/text_diff_unit.gd.

## The largest stretch with no line of its own (lines of one times lines of the other) compared cell by cell.
const TABLE_MOST := 250000
## Two stretches sharing less of their words than this are not one changed into the other: no word of them is marked.
const LIKE := 0.3


## Every line of the two, in order: `[{kind, text, was, now, marks}]` - `kind` "same", "gone" (only [param a] has it) or "put"
## (only [param b]); `was` and `now` its number in each, from 1, 0 where it has none; `marks` the stretches of it that differ,
## each from a column up to another.
static func rows(a: String, b: String) -> Array:
	var la := a.split("\n")
	var lb := b.split("\n")
	var pair := matched(la, lb)
	var out: Array = []
	var i := 0
	var j := 0
	while i < la.size() or j < lb.size():
		if i < la.size() and pair[i] == j:
			out.append({"kind": "same", "text": la[i], "was": i + 1, "now": j + 1, "marks": []})
			i += 1
			j += 1
			continue
		var gone := i
		while i < la.size() and pair[i] < 0:
			i += 1
		var put := j
		var to := pair[i] if i < la.size() else lb.size()
		j = to
		var marks := _marks("\n".join(la.slice(gone, i)), "\n".join(lb.slice(put, j)))
		_block(out, la, gone, i, "gone", marks[0])
		_block(out, lb, put, j, "put", marks[1])
	return out


## Lines [param from] up to [param to] of [param lines] as rows of [param kind], the stretches in [param marks] (of them joined)
## told line by line.
static func _block(out: Array, lines: PackedStringArray, from: int, to: int, kind: String, marks: Array) -> void:
	var at := 0
	for i in range(from, to):
		var l := lines[i]
		var mine: Array = []
		for m: Vector2i in marks:
			var x := maxi(m.x - at, 0)
			var y := mini(m.y - at, l.length())
			if x < y:
				mine.append(Vector2i(x, y))
		out.append({"kind": kind, "text": l, "was": i + 1 if kind == "gone" else 0, "now": i + 1 if kind == "put" else 0,
			"marks": mine})
		at += l.length() + 1


## The stretches of [param a] and of [param b] that the other has not, `[[Vector2i], [Vector2i]]`: none where one is empty or the
## two are not alike ([constant LIKE]).
static func _marks(a: String, b: String) -> Array:
	if a.is_empty() or b.is_empty():
		return [[], []]
	var rx := RegEx.create_from_string("[\\w'’]+|\\s+|.")
	var wa := PackedStringArray()
	var wb := PackedStringArray()
	for m in rx.search_all(a):
		wa.append(m.get_string())
	for m in rx.search_all(b):
		wb.append(m.get_string())
	var pair := matched(wa, wb)
	var same := 0
	var back := PackedInt32Array()
	back.resize(wb.size())
	back.fill(-1)
	for i in wa.size():
		if pair[i] >= 0:
			back[pair[i]] = i
			same += wa[i].strip_edges().length()
	if float(same) < LIKE * float(mini(a.length(), b.length())):
		return [[], []]
	return [_stretches(wa, pair), _stretches(wb, back)]


## The unmatched of [param words] ([param pair] below 0) as stretches of their text, two with only a space between them one.
static func _stretches(words: PackedStringArray, pair: PackedInt32Array) -> Array:
	var out: Array = []
	var at := 0
	for i in words.size():
		var n := words[i].length()
		if pair[i] < 0:
			var last: Vector2i = out.back() if not out.is_empty() else Vector2i(-9, -9)
			if last.y == at or last.y == at - 1 and words[i - 1] == " ":
				out[-1] = Vector2i(last.x, at + n)
			else:
				out.append(Vector2i(at, at + n))
		at += n
	return out


## For each of [param a], the one of [param b] it is, -1 for none: each used once and in order.
static func matched(a: PackedStringArray, b: PackedStringArray) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(a.size())
	out.fill(-1)
	var todo: Array[Vector4i] = [Vector4i(0, a.size(), 0, b.size())]
	while not todo.is_empty():
		var r: Vector4i = todo.pop_back()
		while r.x < r.y and r.z < r.w and a[r.x] == b[r.z]:
			out[r.x] = r.z
			r.x += 1
			r.z += 1
		while r.x < r.y and r.z < r.w and a[r.y - 1] == b[r.w - 1]:
			r.y -= 1
			r.w -= 1
			out[r.y] = r.w
		if r.x == r.y or r.z == r.w:
			continue
		var anchors := _anchors(a, b, r)
		if anchors.is_empty():
			if (r.y - r.x) * (r.w - r.z) <= TABLE_MOST:
				_table(a, b, r, out)
			continue
		var x := r.x
		var z := r.z
		for p in anchors:
			out[p.x] = p.y
			todo.append(Vector4i(x, p.x, z, p.y))
			x = p.x + 1
			z = p.y + 1
		todo.append(Vector4i(x, r.y, z, r.w))
	return out


## What stands once in each of the two stretches [param r], in the longest run that keeps the order of both.
static func _anchors(a: PackedStringArray, b: PackedStringArray, r: Vector4i) -> Array[Vector2i]:
	var in_a := {}
	for i in range(r.x, r.y):
		in_a[a[i]] = i if not in_a.has(a[i]) else -1
	var in_b := {}
	for j in range(r.z, r.w):
		in_b[b[j]] = j if not in_b.has(b[j]) else -1
	var both: Array[Vector2i] = []
	for i in range(r.x, r.y):
		if int(in_a[a[i]]) == i and int(in_b.get(a[i], -1)) >= 0:
			both.append(Vector2i(i, int(in_b[a[i]])))
	# (the longest rising run: each run's end kept lowest, and what each stands on)
	var ends := PackedInt32Array()
	var under := PackedInt32Array()
	under.resize(both.size())
	for k in both.size():
		var lo := 0
		var hi := ends.size()
		while lo < hi:
			var mid := (lo + hi) >> 1
			if both[ends[mid]].y < both[k].y:
				lo = mid + 1
			else:
				hi = mid
		under[k] = ends[lo - 1] if lo > 0 else -1
		if lo == ends.size():
			ends.append(k)
		else:
			ends[lo] = k
	var out: Array[Vector2i] = []
	var at := ends[-1] if not ends.is_empty() else -1
	while at >= 0:
		out.append(both[at])
		at = under[at]
	out.reverse()
	return out


## The longest run the stretches [param r] share, matched into [param out].
static func _table(a: PackedStringArray, b: PackedStringArray, r: Vector4i, out: PackedInt32Array) -> void:
	var n := r.y - r.x
	var m := r.w - r.z
	var wide := m + 1
	var best := PackedInt32Array()
	best.resize((n + 1) * wide)
	for i in range(n - 1, -1, -1):
		var l := a[r.x + i]
		for j in range(m - 1, -1, -1):
			best[i * wide + j] = best[(i + 1) * wide + j + 1] + 1 if l == b[r.z + j] \
				else maxi(best[(i + 1) * wide + j], best[i * wide + j + 1])
	var i := 0
	var j := 0
	while i < n and j < m:
		if a[r.x + i] == b[r.z + j]:
			out[r.x + i] = r.z + j
			i += 1
			j += 1
		elif best[(i + 1) * wide + j] >= best[i * wide + j + 1]:
			i += 1
		else:
			j += 1
