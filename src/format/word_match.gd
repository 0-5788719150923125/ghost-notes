extends RefCounted
class_name WordMatch

## WordMatch - the voice's words matched to a script's, one at a time as they arrive: both are the same text in the same order, so
## a heard word is normally the next script word, and a window ahead absorbs what voice and script spell differently (a numeral
## said as three words, a dash-joined word said in pieces). [ReadingFollower], [BookPagesPart] and a browsing reader
## ([WebScript]'s words) all match through this, each keeping its own index of script words and what it does with a match.
##
## The rule: a heard word is the script word it equals; or, at the cursor only, a script word it begins with (the voice said two
## in one); or a script word it is the start of - at least [constant PREFIX] letters, or one at the cursor - whose rest is then
## looked for in the words that follow. An empty word and the rest of a split word belong to the word before.
##
## Test: tests/format/word_match_unit.gd.

## How many script words past the cursor a heard word is looked for in.
const WINDOW := 12
## The fewest letters a heard word must have to match the start of a script word past the cursor.
const PREFIX := 2

## Words are said as another text opens ([method said_as_opens]) where at least SAID_LEAST of them are, in order, the first within
## SAID_OPENS words of both starts, no more than SAID_GAP words parting two on either side (a word left out, a clause put in).
const SAID_LEAST := 3
const SAID_OPENS := 3
const SAID_GAP := 8

## The next script word looked for.
var j := 0
## What is left of a script word the voice has said only part of.
var rem := ""


## Matching begins again at script word [param from].
func reset(from := 0) -> void:
	j = maxi(from, 0)
	rem = ""


## Heard word [param n] (normalized as the script's words are) against [param norms], the script's words: the index it is, or the
## one before the cursor (an empty word, the rest of a split word), or -1 for none nearby. [method fresh] says whether it moved
## the cursor.
func step(n: String, norms: PackedStringArray) -> int:
	_moved = false
	if n.is_empty():
		return j - 1
	if not rem.is_empty() and rem.begins_with(n):
		rem = rem.substr(n.length())
		return j - 1
	for k in range(j, mini(j + WINDOW, norms.size())):
		var ln := norms[k]
		if ln == n or (n.begins_with(ln) and ln.length() >= PREFIX and k == j):
			rem = ""
			return _at(k)
		if ln.begins_with(n) and (n.length() >= PREFIX or k == j):
			rem = ln.substr(n.length())
			return _at(k)
	return -1


## Whether the last [method step] found a script word of its own (the cursor moved), not the word before.
func fresh() -> bool:
	return _moved


var _moved := false


func _at(k: int) -> int:
	j = k + 1
	_moved = true
	return k


## Lower case, letters and digits only: what decides that a spoken word is a printed one.
static func norm(s: String) -> String:
	return Manuscript._rx("[^\\p{L}\\p{N}]").sub(s.to_lower(), "", true)


## The words of [param text] a voice says, each as [method norm] has it: its comments out, what is left of none dropped.
static func words(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	for w in Manuscript._rx(Manuscript.COMMENT).sub(text, "", true).split(" ", false):
		for piece in String(w).split("\n", false):
			var n := norm(piece)
			if not n.is_empty():
				out.append(n)
	return out


## Where a reading that starts mid-way joins [param norms] (a reader's own words, normalized): the index at which [param start]
## (the first few words read, normalized) lines up best, one mismatch allowed (the voice and the page spell a number or a dash
## differently). -1 for none. The best, not the first: an earlier run that differs in one word would otherwise win.
##
## Words with no letters are stepped over: the comma after a link is a word of its own on a page with an empty norm, and the
## voice's start words never have one.
##
## [param near], when known, is about where the run should be (a word index): among equally good matches the nearest wins (a
## reading that repeats its openings has the same start words at several places).
static func find_run(norms: PackedStringArray, start: PackedStringArray, near := -1) -> int:
	var at := PackedInt32Array()
	for i in norms.size():
		if not norms[i].is_empty():
			at.append(i)
	var m := mini(6, start.size())
	if m == 0:
		return -1
	var best := -1
	var best_hits := m - 2
	for i in at.size() - m + 1:
		if norms[at[i]] != start[0]:
			continue
		var hits := 0
		for k in m:
			if norms[at[i + k]] == start[k]:
				hits += 1
		if hits > best_hits or (hits == best_hits and best >= 0 and near >= 0
				and absi(at[i] - near) < absi(best - near)):
			best_hits = hits
			best = at[i]
	return best


## Where words [param tokens] (normalized, [method norm]) are said in [param words] as they open: `[Vector2i(token, word)]`, the
## longest match in order, kept from its start while no more than [constant SAID_GAP] words part two matches on either side, and
## opening within [constant SAID_OPENS] words of both. [] for fewer than [constant SAID_LEAST]: the words say something else.
static func said_as_opens(tokens: PackedStringArray, words: PackedStringArray) -> Array:
	var n := tokens.size()
	var m := mini(words.size(), n * 2 + SAID_GAP * 2)
	if n == 0 or m == 0:
		return []
	var dp := PackedInt32Array()
	dp.resize((n + 1) * (m + 1))
	for i in range(n - 1, -1, -1):
		for k in range(m - 1, -1, -1):
			var here := i * (m + 1) + k
			if tokens[i] == words[k]:
				dp[here] = dp[(i + 1) * (m + 1) + k + 1] + 1
			else:
				dp[here] = maxi(dp[(i + 1) * (m + 1) + k], dp[i * (m + 1) + k + 1])
	var pairs: Array = []
	var i := 0
	var k := 0
	while i < n and k < m:
		if tokens[i] == words[k] and dp[i * (m + 1) + k] == dp[(i + 1) * (m + 1) + k + 1] + 1:
			pairs.append(Vector2i(i, k))
			i += 1
			k += 1
		elif dp[(i + 1) * (m + 1) + k] >= dp[i * (m + 1) + k + 1]:
			i += 1
		else:
			k += 1
	if pairs.is_empty() or (pairs[0] as Vector2i).x > SAID_OPENS or (pairs[0] as Vector2i).y > SAID_OPENS:
		return []
	var kept: Array = [pairs[0]]
	for q in range(1, pairs.size()):
		var a: Vector2i = kept.back()
		var b: Vector2i = pairs[q]
		if b.x - a.x - 1 > SAID_GAP or b.y - a.y - 1 > SAID_GAP:
			break
		kept.append(b)
	return kept if kept.size() >= SAID_LEAST else []
