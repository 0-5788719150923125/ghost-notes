extends VBoxContainer
class_name CameraList

## CameraList - THE CAMERAS ([Cameras]), the panel the Camera card holds below its rows (`data/cards/camera.json`'s `panel`): a
## list, as the Props card lists props, of the cameras the format in use sees through - its sorts alone ([method Cameras.of]),
## and of them only those used ([method Cameras.seen]: kept, or registered by the show) - each an entry with its own settings, a
## Sway among them where it is held by a hand, in priority order (the higher in the list wins a moment both want; ↑ lifts one).
## Unset, the format has every sort of its own; an entry's × takes that sort off the list, save one the format always sees
## through (grayed, saying why). Kept in the card's block as `cameras` ([constant KEY]), every format's entries together: a list
## edited here leaves another format's as they are. The list is the Director's ([member ShowFeed.cameras]).
##
## A format whose cameras take turns ([method Cameras.turns_at]) lists THE TURNS, in the order they come ([Cuts]): each entry
## begins with its time and says how it comes in, a cut or a transition and how long that takes, and opens on both. "+ Add" offers
## each such sort again - as many turns as there are entries.
##
## AN EPISODE IS LISTED AS IT IS FILMED ([member ShowFeed.shots_seen]): every shot written with it, among the cameras of the note
## that see its ground, or alone where it is filmed by those alone (its cameras are then no turn of it, and none is listed). A
## hand's change to a shot is the open episode's own ([constant Cuts.TUNED] in [EpisodeOwn]), laid over it as written and
## played at once: nothing is built again.

## What a show registers changed what it lists: its card shows itself again.
signal changed

## Its key of the card's block.
const KEY := "cameras"

const HEAD := "Cameras"
const HEAD_TIP := "The cameras this format sees through, the highest in the list winning a moment two of them want. Unset, it has every one of its own."
const TURNS_TIP := "The cameras this format sees through, taking turns over the show, each from its time. Unset, it has every one of its own."
const FILMED := "This episode's shots"
const FILMED_TIP := "Written with this episode, which is seen through these alone. A change here is this episode's own; the note's cameras are not used in it."
## A shot's settings, each at what was written until a hand sets it.
const STARTS := {"label": "Starts (s)", "type": "seconds", "step": 0.1, "default": 0.0,
	"blurb": "When it begins, between the shot before it and the one after."}
const COMES := {"label": "Comes in", "type": "choice", "options": ["cut", "dissolve", "black", "fly"], "labels": Cuts.COMES,
	"default": "cut", "blurb": "How the picture goes from the shot before to this one: at once, the one dissolving into the other, through black, or the camera itself flying there."}
const OVER := {"label": "Over (s)", "type": "seconds", "min": 0.1, "max": 20.0, "step": 0.1, "default": 1.5,
	"blurb": "How long that takes, from the moment it starts: longer is gentler."}
const BOKEH := {"label": "Bokeh", "type": "fraction", "default": 1.0,
	"blurb": "How much of the Look's bokeh this shot has: 0, all of it is sharp however far off."}
const LENS := {"label": "Lens (°)", "type": "degrees", "min": 8.0, "max": 100.0, "step": 1.0, "default": 62.0,
	"blurb": "How much it takes in, across the frame's short side: small is close and flat, large is wide."}

## The note's workspace, told what a hand does to an episode's shots; null for a card with none.
var workspace: Object = null:
	set(v):
		workspace = v
		if v == null:
			return
		if v.get("document_parts") is Dictionary:
			(v.get("document_parts") as Dictionary)[Cuts.KEY] = func() -> Dictionary: return {Cuts.KEY: _block()}
		if v.has_signal(&"own_put_back"):
			v.connect(&"own_put_back", _own_put_back)

var _turns := {}                 # a turn's key on the list -> its [Cuts.Shot] as it stands
var _head: Label
var _list: VBoxContainer
var _rows: EntryList
var _add: MenuButton
var _open := {}


