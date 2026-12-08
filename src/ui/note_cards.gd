extends RefCounted
class_name NoteCards

## NoteCards - a note's component cards, built one way on whichever panel shows the note, and the two
## edits that change what a note is made of: attach and detach.
##
## A panel does not list its cards; the note does. Each workspace (the note's own panel, a reading's, a
## table show's, the voice lab's) builds what only it has and hands the rest to [method build], which
## adds a card for each component the note has attached, in the order they stand on every panel; what a
## card shows of the workspace is handed in `ctx` (a reading's cast to its Voice). A card answers `KEY`
## (its block under `ghost:`), `capture()` and `apply(block)`, as every block card does.
##
## A need nothing provides is a sentence on the card ([method Components.needs_note]), never a control
## that silently does nothing.
##
## Attach and detach write the note and nothing else ([method attach], [method detach]): the block that
## says a component is there is added or removed in the file, with what the panel's cards hold at that
## moment, and the panel opens the note again as what it now is. One path for every workspace.

## The components whose settings are a card any workspace can show, in the order they stand: the rows of
## [constant Components.REGISTRY] that name a `script`. What produces the text stands above what shows it.
const KEYS := ["table", "cartoon", "direction", "agents", "reference", "voice", "voice_training", "sound", "format", "camera",
	"environment", "illustrations", "actor", "look", "bookends", "youtube"]


## A card for each of [param attached] that is one of [constant KEYS] (and of [param ctx]'s
## `only`, when a panel builds some of them itself), added to [param panel]. Returns them by block
## key, in order. [param ctx]: `reading` (the note has a voice, so every format of the Format is offered),
## `blocks` (the note's, as it opened), `reshape` (write what the cards hold and open the note again), `intro_tip` /
## `outro_tip` (what the bookends hold in this workspace's words), `only`, `brought` (the components the note's marks bring,
## [method Components.brought_by]: their cards have no ×), `things` (the panel's store, [Things]).
static func build(panel: SidePanel, attached: Array, ctx := {}) -> Dictionary:
	var out := {}
	var only: Array = ctx.get("only", KEYS)
	for key: Variant in KEYS:
		if not attached.has(key) or not only.has(key):
			continue
		var card := make(key, ctx)
		var row: Dictionary = Components.REGISTRY[key]
		# the card's id is its row's `card`, its title what the component is called ([method Components.title_of]); a part that
		# only comes with another, or stands beside one ([method Components.stands_with]), has no × of its own
		var own := not Components.attach_blocks(key).is_empty() and not (ctx.get("brought", []) as Array).has(key) \
			and not Components.stands_with(key, attached)
		var body := panel.add_card(String(row.get("card", key_of(card))), Components.title_of(key),
			row["family"], key if own else "")
		var why := Components.needs_note(key, attached)
		if not why.is_empty():
			body.add_child(_waiting(why))
		body.add_child(card)
		_code_menu(body, card)
		out[String(key_of(card))] = card
	return out


## Copy code and Paste code on the title bar of [param card]'s box: its block as one line of letters and digits ([BlockCode],
## keyed by the card) copied to the clipboard, and a code copied from another note's card taken in place of what it holds
## ([method pasted]), written to the note as any change on the card is ([DocSource]).
static func _code_menu(body: Control, card: Control) -> void:
	var box := Card.holding(body)
	var key := key_of(card)
	if box == null or key.is_empty() or not card.has_method(&"capture") or not card.has_method(&"apply"):
		return
	var menu := MenuButton.new()
	menu.text = "⋯"
	menu.flat = true
	menu.focus_mode = Control.FOCUS_NONE
	menu.tooltip_text = "Copy this card's settings as a code, or paste a code copied from another note's card."
	var pop := menu.get_popup()
	pop.add_item("Copy code", 0)
	pop.add_item("Paste code", 1)
	pop.about_to_popup.connect(func() -> void:
		var none := pasted(key, DisplayServer.clipboard_get()).is_empty()
		pop.set_item_disabled(1, none)
		pop.set_item_tooltip(1, "The clipboard holds no code for this card: Copy code on another note's card puts one there."
			if none else "These settings in place of the card's own."))
	pop.id_pressed.connect(func(id: int) -> void:
		if id == 0:
			var block: Variant = card.call(&"capture")
			DisplayServer.clipboard_set(code_of(key, block if block is Dictionary else {}))
		else:
			var block := pasted(key, DisplayServer.clipboard_get())
			if not block.is_empty():
				card.call(&"apply", block))
	(box as Card).add_title_bar_control(menu, true)


