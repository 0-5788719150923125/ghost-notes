extends Work
class_name TableWork

## TableWork - work at the table, played: a part of [TablePart] (next/table_work.md). The set dresser's
## working parts ([Motions]: joints, points, states, what runs all the time, what smokes) and the
## puppeteer's acts (`acts.json` in the episode), posed at every moment of the show.
##
## A pure function of show time, as everything on the table is ([method tick]): a part's turn, a vessel's
## fill, a tool's place are worked out from the time and the schedule, never stepped, so a render, a
## scrub and a tool's picture of the same moment agree. What persists persists by the schedule: an act's
## end is where the next act on the same part begins ([method schedule] keeps each one's `from`).
##
## When each act runs is the reading's ([method schedule]): an act belongs to a beat - the intro, a
## card's work (the `work K` mark, [TableActions]), or the close - and runs under that beat's words, in
## order: each from where the last ended, or from the word the reader marked it at (`<!-- act: name -->`,
## [CardReading]); an act that is "under" fills the time its beat leaves it; acts that would run past the
## beat's last word are quickened, never cut, except that separate collection trips keep their minimum
## duration. A word cue waits for the preceding act to finish. A begun act never moves when the plan is
## made again as a live reading's words arrive ([member _begun]).
##
## Nothing an agent wrote runs as code: the laws are [Motions]'s closed forms and a formula is
## [Formula]'s. A lit thing is never moved whole: its flames are the light's, lit where it stood (a track
## that would is refused, and said so).

## The [TablePart] this is a part of.
var format: TablePart
## What is built on this table ([TableAssembly]; null where the table has no `assembly`), and what the table wrote of it.
var assembly: TableAssembly
var assembly_spec := {}
## What is painted here ([TablePaint], next/painted_surface.md): every part with a `skin`, the designs on
## them (the episode's `skin.json`, as parsed - [member skin_doc]) and the acts that paint them.
var paint: TablePaint
var skin_doc := {}
## The show's tuning ([TableTune]), made safe: what it tells of the numbers a person judged; a row's default where it tells none.
var tune := {}
## ...and the picture the designs were made from (`face_ref.png`; null none) and the surface it is of
## (`face.json`'s `on`, "thing/part"): where each operation's paint is still wanted ([PaintLayers]) -
## never laid itself, every mark a tool's (next/painted_surface.md).
var skin_ref: Image = null
var skin_ref_on := ""
## The episode's folder, where the painter at the table kept what it laid (`paint/elements.json` - TablePaint._from_host); ""
## none.
var skin_dir := ""
## A game played on this table ([TableGame]; null where there is none), what it was handed and where its pictures are.
var game: TableGame
var game_spec := {}
var game_dir := ""
var game_seed := 0
## What is written that TeX laid out ([TableInk]): the episode's `ink.json` as parsed (`{}` before the
## ink step), and the seed the hand that writes it is drawn from.
var ink_doc := {}
var ink_seed := 0

## How far over what is under it a thing a move leaves may be before `act` says it is left in the air (meters, [method
## _aloft_said]).
const ALOFT_GAP := 0.02
## A liquid boils, and is heard to, past this much `boil` ([method boiling]).
const BOIL_HEARD := 0.02
const CHECK_STEPS := 24
const CHECK_POINTS := 260
const THROUGH_TOP := 0.002
## A thing's shade on the cloth follows it ([method _tick_shades]): gone while it is lifted more than this
## or tipped more than this (meters, radians) - set down elsewhere, it lies where it is set; and a moving
## part carries its thing's shade only when it is at least this share of the thing seen from above.
const SHADE_LIFT := 0.003
const SHADE_TIP := 0.05
const SHADE_SHARE := 0.5
## A moving thing within this much of where it was built (meters, radians) is home, as it was built
## ([method check]): what it stands in there is the set dresser's, never the act's.
const HOME_NEAR := 0.01
const HOME_TURN := 0.09
## ...and the room it stood in as built, grown this much (meters), is its own slot: a vial set back down into its
## rack goes home through no wall of the rack.
const SLOT_GROW := 0.002
## A pinch falls from what holds it: a sprinkle naming a thing the same act moves falls within this much
## of it (meters), or [method check] says how far off it falls ([method _sprinkles_said]).
const PINCH_NEAR := 0.03
## Held up between moves ([method _held_up]): how long a hand's unsteadiness takes to come on after a
## move and to die away before the next (seconds), and how near anything a thing is touching it (meters).
const HOLD_IN := 0.6
const TOUCHING := 0.004
## How far into what it is pressed onto a tool may go and still be meeting it, not passing through it ([method check]):
## its head on a bowl's sloping wall as it goes round (meters).
const PRESS_INTO := 0.006
const DRINK_LEAST := 6.0

# work -> what is written on it ([method _order_writing]): one write's words, or a page of them, and once drawn their skin
var _writing := {}
var _drunk := {}              # a liquid's work -> how full the drinks so far leave it ([method _drunk_from])
var _aloft_of := {}           # a channel and where a move left it -> whether it touches nothing there ([method _held_up])
## What posing found in the last plan ([method _timelines]): an entry's name ([method _found_key]) ->
## [its run's t0, t1, what it found ([constant FOUND])] - and the runs it was found under.
var _sheet_bends := {}        # a sheet that bends -> its meshes' [SheetBend]s, made as it is first drawn
var _first_drawn := {}        # each part's node as first drawn ([method drawn_report])
var _steady := false          # while that is found: nothing drifts
var _drawn_of := {}           # work -> [what the physics had it as, its fill, whether whole] when it was last drawn
var _root: Node3D
var _spot := Vector3.INF      # the work's spot, once found ([method work_spot])
## The table's materials, made safe ([method Props.sanitize]): what each part is made of, as the physics reads it.
var materials := {}
## What is in things ([TablePhysics], next/table_physics.md): the liquids, the grains and the loose things,
## and the solids they meet - baked over show time from the schedule this keeps.
var physics: TablePhysics = null
## What rises and bursts over the work ([TableAir]), a member from when the work is first built.
var air: TableAir = null
## How a vessel pours and a tool dips ([TablePours]), a member made the first time a track asks.
var pourer: TablePours = null
## What is written on the sheets, laid out and posed by ([TableWriting]): a member from the work's making.
var writer: TableWriting = null


func _init() -> void:
	writer = TableWriting.new(self)
	join(writer)

## What the bake's twin of this work ([TablePhysics]) works from, declared once: this work's node-free data, each field by
## when it is handed - "made" as the twin is made (what the table is); "bound" then and again at every [method rebind] (what
## the acts decide, and the tuning their hands are paced by); "planned" then and with every plan ([method
## TablePhysics.replan]); "baked" by [TablePhysics] itself (the bake's own solids and vessels, never this work's copies of
## them) - and how: "shared" the same container, never written once handed; "copied" a number or a vector; "entries" each
## channel's entries a copy of its own (posing keeps what it finds on an entry, and both threads pose); "rebuilt" made for the
## twin (the pages' layouts, [method pages_for_twin]; its own painter, [method TablePaint.twin_for]). [method plan_state] hands
## them, [method adopt_plan] takes them up and forgets what was worked out from the plan before.
const PLAN_FIELDS := {
	"format": ["made", "shared"],
	"set_root": ["made", "shared"],
	"set_origin": ["made", "copied"],
	"eye": ["made", "copied"],
	"eye_fov": ["made", "copied"],
	"seed": ["made", "copied"],
	"things": ["made", "shared"],
	"works": ["made", "shared"],
	"groups": ["made", "shared"],
	"_group_of": ["made", "shared"],
	"_rest": ["made", "shared"],
	"_runs_of": ["made", "shared"],
	"_parent_work": ["made", "shared"],
	"materials": ["made", "shared"],
	"swings": ["made", "shared"],
	"hung": ["made", "shared"],
	"since": ["made", "copied"],
	"_spot": ["made", "copied"],
	"tune": ["bound", "shared"],
	"acts": ["bound", "shared"],
	"_moved": ["bound", "shared"],
	"_soft": ["bound", "shared"],
	"paint": ["bound", "rebuilt"],
	"_writing": ["bound", "rebuilt"],
	"_chan": ["planned", "entries"],
	"runs": ["planned", "shared"],
	"_solids_ref": ["baked", "shared"],
	"_liquids_ref": ["baked", "shared"],
}


# --- building -----------------------------------------------------------------------------------


## What standing the assembly had to say ([member assembly]), said again as the notes are made again.
var assembly_notes := PackedStringArray()


