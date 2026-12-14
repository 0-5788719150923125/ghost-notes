extends RefCounted
class_name Illustrations

## Illustrations - the library of generated pictures a book prints.
##
## A chapter describes its pictures in `<!-- image: ... -->` markers ([Manuscript.images]); this turns
## each description into a PNG through an [ImageGen] backend and remembers it. A format only asks
## [method path_for].
##
## The cache avoids paying twice (a picture costs about a minute and a share of the author's quota): the
## key is [method Manuscript.image_key] of the description, files live under
## `user://illustrations/<key>/vNNN.png`, and the index of versions and the chosen one is persisted
## through [Settings].
##
## Generation is explicit: nothing starts a job on its own; the panel's buttons are the only callers of
## [method generate].
##
## A picture painted after others waits for them ([method request_of]'s `after`, picture keys): while any is queued, painting,
## landing or made ready elsewhere ([method making_ready]) it holds its place in the line, and it starts with whichever of
## them is painted then attached as its model sheets - a character's other sheets after its turnaround, a panel after who and
## where it shows. Pictures that wait on nothing are painted side by side.
##
## A reroll is a new version, never a replacement; earlier ones stay and the panel can step back. So is a refine
## ([method refine]): the picture shown painted again with only the author's words changed.
##
## Stale, not invalid: each version records the signature of the look it was made under
## ([method look_signature]); one made under a different look is flagged stale and still used until
## rerolled.
##
## A picture can stand for a short clip instead ([method clip_of]): imported from a video ([method import_clip]), or
## painted as a loop, one sheet of cells cut into frames ([method generate], [method _keep_loop]). Its frames are a version
## like any other, the first one its still.
##
## A pop-up ([constant POPUP]) is painted on a flat magenta ground and cut out of it by the puppet host before it is kept
## (`rig.py sticker`, [method _start_cut]): the version is the cut picture, its painting kept beside it.
##
## A version can be shown flipped left to right ([method set_flipped]): a post-process, its mirrored copy kept beside what
## was made, which is never changed. [method path_for] and [method clip_of] hand out the copy, so whatever shows a picture
## shows it flipped.
##
## WHAT A NOTE SETS ON A PICTURE is the `picture` facet of the note's things ([Things], `data/facets/picture.json`, the thing
## named by the picture's key): the words it is painted from, the style, who paints it and the version shown, one value whichever
## card sets it - the Pictures card, the Pipeline card or a pop-up's paper on the Props card - read here ([method set_of], [method
## as_set], [method current_index]) for every one of them and the show. The note open hands its store ([method use_store]); with
## none, the version shown is the library's.
##
## Settings is reached by name at runtime so this file loads in a bare `--script` gate where no
## autoload exists (see [method use_for_test]).

## Pictures under `<key>/vNNN.png`, reference copies under `refs/`, job dirs under `jobs/`.
const DIR := "user://illustrations"
const SECTION := "illustrations"
## How many pictures may be painting at once: each mostly waits on the network ([constant AgentJobs.LIMITS] holds the burst).
const MAX_JOBS := 6
## How many pictures of a self-referencing kind are painted one at a time, each seeing the ones before, before the rest of that
## kind paint side by side, each seeing those (the first sets the look, the next confirms it).
const CHAIN_SEED := 2
## A job that runs this long is abandoned. Measured ~60 s each.
const JOB_TIMEOUT_S := 600
const IMAGE_EXTS := ["png", "jpg", "jpeg", "webp"]
## Self-reference, a switch per kind (on unless the document says otherwise): each picture is also sent
## the ones already made before it in the chapter, so they read as one hand. It rides alongside the
## static references and is never written into them. At most this many are sent: the first (which set
## the look) and the most recent, since a pile of attachments makes a model worse at matching.
const CHAIN_MAX := 4

## Bumped whenever a picture lands or the chosen version changes, so a format holding page textures
## re-typesets without polling the disk.
static var revision := 0

## key -> job Dictionary, for the pictures being painted right now.
static var _jobs := {}
## Pictures waiting for a free slot: [{key, prompt, placement}], in request order.
static var _queue: Array = []
## key -> true, for each picture made ready elsewhere before it is asked for ([method making_ready]): a turnaround's guide.
static var _readying := {}
## key -> the last failure, for the panel. Session-only: a failure is news, not state.
static var _errors := {}
## key -> a pop-up's painting being cut out of its ground: `{pid, dir, painted, rec, description, placement}` (pid 0
## while the puppet environment is still being installed).
static var _cutting := {}

# The test seam, as in Films.use_for_test: an in-memory store instead of the author's settings, and a
# flag because an empty library is a state worth testing.
static var _test_active := false
static var _test_store := {}
static var _test_read_only := false
## Where pictures, references and jobs live; moved aside under test.
static var _root := DIR


static func use_for_test(store := {}, read_only := false) -> void:
	_test_active = true
	_test_store = store
	_test_read_only = read_only
	_root = "user://illustrations_test"
	_jobs = {}
	_queue = []
	_readying = {}
	_errors = {}
	_decoding = {}
	_cutting = {}
	for file: Variant in _flipping.keys():
		_stop_flip(String(file))
	for key: Variant in _landing.keys():
		WorkerThreadPool.wait_for_task_completion(int((_landing[key] as Dictionary)["task"]))
	_landing = {}
	_chapter = []
	_memo = {}
	_held = {}
	_store = null


## The chapter's pictures in reading order ([method Manuscript.images] rows): what "the pictures before
## this one" means for a self-referenced kind. Set by whoever holds the text (the Pictures card).
static var _chapter: Array = []

static func set_chapter(images: Array) -> void:
	_chapter = images.duplicate(true)


# --- what the note sets ------------------------------------------------------

## The facet a note's values for a picture are kept under, the picture's key naming the thing.
const FACET := "picture"
## The note open's store of what it sets on its things, null with none (a test, a bare gate).
static var _store: Things = null


## What the note open sets on its pictures is [param things]'s from now on (its panel, as it opens).
static func use_store(things: Things) -> void:
	_store = things
	revision += 1


## [param things] no longer the store, where it still is (its panel going): a panel built after it keeps its own.
static func let_go(things: Things) -> void:
	if _store == things:
		use_store(null)


## What the note open sets of [param key]'s picture's [param property] (`words`, `style`, `painter`, `file`): null where it sets
## none.
static func set_of(key: String, property: String) -> Variant:
	return _store.value(key, FACET, property) if _store != null else null


## [param property] of [param key]'s picture set to [param value] in the note open (null unsets it): a style or a painter only one
## there is. "" done, else why not.
static func set_value(key: String, property: String, value: Variant) -> String:
	if _store == null:
		return "no note is open to keep it"
	var options := {"style": STYLE_KINDS, "painter": ImageGen.REGISTRY.keys()}
	if value != null and options.has(property) and not (options[property] as Array).has(value):
		return "no %s called '%s'" % [property, str(value)]
	var err := _store.set_value(key, FACET, property, value)
	revision += 1
	return err


## [param image] (a picture's row: key, prompt, placement) as the note open sets it: its `prompt` the words set for it, `style`
## the style set, `painter` who is set to paint it (`{agent}`).
static func as_set(image: Dictionary) -> Dictionary:
	var key := String(image.get("key", ""))
	var out := image.duplicate()
	var words: Variant = set_of(key, "words")
	if words is String and not String(words).strip_edges().is_empty():
		out["prompt"] = words
	var kind: Variant = set_of(key, "style")
	if kind is String and STYLE_KINDS.has(kind):
		out["style"] = kind
	var who: Variant = set_of(key, "painter")
	if who is String and not String(who).is_empty() and String(who) != backend():
		out["painter"] = {"agent": who, "model": "", "effort": ""}
	return out


## The rows a card shows of what the note sets on [param image]'s picture ([method Facets.fields], `picture.<property>`), each
## standing at the picture as made where unset, the style's and the painter's options filled in: the one form of it on every card
## that shows a picture ([method IllustrationPanel.form], [LayerPieces]). The version shown is stepped, never typed: no row.
static func fields_of(image: Dictionary) -> Dictionary:
	var out := Facets.fields(FACET)
	out.erase(FACET + ".file")
	var at := {"words": String(image.get("prompt", "")), "style": kind_of(String(image.get("placement", ""))),
		"painter": backend()}
	for k: String in out:
		var row: Dictionary = out[k]
		var p := k.trim_prefix(FACET + ".")
		row["default"] = at.get(p)
		match String(row.get("options_of", "")):
			"styles":
				row["options"] = STYLE_KINDS.duplicate()
				row["labels"] = STYLE_LABELS.duplicate()
			"painters":
				row["options"] = ImageGen.REGISTRY.keys()
				var labels := {}
				for b: Variant in ImageGen.REGISTRY:
					labels[b] = Registry.label(ImageGen.REGISTRY, String(b))
				row["labels"] = labels
		row.erase("options_of")
	return out


## Which style [param key]'s picture of [param placement] is painted in: the one the note sets, else by its placement.
static func kind_for(key: String, placement: String) -> String:
	var kind: Variant = set_of(key, "style")
	return String(kind) if kind is String and STYLE_KINDS.has(kind) else kind_of(placement)


# --- storage -----------------------------------------------------------------

## What was last read or written, per key. Settings hands out a deep copy on every read and the panel
## asks every frame whether any picture changed (24 pictures in a 64-entry index cost 12.7 ms a frame).
## This library is the only writer of its section, so the held copy cannot go stale; callers that change
## a value they read write it back (_put_entry, set_*).
static var _memo := {}

## What was last found on disk, and made of it: which of a picture's versions and which reference files are there, and
## the look's signature. The Pipeline card lists every picture four times a second, and each row asked the disk about
## every version some twenty times. This library makes and deletes its own files and writes its own section, so what is
## held stands until it writes ([method _write]); a file taken away from outside is found gone when the window is come
## back to ([method look_again], from [method pump]).
static var _held := {}
static var _focused := true
## Who is told when a picture's state moves ([method follow]), and the state they were told last.
static var _told: Array[Callable] = []
static var _told_at: Array = []


## Look at the disk again at the next ask: for whoever changes a picture's files without writing its record.
static func look_again() -> void:
	_held = {}

static func _read(key: String, dflt: Variant) -> Variant:
	if _memo.has(key):
		return _memo[key]
	var v: Variant = dflt
	if _test_active:
		v = _test_store.get(key, dflt)
		v = (v as Dictionary).duplicate(true) if v is Dictionary else (v as Array).duplicate(true) \
			if (v is Dictionary or v is Array) else v
	else:
		var st := Files.settings()
		v = st.call(&"read", SECTION, key, dflt) if st != null else dflt
	_memo[key] = v
	return v


