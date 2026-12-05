extends RefCounted
class_name CardActions

## CardActions - the verbs a card show performs at the table, as one registry (next/notes.md step 9, "Actions are a
## registry"). Each verb declares what it takes (which card), whether a reading's marks write it or it is performed
## between them, the rest the voice takes for it, whether it brings a card up to be shown or puts the shown one down
## first, and the moments it makes (what the air can burst on, [constant CardsLook.MOMENTS]) - declared, not branched
## on. CardReading's marks and rests and the table's schedule read it; a new verb is an entry here and its pose where
## the table draws it.
##
## The durations are the table's, in seconds: the phase constants inside each are [CardsPart]'s own and these are
## their sums. The voice rests exactly as long, from the same numbers. The shuffle is the exception: readers talk
## while they shuffle, so its rest is only the moment it takes to begin.
##
## The opening verb says where the cards come from ([constant SOURCES]): `shuffle` (a deck shuffled in the middle and
## pushed aside before the first card), `open` (a box the cards are kept in, pulled from one at a time) or `begin` (a
## show that draws no cards: no deck, no box, each beat opened by `work`). A verb that takes a card from the source
## waits for the push (`first`) only when the source pushes.
##
## The verbs are draw, jumper and spread; `deal` (a card straight to its place), `fan` (several swept out at once,
## overlapping), `show` (a card lying on the table picked up and held up), and the turns of a card where it lies -
## `tap` and `untap` (a quarter turn, sideways and back) and `flip` (over).

## The shuffle starts a beat before the first word, so the hands are busy when the voice comes in.
const SHUFFLE_LEAD := 1.2
## The card on display goes down into the spread: the booklet closes and the card travels to its place.
const LAY := 1.7
## A card is drawn: the deck squares, the top card slides off, turns over and comes up to be shown, and its booklet
## entry opens beside it.
const DRAW := 3.4
## Before the first card: the deck is squared and pushed to the side it is drawn from, clearing the middle.
const PUSH := 1.3
## A jumper: one more riffle, the card flies out and lands, is looked at a moment, then picked up and shown.
const JUMP := 5.0
## The spread, once the last card is down: a moment to take it in before the close.
const SETTLE := 1.8
## The box opens: only the moment it takes to begin, as the shuffle's.
const OPEN_LEAD := 0.8
## A card dealt: off the deck (or up out of the box), turned over, and straight down into its place.
const DEAL := 2.0
## A waterfall: the cards leave the deck a beat apart and slide out into an overlapping line - its first card's travel,
## and the beat each further card adds.
const FAN := 1.6
const FAN_EACH := 0.32
## A card lying on the table picked up and held up to be shown.
const SHOW := 1.6
## A few quick looks at the box's own cards, each returned before the chosen card is drawn: three drawn part of the way
## up out of a file, or two turned over off a pile (CardsPart.SEARCH_LOOKS), each front held to the eye about a second
## (CardPose.searched_xf).
const RUMMAGE := 5.4
## A revealed card stays in the hand through an unspoken beat before it is returned or laid down.
const LINGER := 2.0
## A card turned where it lies: a quarter turn (tap, untap), or over (flip).
const TURN := 0.9
const FLIP := 1.2
## Work begins ([CardsWork], next/table_work.md): the card on display goes down and its beat's work starts as the voice
## goes on, so its rest is only the moment it takes to begin.
const WORK_LEAD := 0.4
## A show with no cards begins: only the moment it takes, as the shuffle's.
const BEGIN_LEAD := 0.4
## A game's table ([WorkGame], next/tabletop.md): dice thrown, a figure moved, set down, knocked or taken off, a map laid, a
## picture held up.
const ROLL := 2.2
const MOVE := 0.25
const NEW_MAP := 1.5
const REVEAL := 1.1

