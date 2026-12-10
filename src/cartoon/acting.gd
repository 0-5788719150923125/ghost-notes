extends RefCounted
class_name Acting

## Acting - how the cast acts a scene, written in beats on its words (next/animation_study.md): at words one of them says, who
## takes which drawing of its kit, which face, and where its eyes look. Written by the show's writer, who knows what each line is
## for (rules/table/acting.md), or by an author; anchored to words, never to seconds, so a voice made again keeps its acting.
## The code times each beat as the study measured ([constant LEAD]): the eyes first, then the pose, the face on the word.
## A pure function of the beats, the words heard and what each of the cast can be drawn in.
##
## A beat: `{who, says, at, after?, pose?, face?, look?, hold?, moment?}` - `who` acts; `at` a few words `says` says, quoted as
## said (any case, punctuation aside), found in the order the beats are written; `after` true lands it as those words end (a
## reaction to them), else as they begin; `pose` one of `who`'s kit's poses, `face` a [constant PoseBank.FACES] row, `look` a
## [constant PoseBank.LOOKS] row or [constant AHEAD] (at whoever it faces); `hold` how long it holds (s), else until `who`'s next
## beat that sets the same, at most [constant HOLD_MOST]; `moment` one line of what is happening, for the painter of a new drawing
## the beat asks for ([PoseMaker]). Once a beat ends, the motion made from the voices has it again.
##
## AN UNKNOWN NAME IS AN ERROR: a beat naming someone not in the cast, a pose not in their kit, a face or a look there is none of,
## or words its speaker never says there, is left out and said ([method resolved]'s `errors`).
##
## Test: tests/cartoon/acting_unit.gd.

## What a beat sets, each a property of the cast ([constant CartoonKeys.PROPERTIES]).
const SETS := ["pose", "face", "look"]
## How far ahead of its word each lands (s): the eyes lead the head, a cut to the next drawing comes a little ahead of its accent,
## a face changes on the word.
const LEAD := {"look": 0.2, "pose": 0.12, "face": 0.04}
## The longest a beat holds where nothing else ends it (s).
const HOLD_MOST := 6.0
## A look at whoever it faces, as its pose was painted.
const AHEAD := "ahead"


## The beats of [param track] (`{beats: [...]}` or the list itself) found on [param words] (`[{text, t0, t1, speaker}]`, the
## words heard) for a cast whose poses are [param kits] (`{name: [pose]}`, any case): `{beats: [{who, set, v, t0, t1}], errors}` -
## `who` a speaker key ([method Speech.key_of]), `set` one of [constant SETS], `v` its value, held from `t0` to `t1`.
static func resolved(track: Variant, words: Array, kits: Dictionary) -> Dictionary:
	var beats: Array = (track as Dictionary).get("beats", []) if track is Dictionary else track if track is Array else []
	var cast := {}
	for n: Variant in kits:
		cast[Speech.key_of(String(n))] = PackedStringArray(kits[n])
	var said: Array = []
	for w: Variant in words:
		if w is Dictionary:
			said.append({"who": Speech.key_of(String((w as Dictionary).get("speaker", ""))),
				"word": _plain(String((w as Dictionary).get("text", ""))), "t0": float((w as Dictionary).get("t0", 0.0)),
				"t1": float((w as Dictionary).get("t1", 0.0))})
	var out: Array = []
	var errors := PackedStringArray()
	var from := 0
	for i in beats.size():
		if not (beats[i] is Dictionary):
			errors.append("beat %d: not an object" % (i + 1))
			continue
		var b: Dictionary = beats[i]
		var who := Speech.key_of(String(b.get("who", "")))
		var why := _wrong(b, who, cast)
		if not why.is_empty():
			errors.append("beat %d: %s" % [i + 1, why])
			continue
		var found := _find(said, Speech.key_of(String(b.get("says", ""))), String(b.get("at", "")), from)
		if found.is_empty():
			errors.append("beat %d: %s never says \"%s\"" % [i + 1, String(b.get("says", "")), String(b.get("at", ""))])
			continue
		from = int(found[0])
		var t := float((said[int(found[1])] as Dictionary)["t1"]) if bool(b.get("after", false)) \
			else float((said[int(found[0])] as Dictionary)["t0"])
		var hold: Variant = b.get("hold")
		for prop: String in SETS:
			if not b.has(prop):
				continue
			var v := String(b[prop]).strip_edges().to_lower()
			if prop == "look" and v == AHEAD:
				v = ""
			var t0 := maxf(0.0, t - float(LEAD[prop]))
			var long := clampf(float(hold), 0.1, HOLD_MOST) if hold is float or hold is int else HOLD_MOST
			out.append({"who": who, "set": prop, "v": v, "t0": t0, "t1": t0 + long})
	return {"beats": out, "errors": errors}