static func _write(key: String, value: Variant) -> void:
	if read_only():
		return
	_memo[key] = value
	_held = {}
	if _test_active:
		_test_store[key] = (value as Dictionary).duplicate(true) if value is Dictionary else (value as Array).duplicate(true) \
			if (value is Dictionary or value is Array) else value
		return
	var st := Files.settings()
	if st != null:
		st.call(&"write", SECTION, key, value)


## A render, the offline analyzer and a test probe boot this app against the author's own settings; none
## may spend quota or rewrite the index.
static func read_only() -> bool:
	if _test_active:
		return _test_read_only
	var st := Files.settings()
	return st == null or not Files.authors_writable()


# --- the look ----------------------------------------------------------------

## The style is per kind, named by the marker that asks for the picture: `image` for the pictures put
## into the book, `sketch` for the drawings its writer makes on the page (a painter's brief would turn
## a sketch into a painting). Each kind is edited, stored, signed and judged stale on its own. The
## references are the pictures' alone.
const STYLE_KINDS := ["image", "sketch"]
## The name the picture style is kept under in the library ([method look]).
const STYLE_NAME := "Pictures"
## Picture styles, kept in the library by version: the shelf, and what a version keeps.
static var styles_kept := Library.versioned("styles")
static var style_kept := KeptVersions.new("style", "")
## A style a look named that this library has not: `{ref, shown}` - named again as it was until the style is changed from
## `shown` (what was set for it), so a note opened where its style is not kept loses nothing.
static var _style_unfound := {}
const STYLE_LABELS := {"image": "Pictures", "sketch": "Sketches"}


## Which style a picture of [param placement] is made under.
static func kind_of(placement: String) -> String:
	return "sketch" if placement == "sketch" else "image"


## `{kind: text}` for every kind. A library from before there were kinds held one string: the pictures'.
static func styles() -> Dictionary:
	# Not a null default: ConfigFile takes null as "no default given" and logs an error for a missing key.
	var raw: Variant = _read("styles", {})
	var out := {}
	for k: Variant in STYLE_KINDS:
		out[k] = ""
	if raw is Dictionary and not (raw as Dictionary).is_empty():
		for k: Variant in STYLE_KINDS:
			out[k] = String((raw as Dictionary).get(k, ""))
	else:
		out["image"] = String(_read("style", ""))
	return out


static func style(kind := "image") -> String:
	return String(styles().get(kind, ""))


static func set_style(text: String, kind := "image") -> void:
	var all := styles()
	all[kind] = text
	_write("styles", all)


## The reference images for [param kind], as `user://` paths of the copies this library holds. Per kind,
## like the style. A library from before there were kinds held one list: the pictures'.
static func references(kind := "image") -> Array:
	var held := "refs|" + kind
	if not _held.has(held):
		var out: Array = []
		for p: Variant in (_all_refs().get(kind, []) as Array):
			if FileAccess.file_exists(String(p)):
				out.append(String(p))
		_held[held] = out
	return (_held[held] as Array).duplicate()


## Those of [param kind] as an agent is shown them: each with line [param label] of rules/ over it, its number `n` filled in.
static func shown(kind: String, label: String) -> Array:
	var out: Array = []
	for p: Variant in references(kind):
		out.append({"path": ProjectSettings.globalize_path(String(p)), "flip": false, "edge": TextGen.LOOK_EDGE,
			"label": Rules.say(label, {"n": out.size() + 1})})
	return out


static func _all_refs() -> Dictionary:
	var raw: Variant = _read("refs_by_kind", {})     # {} not null - see styles()
	var out := {}
	for k: Variant in STYLE_KINDS:
		out[k] = []
	if raw is Dictionary and not (raw as Dictionary).is_empty():
		for k: Variant in STYLE_KINDS:
			out[k] = ((raw as Dictionary).get(k, []) as Array).duplicate()
	else:
		out["image"] = (_read("refs", []) as Array).duplicate()
	return out


## Whether [param kind] is sent its own earlier pictures. On by default.
static func self_reference(kind := "image") -> bool:
	var raw: Variant = _read("self_ref", {})
	return bool((raw as Dictionary).get(kind, true)) if raw is Dictionary else true


static func set_self_reference(on: bool, kind := "image") -> void:
	var raw: Variant = _read("self_ref", {})
	var d: Dictionary = (raw as Dictionary).duplicate() if raw is Dictionary else {}
	d[kind] = on
	_write("self_ref", d)


static func _set_refs(kind: String, list: Array) -> void:
	var all := _all_refs()
	all[kind] = list
	_write("refs_by_kind", all)


## Copy [param paths] into the library. A copy, so a reference does not vanish when the author tidies
## their Downloads folder. Named by content, so importing a file twice is one reference. Returns one
## line per file that could not be taken.
static func add_references(paths: Array, kind := "image") -> PackedStringArray:
	var errs := PackedStringArray()
	if read_only():
		errs.append("read-only session")
		return errs
	var list := references(kind)
	for src: Variant in paths:
		var dest := _take(String(src), errs)
		if not dest.is_empty() and not list.has(dest):
			list.append(dest)
	_set_refs(kind, list)
	return errs


## One file into the library, by content: the copy's `user://` path, or "" with the reason appended to
## [param errs]. A file that is already a library copy comes back as itself.
static func _take(s: String, errs: PackedStringArray) -> String:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_root.path_join("refs")))
	var ext := s.get_extension().to_lower()
	if not IMAGE_EXTS.has(ext):
		errs.append("%s: not an image" % s.get_file())
		return ""
	var bytes := FileAccess.get_file_as_bytes(s)
	if bytes.is_empty():
		errs.append("%s: unreadable" % s.get_file())
		return ""
	var dest := _root.path_join("refs").path_join(_sha(bytes).substr(0, 16) + "." + ext)
	if not FileAccess.file_exists(dest):
		if not Files.write_bytes(dest, bytes).is_empty():
			errs.append("%s: could not copy" % s.get_file())
			return ""
	return dest


static func remove_reference(i: int, kind := "image") -> void:
	var list := references(kind)
	if i < 0 or i >= list.size():
		return
	list.remove_at(i)
	_set_refs(kind, list)
	# The copy stays: another chapter may still name this file (references are per document).


static func _sha(bytes: PackedByteArray) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(bytes)
	return h.finish().hex_encode()


## The signature of the look a picture is made under: the style text and the reference set (files are
## named by content, so their names are their content).
static func look_signature(style_text: String, refs: Array) -> String:
	var names := PackedStringArray()
	for r: Variant in refs:
		names.append(String(r).get_file())
	names.sort()
	return (style_text.strip_edges() + "|" + ",".join(names)).sha256_text().substr(0, 12)


## The look a [param kind] of picture is made under now. The chain of earlier pictures is not part of
## it: rerolling the first picture would otherwise mark every later one stale.
static func current_signature(kind := "image") -> String:
	var held := "signature|" + kind
	if _held.has(held):
		return _held[held]
	# an edited reference instruction changes the look; the default does not
	var extra := ""
	for which: Variant in ["references", "self_reference"]:
		if not String(_all_prompts(which).get(kind, "")).is_empty():
			extra += "|" + ref_prompt(which, kind)
	_held[held] = look_signature(style(kind) + extra, references(kind))
	return _held[held]


## How the attachments are to be used, per kind and per group - `references` (the author's reference
## images) and `self_reference` (the chapter's earlier pictures) - editable in the document as
## `reference_prompt:` / `self_reference_prompt:`, written out with these defaults (rules/pictures/painter.md). Which
## attachments a group is ("the first 3 attached images") stays internal and is prepended by [method build_prompt].
static func ref_default(which: String, kind := "image") -> String:
	return Rules.say("pictures/painter." + which, {"sketch": kind == "sketch"})


## The instruction for [param which] group of attachments on [param kind]: the document's, or the default.
static func ref_prompt(which: String, kind := "image") -> String:
	var v := String(_all_prompts(which).get(kind, "")).strip_edges()
	return v if not v.is_empty() else ref_default(which, kind)


static func _all_prompts(which: String) -> Dictionary:
	var raw: Variant = _read("ref_prompts_" + which, {})
	return (raw as Dictionary).duplicate() if raw is Dictionary else {}


## The look as a document carries it - the style and the reference images - so a chapter keeps the look its pictures were made
## under (who paints them is the note's Painter, [NoteAgents]). References are absolute paths to the library's own copies. The
## PICTURE STYLE (each kind's style text and the instructions for its attachments) is kept once in the library and named by
## version (`style: {kept, v}`, [method Library.refer]); where the library cannot keep it, the block carries it whole, as a block
## from before does. What the look holds where it says nothing ([Defaults]): each kind's self-reference as [method set_look] reads
## a look that names none - each of them [method look] always writes.
static func note_defaults() -> Dictionary:
	var sr := {}
	for k: Variant in STYLE_KINDS:
		sr[k] = true
	return {"self_reference": sr}


static func look() -> Dictionary:
	var refs := {}
	for k: Variant in STYLE_KINDS:
		var list: Array = []
		for r: Variant in references(k):
			list.append(ProjectSettings.globalize_path(String(r)))
		if not list.is_empty():
			refs[k] = list
	# Written for every kind, on or off: a default that changed later must not silently change it.
	var sr := {}
	for k: Variant in STYLE_KINDS:
		sr[k] = self_reference(k)
	var kept := _style_now()
	var ref: Dictionary = {}
	if not _style_unfound.is_empty() and KeptVersions.what(kept) == String(_style_unfound["shown"]):
		ref = _style_unfound["ref"]
	else:
		_style_unfound = {}
		ref = styles_kept.refer(STYLE_NAME, kept, style_kept)
	var out := {"self_reference": sr}
	if not ref.is_empty():
		out["style"] = ref
	else:
		out.merge(kept)
	if not refs.is_empty():
		out["references"] = refs
	return out


## The picture style as it stands: each kind's style text where it is set ([method set_look] reads a kind it is not given as
## none) and the instructions for its attachments.
static func _style_now() -> Dictionary:
	var st := {}
	var rp := {}
	var sp := {}
	for k: Variant in STYLE_KINDS:
		if not style(k).strip_edges().is_empty():
			st[k] = style(k)
		rp[k] = ref_prompt("references", k)
		sp[k] = ref_prompt("self_reference", k)
	var kept := {"reference_prompt": rp, "self_reference_prompt": sp}
	if not st.is_empty():
		kept["style"] = st
	return kept


## Look block [param d] with the picture style it names by version ([method look]) laid under its own fields; {} of the style
## where the library has no such version, with [param errs] told which. A block that names none is whole already.
static func _whole_look(d: Dictionary, errs: PackedStringArray) -> Dictionary:
	if not Library.is_ref(d.get("style")):
		return d
	var why: Array = []
	var out := styles_kept.referred(d["style"], style_kept, why).duplicate(true)
	for w: Variant in why:
		errs.append("the picture style " + String(w))
	for k: Variant in d:
		if k != "style":
			out[k] = d[k]
	return out


