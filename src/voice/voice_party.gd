extends RefCounted
class_name VoiceParty

## VoiceParty - the fishing game's party math ([VoiceFishing]): the belt (the Collection) of kept seeds and the candidate on the
## line, as numbers. A seed as a vector in the shared trait and genome space, how much the belt accepts each member, the party's
## acceptance-weighted center and blend, how well a candidate fits the party and how hard it is to catch, the interference field
## the belt makes and where the candidate stands in it, the trust region a fresh draw is tempered into, a throw's traits composed
## from several members, and the sustain bank that composition sings with.
##
## Pure: functions of what they are handed. A belt is an Array of entries (`{lineage, traits, genome,
## loc, m}`, the game's save). A candidate is `{traits, lineage, genome}`, the voice on the
## line; an empty genome is its lineage's own. Drift is the freedom the line's distance buys
## ([method VoiceFishing._drift_free]). A field is what [method field_at] returns. Called by
## [VoiceFishing]; tests/voice/ensemble_check.gd and voice_party_unit.gd hold it.

# The trust region: a fresh draw is normalized relative to the pool being harmonized with (the party's
# center; the curated default when the belt is empty). A candidate beyond the radius is pulled back
# onto it: extremes stay reachable by drifting (the cage widens the region), but a routine roll cannot
# land on a broken voice (grit x air x pitch all at the far edge synthesizes as clicks and static).
const TEMPER_RADIUS := 0.85
# How hard the interference field pushes a candidate, and the ceiling on any one axis. The field
# colors a voice; it must not relocate one, or it becomes a fourth attractor.
const FIELD_LIFT := 0.55
const FIELD_MAX := 0.25
# How many belt members beyond the dominant parent may color a throw, and how far each may pull it.
# Bounded so a combination stays a perturbation of one recognizable parent.
const ENSEMBLE_MAX := 2
const ENSEMBLE_W := 0.45


# ---- a seed: its vector, its genome, its standing ----------------------------------------------


## A seed as a vector: its traits plus its genome (as deltas off the PRIOR), the space the constellation
## colors attune in. An explicit genome (frozen or mid-anneal adrenochrome) takes precedence over
## lineage derivation.
static func seed_vector(traits: Dictionary, lineage: Array, genome: Dictionary = {}) -> PackedFloat32Array:
	var v := PackedFloat32Array()
	for key: Variant in Voice.TRAIT_KEYS:
		v.append(float(traits.get(key, 0.0)))
	var g: Dictionary = genome if not genome.is_empty() \
		else Voice.ProsodyWalk._lineage_genome(lineage)
	for key: Variant in Voice.ProsodyWalk.PRIOR:
		var prior: float = float(Voice.ProsodyWalk.PRIOR[key])
		# normalize by the gene's own spread, not its prior's magnitude (which would weight genes
		# inversely to how big their numbers are). G_BOUNDS is the range the gene is sampled and
		# clamped over, so it is the honest unit.
		var b: Array = Voice.ProsodyWalk.G_BOUNDS.get(key, [])
		var spread: float = (float(b[1]) - float(b[0])) if b.size() == 2 else maxf(absf(prior), 0.001)
		v.append((float(g.get(key, prior)) - prior) / maxf(spread, 0.001))
	return v


## A seed's genome: the frozen adrenochrome if it carries one, else derived from the lineage. Read
## only: a complete genome is handed back as stored, an incomplete one COMPLETED in a copy (the entry
## is the belt's save, and a getter that filled it in would write the save).
static func member_genome(e: Dictionary) -> Dictionary:
	if e.has("genome") and not (e.genome as Dictionary).is_empty():
		# a stored genome may be partial (an echoed seed carries only its measured genes; older saves
		# may predate newer genes): backfill from the PRIOR so every consumer sees a complete genome
		var g: Dictionary = e.genome
		if g.has_all(Voice.ProsodyWalk.PRIOR.keys()):
			return g
		var full := g.duplicate()
		for key: Variant in Voice.ProsodyWalk.PRIOR:
			if not full.has(key):
				full[key] = Voice.ProsodyWalk.PRIOR[key]
		return full
	return Voice.ProsodyWalk._lineage_genome(e.lineage)


