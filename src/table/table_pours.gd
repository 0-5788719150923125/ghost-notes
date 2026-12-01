extends WorkMember
class_name TablePours

## TablePours - a vessel poured and a tool dipped, a member of the table's work ([WorkMember], next/formats_as_data.md step 4):
## the `pour` law (the vessel brought over the mouth of what it pours into and turned about its lip, share by share of its inside,
## so what flows flows steadily) and the `dip` law (a tool lowered into what it is dipped in, to its floor less a wall, and
## brought out). Each plan is worked out once per act and kept on it; the physics says what flows, and how much.
##
## Test: tests/table/physics_check.gd (pours), tests/table/paint_check.gd (a brush dipped and rinsed).

## The [TableWork] this is a part of: everything read through it is something this part
## is handed, and the list of them is what it depends on.
var tw: TableWork:
	get:
		return null if _work_ref == null else _work_ref.get_ref() as TableWork
	set(v):
		_work_ref = null if v == null else weakref(v)
## ...and the engine it is a part of.
var work: Work:
	get:
		return tw.work if tw != null else null
var _work_ref: WeakRef = null           # (weak: the work holds this as a member, and a table freed lets both go)


func _init(owner: TableWork) -> void:
	tw = owner


## The laws it poses in the work ([WorkMember]).
const WORK_LAWS := ["pour", "dip"]


func work_laws() -> PackedStringArray:
	return PackedStringArray(WORK_LAWS)


func work_pose(e: Dictionary, tau: float, d: float, T: float, from: Transform3D, x0: Transform3D, q0: Vector3) -> Transform3D:
	var tr: Dictionary = e["track"]
	var u := clampf(tau / maxf(d, 1e-6), 0.0, 1.0)
	match String(tr["law"]):
		"pour":
			return _pour_at(e, tr, u, d, T, from, x0, q0)
		"dip":
			return _dip_at(e, tr, u, d, T, from, x0, q0)
	return from


## A twin of the work (the physics' own, [TablePhysics]) pours as its work does: nothing of its own to copy.
func work_kept() -> bool:
	return true

## A pour's body keeps this far clear of the mouth's rim (meters, [method _pour_clear], [method _dip_plan]).
const POUR_GAP := 0.005
## A pour ([method _pour_at]): the share of its stretch that brings the vessel over the mouth, and the
## share at its end that turns it back level; the shares of its inside its brink is found at ([method
## _pour_plan]); the least it is lifted on its way there (meters); how far a vessel's pivot must be from
## its opening to be a handle turned away (meters); and how far its body keeps clear of the mouth's rim
## (meters).
const POUR_BRING := 0.3
## ...tipped this share of its `tip` as it comes in, so its body swings away from the mouth before it is over it
const POUR_PRE := 0.3
## ...of its bringing, the share spent carrying it level to over the mouth (the rest lowers it onto the
## mouth, tipping); a lip held over a mouth this many of its radii up, between these (meters), unless
## `over` says; and the head over its lip a stream is aimed for (meters): a careful pour's.
const POUR_OVER := 0.65
const POUR_OVER_R := 1.5
const POUR_OVER_LEAST := 0.008
const POUR_OVER_MOST := 0.02
const POUR_HEAD := 0.004
## A dip ([method _dip_at]): where its stretch ends bringing it over the mouth, lowering it in, holding it
## under, drawing it up (the rest levels it); how high over the rim it is brought and drawn up to, and
## how near the floor it is lowered (meters); and the tips tried for going in, up to the most (degrees).
const DIP_PHASES := Vector4(0.25, 0.45, 0.55, 0.88)
const DIP_ABOVE := 0.02
const DIP_FLOOR := 0.012
const DIP_TIPS := 12
const DIP_TIP_MOST := 60.0
## ...the depths each is tried at, the points of its surface it is tried by at most, and how far from the far wall its bowl keeps
## (meters).
const DIP_DEPTHS := 6
const DIP_POINTS := 160
const DIP_WALL := 0.008
const POUR_BACK := 0.25
const POUR_SHARES := 20
## ...of its tipping, the least and the most share that follows its liquid's brink (its share is the
## share of the turn the brink makes): the rest turns it on to its `tip`, so what does not flow - grains,
## powder, loose pieces - slides out over the lip too.
const POUR_WET := Vector2(0.3, 0.9)
## ...and how much higher its lip is held, at most, rather than tipped early (meters).
const POUR_HIGHER := 0.015
const POUR_LIFT := 0.03
const POUR_HANDLE := 0.02

