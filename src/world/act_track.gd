extends PointWay
class_name ActTrack

## ActTrack - a law on a thing's part, typed: an act's track ([Act]) or a part's `runs` ([method Motions.sanitize_work]). Read
## once from the law's canonical form ([method of]: what [method Motions.sanitize_law] makes, or a format's part writes already
## found), where a key the record has no field for is an error naming it; written back only where it leaves ([method to_dict]: a
## test, a tool's words). A circle's or a rub's way is the track's own ([PointWay]); an aim has a way at each end.
##
## Every law's fields are here, each typed; where two laws wrote one key in two types the field says whose it is ([member
## tip_angle] a pour's, [member count] a sprinkle's, [member loads_from] a paint's, [member buzz_on] a buzz's, [member
## jitter_rate] a jitter's - which a law's own `rate` never shares). A number that may be a formula is a Variant ([WorkLaws.num]).
##
## Where the work finds it on the table ([method Work._resolve]) it keeps the channel and what it acts on ([member ch], [member
## wi], [member ti], [member gi], [member copies]), and what its members find of it beside: these are set as the acts are taken
## and fitted, and never once they are bound - a twin's solver reads them on another thread.

# --- the law, as written --------------------------------------------------------------------------------------------------------

var law := ""
var state := ""                   # the state it drives ([constant Motions.STATES]), "" for a joint or a pose
var thing := ""
var part := ""
var has_between := false
var between := Vector2(0.0, 1.0)  # the stretch of the act it works in (0-1)
var jitter := 0.0                 # a hand's unsteadiness (cm), and how fast it wanders
var jitter_rate := 0.7
# turn, swing, to, follow, clock
var rate: Variant = 6.0           # a turn's degrees a second (a number or a formula); a buzz's shakes a second; a track's samples
var has_from := false
var from: Variant = 0.0           # where a turn or a `to` starts: a number, a formula, or a tint's color "#rrggbb"
var tick := 0
var hand := ""                    # a clock's hand; a write's hand ([constant Motions.WRITING_HANDS])
var ahead := 0.0
var amount: Variant = 10.0        # a swing's reach (a number or a formula)
var phase := 0.0
var settle := 0.0
var has_value := false
var value: Variant = 1.0          # a `to`'s end (a number, a formula, a tint's color); a follow's formula {f, lo, hi, text}
var ease := "both"
var has_span := false
var span := Vector2.ZERO          # a running `to`'s seconds of the video
var feed := ""
var rest := 0.0
var path := ""                    # a follow's way by name (a format's `work_paths`)
# write, point, paint
var strike := ""
var tex := ""
var draw := ""
var with_pen := ""
var text := ""
var ink := ""
var on := ""                      # the sheet a point points at; what a paint paints on
var elements := PackedStringArray()  # a paint's elements
var loads_from := ""
var rinse := ""
var dry := ""
var manner := ""
var has_size := false
var size := 6.0
# aim, carry, pour, dip, drink, sprinkle, assemble
var tip: PointWay = null
var grip: PointWay = null
var roll: Variant = 0.0
var has_to := false
var to: Variant = null            # where a carry goes: a point by name or [x, y, z] centimeters
var by := Vector3.ZERO
var has_turn := false
var turn := Vector3.ZERO
var down := false
var into := ""
var has_over := false
var over := 2.0
var tip_angle := 120.0
var sip := 0.15
var drunk: Drink = null
var ops: Array = []               # what is built's steps ([method Assembly.sanitize_ops])
var material := ""
var grain := 0.3
var count := 24
var spread := 1.0
# what a format's part writes already found: a phone's or a tablet's carry, a buzz, recorded motion
var from_place := ""
var place := ""
var rests := false
var buzz_on := 1.0
var buzz_off := 0.0
var shake := 0.1
var twist := 0.0
var pos := PackedVector3Array()
var rot := PackedFloat32Array()

# --- where the work finds it ([method Work._resolve]) ---------------------------------------------------------------------------

