extends RefCounted
class_name OpensShuts

## OpensShuts - a thing shown shut, opened before a show's first word and shut again after its last: a book's cover, a laptop's
## lid, a curtain. It opens over `opening` seconds and has lain open `ready` seconds at the first word ([method opens_at]), so the
## voice rests that long for it ([method rest]). It shuts as the show's outro hold begins ([method shuts_at]) - sooner where the
## hold is too short for it, never before `after` seconds past the last word, quicker where there is no room ([method shuts_in]) -
## and has lain shut `shut_hold` seconds as the picture starts to fade ([constant ShowFeed.END_FADE]).
##
## Its numbers are a row ([constant SCHEMA]). Pure. Test: tests/format/opens_shuts_unit.gd.

const SCHEMA := {"type": "record", "fields": {
	"opening": {"label": "Opening", "type": "seconds", "default": 4.2, "blurb": "How long it takes to open."},
	"ready": {"label": "Ready", "type": "seconds", "default": 0.8, "blurb": "How long it has lain open at the first word."},
	"after": {"label": "After the words", "type": "seconds", "default": 0.6,
		"blurb": "It shuts no sooner than this after the last word."},
	"closing": {"label": "Closing", "type": "seconds", "default": 4.5,
		"blurb": "How long it takes to shut, where there is room."},
	"closing_least": {"label": "Quickest close", "type": "seconds", "default": 1.5, "blurb": "It never shuts quicker than this."},
	"shut_hold": {"label": "Held shut", "type": "seconds", "default": 0.3,
		"blurb": "It lies shut this long before the picture fades."}}}

var opening := 0.0
var ready := 0.0
var after := 0.0
var closing := 0.0
var closing_least := 0.0
var shut_hold := 0.0


func _init(row: Dictionary = {}) -> void:
	var r: Dictionary = Schema.filled(row, SCHEMA)
	opening = float(r["opening"])
	ready = float(r["ready"])
	after = float(r["after"])
	closing = float(r["closing"])
	closing_least = float(r["closing_least"])
	shut_hold = float(r["shut_hold"])


## Smoothly from 0 to 1 over [param secs] from [param start], at [param t].
static func eased(t: float, start: float, secs: float) -> float:
	return smoothstep(0.0, 1.0, clampf((t - start) / maxf(secs, 0.01), 0.0, 1.0))


## How long the voice rests before its first word for it.
func rest() -> float:
	return opening + ready


## When it starts to open, the first word said at [param first].
func opens_at(first: float) -> float:
	return first - ready - opening


## When it starts to shut in a show [param length] long whose last word ends at [param done] and whose outro hold is [param
## outro].
func shuts_at(length: float, done: float, outro: float) -> float:
	return maxf(minf(length - outro, length - ShowFeed.END_FADE - shut_hold - closing), done + after)


## How long it takes to shut from [param start].
func shuts_in(length: float, start: float) -> float:
	return clampf(length - ShowFeed.END_FADE - shut_hold - start, closing_least, closing)


## How far open it is at [param t], 0 to 1, having started to open at [param opened]; a show of no known [param length] never
## shuts.
func open_at(t: float, opened: float, length: float, done: float, outro: float) -> float:
	var up := eased(t, opened, opening)
	if length <= 0.0:
		return up
	var start := shuts_at(length, done, outro)
	return up * (1.0 - eased(t, start, shuts_in(length, start)))


## How bright the picture is at [param t]: lit until it has shut, then out over the show's last seconds; [param bookend] where the
## show's length is not known.
static func light(t: float, length: float, bookend: float) -> float:
	return bookend if length <= 0.0 else clampf((length - t) / ShowFeed.END_FADE, 0.0, 1.0)
