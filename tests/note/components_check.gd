extends SceneTree

## components_check - the registry, the capability table, and what a note is made of
## ("Composition, not templates").
##
##   godot --headless --path . --script tests/note/components_check.gd
##
## The registry holds together: every component is of a known family, asks only for capabilities the table has, brings only
## components that exist, names only slots and workspaces that exist, and keeps a block no other keeps. Each family's color is far
## from the next one's, so two cards one after the other are never one color.
##
## A note is what its components make it, with no list of kinds of note. Which workspace runs a note is read off what
## is attached, and a component another brings gives way to the one that brings it (Table brings a Voice, and its
## workspace runs the show). Two-sided: the same voice without Table is a reading.
##
## Slots: a note has one clock and one presentation. A second clock is refused with a sentence naming the one in the
## way (a Cartoon on a note a Voice reads) - and lit again once what held the slot is gone. A Sound takes no slot: beside a
## Voice it holds the note's sound effects alone ([method SoundCard.clock_elsewhere]). A table show brings its Format,
## whose formats are Table's, so it is never refused one; Table is refused beside an Actor, whose room that Format would take
## (the control).
##
## Everything attached comes off: what "+" attaches, detach removes - the same blocks, and with a Format the
## illustrations that only come with it. Two refusals, each with its reason: the text is the note, and a Voice stays
## while the Table that brings it does. A note's old `picture:`, `letter:` or `dispatch:` block moves into the one
## `format:` where it stood (controls: none of them, or a `format:` already, and the note is itself).
##
## The table answers for the platform, two-sided: on this desktop every capability but the agents' is possible; asked
## as Android (`Deps.platform_override`), only the text is - every other component is impossible, with a reason, "+"
## offers nothing, and Subprocess starts nothing.
##
## "+" grays what is not ready, with the reason: an agent made missing in `Deps._resolved` (the cache a launch reads,
## never a seam) grays the Table component and its tooltip says why; a component already attached is not offered
## again. A Look on a note with no format is grayed and says to attach a Format first (two-sided: with a song and a
## Format it is lit); so is YouTube, which needs a picture and a sound. What "+" offers is derived: every component
## that is attached by itself.
##
## A note's components are read off its blocks; a storyboard is none of them (a note shown in a format keeps its own in its
## folder), and an old `scenes:` block attaches nothing. A note with only a song is not offered the media that show a reading; a
## format's own rows are a card's script, and only the formats that cut scenes use Scene hold and Flourishes (the control: never a
## tablet).

## The programs every agent resolves - the same list splash_agents_check hides.
const AGENT_PROGRAMS := ["claude", "codex", "grok", "aws", "muse"]

var _fails: Array = []


func _initialize() -> void:
	_run.call_deferred()


## Deferred, not in _initialize: the card scripts a row names (`script`) name autoloads, which resolve only once the
## tree is up; loaded any earlier, each fails to compile.
func _run() -> void:
	await process_frame
	_registry()
	_composition()
	_slots()
	_hosted()
	_detach()
	_desktop()
	_android()
	_menu()
	if _fails.is_empty():
		print("components_check: ALL OK")
		quit(0)
		return
	print("components_check: %d FAILURE(S)" % _fails.size())
	for f: Variant in _fails:
		print("   ", f)
	quit(1)


## A Table note takes a Sound card (its sound effects beside the voice reading its episodes); the control: a card the Table panel
## shows none of (an Actor) is still refused, saying why.
func _hosted() -> void:
	var table := ["copies", "table", "voice", "format"]
	_ok(Components.host_note("sound", table).is_empty(), "a Table note can take a Sound card: %s"
		% Components.host_note("sound", table))
	_ok(not Components.host_note("actor", table).is_empty(), "control: one the Table panel shows none of is refused, saying why")


func _ok(cond: bool, msg: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + msg)
	if not cond:
		_fails.append(msg)


