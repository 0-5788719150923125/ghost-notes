extends RefCounted
class_name SceneRoster

## SceneRoster - the scenes in the rotation: the catalog's registry, kept with the catalog.
##
## The Director walks it ([method Director._pick]), a storyboard names its scenes from it, the
## storyboard's editor lists it, and docs/scenes.md is written from it; none needs the Director,
## so the list lives here (next/structure.md). A scene file not listed is reachable only by a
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
	{"path": "res://src/legacy/scenes/spectrum_ring.gd", "behavior": "static"},
	{"path": "res://src/legacy/scenes/spectrum_ring.gd", "behavior": "fluid"},
	{"path": "res://src/legacy/scenes/harmonic_lattice.gd", "behavior": "static"},
	{"path": "res://src/legacy/scenes/harmonic_lattice.gd", "behavior": "drift"},
	{"path": "res://src/legacy/scenes/rooted_growth.gd", "behavior": "drift"},
	{"path": "res://src/legacy/scenes/filaments.gd", "behavior": "drift"},
	{"path": "res://src/legacy/scenes/filaments.gd", "behavior": "static"},
	{"path": "res://src/legacy/scenes/furry.gd", "behavior": "drift"},
	{"path": "res://src/legacy/scenes/furry.gd", "behavior": "fluid"},
	{"path": "res://src/legacy/scenes/fog_lights.gd", "behavior": "drift"},
	{"path": "res://src/legacy/scenes/strata.gd", "behavior": "drift"},
	{"path": "res://src/legacy/scenes/bloom.gd", "behavior": "drift"},
	{"path": "res://src/legacy/scenes/bloom.gd", "behavior": "static"},
	{"path": "res://src/legacy/scenes/wire_solid.gd", "behavior": "drift"},
	{"path": "res://src/legacy/scenes/planes.gd", "behavior": "drift"},
	{"path": "res://src/legacy/scenes/planes.gd", "behavior": "static"},
	{"path": "res://src/legacy/scenes/voxel_blocks.gd", "behavior": "static"},
	{"path": "res://src/legacy/scenes/cityscape.gd", "behavior": "static"},
	{"path": "res://src/legacy/scenes/shatter_glass.gd", "behavior": "drift"},
	{"path": "res://src/legacy/scenes/gaussian_landscape.gd", "behavior": "drift"},
	{"path": "res://src/legacy/scenes/rocks.gd", "behavior": "drift"},
	{"path": "res://src/legacy/scenes/embers.gd", "behavior": "drift"},
	{"path": "res://src/legacy/scenes/metropolis.gd", "behavior": "drift"},
	{"path": "res://src/legacy/scenes/clockwork.gd", "behavior": "static"},
	{"path": "res://src/legacy/scenes/clockwork.gd", "behavior": "drift"},
	# Weather & atmosphere - composed from the shared Layer registry (see src/scene/layer.gd).
	{"path": "res://data/scenes/snowfall.json", "behavior": "drift"},
	{"path": "res://src/legacy/scenes/snowflakes.gd", "behavior": "drift"},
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
	# Vapors - the field half of the atmosphere (see scenes/vapors.gd): a fragment program with a hard front and fiber, on both
	# behaviors.
	{"path": "res://src/legacy/scenes/vapors.gd", "behavior": "drift"},
	{"path": "res://src/legacy/scenes/vapors.gd", "behavior": "static"},
	# Worlds & projections - real 3D terrain, cities on it, latent geometry.
	{"path": "res://src/legacy/scenes/projection.gd", "behavior": "drift"},
	{"path": "res://src/legacy/scenes/projection.gd", "behavior": "static"},
	{"path": "res://src/legacy/scenes/terrain.gd", "behavior": "drift"},
	{"path": "res://src/legacy/scenes/terrain.gd", "behavior": "static"},
	{"path": "res://src/legacy/scenes/terrain_city.gd", "behavior": "drift"},
	{"path": "res://src/legacy/scenes/spires.gd", "behavior": "drift"},
	# wallpaper.gd is not registered: an unchanging motif reads as a texture and a beat glide as the camera slipping.
	# [WallpaperGroup] stays for a redesign. Simulation, structure and graphic work - each a language nothing else speaks: a
	# running physical state, a symmetry group, a written script, a routed graph, a plant in depth, standing waves.
	{"path": "res://src/legacy/scenes/chladni.gd", "behavior": "static"},
	{"path": "res://src/legacy/scenes/chladni.gd", "behavior": "drift"},
	{"path": "res://src/legacy/scenes/glyphs.gd", "behavior": "drift"},
	{"path": "res://src/legacy/scenes/falling_sand.gd", "behavior": "static"},
	{"path": "res://src/legacy/scenes/falling_sand.gd", "behavior": "drift"},
	{"path": "res://src/legacy/scenes/neural_field.gd", "behavior": "drift"},
	{"path": "res://src/legacy/scenes/canopy.gd", "behavior": "drift"},
	{"path": "res://src/legacy/scenes/cloth.gd", "behavior": "drift"},
	{"path": "res://src/legacy/scenes/murmuration.gd", "behavior": "drift"},
	{"path": "res://src/legacy/scenes/tidepool.gd", "behavior": "drift"},
	{"path": "res://src/legacy/scenes/tidepool.gd", "behavior": "static"},
	{"path": "res://src/legacy/scenes/contour_map.gd", "behavior": "drift"},
	# Long-form motion - `fractal_zoom` (detail at every scale, so the camera can move forward forever) and `tunnel_run` (a
	# first-person ride); both on `drift`, the fractal also on `static`.
	{"path": "res://src/legacy/scenes/fractal_zoom.gd", "behavior": "drift"},
	{"path": "res://src/legacy/scenes/fractal_zoom.gd", "behavior": "static"},
	{"path": "res://src/legacy/scenes/tunnel_run.gd", "behavior": "drift"},
	# "the-point" scenes (camera holds, per the brief).
	{"path": "res://src/legacy/scenes/eye.gd", "behavior": "static"},
	{"path": "res://src/legacy/scenes/two_eyes.gd", "behavior": "static"},
	{"path": "res://src/legacy/scenes/prism.gd", "behavior": "static"},
	{"path": "res://src/legacy/scenes/prism_split.gd", "behavior": "static"},
	{"path": "res://src/legacy/scenes/eye_prism.gd", "behavior": "static"},
	{"path": "res://src/legacy/scenes/two_prisms.gd", "behavior": "static"},
	{"path": "res://src/legacy/scenes/prism_swarm.gd", "behavior": "drift"},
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


## The file of the scene named [param name]: its script, else its declaration ([constant GhostScene.DECLARED]); "" for
## neither.
static func path_of(name: String) -> String:
	var script := "res://src/legacy/scenes/%s.gd" % name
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
	var path := "res://src/legacy/scenes/%s.gd" % name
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
			out[key] = {"label": row["label"], "type": "sampled", "default": r,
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
