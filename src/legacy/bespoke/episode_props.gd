extends PropSection
class_name EpisodeProps

## EpisodeProps - a table show's props on the Props card ([PropsCard]): the table itself, what the open episode's table uses, and
## what is set aside from it.
##
##   The table the table itself and each cloth laid on it ([Described]): its picture opens the table whole in 3D; its properties -
##              size, shape, edge, base, what its top is made of and its finish; a cloth's fabric, pattern, colors, size and lie -
##              each change written into `table.json` as a hand's version, as unticking a thing is; Refine… has an agent rewrite
##              the top and cloths as a person says ([TableRefine]), in the background, its progress on the row. A cloth's ×
##              takes it off the table.
##   Used the things in `table.json`, each ticked: unticked, it moves to the table's `aside` list, which nothing stands and no
##              agent reads - the table is a hand's version then (kept, passed by Generate) and the work blocked on it goes stale
##              ([method EpisodeCard._hand_write]). Select picks it on the stage; every thing the set dresser
##              made is in the library ([ThingLibrary], [method ThingLibrary.keep_table]). Its properties are where it is moved,
##              as in every format ([constant SetPlaces.FACET]): the episode's own ([EpisodeOwn]), never a version of the table,
##              shown on the playing table at once and rested where the table is next built ([method TablePart.moved_of]).
##   Set aside  the `aside` list, each unticked: ticked, it is used again.
##
## An entry's × takes the thing off the table for good, from either list, as a hand's version too.
##
## EACH THING ON THE TABLE HAS A PADLOCK ([EpisodeOwn]), open until a hand locks it: locked, the next episode's table has it
## standing where it stood ([method FixedTable.carried]); unlocked, its set dresser sets the table without it. A new episode not
## yet set lists the things of the one it was begun from, each locked or not, until Generate sets its table: a carried thing's ×
## takes it off this episode (unlocked, listed no more), and "+ Add a prop" puts a library prop on it, listed under Used and
## placed by the set dresser when Generate sets the table.
##
## A game's model ([ModeledLand]) adds two lists, each kept from its 3D view, so what was modeled for one night can be kept in the
## library and found again on the next:
##
##   The land   each place on the board (`diorama.json`)
##   Figures    each figure modeled for the night (`minis.json`)
##
## The kept ornaments and textures its things wear ([OrnamentLibrary]) stand under Surfaces worn, each with
## Refine… and its versions ([OrnamentDesign]): every prop wearing one follows the version used.
##
## A game told in sticker pages (next/tabletop.md) adds two more, each kept in the library as it is drawn, so a night's drawings
## are drawn the same on the next ([StickerLibrary], [method TableProducer._keep_sticker]):
##
##   Characters  each character and thing its pages drew, by its model, with how many poses it has
##   Sets        each place its pages stand in
##
## Its shelves on the Dex are the library's ([LibraryProps]: kept and seen props), each offered to Use on this episode's table. A
## prop's picture is taken once and kept by its hash ([PropStudio]); a row's when it first shows.

const GROUPS := [
	{"key": "furniture", "label": "The table", "tip": "The table everything stands on and the cloths laid on it. Open one to change what it is made of, its size and shape, or have an agent refine it; open its picture to turn it in 3D."},
	{"key": "table", "label": "Used", "tip": "What this episode's table uses. Untick one to set it aside: the table is then yours, and the work done on it is blocked again on Generate."},
	{"key": "aside", "label": "Set aside", "tip": "Taken off this episode's table and kept here: tick one to use it again."},
	{"key": "board", "label": "The land",
		"tip": "The places modeled on this game's board, each in your library to find again on another night."},
	{"key": "figures", "label": "Figures",
		"tip": "The figures modeled for this game, each in your library to find again on another night."},
	{"key": "cast", "label": "Characters", "tip": "Who and what this episode's pictures drew, each painted once and stuck on every page they are in, and kept in your library: another night draws them the same."},
	{"key": "sets", "label": "Sets",
		"tip": "The places this episode's pictures stand in, each painted once and kept in your library to use again."},
	{"key": "ornaments", "label": "Surfaces worn", "tip": "The ornaments and textures from your library this episode's things wear. Refine one, or step through its versions: every prop wearing it follows."},
]
## What a row's tick says on hover.
const ON_TIP := "Ticked, this episode's table uses it; unticked, it is set aside and kept here."

var card: EpisodeCard
## The library's shelves, which this section offers to Use, and whose pictures its rows share.
var library := LibraryProps.seeing(TableEpisode.root)

var _table_key := ""              # the episode and its table's digest, as last read
var _table := {}
# the table as last read, made safe ([method TableLook.sanitize_table]): its top and cloths as built
var _made := {}
var _lit: Array = []              # [method lit] as worked out for the table and the models in [member _lit_key]
var _lit_key := "-"
var _look := {}                   # the episode's look, as last read with it
var _dresser_key := ""            # the set dresser's last table, made safe, while a hand's version of it stands
var _dresser := {}
var _refine: PropRefine = null    # the table's Refine window, while it has been opened
var _hashes := {}                 # a thing's name -> its hash ([method ThingLibrary.hash_of]), for the table as last read
var _models_key := ""
var _models := {}                 # "place" / "figure" -> name -> {thing, materials, hash}, the board and the figures as last read
var _thumbs := StickerThumbs.new()
var _carried_key := ""            # the episode and the one it was begun from, as last read
var _carried := {}                # ...that one's table