## What a seed has earned: its reward, and the time it has been held.
static func seed_value(e: Dictionary) -> float:
	return 20.0 * float((e["m"] as Dictionary).get("r", 0.0)) + e.m.s / 30.0


## How much the belt accepts one member: its value per play against the belt's.
static func acceptance(e: Dictionary, belt: Array) -> float:
	var own: float = seed_value(e) / maxf(1.0, float(e.m.acts))
	var total := 0.0
	var plays := 0
	for other: Variant in belt:
		total += seed_value(other)
		plays += int(other.m.acts)
	var mean := total / maxf(1.0, float(plays))
	return own / maxf(mean, 0.001)


# ---- the party: its center, its blend, its pull ------------------------------------------------


## The population-average background: the voice before any seed exists.
static func background_traits(belt: Array) -> Dictionary:
	var t := {}
	if belt.is_empty():
		return t
	var total := 0.0
	for e: Variant in belt:
		total += 0.1 + acceptance(e, belt)
	for key: Variant in Voice.TRAIT_KEYS:
		var v := 0.0
		for e: Variant in belt:
			v += float((e.traits as Dictionary).get(key, 0.0)) * (0.1 + acceptance(e, belt))
		t[key] = v / maxf(total, 0.001)
	return t


## The party's center: acceptance-weighted mean of the belt's vectors.
static func party_vector(belt: Array) -> PackedFloat32Array:
	var dims := Voice.TRAIT_KEYS.size() + Voice.ProsodyWalk.PRIOR.size()
	var v := PackedFloat32Array()
	v.resize(dims)
	if belt.is_empty():
		return v
	var total := 0.0
	for e: Variant in belt:
		var w := 0.1 + acceptance(e, belt)
		total += w
		var sv := seed_vector(e.traits, e.lineage)
		for i in dims:
			v[i] += sv[i] * w
	for i in dims:
		v[i] /= maxf(total, 0.001)
	return v


## Accumulated information is power on the line: a seasoned belt (hold time + earned reward) resonates
## with a hooked catch and retrieves it faster, in every mode. This is the reel's side of the fight:
## power against the creature's runs.
static func reel_power(belt: Array) -> float:
	var knowledge := 0.0
	for e: Dictionary in belt:
		knowledge += e.m.s + 20.0 * float((e["m"] as Dictionary).get("r", 0.0))
	return clampf(0.9 + knowledge / 600.0, 0.9, 2.2)


# ---- a candidate against the party -------------------------------------------------------------


## How hard a candidate is to catch, 0 kin .. 1 wild: its distance to the nearest member, the
## traits and the genome weighed alike. An empty belt is a firm 0.35.
static func candidate_difficulty(cand: Dictionary, belt: Array) -> float:
	if belt.is_empty():
		return 0.35
	var traits: Dictionary = cand.traits
	var genome: Dictionary = cand.genome
	var cg: Dictionary = genome if not genome.is_empty() \
		else Voice.ProsodyWalk._lineage_genome(cand.lineage)
	var best := 1.0
	for e: Variant in belt:
		var dt := 0.0
		for key: Variant in Voice.TRAIT_KEYS:
			var dv: float = float(traits.get(key, 0.0)) \
				- float((e.traits as Dictionary).get(key, 0.0))
			dt += dv * dv
		dt = sqrt(dt / Voice.TRAIT_KEYS.size()) / 0.9
		var eg: Dictionary = member_genome(e)
		var dg := 0.0
		for key: Variant in Voice.ProsodyWalk.PRIOR:
			var prior: float = float(Voice.ProsodyWalk.PRIOR[key])
			dg += absf(float(cg.get(key, prior)) - float(eg.get(key, prior))) \
				/ maxf(absf(prior), 0.001)
		dg = (dg / Voice.ProsodyWalk.PRIOR.size()) / 0.35
		best = minf(best, 0.5 * clampf(dt, 0.0, 1.0) + 0.5 * clampf(dg, 0.0, 1.0))
	return clampf(best, 0.0, 1.0)


