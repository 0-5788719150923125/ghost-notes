extends DeskPace
class_name EpisodePace

## EpisodePace - an episode's pen at the desk ([DeskPace]): each write on its way ([PenPace]: never behind the voice, never past
## its quickest), begun as early as its way allows, done when its way is; a drawing done with its words.
##
## Test: tests/desk/episode_desk_check.gd (the pen kept to its words).

## The episode desk this paces.
var ep: EpisodeDeskPart


func _init(d: DeskPart) -> void:
	super(d)
	ep = d.format.part_by("episode_desk") as EpisodeDeskPart


## A write is done when its way is ([method _pen_way]), its words all heard; until they are, as the desk guesses - and never
## before its way has done what the words heard so far allow.
func paced_end(i: int, start: float, end: float) -> float:
	var way := ep._pen_way(i, start)
	return maxf(float(way["done"]), start + 0.3) if bool(way.get("whole", false)) else maxf(end, float(way["done"]))


## A write may begin as early as [constant PenPace.AHEAD_MOST] words before its own, the pen free: its way ([method
## _pen_way]) says when its ink does.
func early(i: int) -> float:
	var a: Dictionary = desk._actions[i]
	var after := int(a.get("after", 0))
	var first = desk._word_t0(after)
	var soonest = desk._word_t0(maxi(after - int(PenPace.AHEAD_MOST), 0))
	if first == INF or soonest == INF:
		return 0.0
	return maxf(desk._due(i, first) - desk._lead_of(i) - soonest, 0.0)


## ...and again once a page turned for it has moved its start.
func replanned_end(i: int, start: float, end: float) -> float:
	return desk._paced_end(i, start, end)


## How far through write [param i] its pen is at [param t]: on its way ([method _pen_way]).
func share(i: int, t: float) -> float:
	if not (desk._actions[i] as Dictionary).has("map"):
		return super(i, t)
	return PenPace.at(ep._pen_way(i, float(desk._plan[i]["start"])), t)


## The plan guesses a line done [constant LetterScript.AHEAD_WORDS] words before its last is said, as a letter's; where its
## pen is meanwhile is its way's ([method _pen_way]).
func ahead() -> int:
	return LetterScript.AHEAD_WORDS


## How much of write [param i] is drawn now: its way's ([method _share]) - all of it once the plan has it done and the way
## has too, so no ink is put down at once.
func written(i: int) -> float:
	if not (desk._actions[i] as Dictionary).has("map"):
		return super(i)
	return clampf(desk._share(i, desk._now), 0.0, 1.0)


## How far through write [param i]'s ink its pen is now: on its way, which a plan made again starts where the pen was
## ([method _pen_way]) - nothing to catch up.
func ink_time_now(i: int) -> float:
	if not (desk._actions[i] as Dictionary).has("map"):
		return super(i)
	return desk._length(i) * desk._share(i, desk._now)
