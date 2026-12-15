extends Layer.Base

## lettering - signs of an invented script, written live one stroke at a time ([constant Layer.REGISTRY] names it by path).
##
## [GlyphSet] draws an alphabet in one hand from the scene's dice, and this is the pen: the ink of a sign arrives stroke by
## stroke, signs group into words, words fill lines down a sheet that scrolls (or one coil wound outward from the middle), and the
## camera follows the pen. The sheet opens part written.
##
## THE MUSIC DECIDES THE TEXT. The next sign is the one the twelve chroma bins point at ([method GlyphSet.pick]), so a chord that
## comes back writes the same sign and a held one walks the alphabet on. A sign takes a share of a beat for its own length of ink.
## A change in the music ends a word, the flux presses the nib, the key wets the ink, and in silence the pen stops mid-stroke.
## Nothing is drawn from the dice as it plays, but the text is the music's: live and offline hear a little differently.
##
## A frame is one draw call ([GlyphSet.Inked]): each sign's shape is baked once and moved. It paints no ground; what it is written
## on is a layer behind it.
##
## A declaration sets `tonal` as the show plays (`live`): the music's key, its hue and how tonal.
##
## Test: tests/layers/lettering_unit.gd

## What it can be told, as rows ([method Layer.fields_of]); every layer also takes [constant Layer.Base.COMMON].
const FIELDS := {
	"ends_word": {"label": "Ends a word", "type": "data", "moves": true, "default": {"signal": "movement"},
		"blurb": "What ends the word being written, each time it rises past its mark."},
	"presses_by": {"label": "Pressed by", "type": "data", "moves": true,
		"default": {"signal": "flux", "times": 20.0, "min": 0.0, "max": 1.0},
		"blurb": "How hard the pen presses."},
	"signs": {"label": "Signs", "type": "whole", "min": 2, "max": 60, "default": null,
		"blurb": "How many signs the alphabet has. Unset, 18 to 40."},
	"advance": {"label": "Sign width", "type": "fraction", "default": null,
		"blurb": "How far apart signs are, in units of the frame's shorter side before the camera's zoom. Unset, 0.035 to 0.09; a hand too small to fill the sheet with is written larger."},
	"weight": {"label": "Weight", "type": "number", "min": 0.2, "max": 24.0, "default": null,
		"blurb": "How thick the strokes are, in pixels of a frame 1080 high before the camera's zoom. Unset, 1.2 to 4."},
	"coil": {"label": "Coil", "type": "toggle", "default": false,
		"blurb": "Whether the signs are wound outward from the middle in one coil, seen whole, instead of set in lines down a sheet."},
	"margin": {"label": "Margin", "type": "fraction", "default": 0.08,
		"blurb": "How wide the empty edge round the lines is, as a share of the frame."},
	"measure": {"label": "Measure", "type": "fraction", "default": 1.0,
		"blurb": "How long a line is, as a share of the width inside the margin."},
	"centered": {"label": "Centered", "type": "toggle", "default": false,
		"blurb": "Whether each line is centered as it grows, instead of starting at the left."},
	"line_spacing": {"label": "Line spacing", "type": "number", "min": 1.0, "max": 6.0, "default": 1.6,
		"blurb": "How far apart the lines, or the coil's turns, are, in heights of a sign."},
	"opening": {"label": "Already written", "type": "fraction", "default": 0.4,
		"blurb": "How much of the sheet is already written as the scene opens."},
	"pace": {"label": "Pace", "type": "number", "min": 0.05, "max": 8.0, "default": 0.5,
		"blurb": "How many beats a sign takes; one with more ink takes longer."},
	"rest": {"label": "Rest", "type": "number", "min": 0.0, "max": 8.0, "default": 0.12,
		"blurb": "How long the pen rests after a sign, for how long a sign takes."},
	"word_rest": {"label": "Word rest", "type": "number", "min": 0.0, "max": 8.0, "default": 0.55,
		"blurb": "How long it rests between words, for how long a sign takes."},
	"line_rest": {"label": "Line rest", "type": "number", "min": 0.0, "max": 8.0, "default": 1.1,
		"blurb": "How long it rests at the turn of a line, for how long a sign takes."},
	"word_at": {"label": "Word at", "type": "fraction", "default": 0.35,
		"blurb": "How great a change in the music ends a word: lower makes short ones."},
	"eased": {"label": "Eased", "type": "fraction", "default": 0.6,
		"blurb": "How much the pen slows into and out of a sign."},
	"zoom": {"label": "Zoom", "type": "number", "min": 0.2, "max": 8.0, "default": 2.6,
		"blurb": "How far into the writing the camera stands: 1 shows the whole sheet, and past about 2 the lines run off both sides and it follows the pen."},
	"breath": {"label": "Breath", "type": "number", "min": 0.0, "max": 0.1, "step": 0.001, "default": 0.006,
		"blurb": "How quickly the camera rises and sinks a little of itself, in twelfths of a round a second."},
	"ink": {"label": "Ink", "type": "list", "default": [0.6, 0.5, 0.9],
		"blurb": "The dry ink's color, [hue, saturation, brightness] from 0 to 1."},
	"mood": {"label": "Mood", "type": "data", "default": null,
		"blurb": "The scene's mood (a Scheme), which gives the ink its hue where `ink_apart` asks for one."},
	"ink_apart": {"label": "Ink apart", "type": "fraction", "default": 0.0,
		"blurb": "With a mood, the dry ink takes the mood's second hue, held at least this far round the wheel from the hue told; 0 leaves the hue as told."},
	"ink_alpha": {"label": "Ink solidity", "type": "fraction", "default": 0.95,
		"blurb": "How solid the ink is."},
	"wet_hue": {"label": "Wet hue", "type": "fraction", "default": 0.1,
		"blurb": "The hue fresh ink leans to before it dries."},
	"wet_val": {"label": "Wet brightness", "type": "signed", "default": 0.3,
		"blurb": "How much brighter fresh ink is than dry; below 0, darker, as on paper."},
	"dry": {"label": "Drying", "type": "seconds", "default": 2.0,
		"blurb": "How long the ink takes to dry."},
	"ruled": {"label": "Ruling", "type": "list", "default": [],
		"blurb": "The color of faint rules under the lines, [hue, saturation, brightness, solidity]; empty for none."},
	"margin_rule": {"label": "Margin rule", "type": "toggle", "default": false,
		"blurb": "Whether a ruled sheet has one down the left of its lines too."},
}