## How close a belt member sits to a candidate (cosine in the shared trait+genome space); the HUD draws
## members as tiny planets only when this is high.
static func closeness(e: Dictionary, cand: Dictionary) -> float:
	return cosine(
		seed_vector(e.traits, e.lineage, member_genome(e)),
		seed_vector(cand.traits, cand.lineage, cand.genome))


## Any candidate's fit (given explicit traits/genome, e.g. the mid-anneal adrenochrome), relative to the
## party's own spread: raw cosines cluster too tightly to see, so the scale stretches over what the bag
## contains.
static func relative_fit(traits: Dictionary, lineage: Array, genome: Dictionary, belt: Array) -> float:
	if belt.is_empty():
		return 0.6
	var party := party_vector(belt)
	var sims: Array = [cosine(seed_vector(traits, lineage, genome), party)]
	for e: Variant in belt:
		sims.append(cosine(seed_vector(e.traits, e.lineage, member_genome(e)), party))
	var norm := relative_norm(sims)
	return norm[0]


## The candidate's bearing from the party, as a 3D vector for the HUD compass. The eight trait axes
## collapse onto three the ear can name:
##   X = brightness  (pitch, lilt)      - how high/lively vs low/flat
##   Y = damage      (grit, air, breath) - the fray axes: smooth vs abraded
##   Z = drive       (pace, drawl, tract) - clipped/urgent vs drawn-out
## Each is the candidate-minus-party offset summed over its group, softened into roughly [-1, 1]. With
## an empty belt the party is the origin, so the compass reads the voice's own place.
static func bearing_of(cand: PackedFloat32Array, party: PackedFloat32Array) -> Vector3:
	var off := func(i: int) -> float:
		return float(cand[i]) - float(party[i]) if i < cand.size() and i < party.size() else 0.0
	# indices in Voice.TRAIT_KEYS order: pitch0 lilt1 tract2 pace3 breath4 grit5 drawl6 air7
	var gx: float = off.call(0) + off.call(1)
	var gy: float = off.call(5) + off.call(7) + off.call(4)
	var gz: float = off.call(3) + off.call(6) + off.call(2)
	return Vector3(clampf(gx * 0.7, -1.0, 1.0),
		clampf(gy * 0.55, -1.0, 1.0), clampf(gz * 0.55, -1.0, 1.0))


## A belt member's bearing in the shared party frame: the same frame for every member, so the planets'
## colors and shadow directions are consistent and do not depend on which candidate is being fished.
## Only an Accept, which moves the party, re-orients the whole sky.
static func member_bearing(e: Dictionary, party: PackedFloat32Array) -> Vector3:
	return bearing_of(seed_vector(e.traits, e.lineage, member_genome(e)), party)


static func cosine(a: PackedFloat32Array, b: PackedFloat32Array) -> float:
	var dot := 0.0
	var na := 0.0
	var nb := 0.0
	for i in mini(a.size(), b.size()):
		dot += a[i] * b[i]
		na += a[i] * a[i]
		nb += b[i] * b[i]
	if na < 0.000001 or nb < 0.000001:
		return 0.0
	return dot / (sqrt(na) * sqrt(nb))


## Min-max stretch a list to [0,1]; a degenerate spread parks everyone at 0.6
## (no information = no alarm).
static func relative_norm(values: Array) -> Array:
	var lo := 1e9
	var hi := -1e9
	for v: Variant in values:
		lo = minf(lo, float(v))
		hi = maxf(hi, float(v))
	var out: Array = []
	if hi - lo < 0.05:
		for _v: Variant in values:
			out.append(0.6)
		return out
	for v: Variant in values:
		out.append((float(v) - lo) / (hi - lo))
	return out


# ---- the interference field --------------------------------------------------------------------


