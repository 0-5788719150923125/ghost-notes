extends FormatPart
class_name AnimationPart

## AnimationPart - a voiced cartoon (next/animation_study.md): the Reference card's characters as puppets ([StagePuppet]) before
## its place's picture, posed each frame from keys ([CartoonKeys]) and seen through a camera over the set that the keys move.
##
## The keys are made from what the voices say ([CartoonMotion]) on a worker, again whenever more words are heard, the cast or
## set changes or a puppet or the set's picture comes (a close holds its face, [method KeyPuppet.chin_of]; a hand that holds
## something never gestures, [method KeyPuppet.holds_of]; a close is framed on the set's shape): the stage only reads them
## ([method CartoonKeys.up]). They are a pure function of show time, so a seek, a scrub and an export see the same.
##
## THE CAST is the Reference card's characters, left to right as it lists them, each speaking the lines its name is cued with.
## Each is the puppet of its name on the library's `puppets` shelf, made on the Format card ([AnimationRows]): its paper doll
## where one has been cut ([DollPuppet], a body posed whole), else its rigged drawing ([KeyPuppet]); with the Format card's Cast
## at `figures`, its 3D figure where one is kept ([FigurePuppet]).
## THE SET is the first place's wide picture. One not made yet is left out, and said over the frame. With the Format card's Set at
## `props` and a cast of figures, it is the library's props the place's words name, drawn in the figures' look ([FigurePlace]).
##
## THE SHOW WAITS FOR WHAT IT STANDS ON: held while its puppets and set are read and its first keys made (at most [constant
## HOLD_MOST]); a render reads and makes them on its own thread, at once ([method ShowFeed.render_waits]), so the export draws
## what the live show draws.
##
## Test: tests/world/animation_part_check.gd.

## How often what is not ready yet is looked for again (ms): a puppet rigged, a picture painted; and while the show is held
## for what is being read.
const LOOK_EVERY := 1500
const LOOK_SOON := 200
## What the show is held for while it is read ([method ShowFeed.wait_for]), and the longest it is held (ms): a puppet or a
## picture that will not read is left out rather than holding the show.
const WAIT_FOR := "animation"
const HOLD_MOST := 6000
## What the part can be told: how its cast is drawn, and its set.
const FIELDS := {
	"cast": {"label": "Cast", "type": "choice", "options": ["drawn", "figures"], "default": "drawn", "note": true,
		"blurb": "How each character stands in it: `drawn`, its key poses, paper doll or rigged drawing; `figures`, its 3D figure kept in the library where it has one (made on the Reference card), else drawn."},
	"set": {"label": "Set", "type": "choice", "options": ["picture", "props"], "default": "picture", "note": true,
		"blurb": "What its cast stands before: `picture`, the first place's wide picture; `props`, with a cast of figures, the library's props the place's words name, stood behind them and drawn in the figures' look (FigurePlace), else its picture."},
}
## The set's color where it has no picture yet.
const BARE := Color(0.22, 0.2, 0.24)

var feed: ShowFeed:
	get:
		return format.feed
	set(x):
		format.feed = x

var _subs: Object = null
var _placeholder: GhostScene = null
var _root: Node2D = null                 # the set and the cast, placed by the camera
var _back: Sprite2D = null
var _bare: ColorRect = null
var _cast_layer: Node2D = null
var _note: Label = null
var _area := Vector2(1920, 1080)

var _refs := {}                          # the Reference card's block as the document has it
var _cast := PackedStringArray()         # each character's key ([method Speech.key_of]), left to right
var _names := {}                         # key -> its character's name (its puppet's)
var _set_file := ""
var _place_words := ""                   # the first place's title and words: the props its set stands ([FigurePlace])
var _place: FigurePlace = null
var _source := ""                        # the script as written: its act marks ([CartoonMarks])
var _start := {}                         # where a reading started part way begins: `{words, index}`, {} from the top
var _acts_told := {}                     # an error about the script's marks already said
var _set_tex: Texture2D = null
var _puppets := {}                       # key -> StagePuppet
var _told := {}                          # name -> a doll's error already said
var _unmade := PackedStringArray()       # what is not made yet, said over the frame
var _reading := 0                        # ...and how many of what it stands on are being read (puppets, the set's picture)
var _looked_ms := -LOOK_EVERY

