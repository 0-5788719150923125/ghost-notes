extends RefCounted

## scene_fixture - the scenes of tests/fixtures/scenes/: each a declaration as `data/scenes/` has them, a second thing of a layer
## kind that no shipped scene is, for the kind's unit to play.

const AT := "res://tests/fixtures/scenes/%s.json"


## The declaration named [param name].
static func named(name: String) -> Dictionary:
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(AT % name))
	return got if got is Dictionary else {}
