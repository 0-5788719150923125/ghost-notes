extends KeptSteps
class_name Episode

## Episode - one episode of a show made in steps, as it lies on disk: everything one seed of a show produced, under
## `<root>/<show>/<seed>/`, one file a step, written the moment it is made, so:
##
##   - making a seed again uses what it produced, and nothing is made twice by accident (it costs the author's quota);
##   - a step that failed, or a run that quit half way, picks up where it stopped ([ShowProducer]);
##   - every step is kept, never deleted ([KeptSteps]): what replaces a step's file moves it a version back first, a hand's
##     edit is a version too, and each step's record says who made it and from what.
##
## Each step's file is read and written here, through [Files]. The job folders under `jobs/` keep every prompt exactly as sent,
## beside the reply and its resume records ([method job_dir], [AgentResume]).
##
## What a show's episode answers: its steps ([method steps]), each one's file ([method file_of], [method files_of]), what each is
## made from ([method needs]) and which of those it waits on only for order ([method order_only]). Everything here reads only
## those.

## Where episodes live: `<root>/<show>/<seed>/`.
const ROOT := "user://table"

## Where episodes live. Moved aside under test, so a test never touches the author's episodes.
static var root := ROOT
## How a deleted episode's folder is thrown away, when set: the test's seam, so a check never fills the author's trash
## (`(path) -> String`, "" done, else why not: [method Files.remove_tree]). Unset, it goes to the system's trash ([method trash]).
static var discard: Callable = Callable()

var show := ""
var seed := 0


## The folder of [param show_key]'s episode [param seed_value], absolute.
static func folder(show_key: String, seed_value: int) -> String:
	return ProjectSettings.globalize_path(root.path_join(show_key).path_join(str(seed_value)))


## The episode is [param show_key]'s seed [param seed_value], kept under [member root].
func locate(show_key: String, seed_value: int) -> void:
	show = show_key
	seed = seed_value
	dir = folder(show_key, seed_value)


## The episode is the one kept in folder [param path] (absolute, or under user://): `<show>/<seed>`, named by the folder's own
## names.
func locate_at(path: String) -> void:
	dir = ProjectSettings.globalize_path(path).trim_suffix("/")
	seed = int(dir.get_file())
	show = dir.get_base_dir().get_file()


# --- a step's file ---------------------------------------------------------------------

## [param step]'s file as JSON (null where it is missing or no JSON), a copy of it as read once for each time it changes
## ([method Files.held]).
func read_json(step: String) -> Variant:
	var v: Variant = Files.held(file_of(step), _json_at)
	return (v as Dictionary).duplicate(true) if v is Dictionary else (v as Array).duplicate(true) if v is Array else v


static func _json_at(path: String) -> Variant:
	var raw := FileAccess.get_file_as_string(path)
	if raw.is_empty():
		return null
	var j := JSON.new()
	return j.data if j.parse(raw) == OK else null


func read_text(step: String) -> String:
	return FileAccess.get_file_as_string(file_of(step))


## Written atomically (temp beside it, then renamed over), so a file that exists is a step that is done. What it replaces goes a
## version back ([method keep_version]) when it says something else: nothing written over is lost.
func write_text(step: String, text: String) -> String:
	var p := file_of(step)
	DirAccess.make_dir_recursive_absolute(p.get_base_dir())
	if FileAccess.file_exists(p) and FileAccess.get_file_as_string(p) != text:
		keep_version(step)
	return Files.write_text(p, text)


func write_json(step: String, value: Variant) -> String:
	return write_text(step, JSON.stringify(value, "\t"))


# --- what is made from what ------------------------------------------------------------

## Whether [param to] waits on [param from] only for order: listed in its [method needs], yet not made from it, so [param from]
## made again leaves [param to] as it is.
func order_only(_from: String, _to: String) -> bool:
	return false


## Everything made from [param step], directly or through another step - never through an edge kept only for order
## ([method order_only]).
func dependents(step: String) -> Array:
	var out: Array = []
	var frontier := [step]
	while not frontier.is_empty():
		var s := String(frontier.pop_front())
		for t: Variant in steps():
			var ts := String(t)
			if out.has(ts) or ts == step:
				continue
			if order_only(s, ts):
				continue
			if needs(ts).has(s):
				out.append(ts)
				frontier.append(ts)
	return out


## What each step would take with it, for every step at once (step -> [method dependents]): [method needs] may parse the
## episode's files on every call, and a list of steps that says what each redo throws away would otherwise parse them row by
## row.
func all_dependents() -> Dictionary:
	var made_into := {}
	var all := steps()
	for t: Variant in all:
		for s: Variant in needs(String(t)):
			if order_only(String(s), String(t)):
				continue
			if not made_into.has(String(s)):
				made_into[String(s)] = []
			(made_into[String(s)] as Array).append(String(t))
	var out := {}
	for step: Variant in all:
		var from := String(step)
		var reached: Array = []
		var frontier: Array = [from]
		while not frontier.is_empty():
			for t: Variant in made_into.get(String(frontier.pop_front()), []):
				if t != from and not reached.has(t):
					reached.append(t)
					frontier.append(t)
		out[from] = reached
	return out


## What making [param roots] again makes again with them, as a cascade does: every step made from them, and from those, in the
## order steps are made - but a 🔒 kept step ([method kept]) and whatever is reached only through one. The roots themselves are not
## in it.
func remade_with(roots: Array) -> Array:
	var made_into := {}
	var all := steps()
	for t: Variant in all:
		for s: Variant in needs(String(t)):
			if not order_only(String(s), String(t)):
				if not made_into.has(String(s)):
					made_into[String(s)] = []
				(made_into[String(s)] as Array).append(String(t))
	var reached := {}
	var frontier: Array = roots.duplicate()
	while not frontier.is_empty():
		for t: Variant in made_into.get(String(frontier.pop_front()), []):
			if reached.has(t) or roots.has(t) or kept(String(t)):
				continue
			reached[t] = true
			frontier.append(t)
	return all.filter(func(s: Variant) -> bool: return reached.has(String(s)))


# --- the whole episode -----------------------------------------------------------------

## Delete the episode: its whole folder - every step, its versions and records, and every job's prompt beside its reply - goes to
## the system's trash ([member discard] under test), so a mistaken delete can be undone from there; its locked references are
## kept beside the show first ([method References.keep_locked]), and nothing is deleted where they could not be. "" on success,
## else why not.
func trash() -> String:
	if not DirAccess.dir_exists_absolute(dir):
		return "there is nothing on disk for episode #%d" % seed
	var kept := References.keep_locked(dir)
	if not kept.is_empty():
		return "could not keep its locked references (%s)" % kept
	var why := String(discard.call(dir)) if discard.is_valid() else Files.trash(dir)
	if why.is_empty() and DirAccess.dir_exists_absolute(dir):
		why = "it is still there"
	if not why.is_empty():
		return "could not move %s to the trash (%s)" % [dir, why]
	_changed()
	return ""
