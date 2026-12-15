extends PlanPart
class_name FacePlaysPart

## FacePlaysPart - the things of a world that show something over show time: a clock, a printer, a scope. Each is a row of its
## `things` ([constant THING]): what it plays in the set, its play (data/plays/, [FacePlay]), the face drawing it and the acts
## that concern it. The part does for every one what is the same: makes the play and its face, hands it its acts as they are
## placed, binds the face to its thing ([Glass]) or its paper to what the set feeds it, tells the face each frame, places what it
## is heard doing, turns the eye to it.
##
## A play that stands in the world itself (a thing a hand takes up, one with screens of its own: [FacePlay]) is told when the set
## stands and each frame, and what it answers of a hand is handed on to the work.
##
## A script is walked by the plays themselves ([method walks_with]): each thing's key is its play's there ([method
## ScriptWalk.of]), and a mark that only makes one of its acts is a row (`marks`).
##
## Test: tests/world/dispatch_check.gd (the Dispatch desk's), tests/world/counted_unit.gd, tests/world/printed_lines_unit.gd.

## The plays, by the `play` a row of data/plays/ names.
const PLAYS := {
	"band": "res://src/world/tuned.gd",
	"called": "res://src/world/called.gd",
	"count": "res://src/world/counted.gd",
	"lines": "res://src/world/printed_lines.gd",
	"paged": "res://src/world/paged.gd",
	"pinned": "res://src/world/pinned.gd",
	"program": "res://src/world/menu_program.gd",
	"sweep": "res://src/world/swept.gd",
}
const SCHEMA := {"type": "one_of", "by": "play",
	"fields": {"play": {"type": "key", "required": true, "blurb": "Which play it is ([constant PLAYS])."}},
	"shapes": {"band": Tuned.SCHEMA, "called": CalledOn.SCHEMA, "count": Counted.SCHEMA, "lines": PrintedLines.SCHEMA,
		"paged": Browsed.SCHEMA, "pinned": Pinned.SCHEMA, "program": MenuProgram.SCHEMA, "sweep": Swept.SCHEMA}}
const THING := {"type": "record", "fields": {
	"role": {"type": "ref", "to": "roles", "required": true,
		"blurb": "What it plays in the set: where it is heard from and looked at ([method Format.where]), and what is fed."},
	"heard_at": {"type": "ref", "to": "roles", "default": "",
		"blurb": "Where it is heard from, where that is another thing (a screen's keyboard)."},
	"plays": {"type": "ref", "to": "plays", "required": true, "blurb": "What it shows and does (data/plays/)."},
	"face": {"type": "ref", "to": "faces", "default": "",
		"blurb": "The face it is drawn on (data/faces/); its play's own where empty."},
	"ink": {"type": "map", "fields": MakeDress.TOLD, "default": {},
		"blurb": "The color of what a note keeps that it is drawn in, its glass going with it (none: its face's own)."},
	"keeps": {"type": "map", "of": {"type": "map", "fields": MakeDress.TOLD}, "default": {},
		"blurb": "What its play is told of what a note keeps of the thing, by the play's name for it."},
	"flat": {"type": "toggle", "default": false, "blurb": "Its glass is a panel, with no tube's roll of brightness."},
	"lit": {"type": "toggle", "default": false,
		"blurb": "Its glass is lit by the grid: dark with it, and nothing read on it then."},
	"on": {"type": "key", "default": "", "blurb": "Which face of its thing that is shown on (its make's `face`)."},
	"fed_by": {"type": "key", "default": "",
		"blurb": "What its set made that feeds its paper: handed meters, it answers how far the paper came out."},
	"worn_by": {"type": "key", "default": "",
		"blurb": "What its set made that wears the face in place of a thing's own (a printer's paper), handed a material."},
	"acts": {"type": "list", "of": {"type": "key"}, "default": [], "blurb": "The kinds of act that concern it."},
	"films": {"type": "toggle", "default": false,
		"blurb": "A film may play on its glass in place of its own picture ([FilmsPart])."},
	"asks": {"type": "list", "of": {"type": "key"}, "default": [],
		"blurb": "What its play is told of the format's other parts ([constant Format.QUESTIONS])."},
	"reads": {"type": "map", "of": {"type": "key"}, "default": {},
		"blurb": "Which field of its acts each thing its play reads is in, where the act calls it something else."},
	"marks": {"type": "map", "of": {"type": "record", "fields": {
			"asks": {"type": "key", "default": "",
				"blurb": "What the mark's act is made of, asked of the script's other parts; what the mark says, where empty."}}},
		"default": {}, "blurb": "Each mark of a script that only makes one of its acts."},
	"from_black": {"type": "toggle", "default": false,
		"blurb": "The eye is on it in the dark before its act, and eases to the whole view once it is done."},
	"only_used": {"type": "toggle", "default": false,
		"blurb": "It stands in the set only where a script's act takes it or the note's own block names it."},
	"said_by": {"type": "key", "default": "",
		"blurb": "The kind of act whose words may say what it shows (a line typed at 22:54): one far off is warned of."},
	"off": {"type": "count", "default": 5, "blurb": "How far off such words may be before it is said so."},
}}
const FIELDS := {
	"things": {"label": "Things", "type": "map", "of": THING, "default": {}, "blurb": "Each thing by its key -> its row."},
}
## How far past the last word heard what is heard is planned, while the reading's end is not heard yet (s).
const AHEAD := 180.0