func _registry() -> void:
	print("-- the registry")
	_ok(Capabilities.agents_of("writer").is_empty() and not Components.impossible("agents").is_empty(),
		"control: with nobody registered a role has no agents, and no Agents card is offered")
	AgentsHere.register()
	_ok(Components.impossible("agents").is_empty(), "registered, the Agents card is")
	for cap: Variant in Capabilities.TABLE:
		var role := String((Capabilities.TABLE[cap] as Dictionary).get("role", ""))
		_ok(role.is_empty() or not Capabilities.agents_of(role).is_empty(),
			"%s: its role '%s' has a registry" % [cap, role])
	# a card any panel can show is named by path (the registry is under every card): each row loads,
	# answers the card contract, and the rows that name one are exactly the keys panels build
	var scripted: Array = []
	for k: Variant in Components.REGISTRY:
		var path := String((Components.REGISTRY[k] as Dictionary).get("script", ""))
		if path.is_empty():
			continue
		scripted.append(k)
		var card := load(path) as GDScript
		var block := String((Components.REGISTRY[k] as Dictionary)["block"])
		var own: Variant = card.get_script_constant_map().get("KEY") if card != null else null
		# a card declared in data (`data/cards/<key>.json`, the view FacetCard draws) is told its key, the row's: its declaration
		# names the facet it draws
		var declared := own == null and block == String(k) and Data.keys("cards").has(block) \
			and Facets.all().has(String(Data.read("cards", block).get("facet", "")))
		# ...and so is the episodes' card: the pipeline it works is the row's (`data/pipelines/<key>.json`)
		var worked := own == null and block == String(k) and path.ends_with("/episodes_card.gd") \
			and Data.keys("pipelines").has(block)
		_ok(card != null and (own == block or declared or worked),
			"%s: its card's script loads, and its KEY (or its declaration in data/cards/, or its pipeline) is the row's block"
				% k)
		var has := {}
		if card != null:
			for m in card.get_script_method_list():
				has[String(m["name"])] = true
		_ok(has.has("for_note") and has.has("capture") and has.has("apply"),
			"%s: its card answers for_note, capture and apply" % k)
	# NoteCards by path, not by name: naming it compiles it with this test, before the autoloads
	# the panel kit names exist
	var note_cards := load("res://src/ui/note_cards.gd") as GDScript
	var keys: Array = (note_cards.get_script_constant_map()["KEYS"] as Array).duplicate()
	keys.sort()
	scripted.sort()
	_ok(keys == scripted, "the cards a panel builds are the rows that name a script (%s / %s)" % [keys, scripted])
	var none: Control = note_cards.call("make", "no-such-component")
	_ok(none.get_child_count() == 0, "CONTROL: a component with no row gets an empty card, and says so")
	none.free()
	# two cards standing one after the other are never one color: each family's hue far from the next's
	var near := ""
	var last_hue := -1.0
	var last_fam := ""
	for f: StringName in Components.FAMILIES:
		var hue := float((Components.FAMILIES[f] as Dictionary)["hue"])
		if hue < 0.0:
			continue
		if last_hue >= 0.0 and absf(angle_difference(deg_to_rad(hue), deg_to_rad(last_hue))) < deg_to_rad(35.0):
			near += " %s/%s" % [last_fam, f]
		last_hue = hue
		last_fam = String(f)
	_ok(near.is_empty(), "each family's color is far from the next one's (too near:%s)" % near)
	# ...and so on a panel, its cards in the order they stand
	var stood: Array = note_cards.get_script_constant_map()["KEYS"]
	for space: String in Components.WORKSPACES:
		var hosts: Array = (Components.WORKSPACES[space] as Dictionary).get("hosts", [])
		var shown: Array = stood.filter(func(k: String) -> bool: return hosts.has(k) or k == "youtube")
		_ok(hosts.is_empty() or _twins(shown).is_empty(), "%s: no card is the color of the next (%s)" % [space, _twins(shown)])
	_ok(_twins(["look", "youtube", "youtube"]).size() == 1, "CONTROL: two of one color side by side are found")
	var view := Components.attach_blocks("view")
	_ok(view == {"view": {}} and Components.attached_of(view).has("view"), "a View is attached by itself, so its card has a ×")
	var blocks := {}
	for k: Variant in Components.REGISTRY:
		var row: Dictionary = Components.REGISTRY[k]
		_ok(Components.FAMILIES.has(row["family"]), "%s: family '%s' is known" % [k, row["family"]])
		for c: Variant in row["capabilities"]:
			_ok(Capabilities.TABLE.has(c), "%s: capability '%s' is in the table" % [k, c])
		for r: Variant in row["requires"]:
			_ok(Components.REGISTRY.has(r), "%s: brings '%s', which exists" % [k, r])
		for slot: Variant in row["slots"]:
			_ok(Components.SLOTS.has(slot), "%s: its slot '%s' is one there is" % [k, slot])
		var ws := String(row["workspace"])
		_ok(ws.is_empty() or Components.WORKSPACES.has(ws), "%s: its workspace '%s' is one there is" % [k, ws])
		var b := String(row["block"])
		if not b.is_empty():
			_ok(not blocks.has(b), "%s: its block '%s' is its own (also %s)" % [k, b, blocks.get(b, "-")])
			blocks[b] = k
		# what "+" writes for a component is in a block that is its own, or of what comes only with it
		for written: Variant in Components.attach_blocks(k):
			_ok(written == b or Components.blocks_of(k).has(written),
				"%s: attaching it writes its own block, or one of what comes with it ('%s', not '%s')" % [k, b, written])
	# the blocks the panels keep are the components' blocks
	for b: Variant in ["voice", "format", "illustrations", "look", "bookends", "table", "sound", "clip", "youtube"]:
		_ok(blocks.has(b), "the document block '%s' belongs to a component" % b)
	_ok(not blocks.has("synthesis"), "no component keeps a synthesis: block - the formant voice is a Voice's")
	_ok(not blocks.has("scenes"), "the control: no component keeps a scenes: block (a storyboard is kept in the note's folder)")
	_ok(not (Components as Script).get_script_constant_map().has("TEMPLATES"), "there is no table of kinds of note")
	_ok(Components.unmet(["copies", "voice"]).is_empty(), "text + voice needs nothing more")
	_ok(Components.unmet(["voice"]) == ["text"], "a voice alone needs a text (%s)" % str(Components.unmet(["voice"])))
	_ok(Components.with_required(["table"]).has("voice"), "Table brings a voice with it")
	var song_media := Format.offered(["audio"])
	_ok(song_media.has("auto") and song_media.has("full") and song_media.has("comic")
		and not song_media.has("book") and not song_media.has("notebook") and not song_media.has("tablet")
		and not song_media.has("letter") and not song_media.has("dispatch")
		and not song_media.has("table"), "a song alone is offered the media that need nothing more (%s)" % str(song_media))
	_ok(Format.offered(["audio", "reading"]).has("tablet") and Format.offered(["audio", "reading"]).has("letter")
		and Format.offered(["audio", "reading"]).has("dispatch") and not Format.offered(["audio", "reading"]).has("table"),
		"a reading is offered every pickable format, the Letter and the Dispatch desk among them")
	# A format's own rows are a script the Format card loads (by path), and a format's `uses` are the card's own groups
	for k: Variant in Format.REGISTRY:
		var own := String(Registry.field(Format.REGISTRY, k, "card", ""))
		_ok(own.is_empty() or (load(own) is GDScript and (load(own) as GDScript).get_script_method_list().any(
			func(m: Dictionary) -> bool: return String(m["name"]) == "for_note")), "%s: its own rows, where it has them, are a card's script (%s)" % [k, own])
		for tag: Variant in Registry.field(Format.REGISTRY, k, "uses", []) as Array:
			_ok(String(tag) in ["scenes", "camera", "films", "illustrations", "handwriting", "ink", "opening"],
				"%s: it uses '%s', a group some card shows" % [k, tag])
	_ok(Format.uses("full", "scenes") and Format.uses("comic", "scenes") and not Format.uses("tablet", "scenes")
		and not Format.uses("book", "scenes") and not Format.uses("letter", "scenes"),
		"Scene hold and Flourishes are the formats' that cut scenes - never a tablet's, a novel's or a letter's (the control)")
	_ok(not Format.takes_settings("auto") and Format.takes_settings("full"), "Auto takes no settings; Full frame does")


