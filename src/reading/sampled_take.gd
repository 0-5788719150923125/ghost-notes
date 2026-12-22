class_name SampledTake
extends RefCounted

## SampledTake - a script's line said by an actor's own recording: the line of the actor's bank ([SampleBank]) whose words are the
## line's, its piece of the stream cut, folded to one ear's middle and side, and set at the reading's rate, with a time for each
## word, as a voice's take lands ([ReadingStream]). A speaker is sampled where the Voice card's Actor names a bank.
##
## A script line is written from the bank, so it finds itself; a line that differs plays the bank's nearest by the words they
## share, never a voice made up. Pure: called on a worker.
##
## Test: tests/reading/sampled_take_unit.gd.

## The least share of a line's words a bank's line must hold to be said for it.
const LEAST := 0.5


## The line of bank [param bank] (an actor's entry) that says [param text]: its own words first, else the most of them in turn;
## {} where none holds [constant LEAST] of them.
static func line_for(bank: Dictionary, text: String) -> Dictionary:
	var want := _words(text)
	if want.is_empty():
		return {}
	var best := {}
	var most := 0.0
	for l: Variant in SampleBank.lines_of(bank):
		var line := l as Dictionary
		var has := _words(String(line.get("text", "")))
		if has == want:
			return line
		var shared := 0
		for w in want:
			if has.has(w):
				shared += 1
		var score := float(shared) / float(maxi(want.size(), has.size()))
		if score > most:
			most = score
			best = line
	return best if most >= LEAST else {}


## [param line]'s sound at [param rate]: `[middle, side, tokens]`, [param n] words timed evenly across the words said; empty
## arrays where its stream is not kept.
static func made(line: Dictionary, n: int, rate: int) -> Array:
	var path := SampleBank.line_sound(line)
	if path.is_empty():
		return [PackedFloat32Array(), PackedFloat32Array(), []]
	var got := Splice.decode_take(path)
	var from := _rate_of(path)
	var mid := resampled(got[0] as PackedFloat32Array, from, rate)
	var side := resampled(got[1] as PackedFloat32Array, from, rate)
	var tokens: Array = []
	var t0 := SampleBank.PAD
	var each := maxf(float(line["t1"]) - float(line["t0"]), 0.1) / float(maxi(n, 1))
	for i in n:
		tokens.append({"index": i, "t0": t0 + each * i, "t1": t0 + each * (i + 1)})
	return [mid, side, tokens]


## [param pcm] at [param from] samples a second, at [param to]: linear between neighbors.
static func resampled(pcm: PackedFloat32Array, from: int, to: int) -> PackedFloat32Array:
	if pcm.is_empty() or from == to or from <= 0 or to <= 0:
		return pcm
	var n := int(float(pcm.size()) * to / from)
	var out := PackedFloat32Array()
	out.resize(n)
	var step := float(from) / float(to)
	var last := pcm.size() - 1
	for i in n:
		var at := i * step
		var k := mini(int(at), last)
		out[i] = lerpf(pcm[k], pcm[mini(k + 1, last)], at - k)
	return out


static func _rate_of(path: String) -> int:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return MediaFeed.RATE
	f.seek(24)
	return int(f.get_32())


static func _words(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	for w in text.to_lower().split(" ", false):
		var bare := ""
		for c in w:
			if c.unicode_at(0) > 127 or c == "'" or (c >= "a" and c <= "z") or (c >= "0" and c <= "9"):
				bare += c
		if not bare.is_empty():
			out.append(bare)
	return out


## The words of chunk [param ch] of a reading's plan, as one line.
static func text_of(ch: Dictionary) -> String:
	if ch.has("text"):
		return String(ch["text"])
	var said := PackedStringArray()
	for w: Variant in (ch.get("tokens", []) as Array):
		if w is Dictionary:
			said.append(String((w as Dictionary).get("text", "")))
	return " ".join(said)


## Chunk [param ch] said by [param actor] kept as a voice's reply is, its sound written to [param to] at [param rate]:
## `{wav, tokens, phones, sample_rate}`, its `wav` "" where the bank has no line for it.
static func reply(actor: String, ch: Dictionary, rate: int, to: String) -> Dictionary:
	var n := (ch.get("tokens", []) as Array).size()
	var line := line_for(SampleBank.shelf.find(actor, false), text_of(ch))
	var got := made(line, n, rate) if not line.is_empty() else [PackedFloat32Array(), PackedFloat32Array(), []]
	var mid := got[0] as PackedFloat32Array
	var side := got[1] as PackedFloat32Array
	var out := {"wav": "", "tokens": got[2], "phones": [], "sample_rate": rate, "ok": true}
	if mid.is_empty():
		return out
	var frames := PackedVector2Array()
	frames.resize(mid.size())
	for i in mid.size():
		var d := side[i] if i < side.size() else 0.0
		frames[i] = Vector2(mid[i] + d, mid[i] - d)
	out["wav"] = Splice.write_wav(to, frames, 1 if side.is_empty() else 2, rate)
	out["duration"] = float(mid.size()) / float(rate)
	return out
