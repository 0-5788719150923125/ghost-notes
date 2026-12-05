extends RefCounted
class_name DeskTable

## DeskTable - the table an episode shown at the desk is blocked on ([EpisodeDeskPart], next/desk.md): a legal pad of sheets and a
## pen, and nothing for a set dresser to build or a painter to paint. The desk the episode is seen at is the Letter's
## ([DeskLook]); this is only what the puppeteer writes on and with, so its acts name a pad's sheet and a pen as any table's
## do. Landed as a set dresser's table is ([method TableProducer._land_table]), made safe the same way.
##
## Each thing is a prop in a role ([constant STANDS]): the make [PropMakes] chooses for it - the role's own (`legal_pad`, `pen`)
## or one kept that has what the acts name (the pad's `sheet 1` to `sheet 10`, the pen's `tip` and `grip`) - written into the
## table as it is landed ([method ThingLibrary.put_on]), so the episode keeps the make its acts were blocked on.

## What stands on it: each thing's name (what its acts call it), the role its make plays, its group, where it stands (cm) and its
## turn (degrees), and why it is there.
const STANDS := [
	{"name": "legal pad", "role": "legal_pad", "group": "work", "at": Vector2(0.0, -2.0), "turn": 0.0,
		"why": "where all the work is written, a sheet at a time"},
	{"name": "pen", "role": "pen", "group": "work", "at": Vector2(15.0, 0.0), "turn": 18.0,
		"why": "does all the writing and all the pointing"},
]


## The desk's table, as a set dresser would write it: `{idea, materials, things}` - [param choices] the make chosen for each role
## (role -> a [PropMakes] choice; none, the role's own).
static func spec(choices := {}) -> Dictionary:
	var out := {"idea": "A desk with a legal pad and a pen: everything is written on the pad, a sheet at a time, by the pen.",
		"materials": {}, "things": []}
	for s: Variant in STANDS:
		var role := String(s["role"])
		var make := PropMakes.spec(role, choices.get(role, {}) if choices.get(role) is Dictionary else {}, 0)
		if make.is_empty():
			continue
		out = ThingLibrary.put_on(out, {"name": s["name"], "thing": make["thing"], "materials": make["materials"]}, s["at"])
		(out["things"][-1] as Dictionary).merge({"group": s["group"], "turn": s["turn"], "why": s["why"]}, true)
	return out