## The style text look block [param look] (a note's `illustrations:`) gives a picture of [param kind]: the kept style it names
## by version, or its own copy - a map by kind, or as older documents wrote it, a bare string (the pictures'); "" for none.
static func style_in(look: Dictionary, kind := "image") -> String:
	var st: Variant = _whole_look(look, PackedStringArray()).get("style", {})
	return String((st as Dictionary).get(kind, "")) if st is Dictionary else (String(st) if kind == "image" else "")


## ...and back. Any image path is accepted (copied in by content, so a library copy is itself and a new
## file is imported).
##
## The block is the whole look: a style or reference list it does not name is none, not what the last
## chapter left. `style` and `references` may each be a map by kind or, as older documents wrote them, a
## bare string / list (the pictures'). Returns one line per file not taken.
static func set_look(named: Dictionary) -> PackedStringArray:
	var errs := PackedStringArray()
	if read_only():
		return errs
	_style_unfound = {}
	var d := _whole_look(named, errs)
	var unfound := not errs.is_empty()
	var st: Variant = d.get("style", {})
	var rf: Variant = d.get("references", {})
	if not (st is Dictionary):
		st = {"image": String(st)}
	if rf is Array:
		rf = {"image": rf}
	elif not (rf is Dictionary):
		rf = {}
	var sr: Variant = d.get("self_reference", {})
	if sr is bool:
		sr = {"image": sr, "sketch": sr}
	elif not (sr is Dictionary):
		sr = {}
	var all_sr := {}
	var all_st := {}
	var all_rf := {}
	for k: Variant in STYLE_KINDS:
		all_st[k] = String((st as Dictionary).get(k, ""))
		var list: Array = []
		var given: Variant = (rf as Dictionary).get(k, [])
		for p: Variant in (given as Array if given is Array else []):
			var dest := _take(String(p), errs)
			if not dest.is_empty() and not list.has(dest):
				list.append(dest)
		all_rf[k] = list
		all_sr[k] = bool((sr as Dictionary).get(k, true))
	_write("self_ref", all_sr)
	_write("styles", all_st)
	for pair: Variant in [["reference_prompt", "references"], ["self_reference_prompt", "self_reference"]]:
		var given: Variant = d.get(String(pair[0]), {})
		if not (given is Dictionary):
			given = {"image": String(given)}
		var all := {}
		for k: Variant in STYLE_KINDS:
			var v := String((given as Dictionary).get(k, "")).strip_edges()
			all[k] = "" if v == ref_default(String(pair[1]), String(k)) else v
		_write("ref_prompts_" + String(pair[1]), all)
	_write("refs_by_kind", all_rf)
	if unfound:
		_style_unfound = {"ref": named["style"], "shown": KeptVersions.what(_style_now())}
	return errs


## Who paints the note's pictures: its Painter ([NoteAgents], named by path: every launch compiles this), `{agent, model,
## effort}`, and each of them alone.
static func painter_choice() -> Dictionary:
	return (load("res://src/agent/note_agents.gd") as GDScript).call("pick", "painter")


static func backend() -> String:
	return String(painter_choice()["agent"])


static func painter_model() -> String:
	return String(painter_choice()["model"])


static func painter_effort() -> String:
	return String(painter_choice()["effort"])


# --- the prompt --------------------------------------------------------------

## The prompt, assembled (rules/pictures/painter.md's `prompt`). Pure, so the test can hold it to its rules.
##
## [param with_count] attachments after the author's references are the picture's own: the model sheets of who and what is
## in it ([method request_of]'s `with`), drawn as they are there ([param with_text], else the rules' `on_model`).
static func build_prompt(description: String, placement: String, style_text: String,
		ref_count: int, target: String, chain_count := 0, ref_text := "", chain_text := "", with_count := 0,
		with_text := "", guide_count := 0, guide_text := "") -> String:
	# The attachments arrive in that order (the author's references, then the chain), so each group is named by its place.
	# What each group is for is the author's ([method ref_default]); which attachments it is stays here because it depends on
	# the counts.
	var kind := kind_of(placement)
	if ref_text.strip_edges().is_empty():
		ref_text = ref_default("references", kind)
	if chain_text.strip_edges().is_empty():
		chain_text = ref_default("self_reference", kind)
	if with_text.strip_edges().is_empty():
		with_text = Rules.say("pictures/painter.on_model")
	if guide_count > 0 and guide_text.strip_edges().is_empty():
		guide_text = Rules.say("pictures/painter.on_guide")
	var groups: Array = []
	for g: Array in [[ref_count, "refs", ref_text], [with_count, "model", with_text], [chain_count, "earlier", chain_text],
			[guide_count, "guide", guide_text]]:
		if int(g[0]) > 0:
			groups.append({"n": int(g[0]), "text": String(g[2]).strip_edges(), "one": int(g[0]) == 1, "refs": g[1] == "refs",
				"model": g[1] == "model", "earlier": g[1] == "earlier", "guide": g[1] == "guide"})
	for i in groups.size():
		(groups[i] as Dictionary).merge({"only": groups.size() == 1, "first": groups.size() > 1 and i == 0,
			"last": groups.size() > 1 and i == groups.size() - 1, "next": i > 0 and i < groups.size() - 1})
	return Rules.say("pictures/painter.prompt", {"target": target, "description": description.strip_edges(),
		"format": placement_guide(placement), "style": style_text.strip_edges(), "sketch": placement == "sketch",
		"groups": groups})


## What each placement asks for (rules/pictures/painter.md's `format`): a plate for a full page; one clear subject for an
## inline picture (it reads at a few inches wide).
static func placement_guide(placement: String) -> String:
	var known := placement in ["sketch", "full", LOOP, POPUP, COVER, SPREAD, FLOOR, SHEET, PANEL, "screen"]
	return Rules.say("pictures/painter.format", {placement if known else "inline": true,
		"cells": LOOP_CELLS.x * LOOP_CELLS.y, "across": LOOP_CELLS.x, "down": LOOP_CELLS.y})


# --- the index ---------------------------------------------------------------

## A pop-up's placement ([method Manuscript.blocks]): painted on flat magenta, then cut out of it.
const POPUP := "popup"
## A picture a pop-up book prints across a spread behind its pop-ups ([method SpreadLayersPart.pictures_in]).
const SPREAD := "spread"
## A book's front cover (`<!-- image (cover): -->`, [BookLayout.cover]): set whole between its title and its author.
const COVER := "cover"
## A pop-up spread's floor (`<!-- image (floor): -->`), printed under its pop-ups and seen from above.
const FLOOR := "floor"
## A model sheet (a character's turnaround, faces or mouths): its drawings side by side on white.
const SHEET := "sheet"
## A storyboard panel: one moment of a scene as the camera frames it.
const PANEL := "panel"
## The puppet host that cuts a pop-up out of its ground, and its environment ([Deps] row).
const CUT_HOST := "res://hosts/puppet/rig.py"
const CUT_VENV := "user://puppet_venv"
const CUT_DEP := "puppet_venv"
const CUT_TIMEOUT_S := 120


## The stored record for [param key]: {prompt, placement, versions: [{file, sig, at}], current}.
static func entry(key: String) -> Dictionary:
	var idx: Dictionary = _read("index", {})
	var e: Variant = idx.get(key, {})
	return e if e is Dictionary else {}


static func _put_entry(key: String, e: Dictionary) -> void:
	var idx: Dictionary = _read("index", {})
	idx[key] = e
	_write("index", idx)


## The versions that still exist on disk, oldest first: the entry's own records, in a list of the caller's.
static func versions(key: String) -> Array:
	var held := "versions|" + key
	if not _held.has(held):
		var out: Array = []
		for v: Variant in (entry(key).get("versions", []) as Array):
			if v is Dictionary and FileAccess.file_exists(String((v as Dictionary).get("file", ""))):
				out.append(v)
		_held[held] = out
	return (_held[held] as Array).duplicate()


## Which of [param key]'s versions is shown: the one the note open sets (`file`), else the library's chosen; -1 for none.
static func current_index(key: String) -> int:
	var vs := versions(key)
	if vs.is_empty():
		return -1
	var file: Variant = set_of(key, "file")
	if file is String and not String(file).is_empty():
		for i in vs.size():
			if String((vs[i] as Dictionary).get("file", "")).get_file() == file:
				return i
	return clampi(int(entry(key).get("current", vs.size() - 1)), 0, vs.size() - 1)


## The picture currently chosen for [param key] as it is shown (its mirrored copy where it is flipped), absolute, or ""
## when there is none yet.
static func path_for(key: String) -> String:
	var i := current_index(key)
	if i < 0:
		return ""
	return ProjectSettings.globalize_path(_shown(versions(key)[i]))


## The file of each of [param images] (rows of [method Manuscript.images]' shape) that is painted, `{its key: path}`.
static func files_of(images: Array) -> Dictionary:
	var out := {}
	for im: Dictionary in images:
		var path := path_for(String(im["key"]))
		if not path.is_empty():
			out[String(im["key"])] = path
	return out


## Version [param i] of [param key] shown: the note open's choice where there is a note, else the library's.
static func select_version(key: String, i: int) -> void:
	var n := versions(key).size()
	if n == 0 or read_only():
		return
	if _store != null:
		set_value(key, "file", String((versions(key)[clampi(i, 0, n - 1)] as Dictionary)["file"]).get_file())
		return
	var e := entry(key)
	e["current"] = clampi(i, 0, n - 1)
	_put_entry(key, e)
	revision += 1


## Delete version [param i] of [param key] - its file and its place in the index - and show the one
## before it (or, when it was the first, the next). With none left the picture is missing again.
## [method chain_refs] sends whatever is current, so deleting is how a bad picture stops being passed on.
## Returns false when nothing went.
static func delete_version(key: String, i: int) -> bool:
	if read_only():
		return false
	var vs := versions(key)
	if i < 0 or i >= vs.size():
		return false
	var file := String((vs[i] as Dictionary)["file"])
	var sent := sent_of(key, i)
	_stop_flip(file)
	_drop_mirror(vs[i])
	if (vs[i] as Dictionary).has("clip"):
		Files.remove_tree(ProjectSettings.globalize_path(file.get_base_dir()))     # a clip's frames are its folder
	else:
		Files.remove(file)
		# a pop-up's painting, kept beside its cut
		Files.remove(ProjectSettings.globalize_path(file).get_basename() + ".painted.png")
	# ...and what was sent to paint it, with the pictures copied beside it
	for r: Variant in sent.get("refs", []):
		var path := String((r as Dictionary).get("path", ""))
		if path.begins_with(ProjectSettings.globalize_path(file).get_basename() + ".sent_"):
			Files.remove(path)
	Files.remove(_sent_file(file))
	var at := current_index(key)
	vs.remove_at(i)
	if set_of(key, "file") == file.get_file():
		set_value(key, "file", null)
	var e := entry(key)
	e["versions"] = vs
	if vs.is_empty():
		e.erase("current")
	elif at >= i:
		e["current"] = maxi(at - 1, 0)
	else:
		e["current"] = at
	_put_entry(key, e)
	revision += 1
	return true


