extends RefCounted
class_name Fireworks

## Fireworks - shells sent up over what stands and burst, as a pure function of show time, the number they are drawn by and their
## element's values ([constant Surroundings.FIREWORK_FIELDS]): a render, a scrub and the live show see the same sky.
##
## WHAT IS SENT UP IS DATA. A show of fireworks is a file of data/fireworks/ ([constant SCHEMA]), named by the element's Show:
## the shells it sends up and how often each, the palettes its Colors choose among, how its launches and volleys are timed and
## how a burst rises, opens and lights. Each kind of shell is a file of data/shells/ ([constant SHELL]): its stars, their flight,
## how they fly out and where its second color shows. A new shell or show is a new file.
##
## A schedule drawn across the show ([method plan]): every so often a launch of one shell, now and then two a moment apart; more
## rarely a volley - many sent up over a few seconds from a few places, its last ones together. Each shell rises from a place on
## a street (`streets`, [DistributedPart]) in the middle of what stands, slowing as it climbs, and bursts above it as one of its
## show's shells, over what stands and under a cloud deck where one hangs.
##
## A star flies from its burst under the air's drag and a gravity scaled to the shell's size, in closed form ([method flown]), so
## any moment is asked for and none is stepped to; its trail is where it was a moment before. The sprites are drawn by
## shaders/fireworks.gdshader, which works the same flights out from the shells live now ([method live]) and each shell's row
## ([method shell_rows]) - [method star_at] and [method rocket_at] are the same flights here, for what is worked out on the
## processor.
##
## Use: [method plan] once per number, values, box and streets; each frame [method live] (looking back [method span_of]), and
## [method light_of] for each shell live.
##
## Test: tests/world/fireworks_unit.gd.

## A show of fireworks (data/fireworks/): its shells, its palettes, and how its launches, volleys and bursts go.
const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What it is called on the Environment card."},
	"blurb": {"type": "text", "required": true, "blurb": "What is sent up, in a sentence a person reads."},
	"shells": {"type": "list", "required": true, "of": {"type": "record", "fields": {
		"shell": {"type": "ref", "to": "shells", "required": true, "blurb": "A kind of shell (data/shells/)."},
		"weight": {"type": "number", "required": true, "blurb": "How often it is drawn among the rest."}}},
		"blurb": "The shells it sends up, in the order the shader is told them; the first SHAPES."},
	"palettes": {"type": "map", "required": true, "of": {"type": "record", "fields": {
		"label": {"type": "text", "required": true, "blurb": "Its name on the card's Colors."},
		"colors": {"type": "list", "required": true, "of": {"type": "color"}, "blurb": "Its colors (sRGB)."}}},
		"blurb": "The colors a shell draws from, by the element's Colors; the first where it names one this has not."},
	"singles": {"type": "record", "required": true, "blurb": "Launches of a shell or two.", "fields": {
		"soonest": {"type": "seconds", "required": true, "blurb": "The soonest the first launch comes (s)."},
		"first": {"type": "fraction", "required": true,
			"blurb": "The latest the first comes after that, a share of How often."},
		"gap": {"type": "vec2", "required": true,
			"blurb": "From one launch to the next, the least and the most, shares of How often."},
		"pair": {"type": "vec2", "required": true,
			"blurb": "When a launch sends up two, the second's least and most after the first (s)."}}},
	"volleys": {"type": "record", "required": true, "blurb": "Volleys of many shells.", "fields": {
		"first": {"type": "vec2", "required": true,
			"blurb": "When the first volley comes, the least and the most, shares of Volleys."},
		"places": {"type": "vec2", "required": true,
			"blurb": "How many places a volley is sent up from, the fewest and the most."},
		"colors": {"type": "count", "required": true, "blurb": "How many of the palette's colors a volley's shells draw from."},
		"gap": {"type": "seconds", "required": true, "blurb": "The most from one of its launches to the next (s)."},
		"span": {"type": "vec2", "required": true, "blurb": "How long it lasts, the least and the most (s)."},
		"last": {"type": "count", "required": true, "blurb": "The most of its shells sent up together at its end..."},
		"last_share": {"type": "fraction", "required": true, "blurb": "...and the most as a share of its shells."},
		"spread": {"type": "fraction", "required": true,
			"blurb": "How far each launch strays after its even place, a share of the time between them."},
		"together": {"type": "seconds", "required": true, "blurb": "How close together its last ones go up (s)."},
		"between": {"type": "vec2", "required": true,
			"blurb": "From one volley's end to the next, the least and the most, shares of Volleys."}}},
	"bursts": {"type": "record", "required": true, "blurb": "How a shell rises and opens.", "fields": {
		"rise": {"type": "seconds", "required": true, "blurb": "How long a shell takes to rise..."},
		"rise_to": {"type": "meters", "required": true, "blurb": "...this high (m): higher, longer, as the root of its height."},
		"reach": {"type": "fraction", "required": true,
			"blurb": "How far from the middle of what stands shells go up, a share of its half-widths."},
		"clear": {"type": "number", "required": true,
			"blurb": "How many of its radii a burst clears what stands below it and a cloud deck above it by."},
		"drift": {"type": "share", "required": true,
			"blurb": "How far from over its site a burst may drift, a share of its radius."},
		"size": {"type": "vec2", "required": true,
			"blurb": "How much narrower and wider than the element's Size a burst opens, the least and the most (shares)."},
		"life": {"type": "vec2", "required": true,
			"blurb": "How much shorter and longer than its shell's its stars burn, the least and the most (shares)."},
		"spread": {"type": "fraction", "required": true, "blurb": "How much each star's life varies about that, either way."}}},
	"light": {"type": "record", "required": true, "blurb": "How a burst lights what stands beneath it.", "fields": {
		"flash": {"type": "seconds", "required": true, "blurb": "How long its flash takes to fall to a third (s)."},
		"afterglow": {"type": "fraction", "required": true, "blurb": "How much of its light lasts while its stars burn."},
		"energy": {"type": "number", "required": true, "blurb": "Its light at its flash."},
		"reach": {"type": "number", "required": true, "blurb": "How far it reaches: its height over the ground times this."},
		"white": {"type": "fraction", "required": true, "blurb": "How much whiter than its stars its light is."},
		"fog": {"type": "number", "required": true, "blurb": "How much it lights the air's fog."},
		"specular": {"type": "fraction", "required": true, "blurb": "Its shine on what it lights."}}}}}