## Channels [param made] (`{name.property: [{t, v, ease}]}`, [CartoonKeys]) with [param beats] ([method resolved]'s) laid over
## them: within each beat its value, the made keys there left out; where it ends, the made value again. A beat ends where its
## one's next beat that sets the same begins, if that is sooner.
static func over(made: Dictionary, beats: Array) -> Dictionary:
	var out := made.duplicate(true)
	var by := {}
	for d: Dictionary in beats:
		var ch := "%s.%s" % [String(d["who"]), String(d["set"])]
		if not by.has(ch):
			by[ch] = []
		(by[ch] as Array).append([float(d["t0"]), float(d["t1"]), String(d["v"])])
	for ch: String in by:
		var wins: Array = by[ch]
		wins.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
		for i in wins.size() - 1:
			(wins[i] as Array)[1] = minf(float((wins[i] as Array)[1]), float((wins[i + 1] as Array)[0]))
		var prop := ch.get_slice(".", ch.get_slice_count(".") - 1)
		var dflt: Variant = (CartoonKeys.PROPERTIES.get(prop, {}) as Dictionary).get("default", "")
		var base: Array = made.get(ch, [])
		var keys: Array = []
		for k: Variant in base:
			var at := float((k as Dictionary).get("t", 0.0))
			if not wins.any(func(w: Array) -> bool: return at >= float(w[0]) and at < float(w[1])):
				keys.append(k)
		for i in wins.size():
			var w: Array = wins[i]
			keys.append({"t": float(w[0]), "v": w[2]})
			if i == wins.size() - 1 or float(w[1]) < float((wins[i + 1] as Array)[0]):
				keys.append({"t": float(w[1]), "v": _at(base, float(w[1]), dflt)})
		keys.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["t"]) < float(b["t"]))
		# ...from the start what it was before its first beat, a channel holding its first key before it
		if float((keys[0] as Dictionary)["t"]) > 0.0:
			keys.push_front({"t": 0.0, "v": dflt})
		out[ch] = keys
	return out


## The words of script [param text] (Markdown with `<!-- speaker: Name -->` cues, [ScriptMarks]) as [method resolved] reads
## words heard, each a second apart: what a beat's words are found in before any voice is made.
static func script_words(text: String) -> Array:
	var cue := RegEx.create_from_string("^\\s*<!--\\s*speaker\\s*:\\s*(.+?)\\s*-->\\s*$")
	var mark := RegEx.create_from_string("<!--.*?-->|\\[[^\\]]*\\]")
	var out: Array = []
	var who := ""
	for line: String in text.split("\n"):
		var m := cue.search(line)
		if m != null:
			who = m.get_string(1)
			continue
		for w: String in mark.sub(line, " ", true).split(" ", false):
			if not _plain(w).is_empty():
				out.append({"text": w, "t0": float(out.size()), "t1": float(out.size()) + 0.5, "speaker": who})
	return out


# Why beat [param b] by [param who] cannot be acted ("" where it can): someone not in [param cast], a pose not in their kit, a
# face or a look there is none of, or nothing it sets.
static func _wrong(b: Dictionary, who: String, cast: Dictionary) -> String:
	if not cast.has(who):
		return "%s is not in the scene (%s are)" % [String(b.get("who", "")), ", ".join(PackedStringArray(cast.keys()))]
	if not SETS.any(func(p: String) -> bool: return b.has(p)):
		return "it sets none of %s" % ", ".join(PackedStringArray(SETS))
	if b.has("pose") and not (cast[who] as PackedStringArray).has(String(b["pose"]).strip_edges().to_lower()):
		return "%s has no pose \"%s\" (its poses: %s)" % [String(b.get("who", "")), String(b["pose"]),
			", ".join(cast[who] as PackedStringArray)]
	if b.has("face") and not PoseBank.FACES.has(String(b["face"]).strip_edges().to_lower()):
		return "no face \"%s\" (the faces: %s)" % [String(b["face"]), ", ".join(PackedStringArray(PoseBank.FACES.keys()))]
	var look := String(b.get("look", AHEAD)).strip_edges().to_lower()
	if look != AHEAD and not PoseBank.LOOKS.has(look):
		return "no look \"%s\" (the looks: %s, %s)" % [String(b["look"]), AHEAD,
			", ".join(PackedStringArray(PoseBank.LOOKS.keys()))]
	return ""


# Where words [param quote] are said by [param who] in [param said] ([method resolved]'s), looked for from word [param from] on
# and then from the first: `[first word, last word]`, or [] where they are not.
static func _find(said: Array, who: String, quote: String, from: int) -> Array:
	var want := PackedStringArray()
	for w: String in quote.split(" ", false):
		var p := _plain(w)
		if not p.is_empty():
			want.append(p)
	if want.is_empty():
		return []
	for start: int in [from, 0]:
		for i in range(start, said.size()):
			if String((said[i] as Dictionary)["who"]) != who or String((said[i] as Dictionary)["word"]) != want[0]:
				continue
			var j := i
			var k := 0
			while j < said.size() and k < want.size():
				var d: Dictionary = said[j]
				if String(d["word"]).is_empty():
					j += 1
					continue
				if String(d["who"]) != who or String(d["word"]) != want[k]:
					break
				j += 1
				k += 1
			if k == want.size():
				return [i, j - 1]
	return []


# [param word] as it is matched: lower case, letters, digits and apostrophes inside it alone.
static func _plain(word: String) -> String:
	var out := ""
	for c: String in word.to_lower():
		if (c >= "a" and c <= "z") or (c >= "0" and c <= "9") or c.unicode_at(0) > 127:
			out += c
		elif c == "'" and not out.is_empty():
			out += c
	return out.trim_suffix("'")


# The value of channel keys [param keys] at [param t]: its last key's at or before it, else [param dflt].
static func _at(keys: Array, t: float, dflt: Variant) -> Variant:
	var v: Variant = dflt
	var best := -INF
	for k: Variant in keys:
		var at := float((k as Dictionary).get("t", 0.0))
		if at <= t + 1e-6 and at >= best:
			best = at
			v = (k as Dictionary).get("v", dflt)
	return v
