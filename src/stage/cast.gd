extends RefCounted
class_name Cast

## Cast - the actor registry for data-driven scenes (see stage/stage.gd).
##
## The registry sibling of [Primitives] (forces), [Layer] (visuals) and [Shots] (framing), for performers:
## an actor wraps a live body ([DiscBall], [EdgedSolid], ...) with the state a storyboard's verbs steer (slot
## position, scale, hue, visibility, tempo), so choreography lives in the data (the track's action spans).
## Every numeric config value accepts a range `{"roll": [lo, hi]}`, sampled once per instance ("cattle, not pets").
##
## A kind that is one body is a file of data/bodies/ by its own name ([constant SCHEMA]): which form it is, its proportions,
## colors, counts and limits, how it moves and strains. `eye` and `prism` are two; a file added there is a kind a cast can name,
## with no row here ([method make]).
##
## An actor is a RefCounted, so a stage hands its live actors to the next stage through the morph payload
## and a body continues across a cut.
##
## Verbs steer actors through the [Actor]'s fields - `tremble` (0..1 riser vibration), `shake`, `focus` (a world point the eye
## looks at), `div`, `still` (spin damping), `lock_to` (the actor whose pose it turns with), `mit` (a split under way, drawn as
## a ball's membrane or a solid's bond), `form` (its place in a formation, held by the stage - [method Actions.Form.hold]),
## a pulse (scale breathing), a sprout's `vine`, a crystallize's `crys` and a swarm's `split_k`, `travel`, `gather` and
## `lane` - and through `state` (a plain Dictionary): `state.upright` (a slow righting under way, held by the stage - [method
## Actions.right]). Kind classes read what they understand; unknown keys are inert, so a misspelled verb cannot crash a show.

const REGISTRY := {
	"eye": "body",
	"prism": "body",
	"swarm": "swarm",
	"puppet": "puppet",
	"backdrop": "backdrop",
}

## A file of data/bodies/ ([Data], the kind `bodies`): a body an actor is cast from, by its file's name.
const SCHEMA := {"type": "one_of", "by": "form", "fields": {
	"label": {"type": "text", "required": true, "blurb": "Its name."},
	"blurb": {"type": "text", "required": true, "blurb": "What it is and how it behaves, in a sentence a person reads."},
	"form": {"type": "key", "required": true,
		"blurb": "What it is made as: `ball`, a lit ball with a patterned disc that turns to look, or `solid`, the edges of a solid with light branching inside."},
	"size": {"type": "value", "required": true, "blurb": "How large it is in the stage's units, where its cast does not say."},
	"hue": {"type": "value", "required": true, "blurb": "Its color around the wheel, 0 to 1, where its cast does not say."},
	"hears": {"type": "record", "required": true, "blurb": "How much the music's energy and its beat each rouse it.",
		"fields": {"energy": {"type": "number", "required": true}, "beat": {"type": "number", "required": true}}},
	"strain": {"type": "record", "required": true, "blurb": "What straining does to it: how far it can `shake`, in the stage's units, how much it `rouses` it, and the color of the light that gathers round a ball.",
		"fields": {"shake": {"type": "number", "required": true}, "rouses": {"type": "number", "required": true},
			"light": {"type": "color", "default": "#ffffff"}}},
}, "shapes": {"ball": DiscBall.SCHEMA, "solid": EdgedSolid.SCHEMA}}


## What each kind can be told, as data: its own settings in a storyboard's cast, beside the ones every
## actor has ([constant Storyboard.ACTOR]); the rows an editor builds for it ([SchemaForm]). A `sampled` takes a
## number or a range `{"roll": [lo, hi]}`; a default of null is "drawn from the seed".
const PARAMS := {
	"eye": {
		"radius": {"label": "Size", "type": "sampled", "default": null,
			"blurb": "How large the eye is. Unset, drawn between 0.24 and 0.34."},
		"hue": {"label": "Hue", "type": "sampled", "default": null,
			"blurb": "The iris's color, around the wheel from 0 to 1. Unset, drawn from the seed."},
		"light": {"label": "Light", "type": "sampled", "default": null,
			"blurb": "The hue of the light that gathers round it as it trembles. Unset, a pale blue."},
	},
	"prism": {
		"scale": {"label": "Size", "type": "sampled", "default": null,
			"blurb": "How large the prism is. Unset, drawn between 0.24 and 0.30."},
		"hue": {"label": "Hue", "type": "sampled", "default": 0.6,
			"blurb": "Its color, around the wheel from 0 to 1: blue near 0.6, red at 0."},
	},
	"swarm": {
		"count": {"label": "Members", "type": "sampled", "default": 7,
			"blurb": "How many prisms fly in the blue strand."},
		"count_red": {"label": "Red members", "type": "sampled", "default": null,
			"blurb": "How many fly in the red strand once the helix opens. Unset, as many as the blue."},
		"spacing": {"label": "Spacing", "type": "sampled", "default": 0.45,
			"blurb": "The distance between one member and the next along the track."},
		"head": {"label": "Head", "type": "sampled", "default": 3.6,
			"blurb": "How far ahead of the camera the formation's lead flies."},
		"size": {"label": "Size", "type": "sampled", "default": 0.42, "blurb": "How large each member is."},
		"helix": {"label": "Helix", "type": "sampled", "default": 1.15,
			"blurb": "How tightly the two strands wind once the track opens into a double helix."},
		"r_min": {"label": "Nearest", "type": "sampled", "default": 0.30, "blurb": "The helix's radius at its narrowest."},
		"r_max": {"label": "Widest", "type": "sampled", "default": 0.95, "blurb": "The helix's radius at its widest."},
		"hue": {"label": "Hue", "type": "sampled", "default": 0.6, "blurb": "The blue strand's color."},
		"hue_red": {"label": "Red hue", "type": "sampled", "default": 0.0, "blurb": "The red strand's color."},
		"bank": {"label": "Banks", "type": "choice", "options": ["", "left", "right"], "default": "",
			"blurb": "Which way the track curves. Unset, by the seed."},
		"lead": {"label": "Lead", "type": "actor", "default": null,
			"blurb": "An actor carried in from the entry before whose prism becomes the first blue member."},
		"lead_red": {"label": "Red lead", "type": "actor", "default": null,
			"blurb": "An actor carried in whose prism becomes the red strand's lead, waiting until the helix opens."},
	},
	"puppet": {
		"rig": {"label": "Rig", "type": "text", "default": "",
			"blurb": "Which puppet: its name on the library's puppets shelf, or the folder of a rig by its path."},
		"height": {"label": "Height", "type": "sampled", "default": 1.2,
			"blurb": "How tall it stands, feet to top, in the stage's units (the frame is about 1.8 tall at the default camera's distance)."},
		"facing": {"label": "Faces", "type": "choice", "options": ["", "left", "right"], "default": "",
			"blurb": "Which way it looks. Unset, as it is drawn (one drawn from the front counts as facing right)."},
		"shade": {"label": "Shade", "type": "sampled", "default": 0.0,
			"blurb": "How dark it is drawn: 0 its own colors, 1 a black silhouette against the sky (a far shot at night). `set` and `ramp` move it."},
		"on_ground": {"label": "On the ground", "type": "toggle", "default": false,
			"blurb": "Keeps its feet on the line its set's ground was traced along (a hill's ridge), wherever it goes across; the height its place gives is not used."},
	},
	"backdrop": {
		"picture": {"label": "Picture", "type": "text", "default": "",
			"blurb": "The painted set: its name on the library's sets shelf, or a picture's path."},
		"width": {"label": "Width", "type": "sampled", "default": 0.0,
			"blurb": "How wide it hangs, in the stage's units. 0 covers the frame at its distance, with room for the camera to move."},
	},
}


