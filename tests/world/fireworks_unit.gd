extends "res://tests/unit_ok_case.gd"

## Fireworks over a city (src/world/fireworks.gd, src/world/fireworks_part.gd, shaders/fireworks.gdshader): a unit of
## tests/world/world_units_check.gd (`-- --only=fireworks_unit`)
##
## - TODAY'S SHOW IS AS IT WAS: the festive show (data/fireworks/festive.json) sends up, for a pinned number and element, the
##   same shells at the same times, of the same kinds, bursting in the same places in the same colors (control: told another
##   palette or another How often, they differ from the pins).
## - What is sent up is read from data: every kind a show names is a shell there is, the shader is told each in the show's order,
##   and a show it names none of is the festive one (control: an unknown show is not offered).
## - Pure: the same number, values, box and streets send up the same shells, a later horizon only adding to the end (control:
##   another number sends up others).
## - Sparse: single launches about as often as How often says, a shell or two in the air between volleys, volleys rarer than
##   launches, never more live than the shader has slots (control: told volleys far oftener than launches, they are not rarer).
## - Every shape is drawn across a long show (control: in its first half minute, not every one).
## - Each burst is over its site, within its drift, in its band over the ground and over what stands; under a cloud deck where one
##   hangs (control: with no deck, some burst higher than that deck's floor).
## - Sites are points of the streets in the middle of what stands (control: with no streets, none is a street's point).
## - A star's flight: drag and gravity in closed form agree with the flight stepped finely (control: stepped with another drag,
##   they disagree); every star of every shape is finite and stays within reach of its burst while it burns (control: long past
##   its life it has fallen out of reach); the top star rises and then falls (control: with no gravity it never falls).
## - Nothing is live outside its lifetime, and everything in its lifetime is; a burst lights only from its flash to its stars'
##   end (control: just after its flash it lights brightly). A shell that would not be gone before the show ends is never live
##   (control: with the length not known, some is). Looking back only as long as the plan's longest shell lasts finds the same
##   shells (control: looking back a second less loses some).
## - The shader's slots and sprites are Fireworks' (control: another number is not in it).
## - The Environment's Fireworks are read with their number, every Colors choice a palette of a show (control: a block with none
##   gives none; an unknown palette is none, and draws the show's first).

const BOX := AABB(Vector3(-1.2, 0.0, -1.2), Vector3(2.4, 0.3, 2.4))
const SEED := 671212
const LONG := 2400.0
const SHADER := "res://shaders/fireworks.gdshader"
## Shells of the plan for [constant SEED] and the element numbered 4: its index -> [launch (s), its kind, its burst (s), its
## colors, a volley's, where it bursts (m)].
const PINS := {
	0: [7.526514, "chrysanthemum", 9.341506, "ff9f3a", "ffca6a", false, Vector3(-0.646816, 0.638764, 0.016489)],
	1: [18.894171, "crossette", 20.897741, "ffd27a", "fff1c9", false, Vector3(0.411923, 0.778395, -0.057818)],
	7: [37.181331, "peony", 39.095868, "ffb347", "ffd27a", true, Vector3(-0.161639, 0.710753, -0.038018)],
	60: [267.047399, "chrysanthemum", 268.857528, "ff9f3a", "ffca6a", false, Vector3(0.366102, 0.635345, -0.439013)],
	211: [866.137702, "chrysanthemum", 868.093168, "ffb347", "ffba51", true, Vector3(-0.555051, 0.741466, 0.481175)],
	400: [1694.283689, "chrysanthemum", 1696.26757, "ffb347", "ffba51", true, Vector3(0.16191, 0.763171, 0.46815)],
	572: [2391.274178, "willow", 2393.071932, "ffcd76", "ffcd76", true, Vector3(-0.25939, 0.626688, -0.472245)],
}
## How many shells that plan sends up.
const PINNED := 573


func _init() -> void:
	var values := Surroundings.values_of(Surroundings.element({"kind": "fireworks", "seed": 4, "low": 51.0, "high": 78.0,
		"size": 22.5}))
	var streets := _streets()
	var plan := Fireworks.plan(SEED, values, BOX, LONG, streets)
	_pinned(values, streets, plan)
	_data(plan)
	_pure(values, streets, plan)
	_sparse(values, streets, plan)
	_shapes(plan)
	_heights(values, streets, plan)
	_sites(values, streets, plan)
	_flight(plan)
	_lifetime(plan)
	_shader()
	_read()
	quit(1 if _fails > 0 else 0)


