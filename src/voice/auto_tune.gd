class_name AutoTune
extends RefCounted

## AutoTune - words sung by whoever says them: a take's own pitch taken onto exact notes, its throat left as it is.
##
## STEP DOWN (`[harmonize]{step down}`) is auto-tune: the word goes down its notes, one to a syllable, each held long enough to be
## heard as a note and changed at once, and the sentence is said on the last of them to its end. The next sentence is the voice's
## own again. TALKBOX (`[brighter]{talkbox}`) is a synthesizer played through the mouth: the shape the voice gives each sound, put
## on the machine's note.
##
## The notes are an act's row of data/delivery/acts.json (`notes`, semitones over where they end), and they end on the note
## nearest the voice, never under [constant LEAST]: below that a voice is a growl and no note. It works on a finished take, a
## reader's or an actor's own recording alike. Words it draws out are later in the take, and [method onto] tells their spans so.
## Pure: called on a worker.
##
## Test: tests/voice/auto_tune_unit.gd.

## The lowest note a voice is put on: G2 (a MIDI note).
const LEAST := 43
## The least a syllable on a note of its own lasts (s), the last one, and the most any is drawn out by.
const BEAT := 0.36
const LAST := 0.5
const DRAWN := 3.5
## How loud the words held after it are beside the one that was sung, and the most one is raised to be.
const EVEN := 0.8
const RAISED := 2.2
## Pitch is looked for between these (Hz), in frames this long and this far apart (s), over a take thinned to about RATE.
const SEEN := Vector2(42.0, 360.0)
const FRAME := 0.05
const STEP := 0.01
const THIN := 5500.0
## How alike a frame is to itself a period on, to be a voiced one.
const VOICED := 0.45
## A loud frame no pitch is found in is a creak where it moves slower than this on the whole, and a hiss over it (Hz).
const HISS := 1700.0
## Breath and hiss are taken in pieces this far apart (s).
const BREATH := 0.008
## The talkbox: how many poles a mouth has, how much of the voice is left under the machine, and how long it slides between notes
## (s).
const POLES := 24
const OWN := 0.12
const SLIDE := 0.07
const LIFT := 0.96
const VOWELS := "aeiouyæɑɐɒɔəɚɛɜɝɞɪɨɯɵøœʊʉʌʏᵻ"


## A take's pitch over time: each frame's (Hz, 0 for none), [constant STEP] apart.
class Pitch:
	var hz := PackedFloat32Array()

	func at(t: float) -> float:
		return hz[clampi(roundi(t / STEP), 0, hz.size() - 1)] if not hz.is_empty() else 0.0

	func middle(from: float, to: float) -> float:
		var some := PackedFloat32Array()
		for i in range(maxi(0, int(from / STEP)), mini(hz.size(), int(to / STEP) + 1)):
			if hz[i] > 0.0:
				some.append(hz[i])
		some.sort()
		return some[some.size() / 2] if not some.is_empty() else 0.0


## Take [param got] (`[middle, spread, ...]`, [method Splice.decode_take]) of chunk [param ch] at [param rate] put on the notes
## its words' acts say, in place; [param spans] and [param phones], when its words and its sounds are said in it, moved with it.
static func onto(got: Array, rate: int, ch: Dictionary, spans: Array, phones: Array) -> void:
	if rate <= 0 or (got[0] as PackedFloat32Array).is_empty():
		return
	var tokens: Array = ch.get("tokens", [])
	var k := 0
	while k < tokens.size():
		var act := act_of(tokens[k])
		var last := k
		while bool(act.get("every", false)) and last + 1 < tokens.size() and act_of(tokens[last + 1]) == act:
			last += 1
		if bool(act.get("machine", false)):
			_talk(got, rate, act["notes"], _word(k, spans), _word(last, spans))
		elif not act.is_empty():
			_step(got, rate, act["notes"], k, spans, phones)
		k = last + 1


## Whether any word of chunk [param ch] is put on notes.
static func sings(ch: Dictionary) -> bool:
	return (ch.get("tokens", []) as Array).any(func(t: Dictionary) -> bool: return not act_of(t).is_empty())


## The row of the act that puts token [param t] on notes, {} for none.
static func act_of(t: Dictionary) -> Dictionary:
	for a: Array in t.get("acts", []):
		var row: Dictionary = DeliveryBank.ACTS.get(String(a[0]), {})
		if row.has("notes"):
			return row
	return {}


