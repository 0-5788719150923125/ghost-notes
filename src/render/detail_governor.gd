extends RefCounted
class_name DetailGovernor

## DetailGovernor - how much of a wide world is drawn while the show plays live, by what its frames cost: detail is given up
## before frames are ([StageGovernor] drops those). It says a level ([member level], 0 all of it), and what is drawn in tiers is
## drawn that much lighter ([member WorldTiers.eased]); it knows nothing of either.
##
## A frame costs whichever is more of the graphics card's time and this thread's with the renderer's ([method step]), eased. Over
## [constant HEAVY_MS] for [constant HEAVY_FOR] seconds, it goes a level lighter. A level is given back only where frames have
## cost under [constant LIGHT_MS] for [constant LIGHT_FOR] seconds, for each change is seen: a world that needs a level mostly
## keeps it. A lone long frame (something built, a page swapped) counts as [constant MOST_MS] and no more.
##
## Never asked by an export, which draws all there is.
##
## Test: tests/render/detail_governor_unit.gd.

const HEAVY_MS := 15.0
const HEAVY_FOR := 1.0
const LIGHT_MS := 6.0
const LIGHT_FOR := 15.0
const MOST_MS := 60.0

var level := 0
## What a frame costs (ms), eased.
var cost := 0.0
var _heavy := 0.0
var _light := 0.0


## A frame [param delta] seconds after the last cost [param gpu_ms] of the card and [param cpu_ms] of the processor; [param most]
## is the lightest level there is. Returns whether the level changed.
func step(gpu_ms: float, cpu_ms: float, delta: float, most: int) -> bool:
	var ms := minf(maxf(gpu_ms, cpu_ms), MOST_MS)
	cost = ms if cost <= 0.0 else lerpf(cost, ms, 1.0 - exp(-delta * 4.0))
	_heavy = _heavy + delta if cost > HEAVY_MS else 0.0
	_light = _light + delta if cost < LIGHT_MS else 0.0
	var to := clampi(level, 0, most)
	if _heavy > HEAVY_FOR:
		to = mini(level + 1, most)
	elif _light > LIGHT_FOR:
		to = maxi(level - 1, 0)
	if to == level:
		return false
	level = to
	_heavy = 0.0
	_light = 0.0
	return true


## Another world: what the last one cost is forgotten, and all of it is drawn.
func begin() -> void:
	level = 0
	cost = 0.0
	_heavy = 0.0
	_light = 0.0