func _init() -> void:
	add_theme_constant_override("separation", 4)
	_head = Label.new()
	_head.text = HEAD
	_head.tooltip_text = HEAD_TIP
	_head.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_head)
	# ...+ Add under its heading, over the list: the list grows down
	_add = MenuButton.new()
	_add.text = "+ Add"
	_add.flat = false
	_add.tooltip_text = "Add a camera to the list."
	_add.get_popup().id_pressed.connect(_added)
	add_child(_add)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 4)
	add_child(_list)
	_rows = EntryList.new(_list)
	Director.cameras_seen_changed.connect(_seen)
	Director.shots_seen_changed.connect(_seen)
	refresh()


func _seen() -> void:
	changed.emit()


## Whether the format in use has sorts of camera to list.
func shows() -> bool:
	return not Cameras.of(Director.resolved_format()).is_empty()


## The block's `cameras`: every format's entries, null for none.
func capture() -> Variant:
	return Director.cameras.duplicate(true) if not Director.cameras.is_empty() else null


## ...and back: [param v] the list (none where it is no list).
func apply(v: Variant) -> void:
	Director.set_cameras(v as Array if v is Array else [])
	refresh()


## The format in use's list as it stands: the note's, or every sort of the format dimmed where it has none - of the sorts the show
## up sees through.
func _cameras() -> Array:
	return Cameras.seen(Cameras.sanitize(Director.cameras, true, Director.resolved_format()), Director.cameras_seen)


## The sorts of format [param fmt] the show up sees through.
func _sorts(fmt: String) -> Array:
	return Cameras.seen(Cameras.of(fmt), Director.cameras_seen)


## The list drawn again.
func refresh() -> void:
	var fmt := Director.resolved_format()
	var sorts := _sorts(fmt)
	var any := not sorts.is_empty()
	_head.visible = any
	var turning := sorts.any(func(k: String) -> bool: return Cameras.takes_turns(k))
	var alone := turning and bool(Director.shots_seen.get("only", false))
	_head.text = FILMED if alone else HEAD
	_head.tooltip_text = FILMED_TIP if alone else TURNS_TIP if turning else HEAD_TIP
	_list.visible = any
	_add.visible = not alone and sorts.any(func(k: String) -> bool: return Cameras.kept(k).is_empty())
	var rows: Array[EntryList.Row] = []
	if not any:
		_rows.show_rows(rows)
		return
	var list := _cameras()
	if turning:
		rows = _turn_rows(list)
	for i in list.size() if not turning else 0:
		var of: Dictionary = list[i]
		var name := String(of["sort"])
		rows.append(EntryList.Row.new(name, [i, of.duplicate(true), list.size(), Cameras.kept(name), _rises(list, i)],
			_entry.bind(list, i)))
	_rows.show_rows(rows)
	var pop := _add.get_popup()
	pop.clear()
	var keys := Cameras.REGISTRY.keys()
	for k in keys.size():
		if sorts.has(String(keys[k])) and (Cameras.rank(list, String(keys[k])) < 0 or Cameras.takes_turns(String(keys[k]))):
			pop.add_item(Registry.label(Cameras.REGISTRY, String(keys[k])), k)
			pop.set_item_tooltip(pop.item_count - 1, Registry.blurb(Cameras.REGISTRY, String(keys[k])))
	_add.disabled = pop.item_count == 0


## Whether camera [param i] of [param list] may be put before the one above it: neither takes turns nor is the format's to keep.
static func _rises(list: Array, i: int) -> bool:
	var sort := String(list[i]["sort"])
	return i > 0 and not Cameras.takes_turns(sort) and Cameras.kept(sort).is_empty() \
		and Cameras.kept(String(list[i - 1]["sort"])).is_empty()


