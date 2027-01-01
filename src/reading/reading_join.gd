extends RefCounted
class_name ReadingJoin

## ReadingJoin - a reading's take, joined a chunk at a time: the rest at each seam, the hesitations spliced in,
## where the room changes voice and distance, every word timed in the take's own seconds, where each chunk starts
## and where the outro mark's fade begins.
##
## One join for the live reading and the export: both hold one of these, so the take
## that renders is the performance that was heard.
##
## The coordinate is frames of the take, from its first: the lead (the intro's silence, when the take opens on
## one) and every chunk and seam since. A word's seconds are its frame over the rate, so a long reading's
## subtitles cannot drift from its audio. What is appended is the caller's to hold (the live window's queue for
## the ring, the export's buffer), and the room's [member marks] are the caller's to consume.
##
## Voices over each other (next/tabletop.md; [constant Manuscript.OVER], [constant Manuscript.TOGETHER]): the
## take is one line and its chain one voice at a time, so a turn that comes in over the last goes on a side track
## of its own ([member side]): its audio, the frame it starts at, whose it is. What it runs past the line's end is
## silence on the line, so whatever is said next waits for it. Whoever holds the take asks [method side_between]
## for the side voices of the frames it is about to hand the chain, placed in the ears where each sits
## ([method VoiceFX.lean_gains]); the chain mixes them past its lean ([member VoiceFX.side]). A live window must
## hold a turn until whatever overlaps it has been made ([method ReadingStream._drain_ready]).
##
## A chunk that says when it begins (`on`, seconds: a line of another language said over the same picture, [Versions]) begins
## then, or as soon after as the last leaves it a rest.
##
## A take read for both ears (the Voice card's Double; [method Splice.decode_take]) is joined as its middle, the line, with
## its spread kept beside it ([member spread]) where the take starts; whoever runs the chain asks [method spread_between] for
## the frames it hands over ([member VoiceFX.spread]).

## The least rest before a line that comes late (seconds).
const REST_LEAST := 0.22
## How long after the line's last start a table's turn together comes in (seconds), each by its own.
const TOGETHER_LEAST := 0.05
const TOGETHER_MOST := 0.26
## The share of the last sentence said alone before a turn may come in over it: whoever is talked over is heard starting.
const OVER_HEARD := 0.3

## The take's sample rate.
var sr := 22050
## Frames joined so far: the lead and every seam and chunk.
var frames := 0
## When the room changes, ascending, in frames of the take: `{at, speaker, heard}` dials a voice's room in (and
## what it is heard through, [constant VoiceFX.HEARD], "" the room); `{at, near}` moves the reader (see
## [method Delivery.near_mark]). The first voice's is at 0, so a lead is heard in the opening voice's room.
var marks: Array[RoomMark] = []
## Every word joined, timed in the take's seconds - handed in, and appended to in place (the live window's is the
## subtitle overlay's own list, held by reference).
var words: Array = []
## Every sound joined, timed as the words are (`{p, t0, t1}` in the take's seconds): what a mouth that says them
## follows ([LikenessPart]). Handed in when wanted, appended to in place like [member words]; a host that hands
## back no phones leaves it as it was.
var phones: Array = []
## Chunk index -> the frame its audio starts at.
var chunk_at := {}
## The frame the outro mark's fade starts at: the first fading chunk's (-1 until one is joined).
var fade_at := -1
## What the log calls these takes when a word comes back with no timing.
var label := "chunk"
## The voices over the line, in order: `{at, pcm, speaker}`, `at` in frames of the take.
var side: Array = []
## The ears' difference of the takes read for both, in order: `{at, pcm}`, `at` in frames of the take.
var spread: Array = []

# A chunk is in: the next rests a seam before it, and the opening voice's mark is written. Not `marks.is_empty()`:
# whoever plays the take consumes the list, so mid-reading it is empty again and a handover would be dialed at 0.
var _opened := false
var _voice := ""           # the voice the last room mark dialed
var _heard := ""           # ...and what it was heard through
var _near := {}            # the distance the last near mark set
var _last_at := 0          # where the last chunk joined, line or side, begins and ends
var _last_end := 0
var _last_said := 0        # ...and where its last word ends: a take's own silence after it is no talk to come in over
var _group_at := 0         # where the last on the line began: what a table's turns together come in after
var _side_read := 0        # the first of [member side] still wanted by what asks in order
var _spread_read := 0      # ...and of [member spread]