## Build an actor from a storyboard cast entry. `raw_cfg` is the un-sampled entry
## (ranges intact); each instance draws its own values from [param rng].
static func make(kind: String, rng: RandomNumberGenerator, raw_cfg: Dictionary) -> Actor:
	if not REGISTRY.has(kind) and not FileAccess.file_exists(Data.path_of("bodies", kind)):
		push_warning("ghost: unknown actor kind '%s' (have: %s)" % [kind, ", ".join(REGISTRY.keys())])
		return null
	var cfg: Dictionary = Storyboard.sample(raw_cfg, rng)
	var a: Actor
	match String(REGISTRY.get(kind, "body")):
		"body":
			a = body_actor(Data.read("bodies", kind, SCHEMA))
		"swarm":
			a = SwarmActor.new()
		"puppet":
			a = PuppetActor.new()
		"backdrop":
			a = BackdropActor.new()
	a.id = String(cfg.get("id", kind))
	a.kind = kind
	a.spec = cfg
	a.pos = _vec3(cfg.get("at"), Vector3.ZERO)
	a.home = a.pos
	a.fade = 0.0 if bool(cfg.get("hidden", false)) else 1.0
	a.setup(int(cfg.get("seed", rng.randi())), cfg, rng)
	return a


## The actor for a body [param row] of data/bodies/ describes, by its form.
static func body_actor(row: Dictionary) -> BodyActor:
	var a: BodyActor = BallActor.new() if String(row["form"]) == "ball" else SolidActor.new()
	a.row = row
	return a


static func _vec3(v: Variant, fallback: Vector3) -> Vector3:
	if typeof(v) == TYPE_ARRAY and (v as Array).size() == 3:
		var arr: Array = v
		return Vector3(float(arr[0]), float(arr[1]), float(arr[2]))
	return fallback


## A split under way ([Actions.Split]): the twin it buds into (`to`), its seed, how thick the tie
## still is (`waist`, 1 .. 0), how hard the two pull (`tug`, 0 .. 1) and the seconds since it tore (`snap`, -1 before) - drawn
## as a ball's membrane or a solid's bond.
class Mit extends RefCounted:
	var to := ""
	var seed := 0
	var waist := 1.0
	var tug := 0.0
	var snap := -1.0


## A member's place in a formation ([Actions.Form]), held by the stage every frame ([method Actions.Form.hold]): the shape's
## center, the member's offset in it, its lean and its angle turning at its rate, how far it has come (`e`, 0 .. 1) from where
## it set off (`from`, `from_q`, bowing out by `side`), the size it grows or shrinks to, and whether it has taken that size.
class Place extends RefCounted:
	var center := Vector3.ZERO
	var offset := Vector3.ZERO
	var tilt := 0.0
	var angle := 0.0
	var rate := 0.0
	var e := 0.0
	var from := Vector3.ZERO
	var from_q := Quaternion()
	var side := Vector3.ZERO
	var scale_from := 0.3
	var scale_to := 0.3
	var sized := false


## The base performer. Subclasses own a body and know how to advance and draw it;
## everything a verb steers lives here.
class Actor extends RefCounted:
	var id := ""
	var kind := ""
	var spec := {}:                   # the sampled config this instance was built from
		set(v):
			spec = v
			on_ground = bool(v.get("on_ground", false))
	var on_ground := false            # ...whether it stands on the backdrop's ground (`on_ground`)
	var body: RefCounted = null       # the live DiscBall / EdgedSolid / ...
	var pos := Vector3.ZERO           # current world slot
	var home := Vector3.ZERO          # anchor (sway strains pos away from home)
	var scale := 0.3                  # world size (an eye's radius, a prism's footprint)
	var hue := 0.6
	var fade := 1.0                   # 0 hidden .. 1 shown (verbs reveal/dissolve via this)
	var time_scale := 1.0             # tempo lever (specialize): scales the body's clock
	var drive_gain := 1.0             # how hard the audio drives the body
	var state := {}                   # verb scratch - see the class doc
	var tremble := 0.0                # strain a verb lays on it (0 none): a jiggle, and light gathered round it
	var shake := 0.0                  # a shake verb's jolt (0 none)
	var focus: Variant = null         # where a look verb aims it (a Vector3; null: none fed)
	var focus_age := 0.0              # ...seconds since a verb last fed it
	var div: Variant = null           # one eye's rare stray off the shared focus (a Vector3; null: none)
	var still := 0.0                  # how far a hold_still verb has damped its own spin (0 not at all .. 1)
	var lock_to := ""                 # the actor a lock verb has it turn as one with ("" none; desync lets go)
	var mit: Mit = null               # a split under way (null: none)
	var form: Place = null            # its place in a formation (null: in none; a leave takes it out)
	var pulsing := false              # whether a pulse breathes its drawn size ([method draw_scale]) ...
	var pulse_amp := 0.0              # ...by how much
	var pulse_rate := 1.0             # ...and how fast
	var vine: Variant = null          # a sprout verb's stem as it grows ({base, c1, c2, tip, g, ...}; null: none)
	var crys: Variant = null          # a crystallize verb's cage as it creeps ({k, facet, seed, hue}; null: none)
	var split_k := 0.0                # a swarm's helix opened (0 .. 1)
	var travel := 0.0                 # ...how far it has flown down its track
	var gather := 1.0                 # ...how far its members have formed up
	var lane := 0.0                   # ...how far through a leap to the other strand
	var shade := 0.0                  # how far a silhouette darkens it (0 its own colors .. 1)
	var _t := 0.0                     # local clock (jitter phases, pulse breathing)

	## What it hands a stage that grows out of this one, by name: `body`, itself, for another to take the live body and its
	## color from; `spot`, where it is on the screen (unit fractions) through [param lens], prepared; `x`, how far right it
	## stands; `focus`, the point it looks at (null: none); else a parameter ([method get_param]).
	func hand(what: String, lens: Lens3D) -> Variant:
		match what:
			"body":
				return self
			"spot":
				var pj := lens.project(pos)
				return Vector2(pj.x, pj.y)
			"x":
				return pos.x
			"focus":
				return focus
		return get_param(what)

	## Takes [param v], handed by another stage under one of the names [method hand] answers: a `spot` keeps it as far from
	## [param lens] as it stands.
	func take(what: String, v: Variant, lens: Lens3D) -> void:
		match what:
			"body":
				if v is Actor and (v as Actor).kind == kind:
					body = (v as Actor).body
					hue = (v as Actor).hue
					_t = (v as Actor)._t
			"spot":
				if v is Vector2:
					var d := lens.depth(pos) / lens._focal
					pos = lens.eye + lens._f * d * lens._focal + lens._r * ((v as Vector2).x * d) - lens._u \
						* ((v as Vector2).y * d)
					home = pos
			"x":
				pos.x = float(v)
				home = pos
			"focus":
				focus = v
				focus_age = 0.0
			_:
				set_param(what, float(v))

	func setup(_seed: int, _cfg: Dictionary, _rng: RandomNumberGenerator) -> void:
		pass

	func update(_f: AudioFeatures, _dt: float, _acts: StageActs) -> void:
		pass

	## Depth-sortable draw items: [{d: camera depth, call: Callable}]. The stage
	## collects every actor's items, sorts far-first, and runs the callables.
	func draw_items(_acts: StageActs, _lens: Lens3D, _u: float) -> Array:
		return []

	## Carried into the stage of [param _acts] by a cut ([method Stage.begin_morph]), before the stage it came from goes: an actor
	## drawn as a node of its own moves it to that stage's scene.
	func moved_to(_acts: StageActs) -> void:
		pass

	## The drawn size: `scale` breathing with a latched pulse ({amp, rate}), if any.
	func draw_scale() -> float:
		var s := scale
		if pulsing:
			return s * (1.0 + pulse_amp * sin(_t * pulse_rate))
		return s

	## The drawn slot: the choreographed position.
	func draw_pos() -> Vector3:
		return pos