# --- when each act runs -----------------------------------------------------------------------

## A pour ([constant Motions.LAWS] `pour`) at [param u] through its act ([param d] seconds; show time
## [param T]): the vessel its track [param tr] moves, from [param from], brought over the mouth of what it
## pours into, its lip [param tr]'s `over` above it, its handle turned away and tipped toward it as far as
## its body needs, at most [constant POUR_PRE] of the way (the first [constant POUR_BRING] of its
## stretch, over what stands between), then turned about that lip across the view along its brink - share
## by share of its inside as the stretch goes, so what flows flows steadily - and back level, its lip
## rising as it comes back (the last [constant POUR_BACK]). Turned about its lip, the lip stays where it
## was put, and what flows leaves there, over the mouth: a hand pours so. The physics says what flows,
## and how much.
func _pour_at(e: Dictionary, tr: Dictionary, u: float, d: float, T: float, from: Transform3D, x0: Transform3D,
	q0: Vector3) -> Transform3D:
	var w: Vector2 = tr["between"]
	var lin := clampf((u - w.x) / maxf(w.y - w.x, 1e-6), 0.0, 1.0)
	var rel := from * x0.affine_inverse()
	var p_from := rel * q0
	var r_from := rel.basis.orthonormalized()
	if not e.has("_pour"):
		e["_pour"] = _pour_plan(tr, p_from, r_from, q0, float(e["t0"]) + w.x * d)
	var plan: Dictionary = e["_pour"]
	if plan.is_empty():
		return from
	var r_level: Basis = plan["level"]
	var lip: Vector3 = plan["lip"]
	var at: Vector3 = plan["at"]
	var axis: Vector3 = plan["axis"]
	var pre := float(plan["pre"])
	var seed := int(tr.get("_hand", 0))
	var above := at + Vector3.UP * float(plan["rise"])
	if lin < POUR_BRING * POUR_OVER:
		# ...brought over it level, as a hand carries what is full, over what is between ([method _clearance]) - its lip over the
		# mouth, high enough that its body clears it
		var s := lin / (POUR_BRING * POUR_OVER)
		var p_at := above - r_level * lip
		if not e.has("_clear"):
			e["_clear"] = work._clearance(tr, p_from, p_at, Vector3.ZERO, Vector3.ZERO, r_from, r_level, q0, x0, seed,
				float(e["t0"])
				+ w.x * d)
		var lift := maxf(float(e["_clear"]), POUR_LIFT)
		var p := Hands.carried(p_from, p_at, Vector3.ZERO, Vector3.ZERO, lift, s, seed)
		var r := Basis(Quaternion(r_from).slerp(Quaternion(r_level), Hands.timing(Work._turn_share(s))))
		var dr: Array = Hands.drift(T, seed, Hands.held(s))
		return Work._rebuilt((dr[1] as Basis) * r, p + (dr[0] as Vector3), q0, x0)
	if lin < POUR_BRING:
		# ...then lowered onto it, tipping toward it about its lip as it comes down - so its body swings away from the mouth, and
		# whatever comes over the lip already falls into it
		var sd := Hands.timing((lin - POUR_BRING * POUR_OVER) / (POUR_BRING * (1.0 - POUR_OVER)))
		var r := Basis(axis, pre * sd) * r_level
		var dr: Array = Hands.drift(T, seed, 0.5)
		return Work._rebuilt(r, above.lerp(at, sd) - r * lip + (dr[0] as Vector3), q0, x0)
	var s2 := (lin - POUR_BRING) / (1.0 - POUR_BRING)
	var back := 1.0 - POUR_BACK
	var angle := 0.0
	var lip_at := at
	var brink: PackedFloat32Array = plan["brink"]
	var wet_end := maxf(pre, brink[POUR_SHARES])
	var most := maxf(wet_end, float(plan.get("tip", brink[POUR_SHARES])))
	# ...the tipping's time shared by the turn each part makes: the brink's as much of it as its turn is of the whole (a full
	# jug's most of it; a dry dish's, whose brink ends 26 degrees over, a little)
	var wet := clampf((wet_end - pre) / maxf(most - pre, 1e-6), POUR_WET.x, POUR_WET.y) if most > wet_end + 1e-4 else 1.0
	if s2 < back * wet:
		# ...along its brink, share by share as the stretch goes - a little eased in and out - and never less than it came in at
		var q := Hands.timing(s2 / (back * wet), 0.0) * float(POUR_SHARES)
		var j := mini(int(q), POUR_SHARES - 1)
		angle = maxf(pre, lerpf(brink[j], brink[j + 1], q - float(j)))
	elif s2 < back:
		# ...then on to its most, so what does not flow follows what does
		var sw := Hands.timing((s2 - back * wet) / (back * (1.0 - wet)))
		angle = lerpf(wet_end, most, sw)
	else:
		# ...and back level from where its tipping ended, its lip rising as it comes back so its body clears the mouth
		var sb := Hands.timing((s2 - back) / POUR_BACK)
		angle = most * (1.0 - sb)
		lip_at = at + Vector3.UP * float(plan["rise"]) * sb
	var r := Basis(axis, angle) * r_level
	# ...its lip held where it was put: the hand's unsteadiness only a share of a careful move's
	var dr: Array = Hands.drift(T, seed, 0.5)
	return Work._rebuilt(r, lip_at - r * lip + (dr[0] as Vector3), q0, x0)


