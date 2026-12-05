extends RefCounted
class_name StepRows

## StepRows - the walk over a show's step rows, for every show made in steps ([Episode], [ShowProducer]): which steps an
## episode has, in order ([method steps_of]), what each is made from ([method needs_of]) and how its producer makes it ([method
## maker_of]). A show keeps its rows and one walk over them (the table's [StepGraph], the Actor's [ActorSteps]).
##
## A row is one kind of step, keyed by its name, `K` standing for what it is made once for each of (a card, a beat, a video, a
## set). The rows' order is the order the steps are made in. Each row's fields, besides its `label` and `blurb`:
##
##   shapes      the shapes of episode it is a step of (the episode's `step_shape()`, one of the walk's shapes); every shape
##               where it names none
##   when        episode predicates (methods of the episode, no arguments) that must all hold; `unless`, none of them
##   each        the episode method listing what K takes (handed the row's `of` where it has one)
##   keep        predicates of K that must all hold for that K's step
##   with        the row it is made beside, K by K (a card's check right after its painting): it takes that row's K
##   needs       what it is made from - step names; `K`, and `K-1` (none below 1); `X:*`, every step of row `X:K`; `@name`, an
##               episode method's list of steps; and `X if P`, X only where predicate P holds. On a row with K, a method or
##               predicate here is handed K
##   needs_when  `[[predicate, needs]]`: the first whose predicate holds stands for `needs`
##   maker       the producer's method that makes it, handed what `takes` says (`k`, `step`, `rest`: the step after its first
##               word; nothing where it is absent); `finish` where it returns the step's error, to be finished with; `maker_when`
##               `[[predicate, maker]]` as `needs_when`. A walk whose producer makes every step one way names none ([member
##               makers_named] false)
##   by          who makes it, as its record names them; none where code makes it and names nobody
##   local       true where it is made here with no agent: made on its own wherever what it follows was asked for
##   resumes     the tools script a draft of it resumes with, where its agent's run can be picked up part way
##   rules       the `rules/` file its maker is told by; `rules_when` `[[predicate, file]]` as `needs_when`
##
## What is real logic stays a small named method of the episode the rows name, never an expression in a row.

## Every field a row may have besides its label and blurb and the show's own ([method problems] reports any other).
const FIELDS := ["shapes", "when", "unless", "each", "of", "keep", "with", "needs", "needs_when", "maker", "maker_when", "takes",
	"finish", "by", "local", "resumes", "rules", "rules_when"]

## The rows walked: step key -> row.
var rows: Dictionary
## The shapes an episode's steps take (key -> {label, blurb}); none where no row names one.
var shapes: Dictionary
## The fields the show's own rows add, which the walk does not read.
var own: Array
## Whether every row names its maker.
var makers_named := true

var _besides := {}       # row key -> the rows made beside it, K by K


func _init(walked: Dictionary, step_shapes := {}, own_fields: Array = [], named := true) -> void:
	rows = walked
	shapes = step_shapes
	own = own_fields
	makers_named = named
	for other: Variant in rows:
		var lead := String((rows[other] as Dictionary).get("with", ""))
		if not lead.is_empty():
			(_besides.get_or_add(lead, []) as Array).append(other)


## Every step of [param ep], in the order it is made.
func steps_of(ep: Object) -> Array:
	var shape := String(ep.call("step_shape")) if not shapes.is_empty() else ""
	var out: Array = []
	for key: Variant in rows:
		var row: Dictionary = rows[key]
		if row.has("with") or not _applies(ep, row, shape):
			continue
		if not row.has("each"):
			out.append(key)
			continue
		var beside: Array = (_besides.get(key, []) as Array).filter(
			func(other: String) -> bool: return _applies(ep, rows[other], shape))
		for k: Variant in _each(ep, row):
			if _keeps(ep, row, k):
				out.append(filled(key, k))
			for other: Variant in beside:
				if _keeps(ep, rows[other], k):
					out.append(filled(other, k))
	return out


## What [param step] of [param ep] is made from: the steps that must exist before it can be. [] for a step no row names.
func needs_of(ep: Object, step: String) -> Array:
	var key := row_of(step)
	if key.is_empty():
		return []
	var row: Dictionary = rows[key]
	var k: Variant = k_of(step) if key.ends_with(":K") else null
	var list: Array = row.get("needs", [])
	for pair: Variant in row.get("needs_when", []):
		if bool(ep.call(String(pair[0]))):
			list = pair[1]
			break
	var out: Array = []
	for item: Variant in list:
		var text := String(item)
		var at := text.find(" if ")
		if at >= 0:
			if not bool(_ask(ep, text.substr(at + 4), k)):
				continue
			text = text.left(at)
		if text.begins_with("@"):
			out.append_array(_ask(ep, text.substr(1), k))
		elif text.ends_with(":*"):
			out.append_array(every(ep, text.trim_suffix("*") + "K"))
		elif text.ends_with(":K-1"):
			if int(k) - 1 >= 1:
				out.append(text.trim_suffix("K-1") + str(int(k) - 1))
		elif text.ends_with(":K"):
			out.append(filled(text, k))
		else:
			out.append(text)
	return out