## Generic parameter access for the set/ramp verbs. Unknown names land in `state` so kind classes can
## expose their own levers.
	func set_param(name: String, v: float) -> void:
		match name:
			"scale": scale = v
			"fade": fade = v
			"hue": hue = v
			"time_scale": time_scale = v
			"drive": drive_gain = v
			"tremble": tremble = v
			"still": still = v
			"split_k": split_k = v
			"travel": travel = v
			"gather": gather = v
			"lane": lane = v
			"shade": shade = v
			_: state[name] = v

	func get_param(name: String) -> float:
		match name:
			"scale": return scale
			"fade": return fade
			"hue": return hue
			"time_scale": return time_scale
			"drive": return drive_gain
			"tremble": return tremble
			"still": return still
			"split_k": return split_k
			"travel": return travel
			"gather": return gather
			"lane": return lane
			"shade": return shade
			_: return float(state.get(name, 0.0))


## An actor that is one body of data/bodies/: what the two forms share of its row ([constant SCHEMA]).
class BodyActor extends Actor:
	var row := {}                     # its row, read-only
	var _energy := 0.0                # how much the music's energy rouses it ...
	var _beat := 0.0                  # ...and its beat
	var _shake := 0.0                 # how far it shakes as it strains ...
	var _rouses := 0.0                # ...and how much that rouses it

	## Its size and hue, what its cast says or its row draws (always drawn, so a size given moves no other draw).
	func setup(_seed_value: int, cfg: Dictionary, rng: RandomNumberGenerator) -> void:
		scale = float(cfg.get("scale", Draws.drawn(row["size"], rng)))
		hue = float(cfg.get("hue", Draws.drawn(row["hue"], rng)))
		_energy = row["hears"]["energy"]
		_beat = row["hears"]["beat"]
		_shake = row["strain"]["shake"]
		_rouses = row["strain"]["rouses"]

	## How roused it is now (0..1): by what it hears, and by a strain on it.
	func _roused(f: AudioFeatures) -> float:
		var drive := clampf((f.energy * _energy + f.beat * _beat) * drive_gain, 0.0, 1.0)
		return clampf(drive + tremble * _rouses, 0.0, 1.0)

	## Where a strain's fast vibration has it now.
	func _shaken() -> Vector3:
		var p := draw_pos()
		if tremble <= 0.001:
			return p
		return p + Vector3((sin(_t * 61.0) + 0.6 * sin(_t * 97.0 + 1.3)) * 0.5,
			(sin(_t * 71.0 + 0.7) + 0.6 * sin(_t * 113.0)) * 0.5, 0.0) * (_shake * tremble)


