extends RefCounted
class_name SteadyVoice

## SteadyVoice - a read script ([param parsed]'s `spoken`, its words normalized, and `speakable`, what the voice is handed with
## the rests in it) said at one pace: when each word is said ([method words]), what a follower estimates the words not heard yet
## by ([method starts]) and the rest before each ([method rests]). What a probe, a test and a reading started part way stand in
## for a voice with. Pure. Test: tests/world/written_script_unit.gd.

## A rest written for the voice (group 1 its seconds), a hesitation (group 2 its seconds, none for a bare one), any other comment,
## a word.
const TOKEN := "<!--\\s*action-hold\\s*:\\s*([0-9.]+)\\s*-->|<!--\\s*hesitation\\s*(?::\\s*([0-9.]+))?\\s*-->|<!--.*?-->|\\S+"


## Every spoken word [param word] seconds long from [param lead] on, a breath of [param pause] after each paragraph, every rest
## the script asks for, and its hesitations, a bare one [param hesitate]: `[{text, t0, t1, sentence}]`, as a take's timing hands
## them.
static func words(parsed: Dictionary, word := 0.32, pause := 0.35, lead := 1.0,
		hesitate := Delivery.HESITATE_DEFAULT) -> Array:
	var spoken: PackedStringArray = parsed["spoken"]
	var out: Array = []
	var t := lead
	for chunk in String(parsed["speakable"]).split("\n\n"):
		var any := false
		for m in Manuscript._rx(TOKEN).search_all(chunk):
			if _is_word(m):
				if out.size() < spoken.size():
					out.append({"text": spoken[out.size()], "t0": t, "t1": t + word * 0.9, "sentence": 0})
				t += word
				any = true
			else:
				t += _rest(m, hesitate)
		if any:
			t += pause
	return out


## When each word begins ([method words]).
static func starts(parsed: Dictionary) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for w: Dictionary in words(parsed):
		out.append(float(w["t0"]))
	return out


## The rest before each spoken word (seconds), one more than there are words (nothing is said after the last, so its is 0): what
## the script's marks hold for and its hesitations.
static func rests(parsed: Dictionary, hesitate := Delivery.HESITATE_DEFAULT) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize((parsed["spoken"] as PackedStringArray).size() + 1)
	var k := 0
	var rest := 0.0
	for m in Manuscript._rx(TOKEN).search_all(String(parsed["speakable"])):
		if not _is_word(m):
			rest += _rest(m, hesitate)
		elif k < out.size() - 1:
			out[k] = rest
			rest = 0.0
			k += 1
	return out


static func _is_word(m: RegExMatch) -> bool:
	return not m.get_string().begins_with("<!--") and not WordMatch.norm(m.get_string()).is_empty()


static func _rest(m: RegExMatch, hesitate: float) -> float:
	if not m.get_string(1).is_empty():
		return float(m.get_string(1))
	if m.get_string().begins_with("<!--") and m.get_string().contains("hesitation"):
		return float(m.get_string(2)) if not m.get_string(2).is_empty() else hesitate
	return 0.0
