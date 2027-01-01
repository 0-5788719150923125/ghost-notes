extends RefCounted
class_name FinishedLine

## FinishedLine - a line as a reading joins it: said by its reader or cut from its actor's recordings, put on its notes
## ([AutoTune]) and in its ears ([method SampledTake.placed]). What takes work is kept with the sentences said ([TakeCache]),
## under what it was finished from, so only a line that changed is finished again. A worker's.
##
## Its kept key counts [constant SampledTake.MADE], which moves with how a line is cut, tuned or doubled.
##
## Test: tests/reading/finished_line_unit.gd.

## Whether this process may keep them and a take's placing (`() -> bool`), a test's own; unset, [method Settings.keeps_made].
static var keeps := Callable()


static func may_keep() -> bool:
	return keeps.call() if keeps.is_valid() else Settings.keeps_made()


## A reader's take [param got] (`[middle, sides]`, at [param rate]) finished in place, its [param spans] and [param phones] told
## what moved: chunk [param ch] of a plan, in voice settings [param s]. [param key] is what the take is kept under, "" for one
## that is not: then neither is this.
static func said(got: Array, rate: int, s: Dictionary, ch: Dictionary, spans: Array, phones: Array, key: String) -> void:
	var plain := not AutoTune.sings(ch) and SampledTake.made_twice(s) <= 0.0
	var under := _key(["said", key, _dials(s), rate, _notes(ch)]) if not plain and not key.is_empty() else ""
	var kept := TakeCache.find(under) if not under.is_empty() else {}
	if kept.is_empty():
		AutoTune.onto(got, rate, ch, spans, phones)
		SampledTake.placed(got, rate, s, false)
		kept = _keep(under, got, rate, {"tokens": spans, "phones": phones})
	if not kept.is_empty():
		_took(got, kept)
		spans.assign(kept["out"]["tokens"])
		phones.assign(kept["out"]["phones"])


## Chunk [param ch] in the recordings of the actor of voice settings [param s], at [param rate]: `[middle, sides, its words'
## spans]`, its middle empty where they have nothing for it.
static func sampled(s: Dictionary, ch: Dictionary, rate: int) -> Array:
	var actor := String(s.get("actor", ""))
	var under := _key(["sampled", actor, SampleBank.digest(actor), _dials(s), rate, SampledTake.text_of(ch),
		SampledTake.words_of(ch), _notes(ch)])
	var got := [PackedFloat32Array(), PackedFloat32Array(), []]
	var kept := TakeCache.find(under)
	if kept.is_empty():
		var line := SampledTake.said_for(s, SampledTake.text_of(ch))
		if line.is_empty():
			return got
		got = SampledTake.made(line, SampledTake.words_of(ch), rate)
		AutoTune.onto(got, rate, ch, got[2], [])
		SampledTake.placed(got, rate, s, true)
		kept = _keep(under, got, rate, {"tokens": got[2], "phones": []})
	if not kept.is_empty():
		_took(got, kept)
		got[2] = kept["out"]["tokens"]
	return got


# What of voice settings `s` a line is finished by.
static func _dials(s: Dictionary) -> Array:
	return [s.get("double", 0.0), s.get("gaps", ""), s.get("actor", ""), s.get("recorded_right"), s.get("gaps_right")]


# The notes each word of `ch` is put on.
static func _notes(ch: Dictionary) -> Array:
	return (ch.get("tokens", []) as Array).map(func(t: Dictionary) -> Dictionary: return AutoTune.act_of(t))


static func _key(of: Array) -> String:
	return TakeCache.key_of("finished line", {"made": SampledTake.MADE}, {"of": of})


static func _took(got: Array, kept: Dictionary) -> void:
	var take := Splice.decode_take(String(kept["wav"]))
	got[0] = take[0]
	got[1] = take[1]


# `got` kept under `key`, and as it is found there, so that the line is the same the first time and after; {} for not kept.
static func _keep(key: String, got: Array, rate: int, reply: Dictionary) -> Dictionary:
	var mid: PackedFloat32Array = got[0]
	var side: PackedFloat32Array = got[1]
	if key.is_empty() or mid.is_empty() or not may_keep():
		return {}
	var frames := PackedVector2Array()
	frames.resize(mid.size())
	for i in mid.size():
		var d := side[i] if i < side.size() else 0.0
		frames[i] = Vector2(mid[i] + d, mid[i] - d)
	TakeCache.put_frames(key, frames, 1 if side.is_empty() else 2, rate, reply.merged({"sample_rate": rate}))
	return TakeCache.find(key)
