extends "res://tests/unit_case.gd"

## The illustration library's contract, headless: no Settings autoload, no codex, no network.
##
##   a unit of tests/format/format_units_check.gd (`-- --only=illustrations_unit`)
##
## Its library is its own and keeps nothing ([member Library.root]), so the author's never decides what a look writes.
##
## Asserted because they fail silently: a prompt that drops the author's words or the "references are style only"
## instruction; a cache key that changes when a comment is re-wrapped; a reroll that replaces instead of adding a
## version; an output resolver that picks up a png from a different run; and a read-only process (a render, a
## probe) that starts jobs or writes the index.
##
## A refine ([method Illustrations.refine]) paints the picture shown again with only the author's words changed: its one
## reference is the file shown (the mirrored copy where flipped), its prompt holds the words and the description whole, a
## painter picked is used this once, and what lands is a new version carrying the words and the look it was made under, its
## description unchanged; a clip, a page, nothing painted, empty words and a read-only session are refused (controls).
## A pop-up is refined on its ground: its reference is its painting as painted, kept beside the cut, and its painter is told
## the ground (control: a page's picture is told of none); with no painting kept, the cut laid on the ground with a margin,
## nothing of it clear (control: the cut's own middle is the drawing).
##
## A picture painted after others (`after`) holds its place in the line while one of them is queued, painting or made ready
## elsewhere, and starts with whichever is painted attached as a model sheet; the one it waits for starts first (CONTROL: a
## picture waiting on nothing is taken in its turn, and said to wait its turn).
##
## A flip is a post-process ([method Illustrations.set_flipped]): the picture served is a mirrored copy written away
## from the app's thread, served only once it is whole; what was made is byte for byte as it was (control: its left is
## still its left); a version is flipped by itself; unflipped, the copy is gone; a clip's every frame is mirrored; a
## deleted version takes its copy; a read-only session refuses.

const I := preload("res://src/format/illustrations.gd")
const G := preload("res://src/agent/image_gen.gd")
const M := preload("res://src/core/manuscript.gd")

var _fails := 0


func _check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		_fails += 1


## Until [param key]'s mirrored copy is written (a guard against a hang, never a measure of the machine).
func _flipped(key: String) -> void:
	var until := Time.get_ticks_msec() + 60000
	while I.flipping(key) and Time.get_ticks_msec() < until:
		I._advance_flips()
		OS.delay_msec(2)


