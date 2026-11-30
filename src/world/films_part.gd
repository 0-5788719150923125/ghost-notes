extends FormatPart
class_name FilmsPart

## FilmsPart - what a world's screens play over show time (next/formats_as_data.md): each `play` act (`screen`, `what`, and its
## flags `loop` and `mono`) puts a film on that screen from its start - a video file decoded as it plays ([ScreenFilm]), its sound
## in the room, or another note played live inside the show ([NestedShow]: its own scenes and song, nothing rendered ahead) - its
## glass waking first and going down after its last frame and a beat, unless something else is put on that screen first (an act
## of a kind `cuts` names on the same screen, or on a screen with a program of its own, one of `programs`). What is not ready
## shows the screen's static. The format hands it what each `play` plays ([method take]) and asks what is up on a screen ([method
## film_at], [method now]); it lights a glass with it ([method show_film]).
##
## Test: tests/dispatch/dispatch_check.gd (the Dispatch desk's screens), tests/show/nested_show_check.gd.

const FIELDS := {
	"roles": {"label": "Screens' roles", "type": "map", "default": {"terminal": "keyboard"},
		"blurb": "A screen -> what is heard of it waking stands as (else the screen's own role, [method Format.where])."},
	"wake": {"label": "Wakes over", "type": "num", "default": 0.6,
		"blurb": "How long a screen's glass takes to wake from a dot before its film's first frame moves (seconds)."},
	"hold": {"label": "Held after", "type": "num", "default": 0.8,
		"blurb": "How long a film's last frame is held after it ends, before its glass goes down as it came up (seconds)."},
	"cuts": {"label": "Cut by", "type": "list", "default": ["picture", "live", "off", "play"],
		"blurb": "The kinds of act that put something else on a screen, cutting its film short."},
	"programs": {"label": "Programs", "type": "map", "default": {"terminal": ["session", "type", "strike", "sleep"]},
		"blurb": "A screen that runs a program of its own -> the kinds of act that bring the program back, cutting a film on it short."},
}
## A note played inside the show, by path: it compiles a Director, which a world that plays no note never needs.
const NESTED := "res://src/show/nested_show.gd"

var _films := {}                 # what each `play` plays -> what it is ([method take])
var _players := {}               # ...a video file's [ScreenFilm], made when first shown
var _shows := {}                 # ...a note's [NestedShow], made when it comes up and let go when it goes
var _loads := {}                 # ...a note's song and bake being read on a worker: {task, box}
var _plays := PackedInt32Array() # the `play` acts, in order ([method index])
var _cut_by := {}                # a `play` -> the next act that puts something else on its screen (-1 none)
var _now := {}                   # each screen -> the film on it this frame ([method tick])


## The films handed in ([param films]: what each `play` plays -> its film): a player kept for each that is the same film, the rest
## let go.
func take(films: Dictionary) -> void:
	for what in _players.keys():
		var was: Dictionary = _films.get(what, {})
		var now: Dictionary = films.get(what, {})
		if String(was.get("video", "")) != String(now.get("video", "")) or float(was.get("secs", 0.0)) \
			!= float(now.get("secs", 0.0)):
			(_players[what] as ScreenFilm).stop()
			_players.erase(what)
	for what in _shows.keys():
		var was: Dictionary = _films.get(what, {})
		var now: Dictionary = films.get(what, {})
		if String(was.get("song", "")) != String(now.get("song", "")) or String(was.get("format", "")) \
			!= String(now.get("format", "")) \
				or String(was.get("reveal", "")) != String(now.get("reveal", "")) \
				or JSON.stringify(was.get("storyboard", {})) != JSON.stringify(now.get("storyboard", {})):
			_let_go(String(what))
	_films = films.duplicate(true)
	for what in _films:
		var f: Dictionary = _films[what]
		if String(f.get("kind", "")) == "note" and bool(f.get("ready", false)) and not _loads.has(what) and not f.has("stream"):
			_load(String(what))


