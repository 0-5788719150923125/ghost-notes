extends FormatPart
class_name BroughtPart

## BroughtPart - what the show played in a format brings to what is round the format's world, beside the note's own: the air and
## sound its document carries, as Environment elements (`elements`, in the document's block [constant FIELDS] `from`), handed on
## ([method environment_inputs], [EnvironmentPart]). A show that carries none brings nothing.
##
## Test: tests/world/brought_part_unit.gd.

const FIELDS := {"from": {"label": "From", "type": "key", "default": "table",
	"blurb": "The block of the document the show's own elements are in."}}


func environment_inputs(doc: Dictionary = {}) -> Dictionary:
	var show: Variant = doc.get(String(setting("from")))
	var own: Variant = (show as Dictionary).get("elements") if show is Dictionary else null
	return {"elements": own} if own is Array else {}
