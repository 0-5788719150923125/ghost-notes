extends RefCounted
class_name EpisodePlan

## EpisodePlan - what an episode decides when it is loaded: everything a set reads to show it, and nothing that changes while it
## plays. It holds the episode as it was handed over and its script parsed, the look, the number, what is dealt in it
## ([Dealt], as planned), the set as its file said, and where the eye and the lamp are.
##
## A function of the episode ([method make]): the document, the set's file and the show's intro hold, planned by what the format
## says of it ([method told_of]: the places it is seated in, the marks its script is written with, what is dealt, what stands
## before a set is described). Every draw comes from the episode's number in one fixed order, so the order of the statements in
## [method make] is part of the show (a salt keeps its `tarot-` name: renaming one re-rolls every episode already made).
##
## The plan its producer wrote is made safe as it lands by its step's row (data/pipelines/table.json), and read here: how what is
## dealt comes ([method staging_of]) and how many words each passage has ([method passage_words]).
##
## Tests: tests/world/table_plan_check.gd, tests/world/cardless_check.gd, tests/world/episode_budget_check.gd.

const Macros := preload("res://src/core/macros.gd")
## The dark round what is played and seen from every side: nearly black, a breath of the lamp's warmth in it.
const PLAYED_DARK := Color(0.008, 0.007, 0.007)

var pay: Dictionary = {}           # the episode, as it was handed over
var parse: Dictionary = {}
var seed_value := 0
var hold := 0.0                    # the show's intro hold, the past of a mid-way start is replayed after
var start_si := -1                 # a reading started mid-way: the spoken word it starts at (-1: the top)
var since := 0.0                   # ...and how far into the reading that is (seconds, the scrub bar's; 0 from the top)
var look: Dictionary = {}
var staging: Dictionary = {}       # how what is dealt comes and is shown ([method Dealt.staged_in])
var dealt: Dealt = null            # what is dealt in it, as it is planned ([method Dealt.planned])
var table: Dictionary = {}         # the set made safe, as its file said when the episode loaded
var pitch := 45.0                  # the eye: how far it looks down (degrees)...
var cam_base := Transform3D.IDENTITY
var fov := 40.0                    # ...and its lens
var lamp_at := Vector3.ZERO        # the lamp, aimed at the middle of the set
var lamp_color := Color.WHITE
var lamp_base := 1.6                 # the lamp's light before a flame takes the key from it
var background := Color.BLACK      # the room's dark, past its picture
var dark_room := false             # no room at all: a set in the dark, seen from every side ([constant PLAYED_DARK])
var fill := Color.WHITE            # the fill light's color
var ambient := {}                  # the room's own ambient, for a set with no light of its own


## A plan of no episode yet, with what is dealt of row [param deals] (data/dealt/).
func _init(deals := "") -> void:
	if not deals.is_empty():
		dealt = Dealt.of(deals)
		staging = Dealt.staged(deals, {})


## The episode in block [param block] of document [param document], {} for none.
static func handed(document: Dictionary, block: String) -> Dictionary:
	return document[block] if document.get(block) is Dictionary else {}


## What format [param format_key] says its episodes are planned by: its [EpisodeSetPart]'s settings and its episode's `block`.
static func told_of(format_key: String) -> Dictionary:
	var out: Dictionary = Schema.filled(Format.part_settings(format_key, "episode_set"),
		{"type": "record", "fields": EpisodeSetPart.FIELDS})
	out.merge(Schema.filled(Format.part_settings(format_key, "episode"),
		{"type": "record", "fields": EpisodePart.FIELDS}) as Dictionary)
	return out


