extends RefCounted
class_name Graphics

## Graphics - how finely the stage is drawn, live and in an export: the same picture, each at a quality of its own.
##
## What is drawn never changes with it: a row is how finely the renderer draws what the show already is (samples a
## pixel takes, texture filtering across a slant, taps softening a shadow's edge or the ambient occlusion), never a
## light, a color or a place. The one row that changes the look, bounce light, is one choice for both columns
## (`shared`: an export must look as the viewer did) and is off until chosen.
##
## Two columns, live and export. The live defaults are the plain picture; an export's are the finest each row offers
## (a slow frame costs a render only time), except supersampling at 1.5x: at a 1080p export's 2880 x 1620 the stage's
## GPU time is 21.0 ms without it, 38.5 at 1.5x and 63.5 at 2x, and 1.5x does most of what 2x does. Choices are made
## on the panel ([GraphicsPanel]) and kept in `[graphics]` as `live_<key>` and `export_<key>`; an export render reads
## ghost.cfg as every render does, and writes nothing.
##
## Resolution is the live viewer's alone (`only`). The window stretches its canvas (`canvas_items`, 1080 units high)
## and the stage is the frame in those units, scaled to the window as shown. The row is how many lines that is
## ([method stage_size], asked by whoever sizes the stage and again when the row changes, [method bind_stage]'s
## `refit`); an export is drawn at its own size. GPU time grows about 2.4 ms a million pixels over a 1.4 ms base.
##
## Two supersamplings blend ([constant BLENDED], [FrameBlend]): drawn a little larger, a share of the last frame kept. One fixed
## size blended is steadier than a size drawn anew each frame, and smears less than the engine's TAA or FSR 2, which lose what
## props move by in their shaders (`tests/render/edges_probe.gd` scores every way).
##
## It reaches the stage's own viewport ([method bind_stage]: supersampling, texture filtering) and the renderer's
## globals (ambient occlusion and bounce light quality, subsurface scattering, shadow filtering, the fog's grid); one
## process has one stage. A medium hands its environment to [method dress], which sets bounce light on it and keeps it
## to set again when the row changes.
##
## Subsurface scattering's spread is project.godot's (`subsurface_scattering_scale`, 0.005: a tenth of the engine's, which is for
## things a meter tall), so every renderer has it, a probe's too. At the engine's, on a table, its taps land centimeters off: a
## pale thing in front of a crystal or wax is copied into it as bands beside its edge.
##
## An export already supersamples the whole frame (exporter.gd's QUALITIES `ss`, held to 1.5x by the scratch file's
## size). The 3D's own supersampling is resolved on the graphics card before the frame is written, so it costs only
## time and memory, held under [constant SUPERSAMPLE_MOST].
##
## Shadow filtering keeps every shadow's width: Godot spreads a light's `shadow_blur` over a radius its quality sets,
## and [ShadowFilter] divides a light's blur by that radius as it is made, so the quality is written where
## ShadowFilter reads it before any light is made, and a light already made has its blur rescaled
## ([method _set_shadows]): a lamp's, a candle's and a sun's.

## Where the choices are kept, in ghost.cfg.
const SECTION := "graphics"
## Whether the show runs in a process of its own ([StageFront]), kept beside the rows.
const APART := "stage_apart"
const TIERS := ["live", "export"]