## The acts [param raw] made safe for [param beats] beats and found on the table: [member acts], [member notes], what each writes.
func _take_acts(raw: Variant, beats: int) -> void:
	var made := Motions.sanitize_acts(raw if raw != null else {}, beats)
	notes = made["notes"]
	if assembly != null:
		notes.append_array(assembly_notes)
	_aloft_of = {}
	_drunk = {}
	acts = []
	for a in made["acts"]:
		var act: Dictionary = (a as Dictionary).duplicate(true)
		var kept: Array = []
		var tracks_of: Array = act["tracks"]
		for t in (act["tracks"] as Array).duplicate():
			if String((t as Dictionary)["law"]) == "drink":
				_drunk_from(act, t as Dictionary, tracks_of)
		for t in tracks_of:
			var tr: Dictionary = t
			if String(tr["law"]) == "paint":
				tr["_act"] = String(act["name"])
			# ...one hand on what is being built: its acts go one after another ([method Work._channels_of])
			if String(tr["law"]) == "assemble":
				tr["_busy"] = "assembly"
			var why := _resolve(tr)
			if not why.is_empty():
				notes.append("%s: %s" % [String(act["name"]), why])
				continue
			# ...a part's copies each worked alike - a move moves them as one, on their group's own channel
			for cw in tr.get("_copies", []):
				var c := tr.duplicate(true)
				c.erase("_copies")
				c["_wi"] = int(cw)
				c["_ch"] = "w%d:%s" % [int(cw), String(tr["_ch"]).get_slice(":", 1)]
				kept.append(c)
			tr.erase("_copies")
			kept.append(tr)
		if kept.is_empty():
			notes.append("%s: none of its tracks found anything on the table to move" % String(act["name"]))
			continue
		# ...a write by a pen seen brings the pen with it: its nib on the ink as it goes down ([method _pen_nib])
		for tr in kept.duplicate():
			if String((tr as Dictionary)["law"]) == "write" and (tr as Dictionary).has("with"):
				var pen := _pen_track(act, tr as Dictionary)
				if not pen.is_empty():
					kept.append(pen)
		# ...and the water a brush is rinsed in clouds with what is rinsed out of it ([method TablePaint.cloud_at])
		for tr in kept.duplicate():
			if String((tr as Dictionary)["law"]) == "paint" and (tr as Dictionary).has("rinse"):
				var cloud := _cloud_of(tr as Dictionary)
				if not cloud.is_empty():
					kept.append(cloud)
		act["tracks"] = _trips(act, kept)
		acts.append(act)
	writer._order_writing()


## The pen that writes [param tr] (its `with`, "thing" or "thing/part"), as a track of act [param act] on
## the pen's own pose - its nib where the ink goes down ([method _pen_nib]) - or `{}`, said, where there
## is no such pen.
func _pen_track(act: Dictionary, tr: Dictionary) -> Dictionary:
	var said := String(tr["with"])
	var cut := said.find("/")
	var pen := {"law": "pen", "thing": said.substr(0, cut) if cut >= 0 else said, "between": tr.get("between", Vector2(0.0, 1.0)),
		"_write": tr}
	if cut >= 0:
		pen["part"] = said.substr(cut + 1)
	var why := _resolve(pen)
	if not why.is_empty():
		notes.append("%s: its pen - %s" % [String(act["name"]), why])
		return {}
	pen.erase("_copies")
	_tool_ends(pen)
	return pen


## A held tool's ends, found once as the table is built and kept on its track [param tr] (`_tip`, `_grip`:
## its node's space) - by a painter of its own ([method TablePaint.tool_of]: its points `tip` and `grip`,
## else the ends of its length), so the bake's twin, which poses it on another thread, never reads the
## tool's nodes while the app's thread moves them.
func _tool_ends(tr: Dictionary) -> void:
	var tool := TablePaint.new(self).tool_of(String(tr["_ch"]), tr)
	tr["_tip"] = tool.get("tip", Vector3.ZERO)
	tr["_grip"] = tool.get("grip", Vector3.UP * 0.1)
	# ...a whole thing held by a point one of its parts names (a pen's nib on its body): that point, in the thing's own space
	if tr.has("_ti") and not tr.has("_wi"):
		var ti := int(tr["_ti"])
		var inv := _world_of((things[ti] as Dictionary)["node"]).affine_inverse()
		for wi in (things[ti] as Dictionary)["works"]:
			var pts: Dictionary = ((works[wi] as Dictionary)["w"] as Dictionary).get("points", {})
			for k in pts:
				if String(k).to_lower() in ["tip", "grip"]:
					tr["_" + String(k).to_lower()] = inv * (_world_of((works[wi] as Dictionary)["node"]) * (pts[k] as Vector3))


## This work's [constant PLAN_FIELDS] handed at [param when] ("made", "bound", "planned"), each as its field says: what
## [method adopt_plan] takes up. Read on this work's own thread: the entries and the pages are copied here.
func plan_state(when: Array = ["made", "bound", "planned"]) -> Dictionary:
	var out := {}
	for f in PLAN_FIELDS:
		var spec: Array = PLAN_FIELDS[f]
		if not when.has(spec[0]):
			continue
		var v: Variant = get(f)
		match String(spec[1]):
			"entries":
				v = _entries_copy(v)
			"rebuilt":
				# ...the pages made for the twin here; its painter is made by the twin as it takes it up
				if f == "_writing":
					v = writer.pages_for_twin()
		out[f] = v
	return out


## The plan [param state] taken up ([method plan_state], or what [TablePhysics] hands of its own): each field of
## [constant PLAN_FIELDS] in it set, a painter made for this work from the one handed - and what was worked out from the
## plan before forgotten ([method _clear_plan_caches]). A name not in PLAN_FIELDS is an error, and is left out.
func adopt_plan(state: Dictionary) -> void:
	for f in state:
		if not PLAN_FIELDS.has(f):
			push_error("TableWork.adopt_plan: \"%s\" is not one of PLAN_FIELDS" % f)
			continue
		var v: Variant = state[f]
		if f == "paint":
			# (the twin's own painter, a member in the one's place)
			if paint != null:
				leave(paint)
			if v != null:
				v = (v as TablePaint).twin_for(self)
				join(v)
		set(f, v)
	_clear_plan_caches()


## How much water cloud track [param tr] ([method _cloud_of]) clouds, milliliters: its vessel's as the
## physics found it drawn, or a glass's ([constant TablePaint.WATER_ML]).
func _water_ml(tr: Dictionary) -> float:
	if physics != null:
		for L in physics.liquids:
			if int((L as Dictionary)["wi"]) == int(tr.get("_wi", -2)) and float((L as Dictionary)["built_v"]) > 0.0:
				return float((L as Dictionary)["built_v"]) * 1e6
	return TablePaint.WATER_ML


## The water paint track [param tr] rinses its brush in, as a track of its own on the water's color - or
## empty where what it names holds no liquid with a name.
func _cloud_of(tr: Dictionary) -> Dictionary:
	var rinse := String(tr.get("rinse", ""))
	var ti := _thing_named(rinse.get_slice("/", 0))
	if ti < 0:
		return {}
	var want := rinse.get_slice("/", 1).to_lower() if rinse.contains("/") else ""
	var liquid := int(Props.MATERIALS["liquid"]["code"])
	for wv in (things[ti] as Dictionary)["works"]:
		var wk: Dictionary = works[int(wv)]
		var nm := String(wk["name"])
		if nm.is_empty() or (not want.is_empty() and nm.to_lower() != want):
			continue
		for m in wk["mats"]:
			var kd: Variant = (m as ShaderMaterial).get_shader_parameter("kind")
			if kd != null and int(kd) == liquid:
				var track := {"thing": String((things[ti] as Dictionary)["name"]), "part": nm, "state": "tint", "law": "cloud",
					"_with": tr}
				return track if _resolve(track).is_empty() else {}
	return {}


## What drink [param tr] of act [param act] takes: as much of what is in it as it says goes while it is out
## of sight, by a `to` on each liquid's fill, added to [param tracks], one drink after another. A stretch
## too short for a hand to get there and back is made long enough, if the act has a length of its own.
func _drunk_from(act: Dictionary, tr: Dictionary, tracks: Array) -> void:
	var w: Vector2 = tr["between"]
	if act.get("length") is float and float(act["length"]) * (w.y - w.x) < DRINK_LEAST:
		act["length"] = DRINK_LEAST / (w.y - w.x)
	var ti := _thing_named(String(tr.get("thing", "")))
	if ti < 0:
		return
	var liquid := int(Props.MATERIALS["liquid"]["code"])
	var found := false
	for wv in (things[ti] as Dictionary)["works"]:
		var wi := int(wv)
		var w_d: Dictionary = (works[wi] as Dictionary)["w"]
		var is_liquid := false
		for m in (works[wi] as Dictionary)["mats"]:
			var kd: Variant = (m as ShaderMaterial).get_shader_parameter("kind")
			if kd != null and int(kd) == liquid:
				is_liquid = true
		if not is_liquid or String(w_d.get("name", "")).is_empty():
			continue
		found = true
		var now: float = float(_drunk.get(wi, float((w_d.get("start", {}) as Dictionary).get("fill", 1.0))))
		_drunk[wi] = now * (1.0 - float(tr["sip"]))
		tracks.append({"thing": tr["thing"], "part": String(w_d["name"]), "law": "to", "state": "fill",
			"value": float(_drunk[wi]), "ease": "both",
			"between": Vector2(lerpf(w.x, w.y, DRINK_UP + 0.03), lerpf(w.x, w.y, 1.0 - DRINK_UP - 0.03))})
	if not found:
		notes.append("%s: \"%s\" has no liquid with a `name` in it: it is drunk from, and nothing goes down"
			% [String(act["name"]), String(tr.get("thing", ""))])