## A thing as the part holds it: its row, its play and its face.
class Thing extends RefCounted:
	var key := ""
	var row := {}
	var role := ""
	var play: FacePlay
	var face: Faces.Shown
	var bound := false
	var dark := Color.BLACK         # its face's own glass
	var lit: ShaderMaterial = null  # its glass where the grid lights it
	var mesh: MeshInstance3D = null # its glass's mesh, and how it bulges (for what is hidden on it)
	var curve := 0.0
	var films := false              # a film may play on that glass
	var pictured := false           # its glass shows a picture itself ([method FacePlay.on_glass])
	var own := false                # it stands in the world and poses itself ([method FacePlay.posed])
	var draws := false              # its face draws what is heard ([method FacePlay.drawn])
	var feeder := Callable()        # the set's paper fed (m) -> how far it is out
	var sheet := 0.0                # a sheet's length (m)
	var told_at := NAN              # what it was told last ([method _told]), and when
	var told: FacePlay.Told

	func told_now(t: float) -> FacePlay.Told:
		if t != told_at:
			told_at = t
			told = play.shown(t)
		return told


var things: Array[Thing] = []
## How far what is heard runs (s).
var until := 0.0
## The words as the spine follows them and what it answers of the acts ([SpineState]), taken once; null without a spine.
var spine_st: SpineState
var _frame := FacePlay.Frame.new()


## The play [param key] of data/plays/ names, made from its row.
static func made(key: String) -> FacePlay:
	var row := Data.read("plays", key, SCHEMA)
	return (load(String(PLAYS[String(row["play"])])) as Script).call("new", row)


func took_parts() -> void:
	spine_st = SpineState.of(format)


func mount(_st: SubViewport) -> void:
	things.clear()
	var rows: Dictionary = setting("things")
	for key: String in rows:
		var th := Thing.new()
		th.key = key
		th.row = Schema.filled(rows[key], THING)
		th.role = String(th.row["role"])
		th.play = made(String(th.row["plays"]))
		th.play.key = key
		th.play.reads = th.row["reads"]
		th.play.role = th.role
		th.play.show = _show()
		th.draws = th.play.has_method("drawn")
		th.own = th.play.has_method("posed")
		th.pictured = th.play.pictured()
		if th.own:
			th.play.call("mounted", self)
		elif not th.pictured:
			var face := String(th.row["face"])
			th.face = Faces.shown(self, Data.read("faces", face if not face.is_empty() else th.play.face()))
		if not (th.row["ink"] as Dictionary).is_empty():
			th.dark = Color.html(String(th.face.holds("glass")))
		things.append(th)