func _entry(list: Array, i: int) -> EntryCard:
	var e: Dictionary = list[i]
	var sort := String(e["sort"])
	var en := Entry.new(sort, Registry.label(Cameras.REGISTRY, sort), "", Registry.blurb(Cameras.REGISTRY, sort))
	var at := i
	en.remove = func() -> void: _set_list(_without(at))
	en.remove_tip = "Take this camera off the list."
	en.remove_off = Cameras.kept(sort)
	if en.remove_off.is_empty() and list.size() <= 1:
		en.remove_off = "A show keeps one camera at least."
	var form := SchemaForm.new()
	var rows := {}
	var values := {}
	var fields: Dictionary = Registry.field(Cameras.REGISTRY, sort, "fields", {})
	for k: Variant in fields:
		rows[k] = (fields[k] as Dictionary).duplicate()
		if e.has(k):
			values[k] = e[k]
	form.show_fields(rows, values)
	form.edited.connect(func(key: String, value: Variant) -> void:
		var l := _cameras()
		var d: Dictionary = l[at]
		if value == null:
			d.erase(key)
		else:
			d[key] = value
		_set_list(l))
	if not rows.is_empty():
		en.opens.append(form)
	if _rises(list, i):
		var up := Button.new()
		up.text = "↑ Before the one above"
		up.tooltip_text = "Give this camera the moments it and the one above both want."
		up.pressed.connect(func() -> void:
			var l := _cameras()
			var d: Variant = l[at]
			l.remove_at(at)
			l.insert(at - 1, d)
			_set_list(l))
		en.opens.append(up)
	return EntryCard.of(en, _open)


# --- turns ----------------------------------------------------------------------------------------

## What a hand keeps of the open episode's shots, for the show that plays it ([constant Cuts.KEY]).
func _block() -> Dictionary:
	return {"folder": _folder(), "rows": tuning()}


func _folder() -> String:
	return String(Director.shots_seen.get("folder", ""))


## A hand's own of the open episode's shots ([constant Cuts.TUNED]).
func tuning() -> Dictionary:
	return DataPath.record(DataPath.record(EpisodeOwn.held(_folder()).get("rows")).get(Cuts.TUNED)).duplicate(true)


## [param k] of shot [param key] of the open episode set to [param v], null for as it was written.
func tune(key: String, k: String, v: Variant) -> void:
	var dir := _folder()
	if dir.is_empty():
		return
	var all := tuning()
	var mine := DataPath.record(all.get(key))
	if v == null:
		mine.erase(k)
	else:
		mine[k] = v
	all[key] = mine
	if mine.is_empty():
		all.erase(key)
	var own := EpisodeOwn.read(dir)
	var rows := DataPath.record(own.get("rows"))
	rows[Cuts.TUNED] = all
	if all.is_empty():
		rows.erase(Cuts.TUNED)
	own["rows"] = rows
	var err := EpisodeOwn.write(dir, own)
	if not err.is_empty():
		push_warning("ghost: CameraList - %s" % err)
	_publish()
	refresh()


func _publish() -> void:
	if workspace != null and is_instance_valid(workspace) and workspace.has_method(&"publish_live_block"):
		workspace.call(&"publish_live_block", Cuts.KEY, _block())


func _own_put_back() -> void:
	_publish()
	refresh.call_deferred()


## The rows of the turns taken: the note's [param cameras] that see the ground, and the open episode's shots.
func _turn_rows(cameras: Array) -> Array[EntryList.Row]:
	var filmed := Director.shots_seen
	var used := cameras
	if not filmed.is_empty():
		used = [] if bool(filmed["only"]) else Cameras.over(cameras, bool(filmed["ribbon"]))
	var length := Director.own_length()
	var seed := int(filmed.get("seed", 0))
	var ways: Array = filmed.get("ways", [])
	var written := {}
	for s in Cuts.of(used + ways, maxf(length, 1.0), seed):
		written[s.index] = s
	# (with none open there is no number to draw a turn's moment by: each stands where it says)
	var all: Array = used + Thirds.over(Cuts.over(ways, tuning()), tuning())
	if filmed.is_empty():
		all = all.map(func(e: Dictionary) -> Dictionary: return e.merged({"drawn": 0.0}, true))
	var turns := Cuts.of(all, maxf(length, 1.0), seed)
	var out: Array[EntryList.Row] = []
	var before := 0.0
	_turns = {}
	for s in turns:
		var turn := Turn.new()
		turn.shot = s
		turn.written = written[s.index]
		turn.entry = all[s.index]
		turn.length = length
		if s.index >= used.size():
			turn.as_written = ways[s.index - used.size()]
		turn.after = before
		turn.at = s.index if s.index >= used.size() else _index_of(cameras, used[s.index])
		turn.way = s.index >= used.size()
		# (one a way hands over to is brought in as the way says)
		turn.brought_by = -1 if s.before < 0 or s.before >= used.size() else _index_of(cameras, used[s.before])
		turn.given = 0.0 if not filmed.is_empty() or turn.way else Cameras.value(used[s.index], "drawn")
		before = s.begins
		var key := ("shot:%s" % s.key) if turn.way else "%d:%s" % [turn.at, turn.entry["sort"]]
		_turns[key] = turn
		out.append(EntryList.Row.new(key, turn.sign() + [cameras.size()], _turn_entry.bind(key, cameras.size()),
			_turn_again.bind(key)))
	return out


