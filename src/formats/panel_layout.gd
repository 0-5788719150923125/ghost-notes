extends RefCounted
class_name PanelLayout

## PanelLayout - a book's pages as a comic's spreads of panels, paged by the show's cuts rather than typeset from a document: the
## layout [BookPagesPart] keeps where its row says `panels` (data/formats/comic.json).
##
## Each spread is rolled from the session seed and its index ([ComicSpread]); a cut moves the reading to the next panel of the
## spread's plan ([member plan]: the panels it settles on, in reading order) and, the plan read, the next cut turns the leaf
## ([method turn]). Which panel holds footage is asked of the page drawn with the spread ([member film_at]), before the plan,
## which always stops on it. Plain data and seeded draws: what a panel shows, how it is drawn and how it is seen are the parts'
## that read it.
##
## Test: tests/formats/comic_motion_check.gd, tests/formats/comic_camera_check.gd, tests/formats/film_clock_check.gd.

## How many panels of a spread the camera actually stops on before the leaf turns (min, max). Not all of
## them: you take in the whole spread at a glance, rest on a few moments and turn, and the panels not
## rested on are drawn the whole time and every pan across the sheet passes over them. So the spread
## samples a plan of this many panels to settle on, in reading order, and turns when the plan is done. A
## denser spread gets a slightly longer plan, never one per panel.
const FOCUS := Vector2i(3, 5)

## How a spread gets read, weighted (mostly the way a page is read, sometimes not):
##
##   read  top-left, across, down and back, across, then the other page.
##   grab  something catches the eye first - the film panel if there is one, else the biggest panel on the
##         sheet - and the reading resumes in order afterwards.
##   skim  left, right, left: a glance across the spread rather than a read of it.
##
## A bag rather than a hard rule: strict reading order every time is a machine indexing a page, and the
## deviations make it read as someone looking at a comic. Six to one, because the ping-ponging is the
## exception.
const PLAN_STYLES := {"read": 6.0, "grab": 2.0, "skim": 1.0}

## How strongly a piece of footage pulls the eye first, as a probability that it opens the spread whatever
## style was rolled: a human in a video is what people look at first. Not 1.0, since a spread that always
## opens on the film is a rule the eye learns in two pages.
const FILM_FIRST := 0.72

## How long a page turn takes, in seconds.
const TURN_TIME := 1.15

## The spread open, and its index (-1 before the book opens).
var spread: ComicSpread = null
var spread_i := -1
## The panel being read, and the Director's current.
var read := 0
## The panels this spread will settle on, in reading order (see FOCUS). [member read] is one of these, and
## [member step] is how far through the plan the reading has got.
var plan: Array = []
var step := 0
## The outgoing spread, alive only through a turn, and seconds into the turn (< 0 when none).
var prev: ComicSpread = null
var turn_t := -1.0

## Which panel of this spread holds footage, or -1 for none, and the clip it holds. At most one per spread:
## a clip's position is a pure function of the show clock (see [method Films.position_at]), so two panels
## sampling the same clip at the same instant would show the same picture twice. During a turn the
## outgoing spread's panels are already stopped, so even then only one is playing.
var film_at := -1
var film_clip: Dictionary = {}

## The show it is paged for (the seed, the clock): handed by the part that keeps it.
var feed: ShowFeed = null


## A new book: no spread, nothing planned or turning, no footage.
func reset() -> void:
	spread = null
	spread_i = -1
	plan = []
	step = 0
	read = 0
	prev = null
	turn_t = -1.0
	film_at = -1
	film_clip = {}


## Whether the plan is read, so the next cut turns the leaf.
func plan_done() -> bool:
	return step + 1 >= plan.size()


## The reading moved on to the next panel of the plan.
func step_on() -> void:
	step += 1
	read = int(plan[step])