## A lit ball that looks ([DiscBall]) on a slot. Where it faces is driven by a look verb feeding `focus` (two that share one
## converge); when no verb has fed it for a moment it looks about by itself.
class BallActor extends BodyActor:
	var _light := Color.WHITE         # what gathers round it as it trembles
	var _tie := {}                    # the colors of what joins it to another: name -> Color

	func setup(seed_value: int, cfg: Dictionary, rng: RandomNumberGenerator) -> void:
		super(seed_value, cfg, rng)
		scale = float(cfg.get("radius", scale))
		body = DiscBall.new(row, seed_value, hue)
		_light = Color(String(row["strain"]["light"]))
		for k: String in row["tie"]:
			_tie[k] = Color(String(row["tie"][k]))
		if cfg.get("light") != null:
			_light = Color.from_hsv(fposmod(float(cfg["light"]), 1.0), 0.30, 1.0)

	## Its `gaze` too: which way the ball is turned, and taken, looked along.
	func hand(what: String, lens: Lens3D) -> Variant:
		return (body as DiscBall).aim if what == "gaze" else super.hand(what, lens)

	func take(what: String, v: Variant, lens: Lens3D) -> void:
		if what != "gaze":
			super.take(what, v, lens)
		elif v is Vector2:
			var g := v as Vector2
			(body as DiscBall).aim = g
			super.take("focus", pos + Basis.from_euler(Vector3(g.y, g.x, 0.0)) * Vector3(0, 0, 6.0), lens)

	func set_param(name: String, v: float) -> void:
		match name:
			"hue":
				hue = v
				(body as DiscBall).hue = v
			"dilate": (body as DiscBall).open_bias = v
			"lid": (body as DiscBall).shut = v
			"iris": (body as DiscBall).disc_fade = v
			_: super.set_param(name, v)

	func get_param(name: String) -> float:
		match name:
			"hue": return (body as DiscBall).hue
			"dilate": return (body as DiscBall).open_bias
			"lid": return (body as DiscBall).shut
			"iris": return (body as DiscBall).disc_fade
			_: return super.get_param(name)

	func update(f: AudioFeatures, dt: float, _acts: StageActs) -> void:
		_t += dt
		var ball := body as DiscBall
		if focus != null:
			ball.autonomous = false
			ball.look_at_point(pos, focus)
			if div != null:
				ball.target += div              # the rare stray of one of a pair
			focus_age += dt
			if focus_age > 0.8:                         # the look verb went quiet
				focus = null
		else:
			ball.autonomous = true
		ball.update(dt * time_scale, _roused(f))

	func draw_items(acts: StageActs, lens: Lens3D, u: float) -> Array:
		var stage := acts.scene
	# The sprout vine draws even while the ball is still unfruited (fade 0): the plant precedes the fruit.
		var pre := []
		if vine is Dictionary:
			var vd: Dictionary = vine
			pre.append({"d": lens.depth(pos) + 0.10, "call": func() -> void:
				_draw_vine(stage, lens, u, vd)})
		if fade <= 0.003:
			return pre
		var p := _shaken()
		var tr := tremble
		var items := []
		if tr > 0.001:
			# the riser: a soft light gathers round it as it vibrates
			var pj := lens.project(p)
			if pj.z > lens.near:
				var light_p := p
				items.append({"d": lens.depth(p) + 0.01, "call": func() -> void:
					_draw_riser_light(stage, lens, u, light_p, tr)})
		items.append_array(pre)
		var ball := body as DiscBall
		var at := p
		var r := draw_scale()
		var a := fade
		items.append({"d": lens.depth(p), "call": func() -> void:
			ball.draw(stage, lens, u, at, r, a)})
	# The mitosis membrane: while the split verb holds `mit`, a stretchy tissue bridge connects
	# this ball to its budding twin, drawn just behind both so the spheres cap its ends and only
	# the strained middle shows.
		if mit != null:
			var other := acts.actor(mit.to)
			if other != null:
				var m := mit
				items.append({"d": lens.depth(p) + 0.08, "call": func() -> void:
					_draw_membrane(stage, lens, u, m, other)})
	# The crystallization cage: while the crystallize verb stashes `crys`, frost-like crystal edges
	# creep across the ball, drawn just in front of it.
		if crys is Dictionary and fade > 0.003:
			var cr: Dictionary = crys
			items.append({"d": lens.depth(p) - 0.05, "call": func() -> void:
				_draw_crystal_cage(stage, lens, u, cr)})
		return items

	# Frost taking the ball: seeded chord edges that each grow outward from their midpoint in a staggered
	# wave, brightening and pulling tight as the faceting sets in, with vertex glints where edges complete
	# and a cold rim.
	func _draw_crystal_cage(stage: GhostScene, lens: Lens3D, u: float, cr: Dictionary) -> void:
		var pj := lens.project(draw_pos())
		if pj.z <= lens.near:
			return
		var c := Vector2(pj.x, pj.y) * u
		var r := draw_scale() * lens._focal / maxf(0.1, pj.z) * u
		if r < 2.0:
			return
		var k := clampf(float(cr.get("k", 0.0)), 0.0, 1.0)
		var facet := clampf(float(cr.get("facet", 0.0)), 0.0, 1.0)
		var seed: int = int(cr.get("seed", 0))
		var hue := clampf(float(cr.get("hue", 0.6)), 0.0, 1.0)
		var ice := Color.from_hsv(hue, 0.30, 1.0)
		var tight := 1.0 - 0.12 * facet                    # the cage pulls in as it sets
		var lw: float = maxf(1.2, r * 0.022)
		var edges := 16
		for j in edges:
			var h1 := float(hash([seed, j, 1]) % 10000) / 10000.0
			var h2 := float(hash([seed, j, 2]) % 10000) / 10000.0
			var h3 := float(hash([seed, j, 3]) % 10000) / 10000.0
			var h4 := float(hash([seed, j, 4]) % 10000) / 10000.0
			var a1 := h1 * TAU
			var a2 := a1 + 0.5 + h2 * 1.1                  # chord span
			var f1 := (0.55 + 0.45 * h3) * tight
			var f2 := (0.55 + 0.45 * h4) * tight
			var pa := c + Vector2(cos(a1), sin(a1)) * (r * f1)
			var pb := c + Vector2(cos(a2), sin(a2)) * (r * f2)
			# Staggered growth: each edge extends from its midpoint outward in its window.
			var start := 0.7 * float(hash([seed, j, 5]) % 1000) / 1000.0
			var g := clampf((k - start) / 0.25, 0.0, 1.0)
			if g <= 0.0:
				continue
			var qa := pa.lerp(pb, 0.5 - 0.5 * g)
			var qb := pa.lerp(pb, 0.5 + 0.5 * g)
			var a := (0.30 + 0.45 * facet) * fade
			stage.draw_line(qa, qb, Color(ice.r, ice.g, ice.b, a), lw, true)
			if g >= 1.0 and facet > 0.05:                  # completed edges glint at the joints
				var ga := (0.35 + 0.4 * facet) * fade
				stage.draw_circle(pa, lw * 1.1, Color(1, 1, 1, ga))
				stage.draw_circle(pb, lw * 1.1, Color(1, 1, 1, ga))
		# A cold rim as the freeze sets in.
		if facet > 0.02:
			var rim := 30
			var pts := PackedVector2Array()
			for i in rim + 1:
				var th := TAU * float(i) / float(rim)
				pts.append(c + Vector2(cos(th), sin(th)) * (r * 1.015))
			stage.draw_polyline(pts, Color(ice.r, ice.g, ice.b, 0.28 * facet * fade), lw * 0.8, true)

	# The stretchy connective tissue of the split: a metaball-style neck between the two projected balls,
	# drooping under its own weight, veined and wet-lit, thinning to slimy strands and, after the snap,
	# leaving retracting nubs and a pair of dangling remnants. Shapes derive from `m.seed`, so the same show
	# tears the same way.
	func _draw_membrane(stage: GhostScene, lens: Lens3D, u: float, m: Mit, other: Actor) -> void:
		var p1 := lens.project(draw_pos())
		var p2 := lens.project(other.draw_pos())
		if p1.z <= lens.near or p2.z <= lens.near:
			return
		var c1 := Vector2(p1.x, p1.y) * u
		var c2 := Vector2(p2.x, p2.y) * u
		var r1 := draw_scale() * lens._focal / maxf(0.1, p1.z) * u
		var r2: float = float(other.draw_scale()) * lens._focal / maxf(0.1, p2.z) * u
		var d := c2 - c1
		var L := d.length()
		if L < 1.0 or r2 < 1.0:
			return
		var dir := d / L
		var n := Vector2(-dir.y, dir.x)
		if n.y > 0.0:
			n = -n                                     # n points screen-up; droop is -n
		var waist := clampf(m.waist, 0.0, 1.0)
		var snap_t := m.snap
		var seed := m.seed
		var alpha := clampf(minf(fade, float(other.fade)), 0.0, 1.0)
		if snap_t >= 0.0:
			_draw_membrane_torn(stage, c1, c2, dir, n, r1, r2, snap_t, seed, alpha)
			return
		# --- the intact bridge ---
		var w1 := r1 * 0.66
		var w2 := r2 * 0.74
		var wm := minf(r1, r2) * 0.78 * pow(waist, 1.35)   # the waist starves as the bud pulls
		var droop := L * 0.085 * (1.0 - waist) * clampf(L / maxf(r1, 1.0) - 1.2, 0.0, 1.0)
		var segs := 24
		var mid := PackedVector2Array()
		var wid := PackedFloat32Array()
		for i in segs + 1:
			var t := float(i) / float(segs)
			var c := c1.lerp(c2, t)
			c -= n * (sin(PI * t) * droop)             # the tissue sags under its own weight
			mid.append(c)
			wid.append((1.0 - t) * (1.0 - t) * w1 + 2.0 * (1.0 - t) * t * wm + t * t * w2)
		# Layered flesh: shadowed outer sheet, brighter core, a wet specular streak.
		stage.draw_colored_polygon(_membrane_poly(mid, wid, n, 1.0), Color(_tie["sheet"] as Color, 0.92 * alpha))
		stage.draw_colored_polygon(_membrane_poly(mid, wid, n, 0.58), Color(_tie["core"] as Color, 0.9 * alpha))
		var streak := PackedVector2Array()
		for i in segs + 1:
			streak.append(mid[i] + n * (wid[i] * 0.28))
		stage.draw_polyline(streak, Color(_tie["wet"] as Color, 0.20 * alpha), maxf(1.2, wm * 0.26), true)
		# Irritated veins, angrier as the waist starves.
		var vein_a := (0.20 + 0.5 * (1.0 - waist)) * alpha
		for v in 2:
			var ph := float(hash([seed, "vein", v]) % 628) * 0.01
			var off := (0.30 + 0.22 * float(v)) * (1.0 if v == 0 else -1.0)
			var vp := PackedVector2Array()
			for i in segs + 1:
				var t := float(i) / float(segs)
				var wob := sin(t * 9.0 + ph) * 0.14
				vp.append(mid[i] + n * (wid[i] * (off + wob)))
			stage.draw_polyline(vp, Color(_tie["vein"] as Color, vein_a), maxf(1.4, minf(r1, r2) * 0.030), true)
		# Near the tear: the sheet has already given way to a few slimy strands.
		if waist < 0.42:
			var sag_amp := L * 0.10
			for s in 3:
				var hh := float(hash([seed, "strand", s]) % 1000) / 1000.0
				var y0 := (hh - 0.5) * 1.2
				var a0 := c1 + dir * (r1 * 0.85) + n * (w1 * y0 * 0.5)
				var a1 := c2 - dir * (r2 * 0.85) + n * (w2 * y0 * 0.5)
				var strand := PackedVector2Array()
				for i in 13:
					var t := float(i) / 12.0
					var c := a0.lerp(a1, t)
					c -= n * (sin(PI * t) * sag_amp * (0.6 + hh))
					strand.append(c)
				var sa := clampf((0.42 - waist) / 0.42, 0.0, 1.0) * 0.8 * alpha
				stage.draw_polyline(strand, Color(_tie["strand"] as Color, sa), maxf(1.4, minf(r1, r2) * 0.045), true)

	# After the snap: the neck is gone; each ball keeps a small retracting nub where it tore, and a slack
	# remnant strand swings from each side before wicking away.
	func _draw_membrane_torn(stage: GhostScene, c1: Vector2, c2: Vector2, dir: Vector2, n: Vector2,
			r1: float, r2: float, snap_t: float, seed: int, alpha: float) -> void:
		var g := clampf(1.0 - snap_t / 0.75, 0.0, 1.0)
		if g <= 0.0:
			return
		for side in 2:
			var c := c1 if side == 0 else c2
			var r := r1 if side == 0 else r2
			var toward := dir if side == 0 else -dir
			# The nub: a teardrop bump easing back into the ball.
			var base := c + toward * (r * 0.94)
			var nubs := 4
			for i in nubs:
				var t := float(i) / float(nubs - 1)
				var rr := r * 0.16 * g * (1.0 - t * 0.75)
				if rr < 0.6:
					continue
				var pcen := base + toward * (r * 0.16 * g * t) - n * (rr * 0.35 * t)
				stage.draw_circle(pcen, rr, Color(_tie["stub"] as Color, 0.8 * g * alpha))
			stage.draw_circle(base + toward * (r * 0.05), r * 0.10 * g, Color(_tie["shine"] as Color, 0.25 * g * alpha))
			# The dangling remnant: a slack filament swinging from the tear point.
			var hh := float(hash([seed, "rem", side]) % 1000) / 1000.0
			var sway := sin(snap_t * (7.0 + 4.0 * hh) + hh * 6.0) * 0.35
			var len := r * (0.55 + 0.3 * hh) * g
			var rem := PackedVector2Array()
			for i in 9:
				var t := float(i) / 8.0
				rem.append(base + toward * (len * t * (0.4 + sway * t)) - n * (len * t * t * (1.1 - absf(sway))))
			stage.draw_polyline(rem, Color(_tie["rest"] as Color, 0.55 * g * alpha), maxf(1.0, r * 0.045 * g), true)

	# The sprout's plant-arm: a tapered ribbon along a cubic crook (base -> c1 -> c2 -> hanging tip), revealed
	# to fraction `g` of its length (growth extends it, the post-detach retreat slides it back). A dark
	# fleshy-green stem with a brighter spine, a wet edge highlight and a couple of seeded leaf nubs.
	func _draw_vine(stage: GhostScene, lens: Lens3D, u: float, v: Dictionary) -> void:
		# Shed petals first - they keep falling even as the stem retreats away.
		for pt: Variant in v.get("petals", []):
			var pp := lens.project(pt.p as Vector3)
			if pp.z <= lens.near:
				continue
			var pc := Vector2(pp.x, pp.y) * u
			var ps: float = float(pt.size) * lens._focal / maxf(0.1, pp.z) * u
			var ca := cos(float(pt.ang))
			var sa := sin(float(pt.ang))
			var oval := PackedVector2Array()
			for i in 10:
				var th := TAU * float(i) / 10.0
				var lx := cos(th) * ps
				var ly := sin(th) * ps * 0.52
				oval.append(pc + Vector2(lx * ca - ly * sa, lx * sa + ly * ca))
			stage.draw_colored_polygon(oval, Color.from_hsv(0.965, 0.38, 0.60, float(pt.a)))
		var g := clampf(float(v.get("g", 0.0)), 0.0, 1.0)
		if g <= 0.015:
			return
		var b: Vector3 = v.base
		var c1: Vector3 = v.c1
		var c2: Vector3 = v.c2
		var tip: Vector3 = v.tip
		var seed: int = int(v.get("seed", 0))
		var hue := float(v.get("hue", 0.3))
		var r := float(v.get("r", 0.3))
		var segs := 24
		var mid := PackedVector2Array()
		var wid := PackedFloat32Array()
		for i in segs + 1:
			var tc := g * float(i) / float(segs)           # position along the FULL curve
			var p3 := _bez(b, c1, c2, tip, tc)
			var pj := lens.project(p3)
			if pj.z <= lens.near:
				return
			mid.append(Vector2(pj.x, pj.y) * u)
			wid.append(r * lerpf(0.30, 0.11, tc) * lens._focal / maxf(0.1, pj.z) * u)
		var nrm := PackedVector2Array()
		for i in segs + 1:
			var tan := mid[mini(i + 1, segs)] - mid[maxi(i - 1, 0)]
			if tan.length() < 0.001:
				tan = Vector2(0, -1)
			nrm.append(Vector2(-tan.y, tan.x).normalized())
	# The stem body: thick line segments with joint-fill discs, no polygons, so the tight crook (where
	# ribbon quads twist into bowties) cannot fail to triangulate. The width tapers stepwise along the
	# 24 segments.
		var flesh := Color.from_hsv(hue, 0.50, 0.27)
		for i in segs:
			if mid[i].distance_to(mid[i + 1]) < 0.5:
				continue                       # a just-sprouted stem is pixels long - skip
			stage.draw_line(mid[i], mid[i + 1], flesh, wid[i] + wid[i + 1], true)
			stage.draw_circle(mid[i + 1], (wid[i] + wid[i + 1]) * 0.5, flesh)
		stage.draw_circle(mid[0], wid[0], flesh)
		stage.draw_polyline(mid, Color.from_hsv(hue, 0.40, 0.46),
			maxf(1.2, wid[segs / 2] * 0.85), true)
		var edge := PackedVector2Array()
		for i in segs + 1:
			edge.append(mid[i] + nrm[i] * (wid[i] * 0.55))
		stage.draw_polyline(edge, Color(0.72, 0.88, 0.70, 0.28), maxf(1.0, wid[0] * 0.22), true)
		# Leaf nubs at seeded positions along the revealed stem.
		for lf in 2:
			var ht := 0.25 + 0.35 * float(hash([seed, "leaf", lf]) % 1000) / 1000.0
			if g < ht + 0.05:
				continue
			var i := clampi(int(ht / g * float(segs)), 1, segs - 1)
			if wid[i] < 1.2:
				continue                       # too small to shape - a degenerate triangle
			var side := 1.0 if lf == 0 else -1.0
			var along := (mid[i + 1] - mid[i - 1]).normalized()
			var apex := mid[i] + nrm[i] * (side * wid[i] * 3.2) + along * (wid[i] * 1.4)
			stage.draw_colored_polygon(PackedVector2Array([
				mid[i] - along * wid[i], mid[i] + along * wid[i], apex]),
				Color.from_hsv(hue + 0.02, 0.48, 0.38))

	func _bez(b: Vector3, c1: Vector3, c2: Vector3, tip: Vector3, t: float) -> Vector3:
		var s := 1.0 - t
		return b * (s * s * s) + c1 * (3.0 * s * s * t) + c2 * (3.0 * s * t * t) + tip * (t * t * t)

	# The closed outline of the bridge sheet at a width fraction (top edge out, bottom back).
	func _membrane_poly(mid: PackedVector2Array, wid: PackedFloat32Array, n: Vector2, frac: float) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for i in mid.size():
			pts.append(mid[i] + n * (wid[i] * frac))
		for i in range(mid.size() - 1, -1, -1):
			pts.append(mid[i] - n * (wid[i] * frac))
		return pts

	# A soft radial glow gathering on the ball as it trembles - "light building around it".
	func _draw_riser_light(stage: GhostScene, lens: Lens3D, u: float, p: Vector3, k: float) -> void:
		var pj := lens.project(p)
		if pj.z <= lens.near:
			return
		var c := Vector2(pj.x, pj.y) * u
		var base := scale * lens._focal / maxf(0.1, pj.z) * u
		var rings := 6
		for i in rings:
			var fr := 1.0 - float(i) / float(rings - 1)
			var rr := base * (1.2 + 3.0 * fr) * (0.7 + 0.5 * k)
			stage.draw_circle(c, rr, Color(_light.r, _light.g, _light.b, clampf(0.05 * k * (1.0 - 0.85 * fr), 0.0, 0.3)))


