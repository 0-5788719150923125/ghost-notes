extends "res://tests/probe_case.gd"

## The card table's own light ([Lights], `light` in a set dresser's `table.json`), in the format that draws it ([EpisodeSetPart]).
## On a fixture of its own:
##
##   - A table with no light is lit as every table was: the lamp, the fill, the room's out-of-shot candles, the room's picture as
##     painted - and a table rebuilt without its light goes back to that.
##   - A table with one has none of those: its sky in the environment, its sun leading (every candle a fill), its screens' layer
##     cast with by the sun alone - no candle, no lamp - and the room's picture casts no shadow (a low sun behind the table would
##     throw it over the cards).
##   - It moves with show time and nothing else: a cloud over the sun dims the sun and the room's picture, and the same moment
##     twice is the same light.
##   - Its exposure follows the cloth: on a pale cloth the sun is held lower than on a dark one.
##   - One draft leans every flame alike on the screen: candles at the table's two ends in one wind lean the same on the screen -
##     where each read across its own line of sight to the lens, they would not (the control).
##   - Each candle's light is its share of the Environment's, by its thing's name: one put out leaves the other burning (control).
##   - The cards are never in the dark: with nothing in the light reaching them and no candle to lead, the lamp hangs over the
##     table after all - against a torch, which needs none.
##
##   tests/run_boot_probe.sh tests/world/table_light_check.gd 300
##
## A boot probe (the format reaches the Director); no GPU needed.

const DIR := "user://table_light_check"

## A small set table: a lit candle and a stone, at the back.
const THINGS := {"materials": {"wax": {"kind": "wax", "color": "#e8dcc0"}, "slate": {"kind": "stone", "color": "#4a4a50"}},
	"things": [
		{"name": "a pillar", "place": "back left",
			"parts": [{"shape": "lathe", "profile": [[0, 0], [2.4, 0], [2.4, 8], [0, 8]], "material": "wax", "wick": true}]},
		{"name": "a stone", "place": "back right", "parts": [{"shape": "ball", "size": [5, 3, 4], "material": "slate"}]}]}

## A day: a sun through a window, clouds that cover half the sky, crows, a torch and a lantern.
const DAY := {"sky": {"color": "#b8c8d8", "strength": 0.6},
	"sun": {"look": "sun", "from": "back left", "height": 35, "strength": 0.9},
	"through": [{"name": "the window", "kind": "window", "size": [120, 160], "panes": [2, 3]}],
	"clouds": {"cover": 0.5, "size": 0.3, "speed": 0.8, "thickness": 0.9},
	"birds": {"look": "crow", "every": 20},
	"lamps": [{"name": "a torch", "look": "torch", "from": "left", "shadows": true},
		{"name": "a lantern", "look": "lantern", "from": "right"}],
	"shadows": [{"name": "a beam", "parts": [{"shape": "box", "size": [300, 15, 15]}], "shadow": [0, -10], "height": 200},
		{"name": "a rope", "parts": [{"shape": "tube", "path": [[0, 0, 0], [0, -120, 0]], "radius": 1.5}], "shadow": [-20, 0],
			"height": 140,
			"move": {"kind": "swing", "amount": 0.6}}]}

