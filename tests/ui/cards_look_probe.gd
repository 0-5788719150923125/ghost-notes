extends Node

## cards_look_probe - the Copies, Episode, Direction and Crowd cards as the app shows them, as a picture: a note opened on main
## with copies beside it, a direction, three episodes and a crowd kept in each. In roots of its own. For looking; nothing is held.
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
		"format": {"use": "city"}, "crowd": {"spread": 1.5}})
	var beside := NoteCopies.folder_of(note)
	DirAccess.make_dir_recursive_absolute(beside)
	Files.write_text(beside.path_join("BRIEF.md"), "The brief, in a few words more.\n")
	Files.write_text(beside.path_join("NOTES.md"), "Notes nobody reads.\n")
	for s: int in [1, 2, 3]:
		var ep := Episode.open("look", s, "table")
		ep.write_json("plan", {"episode_title": ["The Duet She Keeps Skipping", "Midnight Tryouts", "The Rumor Mill"][s - 1]})
		Files.write_text(ep.file_of("script"), "You're not even going to eat these?\nI'm pacing myself.\n")
		# a crowd kept as said, in two tiers, for the Crowd card to show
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
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(_out.path_join("cards.png"))
		print("cards_look_probe: wrote %s" % _out.path_join("cards.png"))
	# the Crowd card brought into view, as its chip brings it
	var crowd := main_node.find_children("*", "CrowdCard", true, false)
	var deck := main_node.find_children("*", "PanelDeck", true, false)
	if not crowd.is_empty() and not deck.is_empty():
		var card: Node = crowd[0]
		while card != null and not card is Card:
			card = card.get_parent()
		if card != null:
			(deck[0] as PanelDeck).reveal(card as Card)
			for i in 30:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var shot := get_viewport().get_texture().get_image()
			if shot != null:
				shot.save_png(_out.path_join("crowd.png"))
				print("cards_look_probe: wrote %s" % _out.path_join("crowd.png"))
	Episode.root = was
	NoteStore.root = was_notes
	Files.remove_tree(ROOT)
	Files.remove_tree(ROOT + "_notes")
	print("cards_look_probe: PASS")
	get_tree().quit(0)
