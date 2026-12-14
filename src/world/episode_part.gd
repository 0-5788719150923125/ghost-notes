extends FormatPart
class_name EpisodePart

## EpisodePart - a show that is an episode: the block of the document that says which (`block`: its folder, its show's name, its
## number), and what is said of it as it plays ([method episode_report]: a report from the feedback console may be of the
## episode's data, not of the code). How it is shown is the parts' beside it, which read the same block.
##
## Test: tests/world/episode_part_unit.gd.

const FIELDS := {
	"block": {"label": "Block", "type": "key", "default": "table",
		"blurb": "The block of the document the episode is handed in."},
}


## Which episode is playing, and where: its folder, its show and number, and the show's own moment now - {} where none is.
func episode_report() -> Dictionary:
	var told := EpisodePlan.handed(format.document, String(setting("block")))
	if String(told.get("dir", "")).is_empty():
		return {}
	return {"dir": String(told["dir"]), "show": String(told.get("show", "")), "seed": int(told.get("seed", 0)),
		"at": snappedf(format.now(), 0.01)}