## A kind of shell (data/shells/): its stars, their flight, how they fly out and where its colors show - what the shader is
## told of it ([method shell_rows]).
const SHELL := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What it is called."},
	"blurb": {"type": "text", "required": true, "blurb": "What it looks like, in a sentence a person reads."},
	"stars": {"type": "count", "required": true, "blurb": "How many stars it bursts into, at most STARS."},
	"drag": {"type": "number", "required": true, "blurb": "The air's drag on its stars (1/s)."},
	"droop": {"type": "number", "required": true, "blurb": "Its stars' gravity, its radius a second squared."},
	"life": {"type": "seconds", "required": true, "blurb": "How long its stars burn (s)."},
	"trail": {"type": "seconds", "required": true, "blurb": "The time between its trail's pieces (s): longer, a longer trail."},
	"crackle": {"type": "fraction", "default": 0.0, "blurb": "The share of its stars' life at the end they glitter out in."},
	"split": {"type": "seconds", "default": 0.0,
		"blurb": "When each of its stars splits in four, a cross of new ones (s); 0 never."},
	"burst": {"type": "choice", "options": ["ball", "ring"], "default": "ball",
		"blurb": "How its stars fly out: evenly over a ball, or round one ring tilted its own way."},
	"second": {"type": "choice", "options": ["none", "half", "trails", "split"], "default": "none",
		"blurb": "Where its second color shows: nowhere (one color), on every other star, on its trails, or on the stars it splits into."},
	"cast": {"type": "record", "default": {}, "blurb": "A color its stars burn in whatever the palette, as a willow's are gold.",
		"fields": {
		"color": {"type": "color", "required": true, "blurb": "The color."},
		"first": {"type": "fraction", "default": 1.0, "blurb": "How much of the palette's color its first color keeps."},
		"second": {"type": "fraction", "default": 1.0, "blurb": "...and its second."}}},
	"ember": {"type": "fraction", "default": 0.0, "blurb": "How far its stars dim to embers as they die."}}}