var ch := ""                      # its channel: "w3:angle", "t1:pose", "g0:pose"
var wi := -1                      # the part it works
var ti := -1                      # the whole thing it poses
var gi := -1                      # the group of copies it moves as one
var copies := PackedInt32Array()  # ...the other copies, each given a track of its own as the acts are taken
var trip := -1                    # the thing a hand takes there and back on it ([method Work._trips])
var busy := ""                    # the member that works it on no channel of the work's ("assembly")
var for_track: ActTrack = null    # the track it serves: a pen's write, a cloud's paint
var act_name := ""                # the act it is in (a paint's)
var skin := -1                    # the painter's tool it works with ([WorkPaint])
var keep := false                 # a paint's brush kept loaded for the next
var damp := false
var loaded: Variant = null        # ...what the next is loaded with
var pen_tip := Vector3.ZERO       # a held tool's ends in its node's space ([method WorkWriting._tool_ends])
var pen_grip := Vector3.UP * 0.1
var has_pen_ends := false
var pointed_sheet := -1           # the sheet a point points at, and where on it
var pointed_box: Variant = null
var sheet_wi := -1                # the sheet a write is on, which of its writes it is and how many it has ([WorkWriting])
var write_k := 0
var write_n := 1


## How a thing is drunk from where a drink says it itself, not left to the lens ([method Work._drink_at]): the mouth in the lens's
## space, the shares of its stretch up and down, how far it is lifted out of where it stands at least and most as what stands
## under its way asks, from how far under the mouth and nearer the near side it comes up, how far it keeps over what it passes,
## how far a hand sways it (m, degrees).
class Drink:
	var mouth := Vector3.ZERO
	var ways := Vector2(0.36, 0.36)
	var lift := Vector2(0.07, 0.07)
	var under := 0.0
	var nearer := 0.0
	var gap := 0.0
	var sway := Vector2.ZERO

	static func of(d: Dictionary) -> Drink:
		var out := Drink.new()
		for k: String in d:
			out.set(k, d[k])
		return out


## The keys a law's canonical form may have, each a field above ([method of]).
const KEYS := ["law", "state", "thing", "part", "between", "jitter", "jitter_rate", "rate", "from", "tick", "hand", "ahead",
	"amount", "phase", "settle", "value", "ease", "span", "feed", "rest", "path", "strike", "tex", "draw", "with", "text", "ink",
	"on", "paint", "rinse", "dry", "manner", "size", "tip", "grip", "roll", "to", "by", "turn", "down", "into", "over", "sip",
	"ops", "material", "grain", "count", "spread", "from_place", "place", "rests", "off", "shake", "twist", "pos", "rot",
	"point", "around", "drunk", "lift", "radius", "period", "dir", "start", "at", "rub", "keys", "press", "gap", "_hand", "_ch",
		"_wi",
	"_ti", "_gi"]