## Where [param track]'s law acts, found on the table: its `_ch` (a channel - `w3:angle`, `t1:pose`...) - "" when
## found, else why not. A sprinkle has none: the physics lets its grains fall.
func _resolve(track: Dictionary) -> String:
	var law := String(track["law"])
	if law == "assemble":
		# its steps are the assembly's, on no channel of the work's
		if assembly == null:
			return "this table has no `assembly` for it to work on"
		return ""
	# ...every place and surface it names found, or none of the track kept ([method _names_why])
	var unnamed := _names_why(track)
	if not unnamed.is_empty():
		return unnamed
	if law == "sprinkle":
		# grains let fall from a point: the physics' ([TablePhysics]), on no channel of the work's
		if not String(track.get("thing", "")).is_empty() and _thing_named(String(track["thing"])) < 0:
			return "no thing in the set is called \"%s\"" % String(track["thing"])
		if not track.has("at") and String(track.get("thing", "")).is_empty():
			return "a sprinkle names neither a thing nor where it falls from (`at`)"
		return ""
	var ti := _thing_named(String(track["thing"]))
	if ti < 0:
		return "no thing in the set is called \"%s\"" % String(track["thing"])
	var part := String(track.get("part", ""))
	var pose := law in ["circle", "aim", "carry", "pour", "dip", "drink", "paint", "pen", "point"] \
		or (law == "path" and _path_moves(track))
	if pose and part.is_empty() and assembly != null and assembly.holds_stock(String((things[ti] as Dictionary)["name"])):
		return "\"%s\" holds the assembly's pieces, which are not its parts: it stays where it stands" % String(track["thing"])
	var state := String(track.get("state", ""))
	if part.is_empty():
		if not pose:
			# a state with no part: every part of the thing that can take it
			return "a %s names no part of \"%s\" - name one (its parts: %s)" % [law, String(track["thing"]), _part_names(ti)]
		if bool((things[ti] as Dictionary)["lit"]):
			return "\"%s\" holds a flame, which stays where it was lit: it is never moved whole" % String(track["thing"])
		track["_ch"] = "t%d:pose" % ti
		track["_ti"] = ti
		return _painted(track)
	var found := _part_of(ti, part)
	var wi := int(found["wi"])
	var gi := int(found["gi"])
	if wi < 0:
		return "\"%s\" has no part called \"%s\" that works (its working parts: %s)" \
			% [String(track["thing"]), part, _part_names(ti)]
	var kind := String((works[wi] as Dictionary)["kind"])
	track["_wi"] = wi
	if gi >= 0:
		track["_copies"] = ((groups[gi] as Dictionary)["members"] as Array).slice(1)
	if law == "write" and not ((works[wi] as Dictionary)["w"] as Dictionary).has("sheet"):
		track.erase("_copies")
		return "\"%s\" of \"%s\" is not a sheet: only a sheet (a slip, a label, a page) is written on" \
			% [part, String(track["thing"])]
	# A loose thing's size is its own: ground, it breaks, never shrinks with `grow` while the pestle goes round over it
	if state == "grow" and bool(((works[wi] as Dictionary)["w"] as Dictionary).get("loose", false)):
		track.erase("_copies")
		return ("\"%s\" of \"%s\" is loose: its size is its own, never grown or shrunk - to grind it, bring a tool's point down " +
			"onto it, pressed into what holds it (an `aim` whose point `press`es the mortar, going round over it), and it breaks " +
			"into pieces and powder by itself") % [part, String(track["thing"])]
	if not state.is_empty():
		track["_ch"] = "w%d:%s" % [wi, state]
		return ""
	if pose:
		if kind != "free":
			track.erase("_copies")
			return "\"%s\" of \"%s\" is %s, not free: it cannot be carried, aimed or circled (move the whole thing, or give the part a free joint)" % [part, String(track["thing"]), "a " + kind if not kind.is_empty() else "not jointed"]
		if gi >= 0:
			track.erase("_copies")
			track["_ch"] = "g%d:pose" % gi
			track["_gi"] = gi
		else:
			track["_ch"] = "w%d:pose" % wi
		return _painted(track)
	match kind:
		"hinge":
			track["_ch"] = "w%d:angle" % wi
		"slide":
			track["_ch"] = "w%d:offset" % wi
		_:
			return "\"%s\" of \"%s\" has no hinge or slide for a %s to turn, and the track names no `state`" \
				% [part, String(track["thing"]), law]
	return ""


## A paint track [param track] found on what it paints ([method TablePaint.resolve]) - "" for any other law.
func _painted(track: Dictionary) -> String:
	if String(track["law"]) != "paint":
		return ""
	if String(track.get("_ch", "")).begins_with("g"):
		return "a part's copies paint nothing together: name one (\"%s 1\")" % String(track.get("part", ""))
	return _painter().resolve(track)


## The table's painting, made when first asked ([TablePaint]).
func _painter() -> TablePaint:
	if paint == null:
		paint = TablePaint.new(self)
		join(paint)
	return paint


## The painter made for a paint or cloud track before anything painted was taken, and the pourer for a pour or a dip, the first
## time a track asks ([method Work._member_made_for]).
func _member_made_for(law: String) -> WorkMember:
	if TablePaint.WORK_LAWS.has(law):
		return _painter()
	if TablePours.WORK_LAWS.has(law):
		if pourer == null:
			pourer = TablePours.new(self)
			join(pourer)
		return pourer
	return null


## What is in things outrun: whether a live show at [param t] is past the last frame [member physics]
## has baked and the work has held loose work [param wi] since that frame - then it is where the work has
## it, never where the bake last saw it. A live reading's bake can fall behind the reading, and a plan
## changed as its words arrive is baked again from the change.
func _outran(wi: int, t: float) -> bool:
	return _outran_ch(["w%d:pose" % wi, "g%d:pose" % int(_group_of.get(wi, -1))], t)


## ...of whatever channels [param chans] move: a part's, its group's, a whole thing's.
func _outran_ch(chans: Array, t: float) -> bool:
	var baked := physics.baked_to()
	if t <= baked:
		return false
	for ch in chans:
		for e in _chan.get(ch, []):
			if float((e as Dictionary)["s1"]) >= baked and float((e as Dictionary)["s0"]) <= t:
				return true
	return false


# --- where things are ---------------------------------------------------------------------------------


## Why place [param s] ([method place_of]: a spot, or a point by name) names nothing on the table: its thing, its part or its
## point missing - "" where it names one.
func _place_why(s: String) -> String:
	if spot(s.strip_edges().to_lower()) != null:
		return ""
	var at := s.rfind(".")
	if at < 0:
		return "\"%s\" names no point - write \"thing.point\", or \"thing/part.point\" for a part's own" % s
	var found := _named(s.substr(0, at))
	if found.has("why"):
		return String(found["why"])
	var pt := s.substr(at + 1).strip_edges().to_lower()
	var pw := int(found["wi"])
	var names := PackedStringArray()
	for wi in ([pw] if pw >= 0 else (things[int(found["ti"])] as Dictionary)["works"]):
		for k in (((works[wi] as Dictionary)["w"] as Dictionary).get("points", {}) as Dictionary):
			if String(k).to_lower() == pt:
				return ""
			if not names.has(String(k)):
				names.append(String(k))
	if pt in ["top", "middle", "base"]:
		return ""
	names.append_array(["top", "middle", "base"])
	return "\"%s\" has no point called \"%s\" (its points: %s)" % [s.substr(0, at).strip_edges(), pt, ", ".join(names)]


## Why what a law's names on the table ([param track]'s `around`, `at`, `to` and `press`, its `tip`'s and `grip`'s) name nothing
## there - "" where every one is found. A name not found is never left out by itself: the track is refused and `act` says why, so
## a `press` is never found while the `around` it goes round falls back to where the tool stood.
func _names_why(track: Dictionary) -> String:
	var law := String(track.get("law", ""))
	var ends: Array = []
	var keys: Array = []
	match law:
		"circle":
			ends = [track]
			keys = ["around"]
		"aim":
			ends = [track.get("tip"), track.get("grip")]
			keys = ["around", "at"]
		"carry":
			ends = [track]
			keys = ["to"]
		"sprinkle":
			ends = [track]
			keys = ["at"]
	for k in ends.size():
		if not (ends[k] is Dictionary):
			continue
		var end: Dictionary = ends[k]
		var whose := ("its %s's " % ["tip", "grip"][k]) if law == "aim" else "its "
		for key in keys:
			if end.get(key) is String:
				var why := _place_why(String(end[key]))
				if not why.is_empty():
					return "%s`%s` - %s" % [whose, key, why]
		if end.get("press") is String:
			var found := _named(String(end["press"]))
			if found.has("why"):
				return "%s`press` - %s" % [whose, String(found["why"])]
	return ""