## The show an element names none of, or one there is not.
const SHOW := "festive"
## The ways a shell's stars fly out and its second color's places, as the shader numbers them.
const BURSTS := ["ball", "ring"]
const SECONDS := ["none", "half", "trails", "split"]
## The shells live at once the shader draws, and each one's sprites: its flash, its rocket, the sparks it sheds rising, and each
## star with its trail's pieces; the kinds of shell a show sends up (shaders/fireworks.gdshader's `#define`s are these).
const SLOTS := 32
const RISE := 24
const STARS := 96
const GHOSTS := 4
const SHAPES := 8
const PER := 2 + RISE + STARS * GHOSTS
## The longest from a launch to the last of its stars gone where a plan does not say (s): what [method live] looks back over.
const MAX_SPAN := 12.0
## How far ahead the schedule is drawn while the show's length is not known (s).
const HORIZON := 900.0
## A city's width where nothing stands yet (m), and how tall it is.
const WIDTH := 2.4
const TALL := 0.3
## The most shells a plan has.
const MOST_SHELLS := 3000


## One shell, the rocket that carries it up: when it is sent up and from where, when and where it bursts, its kind, number,
## size, colors and its stars' life; its kind's row and its show's.
class Rocket:
	var launch := 0.0
	var site := Vector3.ZERO
	var burst := 0.0
	var at := Vector3.ZERO
	var shape := "peony"      # its kind of shell (data/shells/)
	var form := 0             # its kind's index among its show's shells
	var number := 0.0         # 0-1, what its stars' own draws are made from
	var radius := 0.1         # m
	var color := Color.WHITE  # sRGB
	var color_2 := Color.WHITE
	var life := 2.0           # s
	var volley := false
	var look := {}            # its kind's row ([constant SHELL])
	var show := {}            # its show's row ([constant SCHEMA])

	## When the last of it is gone (s): its longest-lived star, and the trail behind it.
	func ends() -> float:
		return burst + life * (1.0 + float(show["bursts"]["spread"])) + float(look["trail"]) * float(GHOSTS)


## The show of fireworks [param values] name ([constant SCHEMA]): its file, or [constant SHOW]'s where it names none there is.
static func show_of(values: Dictionary) -> Dictionary:
	var key := String(values.get("show", SHOW))
	return Data.read("fireworks", key if Data.keys("fireworks").has(key) else SHOW, SCHEMA)


## Kind of shell [param key] ([constant SHELL]).
static func shell(key: String) -> Dictionary:
	return Data.read("shells", key, SHELL)


## The shells [param show] sends up, the first [constant SHAPES]: each `{shell, weight}`.
static func shells_of(show: Dictionary) -> Array:
	return (show["shells"] as Array).slice(0, SHAPES)


## [param fields] (the element's, [constant Surroundings.FIREWORK_FIELDS]) offering every show there is and every palette any
## has, each by its label.
static func offered(fields: Dictionary) -> Dictionary:
	var shows := Array(Data.keys("fireworks"))
	var labels := {}
	var palettes: Array = []
	var named := {}
	for k: String in shows:
		var row := Data.read("fireworks", k, SCHEMA)
		labels[k] = String(row["label"])
		for p: String in row["palettes"]:
			if not palettes.has(p):
				palettes.append(p)
				named[p] = String(row["palettes"][p]["label"])
	(fields["show"] as Dictionary)["options"] = shows
	(fields["show"] as Dictionary)["labels"] = labels
	(fields["palette"] as Dictionary)["options"] = palettes
	(fields["palette"] as Dictionary)["labels"] = named
	return fields


