extends RefCounted
class_name Data

## Data - the one loader of the files under data/ (the data rules, docs/design.md). Every file is of a kind ([constant KINDS]): a
## folder of like files, keyed by their names, or one file. Each kind has one schema ([Schema]), the `SCHEMA` constant of the
## script beside the engine that reads it, named here by path. [method read] parses a file once, drops every `//` key (a
## maintainer's note), checks it against its schema, lays its defaults in ([method Schema.filled]) and hands it back read-only;
## a problem is an error that names the file and the path inside it ([method problems] says them all).
##
## A field whose schema row says `beside` (a shader body: `"beside": "hook"`) is read from the file of that extension beside
## the row's own (`data/faces/flip_clock.hook` beside `flip_clock.json`), never written as one string in the JSON: a file with
## both is a problem. [method parsed] reads any file so (a test's fixture too).
##
## A kind's `why` is what earns it a place in data/ (the rules' "a file earns its place"): `authored` (a person or an agent
## makes instances of it), `shared` (another process reads it too) or `catalog` (many instances of one schema).
##
## The files of data/ not yet read here are each read by their own engine, and come here as their kind gets its schema
## (next/bespoke.md).
##
## Any thread: a set stood on a worker reads its rows too. THE LOCK IS NEVER HELD ACROSS A LOAD: a script's `static var` may read
## its data as a loader thread compiles it, under the engine's own script lock, so a reader loading a schema's script while it
## held this one would wait for that thread as it waited here, and the app would stop. Two threads may each work a file out; the
## first one's answer is kept.
##
## Test: tests/core/data_unit.gd, tests/core/data_lock_check.gd.

