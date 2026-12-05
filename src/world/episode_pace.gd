extends DeskPace
class_name EpisodePace

## EpisodePace - an episode's pen at the desk ([DeskPace]), and under a book's pen as it is read ([ReadPace]): each write on its
## way ([PenPace]: never behind the voice, never past its quickest), begun as early as its way allows, done when its way is; a
## drawing done with its words.
##
## Test: tests/table/episode_desk_check.gd (the pen kept to its words), tests/format/notebook_check.gd (a book's).

## Each write's way ([method way]), as worked out for the plan and the start it was made for.
var _ways := {}


## A write is done when its way is ([method way]), its words all heard; until they are, as the desk guesses - and never
## before its way has done what the words heard so far allow. A write with no words of its own (a notebook's sketch, a mark) is
## made at its quickest, done when its ink is.
func paced_end(i: int, start: float, end: float) -> float:
	var a: Dictionary = pen._actions[i]
	if String(a["kind"]) in PenPlan.WRITES and (a.get("own", PackedInt32Array()) as PackedInt32Array).is_empty():
		return start + maxf(pen._length(i) / (PenPace.PACE_MOST if String(a["kind"]) == "draw" else PenPace.PACE_MOST_WORDS), 0.3)
	var w := way(i, start)
	return maxf(float(w["done"]), start + 0.3) if bool(w.get("whole", false)) else maxf(end, float(w["done"]))


## A write may begin as early as [constant PenPace.AHEAD_MOST] words before its own, the pen free: its way ([method way]) says
## when its ink does.
func early(i: int) -> float:
	var a: Dictionary = pen._actions[i]
	var after := int(a.get("after", 0))
	var first: Variant = pen._word_t0(after)
	var soonest: Variant = pen._word_t0(maxi(after - int(PenPace.AHEAD_MOST), 0))
	if first == INF or soonest == INF:
		return 0.0
	return maxf(pen._due(i, first) - pen._lead_of(i) - soonest, 0.0)


## ...and again once a page turned for it has moved its start.
func replanned_end(i: int, start: float, end: float) -> float:
	return pen._paced_end(i, start, end)


## How far through write [param i] its pen is at [param t]: on its way ([method way]).
func share(i: int, t: float) -> float:
	if not (pen._actions[i] as Dictionary).has("map"):
		return super(i, t)
	return PenPace.at(way(i, float(pen._plan[i]["start"])), t)


## The plan guesses a line done [constant PenPlan.AHEAD_WORDS] words before its last is said, as a letter's; where its
## pen is meanwhile is its way's ([method way]).
func ahead() -> int:
	return PenPlan.AHEAD_WORDS


## How much of write [param i] is drawn now: its way's ([method _share]) - all of it once the plan has it done and the way
## has too, so no ink is put down at once.
func written(i: int) -> float:
	if not (pen._actions[i] as Dictionary).has("map"):
		return super(i)
	return clampf(pen._share(i, pen._now), 0.0, 1.0)


## How far through write [param i]'s ink its pen is now: on its way, which a plan made again starts where the pen was
## ([method way]) - nothing to catch up.
func ink_time_now(i: int) -> float:
	if not (pen._actions[i] as Dictionary).has("map"):
		return super(i)
	return pen._length(i) * pen._share(i, pen._now)


## Write [param i]'s way from [param start] ([method PenPace.path]): its map, its own words' times as heard (INF not yet),
## the words before its first, its ink and its quickest (a line of words' or a drawing's) - and, under way when the plan was
## made again ([member PenPart._held]), from where the pen was then. Kept for the plan it was made for.
func way(i: int, start: float) -> Dictionary:
	var held: Dictionary = pen._held.get(i, {})
	var drawn := 0.0
	if held.has("u") and held.has("at"):
		start = float(held["at"])
		drawn = float(held["u"])
	var kept: Dictionary = _ways.get(i, {})
	if int(kept.get("rev", -1)) == pen.state.rev and float(kept.get("start", NAN)) == start:
		return kept["way"]
	var a: Dictionary = pen._actions[i]
	var own: PackedInt32Array = a.get("own", PackedInt32Array())
	var said: Array = []
	for k in own:
		var t0: Variant = pen._word_t0(k)
		var t1: Variant = pen._word_t1(k)
		said.append(Vector2(t0, t1) if t0 < INF and t1 < INF else Vector2(INF, INF))
	var before := PackedFloat32Array()
	var first := own[0] if not own.is_empty() else int(a.get("after", 0))
	for b in int(PenPace.AHEAD_MOST):
		before.append(pen._word_t0(first - 1 - b) if first - 1 - b >= 0 else INF)
	var got := PenPace.path(a.get("map", PackedVector2Array([Vector2.ZERO, Vector2(1.0, 1.0)])), said, before,
		pen._length(i),
		start,
		drawn, PenPace.PACE_MOST if String(a["kind"]) == "draw" else PenPace.PACE_MOST_WORDS)
	_ways[i] = {"rev": pen.state.rev, "start": start, "way": got}
	return got