## The rows. `options`: [value, what a person reads], in order; `live` and `export`: each column's default - or
## `shared` and `default` for a row that is one choice for both, or `only` the one column that has it and `other`,
## what the other column's cell says.
const SETTINGS := {
	"resolution": {"label": "Resolution",
		"blurb": "How many lines the show is drawn at in the viewer, then scaled to the window whatever its size: 1080p is what it always drew. 4K is sharper on a 4K screen and four times the pixels - about three times the graphics card's work on a table; 720p is a little over half of it. An export is drawn at the size it is exported at, whatever is chosen here.",
		"options": [[720, "720p"], [1080, "1080p"], [1440, "1440p"], [2160, "4K"]], "only": "live", "live": 1080,
		"other": "its own size"},
	"supersample": {"label": "Supersampling",
		"blurb": "Draws the 3D larger and scales it down, so every pixel is the mean of several: glints on metal and glass, brush hairs, chains and thin lines stop shimmering, which multisampling (only the edges of shapes) cannot do. The cost grows with the square - 2x is four times the shading. The blended choices draw only a little larger and keep a share of the last frame in each new one: most of the steadiness for much less of the cost, and a little softer.",
		"options": [[1.0, "Off"], [1.1, "1.1x, blended"], [1.25, "1.25x, blended"], [1.5, "1.5x"], [2.0, "2x"]], "live": 1.0,
			"export": 1.5},
	"nudge": {"label": "Nudge",
		"blurb": "Moves the eye half a pixel between one frame and the next and shows the two averaged, so every pixel has twice the samples for nearly no cost, at any Supersampling: jagged edges and thin lines smooth out. What moves is a little softer.",
		"options": [[false, "Off"], [true, "On"]], "live": false, "export": false},
	"anisotropy": {"label": "Texture filtering",
		"blurb": "How sharp a texture stays across a slant: a table's painting toward its far side, words on a sheet lying flat, a desk's grain. Nearly free on a recent graphics card.",
		"options": [[1, "2x"], [2, "4x"], [3, "8x"], [4, "16x"]], "live": 2, "export": 4},
	"occlusion": {"label": "Ambient occlusion",
		"blurb": "The soft shade where things meet the cloth and each other (and bounce light, when it is on). Higher takes more samples at full size: smoother, and held to small things.",
		"options": [[2, "Medium (half size)"], [3, "High"], [4, "Ultra"]], "live": 2, "export": 4},
	"subsurface": {"label": "Subsurface scattering",
		"blurb": "Light carried under the surface of wax, skin, paper and stone. Higher takes more samples, so it spreads smoothly rather than in steps.",
		"options": [[1, "Low"], [2, "Medium"], [3, "High"]], "live": 1, "export": 3},
	"shadows": {"label": "Shadow filtering",
		"blurb": "How many taps soften the edge of a shadow - a candle's, a lamp's or the sun's. The edge is as wide at either; more taps make it smoother, and still as the camera moves.",
		"options": [[4, "High"], [5, "Ultra"]], "live": 4, "export": 5},
	"fog": {"label": "Fog detail",
		"blurb": "The grid the volumetric fog and its light shafts are worked out on. Finer is smoother, and costs as a cube.",
		"options": [[64, "Normal"], [96, "Fine"], [128, "Finest"]], "live": 64, "export": 128},
	"detail": {"label": "Far detail",
		"blurb": "How soon the many things of a wide place are drawn more simply as they stand farther off. Automatic draws all of it, and less only while this machine cannot keep up. What a shot is of stays whole at any of them, and a video always has all of it.",
		"options": [[-1, "Automatic"], [0, "All of it"], [1, "A little less"], [2, "Less"], [3, "Least"]], "only": "live",
			"live": -1,
			"other": "all of it"},
	"bounce": {"label": "Bounce light",
		"blurb": "CHANGES THE LOOK, so it is one choice for the viewer and the export: light falling on the cloth and the things bounces onto what is near them (screen-space indirect light) - a candle's pool on a red cloth tints the brass bowl over it. Only what is on screen bounces. Its quality is Ambient occlusion's.",
		"options": [[false, "Off"], [true, "On"]], "shared": true, "default": false},
}

## The supersamplings that keep a share of the last frame too ([FrameBlend]).
const BLENDED := [1.1, 1.25]

## The most pixels the 3D is drawn at, supersampled: a 1080p export's 2880 x 1620 at 2x. A 4K export (drawn at its own
## size) takes 1.5x under it, and a large live window less: the buffers, multisampled four times, grow with the pixels.
const SUPERSAMPLE_MOST := 5760 * 3240

