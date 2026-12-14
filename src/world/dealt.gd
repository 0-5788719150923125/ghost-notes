extends RefCounted
class_name Dealt

## Dealt - flat things taken one after another from where they wait and shown, laid and turned, as a row of `data/dealt/`
## ([constant SCHEMA]) says: cards off a deck, prints out of a box. Each thing ([class Thing]) has its place and its own line of
## events ([class Event]), read off the acts as they fell ([method read]), and where it is at any moment follows from that alone
## ([method pose]). What is done with one goes by a way written down (`data/ways/`, [constant GOES]), between where it waits,
## where it is held and where it lies:
##
##   taken drawn off the top of the pile ([DealtPile]) and turned over, or pulled up out of the hollow it is kept in ([DrawnOut])
##   -
##             then held up (`drawn`) or put straight down (`dealt`)
##   swept     off the pile and along the top to its place, low, turning face up on the way, each a beat behind the last
##   flown     out of the pile on its own, from where it rides there ([member rides]): it lands, lies a moment, and is picked up
##   shown     picked up from where it lies, slid out from under whatever lies on it first ([method FlatLay.slid_out])
##   held      to the eye, turned to its back now and then, righted where it came up upside down ([HeldUp])
##   laid      down into its place, or let down into its hollow
##   turned    where it lies: a quarter turn (`sideways`), that back (`upright`), or over (`over`)
##
## One put back on the others lies on top of them, whatever order the places were made in ([method FlatLay.risen]). A thing's face
## is on its under side, its width along x and its top at -z. A pose is the same whenever it is asked.
##
## Test: tests/world/dealt_unit.gd.

const PAIR := {"type": "pair", "min": 0.0, "max": 60.0, "required": true}
const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What is dealt."},
	"blurb": {"type": "text", "required": true, "blurb": "How, in a sentence."},
	"holds": {"type": "key", "required": true, "blurb": "How one is held up (data/holds/)."},
	"moves": {"type": "key", "required": true,
		"blurb": "What is done with them between the words (data/moves/): each move's `way`."},
	"ways": {"type": "map", "of": {"type": "ref", "to": "ways"}, "default": {},
		"blurb": "What is done with one -> the way it goes, where it is another than [constant GOES] says."},
	"secs": {"type": "map", "of": {"type": "seconds"}, "default": {},
		"blurb": "What is done with one -> how long it takes, where that is not its way's own length."},
	"beside": {"type": "map", "of": {"type": "pair", "min": 0.0, "max": 60.0},
		"default": {"drawn": [2.6, 3.4], "flown": [4.2, 5.0], "shown": [0.9, 1.6]},
		"blurb": "One `drawn`, `flown` or `shown` -> between which of its seconds what goes beside it comes in."},
	"put_away": {"type": "seconds", "default": 0.5, "blurb": "...and it is gone this long into laying it down."},
	"size": {"type": "pair", "min": 0.001, "max": 10.0, "default": [0.07, 0.12],
		"blurb": "How wide and long one is, for the places they are laid in (meters)."},
	"thick": {"type": "number", "min": 0.00001, "max": 1.0, "default": 0.0007, "blurb": "How thick one is (meters)."},
	"prints": {"type": "key", "default": "card", "blurb": "How one is printed (data/prints/)."},
	"lays": {"type": "key", "default": "table", "blurb": "How they are laid out (data/lays/)."},
	"listed": {"type": "record", "default": {}, "blurb": "Those a show's brief lists ([Listed]).", "fields": {
		"region": {"type": "key", "default": "",
			"blurb": "The part of the brief they are listed in ([constant ScriptMarks.REGIONS])."},
		"told": {"type": "text", "default": "", "blurb": "What is told of the list in its place, `%d` how many."}}},
	"draw": {"type": "record", "default": {}, "blurb": "The order a show's number puts those listed in.", "fields": {
		"turns": {"type": "map", "default": {}, "blurb": "Which way up one may come, by the name a staging picks it by.",
			"of": {"type": "record", "fields": {
			"comes": {"type": "toggle", "required": true, "blurb": "Some come up upside down."},
			"read": {"type": "toggle", "required": true, "blurb": "...and are read and lie so: otherwise the hand rights them."},
			"about": {"type": "told", "required": true, "blurb": "As whoever picks it is told it."}}}},
		"salt": {"type": "text", "default": "dealt", "blurb": "What it is drawn by, with the show's number."},
		"upside": {"type": "fraction", "default": 0.0, "blurb": "How many come out upside down, where any may."},
		"most": {"type": "count", "default": 10, "blurb": "The most a plan takes: one that says more is cut to it."},
		"chosen": {"type": "pair", "min": 1.0, "max": 1000.0, "default": [12, 30],
			"blurb": "Between how many a plan that chooses the collection puts in it."},
		"jumps": {"type": "fraction", "default": 0.3,
			"blurb": "How often the first flies out on its own, where the plan lets one."},
		"jump_salt": {"type": "text", "default": "jumps", "blurb": "What says whether it does, with the show's number."},
		"run": {"type": "count", "default": 3, "blurb": "The fewest swept out together: fewer come one at a time."},
		"remarks": {"type": "record", "default": {}, "blurb": "Those whose picture is spoken of.", "fields": Draws.SOME},
		"links": {"type": "record", "default": {}, "blurb": "Those spoken of with the ones before.", "fields": Draws.SOME}}},
	"mixes": {"type": "record", "default": {}, "blurb": "How the pile is mixed before the first is taken ([GroupLaws.Chain]).",
		"fields": GroupLaws.CHAIN},
	"kept_in": {"type": "record", "default": {}, "blurb": "The hollow thing they are kept in, where they come out of one.",
		"fields": {
		"stock": {"type": "key", "default": "",
			"blurb": "How they lie in it (data/stocks/); none, and they are kept in nothing."},
		"thing": {"type": "key", "default": "box",
			"blurb": "The thing of the set they are in, by its name - what one is laid in that goes back there."},
		"lidded_as": {"type": "text", "default": "", "blurb": "The style of one ([method staged]) that has a lid."},
		"open": {"type": "vec3", "default": [0.15, 0.12, 0.22],
			"blurb": "How wide, tall and deep an open one stands at most (meters): one made bigger is stood smaller."},
		"lidded": {"type": "vec3", "default": [0.34, 0.14, 0.23], "blurb": "...and one under a lid."},
		"spare": {"type": "meters", "default": 0.035,
			"blurb": "How much wider than what it holds an open one's room is at least: its walls and a finger."},
		"beside": {"type": "pair", "min": -10.0, "max": 10.0, "default": [0.03, -0.04],
			"blurb": "How far out and toward the viewer of where the pile would be an open one stands (meters)."},
		"lidded_at": {"type": "vec3", "default": [0.0, 0.0, 0.0], "blurb": "Where a lidded one stays once it is brought in."},
		"salts": {"type": "record", "default": {}, "blurb": "What each of its numbers is drawn by, with the show's.", "fields": {
			"filed": {"type": "text", "default": "kept filed"}, "objects": {"type": "text", "default": "kept objects"},
			"back": {"type": "text", "default": "kept back"}}}}},
	"shines": {"type": "record", "default": {}, "blurb": "How what is printed on them catches the light ([FoilPrint]).",
		"fields": {
		"unseen": {"type": "count", "default": 3,
			"blurb": "How many are printed for those nobody drew, where the show says none of them."},
		"written": {"type": "count", "default": 6, "blurb": "...and the most, where it says them."},
		"salt": {"type": "text", "default": "left", "blurb": "What picks which, with the show's number and the printing."},
		"back": {"type": "fraction", "default": 0.8, "blurb": "A back's foil, of a front's."},
		"read": {"type": "fraction", "default": 0.25, "blurb": "...and one's that is read."},
		"lift": {"type": "fraction", "default": 0.06, "blurb": "How much light of its own a back has."},
		"read_lift": {"type": "fraction", "default": 0.5, "blurb": "...and one's that is read, so it can be in what shades it."},
		"breath": {"type": "seconds", "default": 5.5, "blurb": "How long a breath of the foil is, held up."},
		"back_breath": {"type": "seconds", "default": 7.0, "blurb": "...and lying."},
		"glint": {"type": "pair", "min": 0.0, "max": 600.0, "default": [7.0, 1.4],
			"blurb": "A glint crosses one held up this often, and takes this long (seconds)."}}},
	"page": {"type": "record", "default": {}, "blurb": "What goes beside one held up.", "fields": {
		"hold": {"type": "key", "default": "", "blurb": "How it is held (data/holds/); none, and nothing goes there."},
		"tall": {"type": "meters", "default": 0.126, "blurb": "How tall it is (meters)."},
		"from": {"type": "meters", "default": 0.22, "blurb": "It comes in from this far aside (meters)."}}},
	"moments": {"type": "map", "default": {}, "blurb": "What happens to them -> the name a burst marks it by ([NamedPlaces]): `mixed` the mixing begins, `flown` one flies, `up` one faces the eye, `twirled`, `down` one lands, `ends` the last is down.",
		"of": {"type": "record", "fields": {
			"named": {"type": "key", "required": true, "blurb": "The moment's name."},
			"secs": {"type": "seconds", "default": 0.3, "blurb": "How long it lasts, where what happens does not say."}}}},
	"flown": {"type": "record", "default": {}, "blurb": "Out of the pile on its own: when each part of it is done (seconds).",
		"fields": {
		"law": {"type": "key", "default": "",
			"blurb": "The law the pile is mixed by as it springs (data/laws/); none, and it springs off the top."},
		"salt": {"type": "text", "default": "flown", "blurb": "What that is drawn by, with the show's number."},
		"mixed": {"type": "seconds", "default": 2.4, "blurb": "The pile is done being mixed."},
		"eased": {"type": "seconds", "default": 0.35, "blurb": "It rides there, from the top of the pile."},
		"lands": {"type": "pair", "min": -10.0, "max": 10.0, "default": [0.16, 0.035],
			"blurb": "How far from where the pile is mixed it lands: away from the pile's side, and toward the viewer (meters)."},
		"clear": {"type": "pair", "min": 0.0, "max": 10.0, "default": [0.14, 0.18],
			"blurb": "How wide and deep a stretch is kept clear there (meters)."},
		"fly": {"type": "pair", "min": 0.0, "max": 60.0, "default": [1.15, 2.25], "blurb": "It springs, and lands."},
		"high": {"type": "number", "min": 0.0, "max": 2.0, "default": 0.13, "blurb": "How high it flies (meters)."},
		"round": {"type": "number", "min": 0.0, "max": 20.0, "default": 1.3,
			"blurb": "How many half turns it goes round in the air..."},
		"tumbles": {"type": "number", "min": 0.0, "max": 20.0, "default": 3.0, "blurb": "...and end over end."},
		"lies": {"type": "number", "min": -3.2, "max": 3.2, "default": 0.6, "blurb": "How it lies there (radians)."},
		"slips": {"type": "pair", "min": -1.0, "max": 1.0, "default": [0.006, 0.004],
			"blurb": "How far it slips as it lands (meters)..."},
		"slipping": {"type": "seconds", "default": 0.4, "blurb": "...and how long."}}},
	"pile": {"type": "record", "default": {}, "blurb": "The pile they are taken off.", "fields": DealtPile.FIELDS},
	"laid": {"type": "record", "default": {}, "blurb": "How the hand lays each in its place.", "fields": {
		"salt": {"type": "text", "default": "laid", "blurb": "What that is drawn by, with the show's number."},
		"off": {"type": "meters", "default": 0.0015, "blurb": "How far off it at most (meters)..."},
		"turned": {"type": "number", "min": 0.0, "max": 180.0, "default": 1.2, "blurb": "...and how far turned (degrees)."}}},
	"files": {"type": "record", "default": {}, "blurb": "What their pictures are called, beside the show.", "fields": {
		"front": {"type": "text", "default": "front_%d.png", "blurb": "Each drawn one's, by its number."},
		"back": {"type": "text", "default": "back.png", "blurb": "Their back."},
		"printing": {"type": "text", "default": "back_%s.png", "blurb": "...and a printing's of its own, by its name."}}},
	"twirl_room": {"type": "seconds", "default": 12.0,
		"blurb": "One twirled on purpose is one held at least this long, or else the longest held."}}}

