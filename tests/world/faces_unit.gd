extends "res://tests/unit_ok_case.gd"

## faces_unit - a face as rows and one hook ([Faces]), without a renderer. It holds:
##
## - a face of every layer kind, two states and a body is not refused, and its shader's source declares each state by name
##   from `st` in order and holds the body where the plain one was (control: a face with no body keeps the plain one);
## - refused, with why: more layers or states than a face has, a state named as what the hook is handed, a state named
##   twice, a layer of no kind, and a body that reads the clock (control: the same body reading `t` is not).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=faces_unit`)

const FACE := {"size": [128, 64], "states": ["lamp", "hour"],
	"layers": [{"kind": "words", "text": "ON AIR", "at": [0.1, 0.2], "span": [0.8, 0.5], "font": "sign"},
		{"kind": "grid", "text": "0123\n4567", "cells": [4, 2], "color": "#ffcc00"},
		{"kind": "picture", "image": "res://docs/showcase.webp", "span": [0.25, 0.5]}],
	"drawn": "vec4 c = layer(0, uv);\nreturn vec4(mix(vec3(lamp, 0.0, hour), c.rgb, c.a), 1.0);"}


func _initialize() -> void:
	print("faces_unit")
	_ok(Faces.why_not(FACE).is_empty(),
		"a face of every layer kind, two states and a body is not refused (%s)" % Faces.why_not(FACE))
	var src := Faces.source(FACE)
	var a := src.find("float lamp = st[0];")
	var b := src.find("float hour = st[1];")
	var body := src.find("return vec4(mix(vec3(lamp")
	_ok(a >= 0 and b > a and body > b and not src.contains("// OWN FACE"),
		"its source declares each state by name in order, then holds the body where the plain one was")
	var plain := FACE.duplicate()
	plain.erase("drawn")
	_ok(Faces.source(plain).contains("// OWN FACE"), "control: a face with no body keeps the plain one")

	var bad := {}
	var five := FACE.duplicate()
	five["layers"] = [FACE["layers"][0], FACE["layers"][0], FACE["layers"][0], FACE["layers"][0], FACE["layers"][0]]
	bad["five layers"] = five
	var nine := FACE.duplicate()
	nine["states"] = ["a", "b", "c", "d", "e", "f", "g", "h", "i"]
	bad["nine states"] = nine
	var handed := FACE.duplicate()
	handed["states"] = ["uv"]
	bad["a state named uv"] = handed
	var twice := FACE.duplicate()
	twice["states"] = ["lamp", "lamp"]
	bad["a state named twice"] = twice
	var kindless := FACE.duplicate()
	kindless["layers"] = [{"kind": "hologram"}]
	bad["a layer of no kind"] = kindless
	var clock := FACE.duplicate()
	clock["drawn"] = "return vec4(vec3(fract(TIME)), 1.0);"
	bad["a body reading the clock"] = clock
	var through := PackedStringArray()
	for k: String in bad:
		if Faces.why_not(bad[k]).is_empty():
			through.append(k)
	_ok(through.is_empty(),
		"refused with why: %s (let through: %s)" % [", ".join(PackedStringArray(bad.keys())), ", ".join(through)])
	var by_t := FACE.duplicate()
	by_t["drawn"] = "return vec4(vec3(fract(t)), 1.0);"
	_ok(Faces.why_not(by_t).is_empty(), "control: the same body reading the show time handed is not refused")
	quit(1 if _fails > 0 else 0)
