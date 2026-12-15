extends Layer.Base

## caustics - light bent by a moving surface and gathered on what lies behind it ([constant Layer.REGISTRY] names it by path).
##
## The surface is a [WaveField]: one long swell from one side, finer waves crossing it, and rings where a beat drops one in. At
## every node its slope bends the light by Snell's law, and the light is added up where it lands, so the net of bright ribs is
## worked out and never drawn. Looked at straight on, the floor behind is bent by the same slope: what lies there sways under the
## crests.
##
## The floor is sand, patches and round `lumps`, each optional, baked once; it may rise out of the water at one side (`shelf`).
## What lies between is as deep as `depth` and as clouded as `murk`, and the sky flashes off the steep faces.
##
## Each wave hears its own part of the spectrum, the longest the lowest, and takes seconds to rise: a louder song is a rougher
## surface, never a larger one. A change in the music pinches the crests, a beat drops a ring at the next of a few places, the key
## tints the water and the sky, and loudness only lowers what it takes for a face to flash.
##
## `height` is where the net comes from: under about a fortieth of its length a wave makes a mottle and no ribs.
##
## The whole frame is one job off the app's thread ([FrameForge]), on a grid sized so it costs the same however many waves there
## are, and is worked out `rate` times a second at most: the surface is slow.
##
## It is made of the scene's own dice, and told in turn (`tell`) by a declaration whose other draws come between: the `waves`, the
## `drips`, the `shelf`, then the floor (`ramp`, `relief`, `mottle`, `floor`, and `lumps`, more of them each time they are told).
## Told at once, it takes them in that order. A declaration sets `tonal` as the show plays (`live`), eased: it is a wide color.
##
## Test: tests/layers/caustics_unit.gd; what a frame costs by its stages, tests/scene/caustics_cost_probe.gd.