## The leaf turned to spread [param idx] (or the book opened on it): the spread rolled, its footage chosen by [param by] (its
## `panels_film`, which sets [member film_at] and [member film_clip]: what a panel can show is the page drawn's), its plan rolled
## and the reading on its first panel. The spread before it is kept as [member prev] through the turn.
func turn(idx: int, by: Object = null) -> void:
	if idx > 0 and spread != null:
		prev = spread
		turn_t = 0.0
	spread_i = idx
	spread = ComicSpread.new(hash([feed.session_seed(), "comic-spread", idx]))
	read = 0
	film_at = -1
	film_clip = {}
	if by != null:
		by.panels_film(self)     # BEFORE the plan: _roll_plan forces the film panel into it
	_roll_plan()
	read = int(plan[0]) if not plan.is_empty() else 0
	step = 0


## Seconds on through a turn: true on the frame it ends, when the outgoing spread is let go.
func advance(delta: float) -> bool:
	if turn_t < 0.0:
		return false
	turn_t += delta
	if turn_t < TURN_TIME:
		return false
	turn_t = -1.0
	prev = null
	return true


## Which panels this spread will settle on, in reading order (see FOCUS). Sampled, spread out, and it
## always includes the film panel when there is one (footage is certainly worth stopping on).
##
## Spaced by picking one panel from each of `want` equal slices of the reading order rather than by random
## indices: a random draw of four from nine clusters and leaves a page unvisited, while one per slice
## walks the spread and the choice inside each slice keeps it from being the same panels every time.
func _roll_plan() -> void:
	plan = []
	if spread == null:
		return
	var n := spread.panels.size()
	if n <= 0:
		return
	var r := RandomNumberGenerator.new()
	r.seed = hash([feed.session_seed(), "comic-plan", spread_i])
	var want := clampi(r.randi_range(FOCUS.x, FOCUS.y), 1, n)
	var style := _pick_style(r)
	var picked: Array = []
	if style == "skim":
		# Left, right, left: alternating pages, and not sorted afterwards because the alternation is the
		# gesture (sorting would turn a glance back into a read).
		var side := 0 if r.randf() < 0.5 else 1
		for _k in want:
			var best := -1
			for i in n:
				if picked.has(i) or spread.side_of(i) != side:
					continue
				if best < 0 or r.randf() < 0.4:
					best = i
			if best >= 0:
				picked.append(best)
			side = 1 - side
	else:
		# One per slice of the reading order, so the plan walks the spread instead of clustering.
		var seen := {}
		for k in want:
			var lo := int(floor(float(k) * float(n) / float(want)))
			var hi := int(floor(float(k + 1) * float(n) / float(want))) - 1
			var at := clampi(r.randi_range(lo, maxi(lo, hi)), 0, n - 1)
			seen[at] = true
		if film_at >= 0:
			seen[film_at] = true
		for i in n:                       # READING ORDER, and each panel at most once
			if seen.has(i):
				picked.append(i)
	if picked.is_empty():
		picked.append(0)
	# What catches the eye first: the film panel by preference (see FILM_FIRST), otherwise the biggest
	# panel on the sheet (the one a page designer sized to be looked at).
	var grab := -1
	if film_at >= 0 and r.randf() < FILM_FIRST:
		grab = film_at
	elif style == "grab":
		grab = spread.largest_panel()
	if grab >= 0:
		# Erase then push, erase first so a grabber already in the plan moves to the front instead of
		# appearing twice; when it was not in the plan this adds one, so the result is trimmed back to the
		# sampled size below.
		picked.erase(grab)
		picked.push_front(grab)
	while picked.size() > want:
		picked.remove_at(picked.size() - 1)
	plan = picked


func _pick_style(r: RandomNumberGenerator) -> String:
	var total := 0.0
	for k in PLAN_STYLES:
		total += float(PLAN_STYLES[k])
	var pick := r.randf() * total
	for k in PLAN_STYLES:
		pick -= float(PLAN_STYLES[k])
		if pick <= 0.0:
			return String(k)
	return "read"