var _keys: CartoonKeys = null
var _task := -1
var _box := {}
var _made_for := ""                      # what the keys in hand were made from
var _making := ""                        # ...and what the keys being made are
var _seen := -1                          # how many words were heard when the keys were last asked for, -1 to ask again
var _held_since := -1                    # when the show began to be held for it (ms), -1 while it is not
var _holding := false                    # ...and whether it is held now
var _names_now := PackedStringArray()    # the cast in the order drawn, farther first (a frame's)
var _depths_now := PackedFloat64Array()
## A test's way to see the worker's path, as a playing show takes it, where a render's would be taken.
var away_in_tests := false


func mount(st: SubViewport) -> void:
	_placeholder = GhostScene.new()
	_placeholder.init_with_seed(1, "drift")
	_placeholder.visible = false
	format.add_child(_placeholder)
	_root = Node2D.new()
	_root.name = "Animation"
	format.add_child(_root)
	_bare = ColorRect.new()
	_bare.color = BARE
	_bare.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_bare)
	_back = Sprite2D.new()
	_back.centered = false
	_back.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_root.add_child(_back)
	_cast_layer = Node2D.new()
	_root.add_child(_cast_layer)
	_note = Label.new()
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.add_theme_font_size_override("font_size", 26)
	_note.modulate = Color(1, 1, 1, 0.8)
	format.add_child(_note)
	Types.of("number")                   # (the types read here, before a worker reads them)
	on_stage_resized(Vector2(st.size))


func begin_session() -> void:
	_made_for = ""
	_seen = -1
	_keys = null
	_held_since = -1


func release() -> void:
	_subs = null
	Workers.release(_task)
	_task = -1
	for k: Variant in _puppets:
		(_puppets[k] as StagePuppet).free_node()
	_puppets = {}
	_drop_place()


func settings_changed() -> void:
	for k: Variant in _puppets:
		(_puppets[k] as StagePuppet).free_node()
	_puppets = {}
	_drop_place()
	_seen = -1
	_looked_ms = -LOOK_EVERY


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		Workers.release(_task)
		_task = -1


func owns_bookend() -> bool:
	return true


func owns_cast() -> bool:
	return true


func take_over(_outgoing: GhostScene) -> GhostScene:
	return _placeholder


func bind_captions(subs: Variant) -> bool:
	_subs = subs
	_made_for = ""
	_seen = -1
	return false


func on_stage_resized(sz: Vector2) -> void:
	_area = sz
	if _note != null:
		_note.position = Vector2(sz.x * 0.1, sz.y * 0.82)
		_note.size = Vector2(sz.x * 0.8, sz.y * 0.12)


func took_document(doc: Dictionary, changed: PackedStringArray) -> void:
	if changed.has("source") or changed.has("start_words"):
		_source = String(doc.get("source", ""))
		var first: Variant = doc.get("start_words", PackedStringArray())
		var said := PackedStringArray(first) if first is PackedStringArray or first is Array else PackedStringArray()
		_start = {"words": HeadMarks.words_of(" ".join(said)), "index": int(doc.get("start_index", -1))} \
			if not said.is_empty() else {}
		_seen = -1
	if not (changed.has(References.KEY) or changed.has("pictures") or _refs.is_empty()):
		return
	_refs = doc.get(References.KEY, {}) if doc.get(References.KEY) is Dictionary else {}
	_cast = PackedStringArray()
	_names = {}
	_set_file = ""
	_place_words = ""
	for e: Dictionary in References.entries(_refs):
		var kind := String(e["kind"])
		var title := String(e.get("title", "")).strip_edges()
		if kind == "character" and not title.is_empty() and not _names.has(Speech.key_of(title)):
			_cast.append(Speech.key_of(title))
			_names[Speech.key_of(title)] = title
		elif kind == "place" and _set_file.is_empty():
			_set_file = Illustrations.path_for(References.key_of(String(e["id"]), "wide"))
			_place_words = "%s %s" % [title, String(e.get("text", ""))]
	_drop_place()
	_seen = -1
	_looked_ms = -LOOK_EVERY
	FileWatch.unwatch("", self)
	for k: String in _cast:
		FileWatch.watch(PoseBank.folder_of(String(_names[k])).path_join(PoseBank.FILE), self, _poses_cut)