## A named spot ([method Work.spot]): the work's spot ([method work_spot]) for `work`.
func spot(name: String) -> Variant:
	return work_spot() if Motions.SPOTS.has(name) else null


## The table's own let go ([method Work._clear_own]): its node, and the members it holds (each lets go of its own).
func _clear_own() -> void:
	if _root != null and is_instance_valid(_root):
		_root.queue_free()
	_root = null
	physics = null
	assembly = null
	assembly_spec = {}
	game = null
	game_spec = {}
	assembly_notes = PackedStringArray()
	_drawn_of = {}
	_spot = Vector3.INF


## A thing taken ([method Work._took_own]): the painter made where it has skins and the physics at the first, each a member that
## takes what is its own.
func _took_own(ti: int, t: Dictionary, b: Dictionary, node: Node3D, first: int) -> void:
	if not (b.get("skins", []) as Array).is_empty():
		_painter()
	if physics == null:
		physics = TablePhysics.new()
		physics.work = self
		join(physics)


## Before the acts are taken ([method Work._build_first]): the work's own node, the set as Work takes it (its space, where its
## centimeters are measured from, the eye, the seed), and what is built and the game made - each a member, after the physics,
## which lays every loose thing out of what it was built in before the rest stand ([method TablePhysics.lay_loose],
## [TableAssembly], [TableGame]).
func _build_first(sound: Dictionary) -> void:
	_root = Node3D.new()
	_root.name = "Work"
	format._root3.add_child(_root)
	set_root = format._root3
	set_origin = Vector3(Tables.ORIGIN.x, 0.0, Tables.ORIGIN.y)
	eye = format._plan.cam_base
	eye_fov = format._plan.fov
	seed = format._plan.seed_value
	if air == null:
		air = TableAir.new(self)
	join(air)
	if not assembly_spec.is_empty():
		assembly = TableAssembly.new(self, assembly_spec)
		join(assembly)
	if not game_spec.is_empty():
		game = TableGame.new(self, game_spec, game_dir, game_seed)
		join(game)


## Built ([method Work._built_own]): the work's spot found (the physics, a member, built from it all after).
func _built_own() -> void:
	work_spot()


## The beat a reading's action begins ([method Work._beat_of]): the deck's moves the intro, a card's work its card's, the spread
## the close.
func _beat_of(a: Dictionary) -> String:
	var kind := String(a["kind"])
	if not TableActions.source_of(kind).is_empty():
		return "intro"
	if kind == "work":
		return str(int(a.get("card", 0)))
	if kind == "spread":
		return "close"
	return ""


## An act that paints: one hand paints one thing at a time, and a paint act is never hurried far ([constant TablePaint.LEAST]).
func _hand_alone(a: Dictionary) -> bool:
	return _paints(a)


## How long a hand rests a thing it laid down, as the show's tuning has it ([method Work._laid_rest]).
func _laid_rest() -> float:
	return TableTune.value(tune, "laid_rest")


## The table's own after the things are posed ([method Work._tick_after]): the cloths' shades, what follows show time, and where
## each part first stood (the liquids, the plumes, the cues' air and the paint are their members').
func _tick_after(t: float) -> void:
	_tick_shades()
	if _first_drawn.is_empty():
		for wi in works.size():
			_first_drawn[wi] = _world_of((works[wi] as Dictionary)["node"])


## The work's spot ([method TablePlan.work_spot]): the middle of the picture, clear of the cards' places
## and of everything standing on the table - where a thing is brought to be worked. Found once.
func work_spot() -> Vector3:
	if _spot != Vector3.INF:
		return _spot
	var feet: Array = []
	for ti in things.size():
		var th: Dictionary = things[ti]
		var b: AABB = _world_rest_thing(ti) * (th["box"] as AABB)
		feet.append(Rect2(b.position.x, b.position.z, b.size.x, b.size.z))
	_spot = format._plan.work_spot(format._top_o, feet)
	return _spot


# --- when each act runs ---------------------------------------------------------------------------


## Whether act [param a] paints ([TablePaint]).
static func _paints(a: Dictionary) -> bool:
	for t in a.get("tracks", []):
		if String((t as Dictionary).get("law", "")) == "paint":
			return true
	return false


## How far into a rehearsal (its [param times], [method rehearse]) a check of acts [param names] bakes what is in things
## ([method TablePhysics.report]): the end of the last of them and what it set falling - 0 for none.
func checks_reach(times: Dictionary, names: Array) -> float:
	var t := 0.0
	for nm in names:
		if times.has(String(nm)):
			t = maxf(t, float((times[String(nm)] as Array)[1]) + TablePhysics.REPORT_AFTER)
	return t


## Held up between its moves: how much of a hand's unsteadiness ([method Hands.drift]) a thing or part has
## at [param t], the move [param e] on channel [param ch] having left it where it touches nothing - a
## pestle lifted out of its mortar and held aside, a vial held over a pot - coming on as the move ends
## and dying away before [param next] begins, so a move still begins where it was sent. None for what
## was set `down` or rests on or against anything, or what the physics holds (a loose thing let go
## falls), and none in the twin the physics bakes by (it touches nothing, so nothing it meets would
## tell). The bake holds a rigid part so too, swaying alike ([method TablePhysics._held_aloft]).
func _held_up(ch: String, e: Dictionary, next: Dictionary, t: float) -> float:
	if physics == null or _steady or bool((e["track"] as Dictionary).get("down", false)):
		return 0.0
	var key := ch + str(((e["end"] as Transform3D).origin * 1000.0).round())
	if not _aloft_of.has(key):
		# its touching found where nothing drifts - nor asks again while it is found
		_aloft_of[key] = false
		_steady = true
		_aloft_of[key] = _aloft(ch, e["end"], float(e["s1"]))
		_steady = false
	if not bool(_aloft_of[key]):
		return 0.0
	var up := smoothstep(0.0, HOLD_IN, t - float(e["s1"]))
	if not next.is_empty():
		up *= smoothstep(0.0, HOLD_IN, float(next["s0"]) - t)
	return up


## Whether channel [param ch]'s thing or part, posed [param x] at show time [param T], touches nothing:
## no point of its own surface within [constant TOUCHING] of the table's top or of any solid but its own,
## where each is then. Its surface, never its box: a round lid set on its crock has its box's corners out
## in the air past the rim.
func _aloft(ch: String, x: Transform3D, T: float) -> bool:
	var own_t := -1
	var own_w := -1
	var idx := int(ch.substr(1, ch.find(":") - 1))
	if ch.begins_with("t"):
		own_t = idx
	elif ch.begins_with("w"):
		own_w = idx
		if bool(((works[idx] as Dictionary)["w"] as Dictionary).get("loose", false)):
			return false
	else:
		return false
	# its own solids' surfaces where it is posed: the node a solid hangs from carried as the channel's node is
	var rest: Transform3D = _rest.get(ch, Transform3D.IDENTITY)
	var moved := x * rest.affine_inverse()
	var pts: Array = []
	var span := AABB()
	for sd in _solids_ref:
		var d: Dictionary = sd
		if not d.has("field") or not (int(d["thing"]) == own_t or (own_w >= 0 and _within(int(d["wi"]), own_w) == 1)):
			continue
		var pose: Transform3D = moved \
			* (_thing_world(int(d["oi"]), NAN) if String(d["owner"]) == "t" else _work_world(int(d["oi"]), NAN)) \
			* (d["local"] as Transform3D)
		for q in (d["field"] as ShapeField).surface_points():
			var p := pose * (q as Vector3)
			if p.y < TOUCHING:
				return false
			span = AABB(p, Vector3.ZERO) if pts.is_empty() else span.expand(p)
			pts.append(p)
	if pts.is_empty():
		return false
	for sd in _solids_ref:
		var d: Dictionary = sd
		if int(d["thing"]) == own_t or (own_w >= 0 and _within(int(d["wi"]), own_w) != 0) or not d.has("field"):
			continue
		var pose: Transform3D = (_thing_world(int(d["oi"]), T) if String(d["owner"]) == "t" else _work_world(int(d["oi"]), T)) \
			* (d["local"] as Transform3D)
		if not (pose * (d["box"] as AABB)).grow(TOUCHING).intersects(span):
			continue
		var inv := pose.affine_inverse()
		for p in pts:
			if (d["field"] as ShapeField).sample(inv * (p as Vector3)).x < TOUCHING:
				return false
	return true


