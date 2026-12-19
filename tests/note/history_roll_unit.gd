extends "res://tests/unit_ok_case.gd"

## history_roll_unit - Saves made readable ([HistoryRoll]) and what git reads and answers ([HistoryStream]), on text made here.
##
##   a unit of tests/note/note_units_check.gd (`-- --only=history_roll_unit`)
##
## Saves run into an entry until a pause or another at work ends it, an entry going from before its first save to after its last.
## A word diff reads back as its words; a hunk put back leaves every other line as it stands, and every hunk put back is the text
## before, whole. Controls: the same saves with no pause between are one entry; a diff of no change has no hunks.


func _initialize() -> void:
	var save := func(at: float, by: String, kept: String, was: String, now: String) -> Dictionary:
		return {"id": str(at), "at": at, "by": by, "kept": kept, "said": "said %d" % int(at),
			"files": [{"place": "p", "was": was, "now": now}]}
	var saves := [save.call(5000.0, "hand", "words", "d", "e"), save.call(4900.0, "turn writer-7", "words", "c", "d"),
		save.call(2000.0, "hand", "settings", "b", "c"), save.call(1900.0, "hand", "words", "a", "b")]
	var all := HistoryRoll.roll(saves)
	_ok(all.size() == 3, "a pause and another at work each end an entry (%d)" % all.size())
	_ok(all[2]["files"]["p"]["was"] == "a" and all[2]["files"]["p"]["now"] == "c" and (all[2]["saves"] as Array).size() == 2,
		"an entry goes from before its first save to after its last")
	_ok(HistoryRoll.roll(saves.slice(2)).size() == 1, "THE CONTROL: two saves by one hand with no pause between are one entry")
	var words := HistoryRoll.roll(saves, true)
	_ok(words.size() == 3 and (words[2]["saves"] as Array).size() == 1, "the words alone leave out the saves that changed none")
	_ok(HistoryRoll.who("turn writer-7") == "The writer" and HistoryRoll.who("hand") == "You", "who was at work is named")

	var state := func(at: float, by: String, text: String) -> Dictionary: return {"at": at, "by": by, "text": text}
	var texts := func(v: Array) -> Array: return v.map(func(r: Dictionary) -> String: return r["text"])
	var typed := [state.call(5000.0, "hand", "abcd"), state.call(4990.0, "hand", "abc"), state.call(2000.0, "hand", "ab"),
		state.call(1990.0, "hand", "a"), state.call(1980.0, "generate", "made")]
	_ok(texts.call(HistoryRoll.versions(typed, "abcd")) == ["ab", "made"],
		"a run of saves is one version, as it was left; the text as it stands is none")
	var back := [state.call(5010.0, "hand", "made")] + typed
	_ok(texts.call(HistoryRoll.versions(back, "made")) == ["abcd", "ab"],
		"gone back to a version, what was left is the newest one")
	_ok(texts.call(HistoryRoll.versions([state.call(5020.0, "hand", "made!")] + back, "made!")) == ["abcd", "ab", "made"],
		"...and written on from, each is still there")
	_ok(HistoryRoll.versions([state.call(1.0, "hand", "a")], "a").is_empty(), "THE CONTROL: a text never changed has no version")

	var diff := "diff --git a/1 b/2\nindex 1..2 100644\n--- a/1\n+++ b/2\n@@ -1,3 +1,3 @@\n one\n~\n the \n-old\n+new\n  line\n~\n three\n~\n"
	var hunks := HistoryRoll.hunks_in(diff)
	_ok(hunks.size() == 1 and (hunks[0]["lines"] as Array).size() == 3
		and (hunks[0]["lines"] as Array)[1] == [["same", "the "], ["gone", "old"], ["put", "new"], ["same", " line"]],
		"a word diff reads back as its words, line by line")
	_ok(HistoryRoll.hunks_in("").is_empty(), "THE CONTROL: no change has no hunks")
	var was := "a\nb\nc\nd\ne\nf"
	var now := "a\nB\nc\nd\nE\nE2\nf"
	var h1 := {"was_at": 2, "was_n": 1, "now_at": 2, "now_n": 1}
	var h2 := {"was_at": 5, "was_n": 1, "now_at": 5, "now_n": 2}
	_ok(HistoryRoll.put_back(was, now, h1) == "a\nb\nc\nd\nE\nE2\nf", "one passage put back leaves the rest as it stands")
	_ok(HistoryRoll.put_back(was, HistoryRoll.put_back(was, now, h2), h1) == was,
		"...and each put back is the text before, whole")
	_ok(HistoryRoll.put_back("a\nb", "a\nx\nb", {"was_at": 1, "was_n": 0, "now_at": 2, "now_n": 1}) == "a\nb"
		and HistoryRoll.put_back("a\nx\nb", "a\nb", {"was_at": 2, "was_n": 1, "now_at": 1, "now_n": 0}) == "a\nx\nb",
		"lines put in go, and lines taken out come back in their place")

	var note := func(words_: String, v: float) -> String: return FrontMatter.put_block(words_, {"look": {"vignette": v}})
	var s1 := HistoryRoll.said_of("notes/a-1/a.md", note.call("One two.\n", 0.1), note.call("One two.\n", 0.2), true)
	var s2 := HistoryRoll.said_of("notes/a-1/a.md", note.call("One two.\n", 0.1), note.call("One two three.\n", 0.1), true)
	_ok(bool(s1["settings"]) and not bool(s1["words"]) and String(s1["said"]).contains("look.vignette"),
		"a setting's change is told from...")
	_ok(bool(s2["words"]) and not bool(s2["settings"]) and String(s2["said"]).contains("1 more"), "...the words' (%s)"
		% s2["said"])
	_ok(String(HistoryRoll.said_of("table/a/1/steps.json", "{}", "{\"a\":1}", true)["said"]).is_empty(),
		"what is kept about the steps is never said")

	var answer := "aa11 blob 4\nt\nwo\nbb22 missing\ncc33 blob 0\n\n".to_utf8_buffer()
	var got := HistoryStream.read_batch(answer)
	_ok(got == {"aa11": "t\nwo", "cc33": ""}, "git's answer is read by its lengths, a missing text left out")
	_ok(HistoryStream.quoted("a b.md") == "a b.md" and HistoryStream.quoted("a\"b") == "\"a\\\"b\"",
		"a place is quoted only where it must be")
	var hello := "hello\n".to_utf8_buffer()
	_ok(Git.name_of(hello, Git.OLD_HASH) == "ce013625030ba8dba906f756967f9e9ca394464a"
		and Git.name_of(hello, Git.HASH) == "2cf8d83d9ee29543b34a87727421fdecb7e3f3a183d337639025de576db9ebb4",
		"a text has the name git gives it")
	quit(1 if _fails > 0 else 0)