## What an event does with its thing: a move's `way` ([Moves]), and `laid`, which the next act does to the one held up.
const WAYS: PackedStringArray = ["", "drawn", "flown", "dealt", "swept", "shown", "laid", "sideways", "upright", "over"]


## The way each goes (`data/ways/`), and one kept in a hollow out of it and back.
const GOES := {"drawn": "drawn", "dealt": "drawn", "swept": "swept", "flown": "gathered", "shown": "shown", "laid": "laid",
	"sideways": "turned", "upright": "turned", "over": "turned_over", "pulled": "pulled", "let_in": "let_in"}


## One thing done with a thing, a move of it ([Handled.Move]): its act begun at `begun` at the pace `s`, the move itself after
## `off` of its seconds (what goes first: the one held up before it laid, the pile pushed aside) and, where it is one of a run,
## `behind` more.
class Event extends Handled.Move:
	var way := ""
	var begun := 0.0
	var s := 1.0
	var off := 0.0
	var behind := 0.0

	func _init(of_way := "", from := 0.0, pace := 1.0, after := 0.0, run := 0.0, secs := 0.0) -> void:
		way = of_way
		begun = from
		s = maxf(pace, 0.05)
		sp = 1.0 / s
		off = after
		behind = run
		t0 = begun + (off + behind) * s
		dur = secs * s

	## It brings the thing from where it waited.
	func takes() -> bool:
		return way in ["drawn", "flown", "dealt", "swept"]

	## It is taken off the pile's top (one that flies out of it is not).
	func off_the_top() -> bool:
		return way in ["drawn", "dealt", "swept"]

	func turns() -> bool:
		return way in ["sideways", "upright", "over"]


## One thing: the place it lies in and how it comes, set by whoever deals it; its events by [method read].
class Thing extends RefCounted:
	var events: Array[Event] = []
	var pos := Vector3.ZERO
	var yaw := 0.0
	## It lies face down in its place, and it was laid there sideways (turned upright, it goes a quarter back).
	var down := false
	var sideways := false
	## How the hand laid it: off true by x and z, and turned.
	var hand := Vector3.ZERO
	## It is read upside down; it came out upside down and the hand turns it the right way up.
	var reversed := false
	var righted := false
	## It waits where it is seen, in the hollow it is kept in ([member Dealt.out]), here...
	var kept := false
	var kept_at := Transform3D.IDENTITY
	## ...and is put back there, so.
	var back := false
	var back_at := Transform3D.IDENTITY
	## What is printed on it ([PrintedCard]'s `card`), the printing it is in ([member Dealt.prints]), and its picture's file.
	var says := {}
	var print := ""
	var picture := ""
	## The things its place overlaps ([method Dealt.placed]).
	var laps: Array[int] = []

	## How it lies on the top, [param quarter] quarter turns round and turned [param over].
	func lies(thick: float, quarter := 0, over := false) -> Transform3D:
		if back:
			return back_at
		var round := yaw + hand.z + (PI if reversed else 0.0) + LaidFlat.SIDEWAYS * float(quarter)
		return Transform3D(Basis(Vector3.UP, round) * (Dealt.FACE_UP if down == over else Basis.IDENTITY),
			pos + Vector3(hand.x, thick * 0.5, hand.y))

	func upside() -> bool:
		return reversed or righted

	## What brings it, null where nothing does yet.
	func taken() -> Event:
		for e in events:
			if e.takes():
				return e
		return null


## Where a thing is ([method pose]), typed: kept by whoever poses and filled again for each. `beside`: how far in what goes beside
## it is; `since`: when it was last taken up.
class Posed extends RefCounted:
	var xf := Transform3D.IDENTITY
	var visible := false
	var up := false
	var beside := 0.0
	var since := 0.0


## Turned face up about its long side, a hair short of the half turn: which way round a thing eased between the two goes is
## settled by it.
static var FACE_UP := Basis(Vector3.BACK, PI)