## The lines the live stage is drawn at by default: a pixel to a unit of the window's canvas, which is 1080 units high
## at any window (`display/window/stretch` in project.godot).
const LINES_AS_DRAWN := 1080

## Bounce light at a table's scale: Godot's own reach is 5 m, a room's; things on a table are a few centimeters to a few
## tens apart, and light from across the cloth reaches them.
const BOUNCE_REACH := 0.35
const BOUNCE_STRENGTH := 1.0

## Set by a probe, or by one render told so ([method take_args]), never by a person's own app: a tier to draw at whatever the
## process is (`--graphics export`), and rows told outright (`--graphics supersample=2`), laid over the settings.
static var tier_override := ""
## The screen's pixels to a unit of the shown frame, told by the viewer's window ([StageFront]'s `size`); 0 where no viewer shows
## it (a still, a render).
static var shown_scale := 0.0
## The least share of its lines the live stage is drawn at, however small the window.
const SHOWN_LEAST := 0.25
static var overrides := {}

static var _stage: WeakRef = null
static var _refit := Callable()      # what sizes the stage again when its resolution changes ([method bind_stage])
static var _nudged: Camera3D = null   # the eye [method _nudge] last moved
static var _nudge_odd := false
static var _blend: Compositor = null  # what blends frames, laid over the stage's world while it is chosen
static var _measuring := {}          # who has asked for the stage's drawing time ([method measure]): a name -> true
static var _envs: Array = []         # WeakRefs of the environments the mediums handed in
## What this process's main thread last read of each row (its key in [constant SECTION]), for what is built on a worker:
## the settings' owner is a node of the tree, which a worker may not ask for (a table built away, `StoodAside.stand`,
## hands its environment to [method dress]). Read on the main thread, every row, as the stage is bound ([method apply]);
## it and [member _envs] are held by [member _lock].
static var _read := {}
static var _lock := Mutex.new()


## The column this process draws at: an export render's, else the live viewer's.
static func tier() -> String:
	if not tier_override.is_empty():
		return tier_override
	return "export" if exporting() else "live"


## Whether this process is an export's render ([Boot]'s own test).
static func exporting() -> bool:
	return OS.get_cmdline_user_args().has("--export")


## Where [param key]'s choice for [param t] is kept in [constant SECTION].
static func key_of(key: String, t: String) -> String:
	return key if bool(Registry.field(SETTINGS, key, "shared", false)) else "%s_%s" % [t, key]


## Whether [param key] is a choice at tier [param t]: a row `only` one column has is none in the other.
static func has_tier(key: String, t: String) -> bool:
	var only := String(Registry.field(SETTINGS, key, "only", ""))
	return only.is_empty() or only == t


## [param key]'s default for [param t] (null where the tier has no such choice).
static func default_of(key: String, t: String) -> Variant:
	var row := Registry.row(SETTINGS, key)
	return row.get("default") if bool(row.get("shared", false)) else row.get(t)


## [param key]'s values, in order.
static func values_of(key: String) -> Array:
	var out: Array = []
	for o: Variant in Registry.field(SETTINGS, key, "options", []):
		out.append((o as Array)[0])
	return out


## [param key]'s choice for [param t] (this process's tier when empty): a probe's override, else what is kept, else
## the default - and a kept value no option has any more is the default too. Null where the tier has no such choice.
static func value(key: String, t := "") -> Variant:
	if overrides.has(key):
		return overrides[key]
	if t.is_empty():
		t = tier()
	if not has_tier(key, t):
		return null
	var dflt: Variant = default_of(key, t)
	var k := key_of(key, t)
	var v: Variant = dflt
	_lock.lock()
	if OS.get_thread_caller_id() != OS.get_main_thread_id():
		# ...on a worker, what the main thread last read ([member _read])
		v = _read.get(k, dflt)
	else:
		var st := Files.settings()
		v = st.call("read", SECTION, k, dflt) if st != null else dflt
		_read[k] = v
	_lock.unlock()
	return v if values_of(key).has(v) else dflt