## A solid of lit edges ([EdgedSolid]) on a slot, drawn through the projected-slot bridge (world slot ->
## screen center + perspective scale) so it lines up with 3D bodies sharing the lens.
class SolidActor extends BodyActor:
	var _spin := 1.0                  # eases toward 0 while state.still holds the body

	func setup(seed_value: int, cfg: Dictionary, rng: RandomNumberGenerator) -> void:
		super(seed_value, cfg, rng)
		body = EdgedSolid.new(row, seed_value)

	func update(f: AudioFeatures, dt: float, _acts: StageActs) -> void:
		_t += dt
		var solid := body as EdgedSolid
		solid.update(dt * time_scale, _roused(f))
		# hold_still: damp the body's own spin toward rest (it keeps breathing).
		var want := 1.0 - clampf(still, 0.0, 1.0)
		_spin = lerpf(_spin, want, 1.0 - exp(-4.0 * dt))
		if _spin < 0.999:
			solid.spin *= (0.02 + 0.98 * _spin)

	func draw_items(acts: StageActs, lens: Lens3D, u: float) -> Array:
		var stage := acts.scene
		if fade <= 0.003:
			return []
		var pj := lens.project(_shaken())
		if pj.z <= lens.near:
			return []
		var solid := body as EdgedSolid
		var center := Vector2(pj.x, pj.y) * u
		var px := draw_scale() * lens._focal / maxf(0.1, pj.z) * u * 1.15
		var h := fposmod(hue, 1.0)
		var a := fade
		var items := [{"d": pj.z, "call": func() -> void: solid.draw(stage, center, px, h, a)}]
		# a split's bond: while the split verb holds `mit`, strands tie this one to its budding twin
		if mit != null:
			var other := acts.actor(mit.to)
			if other != null and other.fade > 0.003:
				var m := mit
				items.append({"d": pj.z + 0.08, "call": func() -> void:
					_draw_bond(stage, lens, u, m, other)})
		return items

	# The bond a dividing solid pulls against: three strands to its twin that spread while thick and pull straight,
	# thin and bright as the pull stretches them (`waist` starves to 0), quivering with the strain, faster and
	# brighter as the tug-of-war goes on (`tug`); at the snap they tear, and a stub at each end whips back into its
	# solid.
	func _draw_bond(stage: GhostScene, lens: Lens3D, u: float, m: Mit, other: Actor) -> void:
		var pa := lens.project(pos)
		var pb := lens.project(other.pos)
		if pa.z <= lens.near or pb.z <= lens.near:
			return
		var a2 := Vector2(pa.x, pa.y) * u
		var b2 := Vector2(pb.x, pb.y) * u
		var dir := b2 - a2
		var far := dir.length()
		if far < 1.0:
			return
		var along := dir / far
		var n := Vector2(-along.y, along.x)
		var waist := clampf(m.waist, 0.0, 1.0)
		var strain := 1.0 - waist
		var tug := clampf(m.tug, 0.0, 1.0)
		var snap := m.snap
		var ca := Color.from_hsv(fposmod(hue, 1.0), 0.55, 1.0)
		var cb := Color.from_hsv(fposmod(other.hue, 1.0), 0.55, 1.0)
		var shown := minf(fade, other.fade)
		var width := maxf(1.0, u * 0.0035 * (0.35 + waist))
		if snap < 0.0:
			var col := ca.lerp(cb, 0.5)
			col.a = clampf(0.15 + 0.55 * strain + 0.2 * tug, 0.0, 1.0) * shown
			var ph0 := float(m.seed % 13)
			for s in 3:
				var bow := (float(s) - 1.0) * far * 0.09 * waist
				var pts := PackedVector2Array()
				for i in 13:
					var t := float(i) / 12.0
					var quiver := sin(_t * (23.0 + 30.0 * tug) + ph0 + float(s) * 2.1 + t * 9.0) * far * (0.012 + 0.018 * tug) \
						* strain
					pts.append(a2.lerp(b2, t) + n * (sin(PI * t) * (bow + quiver)))
				stage.draw_polyline(pts, col, width, true)
		elif snap < 0.3:
			var k := snap / 0.3
			var stub := far * 0.35 * (1.0 - k) * (1.0 - k)
			stage.draw_line(a2, a2 + along * stub, Color(ca.r, ca.g, ca.b, 0.6 * (1.0 - k) * shown), width, true)
			stage.draw_line(b2, b2 - along * stub, Color(cb.r, cb.g, cb.b, 0.6 * (1.0 - k) * shown), width, true)