var row := {}
var key := ""
var hold: HeldUp
var pile: DealtPile
var things: Array[Thing] = []
## How one kept in a hollow comes out of it and is put back.
var out := DrawnOut.new(Schema.whole({}, {"type": "record", "fields": DrawnOut.FIELDS}))
## The show's number, and what they are dealt for: the eye they are held up to and its lens, whether one is held with nothing
## beside it, whether there are words on their backs or their facts on their fronts, whether one is twirled on purpose ([method
## twirled]), and whether the first flies out of the mixing by itself.
var seed := 0
var eye := Transform3D.IDENTITY
var fov := 40.0
var alone := false
var reads := false
var fronted := false
var twirls := false
var flies := false
## Where they come from: the source its script says ([Moves]), off a squared pile or out of a hollow thing, or neither; a hollow
## one under a lid or open, how they lie in it (`file`, `piles`, `loose`) and what is kept there with them (data/props/).
var source := ""
var piled := false
var hollow := false
var lidded := false
var heaped := "file"
var keepsakes: Array = []
## What is printed on them: every printing they are in, the pile's own first (""), each one's back's picture file, how much foil
## is in them; those nobody drew, by printing, as a face says them ([member Thing.says]); and the printing of each one kept, where
## the show says which (else they are as those drawn).
var prints: Dictionary[String, PrintedCard] = {}
var backs: Dictionary[String, String] = {}
var foil := 0.6
var left: Dictionary[String, Array] = {}
var stocked := PackedStringArray()
## The picture at a path as it lands (`(path) -> Texture2D`), and its foil key (`(path) -> Vector2`).
var picture := Callable()
var picture_key := Callable()
## Set again as the show plays, and read as they stand ([method as_given]): where each is laid (`{pos, yaw, face}`), the acts as
## they fell (`[{a, t0, s}]`), and the show's clock.
var places: Array = []
var acts: Array = []
var now := 0.0
## The pile's mixes before the first is taken.
var mixes: GroupLaws.Chain = null
## One thing's thickness and size, what keeps clear of them on the top (x, z) and the top itself.
var thick := 0.0007
var size := Vector2(0.07, 0.12)
var keep := Rect2()
var within := Rect2(-10.0, -10.0, 20.0, 20.0)
## Where one that flies out on its own rides in the pile before it springs (`(v: float) -> Transform3D`, its own seconds), and
## where it lands.
var rides: Callable
var lands := Vector3.ZERO
# The acts as they fell ([method read]): when the source is opened, the pile begins to be mixed, the first is taken, and all lie
# there.
var opening := INF
var mixes_at := INF
var ends := INF
var first: Event = null
var searches: Array[Event] = []
var _moves: Moves
var _twirled := -2
var _ways := {}                       # what is done -> its way, and how long it takes
var _secs := {}
var _fly := Vector2.ZERO
var _rests := 0.0
var _slid := 0.0
var _foot := Vector2.ONE
var _placed_as: Array = []             # the places it stands in ([member places])
var _read_as: Array = []               # ...and the acts read, and whether one is twirled
var _flown_mixed := 0.0                # how long the pile is mixed on round one that flies, and is eased into that
var _flown_eased := 0.0
static var _rows := {}
static var _lock := Mutex.new()


func _init(of_row: Dictionary) -> void:
	row = of_row
	hold = HeldUp.of(String(row["holds"]))
	_moves = Moves.of(String(row["moves"]))
	pile = DealtPile.new(row["pile"])
	thick = float(row["thick"])
	size = _wide(row)
	_foot = size
	for done: String in GOES:
		var w := CarryWays.way(String((row["ways"] as Dictionary).get(done, GOES[done])))
		_ways[done] = w
		_secs[done] = maxf(float((row["secs"] as Dictionary).get(done, w.secs)), 0.05)
	var flown: Dictionary = row["flown"]
	_fly = Vector2(float(flown["fly"][0]), float(flown["fly"][1]))
	_flown_mixed = float(flown["mixed"])
	_flown_eased = float(flown["eased"])
	mixes = GroupLaws.Chain.new(row["mixes"])
	_rests = reached("flown", "from")
	_slid = reached("shown", "clear")


## Things dealt as row [param key] of `data/dealt/` says.
static func of(key: String) -> Dealt:
	var out := Dealt.new(row_of(key))
	out.key = key
	return out


## Row [param key] of `data/dealt/`, filled.
static func row_of(key: String) -> Dictionary:
	_lock.lock()
	if not _rows.has(key):
		_rows[key] = Schema.whole(Data.read("dealt", key, SCHEMA), SCHEMA)
	var out: Dictionary = _rows[key]
	_lock.unlock()
	return out


## Those a brief lists, as row [param key] has them.
static func listed(key: String) -> Listed:
	var of := row_of(key)
	return Listed.new(String(of["listed"]["region"]), String(of["listed"]["told"]), String(of["draw"]["salt"]),
		float(of["draw"]["upside"]))


## How wide and long one is, for the places they are laid in, and how thick: row [param key]'s.
static func foot_of(key: String) -> Vector2:
	return _wide(row_of(key))


static func thick_of(key: String) -> float:
	return float(row_of(key)["thick"])


static func _wide(of_row: Dictionary) -> Vector2:
	return Vector2(float(of_row["size"][0]), float(of_row["size"][1]))


func foot() -> Vector2:
	return _foot


## How long [param done] takes ([constant GOES]; its own seconds).
func secs_of(done: String) -> float:
	return _secs[done]


## When a thing [param done] with is at its way's last key on [param place] (its own seconds).
func reached(done: String, place: String) -> float:
	var w: CarryWays.Way = _ways[done]
	return w.when(place) * secs_of(done) / w.secs


## How long the hand finds the pile, or the one it takes, before that moves (its own seconds).
func finds() -> float:
	var w: CarryWays.Way = _ways["drawn"]
	return w.at[0] * secs_of("drawn") / w.secs


# --- planned ----------------------------------------------------------------------------------------

## What a show says is dealt in it, as its agents wrote it: those drawn, in order (`{key, name, numeral, booklet, position,
## reversed, righted}`); how many the pile held then (0: not said); those the draw left; those its writer chose for it, else only
## how many of each printing.
class Said extends RefCounted:
	var drawn: Array = []
	var count := 0
	var left: Array = []
	var chosen: Array = []
	var counted := {}

	## What episode [param pay] (as a document hands it) says: its `cards` as they were drawn, how many they were drawn from
	## (`deck_n`), what the draw `left`, and its producer's own (`plan`: a `deck` chosen, an `inventory` counted).
	static func of(pay: Dictionary) -> Said:
		var out := Said.new()
		var plan: Dictionary = pay["plan"] if pay.get("plan") is Dictionary else {}
		out.drawn = pay["cards"] if pay.get("cards") is Array else []
		out.count = int(pay.get("deck_n", 0))
		out.left = pay["left"] if pay.get("left") is Array else []
		out.chosen = (plan["deck"] as Array).filter(func(c: Variant) -> bool: return c is Dictionary) if plan.get("deck") is Array else []
		var inventory: Dictionary = plan["inventory"] if plan.get("inventory") is Dictionary else {}
		out.counted = inventory["printings"] if inventory.get("printings") is Dictionary else {}
		return out


## Where the hollow thing they are kept in is written to stand (ZERO: nowhere, [method center]).
var stands := Vector3.ZERO
var _planned: Array = []               # the places as they were planned, before they stepped clear of anything


## How many the pile holds where a show staged [param staged] says [param said]: what they were drawn from, else those chosen for
## it, else those drawn and left - never fewer than are drawn; as many as the row says where it says none of these. None in a show
## that draws none.
func many_of(said: Said, staged: Dictionary) -> int:
	if String(staged["source"]) == "none":
		return 0
	var n := said.count
	if n <= 0:
		n = said.chosen.size()
	if n <= 0 and not said.left.is_empty():
		n = said.drawn.size() + said.left.size()
	return maxi(n if n > 0 else int(row["pile"]["many"]), maxi(said.drawn.size(), 1))


## Everything planned of them at once, from [member seed], [member source], [member eye], [member stands] and where the pile is
## mixed and kept ([member DealtPile.middle], [member DealtPile.side]): what [param said] says is drawn, printed as [param look]
## and shown as [param staged]; the pile's own small differences and then the places, drawn from [param rng] in that order; and
## the pile put aside where they crowd it. They lie on [param on] (a top, [method Tables.inside]), seen by [param view] ([method
## NamedPlaces.seated]). The places its writer gave are taken where they are sound, and the ones drawn are drawn either way, so
## what is drawn after them is the same.
func planned(said: Said, staged: Dictionary, look: Dictionary, view: Dictionary, rng: RandomNumberGenerator,
	on: Dictionary) -> void:
	var from := _moves.source_of(source)
	piled = from.shuffles
	hollow = from.kept
	alone = String(staged["text"]) != "booklet"
	reads = String(staged["text"]) == "back"
	fronted = String(staged["text"]) == "front"
	lidded = not String(row["kept_in"]["lidded_as"]).is_empty() and String(staged.get("box_style", "")) \
		== String(row["kept_in"]["lidded_as"])
	heaped = String(staged.get("contents", "file"))
	keepsakes = staged["keepsakes"] if staged.get("keepsakes") is Array else []
	foil = float(look.get("foil", 0.6))
	size = PrintedCard.size_of(look, String(row["prints"]))
	var loose: Dictionary = row["pile"]
	pile.count = many_of(said, staged)
	pile.off_true = []
	for i in pile.count + 1:
		pile.off_true.append(_off_true(rng, loose))
	var lays := LaidFlat.of(String(row["lays"]))
	var asked := said.drawn.map(LaidFlat.place_of)
	keep = keeps_clear(pile.side)
	var drawn := lays.piled(asked, rng, view, keep, hollow, center() != Vector3.ZERO)
	var given := lays.given(asked, view, keep, on)
	places = given if not given.is_empty() else drawn
	_planned = places
	within = lays.top.grow(-lays.hem)
	_print_as(said, look)
	_take_drawn(said, look, asked)
	put_aside(on, view)
	keep = keeps_clear(pile.side)
	lands = pile.middle + Vector3(-signf(pile.side.x) * float(row["flown"]["lands"][0]), 0.0, float(row["flown"]["lands"][1]))