## The values of block [param spec]'s Fireworks in use (made safe, [method Surroundings.sanitize]) with the element's number as
## `seed`, as a place at [param scale] that says [param said] of them draws them ([method Surroundings.staged]); {} where it has
## none.
static func fireworks_of(spec: Dictionary, said := {}, scale := 0.0) -> Dictionary:
	for el: Variant in Surroundings.in_use(spec):
		if String((el as Dictionary)["kind"]) == "fireworks":
			var v := Surroundings.values_of(Surroundings.staged(el, said, scale))
			v["seed"] = int((el as Dictionary)["seed"])
			return v
	return {}


## The box what stands fills, or a city [constant WIDTH] wide at the middle where nothing does.
static func box_of(box: AABB) -> AABB:
	if box.size.x > 0.0 and box.size.z > 0.0:
		return box
	return AABB(Vector3(-WIDTH * 0.5, 0.0, -WIDTH * 0.5), Vector3(WIDTH, TALL, WIDTH))


## The places shells are sent up from: the points of [param streets] (lines along the ground, m) within [param reach] (a share of
## its half-widths, a show's `bursts.reach`) of [param box]'s middle.
static func sites_of(box: AABB, streets: Array, reach: float) -> PackedVector3Array:
	var mid := box.get_center()
	var half := Vector2(box.size.x, box.size.z) * 0.5 * reach
	var out := PackedVector3Array()
	for line: Variant in streets:
		if not (line is PackedVector3Array):
			continue
		for p: Vector3 in line:
			if absf(p.x - mid.x) <= half.x and absf(p.z - mid.z) <= half.y and is_finite(p.y):
				out.append(p)
	return out


## The shells sent up over [param box] (what stands, [method box_of]) from the points of [param streets], drawn by
## [param number] with [param values] and the show they name ([method show_of]), launched before [param until]; bursting under
## [param deck] (a cloud deck's band, empty for none). Singles and volleys are drawn apart, each in order, so a later
## [param until] only adds to the end. Sorted by launch.
static func plan(number: int, values: Dictionary, box: AABB, until: float, streets: Array = [], deck := AABB()) -> Array[Rocket]:
	var show := show_of(values)
	var b := box_of(box)
	var spots := sites_of(b, streets, float(show["bursts"]["reach"]))
	var out: Array[Rocket] = []
	var colors := _palette(values, show)
	var singles: Dictionary = show["singles"]
	var gap: Array = singles["gap"]
	var pair: Array = singles["pair"]
	var often := maxf(float(values.get("often", 11.0)), 1.0)
	var r := Roll.rng(number, "fireworks single")
	var t := float(singles["soonest"]) + r.randf() * often * float(singles["first"])
	while t < until and out.size() < MOST_SHELLS:
		out.append(_shell(r, values, show, b, deck, _site(spots, b, r, show), t, colors, false))
		if r.randf() < float(values.get("pairs", 0.3)):
			out.append(_shell(r, values, show, b, deck, _site(spots, b, r, show),
				t + r.randf_range(float(pair[0]), float(pair[1])), colors, false))
		t += often * r.randf_range(float(gap[0]), float(gap[1]))
	var volleys: Dictionary = show["volleys"]
	var first: Array = volleys["first"]
	var places_of: Array = volleys["places"]
	var spans: Array = volleys["span"]
	var between: Array = volleys["between"]
	var vr := Roll.rng(number, "fireworks volley")
	var every := maxf(float(values.get("volley_often", 80.0)), 5.0)
	var tv := every * vr.randf_range(float(first[0]), float(first[1]))
	while tv < until and out.size() < MOST_SHELLS:
		var n := maxi(1, int(values.get("volley", 14)))
		var places: Array[Vector3] = []
		for _k in vr.randi_range(int(places_of[0]), int(places_of[1])):
			places.append(_site(spots, b, vr, show))
		var some: Array = []
		for _k in int(volleys["colors"]):
			some.append(colors[vr.randi() % colors.size()])
		var span := clampf(float(n) * float(volleys["gap"]), float(spans[0]), float(spans[1]))
		var last := mini(int(volleys["last"]), int(float(n) * float(volleys["last_share"])))
		for j in n:
			var tl := tv + span * (float(j) + vr.randf() * float(volleys["spread"])) / float(n)
			if j >= n - last:
				tl = tv + span + vr.randf() * float(volleys["together"])
			var site := places[j % places.size()]
			out.append(_shell(vr, values, show, b, deck, site, tl, some, true))
		tv += span + every * vr.randf_range(float(between[0]), float(between[1]))
	out.sort_custom(func(x: Rocket, y: Rocket) -> bool: return x.launch < y.launch)
	return out


