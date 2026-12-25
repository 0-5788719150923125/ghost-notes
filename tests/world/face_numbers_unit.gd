extends "res://tests/unit_ok_case.gd"

## face_numbers_unit - a head's face against a sheet's face as a designer marks it (FigureCompare.face_numbers, the designer's
## `face`): the plain head (the form head) and the same form at other measures.
##
##   a unit of tests/world/figures_units_check.gd (`-- --only=face_numbers_unit`)
##
## - ITS OWN FACE READS AS ITSELF: marks laid off the head's own measures and widths at any scale give each mark within 0.1 mm
##   of the head's, and the measures to match as the head has them.
## - WRITTEN, ITS MEASURES MATCH: against another head's marks (a longer chin, a higher crown, a broader skull and jaw), the
##   measures it gives, written into the head, bring every mark within 3 mm of the sheet's.
## - MARKS OUT OF ORDER are refused.
## - CONTROL: the head as it stands is more than 5 mm off the other head's marks.
##
## Group: figures

const OWN := 0.01
const MATCH := 0.3
const OFF := 0.5


func _initialize() -> void:
	print("face_numbers_unit")
	var plain := _head(FigureLibrary.plain(), {})
	var own := FigureCompare.face_numbers(plain["piece"], plain["drawn"], plain["rest"], _marks(plain, 7.3, 40.0))
	_ok(not own.has("error"), "the plain head's own marks read")
	var worst := _worst(own)
	_ok(worst < OWN, "its own face reads as itself: %.3f mm off at most" % (worst * 10.0))
	var m := FigureForm.measures_of(plain["piece"] as Dictionary)
	var drift := 0.0
	for k: Variant in own.get("measures", {}):
		drift = maxf(drift, absf(float(own["measures"][k]) - float(m[k])))
	_ok(drift < OWN * 2.0, "the measures to match are its own: %.3f cm off at most" % drift)
	var other := _head(FigureLibrary.plain(), {"chin_drop": 13.0, "crown": 10.6, "skull_width": 15.4, "jaw_width": 11.2})
	var marks := _marks(other, 4.1, 12.0)
	var before := FigureCompare.face_numbers(plain["piece"], plain["drawn"], plain["rest"], marks)
	var off := _worst(before)
	_ok(off > OFF, "CONTROL: the plain head against the other head's marks, %.1f mm off" % (off * 10.0))
	var fitted := _head(FigureLibrary.plain(), before["measures"] as Dictionary)
	var after := FigureCompare.face_numbers(fitted["piece"], fitted["drawn"], fitted["rest"], marks)
	var left := _worst(after)
	_ok(left < MATCH, "its measures written, %.2f mm off the other head's marks at most (was %.1f)" % [left * 10.0,
		off * 10.0])
	var wrong := marks.duplicate()
	wrong["mouth"] = float(marks["chin"]) + 5.0
	_ok(String(FigureCompare.face_numbers(plain["piece"], plain["drawn"], plain["rest"], wrong).get("error", "")) == "order",
		"marks out of order are refused")
	quit(1 if _fails > 0 else 0)


# The head of figure [param spec] with its measures set to [param measures]: `{piece, drawn, rest}` (as written, as drawn).
func _head(spec: Dictionary, measures: Dictionary) -> Dictionary:
	var out := spec.duplicate(true)
	for p: Dictionary in out["pieces"]:
		if String(p.get("name", "")) == "head":
			var own: Dictionary = p.get("measures", {}) if p.get("measures") is Dictionary else {}
			own.merge(measures, true)
			p["measures"] = own
	var made := FigureForm.expanded(out)
	var got := {"rest": FigureBody.rest_of(made["joints"] as Dictionary)}
	for p: Dictionary in out["pieces"]:
		if String(p.get("name", "")) == "head":
			got["piece"] = p
	for p: Dictionary in made["pieces"]:
		if String(p.get("name", "")) == "head":
			got["drawn"] = p
	return got


# Marks laid off [param head] itself as a designer would read them off a picture of it [param scale] pixels to the centimeter,
# its crown [param top] pixels down: its measures for heights, its field's width at the eyes and the mouth.
func _marks(head: Dictionary, scale: float, top: float) -> Dictionary:
	var m := FigureForm.measures_of(head["piece"] as Dictionary)
	var drawn: Dictionary = head["drawn"]
	var f := Props.field_of(FigureParts.strokes_of(drawn), bool(drawn.get("mirror", false)))
	var eye_y := ((head["rest"] as Dictionary)["eye_l"] as Vector3).y
	var eyes := top + float(m["crown"]) * scale
	return {"crown": top, "eyes": eyes, "mouth": eyes + float(m["mouth_drop"]) * scale,
		"chin": eyes + float(m["chin_drop"]) * scale, "eyes_wide": FigureCompare.wide_at(f, eye_y) * scale,
		"mouth_wide": FigureCompare.wide_at(f, eye_y - float(m["mouth_drop"])) * scale}


# How far (centimeters) the farthest of [param got]'s marks is from the head's own.
func _worst(got: Dictionary) -> float:
	var out := 0.0
	var sheet: Dictionary = got.get("sheet", {})
	var head: Dictionary = got.get("head", {})
	for k: Variant in sheet:
		out = maxf(out, absf(float(sheet[k]) - float(head.get(k, 0.0))))
	return out
