extends "res://tests/unit_ok_case.gd"

## open_make_unit - a hinged thing's make measured to be worked lying open ([OpenMake]), the panel of its case
## ([HingedCase.panel]) and a light as a row ([LitRow]): a folding backgammon board, its parts called what its own row calls them.
##
## - The half that stays is as wide as asked, its top at the floor and its left edge the fold; the half that turns and what lies
##   on it go over, what stays does not.
## - Each filling is made a block of the size asked; a face is where it was written, as large as the frame makes it.
## - Its panel wears the strip that wraps its boards, as long as they are and as wide as asked (control: told another row's names,
##   it is nothing that folds).
## - A light's row stands a spot aimed at what it says, casting only where it says how soft.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=open_make_unit`)

const FOLDS := {"stays": "home", "turns": "outer", "fills": ["tray left", "tray right"], "spine": "hinge"}
const BOARD := {"name": "a backgammon board", "parts": [
	{"shape": "box", "name": "home", "at": [12.0, 0.0, 0.0], "size": [24.0, 2.0, 40.0], "material": "wood"},
	{"shape": "box", "name": "outer", "at": [-12.0, 0.0, 0.0], "size": [24.0, 2.0, 40.0], "material": "wood"},
	{"shape": "box", "name": "tray right", "at": [12.0, 2.0, 0.0], "size": [20.0, 1.0, 36.0], "material": "felt"},
	{"shape": "box", "name": "tray left", "at": [-12.0, 2.0, 0.0], "size": [20.0, 1.0, 36.0], "material": "felt"},
	{"shape": "box", "name": "strap", "at": [0.0, -0.1, 0.0], "size": [0.04, 0.1, 40.0], "material": "leather"}]}
const MATERIALS := {"wood": {"color": "#805030"}, "felt": {"color": "#106030"}, "leather": {"color": "#c02020"}}


func _init() -> void:
	var safe := Props.sanitize({"things": [BOARD], "materials": MATERIALS}, ["#888888"])
	var b := Props.build((safe["things"] as Array)[0], safe["materials"], 1)
	var board := OpenMake.of(b, FOLDS, 2.0, 0.3, Vector3(1.0, 0.5, 1.5))
	_ok(board != null and absf(board.back.size.x - 2.0) < 1e-3 and absf(board.back.position.x) < 1e-3
		and absf(board.back.end.y - 0.3) < 1e-3,
		"the half that stays, as wide as asked, its top at the floor (%s)" % (board.back if board != null else AABB()))
	var went := 0
	for piece in board.turns:
		went += int((piece.xf * (piece.node as MeshInstance3D).get_aabb()).end.x < 0.01)
	_ok(went == board.turns.size() and went > 0 and board.front.end.x < 1e-3 and board.spine == null,
		"what lies left goes over (%d)" % went)
	var sizes := board.fills.map(func(f: OpenMake.Piece) -> Vector3: return (f.xf * InSpace.box(f.node, f.node)).size)
	_ok(sizes.size() == 2 and (sizes[0] as Vector3).distance_to(Vector3(1.0, 0.5, 1.5)) < 1e-3,
		"each tray a block of the size asked (%s)" % [sizes])
	var panel := HingedCase.panel({"thing": BOARD, "materials": MATERIALS}, FOLDS, board.back, board.unit, 0.5, 3)
	var box := panel.xf * InSpace.box(panel.node, panel.node)
	_ok(absf(box.size.z - board.back.size.z) < 1e-3 and absf(box.size.x - (0.5 + panel.thick)) < 0.06,
		"its panel as long as it is (%s)" % box)
	_ok(String(HingedCase._cloth_of(BOARD["parts"], FOLDS).get("material", "")) == "leather", "in the strap's leather")
	_ok(OpenMake.of(b, PropMakes.BOOK_FOLDS, 2.0, 0.3, Vector3.ONE) == null, "control: told a book's names, nothing that folds")
	panel.node.free()
	(b["node"] as Node).free()
	var root := Node3D.new()
	var spot := LitRow.stand(root, {"at": [0.0, 2.0, 0.0], "aim": [0.0, 2.0, -5.0], "angle": 20.0, "energy": 3.0}) as SpotLight3D
	var soft := LitRow.stand(root, {"at": [1.0, 2.0, 0.0], "shadow_blur": 1.0})
	_ok(spot != null and (-spot.transform.basis.z).is_equal_approx(Vector3.FORWARD) and spot.spot_angle == 20.0
		and not spot.shadow_enabled
		and soft.shadow_enabled and LitRow.stand(root, {"kind": "directional"}) is DirectionalLight3D, "a light as its row says")
	root.free()
	quit(0 if _fails == 0 else 1)