## The colors of the palette [param values] name, as [param show] has them (sRGB): its first where it has not that one.
static func palette_of(values: Dictionary, show: Dictionary = {}) -> Array:
	var palettes: Dictionary = (show if not show.is_empty() else show_of(values))["palettes"]
	var key := String(values.get("palette", ""))
	return (palettes[key] if palettes.has(key) else palettes.values()[0])["colors"]


## [method palette_of] as colors.
static func _palette(values: Dictionary, show: Dictionary) -> Array:
	return palette_of(values, show).map(func(h: String) -> Color: return Color.html(h))


## A place to send a shell up from: one of [param spots], or a point on the ground in the middle of [param box] where there are
## none.
static func _site(spots: PackedVector3Array, box: AABB, r: RandomNumberGenerator, show: Dictionary) -> Vector3:
	if not spots.is_empty():
		return spots[r.randi() % spots.size()]
	var mid := box.get_center()
	var reach := float(show["bursts"]["reach"])
	return Vector3(mid.x + r.randf_range(-0.5, 0.5) * box.size.x * reach, box.position.y,
		mid.z + r.randf_range(-0.5, 0.5) * box.size.z * reach)


## One shell sent up from [param site] at [param launch], drawn by [param r]: its kind by weight among [param show]'s, its height
## in the element's band (over [param box], under [param deck]), its size and two of [param colors].
static func _shell(r: RandomNumberGenerator, values: Dictionary, show: Dictionary, box: AABB, deck: AABB, site: Vector3,
		launch: float, colors: Array, volley: bool) -> Rocket:
	var s := Rocket.new()
	var kinds := shells_of(show)
	var total := 0.0
	for k: Dictionary in kinds:
		total += float(k["weight"])
	var w := r.randf() * total
	for i in kinds.size():
		w -= float((kinds[i] as Dictionary)["weight"])
		s.form = i
		if w <= 0.0:
			break
	s.shape = String((kinds[s.form] as Dictionary)["shell"])
	s.look = shell(s.shape)
	s.show = show
	var bursts: Dictionary = show["bursts"]
	var size: Array = bursts["size"]
	var lives: Array = bursts["life"]
	var clear := float(bursts["clear"])
	s.number = r.randf()
	s.radius = maxf(float(values.get("size", 26.0)) * 0.005, 0.005) * r.randf_range(float(size[0]), float(size[1]))
	var lo := float(values.get("low", 55.0)) * 0.01
	var hi := float(values.get("high", 85.0)) * 0.01
	var y := site.y + r.randf_range(minf(lo, hi), maxf(lo, hi))
	y = maxf(y, box.end.y + s.radius * clear)
	if deck.has_volume():
		y = minf(y, deck.position.y - s.radius * clear)
	var a := r.randf() * TAU
	var d := sqrt(r.randf()) * s.radius * float(bursts["drift"])
	s.at = Vector3(site.x + cos(a) * d, y, site.z + sin(a) * d)
	s.site = site
	s.launch = launch
	s.burst = launch + float(bursts["rise"]) * sqrt(maxf(y - site.y, 0.02) / float(bursts["rise_to"]))
	s.life = float(s.look["life"]) * r.randf_range(float(lives[0]), float(lives[1]))
	var c1: Color = colors[r.randi() % colors.size()]
	var c2: Color = colors[r.randi() % colors.size()]
	if colors.size() > 1 and c2 == c1:
		c2 = colors[(colors.find(c1) + 1) % colors.size()]
	var both := colored(s.look, c1, c2)
	s.color = both[0]
	s.color_2 = both[1]
	s.volley = volley
	return s