## A formation of solids, each the body [constant MEMBER], streaming along an invisible track into the void: a group actor (many
## bodies, one performer), as the swarm's coordinated strand math is one thing, not N choreographies. Verbs steer it through
## state: `gather` (members ease in one at a time), `travel` (flown distance, the fly verb), `split_k` (the track opens into a
## double helix; the red strand fades in on the other winding), `lane` (the bank-and-jump to the far strand). config: count /
## count_red / spacing / head / size / helix / r_min / r_max / hue (blue strand) / hue_red / bank ("left" / "right"; by seed
## otherwise) / lead (an actor id whose live body becomes member 0 across a carry).
class SwarmActor extends Actor:
	const MEMBER := "prism"           # the body of data/bodies/ each member is
	var _blue: Array[EdgedSolid] = [] # one a blue member (0 = the lead)
	var _red: Array[EdgedSolid] = []
	var _entry: Array = []            # per blue member: fly-in origin (unit fractions)
	var _bank := 1.0
	var _spacing := 0.45
	var _head := 3.6
	var _size := 0.42
	var _helix := 1.15
	var _r_min := 0.30
	var _r_max := 0.95
	var _hue_red := 0.0
	var _stag := 0.1                  # gather stagger per member (fraction of the gather)

	func setup(seed_value: int, cfg: Dictionary, rng: RandomNumberGenerator) -> void:
		var seeded := RandomNumberGenerator.new()
		seeded.seed = seed_value
		hue = float(cfg.get("hue", 0.6))
		_hue_red = float(cfg.get("hue_red", 0.0))
		_spacing = float(cfg.get("spacing", 0.45))
		_head = float(cfg.get("head", 3.6))
		_size = float(cfg.get("size", 0.42))
		_helix = float(cfg.get("helix", 1.15))
		_r_min = float(cfg.get("r_min", 0.30))
		_r_max = float(cfg.get("r_max", 0.95))
		match String(cfg.get("bank", "")):
			"left":
				_bank = -1.0
			"right":
				_bank = 1.0
			_:
				_bank = 1.0 if seeded.randf() < 0.5 else -1.0
		var member := Data.read("bodies", MEMBER, SCHEMA)
		var count := maxi(1, int(cfg.get("count", 7)))
		var count_red := maxi(1, int(cfg.get("count_red", count)))
		_stag = 0.7 / float(count)
		for i in count:
			_blue.append(EdgedSolid.new(member, seeded.randi()))
			if i == 0:
				_entry.append(Vector2(0.15, 0.0))     # replaced by the carried lead's slot
			else:
				var side := 1.0 if (i % 2 == 0) else -1.0
				_entry.append(Vector2(side * seeded.randf_range(0.7, 1.1),
					seeded.randf_range(-0.5, 0.5)))
		for i in count_red:
			_red.append(EdgedSolid.new(member, seeded.randi()))
		gather = 1.0                      # formed unless a gather span plays it in

	## Continue a carried solid as the formation's lead: its live body becomes member
	## 0 and its last screen slot the fly-in origin (called from stage.begin_morph).
	func adopt_lead(old: Actor, entry_frac: Vector2) -> void:
		if old.body is EdgedSolid and not _blue.is_empty():
			_blue[0] = old.body
			_entry[0] = entry_frac

