extends RefCounted
class_name Moves

## Moves - what is done between the words of a script, as rows of `data/moves/` ([constant SCHEMA]): each move with the rest the
## voice takes for it, what its mark's number names, whether it brings a thing up to be shown or puts the shown one down, and the
## moments it makes. [MarkedScript] reads a script by them and whatever performs them keeps the same time ([method rest_of],
## [method lead_of]), so the voice waits exactly as long as a move takes. A new move is an entry there, and its pose where it is
## performed.
##
## Things come from a source (`sources`): the move that opens one says which, and where a source `pushes`, the first thing taken
## from it waits for that too (a move's `first`).
##
## Pure, any thread. Test: tests/format/marked_script_unit.gd.

const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "Whose moves they are."},
	"blurb": {"type": "text", "required": true, "blurb": "What is done between the words, in a sentence."},
	"mark": {"type": "key", "required": true, "blurb": "What a move's mark opens with (`<!-- table: draw 3 -->`: table)."},
	"thing": {"type": "key", "default": "thing", "blurb": "What a mark's number is kept as in the script as read."},
	"said": {"type": "text", "default": "",
		"blurb": "The lines of rules/ that say what something that happened was, its move's name after this."},
	"lay": {"type": "key", "default": "",
		"blurb": "The move that puts a shown thing down before another begins; none where nothing is shown."},
	"source": {"type": "key", "default": "", "blurb": "Where things come from until a move opens another source."},
	"opening": {"type": "record", "blurb": "How the words open.", "fields": {
		"words": {"type": "count", "default": 0,
			"blurb": "How many words come before any silence; 0 lets a silence come at once."},
		"breath": {"type": "seconds", "default": 3.0, "blurb": "What is only a breath, and stays where it is written."},
		"held": {"type": "seconds", "default": 30.0, "blurb": "The most that is kept of the silences written before them."}}},
	"sources": {"type": "map", "default": {}, "blurb": "Where things come from, by name.", "of": {"type": "record", "fields": {
		"about": {"type": "told", "required": true, "blurb": "What it is."},
		"opens": {"type": "key", "required": true, "blurb": "The move that opens it."},
		"pushes": {"type": "toggle", "default": false, "blurb": "Moved aside before the first thing is taken from it."},
		"shuffles": {"type": "toggle", "default": false, "blurb": "Its things are mixed first."},
		"kept": {"type": "toggle", "default": false, "blurb": "They are kept in something hollow and come out of it."},
		"jumpers": {"type": "toggle", "default": false, "blurb": "A thing may leave it by itself."},
		"beats": {"type": "toggle", "default": false,
			"blurb": "Nothing is taken from it: each beat's move begins a chapter of its own."}}}},
	"moves": {"type": "map", "required": true, "blurb": "The moves, by what a mark calls them.",
		"of": {"type": "record", "fields": {
		"about": {"type": "told", "required": true, "blurb": "What is seen."},
		"rest": {"type": "seconds", "default": 0.0, "blurb": "How long the voice rests for it."},
		"first": {"type": "seconds", "default": 0.0,
			"blurb": "...and more where it takes the first thing from a source that pushes."},
		"each": {"type": "seconds", "default": 0.0, "blurb": "...and more for each thing of its run after the first."},
		"written": {"type": "toggle", "default": true,
			"blurb": "A script's mark may name it; off, it is done between those that are."},
		"names": {"type": "choice", "options": ["", "thing", "beat", "event"], "default": "",
			"blurb": "What its mark's number is: a thing, a beat, or something that happened; nothing where empty."},
		"way": {"type": "choice",
			"options": ["", "drawn", "flown", "dealt", "swept", "shown", "sideways", "upright", "over", "searched"],
			"default": "", "blurb": "What it does with the thing it names ([Dealt]); `searched` looks through those still kept, nothing where empty."},
		"run": {"type": "toggle", "default": false, "blurb": "Its mark may name a run of things (`3-5`)."},
		"shows": {"type": "toggle", "default": false, "blurb": "It brings a thing up to be shown."},
		"lays": {"type": "toggle", "default": false, "blurb": "A thing still shown is put down first."},
		"ends": {"type": "toggle", "default": false, "blurb": "Nothing is shown after it."},
		"takes": {"type": "toggle", "default": false, "blurb": "It takes things from the source."},
		"chapter": {"type": "toggle", "default": false, "blurb": "A chapter of the video begins at it."},
		"source": {"type": "key", "default": "", "blurb": "The source it opens."},
		"view": {"type": "choice", "options": ["", "page", "glance", "top"], "default": "",
			"blurb": "Where the view goes at it: a page over the whole frame until the next, down to the top for a moment, or to the top to stay."},
		"reworded": {"type": "toggle", "default": false,
			"blurb": "A person may give it other words, take it out or add one; any other that happened stands as it did."},
		"moments": {"type": "list", "blurb": "What it makes that others answer.", "of": {"type": "key"}}}}}}}


