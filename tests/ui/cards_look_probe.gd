extends Node

## cards_look_probe - the Copies, Direction and Distributions cards as the app shows them, as pictures: a show opened on main with
## copies beside it, a direction, three episodes and a crowd kept in each (cards.png, an episode selected; show.png, the show's
## own entry; copy.png, a copy beside it; distributions.png), then a plain note a voice reads (reading.png). In roots of its own.
## For looking; nothing is held.
##
##   GHOST_PROBE_GPU=1 tests/run_boot_probe.sh tests/ui/cards_look_probe.gd 90 [--out=<dir>]

const ROOT := "user://cards_look_probe"

const App := preload("res://tests/app_reach.gd")

var _out := "dist/cards_look"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--out="):
			_out = String(a).trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(_out)
	var was := Episode.root
	var was_notes := NoteStore.root
	Episode.root = ROOT
	NoteStore.root = ROOT + "_notes"
	get_tree().root.size = Vector2i(1280, 1100)
	var note := NoteStore.create("Rising High", "Every city has a school called Rising High.\n",
		{"table": {"show": "look", "seed": 3},
			"direction": {"text": "The first city: a neon megacity at night.\n\nA dense grid of blocks."},
		"format": {"use": "city"},
			"distributions": {"crowd": {"spread": 1.5},
			"sets": {"heather": {"colors": ["#8a6f9c", "#6f5a80"], "blurb": "the moor"}}}})
	var beside := NoteCopies.folder_of(note)
	DirAccess.make_dir_recursive_absolute(beside)
	Files.write_text(beside.path_join("BRIEF.md"), "The brief, in a few words more.\n")
	Files.write_text(beside.path_join("NOTES.md"), "Notes nobody reads.\n")
	for s: int in [1, 2, 3]:
		var ep := Episode.open("look", s, "table")
		ep.write_json("plan", {"episode_title": ["The Duet She Keeps Skipping", "Midnight Tryouts", "The Rumor Mill"][s - 1],
			"hook": "Two friends at 1 a.m. in a neon city"})
		Files.write_text(ep.file_of("script"), "You're not even going to eat these?\nI'm pacing myself.\n")
		Files.write_json(ep.dir.path_join("distributions.json"),
			{"colors": {"palette": "limestone_and_thatch"}, "distributions": [
			{"key": "houses", "label": "The village", "members": [{"thing": "member"}],
				"layout": {"use": "grid", "size": [40, 40], "step": [5, 5]},
				"colors": {"wall": "walls", "roof": "thatch"}},
			{"key": "lamps", "label": "Lamps", "members": [{"thing": "member_2"}],
				"layout": {"use": "along", "of": "houses", "spacing": 4},
				"law": [{"name": "glow", "formula": "3"}]}]})
		# a crowd kept as said, in two tiers, for the Distributions card to show
		var voices: Array = []
		for k in 9:
			voices.append({"who": "episode crowd %d" % k, "tier": "far" if k < 6 else "around", "level": -30.0 + 1.5 * k,
				"speaks": {"every": 8.0 + k}, "spread": 0.0, "lines": []})
		Files.write_json(ep.dir.path_join(ChorusBank.FILE),
			{"sig": "look", "copies": [{"key": "episode crowd", "voices": voices}]})
	var main_node := App.made()
	add_child(main_node)
	for i in 30:
		await get_tree().process_frame
	App.open(main_node, note)
	for i in 60:
		await get_tree().process_frame
	await _shoot("cards")
	var copies := main_node.find_children("*", "CopiesList", true, false)[0] as CopiesList
	copies._choose("")
	await _shoot("show")
	copies._choose("NOTES.md")
	await _shoot("copy")
	# the Distributions card brought into view, as its chip brings it, its first entries open
	var many := main_node.find_children("*", "DistributionsCard", true, false)
	var deck := main_node.find_children("*", "PanelDeck", true, false)
	if not many.is_empty() and not deck.is_empty():
		var opened := 0
		for e: Node in many[0].find_children("*", "EntryCard", true, false):
			if (e as EntryCard).opens() and opened < 12 and not (e.get_parent() as Node).get_parent() is CrowdCard:
				(e as EntryCard).open = opened != 0 and opened < 2 or opened == 3
				opened += 1
		var card := Card.holding(many[0] as Control)
		(deck[0] as PanelDeck).reveal(card)
		await _shoot("distributions")
	(main_node.get("_chrome") as Chrome)._home_button.pressed.emit()
	for i in 12:
		await get_tree().process_frame
	App.open(main_node, NoteStore.create("The Lighthouse", "The lamp went out at ten. Nobody rowed over to ask why.\n",
		{"voice": {}}))
	for i in 60:
		await get_tree().process_frame
	await _shoot("reading")
	Episode.root = was
	NoteStore.root = was_notes
	Files.remove_tree(ROOT)
	Files.remove_tree(ROOT + "_notes")
	print("cards_look_probe: PASS")
	get_tree().quit(0)


# What is on the screen once what folds has folded, as [param named].png.
func _shoot(named: String) -> void:
	await get_tree().create_timer(CopiesList.FOLDS + 0.3).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(_out.path_join(named + ".png"))
		print("cards_look_probe: wrote %s" % _out.path_join(named + ".png"))