## The code Copy code puts on the clipboard for the card keyed [param key] holding [param block].
static func code_of(key: String, block: Dictionary) -> String:
	return BlockCode.encode({key: block}, [])


## The block in [param text] for the card keyed [param key], as [method code_of] wrote it. Empty where the text is no code, or a
## code for another card.
static func pasted(key: String, text: String) -> Dictionary:
	var read := BlockCode.decode(text, [])
	var d: Variant = read["value"] if String(read["why"]).is_empty() else null
	return (d as Dictionary)[key] if d is Dictionary and (d as Dictionary).get(key) is Dictionary else {}


## The block key card [param card] keeps: its `block_key` (a card declared in data, [FacetCard]), else [code]KEY[/code] on its
## script.
static func key_of(card: Object) -> String:
	var own: Variant = card.get(&"block_key")
	if own is String and not (own as String).is_empty():
		return own
	return String((card.get_script() as Script).get_script_constant_map().get("KEY", ""))


## Compiles every component's card script, and the scripts [param more] names, on the engine's loader threads, so a
## note opened later builds its panel without compiling them on the app's thread (seconds on a large note). Nothing waits
## for it: a note opened before it is done waits only for what is still compiling. Called once the notes list is up.
static func warm(more: Array[String] = []) -> void:
	var paths := more.duplicate()
	for row: Variant in Components.REGISTRY.values():
		var path := String((row as Dictionary).get("script", ""))
		if not path.is_empty() and not paths.has(path):
			paths.append(path)
	for path: String in paths:
		if not ResourceLoader.has_cached(path):
			ResourceLoader.load_threaded_request(path, "", true)


## The card of the component [param key]: the script its row names ([constant Components.REGISTRY],
## `script`), asked for a card for this panel, told its key (`card`). Loaded by path - nothing here names a card's class, which
## lets this file sit under every feature that brings one.
static func make(key: String, ctx := {}) -> Control:
	var path := String((Components.REGISTRY.get(key, {}) as Dictionary).get("script", ""))
	var script: GDScript = load(path) as GDScript if not path.is_empty() else null
	if script == null:
		push_warning("ghost: no card is built for the component '%s'" % key)
		return VBoxContainer.new()
	return script.call("for_note", ctx.merged({"card": key})) as Control


## What a component is waiting for, at the head of its card.
static func _waiting(why: String) -> Label:
	var l := Controls.words("⚠  " + why, 12)
	l.add_theme_color_override("font_color", Color(1.0, 0.78, 0.4))
	return l


## Attach the component [param key] to the note at [param path]: its marker block
## ([method Components.attach_blocks]) written into the file, over what the panel's cards hold now
## ([param held], so a dial moved a moment ago is not lost to the reopen). A component with a starter
## fills a note that has no words yet. Returns "" once written, or why it could not be; the caller
## opens the note again.
static func attach(path: String, key: String, held := {}) -> String:
	var add := Components.attach_blocks(key)
	if add.is_empty() or not FileAccess.file_exists(path):
		return "%s cannot be attached to this note." % key
	var ghost := NoteStore.blocks_of(path)
	ghost.merge(held, true)
	ghost.merge(add, true)
	var err := FrontMatter.write_block(path, ghost)
	if not err.is_empty():
		return err
	var starter := String((Components.REGISTRY[key] as Dictionary).get("starter", ""))
	if not starter.is_empty():
		var body := String(FrontMatter.split(FileAccess.get_file_as_string(path)).body)
		if body.strip_edges().is_empty():
			err = FrontMatter.write_body(path, FileAccess.get_file_as_string(starter), body)
	return err


## Detach the component [param key] from the note at [param path]: its blocks ([method Components.blocks_of])
## taken out of the file, every other block as the panel's cards hold it now ([param held]). A note left
## with nothing attached has no `ghost:` key at all. Returns "" once written, or why it could not be.
static func detach(path: String, key: String, held := {}) -> String:
	if not FileAccess.file_exists(path):
		return "There is no note at %s." % path
	var ghost := NoteStore.blocks_of(path)
	ghost.merge(held, true)
	for b: Variant in Components.blocks_of(key):
		ghost.erase(b)
	return FrontMatter.write_block(path, ghost if not ghost.is_empty() else null)