func _composition() -> void:
	print("-- a note is what its components make it")
	_ok(Components.attached_of({}) == ["copies"], "a new note is its text and nothing else")
	_ok(Components.workspace_of(["copies"]) == "note", "...and opens in the note's own panel")
	var cases := [
		[{"sound": {"source": "composed"}}, "note", "a sound"],
		[{"song": {"path": ""}}, "note", "a song written before Sound (its old block)"],
		[{"sound": {"source": "file", "path": ""}, "format": {"use": "auto"}}, "note", "a sound and a Format"],
		[{"sound": {}, "format": {}, "look": {}}, "note", "a sound, a Format and a Look"],
		[{"voice": {}}, "reading", "a voice"],
		[{"voice": {}, "format": {}, "look": {}}, "reading", "a voice with a format and a look"],
		[{"synthesis": {}}, "note", "a block no component keeps (the old voice lab's): words alone"],
		[{"clip": {"path": ""}}, "clip", "a clip"],
		[{"table": {}}, "table", "a show of cards"],
		[{"table": {}, "voice": {}, "look": {}}, "table", "a show of cards with its voice written down"],
	]
	for c: Variant in cases:
		var ws := Components.workspace_of(Components.attached_of(c[0]))
		_ok(ws == String(c[1]), "%s runs in the '%s' workspace (%s)" % [c[2], c[1], ws])
	# two-sided: it is Cards that takes the voice's note from the reading, not the voice's absence
	_ok(Components.workspace_of(["copies", "voice"]) == "reading" and Components.workspace_of(["copies", "voice", "table"])
		== "table",
		"the same voice is a reading alone, and a show's with the Cards that bring it")
	for w: Variant in Components.WORKSPACES:
		if w == "note":
			continue
		var named := false
		for k: Variant in Components.REGISTRY:
			named = named or String(Components.REGISTRY[k]["workspace"]) == w
		_ok(named, "the '%s' workspace is some component's" % w)
	# a storyboard is no component: a note shown in a format keeps one in its folder ([NoteStoryboard])
	_ok(not Components.REGISTRY.has("storyboard") and Components.attach_blocks("storyboard").is_empty(),
		"a storyboard is not attached: there is no such component")
	_ok(Components.attached_of({"scenes": {"sequence": []}}) == ["copies"], "...and an old scenes: block attaches nothing")
	_ok(String((Components.attach_blocks("format")["format"] as Dictionary).get("use", "")) == "auto",
		"a Format starts as the seeded show: the Auto format")
	_ok(Components.attach_blocks("format").get("illustrations") == {}
		and not Components.attach_blocks("look").has("illustrations"),
		"...and its pictures with a look of their own, never the last note's (control: a Look writes none)")
	# every attachable component is seen once its blocks are in the note
	for k: Variant in Components.REGISTRY:
		var add := Components.attach_blocks(k)
		if not add.is_empty():
			_ok(Components.attached_of(add).has(k), "%s: what attaching it writes is read back as attached" % k)