## What a pour does ([method _pour_at]), found once: track [param tr]'s vessel, its pivot [param p_from]
## and turn [param r_from] as it begins (from as built), the pivot as built [param q0], show time [param
## T] - `{level: its turn brought level with its handle away from the mouth, lip: its lip from the pivot
## as built, at: where the lip is held, axis: what it turns about}`, or empty: it holds no vessel, or
## names nothing to pour into.
func _pour_plan(tr: Dictionary, p_from: Vector3, r_from: Basis, q0: Vector3, T: float) -> Dictionary:
	var vs_sd: Dictionary = {}
	var vs: Vessel = null
	var best := -1.0
	for L in work._liquids_ref:
		var sd: Dictionary = work._solids_ref[int((L as Dictionary)["solid"])]
		var mine := (tr.has("_ti") and int(sd["thing"]) == int(tr["_ti"])) \
			or (tr.has("_wi") and work._within(int(sd["wi"]), int(tr["_wi"])) == 1)
		if mine and float((L as Dictionary)["full_v"]) > best:
			best = float((L as Dictionary)["full_v"])
			vs_sd = sd
			vs = (L as Dictionary)["vessel"]
	var mouth := work._mouth_of(String(tr.get("into", "")), T)
	if vs == null or mouth.is_empty():
		return {}
	var rest: Transform3D = vs_sd["rest"]
	# Brought level: its opening turned straight up, the least turn from how it is held
	var axis0 := (rest.basis * Vector3.UP).normalized()
	var r_level := Basis(Quaternion(r_from * axis0, Vector3.UP)) * r_from
	var rim_mid := Vector3.ZERO
	for q in vs.rim:
		rim_mid += rest * q
	rim_mid /= float(maxi(vs.rim.size(), 1))
	var m: Vector3 = mouth["at"]
	var way := Vector3(m.x - (p_from.x + (r_level * (rim_mid - q0)).x), 0.0, 0.0)
	var dir := Vector3(signf(way.x) if absf(way.x) > 0.005 else -1.0, 0.0, 0.0)
	# ...its handle away from the mouth: what it is held by (its pivot) turned about its opening to the far side, across the view
	var handle := r_level * (q0 - rim_mid)
	handle.y = 0.0
	if handle.length() > POUR_HANDLE:
		var turn := Basis(Vector3.UP, handle.normalized().signed_angle_to(-dir, Vector3.UP))
		r_level = turn * r_level
	# ITS LIP: the rim's outer edge furthest toward the mouth
	var k_best := 0
	var most := -INF
	for k in vs.lip.size():
		var o := (r_level * (rest * vs.lip[k] - rim_mid)).dot(dir)
		if o > most:
			most = o
			k_best = k
	var lip := rest * vs.lip[k_best] - q0
	var axis := Vector3.UP.cross(dir).normalized()
	var tip := deg_to_rad(float(tr.get("tip", 120.0)))
	# Its brink, share by share: the least tip at which what fills that share of its inside reaches the
	# lip's crest - tipped along it, a full vessel's flow is steady, never a gush (a gush throws its
	# stream past a small mouth)
	var brink := PackedFloat32Array()
	for j in POUR_SHARES + 1:
		var f := maxf(1.0 - float(j) / float(POUR_SHARES), 0.02)
		var found := tip
		for a in range(0, 171, 2):
			var th := deg_to_rad(float(a))
			var up := ((Basis(axis, th) * r_level * rest.basis).inverse() * Vector3.UP).normalized()
			if vs.level(up, f) >= vs.rim[k_best].dot(up) - 0.0003:
				found = th
				break
		brink.append(minf(found, tip))
	# Held over the mouth: `over` above its rim - as low as its width allows, left out - and short of its
	# middle by the stream's throw: over a crest what flows leaves at about sqrt(2/3 g head) and is carried
	# sideways as it falls, sqrt(4/3 head fall) - then high enough that the vessel's body clears the rim
	# beside it as it tips from where it comes in to its most ([method _pour_clear])
	var mr := float(mouth["r"])
	var over := float(tr.get("over", -1.0)) * 0.01 if float(tr.get("over", -1.0)) >= 0.0 \
		else clampf(mr * POUR_OVER_R, POUR_OVER_LEAST, POUR_OVER_MOST)
	var throw := sqrt(4.0 / 3.0 * POUR_HEAD * over)
	var at := m + Vector3.UP * over - dir * minf(throw, mr * 0.8)
	# ...its body clear of the mouth's rim beside it, all of it ([method _pour_clear]): tipped from where it comes in to its most,
	# held there - and on the way down onto it, tipping as it comes, from as high as it was brought level
	var own: Array = []
	for sd in work._solids_ref:
		if (tr.has("_ti") and int((sd as Dictionary)["thing"]) == int(tr["_ti"])) \
			or (tr.has("_wi") and work._within(int((sd as Dictionary)["wi"]), int(tr["_wi"])) == 1):
			own.append(sd)
	# ...tipped as it comes in only as far as its body needs to swing clear of the mouth: a tall jug well,
	# a shallow ladle hardly - and held a little higher rather than tipped early: past its brink as it
	# comes in, a full vessel gushes before it is over the mouth
	var pre := tip * POUR_PRE
	for kk in 7:
		var th := tip * POUR_PRE * float(kk) / 6.0
		var r := Basis(axis, th) * r_level
		if _pour_clear(own, r, at - r * lip, q0, m, mr) <= POUR_HIGHER:
			pre = th
			break
	var raise := 0.0
	for k in 4:
		var r := Basis(axis, lerpf(pre, tip, float(k) / 3.0)) * r_level
		raise = maxf(raise, _pour_clear(own, r, at - r * lip, q0, m, mr))
	# ...its stream aimed for the height it falls from now
	var fall := over + raise
	at = m + Vector3.UP * fall - dir * minf(sqrt(4.0 / 3.0 * POUR_HEAD * fall), mr * 0.8)
	var rise := 0.0
	for k in 4:
		var sk := float(k) / 4.0
		var r := Basis(axis, pre * sk) * r_level
		rise = maxf(rise, _pour_clear(own, r, at - r * lip, q0, m, mr) / (1.0 - sk))
	return {"level": r_level, "lip": lip, "at": at, "axis": axis, "pre": pre, "rise": rise, "mouth": m, "brink": brink,
		"tip": tip}