## Each kind of data: `dir` (a folder of like files, keyed by name) or `file` (one file, key ""), the script whose `SCHEMA` is
## its schema, and `why` it is data.
const KINDS := {
	"formats": {"dir": "res://data/formats", "schema": "res://src/format/format.gd", "why": "authored"},
	"facets": {"dir": "res://data/facets", "schema": "res://src/core/facets.gd", "why": "catalog"},
	"sets": {"dir": "res://data/sets", "schema": "res://src/world/sets.gd", "why": "authored"},
	"filters": {"file": "res://data/filters.json", "schema": "res://src/show/filters.gd", "why": "catalog"},
	"tonemaps": {"file": "res://data/tonemaps.json", "schema": "res://src/render/tonemaps.gd", "why": "catalog"},
	"delivery": {"file": "res://data/delivery/acts.json", "schema": "res://src/voice/delivery_bank.gd", "why": "shared"},
	"kit": {"file": "res://data/figures/kit.json", "schema": "res://src/world/pose_maker.gd", "why": "authored"},
	"cards": {"dir": "res://data/cards", "schema": "res://src/core/facets.gd", "constant": "CARD", "why": "authored"},
	"sticker_book": {"file": "res://data/figures/sticker_book.json", "schema": "res://src/world/cutout_words.gd",
		"why": "catalog"},
	"draws": {"dir": "res://data/draws", "schema": "res://src/core/draws.gd", "why": "authored"},
	"laws": {"dir": "res://data/laws", "schema": "res://src/world/group_laws.gd", "why": "authored"},
	"bends": {"dir": "res://data/bends", "schema": "res://src/world/sheet.gd", "why": "authored"},
	"faces": {"dir": "res://data/faces", "schema": "res://src/world/faces.gd", "why": "authored"},
	"parts": {"dir": "res://data/parts", "schema": "res://src/format/format_part.gd", "constant": "ROWS", "why": "authored"},
	"forms": {"dir": "res://data/forms", "schema": "res://src/ui/schema_form.gd", "constant": "ROWS", "why": "catalog"},
	"grids": {"dir": "res://data/grids", "schema": "res://src/world/text_grid.gd", "why": "authored"},
	"stocks": {"dir": "res://data/stocks", "schema": "res://src/world/stocked.gd", "why": "authored"},
	"substances": {"dir": "res://data/substances", "schema": "res://src/world/substances.gd", "why": "catalog"},
	"trims": {"dir": "res://data/trims", "schema": "res://src/geometry/trim.gd", "why": "catalog"},
	"columns": {"dir": "res://data/columns", "schema": "res://src/render/type_column.gd", "why": "catalog"},
	"ways": {"dir": "res://data/ways", "schema": "res://src/world/carry_ways.gd", "why": "authored"},
	"pipelines": {"dir": "res://data/pipelines", "schema": "res://src/note/pipeline.gd", "why": "authored"},
	"toolsets": {"dir": "res://data/toolsets", "schema": "res://src/agent/draft_tools.gd", "why": "authored"},
	"plays": {"dir": "res://data/plays", "schema": "res://src/world/face_plays_part.gd", "why": "authored"},
	"prints": {"dir": "res://data/prints", "schema": "res://src/world/printed_face.gd", "why": "authored"},
	"typists": {"dir": "res://data/typists", "schema": "res://src/world/typist.gd", "why": "authored"},
	"bands": {"dir": "res://data/bands", "schema": "res://src/world/radio_band.gd", "why": "authored"},
	"dealt": {"dir": "res://data/dealt", "schema": "res://src/world/dealt.gd", "why": "authored"},
	"holds": {"dir": "res://data/holds", "schema": "res://src/world/held_up.gd", "why": "authored"},
	"lays": {"dir": "res://data/lays", "schema": "res://src/world/laid_flat.gd", "why": "authored"},
	"moves": {"dir": "res://data/moves", "schema": "res://src/format/moves.gd", "why": "authored"},
	"places": {"dir": "res://data/places", "schema": "res://src/world/named_places.gd", "why": "authored"},
	"pads": {"dir": "res://data/pads", "schema": "res://src/world/pad.gd", "why": "authored"},
	"spreads": {"dir": "res://data/spreads", "schema": "res://src/format/spread_layout.gd", "why": "authored"},
	"leaves": {"dir": "res://data/leaves", "schema": "res://src/world/open_leaves.gd", "why": "authored"},
	"mounts": {"dir": "res://data/mounts", "schema": "res://src/world/mounted.gd", "why": "authored"},
	"layered": {"dir": "res://data/layered", "schema": "res://src/world/layered_design.gd", "why": "authored"},
	"lands": {"dir": "res://data/lands", "schema": "res://src/world/land_kind.gd", "why": "authored"},
	"ledgers": {"dir": "res://data/ledgers", "schema": "res://src/world/ledger.gd", "why": "authored"},
	"stagings": {"dir": "res://data/stagings", "schema": "res://src/world/still_staging.gd", "why": "authored"},
	"films": {"dir": "res://data/films", "schema": "res://src/world/filmed_top.gd", "why": "authored"},
	"played": {"dir": "res://data/played", "schema": "res://src/world/played_kind.gd", "why": "authored"},
	"rounds": {"dir": "res://data/rounds", "schema": "res://src/world/sat_round.gd", "why": "authored"},
	"scopes": {"dir": "res://data/scopes", "schema": "res://src/audio/signal_scope.gd", "why": "authored"},
	"bodies": {"dir": "res://data/bodies", "schema": "res://src/stage/cast.gd", "why": "authored"},
	"waterfalls": {"dir": "res://data/waterfalls", "schema": "res://src/render/waterfall.gd", "why": "authored"},
	"billows": {"dir": "res://data/billows", "schema": "res://src/world/cumulus.gd", "why": "authored"},
	"cloudscapes": {"dir": "res://data/cloudscapes", "schema": "res://src/world/cloudscape.gd", "why": "authored"},
	"shaping": {"dir": "res://data/shaping", "schema": "res://src/core/shaped_by.gd", "why": "catalog"},
	"palettes": {"dir": "res://data/palettes", "schema": "res://src/core/color_sets.gd", "why": "authored"},
	"tiers": {"dir": "res://data/tiers", "schema": "res://src/world/world_tiers.gd", "why": "authored"},
	"auras": {"dir": "res://data/auras", "schema": "res://src/world/aura.gd", "why": "authored"},
	"fireworks": {"dir": "res://data/fireworks", "schema": "res://src/world/fireworks.gd", "why": "authored"},
	"shells": {"dir": "res://data/shells", "schema": "res://src/world/fireworks.gd", "constant": "SHELL", "why": "authored"},
	"routines": {"dir": "res://data/routines", "schema": "res://src/world/routines.gd", "why": "authored"},
	"small_agents": {"dir": "res://data/small_agents", "schema": "res://src/world/small_agent.gd", "why": "authored"},
	"worlds": {"dir": "res://data/worlds", "schema": "res://src/world/seeded_world.gd", "why": "authored"},
	"world_parts": {"dir": "res://data/world_parts", "schema": "res://src/world/seeded_world.gd", "constant": "PIECE",
		"why": "authored"},
	"bindings": {"dir": "res://data/bindings", "schema": "res://src/render/binding.gd", "why": "catalog"},
	"papers": {"dir": "res://data/papers", "schema": "res://src/book/paper.gd", "why": "authored"},
	"covers": {"dir": "res://data/covers", "schema": "res://src/render/cover_art.gd", "why": "authored"},
	"safe": {"dir": "res://data/safe", "schema": "res://src/core/safe_ranges.gd", "why": "authored"},
}
## Where the words agents read are kept: their files are the catalog `rules` (`group/role`).
const RULES_DIR := "res://rules"
## The catalogs a `ref` may name beside the kinds and `rules`: a registry's keys (its script by path and its `constants`, their
## keys together), or a folder's files by name. Read only where asked ([method catalogs] with [code]code[/code]): a script loaded
## as a file is read could start one that reads it.
const CATALOGS := {
	"roles": {"script": "res://src/world/prop_makes.gd", "constants": ["ROLES"]},
	"cameras": {"script": "res://src/motion/cameras.gd", "constants": ["REGISTRY"]},
	"fonts": {"script": "res://src/render/fonts.gd", "constants": ["FACES", "TEXT"]},
	"generators": {"script": "res://src/world/set_part.gd", "constants": ["GENERATORS"]},
	"capabilities": {"script": "res://src/platform/capabilities.gd", "constants": ["TABLE"]},
	"facet_sources": {"script": "res://src/core/facets.gd", "constants": ["SOURCES"]},
	"panels": {"script": "res://src/core/facets.gd", "constants": ["PANELS"]},
	"layouts": {"dir": "res://data/layouts"},
	"sounds": {"dir": "res://data/sounds"},
	"tracks": {"script": "res://src/world/flights.gd", "constants": ["TRACKS"]},
	"keeps": {"script": "res://src/world/flights.gd", "constants": ["KEEPS"]},
	"starts": {"script": "res://src/world/flights.gd", "constants": ["FROM"]},
}