static func _index_of(list: Array, e: Dictionary) -> int:
	for i in list.size():
		if is_same(list[i], e):
			return i
	return -1


func _turn_entry(key: String, among: int) -> EntryCard:
	var turn: Turn = _turns[key]
	var sort := String(turn.entry["sort"])
	var en := Entry.new(key, turn.shot.key.capitalize() if turn.way else Registry.label(Cameras.REGISTRY, sort), turn.line(),
		"" if turn.way else Registry.blurb(Cameras.REGISTRY, sort))
	en.when = turn.time()
	if not turn.way:
		en.remove = func() -> void: _set_list(_without((_turns[key] as Turn).at))
		en.remove_tip = "Take this camera off the list."
		en.remove_off = Cameras.kept(sort)
		if en.remove_off.is_empty() and among <= 1:
			en.remove_off = "A show keeps one camera at least."
	en.opens.append(SchemaForm.bound(turn.rows(), _turn_value.bind(key), _set_turn.bind(key)))
	return EntryCard.of(en, _open)


func _turn_value(k: String, key: String) -> Variant:
	return (_turns[key] as Turn).value(k) if _turns.has(key) else null


## Turn [param key]'s entry [param card] brought up to how it stands.
func _turn_again(card: EntryCard, key: String) -> void:
	var turn: Turn = _turns[key]
	card.set_when(turn.time())
	card.line_label.text = turn.line()
	card.line_label.visible = not turn.line().is_empty()
	var form := card.options.get_child(0) as SchemaForm
	form.rows = turn.rows()
	form.refresh()


## Setting [param k] of turn [param key] moved to [param v], its unset value for as it was written.
func _set_turn(k: String, v: Variant, key: String) -> void:
	var turn: Turn = _turns.get(key)
	if turn == null:
		return
	var row: Dictionary = turn.rows().get(k, {})
	var said: Variant = null if DataPath.same(v, row.get("default")) else v
	if turn.way:
		tune(turn.shot.key, "from" if k == "starts" else k, float(said) / turn.length if k == "starts" and said != null else said)
		return
	var l := _cameras()
	if k == "comes" or k == "over":
		Cuts.brought(l[turn.brought_by], turn.shot, v if k == "comes" else null, v if k == "over" else null)
	elif said == null:
		(l[turn.at] as Dictionary).erase(k)
	else:
		(l[turn.at] as Dictionary)[k] = v
	_set_list(l)


