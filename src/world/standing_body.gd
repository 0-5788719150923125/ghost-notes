extends RefCounted
class_name StandingBody

## StandingBody - a small agent that keeps to one spot of the place ([constant SmallAgent.MAKERS] `figure`,
## data/small_agents/standing.json): a figure of data/living/ standing where its values `x`, `z` put it on the place's map, as
## tall, turned and lifted as they say, doing its acts there ([LivingFigures]). It is never flown and never put about the land
## ([method stands]): what stands the place makes it a row of its own ([method rows_of]), so it is drawn, lit and noticed as any
## figure of a row is.
##
## Use: [method rows_of] with the agents in use, handed to [method DistributedPart.built]. Test:
## tests/world/standing_body_unit.gd.

const PROPORTIONS := {"type": "record", "required": true, "blurb": "None: its body is a figure of data/living/.", "fields": {}}
## The maker's name in [constant SmallAgent.MAKERS].
const MAKER := "figure"
## What a row made of one is keyed by, before its agent's name.
const ROW := "agent:"


## Whether [param spec] (an agent, or its values) stands in one spot.
static func stands(spec: Dictionary) -> bool:
	return String(SmallAgent.kind_of(spec)["maker"]) == MAKER


## The rows of the place for those of [param list] (agents in use) that stand: each one figure, at its spot.
static func rows_of(list: Array) -> Array:
	var out: Array = []
	for spec: Dictionary in list:
		if not stands(spec):
			continue
		var v := SmallAgent.values_of(spec)
		var acts := {"figure": String(v["figure"]), "notices": float(v["notices"])}
		var does := {}
		for a: String in String(v["does"]).split(",", false):
			if not a.strip_edges().is_empty():
				does[a.strip_edges()] = 1.0
		if not does.is_empty():
			acts["does"] = does
		out.append({"key": ROW + String(spec.get("name", "")).to_snake_case(), "label": String(spec.get("name", "")),
			"members": [{"thing": "figure_room"}],
			"layout": {"use": "one", "at": [float(v["x"]), float(v["z"])]},
			"law": [{"name": "size", "formula": str(float(v["size"]))}, {"name": "turn", "formula": str(float(v["turn"]))},
				{"name": "lift", "formula": str(float(v["lift"]))}],
			"unit": 0, "acts": acts})
	return out


## [param file] (a parsed place, as written: its rows' lengths true ones, [TrueLengths]) with [param rows] added to its
## distributions; the same where there are none.
static func into(file: Variant, rows: Array) -> Variant:
	if rows.is_empty() or not (file is Dictionary) or not ((file as Dictionary).get("distributions") is Array):
		return file
	var out := (file as Dictionary).duplicate()
	out["distributions"] = ((file as Dictionary)["distributions"] as Array) + rows
	return out


## Its body is nothing of itself: the place draws it.
static func mesh(_values: Dictionary, _proportions: Dictionary) -> ArrayMesh:
	return ArrayMesh.new()


static func material(_values: Dictionary, _proportions: Dictionary) -> ShaderMaterial:
	return ShaderMaterial.new()


## A small standing outline: a head over a body on two legs.
static func picture(_values: Dictionary, _proportions: Dictionary, _seed: int, img: Image) -> void:
	var c := Color(0.78, 0.7, 0.6)
	var mid := img.get_width() / 2
	var h := img.get_height()
	img.fill_rect(Rect2i(mid - 4, int(h * 0.12), 8, int(h * 0.2)), c)
	img.fill_rect(Rect2i(mid - 6, int(h * 0.34), 12, int(h * 0.28)), c.darkened(0.35))
	img.fill_rect(Rect2i(mid - 5, int(h * 0.62), 4, int(h * 0.26)), c.darkened(0.55))
	img.fill_rect(Rect2i(mid + 1, int(h * 0.62), 4, int(h * 0.26)), c.darkened(0.55))
