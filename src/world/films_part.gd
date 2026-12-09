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
## Test: tests/legacy/bespoke/dispatch_check.gd (the Dispatch desk's screens), tests/show/nested_show_check.gd.

const FIELDS := {
	"roles": {"label": "Screens' roles", "type": "map", "of": {"type": "ref", "to": "roles"}, "default": {"terminal": "keyboard"},
		"blurb": "A screen -> what is heard of it waking stands as (else the screen's own role, [method Format.where])."},
	"wake": {"label": "Wakes over", "type": "number", "default": 0.6,
		"blurb": "How long a screen's glass takes to wake from a dot before its film's first frame moves (seconds)."},
	"hold": {"label": "Held after", "type": "number", "default": 0.8,
		"blurb": "How long a film's last frame is held after it ends, before its glass goes down as it came up (seconds)."},
	"cuts": {"label": "Cut by", "type": "list", "of": {"type": "key"}, "default": ["picture", "live", "off", "play"],
		"blurb": "The kinds of act that put something else on a screen, cutting its film short."},
	"programs": {"label": "Programs", "type": "map", "of": {"type": "list", "of": {"type": "key"}},
		"default": {"terminal": ["session", "type", "strike", "sleep"]},
		"blurb": "A screen that runs a program of its own -> the kinds of act that bring the program back, cutting a film on it short."},
}
## A note played inside the show, by path: it compiles a Director, which a world that plays no note never needs.
const NESTED := "res://src/show/nested_show.gd"

var _films := {}                 # what each `play` plays -> what it is ([method take])
var _players := {}               # ...a video file's [ScreenFilm], made when first shown
var _shows := {}                 # ...a note's [NestedShow], made when it comes up and let go when it goes
var _loads := {}                 # ...a note's song and bake being read on a worker ([Load])
var _kept := {}                  # ...what a frame reads of it ([Film])
var _plays := PackedInt32Array() # the `play` acts, in order ([method index])
var _cut_by := {}                # a `play` -> the next act that puts something else on its screen (-1 none)
var _now := {}                   # each screen -> the film on it this frame ([method tick])
var _ups := {}                   # ...the same, typed ([Up])
## Each `play` act, in the order of [member _plays], as a frame reads it: its screen, what it plays, whether it loops and is
## mono, and the act that cuts it short (-1 none); the acts they were read from.
var _play_screen := PackedStringArray()
var _play_what := PackedStringArray()
var _play_loop := PackedByteArray()
var _play_mono := PackedByteArray()
var _play_cut := PackedInt32Array()
var _plays_of: Variant = null


## A film as a frame reads it ([method film]): how long it runs, whether it is a note, ready, and (a note) not read yet.
class Film:
	var secs := 0.0
	var note := false
	var file := false
	var ready := false
	var unread := false

	static func of(f: Dictionary) -> Film:
		var out := Film.new()
		out.secs = float(f.get("secs", 0.0))
		out.note = String(f.get("kind", "")) == "note"
		out.file = String(f.get("kind", "")) == "file"
		out.ready = bool(f.get("ready", false))
		# a note's show waits for what plays it to be read ([method NestedShow.prepared]): its song, or none for a silent note
		out.unread = out.note and (not f.has("stream") or (f.get("stream") == null and not String(f.get("song", "")).is_empty()))
		return out


## The film up on a screen ([method film_at] as a frame reads it): the `play` act, what it plays, how far into it, its glass's
## power and whether it is waking, mono, playing; a note's, or the static of one not ready (`snow`).
class Up:
	var i := 0
	var what := ""
	var note := false
	var snow := false
	var at := 0.0
	var mono := false
	var power := 0.0
	var rising := false
	var playing := false

	## As [method FilmsPart.film_at] says it.
	func to_dict() -> Dictionary:
		if snow:
			return {"i": i, "what": what, "at": at, "mono": mono, "snow": true, "playing": playing, "power": power,
				"rising": rising}
		return {"i": i, "what": what, "note": note, "at": at, "mono": mono, "power": power, "rising": rising,
			"playing": playing}


## A note's song and bake read on a worker ([method _load]): its task (-1 read at once), and what was read once it is.
class Load:
	var task := -1
	var note := {}
	var playable := false