## The `play` acts found again in the format's acts ([method Format.act_plan]), and what cuts each short: after the acts are read.
func index() -> void:
	var plan := format.act_plan() if format != null else {}
	var acts: Array = plan.get("acts", [])
	var cuts: Array = setting("cuts")
	var programs: Dictionary = setting("programs")
	_plays = PackedInt32Array()
	_cut_by = {}
	for i in acts.size():
		if String((acts[i] as Dictionary)["kind"]) != "play":
			continue
		_plays.append(i)
		var key := String((acts[i] as Dictionary)["screen"])
		var own: Array = programs.get(key, [])
		_cut_by[i] = -1
		for k in range(i + 1, acts.size()):
			var b: Dictionary = acts[k]
			var kind := String(b["kind"])
			if (kind in cuts and String(b.get("screen", "")) == key) or kind in own:
				_cut_by[i] = k
				break


## Whether any act plays a film.
func any() -> bool:
	return not _plays.is_empty()


## What the `play` acts' film [param what] is ({} where nothing by that name was handed).
func film(what: String) -> Dictionary:
	return _films.get(what, {})


## A note's song and its bake read ([method NestedShow.prepared]) on a worker live, here in a render; kept on its record once
## read.
func _load(what: String) -> void:
	var note: Dictionary = (_films[what] as Dictionary).duplicate()
	var box := {}
	if ShowFeed.render_waits():
		box["note"] = (load(NESTED) as GDScript).call("prepared", note)
		_loads[what] = {"task": -1, "box": box}
	else:
		var nested: GDScript = load(NESTED)
		_loads[what] = {"task": WorkerThreadPool.add_task(func() -> void: box["note"] = nested.call("prepared", note)), "box": box}


## The notes whose song and bake are read by now, landed on their records.
func _land() -> void:
	for what in _loads.keys():
		var l: Dictionary = _loads[what]
		var task := int(l["task"])
		if task >= 0:
			if not WorkerThreadPool.is_task_completed(task):
				continue
			WorkerThreadPool.wait_for_task_completion(task)
		_loads.erase(what)
		var got: Dictionary = (l["box"] as Dictionary).get("note", {})
		if _films.has(what) and not got.is_empty() and (got.get("stream") != null or String(got.get("song", "")).is_empty()):
			_films[what] = got


## A note's show let go.
func _let_go(what: String) -> void:
	if _shows.has(what):
		var show: Node = _shows[what]
		show.call("stop")
		show.queue_free()
		_shows.erase(what)


## Every note played inside the show let go and every film's sound stopped: the session ended under them, or the world left.
func hush() -> void:
	for f in _players.values():
		(f as ScreenFilm).stop()
	_players = {}
	for what in _shows.keys():
		_let_go(String(what))


func release() -> void:
	hush()


func _exit_tree() -> void:
	hush()
	for l in _loads.values():
		if int((l as Dictionary)["task"]) >= 0:
			WorkerThreadPool.wait_for_task_completion(int((l as Dictionary)["task"]))
	_loads = {}


## The film up on screen [param key] at [param t]: `{i, what, at (seconds into it), power (its glass: waking, then going down),
## rising (waking), mono, playing, note}`, {} for none - from a `play` on it to its last frame and a beat, unless something else
## is put on that screen first. What is not ready is the screen's static (`snow`) from its `play` on.
func film_at(key: String, t: float) -> Dictionary:
	var plan := format.act_plan() if format != null else {}
	var acts: Array = plan.get("acts", [])
	var t0s: PackedFloat32Array = plan.get("t0", PackedFloat32Array())
	var wake := float(setting("wake"))
	var hold := float(setting("hold"))
	var out := {}
	for i in _plays:
		if i >= acts.size():
			continue
		var a: Dictionary = acts[i]
		if t0s[i] == INF or t0s[i] > t or String(a["screen"]) != key:
			continue
		var cut := int(_cut_by.get(i, -1))
		var film: Dictionary = _films.get(String(a["what"]), {})
		var secs := float(film.get("secs", 0.0))
		var since := t - t0s[i]
		var at := since - wake
		var gone := secs + hold
		# a film told `loop` goes round and round until something else is put on its screen
		var looping := bool(a.get("loop", false)) and secs > 0.0
		if looping:
			gone = INF
			if at >= 0.0:
				at = fposmod(at, secs)
		if cut >= 0 and t0s[cut] <= t:
			out = {}
			continue
		# a note's show waits for what plays it to be read ([method NestedShow.prepared]): its song, or none for a silent note
		var unread := String(film.get("kind", "")) == "note" and (not film.has("stream") \
			or (film.get("stream") == null and not String(film.get("song", "")).is_empty()))
		if not bool(film.get("ready", false)) or unread:
			# not ready (a note's song not heard yet, a file not read, nothing by that name): the glass wakes on its static, as a
			# clip not imported does, until something else is put on it
			out = {"i": i, "what": String(a["what"]), "at": 0.0, "mono": false, "snow": true, "playing": false,
				"power": clampf(since / wake, 0.0, 1.0), "rising": since < wake}
			continue
		if at > gone + wake:
			out = {}
			continue
		out = {"i": i, "what": String(a["what"]), "note": String(film.get("kind", "")) == "note",
			"at": clampf(at, 0.0, maxf(secs - 0.001, 0.0)), "mono": bool(a.get("mono", false)),
			"power": clampf(since / wake, 0.0, 1.0) * clampf((gone + wake - at) / wake, 0.0, 1.0),
			"rising": since < wake, "playing": at >= 0.0 and at < secs}
	return out