# The pairs of [param keys], one after the next, whose cards are of one color.
func _twins(keys: Array) -> Array:
	var out: Array = []
	for i in range(1, keys.size()):
		var two: Array = [keys[i - 1], keys[i]].map(func(k: String) -> float:
			return float((Components.FAMILIES[Components.REGISTRY[k]["family"]] as Dictionary)["hue"]))
		if two[0] == two[1]:
			out.append("%s/%s" % [keys[i - 1], keys[i]])
	return out


func _slots() -> void:
	print("-- one clock, one presentation")
	_ok(Components.holder("clock", ["copies", "voice"]) == "voice" and Components.holder("clock", ["copies", "sound"]).is_empty()
		and Components.holder("clock", ["copies"]).is_empty(),
			"a voice holds the clock; a Sound holds none; a plain note's is free")
	var why := Components.slot_note("cartoon", ["copies", "voice"])
	_ok(why.contains("clock") and why.contains("Voice") and why.contains("detach"),
		"a Cartoon on a note a Voice reads is refused, naming what is in the way (%s)" % why)
	_ok(Components.slot_note("cartoon", ["copies"]).is_empty(), "...and has room on a note with no clock")
	_ok(Components.slot_note("sound", ["copies", "voice"]).is_empty()
		and Components.slot_note("voice", ["copies", "sound"]).is_empty(),
		"a Sound and a Voice have room beside each other: the Sound then holds the sound effects alone")
	_ok(Components.slot_note("clip", ["copies", "voice"]).contains("Voice"), "a clip is a clock too")
	_ok(Components.attached_of({"voice": {}}, "Hi.\n\n<!-- sound: a door slams -->\n").has("sound")
		and not Components.attached_of({"voice": {}}, "Hi.\n\nNo sound here.\n").has("sound")
		and not Components.attached_of({"voice": {}}).has("sound"),
		"a note whose words ask for a sound has the Sound, its block written or not (the control: words with no sound mark, none)")
	_ok(Components.with_required(["table"]).has("format") and Components.slot_note("format", ["copies", "table"]).is_empty(),
		"a show at a table brings its Format (its formats are Table's), so it is never refused one")
	_ok(Components.slot_note("table", ["copies", "voice"]).is_empty(), "Table on a reading with no Format has room")
	_ok(Components.slot_note("table", ["copies", "voice", "format"]).is_empty(),
		"...and on one with a Format: it brings the one the note has")
	why = Components.slot_note("table", ["copies", "voice", "actor"])
	_ok(why.contains("presentation") and why.contains("Actor"),
		"CONTROL: ...but not beside an Actor, whose room its Format would take (%s)" % why)
	_ok(Components.slot_note("table", ["copies", "cartoon"]).contains("Cartoon"),
		"Table brings a voice, so a cartoon's clock is in its way too")
	_ok(Components.slot_note("look", ["copies", "sound", "voice"]).is_empty(),
		"a component with no slot is never refused for one")


