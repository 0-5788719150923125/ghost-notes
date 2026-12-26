extends "res://tests/unit_ok_case.gd"

## [Foraging]: how the small creatures of the ground go about, on a made place of a few solids.
## Group: cities
## - None is ever in what stands, nor off its ground (control: walked with nothing told of what stands, some cross it).
## - They gather at food: far more of their time is spent at its edge than where they would be by chance.
## - One turns by stepping: where it does not step it does not turn; and it stops and goes, neither for ever.
## - No two go alike: their paces and how long they stop differ.
## - One that flies goes straight at an even speed most of the time, turns suddenly, and comes down on food.
## - One that swims goes in kicks: each a surge that slows, its legs trailed straight behind it most of the way, and it comes down
##   (control: one that flies keeps an even speed, its legs still).
## - The same number is the same walk; another number another.

const LONG := 1.0


func _init() -> void:
	var clock := Time.get_ticks_msec()
	var solid := _place()
	var ways := Foraging.walked(_ask(solid))
	print("  %d walked %d steps in %d ms" % [ways.many, ways.image.get_width(), Time.get_ticks_msec() - clock])
	var tale := _told(ways, solid)
	_ok(ways.many >= 28 and float(tale["inside"]) == 0.0 and tale["on"], "none is ever in what stands, nor off its ground")
	var blind := _ask(solid)
	blind.solid = null
	_ok(float(_told(Foraging.walked(blind), solid)["inside"]) > 0.0, "CONTROL: told of nothing that stands, some cross it")
	_ok(float(tale["fed"]) > 0.12, "they gather at food (%.2f of their time at its edge)" % float(tale["fed"]))
	_ok(tale["planted"], "one turns only as it steps")
	_ok(float(tale["going"]) > 0.25 and float(tale["going"]) < 0.85, "they stop and go (going %.2f of the time)"
		% float(tale["going"]))
	_ok(float(tale["unlike"]) > 0.12, "no two go alike (paces spread by %.2f)" % float(tale["unlike"]))
	var again := Foraging.walked(_ask(solid))
	var other := _ask(solid)
	other.seed = 6
	_ok(again.image.get_data() == ways.image.get_data() and Foraging.walked(other).image.get_data() != ways.image.get_data(),
		"the same number is the same walk, another another")
	_flies(solid)
	_swims(solid)
	if OS.get_cmdline_user_args().has("--keep"):
		ways.image.save_exr("res://dist/check_mine/ways.exr")
	quit(1 if _fails > 0 else 0)


func _place() -> Footprints:
	var out := Footprints.new(LONG * 4.0)
	for row: Array in [[10, 10, 3, 2, 0.4, 5], [-14, 6, 2, 2, 0.0, 3], [4, -16, 5, 1.2, -0.7, 2], [-9, -12, 1, 1, 0.2, 1],
			[18, -8, 1.5, 1, 1.0, 2], [0, 2, 1.2, 0.9, 0.3, 1]]:
		out.add(Vector2(row[0], row[1]), Vector2(row[2], row[3]), row[4], 0.0, row[5])
	return out


func _ask(solid: Footprints) -> Foraging.Asked:
	var out := Foraging.Asked.new()
	out.seed = 5
	out.many = 30
	out.long = LONG
	out.pace = 1.2
	out.rest = 1.5
	out.to = 60.0
	out.side = 6.0
	for z in range(-4, 4):
		for x in range(-4, 4):
			out.ground.append(Vector2(x * 6.0 + 3.0, z * 6.0 + 3.0))
	out.solid = solid
	return out


func _told(ways: Foraging.Ways, solid: Footprints) -> Dictionary:
	var inside := 0
	var on := true
	var fed := 0
	var going := 0
	var planted := true
	var paces: Array[float] = []
	var n := ways.image.get_width()
	for k in ways.many:
		var was := ways.image.get_pixel(0, k * 2)
		var stepped := ways.image.get_pixel(0, k * 2 + 1).r
		var walked := 0.0
		var steps := 0
		for i in range(1, n):
			var c := ways.image.get_pixel(i, k * 2)
			var b := ways.image.get_pixel(i, k * 2 + 1)
			var p := Vector2(c.r, c.g)
			if solid.near(p).y < LONG * 0.4:
				inside += 1
			if absf(p.x) > 24.01 or absf(p.y) > 24.01:
				on = false
			fed += int(b.b > 0.5)
			going += int(b.g > 0.2)
			if absf(c.a - was.a) > 0.02 and b.r - stepped < 0.001:
				planted = false
			if b.g > 0.2:
				walked += p.distance_to(Vector2(was.r, was.g)) * ways.rate
				steps += 1
			was = c
			stepped = b.r
		paces.append(walked / maxf(steps, 1))
	var all := float(ways.many * (n - 1))
	var mean := 0.0
	for p in paces:
		mean += p / paces.size()
	var spread := 0.0
	for p in paces:
		spread += (p - mean) * (p - mean) / paces.size()
	return {"inside": inside / all, "on": on, "fed": fed / all, "going": going / all, "planted": planted, "unlike": sqrt(spread)
		/ mean}