## What it can be told, as rows ([method Layer.fields_of]); every layer also takes [constant Layer.Base.COMMON].
const FIELDS := {
	"chops_by": {"label": "Chopped by", "type": "data", "moves": true, "default": {"signal": "movement"},
		"blurb": "What roughens the surface, times its chop."},
	"quickens_by": {"label": "Quickened by", "type": "data", "moves": true,
		"default": {"signal": "energy", "times": 2.0, "min": 0.0, "max": 1.0},
		"blurb": "What lights it, eased."},
	"strikes": {"label": "Strikes", "type": "data", "moves": true, "default": {"signal": "beat"},
		"blurb": "What strikes it: each time it rises past `strikes_at`."},
	"strikes_at": {"label": "Strikes at", "type": "number", "default": 0.55, "blurb": "How loud a strike is."},
	"across": {"label": "Across", "type": "number", "min": 0.1, "max": 20.0, "default": 1.0, "suffix": " m",
		"blurb": "How wide the frame is in the water's own measure: the wider, the smaller and the quicker its waves look."},
	"waves": {"label": "Waves", "type": "whole", "min": 1, "max": 24, "default": null,
		"blurb": "How many waves the surface is the sum of, from a long swell to a fine chop. Unset, 10."},
	"speed": {"label": "Speed", "type": "number", "min": 0.0, "max": 1.0, "default": 0.12,
		"blurb": "How fast they run; 1 is as fast as real water this size, which is too fast to follow."},
	"detune": {"label": "Detune", "type": "fraction", "default": 0.05,
		"blurb": "How far each one's speed strays, so the surface never comes round to what it was."},
	"heading": {"label": "Heading", "type": "degrees", "default": 0.0,
		"blurb": "Which way the swell runs."},
	"fan": {"label": "Fan", "type": "degrees", "default": 45.0,
		"blurb": "How wide the waves' headings are spread about it."},
	"height": {"label": "Height", "type": "number", "min": 0.0, "max": 0.2, "step": 0.001, "default": 0.05,
		"blurb": "How high a wave stands for its length."},
	"crests": {"label": "Crests", "type": "list", "default": [0.35, 0.75],
		"blurb": "How sharp the waves' crests are, least and most, from 0 to 1."},
	"chop": {"label": "Chop", "type": "number", "min": 0.0, "max": 5.0, "default": 1.4,
		"blurb": "How much sharper a change in the music makes them."},
	"rise": {"label": "Rise", "type": "number", "min": 0.01, "max": 20.0, "default": 0.6,
		"blurb": "How quickly a wave rises to what it hears; under 1 it takes seconds."},
	"fall": {"label": "Fall", "type": "number", "min": 0.01, "max": 20.0, "default": 0.35,
		"blurb": "How quickly it lies down again."},
	"drips": {"label": "Drips", "type": "count", "default": 0,
		"blurb": "How many places a beat drops a ring into, one after another; 0 for none."},
	"drip_speed": {"label": "Ring speed", "type": "list", "default": [0.08, 0.20],
		"blurb": "How fast the rings run out, slowest and fastest, in meters a second."},
	"drip_gap": {"label": "Drip gap", "type": "seconds", "default": 0.5,
		"blurb": "The fewest seconds between one drip and the next."},
	"carried": {"label": "Carried", "type": "number", "min": 0.0, "max": 6.0, "default": 1.6,
		"blurb": "How far the waves a ring crosses carry it."},
	"worn": {"label": "Worn", "type": "number", "min": 0.0, "max": 6.0, "default": 0.6,
		"blurb": "How quickly rough water wears a ring away."},
	"depth": {"label": "Depth", "type": "number", "min": 0.0, "max": 2.0, "default": 0.2,
		"blurb": "How far behind the surface the floor lies, as a share of the width: the light gathers hardest at one depth."},
	"murk": {"label": "Murk", "type": "fraction", "default": 0.4,
		"blurb": "How clouded what lies between them is."},
	"bends": {"label": "Bends", "type": "number", "min": 1.0, "max": 2.5, "default": 1.33,
		"blurb": "How hard the surface bends light: 1.33 for water, 1.5 for glass."},
	"shelf": {"label": "Shelf", "type": "list", "default": null,
		"blurb": "Where the floor rises out of it: [which way it deepens, in degrees, how far that takes, how ragged its edge is], shares of the width. Unset, it lies level."},
	"shore": {"label": "Shore", "type": "fraction", "default": 0.2,
		"blurb": "How far down the floor is darker for being wet, as a share of the depth."},
	"dry": {"label": "Dry", "type": "number", "min": 0.5, "max": 1.5, "default": 1.06,
		"blurb": "How much paler the floor is out of the water."},
	"sun": {"label": "Sun", "type": "list", "default": [0.0, 60.0],
		"blurb": "Where the light comes from: [which way, how high], in degrees."},
	"light": {"label": "Light", "type": "list", "default": [1.0, 0.97, 0.92],
		"blurb": "The light's color, red, green and blue from 0 to 1."},
	"dim": {"label": "Dim", "type": "fraction", "default": 0.4,
		"blurb": "How bright the floor is where no light gathers."},
	"contrast": {"label": "Contrast", "type": "number", "min": 0.0, "max": 5.0, "default": 1.6,
		"blurb": "How far the bright ribs stand out from the rest."},
	"sharpen": {"label": "Sharpen", "type": "fraction", "default": 0.1,
		"blurb": "How much narrower the ribs are made; over a little of it they shimmer."},
	"soften": {"label": "Soften", "type": "whole", "min": 0, "max": 8, "default": 2,
		"blurb": "How wide the ribs' edges are, as a wide sun's are."},
	"exposure": {"label": "Exposure", "type": "number", "min": 0.1, "max": 3.0, "default": 1.0,
		"blurb": "How bright it all is."},
	"water": {"label": "Water", "type": "list", "default": [0.5, 0.42, 0.86],
		"blurb": "The color of the murk, [hue, saturation, brightness] from 0 to 1."},
	"sky": {"label": "Sky", "type": "list", "default": [0.58, 0.1],
		"blurb": "The color that flashes off the steep faces, [hue, saturation] from 0 to 1."},
	"tint": {"label": "Tint", "type": "fraction", "default": 0.3,
		"blurb": "How far the music's key tints the water, as far again as the moment is tonal; the sky half as far again."},
	"shine": {"label": "Shine", "type": "whole", "min": 1, "max": 9, "default": 5,
		"blurb": "How small the flashes are: each step halves them."},
	"glare": {"label": "Glare", "type": "number", "min": 0.0, "max": 3.0, "default": 0.9,
		"blurb": "How strong the flashes are."},
	"glare_at": {"label": "Glare at", "type": "list", "default": [0.72, 0.42],
		"blurb": "How squarely a face must throw the light to flash, when it is quiet and when it is loud, from 0 to 1."},
	"rate": {"label": "Rate", "type": "number", "min": 4.0, "max": 60.0, "default": 26.0, "suffix": " /s",
		"blurb": "How many times a second it is worked out."},
	"floor_cells": {"label": "Floor cells", "type": "whole", "min": 16, "max": 512, "default": 224,
		"blurb": "How many places across the floor's picture has; what stands out of the water is seen as it is."},
	"relief": {"label": "Relief", "type": "list", "default": null,
		"blurb": "How fine the light and dark of the floor is, coarsest and finest. Unset, 2 to 4.5."},
	"mottle": {"label": "Mottle", "type": "list", "default": null,
		"blurb": "How fine its patches of color are, coarsest and finest. Unset, 5 to 11."},
	"floor": {"label": "Floor", "type": "list", "default": null,
		"blurb": "The floor's color, [hue, saturation, brightness] from 0 to 1. Unset, a pale sand."},
	"grain": {"label": "Grain", "type": "fraction", "default": 0.06,
		"blurb": "How much one speck of the floor differs from the next."},
	"patches": {"label": "Patches", "type": "fraction", "default": 0.0,
		"blurb": "How much of the floor is overgrown."},
	"patch_color": {"label": "Patch color", "type": "list", "default": [0.3, 0.5, 0.25],
		"blurb": "What overgrows it, [hue, saturation, brightness] from 0 to 1."},
	"ramp": {"label": "Ramp", "type": "text", "default": null,
		"blurb": "The ramp the lumps take their colors from (a Palette's name). Unset, earth."},
	"lumps": {"label": "Lumps", "type": "whole", "min": 0, "max": 400, "default": 0,
		"blurb": "How many round lumps lie on the floor. Told again, more are strewn over them."},
	"lump_size": {"label": "Lump size", "type": "list", "default": [0.022, 0.075],
		"blurb": "How wide they are from the middle, smallest and largest, as a share of the width."},
	"lump_hue": {"label": "Lump hue", "type": "list", "default": [],
		"blurb": "How far their hue strays from the floor's, least and most; empty, they take the ramp's colors."},
	"lump_sat": {"label": "Lump saturation", "type": "list", "default": [0.5, 1.0],
		"blurb": "How strong their color is, least and most; of the ramp's, how much of it they keep."},
	"lump_val": {"label": "Lump brightness", "type": "list", "default": [0.6, 1.05],
		"blurb": "How bright they are, least and most; of the ramp's, how much of it they keep."},
}

