extends GhostScene

## Embers - a drift of sparks that twinkle and flare, each on its own.
##
## A cloud of point particles riding the wind per particle (so it drifts and rises asynchronously) with a
## weak spring and drag so they wander about home. Each spark twinkles on its own phase, and a beat lights
## only the sparks whose own threshold it crosses (through a nonlinear `spike`), so a hit ripples a subset
## alight. Size barely moves; color and brightness carry the audio.

## The cloud's form at rest: a loose cloud, a plume rising off a fire, or a ring on the rim of an updraft.
const FORMS := ["cloud", "plume", "ring"]

var _f: AudioFeatures = AudioFeatures.new()
var _sys: ParticleSystem
var _t := 0.0
var _beat_prev := 0.0
var _ch := Vector2.ZERO       # live tonal color (hue, strength) from the harmonic signature


## What this scene can be told ([method GhostScene.choice], [method GhostScene.number]): a storyboard
## entry's `set`, by name; a setting not told is drawn from the seed.
const FIELDS := {
	"form": {"label": "Form", "type": "choice", "options": "FORMS", "default": null,
		"blurb": "The shape the sparks hold at rest: a loose cloud, a plume rising off a fire, or a ring riding the rim of an updraft."},
	"sparks": {"label": "Sparks", "type": "whole", "range": [60, 220], "default": null,
		"blurb": "How many sparks drift in the frame."},
	"spark_size": {"label": "Spark size", "type": "number", "range": [0.7, 1.8], "default": null,
		"blurb": "How large the sparks are, from fine dust to fat drifting cinders."},
	"spread": {"label": "Spread", "type": "number", "range": [0.18, 0.46], "default": null,
		"blurb": "How far out from the middle the sparks' form reaches."},
	"ring_width": {"label": "Ring width", "type": "number", "range": [0.04, 0.14], "default": null,
		"blurb": "How thick the ring of sparks is, when the form is a ring."},
	"plume_width": {"label": "Plume width", "type": "number", "range": [0.05, 0.16], "default": null,
		"blurb": "How wide the plume of sparks is at its base, when the form is a plume."},
}


func build_params(rng: RandomNumberGenerator) -> Dictionary:
	render_kind = "particles"
	_sys = ParticleSystem.new()
	# Sparks are not only orange (magnesium burns green, a welding arc violet, a street flare rose), but stay light-colored.
	var sch := Scheme.among(
		["ember", "sodium", "dawn", "brass", "rose", "magenta", "violet", "toxic", "bone"], rng)
	var form := String(choice("form", rng))
	var n: int = number("sparks", rng)
	# The cloud's grain: fine dust or fat drifting cinders.
	var grain: float = number("spark_size", rng)
	var spread: float = number("spread", rng)      # how far the form reaches
	var ring_w: float = number("ring_width", rng)      # ring thickness, if it is a ring
	var stalk: float = number("plume_width", rng)       # plume width at its base
	for i in n:
		var a := rng.randf() * TAU
		var home: Vector2
		match form:
			"plume":
				# Dense at the base, fanning as it rises (pow() biases the draw downward).
				var y: float = 0.45 - 0.95 * pow(rng.randf(), 2.0)
				home = Vector2(rng.randf_range(-1.0, 1.0) * (stalk + 0.55 * spread * (0.45 - y)), y)
			"ring":
				var r_ring: float = spread * (1.0 + rng.randf_range(-1.0, 1.0) * ring_w)
				home = Vector2(cos(a), sin(a)) * r_ring
			_:
				# A wide, loose cloud; the spawn radius varies per spark.
				home = Vector2(cos(a), sin(a)) * sqrt(rng.randf()) * rng.randf_range(spread * 0.6, spread)
		var p := Particle.new()
		p.home = home
		p.radius = clampf(rng.randf_range(0.003, 0.011) * grain, 0.002, 0.020)
		p.hue = sch.vary(rng)
		p.noise = Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1))
		# Per-particle flare threshold (some catch on a faint beat, some need a hard one), a twinkle
		# phase/rate, and a mobility multiplier so each rides the wind at its own speed (the Wind force reads "mobility").
		p.data = {"thresh": 0.18 + 0.5 * absf(p.noise.y), "phase": rng.randf() * TAU,
			"rate": rng.randf_range(0.8, 2.4), "mobility": rng.randf_range(0.45, 1.7),
			# Each ember listens to its own spectral band (drives its transparency) and has a high launch
			# threshold: a strong harmonic moment flings it far outward, still tethered by the weak spring.
			# `h` is its smoothed band level.
			"band": rng.randf(), "launch": rng.randf_range(0.7, 1.5), "h": 0.0}
		_sys.add(p)

	# Per-particle wind drift, a gentle pull home (weak, so they wander wide) and drag for decay.
	_sys.add_force("wind", {"amp": 0.24, "freq": 0.3, "lift": -0.14})   # negative y = rise
	_sys.add_force("spring", {"k": 0.5})
	_sys.add_force("drag", {"k": 1.1})
	return {
		"hue": sch.hue,
		"mood": sch.name,
		"form": form,
		"count": n,
		# Carried so the draw keeps the mood's own character.
		"sat": clampf(sch.sat * rng.randf_range(0.7, 1.05), 0.15, 1.0),
	}