## The stage, handed by whoever builds it (`main._stage_host`, a probe): dressed now and whenever it is resized (the
## supersampling's cap is by its size), and everything else applied with it. [param refit] is what sizes it
## ([method stage_size]): called whenever a row is applied after, never from here - its owner sizes it once it has
## built what shows it.
static func bind_stage(stage: SubViewport, refit := Callable()) -> void:
	_stage = weakref(stage)
	if not stage.size_changed.is_connected(_dress_stage):
		stage.size_changed.connect(_dress_stage)
	_refit = Callable()
	apply()
	_refit = refit
	RenderingServer.viewport_set_measure_render_time(stage.get_viewport_rid(), not _measuring.is_empty())


static func stage() -> SubViewport:
	return _stage.get_ref() as SubViewport if _stage != null else null


## What a render's `--graphics` says of how finely it is drawn, taken: `live` or `export`, a column, and `row=value`, each a row
## of [constant SETTINGS] at one of its options, in any order with commas between. What is wrong with it, "" for nothing.
static func take_args(said: String) -> String:
	for part in said.split(",", false):
		var pair := part.split("=")
		if part in TIERS:
			tier_override = part
			continue
		var options := values_of(pair[0]) if SETTINGS.has(pair[0]) else []
		var to: Variant = str_to_var(pair[1]) if pair.size() == 2 else null
		var found := options.filter(func(o: Variant) -> bool: return str(o) == str(to) or (o is float and to is int and o == float(to)))
		if found.is_empty():
			return "--graphics %s: a row is one of %s, at one of its options" \
				% [part, ", ".join(PackedStringArray(SETTINGS.keys()))]
		overrides[pair[0]] = found[0]
	return ""


## Everything as this process's tier has it: the renderer's globals, the stage, and every environment handed in.
## Called as the stage is bound, and by the panel whenever a row of this tier changes.
static func apply() -> void:
	# (every row read here, on the main thread, for what is built on a worker after - [member _read])
	for key: Variant in SETTINGS:
		value(String(key))
	var ao := int(value("occlusion"))
	var half := ao <= 2
	RenderingServer.environment_set_ssao_quality(ao as RenderingServer.EnvironmentSSAOQuality, half,
		_ps("ssao/adaptive_target", 0.5), int(_ps("ssao/blur_passes", 2)), _ps("ssao/fadeout_from", 50.0),
		_ps("ssao/fadeout_to", 300.0))
	RenderingServer.environment_set_ssil_quality(ao as RenderingServer.EnvironmentSSILQuality, half,
		_ps("ssil/adaptive_target", 0.5), int(_ps("ssil/blur_passes", 4)), _ps("ssil/fadeout_from", 50.0),
		_ps("ssil/fadeout_to", 300.0))
	RenderingServer.sub_surface_scattering_set_quality(int(value("subsurface")) as RenderingServer.SubSurfaceScatteringQuality)
	var fog := int(value("fog"))
	RenderingServer.environment_set_volumetric_fog_volume_size(fog, fog)
	_set_shadows(int(value("shadows")))
	_dress_stage()
	if _refit.is_valid():
		_refit.call()
	_lock.lock()
	var envs := _envs.duplicate()
	_lock.unlock()
	var gone: Array = []
	for w: Variant in envs:
		var env := (w as WeakRef).get_ref() as Environment
		if env != null:
			_bounce(env)
		else:
			gone.append(w)
	_lock.lock()
	for w: Variant in gone:
		_envs.erase(w)
	_lock.unlock()


static func _ps(name: String, dflt: float) -> float:
	return float(ProjectSettings.get_setting("rendering/environment/" + name, dflt))