## The mouth of what a pour names ([param into]: a thing, a part - "vial 1" or "rack/vial 1" - or a point
## "thing.point") at show time [param T]: `{at: the middle of its rim (the table's space), r: its radius
## (meters)}` - a point's, 1 cm across - or empty, naming nothing on the table.
func _mouth_of(into: String, T: float) -> Dictionary:
	var name := into.strip_edges()
	if name.is_empty():
		return {}
	var wi := _work_named(name)
	var ti := -1
	if wi < 0:
		var low := name.to_lower()
		for k in works.size():
			if _part_label(k).to_lower() == low or String((works[k] as Dictionary)["name"]).to_lower() == low:
				wi = k
				break
	if wi < 0:
		ti = _thing_named(name)
	if wi < 0 and ti < 0:
		if name.contains("."):
			var p := place_of(name, Vector3.INF, T)
			return {"at": p, "r": 0.01} if p != Vector3.INF else {}
		return {}
	# ...its inside's rim where it is now: of the part, or of the thing's biggest inside
	var best := -1.0
	var out := {}
	for L in _liquids_ref:
		var sd: Dictionary = _solids_ref[int((L as Dictionary)["solid"])]
		var mine := _within(int(sd["wi"]), wi) == 1 if wi >= 0 else int(sd["thing"]) == ti
		if not mine or float((L as Dictionary)["full_v"]) <= best:
			continue
		best = float((L as Dictionary)["full_v"])
		var vs: Vessel = (L as Dictionary)["vessel"]
		var xf: Transform3D = (_thing_world(int(sd["oi"]), T) if String(sd["owner"]) == "t" else _work_world(int(sd["oi"]), T)) \
			* (sd["local"] as Transform3D)
		var mid := Vector3.ZERO
		var top := -INF
		for q in vs.rim:
			var p := xf * q
			mid += p
			top = maxf(top, p.y)
		mid /= float(maxi(vs.rim.size(), 1))
		var rad := 0.0
		for q in vs.rim:
			rad = maxf(rad, Vector2((xf * q).x - mid.x, (xf * q).z - mid.z).length())
		out = {"at": Vector3(mid.x, top, mid.z), "r": rad}
	if out.is_empty():
		var p := place_of((String((things[ti] as Dictionary)["name"]) if ti >= 0
			else String((things[int((works[wi] as Dictionary)["thing"])] as Dictionary)["name"])) + ".top", Vector3.INF, T)
		return {"at": p, "r": 0.01} if p != Vector3.INF else {}
	return out


# --- posing ---------------------------------------------------------------------------------------


## Every part drawn off where it first stood at [param t], and how it is posed: whether an act holds it
## then, what the bake has it as (a rigid body's held, asleep, host and touch; a loose thing's), and the
## bake's pose against the work's - a feedback capture's record of what the live viewer drew. Each row
## says the table's own clock (`now`): after a scrub it is neither the report's `time` nor the rail's.
func drawn_report(t: float) -> Array:
	var out: Array = []
	for wi in _first_drawn:
		var wk: Dictionary = works[wi]
		var x := _world_of(wk["node"])
		var x0: Transform3D = _first_drawn[wi]
		var d := x.origin.distance_to(x0.origin)
		var turn := rad_to_deg(Quaternion(x0.basis.orthonormalized()).angle_to(Quaternion(x.basis.orthonormalized())))
		if d < 0.005 and turn < 3.0:
			continue
		var ch := "w%d:pose" % wi
		var acting := false
		for e in _chan.get(ch, []):
			acting = acting or (float((e as Dictionary)["s0"]) <= t and float((e as Dictionary)["s1"]) >= t)
		var r := {"part": String(wk["name"]), "thing": String((things[int(wk["thing"])] as Dictionary)["name"]),
			"kind": String(wk["kind"]),
			"moved_cm": snappedf(d * 100.0, 0.1), "turned_deg": snappedf(turn, 0.1), "act_now": acting, "outran": _outran(wi, t),
			"planned": _planned, "now": snappedf(t, 0.01)}
		if physics != null:
			r["baked_to"] = physics.baked_to()
			if physics._rigid_of.has(wi):
				var bi := int(physics._rigid_of[wi])
				# ...the body itself only where the bake runs on this thread: a live bake's own is being written as this reads it,
				# and its frame says what a picture can - how far it was off its hand, and what held it back
				if physics._sync:
					var b: Dictionary = physics.rigid.bodies[bi]
					var hs := int(b["host"])
					var tc := int(b["touch"])
					r["body"] = {"held": b["held"] != null, "asleep": bool(b["asleep"]), "host": physics._solid_label(hs) if hs
						>= 0 else str(hs),
						"touch": physics._solid_label(tc) if tc >= 0 else str(tc)}
				else:
					var fr: Variant = physics.frame_at(t)
					if fr != null:
						var by := physics.held_by(fr as Dictionary, bi)
						r["body"] = {"off_hand_cm": snappedf(physics.held_off(fr as Dictionary, bi) * 100.0, 0.1),
							"held_back_by": physics._solid_label(by) if by >= 0 else ""}
			r["loose"] = physics._loose_of.has(wi)
			var bp: Variant = physics.pose_of(wi, t)
			if bp != null:
				r["bake_off_work_cm"] = snappedf((bp as Transform3D).origin.distance_to(_work_world(wi, t).origin) * 100.0, 0.1)
		out.append(r)
	# ...and each liquid that holds other than it began with, as the bake has it
	if physics != null:
		var now: Variant = physics.frame_at(t)
		var began: Variant = physics.frame_at(0.0)
		if now is Dictionary and began is Dictionary:
			var lq: PackedFloat32Array = (now as Dictionary)["liq"]
			var lq0: PackedFloat32Array = (began as Dictionary)["liq"]
			for li in physics.liquids.size():
				if li * 16 + 8 < lq.size() and li * 16 < lq0.size() and absf(lq[li * 16] - lq0[li * 16]) > 1e-6:
					out.append({"liquid": physics._liquid_label(li), "ml": snappedf(lq[li * 16] * 1e6, 0.1),
						"began_ml": snappedf(lq0[li * 16] * 1e6, 0.1),
						"surface_cm": snappedf(lq[li * 16 + 5] * 100.0, 0.01),
							"pouring_ml_s": snappedf(lq[li * 16 + 8] * 1e6, 0.1), "baked_to": physics.baked_to(),
							"now": snappedf(t, 0.01)})
	return out


## Each thing's shade on the cloth where the thing is now: gone while it is lifted or tipped, under it
## where it is set down - a thing moved whole, or one whose moving part is most of it seen from above (a
## pestle that is its own thing; a mortar's pestle leaves the mortar's shade alone). The one place the
## work reads back what it posed: the shade follows the pose, never the other way.
func _tick_shades() -> void:
	for ti in things.size():
		var th: Dictionary = things[ti]
		var shades: Array = th["shades"]
		if shades.is_empty():
			continue
		var rest := _world_rest_thing(ti)
		var now := _world_of(th["node"])
		var box: AABB = th["box"]
		var area := maxf(box.size.x * box.size.z, 1e-8)
		var probe := box.get_center()
		# A free part that is most of the thing carries the shade as the thing would
		for wi in th["works"]:
			var wk: Dictionary = works[wi]
			if String(wk["kind"]) != "free" or not _part_moves(int(wi)):
				continue
			var wb: AABB = (wk["w"] as Dictionary)["box"]
			if wb.size.x * wb.size.z >= area * SHADE_SHARE:
				now = _world_of(wk["node"])
				rest = _parent_world(wk["node"])
				probe = wb.get_center()
		var p0 := rest * Vector3(probe.x, box.position.y, probe.z)
		var p1 := now * Vector3(probe.x, box.position.y, probe.z)
		var up := (now.basis * Vector3.UP).normalized()
		var shown := p1.y - p0.y < SHADE_LIFT and up.angle_to((rest.basis * Vector3.UP).normalized()) < SHADE_TIP
		var moved := now * rest.affine_inverse()
		var yaw := atan2(moved.basis.z.x, moved.basis.z.z)
		var flat := Transform3D(Basis(Vector3.UP, yaw), Vector3(moved.origin.x, 0.0, moved.origin.z))
		for sh in shades:
			var n: Node3D = (sh as Dictionary)["node"]
			if not is_instance_valid(n):
				continue
			n.visible = shown
			n.transform = flat * ((sh as Dictionary)["xf"] as Transform3D)


## Whether work [param wi] is of a material a blade cuts ([constant TablePhysics.CUTS]).
func _cuttable(wi: int) -> bool:
	var mats: Array = (works[wi] as Dictionary)["mats"]
	if mats.is_empty() or (mats[0] as ShaderMaterial).get_shader_parameter("kind") == null:
		return false
	var code := int((mats[0] as ShaderMaterial).get_shader_parameter("kind"))
	for k in TablePhysics.CUTS:
		if int((Props.MATERIALS[k] as Dictionary)["code"]) == code:
			return true
	return false


## Whether loose work [param wi] is of matter that breaks under a pressing tool ([constant Props.MATERIALS]' `strength`).
func _brittle(wi: int) -> bool:
	var mats: Array = (works[wi] as Dictionary)["mats"]
	if mats.is_empty() or (mats[0] as ShaderMaterial).get_shader_parameter("kind") == null:
		return false
	var code := int((mats[0] as ShaderMaterial).get_shader_parameter("kind"))
	for k in Props.MATERIALS:
		if int((Props.MATERIALS[k] as Dictionary)["code"]) == code:
			return float((Props.MATERIALS[k] as Dictionary)["strength"]) > 0.0
	return false


