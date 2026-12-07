extends AgentToolset
class_name SetDresserTools

## SetDresserTools - what the set dresser can do while it sets the reader's table: make a thing,
## look at it, fix it, and see the whole table as the camera will before handing it in.
##
## Served as tools ([AgentTools]), the set dresser keeps a draft here and works on it:
##
##   put     things (and their materials) onto the draft - a thing of the same name is replaced -
##           answered with what was built: each thing's size, anything the builder had to leave out or
##           guess, whether it is taller than its place can show, and a picture of what was put; and
##           the table itself ([Tables]): its `top`, and its `layers` (each replacing one of the same
##           name), answered with the table in words and whatever had to change (a top made larger to
##           hold the cards, a pattern it does not know); and the light ([Lights]), part by part - its
##           sky, sun, clouds and birds each replacing the last, what the sun falls through and the lamps
##           by name - answered with where the sun falls (how much of the table, and of where the cards
##           lie) and how the weather runs; and the ride ([Rides]): what the table is aboard, if it moves -
##           answered with how it shakes and what on the table moves with it
##           A thing written `{kept: name}` is a prop from the library put as it was kept ([ThingLibrary.put_on]), costing no
##           look of its own: proven already.
##   remove  things off it, by name
##   blueprint  where each thing stands, written up front: each thing's `at`
##           ([x, z] centimeters from the middle of the reading), `turn` and `scale` set by name - and `on`,
##           the thing it rests on or in ([method LayoutPlacer.rest_on]) - and the table drawn as a plan to lay
##           them out on ([TableBlueprint]) - answered with where each thing stands, its foot and height
##           against what its spot shows, and what moved it or kept it off ([method LayoutPlacer.stand_at]). A
##           thing put with no `at` or `on` waits off the table in every picture until it is placed ([method
##           _on_table]); handed in so, the table finds it a spot itself.
##   library  the props kept in the library that fit what is needed, in words ([method ThingLibrary.search]): never the whole
##           list, so a favorite is not put on every table
##   look    one thing close up from four sides ([method TablePreview.thing])
##   overhead  the table from straight above - top, edge, layers, things, the cards' spread - with the
##           stretch the camera sees outlined ([method TablePreview.overhead]): a plan
##   set     the whole draft standing on the episode's own table, photographed from the camera's
##           place, with where each thing stood, what was made smaller or left off, which light leads
##           ([method TablePreview.table]) - and its air as it is some way into the reading
##   watch   one effect of the air ([Effects]) in motion: a burst at the moment it marks, fog or
##           motes a few seconds apart ([method TablePreview.watch]); or a moving part of the light
##           ([Lights]): a cloud passing over the sun, a bird's shadow crossing, leaves stirring, a lamp's
##           flicker, a flash ([method TablePreview.watch_light])
##   title   the color the show's name is printed in over this table at the opening, and a picture
##           of that opening - the table thrown out of focus, the name over it - with how far the
##           color stands out from what is behind it ([method TablePreview.opening])
##   submit  hand the draft in: written beside the job ([constant SUBMITTED]) for the producer to land
##           exactly as an answer in words would have landed ([method TableProducer._land_table])
##
## Every picture counts against [constant LOOKS]; words cost nothing. A picture comes with the question to ask of it. Before it
## is handed in the table is set at least once since its last change, wherever a table can be stood, and asked once about a thing
## out of the shot that gives the picture nothing ([method ShotReach.gives]) and is not built to be worked ([method
## built_to_work]). What the set dresser reads of its tools and their answers is rules/table/set_dresser.yaml's.
##
## It knows no card: the table it sets is photographed with the cards face down, and nothing here reads the draw.

const RULES := "table/set_dresser"
## The file a handed-in table is written to, in the job's folder.
const SUBMITTED := SUBMISSION
## Less of a thing in the shot than this, and it is out of it ([method written_notes]): there for the work to fetch, or for what
## it gives the picture ([method ShotReach.gives]), or else for nobody.
const OUT_OF_SHOT := ShotReach.OUT
## How many pictures one set dresser may take. Its run has no time limit (see AgentJobs); a table of dozens of things takes more
## looks than one of five.
const LOOKS := 60
const RESUME_FIELDS := ["_things", "_effects", "_materials", "_top", "_layers", "_top_put", "_layers_put",
	"_idea", "_title", "_light", "_light_put", "_sound", "_sound_put", "_ride", "_ride_put", "_assembly",
	"_looks", "_set_since_change", "_warned", "_warned_title", "_warned_unplaced", "_warned_cut", "_idle", "_warned_unseen",
		"submitted"]

const TOOLS := {
	"put": {"args": {
			"things": {"type": "array", "items": {"type": "object"}},
			"materials": {"type": "object"},
			"effects": {"type": "array", "items": {"type": "object"}},
			"idea": {"type": "string"},
			"top": {"type": "object"},
			"layers": {"type": "array", "items": {"type": "object"}},
			"light": {"type": "object"},
			"sound": {"type": "object"},
			"ride": {"type": "object"},
			"assembly": {"type": "object"}},
		"writes": "draft", "by": "_put"},
	"remove": {"args": {"names": {"type": "array", "items": {"type": "string"}}}, "required": ["names"], "writes": "draft",
		"by": "_remove"},
	"blueprint": {"args": {"things": {"type": "array", "items": {"type": "object", "properties": {
			"name": {"type": "string"},
			"at": {"type": "array", "items": {"type": "number"}},
			"turn": {"type": "number"},
			"scale": {"type": "number"},
			"on": {"type": "string"}},
			"required": ["name"]}}},
		"writes": "draft", "by": "_blueprint"},
	"library": {"args": {"need": {"type": "string"}}, "required": ["need"], "writes": "nothing", "by": "_library"},
	"look": {"args": {"name": {"type": "string"}}, "required": ["name"], "writes": "nothing", "by": "_look_at"},
	"set": {"args": {"numbers": {"type": "boolean"}}, "writes": "nothing", "by": "_set_table"},
	"overhead": {"writes": "nothing", "by": "_overhead"},
	"watch": {"args": {"name": {"type": "string"}}, "required": ["name"], "writes": "nothing", "by": "_watch"},
	"title": {"args": {"color": {"type": "string"}, "why": {"type": "string"}}, "required": ["color"], "writes": "draft",
		"by": "_choose_title"},
	"submit": {"writes": "job", "by": "_submit"},
}

var episode: TableEpisode
var plan: Dictionary
var dir := ""                    # the job's folder: its prompt, its reply, its tool log
var submitted := false

var _look := {}
var _things: Array = []          # the draft, in the order put
var _effects: Array = []         # ...its air, by name
var _materials := {}
var _top := {}                   # the table's top as written, once put
var _layers: Array = []          # ...and its layers, once any is put or taken off
var _top_put := false
var _layers_put := false
var _idea := ""
var _title := {}                 # the name's color over this table: {color, why}
var _light := {}                 # the table's light as written, part by part, once put
var _light_put := false
var _sound := {}                 # what the place sounds like ([Soundscape]), part by part, once put
var _sound_put := false
var _ride := {}                  # what the table is aboard ([Rides]), as written, once put
var _assembly := {}              # what is built on it ([Assembly]), as written, once put
var _ride_put := false
var _set_since_change := false
var _warned := false
var _warned_title := false
var _warned_unplaced := false
var _warned_cut := false
# the things out of the shot, giving it nothing and not worked, when the table was last set ([method idle])
var _idle: Array = []
var _warned_unseen := false
var _preview: TablePreview
## The show's fixed things ([FixedTable]): standing from the start, as the brief writes them - never moved, made again or taken
## away - and those written with no `at`, which the set dresser places ([member _placed_here]).
var _fixed := {}
var _fixed_names: Array = []
var _placed_here: Array = []


## [param name] and [param byline]: the show's, set over the table at the opening. [param fixed]: what the brief stands on every
## episode's table ([FixedTable]).
func _init(ep: TableEpisode, episode_plan: Dictionary, job_dir: String, name := "", byline := "", fixed := {},
	keep := false) -> void:
	episode = ep
	plan = episode_plan
	dir = job_dir
	_fixed = fixed
	_fixed_names = FixedTable.names(fixed)
	_placed_here = FixedTable.placed_by_dresser(fixed)
	for t: Variant in fixed.get("things", []):
		if t is Dictionary:
			_things.append((t as Dictionary).duplicate(true))
	for k: Variant in (fixed.get("materials", {}) as Dictionary):
		_materials[String(k)] = (fixed["materials"] as Dictionary)[k]
	if fixed.get("light") is Dictionary:
		_merge_light(fixed["light"])
	if fixed.get("sound") is Dictionary:
		_sound = (fixed["sound"] as Dictionary).duplicate(true)
		_sound_put = true
	_look = TableLook.sanitize_look(plan.get("look", {}) if plan.get("look") is Dictionary else {})
	_preview = TablePreview.new(ep, plan, dir.path_join("preview"), name, byline)
	# a run starts clean: a rerun works in the folder the last run left, and its handed-in table or pictures must not pass for
	# this run's
	DirAccess.make_dir_recursive_absolute(dir)
	if not keep:
		AgentToolset.clear_run(dir, true)


## Whether this episode's table has cards on it: a show that draws none has no cards' room to speak of.
func _carded() -> bool:
	return not TableLook.cardless(plan)


## Give back the pictures' stages - once the call in hand, if any, has finished with them ([method call_tool]).
func release() -> void:
	_released = true
	if not _busy:
		_preview.release()


## One call at a time, and none once the tools are closed: two calls at once share one studio and its camera, so a call waits for
## the one before it, a call after [method release] is turned away, and a release during a call gives the stages back when the
## call is done.
func _one_at_a_time() -> bool:
	return true


func _answered() -> void:
	if _released:
		_preview.release()


## The draft as the set dresser has written it - the shape a one-reply table had.
func draft() -> Dictionary:
	var out := {"idea": _idea, "things": _things.duplicate(true), "materials": _materials.duplicate(true)}
	if not _effects.is_empty():
		out["effects"] = _effects.duplicate(true)
	if not _title.is_empty():
		out["title"] = _title.duplicate()
	if _top_put:
		out["top"] = _top.duplicate(true)
	if _layers_put:
		out["layers"] = _layers.duplicate(true)
	if _light_put:
		out["light"] = _light.duplicate(true)
	if _sound_put:
		out["sound"] = _sound.duplicate(true)
	if _ride_put and not _ride.is_empty():
		out["ride"] = _ride.duplicate(true)
	if not _assembly.is_empty():
		out["assembly"] = _assembly.duplicate(true)
	# what is built on it, seen on the plate it will stand on, with the colors it will be in
	var designed := episode.model() if episode != null else {}
	if not designed.is_empty():
		if not out.has("assembly"):
			out["assembly"] = {}
		(out["assembly"] as Dictionary)["model"] = designed
	return out


