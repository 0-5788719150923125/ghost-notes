extends BookLayout
class_name PanelsLayout

## PanelsLayout - a book's pages as spreads of frames, each frame a picture a part fills (a scene, a film): the layout the book's
## pages keep where a part beside them lays the pages out ([FramedScenesPart], `book_layout`), never typeset, no words. A spread
## is rolled as the reading reaches it, by a recipe of data/layouts/ ([Layout.grid]: rows down each page and frames across each
## row, the two facing pages one print style), and read a frame at a time: it settles on a few of its frames in reading order
## ([member plan], in one of the recipe's ways of reading a page) and the leaf turns once they are read. Plain data and seeded
## draws.
##
## A frame is an image of its page: `{rect, key, prompt, full, frame, page, at, radius}` - `rect` in page pixels, `frame` its
## place in the spread's reading order (the left page's frames first), `page` and `at` its page and its place there, `radius`
## its corners (px).
##
## Test: tests/format/comic_motion_check.gd, tests/format/film_clock_check.gd.

## The recipe it is rolled by (data/layouts/), and the session's seed.
var recipe := {}
var _seed := 0

## The spread open (-1 before the book opens) and its frames in reading order (each its image, above).
var spread_i := -1
var frames: Array = []
## ...and each one's place on its page (px), as a frame reads it.
var rects: Array[Rect2] = []
## The frame being read; the frames this spread settles on, in reading order, and how far through them the reading is.
var read := 0
var plan: Array = []
var step := 0
## Which frame of the spread holds footage (-1 none) and its clip ([Films]): at most one a spread, as a clip's moment is a pure
## function of the show's clock and two frames of it would show one picture twice.
var film_at := -1
var film_clip: Dictionary = {}


## A new book by recipe [param key] for session [param seed]: no spread open, nothing planned.
func open(key: String, seed: int) -> void:
	recipe = Layout.recipe(key)
	_seed = seed
	pages = []
	words = []
	cover = {}
	spread_i = -1
	frames = []
	rects = []
	read = 0
	plan = []
	step = 0
	film_at = -1
	film_clip = {}


## How many spreads the book has: the recipe's length, and always one past the spread open.
func spreads() -> int:
	return maxi(int(recipe.get("spreads", 1)), spread_i + 2)


## Whether the plan is read, so the next cut turns the leaf.
func plan_done() -> bool:
	return step + 1 >= plan.size()


## The reading moved on to the next frame of the plan.
func step_on() -> void:
	step = mini(step + 1, plan.size() - 1)
	read = int(plan[step]) if not plan.is_empty() else 0


## The leaf turned to spread [param idx] (or the book opened on it): its two pages rolled in one print style, and no plan yet
## ([method plan_spread], once its footage is chosen).
func turn(idx: int) -> void:
	spread_i = idx
	var rule: Dictionary = recipe["grid"]
	var r := RandomNumberGenerator.new()
	r.seed = hash([_seed, "panels-spread", idx])
	var style := Layout.grid_style(rule, r)
	while pages.size() < idx * 2:
		_new_page("blank")
	frames = []
	rects = []
	for side in 2:
		var pr := RandomNumberGenerator.new()
		pr.seed = hash([_seed, "panels-page", idx, side])
		var pg := {"side": side, "kind": "panels", "words": [], "images": [], "labels": [], "folio": 0}
		var boxes := Layout.grid(rule, style, pr, PAGE.y / PAGE.x)
		for k in boxes.size():
			var b: Rect2 = boxes[k]
			var rect := Rect2(b.position * PAGE.x, b.size * PAGE.x)
			var im := {"rect": rect, "key": "", "prompt": "", "full": false, "frame": frames.size(), "page": idx * 2 + side,
				"at": k,
				"radius": float(style["radius"]) * minf(rect.size.x, rect.size.y)}
			(pg["images"] as Array).append(im)
			frames.append(im)
			rects.append(rect)
		if pages.size() > idx * 2 + side:
			pages[idx * 2 + side] = pg
		else:
			pages.append(pg)
	read = 0
	plan = []
	step = 0
	film_at = -1
	film_clip = {}


## The frames the open spread settles on, in reading order, the footage's frame [param film] among them (-1 none): one from each
## of as many equal slices of the reading order as it stops (the recipe's `stops`), in one of its `ways` of reading a page -
## `read` in order, `grab` the largest frame first, `skim` a page and the other by turns - the footage first as often as
## `film_first` says. The reading starts on the first.
func plan_spread(film: int, film_of: Dictionary = {}) -> void:
	film_at = film
	film_clip = film_of
	plan = []
	step = 0
	var n := frames.size()
	if n <= 0:
		read = 0
		return
	var rule: Dictionary = recipe["plan"]
	var r := RandomNumberGenerator.new()
	r.seed = hash([_seed, "panels-plan", spread_i])
	var want := clampi(r.randi_range(int(rule["stops"][0]), int(rule["stops"][1])), 1, n)
	var way := _way(r, rule["ways"])
	var picked: Array = []
	if way == "skim":
		var side := 0 if r.randf() < 0.5 else 1
		for _k in want:
			var best := -1
			for i in n:
				if picked.has(i) or page_of(i) % 2 != side:
					continue
				if best < 0 or r.randf() < 0.4:
					best = i
			if best >= 0:
				picked.append(best)
			side = 1 - side
	else:
		var seen := {}
		for k in want:
			var lo := int(floor(float(k) * float(n) / float(want)))
			var hi := int(floor(float(k + 1) * float(n) / float(want))) - 1
			seen[clampi(r.randi_range(lo, maxi(lo, hi)), 0, n - 1)] = true
		if film_at >= 0:
			seen[film_at] = true
		for i in n:
			if seen.has(i):
				picked.append(i)
	if picked.is_empty():
		picked.append(0)
	var first := -1
	if film_at >= 0 and r.randf() < float(rule["film_first"]):
		first = film_at
	elif way == "grab":
		first = largest()
	if first >= 0:
		picked.erase(first)
		picked.push_front(first)
	while picked.size() > want:
		picked.remove_at(picked.size() - 1)
	plan = picked
	read = int(plan[0])


func _way(r: RandomNumberGenerator, ways: Dictionary) -> String:
	var total := 0.0
	for k: Variant in ways:
		total += float(ways[k])
	var pick := r.randf() * total
	for k: Variant in ways:
		pick -= float(ways[k])
		if pick <= 0.0:
			return String(k)
	return String(ways.keys()[0])


## The page frame [param i] of the open spread is on.
func page_of(i: int) -> int:
	return spread_i * 2 + (0 if i < _left_n() else 1)


func _left_n() -> int:
	return (pages[spread_i * 2]["images"] as Array).size() if spread_i >= 0 and pages.size() > spread_i * 2 else 0


## Frame [param i]'s width over height.
func aspect_of(i: int) -> float:
	var rect: Rect2 = frames[i]["rect"]
	return rect.size.x / maxf(rect.size.y, 1e-4)


## The largest frame of the spread: the one a page is designed to be looked at first.
func largest() -> int:
	var best := 0
	var most := -1.0
	for i in frames.size():
		var rect: Rect2 = frames[i]["rect"]
		if rect.get_area() > most:
			most = rect.get_area()
			best = i
	return best


## The frame whose shape is nearest [param want] (width over height): where a picture of that shape is cropped least.
func nearest_aspect(want: float) -> int:
	var best := 0
	var least := INF
	for i in frames.size():
		var err := absf(log(maxf(aspect_of(i), 0.01) / want))
		if err < least:
			least = err
			best = i
	return best