## A medium's environment, handed as it is made (on a worker too, as a table is built away): bounce light set on it as
## the row has it, and again whenever the row changes. [param reach] and [param strength] are the medium's own, at its scale.
static func dress(env: Environment, reach := BOUNCE_REACH, strength := BOUNCE_STRENGTH) -> void:
	env.ssil_radius = reach
	env.ssil_intensity = strength
	_bounce(env)
	_lock.lock()
	var known := false
	for w: Variant in _envs:
		if (w as WeakRef).get_ref() == env:
			known = true
			break
	if not known:
		_envs.append(weakref(env))
	_lock.unlock()


static func _bounce(env: Environment) -> void:
	env.ssil_enabled = bool(value("bounce"))


## The frame being drawn is one nobody is to see ([method shot_begins]): what reads pictures as they are drawn lets it go by.
static var unseen := false


## Said by whoever moves an eye somewhere else at once, or shows a view that was not drawn: bounce light is worked from the view's
## last picture, so its first would have none. This frame is drawn twice, and the first of the two is seen by nobody.
static func shot_begins() -> void:
	if bool(value("bounce")) and not RenderingServer.frame_pre_draw.is_connected(_draw_unseen):
		RenderingServer.frame_pre_draw.connect(_draw_unseen, CONNECT_ONE_SHOT)


static func _draw_unseen() -> void:
	unseen = true
	RenderingServer.force_draw(false, 0.0)
	unseen = false
	# (the two are a nudged pair, as any two frames are)
	if RenderingServer.frame_pre_draw.is_connected(_nudge):
		_nudge()
	# (one asked for once has been drawn: it is asked for again)
	var st := stage()
	if st != null and st.render_target_update_mode == SubViewport.UPDATE_ONCE:
		st.render_target_update_mode = SubViewport.UPDATE_ONCE


## The stage's own settings: the supersampling (under [constant SUPERSAMPLE_MOST]) and the texture filtering.
static func _dress_stage() -> void:
	var st := stage()
	if st == null:
		return
	st.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	st.scaling_3d_scale = supersample_for(st.size, float(value("supersample")))
	st.anisotropic_filtering_level = int(value("anisotropy")) as Viewport.AnisotropicFiltering
	var nudges := bool(value("nudge"))
	_lay_blend(st, nudges or BLENDED.has(value("supersample")), nudges)
	if nudges != RenderingServer.frame_pre_draw.is_connected(_nudge):
		if nudges:
			RenderingServer.frame_pre_draw.connect(_nudge)
		else:
			RenderingServer.frame_pre_draw.disconnect(_nudge)
			_eye_set(_nudged, Vector2.ZERO)
			_nudged = null


## The stage's eye moved a quarter of a drawn pixel each way from its middle, the other way each frame. Told to the renderer
## alone: the camera's own node, and whatever asks it where a thing is seen, are as they were.
static func _nudge() -> void:
	var st := stage()
	var cam := st.get_camera_3d() if st != null else null
	if cam != _nudged:
		_eye_set(_nudged, Vector2.ZERO)
	_nudged = cam
	if cam == null:
		return
	_nudge_odd = not _nudge_odd
	var px := (Vector2(st.size) * st.scaling_3d_scale).max(Vector2.ONE)
	_eye_set(cam, Vector2.ONE * (0.25 if _nudge_odd else -0.25) / (px.y if cam.keep_aspect == Camera3D.KEEP_HEIGHT else px.x))


## [param cam] drawn [param by] aside, of what it sees across its kept side. An orthogonal one is left as it is.
static func _eye_set(cam: Variant, by: Vector2) -> void:
	if not is_instance_valid(cam):
		return
	var eye := cam as Camera3D
	var rid := eye.get_camera_rid()
	match eye.projection:
		Camera3D.PROJECTION_PERSPECTIVE:
			if by == Vector2.ZERO:
				RenderingServer.camera_set_perspective(rid, eye.fov, eye.near, eye.far)
			else:
				var across := 2.0 * eye.near * tan(deg_to_rad(eye.fov) * 0.5)
				RenderingServer.camera_set_frustum(rid, across, by * across, eye.near, eye.far)
		Camera3D.PROJECTION_FRUSTUM:
			RenderingServer.camera_set_frustum(rid, eye.size, eye.frustum_offset + by * eye.size, eye.near, eye.far)


