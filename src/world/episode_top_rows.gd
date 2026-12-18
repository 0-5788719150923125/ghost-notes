extends VBoxContainer
class_name EpisodeTopRows

## EpisodeTopRows - the rows on the Format card of a table show whose episodes are worked at a dressed top ([TopPart]): [TopRows]
## (which top by number, what is on it - ticked on the Props card, [TopProps] - and the words on it), which hand a playing episode
## each change. Every episode is dressed so; a number of 0 is each episode's own, the one up now placed from the episode's number
## ([method EpisodeFeed.seed]).
##
## WHAT IS ON IT IS EACH EPISODE'S OWN ([EpisodeOwn], the format's `episode_own`), how each thing is turned, placed and sized with
## it: a new episode begins with the top of the one before, its number with it; a thing a role plays that was carried unlocked is
## designed anew by an agent on Generate (its steps on the Pipeline card, [constant STEPS], [RoleDesign]), and the make it designs
## plays it in this episode, laid out again.
##
## Test: tests/show/episode_own_check.gd, tests/format/format_pick_check.gd.

## Its steps on the note's Pipeline card ([MadeSteps]): another make of each thing carried unlocked from the episode before.
const STEPS := {
	"thing:K": {"label": "Thing", "blurb": "A thing carried unlocked from the episode before, designed anew for this one.",
		"group": "Things", "rules": "table/prop_designer", "again": "another", "by": "prop designer"},
}
## Its format, by key in [member Format.REGISTRY].
var key := ""
var _top: TopRows
var _panel: ReadingPanel = null
var _section: MadeSteps = null
var _title := ""                 # the note's title, the show its designer is told of
var _errors := {}                # kind -> why its design failed


static func for_note(ctx: Dictionary) -> EpisodeTopRows:
	var card := EpisodeTopRows.new()
	card.key = String(ctx["format"])
	card._panel = ctx.get("workspace") as ReadingPanel
	card._title = FrontMatter.field_of(FileAccess.get_file_as_string(String(ctx.get("path", ""))), "title") \
		if not String(ctx.get("path", "")).is_empty() else ""
	# (each thing's turn, place and size the episode up now's, [method PartRows.things_for])
	card._top = TopRows.on_card(ctx, card._episode_seed)
	return card


## The block taken: each thing's turn, place and size an older note kept on its rows handed to the thing ([method
## TopRows.apply]).
func apply(cfg: Dictionary) -> void:
	_top.apply(cfg)


## The episode up now's number, 1 while there is none.
func _episode_seed() -> int:
	var feed: EpisodeFeed = _panel.episode_feed() if _panel != null and is_instance_valid(_panel) else null
	var s := feed.seed() if feed != null else 0
	return s if s > 0 else 1


# --- what each episode designs anew ----------------------------------------------------------------------------------

## What it hands the note's Pipeline card: another make of each thing carried unlocked from the episode before.
func pipeline() -> PipelineSection:
	if _section == null:
		_section = MadeSteps.of(String(DressedTop.said(_top.top)["name"]), STEPS, self)
	return _section


## Each thing to design again ([StepPlan]).
func made_steps() -> Array:
	return StepPlan.each("thing:K", to_replace())


## The things on it a role plays that the episode up now carried unlocked from the one before ([method
## PartRows.to_replace]): another of each is designed on Generate.
func to_replace() -> Array:
	var parts := _top.parts()
	if not parts.keeps_own():
		return []
	return _top.things_on().filter(func(k: Variant) -> bool: return PropMakes.ROLES.has(k) and parts.to_replace(String(k)))


func _design_key(kind: String) -> String:
	return "%s|%s|%s" % [_title, key, kind]


## Another make of its thing [param kind] designed by an agent ([RoleDesign]) for the episode up now, told the one it
## replaces, and played by it ([method TopRows.set_make]).
func design(kind: String) -> void:
	if Designing.running.has(_design_key(kind)):
		return
	_errors.erase(kind)
	var make: Dictionary = _top.kept_makes().get(kind, {})
	var e := ThingLibrary.read(String(make.get("kept", "")))
	var was := {"name": PropMakes.name_of(kind, make),
		"line": String(e.get("line", "")) if not e.is_empty() else String((PropMakes.ROLES[kind] as Dictionary)["blurb"])}
	var pick := Asking.who("designer")
	var show := "%s%s" % [(_title + ": ") if not _title.is_empty() else "", Registry.blurb(Format.REGISTRY, key)]
	var got: Dictionary = await Designing.design(_design_key(kind), kind, show, pick, [], was)
	if not is_instance_valid(self):
		return
	if not got.has("name"):
		if not Designing.STOPPED.has(got.get("error")):
			_errors[kind] = String(got.get("error", "it could not be designed"))
		return
	_top.set_make(kind, {"kept": String(got["name"])})


# --- the steps' maker: what [MadeSteps] asks -------------------------------------------------------------------------------

func step_row(step: String, r: PipelineRow) -> void:
	var kind := step.trim_prefix("thing:")
	r.label = String((PropMakes.ROLES[kind] as Dictionary)["label"])
	var running: Dictionary = Designing.running.get(_design_key(kind), {})
	if not running.is_empty():
		r.state = "running"
		r.said = String(running.get("line", ""))
	elif _errors.has(kind):
		r.state = "failed"
		r.said = String(_errors[kind])
	else:
		r.state = "missing"
		r.said = "from episode #%s, unlocked: Generate designs another for this episode (lock it on the Props card to keep it)" \
			% _top.parts().carried_from()


func step_redo(step: String) -> void:
	design(step.trim_prefix("thing:"))


func made_stop() -> void:
	for kind: Variant in PropMakes.ROLES:
		if Designing.running.has(_design_key(String(kind))):
			Designing.stop(_design_key(String(kind)))


func made_line() -> String:
	var n := to_replace().size()
	return "%d thing%s unlocked from the episode before, to design again" % [n, "" if n == 1 else "s"]
