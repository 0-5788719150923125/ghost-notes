extends FormatPart
class_name AttentionPart

## AttentionPart - the world's eye turned to what the show attends to (next/formats_as_data.md), a part any format with a world
## and a set names: the format hands it its looks ([method look_at]: each `{t0, t1, spot: {aim, eye, fov}, kind, hold, linger,
## sticky, leaves, seen}` - when it turns to what, worked out from its acts) and the whole view it rests on, and each frame the
## world's eye ([member Format.world_camera]) is put where the look holding it at the format's words' clock says ([method at]),
## its aim wandering as a hand's does by the Camera card's `camera` (its Sway, [method Cameras.sway_at]), moved by the one follow
## every flown camera has ([CameraFollow]: the Camera card's over the format's own). A format snaps it where its show jumps
## ([method snap]).
##
## WITH `follows: eased` THERE IS NO SPRING: the whole view is the shot it rests on and each look an [EyeShot.Want] laid over it
## ([method EyeShot.laid]), in over its `ease` from its start and out over it once its linger is done - a look may give its own
## `ease` and `weight`, and its spot a `frame` ((want, moment) -> [EyeShot]) that moves. The shot at a moment is the same
## however it is come to: a seek, a render and the live show agree.
##
## WHAT IS TURNED TO IS SEEN ([method settle]): a look the next cuts sooner than `glance_least` is not taken (the eye would only
## swerve toward it), nor one between two looks at one thing sooner than `look_least` - unless it outlasts what begins over it, is
## `sticky`, or its kind is one turned to to read (`read`); every look is held at least `look_least` from its start and on to its
## own `hold`, never past what begins next; a `sticky` look until the next; the eye never leaves a thing for less than
## `away_least` (it stays on what it was on rather than ease to the whole view and straight back), and two looks at one thing
## within `same_bridge` are one; a look that `leaves` nothing behind goes on only to what begins within `leave_bridge`. After a
## look ends it lingers its own `linger` (`home_after` where it says none), then the eye rests on the whole view.
##
## Test: tests/world/dispatch_check.gd (the Dispatch desk's chair).

const FIELDS := {
	"camera": {"label": "Camera", "type": "ref", "to": "cameras", "default": "",
		"blurb": "The Camera card's camera it is, by its key ([Cameras]): its aim wanders by that camera's Sway (none: it holds still)."},
	"follows": {"label": "Follows", "type": "choice", "options": ["springs", "eased"], "default": "springs",
		"blurb": "How it goes to what it turns to: on the Camera card's springs, or `eased`, the same at a moment however it is come to."},
	"ease": {"label": "Ease", "type": "seconds", "default": 2.5,
		"blurb": "With `follows: eased`: how long each move takes at least."},
	"home_after": {"label": "Home after", "type": "seconds", "default": 9.0, "note": true, "range": [3.0, 30.0], "step": 0.5,
		"blurb": "How long after the last look ends the eye waits before easing back to the whole view, where a look says no `linger`."},
	"look_least": {"label": "Least look", "type": "seconds", "default": 10.0, "note": true, "range": [3.0, 20.0], "step": 0.5,
		"blurb": "How long every look holds from its start unless something else begins first: long enough to settle."},
	"away_least": {"label": "Least away", "type": "seconds", "default": 12.0,
		"blurb": "The eye never leaves a thing for the whole view for less than this before it turns again."},
	"glance_least": {"label": "Least glance", "type": "seconds", "default": 3.0,
		"blurb": "A look cut by the next sooner than this is not taken: the eye would only swerve toward it."},
	"same_bridge": {"label": "Same look", "type": "seconds", "default": 45.0,
		"blurb": "Two looks at one thing this close are one: the eye holds between them rather than ease away and straight back."},
	"leave_bridge": {"label": "Leaving", "type": "seconds", "default": 1.0,
		"blurb": "A look that leaves nothing behind goes straight on only to what begins within this long after it."},
	"read": {"label": "Read", "type": "list", "of": {"type": "key"}, "default": [],
		"blurb": "The kinds of look the eye turns to to read (words on a screen, a message): always taken."},
	"acts": {"label": "Acts", "type": "map", "default": {}, "of": TURN,
		"blurb": "Each act that turns the eye, by its kind -> where to and for how long ([constant TURN])."},
}