func _flies(solid: Footprints) -> void:
	var ask := _ask(solid)
	ask.many = 8
	ask.flies = 60.0
	ask.pace = 5.0
	var ways := Foraging.walked(ask)
	var n := ways.image.get_width()
	var air := 0
	var straight := 0
	var sudden := 0
	var landed := 0
	var through := 0
	for k in ways.many:
		for i in range(2, n):
			var up := ways.image.get_pixel(i, k * 2 + 1).g > 1.5
			var c := ways.image.get_pixel(i, k * 2)
			if not up:
				if ways.image.get_pixel(i - 1, k * 2 + 1).g > 1.5:
					landed += 1
				continue
			air += 1
			var p := Vector2(c.r, c.g)
			var on := solid.near(p)
			if on.y < 0.0 and c.b < solid.high[int(on.x)] - 0.3:
				through += 1
			var a := ways.image.get_pixel(i - 1, k * 2)
			var b := ways.image.get_pixel(i - 2, k * 2)
			var one := Vector3(c.r - a.r, c.b - a.b, c.g - a.g)
			var two := Vector3(a.r - b.r, a.b - b.b, a.g - b.g)
			if one.length() > 0.0 and two.length() > 0.0:
				var bend := one.angle_to(two)
				straight += int(bend < 0.05)
				sudden += int(bend > 0.25)
	print("  in the air %.2f, straight %.2f of that, %d sudden turns, %d landings, %.3f through" % [air / float(n * ways.many),
		straight / float(air), sudden, landed, through / float(air)])
	_ok(straight > air * 0.6 and sudden > 40, "one that flies goes straight, and turns suddenly")
	_ok(landed > ways.many, "it comes down, again and again")
	_ok(through < air * 0.01, "over what stands")


func _swims(solid: Footprints) -> void:
	var told := {}
	for kicks: bool in [true, false]:
		var ask := _ask(solid)
		ask.many = 8
		ask.flies = 14.0
		ask.pace = 0.8
		ask.stride = 2.0
		ask.kicks = kicks
		var ways := Foraging.walked(ask)
		var air := 0
		var trailed := 0
		var stepped := 0.0
		var landed := 0
		var through := 0
		var surged := 0
		for k in ways.many:
			var fast := PackedFloat32Array()
			for i in range(1, ways.image.get_width()):
				var now := ways.image.get_pixel(i, k * 2 + 1)
				var was := ways.image.get_pixel(i - 1, k * 2 + 1)
				if now.g < 1.5 or was.g < 1.5:
					landed += int(was.g > 1.5)
					continue
				var c := ways.image.get_pixel(i, k * 2)
				var a := ways.image.get_pixel(i - 1, k * 2)
				air += 1
				stepped += now.r - was.r
				trailed += int(absf(fposmod(now.r / ask.stride, 1.0) - 0.75) < 0.05)
				fast.append(Vector3(c.r - a.r, c.b - a.b, c.g - a.g).length() * ways.rate / ask.flies)
				var on := solid.near(Vector2(c.r, c.g))
				through += int(on.y < 0.0 and c.b < solid.high[int(on.x)] - 0.3)
			# (against its own usual speed: each has a pace of its own)
			fast.sort()
			for f in fast:
				surged += int(f > fast[fast.size() / 2] * 1.3)
		told[kicks] = {"trailed": trailed / float(air), "stepped": stepped, "landed": landed, "through": through / float(air),
			"surge": surged / float(air), "air": air}
		print("  kicks %s: %s" % [kicks, told[kicks]])
	var swum: Dictionary = told[true]
	var flown: Dictionary = told[false]
	_ok(float(swum["trailed"]) > 0.5, "one that swims trails its legs most of the way (%.2f)" % float(swum["trailed"]))
	_ok(float(swum["surge"]) > 0.15 and float(flown["surge"]) < 0.05,
		"it surges and glides (%.2f); control: one that flies keeps an even speed (%.2f)"
			% [float(swum["surge"]), float(flown["surge"])])
	_ok(float(swum["stepped"]) > 0.0 and is_zero_approx(float(flown["stepped"])), "its legs kick; control: a flier's are still")
	_ok(int(swum["landed"]) > 8 and float(swum["through"]) < 0.01, "it comes down, again and again, and goes over what stands")