## Law [param d] in its canonical form ([method Motions.sanitize_law], or a part's found track) as a record. A key with no
## field is an error naming it, and is left out.
static func of(d: Dictionary) -> ActTrack:
	var t := ActTrack.new()
	for k: Variant in d:
		if not String(k) in KEYS:
			push_error("ActTrack: \"%s\" is no field of a %s track" % [String(k), String(d.get("law", "?"))])
	t.law = String(d.get("law", ""))
	t.state = String(d.get("state", ""))
	t.thing = String(d.get("thing", ""))
	t.part = String(d.get("part", ""))
	t.has_between = d.get("between") is Vector2
	t.between = d["between"] if t.has_between else Vector2(0.0, 1.0)
	t.jitter = float(d.get("jitter", 0.0))
	t.jitter_rate = float(d.get("jitter_rate", 0.7))
	match t.law:
		"buzz":
			t.rate = float(d.get("rate", 37.0))
			t.buzz_on = float(d.get("on", 1.0))
			t.buzz_off = float(d.get("off", 0.0))
		"track":
			t.rate = float(d.get("rate", Gesture.RATE))
		_:
			t.rate = d.get("rate", 6.0)
			t.on = String(d.get("on", ""))
	t.has_from = d.has("from")
	if t.law == "paint":
		t.has_from = false
		t.loads_from = String(d.get("from", ""))
	else:
		t.from = d.get("from", 0.0)
	t.tick = int(d.get("tick", 0))
	t.hand = String(d.get("hand", ""))
	t.ahead = float(d.get("ahead", 0.0))
	t.phase = float(d.get("phase", 0.0))
	t.settle = float(d.get("settle", 0.0))
	t.has_value = d.has("value")
	t.value = d.get("value", 1.0)
	t.ease = String(d.get("ease", "both"))
	t.has_span = d.get("span") is Vector2
	t.span = d["span"] if t.has_span else Vector2.ZERO
	t.feed = String(d.get("feed", ""))
	t.rest = float(d.get("rest", 0.0))
	t.path = String(d.get("path", ""))
	t.strike = String(d.get("strike", ""))
	t.tex = String(d.get("tex", ""))
	t.draw = String(d.get("draw", ""))
	t.with_pen = String(d.get("with", ""))
	t.text = String(d.get("text", ""))
	t.ink = String(d.get("ink", ""))
	t.elements = PackedStringArray(d.get("paint", []))
	t.rinse = String(d.get("rinse", ""))
	t.dry = String(d.get("dry", ""))
	t.manner = String(d.get("manner", ""))
	t.has_size = d.has("size")
	t.size = float(d.get("size", 6.0))
	if t.law == "aim":
		t.tip = _way_of(d.get("tip"))
		t.grip = _way_of(d.get("grip"))
	else:
		t.tip_angle = float(d.get("tip", 120.0))
	t.roll = d.get("roll", 0.0)
	t.has_to = d.has("to")
	t.to = d.get("to")
	t.by = d.get("by", Vector3.ZERO)
	t.has_turn = d.has("turn")
	t.turn = d.get("turn", Vector3.ZERO)
	t.down = d.get("down") == true
	t.into = String(d.get("into", ""))
	t.has_over = d.has("over")
	t.over = float(d.get("over", 2.0))
	t.sip = float(d.get("sip", 0.15))
	t.drunk = Drink.of(d["drunk"]) if d.has("drunk") else null
	t.ops = d.get("ops", [])
	t.material = String(d.get("material", ""))
	t.grain = float(d.get("grain", 0.3))
	t.count = int(d.get("count", 24))
	t.spread = float(d.get("spread", 1.0))
	t.from_place = String(d.get("from_place", ""))
	t.place = String(d.get("place", ""))
	t.rests = d.get("rests") == true
	t.shake = float(d.get("shake", 0.1))
	t.twist = float(d.get("twist", 0.0))
	t.pos = d.get("pos", PackedVector3Array())
	t.rot = d.get("rot", PackedFloat32Array())
	_way_into(t, d)
	if t.law == "carry":
		t.lift = float(d.get("lift", 6.0))
	t.amount = d.get("amount", 10.0)
	t.ch = String(d.get("_ch", ""))
	t.wi = int(d.get("_wi", -1))
	t.ti = int(d.get("_ti", -1))
	t.gi = int(d.get("_gi", -1))
	return t


## An aim's end [param v] (`{point, ...its way}`) as a way, null for none.
static func _way_of(v: Variant) -> PointWay:
	if not (v is Dictionary):
		return null
	var w := PointWay.new()
	_way_into(w, v as Dictionary)
	return w


## A way's fields read from [param d] into [param w].
static func _way_into(w: PointWay, d: Dictionary) -> void:
	w.point = String(d.get("point", ""))
	w.has_around = d.has("around")
	w.around = d.get("around")
	w.lift = d.get("lift", 0.0)
	w.has_radius = d.get("radius") is Vector2
	w.radius = d["radius"] if w.has_radius else Vector2.ZERO
	w.period = d.get("period", 1.5)
	w.dir = float(d.get("dir", 1.0))
	w.start = float(d.get("start", 0.0))
	w.has_at = d.has("at")
	w.at = d.get("at")
	w.has_rub = d.get("rub") is Dictionary
	w.rub = d["rub"] if w.has_rub else {}
	var ks: Array[PathKey] = []
	for k: Variant in (d.get("keys", []) if d.get("keys") is Array else []):
		ks.append(_key_of(k as Dictionary))
	w.keys = ks
	w.has_press = d.has("press")
	w.press = String(d.get("press", ""))
	w.gap = float(d.get("gap", 0.15))
	w.has_hand_seed = d.has("_hand")
	w.hand_seed = int(d.get("_hand", 0))


## A key in its canonical form ([method Motions.sanitize_law]'s path keys and point keys) as a record.
static func _key_of(d: Dictionary) -> PathKey:
	var k := PathKey.new()
	k.at = float(d.get("at", 0.0))
	k.has_value = d.has("value")
	k.value = d.get("value", 0.0)
	k.has_by = d.has("by")
	k.by = d.get("by", Vector3.ZERO)
	k.has_turn = d.has("turn")
	k.turn = d.get("turn", Vector3.ZERO)
	k.has_place = d.has("place")
	k.place = d.get("place")
	return k


## A track found already on channel [param channel] of thing [param thing_i], under law [param law_name] (a format's part's,
## [method WorkPart.looked]).
static func found(channel: String, thing_i: int, law_name: String) -> ActTrack:
	var t := ActTrack.new()
	t.ch = channel
	t.ti = thing_i
	t.law = law_name
	return t


