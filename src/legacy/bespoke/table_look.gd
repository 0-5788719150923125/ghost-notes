extends RefCounted
class_name TableLook

## TableLook - what an episode's look may name, and how a look is made safe to draw.
##
## The producer invents a whole deck for every episode (see [TablePrompts.producer]), but some of a look is drawn by ghost rather
## than painted: the card's frame and lettering, the booklet's type, the things standing on the table. Those are registries - the
## producer picks keys from them, the table draws them - so a look can be anything an agent imagines and still be something the
## table knows how to draw. A frame and an ornament are data ([Trim], data/trims/), a booklet's page too ([TypeColumn],
## data/columns/); another's is an entry here and a branch where it is drawn ([PrintedCard] for faces, [TablePart] for props).

## The frame around a card's picture - the border the deck prints on every face and back, its numeral above the picture and its
## name below. Or none: a borderless card is its painting to the edge, cut to the card's corners, with no window and no ornament,
## and its type set on the painting over a veil of the stock ([method Legible.veil_under], [method PrintedCard.type_boxes]).
static func frames() -> Dictionary:
	var out := Trim.offered("window")
	out["borderless"] = "no border at all: the painting fills the whole card to its edge (no window, no ornament), the name printed over its foot on a soft veil of the card stock - the further the ink stands from the stock, the lighter that veil can be"
	out["written"] = "a WRITTEN CARD - a recipe card, a note, a list, a letter: its writing is its face, the card's title and its lines written across it in a hand (`hand`) on its stock (`ruling`), and nothing else - no picture, no border round it and no ornament"
	return out


## A written card ([method frames] `written`): the hand its writing is in ([constant SheetWriting.HANDS]) and its stock's
## ruling, each the producer's. No picture on it: nothing is painted for one.
const RULINGS := {
	"ruled": "an index card's ruling: a red line under the title, faint blue lines under the writing",
	"plain": "plain stock, the writing kept level by eye",
	"grid": "faint squares of graph paper, a darker line under the title",
}

## The card's corners, each its radius (meters - a card is 70 mm wide).
const CORNERS := {
	"square": {"r": 0.0012, "about": "all but square, as an old playing card or a trade card"},
	"rounded": {"r": 0.0045, "about": "rounded, as most decks are"},
	"round": {"r": 0.009, "about": "well rounded, as a modern oracle deck or a game card"},
}
## The ornaments printed round a card's edge ([Trim]), each with its words, and none.
static func ornaments() -> Dictionary:
	var out := {"none": "nothing round the edge"}
	out.merge(Trim.offered("edge"))
	return out


## The candles: the most lit things on a table - a candle in its stick, a candelabra, a dish of tea lights - each burning as one
## light however many flames it has (a light each is a shadow each, six passes a frame), the brightest the key (see [method
## SetLight.light_set]); and the most flames any one of them has.
const MAX_CANDLES := 4

## The things on the table are modeled, not painted (see [Props]): the set dresser describes each in parts and materials and names
## where it stands; the table builds and places it. A painted cut-out could neither take the candlelight nor cast a shadow. At
## most this many.
const MAX_THINGS := 60
## A thing may rest on or in another (its `on`, [method rests]): a stone on a book, books on books, a ring in a dish - at most
## this many things high.
const STACK_MOST := 6
## A thing written where it stands ([method LayoutPlacer.stand_at]): its `at`, [x, z] centimeters from the middle of the reading
## ([constant Tables.ORIGIN], as a layer's `at`), kept within AT_MOST; and its `scale`, how much larger or smaller than built it
## stands.
const AT_MOST := 200.0
const SCALE_RANGE := Vector2(0.25, 2.0)
## ...and how far from where it was written the table may move it, meters, when it may not stand there.
const NUDGE_MOST := 0.15