func _init(c: EpisodeCard) -> void:
	card = c


# --- what stands -----------------------------------------------------------------------------------

func groups() -> Array:
	return GROUPS


func rows() -> Array:
	var out: Array = _furniture_rows()
	var t := _read_table()
	var mats: Dictionary = t.get("materials", {}) if t.get("materials") is Dictionary else {}
	var pics := library.pictures
	# (where a hand moves a thing standing, as in every format: the episode's own, never a version of the set dresser's table)
	var fields := SetPlaces.fields()
	var moved := _moved()
	for list: Variant in ["things", "aside"]:
		for th: Variant in (t.get(list, []) if t.get(list) is Array else []):
			if not (th is Dictionary) or String((th as Dictionary).get("name", "")).is_empty():
				continue
			var thing: Dictionary = th
			var name := String(thing["name"])
			var h := String(_hashes.get(name, ""))
			var line := PackedStringArray()
			if not pics.size_of(h).is_empty():
				line.append(pics.size_of(h))
			var verbs: Array = []
			if list == "things":
				verbs.append({"key": "select", "label": "On the plan",
					"tip": "Open it in the timeline's inspector: the table seen from above, where a drag moves it."})
			out.append({"key": ("thing:" if list == "things" else "aside:") + name, "name": name, "line": " - ".join(line),
				"tip": String(thing.get("why", name)), "group": "table" if list == "things" else "aside",
				"picture": pics.of(h, thing, mats), "on": list == "things", "on_tip": ON_TIP, "verbs": verbs,
				"remove_tip": "Take it off this episode's table for good: the table is then yours, as unticking it makes it."})
			# (where a format sets its own table - a desk's pad and pen - its things stand where its work puts them)
			if list == "things" and not card._episode.own_set():
				out[-1]["fields"] = fields
				out[-1]["values"] = moved.get(name, {})
			if list == "things" and _keeps_own():
				out[-1]["locked"] = EpisodeOwn.locked(EpisodeOwn.read(card._episode.dir), name, false)
				out[-1]["lock_tip"] = PropSection.lock_tip(out[-1]["locked"], false, CarriedProps.ANEW)
	var models := _read_models()
	for kind: Variant in ["place", "figure"]:
		var by: Dictionary = models.get(kind, {})
		for name: Variant in by:
			var m: Dictionary = by[name]
			var h := String(m["hash"])
			out.append({"key": "%s:%s" % [kind, name], "name": String(name), "line": "",
				"tip": String(name), "group": "board" if kind == "place" else "figures",
					"picture": pics.of(h, m["thing"], m["materials"]),
				"verbs": [], "remove_off": "Model it again from its row on the Episode card."})
	out.append_array(_sticker_rows())
	out.append_array(_ornament_rows(t))
	if t.is_empty() and _keeps_own():
		out.append_array(CarriedProps.rows(EpisodeOwn.read(card._episode.dir), _before(), library.pictures))
	return out


## Whether the open episode keeps its own things: its table is set by a set dresser (not a format's own, [method
## TableEpisode.own_set]).
func _keeps_own() -> bool:
	return card._episode != null and not card._episode.own_set()


## The table of the episode the open one was begun from, read again only when that changes; {} for none.
func _before() -> Dictionary:
	var from := String(EpisodeOwn.read(card._episode.dir).get("from", ""))
	var key := "%s|%s" % [card._episode.dir, from]
	if key != _carried_key:
		_carried_key = key
		var raw: Variant = TableEpisode.at_dir(card._episode.dir.get_base_dir().path_join(from)).read_json("table") \
			if not from.is_empty() else null
		_carried = raw if raw is Dictionary else {}
	return _carried


func set_locked(key: String, on: bool) -> String:
	if not _keeps_own() or not (key.begins_with("thing:") or key.begins_with("carried:")):
		return "nothing here takes that"
	return EpisodeOwn.set_lock(card._episode.dir, key.substr(key.find(":") + 1), on)