static var _read := {}               # path -> the file as read
static var _lock := Mutex.new()


## File [param key] of kind [param kind] ("" for a kind that is one file), checked against [param shape] and filled - the kind's
## own schema where none is handed (a script reading its own data hands its `SCHEMA`, as it may not be loaded yet). Read once;
## {} and an error for a file that is not there or is not a map.
static func read(kind: String, key: String = "", shape: Dictionary = {}) -> Dictionary:
	var path := path_of(kind, key)
	_lock.lock()
	var held: Variant = _read.get(path)
	_lock.unlock()
	if held != null:
		return held
	var schema := shape if not shape.is_empty() else schema_of(kind)
	var got := _parse(path)
	var said := _beside(path, got, schema)
	said.append_array(Schema.problems(got, schema, path.trim_prefix("res://"), catalogs()) if not got.is_empty()
		else PackedStringArray(["%s is not there, or is not a map" % path]))
	var filled: Variant = Schema.filled(got, schema)
	_freeze(filled)
	_lock.lock()
	var first := not _read.has(path)
	if first:
		_read[path] = filled
	var out: Dictionary = _read[path]
	_lock.unlock()
	if first:
		for p: String in said:
			push_error("Data: " + p)
	return out


## Whether kind [param kind] has a file [param key].
static func has(kind: String, key: String) -> bool:
	return not key.is_empty() and FileAccess.file_exists(path_of(kind, key))


## The keys of kind [param kind]: its files' names, in order; [""] for a kind that is one file.
static func keys(kind: String) -> PackedStringArray:
	var k: Dictionary = KINDS.get(kind, {})
	if k.has("file"):
		return PackedStringArray([""])
	var out := PackedStringArray()
	for f: String in DirAccess.get_files_at(String(k.get("dir", ""))):
		if f.ends_with(".json"):
			out.append(f.get_basename())
	out.sort()
	return out


## The file of [param kind]'s [param key]: one of its folder's, or one kept elsewhere (a test's fixture) by its whole path.
static func path_of(kind: String, key: String = "") -> String:
	if key.begins_with("res://"):
		return key
	var k: Dictionary = KINDS.get(kind, {})
	return String(k["file"]) if k.has("file") else String(k.get("dir", "res://data")).path_join(key + ".json")