## One move (a row of `moves`); one nobody registered rests for nothing and does nothing.
class Move extends RefCounted:
	var key := ""
	var about := ""
	var rest := 0.0
	var first := 0.0
	var each := 0.0
	var written := false
	var names := ""
	var way := ""
	var run := false
	var shows := false
	var lays := false
	var ends := false
	var takes := false
	var chapter := false
	var source := ""
	var view := ""
	var reworded := false
	var moments := PackedStringArray()

	func _init(as_key := "", row := {}) -> void:
		key = as_key
		if row.is_empty():
			return
		about = String(row["about"])
		rest = float(row["rest"])
		first = float(row["first"])
		each = float(row["each"])
		written = bool(row["written"])
		names = String(row["names"])
		way = String(row["way"])
		run = bool(row["run"])
		shows = bool(row["shows"])
		lays = bool(row["lays"])
		ends = bool(row["ends"])
		takes = bool(row["takes"])
		chapter = bool(row["chapter"])
		source = String(row["source"])
		view = String(row["view"])
		reworded = bool(row["reworded"])
		moments = PackedStringArray(row["moments"] if row.get("moments") is Array else [])


## One source (a row of `sources`).
class Source extends RefCounted:
	var key := ""
	var about := ""
	var opens := ""
	var pushes := false
	var shuffles := false
	var jumpers := false
	var kept := false
	var beats := false

	func _init(as_key := "", row := {}) -> void:
		key = as_key
		if row.is_empty():
			return
		about = String(row["about"])
		opens = String(row["opens"])
		pushes = bool(row["pushes"])
		shuffles = bool(row["shuffles"])
		jumpers = bool(row["jumpers"])
		kept = bool(row["kept"])
		beats = bool(row["beats"])


var mark := ""
var thing := ""
## The lines of rules/ that say what something that happened was, a move's name after it.
var said := ""
## The source things come from until a move opens another.
var source := ""
var opening_words := 0
var opening_breath := 0.0
var opening_held := 0.0
## How long a shown thing takes to be put down.
var lay := 0.0
var _moves: Dictionary[String, Move] = {}
var _sources: Dictionary[String, Source] = {}
static var _none := Move.new()
static var _nowhere := Source.new()
static var _read: Dictionary[String, Moves] = {}
static var _lock := Mutex.new()


## The moves of row [param of_row] ([constant SCHEMA]).
func _init(of_row: Dictionary) -> void:
	var row: Dictionary = Schema.filled(of_row, SCHEMA)
	mark = String(row["mark"])
	thing = String(row["thing"])
	said = String(row["said"])
	source = String(row["source"])
	var opening: Dictionary = Schema.filled(row.get("opening", {}), (SCHEMA["fields"] as Dictionary)["opening"])
	opening_words = int(opening["words"])
	opening_breath = float(opening["breath"])
	opening_held = float(opening["held"])
	var moves: Dictionary = row["moves"]
	for k: String in moves:
		_moves[k] = Move.new(k, moves[k])
	var sources_in: Dictionary = row["sources"]
	for k: String in sources_in:
		_sources[k] = Source.new(k, sources_in[k])
	lay = move(String(row["lay"])).rest


## The moves of `data/moves/`[param key], read once.
static func of(key: String) -> Moves:
	_lock.lock()
	var out: Moves = _read.get(key)
	_lock.unlock()
	if out == null:
		out = Moves.new(Data.read("moves", key))
		_lock.lock()
		_read[key] = out
		_lock.unlock()
	return out


## Move [param kind]; one that does nothing where there is none.
func move(kind: String) -> Move:
	return _moves.get(kind, _none)


func has(kind: String) -> bool:
	return _moves.has(kind)


func keys() -> Array[String]:
	return _moves.keys()


## The moves a script's marks may name, in the rows' order.
func written() -> Array[String]:
	var out: Array[String] = []
	for k in _moves:
		if _moves[k].written:
			out.append(k)
	return out


## Source [param key]; one that does nothing where there is none.
func source_of(key: String) -> Source:
	return _sources.get(key, _nowhere)


func sources() -> Array[String]:
	return _sources.keys()


## The rest the voice takes for [param kind]. [param showing]: a thing is up when it begins (a move that `lays` puts it down
## first); [param first]: nothing has left the source yet, and [param pushes]: that source is moved aside before the first thing
## (a move's `first`); [param n]: how many things it moves. Left unsaid, nothing up means the first thing.
func rest_of(kind: String, showing: bool, first: Variant = null, pushes := true, n := 1) -> float:
	var m := move(kind)
	var is_first: bool = (not showing and m.shows) if first == null else bool(first)
	return (lay if showing and m.lays else 0.0) \
		+ (m.rest + m.each * float(maxi(n - 1, 0)) + (m.first if is_first and pushes else 0.0))


## How long [param kind] waits after it begins before its own phases start: the last thing put down, or - where it is the first
## taken - the source pushed aside. [param showing] left unsaid is a thing up wherever it is not the first.
func lead_of(kind: String, first: bool, showing: Variant = null, pushes := true) -> float:
	var m := move(kind)
	var up: bool = (not first) if showing == null else bool(showing)
	return (lay if up and m.lays else 0.0) + (m.first if first and pushes else 0.0)


## Every moment the moves make, once each.
func moments() -> Array[String]:
	var out: Array[String] = []
	for k in _moves:
		for m in _moves[k].moments:
			if not out.has(m):
				out.append(m)
	return out