## Streets across the box, as [DistributedPart] answers them: lines along the ground, a point every 10 cm.
func _streets() -> Array:
	var out: Array = []
	for z in [-1.0, -0.5, 0.0, 0.5, 1.0]:
		var line := PackedVector3Array()
		var x := -1.2
		while x <= 1.2:
			line.append(Vector3(x, 0.0, z))
			x += 0.1
		out.append(line)
	return out


## The shells of [param plan] that are not as [constant PINS] has them, a line each.
func _unpinned(plan: Array[Fireworks.Rocket]) -> Array:
	var bad: Array = []
	if plan.size() != PINNED:
		bad.append("%d shells, not %d" % [plan.size(), PINNED])
	for i: int in PINS:
		if i >= plan.size():
			bad.append("no shell %d" % i)
			continue
		var s := plan[i]
		var p: Array = PINS[i]
		if absf(s.launch - float(p[0])) > 1e-5 or s.shape != p[1] or absf(s.burst - float(p[2])) > 1e-5 \
				or s.color.to_html(false) != p[3] or s.color_2.to_html(false) != p[4] or s.volley != p[5] \
				or s.at.distance_to(p[6]) > 1e-5:
			bad.append("%d: %.6f %s %.6f %s/%s %s" % [i, s.launch, s.shape, s.burst, s.color.to_html(false),
				s.color_2.to_html(false), str(s.at)])
	return bad


func _pinned(values: Dictionary, streets: Array, plan: Array[Fireworks.Rocket]) -> void:
	var bad := _unpinned(plan)
	_ok(bad.is_empty(),
		"today's show is as it was: %d shells, those pinned sent up when and where they were, of the same kinds and colors (%s)"
		% [plan.size(), str(bad.slice(0, 3))])
	var other := values.duplicate()
	other["palette"] = "neon"
	var sooner := values.duplicate()
	sooner["often"] = float(values["often"]) - 1.0
	_ok(not _unpinned(Fireworks.plan(SEED, other, BOX, LONG, streets)).is_empty()
		and not _unpinned(Fireworks.plan(SEED, sooner, BOX, LONG, streets)).is_empty(),
		"the control: told another palette or another How often, they differ from the pins")


func _data(plan: Array[Fireworks.Rocket]) -> void:
	var show := Fireworks.show_of({})
	var kinds := Fireworks.shells_of(show)
	var known := kinds.all(func(k: Dictionary) -> bool: return Data.keys("shells").has(String(k["shell"])))
	var rows := Fireworks.shell_rows(show)
	var told := rows.size() == 3 and rows.all(func(r: PackedVector4Array) -> bool: return r.size() == Fireworks.SHAPES)
	for i in kinds.size():
		var row := Fireworks.shell(String((kinds[i] as Dictionary)["shell"]))
		told = told and is_equal_approx(rows[0][i].x, float(row["drag"])) and is_equal_approx(rows[1][i].x, float(row["stars"])) \
			and is_equal_approx(rows[1][i].y, float(row["split"])) and is_equal_approx(rows[2][i].x, float(row["ember"]))
	var forms := plan.all(func(s: Fireworks.Rocket) -> bool: return String((kinds[s.form] as Dictionary)["shell"]) == s.shape)
	_ok(known and told and forms and Fireworks.show_of({"show": "no such"}) == show and Fireworks.SHOW == "festive",
		"every kind of shell the festive show names is a shell there is, told the shader in its order; a show there is not is the festive one")
	var fields := Surroundings.fields_of("fireworks")
	_ok(not ((fields["show"] as Dictionary)["options"] as Array).has("no such")
		and ((fields["show"] as Dictionary)["options"] as Array).has("festive"), "the control: an unknown show is not offered")


## What a shell is, to compare.
func _key(s: Fireworks.Rocket) -> Array:
	return [snappedf(s.launch, 0.0001), s.site, s.at, s.shape, s.number, s.radius, s.color, s.color_2, s.life, s.volley]


func _pure(values: Dictionary, streets: Array, plan: Array[Fireworks.Rocket]) -> void:
	var again := Fireworks.plan(SEED, values, BOX, LONG, streets)
	var short := Fireworks.plan(SEED, values, BOX, 600.0, streets)
	var other := Fireworks.plan(SEED + 1, values, BOX, LONG, streets)
	_ok(plan.map(_key) == again.map(_key), "the same number, values, box and streets send up the same shells")
	var before := plan.filter(func(s: Fireworks.Rocket) -> bool: return s.launch < 590.0).map(_key)
	var short_before := short.filter(func(s: Fireworks.Rocket) -> bool: return s.launch < 590.0).map(_key)
	_ok(before == short_before and not before.is_empty(), "a later horizon only adds to the end (%d shells before 590 s)"
		% before.size())
	_ok(plan.map(_key) != other.map(_key), "the control: another number sends up others")