## A take at [param sample_rate] whose words go into [param into], opening on [param lead] frames of silence the
## caller already holds. [member sr] may be set again before the first chunk (the host's rate is known when its
## first take arrives).
func _init(sample_rate := 22050, into: Array = [], lead := 0) -> void:
	sr = sample_rate
	words = into
	frames = lead


## Join chunk [param idx] of [param chunks], whose take is [param pcm] with the spans the host timed
## it by ([param spans]), in a voice of settings [param s] at the Turn dial [param turn]: the audio to
## append - the seam's rest before it (none before the first chunk joined) and the take with its
## hesitations and hums spliced in ([method Splice.chunk]). A take read for both ears hands its [param wide] spread too.
func add(chunks: Array, idx: int, pcm: PackedFloat32Array, spans: Array, s: Dictionary, turn: float,
		said: Array = [], wide := PackedFloat32Array()) -> PackedFloat32Array:
	var ch: Dictionary = chunks[idx]
	var who := String(ch.get("speaker", ""))
	# The tone is already in it: the host played the take back at the preset's ratio and every time it returned
	# is in the take's own seconds (`play_ratio`), so there is no ratio to apply.
	var spliced := Splice.chunk(pcm, ch.get("holds", []), spans, 1.0, sr, wide)
	var take: PackedFloat32Array = spliced["pcm"]
	if _opened and overlaps(ch):
		return _add_over(ch, idx, who, spliced, spans, said)
	var near: Dictionary = ch.get("near", {})
	var opening := not _opened
	var out := PackedFloat32Array()
	if not opening:
		# The reader moves in the pause before the sentence they come in for, so this mark goes before the seam
		# (the first one follows the voice's, which opens the chain).
		Delivery.near_mark(marks, near, frames, _near)
		# A breath between sentences, at the seam the host cannot see. Scaled by Pause like every other rest (at
		# CHUNK_SENTENCES = 1 every sentence boundary is a seam). A handover takes the Turn rest on top.
		var rest := Delivery.gap_before(chunks, idx, s, turn)
		if ch.has("on"):
			var now := float(frames) / float(sr)
			rest = after(float(ch["on"]) - _first_of(spans, ch), now, rest) - now
		# (the nearest frame where it is laid at a time: the same rest however far into the take its line has moved)
		out.resize(roundi(rest * float(sr)) if ch.has("on") else int(rest * float(sr)))
		frames += out.size()
	elif ch.has("on"):
		out.resize(maxi(roundi((float(ch["on"]) - _first_of(spans, ch)) * float(sr)) - frames, 0))
		frames += out.size()
	# The room changes after the seam: the handover silence belongs to the voice leaving it, whose reverb is still
	# decaying through it. The mark carries the frame; whoever plays the take dials it there. What it is heard
	# through changes the room too ([constant Manuscript.HEARD]).
	var heard := String(ch.get("heard", ""))
	if opening or who != _voice or heard != _heard:
		_voice = who
		_heard = heard
		marks.append(RoomMark.voice(0 if opening else frames, who, heard))
	if opening:
		Delivery.near_mark(marks, near, frames, _near)
	_opened = true
	# the host timed the chunk from zero; its words move by the rests spliced in before them, then into the take's time
	var t0 := float(frames) / float(sr)
	for d: Dictionary in ReadingPlan.words_for(ch, spans, "%s %d" % [label, idx]):
		d["t0"] = Splice.shifted(float(d["t0"]), spliced["cuts"], 1.0, true) + t0
		d["t1"] = Splice.shifted(float(d["t1"]), spliced["cuts"], 1.0, false) + t0
		words.append(d)
	# The phones move as the words do: by the rests spliced in before them, then into the take's time
	for p: Dictionary in said:
		phones.append({"p": String(p.get("p", "")),
			"t0": Splice.shifted(float(p.get("t0", 0.0)), spliced["cuts"], 1.0, true) + t0,
			"t1": Splice.shifted(float(p.get("t1", 0.0)), spliced["cuts"], 1.0, false) + t0})
	chunk_at[idx] = frames
	# The outro mark: the fade starts where the first chunk after it does
	if fade_at < 0 and bool(ch.get("fade", false)):
		fade_at = frames
	out.append_array(take)
	_keep_spread(frames, spliced)
	_last_at = frames
	_group_at = frames
	_last_said = _said_end(frames, take.size(), t0)
	frames += take.size()
	_last_end = frames
	return out