## The most signs on the sheet at once; a hand that would need more is written larger.
const MOST := 300
## A mark that closes a word is this much as wide as a sign.
const MARK_WIDE := 0.62
## How hard the camera is drawn to the pen and how fast its own speed may change: it settles a carriage return in about a second
## and never overshoots.
const CAM_PULL := 8.0
const CAM_ACCEL := 16.0
## Turns of a coil kept, past what a scene reaches: the writing never stops.
const MOST_TURNS := 16.0


## A line of writing: how far it is shifted to be centered, followed while it is written and held once it is done.
class Line:
	extends RefCounted
	var shift := 0.0


## A sign on the sheet: which; whether a hairline joins it to the one before; when it was finished; where it starts, in units of
## the frame's shorter side, or how far along the coil.
class Sign:
	extends RefCounted
	var glyph := 0
	var joined := false
	var born := 0.0
	var line: Line
	var at := Vector2.ZERO
	var along := 0.0


## The music's key now, its hue and how tonal, where a declaration sets it.
var tonal := Vector2.ZERO

var _script: GlyphSet
var _mean_ink := 0.0
var _sim := SimClock.new(60.0)
var _f := AudioFeatures.new()
var _chroma := PackedFloat32Array()
var _batch := GlyphSet.Inked.new()

var _coiled := false                        # what it is told, read for a frame
var _margin := 0.08
var _measure := 1.0
var _centered := false
var _spacing := 1.6
var _opening := 0.4
var _pace := 0.5
var _rest := 0.12
var _word_rest := 0.55
var _line_rest := 1.1
var _word_at := 0.35
var _eased := 0.6
var _zoom := 2.6
var _breath := 0.006
var _ink := Vector3(0.6, 0.5, 0.9)
var _ink_alpha := 0.95
var _wet_hue := 0.1
var _wet_val := 0.3
var _dry := 2.0
var _ruled := false
var _rule := Color.TRANSPARENT
var _margin_rule := false

var _placed: Array[Sign] = []               # the sheet: what is written, and the sign under the pen
var _cur: Sign
var _reveal := 0.0
var _hold := 0.0                            # the pen's rest before the next sign, in seconds
var _written := 0
var _words := 0
var _word_ends := false
var _mark := false                          # whether the sign under the pen is a mark
var _press := 0.0                           # how hard the nib is pressed, eased
var _key := -1                              # the chord heard ([method GlyphSet.key]) and the signs written under it
var _run := 0