## How far the grid runs past the frame: bent light lands up to about the depth aside, and an edge inside the frame would show a
## dim band.
const OVER := 1.18
## What one frame may work through, in waves at nodes, and how many waves the rest of a frame is worth at a node: the grid is as
## fine as that allows, so many waves cost what few do.
const WORK := 100000
const REST := 14.0
## The fewest and the most nodes: a rib is to be a few of them wide.
const NODES := Vector2i(3400, 6800)
## How much light still water throws back, seen straight on: ((1 - 1.33) / (1 + 1.33))^2.
const THROWN := 0.02
## A crest is never sharper than this slope of its own: past none it would be folded over.
const FOLDS := 0.15
## The most rings at once.
const MOST_RINGS := 4
## Shallower than this, it is dry.
const DRY := 0.0005


## A place a drip falls, and the ring it makes there.
class Drip:
	extends RefCounted
	var at := Vector2.ZERO
	var k := 1.0
	var width := 0.1
	var speed := 0.1
	var height := 0.01
	var q := 0.5
	var runs := 2.0                         # how much faster its carrier runs than its front
	var phase := 0.0
	var life := 3.0


## A ring on its way out.
class Running:
	extends RefCounted
	var drip: Drip
	var age := 0.0
	var radius := 0.0
	var turned := 0.0                       # how far its carrier has run
	var height := 0.0


## What a build reads of its frame.
class Now:
	extends RefCounted
	var t := 0.0
	var heights := PackedFloat32Array()     # each wave's
	var chop := 1.0
	var rings: Array[WaveField.Ring] = []
	var cell := 1.0                         # a node to the next, in pixels
	var water := Color.WHITE
	var sky := Color.WHITE
	var flashes := 0.6