## The show as its plays ask it ([FacePlay.Show]).
func _show() -> FacePlay.Show:
	var out := FacePlay.Show.new()
	if format != null:
		out.asked = format.asked
		out.where = format.where
		out.near = format.before_eye
		out.now = format.now
		out.eye = func() -> Transform3D:
			return format.world_camera.global_transform if format.world_camera != null else Transform3D()
	return out


## What a note keeps of the set's things handed on ([TopPart]): each drawn in the color it reads of them (`ink`).
func took_makes(makes: Dictionary) -> void:
	for th in things:
		var ink: Dictionary = th.row["ink"]
		if not ink.is_empty():
			th.face.fill({"ink": "#" + Color.html(String(MakeDress.told(ink, makes))).to_html(),
				"glass": "#" + MakeDress.going_with(th.dark, ink, makes).to_html()})
		for name: String in th.row["keeps"]:
			th.play.kept(name, MakeDress.told(th.row["keeps"][name], makes))


## What the document gives beside the words ([ScriptPart]), each play told it that reads it.
func given(told: Dictionary, again: bool) -> void:
	for th in things:
		if not again and th.play.has_method("given"):
			th.play.call("given", told)


## The script read ([method Format.part_took]).
func took(parsed: Dictionary, seed: int, _fresh: bool) -> void:
	for th in things:
		th.play.begin(parsed, seed)
		th.told_at = NAN


## Each drawn again by number [param seed] while the note plays ([ScriptPart]).
func reseed(seed: int) -> void:
	for th in things:
		th.play.reseed(seed)
		th.told_at = NAN


## The thing keyed [param key], null for none.
func thing(key: String) -> Thing:
	for th in things:
		if th.key == key:
			return th
	return null


func play(key: String) -> FacePlay:
	var th := thing(key)
	return th.play if th != null else null


## The first of its plays that answers [param what] of the others' questions ([method Format.answerer]), null for none.
func answers_for(what: String) -> Object:
	for th in things:
		if th.play.has_method(what):
			return th.play
	return null


## The acts placed again ([method SpinePart.plan_after]): each play handed its own.
func planned() -> void:
	read_plan()
	for th in things:
		th.play.take(_given(th))
		th.told_at = NAN


## Thing [param th]'s acts and what goes with them, as they are placed now.
func _given(th: Thing) -> FacePlay.Given:
	var given := FacePlay.Given.new()
	given.now = format.now()
	given.chars = chars
	given.said0 = said0
	given.said1 = said1
	given.said_n = spoken_n
	given.sentence_end = format.sentence_end
	for asked: String in th.row["asks"]:
		given.told[asked] = format.asked(asked, [], [])
	var kinds: Array = th.row["acts"]
	for i in mini(acts.size(), t0s.size()):
		var a: Dictionary = acts[i]
		if not String(a["kind"]) in kinds or not th.play.takes(a):
			continue
		if t0s[i] == INF:
			if th.play.awaits():
				given.add(a, INF, sps[i], i)
		else:
			var said := on_reading_of(i, t0s[i])
			given.add(a, t0s[i], sps[i], i, said, 1.0 / (on_reading_of(i, into(i, 1.0)) - said))
	return given


## Each typed act's keys ([method Format.part_keys]): asked as the acts are being placed, before [method planned].
func keys(was: Dictionary) -> Dictionary:
	read_plan()
	var out := {}
	for th in things:
		if th.play.has_method("keys"):
			var given := _given(th)
			var plan := format.act_plan()
			given.begun = plan["begun"]
			given.now = plan["now"]
			out.merge(th.play.call("keys", given, was) as Dictionary)
	return out


## The spoken words shown on one of their glasses as they are said ([method SpinePart.captioned]).
func shown_words() -> Dictionary:
	var out := {}
	for th in things:
		if th.play.has_method("shown_words"):
			out.merge(th.play.call("shown_words") as Dictionary)
	return out