## The films up at [param t] on each of [param screens] worked out ([method now]), what has been read landed, and each note up on
## a screen played inside the show at its moment ([NestedShow]: its scenes stepped by [param dt], its song heard while it plays,
## held while [param paused]); a note gone from every screen let go.
func tick(t: float, dt: float, screens: Array, paused: bool) -> void:
	_land()
	_now = {}
	if not _plays.is_empty():
		for key in screens:
			var f := film_at(String(key), t)
			if not f.is_empty():
				_now[String(key)] = f
	var up := {}
	for key in _now:
		var f: Dictionary = _now[key]
		if not bool(f.get("note", false)) or bool(f.get("snow", false)):
			continue
		var what := String(f["what"])
		up[what] = true
		if not _shows.has(what):
			var show: Node = (load(NESTED) as GDScript).new(_films[what])
			add_child(show)
			_shows[what] = show
		(_shows[what] as Node).call("play_at", float(f["at"]), dt, true, bool(f["playing"]), paused)
	for what in _shows.keys():
		if not up.has(what):
			_let_go(String(what))


## Each screen -> the film up on it as of the last [method tick].
func now() -> Dictionary:
	return _now


## Each video file's sound in the room while its picture plays ([method ScreenFilm.hear]), held while [param paused].
func hear(paused: bool) -> void:
	var playing := {}
	for key in _now:
		var f: Dictionary = _now[key]
		if bool(f["playing"]) and not bool(f.get("note", false)):
			playing[String(f["what"])] = float(f["at"])
	for what in _films:
		if String((_films[what] as Dictionary).get("kind", "")) != "file" or (not _players.has(what) and not playing.has(what)):
			continue
		_player_of(String(what)).hear(float(playing.get(what, -1.0)), self, playing.has(what), paused, ShowFeed.render_waits())


## The player of film [param what], made the first time it is shown.
func _player_of(what: String) -> ScreenFilm:
	if not _players.has(what):
		_players[what] = ScreenFilm.new(_films.get(what, {}))
	return _players[what]


## Glass [param m] showing [param film] ([method film_at]) at show time [param t]: the frame due (waited for in a render), its
## glass waking and going down; in the screen's own phosphor where it is told `mono`.
func show_film(m: ShaderMaterial, film: Dictionary, t: float) -> void:
	if bool(film.get("snow", false)):
		m.set_shader_parameter("has_face", false)
		m.set_shader_parameter("snow", 0.85)
		m.set_shader_parameter("mono", 0.0)
		m.set_shader_parameter("frame", floor(t * 24.0))
		m.set_shader_parameter("power", float(film["power"]))
		m.set_shader_parameter("rising", bool(film["rising"]))
		return
	var tex: Texture2D = null
	if bool(film.get("note", false)):
		var show: Node = _shows.get(String(film["what"]))
		tex = show.call("texture") if show != null else null
	else:
		tex = _player_of(String(film["what"])).frame_at(float(film["at"]), ShowFeed.render_waits())
	m.set_shader_parameter("has_face", tex != null)
	if tex != null:
		m.set_shader_parameter("face", tex)
	m.set_shader_parameter("snow", 0.0)
	m.set_shader_parameter("mono", 1.0 if bool(film["mono"]) else 0.0)
	m.set_shader_parameter("power", float(film["power"]))
	m.set_shader_parameter("rising", bool(film["rising"]))


