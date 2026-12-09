extends FormatPart
class_name HeadPart

## HeadPart - the world's eye as a person's head, performed over the words (next/formats_as_data.md), a part any
## format with a world and a set names: the show's own phrases ([HeadBank], the document's `head`) and the phrases its script
## calls ([HeadMarks]) made into one plan ([method head_of], [HeadPlan]) round the set's listener (its `geo`), a move's look at
## the lens or the flip screen aimed where they stand; each frame the world's eye ([member Format.world_camera]) put where the
## plan has the eyes, aimed where the Camera card's row `camera` rests them (its Tilt and Pan). How gently it is performed is that
## row's (Reach, Turns, Pace, [method HeadPlan.feel_of]), its home the chair wherever the note places the role it performs
## `around`. With no phrases the eye sits where the world part stands it. The plan is the format's [method Format.eye_plan] (the
## hands keep what they hold clear of it), and each part answering `eye_moved()` is told when it changes. What the script's look
## marks may name are its `sights`, measured with the set from the chair ([method HandsPart.sights_of]). A reading started part
## way (the document's `start_words`, `start_index`, `start_time`) is performed where the whole performance is by then
## ([method HeadMarks.plan]).
##
## Test: tests/studio/studio_script_check.gd (the head performed on the studio's words).

const FIELDS := {
	"camera": {"label": "Camera", "type": "ref", "to": "cameras", "default": "creator",
		"blurb": "The Camera card's row whose Reach, Turns, Pace, Tilt and Pan it performs ([Cameras])."},
	"around": {"label": "Around", "type": "ref", "to": "roles", "default": "microphone",
		"blurb": "The role the head performs round: where the note places it, the head's home stays the chair."},
	"sights": {"label": "Sights", "type": "map",
		"of": {"type": "record",
		"fields": {"of": {"type": "ref", "to": "roles"}, "at": {"type": "key"}, "blurb": {"type": "told"}}}, "default": {},
		"blurb": "What the script's look marks may name, by name: a role's make (`{of}`) or a place the set measures (`{at}`), each with a few words for the reader (`blurb`)."},
}

# the head's performance ([HeadPlan]), {} where the show has no phrases: the eye sits in the chair
var _head := {}
var _head_feel := {}                    # the Reach, Turns and Pace it was performed with
var _feel_now := {}
var _cams_seen: Variant = null
var _aim_now := Vector2.ZERO
var _subs: Object = null
var _words: Array = []
var _placed_n := -1
var _doc_version := -2
var _source := ""
var _bank: Array = []
var _block: Dictionary = {}            # what the note and its episode set, as the document last had it: `{format, parts}`
var _start := {}                       # where a reading started part way begins: `{words, index, time}`, {} from the top
var _stood: Dictionary = {}
var _lis := Transform3D()               # the set's listener, what the head is performed round
var _world_seen: Variant = null                  # the world part's settings the eye's own place was taken from, and that place
var _w_has := false
var _w_eye := Vector3.ZERO
var _w_look := Vector3.ZERO


## The head's plan ([HeadPlan]), {} where it sits still: the format's [method Format.eye_plan].
func eye_plan() -> Dictionary:
	return _head


func bind_captions(subs: Variant) -> bool:
	_subs = subs
	_doc_version = -2
	return false


## The words heard so far: the head performed on them where more came ([param again]: from none, the show sought back).
func take_words(words: Array, again: bool) -> void:
	_words = words
	if again:
		_placed_n = -1
	if words.size() == _placed_n:
		return
	_placed_n = words.size()
	_place(words)


func advance(_features: Variant, _delta: float, _bookend: float) -> void:
	_read_document()
	# the head performed again on a set stood anew (its looks aimed where its things now are), and where the Camera card's Reach,
	# Turns or Pace changed
	if _stood_changed():
		_take_stood()
		_place(_words)
	elif not _head.is_empty() and _feel_changed():
		_place(_words)
	var cam := format.world_camera
	if cam == null:
		return
	var world := Format.part_settings(format.key, "world")
	if not is_same(world, _world_seen):
		_take_world(world)
	var eye := Transform3D(Basis.looking_at(_w_look - _w_eye, Vector3.UP), _w_eye) if _w_has else cam.transform
	# the eye is the head where the script places it ([HeadMarks]): the same plan the voice is placed by
	if not _head.is_empty() and not _stood.is_empty():
		var lis := _lis
		var hp := HeadPlan.posed(_head, _now())
		var look: Vector3 = lis.basis * hp.look
		# (the head's own up: a lean ear toward shoulder rolls the picture)
		var up: Vector3 = lis.basis * hp.up
		eye = Transform3D(Basis.looking_at(look, up if absf(look.normalized().dot(up.normalized())) < 0.97 else Vector3.UP), lis
			* hp.eyes)
	# ...aimed where the Camera card's row rests its eyes (its Tilt and Pan, under every move: the eyes alone, never the voice)
	var aim := _aim()
	if not aim.is_zero_approx():
		eye.basis = Basis(Vector3.UP, -deg_to_rad(aim.y)) * eye.basis * Basis(Vector3.RIGHT, deg_to_rad(aim.x))
	cam.transform = eye


## Whether the format's set is another than the one the head was last performed round.
func _stood_changed() -> bool:
	return format.world_set != _stood