## Kind [param kind]'s schema: its script's `SCHEMA`, or the constant its row names.
static func schema_of(kind: String) -> Dictionary:
	var script := load(String((KINDS.get(kind, {}) as Dictionary).get("schema", ""))) as Script
	var got: Variant = script.get_script_constant_map().get(String((KINDS.get(kind, {}) as Dictionary).get("constant",
		"SCHEMA"))) \
		if script != null else null
	return got if got is Dictionary else {}


## The catalogs a `ref` may name: each kind's keys, and `rules`, the files of rules/ (`group/role`); with [param code], those of
## [constant CATALOGS] too, read once.
static func catalogs(code: bool = false) -> Dictionary:
	var out := {}
	for kind: String in KINDS:
		out[kind] = Array(keys(kind))
	var rules := []
	for group: String in DirAccess.get_directories_at(RULES_DIR):
		for f: String in DirAccess.get_files_at(RULES_DIR.path_join(group)):
			if f.ends_with(Rules.EXT):
				rules.append("%s/%s" % [group, f.get_basename()])
	out["rules"] = rules
	if code:
		_lock.lock()
		var held := _code
		_lock.unlock()
		if held.is_empty():
			held = {}
			for name: String in CATALOGS:
				held[name] = _catalog(CATALOGS[name])
			_lock.lock()
			_code = held
			_lock.unlock()
		out.merge(held)
	return out


static var _code := {}


static func _catalog(c: Dictionary) -> Array:
	if c.has("dir"):
		return Array(DirAccess.get_files_at(String(c["dir"]))).filter(func(f: String) -> bool: return f.ends_with(".json")) \
			.map(func(f: String) -> String: return f.get_basename())
	var script := load(String(c.get("script", ""))) as Script
	var out := []
	for name: Variant in c.get("constants", []):
		var rows: Variant = script.get_script_constant_map().get(String(name)) if script != null else null
		out.append_array((rows as Dictionary).keys() if rows is Dictionary else [])
	return out


## What is wrong with every file of every kind, each problem naming its file and the path inside it. Each file is read fresh.
static func problems() -> PackedStringArray:
	var out := PackedStringArray()
	var cats := catalogs(true)
	for kind: String in KINDS:
		var shape := schema_of(kind)
		if shape.is_empty():
			out.append("%s names no SCHEMA in %s" % [kind, KINDS[kind]["schema"]])
			continue
		for key: String in keys(kind):
			var path := path_of(kind, key)
			var got := _parse(path)
			out.append_array(_beside(path, got, shape))
			out.append_array(Schema.problems(got, shape, path.trim_prefix("res://"), cats) if not got.is_empty()
				else PackedStringArray(["%s is not there, or is not a map" % path]))
	return out


## The file at [param path], its notes dropped and each field [param shape] reads from beside it filled in (`beside`, the
## header); {} for a file that is not there or is not a map. Not checked: [method read] checks.
static func parsed(path: String, shape: Dictionary) -> Dictionary:
	var got := _parse(path)
	for p: String in _beside(path, got, shape):
		push_error("Data: " + p)
	return got


## Each top field of record [param shape] that says `beside` filled into [param got] from the file of that extension beside
## [param path]; what is wrong (a file holding the field itself as well).
static func _beside(path: String, got: Dictionary, shape: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	if got.is_empty():
		return out
	var fields: Dictionary = shape.get("fields", {})
	for k: String in fields:
		var ext := String((fields[k] as Dictionary).get("beside", ""))
		var side := path.get_basename() + "." + ext
		if ext.is_empty() or not FileAccess.file_exists(side):
			continue
		if got.has(k):
			out.append("%s has `%s` and %s beside it: its %s is the file's alone" % [path.trim_prefix("res://"), k,
				side.get_file(), k])
		got[k] = FileAccess.get_file_as_string(side)
	return out


static func _parse(path: String) -> Dictionary:
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	return _without_notes(got) if got is Dictionary else {}


static func _without_notes(v: Variant) -> Variant:
	if v is Dictionary:
		var out := {}
		for k: Variant in v:
			if String(k) != "//":
				out[k] = _without_notes(v[k])
		return out
	if v is Array:
		return (v as Array).map(_without_notes)
	return v


static func _freeze(v: Variant) -> void:
	if v is Dictionary:
		for k: Variant in v:
			_freeze((v as Dictionary)[k])
		(v as Dictionary).make_read_only()
	elif v is Array:
		for x: Variant in v:
			_freeze(x)
		(v as Array).make_read_only()