## The kept ornaments the table's things wear by name, and the kept textures its materials wear, once each.
func _ornament_rows(t: Dictionary) -> Array:
	var names := {}
	for th: Variant in (t.get("things", []) if t.get("things") is Array else []):
		if th is Dictionary:
			_worn((th as Dictionary).get("parts", []), names)
	var textures := {}
	for m: Variant in ((t["materials"] as Dictionary).values() if t.get("materials") is Dictionary else []):
		if m is Dictionary and (m as Dictionary).get("texture") is String:
			textures[String((m as Dictionary)["texture"]).strip_edges().to_lower()] = true
	var out: Array = []
	for nm: Variant in names.keys() + textures.keys():
		var e := OrnamentLibrary.find(String(nm), OrnamentLibrary.ORNAMENT if names.has(nm) else OrnamentLibrary.TEXTURE)
		if e.is_empty() or out.any(func(r: Dictionary) -> bool: return String(r["name"]) == String(e["name"])):
			continue
		var n := (e["versions"] as Array).size()
		var used := int(e["used"])
		out.append({"key": "ornament:" + String(e["name"]), "name": String(e["name"]), "group": "ornaments",
			"line": "%s  ·  version %d of %d" % [String(e["words"]).left(60), used + 1, n], "tip": String(e["words"]),
			"picture": _swatch(String(e["code"]), String(e["kind"])),
			"remove_off": "Take it off a thing by refining that thing; remove it from your library on the Dex.",
			"verbs": [{"key": "refine", "label": "Refine…",
				"tip": "Ask its designer for a change: a new version, which every prop wearing it shows.",
				"pressed": OrnamentDesign.open_now(String(e["name"]))},
				{"key": "older", "label": "‹", "tip": "Use the version before this one.", "off": used <= 0},
				{"key": "newer", "label": "›", "tip": "Use the version after this one.", "off": used >= n - 1}]})
	return out


## The names a list of parts (and their groups' parts) wear as their ornament's kind, gathered in [param into].
static func _worn(parts: Variant, into: Dictionary) -> void:
	for p: Variant in (parts if parts is Array else []):
		if not (p is Dictionary):
			continue
		var o: Variant = (p as Dictionary).get("ornament")
		if o is Dictionary and (o as Dictionary).get("kind") is String:
			into[String((o as Dictionary)["kind"]).strip_edges().to_lower()] = true
		_worn((p as Dictionary).get("parts", []), into)


## The swatch of an ornament's or a texture's code ([param kind]) once taken ([method OrnamentLibrary.swatch]), asked for if not;
## null until then.
func _swatch(code: String, kind: String) -> Variant:
	if code.is_empty():
		return null
	var sw := OrnamentLibrary.swatch(code, kind)
	return library.pictures.of(ThingLibrary.hash_of(sw["thing"], sw["materials"]), sw["thing"], sw["materials"])


## A sticker book's characters, things and sets, each made.
func _sticker_rows() -> Array:
	var out: Array = []
	var ep := card._episode
	if ep == null or not ep.wants_game() or not ep.composed():
		return out
	var g := ep.game()
	var poses: Array = g.get("poses", [])
	for kind: Variant in ["model", "thing"]:
		var list: Array = g.get("cast" if kind == "model" else "things", [])
		for i in list.size():
			var e: Dictionary = list[i]
			var st := "image:%s:%d" % [kind, i + 1]
			if not ep.has(st):
				continue
			var name := String(e.get("name", ""))
			var n := 0
			for j in poses.size():
				if String((poses[j] as Dictionary).get("who", "")).to_lower() == name.to_lower() \
					and ep.has("image:pose:%d" % (j + 1)):
					n += 1
			var line := PackedStringArray()
			if kind == "model":
				line.append("%d pose%s besides standing" % [n, "" if n == 1 else "s"])
			out.append({"key": "%s:%s" % ["char" if kind == "model" else "stick", name], "name": name, "line": " - ".join(line),
				"tip": String(e.get("looks", name)), "group": "cast", "picture": _thumbs.of(ep.file_of(st)),
				"remove_off": "Draw it again from its row on the Pipeline card."})
	var sets: Array = g.get("sets", [])
	for i in sets.size():
		var st := "image:set:%d" % (i + 1)
		if not ep.has(st):
			continue
		var name := String((sets[i] as Dictionary).get("name", ""))
		out.append({"key": "set:" + name, "name": name, "line": "",
			"tip": String((sets[i] as Dictionary).get("looks", name)),
			"group": "sets", "picture": _thumbs.of(ep.file_of(st)),
			"remove_off": "Paint it again from its row on the Pipeline card."})
	return out


## The board's places and the night's figures, each a thing: read again only when either file changes.
func _read_models() -> Dictionary:
	var ep := card._episode
	if ep == null or not ep.wants_game():
		return {}
	var key := "%s|%s|%s" \
		% [ep.dir, ep.digest("diorama") if ep.has("diorama") else "", ep.digest("minis") if ep.has("minis") else ""]
	if key == _models_key:
		return _models
	_models_key = key
	_models = {"place": {}, "figure": {}}
	var d: Variant = ep.read_json("diorama") if ep.has("diorama") else null
	if d is Dictionary:
		var mats: Dictionary = (d as Dictionary).get("materials", {}) if (d as Dictionary).get("materials") is Dictionary else {}
		for p: Variant in ((d as Dictionary).get("places", []) as Array):
			if p is Dictionary and (p as Dictionary).get("thing") is Dictionary:
				(_models["place"] as Dictionary)[String(p["name"])] = {"thing": p["thing"], "materials": mats,
					"hash": ThingLibrary.hash_of(p["thing"], mats)}
	var m: Variant = ep.read_json("minis") if ep.has("minis") else null
	if m is Dictionary and (m as Dictionary).get("figures") is Dictionary:
		var mats: Dictionary = (m as Dictionary).get("materials", {}) if (m as Dictionary).get("materials") is Dictionary else {}
		var figs: Dictionary = (m as Dictionary)["figures"]
		for name: Variant in figs:
			if figs[name] is Dictionary:
				(_models["figure"] as Dictionary)[String(name)] = {"thing": figs[name], "materials": mats,
					"hash": ThingLibrary.hash_of(figs[name], mats)}
	return _models