## Where an act turns the eye and for how long: from its start to its end and `after`, unless the part whose act it is says
## otherwise ([method looks_for]).
const TURN := {"type": "record", "fields": {
	"spot": {"type": "key", "default": "", "blurb": "The spot of the set's it turns to ([method spot_of])."},
	"names": {"type": "key", "default": "",
		"blurb": "The act's field naming the spot; with `spot`, which of those it is (a phone by its label)."},
	"lens": {"type": "degrees", "default": 0.0, "blurb": "How wide a close spot's lens is; 0 the spot's own."},
	"after": {"type": "seconds", "default": 0.0, "blurb": "How long past its act the eye stays."},
	"linger": {"type": "seconds",
		"blurb": "How long after the look the eye waits before the whole view; `home_after` where it says none."},
	"stays": {"type": "toggle", "default": false, "blurb": "The eye stays until something else turns it."},
	"leaves": {"type": "toggle", "default": false, "blurb": "It leaves nothing behind to look at ([method settle])."},
	"when": {"type": "key", "default": "", "blurb": "Only an act that has this set turns the eye."},
	"unless": {"type": "key", "default": "", "blurb": "...and one that has this set does not."},
	"but": {"type": "list", "of": {"type": "key"}, "default": [], "blurb": "With `names`: the spots it is not turned to for."},
	"if_there": {"type": "toggle", "default": false,
		"blurb": "Nothing is turned to where the set has no such spot, rather than the whole view."},
}}

## The looks as settled ([method settle]), in order, and the whole view the eye rests on; none until the format hands them.
var looks: Array = []
var home: Dictionary = {}
var _follow := CameraFollow.new([1.0, 1.0, 1.0], 0, 0.1)   # where it looks, where it stands, its lens
var _snap := true
var _subs: Object = null
## When the words not heard yet are likely said, as the spine guesses ([SpineState]), taken once; null without a spine.
var spine_st: SpineState


## What it reads of the other parts, taken once they are all made ([method FormatPart.took_parts]).
func took_parts() -> void:
	spine_st = SpineState.of(format)


## The looks the eye turns to ([param settled], as [method settle] gave them) and the whole view it rests on ([param whole]).
func look_at(settled: Array, whole: Dictionary) -> void:
	looks = settled
	home = whole


## When the eye turns for act [param i] ([method Format.part_looks]): a `look` act (`at`, a spot's key) turns it there on purpose
## and it stays until something else turns it; one naming no spot there is turns it to the whole view. Any other by its row of
## `acts`, the part whose act it is changing what it works out for itself - when the look ends, what it is held for (its
## `look_timed(i, look)`, the look changed in place).
func looks_for(i: int, spot: Callable) -> Array:
	var plan := format.held_plan() if format != null else null
	if plan == null or i >= plan.acts.size() or i >= plan.t0.size() or plan.t0[i] == INF:
		return []
	var a: Dictionary = plan.acts[i]
	var t := plan.t0[i]
	if String(a["kind"]) == "look":
		var there: Dictionary = spot.call(String(a["at"]), -1.0)
		return [{"t0": t, "t1": INF, "spot": there if not there.is_empty() else spot.call("home", 0.0), "sticky": true}]
	var row := _turn_of(a)
	if row.is_empty():
		return []
	var key := " ".join(PackedStringArray([row["spot"], a[row["names"]] if not String(row["names"]).is_empty()
		else ""])).strip_edges()
	var at: Dictionary = spot.call(key, -1.0 if bool(row["if_there"]) else float(row["lens"]))
	if at.is_empty():
		return []
	var look := {"t0": t, "t1": INF if bool(row["stays"]) else t + float(a["len"]) / plan.sp[i] + float(row["after"]), "spot": at}
	if bool(row["stays"]):
		look["sticky"] = true
	if bool(row["leaves"]):
		look["leaves"] = true
	if row.get("linger") != null:
		look["linger"] = float(row["linger"])
	for p in format.parts:
		if p.has_method("look_timed"):
			p.call("look_timed", i, look)
	return [look]


var _turns := {}                 # an act's kind -> its row of `acts`, the defaults laid in