# --- the tools ----------------------------------------------------------------------------------------

func _put(args: Dictionary) -> Dictionary:
	var raw: Variant = args.get("things", [])
	if raw is Dictionary:
		raw = [raw]
	var mats: Dictionary = args.get("materials", {}) if args.get("materials") is Dictionary else {}
	var air: Variant = args.get("effects", [])
	if air is Dictionary:
		air = [air]
	var any_air: bool = air is Array and not (air as Array).is_empty()
	var new_top: Variant = args.get("top")
	var new_layers: Variant = args.get("layers")
	if new_layers is Dictionary:
		new_layers = [new_layers]
	# `layers: []` is a bare top: the cloth every table had before taken off
	var any_table: bool = new_top is Dictionary or new_layers is Array
	var any_light: bool = args.get("light") is Dictionary
	var any_sound: bool = args.get("sound") is Dictionary
	var any_ride: bool = args.get("ride") is Dictionary
	var any_assembly: bool = args.get("assembly") is Dictionary
	if not (raw is Array) or ((raw as Array).is_empty() and mats.is_empty() and not any_air and not any_table and not any_light
			and not any_sound and not any_ride and not any_assembly and not (args.get("idea") is String)):
		return {"text": reply("nothing_put"), "error": true}
	if any_assembly:
		_assembly = (args["assembly"] as Dictionary).duplicate(true)
	if any_ride:
		_ride = (args["ride"] as Dictionary).duplicate(true)
		_ride_put = true
	if any_light:
		_merge_light(args["light"] as Dictionary)
	if any_sound:
		_sound_put = true
		for k: Variant in args["sound"]:
			var v: Variant = (args["sound"] as Dictionary)[k]
			if v == null:
				_sound.erase(String(k))
			else:
				_sound[String(k)] = (v as Dictionary).duplicate(true) if v is Dictionary else v
	if new_top is Dictionary:
		_top = (new_top as Dictionary).duplicate(true)
		_top_put = true
	var laid: Array = []
	if new_layers is Array:
		if not _layers_put or (new_layers as Array).is_empty():
			_layers = []
		_layers_put = true
		for l: Variant in new_layers:
			if not (l is Dictionary):
				continue
			var layer := (l as Dictionary).duplicate(true)
			var ln := String(layer.get("name", "")).strip_edges()
			if ln.is_empty():
				ln = "layer %d" % (_layers.size() + 1)
			layer["name"] = ln
			var li := _layer_of(ln)
			if li >= 0:
				_layers[li] = layer
			else:
				_layers.append(layer)
			laid.append(ln)
	var notes := PackedStringArray()
	for k: Variant in mats:
		_materials[String(k).strip_edges()] = mats[k]
		notes.append_array(_material_troubles(String(k).strip_edges(), mats[k]))
	if args.get("idea") is String:
		_idea = String(args["idea"]).strip_edges()
	var put: Array = []
	var kept_put: Array = []         # put from the library: proven, so pictured only on a look of its own
	var junk := 0
	for t: Variant in raw:
		if not (t is Dictionary):
			junk += 1
			continue
		# a prop from the library, as it was kept
		if (t as Dictionary).has("kept"):
			var got := _put_kept(t as Dictionary)
			if got.begins_with("!"):
				notes.append(got.substr(1))
			elif not put.has(got):
				put.append(got)
				kept_put.append(got)
			continue
		var thing := (t as Dictionary).duplicate(true)
		var nm := String(thing.get("name", "")).strip_edges()
		if nm.is_empty():
			nm = "thing %d" % (_things.size() + 1)
		thing["name"] = nm
		# never one of the show's own, which stand as its brief writes them
		if _placed_here.has(nm.to_lower()):
			notes.append(reply("fixed_placed", {"name": nm}))
			continue
		if _fixed_names.has(nm.to_lower()):
			notes.append(reply("fixed", {"name": nm}))
			continue
		var at := _index_of(nm)
		if at >= 0:
			# a thing made again keeps its place on the blueprint, unless it is given one
			for k: Variant in ["at", "turn", "scale", "on"]:
				if not thing.has(k) and (_things[at] as Dictionary).has(k):
					thing[k] = (_things[at] as Dictionary)[k]
			_things[at] = thing
		else:
			_things.append(thing)
		if not put.has(nm):
			put.append(nm)
	var aired: Array = []
	if any_air:
		for e: Variant in air:
			if not (e is Dictionary):
				continue
			var fx := (e as Dictionary).duplicate(true)
			var en := String(fx.get("name", "")).strip_edges()
			if en.is_empty():
				en = "%s %d" % [String(fx.get("kind", "effect")), _effects.size() + 1]
			fx["name"] = en
			var at := _effect_of(en)
			if at >= 0:
				_effects[at] = fx
			else:
				_effects.append(fx)
			aired.append(en)
	_set_since_change = false
	var lines := PackedStringArray()
	if not put.is_empty():
		lines.append(reply("put", {"things": put.size(), "one": put.size() == 1, "all": _things.size()}))
		lines.append_array(_describe(put))
	if not aired.is_empty():
		lines.append(reply("air", {"effects": _effects.size(), "one": _effects.size() == 1}))
		lines.append_array(_describe_air(aired))
	if any_table:
		lines.append_array(_describe_table())
	if any_light:
		lines.append_array(_describe_light())
	if any_sound or (any_light and _sound_put):
		lines.append_array(_describe_sound())
	if any_ride:
		lines.append_array(_describe_ride())
	if any_assembly:
		var said := PackedStringArray()
		var made := Assembly.sanitize(_assembly, said)
		lines.append(reply("assembly", {"none": made.is_empty(),
			"size": "" if made.is_empty() else str((made["base"] as Dictionary)["size"]),
			"stock": "" if made.is_empty() else ", ".join(PackedStringArray((made["stock"] as Array).map(
				func(q: Dictionary) -> String: return String(q["name"])))),
			"said": Array(said)}))
		# what is built is in the picture whole, by the end
		if not (episode.model() if episode != null else {}).is_empty():
			var cut := _model_cut()
			if cut > 0.0:
				lines.append(reply("model_cut", {"cm": "%.0f" % ceilf(cut * 100.0)}))
			else:
				lines.append(reply("model_whole", {"cm": "%.0f" % floorf(-cut * 100.0)}))
	if junk > 0:
		lines.append(reply("junk", {"junk": junk, "one": junk == 1}))
	if not notes.is_empty():
		lines.append(reply("noted", {"notes": Array(notes)}))
	lines.append(_tally())
	var images: Array = []
	var pictured := put.filter(func(n: String) -> bool: return not kept_put.has(n))
	if not pictured.is_empty():
		var numbers := {}
		for i in _things.size():
			numbers[String((_things[i] as Dictionary).get("name", ""))] = i + 1
		var img: Image = await _picture(func() -> Image: return await _preview.things(_safe(), pictured, numbers))
		if img != null:
			images.append(img)
			lines.append(reply("judge_thing"))
	lines.append(_looks_line(not images.is_empty()))
	return {"text": "\n".join(lines), "images": images}


## A prop from the library put on the draft as it was kept ([method ThingLibrary.put_on]): `{kept, name, at, turn}`, `name` what
## it is called here (the kept name when left out) - one already of that name made again, keeping its place unless one is given -
## and its materials under names of their own. The name it stands as, or "!" and why not.
func _put_kept(t: Dictionary) -> String:
	var want := String(t.get("kept", "")).strip_edges()
	var e := ThingLibrary.read(want)
	if e.is_empty():
		return "!" + reply("kept_none", {"name": want})
	e = e.duplicate(true)
	var nm := String(t.get("name", "")).strip_edges()
	if not nm.is_empty():
		e["name"] = nm
	nm = String(e["name"])
	if _fixed_names.has(nm.to_lower()):
		return "!" + reply("kept_fixed", {"name": nm})
	var at: Variant = null
	if t.get("at") is Array and (t["at"] as Array).size() == 2 and TableLook._is_num(t["at"][0]) \
		and TableLook._is_num(t["at"][1]):
		at = Vector2(float(t["at"][0]), float(t["at"][1]))
	var turn: Variant = float(t["turn"]) if TableLook._is_num(t.get("turn")) else null
	var on: Variant = String(t["on"]).strip_edges() if t.get("on") is String else null
	var was := _index_of(nm)
	if was >= 0:
		var old: Dictionary = _things[was]
		if at == null and old.get("at") is Array:
			at = Vector2(float(old["at"][0]), float(old["at"][1]))
		if turn == null and TableLook._is_num(old.get("turn")):
			turn = float(old["turn"])
		if on == null and old.get("on") is String:
			on = String(old["on"])
		_things.remove_at(was)
	var out := ThingLibrary.put_on({"things": _things, "materials": _materials}, e, at)
	_things = out["things"]
	_materials = out["materials"]
	var thing: Dictionary = _things.back()
	if turn != null:
		thing["turn"] = turn
	if on != null and not String(on).is_empty():
		thing["on"] = on
	return String(thing["name"])


## The props kept in the library that fit [param args]' `need`, closest first ([method ThingLibrary.search]): each its name, what
## it is, its size and what it is made of. Never the whole list.
func _library(args: Dictionary) -> Dictionary:
	var need := String(args.get("need", "")).strip_edges()
	if need.is_empty():
		return {"text": reply("need"), "error": true}
	var found := ThingLibrary.search(need)
	if found.is_empty():
		return {"text": reply("library_none", {"need": need})}
	var said: Array = []
	for e: Variant in found:
		var ed: Dictionary = e
		var size := String(PropStudio.cached(String(ed["hash"])).get("size", ""))
		if size.is_empty():
			var safe := Props.sanitize({"things": [ed["thing"]], "materials": ed["materials"]}, [])
			if not (safe["things"] as Array).is_empty():
				var b := Props.build((safe["things"] as Array)[0], safe["materials"], 0)
				var k := float((ed["thing"] as Dictionary).get("scale", 1.0))
				var box: AABB = b["size"]
				size = PropStudio.size_text(AABB(box.position * k, box.size * k))
				(b["node"] as Node3D).free()
		var kinds := PackedStringArray()
		for m: Variant in (ed["materials"] as Dictionary):
			var md: Variant = (ed["materials"] as Dictionary)[m]
			kinds.append("%s (%s)" % [String(m), String((md as Dictionary).get("kind", ""))] if md is Dictionary else String(m))
		said.append({"name": String(ed["name"]), "line": String(ed["line"]), "size": size, "kinds": ", ".join(kinds)})
	return {"text": reply("library_found", {"found": said})}