var _open := false
var _adv := 0.05
var _em := 0.08
var _step_down := 0.12
var _frame := Vector2(0.888, 0.5)           # half the frame
var _left := 0.0                            # the sheet's edges
var _right := 0.0
var _top := 0.0
var _bottom := 0.0
var _pen := Vector2.ZERO                    # the pen on it, and the line it is on
var _line := Line.new()
var _scroll := 0.0
var _scroll_to := 0.0

var _turn := 0.02                           # the coil's radius is this times its angle
var _along := 0.0                           # the pen along it
var _along_from := 0.0
var _along_to := 1.0
var _shrink := 1.0                          # how small it is drawn to stay in the frame
var _shrink_to := 1.0

var _cam := Vector2.ZERO
var _cam_speed := Vector2.ZERO
var _cam_clock := 0.0

var _pose := Transform2D.IDENTITY           # where the sign asked of last is drawn, and how solid
var _fade := 1.0


## What it hears ([method Layer.Base.listen]).
var _ends_word: Layer.Heard
var _presses_by: Layer.Heard


func _init(seed_rng: RandomNumberGenerator, c: Dictionary = {}) -> void:
	super(seed_rng, c)
	rng.seed = rng.seed      # its own stream from the start
	var hand := {}
	for said: Array in [["count", cfg.get("signs", null)], ["advance", cfg.get("advance", null)],
		["weight", cfg.get("weight", null)]]:
		if said[1] != null:
			hand[said[0]] = said[1]
	_script = GlyphSet.new(seed_rng, hand)
	_mean_ink = _script.mean_ink()
	_settle()


## More settings, after its making.
func tell(more: Dictionary) -> void:
	cfg.merge(more, true)
	_settle()


func _settle() -> void:
	_ends_word = listen("ends_word")
	_presses_by = listen("presses_by")
	_coiled = flag("coil", false)
	_margin = num("margin", 0.08)
	_measure = num("measure", 1.0)
	_centered = flag("centered", false)
	_spacing = num("line_spacing", 1.6)
	_opening = num("opening", 0.4)
	_pace = num("pace", 0.5)
	_rest = num("rest", 0.12)
	_word_rest = num("word_rest", 0.55)
	_line_rest = num("line_rest", 1.1)
	_word_at = num("word_at", 0.35)
	_eased = num("eased", 0.6)
	_zoom = maxf(0.01, num("zoom", 2.6))
	_breath = num("breath", 0.006)
	var ink: Array = cfg.get("ink", [0.6, 0.5, 0.9])
	_ink = Vector3(float(ink[0]), float(ink[1]), float(ink[2]))
	var apart := num("ink_apart", 0.0)
	var mood := cfg.get("mood", null) as Scheme
	if mood != null and apart > 0.0:
		_ink.x = mood.opposed(_ink.x, apart)
	_ink_alpha = num("ink_alpha", 0.95)
	_wet_hue = num("wet_hue", 0.1)
	_wet_val = num("wet_val", 0.3)
	_dry = maxf(0.01, num("dry", 2.0))
	var rule: Array = cfg.get("ruled", [])
	_ruled = rule.size() >= 4
	if _ruled:
		_rule = Color.from_hsv(fposmod(float(rule[0]), 1.0), float(rule[1]), float(rule[2]), float(rule[3]))
	_margin_rule = flag("margin_rule", false)


func update(f: AudioFeatures, dt: float, h: Vector2) -> void:
	super(f, dt, h)
	_f = f
	if scene == null or scene.size.x < 4.0 or _script.count() == 0:
		return
	_lay_out()
	if not _open:
		_open = true
		_write_opening()
		_line.shift = _centering()      # it arrives centered and framed
		_cam = _held_in(_pen_at())
	_follow(dt)
	_chroma = signature()
	# An event, not integration, so it is read here and not in the step.
	hear(f, dt)
	if _ends_word.rises(_word_at):
		_word_ends = true
	for _i in _sim.ticks(dt):
		_step(_sim.dt)


# ---------------------------------------------------------------------------
# The pen
# ---------------------------------------------------------------------------