## Single launches and volleys in [param plan]: `[launch times of singles (a pair once), volley starts]`.
func _launches(plan: Array[Fireworks.Rocket]) -> Array:
	var singles: Array[float] = []
	var volleys: Array[float] = []
	var last_volley := -INF
	for s in plan:
		if s.volley:
			if s.launch - last_volley > 10.0:
				volleys.append(s.launch)
			last_volley = s.launch
		elif singles.is_empty() or s.launch - singles[singles.size() - 1] > 1.0:
			singles.append(s.launch)
	return [singles, volleys]


func _sparse(values: Dictionary, streets: Array, plan: Array[Fireworks.Rocket]) -> void:
	var got := _launches(plan)
	var singles: Array[float] = got[0]
	var volleys: Array[float] = got[1]
	var gap := (singles[singles.size() - 1] - singles[0]) / float(singles.size() - 1)
	var often := float(values["often"])
	_ok(gap > often * 0.7 and gap < often * 1.4, "single launches about every %.1f s, as How often says (%.1f s)" % [gap, often])
	var most := 0
	var between := 0.0
	var samples := 0
	var t := 0.0
	while t < 1200.0:
		var live := Fireworks.live(plan, t)
		most = maxi(most, live.size())
		if not live.any(func(s: Fireworks.Rocket) -> bool: return s.volley):
			between += float(live.size())
			samples += 1
		t += 0.25
	_ok(between / float(samples) < 1.5, "between volleys a shell or two in the air at most, on the whole (%.2f)"
		% (between / float(samples)))
	_ok(volleys.size() * 4 < singles.size() and volleys.size() >= 10,
		"volleys are far rarer than launches (%d volleys, %d launches)" % [volleys.size(), singles.size()])
	_ok(most <= Fireworks.SLOTS and most >= int(values["volley"]),
		"a volley's shells are all live at once, never more than the shader's slots (%d of %d)" % [most, Fireworks.SLOTS])
	var told := values.duplicate()
	told["often"] = 200.0
	told["volley_often"] = 20.0
	var swapped := _launches(Fireworks.plan(SEED, told, BOX, LONG, streets))
	_ok(not ((swapped[1] as Array).size() * 4 < (swapped[0] as Array).size()),
		"the control: told volleys far oftener than launches, volleys are not rarer (%d volleys, %d launches)"
		% [(swapped[1] as Array).size(), (swapped[0] as Array).size()])


func _shapes(plan: Array[Fireworks.Rocket]) -> void:
	var seen := {}
	var early := {}
	for s in plan:
		seen[s.shape] = true
		if s.launch < 30.0:
			early[s.shape] = true
	var kinds := Fireworks.shells_of(Fireworks.show_of({})).size()
	_ok(seen.size() == kinds, "every kind of shell is drawn across a long show (%s)" % str(seen.keys()))
	_ok(early.size() < kinds, "the control: in its first half minute, not every one (%s)" % str(early.keys()))


func _heights(values: Dictionary, streets: Array, plan: Array[Fireworks.Rocket]) -> void:
	var lo := float(values["low"]) * 0.01
	var hi := float(values["high"]) * 0.01
	var over := true
	var band := true
	var clear := true
	for s in plan:
		var off := Vector2(s.at.x - s.site.x, s.at.z - s.site.z).length()
		var bursts: Dictionary = s.show["bursts"]
		over = over and off <= s.radius * float(bursts["drift"]) + 1e-5 and s.at.y > s.site.y
		var h := s.at.y - s.site.y
		band = band and h >= lo - 1e-5 and h <= hi + 1e-5
		clear = clear and s.at.y >= BOX.end.y + s.radius * float(bursts["clear"]) - 1e-5
	_ok(over, "each burst is over its site, within its drift")
	_ok(band, "each burst is in its band over the ground (%.2f-%.2f m)" % [lo, hi])
	_ok(clear, "each burst clears what stands by more than its radius")
	var deck := AABB(Vector3(-1.5, 0.7, -1.5), Vector3(3.0, 0.5, 3.0))
	var decked := Fireworks.plan(SEED, values, BOX, LONG, streets, deck)
	_ok(decked.all(func(s: Fireworks.Rocket) -> bool:
		return s.at.y <= deck.position.y - s.radius * float(s.show["bursts"]["clear"]) + 1e-5),
		"under a cloud deck, every burst is under its floor")
	_ok(plan.any(func(s: Fireworks.Rocket) -> bool: return s.at.y > deck.position.y),
		"the control: with no deck, some burst higher than that deck's floor")