## A small difference a hand makes, x and z and turned, as [param of] bounds it.
static func _off_true(rng: RandomNumberGenerator, of: Dictionary) -> Vector3:
	var off := float(of["off"])
	var turned := float(of["turned"])
	return Vector3(rng.randf_range(-off, off), rng.randf_range(-off, off), deg_to_rad(rng.randf_range(-turned, turned)))


## Each drawn one, in its printing, laid as the hand lays it.
func _take_drawn(said: Said, look: Dictionary, asked: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, String(row["laid"]["salt"])])
	things = []
	for i in said.drawn.size():
		var one := Thing.new()
		one.says = said.drawn[i]
		one.print = PrintedCard.series_of(look, one.says)
		one.picture = String(row["files"]["front"]) % (i + 1)
		one.sideways = LaidFlat.lies_sideways(asked[i])
		one.reversed = bool(one.says.get("reversed", false))
		one.righted = bool(one.says.get("righted", false))
		one.back = hollow and String((asked[i] as Dictionary).get("destination", "")) == String(row["kept_in"]["thing"])
		one.hand = _off_true(rng, row["laid"])
		things.append(one)


## Every printing they are in, the pile's own ("") first, each with its back's file and those of it nobody drew; and the printing
## of each one kept, where it was said which.
func _print_as(said: Said, look: Dictionary) -> void:
	var names: Array[String] = [""]
	stocked = PackedStringArray()
	for c: Dictionary in said.chosen:
		stocked.append(PrintedCard.series_of(look, c))
	if stocked.is_empty():
		for name: Variant in said.counted:
			for i in maxi(0, int(said.counted[name])):
				stocked.append(String(name))
	for c: Dictionary in said.drawn + said.chosen:
		var name := PrintedCard.series_of(look, c)
		if not names.has(name):
			names.append(name)
	for name: Variant in said.counted:
		if int(said.counted[name]) > 0 and not names.has(String(name)):
			names.append(String(name))
	prints = {}
	backs = {}
	left = {}
	for name in names:
		prints[name] = PrintedCard.of(PrintedCard.look_of(look, {"series": name}) if not name.is_empty() else look)
		backs[name] = String(row["files"]["back"]) if name.is_empty() else String(row["files"]["printing"]) \
			% Manuscript.slug(name)
		left[name] = _left_in(said, look, name)


## Those of printing [param name] the draw left, as a face says one ([PrintedCard]): its name and numeral, its group as its one
## fact, its meaning as its text. Those chosen less the drawn, else what the draw says it left.
func _left_in(said: Said, look: Dictionary, name: String) -> Array:
	var drawn := {}
	for c: Dictionary in said.drawn:
		drawn[String(c.get("key", ""))] = true
	var out: Array = []
	for c: Variant in said.chosen if not said.chosen.is_empty() else said.left:
		if not (c is Dictionary) or drawn.has(String((c as Dictionary).get("key", ""))):
			continue
		var one: Dictionary = c
		if PrintedCard.series_of(look, one) != name or String(one.get("name", "")).strip_edges().is_empty():
			continue
		var group := String(one.get("group", "")).strip_edges()
		out.append({"key": String(one.get("key", "")), "name": String(one.get("name", "")),
			"numeral": String(one.get("numeral", "")),
			"booklet": {"keywords": [group] if not group.is_empty() else [], "upright": String(one.get("meaning", ""))}})
	return out


## The pile put aside where the first of the places it would crowd (its row's `crowd`) says so, more often than not: to the spot
## farther out, seen whole on [param on], that is farthest from the places by the least slide - and from the start where that is
## the first one. It stays where nothing crowds it, they are kept in something, or there is nowhere better.
func put_aside(on: Dictionary, view: Dictionary) -> void:
	pile.aside_for = -1
	pile.far = pile.side
	if hollow or places.is_empty():
		return
	var feet := _feet()
	var crowds := float(row["pile"]["crowd"])
	var here := keeps_clear(pile.side)
	var crowd := -1
	for i in feet.size():
		if _apart(here, feet[i]) < crowds:
			crowd = i
			break
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, String(row["pile"]["salt"])])
	if crowd < 0 or rng.randf() >= float(row["pile"]["asides"]):
		return
	var out_by := signf(pile.side.x)
	var best := -INF
	for dx in range(4, 17):
		for dz in range(-3, 3):
			var at := pile.side + Vector3(out_by * float(dx) * 0.01, 0.0, float(dz) * 0.02)
			var r := keeps_clear(at)
			if not LaidFlat.seen_whole(r, view):
				continue
			if not (Tables.inside(on, r.position, Tables.EDGE) and Tables.inside(on, r.end, Tables.EDGE)
					and Tables.inside(on, Vector2(r.position.x, r.end.y), Tables.EDGE)
						and Tables.inside(on, Vector2(r.end.x, r.position.y), Tables.EDGE)):
				continue
			var near := INF
			for f in feet:
				near = minf(near, _apart(r, f))
			# room enough wins; past it, the shorter slide
			var score := minf(near, crowds + 0.03) - at.distance_to(pile.side) * 0.1
			if near > _apart(here, feet[crowd]) + 0.02 and score > best:
				best = score
				pile.far = at
	if best == -INF:
		return
	if crowd == 0:
		pile.side = pile.far
	else:
		pile.aside_for = crowd


static func _apart(a: Rect2, b: Rect2) -> float:
	return Vector2(maxf(0.0, maxf(a.position.x - b.end.x, b.position.x - a.end.x)),
		maxf(0.0, maxf(a.position.y - b.end.y, b.position.y - a.end.y))).length()


## The places as they are, each as the stretch of the top it takes (x by z).
func _feet() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for p: Dictionary in places:
		out.append(FlatLay.foot(p["pos"], float(p["yaw"]), size))
	return out


## The places stepped aside from [param outlines], what was moved onto them ([method LaidFlat.stepped_clear]): back where they
## were planned once nothing is on them.
func step_clear(outlines: Array, view: Dictionary, on: Dictionary) -> void:
	places = LaidFlat.of(String(row["lays"])).stepped_clear(_planned, outlines, view, keep, on)


## The rectangle none may be laid in: round the pile kept at [param at], or round the hollow thing they are kept in.
func keeps_clear(at: Vector3) -> Rect2:
	var most := kept_most() if hollow else Vector3.ZERO
	return clear_of(key, at, Vector2(most.x, most.z), center())


## Where the hollow thing they are kept in has a place of its own: where it is written, or where one with a lid stays; ZERO where
## it stands beside where the pile would be.
func center() -> Vector3:
	if not hollow:
		return Vector3.ZERO
	return _vec(row["kept_in"]["lidded_at"]) if lidded else stands


## How big it stands at most: an open one files them on edge, face to the viewer, so it is at least as wide as they are and a
## little more.
func kept_most() -> Vector3:
	var most := _vec(row["kept_in"]["lidded" if lidded else "open"])
	if not lidded:
		most.x = maxf(most.x, size.x + float(row["kept_in"]["spare"]))
	return most


## The room it has ([method LayoutPlacer.stand_apart]): its own place, else beside where the pile would be, an open one inward of
## it and no smaller than what it holds.
func room() -> Dictionary:
	var at := center()
	return {"center": at if at != Vector3.ZERO else kept_beside(key, pile.side), "written": at != Vector3.ZERO and not lidded,
		"most": kept_most(),
		"long": "across" if lidded else "deep", "inward": not lidded, "keeps": 0.0 if lidded else size.x * 1.03}


## The stretch round where the pile is mixed - or, where they are kept in something, over all their places.
func mixed_over() -> Rect2:
	if hollow:
		var out := Rect2()
		for f in _feet():
			out = f if out.size == Vector2.ZERO else out.merge(f)
		return out.grow(PLACE_MARGIN)
	return _round(pile.middle, row["pile"]["mixed_over"]) if piled else Rect2()


## How much wider than it is each place is kept clear (meters).
const PLACE_MARGIN := 0.03