## How much higher a vessel (the solids [param own] of what moves it) turned [param r] with its pivot at [param p] must be for
## its body to clear the mouth at [param m] of radius [param mr] (meters) by [constant POUR_GAP]: its surface's points within
## the mouth's reach beside it.
func _pour_clear(own: Array, r: Basis, p: Vector3, q0: Vector3, m: Vector3, mr: float) -> float:
	var low := INF
	for sd in own:
		var f: ShapeField = (sd as Dictionary).get("field")
		if f == null:
			continue
		var rest: Transform3D = (sd as Dictionary)["rest"]
		for q in f.surface_points():
			var w := p + r * (rest * q - q0)
			if Vector2(w.x - m.x, w.z - m.z).length() < mr + POUR_GAP * 2.0:
				low = minf(low, w.y)
	return maxf(m.y + POUR_GAP - low, 0.0) if low < INF else 0.0


## A dip ([constant Motions.LAWS] `dip`) at [param u] through its act ([param d] seconds; show time
## [param T]): the vessel its track [param tr] moves, from [param from], brought over the mouth of what
## holds the liquid, its handle out over the rim the way it already points, tipped only as far as its
## handle needs to clear the rim ([method _dip_plan]); lowered straight in until it is near the floor,
## held while it fills, drawn up slowly at that tip - so what it cannot hold falls back in - and brought
## level once it is out.
func _dip_at(e: Dictionary, tr: Dictionary, u: float, d: float, T: float, from: Transform3D, x0: Transform3D,
	q0: Vector3) -> Transform3D:
	var w: Vector2 = tr["between"]
	var lin := clampf((u - w.x) / maxf(w.y - w.x, 1e-6), 0.0, 1.0)
	var rel := from * x0.affine_inverse()
	var p_from := rel * q0
	var r_from := rel.basis.orthonormalized()
	if not e.has("_dip"):
		e["_dip"] = _dip_plan(tr, p_from, r_from, q0, float(e["t0"]) + w.x * d)
	var plan: Dictionary = e["_dip"]
	if plan.is_empty():
		return from
	var mid: Vector3 = plan["mid"]
	var r_level: Basis = plan["level"]
	var top: Vector3 = plan["top"]
	var low: Vector3 = plan["low"]
	var seed := int(tr.get("_hand", 0))
	var r_down := Basis(plan["axis"] as Vector3, deg_to_rad(Work._dip_tip(plan, top.y))) * r_level
	var c := top
	if lin < DIP_PHASES.x:
		# ...brought there as a hand carries it, over what is between, tipped as it will go in
		var s := lin / DIP_PHASES.x
		var p_at := top - r_down * mid
		if not e.has("_clear"):
			e["_clear"] = work._clearance(tr, p_from, p_at, Vector3.ZERO, Vector3.ZERO, r_from, r_down, q0, x0, seed,
				float(e["t0"])
				+ w.x * d)
		var p := Hands.carried(p_from, p_at, Vector3.ZERO, Vector3.ZERO, maxf(float(e["_clear"]), POUR_LIFT), s, seed)
		var rb := Basis(Quaternion(r_from).slerp(Quaternion(r_down), Hands.timing(Work._turn_share(s))))
		var dr: Array = Hands.drift(T, seed, Hands.held(s))
		return Work._rebuilt((dr[1] as Basis) * rb, p + (dr[0] as Vector3), q0, x0)
	elif lin < DIP_PHASES.y:
		c = top.lerp(low, Hands.timing((lin - DIP_PHASES.x) / (DIP_PHASES.y - DIP_PHASES.x)))
	elif lin < DIP_PHASES.z:
		c = low
	elif lin < DIP_PHASES.w:
		c = low.lerp(top, Hands.timing((lin - DIP_PHASES.z) / (DIP_PHASES.w - DIP_PHASES.z)))
	# ...tipped at each depth no more than its walls ask, so it comes up as level as it can, and level at last
	var tip := Work._dip_tip(plan, c.y)
	if lin >= DIP_PHASES.w:
		tip *= 1.0 - Hands.timing((lin - DIP_PHASES.w) / (1.0 - DIP_PHASES.w))
	var r := Basis(plan["axis"] as Vector3, deg_to_rad(tip)) * r_level
	var dr: Array = Hands.drift(T, seed, 0.5)
	return Work._rebuilt(r, c - r * mid + (dr[0] as Vector3), q0, x0)