## Made under a different style or reference set than the one now in force.
static func is_stale(key: String) -> bool:
	var i := current_index(key)
	if i < 0:
		return false
	if (versions(key)[i] as Dictionary).has("imported"):
		return false                # made under no style, so no style can outdate it
	var kind := kind_for(key, String(entry(key).get("placement", "")))
	return String((versions(key)[i] as Dictionary).get("sig", "")) != current_signature(kind)


## "missing", "queued", "running", "ready" or "error".
static func status(key: String) -> String:
	if _jobs.has(key) or _landing.has(key) or _decoding.has(key) or _cutting.has(key) or PageCapture.busy(key):
		return "running"
	for q: Variant in _queue:
		if String((q as Dictionary)["key"]) == key:
			return "queued"
	if (_errors.has(key) or not PageCapture.error_of(key).is_empty()) and current_index(key) < 0:
		return "error"
	return "ready" if current_index(key) >= 0 else "missing"


## What [param key]'s painter is doing now ([method TextGen.status_of]); "waiting its turn" while it
## is queued; "" otherwise.
static func activity(key: String) -> String:
	if _jobs.has(key):
		return TextGen.status_of(_jobs[key])
	if _landing.has(key):
		return "keeping the painting"
	if _decoding.has(key):
		return "decoding %s" % String((_decoding[key] as Dictionary)["name"])
	if _cutting.has(key):
		return "cutting it out of its ground" if int((_cutting[key] as Dictionary)["pid"]) > 0 \
			else "waiting for the puppet environment to be installed, to cut it out"
	for q: Variant in _queue:
		if String((q as Dictionary)["key"]) == key:
			return "waiting for the pictures it is painted after" if _waits(q) else "waiting its turn"
	return ""


static func error_of(key: String) -> String:
	var e := String(_errors.get(key, ""))
	return e if not e.is_empty() else PageCapture.error_of(key)


static func busy() -> int:
	return _jobs.size() + _landing.size() + _queue.size() + _cutting.size() + PageCapture.pending()


## [param image]'s row of the Pipeline card ([PipelineRow], [MadeSteps]), whichever card lists it: its words its name, where it
## stands, what it says (its version, made under another look, what its painter is doing, why it failed), and its ⟳'s words
## where they are not a painted picture's (a clip's loop, a page's capture). The one way a picture is said on a row.
static func fill_row(image: Dictionary, r: PipelineRow) -> void:
	var key := String(image["key"])
	var st := status(key)
	var stale := is_stale(key)
	r.label = String(as_set(image).get("prompt", ""))
	r.tip = r.label
	r.state = PipelineRow.from_picture(st, stale)
	match st:
		"ready":
			var n := versions(key).size()
			r.said = ("v%d/%d" % [current_index(key) + 1, n]) if n > 1 else ""
			if stale:
				r.said = (r.said + " - " if not r.said.is_empty() else "") + "made under another style"
		"queued", "running":
			r.said = activity(key)
		"error":
			r.said = error_of(key)
	var made := not path_for(key).is_empty()
	r.vars = {"made": made}
	if image.has("clip"):
		# a clip is painted as a loop, or a video imported for it on the Pictures card
		if st in ["ready", "missing"]:
			r.said = clip_label(image) + ((" - " + r.said) if not r.said.is_empty() else "")
		r.tip = "%s\n\nA clip: painted as a short loop, or a video imported for it on the Pictures card (Import…)." % r.label
		r.again = loop_words(made)
	elif image.has("url"):
		r.again = Rules.job("pictures/capture")
	r.open = not read_only() and not st in ["queued", "running"]


## What a clip's Generate does, in words (rules/pictures/painter.md), [param made] where it has one.
static func loop_words(made: bool) -> String:
	return Rules.job("pictures/painter", "loop", {"cells": LOOP_CELLS.x * LOOP_CELLS.y, "fps": LOOP_FPS, "made": made})


## How a clip says what it is: "clip, 12 fps, 8.0 s" for a video, "painted loop, 6 frames at 8 fps" for a loop, else the video
## its script names.
static func clip_label(image: Dictionary) -> String:
	var key := String(image["key"])
	var c := clip_of(key)
	if c.is_empty():
		return "clip: %s" % String(image["clip"])
	var at := current_index(key)
	if at >= 0 and (versions(key)[at] as Dictionary).has("loop"):
		return "painted loop, %d frames at %d fps" % [int(c["frames"]), int(c["fps"])]
	return "clip, %d fps, %.1f s" % [int(c["fps"]), float(c["frames"]) / maxf(float(c["fps"]), 1.0)]


## Capture A real page as [param image]'s picture - a picture row with a `url` (see
## [PageCapture]). Like generation it is explicit, and a recapture is a new version. "" when
## queued, else why not.
static func capture(image: Dictionary) -> String:
	if read_only():
		return "this session is read-only (a render or a probe) - nothing is captured here"
	var url := String(image.get("url", ""))
	if url.is_empty():
		return "not a page"
	if not url.begins_with("http://") and not url.begins_with("https://"):
		url = "https://" + url
	var err := PageCapture.request(String(image["key"]), url)
	if err.is_empty():
		pump()
	return err


# --- generation --------------------------------------------------------------

## Ask for a picture of [param image] (a [Manuscript.images] row: key, prompt, placement). A
## reroll when one already exists. Returns "" when queued, else why not.
static func generate(image: Dictionary) -> String:
	if read_only():
		return "this session is read-only (a render or a probe) - nothing is generated here"
	var key := String(image.get("key", ""))
	if key.is_empty() or String(image.get("prompt", "")).strip_edges().is_empty():
		return "no description"
	if status(key) in ["queued", "running"]:
		return ""
	var req := request_of(image)
	var who := String((req.get("painter", {}) as Dictionary).get("agent", backend()))
	if not ImageGen.make(who).available():
		return "%s is not installed" % Registry.label(ImageGen.REGISTRY, who)
	_errors.erase(key)
	_queue.append(req)
	pump()
	return ""


## Paint [param image]'s picture again as it is shown, with only [param direction] (the author's words) changed: the
## picture shown is the painter's one reference ([constant REFINE_RULES]), and what it makes lands as a new version, chosen,
## the one it was made from kept before it. [param pick] (`{agent, model, effort}`) is who paints it, this once; empty, the
## note's painter. A clip and a page captured are not refined. "" when queued, else why not.
static func refine(image: Dictionary, direction: String, pick := {}) -> String:
	var req := refine_request(image, direction, pick)
	if req.has("error"):
		return String(req["error"])
	_errors.erase(String(req["key"]))
	_queue.append(req)
	pump()
	return ""


## What [method refine] queues for [param image]: the request, its `from` the file shown now; or `{error}`, why not. A
## pop-up's is its painting as it was painted, on the ground it is cut off ([constant GROUND]); one shown mirrored, or with no
## painting kept (an imported one), says `lay`: the picture shown is laid on that ground for the painter ([method _laid]).
static func refine_request(image: Dictionary, direction: String, pick := {}) -> Dictionary:
	if read_only():
		return {"error": "this session is read-only (a render or a probe) - nothing is refined here"}
	var key := String(image.get("key", ""))
	if image.has("clip") or image.has("url"):
		return {"error": "only a painted picture is refined"}
	var i := current_index(key)
	if key.is_empty() or i < 0:
		return {"error": "there is no picture to refine"}
	if direction.strip_edges().is_empty():
		return {"error": "say what to change"}
	if status(key) in ["queued", "running"]:
		return {"error": "it is being painted already"}
	var agent := String(pick.get("agent", ""))
	var who := agent if not agent.is_empty() else backend()
	if not ImageGen.make(who).available():
		return {"error": "%s is not installed" % Registry.label(ImageGen.REGISTRY, who)}
	var v: Dictionary = versions(key)[i]
	var req := request_of(image)
	req.erase("painter")
	req["refine"] = direction.strip_edges()
	req["from"] = ProjectSettings.globalize_path(_shown(v))
	if String(req["placement"]) == POPUP:
		# a cut-out is refined on its ground, so what comes back is cut as the first was
		var painted := String(v["file"]).get_basename() + ".painted.png"
		if String(v["file"]) == _shown(v) and FileAccess.file_exists(painted):
			req["from"] = ProjectSettings.globalize_path(painted)
		else:
			req["lay"] = true
	req["sig"] = String(v.get("sig", ""))
	if v.has("imported"):
		req["imported"] = v["imported"]
	if not agent.is_empty():
		req["painter"] = pick.duplicate()
	return req


## What a refine is told ([Rules], rules/agents/picture_refine.md).
const REFINE_RULES := "agents/picture_refine.prompt"
## The flat ground a pop-up is painted on and cut off ([method placement_guide]), and the margin of it left round a cut-out
## laid on it again ([method _laid]), a share of its longer side.
const GROUND := Color(1.0, 0.0, 1.0)
const GROUND_MARGIN := 0.15


## The cut-out at [param from] laid on the flat ground with a margin of it all round, kept at [param to] (absolute paths): what
## a painter refining it is shown, where its painting on the ground is not the picture shown. [param to], or [param from]
## where it could not be laid.
static func _laid(from: String, to: String) -> String:
	var cut := Image.new()
	if cut.load(from) != OK or cut.is_empty():
		return from
	cut.convert(Image.FORMAT_RGBA8)
	var m := roundi(float(maxi(cut.get_width(), cut.get_height())) * GROUND_MARGIN)
	var on := Image.create_empty(cut.get_width() + 2 * m, cut.get_height() + 2 * m, false, Image.FORMAT_RGBA8)
	on.fill(GROUND)
	on.blend_rect(cut, Rect2i(Vector2i.ZERO, cut.get_size()), Vector2i(m, m))
	on.convert(Image.FORMAT_RGB8)
	return to if Files.save_image(on, to).is_empty() else from


