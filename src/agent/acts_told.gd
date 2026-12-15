extends RefCounted
class_name ActsTold

## ActsTold - what is done and said in a show as an agent is told it: the laws a thing moves by, how hands and figures act, what
## is built piece by piece, and how a line is delivered. Each is a gatherer a step's prompt asks by name ([constant
## Pipeline.ASKS]).


## The laws, as a puppeteer reads them: each with what it drives and its fields.
static func describe_laws() -> String:
	var lines := PackedStringArray()
	lines.append("LAWS (a track's `law`), and what each can drive - `angle` (a hinge), `offset` (a slide), `pose` (a free part or a whole thing), or a state:")
	for k: Variant in Motions.LAWS:
		var row: Dictionary = Motions.LAWS[k]
		if bool(row.get("fed", false)):
			continue
		var on := ", ".join(PackedStringArray(row["on"])) if not (row["on"] as Array).is_empty() else "the vessels it names"
		lines.append("- %s (%s): %s." % [k, on, String(row["blurb"])])
		for f: Variant in row["fields"]:
			lines.append("    `%s`: %s" % [String(f[0]), String(f[1])])
	lines.append("Any number may be a formula instead, a string of arithmetic in t (seconds into the act), u (0-1 through it), d (its length), T (the video's time) and n (whole periods done): \"30 * sin(tau * t / 2)\". Functions: %s." % ", ".join(PackedStringArray(Formula.FUNCS.keys())))
	lines.append("Any track may add `jitter` (centimeters or degrees of a hand's unsteadiness) and `rate` (how quickly it wanders, per second) - a held thing already moves as a hand holds it: never quite still, bowed a little as it is carried, leaning with the pull of its moves.")
	lines.append("")
	lines.append("WHAT IS IN THINGS IS REAL (there is no law for it): a LIQUID stays level in its vessel, sloshes as it is carried and swirls as it is stirred; tipped until it reaches the rim it POURS BY ITSELF from the lowest point of the rim, faster the further it is tipped, in a stream that falls under gravity into whatever is under it - and nothing pours from a vessel stoppered or not tipped far enough. A vessel under a liquid's surface FILLS from it as far as it is under: `dip` it `into` what holds the liquid and the hand fills it and draws it up as level as it can. GRAINS in a vessel slide and spill out of its mouth when it is tipped. A LOOSE thing slides, rolls and tumbles out of what holds it when that is tipped, falls, and sinks or floats in a liquid; carried by a law, it is held, and falls from where it is let go. A tool `press`ed into loose things and moved over them (a pestle going round in a bowl) CRUSHES them - stones and crystals break into pieces and the pieces into powder; metal, glass and wood never break. To pour from one vessel into another, `pour` it `into` that one: the hand brings it there, holds its lip just over the mouth and turns it about that lip, so the stream falls in - its place and its tilt are the hand's, never written by hand. To tip something out over no vessel in particular (a dish's stones into a bowl), bring it over what is to catch it, tip it across the view and hold it there for as long as it should flow, then tip it back.")
	return "\n".join(lines)


## What the writer who acts [param game]'s cast on the words of [param script] is told (rules/table/acting.md), its slots; [param
## sent_back], what was wrong with the beats written before.
static func acting_told(script: String, game: Dictionary, sent_back: String) -> Dictionary:
	var kits := PoseMaker.kits_for(game)
	var cast := PackedStringArray()
	for n: Variant in kits:
		cast.append("%s: %s" % [String(n), ", ".join(PackedStringArray(kits[n]))])
	return {"script": script.strip_edges(),
		"cast": "\n".join(cast), "poses": PoseMaker._rows_told(Array(PoseMaker.vocabulary()), FigureBody.POSES),
		"most": PoseMaker.asked_most(),
		"faces": PoseMaker._rows_told(PoseBank.FACES.keys(), PoseBank.FACES),
			"looks": PoseMaker._rows_told(PoseBank.LOOKS.keys(), PoseBank.LOOKS),
		"ahead": Acting.AHEAD, "sent_back": sent_back.strip_edges()}


## ...in words, "" where nothing is built.
static func cut_told(raw: Dictionary, cam: Transform3D, fov: float) -> Variant:
	if DataPath.record(DataPath.record(raw.get("assembly")).get("model")).is_empty():
		return null
	var cut := WorkAssembly.cut_of(raw, cam, fov)
	return Rules.say(Assembly.WRITTEN + ("model_cut" if cut > 0 else "model_whole"), {"cm": absi(cut)})


