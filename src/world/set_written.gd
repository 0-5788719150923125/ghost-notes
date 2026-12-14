extends RefCounted
class_name SetWritten

## SetWritten - the set of the episode a hand holds, as its maker wrote it and as a person changes it: the step's file read again
## only when it changed, as written ([member raw]) and made safe as it is built ([member made], [method SetPart.described]), and
## changed as a hand's version of it ([method change]: kept, passed by Generate, what is made from it told).
##
## Which step it is, what it is called and what else is read beside it are its [Pipeline]'s to say (its `card`'s `set`):
##   step, called   the step, and what it is called in a line a person reads ("this episode's table")
##   places         the named places it stands in ([NamedPlaces])
##   palette        a read: the colors what is in it may be tinted by
##   keeps, listed  formulas: whether an episode keeps its own things from one to the next, and whether the file says what stands
##   paint          the step that paints its top, where one does
##
## Use: one to a section of a panel ([SetProps], [SetEnvironment]). Test: tests/world/set_written_unit.gd.

var hand: EpisodeHand
var pipeline: Pipeline
## Its pipeline's `card`'s `set`, {} where the show has none.
var of: Dictionary
var step := ""
var called := "set"
var places := ""
## As written, and made safe: {} while there is none.
var raw := {}
var made := {}
var palette: Array = []
## The episode and its file's digest, as last read; "" for none. A section holds what it works out from it by this.
var key := ""


func _init(by: EpisodeHand, from: Pipeline) -> void:
	hand = by
	pipeline = from
	of = from.card.get("set", {})
	step = String(of.get("step", ""))
	called = String(of.get("called", called))
	places = String(of.get("places", ""))


## The episode whose set it is, null while none is open.
func episode() -> Episode:
	return hand.open()


## Whether formula [param named] of `set` holds of the open episode: true where it says none.
func holds(named: String) -> bool:
	var ep := hand.open()
	return ep != null and (not of.has(named) or pipeline.facts(ep).number(String(of[named])) > 0.0)


## Whether the open episode's set is made.
func stands() -> bool:
	return hand.open() != null and hand.open().has(step)


## Read again where its file changed; whether there is one, and it says what stands.
func read() -> bool:
	if not stands() or not holds("listed"):
		key = ""
		raw = {}
		made = {}
		return false
	var ep := hand.open()
	var now := "%s|%s" % [ep.dir, ep.digest(step)]
	if now != key:
		key = now
		var got: Variant = ep.read_json(step)
		raw = got if got is Dictionary else {}
		palette = ep.read_with({"palette": of["palette"]}, {})["palette"] if of.has("palette") else []
		made = safe(raw)
	return not raw.is_empty()


## [param doc] made safe as it is built.
func safe(doc: Dictionary) -> Dictionary:
	return SetPart.described(doc, palette, places) if not doc.is_empty() else {}


## What it is made of, by name.
func materials() -> Dictionary:
	return raw["materials"] if raw.get("materials") is Dictionary else {}


## The list it keeps under [param named], [] where it has none.
func listed(named: String) -> Array:
	return raw[named] if raw.get(named) is Array else []


## The thing named [param name] on its list [param named], {} for none.
func thing(named: String, name: String) -> Dictionary:
	for th: Variant in listed(named):
		if th is Dictionary and String((th as Dictionary).get("name", "")) == name:
			return th
	return {}


## Changed by [param how] (`(doc: Dictionary) -> String`, which changes what it is handed, "" for a change to keep), as a hand's
## version of it; with [param first], what its maker made of it is kept beside ([method Episode.keep_first]). "" written, else why
## not.
func change(how: Callable, first := false) -> String:
	if not stands():
		return "this episode has no %s yet" % called
	return hand.change_map(step, func(doc: Dictionary) -> String:
		if first:
			hand.open().keep_first(step)
		return String(how.call(doc)))