## When a line to begin at [param on] (seconds) begins, the last over at [param end] and [param rest] its own rest: it follows
## the last where [param on] is under 0.
static func after(on: float, end: float, rest: float) -> float:
	return end + rest if on < 0.0 else maxf(on, end + minf(rest, REST_LEAST))


# How long into its own audio chunk [param ch]'s first word is said, where it is to begin on that word (`cfg`: another
# language's, [Versions]); 0 for one that begins on its audio.
static func _first_of(spans: Array, ch: Dictionary) -> float:
	return float((spans[0] as Dictionary).get("t0", 0.0)) if ch.has("cfg") and not spans.is_empty() else 0.0


## Where the words of the chunk just joined end, in frames of the take: its last word's end ([member words], appended from
## [param t0] seconds on), or the end of its audio ([param at] and [param n] frames) where none of its words came back timed.
func _said_end(at: int, n: int, t0: float) -> int:
	var end := -1.0
	for i in range(words.size() - 1, -1, -1):
		var d: Dictionary = words[i]
		if float(d.get("t0", 0.0)) < t0 - 0.0005:
			break
		end = maxf(end, float(d.get("t1", 0.0)))
	return clampi(int(end * float(sr)), at, at + n) if end >= 0.0 else at + n


## A chunk that comes in over the one before ([member side]), rather than after it?
static func overlaps(ch: Dictionary) -> bool:
	return float(ch.get("over", -1.0)) >= 0.0 or bool(ch.get("together", false))


## Is everything that comes in over chunk [param idx] here, among the chunks [param ready]? Once it is on a live
## stream its frames are gone, and a voice arriving late for them has nowhere to go ([method ReadingStream._drain_ready]).
static func overlaps_ready(chunks: Array, idx: int, ready: PackedInt32Array) -> bool:
	var k := idx + 1
	while k < chunks.size() and overlaps(chunks[k]):
		if not ready.has(k):
			return false
		k += 1
	return true


## A turn over the last: it comes in on the last chunk's last words, the seconds it says ([constant Manuscript.OVER]) before
## they end - never before [constant OVER_HEARD] of them is said alone - or just after the line's last start, a person's
## reaction apart ([constant Manuscript.TOGETHER]); its words on the take's clock, its audio on the side track. The line gets
## back only the silence of what it runs past its end.
func _add_over(ch: Dictionary, idx: int, who: String, spliced: Dictionary, spans: Array, said: Array) -> PackedFloat32Array:
	var take: PackedFloat32Array = spliced["pcm"]
	var at: int
	if bool(ch.get("together", false)):
		var after := TOGETHER_LEAST + (TOGETHER_MOST - TOGETHER_LEAST) * fposmod(float(hash([idx, who])) * 0.000317, 1.0)
		at = _group_at + int(after * float(sr))
	else:
		var heard := _last_at + int(OVER_HEARD * float(_last_said - _last_at))
		at = maxi(heard, _last_said - int(float(ch.get("over", 0.0)) * float(sr)))
	side.append({"at": at, "pcm": take, "speaker": who})
	_keep_spread(at, spliced)
	var t0 := float(at) / float(sr)
	for d: Dictionary in ReadingPlan.words_for(ch, spans, "%s %d" % [label, idx]):
		d["t0"] = Splice.shifted(float(d["t0"]), spliced["cuts"], 1.0, true) + t0
		d["t1"] = Splice.shifted(float(d["t1"]), spliced["cuts"], 1.0, false) + t0
		words.append(d)
	for p: Dictionary in said:
		phones.append({"p": String(p.get("p", "")),
			"t0": Splice.shifted(float(p.get("t0", 0.0)), spliced["cuts"], 1.0, true) + t0,
			"t1": Splice.shifted(float(p.get("t1", 0.0)), spliced["cuts"], 1.0, false) + t0})
	chunk_at[idx] = at
	_last_at = at
	_last_said = _said_end(at, take.size(), t0)
	_last_end = at + take.size()
	var out := PackedFloat32Array()
	if _last_end > frames:
		out.resize(_last_end - frames)
		frames = _last_end
	return out