# --- the table itself ([Described]) -------------------------------------------------------------------

## What a table's top and a cloth on it can be told, each where its description keeps it ([Described]).
static func _top_form() -> Dictionary:
	return Data.read("forms", "table_top")


static func _cloth_form() -> Dictionary:
	return Data.read("forms", "cloth")


## What made-safe top [param top] is, by its rows.
static func _top_values(top: Dictionary) -> Dictionary:
	return Described.values(_top_form(), Tables.written(top))


## Whether two tables made safe have the same top and cloths.
static func _same(a: Dictionary, b: Dictionary) -> bool:
	return JSON.stringify([a.get("top"), a.get("layers")], "", true) == JSON.stringify([b.get("top"), b.get("layers")], "", true)


## What a person tunes a made-safe cloth [param layer] by is what [Described] shows of it, said in a line: what the set dresser
## said it is, or its fabric and pattern.
static func _cloth_line(layer: Dictionary) -> String:
	var what := String(layer.get("what", "")).strip_edges()
	return what if not what.is_empty() \
		else Described.said(_cloth_form(), Described.values(_cloth_form(), layer), ["fabric", "pattern"])


## The table and each cloth on it, as rows: the table's picture taken as it is built alone ([method Tables.alone]).
func _furniture_rows() -> Array:
	var ep := card._episode
	var t := _read_table()
	if ep == null or t.is_empty() or not (_made.get("top") is Dictionary):
		return []
	var top: Dictionary = _made["top"]
	var refining := TableRefine.name_of(ep.dir)
	var spec := {"top": top, "layers": _made.get("layers", [])}
	var paint := ep.file_of("image:surface") if ep.has("image:surface") else ""
	var h := Tables.alone_hash(spec, ep.seed, ep.digest("image:surface") if not paint.is_empty() else "")
	var verbs: Array = [{"key": "refine", "label": "Refine…", "off": TableRefine.busy(ep.dir),
		"pressed": _refine != null and is_instance_valid(_refine) and RefineDock.is_open(_refine),
		"tip": "Have an agent change the table as you say - its top, what holds it up, the cloths on it. It runs while you work on; the table before is kept a version back." \
			if not TableRefine.busy(ep.dir) else "An agent is refining it now."}]
	if not _dressers_made().is_empty() and not _same(_dressers_made(), _made):
		verbs.append({"key": "own", "label": "Set dresser's", "tip": "The table and its cloths back as the set dresser laid them, the things on it as they are; the one you changed is kept a version back."})
	var out: Array = [{"key": "furniture:top", "name": "The table", "line": Tables.summary({"top": top}), "group": "furniture",
		"tip": String(top.get("why", "")) if not String(top.get("why", "")).is_empty() else "The table everything stands on.",
		"picture": library.pictures.of_made(h, func() -> Dictionary: return await Tables.alone_away(spec, ep.seed, paint)),
		"verbs": verbs, "fields": Described.shown(_top_form(), Tables.written(top)), "refining_as": refining,
		"values": _yours(_top_values(top), _top_values(_dressers_made().get("top", top))),
		"remove_off": "The table stays: everything stands on it."}]
	var layers: Array = _made.get("layers", []) if _made.get("layers") is Array else []
	for i in layers.size():
		var l: Dictionary = layers[i]
		out.append({"key": "furniture:cloth:%d" % i, "name": String(l.get("name", "a cloth")), "line": _cloth_line(l),
			"group": "furniture", "tip": String(l.get("what", "")), "verbs": [], "fields": Described.shown(_cloth_form(), l),
			"values": _yours(Described.values(_cloth_form(), l),
				Described.values(_cloth_form(), _dressers_cloth(String(l.get("name", "")), l))),
			"remove_tip": "Take this cloth off the table: the table is then yours, kept as a version."})
	return out


## What of [param now] a hand changed from [param was] (the set dresser's): those properties alone, so the rest stand at its,
## unset.
static func _yours(now: Dictionary, was: Dictionary) -> Dictionary:
	var out := {}
	for k: Variant in now:
		var a: Variant = now[k]
		var b: Variant = was.get(k)
		if typeof(a) == TYPE_FLOAT and typeof(b) in [TYPE_FLOAT, TYPE_INT]:
			if not is_equal_approx(float(a), float(b)):
				out[k] = a
		elif str(a) != str(b):
			out[k] = a
	return out