## How far the show is known to run: the voice's last word, what is done after it ([method SpineState.after_last]) and the outro;
## while that word is not heard yet, [constant AHEAD] past the last one that is (the plan is made again as words come).
func looked() -> void:
	var last := word_t1(spoken_n - 1)
	for th in things:
		th.play.laid()
	until = last + (spine_st.after_last() if spine_st != null else 0.0) + (format.feed.tail() if format.feed != null else 0.0)
	if last == INF:
		var f := format.held_words().follower
		var k := f.known_last() if f != null else -1
		var heard := word_t1(k) if k >= 0 else 0.0
		until = (heard if heard < INF else 0.0) + AHEAD


## Act [param i]'s [param look] as the thing it concerns works it out ([method AttentionPart.looks_for]).
func look_timed(i: int, look: Dictionary) -> void:
	read_plan()
	for th in things:
		if String((acts[i] as Dictionary)["kind"]) in (th.row["acts"] as Array):
			th.play.look(i, look)


## What each is heard doing, where its thing stands (one that stands in the world itself says where).
func sounds() -> Array:
	var out: Array = []
	for th in things:
		var from := String(th.row["heard_at"])
		var at := format.where(from if not from.is_empty() else th.role)
		for s: Dictionary in th.play.heard(until):
			if not th.own and not bool(s.get("all_round", false)):
				s["at"] = at
			out.append(s)
	return out


## The set stood: each face on its thing's, or worn by what the set made for it.
func stood(on: Dictionary) -> void:
	var made_there: Dictionary = on.get("generated", {})
	for th in things:
		th.bound = false
		if th.own:
			th.play.call("stood", on)
			continue
		th.feeder = made_there.get(th.row["fed_by"], Callable())
		th.sheet = (made_there.get("sheet", Vector2.ZERO) as Vector2).y
		var wear: Callable = made_there.get(th.row["worn_by"], Callable())
		if wear.is_valid():
			var worn := StandardMaterial3D.new()
			worn.albedo_texture = th.face.texture()
			worn.roughness = 0.9
			wear.call(worn)
			th.bound = true
		elif not String(th.row["on"]).is_empty():
			var on_face := String(th.row["on"])
			var glass := Glass.bind(on, th.role, on_face, th.face.texture() if th.face != null else null, bool(th.row["flat"]))
			th.bound = glass != null
			th.lit = glass if bool(th.row["lit"]) else null
			th.films = bool(th.row["films"]) and th.lit != null
			var rig: PropRig = (on.get("rigs", {}) as Dictionary).get(th.role)
			th.mesh = rig.face(on_face) if rig != null else null
			th.curve = float(Glass.of_face(rig.face_part(on_face)).get("curve", 0.0)) if rig != null else 0.0


## Each glass the grid lights lit by it this frame ([method Format.grid], steady: a tube's takes the collapse without strobing).
func advance(features: Variant, _delta: float, _bookend: float) -> void:
	_frame.heard = features as AudioFeatures if features is AudioFeatures else null
	if format == null:
		return
	var t := format.now()
	for th in things:
		if th.lit != null and not th.pictured:
			Glass.power(th.lit, format.grid(t, false), format.grid_rising(t))


## What is never to be read on each at [param t], on its glass while that is lit ([CensorPart]).
func censored(t: float) -> Array:
	var out: Array = []
	for th in things:
		if not th.bound or th.mesh == null or (th.lit != null and format.grid(t, false) <= 0.0):
			continue
		for run in th.told_now(t).hides:
			out.append(run.merged({"glass": th.mesh, "curve": th.curve}))
	return out


## What each thing's own parts follow at [param t].
func feeds(t: float) -> Dictionary:
	var out := {}
	for th in things:
		if th.bound and not th.told_now(t).feeds.is_empty():
			out[th.role] = th.told_now(t).feeds
	return out


