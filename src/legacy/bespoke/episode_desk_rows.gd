extends VBoxContainer
class_name EpisodeDeskRows

## EpisodeDeskRows - the Desk's own rows on the Format card: a table show's episodes at the desk ([EpisodeDeskPart]).
## They are the Letter's desk rows ([DeskRows], [method DeskRows.on_card]): which desk by number, its light, what is on it
## (ticked on the Props card, [DeskProps]) and the index cards' words, on the Format card's generic rows ([PartRows]), which hand
## a playing episode each change. Every episode shown at the desk is dressed so; a number of 0 is each episode's own, the desk up
## now placed from the episode's number ([method EpisodeFeed.seed]).
##
## WHAT IS ON THE DESK IS EACH EPISODE'S OWN ([EpisodeOwn], the format's `episode_own`), how each thing is turned, placed and
## sized with it: a new episode begins with the desk of the one before, its number with it; a thing a role plays that was carried
## unlocked is designed anew by an agent on Generate (its steps on the Pipeline card, [constant STEPS], [RoleDesign]), and the
## make it designs plays it in this episode, laid out by the desk again.

## Its format, by key in [constant Format.REGISTRY].
const FORMAT_KEY := "desk"
## Its steps on the note's Pipeline card ([MadeSteps]): another make of each thing carried unlocked from the episode before.
const STEPS := {
	"thing:K": {"label": "Thing", "blurb": "A thing carried unlocked from the episode before, designed anew for this one.",
		"group": "Things", "rules": "table/prop_designer", "again": "another", "by": "prop designer"},
}
var _desk: DeskRows
var _panel: ReadingPanel = null
var _section: MadeSteps = null
var _title := ""                 # the note's title, the show its designer is told of
var _errors := {}                # kind -> why its design failed


static func for_note(ctx: Dictionary) -> EpisodeDeskRows:
	var card := EpisodeDeskRows.new()
	card._panel = ctx.get("workspace") as ReadingPanel
	card._title = FrontMatter.field_of(FileAccess.get_file_as_string(String(ctx.get("path", ""))), "title") \
		if not String(ctx.get("path", "")).is_empty() else ""
	# (each thing's turn, place and size the episode up now's, [method PartRows.things_for])
	card._desk = DeskRows.on_card(ctx, FORMAT_KEY, card._episode_seed)
	return card


## The block taken: each thing's turn, place and size an older note kept on the desk's rows handed to the thing ([method
## DeskRows.apply]).
func apply(cfg: Dictionary) -> void:
	_desk.apply(cfg)


## The episode up now's number, 1 while there is none.
func _episode_seed() -> int:
	var feed: EpisodeFeed = _panel.episode_feed() if _panel != null and is_instance_valid(_panel) else null
	var s := feed.seed() if feed != null else 0
	return s if s > 0 else 1


# --- what each episode designs anew ----------------------------------------------------------------------------------

## What it hands the note's Pipeline card: another make of each thing carried unlocked from the episode before.
func pipeline() -> PipelineSection:
	if _section == null:
		_section = MadeSteps.of("The desk", STEPS, self)
	return _section


## Each thing to design again ([StepPlan]).
func made_steps() -> Array:
	return StepPlan.each("thing:K", to_replace())


## The things on the desk a role plays that the episode up now carried unlocked from the one before ([method
## PartRows.to_replace]): another of each is designed on Generate.
func to_replace() -> Array:
	var parts := _desk.parts()
	if not parts.keeps_own():
		return []
	return _desk.desk_things().filter(func(k: Variant) -> bool: return PropMakes.ROLES.has(k) and parts.to_replace(String(k)))


func _design_key(kind: String) -> String:
	return "%s|desk|%s" % [_title, kind]


## Another make of the desk's thing [param kind] designed by an agent ([RoleDesign]) for the episode up now, told the one it
## replaces, and played by it ([method DeskRows.set_make]).
func design(kind: String) -> void:
	if RoleDesign.running.has(_design_key(kind)):
		return
	_errors.erase(kind)
	var make: Dictionary = _desk.desk_makes().get(kind, {})
	var e := ThingLibrary.read(String(make.get("kept", "")))
	var was := {"name": PropMakes.name_of(kind, make),
		"line": String(e.get("line", "")) if not e.is_empty() else String((PropMakes.ROLES[kind] as Dictionary)["blurb"])}
	var pick := NoteAgents.pick("designer")
	var show := "%s%s" % [(_title + ": ") if not _title.is_empty() else "", Registry.blurb(Format.REGISTRY, FORMAT_KEY)]
	var got: Dictionary = await RoleDesign.design(_design_key(kind), kind, show, pick, [], was)
	if not is_instance_valid(self):
		return
	if not got.has("name"):
		_errors[kind] = String(got.get("error", "it could not be designed"))
		return
	_desk.set_make(kind, {"kept": String(got["name"])})


# --- the steps' maker: what [MadeSteps] asks -------------------------------------------------------------------------------

func step_row(step: String, r: PipelineRow) -> void:
	var kind := step.trim_prefix("thing:")
	r.label = String((PropMakes.ROLES[kind] as Dictionary)["label"])
	var running: Dictionary = RoleDesign.running.get(_design_key(kind), {})
	if not running.is_empty():
		r.state = "running"
		r.said = String(running.get("line", ""))
	elif _errors.has(kind):
		r.state = "failed"
		r.said = String(_errors[kind])
	else:
		r.state = "missing"
		r.said = "from episode #%s, unlocked: Generate designs another for this episode (lock it on the Props card to keep it)" \
			% _desk.parts().carried_from()


func step_redo(step: String) -> void:
	design(step.trim_prefix("thing:"))


func made_line() -> String:
	var n := to_replace().size()
	return "%d thing%s unlocked from the episode before, to design again" % [n, "" if n == 1 else "s"]