## The surface, the floor and the light between them, worked out and shaded by whichever thread builds.
class Bent:
	extends RefCounted
	var waves := WaveField.new()
	var across := 96                        # the grid, in nodes
	var down := 54
	var corner := Vector2.ZERO              # its first node, and from one to the next, in meters
	var step := 0.01

	var sun := Vector3(0.0, 0.0, 1.0)
	var half_way := Vector3(0.0, 0.0, 1.0)  # between the sun and an eye straight above
	var eta := 0.75
	var light := Color.WHITE
	var dim := 0.4
	var contrast := 1.6
	var sharpen := 0.1
	var soften := 2
	var exposure := 1.0
	var shine := 5
	var glare := 0.9
	var shore := 0.02                       # in meters
	var dry := 1.06

	var depths := PackedFloat32Array()      # how deep each node is, and how much of the floor the murk takes there
	var taken := PackedFloat32Array()
	var wet := 1                            # how many nodes are not dry

	var floor_across := 128                 # the floor's picture
	var floor_corner := Vector2.ZERO
	var floor_step := 0.01
	var floor_r := PackedFloat32Array()
	var floor_g := PackedFloat32Array()
	var floor_b := PackedFloat32Array()

	var _h := PackedFloat32Array()          # the surface: its height, its slope, and its sideways pinch
	var _gx := PackedFloat32Array()
	var _gy := PackedFloat32Array()
	var _jz := PackedFloat32Array()
	var _lit := PackedFloat32Array()        # the light that lands at each node
	var _tmp := PackedFloat32Array()
	var _pts := PackedVector2Array()
	var _idx := PackedInt32Array()
	var _meshed := -1.0                     # the cell the mesh was made for


	## A grid of [param across_] by [param down_] nodes, [param wide] meters across.
	func lay(across_: int, down_: int, wide: float) -> void:
		across = across_
		down = down_
		step = wide / float(across - 1)
		corner = Vector2(-float(across - 1) * step * 0.5, -float(down - 1) * step * 0.5)
		var n := across * down
		_h.resize(n)
		_gx.resize(n)
		_gy.resize(n)
		_jz.resize(n)
		_lit.resize(n)
		_tmp.resize(n)
		depths.resize(n)
		taken.resize(n)


	func run(s: Dictionary) -> Array:
		var now: Now = s["now"]
		ripple(now)
		var thrown := cast_light()
		spread()
		if now.cell != _meshed:
			_mesh(now.cell)
		var cols := PackedColorArray()
		cols.resize(across * down + (across - 1) * (down - 1))      # the nodes, then the middle of each cell
		# The mean wet node has light 1: the net is a contrast about its mean, so a deep floor and a shallow one read alike.
		shade(now, float(wet) / maxf(0.0001, thrown), cols)
		_middles(cols)
		return [{"pts": _pts, "cols": cols, "idx": _idx}]


	## The surface as it stands.
	func ripple(now: Now) -> void:
		waves.steep = now.chop
		waves.set_amps(now.heights)
		_h.fill(0.0)
		_gx.fill(0.0)
		_gy.fill(0.0)
		_jz.fill(1.0)
		waves.sweep(now.t, corner, step, across, down, _h, _gx, _gy, _jz)
		for r in now.rings:
			WaveField.sweep_ring(r, corner, step, across, down, _h, _gx, _gy, _jz)


	## The light through every node, bent by the slope there, added up where it lands. Answers how much there is of it.
	func cast_light() -> float:
		_lit.fill(0.0)
		var total := 0.0
		var sx := sun.x
		var sy := sun.y
		var sz := sun.z
		var i := -1
		for iy in down:
			for ix in across:
				i += 1
				var d := depths[i]
				if d <= DRY:
					continue
				var nx := -_gx[i]
				var ny := -_gy[i]
				var nz := maxf(_jz[i], FOLDS)
				var inv := 1.0 / sqrt(nx * nx + ny * ny + nz * nz)
				nx *= inv
				ny *= inv
				nz *= inv
				var facing := nx * sx + ny * sy + nz * sz
				if facing <= 0.02:
					continue
				# Snell's law as vectors. Into what is denser the root is never of less than nothing.
				var fr := eta * facing - sqrt(maxf(1.0 - eta * eta * (1.0 - facing * facing), 0.0))
				var tx := -eta * sx + fr * nx
				var ty := -eta * sy + fr * ny
				var tz := -eta * sz + fr * nz
				if tz >= -0.02:
					continue
				var u := 1.0 - facing
				var u2 := u * u
				var bright := facing * (1.0 - THROWN - (1.0 - THROWN) * u2 * u2 * u)
				var travel := (d + _h[i]) / -tz
				var fx := float(ix) + tx * travel / step
				var fy := float(iy) + ty * travel / step
				# Round to the other edge, never held at this one nor let go: held, it would gather in a bright border, and let go
				# it would leave a dim one.
				var x0 := int(floor(fx))
				var y0 := int(floor(fy))
				var ax := fx - float(x0)
				var ay := fy - float(y0)
				x0 = x0 % across
				if x0 < 0:
					x0 += across
				y0 = y0 % down
				if y0 < 0:
					y0 += down
				var x1 := x0 + 1
				if x1 >= across:
					x1 = 0
				var y1 := y0 + 1
				if y1 >= down:
					y1 = 0
				var r0 := y0 * across
				var r1 := y1 * across
				var w11 := ax * ay
				_lit[r0 + x0] += bright * (1.0 - ax - ay + w11)
				_lit[r0 + x1] += bright * (ax - w11)
				_lit[r1 + x0] += bright * (ay - w11)
				_lit[r1 + x1] += bright * w11
				total += bright
		return total


	## Each pass a [1 4 6 4 1] / 16, along and then down, round the edges as the light is: a rib is a node or two wide, and as
	## sharp as that it is a wedge.
	func spread() -> void:
		for _p in soften:
			for iy in down:
				var row := iy * across
				for ix in across:
					var x1 := ix - 1
					var x2 := ix - 2
					var x3 := ix + 1
					var x4 := ix + 2
					if x1 < 0:
						x1 += across
					if x2 < 0:
						x2 += across
					if x3 >= across:
						x3 -= across
					if x4 >= across:
						x4 -= across
					_tmp[row + ix] = 0.0625 * (_lit[row + x2] + _lit[row + x4]) \
						+ 0.25 * (_lit[row + x1] + _lit[row + x3]) + 0.375 * _lit[row + ix]
			for iy in down:
				var row := iy * across
				var r1 := posmod(iy - 1, down) * across
				var r2 := posmod(iy - 2, down) * across
				var r3 := posmod(iy + 1, down) * across
				var r4 := posmod(iy + 2, down) * across
				for ix in across:
					_lit[row + ix] = 0.0625 * (_tmp[r2 + ix] + _tmp[r4 + ix]) \
						+ 0.25 * (_tmp[r1 + ix] + _tmp[r3 + ix]) + 0.375 * _tmp[row + ix]


	## A color a node: the floor as it is seen through the surface, in the light that lands there, through the murk, under the
	## sky.
	func shade(now: Now, by: float, cols: PackedColorArray) -> void:
		var water := now.water
		var sky := now.sky
		var hx := half_way.x
		var hy := half_way.y
		var hz := half_way.z
		var flashes := now.flashes
		var over := glare / maxf(0.02, 1.0 - flashes)
		var i := -1
		for iy in down:
			var py := corner.y + float(iy) * step
			for ix in across:
				i += 1
				var px := corner.x + float(ix) * step
				var d := depths[i]
				if d <= DRY:
					var c := _floor_at(px, py)
					cols[i] = Color(clampf(c.r * dry, 0.0, 1.0), clampf(c.g * dry, 0.0, 1.0), clampf(c.b * dry, 0.0, 1.0))
					continue
				var nx := -_gx[i]
				var ny := -_gy[i]
				var nz := maxf(_jz[i], FOLDS)
				var inv := 1.0 / sqrt(nx * nx + ny * ny + nz * nz)
				nx *= inv
				ny *= inv
				nz *= inv

				# The eye's ray, straight down, bent by the same slope.
				var fr := eta * nz - sqrt(maxf(1.0 - eta * eta * (1.0 - nz * nz), 0.0))
				var travel := (d + _h[i]) / maxf(0.05, eta - fr * nz)
				var c := _floor_at(px + fr * nx * travel, py + fr * ny * travel)

				var net := maxf(0.0, 1.0 + contrast * (_lit[i] * by - 1.0))
				# Squared and mixed in: a power's shape for a fifth of what one costs.
				net += sharpen * (net * net - net)
				var lit := (dim + (1.0 - dim) * net) * exposure
				var gone := taken[i]
				var left := lit * (1.0 - gone)
				if d < shore:
					left *= lerpf(0.74, 1.0, d / shore)
				var murk := gone * (0.55 + 0.45 * clampf(lit, 0.0, 2.0))

				# Blinn's lobe, squared `shine` times over: no pow() in here.
				var lobe := maxf(0.0, nx * hx + ny * hy + nz * hz)
				for _q in shine:
					lobe *= lobe
				var flash := clampf(lobe - flashes, 0.0, 1.0) * over
				var uf := 1.0 - nz
				var uf2 := uf * uf
				var thrown := THROWN + (1.0 - THROWN) * uf2 * uf2 * uf + minf(flash, glare)
				cols[i] = Color(clampf(c.r * left * light.r + water.r * murk + sky.r * thrown, 0.0, 1.0),
					clampf(c.g * left * light.g + water.g * murk + sky.g * thrown, 0.0, 1.0),
					clampf(c.b * left * light.b + water.b * murk + sky.b * thrown, 0.0, 1.0))


	## Between its four places, or what lies on the floor would twitch from one to the next as it sways.
	func _floor_at(x: float, y: float) -> Color:
		var most := float(floor_across - 1) - 0.001
		var fx := clampf((x - floor_corner.x) / floor_step, 0.0, most)
		var fy := clampf((y - floor_corner.y) / floor_step, 0.0, most)
		var x0 := int(fx)
		var y0 := int(fy)
		var ax := fx - float(x0)
		var ay := fy - float(y0)
		var a := y0 * floor_across + x0
		var b := a + floor_across
		var r0 := floor_r[a] + (floor_r[a + 1] - floor_r[a]) * ax
		var r1 := floor_r[b] + (floor_r[b + 1] - floor_r[b]) * ax
		var g0 := floor_g[a] + (floor_g[a + 1] - floor_g[a]) * ax
		var g1 := floor_g[b] + (floor_g[b + 1] - floor_g[b]) * ax
		var b0 := floor_b[a] + (floor_b[a + 1] - floor_b[a]) * ax
		var b1 := floor_b[b] + (floor_b[b + 1] - floor_b[b]) * ax
		return Color(r0 + (r1 - r0) * ay, g0 + (g1 - g0) * ay, b0 + (b1 - b0) * ay)


	## The mesh, made once for a size, as new arrays: the last ones may still be on their way to the screen.
	##
	## Four triangles a cell about its middle: two, about a diagonal, crease a smooth rib into a herringbone.
	func _mesh(cell: float) -> void:
		var cells := (across - 1) * (down - 1)
		var p := PackedVector2Array()
		p.resize(across * down + cells)
		var from := Vector2(-float(across - 1) * cell * 0.5, -float(down - 1) * cell * 0.5)
		var i := 0
		for iy in down:
			for ix in across:
				p[i] = from + Vector2(float(ix) * cell, float(iy) * cell)
				i += 1
		for iy in down - 1:
			for ix in across - 1:
				p[i] = from + Vector2((float(ix) + 0.5) * cell, (float(iy) + 0.5) * cell)
				i += 1
		if _idx.is_empty():
			var q := PackedInt32Array()
			q.resize(cells * 12)
			var j := 0
			var middle := across * down
			for iy in down - 1:
				for ix in across - 1:
					var a := iy * across + ix
					var b := a + 1
					var c := a + across
					var d := c + 1
					for v: int in [a, b, middle, b, d, middle, d, c, middle, c, a, middle]:
						q[j] = v
						j += 1
					middle += 1
			_idx = q
		_pts = p
		_meshed = cell


	## The middle of each cell is the mean of its corners.
	func _middles(cols: PackedColorArray) -> void:
		var j := across * down
		for iy in down - 1:
			var row := iy * across
			for ix in across - 1:
				var a := cols[row + ix]
				var b := cols[row + ix + 1]
				var c := cols[row + ix + across]
				var d := cols[row + ix + across + 1]
				cols[j] = Color((a.r + b.r + c.r + d.r) * 0.25, (a.g + b.g + c.g + d.g) * 0.25, (a.b + b.b + c.b + d.b) * 0.25)
				j += 1