## Act [param a]'s row of `acts`, {} where it turns the eye to nothing.
func _turn_of(a: Dictionary) -> Dictionary:
	var kind := String(a["kind"])
	if not _turns.has(kind):
		var rows: Dictionary = setting("acts")
		_turns[kind] = Schema.filled(rows[kind], TURN) if rows.has(kind) else {}
	var row: Dictionary = _turns[kind]
	if row.is_empty() or (not String(row["when"]).is_empty() and not bool(a.get(row["when"], false))) \
			or (not String(row["unless"]).is_empty() and bool(a.get(row["unless"], false))) \
			or (row["but"] as Array).has(String(a.get(row["names"], ""))):
		return {}
	return row


## The eye put where it is wanted at once, next frame, never eased there (the show jumped, or came up out of the black).
func snap() -> void:
	_snap = true


## Its follow ([CameraFollow]) as the Camera card and the format say now: how long a turn takes ([method CameraFollow.arrival]).
func follow() -> CameraFollow:
	_follow.configure(format.camera_follow())
	return _follow


func bind_captions(subs: Variant) -> bool:
	_subs = subs
	return false


func release() -> void:
	_subs = null


func advance(_features: Variant, delta: float, _bookend: float) -> void:
	if home.is_empty() or format.world_camera == null:
		return
	var t := heard_now(_subs, maxf(format.feed.show_time(), 0.0))
	tick(delta, t)


## The world's eye eased [param delta] seconds toward the look holding it at [param t] (the format's words' clock), swayed.
func tick(delta: float, t: float) -> void:
	var cam := format.world_camera
	if cam == null or home.is_empty():
		return
	var w := _at(t)
	if _eased:
		_shown(cam, t)
		return
	var aim := _lk_aim[w] if w >= 0 else _home_aim
	var eye := _lk_eye[w] if w >= 0 else _home_eye
	var fov := _lk_fov[w] if w >= 0 else _home_fov
	if not _camera.is_empty():
		aim += Cameras.sway_at(t, _in_force.entry(format.feed.cameras if format.feed != null else [], format.key, _camera))
	follow()
	if _snap:
		_follow.snap([aim, eye, fov])
		_snap = false
	else:
		_follow.step([aim, eye, fov], delta, _follow.value(1))
	cam.fov = float(_follow.value(2))
	cam.look_at_from_position(_follow.value(1), _follow.value(0), Vector3.UP)


## The eye at [param t] with no spring: its wants laid over the whole view, swayed.
func _shown(cam: Camera3D, t: float) -> void:
	var s := shot(t)
	var aim := s.at
	if not _camera.is_empty():
		aim += Cameras.sway_at(t, _in_force.entry(format.feed.cameras if format.feed != null else [], format.key, _camera))
	cam.fov = s.fov
	cam.look_at_from_position(s.eye, aim, Vector3.UP)


## The shot at [param t] with `follows: eased`.
func shot(t: float) -> EyeShot:
	_at(t)
	return EyeShot.laid(_home_shot, _wants, t, _home_aim)


## The looks as what is wanted of an eased eye: each until its linger is done, or - where another takes over and outlasts it -
## until that one has come in, so the eye goes straight on and never back to the whole view between.
func _want_looks() -> void:
	_wants = []
	_home_shot = EyeShot.of(_home_eye, _home_aim, _home_fov)
	for k in _looks_n:
		if _lk_spot[k] == 0:
			continue
		var look: Dictionary = looks[k]
		var w := EyeShot.Want.new()
		w.still = EyeShot.of(_lk_eye[k], _lk_aim[k], _lk_fov[k])
		w.frame = (look["spot"] as Dictionary).get("frame", Callable())
		w.weight = float(look.get("weight", 1.0))
		w.t0 = _lk_t0[k]
		w.t1 = _lk_t1[k] + (_lk_linger[k] if not is_nan(_lk_linger[k]) else _home_after)
		var last: EyeShot.Want = _wants.back() if not _wants.is_empty() else null
		var from := last.framed(w.t0) if last != null and last.t1 >= w.t0 else _home_shot
		w.ease = maxf(float(look.get("ease", _ease)), from.eye.distance_to(w.framed(w.t0).eye) * w.weight * 1.5 / Cameras.SPEED)
		for was in _wants:
			if w.t0 <= was.t1 and w.t1 >= was.t1:
				was.t1 = w.t0 + w.ease
		_wants.append(w)


