extends RefCounted

## iso_field - a square field of solids seen isometrically, as one frame has it: built into one batch on a worker ([FrameForge];
## [method run] is its builder), or at once into a batch handed to it ([method fill]). What moves is copied for the frame, the
## rest is built once by whoever fills this in; nothing here keeps a state.
##
## A solid is a cube on flat ground, or a `block`: one that stands on ground of its own, sunk into it a little, casts a soft
## shadow, and past a height has floor lines and windows. Its level comes ready in `levels`, or, where `open` holds how far each
## cell has grown, is worked out here from the band at its place.
##
## Cells are kept row by row; `levels` and `places` column by column, as the field's elements are counted.
##
## Test: tests/layers/elements_unit.gd

const STANDS := 0.12            # the level past which a block stands above its ground
const CASTS := 0.25             # ...casts a shadow
const HOUSES := 0.3             # ...and has floors and windows
const FLOOR := 8.0              # a floor's height, in pixels, and the least height with any
const LEAST := 14.0
const DARKEST := 0.05           # the darkest a solid is drawn, a share of `val`

var f: AudioFeatures
var side := 8
var half := Vector2.ONE         # half a tile, in pixels
var tall := 0.0                 # a full level's height and the hills', in pixels
var relief := 0.0
var block := false
var shades: Shades
var value: ShowValue            # the level's mapping, its gate and what is added before it is held to `top_level`
var gate_lo := 0.0
var gate_span := 1.0
var added := 0.0
var top_level := 1.0
var levels := PackedFloat32Array()
var places := PackedFloat64Array()
# cell by cell, row by row
var open := PackedFloat32Array()
var front := PackedFloat32Array()
var ground := PackedFloat32Array()
var grain := PackedFloat32Array()
var hue_at := PackedFloat64Array()      # the hue and the light that never move
var lit_at := PackedFloat64Array()
# ...and what its level, the band it hears, how grown it is and the front passing through it add to each
var hue_level := 0.0
var hue_band := 0.0
var hue_growth := 0.0
var hue_front := 0.0
var light_level := 0.0
var light_band := 0.0
var light_growth := 0.0
var light_front := 0.0
var up := 0.0                   # what a standing block's hue turns from its ground's
var shift := 0.0                # what the hue and the brightness of all of them gain this frame
var lift := 0.0
var sat := 1.0
var val := 1.0
var top := 4.0

var _side_sat := 1.0            # the same for all of a frame
var _top_sat := 1.0
var _rest := 0.0                # the level of a cell that is not open at all


func run(_snapshot: Dictionary) -> Array:
	var batch := TriBatch.new()
	fill(batch)
	return batch.take_chunks()


## The field back to front (outer rows, inner columns).
func fill(batch: TriBatch) -> void:
	_side_sat = clampf(sat * shades.side_sat, 0.0, 1.0)
	_top_sat = clampf(sat * shades.top_sat, 0.0, 1.0)
	_rest = clampf(float(value.map(0.0)), 0.0, top_level) if value != null else 0.0
	for gy in side:
		for gx in side:
			_stand(batch, gx, gy)