func _sites(values: Dictionary, streets: Array, plan: Array[Fireworks.Rocket]) -> void:
	var points := {}
	for line: PackedVector3Array in streets:
		for p in line:
			points[p] = true
	var half := Vector2(BOX.size.x, BOX.size.z) * 0.5 * float(plan[0].show["bursts"]["reach"])
	_ok(plan.all(func(s: Fireworks.Rocket) -> bool: return (points.has(s.site) and absf(s.site.x) <= half.x + 1e-5
		and absf(s.site.z) <= half.y + 1e-5)), "every site is a street's point in the middle of what stands")
	var bare := Fireworks.plan(SEED, values, BOX, 600.0, [])
	_ok(not bare.is_empty() and bare.all(func(s: Fireworks.Rocket) -> bool: return (not points.has(s.site)
		and absf(s.site.x) <= half.x + 1e-5)),
		"the control: with no streets, none is a street's point (each still in the middle)")


func _flight(plan: Array[Fireworks.Rocket]) -> void:
	# the closed form against the flight stepped finely
	var p0 := Vector3(0.0, 0.8, 0.0)
	var v0 := Vector3(0.2, 0.3, -0.1)
	var k := 2.0
	var g := 0.06
	var stepped := func(drag: float) -> Vector3:
		var p := p0
		var v := v0
		var dt := 0.0005
		for _i in 4000:
			v += (-drag * v - Vector3(0.0, g, 0.0)) * dt
			p += v * dt
		return p
	var closed := Fireworks.flown(p0, v0, 2.0, k, g)
	var miss := closed.distance_to(stepped.call(k))
	_ok(miss < 1e-3, "drag and gravity in closed form agree with the flight stepped finely (%.5f m off)" % miss)
	_ok(closed.distance_to(stepped.call(k * 1.3)) > 1e-2, "the control: stepped with another drag, they disagree")
	# every star of every shape
	var finite := true
	var reach := true
	var far := 0.0
	var falls := true
	var shapes := {}
	for s in plan:
		if shapes.has(s.shape):
			continue
		shapes[s.shape] = true
		for i in Fireworks.stars_of(s):
			var age := 0.0
			while age < s.life * (1.0 + float(s.show["bursts"]["spread"])):
				var p := Fireworks.star_at(s, i, age)
				finite = finite and p.is_finite()
				var d := p.distance_to(s.at) / s.radius
				far = maxf(far, d)
				reach = reach and d < 3.0
				age += 0.1
		# the top star (thrown straight up) rises, then falls under gravity
		var top := 0
		var top_y := -INF
		for i in Fireworks.stars_of(s):
			var y := Fireworks.star_at(s, i, 0.3).y
			if y > top_y:
				top_y = y
				top = i
		var peak := -INF
		for j in 40:
			peak = maxf(peak, Fireworks.star_at(s, top, s.life * float(j) / 40.0).y)
		falls = falls and Fireworks.star_at(s, top, s.life).y < peak - s.radius * 0.05
	_ok(finite, "every star of every shape is finite")
	_ok(reach, "every star stays within reach of its burst (the farthest %.2f of its radius)" % far)
	var willow: Fireworks.Rocket = plan.filter(func(s: Fireworks.Rocket) -> bool: return s.shape == "willow")[0]
	_ok(Fireworks.star_at(willow, 0, willow.life * 4.0).distance_to(willow.at) > willow.radius * 3.0,
		"the control: a willow's star asked for long past its life has fallen out of reach")
	_ok(falls, "every shape's top star rises and then falls under gravity")
	var none := true
	var last := -INF
	for j in 41:
		var y := Fireworks.flown(Vector3.ZERO, Vector3(0.0, 0.3, 0.0), 4.0 * float(j) / 40.0, 2.0, 0.0).y
		none = none and y >= last - 1e-6
		last = y
	_ok(none, "the control: with no gravity a star thrown up never falls")