## The plan of an episode: [param document] as it is handed to the format (the episode in its block [param told] `block`,
## `source`, `start_words`, `start_index`), [param set_json] the set's file as read (null when there is none yet: what stands
## unset) and [param intro_hold] the show's, planned by [param told] ([method told_of]). Decided in one fixed order: changing it
## changes every episode already made.
static func make(document: Dictionary, set_json: Variant, intro_hold: float, told: Dictionary) -> EpisodePlan:
	var p := EpisodePlan.new()
	var places := NamedPlaces.of(String(told["places"]))
	p.pay = handed(document, String(told["block"]))
	p.hold = intro_hold
	var src := String(document.get("source", ""))
	p.parse = MarkedScript.of(String(told["moves"])).parse(src) if not src.is_empty() else {}
	var plan := p.written()
	p.staging = Dealt.staged_in(String(told["dealt"]), plan)
	p.look = Dealt.printed_for(String(told["dealt"]),
		PrintedFace.look_safe(plan.get("look", {}) if plan.get("look") is Dictionary else {}), p.staging)
	p.seed_value = int(p.pay.get("seed", 0))
	p.dealt = Dealt.of(String(told["dealt"]))
	p.dealt.source = String(p.parse.get("source", p.staging["source"])) if not p.parse.is_empty() else String(p.staging["source"])
	# A reading started mid-way (a scrub) begins where its first words are: everything before them
	# is already down (or up) on the first frame
	var spoken := p.spoken()
	var sw: Variant = document.get("start_words", PackedStringArray())
	if sw is PackedStringArray and not (sw as PackedStringArray).is_empty() and not spoken.is_empty():
		p.start_si = WordMatch.find_run(spoken, sw, int(document.get("start_index", -1)))
	# A clock on the set keeps the reading's time, not the session's
	p.since = maxf(float(document.get("start_time", 0.0)), 0.0) if p.start_si > 0 else 0.0
	p.table = set_of(set_json, p.look, p.seed_value, told)
	# Everything sampled from the episode's number, on one stream: the eye, the lamp, the pile's place,
	# the pile's own small differences, then the places
	var rng := places.seat_rng("seat", p.seed_value)
	var lay := places.drawn_seat("seat", rng)
	# (seen from over it, a generator of its own: the draws after the seat's land as they do)
	lay.merge(places.seated(p.seed_value, over(plan)), true)
	p.pitch = float(lay["pitch"])
	p.cam_base = lay["camera"]
	p.fov = float(lay["fov"])
	# The light: the look's own, from above and to one side
	var light: Dictionary = p.look.get("light", {}) if p.look.get("light") is Dictionary else {}
	var lc := Colors.color(String(light.get("color", "#ffb36b")))
	p.lamp_color = Color(1, 1, 1).lerp(lc, 0.55)
	p.lamp_at = lay["lamp"]
	p.lamp_base = float(lay["lamp_energy"])
	var dark := Colors.color(String(PrintedFace.palette_of(p.look)[0]))
	p.background = dark.darkened(0.6)
	# ...what is played is seen from every side, and a room is painted for one side only: it stands in the dark, and none is
	# painted
	if plays(plan):
		p.background = PLAYED_DARK
		p.dark_room = true
	p.ambient = {"color": Color(0.5, 0.5, 0.5).lerp(dark.lightened(0.4), 0.35), "energy": 0.18}
	p.fill = Color(0.75, 0.8, 1.0) if String(light.get("warmth", "warm")) == "warm" else lc
	# What is dealt: kept to one side, mixed in the middle in front of the eye
	var g := p.dealt
	g.seed = p.seed_value
	g.eye = p.cam_base
	g.fov = p.fov
	g.pile.side = lay["deck"]
	g.pile.middle = lay["mid"]
	g.stands = p._box_written()
	g.flies = g.first_flies(p.parse)
	g.planned(Dealt.Said.of(p.pay), p.staging, p.look, places.seated(p.seed_value), rng, p.table["top"])
	return p


## The set made safe - or, before it is described ([param set_json] null), what stands unset: the look's `candles` of them, drawn
## by [param told]'s `unset`.
static func set_of(set_json: Variant, look: Dictionary, seed: int, told: Dictionary) -> Dictionary:
	var key := String(told["places"])
	var colors := PrintedFace.palette_of(look)
	if set_json is Dictionary:
		return SetPart.described(set_json as Dictionary, colors, key)
	var lit := clampi(int(look.get("candles", 1)), 0, LayoutPlacer.limits(key).lit)
	return SetPart.described(SetPart.undescribed(String(told["unset"]), lit, colors, seed), colors, key)