func _stand(batch: TriBatch, gx: int, gy: int) -> void:
	var i := gx * side + gy
	var cell := gy * side + gx
	var grown := 0.0 if open.is_empty() else open[cell]
	var passing := 0.0 if front.is_empty() else front[cell]
	var heard := f.sample(places[i]) if block else 0.0
	var level := 0.0
	if open.is_empty():
		level = levels[i]
	else:
		var by := gate_lo + gate_span * grown
		level = clampf(float(value.map(heard, by)) + added * by, 0.0, top_level) if by > 0.0 else _rest
	var rise := level * tall
	var high := rise if block else maxf(1.0, rise)      # at least a pixel, so a cube's faces stand
	var foot := Vector2(float(gx - gy) * half.x, (float(gx + gy) - float(side - 1)) * half.y)
	if not ground.is_empty():
		foot.y -= ground[cell] * relief
	var hue := hue_at[cell] + shift + hue_level * level + hue_band * heard + hue_growth * grown + hue_front * passing
	if level > STANDS:
		hue += up
	var lit := clampf(lit_at[cell] + lift + light_level * level + light_band * heard + light_growth * grown
		+ light_front * passing, DARKEST, top)
	if block and level > CASTS:
		# a soft dark diamond toward the back left, longer the taller it stands
		var at := foot + Vector2(-half.x * 0.5 - rise * 0.35, -half.y * 0.4 - rise * 0.15)
		batch.quad(at + Vector2(0, -half.y), at + Vector2(half.x, 0), at + Vector2(0, half.y), at + Vector2(-half.x, 0),
			Color(0, 0, 0, clampf(0.10 + 0.22 * clampf(level, 0.0, 1.5), 0.0, 0.4)))
	_solid(batch, foot + Vector2(0, -high), high + (2.0 if block else 0.0), fposmod(hue, 1.0), lit, level,
		0.0 if grain.is_empty() else grain[cell])


## One solid, its top about [param at]: the two walls that face the eye, [param down] tall, then the top.
func _solid(batch: TriBatch, at: Vector2, down: float, hue: float, lit: float, level: float, own: float) -> void:
	var drop := Vector2(0, down)
	var back := at + Vector2(0, -half.y)
	var east := at + Vector2(half.x, 0)
	var near := at + Vector2(0, half.y)
	var west := at + Vector2(-half.x, 0)
	batch.quad(west, near, near + drop, west + drop, Color.from_hsv(hue, _side_sat, clampf(lit * shades.left * val, 0.0, 1.0)))
	batch.quad(near, east, east + drop, near + drop, Color.from_hsv(hue, _side_sat, clampf(lit * shades.right * val, 0.0, 1.0)))
	if block and level > HOUSES and down > LEAST:
		var floors := clampi(int(down / FLOOR), 2, 7)
		_wall(batch, west, near - west, drop, floors, hue, lit * shades.left, own)
		_wall(batch, near, east - near, drop, floors, hue, lit * shades.right, own + 0.37)
	batch.quad(back, east, near, west, Color.from_hsv(hue, _top_sat, clampf((lit + shades.top_more) * val, 0.0, 1.0)))


## Floor lines and a few lit windows on the wall from [param corner] along [param along] and [param drop], the same ones
## every frame.
func _wall(batch: TriBatch, corner: Vector2, along: Vector2, drop: Vector2, floors: int, hue: float, lit: float,
		own: float) -> void:
	for k in range(1, floors):
		var a := corner + drop * (float(k) / float(floors))
		# Hard-edged: several thousand faint lines gain nothing from a feather.
		batch.line(a, a + along, Color(0, 0, 0, 0.18), 1.0, false)
	var a := along * 0.125                              # half a window, along and down
	var d := drop * (0.25 / float(floors))
	var pane_hue := fposmod(hue + 0.04, 1.0)
	var pane_sat := clampf(sat * 0.6, 0.0, 1.0)
	var bright := lit * val
	for k in floors:
		var row := corner + drop * ((float(k) + 0.5) / float(floors))
		for c in 2:
			var h := fposmod(sin((own + float(k) * 3.3 + float(c) * 1.7) * 12.9898) * 43758.5, 1.0)
			if h < 0.45:
				continue
			var at := row + along * (0.25 + 0.5 * float(c))
			batch.quad(at - a - d, at + a - d, at + a + d, at - a + d,
				Color.from_hsv(pane_hue, pane_sat, clampf(bright * (1.4 + 0.8 * h), 0.0, 1.0)))


## How an iso solid's three faces are lit, a share of its own light and saturation.
class Shades:
	extends RefCounted
	var left := 0.55
	var right := 0.86
	var side_sat := 0.85
	var top_sat := 0.62
	var top_more := 0.18 / 0.85

	static func of(block: bool) -> Shades:
		var out := Shades.new()
		if block:
			out.right = 0.75
			out.side_sat = 1.0
			out.top_sat = 0.8
			out.top_more = 0.12
		return out
