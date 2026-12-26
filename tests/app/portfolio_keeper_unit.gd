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
## - A picture is taken without the opening's blur (control: a show has it).
## - A paper that follows a series is given a picture of each episode of it: those that went up, and one finished since the last
##   that did (controls: one left behind while a later one went up, one that cannot be heard yet, and a paper following none), in
##   the order they came out; one renamed is renamed there, and one that goes up at last is taken in.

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
	var blur := IntroBlur.new()
	var lens := CameraAttributesPractical.new()
	ShowOpening.lens(0.3, blur, lens)
	_ok(blur.visible and lens.dof_blur_far_enabled, "CONTROL: a show opens out of focus")
	IntroBlur.never = true
	ShowOpening.lens(0.2, blur, lens)
	_ok(not blur.visible and not lens.dof_blur_far_enabled, "a picture taken of it is sharp")
	IntroBlur.never = false
	blur.free()
	_series(papers, work)
	Episode.root = episodes
	NoteStore.root = notes
	Files.remove_tree(_at)
	print("portfolio_keeper_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


func _series(papers: String, work: String) -> void:
	_made(1, "First", "2026-12-01T00:00:00", 20)
	_made(2, "Second", "2026-12-20T00:00:00", 21)
	_made(3, "Left behind", "", 12)
	_made(4, "Newest", "", 1)
	_made(5, "Silent", "", 1)
	Files.remove(Episode.folder("series", 5).path_join(Episode.TAKE))
	Files.write_text(NoteStore.root.path_join("series.md"), "# Series\n")
	var paper := papers.path_join("b_paper.md")
	var none := func() -> Array:
		return PortfolioKeeper.due_in(papers, work).filter(func(d: Dictionary) -> bool: return String(d["paper"]) == paper)
	Files.write_text(paper, "# B\n\n%s\n%s\n" % [Portfolio.LATEST_FROM, Portfolio.LATEST_TO])
	_ok((none.call() as Array).is_empty(), "CONTROL: a paper that follows none is given none")
	Files.write_json(Portfolio.folder_of(paper).path_join(Portfolio.KEPT), {"follows": [{"note": "series", "show": "series"}]})
	var due: Array = none.call()
	var titles := due.map(func(d: Dictionary) -> String: return String((d["piece"] as Dictionary)["title"]))
	_ok(titles == ["First", "Second", "Newest"], "each episode of its series with no picture is due, first out first (%s)"
		% [titles])
	# (taken last to first: the paper has them as they came out all the same)
	due.reverse()
	for i in due.size():
		var folder := String(due[i]["folder"])
		DirAccess.make_dir_recursive_absolute(folder)
		_left(folder, _busy(0.2 * i) if i > 0 else Image.create_empty(90, 160, false, Image.FORMAT_RGB8))
		PortfolioKeeper.keep(due[i] as Dictionary)
	_ok(Portfolio.pieces_of(paper).size() == 2, "CONTROL: a black first picture is refused")
	_left(String(due[0]["folder"]), _busy(0.7))
	var said := PortfolioKeeper.keep(due[0] as Dictionary)
	var pieces := Portfolio.pieces_of(paper)
	_ok(pieces.map(func(p: Dictionary) -> String: return String(p["title"])) == ["First", "Second", "Newest"]
		and String(pieces[2]["line"]) == "The hook of Newest. 0:03, seed 4" and (pieces[2]["from"] as Dictionary)["at"] == 3.0,
		"they stand as they came out, each with its moment (%s)" % said)
	_ok(Portfolio.follows(paper).size() == 1 and (none.call() as Array).is_empty(),
		"it follows its series still, and nothing is due")
	_made(1, "First of all", "2026-12-01T00:00:00", 20)
	_made(3, "Left behind", "2026-12-22T00:00:00", 12)
	PortfolioKeeper.follow(papers)
	pieces = Portfolio.pieces_of(paper)
	due = none.call()
	_ok(String(pieces[0]["title"]) == "First of all", "one renamed is renamed")
	_ok(due.any(func(d: Dictionary) -> bool: return String((d["piece"] as Dictionary)["title"]) == "Left behind"),
		"one that went up at last is due")


# Episode [param seed] of the series: planned [param days] ago, and heard; gone up at [param up], "" for not.
func _made(seed: int, title: String, up: String, days: int) -> void:
	var folder := Episode.folder("series", seed)
	Files.write_json(folder.path_join("plan.json"), {"episode_title": title, "hook": "The hook of %s." % title})
	Files.write_text(folder.path_join(Episode.TAKE), "heard")
	if not up.is_empty():
		Files.write_json(folder.path_join("youtube.json"), {"uploads": [{"at": up}, {"at": "2026-12-24T00:00:00"}]})
	OS.execute("touch", PackedStringArray(["-d", "2026-12-26 12:00 UTC - %d days" % days, folder.path_join("plan.json")]))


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
