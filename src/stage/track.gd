extends RefCounted
class_name Track

## Track - the timeline runner for data-driven scenes (see scenes/stage.gd).
##
## A track is a list of spans, each applying one [Actions] verb to named actors over a time window. Times
## are authored in seconds of the track's nominal design length; at runtime they scale by
## `phase_span(nominal) / nominal`, so a storyboard's `hold` and `sensitivity` compress the whole timeline
## proportionally and every event still lands. Only the keyframe clock scales; the actors' ambient life
## runs on the raw delta.
##
## Span fields (storyboard data):
##   at            - a point event, or `from` / `to` for a window (nominal seconds)
##   action        - an [Actions] registry key
##   target        - actor id, list of ids, or "all" (the default)
##   args          - the verb's config (ranges welcome)
##   ease          - linear / smooth / in / out / spike (window fraction shaping)
##   on            - optional musical cue gate: beat / movement / lull. The span arms at its start time
##                   and fires on the cue's next rising edge, so an event lands on the music
##   by            - cue backstop, seconds after arming (default 1.5): if the cue never comes, fire anyway
##   sustain       - true = after the window closes, keep applying at k = 1 for the rest of the scene
##                   instead of finishing (motion that must never park, e.g. a finale that keeps flying)
##
## All range sampling draws from per-span rngs seeded off the scene rng in declaration order: same seed,
## same show, cue jitter aside.

const MOVEMENT_THRESHOLD := 0.6      # the Director's defaults for the same cues
const LULL_THRESHOLD := 0.12
const CUE_BACKSTOP := 1.5

var nominal := 8.0
var spans: Array = []
var _beat_prev := 0.0


func _init(data: Dictionary, rng: RandomNumberGenerator) -> void:
	nominal = maxf(0.05, float(data.get("nominal", 8.0)))
	for sd: Variant in data.get("spans", []):
		if typeof(sd) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = sd
		var span := Span.new()
		span.t0 = float(d.get("at", d.get("from", 0.0)))
		span.t1 = maxf(span.t0, float(d.get("to", span.t0)))
		span.cue = String(d.get("on", ""))
		span.by = float(d.get("by", CUE_BACKSTOP))
		span.ease = ease_of(String(d.get("ease", "smooth")))
		span.sustain = bool(d.get("sustain", false))
		var child := RandomNumberGenerator.new()
		child.seed = rng.randi()
		span.action = Actions.make(String(d.get("action", "")), d.get("args", {}), child)
		var tgt: Variant = d.get("target", "all")
		if typeof(tgt) == TYPE_ARRAY:
			for t: Variant in tgt:
				span.targets.append(String(t))
		elif String(tgt) != "all":
			span.targets.append(String(tgt))
		if span.action != null:
			spans.append(span)


## Advance the timeline to scene-time [param t] (seconds since the scene began), with [param span_h] = the
## scene's phase_span(nominal): the real-seconds window the nominal timeline is scaled into.
func advance(t: float, span_h: float, stage: StageActs, f: AudioFeatures, dt: float) -> void:
	var sc := span_h / nominal
	for span: Variant in spans:
		var sp: Span = span
		if sp.done:
			continue
		var start := sp.t0 * sc
		var dur := (sp.t1 - sp.t0) * sc
		if sp.cue != "":
			if sp.fire_t < 0.0:
				if t < start:
					continue
				if _cue_fires(sp.cue, f) or t >= start + sp.by * sc:
					sp.fire_t = t
				else:
					continue
			start = sp.fire_t
		if t < start:
			continue
		var actors := _resolve(sp, stage)
		if not sp.entered:
			sp.entered = true
			sp.action.begin(stage, actors)
		var k := 1.0 if dur <= 0.0001 else clampf((t - start) / dur, 0.0, 1.0)
		sp.action.apply(stage, actors, Ease.by(sp.ease, k), f, dt)
		if k >= 1.0 and not sp.sustain:
			sp.action.finish(stage, actors)
			sp.done = true
	_beat_prev = f.beat


## True once every span has run to completion (a oneshot stage can exit on it).
func finished() -> bool:
	for span: Variant in spans:
		if not (span as Span).done:
			return false
	return true


func _cue_fires(cue: String, f: AudioFeatures) -> bool:
	match cue:
		"movement":
			return f.movement >= MOVEMENT_THRESHOLD
		"lull":
			return f.energy <= LULL_THRESHOLD
		_:
			return f.beat > 0.5 and _beat_prev <= 0.5    # beat: rising edge
	return false


func _resolve(sp: Span, stage: StageActs) -> Array:
	if sp.targets.is_empty():
		return stage.actors()
	var out := []
	for id: Variant in sp.targets:
		var a := stage.actor(String(id))
		if a != null:
			out.append(a)
	return out


## [param k] (0..1 of a span's window) shaped by the span's `ease` [param ease].
func _eased(k: float, ease: String) -> float:
	return Ease.by(ease_of(ease), k)


## The [Ease] kind a span's `ease` names: "in" and "out" quadratic, "spike" up and back down; any other name is reported and
## eased as "smooth".
static func ease_of(ease: String) -> int:
	match ease:
		"linear":
			return Ease.Kind.LINEAR
		"smooth":
			return Ease.Kind.SMOOTH
		"in":
			return Ease.Kind.IN_QUAD
		"out":
			return Ease.Kind.OUT_QUAD
		"spike":
			return Ease.Kind.SPIKE
	Ease.report(ease, "a span's ease (linear, smooth, in, out, spike)")
	return Ease.Kind.SMOOTH


class Span extends RefCounted:
	var t0 := 0.0                # nominal-seconds window
	var t1 := 0.0
	var cue := ""                # "" | beat | movement | lull
	var by := 1.5                # cue backstop (nominal seconds after arming)
	var ease: int = Ease.Kind.SMOOTH   # the Ease kind its window fraction is shaped by
	var sustain := false         # keep applying at k = 1 forever instead of finishing
	var action: Actions.Action
	var targets: Array = []      # ids; empty = all
	var entered := false
	var done := false
	var fire_t := -1.0           # real scene-time the cue landed (cue spans only)