## Continue a carried solid as the red strand's lead: its live body becomes red member 0, dormant until
## the helix opens (the red that drove off down the opposite highway comes back as the counter-strand).
	func adopt_lead_red(old: Actor) -> void:
		if old.body is EdgedSolid and not _red.is_empty():
			_red[0] = old.body

	## Handed a solid's `body`, that one leads the blue strand, in its color; its `spot` is where the lead flies in from.
	func take(what: String, v: Variant, lens: Lens3D) -> void:
		match what:
			"body":
				if v is Actor:
					adopt_lead(v as Actor, _entry[0])
					hue = (v as Actor).hue
			"spot":
				_entry[0] = v
			_:
				super.take(what, v, lens)

	func set_param(name: String, v: float) -> void:
		if name == "hue_red":
			_hue_red = v
		else:
			super.set_param(name, v)

	func get_param(name: String) -> float:
		return _hue_red if name == "hue_red" else super.get_param(name)

	func update(f: AudioFeatures, dt: float, _acts: StageActs) -> void:
		_t += dt
		var drive := clampf((f.energy * 0.8 + f.beat * 0.6) * drive_gain, 0.0, 1.0)
		for b in _blue:
			b.update(dt * time_scale, drive)
		if split_k > 0.01:                                # reds live once the helix opens
			for r in _red:
				r.update(dt * time_scale, drive)

	# A point on one strand of the double helix at track distance d. strand_dir sets
	# the angular offset AND the twist direction, so the strands counter-wind and weave.
	func _strand(d: float, strand_dir: float, r: float) -> Vector3:
		var ang := d * _helix * strand_dir + PI * (0.5 - 0.5 * strand_dir)
		return Vector3(cos(ang) * r, sin(ang) * r * 0.72, d)

	func draw_items(acts: StageActs, lens: Lens3D, u: float) -> Array:
		var stage := acts.scene
		if fade <= 0.003:
			return []
		var items := []
		var r := lerpf(_r_min, _r_max, split_k)
		var arc := sin(lane * PI) * _bank * r * 0.5       # the bank/overshoot of the leap
		for i in _blue.size():
			var d := _head - i * _spacing + travel
			if d <= 0.05:
				continue
			var on := clampf((gather - i * _stag) / 0.25, 0.0, 1.0)
			if on <= 0.001:
				continue
			var world := _strand(d, 1.0, r).lerp(_strand(d, -1.0, r), lane) + Vector3(arc, 0.0, 0.0)
			var pj := lens.project(world)
			if pj.z <= lens.near:
				continue
			var center := Vector2(pj.x, pj.y) * u
			var alpha := clampf(1.0 - (pj.z - 1.0) / 12.0, 0.12, 1.0) * fade
			if on < 1.0:                                  # easing in from its entry point
				center = (_entry[i] as Vector2 * u).lerp(center, smoothstep(0.0, 1.0, on))
				alpha *= on
			var b := _blue[i]
			var c := center
			var px := _size * lens._focal / pj.z * u
			var h := fposmod(hue, 1.0)
			var a := alpha
			items.append({"d": pj.z, "call": func() -> void:
				b.draw(stage, c, px, h, a)})
		if split_k > 0.01:
			for i in _red.size():
				var d := _head - i * _spacing + travel
				if d <= 0.05:
					continue
				var world := _strand(d, -1.0, r)          # counter-winding, weaving past blue
				var pj := lens.project(world)
				if pj.z <= lens.near:
					continue
				var b := _red[i]
				var c := Vector2(pj.x, pj.y) * u
				var px := _size * lens._focal / pj.z * u
				var h := fposmod(_hue_red, 1.0)
				var a := clampf(1.0 - (pj.z - 1.0) / 12.0, 0.12, 1.0) * fade * split_k
				items.append({"d": pj.z, "call": func() -> void:
					b.draw(stage, c, px, h, a)})
		return items


## The focus-tier gaze sampler shared by the eye scenes. A data table of depth tiers (probability, distance
## range, dwell range) plus a lateral excursion range and a rare one-eye stray. Ranges are re-drawn per
## refixation from the owning verb's seeded rng, so a look is deterministic per show yet never twice the
## same fixation.
class FocusSampler extends RefCounted:
	const DEFAULT_TIERS := [
		{"p": 0.32, "dist": {"roll": [2.2, 4.0]}, "dwell": {"roll": [3.0, 5.5]}},     # near - linger, eyes verge
		{"p": 0.36, "dist": {"roll": [5.0, 11.0]}, "dwell": {"roll": [2.0, 3.6]}},    # mid
		{"p": 0.32, "dist": {"roll": [22.0, 80.0]}, "dwell": {"roll": [3.5, 7.0]}},   # far - linger, near-parallel
	]

	var tiers: Array = DEFAULT_TIERS
	var lateral: Variant = {"roll": [0.12, 0.45]}
	var stray := 0.0                  # chance per refixation that ONE eye wanders
	var focus := Vector3(0, 0, 6.0)
	var stray_of := -1                # which target strays this fixation (-1 = none)
	var stray_off := Vector2.ZERO
	var _dwell := 0.0
	var home := 0.4                   # how often it is dead ahead ...
	var reach := 0.5                  # ...and how far off else ([method DiscBall.glance]; a body's own, [method like])
	var _rng: RandomNumberGenerator

	func _init(cfg: Dictionary, rng: RandomNumberGenerator) -> void:
		_rng = rng
		if typeof(cfg.get("tiers")) == TYPE_ARRAY:
			tiers = cfg["tiers"]
		lateral = cfg.get("lateral", lateral)
		stray = float(cfg.get("stray", 0.0))

	## Look about as [param ball] does by itself.
	func like(ball: DiscBall) -> void:
		home = ball.row["turn"]["home"]
		reach = ball.row["turn"]["reach"]

	## Keep to the point [param at] for [param secs] before the first fixation drawn.
	func rest_on(at: Vector3, secs: float) -> void:
		focus = at
		_dwell = secs

	## Advance the dwell; on expiry pick a new tier / focus / (maybe) stray. Returns
	## true when a refixation happened.
	func advance(dt: float, n_targets: int) -> bool:
		_dwell -= dt
		if _dwell > 0.0:
			return false
		var roll := _rng.randf()
		var acc := 0.0
		var tier: Dictionary = tiers.back()
		for t: Variant in tiers:
			acc += float((t as Dictionary).get("p", 1.0 / maxi(1, tiers.size())))
			if roll <= acc:
				tier = t
				break
		var d := _range(tier.get("dist", {"roll": [5.0, 11.0]}))
		_dwell = _range(tier.get("dwell", {"roll": [2.0, 3.6]}))
		var sacc := DiscBall.glance(_rng, home, reach)
		var lat := _range(lateral)
		focus = Vector3(sacc.x * lat, sacc.y * lat * 0.7, d)
		stray_of = -1
		if n_targets > 1 and _rng.randf() < stray:
			stray_of = _rng.randi() % n_targets
			stray_off = Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)).normalized() \
				* _rng.randf_range(0.06, 0.16)
		return true

	# A range `{"roll": [lo, hi]}` drawn again each call, or a plain number as-is.
	func _range(v: Variant) -> float:
		if Roll.is_range(v):
			return _rng.randf_range(float(v["roll"][0]), float(v["roll"][1]))
		return float(v)