func _detach() -> void:
	print("-- everything attached comes off")
	for k: Variant in Components.REGISTRY:
		var add: Array = Components.attach_blocks(k).keys()
		if add.is_empty():
			continue
		var mine := Components.blocks_of(k)
		_ok(add.all(func(b: String) -> bool: return mine.has(b)), "%s: detaching removes what attaching wrote (%s)" % [k, str(mine)])
		_ok(Components.detach_blocker(k, ["copies", k]).is_empty(), "%s: alone on a note, it can be detached" % k)
	_ok(Components.blocks_of("format").has("illustrations"), "a Format takes the illustrations that only come with it")
	_ok(Components.with_parts(["copies", "format"]).has("camera") and Components.with_parts(["copies", "table"]).has("camera")
		and not Components.with_parts(["copies", "look"]).has("camera"),
		"a Format and a table stand the Camera that only comes with them (control: a Look stands none)")
	_ok(not Components.REGISTRY.has("letter") and not Components.REGISTRY.has("dispatch")
		and not Components.REGISTRY.has("picture"),
		"the Letter and the Dispatch desk are the Format card's formats, and the Picture is the Format: no component of their own")
	# chapter 40's shape, a voice and the look, and no `format:` - it still has its pictures
	_ok(Components.attached_of({"voice": {}, "illustrations": {}}).has("format"),
		"a note keeping the look with nothing that shows it has a Format")
	_adopted()
	_ok(not Components.detach_blocker("copies", ["copies"]).is_empty(), "the text cannot be detached: it is the note")
	var why := Components.detach_blocker("voice", ["copies", "table", "voice"])
	_ok(why.contains(Components.title_of("table")) and Components.title_of("table") == "Show",
		"a Voice stays while the Show that brings it does, named as its card names it (%s)" % why)
	_ok(Components.detach_blocker("table", ["copies", "table", "voice"]).is_empty(), "...and Cards itself comes off")
	_ok(Components.detach_blocker("format", ["copies", "sound", "format", "look"]).is_empty(),
		"a Format a Look depends on still comes off: the Look then says what it is waiting for")
	_ok(not Components.needs_note("look", ["copies", "sound", "look"]).is_empty(), "...which it does")
	_ok(Components.blocks_of("sound").has("song") and Components.attached_of({"song": {"path": "x"}}).has("sound")
		and Components.attached_of({"sound": {}, "song": {}}).count("sound") == 1,
		"a Song's old block is a Sound's: read as one, and taken off with it")