## The staging: how an episode's cards come and are shown, the producer's choice ([method staging_of]).
## `source` - where they come from ([Moves] sources); `text` - where a card's text is
## printed ([constant TEXTS]); `reversals` - whether a card comes up upside down, and what then
## ([constant REVERSALS]); `jumpers` - whether the first card may fly out of the shuffle on its own.
const STAGING := {"source": "deck", "text": "booklet", "reversals": "none", "jumpers": false}
## Which way up a card comes. `comes`: the seed turns some cards upside down ([method CardDeck.shuffled]); `read`: such a card
## lies and is read upside down - otherwise the hand rights it ([method Dealt.righting]) and it is read the right way up.
const REVERSALS := {
	"none": {"comes": false, "read": false,
		"about": "every card comes up the right way up - a deck or collection kept squared and sorted, as most are"},
	"read": {"comes": true, "read": true,
		"about": "a card may come up upside down and is read that way, by its reversed meaning - only a reading deck whose tradition reads reversed cards"},
	"righted": {"comes": true, "read": false,
		"about": "a card may come out upside down, as cards do in a messy box or a loose pile, and is turned the right way up in the hand once it is pulled, then read and laid the right way up"},
}
const BOX_STYLES := ["open", "shoebox"]
const BOX_CONTENTS := ["file", "piles", "loose"]
const BOX_OBJECTS := ["coin", "button", "marble", "ticket"]
const PACES := ["reflective", "mixed", "quick"]
## The card's size and which way it is held, across by tall as it is read (meters). A card wider than it is tall is printed and
## held sideways.
const CARD_SIZES := {
	"large": {"size": Vector2(0.07, 0.12), "about": "70 x 120 mm, tall: a large reading deck's card"},
	"trading": {"size": Vector2(0.0635, 0.0889), "about": "63.5 x 88.9 mm, tall: a trading or game card"},
	"baseball": {"size": Vector2(0.0635, 0.0889), "about": "63.5 x 88.9 mm, tall: a baseball or sports card"},
	"index": {"size": Vector2(0.127, 0.0762),
		"about": "a 3 x 5 inch index card, read sideways: a recipe card, a note card, a library or flash card"},
	"recipe": {"size": Vector2(0.1524, 0.1016),
		"about": "a 4 x 6 inch recipe card, read sideways: a recipe box's larger card, a postcard"},
}
## Where a card's text is, and so how a drawn card is shown: in a booklet beside it,
## on its own back, or with its illustration on the front.
const TEXTS := {
	"booklet": "a page of the deck's little booklet, shown beside the card while it is held up (a reading deck's, an oracle's)",
	"back": "printed on the card's own back - stats, a bio, rules or an answer - and the card is held up alone in the middle and turned over to show it",
	"front": "printed with the picture on the card's front - stats, attacks, rules or flavor text below the art; the card is held up alone, with its printing's shared design on the back",
}
## The box the cards are kept in, at its largest (x across, z front to back, meters) and tallest: a box
## the set dresser made bigger is stood smaller, so the spread is laid clear of where it can stand.
const BOX_MAX := Vector3(0.15, 0.12, 0.22)
const SHOEBOX_MAX := Vector3(0.34, 0.14, 0.23)
## How much wider than its cards an open box's room is at least: a wall each side and a finger's room
## ([method box_most]).
const BOX_ROOM := 0.035
## A full shoebox can show many physical copies of the collection's named cards.
const SHOEBOX_FILL := 1000
## How many printings a deck may mix ([method look_of]).
const MAX_SERIES := 6

## A look's colors when the producer's are missing or not colors at all.
const FALLBACK_PALETTE := ["#1d1a2b", "#c9a227", "#e8dcc0", "#7a2e3a", "#2f5d62"]

## Where things stand at the table, its air and its moments, by name ([NamedPlaces]).
static func places() -> NamedPlaces:
	return NamedPlaces.of("table")


## The view the room's picture is asked for: from the reader's eye as episode [param seed]'s camera stands ([method layout_of]),
## over the band it sees past the default table's far edge ([method TopView.past]).
static func backdrop_view(seed: int) -> Dictionary:
	var lay := layout_of(seed)
	var far_z := Tables.ORIGIN.y + Tables.TOP_AT.y - float((Tables.DEFAULT_TOP["size"] as Array)[1]) * 0.005
	return TopView.past(lay["camera"], float(lay["fov"]), far_z, Tables.HIGH, RoomPart.LENS)


## The cloth's picture is asked for as this much of the surface, centimeters - as wide as the cloth and a little deeper, landscape
## as the painters make it - so its grain comes out at its true size ([method cloth_crop]).
const CLOTH_PICTURE := Vector2(120.0, 80.0)


## The plan is of a game played at the table (next/tabletop.md): its session is played live, its table is seen from higher up, and
## it has a board, figures and dice.
static func game_of(plan: Dictionary) -> bool:
	return plan.get("game") == true


## Whether [param plan]'s game draws its pictures in pure black and white ink with a few flat colors (its look's `ink`): each
## picture held to them as it is shown ([CutoutBook]).
static func ink_of(plan: Dictionary) -> bool:
	var look: Dictionary = plan.get("look", {}) if plan.get("look") is Dictionary else {}
	return game_of(plan) and look.get("ink") == true