## The music's key now, its hue and how tonal, where a declaration sets it.
var tonal := Vector2.ZERO

var _dice: RandomNumberGenerator            # the scene's own, which what it is told is drawn from
var _clock := SimClock.new(26.0, 2)
var _forge := FrameForge.new()
var _bent := Bent.new()
var _waved := false
var _deepened := false
var _floored := false

var _wide := 1.0                            # what it is told, read for a frame
var _chop_by := 1.4
var _rise := 0.6
var _fall := 0.35
var _gap := 0.5
var _carried := 1.6
var _worn := 0.6
var _water := Vector3(0.5, 0.42, 0.86)
var _sky := Vector2(0.58, 0.1)
var _tint := 0.3
var _quiet := 0.72                          # what it takes to flash, quiet and loud
var _loud := 0.42

var _bands := PackedFloat32Array()          # of each wave: the part of the spectrum it hears, how hard, how high it stands in
var _hears := PackedFloat32Array()          # silence, and how high at its loudest
var _silent := PackedFloat32Array()
var _most := PackedFloat32Array()
var _heights := PackedFloat32Array()
var _drips: Array[Drip] = []
var _running: Array[Running] = []
var _next := 0
var _since := 0.0
var _t := 0.0
var _chop := 1.0
var _heard := 0.0                           # the loudness behind the flashes
var _kicked := false

var _ramp: Palette
var _relief: Field
var _mottle: Field


## What it hears ([method Layer.Base.listen]).
var _chops_by: Layer.Heard
var _quickens_by: Layer.Heard
var _strikes: Layer.Heard
var _strikes_at := 0.55


func _init(seed_rng: RandomNumberGenerator, c: Dictionary = {}) -> void:
	# Its own stream is seeded off the scene's without moving it: what it is told is the next draw.
	var state := seed_rng.state
	super(seed_rng, c)
	seed_rng.state = state
	_dice = seed_rng
	_settle(c)


## More settings, after its making: what each asks to be drawn is drawn now.
func tell(more: Dictionary) -> void:
	cfg.merge(more, true)
	_settle(more)


