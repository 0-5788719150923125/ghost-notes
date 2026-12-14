extends RefCounted
class_name DealtPile

## DealtPile - the squared pile flat things are taken off the top of ([Dealt]): its slots, each a hair off true; where it stands -
## in the middle until the first is taken, then pushed to its side, and slid on out of the way before the one it would crowd
## ([method at]); and the one on its top as the hand takes it ([method top]).
##
## A thing's face is under, its width along x. [member base] is where it is at the moment being posed: whoever poses it sets that
## ([method at]).
##
## Pure. Test: tests/world/dealt_unit.gd.

const FIELDS := {
	"secs": {"type": "seconds", "default": 0.85, "blurb": "How long it is pushed to its side for, once squared."},
	"high": {"type": "number", "min": 0.0, "max": 0.1, "default": 0.004,
		"blurb": "How far off what it stands on it is meanwhile (meters)."},
	"thick": {"type": "number", "min": 0.00001, "max": 1.0, "default": 0.0004, "blurb": "How thick each lies in it (meters)."},
	"many": {"type": "count", "default": 0, "blurb": "How many it holds where a show does not say."},
	"crowd": {"type": "meters", "default": 0.07, "blurb": "One laid nearer it than this crowds it (meters, edge to edge)..."},
	"asides": {"type": "fraction", "default": 0.75, "blurb": "...and it is then put aside this often."},
	"salt": {"type": "text", "default": "put aside", "blurb": "...as this draws it, with the show's number."},
	"off": {"type": "meters", "default": 0.0007, "blurb": "How far off true each lies in it at most (meters)..."},
	"turned": {"type": "number", "min": 0.0, "max": 180.0, "default": 1.3, "blurb": "...and how far turned (degrees)."},
	"clear": {"type": "pair", "min": 0.0, "max": 10.0, "default": [0.16, 0.2],
		"blurb": "How wide and deep a stretch is kept clear round where it stands (meters)..."},
	"mixed_over": {"type": "pair", "min": 0.0, "max": 10.0, "default": [0.44, 0.28], "blurb": "...and round where it is mixed."},
	"aside": {"type": "seconds", "default": 0.45,
		"blurb": "How long it is slid on out of the way for, done as the one it would crowd is taken."},
	"aside_high": {"type": "number", "min": 0.0, "max": 0.1, "default": 0.003,
		"blurb": "...and how far off it is then (meters)."}}

## How many it holds and how thick each lies in it (meters).
var count := 0
var thick := 0.0004
## Each slot's own small difference (x, z, yaw), the bottom one first.
var off_true: Array = []
## Where it stands before the first is taken, after, and out of the way; and which thing it is put out of the way for (-1: none).
var middle := Vector3.ZERO
var side := Vector3.ZERO
var far := Vector3.ZERO
var aside_for := -1
var base := Vector3.ZERO
var secs := 0.85
var _high := 0.0
var _aside := 0.45
var _aside_high := 0.0


func _init(of_row: Dictionary) -> void:
	secs = float(of_row["secs"])
	thick = float(of_row["thick"])
	_high = float(of_row["high"])
	_aside = float(of_row["aside"])
	_aside_high = float(of_row["aside_high"])


## Where it is at [param t]: pushed from [param from] (INF: nothing is taken) at the pace [param scale], and slid on to be out of
## the way by [param crowded] (INF: never).
func at(t: float, from: float, scale: float, crowded: float) -> Vector3:
	if from == INF:
		return middle
	var u := clampf((t - from) / scale / secs, 0.0, 1.0)
	if u >= 1.0 and aside_for >= 0:
		var v := clampf((t - (crowded - _aside)) / _aside, 0.0, 1.0)
		return side.lerp(far, smoothstep(0.0, 1.0, v)) + Vector3(0.0, sin(PI * v) * _aside_high, 0.0)
	return middle.lerp(side, smoothstep(0.0, 1.0, u)) + Vector3(0.0, sin(PI * u) * _high, 0.0)


func _off(slot: int) -> Vector3:
	return off_true[slot] if slot >= 0 and slot < off_true.size() else Vector3.ZERO


## Slot [param i] at rest.
func rest(i: int) -> Transform3D:
	var j := _off(i)
	return Transform3D(Basis(Vector3.UP, j.z), base + Vector3(j.x, (float(i) + 0.5) * thick, j.y))


## Every slot at rest in the pile's own space: what a chain of laws mixes ([GroupLaws.Chain]).
func slots() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for i in count:
		var xf := rest(i)
		xf.origin -= base
		out.append(xf)
	return out


## The slot on top once [param taken] have been taken off it.
func slot_after(taken: int) -> int:
	return count - 1 - taken


## A thing [param thickness] thick lying on it as its top one, once [param taken] have been taken: in its slot, turned [param yaw]
## in its own plane. [param over]: on top of them all, one that is in no slot.
func top(taken: int, thickness: float, yaw := 0.0, over := false) -> Transform3D:
	var slot := slot_after(taken) + (1 if over else 0)
	var j := _off(slot)
	return Transform3D(Basis(Vector3.UP, j.z + yaw), base + Vector3(j.x, float(slot) * thick + thickness * 0.5, j.y))
