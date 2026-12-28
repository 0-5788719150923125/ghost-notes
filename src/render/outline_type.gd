extends RefCounted
class_name OutlineType

## OutlineType - words set for print as outlines ([PrintSheet]), measured by what they are: a line's ink (its letters' own edges)
## and its pen's advance, a paragraph broken into lines where it is least ragged over the whole of it, a line opened to fill its
## measure. Lengths are points, y up. A face is a key of [Fonts].
##
## One is made for each piece of work and keeps what it has cut, so a line measured and then set is cut once. Pure: a worker's.
##
## Test: tests/render/outline_type_unit.gd.

## The size letters are cut at (pixels an em); every other is this one scaled.
const EM := 1024
## The most a cut curve may stand off the true one (points).
const OFF := 0.01
## The letters that must follow a break at a hyphen.
const TAIL := 3

var _cut := {}            # [face, words, fine] -> {rings, advance, ink}


## A line as it is set: its outlines, its ink's box and its pen's advance, from the pen's start on the baseline.
class Line:
	extends RefCounted
	var rings: Array[PackedVector2Array] = []
	var ink := Rect2()
	var advance := 0.0

	## Its outlines moved by [param by].
	func at(by: Vector2) -> Array[PackedVector2Array]:
		return under(Transform2D(0.0, by))

	## Its outlines under [param to].
	func under(to: Transform2D) -> Array[PackedVector2Array]:
		var out: Array[PackedVector2Array] = []
		for r in rings:
			out.append(to * r)
		return out


## [param words] in [param face] at [param pt] points.
func line(words: String, face: String, pt: float) -> Line:
	# (a small line needs fewer cuts to a curve than a large one: in steps, so sizes near each other share their cutting)
	var fine := snappedf(clampf(sqrt(8.0 * 150.0 * OFF * EM / maxf(pt, 1.0)), 4.0, 64.0), 4.0)
	var key := [face, words, fine]
	if not _cut.has(key):
		var got := GlyphCut.line(words, Fonts.face(face), EM, fine)
		var ink := Rect2()
		var first := true
		for ring: PackedVector2Array in got["rings"]:
			for p in ring:
				ink = Rect2(p, Vector2.ZERO) if first else ink.expand(p)
				first = false
		got["ink"] = ink
		_cut[key] = got
	var by := pt / float(EM)
	var out := Line.new()
	out.advance = float(_cut[key]["advance"]) * by
	var ink: Rect2 = _cut[key]["ink"]
	out.ink = Rect2(ink.position * by, ink.size * by)
	var small := Transform2D(0.0, Vector2(by, by), 0.0, Vector2.ZERO)
	for ring: PackedVector2Array in _cut[key]["rings"]:
		out.rings.append(small * ring)
	return out


## How tall [param face]'s capitals are at [param pt] points.
func cap(face: String, pt: float) -> float:
	return line("H", face, pt).ink.size.y


## The size at which [param words]' ink is [param wide] points across.
func size_for(words: String, face: String, wide: float) -> float:
	var has := line(words, face, 100.0).ink.size.x
	return 100.0 * wide / has if has > 0.0 else 100.0


## [param text] broken so that no line's ink passes [param wide] points, each line filled as far as it goes: display lines.
func filled(text: String, face: String, pt: float, wide: float) -> PackedStringArray:
	var out := PackedStringArray()
	var now := ""
	for word in text.split(" ", false):
		var more := (now + " " + word).strip_edges()
		if not now.is_empty() and line(more, face, pt).ink.size.x > wide:
			out.append(now)
			now = word
		else:
			now = more
	if not now.is_empty():
		out.append(now)
	return out


## Paragraph [param text] broken to [param wide] points where its lines are least ragged over the whole of it: what a line falls
## short costs its square, the last line's nothing. A line may end at a hyphen a word already has, where [constant TAIL] letters
## follow it; no other word is broken.
func broken(text: String, face: String, pt: float, wide: float) -> PackedStringArray:
	var pieces := PackedStringArray()
	var gaps := PackedFloat32Array()
	var ends: Array[bool] = []
	var space := line(" ", face, pt).advance
	for word in text.split(" ", false):
		var parts := word.split("-")
		for i in parts.size():
			var last := i == parts.size() - 1
			pieces.append(parts[i] if last else parts[i] + "-")
			gaps.append(space if last else 0.0)
			ends.append(last or "-".join(parts.slice(i + 1)).length() >= TAIL)
	var n := pieces.size()
	var run := PackedFloat32Array([0.0])
	for i in n:
		run.append(run[i] + line(pieces[i], face, pt).advance + gaps[i])
	var best := PackedFloat64Array()
	best.resize(n + 1)
	best.fill(INF)
	best[0] = 0.0
	var from := PackedInt32Array()
	from.resize(n + 1)
	for j in range(1, n + 1):
		if j < n and not ends[j - 1]:
			continue
		for i in range(j - 1, -1, -1):
			if i > 0 and not ends[i - 1]:
				continue
			var short := wide - (run[j] - run[i] - gaps[j - 1])
			if short < 0.0 and j - i > 1:
				break
			var cost := best[i] + (0.0 if j == n else pow(maxf(short, 0.0), 2.0))
			if cost < best[j]:
				best[j] = cost
				from[j] = i
	var out := PackedStringArray()
	var at := n
	while at > 0:
		var i := from[at]
		var said := ""
		for k in range(i, at):
			said += pieces[k] + (" " if k < at - 1 and gaps[k] > 0.0 else "")
		out.append(said)
		at = i
	out.reverse()
	return out


## Line [param words] from [param at], its words moved apart until it is [param wide] points: none where it has one word, or where
## a space would open by more than [param most] ems - such a line is set as it falls.
func opened(words: String, face: String, pt: float, at: Vector2, wide: float, most: float) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	var parts := words.split(" ", false)
	if parts.size() < 2:
		return out
	var share := (wide - line(words, face, pt).advance) / float(parts.size() - 1)
	if share < 0.0 or share > most * pt:
		return out
	for i in parts.size():
		var before := line(" ".join(parts.slice(0, i)) + " ", face, pt).advance if i > 0 else 0.0
		out.append_array(line(parts[i], face, pt).at(at + Vector2(before + share * i, 0.0)))
	return out