## What the eye looks at, at [param t]: the latest look begun that still holds it; with none, the one it looked at last, for its
## `linger` (`home_after` where it says none); then the whole view.
## Where the eye is turned at [param t] ([method at]), as a part asks it through the format ([method Format.asked]).
func eye_spot(t: float) -> Dictionary:
	return at(t)


func at(t: float) -> Dictionary:
	var w := _at(t)
	return (looks[w] as Dictionary)["spot"] if w >= 0 else home


## [method at] as the look's place in [member looks] (-1 the whole view), the looks as a frame reads them ([method _index]).
func _at(t: float) -> int:
	if not is_same(settings, _settings_seen):
		_take_settings()
		_looks_of = null
	if _looks_changed():
		_index()
		if _eased:
			_want_looks()
	var best := -1
	var last_end := -INF
	var last := -1
	var linger := _home_after
	for k in _lk_t0.size():
		if _lk_t0[k] > t:
			break
		if t < _lk_t1[k]:
			best = k
		elif _lk_t1[k] > last_end:
			last_end = _lk_t1[k]
			last = k
			linger = _lk_linger[k] if not is_nan(_lk_linger[k]) else _home_after
	if best >= 0 and _lk_spot[best]:
		return best
	if last >= 0 and _lk_spot[last] and t - last_end < linger:
		return last
	return -1


## The looks as a frame reads them ([method _index]): when each holds, how long it lingers (NAN for `home_after`), whether it has
## a spot, and its spot's aim, eye and lens; the whole view's too. Its settings `camera` and `home_after`, taken where they are
## another.
var _looks_of: Variant = null
var _looks_n := -1
var _home_of: Variant = null
var _lk_t0 := PackedFloat64Array()
var _lk_t1 := PackedFloat64Array()
var _lk_linger := PackedFloat64Array()
var _lk_spot := PackedByteArray()
var _lk_aim := PackedVector3Array()
var _lk_eye := PackedVector3Array()
var _lk_fov := PackedFloat64Array()
var _home_aim := Vector3.ZERO
var _home_eye := Vector3.ZERO
var _home_fov := 0.0
var _settings_seen: Variant = null
var _camera := ""
var _home_after := 0.0
var _eased := false
var _ease := 2.5
## Eased: the whole view's shot and what is wanted over it ([method _want_looks]).
var _home_shot: EyeShot
var _wants: Array[EyeShot.Want] = []


func _looks_changed() -> bool:
	return not is_same(looks, _looks_of) or looks.size() != _looks_n or not is_same(home, _home_of)


func _index() -> void:
	_looks_of = looks
	_looks_n = looks.size()
	_home_of = home
	_lk_t0.resize(_looks_n)
	_lk_t1.resize(_looks_n)
	_lk_linger.resize(_looks_n)
	_lk_spot.resize(_looks_n)
	_lk_aim.resize(_looks_n)
	_lk_eye.resize(_looks_n)
	_lk_fov.resize(_looks_n)
	for k in _looks_n:
		var d: Dictionary = looks[k]
		var spot: Dictionary = d["spot"]
		_lk_t0[k] = float(d["t0"])
		_lk_t1[k] = float(d["t1"])
		_lk_linger[k] = float(d["linger"]) if d.has("linger") else NAN
		_lk_spot[k] = 0 if spot.is_empty() else 1
		_lk_aim[k] = spot.get("aim", Vector3.ZERO)
		_lk_eye[k] = spot.get("eye", Vector3.ZERO)
		_lk_fov[k] = float(spot.get("fov", 0.0))
	_home_aim = home.get("aim", Vector3.ZERO)
	_home_eye = home.get("eye", Vector3.ZERO)
	_home_fov = float(home.get("fov", 0.0))


func _take_settings() -> void:
	_settings_seen = settings
	_camera = String(setting("camera"))
	_home_after = float(setting("home_after"))
	_eased = String(setting("follows")) == "eased"
	_ease = maxf(float(setting("ease")), 0.01)


func settings_changed() -> void:
	_turns = {}
	_settings_seen = null