## The verbs. `written`: a reading's mark names it (`<!-- table: draw 3 -->`); `args`: what the mark takes after the
## verb; `rest`: the seconds the voice holds for it; `first`: added when it brings up the reading's first card (the
## deck's push comes before it); `shows`: it brings a card up to be shown; `lays`: a card still shown is laid down
## first (+ the lay's duration); `ends`: nothing is shown after it; `moments`: what it makes for the air.
## `source`: an opening verb's, where the cards come from; `takes`: it takes cards from the source (waiting for the
## push when it is the first); `range`: its mark names a run of cards (`fan 3-5`); `turns`: it turns a card where it
## lies; `chapter`: a video chapter starts there; `beat`: its mark's number is a beat of the reading, never a card.
const REGISTRY := {
	"shuffle": {"written": true, "args": [], "rest": SHUFFLE_LEAD, "shows": false, "lays": false,
		"ends": false, "moments": ["shuffle"], "source": "deck",
		"about": "the deck shuffles under the words that follow"},
	"open": {"written": true, "args": [], "rest": OPEN_LEAD, "shows": false, "lays": false,
		"ends": false, "moments": [], "source": "box",
		"about": "the box the cards are kept in stands open; the cards are pulled from it one at a time"},
	"begin": {"written": true, "args": [], "rest": BEGIN_LEAD, "shows": false, "lays": false,
		"ends": false, "moments": [], "source": "none",
		"about": "a show that draws no cards begins: the table is set, and the words that follow open it"},
	"draw": {"written": true, "args": ["card"], "rest": DRAW, "first": PUSH, "shows": true, "lays": true,
		"ends": false, "moments": ["reveal", "pirouette"], "takes": true, "chapter": true,
		"about": "the card on the table goes down into the spread (if one is up), then the named card is drawn, turned and held up beside its booklet entry"},
	"jumper": {"written": true, "args": ["card"], "rest": JUMP, "shows": true, "lays": true,
		"ends": false, "moments": ["jumper", "reveal", "pirouette"], "takes": true, "chapter": true,
		"about": "the named card is not drawn: it flies out of the shuffle on its own, lands, and is picked up and held up as a drawn card is"},
	"spread": {"written": true, "args": [], "rest": SETTLE, "shows": false, "lays": true,
		"ends": true, "moments": ["close"], "chapter": true,
		"about": "the last card goes down; the whole spread lies on the table"},
	"deal": {"written": true, "args": ["card"], "rest": DEAL, "first": PUSH, "shows": false, "lays": true,
		"ends": false, "moments": ["lay"], "takes": true, "chapter": true,
		"about": "the card on display goes down (if one is up), then the named card is taken and put straight down in its place, face up, never held up"},
	"fan": {"written": true, "args": ["card"], "rest": FAN, "first": PUSH, "shows": false, "lays": true,
		"ends": false, "moments": ["lay"], "takes": true, "range": true,
		"about": "the card on display goes down (if one is up), then the named run of cards (`fan 3-5`) is swept out at once, overlapping in a line or an arc, face up"},
	"show": {"written": true, "args": ["card"], "rest": SHOW, "shows": true, "lays": true,
		"ends": false, "moments": ["reveal", "pirouette"], "chapter": true,
		"about": "the card on display goes down (if one is up), then the named card, lying on the table, is picked up and held up as a drawn card is"},
	"rummage": {"written": true, "args": [], "rest": RUMMAGE, "shows": false, "lays": true,
		"ends": false, "moments": [],
		"about": "a few of the box's cards are quickly lifted, their fronts glanced at, and returned while the host searches; the next draw reveals another card"},
	"linger": {"written": true, "args": [], "rest": LINGER, "shows": false, "lays": false,
		"ends": false, "moments": [],
		"about": "the revealed card remains held in view for a long, unspoken beat before the next action moves it"},
	"tap": {"written": true, "args": ["card"], "rest": TURN, "shows": false, "lays": true, "turns": true,
		"ends": false, "moments": [],
		"about": "the card on display goes down (if one is up), then the named card, lying on the table, is turned a quarter turn, sideways"},
	"untap": {"written": true, "args": ["card"], "rest": TURN, "shows": false, "lays": true, "turns": true,
		"ends": false, "moments": [],
		"about": "the named card, lying sideways, is turned back upright"},
	"flip": {"written": true, "args": ["card"], "rest": FLIP, "shows": false, "lays": true, "turns": true,
		"ends": false, "moments": [],
		"about": "the named card is turned over where it lies"},
	"work": {"written": true, "args": ["card"], "rest": WORK_LEAD, "shows": false, "lays": true,
		"ends": false, "moments": ["lay"], "beat": true,
		"about": "the card on display goes down (if one is up), then the work of the named beat begins at the table, under the words that follow - in a show with no cards, every beat opens with it"},
	# A game's table: each mark's number names something that happened in the session ([GameLedger]), never a card
	"roll": {"written": true, "args": ["card"], "rest": ROLL, "shows": false, "lays": false, "ends": false, "moments": [],
		"event": true,
		"about": "the dice of the named event are shaken and thrown from where their person sits"},
	"move": {"written": true, "args": ["card"], "rest": MOVE, "shows": false, "lays": false, "ends": false, "moments": [],
		"event": true,
		"about": "a figure hops to another place on the map"},
	"place": {"written": true, "args": ["card"], "rest": MOVE, "shows": false, "lays": false, "ends": false, "moments": [],
		"event": true,
		"about": "a new figure is set down on the map"},
	"fall": {"written": true, "args": ["card"], "rest": MOVE, "shows": false, "lays": false, "ends": false, "moments": [],
		"event": true,
		"about": "a figure falls flat where it stands"},
	"rise": {"written": true, "args": ["card"], "rest": MOVE, "shows": false, "lays": false, "ends": false, "moments": [],
		"event": true,
		"about": "a fallen figure is stood up again"},
	"remove": {"written": true, "args": ["card"], "rest": MOVE, "shows": false, "lays": false, "ends": false, "moments": [],
		"event": true,
		"about": "a figure is taken off the map"},
	"map": {"written": true, "args": ["card"], "rest": NEW_MAP, "shows": false, "lays": false, "ends": false, "moments": [],
		"event": true,
		"about": "another map goes down, and what stood on the last comes off"},
	"reveal": {"written": true, "args": ["card"], "rest": REVEAL, "shows": false, "lays": false, "ends": false, "moments": [],
		"event": true,
		"about": "a painted picture is held up for the table to see"},
	"picture": {"written": true, "args": ["card"], "rest": 0.0, "shows": false, "lays": false, "ends": false, "moments": [],
		"event": true,
		"about": "a page of the night's book covers the frame while the words go on"},
	"board": {"written": true, "args": ["card"], "rest": 0.0, "shows": false, "lays": false, "ends": false, "moments": [],
		"event": true,
		"about": "the view comes back from the pictures to the table"},
	"turn": {"written": true, "args": ["card"], "rest": 0.0, "shows": false, "lays": false, "ends": false, "moments": [],
		"event": true,
		"about": "the turn passes to someone at the table, and the view goes round to where they sit"},
	# performed between the written ones, never written
	"push": {"written": false, "args": [], "rest": PUSH, "shows": false, "lays": false, "ends": false,
		"moments": [], "about": "the shuffled deck is squared and pushed to its side before the first card"},
	"square": {"written": false, "args": [], "rest": 0.0, "shows": false, "lays": false, "ends": false,
		"moments": [], "about": "the deck squares after the shuffle"},
	"lay": {"written": false, "args": [], "rest": LAY, "shows": false, "lays": false, "ends": false,
		"moments": ["lay"], "about": "the card on display goes down into its place in the spread"},
}