## The set taken: the listener the head is performed round.
func _take_stood() -> void:
	_stood = format.world_set
	var geo: Dictionary = _stood.get("geo", {}) if _stood.get("geo") is Dictionary else {}
	_lis = geo["listener"] if geo.get("listener") is Transform3D else Transform3D()


## Whether the Camera card's Reach, Turns or Pace are another than the head was performed with.
func _feel_changed() -> bool:
	return _feel() != _head_feel


## Where the world part stands the eye when there is no head (its `eye` and `look`), taken from its settings [param world].
func _take_world(world: Dictionary) -> void:
	_world_seen = world
	_w_has = not world.is_empty()
	_w_eye = FormatPart.as_vec3(world.get("eye", FormatPart.default_of("world", "eye")))
	_w_look = FormatPart.as_vec3(world.get("look", FormatPart.default_of("world", "look")))


## The reading's clock this frame.
func _now() -> float:
	return heard_now(_subs, maxf(format.feed.show_time(), 0.0))


## The document taken in where it changed ([LiveDocument], counted): the script (the phrases it calls), the show's own phrases and
## the Format block (where the note places what the head performs round) - the head performed again where any changed.
func _read_document() -> void:
	if _subs == null or not is_instance_valid(_subs):
		return
	var v := LiveDocument.version(_subs)
	if v < 0 or v != _doc_version:
		_take_document(v)


func _take_document(v: int) -> void:
	_doc_version = v
	var d: Dictionary = _subs.get("document") if _subs.get("document") is Dictionary else {}
	var src := String(d.get("source", ""))
	var bank: Array = d["head"] if d.get("head") is Array else []
	var block := {"format": d.get("format", {}), "parts": d.get("parts", {})}
	var sw: Variant = d.get("start_words")
	var start := {"words": sw, "index": int(d.get("start_index", -1)), "time": float(d.get("start_time", 0.0))} \
		if sw is PackedStringArray and not (sw as PackedStringArray).is_empty() else {}
	_feel_now = {}
	if src == _source and bank == _bank and block == _block and start == _start:
		return
	_source = src
	_bank = bank
	_block = block
	_start = start
	_place(_words)


## The head performed on [param words] from the show's phrases and the phrases the script calls, a move's look at the lens or the
## flip screen aimed where they are on this set - every part that keeps clear of the eye told where it changed.
func _place(words: Array) -> void:
	_head_feel = _feel()
	var head := head_of(_source, words, _bank, format.world_set.get("geo", {}), _head_feel, _start)
	if head != _head:
		_head = head
		for p in format.parts:
			if p != self and p.has_method("eye_moved"):
				p.call("eye_moved")


## Where the head rests its eyes (the Camera card row's Tilt and Pan): `(tilt, pan)` degrees, up and to the right.
func _aim() -> Vector2:
	_feel()
	return _aim_now


## How gently the head is performed: the Camera card's row ([method HeadPlan.feel_of]), resting at the chair wherever the role it
## performs round is placed - worked out again only where the cameras or the document changed.
func _feel() -> Dictionary:
	var cams: Array = format.feed.cameras if format.feed != null else []
	if _feel_now.is_empty() or _cams_changed(cams):
		_take_feel(cams)
	return _feel_now


func _cams_changed(cams: Array) -> bool:
	return cams != _cams_seen


func _take_feel(cams: Array) -> void:
	_cams_seen = cams.duplicate(true)
	# (where things stand as the set has them: the note's and its episode's places laid over the definition's)
	var set_part := format.part_by("set")
	var places := SetPlaces.places_of({"places": set_part.setting("places")} if set_part != null else {},
		SetPlaces.place_names(Format.part_settings(format.key, "set")))
	_feel_now = HeadPlan.feel_of(cams, places.get(String(setting("around")), {}), HeadMarks.reach_rows(format.key))
	var e := Cameras.entry_of(Cameras.sanitize(cams, true, format.key), String(setting("camera")))
	_aim_now = Vector2(Cameras.value(e, "tilt"), Cameras.value(e, "pan"))


## The head performed for script [param source] as [param words] say it, from the show's phrases [param bank] ([HeadMarks],
## [HeadPlan]), as gently as [param feel] says, a move's look aimed at the lens or the flip screen where they are on set [param
## geo] and a look the script marks at what the set's sights are; {} where the show has no phrases (the eye sits in the chair).
## [param start]: where a reading started part way begins ([method HeadMarks.plan]). The card's plan and the scene's alike.
static func head_of(source: String, words: Array, bank: Array, geo: Dictionary, feel: Dictionary, start := {}) -> Dictionary:
	if bank.is_empty():
		return {}
	var targets := {}
	if geo.get("listener") is Transform3D:
		var lis: Transform3D = geo["listener"]
		targets["lens"] = lis.affine_inverse() * (geo["lens"] as Vector3)
		if geo.get("screen_at") is Vector3:
			targets["screen"] = lis.affine_inverse() * (geo["screen_at"] as Vector3)
		# (each thing the hands hold up to show, where they show it: what the eyes go to while it is shown)
		for k: Variant in (geo.get("held", {}) as Dictionary):
			targets[String(k)] = lis.affine_inverse() * ((geo["held"][k] as Dictionary)["show"] as Vector3)
	var how := feel
	if geo.get("sights") is Dictionary:
		how = feel.duplicate()
		how["sights"] = geo["sights"]
	return HeadMarks.plan(source, words, bank, targets, how, start)
