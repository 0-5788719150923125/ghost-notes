extends RefCounted
class_name ActCue

## ActCue - a burst at a moment of an act ([Act]): where it comes from (a point by name, or [x, y, z] centimeters on the table),
## the burst's own look and settings ([Effects]' `burst`), and when - `at` how far through the act (0-1), or `every` so many
## seconds while it runs. Made once by [method Motions.sanitize_acts].

var where: Variant = null
var burst: Dictionary = {}
var has_every := false
var every := 1.0
var at := 0.0


## The cue as it is written out.
func to_dict() -> Dictionary:
	var out := {"where": where, "burst": burst.duplicate(true)}
	if has_every:
		out["every"] = every
	else:
		out["at"] = at
	return out