static func _word(k: int, spans: Array) -> Vector2:
	for s: Dictionary in spans:
		if int(s.get("index", -1)) == k:
			return Vector2(float(s["t0"]), float(s["t1"]))
	return Vector2(-1.0, -1.0)


## The note a voice speaking at [param hz] ends on.
static func lands(hz: float) -> int:
	return maxi(LEAST, roundi(69.0 + 12.0 * log(maxf(hz, 1.0) / 440.0) / log(2.0)))


static func _hz(note: float) -> float:
	return 440.0 * pow(2.0, (note - 69.0) / 12.0)


# --- the steps ----------------------------------------------------------------------------------------------------------


static func _step(got: Array, rate: int, notes: Array, k: int, spans: Array, phones: Array) -> void:
	var word := _word(k, spans)
	if word.x < 0.0:
		return
	var x: PackedFloat32Array = got[0]
	var long := float(x.size()) / rate
	var track := tracked(x, rate)
	var home := lands(track.middle(word.x, word.y))
	# where each note begins as it was said, and as it is sung
	var said := PackedFloat32Array([0.0])
	var sung := PackedFloat32Array([0.0])
	var begins := _syllables(k, notes.size(), word, phones)
	var steps := PackedVector2Array()
	for i in begins.size():
		var ends := begins[i + 1] if i + 1 < begins.size() else word.y
		var was := maxf(ends - begins[i], 0.01)
		var least := LAST if i + 1 == begins.size() else BEAT
		var at := sung[sung.size() - 1] + begins[i] - said[said.size() - 1]
		steps.append(Vector2(at, _hz(home + float(notes[clampi(i - begins.size() + notes.size(), 0, notes.size() - 1)]))))
		said.append(begins[i])
		sung.append(at)
		said.append(ends)
		sung.append(at + clampf(least, was, was * DRAWN))
	said.append(long)
	sung.append(sung[sung.size() - 1] + long - said[said.size() - 2])
	var pulses := _pulses(x, rate, track)
	var grains := _grains(rate, track, pulses, said, sung, steps)
	var n := int(sung[sung.size() - 1] * rate)
	var from := int(steps[0].x * rate)
	var made := _laid(x, grains, n, from)
	# (as loud as it was said: more pulses a second are louder)
	var by := PackedFloat32Array()
	by.resize(n)
	by.fill(_loud(x, from, x.size()) / maxf(_loud(made, from, n), 1e-6))
	_even(by, made, rate, k, spans, said, sung)
	for i in range(from, n):
		made[i] *= by[i]
	got[0] = made
	if not (got[1] as PackedFloat32Array).is_empty():
		var side := _laid(got[1], grains, n, from)
		for i in range(from, n):
			side[i] *= by[i]
		got[1] = side
	for list: Array in [spans, phones]:
		for i in list.size():
			var moved: Dictionary = (list[i] as Dictionary).duplicate()
			for key: String in ["t0", "t1", "rest"]:
				if moved.has(key):
					moved[key] = _through(float(moved[key]), said, sung)
			list[i] = moved


# How loud take `made` is played at each sample (`by`), its words after `k` brought up toward the one that was sung: a note held
# to the end of a sentence is held, where a sentence said would trail away.
static func _even(by: PackedFloat32Array, made: PackedFloat32Array, rate: int, k: int, spans: Array, said: PackedFloat32Array,
		sung: PackedFloat32Array) -> void:
	var word := _word(k, spans)
	var full := _loud(made, int(_through(word.x, said, sung) * rate), int(_through(word.y, said, sung) * rate))
	var up := 1.0
	var at := int(_through(word.y, said, sung) * rate)
	for s: Dictionary in spans:
		if int(s.get("index", -1)) <= k:
			continue
		var from := int(_through(float(s["t0"]), said, sung) * rate)
		var to := int(_through(float(s["t1"]), said, sung) * rate)
		var next := clampf(EVEN * full / maxf(_loud(made, from, to), 1e-6), 1.0, RAISED)
		for i in range(at, mini(to, by.size())):
			by[i] *= lerpf(up, next, clampf(float(i - at) / maxi(1, mini(to, from + int(0.05 * rate)) - at), 0.0, 1.0))
		up = next
		at = maxi(at, to)
	for i in range(at, by.size()):
		by[i] *= up