## Everything that integrates time runs on the fixed clock: the Director substeps, warms and fast-forwards.
func _step(dt: float) -> void:
	# The flux runs 0.01 to 0.05; the follower falls slower than it rises, so the hand does not strobe.
	_press = Nonlinear.flare(_press, _presses_by.now(), dt, 6.0, 1.8)
	if scene.feed != null and _f.energy < scene.feed.silence_floor:
		return
	# The step is spent across rests and signs in turn and what is over carried on: one step may span several.
	var left := dt
	var guard := 0
	while left > 0.0 and guard < 64:
		guard += 1
		if _hold > 0.0:
			var used := minf(_hold, left)
			_hold -= used
			left -= used
			continue
		var span := maxf(0.05, _beat_share() * _length_of(_cur.glyph))
		var need := (1.0 - _reveal) * span
		if left < need:
			_reveal += left / span
			break
		left -= need
		_reveal = 1.0
		_commit()
	_scroll = lerpf(_scroll, _scroll_to, 1.0 - exp(-9.0 * dt))
	_shrink = lerpf(_shrink, _shrink_to, 1.0 - exp(-3.0 * dt))
	if _centered:
		_line.shift = lerpf(_line.shift, _centering(), 1.0 - exp(-14.0 * dt))


## How long a sign of the usual length takes, in seconds.
func _beat_share() -> float:
	return _pace * clampf(_f.beat_period, 0.25, 1.6)


## Sign [param gi]'s ink for the alphabet's mean: a pen moves at about one speed. Bounded, so the shortest is seen drawn.
func _length_of(gi: int) -> float:
	return clampf(_script.glyphs[gi].total / _mean_ink, 0.55, 1.75) if _mean_ink > 0.0 else 1.0


func _wide() -> float:
	return _adv * (MARK_WIDE if _mark else 1.0)


func _write_opening() -> void:
	_pen = Vector2(_left, _top + _em)
	_along = _along_from
	_start(rng.randi() % _script.count(), false)
	for _i in int(_opening * float(_holds())):
		_cur.born = -60.0               # dry
		_placed.append(_cur)
		if rng.randf() < 0.16:
			_word_ends = true
		# At once, so the centering is brought along by hand: a line that ends keeps it.
		_reveal = 1.0
		_line.shift = _centering()
		_advance(rng.randi() % _script.count())
		_line.shift = _centering()
	_reveal = 0.0
	_hold = 0.0


func _commit() -> void:
	_cur.born = _sim.elapsed()
	_placed.append(_cur)
	_advance(-1)
	while _placed.size() > MOST * 2:
		_placed.remove_at(0)


## Past the sign just finished, the next put under the pen: [param gi], or the music's for -1.
func _advance(gi: int) -> void:
	var gap := 0.0
	var was_mark := _mark
	var line := _line
	_written += 1
	var marks := false
	if _word_ends and not was_mark and _script.reserve > 0:
		marks = true                    # a mark closes the word, and the gap follows it
	elif _word_ends:
		gap = _adv * _script.word_gap
		_words += 1
		_word_ends = false
	var joined := _script.joined and gap <= 0.0 and not was_mark and not marks
	if _coiled:
		_along += _wide() + gap
		_refit()
	else:
		_pen.x += _wide() + gap
		if _pen.x + _adv > _right:
			_new_line()
			joined = false
	_mark = marks
	_start(_script.mark(_words) if marks else gi if gi >= 0 else _heard_sign(), joined)
	var rest := _rest
	if gap > 0.0 or was_mark:
		rest = _word_rest
	if _line != line:
		rest = _line_rest
	_hold = rest * _beat_share()


## The sign the music asks for: a new chord's own, and then on through the alphabet while it is held. With nothing tonal heard,
## the alphabet stepped through by what is written: no dice, for an export must write what its preview did.
func _heard_sign() -> int:
	var k := _script.key(_chroma)
	if k < 0 or tonal.y <= 0.0005:
		return (_written * 7 + _words * 5) % _script.count()
	if k == _key:
		_run += 1
	else:
		_key = k
		_run = 0
	return _script.pick(_chroma, _run)


func _start(gi: int, joined: bool) -> void:
	_cur = Sign.new()
	_cur.glyph = clampi(gi, 0, _script.count() - 1)
	_cur.joined = joined
	_cur.line = _line
	_cur.at = _pen
	_cur.along = _along
	_reveal = 0.0
	_hold = 0.0


func _new_line() -> void:
	_line = Line.new()
	_pen = Vector2(_left, _pen.y + _step_down)
	_line.shift = _centering()          # there is no ink on it yet, so nothing is seen to move
	if _pen.y <= _bottom:
		return
	_scroll_to += _step_down
	var cut := _top - 1.8 * _step_down + _scroll_to
	var kept: Array[Sign] = []
	for s in _placed:
		if s.at.y > cut:
			kept.append(s)
	_placed = kept