## The two colors a shell of kind [param look] burns in, drawn as [param c1] and [param c2] from the palette: each mixed toward
## its `cast` as much as it says, the second the first where it shows none.
static func colored(look: Dictionary, c1: Color, c2: Color) -> Array[Color]:
	var cast: Dictionary = look["cast"]
	var metal := Color.html(String(cast["color"])) if cast.has("color") else Color.WHITE
	if cast.has("color") and float(cast.get("first", 1.0)) < 1.0:
		c1 = metal.lerp(c1, float(cast["first"]))
	if String(look["second"]) == "none":
		c2 = c1
	elif cast.has("color") and float(cast.get("second", 1.0)) < 1.0:
		c2 = metal.lerp(c2, float(cast["second"]))
	return [c1, c2]


## The longest any shell of [param plan] lasts from its launch to the last of it gone (s): what [method live] looks back over.
static func span_of(plan: Array[Rocket]) -> float:
	var most := 0.0
	for s in plan:
		most = maxf(most, s.ends() - s.launch)
	return most


## The shells of [param plan] live at show time [param t]: sent up and not yet gone, each gone before the show ends
## ([param length]; 0 not known), none lasting longer than [param span] ([method span_of]). The latest [constant SLOTS] where
## more are.
static func live(plan: Array[Rocket], t: float, length := 0.0, span := MAX_SPAN) -> Array[Rocket]:
	var out: Array[Rocket] = []
	var lo := 0
	var hi := plan.size()
	while lo < hi:
		var mid := (lo + hi) / 2
		if plan[mid].launch < t - span:
			lo = mid + 1
		else:
			hi = mid
	for i in range(lo, plan.size()):
		var s := plan[i]
		if s.launch > t:
			break
		var gone := s.ends()
		if t >= gone or (length > 0.0 and gone > length):
			continue
		out.append(s)
	if out.size() > SLOTS:
		var latest: Array[Rocket] = []
		latest.assign(out.slice(out.size() - SLOTS))
		return latest
	return out


## How much shell [param s] lights what is round it at show time [param t], 0 to 1: its flash as it bursts, falling quickly, and
## what its stars give while they burn; none before it bursts and once they are out.
static func light_of(s: Rocket, t: float) -> float:
	var age := t - s.burst
	if age < 0.0 or age >= s.life:
		return 0.0
	var light: Dictionary = s.show["light"]
	var after := float(light["afterglow"])
	return (1.0 - after) * exp(-age / float(light["flash"])) + after * (1.0 - smoothstep(0.0, s.life, age))


# --- flights (shaders/fireworks.gdshader works the same out) ---------------------------------------------------------

## Where a thing thrown from [param p0] at [param v0] is [param age] seconds later, slowed by drag [param drag] (1/s) and pulled
## down by [param gravity] (m/s2): linear drag in closed form.
static func flown(p0: Vector3, v0: Vector3, age: float, drag: float, gravity: float) -> Vector3:
	var k := maxf(drag, 0.001)
	var e := exp(-k * age)
	var a := (1.0 - e) / k
	return p0 + v0 * a - Vector3(0.0, gravity, 0.0) * (age - a) / k


## Its velocity then (m/s).
static func flown_velocity(v0: Vector3, age: float, drag: float, gravity: float) -> Vector3:
	var k := maxf(drag, 0.001)
	var e := exp(-k * age)
	return v0 * e - Vector3(0.0, gravity, 0.0) * (1.0 - e) / k


## Where shell [param s]'s rocket is [param tau] seconds after it was sent up: from its site to where it bursts, slowing as it
## climbs, swaying a little.
static func rocket_at(s: Rocket, tau: float) -> Vector3:
	var rise := maxf(s.burst - s.launch, 0.05)
	var u := clampf(tau / rise, 0.0, 1.0)
	var up := 1.0 - (1.0 - u) * (1.0 - u)
	var n := s.number * 100.0
	var sway := 0.012 * u * (1.0 - u)
	return Vector3(lerpf(s.site.x, s.at.x, u) + sin(tau * 9.0 + n) * sway, lerpf(s.site.y, s.at.y, up),
		lerpf(s.site.z, s.at.z, u) + cos(tau * 7.0 + n * 1.3) * sway)


## How many stars shell [param s] bursts into.
static func stars_of(s: Rocket) -> int:
	return mini(int(s.look["stars"]), STARS)


