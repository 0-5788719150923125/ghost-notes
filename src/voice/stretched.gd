extends RefCounted
class_name Stretched

## Stretched - a word spelled with a letter held ("sooo", "Heeeey", "guuuys"): the word it is, and how long it is held.
##
## A letter written three times or more in a row holds the word: [method of] answers the word as a dictionary spells it
## ("so", "hey", "guys") - so it is said as that word whatever its letters would spell - which of its vowels is held, and for
## how long: the more letters, the longer ([method seconds]). The page keeps the spelling it has; only the voice reads the
## plain word. A run of consonants ("yesss") holds the vowel before it.
##
## WHICH WORD: a run is one letter or two, and the word the dictionary has wins. Where it has both, the run is the pair ("gooood"
## is good, "stilll" is still), or the single letter for one of [constant SINGLE] ("baaack" is back) - but for a function word
## ("sooo" is so; the dictionary also holds names like Soo) and the words data/english.yml lists under `stretched_single` ("gooo"
## is go). A word no dictionary has is read with its runs single. Not stretched: a word with no vowel letter ("hmmm", "shhh",
## which [Splice] holds, "www"), a Roman numeral, and letters the dictionary lists as they stand with a sound of their own
## ("AAA").

## Letters in a row that hold a word, and how long that holds its vowel (s, as heard).
const LETTERS := 3
const SHORTEST := 0.2
## Each letter more holds it this much longer, up to [constant LONGEST].
const EACH_MORE := 0.06
const LONGEST := 0.74
## The longest a hum or a shush is ([method hum_of]).
const HUM_LONGEST := 1.6

const VOWELS := "aeiouy"
## The letters never written double in a plain English word: the rest are tried double first ("gooood", "stilll").
const SINGLE := "aiuyhw"
const ROMAN := "IVXLCDM"


## [param word] (lower case, no marks; [param cased] as the page has it) as the word it stretches: `{word, sec, vowel}`, `vowel`
## which of the word's vowel sounds is held, from 0. {} for a word that is not stretched.
static func of(word: String, cased := "") -> Dictionary:
	var runs := _runs(word)
	var longest := -1
	for i in runs.size():
		if int(runs[i][1]) >= LETTERS and (longest < 0 or int(runs[i][1]) > int(runs[longest][1])):
			longest = i
	if longest < 0 or not _voweled(word) or _roman(cased):
		return {}
	var plain := _plain(runs)
	if plain.length() < 2 or (Phonemes.listed(word) and _phones(word) != _phones(plain)):
		return {}
	return {"word": plain, "sec": seconds(int(runs[longest][1])), "vowel": _vowel(runs, longest, _phones(plain))}


## How long [param letters] in a row hold a vowel (s, as heard).
static func seconds(letters: int) -> float:
	return minf(SHORTEST + EACH_MORE * maxi(0, letters - LETTERS), LONGEST)


## A hum or a shush by its letters: `{hum, sec, as}` ("hmm", "mmmm": `as` how a voice that holds it itself says it) or `{shush,
## sec}` ("shhh") - `hum` and `shush` the spelling it is said as ([constant Phonemes.SPEAK_AS]), `sec` how long it lasts in all
## ([constant Splice.HUM_SECONDS], [constant Splice.SHUSH_SECONDS]), longer for each letter past the longest of those. {} for
## neither.
static func hum_of(word: String) -> Dictionary:
	var m := _hum_rx().search(word)
	if m == null:
		return {}
	var shush := m.get_string(1) == "s"
	var table: Dictionary = Splice.SHUSH_SECONDS if shush else Splice.HUM_SECONDS
	var key := word
	var more := 0
	while not table.has(key) and key.length() > 2:
		key = key.substr(0, key.length() - 1)
		more += 1
	if not table.has(key):
		return {}
	var sec := minf(float(table[key]) + EACH_MORE * 2.0 * more, HUM_LONGEST)
	if shush:
		return {"shush": key, "sec": sec}
	return {"hum": key, "sec": sec, "as": ["HH0", "AH0", "M0"] if key.begins_with("h") else ["AH0", "M0"]}


static var _hums: RegEx


static func _hum_rx() -> RegEx:
	if _hums == null:
		_hums = RegEx.create_from_string("^(?:(s)h+|h?m+)$")
	return _hums


## [param cased]'s capital on [param plain].
static func cased_as(plain: String, cased: String) -> String:
	if cased.is_empty() or cased[0] == cased[0].to_lower():
		return plain
	return plain[0].to_upper() + plain.substr(1)


## [param word] as `[letter, how many in a row]`.
static func _runs(word: String) -> Array:
	var out: Array = []
	for c in word:
		if not out.is_empty() and String(out[-1][0]) == c and c.to_upper() != c:
			out[-1][1] = int(out[-1][1]) + 1
		else:
			out.append([c, 1])
	return out


static func _voweled(word: String) -> bool:
	for c in word:
		if VOWELS.contains(c):
			return true
	return false


static func _roman(cased: String) -> bool:
	for c in cased:
		if not ROMAN.contains(c):
			return false
	return not cased.is_empty()


## The plain word of [param runs]: each run of two or more letters read as one or two, the first such spelling the
## dictionary lists, then the first it knows by its stem, then every long run single.
static func _plain(runs: Array) -> String:
	var spelled: Array = [""]
	for r: Array in runs:
		var one := String(r[0])
		var ways: Array = [one]
		if int(r[1]) == 2:
			ways = [one + one, one]
		elif int(r[1]) >= LETTERS:
			ways = [one, one + one] if SINGLE.contains(one) else [one + one, one]
		var next: Array = []
		for head: String in spelled:
			for w: String in ways:
				next.append(head + w)
		spelled = next
	var listed := spelled.filter(func(w: String) -> bool: return Phonemes.listed(w))
	for w: String in listed:
		if Phonemes.stretched_single(w) and not listed.any(func(o: String) -> bool:
				return o.length() > w.length() and _phones(o) == _phones(w)):
			return w
	if not listed.is_empty():
		return String(listed[0])
	for w: String in spelled:
		if Phonemes.is_known(w):
			return w
	var plain := ""
	for r: Array in runs:
		plain += String(r[0]).repeat(1 if int(r[1]) >= LETTERS else int(r[1]))
	return plain


static func _phones(word: String) -> Array:
	return Phonemes.lookup(word)["phones"]


## Which of [param phones]' vowels the run at [param at] holds: the vowel sound its letters stand in, or the one before them.
## Letters and sounds are matched from the front where there are as many groups of vowel letters as vowel sounds (a silent
## last e aside), and by their share of the word where there are not.
static func _vowel(runs: Array, at: int, phones: Array) -> int:
	var groups := 0
	var mine := 0
	var inside := false
	for i in runs.size():
		var v := VOWELS.contains(String(runs[i][0])) and not (i == 0 and String(runs[i][0]) == "y")
		if v and not inside:
			groups += 1
		inside = v
		if i == at:
			mine = maxi(0, groups - 1)
	if groups > 1 and runs.size() > 1 and String(runs[-1][0]) == "e" and int(runs[-1][1]) == 1 and at != runs.size() - 1 \
			and not VOWELS.contains(String(runs[-2][0])):
		groups -= 1
	var sounds := 0
	for p: Variant in phones:
		if String((Phonemes.TABLE.get(p, {}) as Dictionary).get("type", "")) == "vowel":
			sounds += 1
	if sounds <= 1 or groups <= 1:
		return 0
	return mine if groups == sounds else clampi(roundi(float(mine) * float(sounds - 1) / float(groups - 1)), 0, sounds - 1)