## The stretch of its act it holds its channel over, 0-1: its `between`, a path's keys, or all of it.
func window() -> Vector2:
	if has_between:
		return between
	if law == "path" and not keys.is_empty():
		return Vector2(keys[0].at, maxf(keys[keys.size() - 1].at, keys[0].at + 0.01))
	return Vector2(0.0, 1.0)


## Its keys, each a copy moved to where [param remap] takes its moment (the keys themselves are shared, never written).
func keys_remapped(remap: Callable) -> Array[PathKey]:
	var out: Array[PathKey] = []
	for k in keys:
		var c := PathKey.new()
		c.at = float(remap.call(k.at))
		c.has_value = k.has_value
		c.value = k.value
		c.has_by = k.has_by
		c.by = k.by
		c.has_turn = k.has_turn
		c.turn = k.turn
		c.has_place = k.has_place
		c.place = k.place
		out.append(c)
	return out


## Whether it poses a thing or a part (its channel's `pose`), as against a joint's or a state's number.
func poses() -> bool:
	return ch.ends_with(":pose")


## A copy of this track, every field its own but the records it shares, which are never written once made (its keys, its ends'
## ways, the track it serves).
func copy() -> ActTrack:
	var t := ActTrack.new()
	t.copy_way(self)
	for p: Dictionary in get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			var v: Variant = get(String(p["name"]))
			if v is Array:
				v = (v as Array).duplicate()
			elif v is Dictionary:
				v = (v as Dictionary).duplicate()
			elif v is PackedInt32Array:
				v = (v as PackedInt32Array).duplicate()
			t.set(String(p["name"]), v)
	return t


## The law as it is written out ([method of]'s inverse, for what leaves: a test, a tool's words): every field that differs
## from a new track's, by its written name.
func to_dict() -> Dictionary:
	var out := {"law": law}
	way_into(out)
	if not state.is_empty():
		out["state"] = state
	if not thing.is_empty():
		out["thing"] = thing
	if not part.is_empty():
		out["part"] = part
	if has_between:
		out["between"] = between
	if jitter > 0.0:
		out["jitter"] = jitter
		out["jitter_rate"] = jitter_rate
	match law:
		"turn", "track", "buzz":
			out["rate"] = rate
	if law == "buzz":
		out["on"] = buzz_on
		out["off"] = buzz_off
		out["shake"] = shake
		out["twist"] = twist
	elif not on.is_empty():
		out["on"] = on
	if has_from:
		out["from"] = from
	if not loads_from.is_empty():
		out["from"] = loads_from
	for k: String in ["hand", "feed", "path", "strike", "tex", "draw", "text", "ink", "rinse", "dry", "manner", "into",
			"material", "from_place", "place"]:
		if not String(get(k)).is_empty():
			out[k] = get(k)
	if not with_pen.is_empty():
		out["with"] = with_pen
	if law == "turn":
		out["tick"] = tick
	if law == "clock":
		out["ahead"] = ahead
	if law == "swing":
		out["amount"] = amount
		out["phase"] = phase
		out["settle"] = settle
		out["period"] = period
	if has_value:
		out["value"] = value
	if law in ["to", "write"]:
		out["ease"] = ease
	if has_span:
		out["span"] = span
	if law == "follow":
		out["rest"] = rest
	if not elements.is_empty():
		out["paint"] = Array(elements)
	if has_size:
		out["size"] = size
	if law == "aim":
		out["tip"] = tip.to_dict() if tip != null else {}
		out["grip"] = grip.to_dict() if grip != null else {}
		out["roll"] = roll
	if law == "pour":
		out["tip"] = tip_angle
	if has_to:
		out["to"] = to
	if law == "carry":
		out["by"] = by
		out["lift"] = lift
	if has_turn:
		out["turn"] = turn
	if down:
		out["down"] = true
	if has_over:
		out["over"] = over
	if law == "drink":
		out["sip"] = sip
	if law == "assemble":
		out["ops"] = ops
	if law == "sprinkle":
		out["grain"] = grain
		out["count"] = count
		out["spread"] = spread
	if rests:
		out["rests"] = true
	if law == "track":
		out["pos"] = pos
		out["rot"] = rot
	if not ch.is_empty():
		out["_ch"] = ch
	if wi >= 0:
		out["_wi"] = wi
	if ti >= 0:
		out["_ti"] = ti
	if gi >= 0:
		out["_gi"] = gi
	return out