## What the screens are heard doing: each glass waking as a film is put on it, where its screen stands.
func sounds() -> Array:
	var plan := format.act_plan() if format != null else {}
	var acts: Array = plan.get("acts", [])
	var t0: PackedFloat32Array = plan.get("t0", PackedFloat32Array())
	var roles: Dictionary = setting("roles")
	var out: Array = []
	for i in _plays:
		if i >= acts.size() or t0[i] == INF:
			continue
		var screen := String((acts[i] as Dictionary)["screen"])
		out.append({"t": t0[i] + 0.05, "what": "crt", "at": format.where(String(roles.get(screen, screen))) if format != null
			else Vector3.ZERO})
	return out


## When the eye turns to a screen for act [param i] ([method Format.part_looks]): a film put on it (unless `unwatched`), to its
## last frame and its glass going down; one round and round held as a look holds, until something else turns it. A screen with no
## spot of its own ([param spot] answers none, `{}`) is not looked at.
func looks_for(i: int, spot: Callable) -> Array:
	var plan := format.act_plan() if format != null else {}
	var acts: Array = plan.get("acts", [])
	var t0s: PackedFloat32Array = plan.get("t0", PackedFloat32Array())
	var sps: PackedFloat32Array = plan.get("sp", PackedFloat32Array())
	if i >= acts.size() or t0s[i] == INF:
		return []
	var a: Dictionary = acts[i]
	var t := t0s[i]
	var e := t + float(a["len"]) / sps[i]
	if String(a["kind"]) != "play" or bool(a.get("unwatched", false)):
		return []
	var at: Dictionary = spot.call(String(a["screen"]), -1.0)
	if at.is_empty():
		return []
	if bool(a.get("loop", false)):
		return [{"t0": t, "t1": INF, "spot": at, "sticky": true}]
	return [{"t0": t, "t1": e + float(setting("wake")) + float(setting("hold")), "spot": at}]


# --- in a script ([ScriptWalk]) -----------------------------------------------------------------------------------------------

## The blocks of a script this part answers ([ScriptWalk]).
const BLOCKS := {"play": "on_play"}
const FILM_SCREENS := ["terminal", "feed", "satellite", "tv"]
## ...and a film told `loop` (`play (tv, loop)`): round and round under what follows, the voice never waiting, until its screen is
## put to something else; watched as a `look:` holds, having no end to let the camera go at.
const LOOP := "loop"
## What a film is told, after its screen and a comma (`play (terminal, mono)`): shown in the screen's own phosphor, not its
## colors.
const MONO := "mono"
## A film coming up on its screen (`play (terminal): ...`): the glass waking (its dot opening to a line, then the picture), the
## voice's rest before the next mark; the voice waits for the rest of the film where its silence ends ([method hold]).
const PLAY_LEAD := 1.2


## A film still playing as its silence ends ([method ScriptWalk.hold]): the voice waits for the rest of it - each `play` in the
## silence whose film runs past what is written after it there (its own rest, the marks and hesitations after it) has the rest of
## its seconds written in as a rest of the voice's, once. Marks written after a `play` in the same silence so happen while it
## plays.
static func hold(c: ScriptWalk) -> void:
	for k in c.gap.size():
		var i := int((c.gap[k] as Array)[1])
		if i < 0:
			continue
		var a: Dictionary = c.actions[i]
		if String(a["kind"]) != "play" or a.has("held") or float(a["secs"]) <= 0.0 or bool(a.get(LOOP, false)):
			continue
		a["held"] = true
		var after := float(a["rest"]) + ScriptWalk.REST_PAD
		for j in range(k + 1, c.gap.size()):
			after += float((c.gap[j] as Array)[0]) + (ScriptWalk.REST_PAD if int((c.gap[j] as Array)[1]) >= 0 else 0.0)
		var left := float(a["secs"]) - after
		if left > 0.05:
			c.gap.append([left, -1])
			c.pending.append("<!-- action-hold: %s -->" % String.num(left, 2))