func _init() -> void:
	AgentsHere.register()
	# a library of its own that keeps nothing: the picture style is written whole, whatever the author's library holds
	var lib_was := Library.root
	var hold_was := Library.hold_ms
	Library.root = "user://illustrations_unit_library"
	Library.hold_ms = 1 << 30
	Files.remove_tree(Library.root)
	print("-- prompt")
	var desc := "A gaunt gray wolf detective, one paw raised to his brow as if peering through fog"
	var p: String = I.build_prompt(desc, "full", "ink and wash", 2, "/x/image.png")
	_check(p.contains(desc), "the description goes in verbatim")
	_check(p.contains("/x/image.png"), "the exact save path is named")
	_check(p.contains("ink and wash"), "the style is included")
	_check(p.contains("STYLE REFERENCES ONLY") and p.contains("Do NOT copy their subjects"),
		"references are declared style-only")
	_check(p.contains("PORTRAIT") and p.contains("2:3"), "a full page asks for a portrait plate")
	_check(p.contains("no text") and p.contains("no watermark"), "the prohibitions are always there")
	_check(p.contains("Every real animal the description names is drawn as that animal"),
		"a named animal can still be swapped for a creature from the references")
	var q: String = I.build_prompt(desc, "inline", "", 0, "/x/image.png")
	_check(not q.contains("REFERENCES"), "no reference instruction without references")
	_check(not q.contains("STYLE (") , "no style line without a style")
	_check(q.contains("LANDSCAPE"), "an inline picture asks for a landscape vignette")

	print("-- cache key")
	var k1: String = M.image_key(desc)
	_check(k1 == M.image_key("  A gaunt gray wolf detective, one paw raised\n to his  brow as if peering through fog "),
		"re-wrapping the description keeps the key")
	_check(k1 != M.image_key(desc + " at night"), "an edited description is a new key")
	_check(I.look_signature("ink", ["a/1.png", "b/2.png"]) == I.look_signature(" ink ", ["b/2.png", "a/1.png"]),
		"the look signature ignores reference order and padding")
	_check(I.look_signature("ink", []) != I.look_signature("wash", []), "a style change changes the look")

	print("-- styles per kind")
	I.use_for_test({"style": "old single style"})
	_check(I.style("image") == "old single style" and I.style("sketch") == "",
		"a library from before kinds keeps its one style as the pictures' and none for sketches")
	I.set_style("ballpoint, schematic", "sketch")
	_check(I.style("image") == "old single style" and I.style("sketch") == "ballpoint, schematic",
		"setting the sketch style touched the pictures'")
	_check(I.current_signature("image") != I.current_signature("sketch"), "the two kinds share a signature")
	I.set_look({"style": {"image": "finger-painted", "sketch": "pen"}})
	_check(I.style("image") == "finger-painted" and I.style("sketch") == "pen", "a style map did not set both kinds")
	_check(I.look()["style"] is Dictionary, "the look is not written back as a map")
	I.set_look({"style": "a bare string"})
	_check(I.style("image") == "a bare string" and I.style("sketch") == "",
		"a bare-string style is not the pictures' alone - the block is the WHOLE look")
	var sk: String = I.build_prompt("a flask", "sketch", "pen", 0, "/t.png")
	_check(sk.contains("every sketch") and sk.contains("pen") and not sk.contains("no lettering"),
		"a sketch prompt does not carry its own style, or forbids the labels its description asks for")
	var skf := ProjectSettings.globalize_path("user://illustrations_check_sketch.png")
	Image.create(4, 4, false, Image.FORMAT_RGB8).save_png(skf)
	I._put_entry("skk", {"placement": "sketch", "current": 0, "versions": [{"file": skf, "sig": I.current_signature("sketch")}]})
	I.set_style("finger-painted, different", "image")
	_check(not I.is_stale("skk"), "changing the pictures' style made a sketch stale")
	I.set_style("pen, different", "sketch")
	_check(I.is_stale("skk"), "changing the sketches' style did not make a sketch stale")

	print("-- references per kind, and the chain")
	var rdir := ProjectSettings.globalize_path("user://illustrations_check_refs")
	DirAccess.make_dir_recursive_absolute(rdir)
	var pics: Array = []
	for n in 7:
		var f := rdir.path_join("p%d.png" % n)
		var pimg := Image.create(4, 4, false, Image.FORMAT_RGB8)
		pimg.fill(Color(float(n) / 7.0, 0.5, 0.2))
		pimg.save_png(f)
		pics.append(f)
	var rs := {"refs": [pics[0]]}
	I.use_for_test(rs)
	_check(I.references("image").size() == 1 and I.references("sketch").is_empty(),
		"a library from before kinds lost its references, or gave them to sketches")
	I.add_references([pics[1]], "sketch")
	_check(I.references("sketch").size() == 1 and I.references("image").size() == 1,
		"adding a sketch reference touched the pictures'")
	_check(I.current_signature("sketch") != I.look_signature(I.style("sketch"), []),
		"a sketch reference does not change the sketches' look")
	var lk: Dictionary = I.look()
	_check(lk["references"] is Dictionary and (lk["references"] as Dictionary).has("sketch"),
		"the references are not written back by kind")
	print("-- the painter is the note's Agents card's, never the look's")
	var painter_was := I.painter_choice()
	I.set_look({"painter": "codex", "painter_model": "gpt-image-1", "painter_effort": "high"})
	var lp: Dictionary = I.look()
	_check(not lp.has("painter") and not lp.has("painter_model") and not lp.has("painter_effort"),
		"a look writes a painter back: who paints is the Agents card's (NoteAgents)")
	_check(I.painter_choice() == painter_was, "a look naming a painter changed who paints")
	I.set_look({"painter": "codex"})
	_check(I.references("image").is_empty() and I.references("sketch").is_empty(),
		"a chapter naming no references kept the last chapter's")
	_check(not I.look().has("references") and not I.look().has("style"),
		"an empty look writes empty keys into the document")
	I.set_look({"references": [pics[2]]})
	_check(I.references("image").size() == 1, "a bare reference list is not the pictures'")
	I.set_look({})
	# The chain: seven pictures and a sketch, the first six made.
	var chap: Array = []
	for n in 7:
		chap.append({"key": "c%d" % n, "prompt": "p", "placement": "inline"})
		if n < 6:
			I._put_entry("c%d" % n, {"placement": "inline", "current": 0, "versions": [{"file": pics[n], "sig": ""}]})
	chap.insert(3, {"key": "s0", "prompt": "s", "placement": "sketch"})
	I.set_chapter(chap)
	_check(I.chain_refs("c0").is_empty(), "the first picture has something to be referenced to")
	_check(I.chain_refs("c2") == [pics[0], pics[1]], "picture 3 is not referenced to 1 and 2")
	var last: Array = I.chain_refs("c6")
	_check(last.size() == I.CHAIN_MAX and last[0] == pics[0] and last[last.size() - 1] == pics[5],
		"the chain is not the first plus the most recent, %d at most: %s" % [I.CHAIN_MAX, last])
	_check(I.chain_refs("s0").is_empty(), "a sketch was chained to the pictures")
	var cp: String = I.build_prompt("x", "inline", "", 0, "/t.png", 2)
	_check(cp.contains("EARLIER PICTURES") and not cp.contains("STYLE REFERENCES ONLY"),
		"a chained request is not told its attachments are this book's earlier pictures")
	var bp: String = I.build_prompt("x", "inline", "", 3, "/t.png", 2)
	_check(bp.contains("the first 3 attached images") and bp.contains("the last 2 attached images"),
		"references and the chain together are not told apart by their place in the attachments")
	# A picture's own attachments (the model sheets of who it shows) go between the author's references and the chain.
	var wp: String = I.build_prompt("x", I.PANEL, "", 2, "/t.png", 1, "", "", 3)
	_check(wp.contains("the first 2 attached images") and wp.contains("ON MODEL (the next 3 attached images)")
		and wp.contains("the last 1 attached image") and wp.contains("STORYBOARD PANEL"),
		"a panel's own model sheets are not told apart from the references and the chain")
	_check(not bp.contains("ON MODEL"), "CONTROL: a picture with no attachments of its own is told of model sheets")
	var asked: Dictionary = I.request_of({"key": "p1", "prompt": "x", "placement": I.PANEL, "with": ["/a.png"]})
	_check(asked.get("with", []) == ["/a.png"] and not I.request_of({"key": "p2", "prompt": "x"}).has("with"),
		"a request does not carry the picture's own attachments")
	# A self-referenced kind one at a time until CHAIN_SEED of it are made for the rest to see, then side by side; a kind with
	# its own references runs in parallel.
	I._queue = [{"key": "c1", "placement": "inline"}, {"key": "s0", "placement": "sketch"}]
	I._jobs = {"c0": {"placement": "inline"}}
	_check(I._next_startable() == 1, "a chained picture with fewer than %d of its kind made started beside one" % I.CHAIN_SEED)
	I._queue = [{"key": "c2", "placement": "inline"}, {"key": "s0", "placement": "sketch"}]
	_check(I._next_startable() == 0, "a chained picture with %d of its kind made to see waited (control)" % I.CHAIN_SEED)
	I._queue = [{"key": "c1", "placement": "inline"}, {"key": "s0", "placement": "sketch"}]
	I.add_references([pics[3]], "image")
	_check(I._next_startable() == 1, "static references switched the chain off - they ride together")
	I.set_self_reference(false, "image")
	_check(I._next_startable() == 0, "a kind with self-reference off is held back")
	_check(I.references("image") == [I.references("image")[0]] and I.references("image").size() == 1,
		"the chain leaked into the static references")
	var lk2: Dictionary = I.look()
	_check(lk2["self_reference"] == {"image": false, "sketch": true},
		"the switch is not written for every kind: %s" % [lk2.get("self_reference")])
	I.set_look({})
	_check(I.self_reference("image") and I.self_reference("sketch"),
		"a document naming no switch did not default it on")
	I.set_look({"self_reference": {"sketch": false}})
	_check(I.self_reference("image") and not I.self_reference("sketch"), "the switch is not per kind")
	I._queue = []
	I._jobs = {}

	I.set_look({})
	print("-- reference instructions")
	I.use_for_test({})
	var lk3: Dictionary = I.look()
	_check((lk3["reference_prompt"] as Dictionary).has("image") and (lk3["reference_prompt"] as Dictionary).has("sketch")
		and (lk3["self_reference_prompt"] as Dictionary).has("sketch"),
		"the reference instructions are not written out, by kind, for the author to edit")
	var sig0: String = I.current_signature("image")
	I.set_look(lk3)
	_check(I.current_signature("image") == sig0, "writing the default instructions back made the pictures stale")
	I.set_look({"reference_prompt": {"image": "Copy the palette only."}})
	_check(I.ref_prompt("references", "image") == "Copy the palette only."
		and I.ref_prompt("references", "sketch") == I.ref_default("references", "sketch"),
		"an edited instruction did not land on its own kind alone")
	_check(I.current_signature("image") != sig0, "an edited instruction did not change the look")
	_check(I.current_signature("sketch") == I.look_signature("", []),
		"editing the pictures' instruction touched the sketches' look")
	var rp: String = I.build_prompt("x", "inline", "", 2, "/t.png", 1, I.ref_prompt("references", "image"),
		I.ref_prompt("self_reference", "image"))
	_check(rp.contains("REFERENCES (the first 2 attached images): Copy the palette only.")
		and rp.contains("EARLIER PICTURES (the last 1 attached image):"),
		"the author's instruction does not reach the request with its attachments named")
	I.set_look({})
	_check(I.ref_prompt("references", "image") == I.ref_default("references", "image"),
		"a chapter naming no instruction kept the last chapter's")

	print("-- versions")
	var store := {}
	I.use_for_test(store)
	var dir := ProjectSettings.globalize_path("user://illustrations_unit")
	DirAccess.make_dir_recursive_absolute(dir)
	var img := Image.create(8, 8, false, Image.FORMAT_RGB8)
	var files: Array = []
	for n in 2:
		var f := dir.path_join("v%d.png" % n)
		img.fill(Color(n, 0, 0))
		img.save_png(f)
		files.append(f)
	I._put_entry(k1, {"prompt": desc, "placement": "full", "current": 1, "versions": [
		{"file": files[0], "sig": I.current_signature()},
		{"file": files[1], "sig": "other"}]})
	_check(I.path_for(k1) == files[1], "the chosen version is served")
	_check(I.is_stale(k1), "a version made under another look is stale")
	I.select_version(k1, 0)
	_check(I.path_for(k1) == files[0] and not I.is_stale(k1), "stepping back selects the earlier version")
	_check(I.versions(k1).size() == 2, "selecting keeps every version")
	_check(I.path_for("nope") == "" and I.status("nope") == "missing", "an unknown key is missing, not an error")
	_check(I.status(k1) == "ready", "a key with a version is ready")

	print("-- landing a job")
	var fake := {"key": k1, "gen": G.make("codex"), "target": files[1], "sig": "s",
		"backend": "codex", "description": desc, "placement": "full"}
	var rev: int = I.revision
	I._land(k1, fake)
	I.settle_landings()
	_check(I.versions(k1).size() == 3, "a reroll ADDS a version")
	_check(I.current_index(k1) == 2, "...and selects it")
	_check(I.revision > rev, "...and bumps the revision")
	_check(I.sent_of(k1).is_empty(), "CONTROL: a version landed without what was sent has none")

	print("-- a guide, and what was sent")
	var guided: Dictionary = I.request_of({"key": k1, "prompt": desc, "placement": "sheet", "guide": files[0],
		"guide_text": "PAINT OVER THE FIGURES"})
	_check(String(guided.get("guide", "")) == files[0] and String(guided.get("guide_text", "")) == "PAINT OVER THE FIGURES"
		and not I.request_of({"key": k1, "prompt": desc}).has("guide"),
			"a request carries its guide and its words (control: none)")
	var gp: String = I.build_prompt("x", "sheet", "", 0, "/t.png", 0, "", "", 1, "", 1, "OVER THESE")
	_check(gp.contains("ON MODEL (the first 1 attached image)") and gp.contains("GUIDE (the last 1 attached image): OVER THESE"),
		"a guide is told last, apart from the model sheets")
	_check(not wp.contains("GUIDE"), "CONTROL: a picture with no guide is told of none")
	var gj: Dictionary = I.job_of(guided)
	var roles: Array = ((gj["sent"] as Dictionary)["refs"] as Array).map(func(r: Dictionary) -> String: return String(r["as"]))
	_check(String((gj["refs"] as Array).back()) == ProjectSettings.globalize_path(files[0]) and roles.back() == "guide"
		and String(gj["prompt"]).contains("PAINT OVER THE FIGURES"), "a guide is attached last and named so: %s" % [roles])
	gj["target"] = files[1]
	var had: int = I.versions(k1).size()
	I._land(k1, gj)
	I.settle_landings()
	var kept_sent: Dictionary = I.sent_of(k1)
	var copied := String(((kept_sent.get("refs", [{}]) as Array).back() as Dictionary).get("path", ""))
	var landed := String((I.versions(k1)[I.current_index(k1)] as Dictionary)["file"])
	_check(I.versions(k1).size() == had + 1 and String(kept_sent.get("prompt", "")) == String(gj["prompt"])
		and copied.begins_with(ProjectSettings.globalize_path(landed).get_basename() + ".sent_")
			and FileAccess.file_exists(copied),
		"what was sent is kept with the version it made, a picture from outside the library copied beside it: %s" % copied)
	_check(not (I.versions(k1)[I.current_index(k1)] as Dictionary).has("sent"), "...beside it, never in the index")
	# a model sheet named: its painter is told whose each is, and that the sheet is right where the words differ
	var named: Dictionary = I.job_of(I.request_of({"key": "named_panel", "prompt": desc, "placement": I.PANEL, "after": [k1],
		"names": {k1: "Wren: turnaround"}}))
	var unnamed: Dictionary = I.job_of(I.request_of({"key": "named_panel", "prompt": desc, "placement": I.PANEL,
		"after": [k1]}))
	_check(String(named["prompt"]).contains("1. Wren: turnaround") and String(named["prompt"]).contains("the sheet is right"),
		"each model sheet attached is named in order, the sheet right over the words")
	_check(not String(unnamed["prompt"]).contains("In the order they are attached")
		and String(unnamed["prompt"]).contains("ON MODEL"), "CONTROL: sheets with no names are told as sheets alone")
	I.delete_version(k1, I.current_index(k1))
	_check(not FileAccess.file_exists(copied) and not FileAccess.file_exists(
		ProjectSettings.globalize_path(landed).get_basename() + ".sent.json"), "a deleted version takes what was sent with it")

	print("-- painted after")
	I.set_self_reference(false, "image")
	var after_req := I.request_of({"key": "faces_1", "prompt": "x", "placement": "sheet", "after": [k1]})
	_check(after_req.get("after", []) == [k1], "a request carries what it is painted after")
	I._queue = [after_req, {"key": k1, "prompt": "x", "placement": "sheet"}]
	_check(I._next_startable() == 1, "a picture waits for one it is painted after, which starts first")
	_check(I.activity("faces_1") == "waiting for the pictures it is painted after" and I.activity(k1) == "waiting its turn",
		"...and says what it waits for: %s; CONTROL: the other waits its turn" % I.activity("faces_1"))
	I._queue = [{"key": "free_1", "prompt": "x", "placement": "sheet"}, {"key": k1, "prompt": "x", "placement": "sheet"}]
	_check(I._next_startable() == 0, "CONTROL: a picture waiting on nothing is taken in its turn")
	I._queue = [after_req]
	I._jobs = {k1: {"placement": "sheet"}}
	_check(I._next_startable() == -1, "...while the one it is painted after is painting")
	I._jobs = {}
	I.making_ready(k1, true)
	_check(I._next_startable() == -1, "...while it is made ready elsewhere")
	I.making_ready(k1, false)
	_check(I._next_startable() == 0, "...and starts once it is not")
	var aj: Dictionary = I.job_of(after_req)
	var a_roles: Array = ((aj["sent"] as Dictionary)["refs"] as Array).map(func(r: Dictionary) -> String: return String(r["as"]))
	_check((aj["refs"] as Array).has(ProjectSettings.globalize_path(I.path_for(k1))) and a_roles.has("model"),
		"it starts with the one it is painted after attached as a model sheet: %s" % [a_roles])
	I._queue = []
	I.set_self_reference(true, "image")

	print("-- refining")
	var ask := "the left hand is a left hand"
	var rq: Dictionary = I.refine_request({"key": k1, "prompt": desc, "placement": "full"}, ask,
		{"agent": "grok", "model": "m", "effort": ""})
	var shown: String = I.path_for(k1)
	if rq.has("error") and String(rq["error"]).ends_with("not installed"):
		print("  (grok is not installed here: the request's shape is checked with the note's painter)")
		rq = I.refine_request({"key": k1, "prompt": desc, "placement": "full"}, ask)
	if rq.has("error") and String(rq["error"]).ends_with("not installed"):
		print("  (no painter is installed here: the request is built by hand)")
		rq = {"key": k1, "prompt": desc, "placement": "full", "refine": ask, "from": shown, "sig": "s"}
	_check(not rq.has("error") and String(rq["from"]) == shown and String(rq["refine"]) == ask,
		"a refine is made from the picture shown, with the author's words")
	var rj: Dictionary = I.job_of(rq)
	_check(rj["refs"] == [shown], "a refine's one reference is the picture it is made from")
	var askp := String(rj["prompt"])
	_check(askp.contains(ask) and askp.contains(desc) and askp.contains(String(rj["target"])) and not askp.contains("{{"),
		"a refine's prompt holds the words, the description and the save path, whole")
	var newp := String(I.job_of({"key": k1, "prompt": desc, "placement": "full"})["prompt"])
	_check(newp.contains("THE PICTURE (") and not askp.contains("THE PICTURE ("),
		"...and not a new picture's prompt (control: that one is)")
	if rq.has("painter"):
		_check(String(rj["backend"]) == "grok" and String(rj["model"]) == "m", "a painter picked paints it this once")
	var rn: int = I.versions(k1).size()
	rj["target"] = files[0]
	I._land(k1, rj)
	I.settle_landings()
	var rv2: Dictionary = I.versions(k1)[I.current_index(k1)]
	_check(I.versions(k1).size() == rn + 1 and String(rv2.get("refined", "")) == ask,
		"a refine lands as a new version, its words kept")
	_check(String(rv2.get("sig", "")) == String(rq["sig"]) and String(I.entry(k1)["prompt"]) == desc,
		"...made under the look it came from, its description unchanged")
	var ask2 := "the sky a shade darker"
	var rq2: Dictionary = rq.duplicate()
	rq2["refine"] = ask2
	var again := String(I.job_of(rq2)["prompt"])
	_check(again.contains(ask2) and not again.contains(ask) and again.contains(desc),
		"refined again, the painter is told this ask alone, never the one before it (its words are the description's, unchanged)")
	_check(I.refine_request({"key": k1, "prompt": desc, "clip": "a.webm"}, ask).has("error"), "a clip is not refined")
	_check(I.refine_request({"key": k1, "prompt": desc, "url": "x.example"}, ask).has("error"), "a page is not refined")
	_check(I.refine_request({"key": "nope", "prompt": desc}, ask).has("error"), "nothing painted is not refined")
	_check(I.refine_request({"key": k1, "prompt": desc}, "  ").has("error"), "empty words are not a refine")

	print("-- refining a pop-up")
	# a cut-out: clear round a red square, its painting on the ground kept beside it
	var cut := Image.create_empty(40, 60, false, Image.FORMAT_RGBA8)
	cut.fill(Color(0, 0, 0, 0))
	cut.fill_rect(Rect2i(10, 10, 20, 40), Color(1, 0, 0, 1))
	var cut_file := dir.path_join("pop_v001.png")
	cut.save_png(cut_file)
	var painted_file := dir.path_join("pop_v001.painted.png")
	img.save_png(painted_file)
	var kp := "0123456789abcdef"
	I._put_entry(kp, {"prompt": "a red post", "placement": "popup", "current": 0,
		"versions": [{"file": cut_file, "sig": I.current_signature()}]})
	var pop := {"key": kp, "prompt": "a red post", "placement": "popup"}
	var pq: Dictionary = I.refine_request(pop, ask)
	if pq.has("error") and String(pq["error"]).ends_with("not installed"):
		print("  (no painter is installed here: the pop-up's requests are built by hand)")
		pq = {"key": kp, "prompt": "a red post", "placement": "popup", "refine": ask, "from": painted_file, "sig": "s"}
	_check(not pq.has("error") and String(pq["from"]) == painted_file and not pq.has("lay"),
		"a pop-up is refined from its painting on its ground, not the cut shown: %s" % str(pq.get("from", pq)))
	var pj: Dictionary = I.job_of(pq)
	_check(pj["refs"] == [painted_file] and String(pj["prompt"]).contains("#FF00FF") and not askp.contains("#FF00FF"),
		"...and its painter is told the ground it stands on (control: a page's picture is told of none)")
	# with no painting kept, the cut is laid on the ground for the painter
	Files.remove(painted_file)
	var lq: Dictionary = I.refine_request(pop, ask)
	if lq.has("error") and String(lq["error"]).ends_with("not installed"):
		lq = {"key": kp, "prompt": "a red post", "placement": "popup", "refine": ask, "from": cut_file, "sig": "s", "lay": true}
	_check(not lq.has("error") and bool(lq.get("lay", false)) and String(lq["from"]) == cut_file,
		"a cut-out with no painting kept is laid on its ground: %s" % str(lq))
	var lj: Dictionary = I.job_of(lq)
	var laid := Image.new()
	var laid_file := String((lj["refs"] as Array)[0])
	_check(laid_file != cut_file and laid.load(laid_file) == OK, "the cut laid on its ground is not there (%s)" % laid_file)
	if not laid.is_empty():
		var mid := laid.get_pixel(laid.get_width() / 2, laid.get_height() / 2)
		var corner := laid.get_pixel(1, 1)
		var beside := laid.get_pixel(laid.get_width() / 2 - 14, laid.get_height() / 2)
		_check(laid.get_width() > cut.get_width() + 8 and laid.get_height() > cut.get_height() + 8
			and laid.detect_alpha() == Image.ALPHA_NONE,
			"the ground leaves no margin round the cut, or the picture laid is still clear: %s" % str(laid.get_size()))
		_check(corner.is_equal_approx(I.GROUND) and beside.is_equal_approx(I.GROUND) and mid.is_equal_approx(Color(1, 0, 0)),
			"what was clear is the ground and what was drawn is the drawing (control: the cut's middle is red): %s %s %s"
				% [corner, beside, mid])
	Files.remove_tree(String(lj["dir"]))

	print("-- output resolution")
	var home := dir.path_join("codex_home")
	var tid := "01test-thread"
	var gdir := home.path_join("generated_images").path_join(tid)
	DirAccess.make_dir_recursive_absolute(gdir)
	img.save_png(gdir.path_join("exec-a.png"))
	var ev := dir.path_join("events.jsonl")
	var fa := FileAccess.open(ev, FileAccess.WRITE)
	fa.store_string('{"type":"thread.started","thread_id":"%s"}\nnot json\n' % tid
		+ '{"type":"item.completed","item":{"type":"agent_message","text":"saved it"}}\n')
	fa.close()
	OS.set_environment("CODEX_HOME", home)
	var cx := G.make("codex")
	_check(G.Codex.thread_id(ev) == tid, "the thread id is read from the event log")
	_check(G.Codex.last_message(ev) == "saved it", "the agent's last words are kept for errors")
	var job := {"events": ev, "target": dir.path_join("absent.png"), "started": 0}
	_check(cx.resolve(job) == gdir.path_join("exec-a.png"), "no copy at the target: fall back to the thread's own png")
	job["target"] = files[0]
	_check(cx.resolve(job) == files[0], "the requested target wins when it exists")
	job["target"] = dir.path_join("absent.png")
	job["started"] = int(Time.get_unix_time_from_system()) + 100
	_check(cx.resolve(job) == "", "a png older than the job is never taken")

	print("-- deleting")
	var dk := "delk"
	var dfiles: Array = []
	for n in 3:
		var f := ProjectSettings.globalize_path("user://illustrations_test").path_join(dk).path_join("v%03d.png" % (n + 1))
		DirAccess.make_dir_recursive_absolute(f.get_base_dir())
		img.save_png(f)
		dfiles.append(f)
	I._put_entry(dk, {"placement": "inline", "current": 2, "versions": [
		{"file": dfiles[0], "sig": ""}, {"file": dfiles[1], "sig": ""}, {"file": dfiles[2], "sig": ""}]})
	var rv: int = I.revision
	_check(I.delete_version(dk, 2), "deleting the current version refused")
	_check(not FileAccess.file_exists(dfiles[2]), "the deleted version's file is still on disk")
	_check(I.path_for(dk) == dfiles[1] and I.versions(dk).size() == 2,
		"deleting the current version did not fall back to the one before it")
	_check(I.revision > rv, "a delete did not tell the pages to redraw")
	var land := {"key": dk, "gen": G.make("codex"), "target": files[0], "sig": "s",
		"backend": "codex", "description": "d", "placement": "inline"}
	# v001 goes too, leaving v002 - the name "count plus one" gives the next picture. A job landing now must not
	# overwrite it.
	I.delete_version(dk, 0)
	var before := FileAccess.get_file_as_bytes(dfiles[1])
	I._land(dk, land)
	I.settle_landings()
	_check(FileAccess.get_file_as_bytes(dfiles[1]) == before and I.versions(dk).size() == 2,
		"a picture landing after a delete overwrote a version that still exists")
	I.delete_version(dk, 0)
	I.delete_version(dk, 0)
	_check(I.path_for(dk) == "" and I.status(dk) == "missing", "deleting every version did not leave it missing")
	_check(not I.delete_version(dk, 0), "deleting from nothing claimed to delete something")

	print("-- importing from disk")
	var ik := "impk"
	var src := dir.path_join("from_disk.jpg")
	img.fill(Color(0, 0, 1))
	img.save_jpg(src)
	var ir: int = I.revision
	_check(I.import_file({"key": ik, "prompt": "a picture from the book", "placement": "inline"}, src) == "",
		"importing a picture from disk failed")
	var got: String = I.path_for(ik)
	_check(not got.is_empty() and got.ends_with(".png") and got != src,
		"an import is a library version of its own (a png), not a link to the source")
	_check(I.is_imported(ik) and not I.is_stale(ik), "an import is marked imported and never stale")
	_check(I.revision > ir and I.status(ik) == "ready", "an import tells the pages to redraw")
	I._land(ik, {"key": ik, "gen": G.make("codex"), "target": files[0], "sig": "s", "backend": "codex",
		"description": "a picture from the book", "placement": "inline"})
	I.settle_landings()
	_check(I.versions(ik).size() == 2 and not I.is_imported(ik), "a painted version after an import is just another version")
	I.select_version(ik, 0)
	_check(I.is_imported(ik), "...and stepping back reaches the import")
	_check(I.import_file({"key": ik}, dir.path_join("nothing-here.png")) != "", "a file that is not there is refused")

	print("-- flipped")
	var fk := "flipk"
	var halves := Image.create(8, 4, false, Image.FORMAT_RGB8)
	halves.fill_rect(Rect2i(0, 0, 4, 4), Color(1, 0, 0))
	halves.fill_rect(Rect2i(4, 0, 4, 4), Color(0, 0, 1))
	var hsrc := dir.path_join("halves.png")
	halves.save_png(hsrc)
	var fim := {"key": fk, "prompt": "red on the left, blue on the right", "placement": "inline"}
	I.import_file(fim, hsrc)
	var plain: String = I.path_for(fk)
	var plain_bytes := FileAccess.get_file_as_bytes(plain)
	var fr: int = I.revision
	_check(I.set_flipped(fk, true) == "" and I.flipping(fk) and not I.is_flipped(fk) and I.path_for(fk) == plain,
		"a flip asked for is served as made until its copy is written")
	_flipped(fk)
	var mirror: String = I.path_for(fk)
	var seen := Image.load_from_file(mirror)
	_check(I.is_flipped(fk) and mirror != plain and seen != null and seen.get_pixel(0, 0).b > 0.9 and seen.get_pixel(7, 0).r
		> 0.9,
		"flipped, the picture served is mirrored left to right")
	_check(FileAccess.get_file_as_bytes(plain) == plain_bytes and Image.load_from_file(plain).get_pixel(0, 0).r > 0.9,
		"...and what was made is kept as it was (the control: its left is still red)")
	_check(I.revision > fr, "...and the pages are told to redraw")
	I.import_file(fim, hsrc)
	_check(I.versions(fk).size() == 2 and not I.is_flipped(fk), "a version is flipped by itself: the next one is as made")
	I.select_version(fk, 0)
	_check(I.is_flipped(fk) and I.path_for(fk) == mirror, "...and stepping back reaches the flipped one")
	_check(I.set_flipped(fk, false) == "" and not I.is_flipped(fk) and I.path_for(fk) == plain
		and not FileAccess.file_exists(mirror),
		"unflipped, it is served as made and the copy is gone")
	I.set_flipped(fk, true)
	_flipped(fk)
	_check(I.is_flipped(fk) and I.delete_version(fk, 0) and not FileAccess.file_exists(mirror)
		and not FileAccess.file_exists(plain)
		and not I.is_flipped(fk), "deleting a flipped version takes its copy too")
	# a clip: a painted loop whose every cell is red on the left
	var ck := "flipclip"
	var cells: Vector2i = I.LOOP_CELLS
	var sheet := Image.create(1536, 1024, false, Image.FORMAT_RGB8)
	var cw := 1536 / cells.x
	var ch := 1024 / cells.y
	for n in cells.x * cells.y:
		sheet.fill_rect(Rect2i((n % cells.x) * cw, (n / cells.x) * ch, cw / 2, ch), Color(1, 0, 0))
		sheet.fill_rect(Rect2i((n % cells.x) * cw + cw / 2, (n / cells.x) * ch, cw / 2, ch), Color(0, 0, 1))
	I._keep_loop(ck, sheet, {"sig": "", "backend": "test", "description": "a loop"})
	var made: Dictionary = I.clip_of(ck)
	I.set_flipped(ck, true)
	_flipped(ck)
	var turned: Dictionary = I.clip_of(ck)
	var every := int(turned.get("frames", 0)) == cells.x * cells.y and String(turned.get("dir", "")) \
		!= String(made.get("dir", ""))
	for n in int(turned.get("frames", 0)):
		var frame := Image.load_from_file(I.clip_frame(turned, n))
		every = every and frame != null and frame.get_pixel(2, 2).b > 0.6 and frame.get_pixel(frame.get_width() - 3, 2).r > 0.6
	var was := Image.load_from_file(I.clip_frame(made, 0))
	_check(every and I.path_for(ck) == I.clip_frame(turned, 0) and was != null and was.get_pixel(2, 2).r > 0.6,
		"a clip flipped plays every frame mirrored, its still the first of them (the control: the frames made are as they were)")
	_check(I.delete_version(ck, 0) and not DirAccess.dir_exists_absolute(String(made.get("dir", ""))),
		"deleting a flipped clip takes its whole folder")

	print("-- read-only")
	var ro := {}
	I.use_for_test(ro, true)
	_check(I.generate({"key": "k", "prompt": "a cat", "placement": "inline"}) != "",
		"a read-only session refuses to generate")
	_check(I.busy() == 0, "...and queues nothing")
	I.set_style("changed")
	I.add_references([files[0]])
	_check(I.import_file({"key": "k"}, files[0]) != "", "a read-only session refuses an import")
	_check(I.set_flipped(ik, true) != "" and not I.flipping(ik), "a read-only session refuses a flip")
	_check(I.refine({"key": ik, "prompt": "a picture from the book", "placement": "inline"}, "bluer") != "" and I.busy() == 0,
		"a read-only session refuses a refine")
	_check(ro.is_empty(), "...and writes nothing")

	Files.remove_tree(Library.root)
	Library.root = lib_was
	Library.hold_ms = hold_was
	print("illustrations_unit: %s" % ("PASS" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)