## Every step of row [param key] (one made once each of K) in [param ep], in order.
func every(ep: Object, key: String) -> Array:
	var row: Dictionary = rows.get(key, {})
	var out: Array = []
	if not row.has("each"):
		return out
	for k: Variant in _each(ep, row):
		if _keeps(ep, row, k):
			out.append(filled(key, k))
	return out


## How the producer makes [param step] of [param ep]: `{method, args, finish}`, {} for a step no row names.
func maker_of(ep: Object, step: String) -> Dictionary:
	var key := row_of(step)
	if key.is_empty():
		return {}
	var row: Dictionary = rows[key]
	var method := String(_chosen(ep, row, "maker"))
	var args: Array = []
	match String(row.get("takes", "")):
		"k":
			args = [int(step.get_slice(":", step.get_slice_count(":") - 1))]
		"step":
			args = [step]
		"rest":
			args = [step.substr(step.find(":") + 1)]
	return {"method": method, "args": args, "finish": bool(row.get("finish", false))}


## The `rules/` file [param step]'s maker is told by in [param ep]; "" where its row names none.
func rules_of(ep: Object, step: String) -> String:
	var key := row_of(step)
	return "" if key.is_empty() else String(_chosen(ep, rows[key], "rules"))


## The key of [param step]'s row: its own name, else its name with its last word `K`; "" for none.
func row_of(step: String) -> String:
	if rows.has(step):
		return step
	var at := step.rfind(":")
	var key := step.left(at) + ":K" if at > 0 else ""
	return key if rows.has(key) else ""


## The step's K: a number where it is one, else its word (a printing's key, a video's id).
static func k_of(step: String) -> Variant:
	var last := step.get_slice(":", step.get_slice_count(":") - 1)
	return int(last) if last.is_valid_int() else last


static func filled(key: String, k: Variant) -> String:
	return key.trim_suffix("K") + str(k)


## Field [param field] of [param row], or the first of its `<field>_when` pairs whose predicate holds in [param ep].
static func _chosen(ep: Object, row: Dictionary, field: String) -> Variant:
	for pair: Variant in row.get(field + "_when", []):
		if bool(ep.call(String(pair[0]))):
			return pair[1]
	return row.get(field, "")


static func _each(ep: Object, row: Dictionary) -> Array:
	return ep.callv(String(row["each"]), [row["of"]] if row.has("of") else [])


func _applies(ep: Object, row: Dictionary, shape: String) -> bool:
	if row.has("shapes") and not (row["shapes"] as Array).has(shape):
		return false
	for p: Variant in row.get("when", []):
		if not bool(ep.call(String(p))):
			return false
	for p: Variant in row.get("unless", []):
		if bool(ep.call(String(p))):
			return false
	return true


static func _keeps(ep: Object, row: Dictionary, k: Variant) -> bool:
	for p: Variant in row.get("keep", []):
		if not bool(ep.call(String(p), k)):
			return false
	return true


## Episode method [param name], handed [param k] where the step has one.
static func _ask(ep: Object, name: String, k: Variant) -> Variant:
	return ep.call(name) if typeof(k) == TYPE_NIL else ep.call(name, k)