## What a dip does ([method _dip_at]), found once: track [param tr]'s vessel, its pivot [param p_from] and
## turn [param r_from] as it begins (from as built), the pivot as built [param q0], show time [param T] -
## `{level, down: its turn level and tipped to go in, mid: its rim's middle from the pivot as built, top:
## where that middle is held over the mouth, low: and down near the floor}`, or empty. The least tip at
## each depth: tipped in steps until its body - every solid of what moves - clears the other's walls by
## [constant POUR_GAP], at depths from over the rim down to [constant DIP_FLOOR] over its floor - as deep
## as any tip goes - with its bowl as far across from the rim its handle goes over as goes deepest and
## least tipped.
func _dip_plan(tr: Dictionary, p_from: Vector3, r_from: Basis, q0: Vector3, T: float) -> Dictionary:
	var vs_sd: Dictionary = {}
	var vs: Vessel = null
	var best := -1.0
	var own: Array = []
	for sd in work._solids_ref:
		if (tr.has("_ti") and int((sd as Dictionary)["thing"]) == int(tr["_ti"])) \
			or (tr.has("_wi") and work._within(int((sd as Dictionary)["wi"]), int(tr["_wi"])) == 1):
			own.append(sd)
	for L in work._liquids_ref:
		var sd: Dictionary = work._solids_ref[int((L as Dictionary)["solid"])]
		if own.has(sd) and float((L as Dictionary)["full_v"]) > best:
			best = float((L as Dictionary)["full_v"])
			vs_sd = sd
			vs = (L as Dictionary)["vessel"]
	var into := _vessel_into(String(tr.get("into", "")), T)
	if vs == null or into.is_empty():
		return {}
	var rest: Transform3D = vs_sd["rest"]
	var axis0 := (rest.basis * Vector3.UP).normalized()
	var r_level := Basis(Quaternion(r_from * axis0, Vector3.UP)) * r_from
	var rim_mid := Vector3.ZERO
	for q in vs.rim:
		rim_mid += rest * q
	rim_mid /= float(maxi(vs.rim.size(), 1))
	var mid := rim_mid - q0
	var m: Vector3 = into["at"]
	# ...its handle out over the rim whichever way it already points - a rim goes all round; turned to
	# point back the way it came, a tool would swing round lying on its rest and sweep into the table - or,
	# with no handle, the way it came
	var handle := r_level * (q0 - rim_mid)
	handle.y = 0.0
	var out := p_from + r_level * mid - m
	out.y = 0.0
	var hdir := handle.normalized() if handle.length() > POUR_HANDLE \
		else (out.normalized() if out.length() > 0.005 else Vector3.RIGHT)
	var tip_axis := hdir.cross(Vector3.UP).normalized()
	var pts := PackedVector3Array()
	for sd in own:
		var f: ShapeField = (sd as Dictionary).get("field")
		if f == null:
			continue
		for q in f.surface_points():
			pts.append(((sd as Dictionary)["rest"] as Transform3D) * q - rim_mid)
	var lowest := func(r: Basis) -> float:
		var lo := INF
		for q in pts:
			lo = minf(lo, (r * q).y)
		return lo
	var tf: ShapeField = (into["sd"] as Dictionary)["field"]
	var tinv: Transform3D = (into["xf"] as Transform3D).affine_inverse()
	# (its surface met by every few of its points: the plan is made once, on the app's thread too)
	var few := PackedVector3Array()
	for k in range(0, pts.size(), maxi(1, pts.size() / DIP_POINTS)):
		few.append(pts[k])
	var clear := func(r: Basis, c: Vector3) -> bool:
		for q in few:
			if tf.sample(tinv * (c + r * q)).x < POUR_GAP:
				return false
		return true
	# ...as far across as it goes: the further its bowl from the rim its handle goes over, the less it must tip to go in
	var reach := 0.0
	for q in vs.rim:
		var o := r_level * (rest * q - rim_mid)
		reach = maxf(reach, Vector2(o.x, o.z).length())
	var across := maxf(float(into["r"]) - reach - DIP_WALL, 0.0)
	var top_y := float(into["rim"]) + DIP_ABOVE - minf(lowest.call(r_level), 0.0)
	var pick: Dictionary = {}
	for kx in 4:
		var xz := m - hdir * across * float(kx) / 3.0
		# The least tip at each depth, from over the rim down toward the floor: it goes in no further than some tip clears
		var hs := PackedFloat32Array()
		var tips := PackedFloat32Array()
		var floor_c := float(into["floor"]) + DIP_FLOOR
		for j in DIP_DEPTHS + 1:
			var found := -1.0
			var c_y := 0.0
			for k in DIP_TIPS + 1:
				var r := Basis(tip_axis, deg_to_rad(DIP_TIP_MOST) * float(k) / float(DIP_TIPS)) * r_level
				c_y = lerpf(top_y, floor_c - lowest.call(r), float(j) / float(DIP_DEPTHS))
				if bool(clear.call(r, Vector3(xz.x, c_y, xz.z))):
					found = DIP_TIP_MOST * float(k) / float(DIP_TIPS)
					break
			if found < 0.0:
				break
			hs.append(c_y)
			tips.append(found)
		if hs.is_empty():
			continue
		# ...the deepest, and of those alike the least tipped where it leaves the liquid
		var deep := hs[hs.size() - 1]
		if pick.is_empty() or deep < float(pick["deep"]) - 0.003 \
			or (absf(deep - float(pick["deep"])) <= 0.003 and tips[tips.size() / 2]
			< (pick["tips"] as PackedFloat32Array)[(pick["tips"] as PackedFloat32Array).size() / 2]):
			pick = {"xz": xz, "hs": hs, "tips": tips, "deep": deep}
	if pick.is_empty():
		return {}
	var hs_p: PackedFloat32Array = pick["hs"]
	var xz_p: Vector3 = pick["xz"]
	return {"level": r_level, "mid": mid, "axis": tip_axis, "hs": hs_p, "tips": pick["tips"],
		"top": Vector3(xz_p.x, hs_p[0], xz_p.z), "low": Vector3(xz_p.x, hs_p[hs_p.size() - 1], xz_p.z)}