## One turn as its entry shows it.
class Turn:
	extends RefCounted
	var shot: Cuts.Shot
	var written: Cuts.Shot
	var entry := {}
	## Whether it is a shot written with the episode, else a camera of the note.
	var way := false
	## Where it lies in its list, and the camera that hands over to it (-1 for none of the note's).
	var at := -1
	var brought_by := -1
	var length := 0.0
	## When the turn before it begins (s).
	var after := 0.0
	## How far either way of its time an episode draws it, a share of the show.
	var given := 0.0

	func sign() -> Array:
		return [time(), line(), entry.duplicate(true), after, shot.ends, shot.comes, shot.over, at, brought_by, length]

	## When it begins: a moment of the show where its length is known, else a share of it.
	func time() -> String:
		return Clock.fine(shot.begins) if length > 0.0 else "%d%%" % roundi(shot.begins * 100.0)

	## How it comes in, and how far either way of its time it is drawn.
	func line() -> String:
		var give := (Clock.text(given * length) if length > 0.0 else "%d%%" % roundi(given * 100.0)) if given > 0.0 else ""
		return "  ".join(PackedStringArray([shot.line(), "± " + give if not give.is_empty() else ""]).slice(0, 2)).strip_edges()

	## Its settings, each at what was written.
	func rows() -> Dictionary:
		var out := {}
		if way and length > 0.0 and not shot.first:
			out["starts"] = CameraList.STARTS.merged({"default": snappedf(written.begins, 0.1),
				"min": snappedf(after + Cuts.LEAST, 0.1), "max": snappedf(maxf(shot.ends - Cuts.LEAST, after + Cuts.LEAST), 0.1)},
					true)
		var fields: Dictionary = {} if way else Registry.field(Cameras.REGISTRY, String(entry["sort"]), "fields", {})
		for k: String in ["from", "drawn"]:
			if fields.has(k):
				out[k] = (fields[k] as Dictionary).duplicate()
		if not shot.first and (way or brought_by >= 0):
			out["comes"] = CameraList.COMES.merged({"default": written.comes if way else shot.comes}, true)
			if shot.comes != Cuts.CUT:
				var least := maxf(snappedf(shot.ends - shot.begins, 0.1), 1.0) if length > 0.0 else 20.0
				var was := written.over if way else shot.over
				out["over"] = CameraList.OVER.merged({"default": was if was > 0.0 else Cuts.OVER,
					"max": minf(maxf(least, shot.over), 20.0)}, true)
		for k: String in fields:
			if not k in ["from", "drawn", "transition", "glide"]:
				out[k] = (fields[k] as Dictionary).duplicate()
		if way:
			out["lens"] = CameraList.LENS.merged({"default": float(as_written["lens"])}, true)
			out.merge(Thirds.KEYS)
			if CameraProfile.far_soft():
				out["bokeh"] = CameraList.BOKEH.merged({"default": float(as_written["bokeh"])}, true)
		return out

	## Its entry as written with the episode.
	var as_written := {}

	## How [param k] stands, null where it is as written.
	func value(k: String) -> Variant:
		if not way:
			return entry.get(k) if not k in ["comes", "over"] else null
		match k:
			"starts":
				return snappedf(shot.begins, 0.1) if not is_equal_approx(shot.begins, written.begins) else null
			"comes":
				return shot.comes if shot.comes != written.comes else null
			"over":
				return shot.over if not is_equal_approx(shot.over, written.over if written.over > 0.0 else Cuts.OVER) else null
			"lens", "bokeh":
				return entry[k] if not is_equal_approx(float(entry[k]), float(as_written[k])) else null
			"aside", "raised":
				return entry.get(k) if float(entry.get(k, 0.0)) != 0.0 else null
		return entry.get(k)


func _without(i: int) -> Array:
	var l := _cameras()
	l.remove_at(i)
	return l


func _added(id: int) -> void:
	var l := _cameras()
	l.append({"sort": String(Cameras.REGISTRY.keys()[id])})
	_set_list(l)


## The format in use's list [param l], every other format's entries kept as they are, and so are its sorts the show up does not
## use (a game's dice, never listed on a reading's note, stay as they stood).
func _set_list(l: Array) -> void:
	var fmt := Director.resolved_format()
	var others := Director.cameras.filter(func(e: Dictionary) -> bool:
		return String(Registry.field(Cameras.REGISTRY, String(e.get("sort", "")), "format", "")) != fmt)
	var unseen := Cameras.sanitize(Director.cameras, true, fmt).filter(func(e: Dictionary) -> bool:
		return Cameras.seen([e], Director.cameras_seen).is_empty())
	Director.set_cameras(others + l + unseen)
	refresh()
