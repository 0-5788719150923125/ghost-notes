extends RefCounted
class_name PlacedTake

## PlacedTake - a take's voice placed in its room ([VoiceFX]), a piece at a time, each piece kept with what it was placed from: a
## take placed again is placed only where it changed, wherever in it that is. Pure but for the file it is kept in; a worker's.
##
## A PIECE IS KNOWN BY WHAT REACHES THE CHAIN IN IT (its samples, the room dialed, the voices over it, the head's place), never by
## where in the take it is, and begins at a mark, a sentence or [constant BLOCK] after the last: words that only moved are the
## same pieces. Where a piece differs the chain resumes as it was when it came to it ([method VoiceFX.held]); from there each is
## placed again UNTIL THE ROOM HAS SETTLED - a piece the last take had too sounds, over its last [constant MEETS] seconds, as it
## did there to within [constant SETTLED] - and the last take goes on from it, the two blended over those seconds.
##
## A room with a bed or a lean is on its own clock and never settles ([method on_clock]): there a take is as it was up to its
## first change, and placed again from it.
##
## Use: [method of], with the placing [method last] kept of the same take. Test: tests/reading/placed_take_unit.gd,
## tests/reading/reading_join_check.gd.

## The longest a piece is (seconds).
const BLOCK := 2.0
## How long two placings of one piece must sound the same for the rest to be the same (seconds: longer than the chain's longest
## echo), and how far apart they may be (-66 dB).
const MEETS := 0.25
const SETTLED := 0.0005
## How many placings are kept, one some 35 MB, and where (a test's own, moved).
const MOST := 6
static var root := "user://placed_takes"
## A placing kept by another [VoiceFX] or another way of cutting pieces is none.
const MADE := 1

## The voice in its room, and whether its two ears differ.
var wet := PackedVector2Array()
var leans := false
## The voice as the microphone received it ([member VoiceFX.meter]).
var meter := PackedByteArray()
## What the next placing of it goes by: `{made, sr, clocked, start, known, ends, helds, meters, wet, end}`. Empty where it was
## stopped.
var placing := {}