# A character's key poses cut, first or again, while it plays: its puppet dropped, so the next look takes them.
func _poses_cut(path: String) -> void:
	for k: String in _cast:
		var who := String(_names[k])
		if ProjectSettings.globalize_path(PoseBank.folder_of(who).path_join(PoseBank.FILE)) != path:
			continue
		if _puppets.has(k):
			(_puppets[k] as StagePuppet).free_node()
			_puppets.erase(k)
		_told.erase("poses:" + who)
		_seen = -1
		_looked_ms = -LOOK_EVERY


func advance(_features: Variant, _delta: float, bookend: float) -> void:
	# (the scene the Director would fade is a stand-in nobody sees)
	picture_light = bookend
	_root.modulate = Color(bookend, bookend, bookend)
	var t := heard_now(_subs, maxf(feed.show_time(), 0.0))
	var every := LOOK_SOON if _held_since >= 0 else LOOK_EVERY
	if Time.get_ticks_msec() - _looked_ms >= every and (_set_tex == null or _puppets.size() < _cast.size()):
		_look()
	_take_keys()
	_make_keys()
	_hold()
	if _keys != null:
		_pose(_keys.up(t))


# What is not ready said over the frame, or nothing when everything is or what is missing is only being read.
func _say_missing() -> void:
	if _cast.is_empty():
		_note.text = "Add the characters on the Reference card: each one there stands in this cartoon."
	elif not _unmade.is_empty():
		_note.text = "Not made yet: %s - Generate makes them." % ", ".join(_unmade)
	else:
		_note.text = ""
	_note.visible = not _note.text.is_empty()


# The show held while what it stands on is read: a puppet, the set's picture, the first keys; never past HOLD_MOST.
func _hold() -> void:
	var reading := _reading > 0 or (_keys == null and _task >= 0)
	if reading and _held_since < 0:
		_held_since = Time.get_ticks_msec()
	elif not reading:
		_held_since = -1
	var on := reading and Time.get_ticks_msec() - _held_since < HOLD_MOST
	if on != _holding and feed != null:
		_holding = on
		feed.wait_for(WAIT_FOR, on)


# Whether what it draws is read and made here, at once: a render's (or a test's), unless a test asks for the worker's path.
func _waits() -> bool:
	return ShowFeed.render_waits() and not away_in_tests


