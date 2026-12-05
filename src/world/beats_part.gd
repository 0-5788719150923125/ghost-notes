extends FormatPart
class_name BeatsPart

## BeatsPart - a work's acts placed in beats under the words a voice reads (next/formats_as_data.md, "The spine"): each reading
## action that opens a beat (the work's [method Work.beat_of], a member's answer: a table's deck moves the intro, a card's work
## its card's, the spread the close) runs from when its own move is done to the last word of the passage after it, and the work's
## acts of that beat run in it in order - from where the last ended or at the word each is cued at, never before that word is
## heard, waiting for its hand and its tool, an act `under` given the time the beat leaves it, the fixed ones quickened to fit.
## What the plan in force has begun stays begun ([member Work.begun]). The runs go to the work ([method Work.place_runs]); the
## format's `work` part asks it to place its written acts once the placing part has placed the reading's actions (a table's
## `gaps`).
##
## Test: tests/world/table_work_check.gd (the beats under the words), tests/world/table_place_check.gd.

## The voice's pace against the plan's estimate is measured once it has said this much of the estimate (seconds)
## ([method guessed]); before that, the estimate's own.
const GUESS_FROM := 10.0


## When each of [param work]'s acts runs, from the reading's placed schedule [param sched] (`[{a, t0, s}]`, [method
## ReadingFollower.place]), its walk [param parse] ([method CardReading.parse]) and when each spoken word
## was said ([param said0], [param said1] - [constant ReadingFollower.NO_TIME] where not yet; [param est],
## each word's estimated time from the top, gives the pace of what is not yet heard). [param now]: what
## has begun by then never moves.
##
## Nothing begins on a guess: an act cued at a word not yet heard waits for it, and so does every act
## that follows it in its beat. The words of a live reading arrive a sentence at a time, and a guess at
## the rest from the plan's estimate would put every act cued in the beat before the beat began. What is
## still guessed - where a beat ends, for quickening its acts and for one "under" - is guessed from the
## last word heard, at the pace the voice has kept ([method guessed]). What the plan in force has begun
## is begun, whatever the words say after; an act placed only once its moment has passed begins now,
## never part way through; and acts keep their declared order even on different parts - a word cue is the
## earliest start, never permission to bypass an earlier act (opening a jar must finish before taking a
## pinch from it).
func place(work: Work, sched: Array, parse: Dictionary, said0: PackedFloat32Array, said1: PackedFloat32Array,
		est: PackedFloat32Array, now: float) -> void:
	work.before_scheduling(sched)
	var acts := work.acts
	if acts.is_empty():
		return
	# What is playing is begun: the plan in force had it under way, and seen
	for r: Variant in work.runs:
		var nm := String((acts[int((r as Dictionary)["i"])] as Dictionary)["name"])
		if float(r["t0"]) <= now and not work.begun.has(nm):
			work.begun[nm] = [float(r["t0"]), float(r["t1"])]
	var actions: Array = parse.get("actions", [])
	var n_spoken := (parse.get("spoken", PackedStringArray()) as PackedStringArray).size()
	var guess := guessed(said0, said1, est, n_spoken)
	var w0 := func(si: int) -> float:
		if si < 0 or si >= n_spoken:
			return INF
		if si < said0.size() and said0[si] != ReadingFollower.NO_TIME:
			return said0[si]
		return INF
	var w1 := func(si: int) -> float:
		if si < 0 or si >= n_spoken:
			return INF
		if si < said1.size() and said1[si] != ReadingFollower.NO_TIME:
			return said1[si]
		return guess.call(si)
	# Each beat's span: from its mark's move to the last word of the passage after it
	var placed := {}
	for e: Variant in sched:
		placed[(e as Dictionary)["a"]] = e
	var spans := {}
	for i in actions.size():
		var a: Dictionary = actions[i]
		var beat := work.beat_of(a)
		if beat.is_empty():
			continue
		var si0 := int(a["after"])
		var si1 := int((actions[i + 1] as Dictionary)["after"]) if i + 1 < actions.size() else n_spoken
		# It begins when its mark's move is done - its action's move done - or,
		# before the mark is placed, never
		var e: Dictionary = placed.get(a, {})
		var b0 := INF
		if not e.is_empty():
			b0 = float(e["t0"]) + float(a["dur"]) * float(e["s"])
		var b1 := float(w1.call(si1 - 1)) if si1 > si0 else b0 + 2.0
		# ...and its last silence is its own ([CardReading], a quiet its words end on): the work goes on through it
		b1 += float(a.get("tail", 0.0))
		spans[beat] = Vector2(b0, maxf(b1, b0 + 1.0))
	# Each cue as the act it starts ([method resolve_cues]): an act's own name, or a painted layer's
	var cues := Work.resolve_cues(parse.get("cues", []), acts)
	var cued := {}
	for c: Variant in cues:
		var cd: Dictionary = c
		# ...a cue in a silence is timed from the word the silence follows: the next word is not said until the silence is over,
		# and what was cued to begin in it would wait out the whole of it
		if cd.has("quiet"):
			var heard_to := int(cd["si"]) - 1
			if heard_to < 0:
				# ...and before any word at all, from when its beat begins
				cued[String(cd["name"])] = -INF
			else:
				var ended := said1[heard_to] if heard_to < said1.size() and said1[heard_to] != ReadingFollower.NO_TIME else INF
				cued[String(cd["name"])] = ended + float(cd["quiet"]) if ended != INF else INF
		else:
			cued[String(cd["name"])] = float(w0.call(int(cd["si"])))
	# ...and a cue at the word a silence comes before may begin as the silence does, the hand free by
	# then: a silence is written for the work to be watched, and a paint act's end is kept from the guess
	# made as it began, so the act cued after it would otherwise wait out the whole silence. Where the
	# guess held, the act before ends at that word and nothing moves.
	# (...and the word each act is cued at, for the act before it to be sized by while that word is still to come)
	var cue_si := {}
	var cue_into := {}     # ...a cue in a silence: how far into it, after the word the silence follows
	for c: Variant in cues:
		cue_si[String((c as Dictionary)["name"])] = int((c as Dictionary)["si"])
		if (c as Dictionary).has("quiet"):
			cue_into[String((c as Dictionary)["name"])] = float((c as Dictionary)["quiet"])
	var early := {}
	var before_quiet := {}
	for q: Variant in parse.get("quiets", []):
		before_quiet[int((q as Dictionary)["si"])] = true
	for c: Variant in cues:
		var cd: Dictionary = c
		var si := int(cd["si"])
		# (...a cue inside the silence too - one at its end, the next passage's first act, is one)
		if (cd.has("quiet") or before_quiet.has(si)) and si > 0 and si - 1 < said1.size() and said1[si - 1] \
			!= ReadingFollower.NO_TIME:
			early[String(cd["name"])] = said1[si - 1]
	var out: Array = []
	var busy := {}            # channel -> when the last act placed on it ends
	for beat: Variant in spans:
		var span: Vector2 = spans[beat]
		var mine: Array = []
		for i in acts.size():
			if String((acts[i] as Dictionary)["beat"]) == String(beat):
				mine.append(i)
		if mine.is_empty() or span.x == INF:
			continue
		# what the fixed ones take, quickened to fit the beat when they would run past its last word
		var fixed := 0.0
		var unders := 0
		for i: Variant in mine:
			if bool((acts[i] as Dictionary)["under"]):
				unders += 1
			else:
				fixed += float((acts[i] as Dictionary)["length"])
		var room := span.y - span.x
		var quick := 1.0 if fixed <= 0.0 or fixed + 1.5 * float(unders) <= room \
			else maxf(0.5, (room - 1.5 * float(unders)) / fixed)
		var t := span.x
		for j in mine.size():
			var i: int = mine[j]
			var a: Dictionary = acts[i]
			var nm := String(a["name"])
			# from where the last ended, or at its word - and not before that word is heard
			var t0 := t
			if cued.has(nm):
				var at := float(cued[nm])
				if early.has(nm):
					at = minf(at, maxf(float(early[nm]), t0))
				t0 = maxf(t0, maxf(at, span.x))
			var parts := Work._channels_of(a)
			# ...a hand that works alone does one thing at a time: such an act waits for the last to be done with its tool,
			# whichever it was ([method _hand_alone])
			if work._hand_alone(a):
				parts = parts.duplicate()
				parts.append(Work.HAND_ALONE)
			for ch in parts:
				t0 = maxf(t0, float(busy.get(ch, -INF)))
			if work.begun.has(nm):
				t0 = float((work.begun[nm] as Array)[0])
			elif t0 < now and work.last_now > -INF and t0 >= work.last_now:
				# due since the last plan was made, and placed only now: it begins now (a first plan, or one made again
				# for a set built again mid-show, has a past that is past)
				t0 = now
			if t0 == INF:
				t = INF
				continue
			var t1 := t0 + maxf(float(a["length"]) * quick, float(a.get("_min_length", 0.0)))
			if bool(a["under"]):
				# the time the beat leaves it: up to the next act the reader cued, or the beat's end less what
				# the acts after it take
				var until := span.y
				var after := 0.0
				# what builds, and what builds after it before anything cued: each its share
				var shared := float(a.get("_natural", 0.0))
				var fixed_all := float(a.get("_fixed", 0.0))
				for k in range(j + 1, mine.size()):
					var b: Dictionary = acts[mine[k]]
					if cued.has(String(b["name"])) and float(cued[String(b["name"])]) < INF:
						until = minf(until, float(cued[String(b["name"])]))
						break
					# ...or as far as its word is guessed to come, where it is not heard yet: an act cued at a later
					# word cannot begin before that word, so the acts after it take no share of this one's time -
					# shared with them, a painting act would be sized to a fraction of its passage and put down long
					# before the next word. The guess only ends this act; nothing is begun by it.
					if cue_si.has(String(b["name"])) and int(cue_si[String(b["name"])]) > 0:
						until = minf(until, float(guess.call(int(cue_si[String(b["name"])]) - 1))
							+ float(cue_into.get(String(b["name"]), 0.0)))
						break
					shared += float(b.get("_natural", 0.0))
					fixed_all += float(b.get("_fixed", 0.0))
					after += maxf(1.5, float(b.get("_min_length", 0.0))) if bool(b["under"]) \
						else maxf(float(b["length"]) * quick, float(b.get("_min_length", 0.0)))
					# ...its rest too, where the one before laid down what it takes up
					for ch: Variant in work._laid_by(mine[k - 1]):
						if Work._channels_of(b).has(ch):
							after += work._laid_rest()
							break
				t1 = maxf(t0 + 1.0, until - after)
				if a.has("_natural") and shared > 0.0 and until < INF:
					t1 = t0 + (until - t0) * float(a["_natural"]) / shared
					# ...and the time to spare given to the work, never to its trips: what an act's trips and moves
					# take (`_fixed`, [method WorkPaint.plan_of]) is never slowed, so a share of the spare by the
					# whole length would give an act of few strokes and many trips more than its strokes could be
					# slowed to fill. Each act's work slowed alike.
					var work_all := shared - fixed_all
					if work_all > 0.0 and until - t0 > shared:
						var own := float(a.get("_fixed", 0.0))
						t1 = t0 + own + (until - t0 - fixed_all) * (float(a["_natural"]) - own) / work_all
				t1 = maxf(t1, t0 + float(a.get("_min_length", 0.0)))
				if t1 == INF:
					t1 = t0 + Work.UNDER_GUESS
			# ...and once begun, how long it runs: an act of fixed length, and an act that paints - a paint
			# act's every stroke is laid out over its whole length, so each sentence's new guess at the word
			# that ends it would move every stroke from its first, and the solver would go back to the act's
			# start every sentence while the show waited for it
			if work.begun.has(nm) and (not bool(a["under"]) or work._hand_alone(a)):
				t1 = float((work.begun[nm] as Array)[1])
			if t0 <= now:
				work.begun[nm] = [t0, t1]
			out.append({"i": i, "t0": t0, "t1": t1})
			for ch in parts:
				busy[ch] = maxf(float(busy.get(ch, -INF)), t1)
			# ...and what it laid down rests before that hand takes it up again
			for ch: Variant in work._laid_by(i):
				busy[ch] = maxf(float(busy.get(ch, -INF)), t1 + work._laid_rest())
			t = t1
	work.place_runs(out, now)