## The camera over a game: high over the near edge, looking well down, so that the whole board ([member SatRound.board]) and
## what is round it are in the picture, a little different every episode (`data/draws/table_seat.json`, `over`).
static func game_camera(seed: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, "game-camera"])
	return _seat("over", rng, {"middle": PlayedKind.of("board").sat.middle.y})


## The episode's layout, drawn from [param rng] (`data/draws/table_seat.json`, `seat`): the camera (`camera`, `fov`, `pitch`), the
## lamp (`lamp`, `lamp_energy`), where the deck is kept (`deck`) and shuffled (`mid`). The table draws it as it is built; [method
## layout_of] lets a prompt know it first.
static func sample_layout(rng: RandomNumberGenerator) -> Dictionary:
	return _seat("seat", rng)


static func _seat(what: String, rng: RandomNumberGenerator, names := {}) -> Dictionary:
	return TopView.stood(Draws.drawn((Data.read("draws", "table_seat")["gives"] as Dictionary)[what], rng, names))


## Episode [param seed]'s layout (see [method sample_layout]), seen from over a game's table where [param game] says this one is.
static func layout_of(seed: int, game := false) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, "tarot-table"])
	var lay := sample_layout(rng)
	if game:
		lay.merge(game_camera(seed), true)
	return lay


## Table [param table]'s sound and lasting air as the Environment's elements ([method SetSurroundings.elements_of]), made safe in
## its places for the air and the moments a burst can mark ([method places]).
static func surroundings_of(table: Dictionary, seed: int, palette: Array) -> Array:
	return SetSurroundings.elements_of(table, seed, palette, places().air.keys(), places().moments.keys())


## Table [param table] with its sound, lasting air and what is set aside written from [param elements] ([method
## SetSurroundings.with_elements]), its effects made safe as [method surroundings_of] makes them.
static func with_surroundings(table: Dictionary, elements: Array, seed: int, palette: Array) -> Dictionary:
	return SetSurroundings.with_elements(table, elements, seed, palette, places().air.keys(), places().moments.keys())


## The frame the table is dressed for, width over height: what is set out, kept in the shot and pruned from it is judged in a
## 16:9 picture from the table's head, whatever frame it is shown in. A portrait frame sees the middle of that table, and more of
## it near and far ([method lens]).
const DRESSED := ShotReach.ASPECT


## How tall a thing can stand and be seen whole, centimeters, in each zone ([method places]) for episode [param seed] ([method
## TopView.headroom_cm]): the frame's top edge passes lower over the far cloth than the near, so the back holds only short things.
## For the set dresser's prompt.
static func headroom(seed: int) -> Dictionary:
	var lay := layout_of(seed)
	var out := {}
	for z: String in places().zones:
		out[z] = TopView.headroom_cm(lay["camera"], float(lay["fov"]), places().aim(z, lay["deck"]))
	return out