## What painting [param image] asks the painter for: `{key, prompt, placement}` - a clip painted as a loop, one sheet of
## cells cut into its frames as it lands ([method _keep_loop]).
##
## A row's `with` (paths) are its own attachments - the model sheets of who and what it shows - sent after the author's
## references; its `after` (picture keys) are the pictures it is painted after, waited for and attached as `with` is, each as it
## is painted when the row starts ([method _waits]); its `guide` (a path) is what it is painted over, sent last and told as its
## `guide_text` says.
static func request_of(image: Dictionary) -> Dictionary:
	var im := as_set(image)
	var req := {"key": String(im.get("key", "")), "prompt": String(im.get("prompt", "")),
		"placement": LOOP if im.has("clip") else String(im.get("placement", "inline"))}
	for k: String in ["with", "after"]:
		if im.get(k) is Array and not (im[k] as Array).is_empty():
			req[k] = (im[k] as Array).duplicate()
	for k: String in ["style", "painter", "guide", "guide_text", "names"]:
		if im.has(k):
			req[k] = im[k]
	return req


## Stop painting [param keys]: each waiting is taken out of the line, each being painted has its painter
## stopped, each clip being decoded is stopped and its frames dropped. What was made before stays.
static func stop(keys: Array) -> void:
	_queue = _queue.filter(func(q: Dictionary) -> bool: return not keys.has(String(q["key"])))
	for key: Variant in keys:
		if _decoding.has(key):
			_drop_decode(String(key))
		if _cutting.has(key):
			Subprocess.stop(int((_cutting[key] as Dictionary)["pid"]))
			_cutting.erase(key)
		if not _jobs.has(key):
			continue
		Subprocess.stop(int((_jobs[key] as Dictionary)["pid"]))
		_jobs.erase(key)


## Start what fits, notice what finished. Called from main._process and from the panel (a job is a
## subprocess and something with a frame has to see it end).
static func pump() -> void:
	# come back to (from a file manager, say): what is on disk is looked at again
	var tree := Engine.get_main_loop() as SceneTree
	var focused := tree != null and tree.root.has_focus()
	if focused and not _focused:
		look_again()
	_focused = focused
	if read_only():
		_tell()
		return
	for c: Variant in PageCapture.pump():
		var img := Image.new()
		if img.load(String(c["file"])) != OK:
			_errors[String(c["key"])] = "the capture could not be read"
			continue
		var err := _add_version(String(c["key"]), img, {"sig": "", "imported": "captured",
			"url": String(c["url"])}, String(c["url"]), "page")
		if err.is_empty():
			print("ghost: page %s captured" % String(c["url"]))
	_advance_clips()
	_advance_flips()
	_advance_jobs()
	_advance_landings()
	_advance_cuts()
	while _jobs.size() < MAX_JOBS:
		var i := _next_startable()
		if i < 0:
			break
		_start(_queue.pop_at(i))
	_tell()


## [param on_change] called once a picture's state has moved - one landed, a version chosen, one asked for, begun, ended or
## failed, the look changed - for as long as its object lives: what a list of pictures redraws on, never a poll. What a painter is
## doing as it paints ([method activity]) moves on its own and tells no one.
static func follow(on_change: Callable) -> void:
	if not _told.has(on_change):
		_told.append(on_change)


## Each follower told, where the pictures' state has moved since they were last ([method pump], every frame).
static func _tell() -> void:
	if _told.is_empty():
		return
	var at := [revision, _jobs.keys(), _queue.size(), _errors.size(), _decoding.size(), _cutting.size(),
		PageCapture.pending(), PageCapture.errors_n(), current_signature("image"), current_signature("sketch")]
	if at == _told_at:
		return
	_told_at = at
	_told = _told.filter(func(c: Callable) -> bool: return c.is_valid())
	for c: Callable in _told.duplicate():
		c.call()


## Notice which painting jobs ended: land each, or - for a painter in steps (see [AgentJobs]) -
## let it start its next one, and the job runs on.
static func _advance_jobs() -> void:
	for key: Variant in _jobs.keys():
		var job: Dictionary = _jobs[key]
		var pid := int(job["pid"])
		if Subprocess.alive(pid):
			if int(Time.get_unix_time_from_system()) - int(job["started"]) > JOB_TIMEOUT_S:
				Subprocess.stop(pid)
				_errors[key] = "timed out after %d s" % JOB_TIMEOUT_S
				_jobs.erase(key)
			continue
		Subprocess.forget(pid)
		var next := int((job["gen"] as ImageGen.Backend).advance(job))
		if next > 0:
			job["pid"] = next
			continue
		_jobs.erase(key)
		_land(String(key), job)


## The first queued request that may start now. A self-referencing kind runs one at a time, in the order asked, until it has
## [constant CHAIN_SEED] pictures made for the rest to see ([method chain_refs]): two painting together could not reference
## each other, but once the look is set every later picture can paint beside the others, each seeing what is made.
static func _next_startable() -> int:
	for i in _queue.size():
		if _waits(_queue[i]):
			continue
		var kind := _kind_of_request(_queue[i])
		if not self_reference(kind) or chain_refs(String((_queue[i] as Dictionary)["key"])).size() >= CHAIN_SEED:
			return i
		var busy_kind := false
		for k: Variant in _jobs:
			if _kind_of_request(_jobs[k] as Dictionary, String(k)) == kind:
				busy_kind = true
		for q in range(i):
			if _kind_of_request(_queue[q]) == kind and not _waits(_queue[q]):
				busy_kind = true
		if not busy_kind:
			return i
	return -1


## Whether queued [param req] waits for a picture it is painted after: one queued, painting, landing or made ready elsewhere.
static func _waits(req: Dictionary) -> bool:
	for k: Variant in req.get("after", []):
		if String(k) != String(req["key"]) and (_readying.has(k) or status(String(k)) in ["queued", "running"]):
			return true
	return false


## Picture [param key] made ready elsewhere ([param on]), or no longer: what is painted after it waits while it is. Its maker
## lets go however it ends, asked for or not.
static func making_ready(key: String, on: bool) -> void:
	if on: _readying[key] = true
	else: _readying.erase(key)


## The style a queued request or a job [param req] is painted in ([param key]: its picture's, where it does not say it).
static func _kind_of_request(req: Dictionary, key := "") -> String:
	return String(req["style"]) if req.has("style") \
		else kind_for(String(req.get("key", key)), String(req.get("placement", "")))


## The earlier pictures of [param key]'s kind in the chapter that exist now, as the chain sends
## them: the first, then the most recent, [constant CHAIN_MAX] in all, oldest first.
static func chain_refs(key: String) -> Array:
	var at := -1
	var kind := "image"
	for i in _chapter.size():
		if String((_chapter[i] as Dictionary)["key"]) == key:
			at = i
			kind = kind_for(key, String((_chapter[i] as Dictionary).get("placement", "")))
			break
	var made: Array = []
	for i in range(maxi(at, 0)):
		var im: Dictionary = _chapter[i]
		var k := String(im["key"])
		if kind_for(k, String(im.get("placement", ""))) == kind and k != key and not path_for(k).is_empty() \
				and not made.has(path_for(k)):
			made.append(path_for(k))
	if made.size() <= CHAIN_MAX:
		return made
	return [made[0]] + made.slice(made.size() - (CHAIN_MAX - 1))


static func _start(req: Dictionary) -> void:
	var key := String(req["key"])
	var job := job_of(req)
	var gen: ImageGen.Backend = job["gen"]
	var pid := gen.start(job)
	if pid <= 0:
		_errors[key] = gen.failure(job)
		return
	job["pid"] = pid
	_jobs[key] = job
	print("ghost: %s %s (%s, %d reference%s)" % ["refining" if job.has("refine") else "painting", key, job["placement"],
		(job["refs"] as Array).size(), "" if (job["refs"] as Array).size() == 1 else "s"])


## The job a queued [param req] starts, not yet started: its painter (`gen`), folder, target, references and prompt. A
## refine's one reference is the picture it is made from, and its painter may be its own ([method refine]).
static func job_of(req: Dictionary) -> Dictionary:
	var key := String(req["key"])
	var painter: Dictionary = req.get("painter", {})
	var agent := String(painter.get("agent", backend()))
	var stamp := Time.get_ticks_msec()
	var dir := ProjectSettings.globalize_path(_root.path_join("jobs").path_join("%s_%d" % [key, stamp]))
	var target := dir.path_join("image.png")
	var kind := String(req["style"]) if req.has("style") else kind_of(String(req["placement"]))
	var job := {
		"key": key, "dir": dir, "target": target, "style": kind,
		"placement": String(req["placement"]), "description": String(req["prompt"]), "backend": agent,
		"model": String(painter.get("model", painter_model())), "effort": String(painter.get("effort", painter_effort())),
		# A second of slack: file mtimes are whole seconds and the clock read is not.
		"started": int(Time.get_unix_time_from_system()) - 1,
		"gen": ImageGen.make(agent),
	}
	if req.has("refine"):
		job["refs"] = [_laid(String(req["from"]), dir.path_join("from.png")) if bool(req.get("lay", false))
			else String(req["from"])]
		job["sig"] = String(req["sig"])
		job["refine"] = String(req["refine"])
		job["prompt"] = Rules.say(REFINE_RULES, {"target": target, "description": String(req["prompt"]),
			"direction": String(req["refine"]), "sketch": kind == "sketch", "popup": String(req["placement"]) == POPUP})
		if req.has("imported"):
			job["imported"] = req["imported"]
		job["sent"] = _sent(job, ["from"])
		return job
	var refs: Array = []
	for r: Variant in references(kind):
		refs.append(ProjectSettings.globalize_path(String(r)))
	# The author's references first, then the picture's own, then the chain: the prompt tells the model which is which.
	var chain: Array = chain_refs(key) if self_reference(kind) else []
	var n_static := refs.size()
	var own: Array = []
	# ...each named, where the request says what it is (`names`, by the picture's key): its painter knows whose sheet each is
	var own_names: Array = []
	var withs: Array = req.get("with", [])
	var afters: Array = req.get("after", [])
	var names: Dictionary = req.get("names", {}) if req.get("names") is Dictionary else {}
	for i in withs.size() + afters.size():
		var k := String(afters[i - withs.size()]) if i >= withs.size() else ""
		var w := path_for(k) if i >= withs.size() else String(withs[i])
		if not w.is_empty() and FileAccess.file_exists(w) and not own.has(ProjectSettings.globalize_path(w)):
			own.append(ProjectSettings.globalize_path(w))
			own_names.append(String(names.get(k, "")))
	refs.append_array(own)
	var model_text := ""
	if own_names.any(func(n: String) -> bool: return not n.is_empty()):
		var listed: Array = []
		for i in own_names.size():
			listed.append({"n": i + 1, "name": String(own_names[i]) if not String(own_names[i]).is_empty() else "another"})
		model_text = Rules.say("pictures/painter.on_model", {"named": listed})
	refs.append_array(chain)
	# ...and what it is painted over, last
	var guide := String(req.get("guide", ""))
	var guided := not guide.is_empty() and FileAccess.file_exists(guide)
	if guided:
		refs.append(ProjectSettings.globalize_path(guide))
	job["refs"] = refs
	job["sig"] = current_signature(kind)
	job["prompt"] = build_prompt(String(req["prompt"]), String(req["placement"]), style(kind), n_static, target, chain.size(),
		ref_prompt("references", kind), ref_prompt("self_reference", kind), own.size(), model_text, 1 if guided else 0,
		String(req.get("guide_text", "")))
	var roles: Array = []
	for g: Array in [[n_static, "references"], [own.size(), "model"], [chain.size(), "earlier"], [1 if guided else 0, "guide"]]:
		for _i in int(g[0]):
			roles.append(g[1])
	job["sent"] = _sent(job, roles)
	return job