## The table itself as the set dresser laid it ([method TableEpisode.dressed]), made safe with the table's materials, while a
## hand's version of the table stands; {} where it stands as the set dresser made it.
func _dressers_made() -> Dictionary:
	var ep := card._episode
	var d := ep.dressed() if ep != null else {}
	if d.is_empty():
		_dresser_key = ""
		_dresser = {}
		return _dresser
	var key := "%s|%s" % [_table_key, JSON.stringify(d)]
	if key != _dresser_key:
		_dresser_key = key
		var raw := _table.duplicate(true)
		for k: Variant in ["top", "layers"]:
			if d.get(k) == null:
				raw.erase(k)
			else:
				raw[k] = d[k]
		_dresser = TableLook.sanitize_table(raw, _look)
	return _dresser


## The set dresser's cloth named [param name] (made safe), or [param fallback] where it laid none of that name.
func _dressers_cloth(name: String, fallback: Dictionary) -> Dictionary:
	for l: Variant in (_dressers_made().get("layers", []) as Array):
		if l is Dictionary and String((l as Dictionary).get("name", "")) == name:
			return l
	return fallback


## A property of the table or a cloth on it set, as a hand's version of the table - unset (null), back to the set dresser's. ""
## written, else why not.
func _set_furniture(key: String, field: String, value: Variant) -> String:
	if value == null:
		# ...the set dresser's value of it, where the table is a hand's version of its
		var was := _dressers_made()
		if was.is_empty():
			return ""
		if key == "furniture:top":
			value = _top_values(was.get("top", {})).get(field)
		else:
			var i := int(key.get_slice(":", 2))
			var l: Dictionary = (_made.get("layers", []) as Array)[i] if i < (_made.get("layers", []) as Array).size() else {}
			value = Described.values(_cloth_form(), _dressers_cloth(String(l.get("name", "")), l)).get(field)
		if value == null:
			return ""
	var ep := card._episode
	if ep == null or not ep.has("table") or not (_made.get("top") is Dictionary):
		return "this episode has no table yet"
	var err := card._hand_write("table", func() -> String:
		var raw: Variant = ep.read_json("table")
		if not (raw is Dictionary):
			return "the table is not readable"
		ep.keep_dressed()
		var t: Dictionary = (raw as Dictionary).duplicate(true)
		if key == "furniture:top":
			t["top"] = told_top(t.get("top"), _made["top"], field, value)
		else:
			t["layers"] = told_cloth(t.get("layers"), _made.get("layers", []), int(key.get_slice(":", 2)), field, value)
		return ep.write_json("table", t))
	card._after_hand("table", err)
	return err


## The top as written ([param raw], `table.json`'s; anything else: the default) with property [param field] at [param value], read
## against what it is made safe now ([param made]).
static func told_top(raw: Variant, made: Dictionary, field: String, value: Variant) -> Dictionary:
	var t: Dictionary = raw if raw is Dictionary and not (raw as Dictionary).is_empty() else Tables.DEFAULT_TOP
	return Described.put(_top_form(), t, Tables.written(made), field, value)


## The cloths as written ([param raw], `table.json`'s `layers`; null for the default cloth) with cloth [param i]'s property [param
## field] at [param value], read against the cloths made safe now ([param made]).
static func told_cloth(raw: Variant, made: Array, i: int, field: String, value: Variant) -> Array:
	var ls: Array = (raw as Array).duplicate(true) if raw is Array else made.duplicate(true)
	if i >= 0 and i < mini(ls.size(), made.size()) and ls[i] is Dictionary:
		ls[i] = Described.put(_cloth_form(), ls[i], made[i], field, value)
	return ls


## Cloth [param i] taken off the table, as a hand's version. "" written, else why not.
func _take_cloth(i: int) -> String:
	var ep := card._episode
	if ep == null or not ep.has("table"):
		return "this episode has no table yet"
	var err := card._hand_write("table", func() -> String:
		var raw: Variant = ep.read_json("table")
		if not (raw is Dictionary):
			return "the table is not readable"
		ep.keep_dressed()
		var t: Dictionary = (raw as Dictionary).duplicate(true)
		var ls: Array = (t["layers"] as Array).duplicate(true) if t.get("layers") is Array \
			else (_made.get("layers", []) as Array).duplicate(true)
		if i < 0 or i >= ls.size():
			return "that cloth is not on the table"
		ls.remove_at(i)
		t["layers"] = ls
		return ep.write_json("table", t))
	card._after_hand("table", err)
	return err