func _settle(more: Dictionary) -> void:
	_chops_by = listen("chops_by")
	_quickens_by = listen("quickens_by")
	_strikes = listen("strikes")
	_strikes_at = num("strikes_at", 0.55)
	_read()
	if more.get("waves") != null:
		_wave(_dice)
	elif not _waved and (num("drips", 0) > 0 or more.get("shelf") != null):
		_wave(rng)
	if more.has("drips"):
		_place_drips(_dice)
	if more.get("shelf") != null:
		_deepen(_dice)
	if more.get("ramp") != null:
		_ramp = Palette.named(_or(cfg.get("ramp", null), "earth"), _dice)
	if more.get("relief") != null:
		_relief = _noise("fbm", _or(cfg.get("relief", null), [2.0, 4.5]), _dice)
	if more.get("mottle") != null:
		_mottle = _noise("billow", _or(cfg.get("mottle", null), [5.0, 11.0]), _dice)
	if more.get("floor") != null:
		_lay_floor(_dice)
	elif not _floored and num("lumps", 0) > 0:
		_lay_floor(rng)
	if more.has("lumps") and num("lumps", 0) > 0:
		_strew(_dice)


func _read() -> void:
	_wide = maxf(0.01, num("across", 1.0))
	_chop_by = num("chop", 1.4)
	_rise = num("rise", 0.6)
	_fall = num("fall", 0.35)
	_gap = num("drip_gap", 0.5)
	_carried = num("carried", 1.6)
	_worn = num("worn", 0.6)
	_water = _three(cfg.get("water", [0.5, 0.42, 0.86]))
	_sky = _pair(cfg.get("sky", [0.58, 0.1]))
	_tint = num("tint", 0.3)
	var at := _pair(cfg.get("glare_at", [0.72, 0.42]))
	_quiet = at.x
	_loud = at.y
	var rate := num("rate", 26.0)
	if not is_equal_approx(rate, _clock.rate):
		_clock = SimClock.new(rate, 2)
	var sun := _pair(cfg.get("sun", [0.0, 60.0]))
	var high := deg_to_rad(sun.y)
	var way := deg_to_rad(sun.x)
	_bent.sun = Vector3(cos(high) * cos(way), cos(high) * sin(way), sin(high))
	_bent.half_way = (_bent.sun + Vector3(0.0, 0.0, 1.0)).normalized()
	_bent.eta = 1.0 / num("bends", 1.33)
	var light := _three(cfg.get("light", [1.0, 0.97, 0.92]))
	_bent.light = Color(light.x, light.y, light.z)
	_bent.dim = num("dim", 0.4)
	_bent.contrast = num("contrast", 1.6)
	_bent.sharpen = num("sharpen", 0.1)
	_bent.soften = int(num("soften", 2))
	_bent.exposure = num("exposure", 1.0)
	_bent.shine = int(num("shine", 5))
	_bent.glare = num("glare", 0.9)
	_bent.dry = num("dry", 1.06)


## [param v], or [param unset] where nothing was told.
static func _or(v: Variant, unset: Variant) -> Variant:
	return unset if v == null else v


static func _pair(v: Array) -> Vector2:
	return Vector2(float(v[0]), float(v[1]))


static func _three(v: Array) -> Vector3:
	return Vector3(float(v[0]), float(v[1]), float(v[2]))


static func _rand(v: Array, dice: RandomNumberGenerator) -> float:
	return dice.randf_range(float(v[0]), float(v[1]))


static func _noise(kind: String, fine: Array, dice: RandomNumberGenerator) -> Field:
	var seed_value := dice.randi()
	return Field.make(kind, seed_value, _rand(fine, dice), 3)


# ---------------------------------------------------------------------------
# The surface
# ---------------------------------------------------------------------------

## The waves, longest first, each its own part of the spectrum by its place among them, and the grid they are worked out on.
func _wave(dice: RandomNumberGenerator) -> void:
	_waved = true
	var n := clampi(int(_or(cfg.get("waves", null), 10)), 1, 24)
	var nodes := clampi(int(float(WORK) / (float(n) + REST)), NODES.x, NODES.y)
	# As wide as a screen is: the frame's own shape is not known while it is made, and the grid is laid over it whole.
	var across := maxi(24, roundi(sqrt(float(nodes) * 16.0 / 9.0)))
	_bent.lay(across, maxi(16, roundi(float(nodes) / float(across))), _wide)
	_bent.waves = WaveField.new()
	_bands.clear()
	_hears.clear()
	_silent.clear()
	_most.clear()
	var lengths := PackedFloat64Array()
	for i in n:
		var u := (float(i) + dice.randf_range(0.05, 0.95)) / float(n)
		lengths.append(_wide * (0.62 * pow(0.11, u)))
	lengths.sort()
	lengths.reverse()
	var heading := deg_to_rad(num("heading", 0.0))
	var fan := deg_to_rad(num("fan", 45.0))
	var speed := num("speed", 0.12)
	var detune := num("detune", 0.05)
	var height := num("height", 0.05)
	for i in n:
		var way := heading + dice.randf_range(-fan, fan) * 0.5
		var crest := _rand(cfg.get("crests", [0.35, 0.75]), dice)
		var phase := dice.randf() * TAU
		_bent.waves.add(way, lengths[i], 0.0, crest, phase, speed * (1.0 + dice.randf_range(-detune, detune)))
		_most.append(lengths[i] * height * dice.randf_range(0.7, 1.3))
		_bands.append(clampf((float(i) + 0.5) / float(n) + dice.randf_range(-0.05, 0.05), 0.02, 0.97))
		_hears.append(dice.randf_range(1.2, 2.2))
		_silent.append(dice.randf_range(0.10, 0.30))
	_heights.resize(n)
	_heights.fill(0.0)