# --- what the work sounds like ([WorkSounds]) ----------------------------------------------------------


## What boils at show time [param t] ([constant Motions.STATES] `boil`): `[{wi, boil, at (its surface's middle, the
## table's space), size (meters across)}]` - those boiling at all.
func boiling(t: float) -> Array:
	var out: Array = []
	for wi in works.size():
		var ch := "w%d:boil" % wi
		if not _chan.has(ch) and not _runs_of.has(ch) and float(_rest.get(ch, 0.0)) <= 0.0:
			continue
		var b := float(value(ch, t))
		if b <= BOIL_HEARD:
			continue
		var box: AABB = ((works[wi] as Dictionary)["w"] as Dictionary).get("box", AABB())
		var top := _work_world(wi, t) * Vector3(box.get_center().x, box.end.y, box.get_center().z)
		out.append({"wi": wi, "boil": b, "at": top, "size": maxf(box.size.x, box.size.z)})
	return out


# --- telling the agents -----------------------------------------------------------------------------

## The table's working parts in words, for the puppeteer ([PuppeteerTools]): each thing, whether it may be
## moved whole, and its named parts - their joints, points, states and what they run and emit.
func parts_report() -> String:
	var lines := PackedStringArray()
	var spot := work_spot()
	lines.append("THE WORK'S SPOT, \"work\" in any place a law takes (`to`, `around`, `at`): [%.0f, 0, %.0f] cm - %s." % [
		(spot.x - Tables.ORIGIN.x) * 100.0, (spot.z - Tables.ORIGIN.y) * 100.0, String(Motions.SPOTS["work"])])
	for ti in things.size():
		var th: Dictionary = things[ti]
		var box: AABB = _world_rest_thing(ti) * (th["box"] as AABB)
		var mid := box.get_center()
		lines.append("- \"%s\": stands at [%.0f, %.0f] cm, %.0f x %.0f x %.0f cm%s" % [String(th["name"]),
			(mid.x - Tables.ORIGIN.x) * 100.0, (mid.z - Tables.ORIGIN.y) * 100.0, box.size.x * 100.0, box.size.y * 100.0,
				box.size.z * 100.0,
			" - it holds a flame and is never moved whole" if bool(th["lit"]) else ""])
		if not _grippable(ti):
			lines.append("    COLLECTION, with no fixed carrier: name the individual part you need in each move. A whole-collection move takes one trip per part, in sequence.")
		for wi in th["works"]:
			var gi := int(_group_of.get(wi, -1))
			var members: Array = (groups[gi] as Dictionary)["members"] if gi >= 0 else []
			if gi >= 0 and int(members[0]) != int(wi):
				continue
			var wk: Dictionary = works[wi]
			var w: Dictionary = wk["w"]
			var bits := PackedStringArray()
			# A part with copies: worked as one by its name, a copy alone by its number - each where it is now
			if gi >= 0:
				var nm0 := String(wk["name"])
				var at := PackedStringArray()
				for k in mini(members.size(), 8):
					var mk: Dictionary = works[int(members[k])]
					var c := _work_world(int(members[k]), NAN) \
						* (((mk["w"] as Dictionary).get("box", AABB()) as AABB).get_center())
					at.append("%d [%.1f, %.1f, %.1f]"
						% [k + 1, (c.x - Tables.ORIGIN.x) * 100.0, c.y * 100.0, (c.z - Tables.ORIGIN.y) * 100.0])
				bits.append("%d copies - \"%s\" works them all as one, \"%s 1\" to \"%s %d\" one alone; each copy's middle: %s%s"
					% [members.size(), nm0, nm0, nm0, members.size(),
					", ".join(at), ", ..." if members.size() > 8 else ""])
			if not String(wk["kind"]).is_empty():
				var jt: Dictionary = w["joint"]
				bits.append("%s joint%s" % [String(wk["kind"]), (" range %s" % str(jt["range"])) if jt.has("range") else ""])
			var pts: Dictionary = w.get("points", {})
			if not pts.is_empty():
				var names := PackedStringArray()
				for k in pts:
					var pw := _work_world(int(wi), NAN) * (pts[k] as Vector3)
					names.append("%s [%.1f, %.1f, %.1f]"
						% [String(k), (pw.x - Tables.ORIGIN.x) * 100.0, pw.y * 100.0, (pw.z - Tables.ORIGIN.y) * 100.0])
				bits.append(("points (of copy 1) " if gi >= 0 else "points ") + ", ".join(names))
			if w.has("start"):
				bits.append("starts " + JSON.stringify(w["start"]))
			if w.has("runs"):
				bits.append("runs " + ", ".join(PackedStringArray((w["runs"] as Array).map(func(l: Dictionary) -> String: return String(l["law"])))))
			if w.has("emits"):
				bits.append("emits " + String((w["emits"] as Dictionary)["kind"]))
				var cold := Motions.steam_stops_at(w["emits"], maxf((w["box"] as AABB).size.x, (w["box"] as AABB).size.z))
				if not is_inf(cold):
					bits.append("left alone it has gone cold and stopped about %d minutes into the video" % roundi(cold / 60.0))
			if w.has("sheet"):
				bits.append("a sheet, blank: words can be written on it (`write`)")
			if bool(w.get("edge", false)):
				bits.append("a BLADE: what soft loose thing it is brought down through, it cuts")
			if bool(w.get("loose", false)) and _cuttable(wi):
				bits.append("soft: a blade cuts it")
			if bool(w.get("loose", false)) and _brittle(wi):
				bits.append("it breaks: a tool's point pressed down onto it (`press`), going round over it, grinds it to pieces and powder")
			# On its side as built: a stopper laid down in its tray would otherwise go into its vial's mouth sideways
			if String(wk["kind"]) == "free" and _rest.has("w%d:pose" % wi) \
					and (_rest["w%d:pose" % wi] as Transform3D).basis.y.normalized().angle_to(Vector3.UP) > deg_to_rad(45.0):
				# a carry's `turn` is from as it was built: the one that brings its own up to the world's
				var up := Basis(Quaternion((_rest["w%d:pose" % wi] as Transform3D).basis.y.normalized(),
					Vector3.UP)).get_euler() * (180.0 / PI)
				bits.append("lies on its side as built: a carry's `turn` [%.0f, %.0f, %.0f] stands it upright, as it was made to stand" % [up.x, up.y, up.z])
			if bool(w.get("loose", false)):
				bits.insert(0, "LOOSE")
			var nm := String(wk["name"])
			lines.append("    - %s: %s"
				% [("part \"%s\"" % nm) if not nm.is_empty() else "an unnamed part", "; ".join(bits) if not bits.is_empty()
				else "it only changes (fill, grow, tint, glow, shown)"])
		# ...and what is in it, as the physics has it
		if physics != null:
			for c in physics.contents_of(ti):
				lines.append("    - %s" % c)
	if assembly != null:
		lines.append(assembly.report())
	# What can be painted, its design element by element, and what paints ([TablePaint])
	if paint != null:
		lines.append_array(paint.report())
	return "\n".join(lines)


