extends RefCounted
class_name SceneRoster

## SceneRoster - the scenes in the rotation: the catalog's registry, kept with the catalog.
##
## The Director walks it ([method Director._pick]), a storyboard names its scenes from it, the
## storyboard's editor lists it, and docs/scenes.md is written from it; none needs the Director,
## so the list lives here. A scene file not listed is reachable only by a
## storyboard (`stage`) or a format that mints it itself (the comic's film).
##
## The order and the names are the show's: the Director picks by an entry's file name and
## behavior (`_scene_key`), so renaming a file or moving an entry's behavior re-rolls every
## seeded show that drew it.
##
## A row names its scene BY PATH - its script, or its declaration (`data/scenes/`, [method GhostScene.declared]) - built
## by name ([method make]): a preload here
## compiles every scene and all it uses wherever the Director is, at every launch and in every test.

## Each entry pairs a scene script (`path`) with a motion behavior (see GhostScene). A scene may appear
## with several behaviors; that keeps the un-modulated "static" looks as options.
const SCENES := [
	{"path": "res://data/scenes/spectrum_ring.json", "behavior": "static"},
	{"path": "res://data/scenes/spectrum_ring.json", "behavior": "fluid"},
	{"path": "res://data/scenes/harmonic_lattice.json", "behavior": "static"},
	{"path": "res://data/scenes/harmonic_lattice.json", "behavior": "drift"},
	{"path": "res://data/scenes/rooted_growth.json", "behavior": "drift"},
	{"path": "res://data/scenes/filaments.json", "behavior": "drift"},
	{"path": "res://data/scenes/filaments.json", "behavior": "static"},
	{"path": "res://data/scenes/furry.json", "behavior": "drift"},
	{"path": "res://data/scenes/furry.json", "behavior": "fluid"},
	{"path": "res://data/scenes/fog_lights.json", "behavior": "drift"},
	{"path": "res://data/scenes/strata.json", "behavior": "drift"},
	{"path": "res://data/scenes/bloom.json", "behavior": "drift"},
	{"path": "res://data/scenes/bloom.json", "behavior": "static"},
	{"path": "res://data/scenes/wire_solid.json", "behavior": "drift"},
	{"path": "res://data/scenes/planes.json", "behavior": "drift"},
	{"path": "res://data/scenes/planes.json", "behavior": "static"},
	{"path": "res://data/scenes/voxel_blocks.json", "behavior": "static"},
	{"path": "res://data/scenes/cityscape.json", "behavior": "static"},
	{"path": "res://data/scenes/shatter_glass.json", "behavior": "drift"},
	{"path": "res://data/scenes/gaussian_landscape.json", "behavior": "drift"},
	{"path": "res://data/scenes/rocks.json", "behavior": "drift"},
	{"path": "res://data/scenes/embers.json", "behavior": "drift"},
	{"path": "res://data/scenes/metropolis.json", "behavior": "drift"},
	{"path": "res://data/scenes/clockwork.json", "behavior": "static"},
	{"path": "res://data/scenes/clockwork.json", "behavior": "drift"},
	# Weather & atmosphere - composed from the shared Layer registry (see src/scene/layer.gd).
	{"path": "res://data/scenes/snowfall.json", "behavior": "drift"},
	{"path": "res://data/scenes/snowflakes.json", "behavior": "drift"},
	{"path": "res://data/scenes/rainfall.json", "behavior": "drift"},
	{"path": "res://data/scenes/clouds.json", "behavior": "drift"},
	{"path": "res://data/scenes/clouds.json", "behavior": "static"},
	{"path": "res://data/scenes/fog_volume.json", "behavior": "drift"},
	{"path": "res://data/scenes/fire.json", "behavior": "drift"},
	{"path": "res://data/scenes/underwater.json", "behavior": "drift"},
	{"path": "res://data/scenes/fireflies.json", "behavior": "drift"},
	{"path": "res://data/scenes/starfield.json", "behavior": "drift"},
	{"path": "res://data/scenes/starfield.json", "behavior": "static"},
	{"path": "res://data/scenes/aurora.json", "behavior": "drift"},
	{"path": "res://data/scenes/fog_bank.json", "behavior": "drift"},
	{"path": "res://data/scenes/petals.json", "behavior": "drift"},
	{"path": "res://data/scenes/bubbles.json", "behavior": "drift"},
	{"path": "res://data/scenes/motes.json", "behavior": "drift"},
	# Vapors - the field half of the atmosphere (the vapor layer): a fragment program with a hard front and fiber, on both
	# behaviors.
	{"path": "res://data/scenes/vapors.json", "behavior": "drift"},
	{"path": "res://data/scenes/vapors.json", "behavior": "static"},
	# Worlds & projections - real 3D terrain, cities on it, latent geometry.
	{"path": "res://data/scenes/projection.json", "behavior": "drift"},
	{"path": "res://data/scenes/projection.json", "behavior": "static"},
	{"path": "res://data/scenes/terrain.json", "behavior": "drift"},
	{"path": "res://data/scenes/terrain.json", "behavior": "static"},
	{"path": "res://data/scenes/terrain_city.json", "behavior": "drift"},
	{"path": "res://data/scenes/spires.json", "behavior": "drift"},
	# `wallpaper` is not registered: an unchanging motif reads as a texture and a beat glide as the camera slipping. Simulation,
	# structure and graphic work - each a language nothing else speaks: a running physical state, a symmetry group, a written
	# script, a routed graph, a plant in depth, standing waves.
	{"path": "res://data/scenes/chladni.json", "behavior": "static"},
	{"path": "res://data/scenes/chladni.json", "behavior": "drift"},
	{"path": "res://data/scenes/glyphs.json", "behavior": "drift"},
	{"path": "res://data/scenes/falling_sand.json", "behavior": "static"},
	{"path": "res://data/scenes/falling_sand.json", "behavior": "drift"},
	{"path": "res://data/scenes/neural_field.json", "behavior": "drift"},
	{"path": "res://data/scenes/canopy.json", "behavior": "drift"},
	{"path": "res://data/scenes/cloth.json", "behavior": "drift"},
	{"path": "res://data/scenes/murmuration.json", "behavior": "drift"},
	{"path": "res://data/scenes/tidepool.json", "behavior": "drift"},
	{"path": "res://data/scenes/tidepool.json", "behavior": "static"},
	{"path": "res://data/scenes/contour_map.json", "behavior": "drift"},
	# Long-form motion - `fractal_zoom` (detail at every scale, so the camera can move forward forever) and `tunnel_run` (a
	# first-person ride); both on `drift`, the fractal also on `static`.
	{"path": "res://data/scenes/fractal_zoom.json", "behavior": "drift"},
	{"path": "res://data/scenes/fractal_zoom.json", "behavior": "static"},
	{"path": "res://data/scenes/tunnel_run.json", "behavior": "drift"},
	# "the-point" scenes (camera holds, per the brief).
	{"path": "res://data/scenes/eye.json", "behavior": "static"},
	{"path": "res://data/scenes/two_eyes.json", "behavior": "static"},
	{"path": "res://data/scenes/prism.json", "behavior": "static"},
	{"path": "res://data/scenes/prism_split.json", "behavior": "static"},
	{"path": "res://data/scenes/eye_prism.json", "behavior": "static"},
	{"path": "res://data/scenes/two_prisms.json", "behavior": "static"},
	{"path": "res://data/scenes/prism_swarm.json", "behavior": "drift"},
]