## The voices over the line from frame [param a] to [param b], left and right, each placed where it sits:
## [param seat_of] takes a name and says where, as a pan from -1 to 1. Empty when there is nothing there. Asked in
## order, as a take goes out.
func side_between(a: int, b: int, seat_of: Callable) -> PackedVector2Array:
	var out := PackedVector2Array()
	if side.is_empty() or b <= a:
		return out
	while _side_read < side.size() and int((side[_side_read] as Dictionary)["at"]) \
		+ ((side[_side_read] as Dictionary)["pcm"] as PackedFloat32Array).size() <= a:
		_side_read += 1
	for i in range(_side_read, side.size()):
		var v: Dictionary = side[i]
		var at := int(v["at"])
		if at >= b:
			# (a later one may start slightly earlier, but [method add] keeps them nearly in order and the next call has it)
			continue
		var pcm: PackedFloat32Array = v["pcm"]
		if at + pcm.size() <= a:
			continue
		if out.is_empty():
			out.resize(b - a)
		var g := VoiceFX.lean_gains(float(seat_of.call(String(v["speaker"]))))
		for f in range(maxi(a, at), mini(b, at + pcm.size())):
			out[f - a] += Vector2(g.x, g.y) * pcm[f - at]
	return out


func _keep_spread(at: int, spliced: Dictionary) -> void:
	var s: PackedFloat32Array = spliced.get("spread", PackedFloat32Array())
	if not s.is_empty():
		spread.append({"at": at, "pcm": s})


## The ears' difference from frame [param a] to [param b] ([member spread]): empty where no take read for both ears is
## there. Asked in order, as a take goes out.
func spread_between(a: int, b: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	if spread.is_empty() or b <= a:
		return out
	while _spread_read < spread.size() and int((spread[_spread_read] as Dictionary)["at"]) \
		+ ((spread[_spread_read] as Dictionary)["pcm"] as PackedFloat32Array).size() <= a:
		_spread_read += 1
	for i in range(_spread_read, spread.size()):
		var v: Dictionary = spread[i]
		var at := int(v["at"])
		if at >= b:
			continue
		var pcm: PackedFloat32Array = v["pcm"]
		if at + pcm.size() <= a:
			continue
		if out.is_empty():
			out.resize(b - a)
		for f in range(maxi(a, at), mini(b, at + pcm.size())):
			out[f - a] += pcm[f - at]
	return out


## The frame where an outro mark's fade of [param fade] seconds ends - -1 until a fading chunk is in.
func fade_end(fade: float) -> int:
	return -1 if fade_at < 0 else fade_at + int(fade * float(sr))


## The take ends at frame [param end] (where the outro mark's fade runs out): what was joined past it is never
## heard, so neither is a word that starts there. Returns how many frames the caller drops from the end of what it
## holds - negative when the text ran out first, and that many frames of silence fill the take out.
func end_at(end: int) -> int:
	var over := frames - end
	frames = end
	var cut := float(end) / float(sr)
	for i in range(side.size() - 1, -1, -1):
		if int((side[i] as Dictionary)["at"]) >= end:
			side.remove_at(i)
	for i in range(spread.size() - 1, -1, -1):
		if int((spread[i] as Dictionary)["at"]) >= end:
			spread.remove_at(i)
	for i in range(words.size() - 1, -1, -1):
		if float((words[i] as Dictionary).get("t0", 0.0)) >= cut:
			words.remove_at(i)
	for i in range(phones.size() - 1, -1, -1):
		if float((phones[i] as Dictionary).get("t0", 0.0)) >= cut:
			phones.remove_at(i)
	return over


## [param n] frames of silence after the last chunk (the outro), counted into the take.
func pad(n: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(maxi(0, n))
	frames += out.size()
	return out