## Where nothing else may stand (x by z): their places, where the pile is kept, put aside and mixed and where one lands that flies
## out of it - or the hollow thing they are kept in and, where that is [param box] as it stands, where its lid is put down.
func kept_clear(box := AABB()) -> Array[Rect2]:
	var out: Array[Rect2] = []
	if not piled and not hollow:
		return out
	for f in _feet():
		out.append(f.grow(PLACE_MARGIN))
	out.append(_round(pile.side, row["pile"]["clear"]))
	if pile.aside_for >= 0:
		out.append(_round(pile.far, row["pile"]["clear"]))
	out.append(mixed_over())
	if piled:
		out.append(_round(lands, row["flown"]["clear"]))
		return out
	out.append(keep)
	if lidded and box.size != Vector3.ZERO:
		var x := box.get_center().x + signf(pile.side.x) * (box.size.x + 0.025)
		out.append(Rect2(x - box.size.x * 0.5 - 0.025, box.position.z + 0.08 - 0.025, box.size.x + 0.05, box.size.z + 0.05))
	return out


static func _round(at: Vector3, of: Array) -> Rect2:
	var wide := Vector2(float(of[0]), float(of[1]))
	return Rect2(Vector2(at.x, at.z) - wide * 0.5, wide)


## What is worked beside them keeps off (x by z): their places, and what they are taken from.
func worked_round() -> Array:
	var out: Array = _feet()
	if piled or hollow:
		out.append(keep)
	return out


## How long the pile is mixed (seconds), from when the script [param parsed] mixes it to the first taken, each of its words said
## at [param times]: INF where it mixes none or takes none.
func mixing_room(parsed: Dictionary, times: PackedFloat32Array) -> float:
	var from := INF
	for a: Dictionary in parsed.get("actions", []):
		var after := mini(int(a["after"]), times.size())
		var move := _moves.move(String(a["kind"]))
		if not move.source.is_empty() and _moves.source_of(move.source).shuffles:
			from = times[after] - float(a["dur"]) - ReadingFollower.GAP_TAIL if after < times.size() else INF
		elif move.takes:
			return times[after - 1] + 0.4 + ReadingFollower.GAP_LEAD - from if after > 0 and from < INF else INF
	return INF


## The first of the script [param parsed]'s moves that shows one flies out of the pile by itself.
func first_flies(parsed: Dictionary) -> bool:
	for a: Dictionary in parsed.get("actions", []):
		var move := _moves.move(String(a["kind"]))
		if move.shows:
			return move.way == "flown"
	return false


# --- given ------------------------------------------------------------------------------------------

## Everything a show gives is in: the size they are printed at, and the pile as the laws mix it.
func begin() -> void:
	if prints.has(""):
		size = prints[""].size
	pile.base = pile.middle
	mixes.seed = seed
	mixes.rests = pile.slots()
	mixes.base = pile.base
	mixes.takes = {"thick": pile.thick, "lift": Tables.LAYERS_UNDER}
	mixes.foot = _foot
	mixes.about = Vector2(pile.middle.x, pile.middle.z)
	if not String(row["flown"]["law"]).is_empty():
		rides = _ridden
	_placed_as = []
	_read_as = []


## This as it is given now: each in its place and the acts read, again where either is another than it was.
func as_given() -> Dealt:
	if _placed_as.size() != 1 or not is_same(_placed_as[0], places):
		_placed_as = [places]
		for i in mini(things.size(), places.size()):
			var place: Dictionary = places[i]
			things[i].pos = place["pos"]
			things[i].yaw = float(place["yaw"])
			things[i].down = String(place.get("face", "up")) == "down"
		placed(_foot)
	if _read_as.size() != 2 or not is_same(_read_as[0], acts) or _read_as[1] != twirls:
		read(acts, source)
		_read_as = [acts, twirls]
	return self


## What it is kept in is another, or none: its places there are read again.
func kept_anew() -> void:
	_placed_as = []


# --- the acts --------------------------------------------------------------------------------------

## Each thing's events, and when the source opens, the pile is mixed and all lie there, from the acts as they fell ([param sched]:
## `{a: {kind, card, last}, t0, s}` each, t0 INF where the voice has not reached it). [param source]: where they come from
## ([Moves]).
func read(sched: Array, source: String) -> void:
	for th in things:
		th.events = []
	opening = INF
	mixes_at = INF
	ends = INF
	first = null
	searches = []
	_twirled = -2
	var pushes := _moves.source_of(source if _moves.sources().has(source) else _moves.source).pushes
	var n := things.size()
	var up := -1
	var moved := false
	for e: Dictionary in sched:
		var a: Dictionary = e["a"]
		var t0 := float(e["t0"])
		var s := float(e["s"])
		var kind := String(a["kind"])
		var move := _moves.move(kind)
		if not move.source.is_empty():
			opening = minf(opening, t0)
			if _moves.source_of(move.source).shuffles:
				mixes_at = t0
			continue
		var showing := up >= 0
		if showing and move.lays:
			things[up].events.append(Event.new("laid", t0, s, 0.0, 0.0, secs_of("laid")))
			up = -1
		var off := _moves.lead_of(kind, move.takes and not moved, showing, pushes)
		if move.takes and first == null:
			first = Event.new(move.way, t0, s, off)
		moved = moved or move.takes
		var k := int(a.get(_moves.thing, 0)) - 1
		if move.way == "searched":
			searches.append(Event.new("searched", t0, s, off))
		elif not move.way.is_empty():
			var last := clampi(int(a.get("last", k + 1)) - 1, k, n - 1) if move.run else k
			for j in range(maxi(k, 0) if move.run else k, last + 1):
				if j >= 0 and j < n:
					things[j].events.append(Event.new(move.way, t0, s, off, move.each * float(j - k), secs_of(move.way)))
					if move.shows:
						up = j
		elif move.ends:
			ends = t0


## The first of them was flown, at the pace it was (0 where it was not).
func flown_pace() -> float:
	return first.s if first != null and first.way == "flown" else 0.0


## How long a search lasts (its own seconds).
func search_secs() -> float:
	for k in _moves.keys():
		if _moves.move(k).way == "searched":
			return _moves.move(k).rest
	return 0.0


## When [param e] has its thing up, held to the eye: INF for one that does not.
func up_at(e: Event) -> float:
	return e.ends() if e.way in ["drawn", "flown", "shown"] else INF


## When [param e] has its thing down, in its place: INF for one that does not.
func down_at(e: Event) -> float:
	return e.ends() if e.way in ["dealt", "swept", "laid"] else INF


## When what [param e] does with a thing lying there is done.
func turned_at(e: Event) -> float:
	return e.ends()


## When thing [param k] held up by its event [param i] goes down again: the next one's beginning where it lays it, else INF.
func until(k: int, i: int) -> float:
	var ev := things[k].events
	return ev[i + 1].begun if i + 1 < ev.size() and ev[i + 1].way == "laid" else INF


## From when one is first up to when it goes down again: both INF for one never held up.
func held_span(k: int) -> Vector2:
	if k >= 0 and k < things.size():
		var ev := things[k].events
		for i in ev.size():
			var up := up_at(ev[i]) if ev[i].t0 < INF else INF
			if up < INF:
				return Vector2(up, until(k, i))
	return Vector2(INF, INF)


# --- the pile --------------------------------------------------------------------------------------

## When thing [param k] leaves the pile's top, or INF: one that does not come off it, or is not reached.
func leaves(k: int) -> float:
	var e := things[k].taken()
	return e.t0 if e != null and e.off_the_top() and e.t0 < INF else INF


## How many have been taken off the pile's top by [param t].
func taken_by(t: float) -> int:
	var n := 0
	for k in things.size():
		if leaves(k) <= t:
			n += 1
	return n


## How many are taken off it before thing [param k].
func taken_before(k: int) -> int:
	var n := 0
	for j in mini(k, things.size()):
		if leaves(j) < INF:
			n += 1
	return n


## Whether the next taken at [param t] waits upside down: the pile's top one lies as the thing it is comes up.
func next_upside(t: float) -> bool:
	for k in things.size():
		var e := things[k].taken()
		if e == null or t < (e.t0 if e.off_the_top() else e.begun):
			return things[k].upside()
	return not things.is_empty() and things[-1].upside()


## Where the pile is at [param t]: pushed aside once it is squared - or, for one flown out of it, once it is mixed.
func pile_at(t: float) -> Vector3:
	if first == null:
		return pile.middle
	var from := first.begun + (float(row["flown"]["mixed"]) if first.way == "flown" else finds()) * first.s
	var crowded := INF
	if pile.aside_for >= 0 and pile.aside_for < things.size():
		var e := things[pile.aside_for].taken()
		crowded = e.at(-e.behind) if e != null else INF
	return pile.at(t, from, first.s, crowded)


