extends Node2D
class_name FilmOver

## FilmOver - the note's videos over the whole frame ([VideoCard], [member Director.videos]): each from its moment of the show,
## over whatever format draws it, under the words and the Look. Where two are up at once the later in the list is seen; one whole
## over the frame is all that is seen and heard, and those under it wait.
##
## A video is `{video, sound, secs, size, fps, start, into, play, loop, fit, level, clock}`: what [FilmFiles] found of it, the
## moment of the show it comes in, how far into itself, how many seconds of it play (0 to its end), whether it plays them over and
## over to the show's end, how it meets the frame ([constant FITS]) and how loud (dB over its own). `clock`: the show is timed by
## its own sound, so it runs with the show from the end of the opening hold, its first frame held before and its last after.
##
## A pure function of the show's time ([method up_at]): a scrub lands on the frame there, and a render waits for each
## ([ScreenFilm]).
##
## Test: tests/show/film_over_unit.gd, tests/show/film_over_check.gd.

## How a video that is not the frame's shape meets it.
const FITS := {
	"whole": {"label": "All of it", "blurb": "The whole picture, black beside or above it where the frame is another shape."},
	"fill": {"label": "Fills the frame", "blurb": "The frame filled edge to edge, what is past it cut off evenly."},
}
## The most it is decoded at (px), the longer side either way round.
const LARGEST := 1920
## Seconds it comes in and goes over, where it does not open the show; never more than a quarter of it.
const FADE := 0.4
## How long before it comes in it is begun, so its first frame is there (s).
const AHEAD := 1.0
const SHADER := preload("res://shaders/film_over.gdshader")

var _rows: Array = []
var _films: Array[ScreenFilm] = []
var _sheets: Array[LaidFilm] = []


## One video's picture over the frame.
class LaidFilm extends Node2D:
	var mat := ShaderMaterial.new()
	var _size := Vector2.ZERO

	func _init() -> void:
		mat.shader = SHADER
		material = mat
		visible = false

	func lay(tex: Texture2D, px: Vector2i, fit: String, alpha: float, light: float) -> void:
		var frame := get_viewport_rect().size
		visible = tex != null and alpha > 0.0
		if not visible:
			return
		if frame != _size:
			_size = frame
			queue_redraw()
		mat.set_shader_parameter("film", tex)
		mat.set_shader_parameter("px", Vector2(px))
		mat.set_shader_parameter("laid", FilmOver.laid(Vector2(px), frame, fit))
		mat.set_shader_parameter("lit", light)
		modulate.a = alpha

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, _size), Color.WHITE)


## The videos there are now ([param rows]): a player kept for each that is the same video, the rest let go.
func take(rows: Array) -> void:
	var was: Dictionary = {}
	for i in _films.size():
		var path := _films[i].video
		if not was.has(path):
			was[path] = [] as Array[ScreenFilm]
		(was[path] as Array[ScreenFilm]).append(_films[i])
	_rows = rows.duplicate(true)
	_films = []
	for row: Dictionary in _rows:
		var same: Array = was.get(String(row.get("video", "")), [])
		if not same.is_empty():
			_films.append(same.pop_front())
			continue
		_films.append(ScreenFilm.new(row, Vector2i(LARGEST, LARGEST), true))
	for left: Array in was.values():
		for film: ScreenFilm in left:
			film.stop()
	while _sheets.size() < _films.size():
		var sheet := LaidFilm.new()
		_sheets.append(sheet)
		add_child(sheet)
	for i in _sheets.size():
		_sheets[i].visible = _sheets[i].visible and i < _films.size()


## What is up at [param t] seconds of a show whose opening hold is [param lead]: `[{i, at, alpha}]`, the one seen last - which
## video, how far into it, how much it covers.
static func up_at(rows: Array, t: float, lead: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in range(rows.size() - 1, -1, -1):
		var up := _moment(rows[i], t, lead)
		if up.is_empty():
			continue
		up["i"] = i
		out.push_front(up)
		if float(up["alpha"]) >= 1.0:
			break
	return out


static func _moment(row: Dictionary, t: float, lead: float) -> Dictionary:
	var secs := float(row.get("secs", 0.0))
	if bool(row.get("clock", false)):
		return {"at": clampf(t - lead, 0.0, secs), "alpha": 1.0}
	var into := clampf(float(row.get("into", 0.0)), 0.0, secs)
	var span := secs - into
	var play := float(row.get("play", 0.0))
	if play > 0.0:
		span = minf(span, play)
	var start := float(row.get("start", 0.0))
	var on := t - start
	var loops := bool(row.get("loop", false))
	if span <= 0.0 or on < 0.0 or (on >= span and not loops):
		return {}
	var fade := minf(FADE, span * 0.25)
	var alpha := 1.0 if start <= 0.0 else clampf(on / fade, 0.0, 1.0)
	if not loops:
		alpha = minf(alpha, clampf((span - on) / fade, 0.0, 1.0))
	return {"at": into + fposmod(on, span), "alpha": smoothstep(0.0, 1.0, alpha)}


## Where a picture of [param px] lies over a frame of [param frame], met as [param fit] says: its corner and its size, as shares
## of the frame.
static func laid(px: Vector2, frame: Vector2, fit: String) -> Vector4:
	if px.x <= 0.0 or px.y <= 0.0 or frame.x <= 0.0 or frame.y <= 0.0:
		return Vector4(0.0, 0.0, 1.0, 1.0)
	var by := frame / px
	var k := maxf(by.x, by.y) if fit == "fill" else minf(by.x, by.y)
	var size := px * k / frame
	var at := (Vector2.ONE - size) * 0.5
	return Vector4(at.x, at.y, size.x, size.y)


## The videos up at [param t] seconds of the show shown and heard, as lit as the show's picture ([param light]); held while
## [param paused]. [param wait]: a render, each frame waited for.
func show_at(t: float, lead: float, light: float, paused: bool, wait: bool) -> void:
	var up := {}
	for m: Dictionary in up_at(_rows, t, lead):
		up[int(m["i"])] = m
	for i in _films.size():
		var row: Dictionary = _rows[i]
		var film := _films[i]
		var now: Dictionary = up.get(i, {})
		var times := bool(row.get("clock", false))
		if now.is_empty():
			_sheets[i].visible = false
			if not times:
				film.hear(0.0, self, false, paused, wait)
			var till := float(row.get("start", 0.0)) - t
			if not wait and till > 0.0 and till < AHEAD:
				film.image_at(float(row.get("into", 0.0)))
			continue
		var at := float(now["at"])
		var alpha := float(now["alpha"])
		_sheets[i].lay(film.frame_at(at, wait), film.size, String(row.get("fit", "whole")), alpha, light)
		# (one that times the show is heard as the show's own sound)
		if not times:
			film.level = float(row.get("level", 0.0)) + maxf(linear_to_db(maxf(alpha, 0.0001)), -80.0)
			film.hear(at, self, true, paused, wait)


## Every video let go of.
func stop() -> void:
	for film in _films:
		film.stop()
	_films = []
	_rows = []
	for sheet in _sheets:
		sheet.visible = false


func _exit_tree() -> void:
	stop()