## Take [param join] of samples [param pcm] placed in its rooms by chain [param fx], set up and primed: a voice's dials from
## [param cfg_of] (`(speaker) -> Dictionary`), the head's place from [param head_plan] ([HeadMarks]), and what it need not place
## from [param was], the [member placing] of the take before ({} for none). [param box] is told how far it is (`whole`, `placed`,
## `kept_from`, `again`: seconds) and [param stop] may say `stop`.
static func of(join: ReadingJoin, pcm: PackedFloat32Array, cfg_of: Callable, head_plan: Dictionary, fx: VoiceFX, was: Dictionary,
		box := {}, stop := {}) -> PlacedTake:
	var out := PlacedTake.new()
	var sr := fx.sample_rate
	out.leans = not head_plan.is_empty()
	var pan_of := func(who: String) -> float: return Delivery.pan_of_seat(float((cfg_of.call(who) as Dictionary).get("seat", 0.0)))
	var clocked := join.marks.any(func(m: RoomMark) -> bool: return m.dials and on_clock(cfg_of.call(m.speaker)))
	fx.meter = PackedByteArray()
	var start := digest([fx.held(), sr], "")
	if int(was.get("made", 0)) != MADE or int(was.get("sr", 0)) != sr or bool(was.get("clocked", false)) != clocked \
			or (clocked and String(was.get("start", "")) != start):
		was = {}
	var had: PackedStringArray = was.get("known", PackedStringArray())
	var had_ends: PackedInt32Array = was.get("ends", PackedInt32Array())
	var had_wet: PackedVector2Array = was.get("wet", PackedVector2Array())
	var where := {}                   # a piece -> its places in the take before, in order
	for j in had.size():
		where.get_or_add(had[j], PackedInt32Array())
		where[had[j]] = (where[had[j]] as PackedInt32Array) + PackedInt32Array([j])
	var known := PackedStringArray()
	var ends := PackedInt32Array()
	var helds: Array = []
	var meters: Array = []
	var meets := int(MEETS * sr)
	var step := maxi(sr / VoiceFX.METER_RATE, 1)
	box["whole"] = float(pcm.size()) / sr
	var at_had := 0                   # the piece of the take before that comes next, while it is gone by; -1 while placing
	var seen := 0                     # ...and the first of it not gone by yet
	var again := 0
	var dialed: Array = []            # what the chain is dialed to
	var now: Array = []
	if had.is_empty():
		at_had = -1
	for p: Array in pieces(join, pcm.size(), sr, cfg_of):
		var c: int = p[0]
		var d: int = p[1]
		var was_now := now
		now = p[2]
		out.leans = out.leans or float((now[0] as Dictionary)["lean"]) > 0.0 \
			or absf(float((now[0] as Dictionary).get("seat", 0.0))) > 0.5
		var side := join.side_between(c, d, pan_of)
		var spread := join.spread_between(c, d)
		out.leans = out.leans or not side.is_empty() or not spread.is_empty()
		var place := HeadMarks.lane(head_plan, c, d, sr)
		var ears := HeadMarks.mouths(head_plan, c, d, sr)
		var dry := pcm.slice(c, d)
		var key := digest([now, side, spread, place, ears, dry], known[-1] if clocked and not known.is_empty() else "")
		known.append(key)
		if at_had >= 0 and at_had < had.size() and had[at_had] == key:
			helds.append((was["helds"] as Array)[at_had])
			meters.append((was["meters"] as Array)[at_had])
			out.wet.append_array(had_wet.slice(had_ends[at_had - 1] if at_had > 0 else 0, had_ends[at_had]))
			at_had += 1
			seen = at_had
		else:
			if at_had >= 0:
				# the chain as it was when it came to where the two part
				if at_had > 0:
					fx.resume((was["helds"] as Array)[at_had] if at_had < had.size() else was["end"])
					dialed = was_now
				if again == 0:
					box["kept_from"] = float(c) / sr
				at_had = -1
			fx.meter = PackedByteArray()
			helds.append(fx.held())
			_dial(fx, dialed, now)
			dialed = now
			fx.side = side
			fx.spread = spread
			fx.place = place
			fx.ears_at = ears
			var placed := fx.process_stereo(dry)
			meters.append(fx.meter)
			again += d - c
			box["again"] = float(again) / sr
			if not clocked and d - c >= meets and where.has(key):
				var j := _next(where[key], seen)
				var before := had_wet.slice(had_ends[j] - (d - c), had_ends[j])
				if _met(placed, before, meets):
					for i in meets:
						var k := d - c - meets + i
						placed[k] = placed[k].lerp(before[k], float(i + 1) / meets)
					at_had = j + 1
					seen = at_had
			out.wet.append_array(placed)
		ends.append(out.wet.size())
		# (a tick of the meter straddles two pieces, whichever take each is of: as many as the take has come to)
		out.meter.append_array(meters[-1])
		var ticks := out.meter.size()
		out.meter.resize(out.wet.size() / step * 2)
		for i in range(ticks, out.meter.size()):
			out.meter[i] = out.meter[i - 2] if i >= 2 else 0
		box["placed"] = float(d) / sr
		if bool(stop.get("stop", false)):
			return out
	if again == 0:
		box["kept_from"] = box["whole"]
	var end: Dictionary = fx.held()
	if at_had >= 0:
		end = (was["helds"] as Array)[at_had] if at_had < had.size() else was["end"]
	out.placing = {"made": MADE, "sr": sr, "clocked": clocked, "start": start, "known": known, "ends": ends, "helds": helds,
		"meters": meters, "wet": out.wet, "end": end}
	return out


