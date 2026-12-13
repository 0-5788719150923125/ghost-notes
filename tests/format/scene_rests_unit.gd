extends "res://tests/unit_ok_case.gd"

## scene_rests_unit - the voice's rests written before each scene's first word ([SceneRests]). Held: the first scene's is the
## longest, each later one's its own, two pictures with no words between them opening one scene and a cover none; a rest sits on
## the word, past a heading's hashes and marks; the front matter is untouched; a text with no picture rests once, at its first
## word (control: told other numbers it says those).

const TEXT := """---
title: A
---
<!-- image (cover): a hill -->

<!-- image: a valley -->
<!-- popup: a boat -->

# The boat

It left.

<!-- image: a harbor -->

It came back."""


func _init() -> void:
	var got := SceneRests.rested(TEXT, 5.0, 2.5)
	_ok(got.count("hesitation") == 2 and got.contains("<!-- hesitation: 5.0 --> The boat")
		and got.contains("<!-- hesitation: 2.5 --> It came back."), "the scenes do not rest the voice at their first words: %s"
			% got)
	_ok(got.begins_with("---\ntitle: A\n---\n"), "the front matter is changed")
	_ok(SceneRests.rested("Only words.", 1.0, 9.0) == "<!-- hesitation: 1.0 --> Only words.",
		"a text with no picture does not rest once")
	_ok(SceneRests.first_word("<!-- a --> \n## Yes", 0) == 15 and SceneRests.first_word(" <!-- a -->", 0) == -1,
		"the first word is not found past marks, or is where there is none")
	quit(0 if _fails == 0 else 1)