## [param attn]'s looks settled so what is turned to is seen (above), in order, the whole view [param whole] (where none is given,
## [member home]) what the eye eases to between them.
func settle(attn: Array, whole := {}) -> Array:
	var rest: Dictionary = whole if not whole.is_empty() else home
	var look_least := float(setting("look_least"))
	var away := float(setting("away_least"))
	var home_after := float(setting("home_after"))
	attn.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["t0"]) < float(y["t0"]))
	var out := _taken(attn)
	for k in out.size():
		var w: Dictionary = out[k]
		var next0 := float((out[k + 1] as Dictionary)["t0"]) if k + 1 < out.size() else INF
		if bool(w.get("sticky", false)):
			w["t1"] = next0
		if not bool(w.get("leaves", false)):
			w["t1"] = maxf(float(w["t1"]), minf(maxf(float(w["t0"]) + look_least, float(w.get("hold", 0.0))), next0))
	for k in range(out.size() - 1):
		var w: Dictionary = out[k]
		var nxt: Dictionary = out[k + 1]
		# a look that leaves nothing behind goes straight on only to what begins at once
		if bool(w.get("leaves", false)):
			if float(nxt["t0"]) - float(w["t1"]) <= float(setting("leave_bridge")):
				w["t1"] = maxf(float(w["t1"]), float(nxt["t0"]))
			continue
		var near := float(nxt["t0"]) < float(w["t1"]) + float(w.get("linger", home_after)) + away
		# the same thing again before long is one look: held between them
		var again: bool = nxt["spot"] == w["spot"] and float(nxt["t0"]) - float(w["t1"]) <= float(setting("same_bridge"))
		if (nxt["spot"] != rest and near) or again:
			w["t1"] = maxf(float(w["t1"]), float(nxt["t0"]))
	return out


## The looks of [param attn] (in order) the eye takes: none it would only swerve toward ([constant FIELDS] `glance_least`) or turn
## away to and straight back from (`look_least` between two looks at one thing), unless it outlasts what begins over it (the eye
## comes back to it), is `sticky`, or is read (`read`).
func _taken(attn: Array) -> Array:
	var read: Array = setting("read") if setting("read") is Array else []
	var glance := float(setting("glance_least"))
	var look_least := float(setting("look_least"))
	var home_after := float(setting("home_after"))
	var out: Array = []
	for k in attn.size():
		var w: Dictionary = attn[k]
		if bool(w.get("sticky", false)) or read.has(String(w.get("kind", ""))) or k + 1 >= attn.size():
			out.append(w)
			continue
		var nxt: Dictionary = attn[k + 1]
		var cover := float(nxt["t1"])
		for j in range(k + 2, attn.size()):
			if float((attn[j] as Dictionary)["t0"]) > cover or cover >= float(w["t1"]):
				break
			cover = maxf(cover, float((attn[j] as Dictionary)["t1"]))
		var outlasts := float(w["t1"]) > cover + 0.5
		# (a look that begins in the black is seen from when the picture comes up: the eye's way there is unseen)
		var cut := float(nxt.get("seen", nxt["t0"])) - float(w["t0"]) < glance
		var was: Dictionary = out.back() if not out.is_empty() else {}
		var between: bool = not was.is_empty() and nxt["spot"] == was["spot"] and w["spot"] != was["spot"] \
			and float(nxt["t0"]) - float(w["t0"]) < look_least \
			and float(was["t1"]) + float(was.get("linger", home_after)) >= float(w["t0"])
		if (cut or between) and not outlasts:
			continue
		out.append(w)
	return out


## What act [param a] turns the eye to: where a `look` turns it, else its row of `acts` (the spot, or the one it names), else the
## first part's (its `look_key(a)`); "" for nothing.
func look_key(a: Dictionary) -> String:
	if String(a["kind"]) == "look":
		return String(a["at"])
	var row := _turn_of(a)
	if not row.is_empty():
		return String(row["spot"]) if not String(row["spot"]).is_empty() else String(a[row["names"]])
	for p in format.parts:
		if p != self and p.has_method("look_key"):
			var k := String(p.call("look_key", a))
			if not k.is_empty():
				return k
	return ""