## Thing [param k] on top of the pile, the way it will come up.
func on_pile(k: int) -> Transform3D:
	var e := things[k].taken() if k < things.size() else null
	var upside := k < things.size() and things[k].upside()
	return pile.top(taken_before(k), thick, PI if upside else 0.0, e == null or not e.off_the_top())


## Where thing [param k] waits: in its hollow, or on top of the pile.
func waits(k: int) -> Transform3D:
	return things[k].kept_at if things[k].kept else on_pile(k)


## When the first is taken: INF where none is yet.
func first_at() -> float:
	return first.begun if first != null else INF


## When the mixing began: one under way as a show begins part way is under way now, not its whole past ago.
func mixed_from() -> float:
	return maxf(mixes_at, minf(0.0, now))


## Where the pile stands at [param t] - on the floor of what they are kept in, where they lie flat there.
func stands_at(t: float) -> Vector3:
	if not hollow:
		return pile_at(t)
	if out.stock == null:
		return pile.side
	var inner := out.stock.inner
	return Vector3(inner.get_center().x, inner.position.y, inner.get_center().z)


## Where each of the pile's is, the bottom one first, as [method pose_pile] posed it, and how many of them are there.
var heap: Array[Transform3D] = []
var heap_left := 0


## The pile at [param t]: mixed until the first is taken, then squared - or mixed once more as that one flies out of it. Each
## carries its own way round through the mixes, and the one that ends on top lies as the next one drawn comes up.
func pose_pile(t: float) -> void:
	var ts := mixed_from()
	var te := first_at()
	var flown := flown_pace()
	var squares := finds()
	pile.base = stands_at(t)
	mixes.base = pile.base
	mixes.room = te - ts if te < INF else INF
	var mixed := piled and ts < INF
	var turns := _turned_by_mixes(t, ts, te, flown) if mixed else PackedFloat32Array()
	# a mix the first taken cuts off is finished, not undone ([method GroupLaws.Chain.finished])
	var cut := mixes.cut_off(te - ts) if mixed and flown == 0.0 else null
	var settled := te + squares if cut != null else te
	var top := pile.slot_after(taken_by(t))
	heap.resize(pile.count)
	heap_left = top + 1 if not hollow or (out.kept != null and out.kept.way == "flat") else 0
	for i in pile.count:
		var xf := pile.rest(i)
		if t >= ts:
			if t < te:
				xf = mixes.pose(i, t - ts)
			elif flown > 0.0 and te < INF and t < te + _flown_mixed * flown:
				xf = _flying_out(i, (t - te) / flown, mixes.pose(i, te - ts))
			elif t < te + squares and te < INF and flown == 0.0:
				xf = mixes.finished(i, (t - te) / squares, te - ts, cut) if cut != null \
					else mixes.pose(i, te - ts).interpolate_with(xf, smoothstep(0.0, 1.0, (t - te) / squares))
		# once the mixing is over, the top one's back lies as the one it is will come up: that takes its place as it is taken
		var spin := turns[i] if mixed else 0.0
		if piled and i == top and (not mixed or t >= settled):
			spin = PI if next_upside(t) else 0.0
		if spin != 0.0:
			xf.basis = xf.basis * Basis(Vector3.UP, spin)
		heap[i] = xf


## The turn each slot's carries at [param t] ([method GroupLaws.Chain.turns]): the one that ends on top lies as the next drawn
## comes up, a mix the first taken cuts off finished.
func _turned_by_mixes(t: float, ts: float, te: float, flown: float) -> PackedFloat32Array:
	var ended := te - ts - 0.001
	var until := 0
	var last := -1
	var cut := mixes.cut_off(te - ts) != null
	if te < INF and not things.is_empty():
		until = mixes.index_at(ended) + int(cut)
		last = 1 if next_upside(te - 0.001) else 0
	var idx := mixes.index_at(minf(t - ts, ended)) + int(cut and flown == 0.0 and t >= te + finds())
	return mixes.turns(idx, until, last)


## The mix one flies out of by itself (its row's `flown`), outside the chain: null where none does, or it names no law.
func flown_out_of() -> GroupLaws.Link:
	var of: Dictionary = row["flown"]
	return mixes.one(String(of["law"]), float(of["mixed"]), hash([seed, String(of["salt"])])) \
		if not String(of["law"]).is_empty() else null


## Where one that flies rides before it springs ([member rides]): the top of what lets go last, so it is never fallen on.
func _ridden(v: float) -> Transform3D:
	var m := flown_out_of()
	mixes.base = pile.base
	return mixes.posed(mixes.tracks(m).to.find(mixes.many() - 1), v, m)


## Slot [param i] [param v] seconds into the mix one flies out of, eased in from [param was], wherever the mixing left it.
func _flying_out(i: int, v: float, was: Transform3D) -> Transform3D:
	var m := flown_out_of()
	if m == null:
		return was
	var xf := mixes.posed(i, v, m)
	return was.interpolate_with(xf, smoothstep(0.0, 1.0, v / _flown_eased)) if v < _flown_eased else xf


# --- where they lie --------------------------------------------------------------------------------

## Their places are set: which overlap ([member Thing.laps]), as things [param foot] in size.
func placed(foot: Vector2) -> void:
	for th in things:
		th.laps = []
	for i in things.size():
		for j in range(i + 1, things.size()):
			if not things[i].back and not things[j].back and FlatLay.overlaps(_as_laid(i), _as_laid(j), foot):
				things[i].laps.append(j)
				things[j].laps.append(i)


func _as_laid(k: int) -> Dictionary:
	var th := things[k]
	return {"pos": th.pos + Vector3(th.hand.x, 0.0, th.hand.y), "yaw": th.yaw + th.hand.z}


## When thing [param k] was last set down, as of [param t]: the moment it lands, counted from the start of its way down, so what
## it comes to rest on is settled before it arrives; INF while it waits or is in a hand. One picked up still lies until it has
## slid out: what lies on it stays up until then.
func _set_down(k: int, t: float) -> float:
	var down := INF
	for e in things[k].events:
		if e.begun == INF or t < e.begun:
			break
		if e.way == "shown":
			if t >= e.at(_slid):
				down = INF
		elif not e.turns():
			down = down_at(e)
	return down


## How much higher thing [param k] lies at [param t] than its place says ([method FlatLay.risen]).
func _risen(k: int, t: float) -> float:
	if things[k].laps.is_empty():
		return 0.0
	var downs := PackedFloat32Array()
	var heights := PackedFloat32Array()
	var laps: Array = []
	for j in things.size():
		downs.append(_set_down(j, t))
		heights.append(things[j].pos.y)
		laps.append(things[j].laps)
	return FlatLay.risen(k, downs, heights, laps, thick)


## Thing [param k], lying [param lying], slid out from under those on it at [param t] ([method FlatLay.slid_out]).
func _slid_out(k: int, lying: Transform3D, t: float) -> Transform3D:
	var th := things[k]
	if th.laps.is_empty():
		return lying
	var mine := _set_down(k, t)
	var over: Array[Dictionary] = []
	var beside: Array[Dictionary] = []
	for j in things.size():
		var down := _set_down(j, t)
		if j == k or down == INF:
			continue
		var place := {"pos": things[j].pos, "yaw": things[j].yaw}
		if not th.laps.has(j):
			beside.append(place)
		elif down > mine:
			over.append(place)
	if over.is_empty() or mine == INF:
		return lying
	var way := FlatLay.slid_out(Vector2(lying.origin.x, lying.origin.z), th.yaw, size, over, beside, keep, within)
	return Transform3D(lying.basis, lying.origin + Vector3(way.x, 0.0, way.y))


# --- where one is ----------------------------------------------------------------------------------