## The look made safe: every key the table reads present, every color a color, every registry
## key one the table knows. Whatever an agent wrote, the table can draw what this returns.
static func sanitize_look(look: Dictionary) -> Dictionary:
	var out := look.duplicate(true)
	var pal: Array = []
	for c: Variant in (look.get("palette", []) if look.get("palette") is Array else []):
		if Colors.is_color(String(c)):
			pal.append(String(c))
	if pal.size() < 3:
		pal = FALLBACK_PALETTE.duplicate()
	out["palette"] = pal
	var frame: Dictionary = look.get("frame", {}) if look.get("frame") is Dictionary else {}
	var f := {"style": String(frame.get("style", "")).strip_edges().to_lower()}
	if not frames().has(f["style"]):
		f["style"] = "line"
	f["stock"] = String(frame.get("stock", "")) if Colors.is_color(String(frame.get("stock", ""))) else "#efe6d2"
	f["ink"] = String(frame.get("ink", "")) if Colors.is_color(String(frame.get("ink", ""))) else String(pal[0])
	f["accent"] = String(frame.get("accent", "")) if Colors.is_color(String(frame.get("accent", ""))) else String(pal[1])
	for k: Variant in [["window", Outlines.SHAPES, "rect"], ["corners", CORNERS, "rounded"], ["ornament", ornaments(), "none"]]:
		var v := String(frame.get(k[0], "") if frame.get(k[0]) is String else "").strip_edges().to_lower()
		f[k[0]] = v if (k[1] as Dictionary).has(v) else String(k[2])
	# a borderless card has no window to shape and no border to run an ornament round: its corners stay
	if f["style"] == "borderless":
		f["window"] = "rect"
		f["ornament"] = "none"
	# ...nor a written one, whose writing is its face: its hand and its ruling
	if f["style"] == "written":
		f["ornament"] = "none"
		for k: Variant in [["hand", SheetWriting.HANDS, "neat"], ["ruling", RULINGS, "ruled"]]:
			var v := String(frame.get(k[0], "") if frame.get(k[0]) is String else "").strip_edges().to_lower()
			f[k[0]] = v if (k[1] as Dictionary).has(v) else String(k[2])
	# the producer may print on any stock, black to white: the name must read on it
	var ink := Colors.color(f["ink"])
	var readable := Legible.ink_on(ink, Colors.color(f["stock"]))
	if readable != ink:
		f["ink"] = "#" + readable.to_html(false)
	out["frame"] = f
	var size_name := String(look.get("card_size", "large")).strip_edges().to_lower()
	out["card_size"] = size_name if CARD_SIZES.has(size_name) else "large"
	var face := String(look.get("title_face", "")).strip_edges().to_lower()
	out["title_face"] = face if Fonts.FACES.has(face) else "roman"
	var page := String(look.get("page", "") if look.get("page") is String else "").strip_edges().to_lower()
	out["page"] = page if TypeColumn.offered("page").has(page) else "classic"
	# the candles: a count - an older look named props, and its candles carry over
	var candles := 1
	var nc: Variant = look.get("candles")
	if nc is int or nc is float:
		candles = clampi(int(nc), 0, MAX_CANDLES)
	elif look.get("props") is Array:
		var old: Array = look["props"]
		candles = 3 if old.has("candles") else (1 if old.has("candle") else 0)
	out["candles"] = candles
	out.erase("props")
	out.erase("objects")
	var light: Dictionary = look.get("light", {}) if look.get("light") is Dictionary else {}
	out["light"] = {"kind": String(light.get("kind", "candlelight")),
		"color": String(light.get("color", "")) if Colors.is_color(String(light.get("color", ""))) else "#ffb36b",
		"warmth": "cool" if String(light.get("warmth", "")).to_lower().begins_with("cool") else "warm"}
	for k: Variant in ["deck_name", "deck_style", "card_back", "surface", "setting"]:
		out[k] = String(look.get(k, ""))
	out["foil"] = clampf(float(look.get("foil", 0.6)) if (look.get("foil") is float or look.get("foil") is int) else 0.6, 0.0,
		1.0)
	# The printings a deck mixes, each a name and what it prints otherwise ([method look_of])
	var series: Array = []
	for sv: Variant in look.get("series", []) if look.get("series") is Array else []:
		if sv is Dictionary and not str((sv as Dictionary).get("name", "")).strip_edges().is_empty() and series.size() \
			< MAX_SERIES \
				and not series.any(func(o: Variant) -> bool: return str((o as Dictionary)["name"]).to_lower() == str((sv as Dictionary)["name"]).strip_edges().to_lower()):
			var e := {"name": str((sv as Dictionary)["name"]).strip_edges()}
			for k: Variant in ["deck_style", "card_back", "title_face"]:
				if (sv as Dictionary).get(k) is String:
					e[k] = String((sv as Dictionary)[k])
			if (sv as Dictionary).get("palette") is Array:
				e["palette"] = (sv as Dictionary)["palette"]
			if (sv as Dictionary).get("frame") is Dictionary:
				e["frame"] = (sv as Dictionary)["frame"]
			if (sv as Dictionary).get("foil") is float or (sv as Dictionary).get("foil") is int:
				e["foil"] = (sv as Dictionary)["foil"]
			series.append(e)
	if series.is_empty():
		out.erase("series")
	else:
		out["series"] = series
	return out


## How round [param look]'s cards are cut at the corners, meters ([constant CORNERS]).
static func corner_radius(look: Dictionary) -> float:
	var f: Dictionary = look.get("frame", {}) if look.get("frame") is Dictionary else {}
	return float((CORNERS.get(String(f.get("corners", "rounded")), CORNERS["rounded"]) as Dictionary)["r"])