func _remove(args: Dictionary) -> Dictionary:
	var names: Array = args.get("names", []) if args.get("names") is Array \
		else ([args["names"]] if args.get("names") is String else [])
	var gone := PackedStringArray()
	var missing := PackedStringArray()
	for n: Variant in names:
		if _fixed_names.has(String(n).strip_edges().to_lower()):
			missing.append(reply("stays", {"name": String(n)}))
			continue
		var at := _index_of(String(n).strip_edges())
		var fx := _effect_of(String(n).strip_edges())
		var li := _layer_of(String(n).strip_edges()) if _layers_put else -1
		if at >= 0:
			_things.remove_at(at)
			gone.append(String(n))
		elif fx >= 0:
			_effects.remove_at(fx)
			gone.append(String(n))
		elif li >= 0:
			_layers.remove_at(li)
			gone.append(String(n))
		elif _unlight(String(n).strip_edges()):
			gone.append(String(n))
		elif String(n).strip_edges().to_lower() == "sound" and not _sound.is_empty():
			_sound = {}
			gone.append(String(n))
		elif String(n).strip_edges().to_lower() == "ride" and not _ride.is_empty():
			_ride = {}
			gone.append(String(n))
		else:
			missing.append(String(n))
	if not gone.is_empty():
		_set_since_change = false
	var lines := PackedStringArray()
	if not gone.is_empty():
		lines.append(reply("taken_off", {"names": ", ".join(gone)}))
	if not missing.is_empty():
		lines.append(reply("not_on", {"missing": ", ".join(missing), "on": _names()}))
	lines.append(_tally())
	return {"text": "\n".join(lines), "error": gone.is_empty()}


func _look_at(args: Dictionary) -> Dictionary:
	var nm := String(args.get("name", "")).strip_edges()
	if _index_of(nm) < 0:
		return {"text": reply("no_thing", {"name": nm, "on": _names()}), "error": true}
	var safe := _safe()
	var built := false
	for t: Variant in safe["things"]:
		built = built or String((t as Dictionary).get("name", "")) == nm
	if not built:
		return {"text": reply("unbuildable", {"name": nm, "troubles": "; ".join(_troubles(_things[_index_of(nm)]))}),
			"error": true}
	var img: Image = await _picture(func() -> Image: return await _preview.thing(safe, nm))
	var lines := PackedStringArray(_describe([nm]))
	if img != null:
		lines.append(reply("judge_thing"))
	lines.append(_looks_line(img != null))
	return {"text": "\n".join(lines), "images": [img] if img != null else []}


func _set_table(args: Dictionary = {}) -> Dictionary:
	var safe := _safe()
	if (safe["things"] as Array).is_empty():
		return {"text": reply("nothing_built"), "error": true}
	if _looks >= LOOKS:
		return {"text": _looks_line(false), "error": true}
	if not _can_stand():
		_set_since_change = true
		return {"text": reply("unstood", {"why": _why_unstood()})}
	var waiting := _unplaced()
	if waiting.size() == _placeable().size() and not waiting.is_empty():
		return {"text": reply("nothing_placed"), "error": true}
	var got: Dictionary = await _preview.table(_on_table(), _numbers() if args.get("numbers") == true else {})
	if got.has("error"):
		return {"text": reply("unstood_now", {"error": String(got["error"])}), "error": true}
	_looks += 1
	_set_since_change = true
	var lines := PackedStringArray([reply("set", {"deck": String(got["deck"]), "cards": int(got["cards"])})])
	for st: Variant in got.get("stood", []):
		var i := _index_of(String((st as Dictionary)["name"]))
		(st as Dictionary)["worked"] = i >= 0 and built_to_work(_things[i])
	var stood := stood_lines(got, _numbers())
	lines.append_array(stood["lines"])
	for l: Variant in got.get("laid", []):
		lines.append(laid_line(l))
	_idle = idle(got)
	if not waiting.is_empty():
		lines.append(reply("waiting", {"names": ", ".join(waiting)}))
	lines.append(reply("led", {"key": String(got["key"]), "held": ", ".join(PackedStringArray(got["held_down"]))}))
	var lit := _light_line(safe)
	if not lit.is_empty():
		lines.append(lit)
	var air := _air_line(safe)
	if not air.is_empty():
		lines.append(air)
	lines.append(reply("table", {"table": Tables.summary(safe)}))
	if got.get("image") != null:
		lines.append(judge_of(int(stood["faults"]), not _title.is_empty()))
	lines.append(_looks_line(got.get("image") != null))
	return {"text": "\n".join(lines), "images": [got["image"]] if got.get("image") != null else []}


## Where each thing [param got] ([method TablePreview.table]) stood, and what was left off: `lines`, and `faults` -
## how many were left off, moved from where they were written, or stand taller than their spot shows. A thing
## the table made smaller to fit is said at the size it is shown, not as a fault. [param numbers]: each
## thing's number on the blueprint, by name.
func stood_lines(got: Dictionary, numbers: Dictionary = {}) -> Dictionary:
	var lines := PackedStringArray()
	var faults := 0
	for s: Variant in got["stood"]:
		var d: Dictionary = s
		var at: Vector2 = d["at"]
		if d.get("written") == null:
			var k := float(d["k"])
			lines.append(reply("stood_placed", {"name": String(d["name"]), "place": String(d["place"]),
				"x": roundi(absf(at.x)), "right": at.x >= 0.0, "z": roundi(absf(at.y)), "near": at.y >= 0.0,
				"tall": roundi(float(d["tall"]) * 100.0), "shrunk": k < 0.995, "size": roundi(k * 100.0)}))
			continue
		var notes := written_notes(d)
		faults += int(notes["faults"])
		lines.append(reply("stood_written", {"number": _numbered(numbers, String(d["name"])), "name": String(d["name"]),
			"rests": d.has("on"), "on": String(d.get("on", "")),
			"up": PropStudio.cm(float(d.get("base", 0.0)) * 0.01) if d.has("on") else "", "at": _cm2(at),
			"tall": roundi(float(d["tall"]) * 100.0), "notes": "; ".join(notes["lines"])}))
	var why: Dictionary = got.get("left_why", {})
	for n: Variant in got["left_off"]:
		if why.has(String(n)):
			lines.append(reply("left_off_why", {"number": _numbered(numbers, String(n)), "name": String(n),
				"most": roundi(TableLook.NUDGE_MOST * 100.0), "why": String(why[n])}))
		else:
			lines.append(reply("left_off", {"name": String(n), "carded": _carded()}))
	return {"lines": lines, "faults": faults + (got["left_off"] as Array).size()}


## What is wrong with a thing written where it stands, as [method TablePreview] found it standing ([param d]): `lines`, and how
## many of them are `faults` - moved from where it was written, taller than its spot shows, or out of the shot giving the picture
## nothing and not built to be worked (built for nobody). Out of the shot for the work or for what it gives, or partly cut off by
## the frame's side, is said and is no fault: a full table runs off the sides.
func written_notes(d: Dictionary) -> Dictionary:
	var out := PackedStringArray()
	var faults := 0
	if float(d.get("moved", 0.0)) >= 0.5:
		out.append(reply("moved", {"cm": roundi(float(d["moved"])), "written": _cm2(d["written"]),
			"why": String(d.get("why", ""))}))
		faults += 1
	if d.has("room") and float(d.get("height", 0.0)) > float(d["room"]) + 0.5:
		out.append(reply("cut_top", {"height": PropStudio.cm(float(d["height"]) * 0.01),
			"room": PropStudio.cm(float(d["room"]) * 0.01)}))
		faults += 1
	if d.has("shown") and float(d["shown"]) < OUT_OF_SHOT:
		var gives: Array = d.get("gives", [])
		if not gives.is_empty():
			out.append(reply("out_giving", {"gives": _and(gives)}))
		elif bool(d.get("worked", false)):
			out.append(reply("out_worked"))
		else:
			out.append(reply("out_idle"))
			faults += 1
	elif d.has("shown") and float(d["shown"]) < 0.999:
		out.append(reply("part_shown", {"shown": roundi(float(d["shown"]) * 100.0)}))
	return {"lines": out, "faults": faults}


## The names of the things [param got] ([method TablePreview.table]) stood out of the shot ([constant OUT_OF_SHOT]) that give the
## picture nothing (`gives`) and are not built to be worked (`worked`, [method built_to_work]): there for nobody.
static func idle(got: Dictionary) -> Array:
	var out: Array = []
	for s: Variant in got.get("stood", []):
		var d: Dictionary = s
		if d.has("shown") and float(d["shown"]) < OUT_OF_SHOT and (d.get("gives", []) as Array).is_empty() \
			and not bool(d.get("worked", false)):
			out.append(String(d["name"]))
	return out


## A free part or loose thing built into what is round it, as the table found it ([method WorkPhysics.lay_loose]; [param l]
## `{what, in, deep, laid}`, deep in millimeters): laid out of it, or standing through it where nothing gives it room.
func laid_line(l: Dictionary) -> String:
	var said := {"what": String(l["what"]), "mm": Effects._mm(float(l["deep"])), "in": String(l["in"])}
	return reply("laid_out", said) if bool(l.get("laid", false)) else reply("laid_through", said)


## Whether thing [param t] (as written) is built to be worked: a part of it held or reached by named `points`, jointed, given a
## `start` or `runs`, `loose`, or `grains` - what the work moves, fills, opens or takes from ([method Motions.sanitize_work]).
static func built_to_work(t: Dictionary) -> bool:
	return _worked_parts(t.get("parts", []))


static func _worked_parts(parts: Variant) -> bool:
	if not (parts is Array):
		return false
	for p: Variant in parts:
		if not (p is Dictionary):
			continue
		var d: Dictionary = p
		if d.get("points") is Dictionary or d.get("joint") is Dictionary or d.has("start") or d.has("runs") \
			or (d.get("loose") is bool and bool(d["loose"])) \
				or String(d.get("shape", "")) == "grains" or _worked_parts(d.get("parts")):
			return true
	return false


## [param words] said as a list: "a", "a and b", "a, b and c".
static func _and(words: Array) -> String:
	var w := PackedStringArray(words)
	if w.size() <= 1:
		return "".join(w)
	return ", ".join(w.slice(0, w.size() - 1)) + " and " + w[w.size() - 1]


## "[x, z]" in whole centimeters.
static func _cm2(v: Variant) -> String:
	var p: Vector2 = v
	return "[%d, %d]" % [roundi(p.x), roundi(p.y)]


static func _numbered(numbers: Dictionary, name: String) -> String:
	return ("%d. " % int(numbers[name])) if numbers.has(name) else ""