# The puppets and the set looked for again: each read on a worker the first time it is asked for ([method PoseBank.held],
# [method Doll.held], [method PuppetRig.held]); key poses where they are cut, else a paper doll, else the rigged drawing - one
# that will not read said once, and the next taken instead.
func _look() -> void:
	_looked_ms = Time.get_ticks_msec()
	_unmade = PackedStringArray()
	_reading = 0
	if _waits():
		var cast: Array = [{"kind": "backdrop", "picture": _set_file}]
		for k: String in _cast:
			cast.append({"kind": "puppet", "rig": String(_names[k])})
		PuppetRig.warm({"sequence": [{"cast": cast}]})
	for k: String in _cast:
		if _puppets.has(k):
			continue
		var who := String(_names[k])
		if String(setting("cast")) == "figures" and not FigureLibrary.spec_of(who).is_empty():
			var f := FigurePuppet.made(who, _waits())
			if f != null:
				_add(k, f)
				continue
			if FigurePuppet.reading(who):
				_reading += 1
				continue
		if PoseBank.exists(who) and not _told.has("poses:" + who):
			var b := PoseBank.read_now(who) if _waits() else PoseBank.held(who)
			if b != null and b.ok():
				_add(k, CelPuppet.new(b))
				continue
			if b == null:
				_reading += 1
				continue
			_told["poses:" + who] = true
			push_warning("ghost: animation: %s's key poses will not read (%s): its paper doll stands in" % [who, b.error])
		if Doll.exists(who) and not _told.has(who):
			var d := Doll.read_now(who) if _waits() else Doll.held(who)
			if d != null and d.ok():
				_add(k, DollPuppet.new(d))
				continue
			if d == null:
				_reading += 1
				continue
			_told[who] = true
			push_warning("ghost: animation: %s's paper doll will not read (%s): its rigged drawing stands in" % [who, d.error])
		var r := PuppetRig.held(who)
		if r != null and r.ok():
			_add(k, KeyPuppet.new(r))
		elif r == null and PuppetRig.reading(who):
			_reading += 1
		else:
			_unmade.append("%s's puppet" % _names[k])
	if _set_tex == null and _place == null and String(setting("cast")) == "figures" and String(setting("set")) == "props":
		_stand_place()
	if _set_tex == null and not _set_file.is_empty():
		_set_tex = PuppetRig.backdrop(_set_file)
		if _set_tex != null:
			_back.texture = _set_tex
			_seen = -1
	if _set_tex == null and (_set_file.is_empty() or not FileAccess.file_exists(_set_file)):
		_unmade.append("the place's picture")
	elif _set_tex == null:
		_reading += 1
	_say_missing()


# The set made of the props the place's words name, in the cast's look ([FigurePlace]): its picture once built, the place's
# picture where its words name none.
func _stand_place() -> void:
	var names := FigurePlace.matched(_place_words, ThingLibrary.names())
	if names.is_empty():
		if not _told.has("place"):
			_told["place"] = true
			push_warning("ghost: animation: the place's words name no prop in the library: its picture stands in")
		return
	var look := FigureLook.FIRST
	for k: String in _cast:
		var spec := FigureLibrary.spec_of(String(_names[k]))
		if not spec.is_empty():
			look = String(spec.get("look", FigureLook.FIRST))
			break
	var seed := feed.session_seed() if feed != null else 0
	_place = FigurePlace.made(names, look, _set_file, seed, _area.x / _area.y, _waits())
	if _place == null:
		_reading += 1
		return
	_set_tex = _place.texture(format)
	_back.texture = _set_tex
	_seen = -1


# The set made of props let go, and its picture with it.
func _drop_place() -> void:
	if _place != null:
		_place.free_node()
		_place = null
	_set_tex = null
	if _back != null:
		_back.texture = null


# Puppet [param puppet] standing for cast key [param k].
func _add(k: String, puppet: StagePuppet) -> void:
	_puppets[k] = puppet
	_cast_layer.add_child(puppet.build())
	_seen = -1


# What a worker made, taken.
func _take_keys() -> void:
	if _task < 0 or not WorkerThreadPool.is_task_completed(_task):
		return
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	if _box.get("keys") is CartoonKeys:
		_keys = _box["keys"]
		_made_for = _making
		for e: String in _keys.errors:
			push_warning("ghost: animation: " + e)
	_box = {}


# The keys made again where what they are made from changed: more words heard, the cast, the set or a puppet come.
func _make_keys() -> void:
	var n := heard_words(_subs).size()
	if _task >= 0 or _cast.is_empty() or n == _seen:
		return
	_seen = n
	_start_keys()