## A drawing made a puppet ([PuppetBody] on a [PuppetRig]): its own pictures bent on its own skeleton, its feet
## on its place, drawn as a node over the stage in depth order with a soft shadow under it. Its rig is read on a worker the first
## time it is named, and it shows once read. The verbs `move`, `pose`, `talk`, `face`, `strike`, `hit`, `hop`, `shake` and `fx`
## steer it; `blink`, `set` and `ramp` (`fade`, `scale` its height) reach it as they reach any actor.
class PuppetActor extends Actor:
	var rig_name := ""
	var _seed := 0
	var depth := 0.0                  # how far it stands from the lens, for the puppets' order ([method PuppetBody.arrange])
	var ground_dy := 0.0              # how far the ground under it moved its feet (0 where it stands on none)

	func setup(seed_value: int, cfg: Dictionary, _rng: RandomNumberGenerator) -> void:
		rig_name = String(cfg.get("rig", ""))
		scale = maxf(0.05, float(cfg.get("height", 1.2)))
		shade = clampf(float(cfg.get("shade", 0.0)), 0.0, 1.0)
		_seed = seed_value
		_body()

	## Its body, made once its rig is read.
	func _body() -> PuppetBody:
		if body == null:
			body = _made_body()
		return body as PuppetBody

	## Its body from its rig, or null while the rig is not read.
	func _made_body() -> PuppetBody:
		var r := PuppetRig.held(rig_name)
		if r == null or not r.ok():
			return null
		var pb := PuppetBody.new(r, _seed, scale)
		var want := String(spec.get("facing", ""))
		var drawn := "left" if String(r.data.get("faces", "front")) == "left" else "right"
		pb.facing = -1.0 if (not want.is_empty() and want != drawn) else 1.0
		return pb

	## Its way across the screen, as it is drawn now: 1 right, -1 left.
	func looks() -> float:
		var pb := _body()
		if pb == null:
			return 1.0
		var drawn := -1.0 if String(pb.rig.data.get("faces", "front")) == "left" else 1.0
		return drawn * pb.facing

	func update(_f: AudioFeatures, dt: float, acts: StageActs) -> void:
		var stage := acts.scene
		_t += dt
		var pb := _body()
		if pb == null:
			return
		pb.height = scale
		pb.tremble = maxf(tremble, shake)
		pb.step(dt * time_scale, pos)
		pb.adopt(stage)
		var lens := acts.lens
		lens.prepare()
		var pj := lens.project(pos)
		depth = pj.z
		var u: float = stage.unit()
		# behind the lens, or a stage with no size yet (warmed before it is up): nothing to place it by
		if pj.z <= lens.near or u <= 0.0:
			pb.node.visible = false
			return
		var px := scale * lens._focal / pj.z * u / pb.rig.height()
		var dark := 1.0 - 0.94 * clampf(shade, 0.0, 1.0)
		pb.node.modulate = Color(dark, dark, dark * 1.04, fade)
		pb.shown = fade > 0.003
		var feet := Vector2(pj.x, pj.y) * u
		ground_dy = 0.0
		if on_ground:
			var on := BackdropActor.ground_under(acts, feet.x)
			if not is_nan(on):
				ground_dy = on - feet.y
				feet.y = on
		pb.show_at(stage.view.matrix(stage.size) * Transform2D(0.0, Vector2(px, px), 0.0, feet))

	## Carried into another shot: what that shot says of it (its height, its shade - its own colors where it gives none: a
	## silhouette is the shot's look, not the body's - and its facing where it gives one) taken, and its node moved there.
	func moved_to(acts: StageActs) -> void:
		scale = maxf(0.05, float(spec.get("height", scale)))
		shade = clampf(float(spec.get("shade", 0.0)), 0.0, 1.0)
		if body != null:
			var pb := body as PuppetBody
			var want := String(spec.get("facing", ""))
			if not want.is_empty():
				var drawn := "left" if String(pb.rig.data.get("faces", "front")) == "left" else "right"
				pb.facing = -1.0 if want != drawn else 1.0
			pb.adopt(acts.scene)

	func draw_scale() -> float:
		return scale * 0.45

	func draw_pos() -> Vector3:
		return pos + Vector3(0, scale * 0.5, 0)

	func draw_items(acts: StageActs, lens: Lens3D, u: float) -> Array:
		var stage := acts.scene
		var pb := body as PuppetBody
		if pb == null or fade <= 0.003:
			return []
		var at := pos
		var h := scale
		var dy := ground_dy
		var a := fade * (1.0 - clampf(pb.lift * 2.0 + pb._float, 0.0, 0.8))
		return [{"d": lens.depth(pos) + 0.05, "call": func() -> void:
			var pj := lens.project(at)
			if pj.z <= lens.near:
				return
			var px: float = h * lens._focal / pj.z * u
			var c := Vector2(pj.x, pj.y) * u + Vector2(0.0, dy)
			var r := Vector2(0.3, 0.055) * px
			var ring := PackedVector2Array()
			for i in 24:
				var t := TAU * float(i) / 24.0
				ring.append(c + Vector2(cos(t) * r.x, sin(t) * r.y))
			stage.draw_colored_polygon(ring, Color(0.0, 0.0, 0.0, 0.22 * a))}]


## A painted set hung behind a cartoon's puppets ([method PuppetRig.backdrop]): a flat picture at its place, as wide as it is told
## or wide enough to cover the frame at its distance, read on a worker the first time it is named.
class BackdropActor extends Actor:
	var picture := ""
	var width := 0.0
	var _shown := ""                  # the picture last drawn: held while one changed to is still being read

	## How wide a picture of [param aspect] (height over width) hung at [param at] must be to fill the frame through [param lens],
	## whose half-extent is [param half] (unit fractions): wide enough to reach where each corner of the frame meets its plane,
	## with room for the camera's small moves - wherever the camera looks.
	static func cover(lens: Lens3D, half: Vector2, at: Vector3, aspect: float) -> float:
		var reach := Vector2.ZERO
		for c: Variant in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var d: Vector3 = lens._f + lens._r * (c.x * half.x / lens._focal) - lens._u * (c.y * half.y / lens._focal)
			if absf(d.z) < 1e-4:
				continue
			var t := (at.z - lens.eye.z) / d.z
			if t <= 0.0:
				continue
			var p: Vector3 = lens.eye + d * t
			reach = Vector2(maxf(reach.x, absf(p.x - at.x)), maxf(reach.y, absf(p.y - at.y)))
		return maxf(reach.x * 2.0, reach.y * 2.0 / maxf(0.05, aspect)) * 1.12

	func setup(_seed_value: int, cfg: Dictionary, _rng: RandomNumberGenerator) -> void:
		picture = String(cfg.get("picture", ""))
		width = float(cfg.get("width", 0.0))
		PuppetRig.backdrop(picture)

	## Carried into another shot under the same name: that shot's picture and width.
	func moved_to(_acts: StageActs) -> void:
		picture = String(spec.get("picture", picture))
		width = float(spec.get("width", 0.0))
		PuppetRig.backdrop(picture)

	func draw_items(acts: StageActs, lens: Lens3D, u: float) -> Array:
		var stage := acts.scene
		var tex := PuppetRig.backdrop(picture)
		if tex != null:
			_shown = picture
		elif not _shown.is_empty():
			tex = PuppetRig.backdrop(_shown)
		if tex == null or fade <= 0.003:
			return []
		return [{"d": lens.depth(pos) + 100.0, "call": func() -> void:
			var r := rect(stage, lens, tex)
			if r.size.x > 0.0:
				stage.draw_texture_rect(tex, r, false, Color(1, 1, 1, fade))}]

	## Where its picture [param tex] is drawn on [param stage] now, seen through [param lens] (the stage's units times its
	## unit, as an actor's place projects); an empty rect behind the lens.
	func rect(stage: GhostScene, lens: Lens3D, tex: Texture2D) -> Rect2:
		var u: float = stage.unit()
		var pj := lens.project(pos)
		if pj.z <= lens.near or u <= 0.0:
			return Rect2()
		var px: float = lens._focal / pj.z * u
		var aspect := float(tex.get_height()) / maxf(1.0, float(tex.get_width()))
		var w := width
		if w <= 0.0:
			w = BackdropActor.cover(lens, stage.size * 0.5 / u, pos, aspect)
		var sz := Vector2(w, w * aspect) * px
		return Rect2(Vector2(pj.x, pj.y) * u - sz * 0.5, sz)

	## The ground line of the backdrop among [param acts]' cast under screen x [param sx] (as an actor's place projects): its
	## height there, or NAN where no backdrop on the stage has a ground line.
	static func ground_under(acts: StageActs, sx: float) -> float:
		for a: Variant in acts.actors():
			if not (a is BackdropActor) or (a as BackdropActor).fade <= 0.003:
				continue
			var b := a as BackdropActor
			var line := PuppetRig.ground(b.picture)
			var tex := PuppetRig.backdrop(b.picture)
			if line.is_empty() or tex == null:
				continue
			var r := b.rect(acts.scene, acts.lens, tex)
			if r.size.x <= 0.0:
				continue
			return r.position.y + PuppetRig.ground_at(line, (sx - r.position.x) / r.size.x) * r.size.y
		return NAN