## The films handed in ([param films]: what each `play` plays -> its film): a player kept for each that is the same film, the rest
## let go.
func take(films: Dictionary) -> void:
	for what: Variant in _players.keys():
		var was: Dictionary = _films.get(what, {})
		var now: Dictionary = films.get(what, {})
		if String(was.get("video", "")) != String(now.get("video", "")) or float(was.get("secs", 0.0)) \
			!= float(now.get("secs", 0.0)):
			(_players[what] as ScreenFilm).stop()
			_players.erase(what)
	for what: Variant in _shows.keys():
		var was: Dictionary = _films.get(what, {})
		var now: Dictionary = films.get(what, {})
		if String(was.get("song", "")) != String(now.get("song", "")) or String(was.get("format", "")) \
			!= String(now.get("format", "")) \
				or String(was.get("reveal", "")) != String(now.get("reveal", "")) \
				or JSON.stringify(was.get("storyboard", {})) != JSON.stringify(now.get("storyboard", {})):
			_let_go(String(what))
	_films = films.duplicate(true)
	_kept = {}
	for what: Variant in _films:
		_kept[what] = Film.of(_films[what])
	for what: Variant in _films:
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
	_play_screen = PackedStringArray()
	_play_what = PackedStringArray()
	_play_loop = PackedByteArray()
	_play_mono = PackedByteArray()
	_play_cut = PackedInt32Array()
	_plays_of = acts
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
		var a: Dictionary = acts[i]
		_play_screen.append(key)
		_play_what.append(String(a["what"]))
		_play_loop.append(1 if bool(a.get("loop", false)) else 0)
		_play_mono.append(1 if bool(a.get("mono", false)) else 0)
		_play_cut.append(int(_cut_by[i]))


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
	var l := Load.new()
	var nested: GDScript = load(NESTED)
	if ShowFeed.render_waits():
		_read_note(l, nested, note)
	else:
		l.task = WorkerThreadPool.add_task(_read_note.bind(l, nested, note))
	_loads[what] = l


## Note [param note]'s song and bake read into [param l] by [param nested] ([method NestedShow.prepared]), and whether what was
## read plays: its song heard, or none for a silent note.
static func _read_note(l: Load, nested: GDScript, note: Dictionary) -> void:
	var got: Dictionary = nested.call("prepared", note)
	l.playable = not got.is_empty() and (got.get("stream") != null or String(got.get("song", "")).is_empty())
	l.note = got


## The notes whose song and bake are read by now, landed on their records.
func _land() -> void:
	for what: Variant in _loads.keys():
		var l: Load = _loads[what]
		if l.task >= 0:
			if not WorkerThreadPool.is_task_completed(l.task):
				continue
			WorkerThreadPool.wait_for_task_completion(l.task)
		_loads.erase(what)
		if _films.has(what) and l.playable:
			_films[what] = l.note
			_kept[what] = Film.of(l.note)


## A note's show let go.
func _let_go(what: String) -> void:
	if _shows.has(what):
		var show: Node = _shows[what]
		show.call("stop")
		show.queue_free()
		_shows.erase(what)


## Every note played inside the show let go and every film's sound stopped: the session ended under them, or the world left.
func hush() -> void:
	for f: Variant in _players.values():
		(f as ScreenFilm).stop()
	_players = {}
	for what: Variant in _shows.keys():
		_let_go(String(what))


func release() -> void:
	hush()


func _exit_tree() -> void:
	hush()
	for l: Variant in _loads.values():
		if (l as Load).task >= 0:
			WorkerThreadPool.wait_for_task_completion((l as Load).task)
	_loads = {}


## The film up on screen [param key] at [param t]: `{i, what, at (seconds into it), power (its glass: waking, then going down),
## rising (waking), mono, playing, note}`, {} for none - from a `play` on it to its last frame and a beat, unless something else
## is put on that screen first. What is not ready is the screen's static (`snow`) from its `play` on.
func film_at(key: String, t: float) -> Dictionary:
	var up := _up_at(key, t)
	return up.to_dict() if up != null else {}


var _times := PackedFloat64Array()      # the `wake` and `hold` settings, held until the settings change
var _no_film := Film.new()


func settings_changed() -> void:
	_times = PackedFloat64Array()