## The interference field (see [VoiceField]): the belt as sources in space.
##
## Built fresh from the belt because acceptance moves as you listen. `scale` is the belt's own median
## pairwise distance, so ranges are in the units of this belt: a tight belt has a tight field.
static func field_sources(belt: Array) -> Array:
	if belt.is_empty():
		return []
	var vecs: Array = []
	var reach: Array = []
	for e: Variant in belt:
		var g: Dictionary = member_genome(e)
		vecs.append(seed_vector(e.traits, e.lineage, g))
		reach.append(maxf(float(g.get("ring", 0.6)) * (1.0 - float(g.get("damp", 0.35))), 0.02))
	var dists: Array = []
	for i in vecs.size():
		for j in range(i + 1, vecs.size()):
			dists.append((VoiceField.frame(vecs[i]) - VoiceField.frame(vecs[j])).length())
	dists.sort()
	reach.sort()
	var scale: float = dists[dists.size() / 2] if not dists.is_empty() else 1.0
	var rnorm: float = reach[reach.size() / 2]
	var out: Array = []
	for i in belt.size():
		var e: Dictionary = belt[i]
		out.append(VoiceField.source(e.traits, member_genome(e), e.lineage,
			acceptance(e, belt), vecs[i], rnorm, maxf(scale, 0.05)))
	return out


## Which combination rule a voice's water obeys. Derived from the lineage root, so it is a property you
## fish for and inherit rather than a setting, and all four rules in [VoiceField.COMBINE] are reachable.
static func field_mode(lineage: Array) -> String:
	if lineage.is_empty():
		return "sum"
	var i := absi(hash([lineage[0], "field"])) % VoiceField.COMBINE.size()
	return String(VoiceField.COMBINE[i])


## Where the candidate stands: its own place, pushed outward along its bearing from the party by however
## far the line has been carried. The odometer stays a scalar radius (the fight math, the HUD arc and
## the caption use it as a magnitude) but moves a real position through a real field, so distance
## changes the voice.
static func field_at(cand: Dictionary, belt: Array, drift: float) -> Dictionary:
	var srcs := field_sources(belt)
	if srcs.is_empty():
		return {"vec": Vector3.ZERO, "energy": 0.0, "prox": 0.0, "freq": 400.0}
	var here := VoiceField.frame(seed_vector(cand.traits, cand.lineage, cand.genome))
	var party := VoiceField.frame(party_vector(belt))
	var u := (here - party)
	u = u.normalized() if u.length() > 0.0001 else Vector3(0.0, 0.0, 1.0)
	return VoiceField.evaluate(srcs, here + u * drift, field_mode(cand.lineage))


## Lift a field vector back into trait deltas - the frame's transpose. Bounded hard: the field colors a
## candidate, it never relocates one.
static func field_bias(vec: Vector3) -> Dictionary:
	var b := {}
	var put := func(key: String, v: float) -> void:
		b[key] = clampf(v * 0.55 * FIELD_LIFT, -FIELD_MAX, FIELD_MAX)
	put.call("pitch", vec.x)
	put.call("lilt", vec.x)
	put.call("song", vec.x * 0.7)
	put.call("grit", vec.y)
	put.call("air", vec.y)
	put.call("breath", vec.y)
	put.call("pace", vec.z)
	put.call("drawl", vec.z)
	put.call("tract", vec.z)
	return b


# ---- a throw: tempered, composed, sung ---------------------------------------------------------


## Normalize a candidate's trait vector against the pool it must harmonize with: the party's
## acceptance-weighted center ({} = the curated default when the belt is empty) anchors a trust region
## of TEMPER_RADIUS (RMS over the trait axes); a draw beyond it is pulled back onto the boundary,
## direction intact. Drifting widens the region. [param field] is where the line stands
## ([method field_at]).
static func temper_traits(t: Dictionary, drift: float, belt: Array, field: Dictionary) -> Dictionary:
	# The cage's center moves with the field, it does not just widen: the field displaces the center, so
	# where you stand decides what "ordinary" means; far out the field dies and the center returns to the
	# plain centroid.
	var center := background_traits(belt)
	var bias := field_bias(field.vec)
	for key: Variant in bias:
		center[key] = clampf(float(center.get(key, 0.0)) + float(bias[key]), -1.0, 1.0)
	var radius := TEMPER_RADIUS * (1.0 + 0.8 * drift)
	var dist := 0.0
	for key: Variant in Voice.TRAIT_KEYS:
		var dv := float(t.get(key, 0.0)) - float(center.get(key, 0.0))
		dist += dv * dv
	dist = sqrt(dist / Voice.TRAIT_KEYS.size())
	if dist <= radius:
		return t
	var scale := radius / dist
	var out := {}
	for key: Variant in Voice.TRAIT_KEYS:
		var c := float(center.get(key, 0.0))
		out[key] = clampf(c + (float(t.get(key, 0.0)) - c) * scale, -1.0, 1.0)
	return out