## The staging of [param plan], made safe: [constant STAGING]'s keys, each one of its own registry's.
static func staging_of(plan: Dictionary) -> Dictionary:
	var st: Dictionary = plan.get("staging", {}) if plan.get("staging") is Dictionary else {}
	var source := str(st.get("source", "")).strip_edges().to_lower()
	var text := str(st.get("text", "")).strip_edges().to_lower()
	var box_style := str(st.get("box_style", "open")).strip_edges().to_lower()
	var contents := str(st.get("contents", "file")).strip_edges().to_lower()
	var pace := str(st.get("pace", "reflective")).strip_edges().to_lower()
	var objects: Array = []
	for item: Variant in st.get("keepsakes", []) if st.get("keepsakes") is Array else []:
		var name := str(item).strip_edges().to_lower()
		if name in BOX_OBJECTS and objects.size() < 3:
			objects.append(name)
	var safe_source := source if Moves.of("table").sources().has(source) else String(STAGING["source"])
	# A collection drawn from a box normally carries its own printing. A separate
	# booklet remains available when the plan explicitly chooses one.
	var default_text := "front" if safe_source == "box" else String(STAGING["text"])
	# A written card's writing is its front: it is held up alone and read, never a booklet's page beside it
	if written(plan.get("look", {}) if plan.get("look") is Dictionary else {}):
		text = "front"
	var reversals := str(st.get("reversals", "")).strip_edges().to_lower()
	# a jumper flies out of a shuffle: never out of a source that is not shuffled
	var jumpers: Variant = st.get("jumpers", STAGING["jumpers"])
	return {"source": safe_source,
		"text": text if TEXTS.has(text) else default_text,
		"box_style": box_style if box_style in BOX_STYLES else "open",
		"contents": contents if contents in BOX_CONTENTS else "file",
		"pace": pace if pace in PACES else "reflective", "keepsakes": objects,
		"reversals": reversals if REVERSALS.has(reversals) else String(STAGING["reversals"]),
		"jumpers": jumpers is bool and bool(jumpers) and Moves.of("table").source_of(safe_source).jumpers}


## Whether [param plan] draws no cards ([Moves] sources `none`): its episode is beats of words and
## work, with no deck, no box and no room kept for a spread.
static func cardless(plan: Dictionary) -> bool:
	return String(staging_of(plan)["source"]) == "none"


## The work [param plan] has planned at the table: beat ("intro", "close", or a beat's
## place) -> the work, in the producer's words - empty for a plan with none, as every plan before the work was.
static func work_of(plan: Dictionary) -> Dictionary:
	var out := {}
	for k: Variant in ["intro", "close"]:
		var w := String(plan.get("work_" + k, "")).strip_edges() if plan.get("work_" + k) is String else ""
		if not w.is_empty():
			out[k] = w
	var pos: Array = ((plan.get("spread", {}) as Dictionary).get("positions", [])) as Array if plan.get("spread") is Dictionary \
		else []
	for i in pos.size():
		var q: Variant = pos[i]
		var w := String((q as Dictionary).get("work", "")).strip_edges() if q is Dictionary \
			and (q as Dictionary).get("work") is String else ""
		if not w.is_empty():
			out[str(i + 1)] = w
	return out


## How many beats [param plan]'s reading has between its intro and its close: a card's each - or, in a show
## that draws none ([method cardless]), the beats the producer planned. Both are its spread's positions.
static func beats(plan: Dictionary) -> int:
	return ((plan.get("spread", {}) as Dictionary).get("positions", []) as Array).size() \
		if plan.get("spread") is Dictionary and (plan["spread"] as Dictionary).get("positions") is Array else 0


## Whether [param plan]'s cards may come up upside down at all ([constant REVERSALS] `comes`).
static func reverses(plan: Dictionary) -> bool:
	return bool((REVERSALS[String(staging_of(plan)["reversals"])] as Dictionary)["comes"])


## Whether a card upside down is read that way in [param plan] ([constant REVERSALS] `read`): the booklet
## gives its reversed meaning, the back reads the same either way up, and the card lies upside down.
static func reads_reversed(plan: Dictionary) -> bool:
	return bool((REVERSALS[String(staging_of(plan)["reversals"])] as Dictionary)["read"])


## The room a box of [param look]'s cards takes at most ([constant BOX_MAX], or [constant SHOEBOX_MAX] for a [param shoebox]): an
## open box files its cards on edge, face to the reader, so it is at least as wide as they are and [constant BOX_ROOM] more.
static func box_most(look: Dictionary, shoebox: bool) -> Vector3:
	if shoebox:
		return SHOEBOX_MAX
	return Vector3(maxf(BOX_MAX.x, card_size(look).x + BOX_ROOM), BOX_MAX.y, BOX_MAX.z)