## Whether voice settings [param cfg] put something in the room that goes by its own clock, whatever is said: a bed, a lean.
static func on_clock(cfg: Dictionary) -> bool:
	return Delivery.pad_level_of(cfg) > 0.0 or float(cfg.get("lean", 0.0)) > 0.0


## The pieces take [param join], [param whole] frames long, is placed in, in order: `[from, to, [the voice's settings, what it is
## heard through, how near the reader is and how hushed]]` each.
static func pieces(join: ReadingJoin, whole: int, sr: int, cfg_of: Callable) -> Array[Array]:
	var cuts := {0: true, whole: true}
	for m in join.marks:
		cuts[clampi(m.at, 0, whole)] = true
	for k: Variant in join.chunk_at:
		cuts[clampi(int(join.chunk_at[k]), 0, whole)] = true
	var at: Array = cuts.keys()
	at.sort()
	var out: Array[Array] = []
	var block := maxi(int(BLOCK * sr), 1)
	var now := [cfg_of.call(join.marks[0].speaker), join.marks[0].heard, Vector2.ZERO]
	var next := 0
	for i in at.size() - 1:
		while next < join.marks.size() and join.marks[next].at <= int(at[i]):
			var m := join.marks[next]
			now = now.duplicate()
			if m.dials:
				now[0] = cfg_of.call(m.speaker)
				now[1] = m.heard
			if m.moves:
				now[2] = Vector2(m.near_c, m.hush)
			next += 1
		for c in range(int(at[i]), int(at[i + 1]), block):
			out.append([c, mini(c + block, int(at[i + 1])), now])
	return out


# Chain `fx`, dialed to `was` (nothing: as it was set up), dialed to `now`.
static func _dial(fx: VoiceFX, was: Array, now: Array) -> void:
	if was.is_empty() or was[0] != now[0] or was[1] != now[1]:
		fx.heard = now[1]
		Delivery.apply_fx(fx, now[0])
	if now[2] != (was[2] if not was.is_empty() else Vector2.ZERO):
		fx.near_to((now[2] as Vector2).x, (now[2] as Vector2).y)


# The first of places `at` not before `from`; the first of them all where none is.
static func _next(at: PackedInt32Array, from: int) -> int:
	for j in at:
		if j >= from:
			return j
	return at[0]


# Whether placings `a` and `b` of one piece sound the same over their last `n` frames.
static func _met(a: PackedVector2Array, b: PackedVector2Array, n: int) -> bool:
	if a.size() != b.size() or a.size() < n:
		return false
	for i in range(a.size() - n, a.size()):
		if absf(a[i].x - b[i].x) > SETTLED or absf(a[i].y - b[i].y) > SETTLED:
			return false
	return true


## [param parts] digested after [param trail] (what came before them), as hex.
static func digest(parts: Array, trail: String) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	if not trail.is_empty():
		ctx.update(trail.to_utf8_buffer())
	ctx.update(var_to_bytes(parts))
	return ctx.finish().hex_encode()


## The placing kept of the take known as [param name], {} for none.
static func last(name: String) -> Dictionary:
	var path := _file(name)
	if name.is_empty() or not FileAccess.file_exists(path):
		return {}
	var got: Variant = bytes_to_var(FileAccess.get_file_as_bytes(path))
	return got if got is Dictionary and int((got as Dictionary).get("made", 0)) == MADE else {}


## [param what] kept as the placing of the take known as [param name], over the one before; the oldest of the others goes past
## [constant MOST].
static func keep(name: String, what: Dictionary) -> void:
	if name.is_empty() or what.is_empty() or not FinishedLine.may_keep():
		return
	Files.write_bytes(_file(name), var_to_bytes(what))
	var all: Array = []
	for f in DirAccess.get_files_at(root):
		all.append([FileAccess.get_modified_time(root.path_join(f)), f])
	all.sort()
	for i in all.size() - MOST:
		Files.remove(root.path_join(String(all[i][1])))


static func _file(name: String) -> String:
	return root.path_join(name.sha256_text().left(24) + ".placed")