## The `play` block ([ScriptWalk]).
static func on_play(c: ScriptWalk, blk: Dictionary, _bi: int) -> void:
	var where := String(blk["where"])
	var what := String(blk["what"])
	if not where in FILM_SCREENS:
		c.warnings.append("play (%s): a film plays on a screen of the desk (%s)"
			% [where, ", ".join(PackedStringArray(FILM_SCREENS))])
		return
	if what.is_empty():
		c.warnings.append("play (%s): a note's title or a video file to play" % where)
		return
	var film: Dictionary = c.films.get(what, {})
	var secs := float(film.get("secs", 0.0))
	if not bool(film.get("ready", false)):
		var why := String(film.get("why", ""))
		c.warnings.append("play (%s): %s - %s%s"
			% [where, what, why if not why.is_empty() else "nothing found by that name",
			"" if secs > 0.0 else ", so the voice does not wait for it"])
	var playing := {"kind": "play", "screen": where, "what": what, "secs": secs}
	for w in blk["told"]:
		if String(w) == MONO:
			playing[MONO] = true
		elif String(w) == ScriptWalk.UNWATCHED:
			playing[ScriptWalk.UNWATCHED] = true
		elif String(w) == LOOP:
			playing[LOOP] = true
		else:
			c.warnings.append("play (%s, %s): a film is told %s, %s or %s, or nothing"
				% [where, w, MONO, ScriptWalk.UNWATCHED, LOOP])
	c.act(c.spoken.size(), playing, PLAY_LEAD, PLAY_LEAD if bool(playing.get(LOOP, false))
		else maxf(secs, PLAY_LEAD))


## How lit the screen keyed [param key] is by the film playing on it now (0 with none).
func film_power(key: String) -> float:
	return float((now().get(key, {}) as Dictionary).get("power", 0.0))


## The film playing on the screen keyed [param key] at [param t], shown on its glass [param m]: false where none plays there.
func show_on(key: String, m: ShaderMaterial, t: float) -> bool:
	var film: Dictionary = now().get(key, {})
	if film.is_empty() or m == null:
		return false
	show_film(m, film, t)
	return true


## The script read ([method Format.part_took]): which acts play films.
func took(parsed: Dictionary, seed: int, fresh: bool) -> void:
	index()

## What act [param a] turns the eye to (a spot's key), "" for one not its own: the screen a film plays on, unless unwatched.
func look_key(a: Dictionary) -> String:
	if String(a["kind"]) == "play":
		return "" if bool(a.get(ScriptWalk.UNWATCHED, false)) else String(a["screen"])
	return ""


## A film on a screen: group 1 its screen and what it is told ([method ScriptWalk.pinned]), 2 what plays - a note's title, or a
## video file.
const PLAY := "^\\s*<!--\\s*play\\s*\\(\\s*([a-z]+(?:\\s*,\\s*[a-z]+)*)\\s*\\)\\s*:\\s*((?:(?!-->)[\\s\\S])*?)\\s*-->\\s*$"


## What line [param s] is, where it is one of this part's ([method ScriptWalk.classify]): a film to play on a screen.
static func classify(s: String) -> Dictionary:
	var pl := ScriptWalk.rx(PLAY).search(s)
	if pl == null:
		return {}
	var on := ScriptWalk.pinned(pl.get_string(1))
	return {"kind": "play", "where": on["where"], "told": on["told"], "what": pl.get_string(2).strip_edges()}


## How long each thing played runs, as [param films] has them (`what` -> [method ScreenPlays.record_of]): what the voice waits
## for, 0 for one whose length is not known.
static func lengths_of(films: Dictionary) -> Dictionary:
	var out := {}
	for k in films:
		out[k] = float((films[k] as Dictionary).get("secs", 0.0))
	return out


var _dt := 0.0                        # this frame's step, for a note played inside the world


func advance(_features, delta: float, _bookend: float) -> void:
	_dt = delta


## The films at [param t]: each note played inside the world stepped on to it, and heard as the show plays or is paused. Named
## before any part that shows a film (its glass asks `show_on`).
func pose(t: float) -> void:
	var paused := format.feed.paused() if format.feed != null else false
	tick(t, _dt, FILM_SCREENS, paused)
	hear(paused)