## Each face told what it shows at [param t], its paper fed as far as it is out, and a film on its glass where one plays there.
## Hands back how much each glass that lights the world throws on it: a film's picture, a screenful.
func pose(t: float) -> Dictionary:
	var out := {}
	_frame.t = t
	_frame.power = format.grid(t)
	_frame.waits = ShowFeed.render_waits()
	for th in things:
		if th.own:
			th.play.call("posed", t)
			continue
		if not th.bound:
			continue
		var now := th.told_now(t)
		if th.pictured:
			out[th.role] = {"glow": _pictured(th, t, now)}
			continue
		if th.draws:
			_frame.share = float(format.asked("sound_share", [th.role], 1.0))
			var drawn: Dictionary = th.play.call("drawn", _frame)
			if not drawn.is_empty():
				th.face.fill(drawn)
				th.face.again()
		for k: String in now.powered:
			out[th.role] = (out.get(th.role, {}) as Dictionary).merged({k: float(now.powered[k]) * _frame.power})
		if now.lit >= 0.0:
			var film := 0.6 * float(format.asked("film_power", [th.role], 0.0)) if th.films else 0.0
			out[th.role] = now.feeds.merged({"lit": maxf(now.lit * format.grid(t), film)})
		if th.films:
			_film(th, t)
		for k: String in now.states:
			th.face.state(k, float(now.states[k]))
		if th.feeder.is_valid() and th.sheet > 0.0:
			var line := th.sheet / now.a_sheet
			th.face.fill(now.fill.merged({"fed": float(th.feeder.call(now.out * line)) / line}))
		elif not now.fill.is_empty():
			th.face.fill(now.fill)
	return out


# --- what a hand does with them ([WorkPart]) ------------------------------------------------------------------------------------

func work_acts(thing_of: Callable) -> Array:
	return _of_hand("work_acts", [thing_of])


func work_things() -> Array:
	return _of_hand("work_things", [])


func work_places() -> Dictionary:
	var out := {}
	for th in things:
		if th.play.has_method("work_places"):
			out.merge(th.play.call("work_places") as Dictionary)
	return out


## Where the show's audit finds each ([RigSamples]), and whether a hand has what is keyed [param key].
func audit_things() -> Dictionary:
	var out := {}
	for th in things:
		if th.play.has_method("audit_things"):
			out.merge(th.play.call("audit_things") as Dictionary)
	return out


func holds(key: String) -> bool:
	for th in things:
		if th.play.has_method("holds") and bool(th.play.call("holds", key)):
			return true
	return false


func _of_hand(what: String, args: Array) -> Array:
	var out: Array = []
	for th in things:
		if th.play.has_method(what):
			out.append_array(th.play.callv(what, args) as Array)
	return out


## The picture on [param th]'s glass at [param t], a film over it where one plays there: how much light it throws on the world.
func _pictured(th: Thing, t: float, now: FacePlay.Told) -> float:
	if th.films and bool(format.asked("show_on", [th.role, th.lit, t], false)):
		return th.play.throws * float(format.asked("film_power", [th.role], 0.0))
	var picture := now.picture
	if picture == null and not now.shows.is_empty():
		picture = format.asked("live_view", [], null) if now.shows == "live" else format.asked("picture", [now.shows], null)
	var on := th.play.on_glass(t, now, picture, format.grid(t, false), format.grid_rising(t))
	for k: String in on.numbers:
		th.lit.set_shader_parameter(k, on.numbers[k])
	return on.glow


## The film playing on [param th]'s glass at [param t], or its own picture back on it.
func _film(th: Thing, t: float) -> void:
	if bool(format.asked("show_on", [th.role, th.lit, t], false)):
		return
	th.lit.set_shader_parameter("has_face", true)
	th.lit.set_shader_parameter("face", th.face.texture())
	th.lit.set_shader_parameter("mono", 0.0)
	th.lit.set_shader_parameter("snow", 0.0)
	Glass.power(th.lit, format.grid(t, false), format.grid_rising(t))