## Where star [param i] of shell [param s] is [param age] seconds after it burst: one of four its parent splits into where its
## kind splits.
static func star_at(s: Rocket, i: int, age: float) -> Vector3:
	var row := s.look
	var k := float(row["drag"])
	var g := float(row["droop"]) * s.radius
	var n := float(stars_of(s))
	var fi := float(i)
	var split := float(row["split"])
	if split > 0.0:
		var p := floorf(fi / 4.0)
		var c := fi - p * 4.0
		var d := _sphere(p, n / 4.0, s.number)
		var v0 := d * s.radius * k * 0.95
		if age < split:
			return flown(s.at, v0, age, k, g)
		var ps := flown(s.at, v0, split, k, g)
		var vs := flown_velocity(v0, split, k, g)
		var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
		var w := d.cross(u)
		var a := c * PI * 0.5 + s.number * TAU
		return flown(ps, vs * 0.5 + (u * cos(a) + w * sin(a)) * s.radius * k * 0.55, age - split, k, g)
	var dir := _ring(fi, n, s.number) if String(row["burst"]) == "ring" else _sphere(fi, n, s.number)
	var speed := s.radius * k * lerpf(0.9, 1.04, _h(fi * 3.1 + s.number * 17.0))
	return flown(s.at, dir * speed, age, k, g)


## A number in [0, 1] from [param x], as the shader draws one (`h1`, in whole numbers: shaders/whole_hash.gdshaderinc).
static func _h(x: float) -> float:
	return Lights._cell(floori(x * 4096.0), 0, 2246822519)


## Way [param i] of [param n] spread evenly over a ball (a Fibonacci spiral, turned by [param number]), a little uneven.
static func _sphere(i: float, n: float, number: float) -> Vector3:
	var z := 1.0 - 2.0 * (i + 0.5) / n
	var r := sqrt(maxf(0.0, 1.0 - z * z))
	var phi := i * 2.39996323 + number * TAU
	var d := Vector3(r * cos(phi), z, r * sin(phi))
	d += (Vector3(_h(i + number * 91.0), _h(i * 1.7 + number * 53.0), _h(i * 2.3 + number * 37.0)) - Vector3.ONE * 0.5) * 0.16
	return d.normalized()


## Way [param i] of [param n] round a ring tilted as [param number] draws it.
static func _ring(i: float, n: float, number: float) -> Vector3:
	var tilt := (_h(number * 13.0) - 0.5) * 1.6
	var turn := _h(number * 29.0) * TAU
	var nrm := Vector3(sin(tilt) * cos(turn), cos(tilt), sin(tilt) * sin(turn))
	var u := nrm.cross(Vector3.RIGHT if absf(nrm.x) < 0.9 else Vector3.BACK).normalized()
	var w := nrm.cross(u)
	var a := TAU * (i + 0.5) / n + number * TAU
	return u * cos(a) + w * sin(a)


## Each of [param show]'s shells as the shader is told them, in its order, [constant SHAPES] rows each: its flight (drag, droop,
## trail, crackle); its stars, split, way of bursting and second color's place ([constant BURSTS], [constant SECONDS]); and how
## far it dims to embers.
static func shell_rows(show: Dictionary) -> Array[PackedVector4Array]:
	var flight := PackedVector4Array()
	var stars := PackedVector4Array()
	var look := PackedVector4Array()
	flight.resize(SHAPES)
	stars.resize(SHAPES)
	look.resize(SHAPES)
	var kinds := shells_of(show)
	for i in kinds.size():
		var row := shell(String((kinds[i] as Dictionary)["shell"]))
		flight[i] = Vector4(float(row["drag"]), float(row["droop"]), float(row["trail"]), float(row["crackle"]))
		stars[i] = Vector4(float(mini(int(row["stars"]), STARS)), float(row["split"]), float(BURSTS.find(String(row["burst"]))),
			float(SECONDS.find(String(row["second"]))))
		look[i] = Vector4(float(row["ember"]), 0.0, 0.0, 0.0)
	return [flight, stars, look]
