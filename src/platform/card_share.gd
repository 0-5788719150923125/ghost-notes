extends Node
class_name CardShare

## CardShare - the graphics card divided between every Ghost Notes drawing on it: the window in use, its show's process, a fresh
## copy getting ready, an export, a probe. The card knows no priorities and gives each program all it asks for, so each holds
## ITSELF to a share: between them they keep it busy [constant MOST] of the time and leave the rest to the desktop.
##
## Each measures what its own frames take on the card (the time stamps of every viewport it draws), and says so with its weight
## in a small file beside the others' (a folder in memory, [method folder]); one unheard for [constant STALE_S] counts for
## nothing. What each may take is worked out by all alike ([method share]): one that needs less than its part takes what it
## needs, and those that need more divide the rest by their weights. Alone, it may take all of [constant MOST].
##
## The share is kept by drawing fewer frames, never worse ones: the most frames a second is lowered to what it pays for, and where
## the engine keeps no such number (a recording, drawn as fast as it goes) the frame is begun later.
##
##   CardShare.most = 60                # the most frames a second this process wants, 0 for its screen's own
##   CardShare.role = "waiting"         # a key of ROLES; what a launch says in GHOST_CARD_ROLE, else what it is
##
## [Boot] puts one in every process that draws. Test: tests/platform/card_share_unit.gd; for real,
## tests/platform/card_share_probe.gd.

## Who draws, and how much each counts against the others.
const ROLES := {
	"used": {"label": "In use", "weight": 4.0, "blurb": "The window a person is at, and its show."},
	"export": {"label": "Export", "weight": 2.0, "blurb": "A film being drawn, which nobody watches."},
	"probe": {"label": "Probe", "weight": 1.0, "blurb": "A test that draws."},
	"waiting": {"label": "Getting ready", "weight": 0.5, "blurb": "A fresh copy of the app, until it takes the window's place."},
}
const ROLE := "GHOST_CARD_ROLE"
## How much of the time the card may be busy with all of them.
const MOST := 0.85
## No process draws fewer frames a second than this for its share.
const LEAST_FPS := 4.0
const LOOK_S := 0.5
const STALE_S := 5
## A test's: another folder.
static var at := ""

static var role := _role()
## The most frames a second it wants, 0 for as many as its screen shows.
static var most := 0
## What a frame takes on the card (ms), and how much of the card it may have now.
static var cost := 0.0
static var part := MOST
## Whether a show plays here for someone to watch: said beside the shares ([constant PLAYING]), for what can wait to stand aside
## (scripts/green.py).
static var plays := false
const PLAYING := "playing"

# the weight its role has
static var _weight := _weight_of(role)

var _since := 0.0
var _ms := 0.0
var _frames := 0
var _seen := -1
var _begun := 0                    # when the last frame was let begin (usec)


static func _role() -> String:
	if OS.has_feature("movie") or OS.get_cmdline_user_args().has("--export"):
		return "export"
	var said := OS.get_environment(ROLE)
	if ROLES.has(said):
		return said
	return "probe" if Files.is_probe_launch(OS.get_cmdline_args()) or OS.get_environment("XAUTHORITY").contains("xvfb-run") \
		else "used"


## What it is from now on, and what it starts.
static func become(what: String) -> void:
	role = what
	_weight = _weight_of(what)
	OS.set_environment(ROLE, what)


## The folder they say it in: in memory where the system has one for this person.
static func folder() -> String:
	if not at.is_empty():
		return at
	var run := OS.get_environment("XDG_RUNTIME_DIR")
	return (run if not run.is_empty() else OS.get_temp_dir()).path_join("ghost-notes-card")


## How much of the card one of weight [param mine] may take beside [param others]: x the weight of each, y its need, how much of
## the card it would take at the frames it wants.
static func share(mine: float, others: PackedVector2Array) -> float:
	var left := MOST
	var weights := mine
	var open := others.duplicate()
	for o in open:
		weights += o.x
	var settled := true
	while settled:
		settled = false
		for i in range(open.size() - 1, -1, -1):
			if open[i].y <= left * open[i].x / weights:
				left -= open[i].y
				weights -= open[i].x
				open.remove_at(i)
				settled = true
	return left * mine / weights


func _enter_tree() -> void:
	process_priority = -1000
	become(role)
	DirAccess.make_dir_recursive_absolute(folder())


func _exit_tree() -> void:
	# (a test may take nothing away outside its own: the next app to look clears it)
	if not Settings.is_probe_launch(OS.get_cmdline_args()):
		Files.remove(_file())


func _process(delta: float) -> void:
	_measure()
	_hold()
	_since += delta
	if _since >= LOOK_S or _begun == 0:
		_since = 0.0
		_look()
	_begun = Time.get_ticks_usec()