## [FrameBlend] laid over the world [param st] shows, or taken off it: by the world, so every camera and every view of it has it.
static func _lay_blend(st: SubViewport, on: bool, nudged := false) -> void:
	var world := st.find_world_3d()
	if world == null:
		return
	if on and _blend == null:
		_blend = Compositor.new()
		_blend.compositor_effects = [FrameBlend.new()]
	if _blend != null:
		(_blend.compositor_effects[0] as FrameBlend).nudged = nudged
		RenderingServer.scenario_set_compositor(world.scenario, _blend.get_rid() if on else RID())
	if not on:
		_blend = null


## Whether frames are blended on the stage.
static func blends() -> bool:
	return _blend != null


## How many pixels the stage is drawn at where its frame is [param shown] units of the window's canvas large: that many
## in the live viewer unless its Resolution says otherwise, its shape kept; in an export the frame's own, always.
static func stage_size(shown: Vector2) -> Vector2i:
	var k := 1.0
	if has_tier("resolution", tier()):
		k = float(int(value("resolution"))) / float(LINES_AS_DRAWN)
		# (never finer than the screen's pixels the viewer shows it on: a smaller window draws a smaller picture; a still or a
		# render, shown on no viewer, keeps its lines)
		if shown_scale > 0.0:
			k = minf(k, maxf(shown_scale, SHOWN_LEAST))
	return Vector2i(maxi(1, roundi(shown.x * k)), maxi(1, roundi(shown.y * k)))


## The supersampling a stage of [param size] takes when [param want] is chosen: never past [constant SUPERSAMPLE_MOST]
## pixels, never under 1.
static func supersample_for(size: Vector2i, want: float) -> float:
	var px := float(maxi(size.x, 1) * maxi(size.y, 1))
	return clampf(minf(want, sqrt(SUPERSAMPLE_MOST / px)), 1.0, maxf(want, 1.0))


## The shadows' filter, every light's, at quality [param q], every shadow as wide as it was (see the header).
static func _set_shadows(q: int) -> void:
	var was := ShadowFilter.quality()
	q = clampi(q, 0, ShadowFilter.QUALITY_RADIUS.size() - 1)
	ShadowFilter.set_quality(q)
	if was == q or stage() == null:
		return
	var k := float(ShadowFilter.QUALITY_RADIUS[was]) / float(ShadowFilter.QUALITY_RADIUS[q])
	for n in stage().find_children("*", "Light3D", true, false):
		if (n as Light3D).shadow_enabled:
			(n as Light3D).shadow_blur *= k


## Where the show is drawn by another process ([StageFront]): `(on: bool) -> void`, told when its cost is wanted, and what it said
## of it last, `{px, ms}`.
static var away := Callable()
static var away_cost := {}


## The stage's drawing time, for the panel while it is shown and for the governor while frames are slow ([param who]
## asks, [param on] or off; measured while anyone does), read as the last frame's GPU milliseconds, or -1 with no stage.
static func measure(on: bool, who := "panel") -> void:
	if away.is_valid():
		away.call(on)
	if on:
		_measuring[who] = true
	else:
		_measuring.erase(who)
	var st := stage()
	if st != null:
		RenderingServer.viewport_set_measure_render_time(st.get_viewport_rid(), not _measuring.is_empty())


## ...and what drawing it takes of the processor (ms), -1 with no stage here.
static func stage_cpu_ms() -> float:
	var st := stage()
	return RenderingServer.viewport_get_measured_render_time_cpu(st.get_viewport_rid()) if st != null else -1.0


static func stage_ms() -> float:
	if away.is_valid():
		return float(away_cost.get("ms", -1.0))
	var st := stage()
	return RenderingServer.viewport_get_measured_render_time_gpu(st.get_viewport_rid()) if st != null else -1.0