## Where the box the cards are kept in stands, for a deck kept at [param deck]: a little behind it and farther out, so a box as
## big as [constant BOX_MAX] stands in the picture, beside the spread; and where a lidded one stays after it is brought in, across
## the table toward the far edge.
const SHOEBOX_AT := Vector3(0.0, 0.0, -0.17)
static func box_at(deck: Vector3) -> Vector3:
	return Vector3(deck.x + signf(deck.x) * 0.03, 0.0, deck.z - 0.04)


## The rectangle round the deck kept at [param deck] that no card may lie in - or round the box the cards are kept in there,
## [param box] across and deep, at [param center] where it has a place of its own ([method box_at]).
static func deck_keep(deck: Vector3, box := Vector2.ZERO, center := Vector3.ZERO) -> Rect2:
	var lays := LaidFlat.of("table")
	if box == Vector2.ZERO:
		return lays.kept(deck, lays.size)
	return lays.kept(center if center != Vector3.ZERO else box_at(deck), box)


## A card of [param look] as it is printed ([PrintedCard]).
static func printing(look: Dictionary) -> PrintedCard:
	return PrintedCard.new(PrintedCard.row_of("card"), look, card_size(look), corner_radius(look) / CardsPart.CARD.x)


## Card [param c]'s place as the plan writes it ([LaidFlat]).
static func place_of(c: Variant) -> Dictionary:
	var p: Variant = (c as Dictionary).get("position") if c is Dictionary else null
	return p if p is Dictionary else {}


static func card_size(look: Dictionary) -> Vector2:
	var key := String(look.get("card_size", "large")).strip_edges().to_lower()
	return (CARD_SIZES.get(key, CARD_SIZES["large"]) as Dictionary)["size"]


## [param look] as the cards of [param staging]'s source are: a source that shuffles ([Moves] sources
## `shuffles`) deals tall cards, a sideways size made "large" - the shuffle, the spread and the drifts lay every card as
## [constant CardsPart.CARD], so a card read sideways comes only out of a box.
static func dealt_look(look: Dictionary, staging: Dictionary) -> Dictionary:
	var size := card_size(look)
	var source := Moves.of("table").source_of(String(staging.get("source", "deck")))
	if size.x <= size.y or not source.shuffles:
		return look
	var out := look.duplicate(true)
	out["card_size"] = "large"
	return out


## Whether [param look]'s cards are written cards ([method frames] `written`): a recipe, a note, a list - their
## writing the face, in a hand, a small picture beside it.
static func written(look: Dictionary) -> bool:
	var f: Dictionary = look.get("frame", {}) if look.get("frame") is Dictionary else {}
	return String(f.get("style", "")).strip_edges().to_lower() == "written"


## The printing [param card] belongs to, by name, in [param look]'s `series` - its own `series`, or its
## group's name when a printing is called that - or "" for the deck's own.
static func series_of(look: Dictionary, card: Dictionary) -> String:
	var names: Array = []
	for s: Variant in look.get("series", []) if look.get("series") is Array else []:
		if s is Dictionary and not str((s as Dictionary).get("name", "")).strip_edges().is_empty():
			names.append(str((s as Dictionary)["name"]).strip_edges())
	for want: String in [str(card.get("series", "")), str(card.get("group", ""))]:
		for n: Variant in names:
			if String(n).to_lower() == want.strip_edges().to_lower() and not want.strip_edges().is_empty():
				return String(n)
	return ""


## A printing's name as a file's key: `back_<key>.png`.
static func series_key(name: String) -> String:
	return Manuscript.slug(name)


## The look [param card] is printed in: [param look], with its printing's own written over it (its
## style, its back, its palette, its frame - a frame's colors one by one - its title face, its foil), made
## safe. A deck of one printing is every card's look.
static func look_of(look: Dictionary, card: Dictionary) -> Dictionary:
	var name := series_of(look, card)
	if name.is_empty():
		return look
	var out := look.duplicate(true)
	for s: Variant in look["series"]:
		if not (s is Dictionary) or str((s as Dictionary).get("name", "")).strip_edges() != name:
			continue
		for k: Variant in (s as Dictionary):
			var v: Variant = (s as Dictionary)[k]
			if k == "name":
				continue
			if k == "frame" and v is Dictionary:
				var f: Dictionary = (out.get("frame", {}) as Dictionary).duplicate() if out.get("frame") is Dictionary else {}
				f.merge(v as Dictionary, true)
				out["frame"] = f
			elif k in ["deck_style", "card_back", "palette", "title_face", "foil"]:
				out[k] = v
		break
	out.erase("series")
	return sanitize_look(out)