## Thing [param k] at [param t] into [param to]: how the events before the one under way left it - lying, so many quarter turns
## round, turned over or not, or held up - and the one under way posed from it. One no event has reached waits: unseen on the
## pile, in its place in a hollow.
func pose(to: Posed, k: int, t: float) -> void:
	to.xf = Transform3D.IDENTITY
	to.visible = false
	to.up = false
	to.beside = 0.0
	to.since = 0.0
	var th := things[k]
	var ev := th.events
	var cur := -1
	for i in ev.size():
		if t >= ev[i].begun and ev[i].begun < INF:
			cur = i
	if cur < 0:
		if th.kept:
			to.visible = true
			to.xf = th.kept_at
		return
	to.visible = true
	# one laid sideways can be turned upright
	var least := -1 if th.sideways else 0
	var quarter := 0
	var over := false
	var was_up := INF
	var was_taken := -1
	for i in cur:
		var up := up_at(ev[i])
		if up < INF:
			was_up = up
			was_taken = i
		match ev[i].way:
			"sideways":
				quarter += 1
			"upright":
				quarter = maxi(quarter - 1, least)
			"over":
				over = not over
	var e := ev[cur]
	var u := e.now(t)
	to.since = e.begun
	var lying := th.lies(thick, quarter, over)
	lying.origin.y += _risen(k, minf(t, e.t0) if e.way == "shown" else t)
	var presented := Transform3D.IDENTITY
	if e.way in ["drawn", "flown", "shown"]:
		presented = held(k, t, up_at(e), until(k, cur))
	if u < 0.0 and e.takes():
		# the one before is still going down, or ahead of it in its run: this one waits
		to.xf = waits(k)
		to.visible = th.kept or e.way == "flown"
		return
	match e.way:
		"drawn":
			to.xf = _gone(k, e, t, waits(k), presented)
			to.up = true
		"flown":
			to.xf = _flown(k, u, t, e, presented)
			to.up = true
		"dealt", "swept":
			to.xf = _gone(k, e, t, waits(k), lying)
		"shown":
			to.xf = _gone(k, e, t, lying, presented) if u >= 0.0 else lying
			to.up = u >= 0.0
		"laid":
			to.xf = _gone(k, e, t, held(k, e.begun, was_up, e.begun), lying)
			var gone := float(row["put_away"])
			if u < gone:
				to.beside = 1.0 - smoothstep(0.0, 1.0, u / gone)
			if was_taken >= 0:
				to.since = ev[was_taken].begun
		_:
			to.xf = _gone(k, e, t, lying, _turned(th, e, quarter, over, least, _risen(k, t))) if u > 0.0 else lying
	if to.up:
		to.beside = _in(u, (row["beside"] as Dictionary).get(e.way, [0.0, 0.0]))


static func _in(u: float, between: Array) -> float:
	var a := float(between[0])
	return smoothstep(0.0, 1.0, clampf((u - a) / (float(between[1]) - a), 0.0, 1.0)) if u >= a else 0.0


## Thing [param k] at [param t] as event [param e] takes it from [param from] to [param to] ([method CarryWays.keyed]): by its
## hollow's ways where it is kept in one, out from under what lies on it (`clear`) and over the rim (`over`) where its way goes
## there.
func _gone(k: int, e: Event, t: float, from: Transform3D, to: Transform3D) -> Transform3D:
	if t >= e.ends():
		return to
	var taking := e.takes()
	var w: CarryWays.Way = _ways[e.way]
	var lifts := Callable()
	if taking and e.way != "flown" and things[k].kept:
		w = _ways["pulled"]
		if absf(to.basis.y.normalized().y) > 0.9:
			lifts = out.cleared
	elif e.way == "laid":
		lifts = out.arced
		if things[k].back:
			w = _ways["let_in"]
	elif e.way == "swept":
		lifts = _on_edge
	var places := func(on: String) -> Transform3D:
		match on:
			"to":
				return to
			"over":
				return out.over(from if taking else to)
			"clear":
				return _slid_out(k, from, e.t0)
		return from
	return CarryWays.keyed(w, (t - e.t0) / e.dur * w.secs, places, lifts)


## Turning over, its lower edge keeps to the line it travels: at its middle's height, the tilted thing would cut into what it left
## and what it comes to lie on.
func _on_edge(_from: Transform3D, _to: Transform3D, _f: float, xf: Transform3D) -> float:
	return (size.x * absf(xf.basis.x.y) + size.y * absf(xf.basis.z.y)) * 0.5


## Out of the pile on its own, [param u] seconds in: riding there, springing off it, flying to land face up, lying there a moment,
## then picked up and [param to].
func _flown(k: int, u: float, t: float, e: Event, to: Transform3D) -> Transform3D:
	if u < _fly.x:
		return _riding(k, u)
	if u < _fly.y:
		return flying(k, (u - _fly.x) / (_fly.y - _fly.x))
	var lying := landed(things[k].upside() if k < things.size() else false)
	var slips: Array = row["flown"]["slips"]
	lying.origin += Vector3(float(slips[0]), 0.0, float(slips[1])) \
		* clampf((u - _fly.y) / float(row["flown"]["slipping"]), 0.0, 1.0)
	return _gone(k, e, t, lying, to)


## How it lies where it lands, before it slips.
func landed(upside: bool) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, float(row["flown"]["lies"]) + (PI if upside else 0.0)) * FACE_UP, lands
		+ Vector3(0.0, thick * 0.5, 0.0))


## Thing [param k] in the air, [param f] of its way from where it springs off to where it lands.
func flying(k: int, f: float) -> Transform3D:
	var flown: Dictionary = row["flown"]
	var from := _riding(k, _fly.x)
	var upside := k < things.size() and things[k].upside()
	var down := landed(upside)
	var round := float(flown["lies"]) + float(flown["round"]) * PI
	var over := float(flown["tumbles"]) * PI
	# coming down as it lies: the tumble alone ends off the way it lands, and what is left over is taken up along the flight
	var end := Basis(Vector3.UP, round) * from.basis.orthonormalized() * Basis(Vector3.BACK, over)
	var left := Quaternion(down.basis * end.orthonormalized().inverse())
	return Transform3D(Basis(Quaternion.IDENTITY.slerp(left, f))
		* (Basis(Vector3.UP, round * f) * from.basis * Basis(Vector3.BACK, over * f)),
		from.origin.lerp(down.origin, f) + Vector3(0.0, sin(PI * f) * float(flown["high"]), 0.0))


## Where thing [param k] rides before it springs ([member rides]), from the top of the pile as it begins to.
func _riding(k: int, v: float) -> Transform3D:
	if not rides.is_valid():
		return on_pile(k)
	var at: Transform3D = rides.call(v)
	at.origin += at.basis.y.normalized() * pile.thick
	at.basis = at.basis * Basis(Vector3.UP, PI if k < things.size() and things[k].upside() else 0.0)
	var eased := float(row["flown"]["eased"])
	return on_pile(k).interpolate_with(at, smoothstep(0.0, 1.0, v / eased)) if v < eased else at


## How thing [param th], lying [param quarter] quarter turns round and turned [param over], lies once [param e] has turned it.
func _turned(th: Thing, e: Event, quarter: int, over: bool, least: int, risen: float) -> Transform3D:
	var round := 1 if e.way == "sideways" else (-1 if e.way == "upright" and quarter > least else 0)
	var to := th.lies(thick, quarter + round, not over if e.way == "over" else over)
	to.origin.y += risen
	return to


# --- held up ---------------------------------------------------------------------------------------

## Thing [param k] held to the eye at [param t]: turned over now and then between [param up], when it is fully up, and [param
## down], when it goes down; upside down when it is read reversed, or until the hand rights it ([method righting]).
func held(k: int, t: float, up := INF, down := INF) -> Transform3D:
	var spun := PI if k < things.size() and things[k].reversed else 0.0
	var right := righting(k)
	if right != null and spun == 0.0:
		spun = right.spin(t)
	var turned := 0.0 if up == INF or t < up else HeldUp.turned(looks(k, up, down), t)
	return hold.held(eye, seed, k, t, alone, turned, spun)


## When thing [param k] is turned the right way up in the hand ([method HeldUp.righted]), or null: one that came out upside down
## and is held up as it is taken (one put straight down is turned on its way). One with words on its back is turned as it comes
## up: its hold is for reading those.
func righting(k: int) -> HeldUp.Righting:
	if k >= things.size() or not things[k].righted or things[k].events.is_empty():
		return null
	var e := things[k].events[0]
	if not e.way in ["drawn", "flown"] or e.begun == INF:
		return null
	return hold.righted(seed, k, e.t0, up_at(e), until(k, 0), reads)


## Every look at thing [param k]'s back while it is held, up at [param up] and going down at [param down] ([method HeldUp.looks]):
## one righted in the hand is turned over only once it is the right way up.
func looks(k: int, up: float, down: float) -> Array[HeldUp.Look]:
	var right := righting(k)
	if right != null:
		up = maxf(up, right.done())
	return hold.looks(seed, k, up, down, reads, k == twirled())


## The one twirled on purpose ([member twirls]), or -1: one of those held long enough, drawn - the longest held where none is.
func twirled() -> int:
	if not twirls:
		return -1
	if _twirled != -2:
		return _twirled
	_twirled = -1
	var order := range(things.size())
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, "spin"])
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap: int = order[i]
		order[i] = order[j]
		order[j] = swap
	var longest := 0.0
	for k: int in order:
		var span := held_span(k)
		var room := span.y - span.x
		if room >= float(row["twirl_room"]):
			_twirled = k
			return _twirled
		if room > longest and room > hold.twirl_room() + 2.5:
			longest = room
			_twirled = k
	return _twirled