## Where the drips fall, spread evenly by Halton's sequence, and the ring each makes: drawn beforehand, so a beat moves no dice.
func _place_drips(dice: RandomNumberGenerator) -> void:
	_drips.clear()
	var reach := -_bent.corner * 0.92
	var speed: Array = cfg.get("drip_speed", [0.08, 0.20])
	for i in int(num("drips", 0)):
		var d := Drip.new()
		var length := _wide * dice.randf_range(0.035, 0.085)
		d.at = Vector2(lerpf(-reach.x, reach.x, _halton(i + 3, 2)), lerpf(-reach.y, reach.y, _halton(i + 3, 3)))
		d.k = TAU / length
		d.width = _wide * dice.randf_range(0.055, 0.13)
		d.speed = _rand(speed, dice)
		d.height = length * dice.randf_range(0.05, 0.11)
		d.q = dice.randf_range(0.3, 0.7)
		d.runs = dice.randf_range(1.3, 2.6)
		d.phase = dice.randf() * TAU
		d.life = dice.randf_range(2.2, 5.5)
		_drips.append(d)


static func _halton(i: int, base: int) -> float:
	var f := 1.0
	var r := 0.0
	while i > 0:
		f /= float(base)
		r += f * float(i % base)
		i /= base
	return r


# ---------------------------------------------------------------------------
# What lies under it
# ---------------------------------------------------------------------------

## How deep it is at each node, and what the murk takes of the floor there.
func _deepen(dice: RandomNumberGenerator) -> void:
	_deepened = true
	var deep := num("depth", 0.2) * _wide
	var shelf: Array = _or(cfg.get("shelf", null), [])
	var sloped := shelf.size() >= 3
	var along := Vector2.from_angle(deg_to_rad(float(shelf[0]))) if sloped else Vector2.RIGHT
	var long := maxf(0.01, float(shelf[1]) * _wide) if sloped else 1.0
	var ragged := float(shelf[2]) * _wide if sloped else 0.0
	var edge := Field.make("fbm", dice.randi(), 2.6 / long, 3)
	# At its murkiest the deepest floor loses about two thirds of itself: a hand's depth is still clear.
	var murk := (1.6 + 5.0 * num("murk", 0.4)) / maxf(0.02, deep)
	_bent.shore = maxf(0.0001, deep * num("shore", 0.2))
	var wet := 0
	for i in _bent.depths.size():
		var d := deep
		if sloped:
			var p := _bent.corner + Vector2(float(i % _bent.across), float(i / _bent.across)) * _bent.step
			d *= smoothstep(0.0, 1.0, (p.dot(along) + long * 0.5 + (edge.at(p) - 0.5) * 2.0 * ragged) / long)
		_bent.depths[i] = d
		_bent.taken[i] = 1.0 - exp(-murk * d)
		wet += 1 if d > DRY else 0
	_bent.wet = maxi(1, wet)


## The floor's picture, half as wide again as the grid: bent, the eye sees past its edge.
func _lay_floor(dice: RandomNumberGenerator) -> void:
	_floored = true
	if _relief == null:
		_relief = _noise("fbm", _or(cfg.get("relief", null), [2.0, 4.5]), rng)
	if _mottle == null:
		_mottle = _noise("billow", _or(cfg.get("mottle", null), [5.0, 11.0]), rng)
	var many := int(num("floor_cells", 224))
	var side := _wide * 1.5
	_bent.floor_across = many
	_bent.floor_step = side / float(many - 1)
	_bent.floor_corner = Vector2(-side, -side) * 0.5
	_bent.floor_r.resize(many * many)
	_bent.floor_g.resize(many * many)
	_bent.floor_b.resize(many * many)
	var base := _three(_or(cfg.get("floor", null), [0.1, 0.18, 0.74]))
	var over := _three(cfg.get("patch_color", [0.3, 0.5, 0.25]))
	var grain := num("grain", 0.06)
	var bare := lerpf(1.05, 0.42, clampf(num("patches", 0.0), 0.0, 1.0))
	var salt := dice.randf() * 100.0
	var i := 0
	for iy in many:
		for ix in many:
			var p := _bent.floor_corner + Vector2(float(ix), float(iy)) * _bent.floor_step
			var high := _relief.at(p)
			var mix := _mottle.at(p)
			var speck := sin(float(ix) * 127.1 + float(iy) * 311.7 + salt) * 43758.5453
			speck -= floor(speck)
			var col := Color.from_hsv(fposmod(base.x + (mix - 0.5) * 0.03, 1.0), clampf(base.y * (0.75 + 0.5 * mix), 0.0, 1.0),
				clampf(base.z * (0.82 + 0.30 * high) + (speck - 0.5) * grain, 0.0, 1.0))
			if mix > bare:
				col = col.lerp(Color.from_hsv(fposmod(over.x + (high - 0.5) * 0.05, 1.0), over.y, over.z * (0.7 + 0.5 * high)),
					clampf((mix - bare) / maxf(0.02, 1.0 - bare), 0.0, 1.0) * 0.85)
			_bent.floor_r[i] = col.r
			_bent.floor_g[i] = col.g
			_bent.floor_b[i] = col.b
			i += 1


## Lumps over the floor, each a dome lit from the sun's side and dark at its foot.
func _strew(dice: RandomNumberGenerator) -> void:
	if _ramp == null:
		_ramp = Palette.named(_or(cfg.get("ramp", null), "earth"), rng)
	var size: Array = cfg.get("lump_size", [0.022, 0.075])
	var hue: Array = cfg.get("lump_hue", [])
	var sat: Array = cfg.get("lump_sat", [0.5, 1.0])
	var val: Array = cfg.get("lump_val", [0.6, 1.05])
	var base := _three(_or(cfg.get("floor", null), [0.1, 0.18, 0.74])).x
	for k in int(num("lumps", 0)):
		var at := _bent.floor_corner + Vector2(dice.randf(), dice.randf()) * _wide * 1.5
		var wide := _wide * _rand(size, dice)
		var narrow := wide * dice.randf_range(0.62, 1.0)
		var turned := dice.randf() * TAU
		var c := _ramp.at(0.55 + 0.4 * dice.randf())
		if hue.size() == 2:
			c = Color.from_hsv(fposmod(base + _rand(hue, dice), 1.0), _rand(sat, dice), _rand(val, dice))
		else:
			c = Color.from_hsv(c.h, clampf(c.s * _rand(sat, dice), 0.0, 1.0), clampf(c.v * _rand(val, dice), 0.0, 1.0))
		_lay_lump(at, Vector2(wide, narrow), turned, c)