## The shift that centers the line as far as it is inked, which moves with the reveal and so never steps.
func _centering() -> float:
	return -(_pen.x + _wide() * clampf(_reveal, 0.0, 1.0) + _left) * 0.5 if _centered else 0.0


# ---------------------------------------------------------------------------
# The sheet
# ---------------------------------------------------------------------------

func _lay_out() -> void:
	_frame = scene.size / (2.0 * maxf(1.0, scene.unit()))
	if not _open:
		_size_hand(1.0)
		_bounds()
		if _holds() > MOST:
			# Larger, and not a sheet cut short: what it holds falls with the square of the hand.
			_size_hand(sqrt(float(_holds()) / float(MOST)))
	_bounds()


func _size_hand(by: float) -> void:
	_adv = _script.advance * by
	_em = _script.em * by
	_step_down = _em * _spacing


func _bounds() -> void:
	var in_x := _frame.x * (1.0 - 2.0 * _margin)
	_bottom = _frame.y * (1.0 - 2.0 * _margin)
	_top = -_bottom
	_right = in_x * _measure
	_left = -_right
	# A coil has a turn to a line; its length to an angle t is about turn * t * t / 2.
	_turn = maxf(0.000001, _step_down / TAU)
	_along_from = _step_down * _step_down / (2.0 * _turn)
	var out := _frame.length() * 1.08
	_along_to = out * out / (2.0 * _turn)


## How many signs fill the sheet.
func _holds() -> int:
	if _coiled:
		return int(maxf(1.0, (_along_to - _along_from) / maxf(0.001, _adv)))
	var across := int(maxf(1.0, (_right - _left) / maxf(0.001, _adv)))
	return across * int(maxf(1.0, (_bottom - _top) / maxf(0.001, _step_down)) + 1.0)


## The coil's angle at the pen.
func _wound() -> float:
	return sqrt(2.0 * maxf(_along, _along_from) / _turn)


## How small the coil must be drawn to stay in the frame, and the turns past MOST_TURNS let go of, which moves none that stays.
func _refit() -> void:
	var h := _frame / _zoom
	_shrink_to = clampf(minf(h.x, h.y) * 0.98 / maxf(0.000001, _turn * _wound()), 0.05, 1.0)
	var keep := _wound() - MOST_TURNS * TAU
	if keep <= TAU:
		return
	var from := _turn * keep * keep * 0.5
	var kept: Array[Sign] = []
	for s in _placed:
		if s.along >= from:
			kept.append(s)
	_placed = kept


# ---------------------------------------------------------------------------
# The camera
# ---------------------------------------------------------------------------

## Follow the pen loosely. What is eased is the camera's speed, not its place: a pen far off is a faster pace, never a lurch.
func _follow(dt: float) -> void:
	_cam_clock += dt
	var breath := sin(_cam_clock * _breath * TAU * 12.0) * _step_down * 0.18
	# Held in before it is chased: chasing a place it may not go to winds its speed up against the edge.
	var to := _held_in(_pen_at() + Vector2(0.0, breath)) - _cam
	var far := to.length()
	# The slower of a settle and the fastest it can go and still stop there.
	var want := to.normalized() * minf(far * CAM_PULL, sqrt(2.0 * CAM_ACCEL * far)) if far > 0.000001 else Vector2.ZERO
	_cam_speed += (want - _cam_speed).limit_length(CAM_ACCEL * dt)
	var was := _cam
	_cam = _held_in(_cam + _cam_speed * dt)
	if dt > 0.0:
		_cam_speed = (_cam - was) / dt      # the speed it did have: the edge may have refused some


## Where the pen is drawn. A coil's goes round faster than a camera can follow, so the coil is framed whole.
func _pen_at() -> Vector2:
	if _coiled:
		return Vector2.ZERO
	return Vector2(_pen.x + _wide() * clampf(_reveal, 0.0, 1.0) + _line.shift, _pen.y - _scroll - _step_down * 0.25)


## [param c] held where the frame shows only what is written on; a sheet smaller than the frame is centered.
func _held_in(c: Vector2) -> Vector2:
	var h := _frame / _zoom
	if _coiled:
		return c.limit_length(maxf(0.0, _turn * _wound() * _shrink - minf(h.x, h.y)))
	var most := (Vector2(_right, _bottom) - h).max(Vector2.ZERO)
	return c.clamp(-most, most)