# --- what the air asks ------------------------------------------------------------------------------

## How high over the pile's place one can be and still lie on the top, to the air, and how much wider than it lies a pile being
## mixed is (meters).
const LIES_UNDER := 0.05
const LOOSE := 0.1
## How often a burst's emitter is sampled along its thing's path (seconds): one twirled turns well under half a turn between two.
const AIR_STEP := 1.0 / 30.0


## How high what lies at [param p] (xz, [param r] round it) is at show time [param t] - the pile's top, or one lying there - or
## -INF: one held up, or still on the pile, covers nothing; a pile being mixed is wider than it lies.
func covered(p: Vector2, t: float, r: float) -> float:
	var was := pile.base
	pile.base = stands_at(t)
	var top := -INF
	if piled:
		var loose := LOOSE if t >= mixes_at and t < first_at() + finds() else 0.0
		if _under(pile.rest(pile.count - 1), p, r + loose):
			top = pile.base.y + float(pile.slot_after(taken_by(t)) + 1) * pile.thick
	var at := Posed.new()
	for k in things.size():
		pose(at, k, t)
		if at.visible and not at.up and at.xf.origin.y < pile.base.y + LIES_UNDER and _under(at.xf, p, r):
			top = maxf(top, at.xf.origin.y + thick)
	pile.base = was
	return top


func _under(xf: Transform3D, p: Vector2, r: float) -> bool:
	var l := xf.affine_inverse() * Vector3(p.x, xf.origin.y, p.y)
	return absf(l.x) <= _foot.x * 0.5 + r and absf(l.z) <= _foot.y * 0.5 + r


## The moments the air can mark, by the names its row gives them: `{name: [{t, dur, path, from, card}]}` ([method
## Effects.Air.plan]) - when each begins, how long it lasts, the thing it is on (-1 for none), and where that is through it. One
## is timed by when the thing really gets there, over the whole of the time a burst's particles are born in; one the voice has not
## reached is not here. What a spread mix shoves goes as `sweep` ([method GroupLaws.Chain.laid_out]).
func moments() -> Dictionary:
	var found := {}
	var names: Dictionary = row["moments"]
	for of: String in names:
		found[names[of]["named"]] = []
	if mixes_at < INF and names.has("mixed"):
		(found[names["mixed"]["named"]] as Array).append({"t": mixes_at, "dur": float(names["mixed"]["secs"]), "from": "point",
			"card": -1,
			"path": [[mixes_at, Transform3D(Basis.IDENTITY, pile.middle + Vector3(0.0, pile.thick * pile.count, 0.0))]]})
	# the end waits for the last one down: one still held up is laid, and a turn under way finishes
	var down := ends
	for k in things.size():
		var ev := things[k].events
		for i in ev.size():
			var e := ev[i]
			if e.begun == INF:
				continue
			if e.way == "flown":
				_moment(found, "flown", k, e.at(_fly.x), e.at(_fly.y) - e.at(_fly.x))
			var up := up_at(e)
			if up < INF:
				_moment(found, "up", k, up)
				for look in looks(k, up, until(k, i)):
					if look.twirl > 0.0:
						_moment(found, "twirled", k, look.at + look.turn + look.hold, look.twirl)
			var still := down_at(e)
			if still < INF:
				_moment(found, "down", k, still)
			elif e.turns():
				still = turned_at(e)
			if e.begun <= ends and still < INF:
				down = maxf(down, still)
	if ends < INF:
		for k in things.size():
			_moment(found, "ends", k, down)
	found["sweep"] = mixes.laid_out(mixed_from(), first_at(), stands_at, "%s|%s" % [first_at(), flown_pace()])
	return found


## What [param happens] to thing [param k] at [param t0], for [param secs] (its row's own where none is said).
func _moment(found: Dictionary, happens: String, k: int, t0: float, secs := -1.0) -> void:
	var of: Variant = (row["moments"] as Dictionary).get(happens)
	if of == null:
		return
	var dur := secs if secs >= 0.0 else float(of["secs"])
	(found[of["named"]] as Array).append({"t": t0, "dur": dur, "from": "card", "card": k, "path": _path(k, t0, dur)})


## Thing [param k] from [param t0] through [param dur] seconds, or through the time a moment's particles are born in where that is
## longer: `[[t, Transform3D], ...]`, every [constant AIR_STEP].
func _path(k: int, t0: float, dur: float) -> Array:
	var was := pile.base
	var span := maxf(dur, Effects.BIRTH)
	var n := maxi(ceili(span / AIR_STEP), 1)
	var at := Posed.new()
	var path: Array = []
	for j in n + 1:
		var t := t0 + span * float(j) / float(n)
		pile.base = stands_at(t)
		pose(at, k, t)
		path.append([t, at.xf])
	pile.base = was
	return path


## How those of row [param key] come and are shown, as [param raw] stages them, made safe (`data/forms/staging.json`): `source`,
## `text`, `box_style`, `contents`, `pace`, `keepsakes`, `reversals` (a name of [method turns]) and `jumpers`, where the source
## lets one fly. [param look]: what they are printed in, one written being read off its front.
static func staged(key: String, raw: Dictionary, look := {}) -> Dictionary:
	var moves := Moves.of(String(row_of(key)["moves"]))
	var rows := Data.read("forms", "staging")
	var out := Described.only(rows, Described.safe(rows, raw, {"sources": moves.sources(), "turns": turns(key)},
		{"written": PrintedCard.writes(look)}))
	out["jumpers"] = bool(out["jumpers"]) and moves.source_of(String(out["source"])).jumpers
	return out


## ...as [param plan], what a show's producer wrote, stages them (its `staging`, printed in its `look`).
static func staged_in(key: String, plan: Dictionary) -> Dictionary:
	return staged(key, plan.get("staging", {}) if plan.get("staging") is Dictionary else {},
		plan.get("look", {}) if plan.get("look") is Dictionary else {})


## Which way up those of row [param key] may come, by name.
static func turns(key: String) -> Dictionary:
	return (row_of(key)["draw"] as Dictionary)["turns"]


## [param look] as those of [param staging]'s source are: a pile that is mixed is of tall ones, a size read sideways made the
## plain one, as the mixing and the places they are laid in take them.
static func printed_for(key: String, look: Dictionary, staging: Dictionary) -> Dictionary:
	var size := PrintedCard.size_of(look)
	if size.x <= size.y or not Moves.of(String(row_of(key)["moves"])).source_of(String(staging.get("source", ""))).shuffles:
		return look
	var out := look.duplicate(true)
	out["card_size"] = String(PrintedCard.row_of(String(row_of(key)["prints"]))["cut"][0])
	return out


## How big the hollow thing those of row [param key] are kept in stands at most, printed as [param look] ([method kept_most]):
## across, up and deep, whole centimeters.
static func kept_most_of(key: String, look: Dictionary, lidded: bool) -> Array:
	var of := Dealt.of(key)
	of.lidded = lidded
	of.size = PrintedCard.size_of(look, String(of.row["prints"]))
	var most := of.kept_most() * 100.0
	return [roundi(most.x), roundi(most.y), roundi(most.z)]


## Where an open one stands for a pile kept at [param pile]: a little behind it and farther out, beside the places they are laid
## in.
static func kept_beside(key: String, pile: Vector3) -> Vector3:
	var by: Array = row_of(key)["kept_in"]["beside"]
	return Vector3(pile.x + signf(pile.x) * float(by[0]), 0.0, pile.z + float(by[1]))


## The rectangle none of row [param key] may be laid in: round the pile kept at [param pile], or round the hollow thing they are
## kept in, [param box] across and deep, at [param center] where it has a place of its own ([method kept_beside]).
static func clear_of(key: String, pile: Vector3, box := Vector2.ZERO, center := Vector3.ZERO) -> Rect2:
	var lays := LaidFlat.of(String(row_of(key)["lays"]))
	if box == Vector2.ZERO:
		return lays.kept(pile, lays.size)
	return lays.kept(center if center != Vector3.ZERO else kept_beside(key, pile), box)


static func _vec(v: Array) -> Vector3:
	return Vector3(float(v[0]), float(v[1]), float(v[2]))


# --- those a plan takes ---------------------------------------------------------------------------------------


## [param list] in the order number [param seed] puts those of row [param key] in, each the way up it came out, where it [param
## may] be either ([method Listed.shuffled]).
static func mixed_up(key: String, list: Array, seed: int, may: bool) -> Array:
	return listed(key).shuffled(list, seed, may)