## [method film_at] typed: null for none.
func _up_at(key: String, t: float) -> Up:
	var plan := format.held_plan() if format != null else Format.ActPlan.new()
	var acts := plan.acts
	if _plays_changed(acts):
		index()
	var t0s := plan.t0
	if _times.is_empty():
		_times = PackedFloat64Array([float(setting("wake")), float(setting("hold"))])
	var wake := _times[0]
	var hold := _times[1]
	var out: Up = null
	for k in _plays.size():
		var i := _plays[k]
		if i >= acts.size():
			continue
		if t0s[i] == INF or t0s[i] > t or _play_screen[k] != key:
			continue
		var cut := _play_cut[k]
		var film: Film = _kept.get(_play_what[k], _no_film)
		var secs := film.secs
		var since := t - t0s[i]
		var at := since - wake
		var gone := secs + hold
		# a film told `loop` goes round and round until something else is put on its screen
		var looping := _play_loop[k] == 1 and secs > 0.0
		if looping:
			gone = INF
			if at >= 0.0:
				at = fposmod(at, secs)
		if cut >= 0 and t0s[cut] <= t:
			out = null
			continue
		out = Up.new()
		out.i = i
		out.what = _play_what[k]
		if not film.ready or film.unread:
			# not ready (a note's song not heard yet, a file not read, nothing by that name): the glass wakes on its static, as a
			# clip not imported does, until something else is put on it
			out.snow = true
			out.power = clampf(since / wake, 0.0, 1.0)
			out.rising = since < wake
			continue
		if at > gone + wake:
			out = null
			continue
		out.note = film.note
		out.at = clampf(at, 0.0, maxf(secs - 0.001, 0.0))
		out.mono = _play_mono[k] == 1
		out.power = clampf(since / wake, 0.0, 1.0) * clampf((gone + wake - at) / wake, 0.0, 1.0)
		out.rising = since < wake
		out.playing = at >= 0.0 and at < secs
	return out


## Whether the acts are another list than the `play` acts were found in ([method index]).
func _plays_changed(acts: Array) -> bool:
	return not is_same(acts, _plays_of)


## The films up at [param t] on each of [param screens] worked out ([method now]), what has been read landed, and each note up on
## a screen played inside the show at its moment ([NestedShow]: its scenes stepped by [param dt], its song heard while it plays,
## held while [param paused]); a note gone from every screen let go.
func tick(t: float, dt: float, screens: Array, paused: bool) -> void:
	_land()
	_now = {}
	_ups = {}
	if not _plays.is_empty():
		for key: Variant in screens:
			var f := _up_at(String(key), t)
			if f != null:
				_now[String(key)] = f.to_dict()
				_ups[String(key)] = f
	var up := {}
	for key: Variant in _ups:
		var f: Up = _ups[key]
		if not f.note or f.snow:
			continue
		var what := f.what
		up[what] = true
		if not _shows.has(what):
			var show: Node = (load(NESTED) as GDScript).new(_films[what])
			add_child(show)
			_shows[what] = show
		(_shows[what] as Node).call("play_at", f.at, dt, true, f.playing, paused)
	for what: Variant in _shows.keys():
		if not up.has(what):
			_let_go(String(what))


## Each screen -> the film up on it as of the last [method tick].
func now() -> Dictionary:
	return _now


## Each video file's sound in the room while its picture plays ([method ScreenFilm.hear]), held while [param paused].
func hear(paused: bool) -> void:
	var playing := {}
	for key: Variant in _ups:
		var f: Up = _ups[key]
		if f.playing and not f.note:
			playing[f.what] = f.at
	for what: Variant in _films:
		if not (_kept[what] as Film).file or (not _players.has(what) and not playing.has(what)):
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
	for w: Variant in blk["told"]:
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


## What line [param s] is, where it is one of this part's ([method ScriptGrammar.classify]): a film to play on a screen.
static func classify(s: String) -> Dictionary:
	var pl := ScriptWalk.rx(PLAY).search(s)
	if pl == null:
		return {}
	var on := ScriptWalk.pinned(pl.get_string(1))
	return {"kind": "play", "where": on["where"], "told": on["told"], "what": pl.get_string(2).strip_edges()}


var _dt := 0.0                        # this frame's step, for a note played inside the world


func advance(_features: Variant, delta: float, _bookend: float) -> void:
	_dt = delta


## The films at [param t]: each note played inside the world stepped on to it, and heard as the show plays or is paused. Named
## before any part that shows a film (its glass asks `show_on`).
func pose(t: float) -> void:
	var paused := format.feed.paused() if format.feed != null else false
	tick(t, _dt, FILM_SCREENS, paused)
	hear(paused)