# --- what its producer wrote ------------------------------------------------------------------------

## What its producer planned, {} before there is one.
func written() -> Dictionary:
	return pay["plan"] if pay.get("plan") is Dictionary else {}


## The words its script says, as the voice reads them.
func spoken() -> PackedStringArray:
	return parse.get("spoken", PackedStringArray()) if not parse.is_empty() else PackedStringArray()


## Whether [param plan] is of a game played at the set (next/tabletop.md): its session is played live, it is seen from higher up,
## and it has a board, figures and dice.
static func plays(plan: Dictionary) -> bool:
	return plan.get("game") == true


## What a seat over [param plan]'s set reads ([method NamedPlaces.seated]): a game is seen from high over the near edge, its whole
## board in the picture; {} where none is played.
static func over(plan: Dictionary) -> Dictionary:
	return {"middle": PlayedKind.of("board").sat.middle.y} if plays(plan) else {}


## How many beats [param plan]'s reading has between its intro and its close: one for each thing drawn - or, where none is drawn,
## the beats its producer planned. Both are its spread's positions.
static func beats_of(plan: Dictionary) -> int:
	return ((plan.get("spread", {}) as Dictionary).get("positions", []) as Array).size() \
		if plan.get("spread") is Dictionary and (plan["spread"] as Dictionary).get("positions") is Array else 0


## How many beats its acts are numbered by.
func beats() -> int:
	return maxi(beats_of(written()), (pay.get("cards", []) as Array).size())


# --- what follows from it ---------------------------------------------------------------------------

## The painted surface's color while its picture is not painted: a dark shade of the palette.
func unpainted() -> Color:
	var pal: Array = PrintedFace.palette_of(look)
	return Colors.color(String(pal[min(4, pal.size() - 1)])).darkened(0.35)


## What what is dealt is printed on, as the look's frame has it ([param otherwise]: where it has none).
func stock(otherwise: String) -> String:
	return String((look["frame"] as Dictionary).get("stock", otherwise)) if look.get("frame") is Dictionary else otherwise


## Where the box what is dealt is kept in is written to stand, in the same centimeters as the other things; Vector3.ZERO where it
## is not.
func _box_written() -> Vector3:
	for t: Dictionary in table.get("things", []):
		if bool(t.get("holds_cards", false)) and t.has("at"):
			var at: Array = t["at"]
			return Vector3(BuiltTop.ORIGIN.x + float(at[0]) * 0.01, 0.0, BuiltTop.ORIGIN.y + float(at[1]) * 0.01)
	return Vector3.ZERO


## Where the work is done ([method TopView.clear_spot]): clear of what is dealt and of [param feet] (rectangles x by z: what
## stands there), on the top whose outline is [param outline] ([method BuiltTop.top_outline]).
func work_spot(outline: Dictionary, feet: Array = []) -> Vector3:
	return TopView.clear_spot(TopView.worked_at(cam_base), outline, feet + dealt.worked_round())


# --- as its producer wrote it -----------------------------------------------------------------------------

## What is dealt in an episode (data/dealt/).
const DEALT := "cards"
## Passage sizes for plans without a runtime, and the minimum room for a work's own passage at the voice's pace.
## An episode's runtime in minutes unless the brief specifies another range: room, which the producer fills only as far as the
## episode's substance holds. New plans keep it as `minutes`.
const MINUTES := Vector2(6.0, 12.0)


## The staging of [param plan], made safe ([method Dealt.staged]).
static func staging_of(plan: Dictionary) -> Dictionary:
	return Dealt.staged_in(DEALT, plan)


## Whether [param plan] draws no cards ([Moves] sources `none`): its episode is beats of words and
## work, with no deck, no box and no room kept for a spread.
static func draws_none(plan: Dictionary) -> bool:
	return String(staging_of(plan)["source"]) == "none"