## What is wrong with the rows, read against the episode and producer that answer their names: a row with no label or blurb, a
## shape the walk has not, a `K` with nothing to take it, a `with` that names no earlier row made once each, an `X:*` that names
## no row made once each, a predicate, list or maker [param episode] or [param producer] has not with the arguments the row hands
## it, a row with no maker where makers are named, a field no reader knows ([constant FIELDS], the show's own), two rows of one
## kind made by two makers, a local row naming an agent's rules or tools, and a tools script or `rules/` file that is not there.
## [] for none.
func problems(episode: Object, producer: Object) -> PackedStringArray:
	var out := PackedStringArray()
	var seen: Array = []
	var bys := {}
	for key: Variant in rows:
		var row: Dictionary = rows[key]
		var at := "the row '%s'" % key
		var numbered := String(key).ends_with(":K")
		var given := 1 if numbered else 0
		for f: Variant in ["label", "blurb"]:
			if not (row.get(f) is String) or String(row[f]).is_empty():
				out.append("%s has no %s" % [at, f])
		for s: Variant in row.get("shapes", []):
			if not shapes.has(String(s)):
				out.append("%s names the shape '%s', which the walk has not" % [at, s])
		if numbered != (row.has("each") or row.has("with")):
			out.append("%s %s"
				% [at, "has K and nothing it is made once each of" if numbered else "is made once each but has no K"])
		if row.has("with"):
			var lead := String(row["with"])
			if not seen.has(lead) or not (rows[lead] as Dictionary).has("each") or row.has("each"):
				out.append("%s is made beside '%s', which is no earlier row made once each" % [at, lead])
		for p: Variant in row.get("when", []) + row.get("unless", []):
			_takes(out, episode, String(p), 0, at)
		for p: Variant in row.get("keep", []):
			_takes(out, episode, String(p), 1, at)
		if row.has("each"):
			_takes(out, episode, String(row["each"]), 1 if row.has("of") else 0, at)
		var lists: Array = [row.get("needs", [])]
		for pair: Variant in row.get("needs_when", []):
			_takes(out, episode, String(pair[0]), 0, at)
			lists.append(pair[1])
		for list: Variant in lists:
			for item: Variant in list:
				var text := String(item)
				var cut := text.find(" if ")
				if cut >= 0:
					_takes(out, episode, text.substr(cut + 4), given, at)
					text = text.left(cut)
				if text.begins_with("@"):
					_takes(out, episode, text.substr(1), given, at)
				elif text.ends_with(":*"):
					var all := text.trim_suffix("*") + "K"
					if not rows.has(all) or not (rows[all] as Dictionary).has("each"):
						out.append("%s needs '%s', but no row '%s' is made once each" % [at, text, all])
				elif text.ends_with(":K") or text.ends_with(":K-1"):
					if not numbered:
						out.append("%s needs '%s', but has no K" % [at, text])
		for f: Variant in row:
			if not ["label", "blurb"].has(String(f)) and not FIELDS.has(String(f)) and not own.has(String(f)):
				out.append("%s has the field '%s', which no reader knows" % [at, f])
		if row.has("by"):
			var kind := String(key).get_slice(":", 0)
			if not (row["by"] is String) or String(row["by"]).is_empty():
				out.append("%s names nobody by" % at)
			elif bys.has(kind) and bys[kind] != row["by"]:
				out.append("%s is made by the %s, and another '%s' row by the %s" % [at, row["by"], kind, bys[kind]])
			bys[kind] = row["by"]
		if row.has("local") and not (row["local"] is bool):
			out.append("%s says local as no true or false" % at)
		if bool(row.get("local", false)) and (row.has("rules") or row.has("resumes")):
			out.append("%s is made here with no agent, and names an agent's rules or tools" % at)
		if row.has("resumes") and not ResourceLoader.exists(String(row["resumes"])):
			out.append("%s resumes with %s, which is no script" % [at, row["resumes"]])
		var rules: Array = [row["rules"]] if row.has("rules") else []
		for pair: Variant in row.get("rules_when", []):
			_takes(out, episode, String(pair[0]), 0, at)
			rules.append(pair[1])
		for r: Variant in rules:
			if not FileAccess.file_exists("%s/%s.yaml" % [Rules.DIR, r]):
				out.append("%s is told by rules/%s.yaml, which is not there" % [at, r])
		var takes := String(row.get("takes", ""))
		if not ["", "k", "step", "rest"].has(takes):
			out.append("%s takes '%s', which no maker is handed" % [at, takes])
		if makers_named or row.has("maker"):
			var named: Array = [row.get("maker", "")]
			for pair: Variant in row.get("maker_when", []):
				_takes(out, episode, String(pair[0]), 0, at)
				named.append(pair[1])
			for m: Variant in named:
				_takes(out, producer, String(m), 0 if takes.is_empty() else 1, at)
		seen.append(key)
	return out


## Says in [param out] where [param obj] has no method [param name] taking [param given] arguments.
static func _takes(out: PackedStringArray, obj: Object, name: String, given: int, at: String) -> void:
	for m in obj.get_method_list():
		if String(m["name"]) == name:
			var most := (m["args"] as Array).size()
			if given <= most and given >= most - (m["default_args"] as Array).size():
				return
			out.append("%s hands %s %d argument%s, and it takes %d" % [at, name, given, "" if given == 1 else "s", most])
			return
	out.append("%s names %s, which %s has not" % [at, name, (obj.get_script() as Script).resource_path.get_file()])