## The table's Refine docked beside the Props card in its panel ([RefineDock]), or folded away where it stands open (its verb is a
## toggle): what is asked of it handed to an agent ([TableRefine]), which works on whether or not it stays open.
func _open_refine() -> String:
	if _refine != null and is_instance_valid(_refine) and RefineDock.is_open(_refine):
		_refine.fold()
		return ""
	var ep := card._episode
	if ep == null or not ep.has("table"):
		return "this episode has no table yet"
	if _refine == null or not is_instance_valid(_refine):
		_refine = PropRefine.new("table")
		card.add_child(_refine)
		_refine.asked.connect(func(direction: String, pick: Dictionary) -> void:
			var e := card._episode
			if e == null:
				_refine.say("No episode is open.")
				return
			var err := TableRefine.start(e.dir, direction, pick, _refine)
			if not err.is_empty():
				_refine.say("Not refined: %s." % err)
				return
			_refine.working(true)
			_refine.say("An agent is refining the table: starting."))
		_refine.stopped.connect(func() -> void:
			if card._episode != null:
				TableRefine.stop(card._episode.dir))
	var busy := TableRefine.busy(ep.dir)
	_refine.working(busy)
	if not busy and String(PropRefining.of(TableRefine.name_of(ep.dir)).get("state", "")) == "failed":
		_refine.say("Not refined: %s." % String(PropRefining.of(TableRefine.name_of(ep.dir))["error"]))
		PropRefining.seen(TableRefine.name_of(ep.dir))
	_refine.open_for("The table", card)
	return ""


func refines(key: String) -> bool:
	return key == "furniture:top"


func set_field(key: String, field: String, value: Variant) -> String:
	if key.begins_with("furniture:"):
		return _set_furniture(key, field, value)
	if key.begins_with("thing:") and SetPlaces.fields().has(field) and not card._episode.own_set():
		return _set_moved(key.substr(key.find(":") + 1), field, value)
	return "nothing here is tuned"


## Where the open episode's Props card moves its things (`{name: place}`, [constant SetPlaces.FACET]), kept in its folder
## ([EpisodeOwn]).
func _moved() -> Dictionary:
	return SetPlaces.of_episode(card._episode.dir) if card._episode != null else {}


## Thing [param name]'s place with [param field] set to [param value] (null: back to where the table stands it), kept as the
## episode's own and shown on the playing table at once ([method EpisodeCard.set_moved]). "" done, else why not.
func _set_moved(name: String, field: String, value: Variant) -> String:
	var place: Dictionary = (_moved().get(name, {}) as Dictionary).duplicate()
	if value == null:
		place.erase(field)
	else:
		place[field] = value
	return card.set_moved(name, place)


func set_on(key: String, on: bool) -> String:
	var from := "aside" if on else "things"
	var to := "things" if on else "aside"
	var name := key.substr(key.find(":") + 1)
	var err := card._hand_write("table", func() -> String: return move_thing(name, from, to))
	card._after_hand("table", err)
	return err


func remove(key: String) -> String:
	if key.begins_with("furniture:cloth:"):
		return _take_cloth(int(key.get_slice(":", 2)))
	if key == "furniture:top":
		return "the table stays: everything stands on it"
	if (key.begins_with("carried:") or key.begins_with("added:")) and _keeps_own():
		return EpisodeOwn.write(card._episode.dir, CarriedProps.without(EpisodeOwn.read(card._episode.dir), key))
	var from := "aside" if key.begins_with("aside:") else "things"
	var name := key.substr(key.find(":") + 1)
	var err := card._hand_write("table", func() -> String: return move_thing(name, from, ""))
	card._after_hand("table", err)
	return err


## Thing [param name] moved from the table's [param from] list to its [param to] list (none: off the table for good) ("things"
## stands, "aside" does not), as a hand writes it. "" written, else why not.
func move_thing(name: String, from: String, to: String) -> String:
	var ep := card._episode
	if ep == null or not ep.has("table"):
		return "this episode has no table yet"
	var raw: Variant = ep.read_json("table")
	if not (raw is Dictionary):
		return "the table is not readable"
	var t: Dictionary = (raw as Dictionary).duplicate(true)
	var src: Array = t.get(from, []) if t.get(from) is Array else []
	var dst: Array = t.get(to, []) if t.get(to) is Array else []
	for i in src.size():
		if src[i] is Dictionary and String((src[i] as Dictionary).get("name", "")) == name:
			if not to.is_empty():
				dst.append(src[i])
				t[to] = dst
			src.remove_at(i)
			t[from] = src
			if (t.get("aside", []) as Array).is_empty():
				t.erase("aside")
			return ep.write_json("table", t)
	return "%s is not %s" % [name, "set aside" if from == "aside" else "on the table"]


func act(key: String, verb: String) -> String:
	var kind := key.get_slice(":", 0)
	var name := key.substr(kind.length() + 1)
	if kind == "ornament":
		return _act_ornament(name, verb)
	if key == "furniture:top":
		match verb:
			"refine":
				return _open_refine()
			"own":
				var ep := card._episode
				var d := ep.dressed() if ep != null else {}
				if d.is_empty():
					return "the table stands as the set dresser made it"
				var err := card._hand_write("table", func() -> String:
					var raw: Variant = ep.read_json("table")
					if not (raw is Dictionary):
						return "the table is not readable"
					var t: Dictionary = (raw as Dictionary).duplicate(true)
					for k: Variant in ["top", "layers"]:
						if d.get(k) == null:
							t.erase(k)
						else:
							t[k] = d[k]
					return ep.write_json("table", t))
				card._after_hand("table", err)
				return err
		return "nothing here does that"
	match verb:
		"select":
			if kind != "thing":
				return "only what is used can be selected"
			var dock := card.open_dock()
			if dock != null:
				dock.inspect({"thing": name})
			return ""
	return library.act(key, verb)


