extends RefCounted
class_name UprightCards

## UprightCards - where folded cards ([Creased]) may stand on two leaves hinged along a line, and how tall: a pop-up book's
## pieces, a greeting card's inside, the flats of a paper theater. A card is said by its folds and their turns (`folds`, `turns`,
## `turn`), the crease that stands on its place (`at`), the place (`x` across from the hinge, `z` along it, + toward the viewer)
## and the `height` it asks.
##
## It stands as tall as it asks, or less where its feet would leave the leaves, pass the [member front] or, the leaves shut, its
## folded card would show past them ([method stood]). One sized by hand ([method sized_by_hand]) is held only by its feet: how it
## folds away is the hand's to judge. Cards that keep their sizes to each other are made smaller together ([method together]).
## Cards nobody placed stand on the row's `places`, else evenly from its `far` to its `near` ([method place]).
##
## Its numbers are a row ([constant SCHEMA]), in the leaves' units: a leaf is 1 across. Pure. Test:
## tests/world/upright_cards_unit.gd.

const PLACE := {
	"z": {"type": "number", "required": true, "blurb": "Where its crease stands along the hinge."},
	"height": {"type": "number", "required": true, "blurb": "How tall it stands at most."},
	"panel": {"type": "number", "required": true, "blurb": "How wide each of its two panels is at most."}}
const CARD := {
	"folds": {"type": "list", "of": {"type": "fraction"}, "blurb": "Where it is creased, as shares across it."},
	"turns": {"type": "list", "of": {"type": "degrees"}, "blurb": "How far each panel is turned from facing the viewer."},
	"at": {"type": "whole", "blurb": "The crease that stands on its place: 0 is its left edge."},
	"z": {"type": "number"}, "height": {"type": "number"}, "aspect": {"type": "number"}}
const SCHEMA := {"type": "record", "fields": {
	"fold": {"type": "degrees", "default": 72.0,
		"blurb": "The angle each crease's feet make with the hinge ([method Creased.crease])."},
	"reach": {"type": "number", "default": 0.94, "blurb": "How far across from the hinge a foot may stand."},
	"back": {"type": "number", "default": -0.72, "blurb": "How far along the hinge, away from the viewer, a foot may stand."},
	"front": {"type": "number", "default": 0.72, "blurb": "...and toward the viewer."},
	"shut": {"type": "vec2", "default": [0.98, 0.74], "blurb": "How far across and toward the viewer a folded card may lie."},
	"one": {"type": "map", "fields": CARD, "default": {"folds": [0.5], "turns": [-18.0, 18.0], "at": 1},
		"blurb": "A card that says nothing of how it is folded: a V, its ridge toward the viewer."},
	"scenery": {"type": "map", "fields": CARD,
		"default": {"z": -0.4, "height": 0.5, "folds": [0.5], "turns": [-6.0, 6.0], "at": 1, "aspect": 2.4},
		"blurb": "The card standing behind the rest, whole, its picture cropped to `aspect` wide for each of its tall."},
	"places": {"type": "list", "of": {"type": "list", "of": {"type": "map", "fields": PLACE}}, "default": [],
		"blurb": "Where cards nobody placed stand, by how many there are: the first list for one, the next for two. Farthest back first."},
	"far": {"type": "map", "fields": PLACE, "default": {"z": -0.24, "height": 0.44, "panel": 0.62},
		"blurb": "Where more than those begin, at the back."},
	"near": {"type": "map", "fields": PLACE, "default": {"z": 0.15, "height": 0.24, "panel": 0.34},
		"blurb": "...and end, nearest the viewer."},
	"least": {"type": "number", "default": 0.02, "blurb": "The least a card stands."}}}

var fold := 72.0
var reach := 0.0
var back := 0.0
## How far toward the viewer a foot may stand: the row's, or what its owner says (the words printed under the cards).
var front := 0.0
var shut := Vector2.ZERO
var least := 0.0
## How a card that says nothing is folded, and the one standing behind the rest.
var one: Dictionary = {}
var scenery: Dictionary = {}
var _places: Array = []
var _far: Dictionary = {}
var _near: Dictionary = {}
var _along := 0.0                # a folded card's reach toward the viewer and across, for each of its tall
var _across := 0.0