## Whether [param plan]'s game draws its pictures in pure black and white ink with a few flat colors (its look's `ink`): each
## picture held to them as it is shown ([CutoutShow]).
static func ink_of(plan: Dictionary) -> bool:
	var look: Dictionary = plan.get("look", {}) if plan.get("look") is Dictionary else {}
	return plays(plan) and look.get("ink") == true


# --- how much is said -------------------------------------------------------------------------------------


## A plan's finite, positive runtime range, or the default. A game's length belongs to its session rules.
static func minutes_of(plan: Dictionary) -> Vector2:
	var raw: Variant = plan.get("minutes")
	if raw is Array and (raw as Array).size() == 2 and (raw[0] is float or raw[0] is int) and (raw[1] is float or raw[1] is int):
		var span := Vector2(float(raw[0]), float(raw[1]))
		if span.is_finite() and span.x > 0.0 and span.y >= span.x:
			return span
	return MINUTES


## How much of the time a Length leaves a reading its writers are given at most: the rest is room for the pauses they mark.
const HELD_SHARE := 0.9


## [param minutes] (a plan's `[least, most]`) held to the [param seconds] its note's Length leaves between the intro and the
## outro, so no passage is written to be cut; as they are where none is set (null or 0) or the plan has none.
static func minutes_held(minutes: Variant, seconds: Variant) -> Variant:
	var room := float(seconds) / 60.0 * HELD_SHARE if seconds is float or seconds is int else 0.0
	if room <= 0.0 or not (minutes is Array) or (minutes as Array).size() != 2:
		return minutes
	var most := minf(float(minutes[1]), room)
	return [snappedf(minf(float(minutes[0]), most * 0.85), 0.01), snappedf(most, 0.01)]


## ...as a pipeline asks it.
static func minutes_in(plan: Dictionary) -> Array:
	var span := minutes_of(plan)
	return [span.x, span.y]


# --- a plan as those who work from it are told it ---------------------------------------------------------------

## The reader's words for what the table does, a move each ([method after], [method _handled]), and for how a position comes and
## lies ([method _how_note]).
## How many earlier openings, card reactions and closes a reader passage is shown, and how many
## words of each.


## The show's [param line] under its name as this episode shows it: its macros filled from the show's [param names] (title,
## author, book) and this episode's title, hook (its title where it has none) and seed.
static func byline(names: Dictionary, line: String, plan: Dictionary, seed: int) -> String:
	var titled := String(plan.get("episode_title", "")).strip_edges()
	var hooked := String(plan.get("hook", "")).strip_edges()
	return Macros.line(line, names.merged({"episode": titled, "hook": hooked, "seed": str(seed)}, true))


# --- a passage of it: as its reader is told it, and as it lands --------------------------------------------------


## The beat whose work passage [param who] is said over ("intro", "close", a card's place for its work passage), or "" - and, in a
## show that draws nothing ([param bare]), a beat's own passage: it is said while its work is done.
static func work_beat(who: String, bare: bool) -> String:
	if who.begins_with("work:"):
		return who.trim_prefix("work:")
	return who if who in ["intro", "close"] or bare and who.is_valid_int() else ""


# --- what a show's document hands its agents -------------------------------------------------------

## The brief as the agents are handed it, from the body of the show's document: the deck's list taken out ([method
## Listed.strip]), every `${MACRO:default}` read as its default ([TextNorm]), and every comment that is not a voice's mark taken
## out - a note to self is the author's, and a speaker cue, a hesitation and a delivery stay ([method
## PassageText.voice_marks_only]); the show's pronunciations (`say:`) go too: every episode's reading has them off the brief
## itself ([method ReadingPanel._plan_ask]), and no writer has to copy them; so do the words it always says one way (`always:`),
## which a writer is told with the deliveries. What the editor's palette promises of a brief
## ([ScriptMarks], "cards") is kept here. [param dir]: the episode's folder, whose own say which of the show's props stand.
static func brief(body: String, dir := "") -> String:
	var told := PassageText.voice_marks_only(TextNorm._expand_macros(Dealt.listed(DEALT).strip(CarriedProps.said(body, dir))))
	return Manuscript._rx(Manuscript.ALWAYS).sub(Manuscript._rx(Manuscript.SAY).sub(told, "", true), "", true)