## What to ask of a set table's picture: to fix what is wrong while [param faults] remain ([method
## stood_lines]), else that the table is set - and what is left to do: the title's color, unless
## [param titled], then submit.
func judge_of(faults: int, titled: bool) -> String:
	if faults > 0:
		return reply("judge_table")
	return reply("judge_set", {"titled": titled})


## How many pictures this set dresser has taken, of [constant LOOKS].
## The blueprint: each thing named in [param args]' `things` placed - its `at`, `turn` and `scale`, only
## those given - then the table drawn as a plan with every placed thing standing on it
## ([method TablePreview.blueprint]), and said in words thing by thing ([method _plan_lines]).
func _blueprint(args: Dictionary) -> Dictionary:
	var given: Variant = args.get("things", [])
	if given is Dictionary:
		given = [given]
	var moved := PackedStringArray()
	var notes := PackedStringArray()
	for e: Variant in (given if given is Array else []):
		if not (e is Dictionary):
			notes.append(reply("odd_entry"))
			continue
		var d: Dictionary = e
		var nm := String(d.get("name", "")).strip_edges()
		var i := _index_of(nm)
		if i < 0:
			notes.append(reply("unput", {"name": nm}))
			continue
		if _fixed_names.has(nm.to_lower()) and not _placed_here.has(nm.to_lower()):
			notes.append(reply("fixed_stands", {"name": nm}))
			continue
		if _placed_here.has(nm.to_lower()) and d.has("scale"):
			notes.append(reply("fixed_size", {"name": nm}))
			d = d.duplicate()
			d.erase("scale")
		var thing: Dictionary = _things[i]
		if not _needs_place(thing):
			notes.append(reply("unplaceable", {"name": nm, "where": _stands_by(thing)}))
			continue
		if d.has("at"):
			var at: Variant = d["at"]
			if at is Array and (at as Array).size() == 2 and TableLook._is_num(at[0]) and TableLook._is_num(at[1]):
				thing["at"] = [float(at[0]), float(at[1])]
			else:
				notes.append(reply("bad_at", {"name": nm}))
		for k: Variant in ["turn", "scale"]:
			if d.has(k):
				if TableLook._is_num(d[k]):
					thing[k] = float(d[k])
				else:
					notes.append(reply("not_number", {"name": nm, "key": k}))
		if d.has("on"):
			var on := String(d["on"]).strip_edges() if d["on"] is String else ""
			var under := _named(on)
			if on.is_empty():
				thing.erase("on")
			elif under < 0:
				notes.append(reply("no_rest", {"name": nm, "on": on}))
			elif under == i:
				notes.append(reply("self_rest", {"name": nm}))
			else:
				thing["on"] = String((_things[under] as Dictionary)["name"])
		moved.append(nm)
	if not moved.is_empty():
		_set_since_change = false
	var lines := PackedStringArray()
	if not moved.is_empty():
		lines.append(reply("placed", {"names": ", ".join(moved)}))
	for n in notes:
		lines.append("  - " + n)
	if _looks >= LOOKS or not _can_stand():
		lines.append_array(_plan_lines({}))
		lines.append(reply("no_drawing", {"spent": _looks >= LOOKS, "why": _why_unstood()}))
		return {"text": "\n".join(lines)}
	var got: Dictionary = await _preview.blueprint(_on_table(), _numbers())
	if got.has("error"):
		lines.append(reply("undrawn", {"error": String(got["error"])}))
		lines.append_array(_plan_lines({}))
		return {"text": "\n".join(lines), "error": true}
	_looks += 1
	lines.append(reply("blueprint"))
	lines.append_array(_plan_lines(got["placed"]))
	if got.get("work") is Vector2:
		var ws: Vector2 = got["work"]
		lines.append(reply("work_spot", {"x": "%.0f" % ((ws.x - Tables.ORIGIN.x) * 100.0),
			"z": "%.0f" % ((ws.y - Tables.ORIGIN.y) * 100.0)}))
	lines.append(reply("judge_blueprint", {"carded": _carded()}))
	lines.append(_looks_line(true))
	return {"text": "\n".join(lines), "images": [got["image"]]}


