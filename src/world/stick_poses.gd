extends RefCounted
class_name StickPoses

## StickPoses - what a hand does with a stick it works with, besides its work: takes it up from where it lies and puts it down
## there ([method lifted]), turns it over and taps something with its other end ([method tapping]), and holds its point up to an
## eye ([method shown]). How high, how long and how far over are a row ([constant SCHEMA]). A pen, a brush, a pointer, a baton:
## the stick stands with its point at its origin and its body up along +Y ([method Pen.frame]), [member long] from end to end.
##
## Each is a pure function of where the stick is at either end of it and how far through it is, so a seek lands where it was.
##
## Test: tests/world/stick_poses_unit.gd, tests/legacy/bespoke/letter_check.gd (a letter's pen).

const TAKE := {"type": "record", "fields": {
	"secs": {"type": "number", "min": 0.05, "max": 60.0, "default": 2.2,
		"blurb": "How long it takes to be picked up, from lying down to its work, or put down (seconds)."},
	"after": {"type": "number", "min": 0.0, "max": 60.0, "default": 1.0,
		"blurb": "It is put down this long after its last work is done: its point settles where it stopped first (seconds)."},
	"grip": {"type": "number", "min": 0.0, "max": 5.0, "default": 0.05,
		"blurb": "Where the fingers hold it, up from its point (meters)."},
	"turn": {"type": "number", "min": 0.01, "max": 1.0, "default": 0.45,
		"blurb": "The share of the way over which it is turned up into the hand."},
	"carry": {"type": "number", "min": 0.0, "max": 0.99, "default": 0.25,
		"blurb": "The share of it over which it is raised alone, before it is carried."},
	"arc": {"type": "number", "min": 0.0, "max": 5.0, "default": 0.05,
		"blurb": "How high its grip arcs over what is between (meters)."}}}
const TAP := {"type": "record", "fields": {
	"flip": {"type": "number", "min": 0.0, "max": 60.0, "default": 0.55,
		"blurb": "How long it takes to be turned over, and back (seconds)."},
	"times": {"type": "whole", "min": 0, "max": 50, "default": 3, "blurb": "How many taps."},
	"rise": {"type": "number", "min": 0.0, "max": 5.0, "default": 0.016, "blurb": "How high it lifts between them (meters)."},
	"lean": {"type": "list", "of": {"type": "number"}, "default": [0.32, 0.86, 0.4],
		"blurb": "How it leans upside down, from what is tapped to its point: right, up, toward the hand."}}}
const SHOW := {"type": "record", "fields": {
	"rise": {"type": "number", "min": 0.0, "max": 5.0, "default": 0.2,
		"blurb": "How high its point is held over what is looked at (meters)."},
	"off": {"type": "number", "min": 0.0, "max": 3.0, "default": 0.3,
		"blurb": "How far it is turned off the eye's own line, so its body is seen behind its point."},
	"ease": {"type": "number", "min": 0.0, "max": 60.0, "default": 0.7,
		"blurb": "How long it takes to get there and back (seconds)."},
	"hold": {"type": "number", "min": 0.0, "max": 60.0, "default": 1.0,
		"blurb": "How long it is held past what it is held up for (seconds)."}}}
const SCHEMA := {"type": "record", "fields": {
	"take": {"type": "record", "fields": TAKE["fields"], "default": {}, "blurb": "How it is taken up and put down."},
	"tap": {"type": "record", "fields": TAP["fields"], "default": {}, "blurb": "How it taps."},
	"show": {"type": "record", "fields": SHOW["fields"], "default": {}, "blurb": "How it is held up to an eye."}}}

## How long the stick is, point to end (meters).
var long := Pen.TOP
## Taking it up: how long, and how long after its work it is put down (seconds).
var take_secs := 2.2
var put_after := 1.0
## Tapping: how long turned over (seconds), and how many taps.
var flip := 0.55
var times := 3
## Held up to an eye: how long to get there and back, and held past its time (seconds).
var show_ease := 0.7
var show_hold := 1.0

var _take := {}
var _tap := {}
var _show := {}


func _init(row: Dictionary = {}) -> void:
	_take = Schema.filled(row.get("take", {}), TAKE)
	_tap = Schema.filled(row.get("tap", {}), TAP)
	_show = Schema.filled(row.get("show", {}), SHOW)
	take_secs = float(_take["secs"])
	put_after = float(_take["after"])
	flip = float(_tap["flip"])
	times = int(_tap["times"])
	show_ease = float(_show["ease"])
	show_hold = float(_show["hold"])


## The stick [param u] of the way from where it lies ([param lying], at 0) to its work ([param held], at 1): held by its grip,
## raised and turned up into the hand, carried over in an arc and brought down. Put down, it goes the same way back.
func lifted(lying: Transform3D, held: Transform3D, u: float) -> Transform3D:
	if u <= 0.0:
		return lying
	var grip := float(_take["grip"])
	var carry := float(_take["carry"])
	var turned := Basis(lying.basis.get_rotation_quaternion().slerp(held.basis.get_rotation_quaternion(),
		Ease.smooth((u - 0.05) / float(_take["turn"]))))
	var at := (lying.origin + lying.basis.y * grip).lerp(held.origin + held.basis.y * grip,
		Ease.smooth((u - carry) / (1.0 - carry)))
	at.y += float(_take["arc"]) * Ease.smooth(u / 0.4) * (1.0 - Ease.smooth((u - 0.55) / 0.45))
	return Transform3D(turned, at - turned.y * grip)


## The stick upside down over [param spot], its far end brought down on it as many times as the row says: [param since] seconds
## into a tapping [param secs] long, its turning over and back at either end of it.
func tapping(spot: Vector3, since: float, secs: float) -> Transform3D:
	var v := clampf((since - flip) / maxf(secs - 2.0 * flip, 0.1), 0.0, 1.0) * float(times)
	var h := float(_tap["rise"]) * pow(absf(cos(PI * v)), 0.6)
	var lean: Array = _tap["lean"]
	var up := Vector3(float(lean[0]), float(lean[1]), float(lean[2])).normalized()
	return Pen.frame(spot + Vector3.UP * h + up * long, -up)


## Its point held up over [param at] and turned to [param eye], its body behind it, a little off the line so it reads as what it
## is.
func shown(at: Vector3, eye: Vector3) -> Transform3D:
	var point := at + Vector3.UP * float(_show["rise"])
	var to_eye := (eye - point).normalized()
	var off := float(_show["off"])
	return Pen.frame(point, (-to_eye + Vector3(off, off * 0.4, -off * 0.6)).normalized())


## How far into a pose held from [param t0] to [param t1] the stick is at [param now], eased in and out over [param ease] seconds
## inside it (0 at either end, 1 between).
static func into(now: float, t0: float, t1: float, ease: float) -> float:
	var f := minf(clampf((now - t0) / maxf(ease, 0.001), 0.0, 1.0), clampf((t1 - now) / maxf(ease, 0.001), 0.0, 1.0))
	return f * f * (3.0 - 2.0 * f)