## What [param body], a brief, lists to be drawn from ([Listed]); [] where it lists none.
static func listed_in(body: String) -> Array:
	return Dealt.listed(DEALT).of(body)


## Whether brief [param body] leaves what is drawn from to each episode.
static func chosen_from(body: String) -> bool:
	return Dealt.listed(DEALT).chooses(body)


## The heading of a brief's own hand: how every picture of a game is painted, word for word, in every episode ([method hand_of]).
const HAND := "^(#{1,6})\\s+(?i:the hand)\\s*$"


## The hand brief [param body] fixes for its pictures (the text under [constant HAND]), "" where it fixes none: a game's figures
## and pages are painted in it, in place of the hand each episode's plan chooses.
static func hand_of(body: String) -> String:
	var sec := Manuscript.section(body, HAND)
	if sec.is_empty():
		return ""
	return " ".join(PackedStringArray(sec["lines"])).strip_edges()


## How long each beat's words take, by beat ("intro", "1"...), as [param ep] has them written: at [param pace] seconds a word, and
## their silences - empty where no passage is written yet, and nothing of the close. [param bare]: it draws nothing, and a beat's
## own passage is said while its work is done.
static func beat_seconds(ep: Episode, bare: bool, pace: float) -> Dictionary:
	var out := {}
	for step: String in ep.steps():
		if not step.begins_with("say:") or not ep.has(step):
			continue
		var beat := work_beat(step.trim_prefix("say:"), bare)
		if beat.is_empty() or beat == "close":
			continue
		var text := ep.read_text(step)
		var quiet := 0.0
		for m in Manuscript._rx(Manuscript.QUIET).search_all(text):
			quiet += float(m.get_string(1))
		out[beat] = float(out.get(beat, 0.0)) \
			+ float(Manuscript._rx(Manuscript.COMMENT).sub(text, "", true).replace("\n", " ").split(" ", false).size()) * pace \
			+ quiet
	return out


# --- as a timeline -----------------------------------------------------------------------