# The keys made on a worker (a render's, here and now) from the words and phones heard.
func _start_keys() -> void:
	if _subs == null or not is_instance_valid(_subs):
		return
	var words: Variant = _subs.get(&"words")
	var phones: Variant = _subs.get(&"phones")
	if not (words is Array and phones is Array):
		return
	var puppets := _puppets.duplicate()
	var whose := PackedStringArray()
	for k: String in _puppets:
		whose.append("%s:%s" % [k, (_puppets[k] as StagePuppet).whose()])
	var size := _set_tex.get_size() if _set_tex != null else _area
	var shape := snappedf((_area.x / _area.y) / (size.x / size.y), 0.001)
	var want := "%d|%d|%s|%s|%s|%s|%d" % [(words as Array).size(), (phones as Array).size(), ",".join(_cast), _set_file,
		",".join(whose), shape, hash(_source)]
	if want == _made_for:
		return
	_making = want
	var box := {}
	_box = box
	var cast := _cast.duplicate()
	var w: Array = (words as Array).duplicate(true)
	var p: Array = (phones as Array).duplicate(true)
	var set_file := _set_file
	var seed := feed.session_seed() if feed != null else 0
	var acted := _acted(w, seed)
	var shots := _shots(w)
	if _waits():
		_keys = CartoonKeys.from(CartoonKeys.merged(CartoonMotion.made(cast, w, p, set_file, seed, bodies_of(puppets), shape,
			shots), acted))
		_made_for = want
		_box = {}
		return
	_task = WorkerThreadPool.add_task(func() -> void:
		var bodies := AnimationPart.bodies_of(puppets)
		box["keys"] = CartoonKeys.from(CartoonKeys.merged(CartoonMotion.made(cast, w, p, set_file, seed, bodies, shape, shots),
			acted)), false, "animation keys")


# The script's act marks on words [param words] as channels laid over the keys ([CartoonMarks]), each error said once.
func _acted(words: Array, seed: int) -> Dictionary:
	if not CartoonMarks.has_marks(_source):
		return {}
	var got := CartoonMarks.timed(_source, words, _cast, _start)
	_tell(got["errors"])
	return CartoonMarks.channels(got["acts"], seed)


# The script's shot marks on words [param words], laid over the camera's coverage ([method Coverage.marked]), each error said
# once.
func _shots(words: Array) -> Array:
	if not CartoonMarks.has_marks(_source, "shot"):
		return []
	var got := CartoonMarks.shots(_source, words, _cast, _start)
	_tell(got["errors"])
	return got["shots"]


# Each of [param errors] about the script's marks said, once.
func _tell(errors: PackedStringArray) -> void:
	for e: String in errors:
		if not _acts_told.has(e):
			_acts_told[e] = true
			push_warning("ghost: animation: " + e)


## Each of [param puppets] (by cast key) as the keys are made from it ([method StagePuppet.body]): a worker's, as a rigged
## drawing's reads every point of its meshes.
static func bodies_of(puppets: Dictionary) -> Dictionary:
	var out := {}
	for k: Variant in puppets:
		out[k] = (puppets[k] as StagePuppet).body(CartoonMotion.poses_used())
	return out


# What is up at a moment ([method CartoonKeys.up]) put on the stage: the camera over the set, each puppet where it stands.
func _pose(up: CartoonKeys.Up) -> void:
	var size := _set_tex.get_size() if _set_tex != null else _area
	# the frame never shows past the set: no wider than it, and kept on it
	var zoom := minf(maxf(0.05, up.zoom), minf(1.0, (size.x / size.y) / (_area.x / _area.y)))
	var k := _area.y / (zoom * size.y)
	var half := _area * 0.5 / k
	var cx := clampf(up.x * size.x, half.x, size.x - half.x)
	var cy := clampf(up.y * size.y, half.y, size.y - half.y)
	_root.scale = Vector2(k, k)
	_root.position = _area * 0.5 - Vector2(cx, cy) * k
	_bare.size = size
	_bare.visible = _set_tex == null
	_names_now.clear()
	_depths_now.clear()
	for n: String in _puppets:
		var p: CartoonKeys.Pose = up.cast.get(n)
		if p == null:
			continue
		(_puppets[n] as StagePuppet).pose(p, Vector2(p.x * size.x, p.ground * size.y), p.height * size.y)
		# the farther drawn first, a tie by name
		var i := _names_now.size()
		while i > 0 and (_depths_now[i - 1] < p.depth or (_depths_now[i - 1] == p.depth and _names_now[i - 1] > n)):
			i -= 1
		_names_now.insert(i, n)
		_depths_now.insert(i, p.depth)
	for i in _names_now.size():
		var node := (_puppets[_names_now[i]] as StagePuppet).node
		if node.get_index() != i:
			_cast_layer.move_child(node, i)