# What job [param job] sends its painter, kept with the version it makes ([method sent_of]): its words, who paints it, and each
# picture attached in order with what it is for ([param roles]: references, model, earlier, guide, from).
static func _sent(job: Dictionary, roles: Array) -> Dictionary:
	var refs: Array = []
	for i in (job["refs"] as Array).size():
		refs.append({"path": String((job["refs"] as Array)[i]), "as": String(roles[i]) if i < roles.size() else ""})
	return {"prompt": String(job["prompt"]), "backend": String(job["backend"]), "model": String(job["model"]),
		"effort": String(job["effort"]), "refs": refs}


## A job ended. Take its picture into the library as a new version, or record why not.
static func _land(key: String, job: Dictionary) -> void:
	var gen: ImageGen.Backend = job["gen"]
	var made := gen.resolve(job)
	if made.is_empty():
		_errors[key] = gen.failure(job)
		push_warning("ghost: illustration %s failed - %s" % [key, _errors[key]])
		return
	var placement := String(job["placement"])
	var plain := placement != LOOP and not (placement == POPUP and (not job.has("imported") or job.has("refine")))
	var file := _root.path_join(key).path_join("v%03d.png" % _free_number(key)) if plain else ""
	var box := {}
	_landing[key] = {"job": job, "file": file, "box": box,
		"task": WorkerThreadPool.add_task(func() -> void: _read_painting(made, file, box), false, "a painting kept")}


# On a worker: the painting at [param made] read and, where [param file] says where it is kept, kept there as a real PNG
# (re-encoded rather than copied, whatever the painter wrote); into [param box] only: `img` read, `kept` once kept, `error`.
static func _read_painting(made: String, file: String, box: Dictionary) -> void:
	var img := Image.new()
	if img.load(made) != OK or img.is_empty():
		box["error"] = ""
		return
	if file.is_empty():
		box["img"] = img
		return
	var why := Files.save_image(img, file)
	if not why.is_empty():
		box["error"] = why
		return
	box["kept"] = true


## Every painting being read and kept waited for, and landed now: a test's, which has no frames to wait through.
static func settle_landings() -> void:
	for key: Variant in _landing.keys():
		var l: Dictionary = _landing[key]
		WorkerThreadPool.wait_for_task_completion(int(l["task"]))
		_landing.erase(key)
		_landed(String(key), l["job"], l["box"], String(l["file"]))


## Notice which paintings are read and kept ([method _read_painting]): each landed as its placement asks.
static func _advance_landings() -> void:
	for key: Variant in _landing.keys():
		var l: Dictionary = _landing[key]
		if not WorkerThreadPool.is_task_completed(int(l["task"])):
			continue
		WorkerThreadPool.wait_for_task_completion(int(l["task"]))
		_landing.erase(key)
		_landed(String(key), l["job"], l["box"], String(l["file"]))


# Painting [param key] read on a worker ([param box]): a painted loop cut, a pop-up cut off its ground, any other kept at
# [param file] as its newest version.
static func _landed(key: String, job: Dictionary, box: Dictionary, file: String) -> void:
	var gen: ImageGen.Backend = job["gen"]
	if box.has("error"):
		var why := String(box["error"])
		_errors[key] = gen.failure(job) if why.is_empty() else why
		push_warning("ghost: illustration %s failed - %s" % [key, _errors[key]])
		return
	if String(job["placement"]) == LOOP:
		var cut := _keep_loop(key, box["img"] as Image, job)
		if not cut.is_empty():
			_errors[key] = cut
			return
		print("ghost: illustration %s is a painted loop (v%d)" % [key, versions(key).size()])
		if job.has("dir"):
			Files.remove_tree(String(job["dir"]))
		return
	var rec := {"sig": String(job["sig"]), "backend": String(job["backend"])}
	if job.has("sent"):
		rec["sent"] = job["sent"]
	if job.has("refine"):
		rec["refined"] = String(job["refine"])
	if job.has("imported"):
		rec["imported"] = job["imported"]
	# (an imported pop-up is kept as it came; refined, it was painted on the ground as any other is)
	if file.is_empty():
		var why := _start_cut(key, box["img"] as Image, rec, job)
		if not why.is_empty():
			_errors[key] = why
		return
	_kept_version(key, file, rec, String(job["description"]), String(job["placement"]))
	print("ghost: illustration %s ready (v%d)" % [key, versions(key).size()])
	# The job's scratch is done with once the picture is in the library; a failed job keeps its
	# directory (its event log is the only record of why).
	if job.has("dir"):
		Files.remove_tree(String(job["dir"]))


## Pop-up [param key]'s painting [param img] cut out of its flat ground by the puppet host, its job [param job] and
## version record [param rec] carried until the cut lands ([method _advance_cuts]). "" when started (or owed while the
## environment installs), else why not.
static func _start_cut(key: String, img: Image, rec: Dictionary, job: Dictionary) -> String:
	var dir := String(job.get("dir", ""))
	if dir.is_empty():
		dir = _root.path_join("jobs").path_join("%s_cut_%d" % [key, Time.get_ticks_msec()])
	var abs_dir := ProjectSettings.globalize_path(dir)
	DirAccess.make_dir_recursive_absolute(abs_dir)
	var painted := abs_dir.path_join("painted.png")
	if not Files.save_image(img, painted).is_empty():
		return "could not keep the painting to cut it out (%s)" % painted
	_cutting[key] = {"pid": 0, "dir": abs_dir, "painted": painted, "rec": rec,
		"description": String(job["description"]), "placement": String(job["placement"]), "started": 0}
	return _run_cut(key)


## Start [param key]'s owed cut, if the puppet environment is there; "" when started or still owed, else why not.
static func _run_cut(key: String) -> String:
	var c: Dictionary = _cutting[key]
	if not Provision.ensure(CUT_DEP):
		return ""                  # being installed: tried again each pump
	var py := Deps.venv_bin(CUT_VENV, "python")
	var host := BundledHosts.path(CUT_HOST)
	if not FileAccess.file_exists(py) or host.is_empty():
		_cutting.erase(key)
		return "the puppet environment is not installed, so the pop-up cannot be cut out"
	var dir := String(c["dir"])
	Files.remove(dir.path_join("done.json"))
	var spec := dir.path_join("cut.json")
	if not Files.write_text(spec, JSON.stringify({"src": c["painted"], "out": dir.path_join("cut.png"), "dir": dir})).is_empty():
		_cutting.erase(key)
		return "could not write the cut's spec"
	var pid := Subprocess.start_logged(py, PackedStringArray(["-I", host, "sticker", spec]), dir.path_join("cut.log"),
		"popup cut " + key)
	if pid <= 0:
		_cutting.erase(key)
		return "could not start the puppet host to cut the pop-up out"
	c["pid"] = pid
	c["started"] = int(Time.get_unix_time_from_system())
	print("ghost: cutting pop-up %s out of its ground" % key)
	return ""


## Notice which cuts ended: the cut picture kept as the pop-up's newest version, its painting beside it, or why not.
static func _advance_cuts() -> void:
	for key: Variant in _cutting.keys():
		var c: Dictionary = _cutting[key]
		var pid := int(c["pid"])
		if pid <= 0:
			var why := _run_cut(String(key))
			if not why.is_empty():
				_errors[key] = why
			continue
		if Subprocess.alive(pid):
			if int(Time.get_unix_time_from_system()) - int(c["started"]) > CUT_TIMEOUT_S:
				Subprocess.stop(pid)
				_errors[key] = "the cut timed out after %d s" % CUT_TIMEOUT_S
				_cutting.erase(key)
			continue
		Subprocess.forget(pid)
		_cutting.erase(key)
		var dir := String(c["dir"])
		var done: Variant = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join("done.json"))) \
			if FileAccess.file_exists(dir.path_join("done.json")) else null
		if not (done is Dictionary) or not bool((done as Dictionary).get("ok", false)):
			_errors[key] = "the pop-up could not be cut out: %s" % (String((done as Dictionary).get("error", "")) \
				if done is Dictionary else "the cut left no answer (%s)" % dir.path_join("cut.log"))
			continue
		var cut := Image.new()
		if cut.load(dir.path_join("cut.png")) != OK:
			_errors[key] = "the cut picture could not be read"
			continue
		var rec: Dictionary = c["rec"]
		var err := _add_version(String(key), cut, rec, String(c["description"]), String(c["placement"]))
		if not err.is_empty():
			_errors[key] = err
			continue
		# the painting is kept beside its cut, so a cut can be made again without painting it again
		var file := ProjectSettings.globalize_path(String(rec["file"]))
		Files.copy(String(c["painted"]), file.get_basename() + ".painted.png")
		print("ghost: pop-up %s cut out (v%d)" % [key, versions(String(key)).size()])
		Files.remove_tree(dir)


## [param img] into the library as [param key]'s newest version, chosen. [param rec] is the
## version's record beyond its file and time. "" on success, else why not.
static func _add_version(key: String, img: Image, rec: Dictionary, prompt: String,
		placement: String) -> String:
	var file := _root.path_join(key).path_join("v%03d.png" % _free_number(key))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(file.get_base_dir()))
	# Re-encoded rather than copied, so the library holds a real PNG whatever the painter wrote.
	if not Files.save_image(img, file).is_empty():
		return "could not write %s" % file
	_kept_version(key, file, rec, prompt, placement)
	return ""


## [param rec], its picture kept at [param file], as [param key]'s newest version; what was sent to paint it kept beside it.
static func _kept_version(key: String, file: String, rec: Dictionary, prompt: String, placement: String) -> void:
	var sent: Variant = rec.get("sent")
	rec.erase("sent")
	if sent is Dictionary:
		_keep_sent(file, sent)
	rec["file"] = file
	_keep_version(key, rec, prompt, placement)


## What was sent to paint version [param i] of [param key] (the one shown where -1): `{prompt, backend, model, effort, refs}`,
## each of `refs` `{path, as}` in the order attached - `as` what it was for (references, model, earlier, guide, from); {} where
## nothing was kept (a version imported, captured, or painted before this was kept).
static func sent_of(key: String, i := -1) -> Dictionary:
	var vs := versions(key)
	var at := current_index(key) if i < 0 else i
	if at < 0 or at >= vs.size():
		return {}
	var path := _sent_file(String((vs[at] as Dictionary)["file"]))
	if not FileAccess.file_exists(path):
		return {}
	var got: Variant = Files.held(path, _read_json)
	return (got as Dictionary).duplicate(true) if got is Dictionary else {}