## Episode [param ep] as a [Timeline] on the voice's clock: each beat a group (those of [param positions] by their names, else
## [param word] and its number), as long as its words take at the plan's pace ([constant Manuscript.SAID_WORD] a word) or its acts
## one after another, whichever is longer; each act of [param acts_doc] a span as long as [param lengths] says ([method
## Skins.act_lengths]) in the lane of the first thing it works, its `source` its place there; each `<!-- act: -->` cue a flag in
## lane "words" at the word it stands before, its `source` the passage and the cue's number in it. A first reading: the schedule
## the show plays ([method BeatsPart.place]) and a kept take's word times refine it.
static func timeline(ep: Episode, positions: Variant, word: String, acts_doc: Variant, lengths: Dictionary) -> Dictionary:
	var listed: Variant = (acts_doc as Dictionary).get("acts") if acts_doc is Dictionary else null
	var acts: Array = listed if listed is Array else []
	var beats: Array = []
	for step: String in ep.steps():
		if not step.begins_with("say:"):
			continue
		var beat := step.trim_prefix("say:").trim_prefix("work:")
		if not beats.is_empty() and String(beats.back()[0]) == beat:
			(beats.back()[2] as Array).append(step)
			continue
		var place: Variant = DataPath.at(positions, [int(beat) - 1], null) if beat.is_valid_int() else null
		var nm := String((place as Dictionary).get("name", "")) if place is Dictionary else ""
		beats.append([beat, beat.capitalize() if not beat.is_valid_int() else "%s. %s" % [beat, nm] if not nm.is_empty()
			else "%s %s" % [word, beat], [step]])
	var cue := RegEx.create_from_string(MarkedScript.ACT_MARK)
	var mark := RegEx.create_from_string("<!--.*?-->")
	var groups: Array = []
	var start := 0.0
	for b: Array in beats:
		var g := Timeline.group(String(b[0]), String(b[1]), start, 0.0, "time")
		var said := 0.0
		for st: Variant in b[2]:
			if not ep.has(String(st)):
				continue
			var text := ep.read_text(String(st))
			var n := 0
			for m in cue.search_all(text):
				var before := mark.sub(text.substr(0, m.get_start()), " ", true).split(" ", false).size()
				n += 1
				var flag := Timeline.item("%s-cue-%d" % [String(st).replace(":", "-"), n], m.get_string(1),
					said + before * Manuscript.SAID_WORD, 0.0, [String(st), "cue", n - 1])
				flag["passage_at"] = said
				Timeline.add(g, "words", "Words", flag)
			said += mark.sub(text, " ", true).split(" ", false).size() * Manuscript.SAID_WORD
		var at := 0.0
		for i in acts.size():
			var a: Dictionary = acts[i] if acts[i] is Dictionary else {}
			# (a beat's place is a number in the file, which JSON reads back as 1.0)
			var beat: Variant = a.get("beat", "")
			if (str(int(beat)) if typeof(beat) in [TYPE_INT, TYPE_FLOAT] else str(beat)) != String(b[0]):
				continue
			var tracks: Array = a.get("tracks", []) if a.get("tracks") is Array else []
			var thing := String((tracks[0] as Dictionary).get("thing", "")) if not tracks.is_empty() and tracks[0] is Dictionary \
				else ""
			var lane := thing if not thing.is_empty() else "work"
			# (as long as its reader is told it takes - an act sized by its words, `under`, at what it is guessed or laid at)
			var length := maxf(float(lengths.get(Manuscript.slug(String(a.get("name", ""))), 6.0)), 0.1)
			Timeline.add(g, lane, lane,
				Timeline.item(String(a.get("name", "act-%d" % (i + 1))), String(a.get("name", "")), at, length, ["acts", i]))
			at += length
		g["length"] = maxf(said, at)
		groups.append(g)
		start += float(g["length"])
	var tl := Timeline.make("voice", groups)
		# a cue naming nothing is a problem shown, never a mark dropped: neither an act's name nor a
		# layer an act lays ([method Work.resolve_cues])
	var known := {}
	for a: Variant in acts:
		if a is Dictionary:
			known[Manuscript.slug(String((a as Dictionary).get("name", "")))] = true     # as the sanitizer names it
			for l: Variant in ((a as Dictionary).get("layers", []) if (a as Dictionary).get("layers") is Array else []):
				known[Manuscript.slug(str(l))] = true
	var problems := PackedStringArray()
	for g: Variant in groups:
		for l: Variant in (g as Dictionary)["lanes"]:
			if String((l as Dictionary)["id"]) != "words":
				continue
			for it: Variant in (l as Dictionary)["items"]:
				var nm := Manuscript.slug(String((it as Dictionary)["label"]))
				if not known.has(nm):
					problems.append("%s: the cue \"%s\" names no act and no layer, so it starts nothing"
						% [String((g as Dictionary)["label"]), nm])
	tl["problems"] = problems
	return tl


## What is wrong with timeline [param tl]: its own faults, and each cue that names nothing.
static func line_faults(tl: Dictionary) -> Array:
	return Array(Timeline.check(tl)) + Array(PackedStringArray(tl.get("problems", [])))


## Act [param i] of episode [param ep] made [param seconds] long by hand (the Timeline's block stretched), what stood a version
## back, and the step kept: Generate never makes a hand's edit over. "" done.
static func set_act_length(ep: Episode, i: int, seconds: float) -> String:
	var raw: Variant = ep.read_json("acts")
	var acts: Variant = (raw as Dictionary).get("acts") if raw is Dictionary else null
	if not (acts is Array) or i < 0 or i >= (acts as Array).size() or not ((acts as Array)[i] is Dictionary):
		return "there is no act %d to set" % (i + 1)
	((acts as Array)[i] as Dictionary)["length"] = snappedf(clampf(seconds, 0.3, Motions.MAX_LENGTH), 0.01)
	var err := ep.write_json("acts", raw)
	return err if not err.is_empty() else ep.set_kept("acts", true)