## The Format card's block, moved once ([method Components.adopted_format]): a Picture's, a Letter's and a Dispatch desk's
## block each become the one `format:` where the first stood, the format named; a note with none, or with `format:`
## already, is itself (the controls).
func _adopted() -> void:
	var pic := Components.adopted_format({"voice": {"tab": "Narrator"}, "picture": {"format": "tablet", "camera": 0.1},
		"illustrations": {}})
	_ok(pic.keys() == ["voice", "format", "illustrations"] and pic["format"] == {"use": "tablet", "camera": 0.1},
		"a Picture's block becomes the Format card's, where it stood, its format the format (%s)" % str(pic))
	var letter := Components.adopted_format({"voice": {}, "letter": {"seed": 4, "hand": "caveat"}, "youtube": {}})
	_ok(letter.keys() == ["voice", "format", "youtube"] and letter["format"] == {"use": "letter", "seed": 4, "hand": "caveat"},
		"a Letter's block becomes a Format shown as a letter, its knobs and hand kept (%s)" % str(letter))
	var desk := Components.adopted_format({"dispatch": {"seed": 3}, "voice": {}})
	_ok(desk.keys() == ["format", "voice"] and desk["format"] == {"use": "dispatch", "seed": 3},
		"a Dispatch desk's block becomes a Format shown as one (%s)" % str(desk))
	var plain := {"voice": {}}
	var moved := {"format": {"use": "book"}, "picture": {"format": "tablet"}}
	_ok(is_same(Components.adopted_format(plain), plain) and is_same(Components.adopted_format(moved), moved),
		"the controls: a note with none of them, or with a `format:` already, is left as it is")


func _desktop() -> void:
	print("-- on this desktop")
	Deps.platform_override = ""
	for c: Variant in Capabilities.TABLE:
		if String(c).begins_with("agent:"):
			continue
		var why := Capabilities.impossible(c)
		if c == "checkout":
			_ok(why.is_empty() == OS.has_feature("editor"), "checkout is possible exactly when run from the repository")
			continue
		_ok(why.is_empty(), "'%s' is possible here (%s)" % [c, why])
	_ok(not Capabilities.impossible("nonsense").is_empty(), "an unknown capability is impossible, and says so")
	for k: Variant in Components.REGISTRY:
		if not ((Components.REGISTRY[k] as Dictionary)["capabilities"] as Array).any(func(c: String) -> bool: return c.begins_with("agent:")):
			_ok(Components.impossible(k).is_empty(), "%s can be attached here" % k)


func _android() -> void:
	print("-- asked as Android")
	Deps.platform_override = "android"
	_ok(not Capabilities.impossible("subprocess").is_empty(), "no program can start (%s)" % Capabilities.impossible("subprocess"))
	for k: Variant in Components.REGISTRY:
		var why := Components.impossible(k)
		if k == "copies":
			_ok(why.is_empty(), "the text is possible: a phone keeps notes")
		else:
			_ok(not why.is_empty(), "%s is impossible, with a reason (%s)" % [k, why])
	_ok(Components.offered(["copies"]).is_empty(), "\"+\" offers nothing: a note is its text (%s)"
		% str(Components.offered(["copies"])))
	_ok(Subprocess.start("ffmpeg", PackedStringArray(["-version"])) <= 0, "Subprocess starts nothing")
	_ok(Deps.execute("ffmpeg", ["-version"]) == -1, "and Deps.execute runs nothing")
	Deps.platform_override = ""