## What holds the liquid a dip names ([param into]: a thing, a part, or "thing/part") at show time
## [param T]: `{sd: its vessel's solid, xf: where that solid is, at: its rim's middle, rim: its rim's
## lowest height, floor: its inside's lowest (the table's space, meters)}` - its biggest inside - or empty.
func _vessel_into(into: String, T: float) -> Dictionary:
	var name := into.strip_edges()
	if name.is_empty():
		return {}
	var wi := work._work_named(name)
	var ti := -1
	if wi < 0:
		var low := name.to_lower()
		for k in work.works.size():
			if work._part_label(k).to_lower() == low or String((work.works[k] as Dictionary)["name"]).to_lower() == low:
				wi = k
				break
	if wi < 0:
		ti = work._thing_named(name)
	if wi < 0 and ti < 0:
		return {}
	var best := -1.0
	var out := {}
	for L in work._liquids_ref:
		var sd: Dictionary = work._solids_ref[int((L as Dictionary)["solid"])]
		var mine := work._within(int(sd["wi"]), wi) == 1 if wi >= 0 else int(sd["thing"]) == ti
		# ...the inside that holds a liquid before one that is empty (a pot on a brazier: the pot, never the brazier's pan)
		var rank := float((L as Dictionary)["full_v"]) + (1.0 if float((L as Dictionary).get("v0", 0.0)) > 1e-9 else 0.0)
		if not mine or rank <= best:
			continue
		best = rank
		var vs: Vessel = (L as Dictionary)["vessel"]
		var xf: Transform3D = (work._thing_world(int(sd["oi"]), T) if String(sd["owner"]) == "t"
			else work._work_world(int(sd["oi"]), T)) \
			* (sd["local"] as Transform3D)
		var mid := Vector3.ZERO
		var rim := INF
		for q in vs.rim:
			var p := xf * q
			mid += p
			rim = minf(rim, p.y)
		mid /= float(maxi(vs.rim.size(), 1))
		var fl := INF
		for k in range(0, vs.points.size(), 8):
			fl = minf(fl, (xf * vs.points[k]).y)
		var rad := INF
		for q in vs.rim:
			rad = minf(rad, Vector2((xf * q).x - mid.x, (xf * q).z - mid.z).length())
		out = {"sd": sd, "xf": xf, "at": mid, "rim": rim, "floor": fl, "r": rad}
	return out