## A cue moved by hand (the Timeline's flag dragged): cue [param n] of episode [param ep]'s passage [param step] put before the
## word said [param at] seconds into the passage (at [constant Manuscript.SAID_WORD] a word), what stood a version back, and the
## passage kept. "" done.
static func move_cue(ep: Episode, step: String, n: int, at: float) -> String:
	var text := ep.read_text(step)
	var cues := RegEx.create_from_string(MarkedScript.ACT_MARK).search_all(text)
	if n < 0 or n >= cues.size():
		return "%s has no cue %d" % [step, n + 1]
	var cue: RegExMatch = cues[n]
	var rest := text.substr(0, cue.get_start()).rstrip(" ") + (" " if cue.get_start() > 0 else "") \
		+ text.substr(cue.get_end()).lstrip(" ")
	var mark := RegEx.create_from_string("<!--.*?-->")
	var want := maxi(0, roundi(at / Manuscript.SAID_WORD))
	# ...before the word [want] of the words said, counted as the timeline counts them (marks are no words)
	var blank := rest
	for mm in mark.search_all(rest):
		blank = blank.substr(0, mm.get_start()) + " ".repeat(mm.get_end() - mm.get_start()) + blank.substr(mm.get_end())
	var said := 0
	var put := rest.length()
	for w in RegEx.create_from_string("\\S+").search_all(blank):
		if said == want:
			put = (w as RegExMatch).get_start()
			break
		said += 1
	var moved := rest.substr(0, put) + cue.get_string() + " " + rest.substr(put)
	var err := ep.write_text(step, moved.strip_edges() + ("\n" if text.ends_with("\n") else ""))
	return err if not err.is_empty() else ep.set_kept(step, true)


# --- tried before it is kept ---------------------------------------------------------------------------------

## The pictures of the episode the set is built on - copied beside the description being tried, never its card faces (the set
## dresser knows no card) - and the other files the set reads from its folder that an earlier step made: the designs painted on
## it (`skin.json`, [WorkPaint]), and the face painted first that they were copied from, with where it lies (`face_ref.png`,
## `face.json`). The face is never laid itself; it says where each operation's paint is still wanted ([PaintLayers],
## WorkPaint._from_picture). Left out, a preview's acts would be laid as the shapes say and the show's would not.
const PICTURES := ["surface.png", "height.png", "height.json", "backdrop.png", "backdrop.json", "back.png", "skin.json",
	"face_ref.png", "face.json"]


## What is written of episode [param ep], planned as [param plan], tried in folder [param dir] ([TriedAside]): `table.json` and
## `acts.json` as they are handed, beside its pictures, as many dealt as it deals and none of them named, under [param title] and
## [param byline].
static func tried(ep: Episode, plan: Dictionary, dir: String, title := "", byline := "") -> TriedAside:
	var cards := range(int(ep.says("cards_n"))).map(func(i: int) -> Dictionary: return {"key": "card %d" % (i + 1), "name": "", "numeral": "",
		"reversed": false, "jumper": false, "position": {}, "booklet": {}, "art": ""})
	return TriedAside.new("table", func(folder: String) -> Dictionary:
		var images := {}
		for k: String in ["back", "surface", "backdrop"]:
			if FileAccess.file_exists(folder.path_join(k + ".png")):
				images[k] = folder.path_join(k + ".png")
		return {"source": "", "title": title, "byline": byline,
			"table": {"show": ep.show, "seed": ep.seed, "dir": folder, "plan": plan,
			"images": images, "cards": cards}}, dir, {"from": ep.dir, "files": PICTURES})


## Episode [param ep]'s set tried for whoever works in folder [param job] ([method tried]), planned as [param plan].
static func tried_for(ep: Episode, plan: Dictionary, job: String, title := "", byline := "") -> TriedAside:
	return tried(ep, plan.duplicate(true), job.path_join("preview"), title, byline)


# --- as whoever dresses its set is told it --------------------------------------------------------------------