## The next act after act [param i] that turns the eye ([method look_key]), in the script's order: -1 for none.
func _next_look(acts: Array, i: int) -> int:
	for k in range(i + 1, acts.size()):
		var b: Dictionary = acts[k]
		if not bool(b.get("dark", false)) and not look_key(b).is_empty():
			return k
	return -1


## The next look the script holds, its words not heard yet (a live reading knows a sentence or so ahead), laid on [param looks] as
## settled ([method SpinePart.looks]): when it comes as soon as a placed one would be held for (the same thing within
## `same_bridge`, anything but the whole view within the linger and `away_least`), the eye holds on until it is placed, rather
## than pull back to the whole view for nothing. When its words are said is the spine's to guess ([method SpineState.said_by]).
func looks_settled(looks: Array) -> void:
	if looks.is_empty():
		return
	var plan := format.act_plan()
	var acts: Array = plan.get("acts", [])
	var t0s: PackedFloat32Array = plan.get("t0", PackedFloat32Array())
	var last: Dictionary = looks.back()
	var li := int(last.get("i", -1))
	var nk := _next_look(acts, li) if li >= 0 else -1
	if nk >= 0 and nk < t0s.size() and t0s[nk] == INF and float(last["t1"]) < INF:
		var key := look_key(acts[nk])
		var comes := spine_st.said_by(int((acts[nk] as Dictionary)["after"])) if spine_st != null else INF
		var same := key == look_key(acts[li]) and not key.is_empty()
		var soon := comes - float(last["t1"]) <= (float(setting("same_bridge")) if same
			else float(last.get("linger", setting("home_after"))) + float(setting("away_least")))
		if soon and key != "home" and not bool(last.get("leaves", false)):
			last["t1"] = INF


# --- in a script ([ScriptWalk]) -----------------------------------------------------------------------------------------------

## The marks of a script this part answers ([ScriptWalk]).
const MARKS := {"look": "mark_look"}
## A `look:` mark: how long the voice rests while the eye turns to what it names (s).
const LOOK := 1.0


## The `look` mark ([ScriptWalk]): the eye turned to the spot it names.
static func mark_look(c: ScriptWalk, blk: Dictionary, _bi: int) -> void:
	var arg := String(blk["arg"])
	var at := c.spoken.size()
	c.act(at, {"kind": "look", "at": arg.strip_edges().to_lower()}, LOOK, LOOK)


# --- where it looks ([method stood]) --------------------------------------------------------------------------------------------

var _in_force := Cameras.InForce.new()  # its camera's entry, as a frame asks it
var _spots := {}                      # what the eye can turn to, by key ({aim, eye, fov}), as the set made them
var _phone_spot := Callable()         # ...and a spot close on a phone by its label: (label, fov, lid) -> spot


## The spots the set made (its generator's `spots`, `phone_spot`); whether it has any ([method has_spots]: the looks wait for
## them).
func stood(on: Dictionary) -> void:
	var made: Dictionary = on.get("generated", {})
	_spots = made.get("spots", {})
	_phone_spot = made.get("phone_spot", Callable())


## Where the eye looks for [param key] ([method Format.part_looks]): a phone (`phone LABEL`) close in its row with the lens [param
## fov] wide, else the set's spot by that key (the whole view, `home`, for one it has none of); [param fov] below 0: {} for a key
## the set has no spot of.
func has_spots() -> bool:
	return not _spots.is_empty()


func spot_of(key: String, fov: float) -> Dictionary:
	if key.begins_with("phone ") and _phone_spot.is_valid():
		return _phone_spot.call(key.trim_prefix("phone "), fov, false)
	if fov < 0.0 and not _spots.has(key):
		return {}
	return _spots.get(key, _spots.get("home", {}))


## How long the eye takes to reach the spot keyed [param key] from where it looked at [param t] ([method CameraFollow.arrival]).
func arrival_at(t: float, key: String) -> float:
	var was := at(t)
	var to := spot_of(key, 0.0)
	if was.is_empty() or to.is_empty():
		return 0.0
	if _eased:
		return maxf(_ease, Vector3(was["eye"]).distance_to(to["eye"]) * 1.5 / Cameras.SPEED)
	return follow().arrival(CameraFollow.apart(was["eye"], was["aim"], to["aim"]))