## Every thing on the blueprint, in words, numbered as put numbers it: where it stands, how it is turned,
## its foot and height against what its spot shows - and what moved it, kept it off, or has yet to place
## it. [param got]: where the table stood each ([method TablePreview.blueprint]'s `placed`); empty, where
## each was written.
func _plan_lines(got: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var by_name := {}
	for s: Variant in got.get("stood", []):
		by_name[String((s as Dictionary)["name"])] = s
	var left: Array = got.get("left_off", [])
	var why: Dictionary = got.get("left_why", {})
	var safe := _safe()
	for i in _things.size():
		var raw: Dictionary = _things[i]
		var nm := String(raw.get("name", ""))
		var head := "%d. %s" % [i + 1, nm]
		if not _needs_place(raw):
			out.append("%s: %s" % [head, _stands_by(raw)])
			continue
		if not _placed(raw):
			out.append(reply("plan_unplaced", {"head": head, "on": String(raw.get("on", "")) if raw.get("on") is String else ""}))
			continue
		var built := {}
		for t: Variant in safe["things"]:
			if String((t as Dictionary).get("name", "")) == nm:
				built = t
		if built.is_empty():
			out.append(reply("plan_unbuilt", {"head": head}))
			continue
		if left.has(nm):
			out.append(reply("plan_left_off", {"head": head, "where": _where_written(built),
				"most": roundi(TableLook.NUDGE_MOST * 100.0), "rests": built.has("on"), "known": why.has(nm),
				"why": String(why.get(nm, ""))}))
			continue
		var k := float(built.get("scale", 1.0))
		var d: Dictionary = by_name.get(nm, {})
		if not d.is_empty():
			d["worked"] = built_to_work(raw)
		var said := {"head": head, "where": _where_written(built), "scaled": absf(k - 1.0) > 0.005, "scale": roundi(k * 100.0),
			"rests": d.has("on"), "on": String(d.get("on", "")),
			"up": PropStudio.cm(float(d.get("base", 0.0)) * 0.01) if d.has("on") else "",
			"seen": d.has("foot"), "carded": _carded()}
		if d.has("foot"):
			var notes := ""
			for n: Variant in written_notes(d)["lines"]:
				notes += "; " + String(n)
			said.merge({"x": PropStudio.cm(float((d["foot"] as Vector2).x) * 0.01),
				"z": PropStudio.cm(float((d["foot"] as Vector2).y) * 0.01), "height": PropStudio.cm(float(d["height"]) * 0.01),
				"room": _shows(float(d["room"]) * 0.01), "notes": notes, "hands": bool(d.get("hands", false))})
		else:
			said["room"] = _shows(_room_at(built))
		out.append(reply("plan", said))
	return out


## A height its spot shows, in words (INF where the frame's top never comes down over it).
func _shows(m: float) -> String:
	return reply("any_height") if is_inf(m) else PropStudio.cm(m)


## Where thing [param t] (made safe) is written to stand, in words: at its `at`, and on what it rests on.
func _where_written(t: Dictionary) -> String:
	if not _needs_place(t):
		return reply("where", {"box": t.get("holds_cards") == true, "draped": t.get("holds_cards") != true})
	var on := String(t["on"]) if t.get("on") is String else ""
	if not t.has("at"):
		return reply("where", {"over": not on.is_empty(), "loose": on.is_empty(), "on": on})
	return reply("where", {"at": _cm2(Vector2(float(t["at"][0]), float(t["at"][1]))), "on": on,
		"turn": roundi(float(t.get("turn", 0.0)))})


## Where a thing that is never placed stands ([method _needs_place]), in words: the cards' box where the table keeps it, a strand
## along its path.
func _stands_by(t: Dictionary) -> String:
	return reply("stands_by", {"box": t.get("holds_cards") == true})


## Why no table can be stood in this run, in words.
func _why_unstood() -> String:
	return reply("why_unstood", {"see": _can_see()})


## How far what is built rises past the top of the picture where its plate now stands, meters ([method
## TableThings.model_cut_by]): 0 or less, all of it is seen.
func _model_cut() -> float:
	var designed := episode.model() if episode != null else {}
	if designed.is_empty():
		return 0.0
	var ready := _assembly.duplicate()
	ready["model"] = designed
	var lay := TableLook.layout_of(episode.seed, TableLook.game_of(plan))
	return TableThings.model_cut_by(Assembly.sanitize(ready), lay["camera"], float(lay["fov"]))


## How tall a thing written at [param t]'s `at` can stand and be seen whole, meters ([method
## TableLook.headroom_at]) - INF where it is not written.
func _room_at(t: Dictionary) -> float:
	if not t.has("at"):
		return INF
	var lay := TableLook.layout_of(episode.seed, TableLook.game_of(plan))
	return TableLook.headroom_at(lay["camera"], float(lay["fov"]), Tables.ORIGIN + Vector2(float(t["at"][0]), float(t["at"][1]))
		* 0.01)


## Whether thing [param t] can be placed on the blueprint: a strand's path already says where it lies, and a shoebox the cards are
## kept in settles in the middle of the table by itself ([method DeckBox.build]).
func _needs_place(t: Dictionary) -> bool:
	if t.get("holds_cards") == true and String(TableLook.staging_of(plan).get("box_style", "open")) == "shoebox":
		return false
	return not Props.draped(t)


## Each thing's number, by name: its place in the order put.
func _numbers() -> Dictionary:
	var out := {}
	for i in _things.size():
		out[String((_things[i] as Dictionary).get("name", ""))] = i + 1
	return out


## The things placed on the blueprint, by name - and those yet to be.
func _placeable() -> PackedStringArray:
	var out := PackedStringArray()
	for t: Variant in _things:
		if _needs_place(t):
			out.append(String((t as Dictionary).get("name", "")))
	return out


func _unplaced() -> PackedStringArray:
	var out := PackedStringArray()
	for t: Variant in _things:
		if _needs_place(t) and not _placed(t):
			out.append(String((t as Dictionary).get("name", "")))
	return out


## What thing [param t] rests on ([method LayoutPlacer.rest_on]): the name of another thing of the draft its `on` names, "" where
## it stands on the table.
func _rest_of(t: Dictionary) -> String:
	var i := _named(String(t["on"]) if t.get("on") is String else "")
	if i < 0 or String((_things[i] as Dictionary).get("name", "")) == String(t.get("name", "")):
		return ""
	return String((_things[i] as Dictionary)["name"])


## Whether thing [param t] is placed: written where it stands, or resting on a thing that is (a circle of things resting on each
## other is none).
func _placed(t: Dictionary) -> bool:
	var seen := {}
	var cur := t
	while not cur.has("at"):
		var on := _rest_of(cur)
		if on.is_empty() or seen.has(on):
			return false
		seen[String(cur.get("name", ""))] = true
		cur = _things[_index_of(on)]
		if not _needs_place(cur):
			return true
	return true


## The draft as a picture shows it: every thing but those not yet placed, which wait off the table - a
## spot the table found for one would pass for the set dresser's.
func _on_table() -> Dictionary:
	var out := draft()
	out["things"] = (out["things"] as Array).filter(func(t: Variant) -> bool:
		return t is Dictionary and (not _needs_place(t) or _placed(t)))
	return out


## The table from above: a plan of the draft on the episode's own table.
func _overhead() -> Dictionary:
	if _looks >= LOOKS:
		return {"text": _looks_line(false), "error": true}
	if not _can_stand():
		return {"text": reply("unstood", {"why": _why_unstood()})}
	var got: Dictionary = await _preview.overhead(_on_table())
	if got.has("error"):
		return {"text": reply("unseen_above", {"error": String(got["error"])}), "error": true}
	_looks += 1
	var lines := PackedStringArray([reply("overhead")])
	lines.append_array(_describe_table())
	lines.append(reply("judge_overhead", {"carded": _carded()}))
	lines.append(_looks_line(true))
	return {"text": "\n".join(lines), "images": [got["image"]]}


## The table itself in words, as it will be built - and whatever had to change on the way.
func _describe_table() -> PackedStringArray:
	var notes := PackedStringArray()
	var raw := draft()
	var mats := Props.sanitize(raw, _look.get("palette", TableLook.FALLBACK_PALETTE))["materials"] as Dictionary
	var safe := Tables.sanitize(raw.get("top"), raw.get("layers"), mats, _look.get("palette", TableLook.FALLBACK_PALETTE), notes)
	var out := PackedStringArray([reply("table", {"table": Tables.summary(safe)})])
	if not _layers_put:
		out.append(reply("no_layers"))
	for n in notes:
		out.append("  - " + n)
	return out


func _layer_of(name: String) -> int:
	for i in _layers.size():
		if String((_layers[i] as Dictionary).get("name", "")) == name:
			return i
	return -1


func _watch(args: Dictionary) -> Dictionary:
	var nm := String(args.get("name", "")).strip_edges()
	if _effect_of(nm) < 0:
		if _light_part(nm):
			return await _watch_light(nm)
		return {"text": reply("nothing_moves", {"name": nm, "air": _effect_names(), "light": _light_names()}), "error": true}
	var safe := _safe()
	var built := {}
	for e: Variant in safe.get("effects", []):
		if String((e as Dictionary).get("name", "")) == nm:
			built = e
	if built.is_empty():
		return {"text": reply("unbuilt", {"name": nm, "troubles": "; ".join(_air_troubles(_effects[_effect_of(nm)]))}),
			"error": true}
	if _looks >= LOOKS:
		return {"text": _looks_line(false), "error": true}
	if not _can_stand():
		return {"text": reply("air_unstood", {"why": _why_unstood()})}
	var got: Dictionary = await _preview.watch(_on_table(), nm)
	if got.has("error"):
		return {"text": reply("unwatched", {"name": nm, "error": String(got["error"])}), "error": true}
	_looks += 1
	var burst := bool(got.get("burst", false))
	var frames := PackedStringArray()
	for f: Variant in got.get("frames", []):
		frames.append(reply("frame_after", {"s": "%.2f" % float(f)}) if burst else reply("frame_on", {"s": roundi(float(f))}))
	var lines := PackedStringArray(_describe_air([nm]))
	lines.append(reply("pictures", {"frames": ", ".join(frames), "burst": burst}))
	lines.append(reply("judge_air", {"carded": _carded()}))
	lines.append(_looks_line(true))
	return {"text": "\n".join(lines), "images": [got["image"]]}


## The name's color over this table: kept in the draft, and - where a table can be stood - the
## opening photographed with it, and how far it stands out from what is behind it.
func _choose_title(args: Dictionary) -> Dictionary:
	var c := String(args["color"]).strip_edges() if args.get("color") is String else ""
	if not Colors.is_color(c):
		return {"text": reply("not_color", {"color": str(args.get("color", ""))}), "error": true}
	_title = {"color": c, "why": String(args["why"]).strip_edges() if args.get("why") is String else ""}
	var lines := PackedStringArray([reply("printed", {"color": c})])
	if _looks >= LOOKS:
		lines.append(_looks_line(false))
		return {"text": "\n".join(lines)}
	if not _can_stand():
		lines.append(reply("title_unstood", {"why": _why_unstood()}))
		return {"text": "\n".join(lines)}
	var got: Dictionary = await _preview.opening(_on_table())
	if got.has("error"):
		return {"text": reply("unopened", {"error": String(got["error"])}), "error": true}
	_looks += 1
	lines.append(reply("opening", {"contrast": "%.1f" % float(got["contrast"])}))
	lines.append(reply("judge_title"))
	lines.append(_looks_line(true))
	return {"text": "\n".join(lines), "images": [got["image"]]}


func _submit() -> Dictionary:
	var safe := _safe()
	if (safe["things"] as Array).is_empty():
		return {"text": reply("nothing_built"), "error": true}
	# placed before it is handed in, once asked
	var waiting := _unplaced()
	if not waiting.is_empty() and not _warned_unplaced:
		_warned_unplaced = true
		return {"text": reply("unplaced", {"names": ", ".join(waiting)}), "error": true}
	# seen before it is handed in: once, where a table can be stood at all
	if not _set_since_change and not _warned and _can_stand() and _looks < LOOKS:
		_warned = true
		return {"text": reply("unseen"), "error": true}
	# and all of what is built in the picture, once asked
	var cut := _model_cut()
	if cut > 0.0 and not _warned_cut:
		_warned_cut = true
		return {"text": reply("model_cut_off", {"cm": "%.0f" % ceilf(cut * 100.0)}), "error": true}
	# and nothing out of the shot for nobody, once asked: a thing nobody sees, that the work never fetches and that gives the
	# picture nothing, is built for nobody
	if not _idle.is_empty() and not _warned_unseen:
		_warned_unseen = true
		return {"text": reply("idle", {"names": ", ".join(PackedStringArray(_idle))}), "error": true}
	# and its name given a color, once asked
	if _title.is_empty() and not _warned_title:
		_warned_title = true
		return {"text": reply("untitled"), "error": true}
	var raw := draft()
	var path := dir.path_join(SUBMITTED)
	var err := Files.write_text(path, JSON.stringify(raw, "\t"))
	if not err.is_empty():
		return {"text": reply("unwritten", {"error": err}), "error": true}
	submitted = true
	var n := (safe["things"] as Array).size()
	return {"text": reply("handed_in", {"things": n, "one": n == 1})}


# --- the light ----------------------------------------------------------------------------------------

## The light put, part by part ([Lights]): each part given replaces the last, and null takes it away;
## what the sun falls through, the lamps and the shadows go in by name - an entry replaces the one of its
## name - and an empty list takes them all away.
func _merge_light(d: Dictionary) -> void:
	_light_put = true
	for k: Variant in d:
		var key := String(k)
		var v: Variant = d[k]
		if v == null:
			_light.erase(key)
		elif key in ["through", "lamps", "shadows"] and v is Array:
			if (v as Array).is_empty():
				_light[key] = []
				continue
			var list: Array = (_light.get(key, []) as Array).duplicate(true) if _light.get(key) is Array else []
			for e: Variant in v:
				var nm := String((e as Dictionary).get("name", "")).strip_edges() if e is Dictionary else ""
				var at := -1
				for i in list.size():
					if not nm.is_empty() and list[i] is Dictionary \
						and String((list[i] as Dictionary).get("name", "")).strip_edges() == nm:
						at = i
				var entry: Variant = (e as Dictionary).duplicate(true) if e is Dictionary else e
				if at >= 0:
					list[at] = entry
				else:
					list.append(entry)
			_light[key] = list
		else:
			_light[key] = (v as Dictionary).duplicate(true) if v is Dictionary else v


## The sound in words, as it will be heard: what it is, everything that had to change, and the wind it
## follows - the light's, heard in open air when the sound says nothing of it.
func _describe_sound() -> PackedStringArray:
	var notes := PackedStringArray()
	Soundscape.sanitize(_sound, notes)
	var light: Dictionary = _light.duplicate(true) if _light_put else {}
	var made := Soundscape.of_table({"sound": _sound, "light": light}, episode.seed)
	var out := PackedStringArray()
	if (made["sound"] as Dictionary).is_empty():
		out.append(reply("no_sound"))
	else:
		out.append(reply("sound", {"sound": Soundscape.summary(made["sound"])}))
	if not _sound.has("wind") \
		and ((Lights.sanitize(light) if not light.is_empty() else {}).get("wind", {}) as Dictionary).size() > 0:
		out.append(reply("wind_silent"))
	if not _sound.has("ride") and not Rides.sanitize(_ride).is_empty():
		out.append(reply("ride_unheard"))
	elif _sound.has("ride") and Rides.sanitize(_ride).is_empty():
		out.append(reply("ride_silent"))
	for n in notes:
		out.append("  - " + n)
	return out


## The ride in words, as it will be felt: what it is aboard and how it shakes - the knocks, how often a hard
## jolt comes - what had to change, and what on the table moves with it.
func _describe_ride() -> PackedStringArray:
	var notes := PackedStringArray()
	var ride := Rides.sanitize(_ride, notes)
	var out := PackedStringArray()
	if ride.is_empty():
		out.append(reply("no_ride"))
	else:
		var p := Rides.plan(ride, hash([episode.seed, "ride"]))
		var jolts := (p["starts"] as PackedFloat32Array).size()
		var how := PackedStringArray()
		if float(p["period"]) > 0.0:
			how.append(reply("knock", {"s": str(snappedf(float(p["period"]), 0.1))}))
		if (p["patter"] as Vector2).x > 0.0:
			how.append(reply("patter", {"n": str(snappedf((p["patter"] as Vector2).x, 0.1))}))
		how.append(reply("jolt", {"s": roundi(Lights.HORIZON / float(maxi(jolts, 1)))}) if jolts > 0 else reply("no_jolt"))
		out.append(reply("ride", {"ride": Rides.summary(ride), "how": ", ".join(how)}))
	var moving := PackedStringArray()
	for t: Variant in _safe()["things"]:
		var kinds := _moves_in((t as Dictionary).get("parts", []))
		if not kinds.is_empty():
			moving.append("%s (%s)" % [String((t as Dictionary).get("name", "")), ", ".join(kinds)])
	if not moving.is_empty():
		out.append(reply("moving", {"moving": "; ".join(moving)}))
	elif not ride.is_empty():
		out.append(reply("none_moving"))
	if not ride.is_empty() and not _sound.has("ride"):
		out.append(reply("ride_unheard"))
	for n in notes:
		out.append("  - " + n)
	return out


## The moves among [param parts] (made safe), groups and all: "sways", "a needle", ...
func _moves_in(parts: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for q: Variant in parts:
		var d: Dictionary = q
		if d.get("move") is Dictionary and not (d["move"] as Dictionary).is_empty():
			out.append(reply("move_kind", {String((d["move"] as Dictionary)["kind"]): true}))
		if d.get("parts") is Array:
			out.append_array(_moves_in(d["parts"]))
	return out


## A part of the light taken off by [param name]: what the sun falls through, a lamp or a shadow, by its
## name; or "sun", "sky", "clouds", "wind", "birds" - or "light", all of it (the table then lit as every table was).
func _unlight(name: String) -> bool:
	if not _light_put:
		return false
	var low := name.to_lower()
	if low == "light":
		_light = {}
		return true
	if low in ["sun", "sky", "clouds", "wind", "birds"] and _light.has(low):
		_light.erase(low)
		return true
	for key: Variant in ["through", "lamps", "shadows"]:
		var list: Array = _light.get(key, []) if _light.get(key) is Array else []
		for i in list.size():
			if list[i] is Dictionary and String((list[i] as Dictionary).get("name", "")).strip_edges() == name:
				list.remove_at(i)
				return true
	return false


## The light in words, as it will be built: what it is and everything that had to change; where the sun
## falls - how much of the table the camera sees, and of where the cards lie, it reaches through what it
## falls through; how the weather runs in the first ten minutes; and every lamp moved up out of the shot.
func _describe_light() -> PackedStringArray:
	var notes := PackedStringArray()
	var light := Lights.sanitize(_light, notes)
	var out := PackedStringArray()
	if light.is_empty():
		out.append(reply("no_light"))
		for n in notes:
			out.append("  - " + n)
		return out
	out.append(reply("light", {"light": Lights.summary(light)}))
	for n in notes:
		out.append("  - " + n)
	var seed := hash([episode.seed, "light"])
	var lay := TableLook.layout_of(episode.seed, TableLook.game_of(plan))
	var cam: Transform3D = lay["camera"]
	var fov := float(lay["fov"])
	var middle := Vector3(Tables.ORIGIN.x, 0.0, Tables.ORIGIN.y)
	var sun: Dictionary = light["sun"]
	if not sun.is_empty() and not (light["through"] as Array).is_empty():
		var seen := TableLook.seen_points(cam, fov, _safe()["top"])
		var geom := Lights.screens_of(light, middle, AABB(Vector3(-1.2, -0.1, -0.9), Vector3(2.4, 0.8, 1.8)), seen, seed)
		var s := Lights.sun_dir(sun)
		out.append(reply("sun_reach", {"seen": roundi(Lights.coverage(geom, s, seen, 0.0) * 100.0), "carded": _carded(),
			"cards": roundi(Lights.coverage(geom, s, TableLook.card_points(), 0.0) * 100.0)}))
	var w := Lights.weather(light, seed)
	if not (light["clouds"] as Dictionary).is_empty():
		if float(w["cloud"]) >= 0.99:
			out.append(reply("clouds_over"))
		elif int(w["passings"]) == 0:
			out.append(reply("clouds_none", {"cloud": roundi(float(w["cloud"]) * 100.0)}))
		else:
			var last: Array = w["lasting"]
			out.append(reply("clouds", {"cloud": roundi(float(w["cloud"]) * 100.0), "passings": int(w["passings"]),
				"one": int(w["passings"]) == 1, "range": roundi(float(last[0])) != roundi(float(last[1])),
				"least": roundi(float(last[0])), "most": roundi(float(last[1]))}))
	if not (light["birds"] as Dictionary).is_empty():
		out.append(reply("birds", {"birds": int(w["birds"]), "one": int(w["birds"]) == 1, "over": "%.1f" % float(w["over"])}))
	out.append_array(_describe_wind(light))
	var in_shot := func(at: Vector3) -> bool: return Cameras.in_shot(cam, fov, at)
	var lamps_at := {}
	for l: Variant in light["lamps"]:
		var place := Lights.lamp_place(l, middle, in_shot)
		lamps_at[String((l as Dictionary)["name"])] = place["at"]
		if bool(place["moved"]):
			out.append(reply("lamp_moved", {"name": String((l as Dictionary)["name"]),
				"cm": roundi((place["at"] as Vector3).y * 100.0)}))
	out.append_array(_describe_shadows(light, lamps_at, in_shot))
	return out


## Where each shadow out of the shot falls, in words: how much of the table the camera sees, and of where
## the cards lie, its outline covers, on which part of the table, whether it moves - and whether it was
## raised along its light's ray to stay out of the shot and clear of the table.
func _describe_shadows(light: Dictionary, lamps_at: Dictionary, in_shot: Callable) -> PackedStringArray:
	var out := PackedStringArray()
	var casters: Array = light.get("shadows", [])
	if casters.is_empty():
		return out
	var lay := TableLook.layout_of(episode.seed, TableLook.game_of(plan))
	var seen := TableLook.seen_points(lay["camera"], float(lay["fov"]), _safe()["top"])
	var cards := TableLook.card_points()
	var middle := Vector3(Tables.ORIGIN.x, 0.0, Tables.ORIGIN.y)
	var stage := {"middle": middle, "bounds": AABB(Vector3(-1.0, -0.1, -0.7), Vector3(2.0, 0.65, 1.3)), "in_shot": in_shot}
	var s := Lights.sun_dir(light["sun"]) if not (light["sun"] as Dictionary).is_empty() else Vector3.UP
	out.append(reply("shadows"))
	for c: Variant in casters:
		var d: Dictionary = c
		var meshes := Lights.caster_meshes(d["parts"])
		var place := Lights.caster_place(d, meshes, light, stage, lamps_at)
		var by := String(d["around"]) if not String(d["around"]).is_empty() else String(d["by"])
		var outlines := Lights.caster_outlines(meshes, place["xform"], s, lamps_at.get(by) if by != "sun" else null)
		var on := 0
		var sum := Vector2.ZERO
		for p in seen:
			if Lights.in_outlines(outlines, Vector2(p.x, p.z)):
				on += 1
				sum += Vector2(p.x, p.z)
		var on_cards := 0
		for p in cards:
			if Lights.in_outlines(outlines, Vector2(p.x, p.z)):
				on_cards += 1
		var kind := String((d["move"] as Dictionary)["kind"])
		var said := {"name": String(d["name"]), "kind": kind, "around": not String(d["around"]).is_empty(), "by": by,
			"carded": _carded(),
			"sun": by == "sun", "misses": on == 0, "raised": bool(place["moved"]),
			"cm": roundi((place["middle"] as Vector3).y * 100.0) if bool(place["moved"]) else 0}
		if on > 0:
			var at := sum / float(on)
			said.merge({"seen": roundi(100.0 * on / maxf(float(seen.size()), 1.0)),
				"where": _where_on_table(at - Vector2(middle.x, middle.z)),
				"cards": roundi(100.0 * on_cards / maxf(float(cards.size()), 1.0))})
		out.append(reply("shadow", said))
	return out


## Where on the table a point (x, z from the middle of the reading, meters) is, in words.
func _where_on_table(p: Vector2) -> String:
	return reply("over", {"far": p.y < -0.2, "near": p.y > 0.12, "left": p.x < -0.18, "right": p.x > 0.18,
		"middle": p.x >= -0.18 and p.x <= 0.18})


## The light in a line, for the table's own picture: what it is, and what moves in it that a still
## picture does not show.
func _light_line(safe: Dictionary) -> String:
	var light: Dictionary = safe.get("light", {})
	if light.is_empty():
		return ""
	var clouds := not (light["clouds"] as Dictionary).is_empty()
	var birds := not (light["birds"] as Dictionary).is_empty()
	var moving := ", ".join(_light_moving())
	return reply("light_line", {"light": Lights.summary(light), "still": clouds or birds, "sun_out": clouds,
		"both": clouds and birds, "no_bird": birds, "moving": moving, "many": moving.contains(",")})


## Whether [param name] is a part of the light that moves: "clouds", "birds", or something the sun falls
## through or a lamp, by its name.
## The wind in words: how often it gusts in the first ten minutes and how hard, and - for what drifts in
## the air - how many of those gusts lift what lies on the cloth.
func _describe_wind(light: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var wind: Dictionary = light.get("wind", {})
	var drifts: Array = []
	for e: Variant in _safe().get("effects", []):
		if String((e as Dictionary)["kind"]) == "drift":
			drifts.append(e)
	if wind.is_empty() and drifts.is_empty():
		return out
	var p := Winds.plan(wind, hash([episode.seed, "wind"]))
	var n := 0
	var most := 0.0
	for i in (p["starts"] as PackedFloat32Array).size():
		if float((p["starts"] as PackedFloat32Array)[i]) < 600.0:
			n += 1
			most = maxf(most, float((p["peaks"] as PackedFloat32Array)[i]))
	out.append(reply("wind", {"written": not wind.is_empty(), "gusts": n, "one": n == 1, "most": "%.1f" % most,
		"breeze": "%.1f" % float(p["breeze"])}))
	for d: Variant in drifts:
		var e: Dictionary = d
		if float(e["grip"]) >= 0.999:
			out.append(reply("held_fast", {"name": String(e["name"])}))
			continue
		var lift := Drifts.LIFT.x + (Drifts.LIFT.y - Drifts.LIFT.x) * float(e["grip"])
		var lifts := 0
		for i in (p["starts"] as PackedFloat32Array).size():
			if float((p["starts"] as PackedFloat32Array)[i]) < 600.0 and float((p["peaks"] as PackedFloat32Array)[i]) >= lift:
				lifts += 1
		out.append(reply("lifts", {"name": String(e["name"]), "lifts": lifts, "lift": "%.1f" % lift}))
	return out


func _light_part(name: String) -> bool:
	var light := Lights.sanitize(_light)
	if light.is_empty():
		return false
	if name.to_lower() == "clouds":
		return not (light["clouds"] as Dictionary).is_empty()
	if name.to_lower() == "birds":
		return not (light["birds"] as Dictionary).is_empty()
	if name.to_lower() == "wind":
		return not (light["wind"] as Dictionary).is_empty()
	for key: Variant in ["through", "lamps", "shadows"]:
		for e: Variant in light[key]:
			if String((e as Dictionary)["name"]) == name:
				return true
	return false


## What moves in the light, by name, in words: [method _light_moving], or that nothing does.
func _light_names() -> String:
	var out := _light_moving()
	return ", ".join(out) if not out.is_empty() else reply("still_light")


## What moves in the light, by name: clouds, birds, what the sun falls through when it stirs, every lamp
## that is not steady.
func _light_moving() -> PackedStringArray:
	var light := Lights.sanitize(_light)
	var out := PackedStringArray()
	if not light.is_empty():
		if not (light["clouds"] as Dictionary).is_empty():
			out.append("clouds")
		if not (light["birds"] as Dictionary).is_empty():
			out.append("birds")
		if not (light["wind"] as Dictionary).is_empty():
			out.append("wind")
		for g: Variant in light["through"]:
			if float((g as Dictionary).get("sway", 0.0)) > 0.0 \
				and String((g as Dictionary)["kind"]) in ["blinds", "leaves", "fronds", "branches", "awning", "parasol"]:
				out.append(String((g as Dictionary)["name"]))
		for l: Variant in light["lamps"]:
			if String((Lights.LAMPS[String((l as Dictionary)["look"])] as Dictionary)["flicker"]) != "steady" \
				or bool((l as Dictionary).get("failing", false)):
				out.append(String((l as Dictionary)["name"]))
		for c: Variant in light.get("shadows", []):
			if String(((c as Dictionary)["move"] as Dictionary)["kind"]) != "still":
				out.append(String((c as Dictionary)["name"]))
	return out


## A moving part of the light watched on the episode's own table: four pictures as it moves.
func _watch_light(nm: String) -> Dictionary:
	if _looks >= LOOKS:
		return {"text": _looks_line(false), "error": true}
	if not _can_stand():
		return {"text": reply("light_unstood", {"why": _why_unstood()})}
	var got: Dictionary = await _preview.watch_light(_on_table(), nm)
	if got.has("error"):
		return {"text": reply("unwatched", {"name": nm, "error": String(got["error"])}), "error": true}
	_looks += 1
	var frames := PackedStringArray()
	for f: Variant in got.get("frames", []):
		frames.append(reply("frame_in", {"s": "%.2f" % float(f)}))
	var lines := PackedStringArray([String(got.get("what", ""))])
	lines.append(reply("pictures", {"frames": ", ".join(frames), "burst": false}))
	lines.append(reply("judge_light", {"carded": _carded()}))
	lines.append(_looks_line(true))
	return {"text": "\n".join(lines), "images": [got["image"]]}


# --- what the builder makes of the draft --------------------------------------------------------------

## The draft made safe, as the table will build it.
func _safe() -> Dictionary:
	return TableLook.sanitize_table(draft(), _look)


## One block per thing named: its place, its size, its flames - and everything the builder could
## not make as written.
func _describe(names: Array) -> PackedStringArray:
	var safe := _safe()
	var out := PackedStringArray()
	for nm: Variant in names:
		var at := _index_of(String(nm))
		if at < 0:
			continue
		var raw: Dictionary = _things[at]
		var troubles := _troubles(raw)
		var built := {}
		for t: Variant in safe["things"]:
			if String((t as Dictionary).get("name", "")) == String(nm):
				built = t
				break
		if built.is_empty():
			out.append(reply("unbuilt_thing", {"number": at + 1, "name": String(nm), "troubles": "; ".join(troubles)}))
			continue
		var b := Props.build(built, safe["materials"], hash([episode.seed, at, "describe"]))
		var box: AABB = b["size"]
		var node: Node3D = b["node"]
		var shrunk := node.get_child_count() > 0 and (node.get_child(0) as Node3D).scale.x < 0.999
		var flames := (b["wicks"] as Array).size()
		var moves := _moves_line(b)
		var over := int(b.get("over", 0))
		var top := Resting.top_of(node)
		node.free()
		var group := String(built.get("group", ""))
		var count := _count_parts(built.get("parts", []))
		var k0 := float(built.get("scale", 1.0))
		out.append(reply("thing", {"number": at + 1, "name": String(nm), "where": _where_written(built), "group": group,
			"size": PropStudio.size_text(box), "parts": count, "one": count == 1, "lit": flames > 0, "flames": flames,
			"one_flame": flames == 1, "top": bool(top["holds"]),
			"top_w": PropStudio.cm((top["size"] as Vector2).x * k0), "top_d": PropStudio.cm((top["size"] as Vector2).y * k0),
			"top_up": PropStudio.cm(float(top["up"]) * k0)}))
		if not moves.is_empty():
			out.append(reply("moves", {"moves": moves}))
		if shrunk:
			troubles.append(reply("shrunk", {"cm": roundi(Props.MAX_SIZE)}))
		if over > 0:
			troubles.append(reply("triangles", {"most": Props.MAX_TRIANGLES, "over": over, "one": over == 1}))
		var wrote := 0
		for p: Variant in raw.get("parts", []) if raw.get("parts") is Array else []:
			if p is Dictionary:
				wrote += Props.flames_written(p as Dictionary)
		if wrote > flames:
			troubles.append(reply("unlit", {"unlit": wrote - flames, "things": TableLook.MAX_CANDLES,
				"flames": Props.MAX_FLAMES}))
		var k := float(built.get("scale", 1.0))
		var room := _room_at(built)
		if box.size.y * k > room + 0.005:
			troubles.append(reply("too_tall", {"height": PropStudio.cm(box.size.y * k), "room": PropStudio.cm(room)}))
		for tr in troubles:
			out.append("   - " + tr)
	return out


## What moves in a built thing ([method Props.build]'s [param b]), in words: each kind, how many, where it is
## held and how fast it rings on this draft's ride - and whether anything moves it at all.
func _moves_line(b: Dictionary) -> String:
	var movers: Array = b.get("movers", [])
	if movers.is_empty():
		return ""
	var ride := Rides.plan(Rides.sanitize(_ride), hash([episode.seed, "ride"]))
	var kinds := {}
	for m: Variant in movers:
		var md: Dictionary = m
		var k := String((md["move"] as Dictionary)["kind"])
		if not kinds.has(k):
			var r := Rides.responder(ride, md["move"], float(md["reach"]) * float(b.get("sized", 1.0)), 1)
			kinds[k] = {"n": 0, "hz": float(r["w"]) / TAU, "at": md["pivot"]}
		(kinds[k] as Dictionary)["n"] = int((kinds[k] as Dictionary)["n"]) + 1
	var out := PackedStringArray()
	for k: Variant in kinds:
		var d: Dictionary = kinds[k]
		var at: Vector3 = d["at"]
		out.append(reply("mover", {"kind": k, "many": int(d["n"]) > 1, "n": int(d["n"]), "x": str(snappedf(at.x * 100.0, 0.1)),
			"y": str(snappedf(at.y * 100.0, 0.1)), "z": str(snappedf(at.z * 100.0, 0.1)),
			"hz": "" if k in ["needle", "rock"] else str(snappedf(float(d["hz"]), 0.1))}))
	var still := ride.is_empty() and not (_light_put and not (Lights.sanitize(_light).get("wind", {}) as Dictionary).is_empty())
	return reply("movers", {"movers": "; ".join(out), "still": still})


## What the builder cannot make of thing [param t] as written: one line each.
func _troubles(t: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	if not (t.get("parts") is Array) or (t["parts"] as Array).is_empty():
		out.append(reply("no_parts"))
		return out
	_part_troubles(t["parts"], 0, [Props.MAX_PARTS], "", out)
	var place := String(t.get("place", "")).strip_edges().to_lower()
	if not t.has("at") and not place.is_empty() and not TableLook.ZONES.has(place):
		out.append(reply("not_place", {"place": place}))
	if t.has("at") \
		and not (t["at"] is Array and (t["at"] as Array).size() == 2 and TableLook._is_num(t["at"][0])
		and TableLook._is_num(t["at"][1])):
		out.append(reply("at_unplaced"))
	if t.get("on") is String and not String(t["on"]).strip_edges().is_empty() and _rest_of(t).is_empty():
		out.append(reply("rests_on_nothing", {"on": String(t["on"]).strip_edges()}))
	return out


func _part_troubles(list: Array, depth: int, budget: Array, path: String, out: PackedStringArray) -> void:
	for i in list.size():
		var where := "%s%d" % [path, i + 1]
		if int(budget[0]) <= 0:
			out.append(reply("past_parts", {"part": where, "most": Props.MAX_PARTS}))
			return
		if not (list[i] is Dictionary):
			out.append(reply("not_part", {"part": where}))
			continue
		var d: Dictionary = list[i]
		if d.get("parts") is Array:
			if depth >= Props.MAX_DEPTH:
				out.append(reply("too_deep", {"part": where, "most": Props.MAX_DEPTH}))
			else:
				_part_troubles(d["parts"], depth + 1, budget, where + ".", out)
			continue
		var shape := String(d.get("shape", "")).strip_edges().to_lower()
		if not Props.SHAPES.has(shape):
			out.append(reply("not_shape", {"part": where, "shape": str(d.get("shape", ""))}))
			continue
		if shape == "lathe" \
			and Props._points2(d.get("profile"), Vector2(0.0, -1.0), Vector2(Props.MAX_SIZE, Props.MAX_SIZE)).size() < 2:
			out.append(reply("lathe_short", {"part": where}))
			continue
		if shape == "tube" and Props._points3(d.get("path"), Props.MAX_SIZE).size() < 2:
			out.append(reply("tube_short", {"part": where}))
			continue
		if shape == "sculpt":
			var strokes := Props._strokes(d.get("strokes"))
			if strokes.is_empty():
				out.append(reply("sculpt_bare", {"part": where}))
				continue
			# a rod thinner than the sculpt is cut comes out broken: said before it is built, with how thick to make it
			var cut := Props.sculpt_cut(PropPart.of({"strokes": strokes, "mirror": Props._flag(d.get("mirror"))}))
			var thin: Array = cut["thin"]
			for si in thin.size():
				if float(thin[si]) < float(cut["cell"]) * 0.6:
					out.append(reply("sculpt_thin", {"part": where, "stroke": si + 1,
						"thick": str(snappedf(float(thin[si]), 0.01)), "cell": str(snappedf(float(cut["cell"]), 0.01))}))
		var mv := PackedStringArray()
		Rides.sanitize_move(d.get("move"), mv)
		for n in mv:
			out.append(reply("part_note", {"part": where, "note": n}))
		if d.get("move") != null and mv.is_empty() and (Props._flag(d.get("wick")) or d.get("wicks") != null):
			out.append(reply("flame_still", {"part": where}))
		if d.has("warp") and not (d["warp"] is Dictionary):
			out.append(reply("warp_bad", {"part": where}))
		elif d.get("warp") is Dictionary:
			for k: Variant in (d["warp"] as Dictionary):
				if not (Props.WARPS.has(String(k)) or String(k) in ["scale", "lean"]):
					out.append(reply("warp_unknown", {"part": where, "warp": String(k)}))
		budget[0] = int(budget[0]) - 1
		var names: Array = d["material"] if d.get("material") is Array else [d.get("material", "")]
		for m: Variant in names:
			if m is Dictionary:
				continue
			var nm := String(m).strip_edges() if m is String else ""
			if nm.is_empty():
				out.append(reply("no_material", {"part": where}))
			elif not _materials.has(nm) and not Props.MATERIALS.has(nm.to_lower()):
				out.append(reply("unknown_material", {"part": where, "material": nm}))


## What the builder cannot make of material [param m] as written.
func _material_troubles(name: String, m: Variant) -> PackedStringArray:
	var out := PackedStringArray()
	if not (m is Dictionary):
		out.append(reply("material_not", {"name": name}))
		return out
	var d: Dictionary = m
	var kind := String(d.get("kind", "")).strip_edges().to_lower()
	if not Props.MATERIALS.has(kind):
		out.append(reply("material_kind", {"name": name, "kind": kind}))
	if not Props._is_color(d.get("color", "")):
		out.append(reply("material_color", {"name": name}))
	if d.has("play") and not Props.PLAYS.has(String(d["play"]).strip_edges().to_lower()):
		out.append(reply("material_play", {"name": name, "play": str(d["play"])}))
	return out


static func _count_parts(parts: Variant) -> int:
	var n := 0
	for p: Variant in parts if parts is Array else []:
		n += _count_parts((p as Dictionary)["parts"]) if (p as Dictionary).get("parts") is Array else 1
	return n


## The table as a whole against what the look asked for: lit things, and the others.
func _tally() -> String:
	var safe := _safe()
	var lit := 0
	for t: Variant in safe["things"]:
		var f := 0
		for p: Variant in (t as Dictionary).get("parts", []):
			f += Props.flames_of(p as Dictionary)
		lit += 1 if f > 0 else 0
	var others := (safe["things"] as Array).size() - lit
	var asked := clampi(int(_look.get("candles", 1)), 0, TableLook.MAX_CANDLES)
	var size := TablePrompts.table_size(episode.seed)
	return reply("tally", {"lit": lit, "one_lit": lit == 1, "asked": asked, "others": others, "one_other": others == 1,
		"least": size.x, "most": size.y})


## One block per effect named: what it is, where or when - and anything the builder could not use.
func _describe_air(names: Array) -> PackedStringArray:
	var safe := _safe()
	var out := PackedStringArray()
	for nm: Variant in names:
		var at := _effect_of(String(nm))
		if at < 0:
			continue
		var built := {}
		for e: Variant in safe.get("effects", []):
			if String((e as Dictionary).get("name", "")) == String(nm):
				built = e
		var troubles := _air_troubles(_effects[at])
		if built.is_empty():
			out.append(reply("unbuilt_air", {"name": String(nm), "troubles": "; ".join(troubles)}))
			continue
		var what := ""
		match String(built["kind"]):
			"fog":
				what = reply("fog", {"where": String(built["where"]), "density": "%.2f" % float(built["density"]),
					"height": roundi(float(built["height"]))})
			"motes":
				what = reply("motes", {"count": Effects.count_of(String(built["look"]), int(built["count"])),
					"where": String(built["where"]), "size": Effects._mm(float(built["size"])), "lit": bool(built["light"])})
			"burst":
				var which: Variant = built.get("which", "every")
				what = reply("burst", {"look": String(built["look"]), "on": String(built["on"]), "listed": which is Array,
					"times": ", ".join(PackedStringArray((which as Array).map(func(x: Variant) -> String: return str(x))))
						if which is Array else "",
					"which": "" if which is Array else String(which), "count": int(built["count"]),
					"size": Effects._mm(float(built["size"]))})
			"drift":
				what = reply("drift", {"look": String(built["look"]), "above": String(built["from"]) == "above",
					"every": roundi(float(built["every"])), "shake": roundi(float(built["shake"])),
					"size": Effects._mm(float(built["size"])), "settle": roundi(float(built["settle"]) * 100.0),
					"grip": "%.1f" % float(built["grip"]), "lies": int(built["lying"]) > 0, "lying": int(built["lying"])})
		out.append("- %s: %s" % [String(nm), what])
		for tr in troubles:
			out.append("   - " + tr)
	return out


## What the air builder cannot use of effect [param e] as written: one line each.
func _air_troubles(e: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var kind := String(e.get("kind", "")).strip_edges().to_lower()
	if not Effects.KINDS.has(kind):
		out.append(reply("air_kind", {"kind": kind, "kinds": ", ".join(PackedStringArray(Effects.KINDS.keys()))}))
		return out
	if kind == "fog" or kind == "motes":
		var where := String(e.get("where", "")).strip_edges().to_lower()
		if not TableLook.AIR.has(where):
			out.append(reply("air_where", {"where": where, "places": ", ".join(PackedStringArray(TableLook.AIR.keys()))}))
	if kind == "motes" or kind == "burst":
		var look := String(e.get("look", "")).strip_edges().to_lower()
		var looks: Dictionary = Effects.MOTES if kind == "motes" else Effects.BURSTS
		if not looks.has(look):
			out.append(reply("air_look", {"look": look, "kind": kind, "looks": ", ".join(PackedStringArray(looks.keys()))}))
		elif e.has("size") and (e["size"] is float or e["size"] is int):
			var r: Vector2 = (looks[look] as Dictionary)["sizes"]
			if float(e["size"]) < r.x or float(e["size"]) > r.y:
				out.append(reply("air_size", {"look": look, "least": Effects._mm(r.x), "most": Effects._mm(r.y)}))
		if kind == "motes" and looks.has(look) and String((looks[look] as Dictionary)["shape"]) == "speck" \
			and Props._flag(e.get("light"), false):
			out.append(reply("air_speck", {"look": look}))
	if kind == "drift":
		var look := String(e.get("look", "")).strip_edges().to_lower()
		if not Drifts.LOOKS.has(look):
			out.append(reply("drift_look", {"look": look, "looks": ", ".join(PackedStringArray(Drifts.LOOKS.keys()))}))
		elif e.has("size") and (e["size"] is float or e["size"] is int):
			var r: Vector2 = (Drifts.LOOKS[look] as Dictionary)["sizes"]
			if float(e["size"]) < r.x or float(e["size"]) > r.y:
				out.append(reply("drift_size", {"look": look, "least": Effects._mm(r.x), "most": Effects._mm(r.y)}))
		var from := String(e.get("from", "above")).strip_edges().to_lower()
		if not Drifts.FROMS.has(from):
			out.append(reply("drift_from", {"from": from, "froms": ", ".join(PackedStringArray(Drifts.FROMS.keys()))}))
	if kind == "burst":
		var on := String(e.get("on", "")).strip_edges().to_lower()
		if not TableLook.MOMENTS.has(on):
			out.append(reply("air_moment", {"on": on, "moments": ", ".join(PackedStringArray(TableLook.MOMENTS.keys()))}))
		elif on == "jumper" and not _jumps():
			out.append(reply("air_jumper"))
	return out


## A card leaps out of this episode's shuffle: its draw says so, once drawn; else the plan and the seed do.
func _jumps() -> bool:
	var draw: Variant = episode.read_json("draw")
	if draw is Dictionary and (draw as Dictionary).get("cards") is Array \
		and not ((draw as Dictionary)["cards"] as Array).is_empty():
		return bool((((draw as Dictionary)["cards"] as Array)[0] as Dictionary).get("jumper", false))
	return TableProducer.jumps(episode.seed, plan)


## The air in a line, for the table's own picture: what is in it, and that a burst is watched.
func _air_line(safe: Dictionary) -> String:
	var parts := PackedStringArray()
	var bursts := 0
	for e: Variant in safe.get("effects", []):
		var d: Dictionary = e
		match String(d["kind"]):
			"fog":
				parts.append(reply("air_fog", {"name": String(d["name"]), "where": String(d["where"])}))
			"motes":
				parts.append("%s (%s, %s)"
					% [String(d["name"]), Effects.count_of(String(d["look"]), int(d["count"])), String(d["where"])])
			"burst":
				bursts += 1
			"drift":
				parts.append(reply("air_drift", {"name": String(d["name"]), "look": String(d["look"]),
					"every": roundi(float(d["every"])), "lies": int(d["lying"]) > 0, "lying": int(d["lying"])}))
	if parts.is_empty() and bursts == 0:
		return ""
	return reply("air_line", {"still": ", ".join(parts), "bursts": bursts, "one": bursts == 1})


func _effect_of(name: String) -> int:
	for i in _effects.size():
		if String((_effects[i] as Dictionary).get("name", "")) == name:
			return i
	return -1


func _effect_names() -> String:
	var out := PackedStringArray()
	for e: Variant in _effects:
		out.append(String((e as Dictionary).get("name", "")))
	return ", ".join(out) if not out.is_empty() else reply("nothing_yet")


func _index_of(name: String) -> int:
	for i in _things.size():
		if String((_things[i] as Dictionary).get("name", "")) == name:
			return i
	return -1


## The thing [param name] names, in any case ([method TableLook.rests] matches so): its place in the draft, -1 for none.
func _named(name: String) -> int:
	var want := name.strip_edges()
	var i := _index_of(want)
	if i >= 0 or want.is_empty():
		return i
	for j in _things.size():
		if String((_things[j] as Dictionary).get("name", "")).to_lower() == want.to_lower():
			return j
	return -1


func _names() -> String:
	var out := PackedStringArray()
	for t: Variant in _things:
		out.append(String((t as Dictionary).get("name", "")))
	return ", ".join(out) if not out.is_empty() else reply("nothing_yet")


## A picture from [param take], counted - or null when none can be taken or none are left.
func _picture(take: Callable) -> Image:
	if _looks >= LOOKS or not _can_see():
		return null
	var img: Image = await take.call()
	if img != null:
		_looks += 1
	return img


func _looks_line(took: bool) -> String:
	if not _can_see():
		return reply("no_renderer")
	if _looks >= LOOKS:
		return reply("last_look") if took else reply("no_looks")
	return reply("looks_left", {"left": LOOKS - _looks})


## Whether this run can take pictures, and stand the episode's table ([TablePreview]) - a test's seam.
func _can_see() -> bool:
	return TablePreview.can_see()


func _can_stand() -> bool:
	return TablePreview.can_set()
