extends "res://tests/unit_ok_case.gd"

## figure_face_unit - what moves on a 3D figure's face ([FigureFace]): its shapes, its lids, its jaw and where its eyes look, on a
## face written here.
##
##   a unit of tests/world/figures_units_check.gd (`-- --only=figure_face_unit`)
##
## - A SIDED SHAPE IS TWO: `sides` makes `NameLeft` as written and `NameRight` mirrored across x; `mirror` makes one shape that
##   moves both sides (CONTROL: a shape with neither stays one, on one side).
## - A MOVE IS SOFT: a point at its middle goes the whole way, one halfway out a share of it, one past its reach not at all.
## - A LID SHUTS DOWN: shut turns it further down than open, and narrowed further than open but less than shut.
## - JAW OPEN TURNS THE JAW by the face's `jaw.open` at its fullest; the other names are weights, held to 0..1, and the lid
##   channels are the lids' (CONTROL: no jawOpen leaves the jaw where it is).
## - AN EYE TURNS NO FURTHER THAN ITS SOCKET: a target far to the side is looked at no more than its most.
## - AN EYE AS ITS NUMBERS SAY ([method FigureFace.ball]): `pupil_r` 0 draws no pupil and `ring` 0 an iris of one color to its
##   edge; its iris is what glows (alpha 0), its white not; `glow` is held to its range (CONTROL: at the defaults a pupil is
##   drawn and the iris darkens toward its edge).
## - A MOUTH SAYS ITS WORDS ([method FigureFace.phones_of], [method FigureFace.spoken]): timed at an even pace with a pause at a
##   comma; an M shuts the lips and an A opens the jaw; speaking, the mouth is the speech's and the brows the face's own, its
##   own smile back once the words end (CONTROL: saying nothing leaves the face as it is).
##
## Group: figures

const FACE := {"jaw": {"open": 20.0}, "lids": {"open": 0.25},
	"shapes": {"mouthSmile": {"sides": true, "moves": [{"at": [2, 150, 9], "r": 2, "move": [0.5, 0.6, 0]}]},
		"browInnerUp": {"mirror": true, "moves": [{"at": [1.5, 160, 9], "r": 1.5, "move": [0, 0.5, 0]}]},
		"cheekPuff": {"moves": [{"at": [3, 152, 8], "r": 2, "move": [0.4, 0, 0.3]}]}}}