## What act [param name] does, in numbers, after a rehearsal ([method rehearse]): how long, how far each moving
## thing travels and how fast at the most, and anything passing through anything - a moving thing's points
## inside another thing, or through the table's top - with the moment it happens. `{text, through}`.
func check(name: String) -> Dictionary:
	var times := rehearsed()
	_planned = true
	if not times.has(name):
		_planned = false
		return {"text": "no act called \"%s\" could be played (%s)"
			% [name, "; ".join(notes) if not notes.is_empty() else "none was kept"], "through": 0}
	var span: Array = times[name]
	var t0 := float(span[0])
	var t1 := float(span[1])
	var act: Dictionary = {}
	for a in acts:
		if String((a as Dictionary)["name"]) == name:
			act = a
	# What moves in it, and the meshes that do not - a part's copies moved as one together
	var movers: Array = []          # [{nodes, label}]
	for tr in act["tracks"]:
		var ch := String((tr as Dictionary).get("_ch", ""))
		if not ch.ends_with(":pose"):
			continue
		if ch.begins_with("t"):
			var ti := int((tr as Dictionary)["_ti"])
			movers.append({"nodes": [(things[ti] as Dictionary)["node"]], "label": String((things[ti] as Dictionary)["name"]),
				"rest": _world_rest_thing(ti),
				"slot": _world_rest_thing(ti) * ((things[ti] as Dictionary)["box"] as AABB)})
			continue
		var wi := int((tr as Dictionary)["_wi"])
		var of := String((things[(works[wi] as Dictionary)["thing"]] as Dictionary)["name"])
		if ch.begins_with("g"):
			var g: Dictionary = groups[int((tr as Dictionary)["_gi"])]
			var nodes: Array = (g["members"] as Array).map(func(m: int) -> Node3D: return (works[m] as Dictionary)["node"])
			var slot := AABB()
			for k in (g["members"] as Array).size():
				var mk := int((g["members"] as Array)[k])
				var b: AABB = (_rest["w%d:pose" % mk] as Transform3D) \
					* (((works[mk] as Dictionary)["w"] as Dictionary).get("box", AABB()) as AABB)
				slot = b if k == 0 else slot.merge(b)
			movers.append({"nodes": nodes, "label": "%s's %s (all %d, as one)" % [of, String(g["name"]), nodes.size()],
				"rest": _rest["w%d:pose" % int((g["members"] as Array)[0])], "slot": slot})
		else:
			movers.append({"nodes": [(works[wi] as Dictionary)["node"]], "label": "%s's %s" % [of, _part_label(wi)],
				"rest": _rest["w%d:pose" % wi],
				"slot": (_rest["w%d:pose" % wi] as Transform3D)
					* (((works[wi] as Dictionary)["w"] as Dictionary).get("box", AABB()) as AABB)})
	var lines := PackedStringArray()
	lines.append("\"%s\" (beat %s) runs %.1f s%s."
		% [name, String(act["beat"]), t1 - t0, " here (\"under\": as long as its words leave it)" if bool(act["under"]) else ""])
	# ...and what it paints, and what no act paints yet ([TablePaint])
	if paint != null:
		lines.append_array(paint.said(act, t0, t1))
		var left := paint.unpainted()
		if not left.is_empty() and paint.said(act, t0, t1).size() > 0:
			lines.append("No act lays these elements yet: %s." % ", ".join(Array(left).map(func(x: String) -> String: return "\"%s\"" % x)))
	# ...and each pour it makes, judged by where what it poured went
	var pours: Array = []
	if physics != null:
		for tr in act["tracks"]:
			var td: Dictionary = tr
			if String(td.get("law", "")) != "pour" or not (td.has("_ti") or td.has("_wi")):
				continue
			pours.append({"label": String((things[int(td["_ti"])] as Dictionary)["name"]) if td.has("_ti")
				else _part_label(int(td["_wi"])),
				"from": physics.solids_of_mover(int(td.get("_ti", -1)), int(td.get("_wi", -1))),
					"into": String(td.get("into", ""))})
	var physics_said := physics.report(t0, t1, pours) if physics != null else PackedStringArray()
	if movers.is_empty():
		if assembly != null and TableAssembly._has_ops(act):
			lines.append_array(assembly.log.report_of(name))
		else:
			lines.append("Nothing in it moves from its place: it changes what things are (their fill, size, color, glow).")
		lines.append_array(physics_said)
		tick(t1)
		_planned = false
		return {"text": "\n".join(lines), "through": 0}
	var still := TriangleMesh.new()
	var faces := PackedVector3Array()
	var by_thing: Array = []     # each thing's faces, as they stand: a painting tool's own `still` leaves out what it goes into
	tick(t0)
	for th in things:
		var tf := PackedVector3Array()
		for m in (th as Dictionary)["meshes"]:
			var mi := m as MeshInstance3D
			if mi == null or mi.mesh == null:
				continue
			var under_mover := false
			for mv in movers:
				for n in mv["nodes"]:
					if n == mi or (n as Node).is_ancestor_of(mi):
						under_mover = true
			if under_mover or not mi.visible or _is_soft(mi):
				continue
			var xf := _world_of(mi)
			for q in mi.mesh.get_faces():
				tf.append(xf * q)
		by_thing.append(tf)
		faces.append_array(tf)
	if not faces.is_empty():
		still = _ray_mesh(faces)
	var through := 0
	for mv in movers:
		var node: Node3D = (mv["nodes"] as Array)[0]
		var pts := PackedVector3Array()
		var owners: Array = []
		var meshes: Array = []
		# ...never what lies loose in it or stands free in it: a part of its own body (a dish's stone, a jar's cork, a mortar's
		# pestle) goes where the physics takes it, never where the hand does, so it is not counted with the dish
		var apart: Array = []
		for n in mv["nodes"]:
			for wj in works.size():
				var wn: Node = (works[wj] as Dictionary)["node"]
				if wn != n and (n as Node).is_ancestor_of(wn) and (String((works[wj] as Dictionary)["kind"]) == "free" \
						or bool(((works[wj] as Dictionary)["w"] as Dictionary).get("loose", false))):
					apart.append(wn)
		for n in mv["nodes"]:
			if n is MeshInstance3D:
				meshes.append(n)
			for c in (n as Node).find_children("*", "MeshInstance3D", true, false):
				var free_of := false
				for a in apart:
					free_of = free_of or a == c or (a as Node).is_ancestor_of(c)
				if not free_of:
					meshes.append(c)
		var share := maxi(1, meshes.size())
		for mi in meshes:
			var m := mi as MeshInstance3D
			if m.mesh == null:
				continue
			var f := m.mesh.get_faces()
			var step := maxi(1, f.size() * share / CHECK_POINTS)
			for i in range(0, f.size(), step):
				pts.append(f[i])
				owners.append(m)
		var travel := 0.0
		var fastest := 0.0
		var last := Vector3.INF
		var first_hit := ""
		var hits := 0
		var below := 0
		# A part that starts seated in something - a vial in its rack, a ladle in its pot, a stopper in its
		# bottle, as the set dresser built it or an earlier act left it - may come out of it: a point inside
		# something as the act begins is not counted until it has once come out, and after that going in
		# anywhere is.
		var seated := PackedByteArray()
		seated.resize(pts.size())
		var seated_n := 0
		# A tool pressed onto a thing meets it, never passes through it: a pestle's head ground round a mortar's
		# floor touches its sloping wall as it goes
		var pressed := _pressed_by(act, mv)
		# ...and what a painting tool goes into, it is never looked for inside at all ([method TablePaint.touches]): measured by
		# the solids' fields, a palette's cream and the cradle under a face's rim still read points "passing through" where the
		# triangles had it inside and the field did not
		var still_of := still
		var has_faces := not faces.is_empty()
		if not (pressed.get("free", []) as Array).is_empty():
			var kept := PackedVector3Array()
			for ti in by_thing.size():
				if not (pressed["free"] as Array).has(ti):
					kept.append_array(by_thing[ti])
			has_faces = not kept.is_empty()
			still_of = _ray_mesh(kept) if has_faces else TriangleMesh.new()
		for s in CHECK_STEPS + 1:
			var t := lerpf(t0, t1, float(s) / float(CHECK_STEPS))
			tick(t)
			var mid := _world_of(node).origin
			if last != Vector3.INF:
				var step := mid.distance_to(last)
				travel += step
				fastest = maxf(fastest, step / ((t1 - t0) / float(CHECK_STEPS)))
			last = mid
			# Back where it was built it is as the set dresser built it: a vial put back in its rack is home
			var now_xf := _world_of(node)
			var home_xf: Transform3D = mv["rest"]
			var home := now_xf.origin.distance_to(home_xf.origin) < HOME_NEAR \
				and Quaternion(now_xf.basis.orthonormalized()).angle_to(Quaternion(home_xf.basis.orthonormalized())) < HOME_TURN
			var slot: AABB = (mv["slot"] as AABB).grow(SLOT_GROW)
			var cache := {}
			for i in pts.size():
				var m: MeshInstance3D = owners[i]
				if not cache.has(m):
					cache[m] = _world_of(m)
				var p: Vector3 = (cache[m] as Transform3D) * pts[i]
				var in_top := p.y < -THROUGH_TOP and Tables.inside(format._top, Vector2(p.x, p.z), 0.0)
				# ...and the room it stood in as built is its own slot: going back into it is going home
				var in_thing := not in_top and has_faces and not slot.has_point(p) and _inside(still_of, p) \
					and not (not pressed.is_empty() and _pressed_into(pressed, p, t))
				if (s == 0 or home) and (in_top or in_thing):
					if seated[i] == 0 and s == 0:
						seated_n += 1
					seated[i] = 1
				if seated[i] == 1:
					if not (in_top or in_thing):
						seated[i] = 0
					continue
				if in_top:
					below += 1
					if first_hit.is_empty():
						first_hit = "through the table's top %.1f s in" % (t - t0)
				elif in_thing:
					hits += 1
					if first_hit.is_empty():
						first_hit = "inside something else %.1f s in, at [%.1f, %.1f, %.1f] cm" \
							% [t - t0, (p.x - Tables.ORIGIN.x) * 100.0, p.y * 100.0, (p.z - Tables.ORIGIN.y) * 100.0]
		through += hits + below
		lines.append("- %s travels %.0f cm, at most %.0f cm a second. %s%s"
			% [String(mv["label"]), travel * 100.0, fastest * 100.0,
			("PASSES THROUGH: %d of its points at the moments looked at - first %s. Fix it: move it clear, `press` it onto the surface, or lift it." % [hits + below, first_hit])
				if hits + below > 0 else "Nothing passes through anything.",
			(" It starts seated in something (%d of its points, as it was built or left): coming out of it is not counted."
				% seated_n) if seated_n > 0 else ""])
	lines.append_array(_sprinkles_said(act, t0, t1))
	lines.append_array(_aloft_said(act))
	lines.append_array(physics_said)
	_planned = false
	tick(t1)
	return {"text": "\n".join(lines), "through": through}


