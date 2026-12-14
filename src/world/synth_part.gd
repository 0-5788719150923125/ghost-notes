extends FormatPart
class_name SynthPart

## SynthPart - a show heard from its sounds as rows (data/sounds/, [Synth]): what each part says its things are heard doing
## ([method Format.part_sounds]) and the script's own `sound:` marks, gathered into one plan as the acts are placed and played as
## the show goes. A `sound:` mark names a sound of the set that says how long the voice waits for it ([method Synth.marked]) by
## its key among the mark's words, or one made from those words ([SoundEffects]), which plays as made; one that is neither is a
## rest with nothing heard. What passes over (a sound whose recipe says when it is `closest`) is told to whoever shows it ([method
## overhead]). A sound that names a share is as loud as the note's Environment has that thing ([method dressed]).
##
## Test: tests/world/script_part_unit.gd (a station's few sounds), tests/legacy/bespoke/dispatch_sounds_unit.gd (the desk's, as
## heard), tests/legacy/bespoke/dispatch_check.gd (when each is).

const FIELDS := {
	"sounds": {"label": "Sounds", "type": "ref", "to": "sounds", "default": "dispatch",
		"blurb": "The set it is heard from (data/sounds/)."},
	"shares": {"label": "Shares", "type": "list", "of": {"type": "key"}, "default": [],
		"blurb": "What the note's Environment makes louder or quieter: each a thing of its card and the sounds that share its name."},
}

## The marks of a script this part answers ([ScriptWalk]).
const MARKS := {"sound": "mark_sound"}
## A sound no recipe has: a rest this long, and nothing heard.
const SOUND_BARE := 3.0

var synth: Synth
var _plan: Array = []
var _rev := 0


func mount(_st: SubViewport) -> void:
	synth = Synth.new(String(setting("sounds")), self)


func _exit_tree() -> void:
	if synth != null:
		synth.stop()


## The note's Environment dressed by [param rig] ([method EnvironmentPart.apply]): each share as loud as it says.
func dressed(rig: EnvironmentRig) -> void:
	if synth != null:
		for name: String in setting("shares"):
			synth.set_share(name, rig.heard_of(name))


## How much of the sounds sharing [param name] is let through: what a thing drawing its own sound draws.
func sound_share(name: String) -> float:
	return synth.share(name) if synth != null else 1.0


## What the document gives beside the words ([ScriptPart]): the sounds made for the script's marks (`sounds`).
func given(told: Dictionary, again: bool) -> void:
	if not again and synth != null:
		synth.take_made(told["sounds"] if told.get("sounds") is Dictionary else {})


func after_advance(_delta: float) -> void:
	if synth != null and is_inside_tree():
		synth.land_made()
		synth.tick(format.now(), self)


# --- the plan ([Synth]) ---------------------------------------------------------------------------------------------------

## What is heard and when, worked out once every part has its own ([method SpinePart.plan_after]): each `{t, t1?, what | kind,
## at, ...}`, by time - its recipe `what` or `kind`; not before the set its sounds come from stands.
func all_planned() -> void:
	if format.part_by("set") == null or not format.world_set.is_empty():
		plan()


func plan() -> void:
	var out: Array = []
	var held := format.held_plan()
	for i in mini(held.acts.size(), held.t0.size()):
		var a: Dictionary = held.acts[i]
		if String(a["kind"]) != "sound" or held.t0[i] == INF:
			continue
		var told := {"t": held.t0[i], "t1": held.t0[i] + float(a["len"]) / held.sp[i]}
		if a.has("made"):
			told.merge({"kind": "clip", "key": String(a["made"]), "gain": db_to_linear(synth.made_level(String(a["made"])))})
		elif not String(a["sound"]).is_empty():
			told["kind"] = String(a["sound"])
		else:
			continue
		out.append(told)
	out.append_array(format.part_sounds())
	var of := String(setting("sounds"))
	for x: Dictionary in out:
		if not x.has("kind"):
			continue
		# what goes on from one moment to another is heard from where it stands, as long as its recipe has it where none says
		if x.has("at") and not x.has("ears"):
			x["ears"] = Synth.ears_in(of, x["at"])
		var recipe := Synth.sound(of, String(x["kind"]))
		if not x.has("t1") and recipe.has("secs"):
			x["t1"] = float(x["t"]) + float(recipe["secs"])
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["t"]) < float(y["t"]))
	_plan = out
	_rev += 1


## The plan and its revision, as [Synth] asks its host.
func sound_plan() -> Array:
	return _plan


func sound_rev() -> int:
	return _rev


## What crosses over the world as it is heard ([method Swept.take]): each sound mark whose recipe says when it is nearest,
## `{t0, t1, closest}`.
func overhead() -> Array:
	var out: Array = []
	var held := format.held_plan()
	var of := String(setting("sounds"))
	for i in mini(held.acts.size(), held.t0.size()):
		var a: Dictionary = held.acts[i]
		if String(a["kind"]) != "sound" or a.has("made") or held.t0[i] == INF or String(a["sound"]).is_empty():
			continue
		var recipe := Synth.sound(of, String(a["sound"]))
		if recipe.has("closest"):
			out.append({"t0": held.t0[i], "t1": held.t0[i] + float(a["len"]) / held.sp[i], "closest": float(recipe["closest"])})
	return out


# --- in a script ([ScriptWalk]) -------------------------------------------------------------------------------------------

## The sounds a script's marks may name ([method Synth.marked]).
class Marks extends RefCounted:
	var known := {}


static func walk_state(c: ScriptWalk) -> Marks:
	var m := Marks.new()
	m.known = Synth.marked(String((c.part_settings["synth"] as Dictionary).get("sounds", FIELDS["sounds"]["default"])))
	return m


## Which sound of [param known] a mark's words name: its first part if that is a key of them, else the first key the words say; ""
## for none.
static func sound_of(known: Dictionary, arg: String) -> String:
	var head := arg.get_slice(",", 0).strip_edges().to_lower()
	if known.has(head):
		return head
	var words := " " + ScriptWalk.rx("[^a-z]+").sub(arg.to_lower(), " ", true) + " "
	for k: String in known:
		if words.contains(" %s " % k):
			return k
	return ""


## The `sound` mark ([ScriptWalk]): one made from its words plays as made, else one the set knows by a word of it.
static func mark_sound(c: ScriptWalk, blk: Dictionary, _bi: int) -> void:
	var arg := String(blk["arg"])
	var at := c.spoken.size()
	var known := (c.of("synth") as Marks).known
	var key := sound_of(known, arg)
	var row: Dictionary = known[key] if not key.is_empty() else {"secs": SOUND_BARE, "tail": 0.0}
	var a := {"kind": "sound", "sound": key, "words": arg}
	var made_key := SoundEffects.key_of(arg)
	if c.sounds.has(made_key):
		row = row.merged(c.sounds[made_key] as Dictionary, true)
		if not (c.sounds[made_key] as Dictionary).has("tail"):
			row["tail"] = 0.0
		a["made"] = made_key
	var secs := float(row["secs"])
	c.act(at, a, secs, secs + float(row["tail"]))