static func _read_json(path: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null


# Where what was sent to paint the version at [param file] is kept: beside it.
static func _sent_file(file: String) -> String:
	return ProjectSettings.globalize_path(file).get_basename() + ".sent.json"


# What was sent ([param sent], [method _sent]) kept beside the version at [param file]: a picture outside the library (a guide, a
# picture laid in a job's folder) copied beside it as it was, since what made it may be drawn again or cleared; one in the
# library is named where it is.
static func _keep_sent(file: String, sent: Dictionary) -> void:
	var lib := ProjectSettings.globalize_path(_root).path_join("")
	var jobs := lib.path_join("jobs").path_join("")
	var base := ProjectSettings.globalize_path(file).get_basename()
	var refs: Array = []
	for i in (sent.get("refs", []) as Array).size():
		var r: Dictionary = (sent["refs"] as Array)[i]
		var path := String(r.get("path", ""))
		if path.begins_with(lib) and not path.begins_with(jobs):
			refs.append(r)
			continue
		var copy := "%s.sent_%d.%s" % [base, i + 1, path.get_extension() if not path.get_extension().is_empty() else "png"]
		var why := Files.copy(path, copy) if FileAccess.file_exists(path) else "gone"
		refs.append({"path": copy if why.is_empty() else path, "as": String(r.get("as", ""))})
	var out := sent.duplicate()
	out["refs"] = refs
	Files.write_json(_sent_file(file), out)


## The number [param key]'s next version takes: the first free one, not the count (after a delete the count
## names an existing file), free of a picture `vNNN.png` and of a clip's folder `vNNN/` alike.
static func _free_number(key: String) -> int:
	var num := (entry(key).get("versions", []) as Array).size() + 1
	while FileAccess.file_exists(_root.path_join(key).path_join("v%03d.png" % num)) \
			or DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(_root.path_join(key).path_join("v%03d" % num))):
		num += 1
	return num


## [param rec], whose `file` is on disk, as [param key]'s newest version, chosen.
static func _keep_version(key: String, rec: Dictionary, prompt: String, placement: String) -> void:
	var e := entry(key)
	var vs: Array = e.get("versions", [])
	rec["at"] = int(Time.get_unix_time_from_system())
	vs.append(rec)
	e["versions"] = vs
	e["current"] = vs.size() - 1
	e["prompt"] = prompt
	e["placement"] = placement
	_put_entry(key, e)
	_errors.erase(key)
	# (what is new is shown: a version the note chose before steps aside for it)
	if set_of(key, "file") != null:
		set_value(key, "file", null)
	revision += 1


## Use a picture from disk instead of painting one: [param path] becomes [param image]'s newest version
## as a generated one would, marked `imported` (made under no style, so a style change never calls it
## stale). Spends no quota. "" on success, else why not.
static func import_file(image: Dictionary, path: String) -> String:
	if read_only():
		return "this session is read-only (a render or a probe) - nothing is imported here"
	var key := String(image.get("key", ""))
	if key.is_empty():
		return "no picture to import for"
	var img := Image.new()
	if img.load(path) != OK or img.is_empty():
		return "could not read %s" % path.get_file()
	var err := _add_version(key, img, {"sig": "", "imported": path.get_file()},
		String(image.get("prompt", "")), String(image.get("placement", "inline")))
	if err.is_empty():
		print("ghost: illustration %s imported from %s" % [key, path])
	return err


## Is [param key]'s current picture one imported from disk?
static func is_imported(key: String) -> bool:
	var i := current_index(key)
	return i >= 0 and (versions(key)[i] as Dictionary).has("imported")


# --- clips -------------------------------------------------------------------

## A clip is a version whose frames fill its own folder, `<key>/vNNN/0000.jpg`…, with [constant CLIP_JSON]
## beside them (`fps`, `frames`, `size` as [w, h], and `sound` when the video had sound: [constant CLIP_SOUND],
## mono). Its record keeps `file` (the first frame, so whatever shows a still shows that), `imported` (the
## video's name) and `clip` (what the JSON says).
const CLIP_EXTS := ["webm", "mp4", "mov", "mkv", "ogv", "gif"]
const CLIP_WIDTH := 480
const CLIP_FPS := 12
const CLIP_SECONDS := 20
const CLIP_FRAME := "%04d.jpg"
const CLIP_JSON := "clip.json"
const CLIP_SOUND := "sound.wav"
## A decode that runs this long is stopped: twenty seconds of video decode in a few.
const CLIP_TIMEOUT_S := 120
## A clip painted rather than imported ([method generate] on a picture with `clip`): its placement, one sheet of
## LOOP_CELLS cells (across, down), each a step of one looping movement, cut into frames played at LOOP_FPS; each cell's
## edges trimmed by LOOP_TRIM of it (a seam the painter left); the sheet kept beside the frames as LOOP_SHEET.
const LOOP := "loop"
const LOOP_CELLS := Vector2i(3, 2)
const LOOP_FPS := 8
const LOOP_TRIM := 0.02
const LOOP_SHEET := "sheet.png"

## key -> {pids, dir (absolute), name, prompt, placement, started}, for the clips being decoded now.
static var _decoding := {}


## Use a video from disk as [param image]'s clip: decoded by FFmpeg into frames ([constant CLIP_WIDTH] px wide
## at most, [constant CLIP_FPS] fps, the first [constant CLIP_SECONDS] s) in the background, kept as a new
## version once [method pump] sees it end. "" when started, else why not; a decode that fails says so in
## [method error_of].
static func import_clip(image: Dictionary, path: String) -> String:
	if read_only():
		return "this session is read-only (a render or a probe) - nothing is imported here"
	var key := String(image.get("key", ""))
	if key.is_empty():
		return "no picture to import for"
	if not CLIP_EXTS.has(path.get_extension().to_lower()):
		return "%s is not a video (%s)" % [path.get_file(), ", ".join(PackedStringArray(CLIP_EXTS))]
	if not FileAccess.file_exists(path):
		return "there is no file at %s" % path
	if _decoding.has(key):
		return "a clip is being decoded for this one already"
	if not Deps.has("ffmpeg"):
		Provision.ensure("ffmpeg")
		return Deps.hint("ffmpeg")
	var dir := ProjectSettings.globalize_path(_root.path_join(key).path_join("v%03d" % _free_number(key)))
	DirAccess.make_dir_recursive_absolute(dir)
	var frames := Subprocess.start("ffmpeg", _frame_args(path, dir), "clip frames")
	if frames <= 0:
		Files.remove_tree(dir)
		return "could not start ffmpeg"
	var pids := [frames]
	var sound := Subprocess.start("ffmpeg", _sound_args(path, dir), "clip sound")
	if sound > 0:
		pids.append(sound)
	_errors.erase(key)
	_decoding[key] = {"pids": pids, "dir": dir, "name": path.get_file(),
		"prompt": String(image.get("prompt", "")), "placement": String(image.get("placement", "inline")),
		"started": int(Time.get_unix_time_from_system())}
	print("ghost: decoding %s for illustration %s" % [path, key])
	return ""


## [param key]'s current version as a clip: `{dir (absolute), fps, frames, size: Vector2i, sound}` (`dir` the folder
## its frames are shown from, the mirrored ones where it is flipped; `sound` an absolute path, there only when the video
## had sound); {} when the current version is a still or there is none.
static func clip_of(key: String) -> Dictionary:
	var i := current_index(key)
	if i < 0:
		return {}
	var v: Dictionary = versions(key)[i]
	var c: Variant = v.get("clip")
	if not (c is Dictionary):
		return {}
	var made := ProjectSettings.globalize_path(String(v["file"]).get_base_dir())
	var wh: Array = (c as Dictionary).get("size", [0, 0])
	var out := {"dir": ProjectSettings.globalize_path(_shown(v).get_base_dir()),
		"fps": int((c as Dictionary).get("fps", CLIP_FPS)), "frames": int((c as Dictionary).get("frames", 0)),
		"size": Vector2i(int(wh[0]), int(wh[1])) if wh.size() >= 2 else Vector2i.ZERO}
	if (c as Dictionary).has("sound") and FileAccess.file_exists(made.path_join(String(c["sound"]))):
		out["sound"] = made.path_join(String(c["sound"]))
	return out


## Frame [param i] of [param clip] (a [method clip_of]), absolute; past the last it wraps, as a clip loops.
static func clip_frame(clip: Dictionary, i: int) -> String:
	return String(clip.get("dir", "")).path_join(CLIP_FRAME % posmod(i, maxi(int(clip.get("frames", 1)), 1)))


## The frames: the first video stream, never upscaled, numbered from 0.
static func _frame_args(src: String, dir: String) -> PackedStringArray:
	return PackedStringArray(["-y", "-nostdin", "-loglevel", "error", "-t", str(CLIP_SECONDS), "-i", src,
		"-map", "0:v:0", "-frames:v", str(CLIP_FPS * CLIP_SECONDS),
		"-vf", "fps=%d,scale=w='min(%d,iw)':h=-2" % [CLIP_FPS, CLIP_WIDTH],
		"-q:v", "3", "-start_number", "0", dir.path_join(CLIP_FRAME)])


## The sound, mono. Quiet: a video without sound is the usual case, and the run then ends at once, writing nothing.
static func _sound_args(src: String, dir: String) -> PackedStringArray:
	return PackedStringArray(["-y", "-nostdin", "-loglevel", "quiet", "-t", str(CLIP_SECONDS), "-i", src,
		"-map", "0:a:0", "-vn", "-ac", "1", "-ar", "44100", "-c:a", "pcm_s16le", "-f", "wav", dir.path_join(CLIP_SOUND)])


## Notice which decodes ended: keep each as a version, or record why not and drop its folder.
static func _advance_clips() -> void:
	for key: Variant in _decoding.keys():
		var d: Dictionary = _decoding[key]
		if (d["pids"] as Array).any(func(pid: int) -> bool: return Subprocess.alive(pid)):
			if int(Time.get_unix_time_from_system()) - int(d["started"]) > CLIP_TIMEOUT_S:
				_drop_decode(String(key))
				_errors[key] = "decoding %s timed out after %d s" % [d["name"], CLIP_TIMEOUT_S]
			continue
		_decoding.erase(key)
		if Subprocess.closing():
			continue
		var err := _keep_clip(String(key), d)
		if not err.is_empty():
			_errors[key] = err
			Files.remove_tree(String(d["dir"]))
			push_warning("ghost: clip for illustration %s failed - %s" % [key, err])