## What [param act] leaves in the air: each thing or part its last move on it leaves with its lowest
## point more than [constant ALOFT_GAP] over what is under it, standing in no vessel and set `down`
## nowhere - said, with what then happens: a hand holds a thing in the air only while its next move
## follows at once ([constant TablePhysics.HOLD_MOST]), and a live reading places a move only when its
## words come, so it is set down where it is first. A rehearsal plays the acts back to back and never
## shows it.
func _aloft_said(act: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var last := {}
	for tr in act["tracks"]:
		var ch := String((tr as Dictionary).get("_ch", ""))
		if ch.ends_with(":pose"):
			last[ch] = tr
	for ch in last:
		var tr: Dictionary = last[ch]
		if bool(tr.get("down", false)):
			continue
		var e: Dictionary = {}
		for x in _chan.get(ch, []):
			if String((x as Dictionary).get("act", "")) == String(act["name"]) and (x as Dictionary)["track"] == tr:
				e = x
		if e.is_empty() or not (e.get("end") is Transform3D):
			continue
		var end: Transform3D = e["end"]
		var T := float(e["s1"])
		var ti := int(tr.get("_ti", -1))
		var wi := int(tr.get("_wi", -1))
		var box: AABB = (things[ti] as Dictionary)["box"] if ti >= 0 \
			else (((works[wi] as Dictionary)["w"] as Dictionary).get("box", AABB()) as AABB) if wi >= 0 else AABB()
		if box.size == Vector3.ZERO:
			continue
		var pl := _probes_of(end, box)
		var top := maxf(_top_under(pl[0], ti, T, wi), 0.0)
		var gap := float(pl[1]) - top
		if gap <= ALOFT_GAP:
			continue
		# ...standing in a vessel, it leans there: a ladle left in its pot
		var low_p := end * Vector3(box.get_center().x, box.position.y, box.get_center().z)
		if _same_inside(low_p, low_p, T, wi):
			continue
		out.append("- %s ENDS IN THE AIR, %.0f cm over what is under it: a hand holds it there only if its next move follows at once (within %.0f s) - a live reading places a move only when its words come, so otherwise it is set down where it is first, and its next move takes it up from there. End the move set `down` where it rests (or in the vessel it works in), unless the next act takes it straight on." % [
			_track_label(tr), gap * 100.0, TablePhysics.HOLD_MOST])
	return out


## Each sprinkle of [param act] (run [param t0] to [param t1]) naming a thing the act moves, falling
## further than [constant PINCH_NEAR] from it at the middle of its stretch: where it falls from, and how
## far off.
func _sprinkles_said(act: Dictionary, t0: float, t1: float) -> PackedStringArray:
	var out := PackedStringArray()
	for tr in act["tracks"]:
		var d: Dictionary = tr
		if String(d["law"]) != "sprinkle" or String(d.get("thing", "")).is_empty():
			continue
		var ti := _thing_named(String(d["thing"]))
		if ti < 0:
			continue
		var w := _window(d)
		var t := lerpf(t0, t1, (w.x + w.y) * 0.5)
		# ...how far it falls from what the act moves of that thing, as it is then: the thing whole, or each moved part of it -
		# each of its solids' own boxes, in its own space (the thing's box takes in what lay across it as built: a pestle over a
		# mortar's mouth; and a field reads no further than its band)
		var at := place_of(d.get("at", ""), place_of(String(d["thing"]) + ".top", Vector3.ZERO, t), t)
		var off := INF
		var moved_any := false
		for other in act["tracks"]:
			var ch := String((other as Dictionary).get("_ch", ""))
			if not ch.ends_with(":pose"):
				continue
			var wi := int((other as Dictionary).get("_wi", -1))
			var moved: Transform3D
			if ch == "t%d:pose" % ti:
				moved = _thing_world(ti, t) * _world_rest_thing(ti).affine_inverse()
			elif wi >= 0 and int((works[wi] as Dictionary)["thing"]) == ti:
				moved = _work_world(wi, t) * (_rest["w%d:pose" % wi] as Transform3D).affine_inverse()
			else:
				continue
			moved_any = true
			if physics == null:
				continue
			for sd in _solids_ref:
				var sdd: Dictionary = sd
				if int(sdd["thing"]) != ti or (wi >= 0 and int(sdd["wi"]) != wi) or (wi < 0 and sdd.has("body")):
					continue
				var q: Vector3 = (moved * (sdd["rest"] as Transform3D)).affine_inverse() * at
				var b: AABB = sdd["box"]
				off = minf(off,
					Vector3(maxf(maxf(b.position.x - q.x, q.x - b.end.x), 0.0),
					maxf(maxf(b.position.y - q.y, q.y - b.end.y), 0.0),
					maxf(maxf(b.position.z - q.z, q.z - b.end.z), 0.0)).length())
		if not moved_any or off == INF:
			continue
		if off > PINCH_NEAR:
			out.append("- THE SPRINKLE OF %s falls from [%.1f, %.1f, %.1f] cm, %.0f cm from \"%s\" as this act holds it then: what falls out of a thing falls from it. Bring \"%s\" over where it should go and tip it there - what is in it pours by itself - or let the pinch fall from a point of it." % [
				String(d.get("material", "grains")), (at.x - Tables.ORIGIN.x) * 100.0, at.y * 100.0, (at.z - Tables.ORIGIN.y)
					* 100.0, off * 100.0,
				String(d["thing"]), String(d["thing"])])
	return out


## The things a mover [param mv] of [param act] is pressed onto (a law's `press`, its tip's or its grip's): `{tis: their
## numbers, own: the mover's own works, free: those it meets at any depth, parts: thing -> the parts of it named ("thing/part"),
## where only those are met}` - none pressed, empty.
func _pressed_by(act: Dictionary, mv: Dictionary) -> Dictionary:
	var tis: Array = []
	var own: Array = []
	var free: Array = []
	var parts := {}
	var whole := {}
	for t in act["tracks"]:
		var tr: Dictionary = t
		if not String(tr.get("_ch", "")).ends_with(":pose") or not tr.has("_wi"):
			continue
		if not (mv["nodes"] as Array).has((works[int(tr["_wi"])] as Dictionary)["node"]):
			continue
		own.append(int(tr["_wi"]))
		for end in [tr, tr.get("tip", {}), tr.get("grip", {})]:
			if end is Dictionary and (end as Dictionary).has("press"):
				var found := _named(String((end as Dictionary)["press"]))
				if found.has("why"):
					continue
				var ti := int(found["ti"])
				if not tis.has(ti):
					tis.append(ti)
				if int(found["wi"]) >= 0:
					if not parts.has(ti):
						parts[ti] = []
					(parts[ti] as Array).append(int(found["wi"]))
				else:
					whole[ti] = true
		# ...a painting tool, what it paints and the pots, water and towel it goes to ([method TablePaint.touches]) - at any
		# depth: where it goes is the paint law's, which the puppeteer cannot move clear; the law's own test holds it to the
		# surface (tests/table/paint_check.gd)
		if String(tr.get("law", "")) == "paint" and paint != null:
			for ti in paint.touches(tr):
				if not tis.has(ti):
					tis.append(ti)
				if not free.has(ti):
					free.append(ti)
	# ...a thing pressed whole somewhere is met whole
	for ti in whole:
		parts.erase(ti)
	return {} if tis.is_empty() else {"tis": tis, "own": own, "free": free, "parts": parts}


## Whether [param p] (the table's space) is no deeper than [constant PRESS_INTO] inside any of the things a tool is
## pressed onto ([param pressed], [method _pressed_by]) at show time [param t] - where it meets them - or inside one it meets
## at any depth (its `free`), the tool's own solids aside.
func _pressed_into(pressed: Dictionary, p: Vector3, t: float) -> bool:
	if physics == null:
		return false
	var parts: Dictionary = pressed.get("parts", {})
	for sd in _solids_ref:
		var d: Dictionary = sd
		if not (pressed["tis"] as Array).has(int(d["thing"])) or (pressed["own"] as Array).has(int(d["wi"])) \
			or not d.has("field"):
			continue
		# ...of a thing pressed by a part of it, that part alone
		if parts.has(int(d["thing"])) and not (pressed.get("free", []) as Array).has(int(d["thing"])) \
				and not (parts[int(d["thing"])] as Array).any(func(pw: int) -> bool: return _of_part(int(d["wi"]), pw)):
			continue
		var pose: Transform3D = (_thing_world(int(d["oi"]), t) if String(d["owner"]) == "t" else _work_world(int(d["oi"]), t)) \
			* (d["local"] as Transform3D)
		if not (pose * (d["box"] as AABB)).grow(PRESS_INTO).has_point(p):
			continue
		var f := (d["field"] as ShapeField).sample(pose.affine_inverse() * p).x
		if f < 0.0 and (f > -PRESS_INTO or (pressed.get("free", []) as Array).has(int(d["thing"]))):
			return true
	return false