# Second `t` of the take read through the knots `a`, as `b` has them.
static func _through(t: float, a: PackedFloat32Array, b: PackedFloat32Array) -> float:
	for i in range(1, a.size()):
		if t <= a[i] and a[i] > a[i - 1]:
			return lerpf(b[i - 1], b[i], clampf((t - a[i - 1]) / (a[i] - a[i - 1]), 0.0, 1.0))
	return b[b.size() - 1] + t - a[a.size() - 1]


# When each syllable of token `k` begins, each from the consonant before its vowel; one of fewer than `least`, or whose sounds are
# not known, cut evenly.
static func _syllables(k: int, least: int, word: Vector2, phones: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var in_vowel := false
	var before := word.x
	for p: Dictionary in phones:
		if int(p.get("w", -1)) != k:
			continue
		var bare := String(p.get("p", "")).lstrip("ˈˌ")
		var vowel := not bare.is_empty() and (VOWELS.contains(bare[0]) or bare.rstrip("012") in DeliveryBank.VOWELS)
		if vowel and not in_vowel:
			out.append(word.x if out.is_empty() else before)
		before = float(p["t0"]) if not vowel else float(p["t1"])
		in_vowel = vowel
	if out.size() < least:
		out.clear()
		for i in least:
			out.append(lerpf(word.x, word.y, float(i) / float(least)))
	return out


## The pitch of take [param x] at [param rate].
static func tracked(x: PackedFloat32Array, rate: int) -> Pitch:
	var out := Pitch.new()
	var thin := maxi(1, int(rate / THIN))
	var slow := float(rate) / thin
	var y := PackedFloat32Array()
	for i in x.size() / thin:
		var s := 0.0
		for j in thin:
			s += x[i * thin + j]
		y.append(s / thin)
	var size := int(FRAME * slow)
	var lo := int(slow / SEEN.y)
	var hi := int(slow / SEEN.x)
	var loudest := 0.0
	var level := PackedFloat32Array()
	for f in int(y.size() / (STEP * slow)) + 1:
		var a := clampi(int((f * STEP - FRAME * 0.5) * slow), 0, maxi(0, y.size() - size - hi - 1))
		level.append(_loud(y, a, a + size))
		loudest = maxf(loudest, level[f])
	for f in level.size():
		var a := int((f * STEP - FRAME * 0.5) * slow)
		if level[f] < loudest * 0.06 or a < 0 or a + size + hi + 1 >= y.size():
			out.hz.append(0.0)
			continue
		var like := PackedFloat32Array()
		var most := 0.0
		for lag in range(lo, hi + 1):
			var both := 0.0
			var one := 1e-9
			var two := 1e-9
			for i in range(a, a + size, 2):
				both += y[i] * y[i + lag]
				one += y[i] * y[i]
				two += y[i + lag] * y[i + lag]
			like.append(both / sqrt(one * two))
			most = maxf(most, like[like.size() - 1])
		var hz := 0.0
		if most > VOICED:
			# (the first as good as the best: a period, and not two)
			for i in range(1, like.size() - 1):
				if like[i] > most * 0.88 and like[i] >= like[i - 1] and like[i] >= like[i + 1]:
					var bend := like[i - 1] - 2.0 * like[i] + like[i + 1]
					hz = slow / (lo + i + (0.5 * (like[i - 1] - like[i + 1]) / bend if bend < -1e-6 else 0.0))
					break
		out.hz.append(hz)
	_mended(out.hz)
	_creaks(x, rate, out, loudest)
	return out


# A frame or a few with no pitch between two that have one are the voice still, creaking.
static func _mended(hz: PackedFloat32Array) -> void:
	var last := -1
	for i in hz.size():
		if hz[i] <= 0.0:
			continue
		if last >= 0 and i - last > 1 and i - last <= 7:
			for j in range(last + 1, i):
				hz[j] = lerpf(hz[last], hz[i], float(j - last) / float(i - last))
		last = i


# A creak is the voice too, its pulses far apart and no two alike: told by how loud and how dark it is, and given the voice's
# pitch.
static func _creaks(x: PackedFloat32Array, rate: int, pitch: Pitch, loudest: float) -> void:
	var usual := pitch.middle(0.0, float(x.size()) / rate)
	var dark := pow(2.0 * sin(PI * HISS / rate), 2.0)
	var half := int(STEP * rate)
	for f in pitch.hz.size():
		if pitch.hz[f] > 0.0:
			continue
		var moves := 0.0
		var loud := 0.0
		for i in range(maxi(1, f * half - half), mini(x.size(), f * half + half)):
			moves += (x[i] - x[i - 1]) * (x[i] - x[i - 1])
			loud += x[i] * x[i]
		if sqrt(loud / (2.0 * half)) > loudest * 0.12 and moves < loud * dark:
			pitch.hz[f] = usual


# Where each pulse of the voice in take `x` is, in samples.
static func _pulses(x: PackedFloat32Array, rate: int, track: Pitch) -> PackedInt32Array:
	var out := PackedInt32Array()
	var soft := PackedFloat32Array()
	soft.resize(x.size())
	var keep := exp(-1.0 / (0.0008 * rate))
	var e := 0.0
	for i in x.size():
		e = e * keep + absf(x[i]) * (1.0 - keep)
		soft[i] = e
	var i := 0
	while i < x.size():
		var hz := track.at(float(i) / rate)
		if hz <= 0.0:
			i += int(STEP * rate)
			continue
		var period := rate / hz
		var follows := not out.is_empty() and i - out[out.size() - 1] < period * 1.6
		var from := out[out.size() - 1] + int(period * 0.75) if follows else i
		var to := mini(out[out.size() - 1] + int(period * 1.25) if follows else i + int(period), x.size())
		var best := from
		for j in range(from, to):
			if soft[j] > soft[best]:
				best = j
		if best >= x.size():
			break
		out.append(best)
		i = best + int(period * 0.5)
	return out


# The pieces the sung take is laid from, each (where it stands in it, where it is from, its half): a pulse of the voice for each
# of the note's, breath as it was.
static func _grains(rate: int, track: Pitch, pulses: PackedInt32Array, said: PackedFloat32Array, sung: PackedFloat32Array,
		steps: PackedVector2Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	var u := steps[0].x
	var ends := sung[sung.size() - 1]
	var step := 0
	while u < ends:
		while step + 1 < steps.size() and steps[step + 1].x <= u:
			step += 1
		var s := _through(u, sung, said)
		var hz := track.at(s)
		var near := -1
		if hz > 0.0 and not pulses.is_empty():
			var i := pulses.bsearch(int(s * rate))
			near = pulses[mini(i, pulses.size() - 1)]
			if i > 0 and absi(pulses[i - 1] - int(s * rate)) < absi(near - int(s * rate)):
				near = pulses[i - 1]
			if absf(near - s * rate) > rate / hz:
				near = -1
		if near >= 0:
			out.append(Vector3(u * rate, near, rate / steps[step].y))
			u += 1.0 / steps[step].y
		else:
			# (drawn out, a breath said again from a place of its own each time, or it rings)
			var off := (fposmod(sin(out.size() * 12.9898) * 43758.5453, 1.0) - 0.5) * 0.006 if not is_equal_approx(s, u) else 0.0
			out.append(Vector3(u * rate, maxf(s + off, 0.0) * rate, BREATH * rate))
			u += BREATH
	return out


# Take `x` laid from its pieces, `n` samples of it: as it is up to sample `from`.
static func _laid(x: PackedFloat32Array, grains: PackedVector3Array, n: int, from: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(n)
	var over := PackedFloat32Array()
	over.resize(n)
	for g in grains:
		var half := g.z
		var at := ceili(g.x - half)
		var shift := g.y - g.x
		for i in range(maxi(at, 0), mini(int(g.x + half) + 1, n)):
			var w := 0.5 + 0.5 * cos(PI * clampf((i - g.x) / half, -1.0, 1.0))
			var s := i + shift
			var k := int(s)
			over[i] += w
			if s >= 0.0 and k + 1 < x.size():
				out[i] += lerpf(x[k], x[k + 1], s - k) * w
	for i in n:
		out[i] /= maxf(over[i], 0.35)
	var join := 220
	for i in mini(from + join, mini(n, x.size())):
		out[i] = lerpf(x[i], out[i], clampf(float(i - from) / join, 0.0, 1.0))
	return out


static func _loud(x: PackedFloat32Array, from: int, to: int) -> float:
	var sum := 0.0
	for i in range(maxi(from, 0), mini(to, x.size())):
		sum += x[i] * x[i]
	return sqrt(sum / maxi(to - from, 1))


# --- the talkbox -------------------------------------------------------------------------------------------------------


# The stretch from word `first` to word `last` said by the machine: each frame's mouth, as a filter, over its note.
static func _talk(got: Array, rate: int, notes: Array, first: Vector2, last: Vector2) -> void:
	if first.x < 0.0 or last.y <= first.x:
		return
	var x: PackedFloat32Array = got[0]
	var track := tracked(x, rate)
	var home := lands(track.middle(first.x, last.y))
	var from := maxi(int((first.x - 0.02) * rate), 1)
	var to := mini(int((last.y + 0.06) * rate), x.size())
	var hop := int(STEP * rate)
	var made := PackedFloat32Array()
	made.resize(to - from)
	var was := PackedFloat32Array()
	was.resize(POLES)
	var past := 0
	var low := 0.0
	var phase := 0.0
	var other := 0.0
	var hz := 0.0
	var voiced := 0.0
	for f in range(from, to, hop):
		var mouth := _mouth(x, f + hop / 2, rate)
		var size := mouth[POLES]
		var part := float(f - from) / float(to - from)
		var note := _hz(home + float(notes[mini(int(part * notes.size()), notes.size() - 1)]))
		hz = note if hz <= 0.0 else hz
		var slide := pow(note / hz, 1.0 / (SLIDE * rate))
		var now := 1.0 if track.at(float(f) / rate) > 0.0 else 0.0
		for i in range(f, mini(f + hop, to)):
			hz = minf(hz * slide, note) if slide > 1.0 else maxf(hz * slide, note)
			voiced += (now - voiced) * 0.01
			# a pulse a period, and a softer one an octave up a hair out of tune: the machine
			phase += hz / rate
			other += hz * 2.005 / rate
			var buzz := 0.0
			if phase >= 1.0:
				phase -= 1.0
				buzz += sqrt(rate / hz)
			if other >= 1.0:
				other -= 1.0
				buzz += 0.45 * sqrt(rate / (hz * 2.0))
			# (breath and hiss are the mouth's own: what is left of the voice with its shape taken off)
			var rest := x[i] - LIFT * x[i - 1]
			for p in POLES:
				var j := i - 1 - p
				if j > 0:
					rest -= mouth[p] * (x[j] - LIFT * x[j - 1])
			var s := buzz * size * voiced + rest * (1.0 - voiced)
			for p in POLES:
				s += mouth[p] * was[(past - 1 - p + 2 * POLES) % POLES]
			was[past] = s
			past = (past + 1) % POLES
			low = s + LIFT * low
			made[i - from] = low
	var by := _loud(x, from, to) / maxf(_loud(made, 0, made.size()), 1e-6)
	var edge := 0.02 * rate
	for i in made.size():
		var w := clampf(minf(i, made.size() - i) / edge, 0.0, 1.0)
		x[from + i] = lerpf(x[from + i], x[from + i] * OWN + made[i] * by * (1.0 - OWN * 0.4), w)
	got[0] = x


# The mouth round sample `at`: its poles, and how strongly it is driven.
static func _mouth(x: PackedFloat32Array, at: int, rate: int) -> PackedFloat32Array:
	var n := int(0.036 * rate)
	var y := PackedFloat32Array()
	y.resize(n)
	for i in n:
		var j := at - n / 2 + i
		if j > 0 and j < x.size():
			y[i] = (x[j] - LIFT * x[j - 1]) * (0.5 - 0.5 * cos(TAU * i / n))
	var r := PackedFloat32Array()
	for lag in POLES + 1:
		var s := 0.0
		for i in range(lag, n):
			s += y[i] * y[i - lag]
		r.append(s)
	var out := PackedFloat32Array()
	out.resize(POLES + 1)
	var left := r[0] * 1.0005 + 1e-9
	for i in POLES:
		var k := r[i + 1]
		for j in i:
			k -= out[j] * r[i - j]
		k /= left
		var old := out.slice(0, i)
		for j in i:
			out[j] = old[j] - k * old[i - 1 - j]
		out[i] = k
		left *= 1.0 - k * k
	out[POLES] = sqrt(maxf(left, 0.0) / (n * 0.375))
	return out