# ---------------------------------------------------------------------------
# Drawing
# ---------------------------------------------------------------------------

func draw(ci: CanvasItem, u: float) -> void:
	if scene == null or not _open:
		return
	var base := scene.view.matrix(scene.size)
	ci.draw_set_transform_matrix(base * Transform2D(0.0, Vector2(_zoom, _zoom), 0.0, -_cam * u * _zoom))
	if _ruled and not _coiled and _step_down >= 0.005:
		_draw_rules(ci, u)
	_write(ci, u)
	ci.draw_set_transform_matrix(base)


func _draw_rules(ci: CanvasItem, u: float) -> void:
	var first := _top + _em
	var k := ceilf((_top + _scroll - first) / _step_down)
	for i in 40:
		var y := first + (k + float(i)) * _step_down - _scroll
		if y > _bottom + _step_down * 0.5:
			break
		if y >= _top:
			ci.draw_line(Vector2(_left * u, y * u), Vector2(_right * u, y * u), _rule, 1.0, true)
	if _margin_rule:
		var x := (_left - _adv * 0.6) * u
		ci.draw_line(Vector2(x, _top * u), Vector2(x, _bottom * u), _rule, 1.2, true)


func _write(ci: CanvasItem, u: float) -> void:
	_batch.clear()
	var now := _sim.elapsed()
	var hair := _script.weight * u / GlyphSet.REF_UNIT * 0.34
	# One squeeze of the ramp coordinate presses the whole hand.
	var pressed := _script.pressure > 0.005
	var squeeze := _script.uv_pressure(_press)
	var left_at := Vector2.ZERO
	var after := false                  # whether the sign before is drawn, for a hairline to leave from
	for s in _placed:
		if not _placing(s, u):
			after = false
			continue
		var g := _script.glyphs[s.glyph]
		var col := _ink_color(now - s.born)
		if after and s.joined:
			_batch.join(left_at, _pose * g.entry, hair, col)
		_batch.add(_pose * g.verts, squeeze * g.uvs if pressed else g.uvs, col)
		left_at = _pose * g.exit
		after = true
	if _cur != null and _placing(_cur, u):
		var ink := _script.trace(_cur.glyph, lerpf(_reveal, smoothstep(0.0, 1.0, _reveal), _eased))
		if not ink.verts.is_empty():
			var col := _ink_color(0.0)
			if after and _cur.joined:
				_batch.join(left_at, _pose * _script.glyphs[_cur.glyph].entry, hair, col)
			_batch.add(_pose * ink.verts, squeeze * ink.uvs if pressed else ink.uvs, col)
	_batch.flush(ci)


## Where sign [param s] is drawn and how solid, into [member _pose] and [member _fade]; false for one off the sheet.
func _placing(s: Sign, u: float) -> bool:
	if _coiled:
		if s.along < _along_from * 0.9:
			return false
		var angle := sqrt(2.0 * s.along / _turn)
		var r := _turn * angle * _shrink
		var line := _step_down * _shrink
		_fade = clampf((r - line) / maxf(0.001, line * 0.8), 0.0, 1.0)
		var tall := _em * u * _shrink
		_pose = Transform2D(angle + PI * 0.5, Vector2(tall, tall), 0.0, Vector2(cos(angle), sin(angle)) * r * u)
		return true
	var y := s.at.y - _scroll
	if y < _top - 2.0 * _step_down:
		return false
	_fade = clampf((y - _top + 1.6 * _step_down) / maxf(0.001, 1.6 * _step_down), 0.0, 1.0)
	_pose = Transform2D(0.0, Vector2(_em * u, _em * u), 0.0, Vector2(s.at.x + s.line.shift, y) * u)
	return true


## Ink [param age] seconds old: fresh, it leans to the wet hue and is brighter or darker than it dries.
func _ink_color(age: float) -> Color:
	var wet := exp(-maxf(0.0, age) / _dry)
	var d := _wet_hue - _ink.x
	var h := fposmod(_ink.x + (d - round(d)) * wet * 0.8, 1.0)
	var s := clampf(_ink.y * (0.55 + 0.75 * tonal.y) + 0.10 * wet, 0.0, 1.0)
	return Color.from_hsv(h, s, clampf(_ink.z * (1.0 + _wet_val * wet), 0.0, 1.0), clampf(_ink_alpha * _fade, 0.0, 1.0))