## A card as it stands: each crease's `feet` (x across, y along the hinge), each crease's place across its picture (`u`), and how
## tall (`height`).
class Stood:
	extends RefCounted
	var feet := PackedVector2Array()
	var u := PackedFloat32Array()
	var height := 0.0


func _init(row: Dictionary = {}) -> void:
	var r: Dictionary = Schema.filled(row, SCHEMA)
	fold = float(r["fold"])
	reach = float(r["reach"])
	back = float(r["back"])
	front = float(r["front"])
	shut = Vector2(float(r["shut"][0]), float(r["shut"][1]))
	least = float(r["least"])
	one = r["one"]
	scenery = r["scenery"]
	_places = r["places"]
	_far = r["far"]
	_near = r["near"]
	_along = sin(deg_to_rad(fold))
	_across = cos(deg_to_rad(fold))


## Card [param card] as it stands, its picture [param aspect] wide for each of its tall.
func stood(card: Dictionary, aspect: float) -> Stood:
	var out := Stood.new()
	out.u = Creased.creases(card.get("folds", []))
	var n := out.u.size() - 1
	# its shape at a height of 1, from the crease on its place
	var shape := Creased.feet(out.u, card.get("turns", []), clampi(int(card.get("at", n / 2)), 0, n),
		float(card.get("turn", 0.0)),
		aspect)
	var origin := Vector2(float(card.get("x", 0.0)), float(card.get("z", 0.0)))
	var h := maxf(float(card.get("height", 0.4)), least)
	var folds_in := not sized_by_hand(card)
	for p in shape:
		if absf(p.x) > 1e-5:
			h = minf(h, (reach - absf(origin.x)) / absf(p.x)) if absf(origin.x) < reach else h
		if p.y < -1e-5:
			h = minf(h, (origin.y - back) / -p.y)
		elif p.y > 1e-5:
			h = minf(h, (front - origin.y) / p.y)
		if folds_in:
			# (shut, a crease lies in its leaf, falling toward the viewer and out)
			h = minf(h, (shut.x - absf(origin.x)) / (absf(p.x) + _across))
			h = minf(h, (shut.y - origin.y) / (p.y + _along) if p.y + _along > 1e-5 else h)
	out.height = maxf(h, least)
	for p in shape:
		out.feet.append(origin + p * out.height)
	return out


## Whether a person set how large [param card] is: its `hand` says a `size` or a `height`.
static func sized_by_hand(card: Dictionary) -> bool:
	var hand: Variant = card.get("hand")
	return hand is Dictionary and ((hand as Dictionary).has("size") or (hand as Dictionary).has("height"))


## What [param card], asking to stand [param ask] tall, asks of the shared fit ([method together]): its ask, or -1 where a person
## placed or sized it by hand - it stands by itself, and never shrinks the rest.
static func shared_ask(card: Dictionary, ask: float) -> float:
	return -1.0 if card.get("hand") is Dictionary else ask


## How tall each of [param cards] stands where it asks a height of its own size ([param asks], -1 for none; [param aspects] their
## pictures' shapes): all as asked, made smaller together by the most any one must be to stand ([method stood]). -1 where one asks
## none.
func together(cards: Array, asks: PackedFloat32Array, aspects: PackedFloat32Array) -> PackedFloat32Array:
	var fit := 1.0
	for i in cards.size():
		if asks[i] > 0.0:
			fit = minf(fit, stood((cards[i] as Dictionary).merged({"height": asks[i]}, true), aspects[i]).height / asks[i])
	var out := PackedFloat32Array()
	for a in asks:
		out.append(a * fit if a > 0.0 else -1.0)
	return out


## Where card [param i] of [param n] stands when nothing says: `{z, height}`, the farthest back first, its picture [param aspect]
## wide for each of its tall.
func place(i: int, n: int, aspect: float) -> Dictionary:
	var at := _far
	var to := _near
	var k := float(i) / float(maxi(n - 1, 1))
	if n >= 1 and n <= _places.size():
		at = (_places[n - 1] as Array)[i]
		to = at
	return {"z": lerpf(float(at["z"]), float(to["z"]), k), "height": minf(lerpf(float(at["height"]), float(to["height"]), k),
		2.0 * lerpf(float(at["panel"]), float(to["panel"]), k) / maxf(aspect, 0.1))}