func _init() -> void:
	var shapes := FigureFace.shapes_of(FACE)
	var l: Array = shapes.get("mouthSmileLeft", [])
	var r: Array = shapes.get("mouthSmileRight", [])
	_ok(not shapes.has("mouthSmile") and l.size() == 1 and r.size() == 1
		and ((l[0] as Dictionary)["at"] as Vector3).x == 2.0 and ((r[0] as Dictionary)["at"] as Vector3).x == -2.0
		and ((r[0] as Dictionary)["move"] as Vector3).x == -0.5, "a sided shape is a left as written and a right mirrored")
	_ok((shapes.get("browInnerUp", []) as Array).size() == 2, "a mirrored shape moves both sides")
	_ok((shapes.get("cheekPuff", []) as Array).size() == 1, "CONTROL: a shape neither sided nor mirrored stays on one side")

	var m: Array = [{"at": Vector3.ZERO, "r": 2.0, "move": Vector3(0, 1, 0)}]
	var got := FigureFace.shaped(PackedVector3Array([Vector3.ZERO, Vector3(1, 0, 0), Vector3(3, 0, 0)]), m)
	_ok(is_equal_approx(got[0].y, 1.0) and got[1].y > 0.4 and got[1].y < 0.7 and got[2].y == 0.0,
		"a move is soft: whole at its middle (%.2f), a share halfway (%.2f), none past its reach (%.2f)" % [got[0].y, got[1].y,
			got[2].y])

	var open := FigureFace.lid_turn(FACE, 1.0).get_angle()
	var shut := FigureFace.lid_turn(FACE, 0.0).get_angle()
	var narrow := FigureFace.lid_turn(FACE, 1.0, 1.0).get_angle()
	_ok(shut > open and narrow > open and narrow < shut, "a lid shuts down: open %.2f, narrowed %.2f, shut %.2f" % [open, narrow,
		shut])

	var t := FigureFace.face_turns(FACE, {"jawOpen": 1.0, "mouthSmileLeft": 1.4, FigureTake.LIDS: 0.0})
	var turns: Dictionary = t[0]
	var weights: Dictionary = t[1]
	_ok(absf(rad_to_deg((turns["jaw"] as Quaternion).get_angle()) - 20.0) < 0.01 and float(weights["mouthSmileLeft"]) == 1.0
		and not weights.has("jawOpen") and not weights.has(FigureTake.LIDS)
		and is_equal_approx((turns["lid_l"] as Quaternion).get_angle(), shut),
		"jawOpen turns the jaw its most, a weight is held to 1, the lid channel shuts the lids")
	var still := FigureFace.face_turns(FACE, {"mouthSmileLeft": 0.5})
	_ok(((still[0] as Dictionary)["jaw"] as Quaternion).get_angle() < 0.0001, "CONTROL: no jawOpen leaves the jaw where it is")

	var q := FigureFace.look(Basis.IDENTITY, Vector3.ZERO, Vector3(100, 0, 0.1), 0.6)
	_ok(absf(q.get_angle() - 0.6) < 0.01, "an eye turns no further than its socket (%.2f)" % q.get_angle())

	var bare := _eye({"iris": "#ffffff", "iris_r": 0.8, "pupil_r": 0.0, "ring": 0.0, "white": "#f2d98e"})
	_ok(int(bare["iris"]) > 20 and int(bare["dark"]) == 0 and int(bare["off"]) == 0 and int(bare["white_glows"]) == 0,
		"pupil_r 0 and ring 0: an iris of one color, no pupil (%d of %d off its color, %d dark), the white not glowing" % [
			bare["off"], bare["iris"], bare["dark"]])
	var said := _eye({"iris": "#ffffff", "iris_r": 0.8})
	_ok(int(said["dark"]) > 0 and int(said["off"]) > int(said["dark"]),
		"CONTROL: at the defaults a pupil is drawn (%d) and the iris darkens toward its edge (%d off its color)" % [said["dark"],
			said["off"]])
	_ok(FigureFace.glow_of({"eyes": {"glow": 1.5}}) == 1.5 and FigureFace.glow_of({"eyes": {"glow": 99}}) == FigureFace.GLOW_MOST
		and FigureFace.glow_of({"eyes": {"glow": "bright"}}) == 0.0 and FigureFace.glow_of({}) == 0.0,
		"an eye's glow is held to its range, none where it says none")
	var phones := FigureFace.phones_of("mama, papa")
	var vowel := 0.0
	var gap := 0.0
	for i in phones.size():
		var p: Dictionary = phones[i]
		if String((Phonemes.TABLE.get(String(p["p"]), {}) as Dictionary).get("type", "")) == "vowel":
			vowel = float(p["t1"]) - float(p["t0"])
		if i > 0:
			gap = maxf(gap, float(p["t0"]) - float((phones[i - 1] as Dictionary)["t1"]))
	_ok(phones.size() == 8 and is_equal_approx(vowel, float(FigureFace.SAID["vowel"]))
		and is_equal_approx(gap, float(FigureFace.SAID["comma"])), "words are timed at an even pace, a pause after the comma (%s)"
		% [phones.map(func(p: Dictionary) -> String: return String(p["p"]))])
	var line := Visemes.timeline(phones)
	var m_at := (float((phones[0] as Dictionary)["t0"]) + float((phones[0] as Dictionary)["t1"])) * 0.5
	var a_at := (float((phones[1] as Dictionary)["t0"]) + float((phones[1] as Dictionary)["t1"])) * 0.5
	var on_m: Dictionary = FigureFace.mouth_at(m_at, line)["shapes"]
	var on_a: Dictionary = FigureFace.mouth_at(a_at, line)["shapes"]
	_ok(float(on_m.get("mouthClose", 0.0)) > float(on_a.get("mouthClose", 0.0)) and float(on_a["jawOpen"])
		> float(on_m["jawOpen"])
		+ 0.2, "an M shuts the lips, an A opens the jaw (jaw %.2f on the M, %.2f on the A)" % [float(on_m["jawOpen"]),
			float(on_a["jawOpen"])])
	var smiling := {"mouthSmileLeft": 0.8, "browInnerUp": 0.5}
	var talking := FigureFace.spoken(smiling, a_at, line)
	var after := FigureFace.spoken(smiling, float((line[-1] as Dictionary)["t1"]) + 2.0, line)
	_ok(float(talking["mouthSmileLeft"]) < 0.4 and float(talking["browInnerUp"]) == 0.5 and float(talking["jawOpen"]) > 0.3,
		"speaking, the mouth is the speech's and the brows the face's own")
	_ok(absf(float(after["mouthSmileLeft"]) - 0.8) < 0.05 and float(after.get("jawOpen", 0.0)) < 0.05,
		"after the words the face's own smile is back (%.2f)" % float(after["mouthSmileLeft"]))
	_ok(FigureFace.spoken(smiling, a_at, []) == smiling, "CONTROL: saying nothing leaves the face as it is")
	quit(1 if _fails > 0 else 0)


# An eyeball of [param eyes] counted: its iris's points (alpha 0), how many of them are dark (a pupil) or off the iris's color,
# and how many of the white's glow.
func _eye(eyes: Dictionary) -> Dictionary:
	var colors: PackedColorArray = FigureFace.ball({"eyes": eyes}, Vector3.ZERO)["colors"]
	var iris := Color(String(eyes["iris"]))
	var out := {"iris": 0, "dark": 0, "off": 0, "white_glows": 0}
	for c in colors:
		if c.a > 0.5:
			continue
		out["iris"] = int(out["iris"]) + 1
		if c.v < 0.2:
			out["dark"] = int(out["dark"]) + 1
		if not Color(c.r, c.g, c.b).is_equal_approx(iris):
			out["off"] = int(out["off"]) + 1
	var white := Color(String(eyes.get("white", "#f4efe8")))
	for c in colors:
		if Color(c.r, c.g, c.b).is_equal_approx(white) and c.a < 0.5:
			out["white_glows"] = int(out["white_glows"]) + 1
	return out
