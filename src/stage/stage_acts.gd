extends RefCounted
class_name StageActs

## StageActs - what a stage's verbs and actors act on: its cast by id, the overlays it draws (flashes, ties, drops), the
## lens it is seen through, the half of the frame its view shows and the scene it is drawn on.
##
## The stage scene (legacy/scenes/stage.gd) holds one, sets [member half] before its [Track] advances and draws from the
## overlay lists; the track, its [Actions] and the [Cast]'s actors read and write it. A test makes one and fills its cast.

var cast := {}                     # id -> Cast.Actor, in cast order
var flashes: Array = []            # one-shot bursts on an actor: {actor, k, col}
var ties: Array = []               # snap ties between two actors: {a, b, k}
var drops: Array = []              # spatter droplets: {p, v (Vector3), r, k, col} - brief ballistic debris
var half := Vector2(0.9, 0.5)      # the frame's half-extent its view shows, in unit fractions
var lens: Lens3D = null            # what the stage is seen through
var scene: Scene3D = null          # what the cast is drawn on, and where a cartoon's marks go ([CartoonFx])


## The actor named [param id], or null.
func actor(id: String) -> Cast.Actor:
	return cast.get(id)


## Every actor, in cast order.
func actors() -> Array:
	return cast.values()


## A one-shot bright burst on [param a] (crystallize's form-flash, the drop).
func flash(a: Cast.Actor, col: Color) -> void:
	flashes.append({"actor": a, "k": 1.0, "col": col})


## A brief bright tie between two actors (the phase-lock snap).
func tie(a: Cast.Actor, b: Cast.Actor) -> void:
	ties.append({"a": a, "b": b, "k": 1.0})


## A burst of [param count] small ballistic droplets at world point [param p] (the mitosis snap's spatter, the
## crystallization's cold shards), tinted [param col]; flesh by default.
func spatter(p: Vector3, count: int, rng: RandomNumberGenerator, col := Color(0.80, 0.72, 0.72)) -> void:
	for i in count:
		var a := rng.randf() * TAU
		var sp := rng.randf_range(0.25, 0.7)
		drops.append({"p": p, "r": rng.randf_range(0.008, 0.02), "k": 1.0, "col": col,
			"v": Vector3(cos(a) * sp, sin(a) * sp * 0.7 + 0.22, rng.randf_range(-0.1, 0.1))})


## The frame's half-extent its view shows, in unit fractions ([member half]).
func view_half() -> Vector2:
	return half