## What can be done, as a puppeteer reads it: the kinds, the steps and their fields.
static func assembly_language(with_model := false) -> String:
	var kinds: Array = []
	for k: Variant in Assembly.KINDS:
		var sizes := PackedStringArray()
		for s: Variant in (Assembly.KINDS[k] as Dictionary)["sizes"]:
			sizes.append("%dx%d" % [int((s as Array)[0]), int((s as Array)[1])])
		kinds.append({"kind": k, "blurb": String((Assembly.KINDS[k] as Dictionary)["blurb"]), "sizes": ", ".join(sizes)})
	var steps: Array = []
	for k: Variant in Assembly.OPS:
		var row: Dictionary = Assembly.OPS[k]
		var goes := String(row.get("model", ""))
		if goes == "unsaid" or (goes == "none" and with_model) or (goes == "only" and not with_model):
			continue
		var fields := ""
		for f: Variant in row["fields"]:
			fields += "\n    `%s`: %s" % [String(f[0]), String(f[1])]
		steps.append({"step": k, "seconds": roundi(float(row["natural"])), "blurb": String(row["blurb"]), "fields": fields})
	return Rules.say(Assembly.WORDS + "steps",
		{"example": Assembly.EXAMPLES[0], "another": Assembly.EXAMPLES[1], "kinds": kinds, "steps": steps,
		"model": with_model})


## What a set dresser writes of it, in words.
static func describe_stock() -> String:
	return Rules.say(Assembly.WORDS + "stock",
		{"colors": Assembly.MAX_COLORS, "least": Assembly.BASE_SIZES.x, "most": Assembly.BASE_SIZES.y, "size": Assembly.BASE_SIZE,
		"stocks": Assembly.MAX_SOURCES, "kinds": ", ".join(PackedStringArray(Assembly.KINDS.keys())),
			"plain": Assembly.KINDS.keys()[0]})


## What is written as built on a set, [param raw], in words: its plate and its stock, and whatever of it was no good.
static func assembly_told(raw: Variant) -> String:
	var said := PackedStringArray()
	var made := Assembly.sanitize(raw, said)
	return Rules.say(Assembly.WRITTEN + "assembly",
		{"none": made.is_empty(), "size": "" if made.is_empty() else str((made["base"] as Dictionary)["size"]),
		"stock": "" if made.is_empty() else ", ".join(PackedStringArray((made["stock"] as Array).map(func(q: Dictionary) -> String: return String(q["name"])))),
		"said": Array(said)})


## Set [param raw] with design [param model] built on it, its own where it is written; as it is for none.
static func assembly_with_model(raw: Dictionary, model: Dictionary) -> Dictionary:
	return raw if model.is_empty() \
		else raw.merged({"assembly": DataPath.record(raw.get("assembly")).merged({"model": model}, true)}, true)


## How a model is written, in words, for whoever designs one.
static func assembly_model_language() -> String:
	var shapes: Array = []
	for k: Variant in AssemblyModel.SHAPES:
		var row: Dictionary = AssemblyModel.SHAPES[k]
		var fields := ""
		for f: Variant in row["fields"]:
			fields += "\n    `%s`: %s" % [String(f[0]), String(f[1])]
		shapes.append({"shape": k, "blurb": String(row["blurb"]), "fields": fields})
	var any := PackedStringArray()
	for f: Variant in AssemblyModel.ANY_SHAPE:
		any.append("    `%s`: %s" % [String(f[0]), String(f[1])])
	return Rules.say(Assembly.WORDS + "model_language", {"least": Assembly.BASE_SIZES.x, "most": Assembly.BASE_SIZES.y,
		"colors": Assembly.MAX_COLORS, "sections": AssemblyModel.SECTIONS_MOST, "plain": Assembly.KINDS.keys()[0],
			"shapes": shapes, "any": any,
		"funcs": ", ".join(PackedStringArray(Formula.FUNCS.keys())), "lo": AssemblyModel.PARTS_AIM.x,
			"hi": AssemblyModel.PARTS_AIM.y, "over": AssemblyModel.PARTS_MOST})


static func assembly_model_most() -> int:
	return AssemblyModel.PARTS_MOST


## What the terms [param terms] of a mark do, term by term, as an agent checking a line before it writes it is told: each
## term's moves ([method DeliveryBank.line_of]) and what it is, each word no delivery knows, and each one [param off] sets aside.
static func explained(terms: String, off: Array = []) -> String:
	var lines := PackedStringArray()
	for piece in terms.to_lower().split(","):
		var term := " ".join(String(piece).strip_edges().split(" ", false))
		if term.is_empty():
			continue
		var names_ := DeliveryBank.names_in(term)
		if not names_.is_empty() and off.has(names_[0]):
			lines.append("%s: set aside here - do not write it" % term)
			continue
		var d := DeliveryBank.parse(term)
		if not (d["unknown"] as Array).is_empty():
			lines.append("%s: no delivery knows it - use the bank's words" % term)
			continue
		var what := DeliveryBank.line_of(DeliveryBank.spec_from(d))
		var about := DeliveryBank.blurb_of(names_[0]) if not names_.is_empty() else ""
		if DeliveryBank.SHAPES.has(term) or DeliveryBank.names().get(term, ["", ""])[0] == "shape":
			what = "a shape over the stretch"
			about = String(DeliveryBank.SHAPES[String(DeliveryBank.names()[term][1])]["blurb"])
		lines.append("%s: %s%s"
			% [term, what if not what.is_empty() else "moves nothing", (" (%s)" % about) if not about.is_empty() else ""])
	return "\n".join(lines) if not lines.is_empty() else "No terms."