## When a word not yet heard will end, guessed (a Callable of its spoken index, seconds): from the last
## word heard, as far on as the plan's estimate ([param est]) puts it, at the pace the voice has kept
## against that estimate over what it has said - INF where nothing gives a guess. Never when an act
## begins: only where a beat ends.
static func guessed(said0: PackedFloat32Array, said1: PackedFloat32Array, est: PackedFloat32Array, n: int) -> Callable:
	var last := -1
	for si in range(mini(said1.size(), n) - 1, -1, -1):
		if said1[si] != ReadingFollower.NO_TIME:
			last = si
			break
	var first := -1
	for si in mini(said0.size(), n):
		# a mid-way start's words before it were said long ago (negative times): the pace is the voice's since
		if said0[si] != ReadingFollower.NO_TIME and said0[si] >= 0.0:
			first = si
			break
	var pace := 1.0
	if first >= 0 and last > first and last < est.size() and est[last] - est[first] > GUESS_FROM:
		pace = clampf((said1[last] - said0[first]) / (est[last] - est[first]), 0.5, 3.0)
	return func(si: int) -> float:
		if si < 0 or si >= est.size():
			return INF
		if last < 0 or last >= est.size():
			return est[si] + ReadingFollower.A_WORD
		return said1[last] + maxf(est[si] - est[last], 0.0) * pace