# What the last frame the card has finished took there: every viewport's own stretch of it.
func _measure() -> void:
	var card := RenderingServer.get_rendering_device()
	if card == null or int(card.get_captured_timestamps_frame()) == _seen:
		return
	_seen = int(card.get_captured_timestamps_frame())
	var from := {}
	for i in card.get_captured_timestamps_count():
		var name := card.get_captured_timestamp_name(i)
		if name.begins_with("vp_begin_"):
			from[name.trim_prefix("vp_begin_")] = card.get_captured_timestamp_gpu_time(i)
		elif name.begins_with("vp_end_") and from.has(name.trim_prefix("vp_end_")):
			_ms += float(card.get_captured_timestamp_gpu_time(i) - int(from[name.trim_prefix("vp_end_")])) / 1000000.0
	_frames += 1


# A frame begun too soon for the share is begun later (where the engine's own limit held, it never is).
func _hold() -> void:
	if cost <= 0.0 or _begun == 0:
		return
	var early := cost * 1000.0 / part * 0.97 - float(Time.get_ticks_usec() - _begun)
	if early > 500.0:
		OS.delay_usec(int(minf(early, 1000000.0 / LEAST_FPS)))


func _look() -> void:
	_watch_all()
	if _frames > 0:
		var now := _ms / float(_frames)
		cost = now if cost <= 0.0 else lerpf(cost, now, 0.6)
		_ms = 0.0
		_frames = 0
	var wish := float(most) if most > 0 else _screen()
	say(_file(), _weight, cost * wish / 1000.0)
	if plays and _weight >= float((ROLES["used"] as Dictionary)["weight"]):
		Files.write_text(folder().path_join(PLAYING), str(OS.get_process_id()))
	part = share(_weight, _others())
	var pays := maxf(part * 1000.0 / cost, LEAST_FPS) if cost > 0.0 else INF
	var to := most if pays >= wish else int(pays)
	if Engine.max_fps != to and (to == most or Engine.max_fps == 0 or absf(Engine.max_fps - to) > to * 0.06):
		Engine.max_fps = to


static func _weight_of(what: String) -> float:
	return float((ROLES[what] as Dictionary)["weight"])


## Writes in [param path] what one of them says: its weight and its need.
static func say(path: String, weight: float, need: float) -> void:
	Files.write_text(path, "[%f, %f]" % [weight, need])


var _views: Array[SubViewport] = []
var _views_of := -1


# Every viewport there is, timed: one made since as well. The tree is walked for them only where a node was made or freed since.
func _watch_all() -> void:
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	if nodes != _views_of or _views.any(func(v: Variant) -> bool: return not is_instance_valid(v)):
		_views_of = nodes
		_views.assign(get_tree().root.find_children("*", "SubViewport", true, false))
	var now: Array[RID] = [get_tree().root.get_viewport_rid()]
	for v in _views:
		now.append(v.get_viewport_rid())
	# (said again each time: whoever measures one for itself leaves it untimed)
	for r in now:
		RenderingServer.viewport_set_measure_render_time(r, true)


static func _screen() -> float:
	var hz := DisplayServer.screen_get_refresh_rate()
	return hz if hz > 0.0 and DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED else 60.0


static func _file() -> String:
	return folder().path_join(str(OS.get_process_id()))


# What the others say, those heard lately.
static func _others() -> PackedVector2Array:
	var out := PackedVector2Array()
	var now := int(Time.get_unix_time_from_system())
	for f in DirAccess.get_files_at(folder()):
		var path := folder().path_join(f)
		if path == _file() or not f.is_valid_int():
			continue
		var quiet := now - int(FileAccess.get_modified_time(path))
		if quiet > STALE_S:
			if quiet > 60 and not Settings.is_read_only():
				Files.remove(path)
			continue
		var said := FileAccess.get_file_as_string(path).trim_prefix("[").split_floats(",")
		if said.size() == 2:
			out.append(Vector2(said[0], said[1]))
	return out


## The memory free on the card, in GB; 99 where that is not told. Waits for a program: a worker's.
static func room() -> float:
	if OS.get_name() != "Linux":
		return 99.0
	for d in DirAccess.get_directories_at("/sys/class/drm"):
		var has := Background.told("/sys/class/drm/%s/device/mem_info_vram_total" % d)
		if not has.is_empty() and has[0].is_valid_int():
			return float(int(has[0]) - int(Background.told("/sys/class/drm/%s/device/mem_info_vram_used" % d)[0])) / 1073741824.0
	var out: Array = []
	if OS.execute("nvidia-smi", PackedStringArray(["--query-gpu=memory.free", "--format=csv,noheader,nounits"]), out) == 0 \
			and String(out[0]).strip_edges().get_slice("\n", 0).is_valid_int():
		return float(String(out[0]).strip_edges().get_slice("\n", 0)) / 1024.0
	return 99.0