## A throw's traits as a combination of belt members, not a copy of one. Returns `{traits,
## contributions}`: the child's traits, and who contributed and how much (`[{traits, w}]`), so the
## sustain bank is built from the same combination ([method sustain_bank]).
##
## The form is `dominant + sum_i w_i * (member_i - dominant)`:
##   - one seed on the belt, or no contributors drawn: the dominant itself
##   - w > 0 pulls the child toward that member (a non-singing line can take on song from a singer on
##     the belt, and a third contributor can push it further)
##   - w < 0 pushes the child away from that member: a signed weight keeps variance alive while still
##     composing, where averaging toward the belt collapses it onto one voice
##   - bounded, and always an interpolation around the dominant, so no combination runs away
##
## The dominant keeps its lineage, so identity, the genome, the seed's scene and "restoring a seed
## returns to its place" are unchanged; the others contribute traits only.
##
## How many contribute is gated by the field ([param field], [method field_at]): among the belt draws
## more in, drifting away leaves the dominant alone.
##
## Who contributes is a function of [param rng]'s seed (the editor's is the throw's lineage): the order
## members are offered in is a draw of its own, seeded beside the weights' and taking nothing from
## [param rng], so the same lineage composes the same way on every throw.
static func ensemble_traits(dominant: Dictionary, rng: RandomNumberGenerator, belt: Array,
		field: Dictionary) -> Dictionary:
	var contributions: Array = []
	var base: Dictionary = (dominant.traits as Dictionary)
	var out := {}
	for key: Variant in Voice.TRAIT_KEYS:
		out[key] = float(base.get(key, 0.0))
	if belt.size() < 2:
		return {"traits": out, "contributions": contributions}
	var energy: float = clampf(float(field.energy), 0.0, 1.0)
	var reach: float = clampf(0.25 + 0.55 * energy, 0.0, 0.9)
	var pool: Array = []
	for e: Variant in belt:
		if e.lineage != dominant.lineage:
			pool.append(e)
	var order := RandomNumberGenerator.new()
	order.seed = hash("ensemble order") ^ int(rng.seed)
	for i in range(pool.size() - 1, 0, -1):          # Fisher-Yates, on its own generator
		var j := order.randi_range(0, i)
		var swap: Variant = pool[i]
		pool[i] = pool[j]
		pool[j] = swap
	var taken := 0
	for e: Variant in pool:
		if taken >= ENSEMBLE_MAX or rng.randf() > reach:
			break
		taken += 1
		# signed and bounded; acceptance decides how much say a member has, its sign whether the child
		# leans into it or away
		var w: float = rng.randf_range(-ENSEMBLE_W, ENSEMBLE_W) \
			* clampf(0.35 + acceptance(e, belt), 0.0, 1.6)
		contributions.append({"traits": (e.traits as Dictionary).duplicate(), "w": w})
		for key: Variant in Voice.TRAIT_KEYS:
			var m: float = float((e.traits as Dictionary).get(key, 0.0))
			out[key] = clampf(float(out[key]) + w * (m - float(out[key])), -1.0, 1.0)
	return {"traits": out, "contributions": contributions}


## The sustain bank for a combination: the voice's own cycle plus one per contributor
## ([method ensemble_traits]), each at the signed weight it contributed with.
##
## Blending the `song` scalar alone only changes how much a voice sings. The bank makes a combination
## sing differently: each contributor brings its own period and phase, the periods are incommensurate,
## and a negative weight suppresses positions the dominant would have held.
static func sustain_bank(traits: Dictionary, contributions: Array) -> Array:
	var bank: Array = []
	var own := Voice.Spec.sustain_cycle(traits)
	bank.append([own[0], own[1], 1.0])
	for c: Variant in contributions:
		var cyc := Voice.Spec.sustain_cycle(c.traits)
		bank.append([cyc[0], cyc[1], float(c.w)])
	return bank