func update(f: AudioFeatures, delta: float) -> void:
	_f = f
	tick(f, delta)
	drift_view(f, 0.03, 0.05, 0.04, 0.08)
	_t += delta
	var beat_edge: bool = f.beat > 0.55 and _beat_prev <= 0.55
	_beat_prev = f.beat
	_ch = chroma_hue()          # tonal hue + strength, to tint the cloud toward the music's key
	for p: Particle in _sys.particles:
		var d: Dictionary = p.data
		# Each ember tracks its own band (drives transparency).
		d.h = lerpf(float(d.h), f.sample(float(d.band)), 1.0 - exp(-6.0 * delta))
		# Mega activation: on a beat, an ember whose harmonic-weighted drive clears its launch threshold
		# is flung outward from the attractor with a swirl (further the harder the hit) and the weak
		# spring reels it back. Only a subset fires per beat.
		if beat_edge:
			var drive: float = (f.beat + 0.6 * f.energy) * (0.35 + float(d.h))
			var excess: float = drive - float(d.launch)
			if excess > 0.0:
				var mag: float = (1.2 + 6.0 * Nonlinear.apply("spike", clampf(excess, 0.0, 1.0), 2.0)) * float(d.mobility)
				var dir: Vector2 = p.pos()
				if dir.length() < 0.05:
					dir = p.noise
				dir = dir.normalized()
				var tang := Vector2(-dir.y, dir.x) * (1.0 if p.nspin >= 0.0 else -1.0)   # swirl out
				p.vel += (dir + tang * 0.45) * mag
	_sys.step(f, delta)
	queue_redraw()


func _draw() -> void:
	begin_draw()
	var u := unit()
	var beat_drive := _f.beat + 0.4 * _f.energy
	for p: Particle in _sys.particles:
		var d: Dictionary = p.data
		# Async twinkle, and a flare that fires when this spark's own threshold is crossed, shaped by a spike.
		var twinkle := 0.5 + 0.5 * sin(_t * float(d.rate) + float(d.phase))
		var flare := Nonlinear.apply("spike", clampf(beat_drive - float(d.thresh), 0.0, 1.0), 3.0)
		var harm := float(d.h)                                # this ember's own harmonic strength
		var v := clampf(0.28 + 0.34 * twinkle + 0.75 * flare, 0.05, 1.0)
		# Transparency is per ember, tied to its band: embers on a quiet harmonic fade toward glass.
		var alpha := clampf(0.10 + 0.85 * harm + 0.45 * flare, 0.04, 1.0)
		var c := p.pos() * u
		var r := p.radius * u * (0.85 + 0.3 * twinkle)        # gentle, async - not beat-synced
		# Tint each ember toward the live tonal hue (circular nudge scaled by tonal strength).
		var dh: float = _ch.x - p.hue
		dh = dh - round(dh)
		var col := Color.from_hsv(fposmod(p.hue + dh * 0.4 * _ch.y, 1.0), float(params.sat), v)
		draw_circle(c, r * (2.0 + 2.0 * flare), Color(col.r, col.g, col.b, (0.08 + 0.18 * flare) * (0.4 + 0.6 * harm)))
		draw_circle(c, r, Color(col.r, col.g, col.b, alpha))