## The table made safe: the set dresser's reply as [Props] can build it, its `top` and `layers` as [Tables] can (the old table
## when it wrote neither), every thing standing in a zone the table knows ("back" when it named none), things sharing a `group`
## kept together, no more lit things than [constant MAX_CANDLES] and no more than [constant Props.MAX_FLAMES] flames on one (the
## first written keep their flames, the rest stand unlit), its `effects` as [Effects] can build them, in the table's
## air and at its moments ([method places]), its `light` as [Lights] can build it (`{}` when it wrote none: the lamp and the room's
## candles), its `ride` as [Rides] can plan it (`{}`: it stands still), and its `title` (the color the show's name is printed in
## over it) when that is a color.
static func sanitize_table(spec: Dictionary, look: Dictionary) -> Dictionary:
	var out := Props.sanitize(spec, look.get("palette", FALLBACK_PALETTE) if look.get("palette") is Array else FALLBACK_PALETTE)
	var things: Array = []
	var lit := 0
	for thing: Dictionary in (out["things"] as Array).slice(0, MAX_THINGS):
		var place := String(thing.get("place", "")).strip_edges().to_lower()
		thing["place"] = place if places().zones.has(place) else "back"
		var g: Variant = thing.get("group", "")
		thing["group"] = str(int(g)) if (g is float or g is int) else String(g if g is String else "").strip_edges()
		thing["turn"] = Props._num(thing.get("turn"), 0.0, -180.0, 180.0)
		# Written where it stands, or not: a thing with no `at` is found a spot in its `place`
		var at: Variant = thing.get("at")
		if at is Array and (at as Array).size() == 2 and _is_num(at[0]) and _is_num(at[1]):
			thing["at"] = [clampf(float(at[0]), -AT_MOST, AT_MOST), clampf(float(at[1]), -AT_MOST, AT_MOST)]
		else:
			thing.erase("at")
		thing["scale"] = Props._num(thing.get("scale"), 1.0, SCALE_RANGE.x, SCALE_RANGE.y)
		# The box the cards are kept in: one thing at most, stood where the deck would be
		var holds: bool = thing.get("holds_cards") == true and not things.any(func(o: Variant) -> bool: return bool((o as Dictionary).get("holds_cards", false)))
		thing["holds_cards"] = holds
		var flames := 0
		for p: Variant in thing["parts"]:
			var n := Props.flames_of(p as Dictionary)
			if n == 0:
				continue
			if lit >= MAX_CANDLES or flames + n > Props.MAX_FLAMES:
				Props.unlit(p as Dictionary)
			else:
				flames += n
		if flames > 0:
			lit += 1
		things.append(thing)
	rests(things)
	out["things"] = things
	# The table itself - its top and the layers laid on it ([Tables]): the table every episode had
	# before when the set dresser wrote neither
	var furniture := Tables.sanitize(spec.get("top"), spec.get("layers"), out["materials"],
		look.get("palette", FALLBACK_PALETTE) if look.get("palette") is Array else FALLBACK_PALETTE)
	out["top"] = furniture["top"]
	out["layers"] = furniture["layers"]
	# The air: fog, motes and bursts the set dresser wrote beside its things
	out["effects"] = Effects.sanitize(spec.get("effects", []), look.get("palette", FALLBACK_PALETTE)
		if look.get("palette") is Array else FALLBACK_PALETTE,
		places().air.keys(), places().moments.keys())
	# The light: the sky, the sun and what it falls through, the weather, lamps out of the shot
	out["light"] = Lights.sanitize(spec.get("light"))
	# The sound: what the place sounds like behind the reader ([Soundscape]) - heard, never seen
	out["sound"] = Soundscape.sanitize(spec.get("sound"))
	# The ride: what the table is aboard, if it moves ([Rides]) - `{}` for a table standing still
	out["ride"] = Rides.sanitize(spec.get("ride"))
	# What is built on it, from many small parts ([Assembly]) - `{}` for a table with none
	out["assembly"] = Assembly.sanitize(spec.get("assembly"))
	# The title's color, chosen to stand out from this table: kept when it is a color at all
	var title: Dictionary = spec.get("title", {}) if spec.get("title") is Dictionary else {}
	out["title"] = {}
	if Colors.is_color(String(title.get("color", "")) if title.get("color") is String else ""):
		out["title"] = {"color": String(title["color"]).strip_edges(), "why": Props._text(title.get("why", ""), 200)}
	return out


