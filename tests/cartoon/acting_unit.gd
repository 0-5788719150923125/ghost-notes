extends "res://tests/unit_case.gd"

## Test for a scene's acting written in beats on its words ([Acting]), on made words: Pocket says "By right of tribute, that coin
## is mine" from 1 s, Karma "It's in the ledger. Mine, the ledger says." from 4.5 s, a word every 0.3 s; Pocket's and Karma's
## kits named.
##
## - BEATS LAND ON THEIR WORDS: Karma's face lands as Pocket's "that coin is mine" ends, a face's lead before it; her look and her
##   pose as "ledger" begins, the look first (CONTROL: before Pocket's words end she is at rest).
## - WORDS ARE FOUND IN ORDER: a beat on "ledger" written after one on "Mine" lands on Karma's second "ledger" (CONTROL: the one
##   before it, on her first).
## - A BEAT HOLDS, THEN THE VOICES' MOTION HAS IT AGAIN: Karma's pose holds over the made pose there and, once it ends, is the
##   made one again; Pocket's annoyed face holds the two seconds it says, then rest (CONTROL: a moment before it, rest).
## - A NEXT BEAT ENDS THE LAST: Karma's second face begins where her first ends.
## - AN UNKNOWN NAME IS AN ERROR: someone not in the scene, a pose not in their kit, a face there is none of, words never said
##   and a beat that sets nothing are each left out and said (CONTROL: the good beats say nothing).
##
## Run: a unit of tests/cartoon/cartoon_units_check.gd (`-- --only=acting_unit`)

const KITS := {"Pocket": ["stand", "explain", "fist"], "Karma": ["stand", "explain", "shrug", "easy"]}

var _fails: Array = []
var _words: Array = []