func _lay_lump(at: Vector2, size: Vector2, turned: float, c: Color) -> void:
	var many := _bent.floor_across
	var reach := maxf(size.x, size.y) + _bent.floor_step
	var from := ((at - Vector2(reach, reach) - _bent.floor_corner) / _bent.floor_step).floor().max(Vector2.ZERO)
	var to := ((at + Vector2(reach, reach) - _bent.floor_corner) / _bent.floor_step).ceil().min(Vector2(many - 1, many - 1))
	for iy in range(int(from.y), int(to.y) + 1):
		for ix in range(int(from.x), int(to.x) + 1):
			var p := (_bent.floor_corner + Vector2(float(ix), float(iy)) * _bent.floor_step - at).rotated(-turned) / size
			var out := p.length_squared()
			if out >= 1.0:
				continue
			var lit := clampf(0.42 + 0.58 * (p.x * _bent.sun.x + p.y * _bent.sun.y + sqrt(1.0 - out) * _bent.sun.z), 0.0, 1.35) \
				* smoothstep(1.0, 0.86, out)
			var i := iy * many + ix
			_bent.floor_r[i] = clampf(c.r * lit, 0.0, 1.0)
			_bent.floor_g[i] = clampf(c.g * lit, 0.0, 1.0)
			_bent.floor_b[i] = clampf(c.b * lit, 0.0, 1.0)


# ---------------------------------------------------------------------------
# Playing
# ---------------------------------------------------------------------------

func update(f: AudioFeatures, dt: float, h: Vector2) -> void:
	super(f, dt, h)
	if not _waved:
		_wave(rng)
	if not _deepened:
		_deepen(rng)
	if not _floored:
		_lay_floor(rng)
	var ticks := _clock.ticks(dt)
	for _i in ticks:
		_tick(_clock.dt, f)
	if scene == null or (ticks <= 0 and _kicked):
		return
	_kicked = true
	_forge.kick(_bent.run, {"now": _now()}, scene, _bent)


## What is heard, and the rings: on the surface's own clock, however often a frame asks.
func _tick(dt: float, f: AudioFeatures) -> void:
	_t += dt
	hear(f, dt)
	for i in _heights.size():
		_heights[i] = Nonlinear.flare(_heights[i], _most[i] * clampf(_silent[i] + _hears[i] * f.sample(_bands[i]), 0.0, 1.6),
			dt, _rise, _fall)
	_chop = Nonlinear.flare(_chop, 1.0 + _chop_by * _chops_by.now(), dt, 1.6, 0.7)
	_heard = Nonlinear.flare(_heard, _quickens_by.now(), dt, 3.5, 1.2)
	_since += dt
	var falls := _strikes.rises(_strikes_at)
	if falls and _since >= _gap and not _drips.is_empty():
		_since = 0.0
		var r := Running.new()
		r.drip = _drips[_next % _drips.size()]
		_next += 1
		if _running.size() >= MOST_RINGS:
			_running.remove_at(0)
		_running.append(r)
	for i in range(_running.size() - 1, -1, -1):
		_run_on(i, dt)


func _run_on(i: int, dt: float) -> void:
	var r := _running[i]
	var d := r.drip
	r.age += dt
	r.radius += d.speed * dt
	if r.age >= d.life or r.radius > _wide * 1.2:
		_running.remove_at(i)
		return
	r.turned += d.runs * d.speed * d.k * dt
	# It wears out, and what there is of it goes round a longer and longer ring.
	var left := clampf(1.0 - r.age / d.life, 0.0, 1.0)
	r.height = d.height * left * left * sqrt(d.width / maxf(r.radius, d.width))


func _now() -> Now:
	var now := Now.new()
	now.t = _t
	now.heights = _heights.duplicate()
	now.chop = _chop
	var most := 0.0
	for a in _heights:
		most += a
	for r in _running:
		var ring := WaveField.Ring.new()
		ring.at = r.drip.at
		ring.radius = r.radius
		ring.width = r.drip.width
		ring.height = r.height
		ring.k = r.drip.k
		ring.phase = r.turned - r.drip.phase
		ring.q = r.drip.q
		ring.carried = _carried
		ring.most = most
		ring.worn = _worn
		now.rings.append(ring)
	now.cell = maxf(maxf(scene.size.x, 1.0) * OVER / float(_bent.across - 1), maxf(scene.size.y, 1.0) * OVER
		/ float(_bent.down - 1))
	# Round the wheel and never the shorter way: that one turns about where the two hues are opposite.
	now.water = Color.from_hsv(GhostScene.blend_hue(_water.x, tonal.x, _tint * tonal.y), _water.y, _water.z)
	now.sky = Color.from_hsv(GhostScene.blend_hue(_sky.x, tonal.x, 1.5 * _tint * tonal.y), _sky.y, 1.0)
	now.flashes = lerpf(_quiet, _loud, _heard)
	return now


func draw(ci: CanvasItem, _u: float) -> void:
	_forge.submit(ci)