func _menu() -> void:
	print("-- the \"+\" menu")
	var menu := PopupMenu.new()
	# An agent made missing the way a launch would find it, as splash_agents_check does: every
	# agent's program resolved to "" in the cache a launch reads.
	var keep := Deps._resolved.duplicate()
	for prog: Variant in AGENT_PROGRAMS:
		Deps._resolved[prog] = ""
	_ok(not Capabilities.not_ready("agent:writer").is_empty(), "the control: with %s gone, no writer is ready"
		% str(AGENT_PROGRAMS))
	Components.attach_menu(menu, ["copies"])
	var cards := _item(menu, "table")
	_ok(cards >= 0 and not menu.is_item_disabled(cards), "with no writer, a show is offered lit: a person can make one alone")
	var actor := _item(menu, "actor")
	_ok(actor >= 0 and menu.is_item_disabled(actor), "control: what cannot do without one (an actor) is offered GRAYED")
	_ok(actor >= 0 and menu.get_item_tooltip(actor).contains("writer"),
		"...and its tooltip says why ('%s')" % (menu.get_item_tooltip(actor).get_slice("\n\n", 1) if actor >= 0 else ""))
	_ok(_item(menu, "copies") < 0, "the text is not offered: it is the note")
	_ok(_item(menu, "scenes") < 0 and _item(menu, "masks") < 0 and _item(menu, "illustrations") < 0,
		"what only comes with another component is not offered by itself")
	# a plain note is offered everything that can be attached, with no list of what "decides" it
	for k: Variant in ["sound", "voice", "clip", "table", "format", "look", "bookends", "youtube"]:
		_ok(_item(menu, k) >= 0, "a plain note's \"+\" offers %s" % k)
	_ok(_item(menu, "voice_lab") < 0, "...and no voice lab: the formant voice is one the Voice card picks")
	var look := _item(menu, "look")
	_ok(look >= 0 and menu.is_item_disabled(look) and menu.get_item_tooltip(look).contains("Format"),
		"a Look on a note with no format is grayed, and says to attach a Format (%s)"
			% (menu.get_item_tooltip(look).get_slice("\n\n", 1) if look >= 0 else ""))
	var song := _item(menu, "sound")
	_ok(song >= 0 and not menu.is_item_disabled(song), "a Sound is lit on a plain note")
	Components.attach_menu(menu, ["copies", "sound", "format"])
	look = _item(menu, "look")
	_ok(look >= 0 and not menu.is_item_disabled(look), "...and the Look lit once the note has a song and a Format")
	_ok(_item(menu, "format") < 0, "a Format already attached is not offered again")
	var yt := _item(menu, "youtube")
	_ok(yt >= 0 and not menu.is_item_disabled(yt), "YouTube is lit on a song with a Format")
	var voice := _item(menu, "voice")
	_ok(voice >= 0 and not menu.is_item_disabled(voice), "a Voice is lit beside a Sound: the Sound then holds the sound effects")
	Components.attach_menu(menu, ["copies", "voice", "format"])
	var clip := _item(menu, "clip")
	_ok(clip >= 0 and menu.is_item_disabled(clip) and menu.get_item_tooltip(clip).contains("clock"),
		"a second clock is grayed in the menu, with the reason")
	Components.attach_menu(menu, ["copies", "sound"])
	yt = _item(menu, "youtube")
	_ok(yt >= 0 and menu.is_item_disabled(yt) and menu.get_item_tooltip(yt).contains("Format"),
		"...and YouTube grayed on a song with none, saying to attach a Format (%s)"
			% (menu.get_item_tooltip(yt).get_slice("\n\n", 1) if yt >= 0 else ""))
	# a reading takes a Format and a Look, as a song does: the pairing is nobody's feature
	Components.attach_menu(menu, ["copies", "voice", "format"])
	look = _item(menu, "look")
	_ok(look >= 0 and not menu.is_item_disabled(look), "a voice with a Format is offered a Look, lit")
	_ok(_item(menu, "storyboard") < 0, "...and no storyboard: a Format card's note holds its own")
	var with_yt: Array = Components.attached_of({"voice": {}, "youtube": {}})
	Components.attach_menu(menu, with_yt)
	_ok(with_yt.has("youtube") and _item(menu, "youtube") < 0, "a note with a youtube block has it, and is not offered it again")
	_ok(Components.attach_blocks("youtube") == {"youtube": {}}, "attaching YouTube writes its block")
	Deps._resolved = keep
	Components.attach_menu(menu, ["copies"])
	cards = _item(menu, "table")
	_ok(cards >= 0 and menu.is_item_disabled(cards) == not Components.not_ready("table").is_empty(),
		"and with the agents back, Cards is lit exactly when this machine has a writer and a painter")
	# asked as Android: nothing but what a phone can do
	Deps.platform_override = "android"
	Components.attach_menu(menu, ["copies"])
	_ok(menu.item_count == 0, "on Android, \"+\" offers nothing (%d)" % menu.item_count)
	Deps.platform_override = ""
	menu.free()


func _item(menu: PopupMenu, key: String) -> int:
	for i in menu.item_count:
		if String(menu.get_item_metadata(i)) == key:
			return i
	return -1
