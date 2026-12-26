extends "res://tests/unit_ok_case.gd"

## portfolio_keeper_unit - the pictures of a paper kept as their shows are (src/app/portfolio_keeper.gd), over a paper, a note and
## an episode of its own; nothing is drawn.
##
##   a unit of tests/app/app_units_check.gd (`-- --only=portfolio_keeper_unit`)
##
## - A picture that says what it is of is due until it was taken, and again as its episode has changed and rests, or some hours on
##   where the app alone did (controls: one with nothing changed is not, nor one whose app changed just now, nor one that says
##   nothing of what it is of).
## - None is taken until the app has gone untouched a good while (control: touched since, it waits).
## - Another picture takes the place of the one there, with its numbers, what is said of it standing; one the same to the eye
##   leaves the file as it was, and a black one is refused.

var _at := ""


func _init() -> void:
	_at = OS.get_temp_dir().path_join("portfolio_keeper_unit_%d" % OS.get_process_id())
	var papers := _at.path_join("research")
	var paper := papers.path_join("a_paper.md")
	var pics := papers.path_join("a_paper")
	var episodes := Episode.root
	var notes := NoteStore.root
	Episode.root = _at.path_join("table")
	NoteStore.root = _at.path_join("notes")
	var episode := Episode.folder("a-show", 7)
	Files.write_text(NoteStore.root.path_join("a-show.md"), "# A show\n")
	Files.write_text(episode.path_join("distributions.json"), "x".repeat(4200))
	Files.write_text(paper, "# A paper\n")
	Files.save_image(_busy(0.0), pics.path_join("001_place.webp"), 0.9)
	Files.write_json(pics.path_join(Portfolio.KEPT), {"pieces": [
		{"title": "Place", "line": "A place.", "file": "001_place.webp", "facts": {},
			"from": {"note": "a-show", "seed": 7, "at": 3.0}},
		{"title": "Old", "line": "Of nothing known.", "file": "002_old.webp", "facts": {}}]})
	var work := _at.path_join("work")
	var due := PortfolioKeeper.due_in(papers, work)
	_ok(due.size() == 1 and String(due[0]["piece"]["title"]) == "Place" and String(due[0]["episode"]) == episode,
		"one never taken here is due; CONTROL: one that says nothing of what it is of is not")
	var d: Dictionary = due[0]
	var folder := String(d["folder"])
	DirAccess.make_dir_recursive_absolute(folder)
	_left(folder, _busy(0.5))
	var before := FileAccess.get_sha256(pics.path_join("001_place.webp"))
	var said := PortfolioKeeper.keep(d)
	var piece: Dictionary = Portfolio.pieces_of(paper)[0]
	var facts: Dictionary = piece["facts"]
	_ok(FileAccess.get_sha256(pics.path_join("001_place.webp")) != before and String(piece["line"]) == "A place."
		and String(facts.get("Rows written", "")) == "4 KB" and String(facts.get("Copies placed", "")) == "about 1,200",
		"another picture takes its place, what is said of it standing (%s)" % said)
	_ok(FileAccess.get_file_as_string(paper).contains("a_paper/001_place.webp"), "the paper shows it")
	_ok(PortfolioKeeper.due_in(papers, work).is_empty(), "CONTROL: nothing changed, nothing due")
	var while_ms := int(PortfolioKeeper.QUIET_S * 1000.0)
	_ok(PortfolioKeeper.quiet(5000, 5000 + while_ms) and not PortfolioKeeper.quiet(6000, 5000 + while_ms),
		"left alone long enough, CONTROL: touched since, not yet")
	# what the app loaded for it changed, its episode as it was
	var of := folder.path_join("made_of.json")
	var kept: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(of))
	var fresh := kept.duplicate()
	kept["digest"] = "another app's"
	Files.write_json(of, kept)
	_ok(PortfolioKeeper.due_in(papers, work).is_empty(), "the app alone changed, just after it was taken: not yet")
	kept["when"] = float(kept["when"]) - PortfolioKeeper.APP_S - 10
	Files.write_json(of, kept)
	_ok(PortfolioKeeper.due_in(papers, work).size() == 1, "some hours on: due")
	Files.write_json(of, fresh)
	Files.write_text(episode.path_join("distributions.json"), "y".repeat(4200))
	_ok(PortfolioKeeper.due_in(papers, work).is_empty(), "its episode is being written: not while it is")
	OS.execute("touch", PackedStringArray(["-d", "20 minutes ago", episode.path_join("distributions.json")]))
	_ok(PortfolioKeeper.due_in(papers, work).size() == 1, "its episode changed and rests: due")
	d = PortfolioKeeper.due_in(papers, work)[0]
	before = FileAccess.get_sha256(pics.path_join("001_place.webp"))
	_left(folder, _busy(0.5))
	said = PortfolioKeeper.keep(d)
	_ok(FileAccess.get_sha256(pics.path_join("001_place.webp")) == before and said.begins_with("the same"),
		"the same to the eye: the file as it was (%s)" % said)
	_left(folder, Image.create_empty(90, 160, false, Image.FORMAT_RGB8))
	said = PortfolioKeeper.keep(d)
	_ok(FileAccess.get_sha256(pics.path_join("001_place.webp")) == before and said.begins_with("left"),
		"a black one is refused (%s)" % said)
	Episode.root = episodes
	NoteStore.root = notes
	Files.remove_tree(_at)
	print("portfolio_keeper_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


func _left(folder: String, image: Image) -> void:
	image.save_png(folder.path_join(PortfolioKeeper.STILL))
	Files.write_json(folder.path_join(PortfolioKeeper.SAID), {"at": 3.0, "placed": 1234, "files": ["res://project.godot"]})


func _busy(turned: float) -> Image:
	var out := Image.create_empty(90, 160, false, Image.FORMAT_RGB8)
	for y in 160:
		for x in 90:
			out.set_pixel(x, y, Color.from_hsv(fposmod(float((x / 15 * 7 + y / 12 * 3) % 11) / 11.0 + turned, 1.0), 0.6,
				0.2 + 0.7 * float((x / 9 + y / 15) % 4) / 4.0))
	return out