## Verb [param verb] of the kept ornament [param name]: Refine… opens its designer's window, ‹ and › step through its versions.
func _act_ornament(name: String, verb: String) -> String:
	var e := OrnamentLibrary.find(name)
	if e.is_empty():
		return "%s is not in the library" % name
	match verb:
		"refine":
			OrnamentDesign.of(name).toggle(card)
			return ""
		"older", "newer":
			return OrnamentLibrary.use_version(name, int(e["used"]) + (-1 if verb == "older" else 1))
	return "nothing here does that"


## The thing row [param kind]:[param name] names as the table writes it ("thing" used, "aside" set aside), {} for none.
func _thing_of(kind: String, name: String) -> Dictionary:
	var t := _read_table()
	var list := "things" if kind == "thing" else "aside"
	for th: Variant in (t.get(list, []) if t.get(list) is Array else []):
		if th is Dictionary and String((th as Dictionary).get("name", "")) == name:
			return th
	return {}


func prop_of(key: String) -> Dictionary:
	var kind := key.get_slice(":", 0)
	var name := key.substr(kind.length() + 1)
	if kind in ["thing", "aside"]:
		var th := _thing_of(kind, name)
		if th.is_empty():
			return {}
		var mats: Dictionary = _table.get("materials", {}) if _table.get("materials") is Dictionary else {}
		return {"name": name, "thing": th, "materials": mats, "hash": String(_hashes.get(name, ""))}
	if (kind == "carried" or kind == "added") and _keeps_own():
		return CarriedProps.prop_of(key, EpisodeOwn.read(card._episode.dir), _before())
	if kind in ["place", "figure"]:
		var m: Dictionary = (_read_models().get(kind, {}) as Dictionary).get(name, {})
		return {} if m.is_empty() else {"name": name, "thing": m["thing"], "materials": m["materials"], "hash": String(m["hash"])}
	return library.prop_of(key)


func model_of(key: String) -> Dictionary:
	if key == "furniture:top" and card._episode != null and _made.get("top") is Dictionary:
		var ep := card._episode
		var made: Dictionary = await Tables.alone_away({"top": _made["top"], "layers": _made.get("layers", [])}, ep.seed,
			ep.file_of("image:surface") if ep.has("image:surface") else "")
		if made.is_empty():
			return {}
		return PropStudio.model_made(made)
	var p := prop_of(key)
	if p.is_empty():
		return {}
	return await PropStudio.model(p["thing"], p["materials"], String(p["hash"]))


## What this episode's table throws light by ([method Props.lights_of]): each thing on it as it is built - one past the most a
## table lights stands unlit ([method TableLook.sanitize_table]) and is not listed - and each place and figure modeled for its
## game, by its name.
func lit() -> Array:
	if card._episode == null:
		return []
	_read_table()
	var models := _read_models()
	var key := "%s|%s" % [_table_key, _models_key if not models.is_empty() else ""]
	if key == _lit_key:
		return _lit
	var out: Array = []
	for th: Dictionary in (_made.get("things", []) if not _table.is_empty() else []):
		var throws := Props.lights_of(th)
		if not throws.is_empty():
			var name := String(th.get("name", ""))
			out.append({"key": name, "row": "thing:" + name, "burns": throws["burns"], "name": name})
	for kind: String in models:
		for name: String in models[kind]:
			var throws := Props.lights_of(models[kind][name]["thing"])
			if not throws.is_empty():
				out.append({"key": name, "row": "%s:%s" % [kind, name], "burns": throws["burns"], "name": name})
	_lit_key = key
	_lit = out
	return out


# --- adding: the library's shelves, each offered to Use here -----------------------------------------

func shelves() -> Array:
	return library.shelves()


func offers() -> Array:
	return library.offers()


func versions_of() -> PropVersions:
	return library.versions_of()


## A thing on the table refined takes the version of the prop kept from it that is used: its parts, scale and materials, written
## as a hand's version of the table; where it stands, its name, group and why stay. A thing already that version is left alone.
func refined(key: String, name: String) -> String:
	var kind := key.get_slice(":", 0)
	if kind != "thing" and kind != "aside":
		return ""
	var thing_name := key.substr(kind.length() + 1)
	var e := ThingLibrary.read(name)
	if e.is_empty():
		return "%s is not in the library" % name
	var th := _thing_of(kind, thing_name)
	var mats: Dictionary = _table.get("materials", {}) if _table.get("materials") is Dictionary else {}
	if th.is_empty() or ThingLibrary.hash_of(th, mats) == String(e["hash"]):
		return ""
	var err := card._hand_write("table", func() -> String: return replace_thing(thing_name, kind, e))
	card._after_hand("table", err)
	return err


