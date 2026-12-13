extends "res://tests/unit_ok_case.gd"

## ruled_fill_unit - things written down a ruled page ([RuledFill]) on a recipe card: small, its rules wide apart, its own room at
## the head - lines a hand writes, a fraction TeX set, a drawing, a cross-out and points at what was written.
##
## - Everything written stands on a rule, under what is over it, and none runs off the card's foot: the card is turned there.
## - A paragraph's first line has a rule left empty over it (control: a line in it has none); a line going on (`cont`) is on the
##   rule of the one before.
## - A drawing is centered, no wider than its column, and takes the lines written of it onto its card where they would not fit
##   (`keep`; control: with none it stays where it is).
## - A cross-out is of the last thing written and on its card, though another has been turned to; a point finds what it names, or
##   the part of a formula it names (control: a name nothing has finds none).
## - `stands` off, a drawing hangs right under what is over it, on no rule.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=ruled_fill_unit`)

const CARD := {"label": "Recipe card", "blurb": "A card for a kitchen's box, ruled.", "size": [0.127, 0.0762],
	"px": [1000.0, 600.0], "rule": 60.0, "first_rule": 120.0, "left": 60.0, "indent": 120.0, "right": 60.0, "foot": 40.0,
		"thick": 0.0003}
const PIE := "<svg viewBox=\"0 0 200 100\"><circle id=\"crust\"/></svg>"

var _card := Pad.Page.of(CARD)


func _init() -> void:
	var lines := [_line("flour", true), _line("butter", false), _line("salt", true), _line("beside", false, 300.0)]
	var laid := RuledFill.new(_card).lay(lines, {})
	_ok(_y(laid, 1) == _y(laid, 0) + _card.rule and _y(laid, 2) == _y(laid, 1) + _card.rule * 2.0 and _y(laid, 3) == _y(laid, 2)
		and (laid[3]["at"] as Vector2).x == _card.left + 300.0,
		"a paragraph a rule apart, a line of it not, one going on beside (%s)" % [laid.map(func(a: Dictionary) -> Vector2: return a["at"])])
	var many: Array = []
	for i in 20:
		many.append(_line("step %d" % i, i % 3 == 0))
	many.append({"kind": "strike", "id": ""})
	var out := RuledFill.new(_card, {"head": 1}).lay(many, {})
	var ruled := true
	var turns := 0
	for i in 20:
		var at: Vector2 = out[i]["at"]
		ruled = ruled and is_zero_approx(fposmod(at.y - _card.first, _card.rule)) and at.y + Handwriting.descent_px() <= 560.0
		if bool(out[i]["turn"]):
			turns += 1
			ruled = ruled and at.y == _card.first + _card.rule and int(out[i]["page"]) == int(out[i - 1]["page"]) + 1
	_ok(ruled and turns >= 3 and int(out[20]["of"]) == 19 and int(out[20]["page"]) == int(out[19]["page"]),
		"every line on a rule and over the foot, the card turned %d times, a rule left at its head, the last line struck" % turns)
	_drawn()
	_named()
	print("ruled_fill_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


func _drawn() -> void:
	var sizes := {"pie": {"w": 100.0, "h": 60.0, "d": 0.0}}
	var pie := {"kind": "draw", "id": "pie", "tex": PIE}
	var kept := pie.duplicate()
	kept["keep"] = 3
	var first := [_line("flour", true), _line("butter", false)]
	var stays := RuledFill.new(_card).lay(first + [pie], sizes)[2] as Dictionary
	var goes := RuledFill.new(_card, {"settle": 1.5}).lay(first + [kept], sizes)[2] as Dictionary
	var at: Vector2 = stays["at"]
	_ok(int(stays["page"]) == 0 and int(goes["page"]) == 1 and float(goes["settle"]) == 1.5 and not stays.has("settle"),
		"a drawing goes over to keep its lines with it (control: with none, it stays)")
	_ok(is_equal_approx(at.x + float(stays["w"]) * 0.5, (_card.left + _card.px.x - _card.right) * 0.5)
		and is_zero_approx(fposmod(at.y - _card.first, _card.rule)), "across the middle, its foot on a rule (%s)" % at)
	var hung := RuledFill.new(_card, {"stands": false}).lay(first + [pie], sizes)[2] as Dictionary
	_ok(not is_zero_approx(fposmod((hung["at"] as Vector2).y - _card.first, _card.rule)), "...or hung under what is over it")
	var wide := RuledFill.new(_card).lay([{"kind": "draw", "id": "pie", "tex": PIE}],
		{"pie": {"w": 900.0, "h": 60.0}})[0] as Dictionary
	_ok(is_equal_approx(float(wide["w"]), _card.room(_card.left)) and float(wide["k"]) < 1.0, "no wider than its column")


func _named() -> void:
	var out := RuledFill.new(_card).lay([{"kind": "pad", "id": "a", "tex": "\\frac{1}{\\pin{cups}{2}}", "name": "Half"},
		{"kind": "draw", "id": "b", "tex": PIE}, {"kind": "point", "target": "half"}, {"kind": "point", "target": "cups"},
		{"kind": "point", "target": "crust"}, {"kind": "point", "target": "spoon"}], {})
	_ok(int(out[2]["of"]) == 0 and int(out[3]["of"]) == 0 and String(out[3]["part"]) == "cups" and int(out[4]["of"]) == 1
		and int(out[5]["of"]) == -1, "a point finds a thing by its name or its part's (control: none has that name)")


static func _line(text: String, para: bool, beside := 0.0) -> Dictionary:
	return {"kind": "pad-text", "id": text, "w_pt": 60.0, "para": para, "cont": beside > 0.0, "cont_x": beside}


static func _y(laid: Array, i: int) -> float:
	return (laid[i]["at"] as Vector2).y