## The verbs a reading's marks may name, in registry order.
static func written() -> Array:
	return REGISTRY.keys().filter(func(k: String) -> bool: return bool(REGISTRY[k]["written"]))


## Does [param kind] bring a card up to be shown?
static func shows(kind: String) -> bool:
	return bool((REGISTRY.get(kind, {}) as Dictionary).get("shows", false))


## Is nothing shown after [param kind]?
static func ends(kind: String) -> bool:
	return bool((REGISTRY.get(kind, {}) as Dictionary).get("ends", false))


## Does [param kind] take a card?
static func takes_card(kind: String) -> bool:
	return ((REGISTRY.get(kind, {}) as Dictionary).get("args", []) as Array).has("card")


## Does [param kind]'s mark name a run of cards (`fan 3-5`)?
static func takes_range(kind: String) -> bool:
	return bool((REGISTRY.get(kind, {}) as Dictionary).get("range", false))


## Does [param kind]'s number name a beat of the reading rather than a card ([constant REGISTRY] `beat`)?
static func names_beat(kind: String) -> bool:
	return bool((REGISTRY.get(kind, {}) as Dictionary).get("beat", false))


## Does [param kind]'s number name something that happened in a game's session ([constant REGISTRY] `event`), neither a card nor a
## beat?
static func names_event(kind: String) -> bool:
	return bool((REGISTRY.get(kind, {}) as Dictionary).get("event", false))