## Each thing's `on` across [param things] (each made safe already) made safe: the name of another thing on this table it rests on
## or in, as that thing is named there (matched in any case) - never itself, a strand laid along its path, the cards' box, or a
## thing in a circle of things resting on each other, and no more than [constant STACK_MOST] high. Any other `on` is dropped, and
## the thing stands on the table: a support set aside or taken off lets what was on it stand where it is written.
static func rests(things: Array) -> void:
	var names := {}
	for t: Variant in things:
		var nm := String((t as Dictionary).get("name", ""))
		if not nm.is_empty() and not names.has(nm.to_lower()):
			names[nm.to_lower()] = nm
	var bases := {}
	for d: Dictionary in things:
		var want := String(d["on"]).strip_edges() if d.get("on") is String else ""
		var nm := String(names.get(want.to_lower(), ""))
		d.erase("on")
		if nm.is_empty() or nm == String(d.get("name", "")) or Props.draped(d) or d.get("holds_cards") == true:
			continue
		for o: Variant in things:
			if String((o as Dictionary).get("name", "")) == nm and not Props.draped(o) and (o as Dictionary).get("holds_cards") \
				!= true:
				d["on"] = nm
				break
		if d.has("on"):
			bases[String(d.get("name", ""))] = nm
	# a circle: the first thing found in it stands on the table
	for d: Dictionary in things:
		var me := String(d.get("name", ""))
		var seen := {}
		var cur := String(d.get("on", ""))
		while not cur.is_empty() and not seen.has(cur):
			if cur == me:
				d.erase("on")
				bases.erase(me)
				break
			seen[cur] = true
			cur = String(bases.get(cur, ""))
	# ...and a stack too high: what would stand past the most stands on the table
	for d: Dictionary in things:
		var high := 1
		var cur := String(d.get("on", ""))
		while not cur.is_empty() and high <= STACK_MOST:
			high += 1
			cur = String(bases.get(cur, ""))
		if high > STACK_MOST:
			d.erase("on")
			bases.erase(String(d.get("name", "")))


## The table before the set dresser has set one: the look's candles alone, plain pillars of wax a
## shade of its palette each, flanking the cloth.
static func default_table(look: Dictionary, seed: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, "tarot-default-candles"])
	var pal: Array = look.get("palette", FALLBACK_PALETTE) if look.get("palette") is Array else FALLBACK_PALETTE
	var things: Array = []
	var mats := {}
	for i in clampi(int(look.get("candles", 1)), 0, MAX_CANDLES):
		var r := rng.randf_range(1.7, 2.6)
		var h := rng.randf_range(7.0, 12.0)
		var wax := Color(0.8, 0.76, 0.68).lerp(Colors.color(String(pal[rng.randi_range(0, pal.size() - 1)])),
			rng.randf_range(0.1, 0.5))
		mats["wax %d" % i] = {"kind": "wax", "color": "#" + wax.to_html(false)}
		things.append({"name": "a candle", "place": "back left" if i % 2 == 0 else "back right",
			"parts": [{"shape": "lathe", "profile": [[0, 0], [r, 0], [r * 0.98, h], [0, h]], "material": "wax %d" % i,
				"wick": true, "drips": rng.randf_range(0.0, 0.4)}]})
	return sanitize_table({"things": things, "materials": mats}, look)


## What the reader is told stands on the table besides the cloth, the deck and the cards: the
## look's candles and the reader's own things (the set dresser's, which no passage depends on).
static func on_the_table(look: Dictionary) -> String:
	var n := int(look.get("candles", 0))
	if n <= 0:
		return "the reader's own things"
	return "%s lit candle%s and the reader's own things" \
		% [["", "one", "two", "three", "four"][mini(n, 4)], "" if n == 1 else "s"]


## A finite number, as JSON hands one over.
static func _is_num(v: Variant) -> bool:
	return (v is float or v is int) and not is_nan(float(v)) and not is_inf(float(v))


## The title's ink: the color the set dresser chose for the show's name over its table ([param spec]
## made safe by [method sanitize_table]), else [constant TITLE_INK].
static func title_ink(spec: Dictionary) -> Color:
	var title: Dictionary = spec.get("title", {}) if spec.get("title") is Dictionary else {}
	return Colors.color(String(title.get("color", "")) if title.get("color") is String else "", Colors.color(TitleCard.INK))