## The thing the eye comes up from the black on for act [param a], null for none.
func _from_black(a: Dictionary) -> Thing:
	for th in things:
		if bool(th.row["from_black"]) and String(a["kind"]) in (th.row["acts"] as Array) and th.play.takes(a):
			return th
	return null


## What act [param a] turns the eye to (a spot's key), "" for one that turns it to none of these.
func look_key(a: Dictionary) -> String:
	var th := _from_black(a)
	return th.role if th != null else ""


## Up from the black on a thing: the eye there in the dark ([method SpineState.black_from]), holding while the voice rests for its
## act, then easing to the whole view.
func looks_for(i: int, spot: Callable) -> Array:
	read_plan()
	var th := _from_black(acts[i]) if i < acts.size() and t0s[i] < INF else null
	var at: Dictionary = spot.call(th.role, -1.0) if th != null else {}
	if at.is_empty():
		return []
	var a: Dictionary = acts[i]
	var held := into(i, float(a["rest"]))
	return [{"t0": spine_st.black_from(i) if spine_st != null else t0s[i], "t1": held, "spot": at, "linger": 0.0,
			"kind": String(a["kind"]), "seen": t0s[i]},
		{"t0": held, "t1": held + 2.0, "spot": spot.call("home", 0.0)}]


# --- in a script ([ScriptWalk]) -----------------------------------------------------------------------------------------------

## Who walks a script for a definition telling this [param settings], beside the part itself ([method ScriptGrammar.readers]):
## each thing's play, by the thing's key, told the thing's row.
static func walks_with(settings: Dictionary) -> Array:
	var out: Array = []
	var rows: Dictionary = settings.get("things", {})
	for key: String in rows:
		var told: Dictionary = Schema.filled(rows[key], THING)
		out.append([load(String(PLAYS[String(Data.read("plays", String(told["plays"]), SCHEMA)["play"])])), key, told])
	return out


## The marks its settings name ([method ScriptGrammar.marks_of]): each thing's own.
static func marks_named(settings: Dictionary) -> Dictionary:
	var out := {}
	for key: Variant in settings.get("things", {}):
		for verb: Variant in (settings["things"][key] as Dictionary).get("marks", {}):
			out[String(verb)] = "mark_act"
	return out


## A thing's mark ([ScriptWalk]): its act made of what its row asks the script's other parts for, or of what the mark says; the
## voice rests for it as long as it takes.
static func mark_act(c: ScriptWalk, blk: Dictionary, _bi: int) -> void:
	var verb := String(blk["verb"])
	var arg := String(blk["arg"])
	var at := c.spoken.size()
	var rows: Dictionary = (c.part_settings.get("face_plays", {}) as Dictionary).get("things", {})
	for key: Variant in rows:
		var marks: Dictionary = (rows[key] as Dictionary).get("marks", {})
		if not marks.has(verb):
			continue
		var asks := String((marks[verb] as Dictionary).get("asks", ""))
		var play := made(String((rows[key] as Dictionary)["plays"]))
		var act := play.act_of(String(c.asked(asks, [c], "")) if not asks.is_empty() else arg)
		act["kind"] = verb
		c.act(at, act, play.secs(act), play.secs(act))


## What a script has the set build only for it ([method ScriptWalk.wants_of]): each thing that stands only where it is used.
static func wants(settings: Dictionary, parsed: Dictionary, block: Dictionary) -> Dictionary:
	var out := {}
	for entry: Array in walks_with(settings):
		var told: Dictionary = entry[2]
		if not bool(told["only_used"]):
			continue
		var play := made(String(told["plays"]))
		play.reads = told["reads"]
		var role := String(told["role"])
		if block.has(role) or (parsed.get("actions", []) as Array).any(func(a: Dictionary) -> bool:
				return String(a["kind"]) in (told["acts"] as Array) and play.takes(a)):
			out[role] = true
	return out