## The LAYER transition phases two scenes asynchronously: the incoming fades in over the
## outgoing, then the outgoing fades out, a slow overlap rather than a dip to black. Used only
## when the incoming scene is one of these atmospheric field scenes (they read well washed over
## another look), or a soft-edged full-frame field with no silhouette to collide with. During the overlap the two are pushed to
## opposite regions so they compose. By scene name.
const ATMOSPHERIC := [
	"starfield", "aurora", "fog_bank", "fog_lights", "fireflies", "snowfall", "rainfall", "motes", "bubbles", "petals",
	"embers", "clouds", "underwater", "fire", "vapors", "fog_volume", "tidepool", "murmuration"
]


## A coded scene that is no entry of the rotation and stands in a folder of its own, by name.
const APART := {"stage": "res://src/stage/stage.gd"}


static func _script_path(name: String) -> String:
	return String(APART.get(name, "res://src/legacy/scenes/%s.gd" % name))


## The file of the scene named [param name]: its script, else its declaration ([constant GhostScene.DECLARED]); "" for
## neither.
static func path_of(name: String) -> String:
	var script := _script_path(name)
	if ResourceLoader.exists(script):
		return script
	var declared := "%s/%s.json" % [GhostScene.DECLARED, name]
	return declared if FileAccess.file_exists(declared) else ""


## A new scene named [param name], its [member GhostScene.scene_name] that name: its script's, compiled the first time it is
## asked for, or a GhostScene playing its declaration ([method GhostScene.declared]); null for neither.
static func make(name: String) -> GhostScene:
	var path := path_of(name)
	if path.ends_with(".json"):
		return GhostScene.declared(name)
	if path.is_empty():
		return null
	var scene := (load(path) as GDScript).new() as GhostScene
	scene.scene_name = name
	return scene


## The name of entry [param i]'s scene: its file's name, the pick key.
static func name_at(i: int) -> String:
	return String(SCENES[i]["path"]).get_file().get_basename()


## The script of the coded scene named [param name] (its file's name), or null (a declared scene has none).
static func script_of(name: String) -> Script:
	var path := _script_path(name)
	return load(path) as Script if ResourceLoader.exists(path) else null


## What the scene [param name] can be told, as rows a form builds from ([SchemaForm]): each of its
## settings ([method GhostScene.fields_of]) a `choice` among its options by name, the first ("")
## leaving it to the seed, or, for a rolled number (any setting not a choice), a `sampled` number or
## narrower range with its own range shown while unset. Shown under a storyboard entry, written into its `set`.
static func fields_of(name: String) -> Dictionary:
	var d := GhostScene.declaration_named(name)
	var script := script_of(name)
	if d.is_empty() and script == null:
		return {}
	var table := func(t: String) -> Array: return GhostScene.table_in(d, t) if not d.is_empty() else GhostScene.table_of(script, t)
	var out := {}
	var fields := GhostScene.fields_in(d) if not d.is_empty() else GhostScene.fields_of(script)
	for key: Variant in fields:
		var row: Dictionary = fields[key]
		if String(row.get("type", "")) != "choice":
			var r: Array = row.get("range", [])
			out[key] = {"label": row["label"], "type": "sampled", "default": {"roll": r},
				"blurb": String(row["blurb"]) + " A number or a narrower range (lo..hi); unset, the seed draws one from %s..%s."
					% [str(r[0]), str(r[1])]}
			continue
		var names: Array = table.call(String(row.get("names", "")))
		var shown: Array = [""]
		for o: Variant in table.call(String(row.get("options", ""))):
			var said := str(names[int(o)]) if not names.is_empty() else str(o)
			if not shown.has(said):
				shown.append(said)
		out[key] = {"label": row["label"], "type": "choice", "options": shown, "default": "",
			"blurb": String(row["blurb"]) + " Unset, the seed draws one."}
	return out
