extends Layer.Base

## sequence_layer - a layer kind in a file of its own, told nothing of who plays it, that uses every member a layer may have:
## what tests/scene/layer_members_unit.gd stands up by its path (`Layer.extra`). One sequence over its hold, out of a "ring" and
## into a "knot", its frame a triangle built through a [FrameForge].

const FIELDS := {
	"nominal": {"label": "Nominal", "type": "seconds", "default": 4.0,
		"blurb": "How long its sequence takes where nothing holds the scene."},
	"once": {"label": "Once", "type": "toggle", "default": true, "blurb": "Whether it plays its sequence once and ends."},
	"shapes": {"label": "Shapes", "type": "toggle", "default": true, "blurb": "Whether it morphs in and out."},
}

## What it carries from a scene to the next.
var size := 1.0
var played := 0.0
var heard := PackedFloat32Array()
var drift := 0.0
var arrived := 0.0
var forge := FrameForge.new()

var _nominal := 4.0


func _init(seed_rng: RandomNumberGenerator, c: Dictionary = {}) -> void:
	super(seed_rng, c)
	_nominal = num("nominal", 4.0)
	size = seed_rng.randf_range(1.0, 2.0)
	if flag("once", true):
		lifecycle = "oneshot"
	if flag("shapes", true):
		morph_in = "ring"
		morph_out = "knot"
		repeats = true


func update(f: AudioFeatures, dt: float, h: Vector2) -> void:
	super(f, dt, h)
	played = minf(1.0, played + dt / phase_span(_nominal))
	heard = signature()
	drift = wobble("arm", 2)
	arrived = reveal()
	if scene != null:
		scene.view.skew = 0.2
		forge.kick(_built, {"size": size}, scene)


func draw(ci: CanvasItem, _u: float) -> void:
	forge.submit(ci)


func finished() -> bool:
	return played >= 1.0


func morph_payload() -> Dictionary:
	return {"size": size}


func begin_morph(handed: Dictionary) -> void:
	size = float(handed.get("size", size))
	played = 0.0


static func _built(snapshot: Dictionary) -> Array:
	var r: float = snapshot["size"]
	return [{"pts": PackedVector2Array([Vector2.ZERO, Vector2(r, 0.0), Vector2(0.0, r)]),
		"cols": PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE]), "idx": PackedInt32Array([0, 1, 2])}]