## Thing [param name] on the table's [param kind] list ("thing" used, "aside" set aside) made the kept prop [param e] ([method
## ThingLibrary.read]): its parts and scale, and the materials they use added as [method ThingLibrary.put_on] adds them, renamed
## where the table has another of the name. "" written, else why not.
func replace_thing(name: String, kind: String, e: Dictionary) -> String:
	var ep := card._episode
	if ep == null or not ep.has("table"):
		return "this episode has no table yet"
	var raw: Variant = ep.read_json("table")
	if not (raw is Dictionary):
		return "the table is not readable"
	var t: Dictionary = (raw as Dictionary).duplicate(true)
	var list := "things" if kind == "thing" else "aside"
	var things: Array = t.get(list, []) if t.get(list) is Array else []
	for i in things.size():
		if not (things[i] is Dictionary) or String((things[i] as Dictionary).get("name", "")) != name:
			continue
		var placed := ThingLibrary.put_on({"things": [], "materials": t.get("materials", {}) if t.get("materials") is Dictionary
			else {}}, e, null)
		var made: Dictionary = (placed["things"] as Array)[0]
		var th: Dictionary = (things[i] as Dictionary).duplicate(true)
		th["parts"] = made["parts"]
		if made.has("scale"):
			th["scale"] = made["scale"]
		else:
			th.erase("scale")
		things[i] = th
		t[list] = things
		t["materials"] = placed["materials"]
		return ep.write_json("table", t)
	return "%s is not on this table" % name


func want_pictures(keys: Array) -> void:
	library.want_pictures(keys)


func prepare_pictures(keys: Array) -> void:
	library.prepare_pictures(keys)


func picture(key: String) -> Variant:
	if key.begins_with("ornament:"):
		var e := OrnamentLibrary.find(key.substr(9))
		var code := String(e.get("code", ""))
		if code.is_empty():
			return null
		var sw := OrnamentLibrary.swatch(code, String(e["kind"]))
		return library.pictures.image(ThingLibrary.hash_of(sw["thing"], sw["materials"]))
	return library.picture(key)


func rename(key: String, name: String) -> String:
	return library.rename(key, name)


func exportable(key: String) -> bool:
	return library.exportable(key)


func export_to(key: String, path: String) -> String:
	return library.export_to(key, path)


func import_from(path: String) -> String:
	return library.import_from(path)


func adds() -> Dictionary:
	if card._episode != null and card._episode.has("table"):
		return CarriedProps.set_adds(card._episode.read_json("table"))
	return CarriedProps.adds(EpisodeOwn.read(card._episode.dir), _before()) if _keeps_own() else {}


func clear() -> String:
	if card._episode != null and card._episode.has("table"):
		var err := card._hand_write("table", func() -> String:
			var t := CarriedProps.emptied(card._episode.read_json("table"))
			return "nothing is on the table" if t.is_empty() else card._episode.write_json("table", t))
		card._after_hand("table", err)
		return err
	if card._episode == null or not _keeps_own():
		return "only an episode not yet set clears its unlocked props"
	return EpisodeOwn.write(card._episode.dir, CarriedProps.cleared(EpisodeOwn.read(card._episode.dir), _before()))


func add(key: String) -> String:
	var entry := {}
	var p := library.prop_of(key)
	if not p.is_empty():
		entry = library.entry(key.substr(5)) if key.begins_with("kept:") else ThingLibrary.entry_of(p["thing"], p["materials"])
	if entry.is_empty():
		return "that prop is gone"
	if card._episode != null and not card._episode.has("table") and _keeps_own():
		return EpisodeOwn.write(card._episode.dir, EpisodeOwn.with_added(EpisodeOwn.read(card._episode.dir), entry))
	if card._episode == null or not card._episode.has("table"):
		return "this episode has no table yet"
	var err := card._hand_write("table", func() -> String:
		var t: Variant = card._episode.read_json("table")
		return card._episode.write_json("table", ThingLibrary.put_on(t if t is Dictionary else {}, entry)))
	card._after_hand("table", err)
	return err


# --- reading ----------------------------------------------------------------------------------------

## The open episode's table as written, read again only when its file changed; {} for none.
func _read_table() -> Dictionary:
	var ep := card._episode
	# (a table the episode no longer has - its format sets out its own things, [method TableEpisode.own_work] - is not listed)
	if ep == null or not ep.has("table") or ep.own_work():
		_table_key = ""
		_table = {}
		return _table
	var key := "%s|%s" % [ep.dir, ep.digest("table")]
	if key != _table_key:
		_table_key = key
		var raw: Variant = ep.read_json("table")
		_table = raw if raw is Dictionary else {}
		var plan: Variant = ep.read_json("plan")
		_look = (plan as Dictionary).get("look", {}) if plan is Dictionary and (plan as Dictionary).get("look") is Dictionary \
			else {}
		_made = TableLook.sanitize_table(_table, _look) if not _table.is_empty() else {}
		_hashes = {}
		var mats: Dictionary = _table.get("materials", {}) if _table.get("materials") is Dictionary else {}
		for list: Variant in ["things", "aside"]:
			for th: Variant in (_table.get(list, []) if _table.get(list) is Array else []):
				if th is Dictionary:
					_hashes[String((th as Dictionary).get("name", ""))] = ThingLibrary.hash_of(th, mats)
	return _table