var format: EpisodeSetPart
var subs: Subtitles


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_fixture()
	var stage := SubViewport.new()
	stage.size = Vector2i(640, 360)
	stage.own_world_3d = true
	add_child(stage)
	Director.detach()
	format = EpisodeSetPart.made("table")
	format.format.mount(stage)
	Director.attach(stage, format.format)
	Director.hold(true)
	subs = preload("res://src/show/subtitles.gd").new()
	add_child(subs)
	format.format.bind_captions(subs)

	print("a table with no light of its own")
	_lay("dark", {})
	_legacy()

	print("a table with a light of its own")
	_lay("dark", {"light": DAY})
	var rig: Lights.Rig = format._light_part._rig
	_ok(rig != null, "the light is built")
	_ok(not format._lamp.visible and not format._fill.visible and format._light_part._glows.is_empty(),
		"the lamp, the fill and the room's candles give way to it (%s, %s, %d)"
			% [format._lamp.visible, format._fill.visible, format._light_part._glows.size()])
	_ok(format._env.ambient_light_color.is_equal_approx(Color.html("#b8c8d8")) and format._env.ambient_light_energy > 0.0,
		"its sky is the environment's ambient")
	_ok(rig.leads() and format._light_part._key_flame == -1 and format._light_part.lead_name() == "the sun",
		"the sun leads, every candle a fill (%s)" % format._light_part.lead_name())
	var cast_screens := 0
	for l: Variant in format._lights:
		cast_screens += 1 if (((l as Dictionary)["light"] as OmniLight3D).shadow_caster_mask & Lights.SCREEN_MASK) != 0 else 0
	for l in rig.lamps:
		cast_screens += 1 if ((l.light as Light3D).shadow_caster_mask & Lights.SCREEN_MASK) != 0 else 0
	cast_screens += 1 if (format._lamp.shadow_caster_mask & Lights.SCREEN_MASK) != 0 else 0
	_ok(cast_screens == 0 and not format._lights.is_empty(), "no light but the sun casts with its screens (%d do)" % cast_screens)
	var shadow_casters := 0
	for l in rig.lamps:
		shadow_casters += 1 if ((l.light as Light3D).shadow_caster_mask & Lights.CASTER_LAYER) != 0 else 0
	_ok(rig.casters.size() == 2 and shadow_casters == rig.lamps.size() and (format._lamp.shadow_caster_mask & Lights.CASTER_LAYER)
		!= 0,
		"the shadows out of the shot are built and every lamp casts with them (%d built, %d of %d lamps)"
			% [rig.casters.size(), shadow_casters, rig.lamps.size()])
	_ok(format._backdrop.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "the room's picture casts no shadow")
	_ok(not format._light_part._seen.is_empty(), "the table the camera sees is sampled")

	print("it moves with show time")
	var clear := -1.0
	var cloudy := -1.0
	for i in 4000:
		var t := float(i) * 0.5
		var c := Lights.cloud_at(rig.field, t)
		if c < 0.01 and clear < 0.0:
			clear = t
		if c > 0.99 and cloudy < 0.0:
			cloudy = t
	format._light_part.tick(clear)
	var sun_clear: float = rig.sun.light_energy
	var room_clear := float(format._backdrop_mat.get_shader_parameter("shade"))
	format._light_part.tick(cloudy)
	var sun_cloudy: float = rig.sun.light_energy
	var room_cloudy := float(format._backdrop_mat.get_shader_parameter("shade"))
	_ok(clear >= 0.0 and cloudy >= 0.0 and sun_cloudy < sun_clear * 0.3, "a cloud dims the sun (%.2f to %.2f)"
		% [sun_clear, sun_cloudy])
	_ok(room_clear > 0.99 and room_cloudy < room_clear and room_cloudy > 0.3,
		"a cloud dims the room's picture, about a stop (%.2f to %.2f)" % [room_clear, room_cloudy])
	format._light_part.tick(77.7)
	var a := _energies()
	format._light_part.tick(12.0)
	var swung := (rig.casters[1].pivot as Node3D).basis
	format._light_part.tick(77.7)
	_ok(a == _energies(), "the same moment twice is the same light")
	_ok(not swung.is_equal_approx((rig.casters[1].pivot as Node3D).basis),
		"the rope hangs the same at 12 s and at 77.7 s - it does not swing")

	print("its exposure follows the cloth")
	var dark_sun: float = rig.sun_energy
	var dark_hot := format._light_part._hot_lum()
	_lay("pale", {"light": DAY})
	var pale_sun: float = format._light_part._rig.sun_energy
	_ok(format._light_part._hot_lum() > dark_hot and pale_sun < dark_sun,
		"on a pale cloth the sun is held lower (%.2f, against %.2f on a dark one)" % [pale_sun, dark_sun])

	print("one draft leans every flame alike")
	_wind_lean()

	print("the cards are never in the dark")
	_lay("dark", {"light": {"sky": {"color": "#10141c", "strength": 0.03}}}, {"materials": {}, "things": []})
	_ok(format._lamp.visible and format._light_part._key_flame == -1,
		"nothing lights the cards and no candle leads: the lamp hangs over them (%s)" % format._light_part.lead_name())
	_lay("dark",
		{"light": {"sky": {"color": "#10141c", "strength": 0.03},
		"lamps": [{"name": "a torch", "look": "torch", "from": "left", "strength": 0.8}]}},
		{"materials": {}, "things": []})
	_ok(not format._lamp.visible and format._light_part.lead_name() == "a torch",
		"control: a torch lights them, and no lamp is hung (%s)" % format._light_part.lead_name())

	print("a table rebuilt without its light")
	_lay("dark", {})
	_legacy()

	Director.hold(false)
	Director.detach()
	Files.remove_tree(DIR)
	print("table_light_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(0 if _fails == 0 else 1)


## Candles at either end of the back of the table, in a steady draft from the back left (toward the lens and
## to the right): how far each leans on the screen, and how far each would by its own line of sight.
func _wind_lean() -> void:
	var pillar := {"shape": "lathe", "profile": [[0, 0], [2.4, 0], [2.4, 8], [0, 8]], "material": "wax", "wick": true}
	var things := {"materials": {"wax": {"kind": "wax", "color": "#e8dcc0"}},
		"things": [{"name": "a pillar", "place": "back left", "parts": [pillar]},
			{"name": "another pillar", "place": "back right", "parts": [pillar]}]}
	_lay("dark", {"light": {"sky": {"color": "#b8c8d8", "strength": 0.6},
		"wind": {"from": "back left", "strength": 0.6, "gusts": 0.0, "every": 30}}}, things)
	var flames: Array = []
	for l: Variant in format._lights:
		flames.append_array((l as Dictionary)["flames"])
	_ok(flames.size() == 2, "two candles stand (%d)" % flames.size())
	if flames.size() != 2:
		return
	var right: Vector3 = format._cam.global_transform.basis.x
	var shown := PackedFloat32Array()
	var by_sight := PackedFloat32Array()
	var apart := (flames[0]["base"] as Vector3).distance_to(flames[1]["base"] as Vector3)
	format._light_part.tick_props(20.0)
	for f: Dictionary in flames:
		var up: Vector3 = ((f["mesh"] as MeshInstance3D).transform.basis.y).normalized()
		shown.append(up.dot(right) / maxf(up.y, 1e-3))
		var w := Winds.flame(format._wind, 20.0, f["base"] as Vector3, Flame.H, float(f.get("open", 1.0)))
		var los := (format._cam.global_position - (f["base"] as Vector3)) * Vector3(1, 0, 1)
		var across := Vector3.UP.cross(los.normalized())
		var ax: Vector3 = w["axis"]
		by_sight.append(ax.dot(across) / maxf(ax.y, 1e-3))
	_ok(apart > 0.3 and absf(shown[0]) > 0.15, "the candles stand apart (%.2f m) and lean (%.2f)" % [apart, shown[0]])
	_ok(absf(shown[0] - shown[1]) < 0.03, "the same draft leans two candles differently on the screen (%.2f and %.2f)"
		% [shown[0], shown[1]])
	_ok(absf(by_sight[0] - by_sight[1]) > 0.15, "control: read across their own sight they would lean alike (%.2f and %.2f)"
		% [by_sight[0], by_sight[1]])
	var lights: Array = format._lights.map(func(l: Dictionary) -> Light3D: return l["light"])
	var lit: bool = lights.all(func(l: Light3D) -> bool: return l.light_energy > 0.0)
	format._light_part.shares = {"a pillar": 0.0}
	format._light_part.tick_props(20.0)
	_ok(lit and (lights[0] as Light3D).light_energy == 0.0 and (lights[1] as Light3D).light_energy > 0.0,
		"a candle's share on the Environment card puts out its light, and no other's")
	format._light_part.shares = {}


func _legacy() -> void:
	_ok(format._light_part._rig == null and format._lamp.visible and format._fill.visible, "lit by the lamp and the fill")
	_ok(format._light_part._glows.size() >= 2 and format._light_part._glows.size() <= 3,
		"the room's out-of-shot candles burn (%d)" % format._light_part._glows.size())
	_ok(is_equal_approx(format._env.ambient_light_energy, 0.18), "the room's own ambient (%.2f)"
		% format._env.ambient_light_energy)
	var shade: Variant = format._backdrop_mat.get_shader_parameter("shade")
	_ok(shade == null or is_equal_approx(float(shade), 1.0), "the room's picture as painted (%s)" % str(shade))


## Every light's energy, as it is now.
func _energies() -> Array:
	var out: Array = []
	if format._light_part._rig != null:
		out.append(format._light_part._rig.sun.light_energy if format._light_part._rig.sun != null else 0.0)
		for l in format._light_part._rig.lamps:
			out.append((l.light as Light3D).light_energy)
			out.append((l.light as Light3D).position)
		for b: Variant in format._light_part._rig.bird_nodes:
			out.append((b as MeshInstance3D).visible)
		for c in format._light_part._rig.casters:
			out.append((c.pivot as Node3D).transform)
	return out


## The table on [param cloth] with [param extra] beside [param things] (THINGS when not given), built anew.
func _lay(cloth: String, extra: Dictionary, things: Dictionary = THINGS) -> void:
	var dir := DIR.path_join(cloth)
	var table := things.duplicate(true)
	table.merge(extra, true)
	var f := FileAccess.open(dir.path_join("table.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(table))
	f.close()
	var cards: Array = []
	for i in 3:
		cards.append({"key": "c%d" % i, "name": "Card %d" % i, "numeral": str(i), "reversed": false, "jumper": false,
			"position": {}, "booklet": {}, "art": ""})
	var doc := {"show": "light-check", "seed": 4321, "dir": dir, "images": {"surface": dir.path_join("surface.png")},
		"plan": {"look": {"candles": 1, "frame": {"stock": "#2a2a30"}}}, "cards": cards}
	subs.document = {"source": "", "title": "Light Check", "table": doc}
	format._key = ""
	format._ensure_doc()


func _fixture() -> void:
	Files.remove_tree(DIR)
	for cloth: Variant in ["dark", "pale"]:
		var dir := DIR.path_join(cloth)
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
		var surf := Image.create(192, 128, false, Image.FORMAT_RGB8)
		surf.fill(Color(0.18, 0.08, 0.1) if cloth == "dark" else Color(0.93, 0.9, 0.84))
		surf.save_png(dir.path_join("surface.png"))