## Does [param kind] take cards from the source (the deck, the box)?
static func takes_from_source(kind: String) -> bool:
	return bool((REGISTRY.get(kind, {}) as Dictionary).get("takes", false))


## Does [param kind] turn a card where it lies?
static func turns(kind: String) -> bool:
	return bool((REGISTRY.get(kind, {}) as Dictionary).get("turns", false))


## Where the cards come from after the opening verb [param kind]: `deck`, `box`, or "" (not an opening).
static func source_of(kind: String) -> String:
	return String((REGISTRY.get(kind, {}) as Dictionary).get("source", ""))


## The sources: what each opening means for the table. `pushes`: the deck is shuffled in the middle and pushed to its
## side before the first card; `shuffles`: it is shuffled at all; `jumpers`: a card can fly out of it. `none` is a show
## that draws no cards ([method TableProducer._land_plan] sets it where the episode draws none, and takes it from any
## other).
const SOURCES := {
	"deck": {"opens": "shuffle", "pushes": true, "shuffles": true, "jumpers": true,
		"about": "a deck, shuffled in the middle of the table while the host talks and pushed to one side before the first card"},
	"box": {"opens": "open", "pushes": false, "shuffles": false, "jumpers": false,
		"about": "a box the cards are kept in (a shoebox, a tin, a cigar box), standing open to one side; each card is pulled out of it"},
	"none": {"opens": "begin", "pushes": false, "shuffles": false, "jumpers": false,
		"about": "no cards at all: nothing is drawn, and the episode is the words and the work at the table"},
}


## Does a video chapter start at [param kind]?
static func chapter(kind: String) -> bool:
	return bool((REGISTRY.get(kind, {}) as Dictionary).get("chapter", false))


## The rest the voice takes for [param kind]. [param showing]: a card is up on display when it begins (a verb that
## `lays` puts it down first); [param first]: no card has left the source yet (a verb that takes one waits for the push,
## if the source [param pushes]); [param n]: how many cards it moves (a waterfall's run). Left at their defaults,
## nothing up means the reading's first card.
static func rest_of(kind: String, showing: bool, first: Variant = null, pushes := true, n := 1) -> float:
	var a: Dictionary = REGISTRY.get(kind, {})
	if a.is_empty():
		return 0.0
	var is_first: bool = (not showing and bool(a["shows"])) if first == null else bool(first)
	var rest := float(a["rest"]) + (FAN_EACH * float(maxi(n - 1, 0)) if takes_range(kind) else 0.0)
	if is_first and pushes:
		rest += float(a.get("first", 0.0))
	return (LAY if showing and bool(a["lays"]) else 0.0) + rest


## How long the table waits after a card's action begins before that card's own phases start: the lay of the card
## before it, or - for the reading's first card - the push. [param showing] and [param pushes] default to a card up to
## be laid and a source that pushes.
static func lead_of(kind: String, first: bool, showing: Variant = null, pushes := true) -> float:
	var up: bool = (not first) if showing == null else bool(showing)
	var out := LAY if up and bool((REGISTRY.get(kind, {}) as Dictionary).get("lays", false)) else 0.0
	if first and pushes:
		out += float((REGISTRY.get(kind, {}) as Dictionary).get("first", 0.0))
	return out


## Every moment the verbs make, once each.
static func moments() -> Array:
	var out: Array = []
	for k: Variant in REGISTRY:
		for m: Variant in REGISTRY[k]["moments"]:
			if not out.has(m):
				out.append(m)
	return out