func _lifetime(plan: Array[Fireworks.Rocket]) -> void:
	var inside := true
	var whole := true
	var ever := false
	var t := 0.0
	while t < 600.0:
		var live := Fireworks.live(plan, t)
		ever = ever or not live.is_empty()
		inside = inside and live.all(func(s: Fireworks.Rocket) -> bool: return s.launch <= t and t < s.ends())
		var should := plan.filter(func(s: Fireworks.Rocket) -> bool: return s.launch <= t and t < s.ends()).size()
		whole = whole and live.size() == mini(should, Fireworks.SLOTS)
		t += 0.1
	_ok(inside, "nothing is live outside its lifetime")
	_ok(whole and ever, "everything in its lifetime is live")
	var dark := true
	for s in plan:
		dark = dark and Fireworks.light_of(s, s.burst - 0.01) == 0.0 and Fireworks.light_of(s, s.burst + s.life + 1e-3) == 0.0 \
			and Fireworks.light_of(s, s.launch) == 0.0
	_ok(dark, "a burst lights nothing before it bursts or once its stars are out")
	_ok(Fireworks.light_of(plan[0], plan[0].burst + 0.01) > 0.9, "the control: just after its flash it lights brightly")
	# (a show that ends just after a burst: that shell would not be gone by then)
	var cut: Fireworks.Rocket = plan.filter(func(s: Fireworks.Rocket) -> bool: return s.launch > 250.0)[0]
	var length := cut.burst + 0.5
	var ended := true
	var unknown := false
	t = 0.0
	while t < length:
		ended = ended and Fireworks.live(plan, t, length).all(func(s: Fireworks.Rocket) -> bool: return s.ends() <= length)
		unknown = unknown or Fireworks.live(plan, t).any(func(s: Fireworks.Rocket) -> bool: return s.ends() > length)
		t += 0.1
	_ok(ended, "a shell that would not be gone before the show ends is never live")
	_ok(unknown, "the control: with the length not known, some is")
	var span := Fireworks.span_of(plan)
	var same := true
	var lost := false
	t = 0.0
	while t < 1200.0:
		var all := Fireworks.live(plan, t)
		same = same and Fireworks.live(plan, t, 0.0, span) == all
		lost = lost or Fireworks.live(plan, t, 0.0, span - 1.0).size() < all.size()
		t += 0.1
	_ok(same and span < Fireworks.MAX_SPAN, "looking back as long as its longest shell lasts (%.2f s) finds the same shells"
		% span)
	_ok(lost, "the control: looking back a second less loses some")


func _shader() -> void:
	var code := FileAccess.get_file_as_string(SHADER)
	var same := true
	var told := {"SLOTS": Fireworks.SLOTS, "RISE": Fireworks.RISE, "STARS": Fireworks.STARS, "GHOSTS": Fireworks.GHOSTS}
	for name: String in told:
		same = same and code.contains("#define %s %d\n" % [name, int(told[name])])
	same = same and code.contains("#define SHAPES %d\n" % Fireworks.SHAPES)
	_ok(same, "the shader's slots and sprites are Fireworks'")
	_ok(not code.contains("#define SLOTS %d\n" % (Fireworks.SLOTS + 1)), "the control: another number is not in it")


func _read() -> void:
	var v := Fireworks.fireworks_of(Surroundings.sanitize({"elements": [{"kind": "fireworks", "seed": 5}]}))
	var fields := Surroundings.fields_of("fireworks")
	_ok(int(v.get("seed", -1)) == 5 and fields.keys().all(func(k: String) -> bool: return v.has(k)),
		"the Environment's Fireworks are read with their number and every field")
	_ok(Fireworks.fireworks_of(Surroundings.sanitize({"elements": [{"kind": "dragons"}]})).is_empty(),
		"the control: a block with none gives none")
	var options: Array = (fields["palette"] as Dictionary)["options"]
	var palettes := {}
	for k: String in Data.keys("fireworks"):
		palettes.merge(Data.read("fireworks", k, Fireworks.SCHEMA)["palettes"])
	_ok(not options.is_empty() and options.all(func(k: String) -> bool: return palettes.has(k)),
		"every Colors choice is a palette of a show (%s)" % ", ".join(PackedStringArray(options)))
	var festive: Array = Fireworks.show_of({})["palettes"].values()[0]["colors"]
	_ok(not palettes.has("plaid") and Fireworks.palette_of({"palette": "plaid"}) == festive,
		"the control: an unknown palette is none, and draws the show's first")