func _init() -> void:
	_say("Pocket", 1.0, "By right of tribute, that coin is mine.")
	_say("Karma", 4.5, "It's in the ledger. Mine, the ledger says.")
	var good: Array = [
		{"who": "Karma", "says": "Pocket", "at": "that coin is mine", "after": true, "face": "unimpressed"},
		{"who": "Karma", "says": "Karma", "at": "ledger", "look": "down", "pose": "explain"},
		{"who": "Pocket", "says": "Karma", "at": "in the ledger", "after": true, "face": "annoyed", "hold": 2.0},
		{"who": "Karma", "says": "Karma", "at": "Mine", "face": "smug"},
		{"who": "Karma", "says": "Karma", "at": "ledger", "look": "up"},
	]
	var bad: Array = [
		{"who": "Brogar", "says": "Karma", "at": "ledger", "face": "grin"},
		{"who": "Karma", "says": "Karma", "at": "ledger", "pose": "backflip"},
		{"who": "Karma", "says": "Karma", "at": "ledger", "face": "furious"},
		{"who": "Karma", "says": "Pocket", "at": "the ledger", "face": "sad"},
		{"who": "Karma", "says": "Karma", "at": "ledger"},
	]
	var got := Acting.resolved({"beats": good + bad}, _words, KITS)
	var errors: PackedStringArray = got["errors"]
	var beats: Array = got["beats"]

	# BEATS LAND ON THEIR WORDS
	var mine_end := _end_of("Pocket", "mine")
	var ledger := _start_of("Karma", "ledger", 0)
	var face := _beat(beats, "karma", "face", "unimpressed")
	var look := _beat(beats, "karma", "look", "down")
	var pose := _beat(beats, "karma", "pose", "explain")
	_check(not face.is_empty() and is_equal_approx(float(face["t0"]), mine_end - float(Acting.LEAD["face"])),
		"Karma's face lands as Pocket's words end, a face's lead before it (%s, the words end %.2f)" % [str(face), mine_end])
	_check(not look.is_empty() and not pose.is_empty() and float(look["t0"]) < float(pose["t0"])
		and is_equal_approx(float(pose["t0"]), ledger - float(Acting.LEAD["pose"])),
		"her look, then her pose, as \"ledger\" begins (look %s, pose %s, the word %.2f)" % [str(look), str(pose), ledger])
	var made := {"karma.pose": [{"t": 0.0, "v": "stand"}, {"t": 5.0, "v": "shrug"}, {"t": 30.0, "v": "easy"}]}
	var keys := CartoonKeys.from(Acting.over(made, beats))
	_check(keys.errors.is_empty(), "the channels read: %s" % [keys.errors])
	_check(keys.choice_of("karma", "face", mine_end - 0.3) == "rest", "CONTROL: before Pocket's words end she is at rest")
	_check(keys.choice_of("karma", "face", mine_end + 0.1) == "unimpressed", "after them she is unimpressed")

	# WORDS ARE FOUND IN ORDER
	var smug := _beat(beats, "karma", "face", "smug")
	var up := _beat(beats, "karma", "look", "up")
	var second := _start_of("Karma", "ledger", 1)
	_check(not up.is_empty() and is_equal_approx(float(up["t0"]), second - float(Acting.LEAD["look"])),
		"a beat on \"ledger\" after one on \"Mine\" lands on Karma's second \"ledger\" (%s, it begins %.2f)" % [str(up), second])
	_check(is_equal_approx(float(look["t0"]), ledger - float(Acting.LEAD["look"])), "CONTROL: the one before it, on her first")

	# A BEAT HOLDS, THEN THE VOICES' MOTION HAS IT AGAIN
	var held_end := float(pose["t0"]) + Acting.HOLD_MOST
	_check(keys.choice_of("karma", "pose", 5.5) == "explain", "Karma's pose holds over the made shrug at 5.5 s")
	_check(keys.choice_of("karma", "pose", held_end + 0.2) == "shrug",
		"once it ends, the made pose again: %s" % keys.choice_of("karma", "pose", held_end + 0.2))
	var annoyed := _beat(beats, "pocket", "face", "annoyed")
	var a0 := float(annoyed.get("t0", 0.0))
	_check(keys.choice_of("pocket", "face", a0 + 1.9) == "annoyed" and keys.choice_of("pocket", "face", a0 + 2.2) == "rest",
		"Pocket's annoyed face holds the two seconds it says, then rest")
	_check(keys.choice_of("pocket", "face", a0 - 0.2) == "rest", "CONTROL: a moment before it, rest")

	# A NEXT BEAT ENDS THE LAST
	_check(keys.choice_of("karma", "face", float(smug["t0"]) - 0.05) == "unimpressed"
		and keys.choice_of("karma", "face", float(smug["t0"]) + 0.05) == "smug",
		"Karma's second face begins where her first ends")

	# AN UNKNOWN NAME IS AN ERROR
	var said := "\n".join(errors)
	_check(errors.size() == bad.size(), "each bad beat is said: %s" % said)
	_check("Brogar is not in the scene" in said and "no pose \"backflip\"" in said and "no face \"furious\"" in said
		and "Pocket never says \"the ledger\"" in said and "sets none" in said,
		"someone not in the scene, a pose not in the kit, a face there is none of, words never said, nothing set")
	var clean := Acting.resolved({"beats": good}, _words, KITS)
	_check((clean["errors"] as PackedStringArray).is_empty(), "CONTROL: the good beats say nothing: %s" % [clean["errors"]])

	quit(1 if not _fails.is_empty() else 0)


# Words [param text] said by [param who] from [param t0], a word every 0.3 s.
func _say(who: String, t0: float, text: String) -> void:
	var t := t0
	for w: String in text.split(" ", false):
		_words.append({"text": w, "t0": t, "t1": t + 0.25, "speaker": who})
		t += 0.3


func _start_of(who: String, word: String, skip: int) -> float:
	var n := 0
	for w: Variant in _words:
		var d: Dictionary = w
		if String(d["speaker"]) == who and String(d["text"]).to_lower().trim_suffix(".").trim_suffix(",") == word:
			if n == skip:
				return float(d["t0"])
			n += 1
	return -1.0


func _end_of(who: String, word: String) -> float:
	for w: Variant in _words:
		var d: Dictionary = w
		if String(d["speaker"]) == who and String(d["text"]).to_lower().trim_suffix(".") == word:
			return float(d["t1"])
	return -1.0


func _beat(beats: Array, who: String, prop: String, v: String) -> Dictionary:
	for b: Variant in beats:
		var d: Dictionary = b
		if String(d["who"]) == who and String(d["set"]) == prop and String(d["v"]) == v:
			return d
	return {}


func _check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		_fails.append(what)