## A finished decode into the library as [param key]'s newest version. "" on success, else why not.
static func _keep_clip(key: String, d: Dictionary) -> String:
	var dir := String(d["dir"])
	var name := String(d["name"])
	var n := 0
	while FileAccess.file_exists(dir.path_join(CLIP_FRAME % n)):
		n += 1
	if n == 0:
		return "no frames could be read from %s" % name
	var first := Image.new()
	if first.load(dir.path_join(CLIP_FRAME % 0)) != OK or first.is_empty():
		return "the frames of %s could not be read" % name
	var clip := {"fps": CLIP_FPS, "frames": n, "size": [first.get_width(), first.get_height()]}
	var wav := FileAccess.open(dir.path_join(CLIP_SOUND), FileAccess.READ)
	var length := wav.get_length() if wav != null else 0
	if wav != null:
		wav.close()
	# a WAV with no samples is its header alone
	if length > 1024:
		clip["sound"] = CLIP_SOUND
	elif wav != null:
		Files.remove(dir.path_join(CLIP_SOUND))
	if not Files.write_text(dir.path_join(CLIP_JSON), JSON.stringify(clip, "\t")).is_empty():
		return "could not write %s" % dir.path_join(CLIP_JSON)
	var file := _root.path_join(key).path_join(dir.get_file()).path_join(CLIP_FRAME % 0)
	_keep_version(key, {"sig": "", "imported": name, "clip": clip, "file": file}, String(d["prompt"]),
		String(d["placement"]))
	print("ghost: illustration %s is a clip of %s (%d frames%s)" % [key, name, n,
		", with sound" if clip.has("sound") else ""])
	return ""


## A painted loop's sheet [param img] cut into a clip, kept as [param key]'s newest version: each cell of
## [constant LOOP_CELLS] (its edges trimmed by [constant LOOP_TRIM]) a frame, at [constant LOOP_FPS], the sheet beside them
## ([constant LOOP_SHEET]). Made under the look it was painted in, so a change of look calls it stale. "" or why not.
static func _keep_loop(key: String, img: Image, job: Dictionary) -> String:
	var dir := ProjectSettings.globalize_path(_root.path_join(key).path_join("v%03d" % _free_number(key)))
	DirAccess.make_dir_recursive_absolute(dir)
	var cw := img.get_width() / LOOP_CELLS.x
	var ch := img.get_height() / LOOP_CELLS.y
	var tx := int(float(cw) * LOOP_TRIM)
	var ty := int(float(ch) * LOOP_TRIM)
	var n := 0
	var size := Vector2i.ZERO
	for row in LOOP_CELLS.y:
		for col in LOOP_CELLS.x:
			var cell := img.get_region(Rect2i(col * cw + tx, row * ch + ty, cw - tx * 2, ch - ty * 2))
			if cell.get_width() > CLIP_WIDTH:
				cell.resize(CLIP_WIDTH, maxi(1, roundi(float(cell.get_height()) * float(CLIP_WIDTH) / float(cell.get_width()))),
					Image.INTERPOLATE_LANCZOS)
			if not Files.save_image(cell, dir.path_join(CLIP_FRAME % n), 0.92).is_empty():
				Files.remove_tree(dir)
				return "could not write the loop's frames in %s" % dir
			size = cell.get_size()
			n += 1
	Files.save_image(img, dir.path_join(LOOP_SHEET))
	var clip := {"fps": LOOP_FPS, "frames": n, "size": [size.x, size.y]}
	if not Files.write_text(dir.path_join(CLIP_JSON), JSON.stringify(clip, "\t")).is_empty():
		Files.remove_tree(dir)
		return "could not write %s" % dir.path_join(CLIP_JSON)
	var file := _root.path_join(key).path_join(dir.get_file()).path_join(CLIP_FRAME % 0)
	_keep_version(key, {"sig": String(job.get("sig", "")), "backend": String(job.get("backend", "")), "clip": clip, "file": file,
		"loop": LOOP_SHEET}, String(job.get("description", "")), LOOP)
	return ""


# --- flipped -----------------------------------------------------------------

## A version shown flipped says `flip` in its record, and its mirrored copy is beside what was made: `vNNN.flip.png`
## for a picture, every frame under `vNNN/flip/` for a clip. The copy is there only while its version is flipped, and
## is written on a worker: the record says `flip` once [method pump] sees it whole.
const FLIP_PNG := ".flip.png"
const FLIP_DIR := "flip"
## How well a clip's mirrored frames are kept (JPEG quality).
const FLIP_JPG := 0.95

## A version's `file` -> {key, on, box, task, of}, for the mirrored copies being written now: `on` whether it is still
## wanted, `box` the worker's [done, stop], `of` the version's record as it was asked.
static var _flipping := {}
## The paintings being read and kept on a worker, by key ([method _land]): `{job, file, box, task}`.
static var _landing := {}


## Show [param key]'s current picture mirrored left to right ([param on]), or as it was made: what was painted or
## imported is kept, and nothing is asked of a painter. Each version is flipped by itself. "" when done or begun, else
## why not.
static func set_flipped(key: String, on: bool) -> String:
	if read_only():
		return "this session is read-only (a render or a probe) - nothing is flipped here"
	var i := current_index(key)
	if i < 0:
		return "there is no picture to flip"
	var v: Dictionary = versions(key)[i]
	var file := String(v["file"])
	if _flipping.has(file):
		(_flipping[file] as Dictionary)["on"] = on
	if not on:
		if v.has("flip"):
			v.erase("flip")
			_put_entry(key, entry(key))
			if not _flipping.has(file):
				_drop_mirror(v)
			revision += 1
		return ""
	if _flipping.has(file) or is_flipped(key):
		return ""
	var from := ProjectSettings.globalize_path(file)
	var to := ProjectSettings.globalize_path(_mirror_of(v))
	var pairs: Array = [[from, to]]
	if v.has("clip"):
		DirAccess.make_dir_recursive_absolute(to.get_base_dir())
		pairs = []
		for n in int((v["clip"] as Dictionary).get("frames", 0)):
			pairs.append([from.get_base_dir().path_join(CLIP_FRAME % n), to.get_base_dir().path_join(CLIP_FRAME % n)])
	var box := [false, false]
	_flipping[file] = {"key": key, "on": true, "box": box, "of": v.duplicate(true),
		"task": WorkerThreadPool.add_task(func() -> void: _mirror(pairs, box), false, "a picture flipped")}
	return ""


## Whether [param key]'s current picture is shown mirrored.
static func is_flipped(key: String) -> bool:
	var i := current_index(key)
	if i < 0:
		return false
	var v: Dictionary = versions(key)[i]
	return _shown(v) != String(v["file"])


## Whether [param key]'s current picture is being mirrored now, to be shown so.
static func flipping(key: String) -> bool:
	var i := current_index(key)
	if i < 0:
		return false
	var f: Dictionary = _flipping.get(String((versions(key)[i] as Dictionary)["file"]), {})
	return bool(f.get("on", false))


## The file version [param v] shows: its mirrored copy where it says `flip` and the copy is there, else what was made.
## Whether the copy is there is held ([member _held]): a record says `flip`, or stops saying it, with a write.
static func _shown(v: Dictionary) -> String:
	var file := String(v["file"])
	if not bool(v.get("flip", false)):
		return file
	var held := "shown|" + file
	if not _held.has(held):
		var copy := _mirror_of(v)
		_held[held] = copy if FileAccess.file_exists(copy) else file
	return _held[held]


## Where version [param v]'s mirrored copy of its `file` is kept.
static func _mirror_of(v: Dictionary) -> String:
	var file := String(v.get("file", ""))
	if v.has("clip"):
		return file.get_base_dir().path_join(FLIP_DIR).path_join(file.get_file())
	return file.get_basename() + FLIP_PNG


## Each of [param pairs] (`[from, to]`, absolute) written mirrored left to right: [param box][0] says whether all were,
## and it stops once [param box][1] is set. A pure function of what it is handed, for a worker.
static func _mirror(pairs: Array, box: Array) -> void:
	for p: Variant in pairs:
		if bool(box[1]):
			return
		var img := Image.load_from_file(String(p[0]))
		if img == null or img.is_empty():
			return
		img.flip_x()
		var to := String(p[1])
		if not Files.save_image(img, to, FLIP_JPG).is_empty():
			return
	box[0] = true


## Notice which mirrored copies are written: a version still wanted flipped says `flip` from here, and any other copy
## is dropped.
static func _advance_flips() -> void:
	for file: Variant in _flipping.keys():
		var f: Dictionary = _flipping[file]
		if not WorkerThreadPool.is_task_completed(int(f["task"])):
			continue
		WorkerThreadPool.wait_for_task_completion(int(f["task"]))
		_flipping.erase(file)
		var key := String(f["key"])
		var written := bool((f["box"] as Array)[0])
		var kept := false
		for v: Variant in (entry(key).get("versions", []) as Array):
			if written and bool(f["on"]) and v is Dictionary and String((v as Dictionary).get("file", "")) == String(file):
				(v as Dictionary)["flip"] = true
				_put_entry(key, entry(key))
				kept = true
		if not kept:
			_drop_mirror(f["of"])
			if bool(f["on"]):
				push_warning("ghost: illustration %s could not be flipped" % key)
		revision += 1


## Stop the mirrored copy of the version whose `file` is [param file] being written, and drop what was.
static func _stop_flip(file: String) -> void:
	if not _flipping.has(file):
		return
	var f: Dictionary = _flipping[file]
	(f["box"] as Array)[1] = true
	WorkerThreadPool.wait_for_task_completion(int(f["task"]))
	_flipping.erase(file)
	_drop_mirror(f["of"])


## Version [param v]'s mirrored copy off the disk.
static func _drop_mirror(v: Dictionary) -> void:
	var copy := ProjectSettings.globalize_path(_mirror_of(v))
	if v.has("clip"):
		Files.remove_tree(copy.get_base_dir())
	elif FileAccess.file_exists(copy):
		Files.remove(copy)


## Stop [param key]'s decode and drop what it wrote.
static func _drop_decode(key: String) -> void:
	var d: Dictionary = _decoding[key]
	for pid: Variant in d["pids"]:
		Subprocess.stop(int(pid))
	Files.remove_tree(String(d["dir"]))
	_decoding.erase(key)


## The picture its author painted of [param name] (a `character`, a `place`...) on the references of the episode in folder [param
## dir], where it stands; null for none.
static func reference_of(dir: String, kind: String, name: String) -> Variant:
	var block: Dictionary = References.of_episode(dir)["block"] if References.stands_on(dir) else {}
	var e := References.character_named(block, name) if kind == "character" else References.kind_named(block, kind, name)
	var p := path_for(References.first_key(e)) if not e.is_empty() else ""
	return p if not p.is_empty() and FileAccess.file_exists(p) else null
