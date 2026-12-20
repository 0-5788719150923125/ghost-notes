extends RefCounted
class_name WorldStage

## WorldStage - how every 3D world's stage is set while a format shows it ([WorldPart], and a format that stands its own world, a
## card table's), and given back as it goes.
##
## Test: tests/format/format_parts_check.gd, tests/world/desk_light_check.gd.

## The stage as every 3D world sets it: 4x MSAA; one big positional shadow atlas whose first quadrant is one slot (a
## lamp's shadow a slot of its own of a big atlas, debanded: the stage's own atlas shows a diagonal moire of a lamp's
## shadow map on a page), the second in four (2048 texels: a candle takes two, side by side, and no quadrant of one slot holds it),
## the third in sixteen (1024 texels) for the lights after them, and the last in 256 (256 texels) for a string of lights, every
## bulb's shadow its own. 8192 (128 MB): a candle's
## slot is 2048 texels, its cube drawn at half that, and the normal bias a filter needs ([ShadowFilter]) is counted in texels, so
## at 4096 every shadow is lifted twice as far off what cast it. Debanding: a candle's pool on something smooth and dark falls off
## over a few levels of 8 bits, each a ring round the flame; dithered, they are gone.
const STAGE := {"msaa_3d": Viewport.MSAA_4X, "use_debanding": true, "positional_shadow_atlas_size": 8192,
	"positional_shadow_atlas_quad_0": Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_1,
	"positional_shadow_atlas_quad_1": Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_4,
	"positional_shadow_atlas_quad_2": Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_16,
	"positional_shadow_atlas_quad_3": Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_256}
