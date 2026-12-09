extends Episode
class_name TableEpisode

## TableEpisode - one episode of a table show: an [Episode] (its folder, a file a step, each kept with its versions and record)
## whose steps are a table show's - the plan (title, spread, look), the shuffle, each drawn card's design and booklet entry and
## its printing, the pictures, a game's session, the beats and the work at the table, the reader's words and the script they make.
## Which steps there are and what each is made from are [StepGraph]'s rows, asking the predicates here ([method steps], [method
## needs]).
##
## The job folders keep every prompt exactly as sent, beside the reply - the record that the reader was never shown a card before
## it was drawn. Throwing a step away ([method invalidate]) moves it and everything made from it a version back.

const YouTube := preload("res://src/export/youtube.gd")
## The chapters the video opens and closes on when their readers name none ([method upload_notes]); no card word in the close's.
const INTRO_CHAPTER := "Intro"
const CLOSE_CHAPTER := "The close"
## What a game's session asks to have painted: a list of [method game] -> the pictures' step word.
const GAME_PICTURES := {"maps": "map", "figures": "figure", "reveals": "reveal", "pages": "page"}
## ...and a session told in sticker pages ([method composed], next/tabletop.md): each set and its other angles, each character's
## model and its other poses, each thing - painted once and laid on every page they are in, in place of whole pages and the
## figures' own pictures.
const STICKER_PICTURES := {"maps": "map", "reveals": "reveal", "sets": "set", "angles": "angle", "cast": "model", "poses": "pose",
	"things": "thing"}
## The sticker steps' words, and the folder their paintings land in before they are cut off their ground ([TableProducer]).
const STICKERS := ["model", "pose", "thing"]
const PAINTED := "painted"
## A page of a game's book is painted beside the latest earlier pages that show something it shows ([method window_of]): at most
## this many, looked for among this many pages before it. Further back is another part of the story, and a page painted beside
## everything before it paints everything before it in (the author, 2026-11-23: "we confused the painters").
const PAGE_WINDOW := 2
const PAGE_LOOK_BACK := 4
## What comes with the face painted first (`image:face`, `face.png`): the bare surface it was painted on, where the surface lies
## in it and which one it is, and the painting as the surface wears it ([method TableProducer._make_image], [method
## TableProducer._land_face]).
const FACE_FILES := ["face_bare.png", "face.json", "face_ref.png"]

var _script_cache := {}
var _cards_stamp := "-"           # the plan and draw files the printings and waterfalls were last read from
var _printing_keys: Array = []      # per drawn card: its printing's file key, "" the deck's own
var _swept: Array = []              # per spread position: swept out in a waterfall
var _written: Array = []            # per drawn card: a written card, nothing painted for it ([method written_card])
var _height_stamp := "-"          # the table file the height map's wanting was last read from
var _height_wanted := false
var _game_cache := {}
var _dressed_stamp := ""            # the set dresser's table as last read ([method dressed]), and when its file was
var _dressed := {}
## The format the note shows it in ([method format]), for an episode with no plan yet (one begun and not made): set as it is
## opened, "" for none ("table").
var meant := ""


static func open(show_key: String, seed_value: int) -> TableEpisode:
	var e := TableEpisode.new()
	e.locate(show_key, seed_value)
	return e


## The episode kept in folder [param path] (absolute, or under user://): `<show>/<seed>`, named by the folder's own names.
static func at_dir(path: String) -> TableEpisode:
	var e := TableEpisode.new()
	e.locate_at(path)
	return e


## Every seed of [param show_key] with at least a plan, newest first: `[{seed, plan, at}]`.
static func history(show_key: String) -> Array:
	var base := ProjectSettings.globalize_path(root.path_join(show_key))
	var out: Array = []
	if not DirAccess.dir_exists_absolute(base):
		return out
	for d in DirAccess.get_directories_at(base):
		if not String(d).is_valid_int():
			continue
		var p := base.path_join(d).path_join("plan.json")
		if not FileAccess.file_exists(p):
			continue
		var j := JSON.new()
		if j.parse(FileAccess.get_file_as_string(p)) != OK or not (j.data is Dictionary):
			continue
		out.append({"seed": int(d), "plan": j.data, "at": FileAccess.get_modified_time(p)})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["at"]) > int(b["at"]))
	return out


## What the show has already made, for a later episode's agents to go somewhere else (see [TablePrompts]): every other episode of
## [param show_key] with a plan, newest first, at most [param most] - `{seed, plan, cards: [{name, meaning, writing, reversed,
## jumper, art, said}], beats: [{name, said}], things, air, furniture, light, intro, close}`: the cards it drew, what each
## pictured and what the reader said as it turned over (or, in a show that draws none, each beat's name and its words), the things
## on its table, its air, the table itself ([method Tables.summary]) and its light ([method Lights.summary]), and its first and
## last passages. What an episode has not made is empty.
static func archive(show_key: String, except: int, most := 40) -> Array:
	var out: Array = []
	for h: Variant in history(show_key):
		var s := int((h as Dictionary)["seed"])
		if s == except:
			continue
		if out.size() >= most:
			break
		var ep := open(show_key, s)
		var cards: Array = []
		var draw: Variant = ep.read_json("draw")
		var drawn: Array = []
		if draw is Dictionary and (draw as Dictionary).get("cards") is Array:
			drawn = (draw as Dictionary)["cards"]
		for i in drawn.size():
			var c: Dictionary = drawn[i] if drawn[i] is Dictionary else {}
			var design: Variant = ep.read_json("design:%d" % (i + 1))
			cards.append({"name": str(c.get("name", "")), "meaning": str(c.get("meaning", "")),
				"writing": (design as Dictionary).get("writing", {}) if design is Dictionary else {},
					"reversed": bool(c.get("reversed", false)),
				"jumper": bool(c.get("jumper", false)),
				"art": str((design as Dictionary).get("art", "")) if design is Dictionary else "",
				"said": ep.read_text("say:%d" % (i + 1))})
				# a show with no cards: each beat, and what was said in it
		var beats: Array = []
		if ep.cardless():
			var plan_d: Dictionary = (h as Dictionary)["plan"]
			var pos: Array = ((plan_d.get("spread", {}) as Dictionary).get("positions", []) as Array) \
				if plan_d.get("spread") is Dictionary else []
			for i in pos.size():
				beats.append({"name": str((pos[i] as Dictionary).get("name", "")) if pos[i] is Dictionary else "",
					"said": ep.read_text("say:%d" % (i + 1))})
		var things: Array = []
		var table: Variant = ep.read_json("table")
		if table is Dictionary and (table as Dictionary).get("things") is Array:
			for th: Variant in (table as Dictionary)["things"]:
				var name := str((th as Dictionary).get("name", "")).strip_edges() if th is Dictionary else ""
				if not name.is_empty():
					things.append(name)
				# its air, each effect as what it was: a name and its look (or its kind, for fog)
		var air: Array = []
		if table is Dictionary and (table as Dictionary).get("effects") is Array:
			for fx: Variant in (table as Dictionary)["effects"]:
				if fx is Dictionary:
					var d: Dictionary = fx
					air.append("%s (%s)"
						% [str(d.get("name", "")).strip_edges(), str(d.get("look", d.get("kind", ""))).strip_edges()])
				# the table itself, in a line - only one the set dresser built
		var furniture := ""
		if table is Dictionary and ((table as Dictionary).has("top") or (table as Dictionary).has("layers")):
			var td: Dictionary = table
			furniture = Tables.summary(Tables.sanitize(td.get("top"), td.get("layers"),
				Props.sanitize(td, [])["materials"], []))
				# its light, in a line - only one the set dresser wrote
		var light := ""
		if table is Dictionary and (table as Dictionary).get("light") is Dictionary:
			light = Lights.summary(Lights.sanitize((table as Dictionary)["light"]))
		out.append({"seed": s, "plan": (h as Dictionary)["plan"], "cards": cards, "beats": beats, "things": things, "air": air,
			"furniture": furniture,
			"light": light, "intro": ep.read_text("say:intro"), "close": ep.read_text("say:close"),
				"model": String(ep.model().get("name", ""))})
	return out


# --- files -----------------------------------------------------------------------------

## The file a step is kept in (see [method steps] for the keys).
func file_of(step: String) -> String:
	var parts := step.split(":")
	match String(parts[0]):
		"plan":
			return dir.path_join("plan.json")
				# where the author took this episode ([Direction]): the Direction card's words as the plan was first made
		"direction":
			return dir.path_join("direction.md")
		"references":
			return dir.path_join(References.EPISODE_FILE)
		"draw":
			return dir.path_join("draw.json")
		"design":
			return dir.path_join("design_%s.json" % parts[1])
		"check":
			return dir.path_join("check_%s.json" % "_".join(parts.slice(1)))
		"kit":
			return dir.path_join("kit_%s.json" % parts[1])
		"image":
			if parts.size() == 3:
				return dir.path_join("%s_%s.png" % [parts[1], parts[2]])     # card_K
			return dir.path_join("%s.png" % parts[1])
		"say":
			# a card's work passage is `say:work:K`
			return dir.path_join("say_%s.txt" % ("_".join(parts.slice(1)) if parts.size() > 2 else parts[1]))
		"acts":
			return dir.path_join("acts.json")
		"script":
			return dir.path_join("script.md")
		"table":
			return dir.path_join("table.json")
		"model":
			return dir.path_join("model.json")
		"skin":
			return dir.path_join("skin.json")
		"meta":
			return dir.path_join("meta.json")
		"prep":
			return dir.path_join("prep.json")
		"diorama":
			return dir.path_join("diorama.json")
		"minis":
			return dir.path_join("minis.json")
		"game":
			return dir.path_join("game.json")
		"page_look":
			# the pages the art director's look restaged ([PageLookTools]), laid over the gathered book
			return dir.path_join("page_look.json")
				# a character's poses as its bank holds them for this episode ([PoseMaker]): where, and which
		"poses":
			return dir.path_join("poses_%s.json" % parts[1])
		"acting":
			# how the cast acts the night, in beats on its words ([Acting])
			return dir.path_join("acting.json")
		"upload":
			return dir.path_join("upload.md")
		"youtube":
			return dir.path_join("youtube.json")
		"layout":
			return dir.path_join("layout.json")
		"layers":
			return dir.path_join("layers.json")
				# work a computer checks ([SolverTools]): the verdict, and what the solver left - its lab notebook, its Lean file,
				# its runs and the series they kept
		"solve":
			return dir.path_join("solve.json")
		"notebook":
			return dir.path_join("notebook.md")
		"proof":
			return dir.path_join("proof.lean")
		"runs":
			return dir.path_join("runs.json")
		"data":
			return dir.path_join("data.json")
				# what is written on a page, laid out by TeX ([WorkInk])
		"ink":
			return dir.path_join(WorkInk.FILE)
	return ""


## The plan as it is kept, held as [method read_json] holds it and SHARED: for the questions asked of it at every refresh of a row
## (what the episode is, how many beats), which only read it.
func _plan() -> Variant:
	return Files.held(file_of("plan"), _json_at)


# --- the table as the set dresser laid it -------------------------------------------------------

## The table itself as the set dresser laid it (`{top, layers}`, each null where it wrote none), kept beside the episode while a
## hand or a refining agent changes it ([method keep_dressed]) - whatever versions of the table are kept - and let go once the
## table is made anew by its agent ([method note_made]).
const DRESSED := "dressed.json"


## The table itself as the set dresser laid it, while a hand's version of the table stands: `{top, layers}`, {} for none. Read
## again only when its file changes.
func dressed() -> Dictionary:
	var p := dir.path_join(DRESSED)
	if String(record("table").get("by", "")) != "hand" or not FileAccess.file_exists(p):
		return {}
	var stamp := "%d|%d" % [FileAccess.get_modified_time(p), FileAccess.get_size(p)]
	if stamp != _dressed_stamp:
		_dressed_stamp = stamp
		var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
		_dressed = got if got is Dictionary else {}
	return _dressed


## The table's top and cloths kept as the set dresser laid them ([method dressed]), before a hand or an agent changes them: where
## none is kept, or the table stands as its agent made it. "" kept or nothing to keep, else why not.
func keep_dressed() -> String:
	var p := dir.path_join(DRESSED)
	if FileAccess.file_exists(p) and String(record("table").get("by", "")) == "hand":
		return ""
	var t: Variant = read_json("table")
	if not (t is Dictionary):
		return ""
	return KeptSteps._put(p,
		JSON.stringify({"top": (t as Dictionary).get("top"), "layers": (t as Dictionary).get("layers")}, "\t"))


## A step made: the table made anew by its agent lets go of the set dresser's last ([method dressed]).
func note_made(step: String, by: String, from := {}) -> String:
	if step == "table" and by != "hand" and FileAccess.file_exists(dir.path_join(DRESSED)):
		Files.remove(dir.path_join(DRESSED))
	return super(step, by, from)


# --- the steps -------------------------------------------------------------------------

## How many cards the episode draws: the shuffle's, once made; else the plan's spread - none in a show that
## draws no cards ([method cardless]).
func card_count() -> int:
	var d: Variant = read_json("draw")
	if d is Dictionary:
		return ((d as Dictionary).get("cards", []) as Array).size()
	var p: Variant = _plan()
	if p is Dictionary:
		return 0 if TableLook.cardless(p as Dictionary) else TableLook.beats(p as Dictionary)
	return 0


## Whether the episode draws no cards: its plan says so ([method TableLook.cardless]) - the episode is beats of words and work at
## the table, each beat a passage of its own (`say:K`) said while its work is done.
## One not planned yet draws none where the format the note shows it in sets its own ([method own_set]).
func cardless() -> bool:
	var p: Variant = _plan()
	if p is Dictionary:
		return TableLook.cardless(p as Dictionary)
	return bool(Registry.field(Format.REGISTRY, format(), "own_set", false))


## What the episode is shown in: its plan's `format` (the note's Format card's as the plan was made, one of Table's rows of
## [member Format.REGISTRY]); with no plan yet, the one the note shows it in ([member meant]); "table" for an episode that names
## none.
func format() -> String:
	var p: Variant = _plan()
	var m := String((p as Dictionary).get("format", "table")) if p is Dictionary else meant if not meant.is_empty() else "table"
	return m if Format.mode_of(m) == "table" else "table"


## Is the episode shown at the desk ([method format], [EpisodeDeskPart])? A desk's show draws no cards: its table is a pad and a
## pen (the desk's `table`, [method EpisodeDeskPart.own_table]), nothing painted for it.
func at_desk() -> bool:
	return format() == "desk" and cardless()


## Does the format the episode is shown in set it itself ([member Format.REGISTRY] `own_set`: the desk, the studio)? Then it draws
## no cards, nothing is painted for its surface or room and no set dresser builds its table: the format's own is landed.
func own_set() -> bool:
	return cardless() and bool(Registry.field(Format.REGISTRY, format(), "own_set", false))


## Does its reader write the work among its words, as the format's marks ([member Format.REGISTRY] `own_work`: the studio's
## hands)? Then no puppeteer blocks it ([method work_plan] is empty, and there is no `acts` step): each passage's reader is told
## its beat's planned work ([method work_of]) to write.
func own_work() -> bool:
	return own_set() and bool(Registry.field(Format.REGISTRY, format(), "own_work", false))


## What one beat of the episode is called on its rows: the producer's word for one in its plan (`beat_word`: an Ingredient, a
## Coat), else a Card where cards are drawn and a Beat where none are.
func beat_word() -> String:
	var p: Variant = _plan()
	var w := String((p as Dictionary).get("beat_word", "")) if p is Dictionary else ""
	return w if not w.is_empty() else ("Beat" if p is Dictionary and TableLook.cardless(p as Dictionary) else "Card")


## How many beats the reading has between its intro and its close: a card's each - or, in a show that draws
## none, its plan's ([method TableLook.beats]).
func beat_count() -> int:
	var p: Variant = _plan()
	return TableLook.beats(p as Dictionary) if p is Dictionary and TableLook.cardless(p as Dictionary) else card_count()


## Every step, in the order it is made, each a row of [constant StepGraph.STEPS] ([StepPlan]), by the shape the episode takes
## ([method step_shape]). Card steps exist only once the plan says how many cards there are; the painting's height map only once
## the table lays the painting where it would be read ([method wants_height]); a card already read needs no check, so `check:K`
## is a step only where its file is, or card K has not been read yet ([method checks]). A written card ([method written_card]) is
## its writing: no painting and no check. A show that draws no cards ([method cardless]) has none of a card's steps: each beat's
## passage `say:K` is said while its work is done.
func steps() -> Array:
	var shape := step_shape()
	var game := shape == "game"
	var cards := shape == "cards"
	var painted := shape == "beats" or cards              # a cloth and a room painted for the table
	var out: Array = []
	if has_direction():
		out.append("direction")
	if keeps_references():
		out.append("references")
	out.append_array(["plan", "draw"])
	if game:
		out.append_array(["prep", "diorama"])
	if not game and wants_model():
		out.append("model")
	if not game and wants_solve():
		out.append("solve")
	if cards:
		out.append_array(StepPlan.each("design:K", card_numbers()))
		out.append("image:back")
		out.append_array(StepPlan.each("image:back:K", printings()))
	if game or painted:
		out.append("image:surface")
	if painted:
		out.append("image:backdrop")
	if shape != "own_work":
		out.append("table")
	if painted and wants_height():
		out.append("image:height")
	if not game and wants_face():
		out.append_array(["image:face", "check:face", "layers"])
		out.append_array(StepPlan.each("image:layer:K", layer_numbers()))
	if not game and wants_skin():
		out.append("skin")
	if not game and has_work():
		out.append("acts")
		if wants_ink():
			out.append("ink")
	if cards:
		for k: int in card_numbers():
			if paints_card(k):
				out.append("image:card:%d" % k)
				if checks(k):
					out.append("check:%d" % k)
	out.append("say:intro")
	for k: int in beat_numbers():
		out.append("say:%d" % k)
		if cards and works_at(k):
			out.append("say:work:%d" % k)
	out.append_array(["say:close", "script"])
	if game:
		out.append("minis")
		out.append_array(StepPlan.each("image:map:K", pictured("maps")))
		if not composed():
			out.append_array(StepPlan.each("image:figure:K", pictured("figures")))
		out.append_array(StepPlan.each("image:reveal:K", pictured("reveals")))
		if not composed():
			out.append_array(StepPlan.each("image:page:K", pictured("pages")))
		if composed():
			for row: String in ["set", "angle"]:
				for k: Variant in pictured(row + "s"):
					out.append_array(["image:%s:%s" % [row, k], "check:%s:%s" % [row, k]])
			out.append_array(StepPlan.each("kit:K", pictured("cast")))
			for k: Variant in pictured("cast"):
				out.append_array(["image:model:%s" % k, "check:model:%s" % k])
			for k: Variant in pictured("poses"):
				out.append_array(["image:pose:%s" % k, "check:pose:%s" % k])
		if banked():
			out.append_array(StepPlan.each("poses:K", pictured("cast")))
		if composed():
			for k: Variant in pictured("things"):
				out.append_array(["image:thing:%s" % k, "check:thing:%s" % k])
			out.append("page_look")
		if banked():
			out.append("acting")
	return out


## How many layers the picture painted first is painted in (`layers.json`): 0 before the order is written.
func layer_count() -> int:
	return layers().size()


## The layers, in order: `[{name, add, soft}]` (`layers.json`), [] before they are written.
func layers() -> Array:
	var d: Variant = read_json("layers") if has("layers") else null
	var list: Variant = (d as Dictionary).get("layers", []) if d is Dictionary else []
	return (list as Array).filter(func(l: Variant) -> bool: return l is Dictionary) if list is Array else []


## Where the author took this episode ([Direction], `direction.md`): the Direction card's words as its plan was first made, "" for
## an episode given none. Every agent behind the episode reads this, never the card ([method TableProducer.with_direction]).
func direction() -> String:
	return read_text("direction").strip_edges() if has("direction") else ""


## Whether the plan fixes a problem to be worked and checked by a computer ([SolverTools], `problem`): a theorem Lean proves or
## a computation that runs. The brief says whether its episodes have one.
func wants_solve() -> bool:
	return not problem().is_empty()


## The problem the plan fixes, as it landed ([method SolverTools.land_problem]): `{}` for none.
func problem() -> Dictionary:
	var p: Variant = read_json("plan")
	var got: Variant = (p as Dictionary).get("problem") if p is Dictionary else null
	return got if got is Dictionary and not String((got as Dictionary).get("statement", "")).is_empty() else {}


## What the solve came to (`solve.json`): `{verified, computed, checks, runs, ...}`, `{}` before it is made.
func solved() -> Dictionary:
	var s: Variant = read_json("solve") if has("solve") else null
	return s if s is Dictionary else {}


## Whether anything the work writes is laid out by TeX ([method WorkInk.items_of]): a formula, a drawing, or words with math in
## them - then the ink is a step, made from the acts.
func wants_ink() -> bool:
	return has("acts") and not WorkInk.items_of(read_json("acts")).is_empty()


## Whether the session tells its story in sticker pages (next/tabletop.md): a set, a cast in poses and things, each painted once.
func composed() -> bool:
	return not (game().get("sets", []) as Array).is_empty()


## Whether its characters stand in poses from their banks ([PoseMaker], `poses:K`): a sticker book gathered with no poses of its
## own, as every one is now; one made before keeps the sticker poses it painted (`image:pose:K`).
func banked() -> bool:
	return composed() and (game().get("poses", []) as Array).is_empty()


## The poses character [param k] (1 up, of the session's `cast`) stands in on the night's pages, each once, in the order they
## come up, each in the view it is seen from there ([method StickerPoses.view_on]): what its bank must hold for this episode
## ([constant PoseMaker.FIRST] among them) - a walk's drawings where a page travels, and where it stands in a page as itself,
## every pose its keys may move it through as it talks ([method CartoonMotion.doll_poses]).
func poses_for(k: int) -> PackedStringArray:
	return poses_in(game(), k)


## The poses character [param k] stands in on the pages of book [param book] ([method poses_for], of a book as restaged).
static func poses_in(book: Dictionary, k: int) -> PackedStringArray:
	var cast: Array = book.get("cast", [])
	var out := PackedStringArray([PoseMaker.FIRST])
	if k < 1 or k > cast.size():
		return out
	var name := String((cast[k - 1] as Dictionary).get("name", ""))
	var nm := name.to_lower()
	var moves := false
	for pg: Variant in book.get("pages", []):
		var angle := StickerPoses.angle_of((pg as Dictionary).get("angle"))
		var walks := bool((StickerPoses.ANGLES[angle] as Dictionary).get("travel", false))
		for d: Dictionary in (pg as Dictionary).get("cast", []) if (pg as Dictionary).get("cast") is Array else []:
			if d.has("thing") or String(d.get("who", "")).to_lower() != nm:
				continue
			var view := StickerPoses.view_on(angle, d.get("view"))
			var q := String(d.get("pose", PoseMaker.FIRST))
			var keys: Array = StickerPoses.WALK if walks else [q]
			for w: Variant in keys:
				var key := FigureBody.key_of(String(w), view)
				if not String(w).is_empty() and not out.has(key):
					out.append(key)
			# ...one standing in the first view moves as it talks: the poses its keys hold it in ([CartoonMotion])
			moves = moves or (not walks and view == FigureBody.FIRST_VIEW and StickerPoses.moving(q))
	if moves:
		for q: String in CartoonMotion.doll_poses(Speech.key_of(name)):
			if not out.has(q):
				out.append(q)
	return out


## The art director's checks of every painting of a sticker book: what its look at the laid pages waits for, beside the
## paintings.
func book_checks(_k := 0) -> Array:
	var out: Array = []
	for kind: String in ["set", "angle", "model", "pose", "thing"]:
		for j: Variant in pictured({"set": "sets", "angle": "angles", "model": "cast", "pose": "poses", "thing": "things"}[kind]):
			out.append("check:%s:%d" % [kind, int(j)])
	return out


## The model character [param k]'s poses are painted from, and what it carries.
func cast_model(k: int) -> Array:
	return ["kit:%d" % k, "image:model:%d" % k, "check:model:%d" % k]


## What character [param k] carries ([CarriedKit]), as its `kit:K` step read it from its looks: [] where it was not read.
func kit_of(k: int) -> Array:
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(file_of("kit:%d" % k))) \
		if FileAccess.file_exists(file_of("kit:%d" % k)) else null
	return CarriedKit.sanitized((got as Dictionary).get("carries", [])) if got is Dictionary else []


## How character [param k] is built ([method FigureFit.written]), as its `kit:K` step read it from its looks: {} where it was
## not read.
func body_of(k: int) -> Dictionary:
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(file_of("kit:%d" % k))) \
		if FileAccess.file_exists(file_of("kit:%d" % k)) else null
	return FigureFit.written((got as Dictionary).get("build")) if got is Dictionary else {}


## What this session paints: [constant STICKER_PICTURES] where it is [method composed], else [constant GAME_PICTURES].
func game_pictures() -> Dictionary:
	return STICKER_PICTURES if composed() else GAME_PICTURES


## Where sticker step [param step]'s painting lands, before it is cut off its ground into the step's own file.
func painted_of(step: String) -> String:
	return dir.path_join(PAINTED).path_join(file_of(step).get_file())


## The entry of picture step [param step] (`image:<word>:K`) in its list of [method game], {} for none.
func picture_entry(step: String) -> Dictionary:
	var parts := step.split(":")
	if parts.size() != 3 or not parts[2].is_valid_int():
		return {}
	var key := String(game_pictures().find_key(String(parts[1])) if game_pictures().values().has(String(parts[1])) else "")
	var list: Array = game().get(key, []) if not key.is_empty() else []
	var k := int(parts[2]) - 1
	return list[k] if k >= 0 and k < list.size() and list[k] is Dictionary else {}


## Which set (1 up) angle step [param step] is of, 0 for none.
func set_of_angle(step: String) -> int:
	var where := String(picture_entry(step).get("set", "")).to_lower()
	var sets: Array = game().get("sets", [])
	for i in sets.size():
		if String((sets[i] as Dictionary).get("name", "")).to_lower() == where:
			return i + 1
	return 0


## Which character of the cast (1 up) pose step [param step] is of, 0 for none.
## The turnaround its author painted of character [param k] (1 up, of the session's `cast`) on the episode's references
## ([method References.character_named], [method References.first_key]), absolute; "" for none. Its model is painted from it.
func sheet_of(k: int) -> String:
	var cast: Array = game().get("cast", [])
	if k < 1 or k > cast.size() or not (cast[k - 1] is Dictionary):
		return ""
	var e := References.character_named(references(), String((cast[k - 1] as Dictionary).get("name", "")))
	var p := Illustrations.path_for(References.first_key(e)) if not e.is_empty() else ""
	return p if not p.is_empty() and FileAccess.file_exists(p) else ""


## The digest of the sheet character [param k]'s model is painted from ([method sheet_of]), read once and held until it changes;
## "" for none.
func sheet_digest(k: int) -> String:
	var sheet := sheet_of(k)
	return String(Files.held(sheet, _sha_at)) if not sheet.is_empty() else ""


static func _sha_at(path: String) -> String:
	return StickerLibrary.sha(path)


func model_of_pose(step: String) -> int:
	var who := String(picture_entry(step).get("who", "")).to_lower()
	var cast: Array = game().get("cast", [])
	for i in cast.size():
		if String((cast[i] as Dictionary).get("name", "")).to_lower() == who:
			return i + 1
	return 0


## Whether the plan makes this a game ([method TableLook.game_of]).
func wants_game() -> bool:
	var p: Variant = _plan()
	return p is Dictionary and TableLook.game_of(p as Dictionary)


## What the session came to, once played (`game.json`, [method TableProducer._make_script]): `{events, people, seats, dice, maps,
## figures, reveals}`, `{}` before. Read once for each time it is written.
func game() -> Dictionary:
	var p := file_of("game")
	if not FileAccess.file_exists(p):
		_game_cache = {}
		return {}
	# ...by its time and its size: a file's clock is in seconds, and a session gathered again inside one must be read again
	var mt := "%d %d" % [FileAccess.get_modified_time(p), FileAccess.get_size(p)]
	if String(_game_cache.get("at", "")) != mt:
		var got: Variant = read_json("game")
		_game_cache = {"at": mt, "data": got if got is Dictionary else {}}
	return _game_cache["data"]


## The file a scene's events are kept in, beside its words ([param say] `say:K`): written first, so words that are there have
## their events.
func events_file(say: String) -> String:
	return dir.path_join("events_%s.json" % say.trim_prefix("say:"))


## Every event of the scenes before [param say], in order: what a [GameLedger] stands from.
func events_before(say: String) -> Array:
	var out: Array = []
	var order := ["say:intro"]
	for k in range(1, beat_count() + 1):
		order.append("say:%d" % k)
	order.append("say:close")
	for s: Variant in order:
		if String(s) == say:
			break
		if not has(String(s)) or not FileAccess.file_exists(events_file(String(s))):
			continue
		var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(events_file(String(s))))
		if got is Array:
			out = got
	return out


## What the plan has done at the table: beat ("intro", "close", or a card's place) -> the work, in the
## producer's words; empty for a plan with none, and where its reader writes the work itself ([method own_work]).
func work_plan() -> Dictionary:
	var p: Variant = read_json("plan")
	if not (p is Dictionary) or own_work():
		return {}
	return work_of(p as Dictionary)


## [param plan]'s work, as [method work_plan] gives it ([method TableLook.work_of]: the table reads it too).
static func work_of(plan: Dictionary) -> Dictionary:
	return TableLook.work_of(plan)


## The passage read just before card [param k]'s (the intro, or the last of the card before it: its work's,
## when it had work - a beat of a show with no cards has no passage but its own).
func _before(k: int, works: Dictionary) -> String:
	if k <= 1:
		return "say:intro"
	return "say:work:%d" % (k - 1) if works.has(str(k - 1)) and not cardless() else "say:%d" % (k - 1)


## Whether card [param k]'s painting is checked: a step where its check is, or the card is not read yet
## (see [method steps]).
func checks(k: int) -> bool:
	return has("check:%d" % k) or not has("say:%d" % k)


## What [param step] is made from - the steps that must exist before it can be, by its row ([constant StepGraph.STEPS]); [] for
## a step no row names.
func needs(step: String) -> Array:
	var k: Variant = StepPlan.k_of(step)
	var key := StepGraph.row_of(step)
	match key:
		"references":
			return ["direction"] if has_direction() else []
		"plan":
			return (["direction"] if has_direction() else []) + (["references"] if keeps_references() else [])
		"draw", "prep", "model", "solve", "image:back", "image:surface", "image:backdrop":
			return ["plan"]
		"diorama":
			return ["prep"]
		"design:K":
			return ["draw"] + (["design:%d" % (int(k) - 1)] if int(k) > 1 else [])
		"image:back:K":
			return ["draw"]
		"table":
			if own_set():
				return ["plan"]
			var lit: Array = ["plan", "image:surface"] if wants_game() else ["plan", "image:surface", "image:backdrop"]
			return lit + (["model"] if wants_model() else [])
		"image:height":
			return ["image:surface", "table"]
		"image:face":
			return ["plan", "table"]
		"check:face":
			return ["image:face"]
		"layers":
			return ["image:face", "check:face"]
		"image:layer:K":
			return ["layers", "image:face"] + (["image:layer:%d" % (int(k) - 1)] if int(k) > 1 else [])
		"skin":
			return ["plan", "table"] + face_layers()
		"acts":
			return ["plan", "draw", "table"] + (["model"] if wants_model() else []) + (["skin"] if wants_skin() else []) \
				+ (["solve"] if wants_solve() else []) + written_designs()
		"ink":
			return ["acts"]
		"image:card:K":
			return ["design:%s" % k] + back_of(k) + painted_before(k)
		"check:K":
			return ["design:%s" % k, "image:card:%s" % k]
		"say:intro":
			if wants_game():
				return ["prep", "diorama", "table"]
			return ["draw"] + (["acts"] if work_at_intro() else []) + (["solve"] if wants_solve() else [])
		"say:K":
			if wants_game():
				return scene_before(k)
			if cardless():
				return passage_before(k) + (["acts"] if works_at(k) else [])
			var painted: Array = ["image:card:%s" % k, "check:%s" % k] if paints_card(k) else []
			return ["design:%s" % k] + painted + passage_before(k) + swept_with(k)
		"say:work:K":
			return ["say:%s" % k, "acts"]
		"say:close":
			if wants_game():
				return last_scene()
			return last_passage() + (["acts"] if work_at_close() else [])
		"script":
			return ["say:close"]
		"minis", "image:map:K", "image:figure:K", "image:reveal:K", "image:set:K", "kit:K", "image:thing:K", "acting":
			return ["script"]
		"image:page:K":
			return ["script"] + figure_pictures(k) + page_window(k)
		"image:angle:K":
			return ["script"] + angle_set(k)
		"image:model:K":
			return ["script", "kit:%s" % k]
		"image:pose:K":
			return ["script"] + pose_model(k)
		"poses:K":
			return ["script"] + cast_model(k)
		"check:set:K", "check:angle:K", "check:model:K", "check:pose:K", "check:thing:K":
			return [key.replace("check:", "image:").trim_suffix("K") + str(k)]
		"page_look":
			var out: Array = ["script"]
			for row: String in ["set", "angle", "model", "pose", "thing"]:
				out.append_array(StepPlan.each("image:%s:K" % row, pictured("cast" if row == "model" else row + "s")))
			out.append_array(book_checks())
			if banked():
				out.append_array(StepPlan.each("poses:K", pictured("cast")))
			return out
	return []


# --- what the step rows ask ([StepGraph]) ---------------------------------------------

## The shape the episode's steps take, the first that fits ([method steps]): a game; a format whose reader writes
## the work ([method own_work]); a format that sets its own table ([method own_set]); beats with no cards ([method cardless]);
## or cards.
func step_shape() -> String:
	if wants_game():
		return "game"
	if own_work():
		return "own_work"
	if own_set():
		return "own_set"
	return "beats" if cardless() else "cards"


## Whether the episode keeps references ([References]): its own, or those of the episode it was begun from - then it is made
## with them, and every agent behind it told them. A show whose author never asked for any keeps none.
func keeps_references() -> bool:
	return has(References.STEP) or not References.entries(References.of_episode(dir)["block"]).is_empty()


## The references the episode is made with ([method References.of_episode]), {} for none.
func references() -> Dictionary:
	return References.of_episode(dir)["block"] if keeps_references() else {}


## Whether the episode was given a direction (`direction.md`): the plan is made from it.
func has_direction() -> bool:
	return has("direction")


## Whether the plan has work done at the table ([method work_plan]): the puppeteer blocks it.
func has_work() -> bool:
	return not work_plan().is_empty()


## Whether beat [param k] has work done at it ([method work_plan]).
func works_at(k: Variant) -> bool:
	return work_plan().has(str(k))


## Whether the intro has work done at it; and the close.
func work_at_intro() -> bool:
	return works_at("intro")


func work_at_close() -> bool:
	return works_at("close")


## Whether card [param k] is painted: every card but a written one ([method written_card]).
func paints_card(k: int) -> bool:
	return not written_card(k)


## Each card's number, 1 up ([method card_count]).
func card_numbers() -> Array:
	return range(1, card_count() + 1)


## Each beat's number, 1 up ([method beat_count]): a card's each, or a beat's in a show that draws none.
func beat_numbers() -> Array:
	return range(1, beat_count() + 1)


## The picture painted first, again in layers (lab/paint/layers_gen.py): the order it is painted in, written by the art director
## looking at it (`layers`, `layers.json`), then each layer painted over the one before, as it is in the picture (`image:layer:K`,
## `layer_K.png`) - so what each layer lays is exactly what changed, never guessed from colors. Each layer's number, 1 up, once
## the order is written.
func layer_numbers() -> Array:
	return range(1, layer_count() + 1)


## Each number, 1 up, of the session's list [param list] ([method game]): what a game's pictures are painted for.
func pictured(list: String) -> Array:
	return range(1, (game().get(list, []) as Array).size() + 1)


## The back card [param k]'s picture is painted after: its printing's, else the deck's own. A card's picture is painted in the
## deck's hand, the back sent to it as a reference.
func back_of(k: int) -> Array:
	var key := printing_of(k)
	return ["image:back" if key.is_empty() else "image:back:%s" % key]


## The last card before card [param k] painted at all (a written one is not), sent to its painter as a reference.
func painted_before(k: int) -> Array:
	var j := k - 1
	while j >= 1 and written_card(j):
		j -= 1
	return ["image:card:%d" % j] if j >= 1 else []


## The passage read just before beat [param k]'s ([method _before]).
func passage_before(k: int) -> Array:
	return [_before(k, work_plan())]


## The entries a card swept out in a waterfall is read with: the cards that came out with it ([method reveal_of]).
func swept_with(k: int) -> Array:
	var out: Array = []
	for j in range(k + 1, reveal_of(k) + 1):
		out.append("design:%d" % j)
	return out


## The passage the close follows: the last beat's, its work's where a card had work, the intro where there are no beats.
func last_passage() -> Array:
	var n := beat_count()
	if n > 0 and work_plan().has(str(n)) and not cardless():
		return ["say:work:%d" % n]
	return ["say:%d" % n] if n > 0 else ["say:intro"]


## A game's scene before scene [param k]: the session is played in order. And the scene its close follows.
func scene_before(k: int) -> Array:
	return ["say:intro"] if k <= 1 else ["say:%d" % (k - 1)]


func last_scene() -> Array:
	var n := beat_count()
	return ["say:%d" % n] if n > 0 else ["say:intro"]


## Each card's design, where the deck's cards are written (a recipe's steps are the work): the work is blocked knowing them.
func written_designs() -> Array:
	var out: Array = []
	var p: Variant = _plan()
	if p is Dictionary and (p as Dictionary).get("look") is Dictionary and TableLook.written((p as Dictionary)["look"]):
		for k in range(1, card_count() + 1):
			out.append("design:%d" % k)
	return out


## The face painted first, looked at, and every layer it was painted again in, where it is ([method wants_face]): what is painted
## is designed from them.
func face_layers() -> Array:
	if not wants_face():
		return []
	var out: Array = ["image:face", "check:face", "layers"]
	for k in range(1, layer_count() + 1):
		out.append("image:layer:%d" % k)
	return out


## The figures' own pictures a game's page is painted beside, waited for only for order ([method order_only]): what it is painted
## beside is the same however many paint at once.
func figure_pictures(_k: int) -> Array:
	var out: Array = []
	for j in range(1, (game().get("figures", []) as Array).size() + 1):
		out.append("image:figure:%d" % j)
	return out


## The pages page [param k] is painted beside ([method window_of]).
func page_window(k: int) -> Array:
	var out: Array = []
	for j: Variant in window_of(game().get("pages", []), k):
		out.append("image:page:%d" % int(j))
	return out


## The model pose [param k] is painted from, and made from: a model painted again paints its poses again.
func pose_model(k: int) -> Array:
	var m := model_of_pose("image:pose:%d" % k)
	return ["image:model:%d" % m, "check:model:%d" % m] if m > 0 else []


## The set angle [param k] is painted from: its first painting.
func angle_set(k: int) -> Array:
	var w := set_of_angle("image:angle:%d" % k)
	return ["image:set:%d" % w, "check:set:%d" % w] if w > 0 else []


## What [param step] is made from, as it stands: each made step it needs (never one it waits on only for order, [method
## order_only]) -> its digest. The script is put together from every passage, so it is made from all of them. A passage, in a
## format whose reader writes its own marks, is also made from the rules it writes them under (`marks`, [method marks_rules]).
func made_from(step: String) -> Dictionary:
	# ...a game's page is made from its own picture alone ([method page_key]): a word of the script changed paints no page again
	if _page_step(step):
		return {"page": page_key(step)}
	# ...and so is a sticker book's set, model and thing, and a pose from its own entry and its model as painted
	if _sticker_step(step):
		return {"page": sticker_key(step)}
	var out := {}
	var from: Array = needs(step)
	if step == "script":
		from = steps().filter(func(s: Variant) -> bool: return String(s).begins_with("say:"))
	for n: Variant in from:
		if not order_only(String(n), step) and has(String(n)):
			out[String(n)] = digest(String(n))
	if step.begins_with("say:") and own_work():
		out["marks"] = marks_rules()
	return out


## A game's page step: `image:page:K`.
static func _page_step(step: String) -> bool:
	return step.begins_with("image:page:") and step.get_slice(":", 2).is_valid_int()


## A sticker book's picture step: `image:set:K`, `image:model:K`, `image:pose:K` or `image:thing:K`.
static func _sticker_step(step: String) -> bool:
	return step.get_slice(":", 0) == "image" and step.get_slice(":", 1) in ["set", "angle", "model", "pose", "thing"] \
		and step.get_slice(":", 2).is_valid_int()


## What sticker step [param step] is painted from, as a key: its own entry (a set's or a thing's name and looks, a character's
## name, looks and height, a pose's character and pose) - and a pose's model as painted, so a model painted again leaves its poses
## stale.
func sticker_key(step: String) -> String:
	var from := JSON.stringify(picture_entry(step), "", true)
	if step.begins_with("image:pose:"):
		var m := model_of_pose(step)
		from += "|" + (digest("image:model:%d" % m) if m > 0 and has("image:model:%d" % m) else "")
	if step.begins_with("image:angle:"):
		var w := set_of_angle(step)
		from += "|" + (digest("image:set:%d" % w) if w > 0 and has("image:set:%d" % w) else "")
	# ...a character's model, the sheet its author painted of it where there is one ([method sheet_of])
	if step.begins_with("image:model:"):
		var sheet := sheet_digest(int(step.get_slice(":", 2)))
		if not sheet.is_empty():
			from += "|sheet " + sheet
	return from.sha256_text().left(16)


## What page [param step] is painted from: its picture as the session has it (its name, what it shows, who is in it), as a key -
## and the shape it is painted in where that is tall ([method tall]): a page painted for one frame goes stale in another, and
## Generate paints it again. A page painted before frames had a shape is a landscape one, and stays fresh in landscape.
func page_key(step: String) -> String:
	var pages: Array = game().get("pages", [])
	var k := int(step.get_slice(":", 2)) - 1
	var page: Variant = pages[k] if k >= 0 and k < pages.size() else {}
	return (JSON.stringify(page, "", true) + ("|tall" if tall() else "")).sha256_text().left(16)


## The frame the episode's pages are painted for now, a key of [constant Format.FRAME_SIZES]: the one its show is shown in, told
## by whoever has it open ([method EpisodeCard._frame_episode]). Landscape for an episode nobody frames (a test, a render).
var frame := "landscape"


## Whether its pages are painted tall, 2:3 for a portrait frame ([method TablePrompts.game_image], [method page_key]). A 4:3 frame
## shows a landscape page.
func tall() -> bool:
	return frame == "portrait"


## Whether [param step] is made from something that has changed since ([method KeptSteps.stale]); a game's page, from its own
## picture changed. A page recorded as made from the whole script (before pages were their own) is judged as it was recorded.
func stale(step: String) -> bool:
	if _page_step(step) and has(step):
		var from: Variant = record(step).get("from")
		if from is Dictionary and (from as Dictionary).has("page"):
			return String((from as Dictionary)["page"]) != page_key(step)
	if _sticker_step(step) and has(step):
		var from: Variant = record(step).get("from")
		if from is Dictionary and (from as Dictionary).has("page"):
			return String((from as Dictionary)["page"]) != sticker_key(step)
	# ...and one made from the puppeteer's work where the format's reader writes the work itself ([method own_work]): it was
	# written to the table's act marks, never the format's; and a passage written under other rules for the format's marks than
	# its reader is told now ([method marks_rules]), or before passages kept which
	if has(step):
		var made: Variant = record(step).get("from")
		if made is Dictionary and (made as Dictionary).has("acts") and own_work():
			return true
		if step.begins_with("say:") and own_work() and made is Dictionary and String((made as Dictionary).get("marks", "")) \
			!= marks_rules():
			return true
	return super(step)


## Each format's [method marks_rules], worked out once a session: its reader's rules are the app's own files.
static var _marks_rules := {}

## The rules a passage's marks are written under, in a format whose reader writes them itself ([method own_work]): a fingerprint
## of what its reader is told of them (the format's `reader_rules`, asked by path, with nothing planned) - "" in any other format.
## A passage written under other rules is stale, and Generate writes it again.
func marks_rules() -> String:
	if not own_work():
		return ""
	var fmt := format()
	if not _marks_rules.has(fmt):
		var told: Variant = Format.answer(fmt, "reader_rules", [{}])
		_marks_rules[fmt] = String(told).sha256_text().left(16) if told is String and not String(told).is_empty() else ""
	return String(_marks_rules[fmt])


## Every page recorded as made from the whole script, and fresh by it, recorded as made from its own picture instead
## ([method page_key]): before the script is written again, so a word changed leaves each page as it is. "" written, else why not.
func pages_own_pictures() -> String:
	var all := records().duplicate(true)
	var changed := false
	for st: Variant in steps():
		var s := String(st)
		if not _page_step(s) or not has(s) or not (all.get(s) is Dictionary):
			continue
		var r: Dictionary = all[s]
		var from: Variant = r.get("from")
		if from is Dictionary and not (from as Dictionary).has("page") and not super.stale(s):
			r["from"] = {"page": page_key(s)}
			changed = true
	return _write_records(all) if changed else ""


## An episode begun by hand, no agent asked: a plan of [param beats] beats that draws no cards, the table
## ([param fixed]: the brief's fixed things ([FixedTable]), where it has any), its passages empty and its script put together from
## them; every step by hand ([method by_hand]) and kept, the pictures it has not got too, so Generate makes nothing and each row
## waits for its edit. "" done, else why not.
func begin_by_hand(beats := 1, fixed := {}) -> String:
	if has("plan"):
		return "this episode is begun already"
	var positions: Array = []
	for k in range(1, maxi(beats, 1) + 1):
		positions.append({"name": "Beat %d" % k})
	var plan := {"episode_title": "By hand", "spread": {"name": "", "positions": positions}, "staging": {"source": "none"},
		"look": TableLook.sanitize_look({}), "beat_word": "Beat"}
	var err := write_json("plan", plan)
	if err.is_empty():
		err = write_json("draw", {"cards": [], "deck_n": 0})
	if err.is_empty():
		err = write_json("table", FixedTable.merge({"things": []}, fixed) if not fixed.is_empty() else {"things": []})
	for st: Variant in ["say:intro"] + range(1, positions.size() + 1).map(func(k: int) -> String: return "say:%d" % k) + ["say:close"]:
		if err.is_empty():
			err = write_text(String(st), "")
	if err.is_empty():
		var passages: Array = []
		for m: Variant in TableProducer.choreography(plan, []):
			passages.append({"kind": (m as Dictionary)["kind"], "card": (m as Dictionary).get("card", 0),
				"last": (m as Dictionary).get("last", (m as Dictionary).get("card", 0)), "text": ""})
		err = write_text("script", CardReading.compose(passages))
	if not err.is_empty():
		return err
	for st: Variant in steps():
		var s := String(st)
		if has(s):
			note_made(s, "hand")
			set_kept(s, true)
		if s != "script":
			set_by_hand(s, true)
	return ""


## The voice's take, kept: `take.wav` and its sidecar `take.json` (every word's time), with the digest of
## the script it was said from - not a step: a function of the words and the voices, made again cheaply ([TakeCache]) and never by
## Generate.
func take_file() -> String:
	return dir.path_join("take.wav")


## Whether the take kept was said from the script as it stands - and, given [param sig] ([method ReadingPanel.take_sig]), in the
## voices as they stand: where it was, the table plans on its words' times and the reading plays it.
func take_matches(sig := "") -> bool:
	var side: Variant = _take_side() if FileAccess.file_exists(take_file()) else null
	return side is Dictionary and has("script") and String((side as Dictionary).get("script_sha", "")) == digest("script") \
		and (sig.is_empty() or String((side as Dictionary).get("sig", "")) == sig)


## The take kept: its length in seconds (its last word's end and its outro), 0 for none.
func take_length() -> float:
	var side: Variant = _take_side()
	var words: Array = (side as Dictionary).get("words", []) if side is Dictionary \
		and (side as Dictionary).get("words") is Array else []
	if words.is_empty() or not (words.back() is Dictionary):
		return 0.0
	var out: Variant = ((side as Dictionary).get("bookend", {}) as Dictionary).get("out", 0.0) \
		if (side as Dictionary).get("bookend") is Dictionary else 0.0
	return float((words.back() as Dictionary).get("t1", 0.0)) + float(out)


## The take kept's sidecar, held as [method read_json] holds a step's and SHARED (it is large, and the Voice row asks of it at
## every refresh): only read it. null for none.
func _take_side() -> Variant:
	return Files.held(take_file().get_basename() + ".json", _json_at)


## [param wav] (a take just rendered) and its sidecar kept as the episode's take, said from the script as it stands now. "" done.
func keep_take(wav: String) -> String:
	var side: Variant = JSON.parse_string(FileAccess.get_file_as_string(wav.get_basename() + ".json"))
	if not (side is Dictionary):
		return "the take's sidecar is unreadable"
	(side as Dictionary)["script_sha"] = digest("script")
	# ...never into an episode thrown away while it was said: its folder made again would bring it back
	if not DirAccess.dir_exists_absolute(dir):
		return "its episode is gone"
	if not Files.copy(wav, take_file()).is_empty():
		return "could not keep the take"
	return _put(take_file().get_basename() + ".json", JSON.stringify(side))


## What is cached of the steps' files, forgotten ([method KeptSteps._changed]): a version put back changes them.
func _changed() -> void:
	_script_cache = {}
	_game_cache = {}


## The files [param step] is: its own, and what comes with it.
func files_of(step: String) -> Array:
	var p := file_of(step)
	if p.is_empty():
		return []
	var out := [p]
	if step == "image:face":
		for f: Variant in FACE_FILES:
			out.append(dir.path_join(String(f)))
	elif step == "image:height":
		out.append(dir.path_join("height.json"))
	elif step == "solve":
		for k: Variant in ["notebook", "proof", "runs", "data"]:
			if FileAccess.file_exists(file_of(String(k))):
				out.append(file_of(String(k)))
	return out


## The edges [method needs] lists only for order: a card's picture waits for the back and for the card before it because it is
## sent them as references, but is not made from them (the [Illustrations] rule: the chain is not the signature), so painting one
## again leaves the rest of the deck alone; a card's design waits for the one before it, which it is shown, and is not made from
## it either; and the table waits for the cloth and the room to look at, but a new cloth or room keeps the table.
func order_only(from: String, to: String) -> bool:
	return (to.begins_with("image:card:") and (from.begins_with("image:card:") or from.begins_with("image:back"))) \
		or (to.begins_with("design:") and from.begins_with("design:")) \
		or (to == "table" and (from == "image:surface" or from == "image:backdrop")) \
		or (to == "image:height" and from == "table") \
		or (to.begins_with("image:page:") and (from.begins_with("image:figure:") or from.begins_with("image:page:")))


## The earlier pages page [param k] (1 up) of [param pages] is painted beside, nearest first, by number (1 up): the latest of the
## [constant PAGE_LOOK_BACK] before it that show something it shows (a figure or a place, by its name in `shows`), at most
## [constant PAGE_WINDOW]. A page that names nothing has the page just before it, the moment it follows. A page that shares
## nothing with the pages before it has none: it is somewhere else in the story, and paints at once.
static func window_of(pages: Array, k: int) -> Array:
	if k < 2 or k > pages.size():
		return []
	var mine := _shown(pages[k - 1])
	if mine.is_empty():
		return [k - 1]
	var out: Array = []
	for j in range(k - 1, maxi(k - 1 - PAGE_LOOK_BACK, 0), -1):
		if out.size() >= PAGE_WINDOW:
			break
		for n in _shown(pages[j - 1]):
			if mine.has(n):
				out.append(j)
				break
	return out


## The names a page shows, as they are matched: lowercase, trimmed.
static func _shown(page: Variant) -> PackedStringArray:
	var out := PackedStringArray()
	var shows: Variant = (page as Dictionary).get("shows", []) if page is Dictionary else []
	for v: Variant in shows if shows is Array else []:
		var n := String(v).strip_edges().to_lower()
		if not n.is_empty() and not out.has(n):
			out.append(n)
	return out


## Whether this episode designs what is painted ([Skins]): a plan that says what is painted, unless its
## work was blocked before there were designs.
func wants_skin() -> bool:
	if has("skin"):
		return true
	if has("acts"):
		return false
	var p: Variant = _plan()
	return p is Dictionary and not String((p as Dictionary).get("painted", "")).strip_edges().is_empty()


## Whether what is painted is painted first as a picture, and copied: an episode that designs what is
## painted, with no design yet - one designed earlier goes on as it was made, and designing it again starts from one.
func wants_face() -> bool:
	if has("image:face"):
		return true
	if has("skin"):
		return false
	return wants_skin()


## Whether this episode designs what it builds first ([AssemblyModel]): a plan that builds, unless its work was blocked before
## there were models - a finished episode goes on as it was made, and blocking its work again starts from a model.
func wants_model() -> bool:
	if has("model"):
		return true
	if has("acts"):
		return false
	var p: Variant = _plan()
	return p is Dictionary and (p as Dictionary).get("assembly") == true


var _model_read_at := -1
var _model_kept := {}


## What was designed, as [method AssemblyModel.make] left it, `{}` where nothing was.
func model() -> Dictionary:
		# read once for each time it is written: it is a large file, and most of what comes after asks
	var path := file_of("model")
	var mt := FileAccess.get_modified_time(path) if FileAccess.file_exists(path) else -1
	if mt != _model_read_at:
		var d: Variant = read_json("model") if mt >= 0 else null
		_model_kept = (d as Dictionary)["made"] if d is Dictionary and (d as Dictionary).get("made") is Dictionary else {}
		_model_read_at = mt
	return _model_kept


## The model in words, for whoever works on the episode after it is designed: what it is, how big, and its sections in the order
## they go on. "" where there is none.
func model_words() -> String:
	var m := model()
	if m.is_empty():
		return ""
	var lines := PackedStringArray()
	lines.append("THE MODEL: %s. %d parts on a plate of %d x %d studs (%.0f by %.0f cm), standing %.0f cm tall. Its sections, in the order they go on:" % [String(m.get("name", "")), (m["parts"] as Array).size(),
		int((m["size"] as Array)[0]), int((m["size"] as Array)[1]), float((m["size"] as Array)[0]) * Assembly.STUD * 100.0,
			float((m["size"] as Array)[1]) * Assembly.STUD * 100.0, float(m["top"]) * Assembly.PLATE * 100.0])
	for sd: Dictionary in m["sections"]:
		if int(sd["parts"]) > 0:
			lines.append("- \"%s\", %d parts%s"
				% [String(sd["name"]), int(sd["parts"]), (": " + String(sd["about"])) if not String(sd["about"]).is_empty()
				else ""])
	return "\n".join(lines)


## Throw [param step] away, and everything made from it - each moved a version back ([method keep_version]), never deleted. What a
## gate resets a fixture with, and what the art director's send-back repaints by; a person's redo throws nothing away
## ([method TableProducer.again]). Returns what went. A card painted or designed again starts with nothing sent back
## ([method sent_back]) unless [param keep_sent], for the art director's own send-back.
func invalidate(step: String, keep_sent := false) -> Array:
	var gone := [step] + dependents(step)
	# the plan decides how many cards there are: going back to it takes every card step with it, including ones a smaller
	# spread no longer lists - moved together into one folder of what that plan had made ([constant SWEPT_KEPT] kept)
	if (step == "plan" or step == "draw") and DirAccess.dir_exists_absolute(dir):
		var swept := ""
		for f in DirAccess.get_files_at(dir):
			var fs := String(f)
			if fs.begins_with("design_") or fs.begins_with("card_") or fs.begins_with("say_") \
					or fs.begins_with("check_") or fs.begins_with("sent_back_") \
					or fs == "script.md" or fs == "acts.json" or fs == "game.json" or fs == "prep.json" \
						or fs.begins_with("events_") \
					or fs.begins_with("map_") or fs.begins_with("figure_") or fs.begins_with("reveal_") \
						or (step == "plan" and (fs in ["draw.json", "back.png", "surface.png",
					"backdrop.png", "height.png", "height.json"] or fs.begins_with("back_") or fs.begins_with("face"))):
				if swept.is_empty():
					swept = _swept_folder()
				DirAccess.rename_absolute(dir.path_join(fs), swept.path_join(fs))
	for s: Variant in gone:
		keep_version(String(s), true)
		var card := String(s).trim_prefix("image:card:").trim_prefix("design:")
		if String(s) == "image:face" and not keep_sent:
			Files.remove(_sent_back_file("face"))
		if not keep_sent and card != String(s) and card.is_valid_int():
			Files.remove(_sent_back_file(int(card)))
		if not keep_sent and String(s).get_slice(":", 0) == "image" \
			and STICKER_PICTURES.values().has(String(s).get_slice(":", 1)):
			Files.remove(_sent_back_file(sent_key(String(s))))
	_script_cache = {}
	return gone


## How many folders of what a thrown-away plan had made are kept ([method invalidate]).
const SWEPT_KEPT := 2


## A new folder under `versions/_swept/` for what a plan thrown away had made; past [constant SWEPT_KEPT], the oldest goes.
func _swept_folder() -> String:
	var base := dir.path_join(VERSIONS_DIR).path_join("_swept")
	DirAccess.make_dir_recursive_absolute(base)
	var olds := Array(DirAccess.get_directories_at(base))
	olds.sort()
	var n := int(String(olds.back()).trim_prefix("v")) + 1 if not olds.is_empty() else 1
	while olds.size() >= SWEPT_KEPT:
		Files.remove_tree(base.path_join(String(olds.pop_front())))
	var out := base.path_join("v%03d" % n)
	DirAccess.make_dir_recursive_absolute(out)
	return out


## What the art director sent back of card [param k]'s paintings so far (or "face", the face painted first's): a list of faults
## per painting sent back, oldest first - kept beside the episode, not a step; the painter of the next is told it ([method
## TableProducer._make_image]).
func sent_back(k: Variant) -> Array:
	var raw := FileAccess.get_file_as_string(_sent_back_file(k))
	var j := JSON.new()
	return j.data if not raw.is_empty() and j.parse(raw) == OK and j.data is Array else []


## What a painting's send-backs are kept under ([method sent_back]): a card's number, else its step's words after `image:`
## (`face`, `set_2`).
static func sent_key(painting: String) -> Variant:
	var card := painting.trim_prefix("image:card:")
	return int(card) if card != painting and card.is_valid_int() else "_".join(painting.split(":").slice(1))


## Card [param k]'s painting sent back for [param faults]: added to [method sent_back]. "" written.
func send_back(k: Variant, faults: Array) -> String:
	var rounds := sent_back(k)
	rounds.append(faults)
	var p := _sent_back_file(k)
	DirAccess.make_dir_recursive_absolute(dir)
	return Files.write_text(p, JSON.stringify(rounds, "\t"))


func _sent_back_file(k: Variant) -> String:
	return dir.path_join("sent_back_%s.json" % str(k))


## The printings in the full collection, including ones none of tonight's cards came from, besides the deck's own, as file keys
## (`back_<key>.png`).
func printings() -> Array:
	var out: Array = []
	for k in range(1, card_count() + 1):
		var key := printing_of(k)
		if not key.is_empty() and not out.has(key):
			out.append(key)
	var plan: Variant = _plan()
	if plan is Dictionary:
		var look: Dictionary = (plan as Dictionary).get("look", {}) if (plan as Dictionary).get("look") is Dictionary else {}
		for card: Variant in (plan as Dictionary).get("deck", []) if (plan as Dictionary).get("deck") is Array else []:
			if card is Dictionary:
				var name := TableLook.series_of(look, card as Dictionary)
				var key := TableLook.series_key(name) if not name.is_empty() else ""
				if not key.is_empty() and not out.has(key):
					out.append(key)
		var inventory: Dictionary = (plan as Dictionary).get("inventory", {}) \
			if (plan as Dictionary).get("inventory") is Dictionary else {}
		var counts: Dictionary = inventory.get("printings", {}) if inventory.get("printings") is Dictionary else {}
		for name: Variant in counts:
			if int(counts[name]) > 0 and not String(name).is_empty():
				var key := TableLook.series_key(String(name))
				if not out.has(key):
					out.append(key)
	return out


## Card [param k]'s printing as a file key, or "" for the deck's own.
func printing_of(k: int) -> String:
	_read_cards()
	return String(_printing_keys[k - 1]) if k >= 1 and k <= _printing_keys.size() else ""


## The last card the reader of card [param k]'s passage has seen: [param k] itself - or, when it was swept out in a waterfall
## ([constant CardPositions.COMES] `swept`), the last card of that waterfall, which all lie face up on the table together.
func reveal_of(k: int) -> int:
	_read_cards()
	var swept := func(i: int) -> bool: return i >= 1 and i <= _swept.size() and bool(_swept[i - 1])
	if not swept.call(k):
		return k
	var last := k
	while swept.call(last + 1):
		last += 1
	return last


## The printings and the waterfalls, read again only when the plan or the draw changes.
func _read_cards() -> void:
	var stamp := ""
	for f: Variant in [file_of("plan"), file_of("draw")]:
		stamp += "%d|%d;" % [FileAccess.get_modified_time(f), FileAccess.get_size(f)] if FileAccess.file_exists(f) else "-;"
	if stamp == _cards_stamp:
		return
	_cards_stamp = stamp
	_printing_keys = []
	_swept = []
	_written = []
	var p: Variant = read_json("plan")
	var d: Variant = read_json("draw")
	var plan: Dictionary = p if p is Dictionary else {}
	var look: Dictionary = plan.get("look", {}) if plan.get("look") is Dictionary else {}
	for pos: Variant in (((plan.get("spread", {}) as Dictionary).get("positions", [])) as Array) \
		if plan.get("spread") is Dictionary \
		else []:
		_swept.append(pos is Dictionary and String((pos as Dictionary).get("comes", "")) == "swept")
	for c: Variant in (d as Dictionary).get("cards", []) if d is Dictionary else []:
		var name := TableLook.series_of(look, c as Dictionary) if c is Dictionary else ""
		_printing_keys.append(TableLook.series_key(name) if not name.is_empty() else "")
		_written.append(c is Dictionary and TableLook.written(TableLook.look_of(TableLook.sanitize_look(look), c as Dictionary)))


## Whether card [param k] is a written card ([constant TableLook.FRAMES] `written`): its writing is its face, and nothing is
## painted for it, so no art director's look at one.
func written_card(k: int) -> bool:
	_read_cards()
	return k >= 1 and k <= _written.size() and bool(_written[k - 1])


## Whether the painting's height map is wanted: the table is set and lays the painting where its depth is read
## ([method Tables.wants_height]). Read again only when the table's file changes.
func wants_height() -> bool:
	var p := file_of("table")
	var stamp := "%d|%d" % [FileAccess.get_modified_time(p), FileAccess.get_size(p)] if FileAccess.file_exists(p) else ""
	if stamp != _height_stamp:
		_height_stamp = stamp
		_height_wanted = false
		var t: Variant = read_json("table")
		if t is Dictionary:
			var td: Dictionary = t
			_height_wanted = Tables.wants_height(Tables.sanitize(td.get("top"), td.get("layers"),
				Props.sanitize(td, [])["materials"], []))
	return _height_wanted


## The whole reading, ready to speak - "" until every passage is written. Asked every frame, so it is read again only when the
## file changes; a redo deletes it, which drops the copy.
func script() -> String:
	var p := file_of("script")
	if not FileAccess.file_exists(p):
		_script_cache = {}
		return ""
	var mt := FileAccess.get_modified_time(p)
	if int(_script_cache.get("at", -1)) != mt:
		_script_cache = {"at": mt, "text": FileAccess.get_file_as_string(p)}
	return String(_script_cache["text"])


## Every step made - but the painting's height map, which only deepens the table: one refused leaves the episode whole.
func complete() -> bool:
	for s: Variant in steps():
		if String(s) != "image:height" and not has(String(s)):
			return false
	return true


## What an upload of the episode says: the title, the description (else the premise) and the tags of the plan - as the panel left
## them - and, given the take at [param take], its chapters timed from its sidecar's word timings ([method CardReading.chapters]):
## each the name the reader gave it, else the intro's ([constant INTRO_CHAPTER]), the card by its place and name ([method
## card_chapter]), the beat by its name, the close's ([constant CLOSE_CHAPTER]) - and as YouTube takes them ([method
## YouTube.fit_chapters]). `{title, description, chapters, tags}`; no chapters without a readable take.
func upload_notes(take := "") -> Dictionary:
	var plan: Variant = read_json("plan")
	var p: Dictionary = plan if plan is Dictionary else {}
	var desc := String(p.get("description", "")).strip_edges()
	if desc.is_empty():
		desc = String(p.get("premise", "")).strip_edges()
		# with what the check came to, where a problem was worked: from the verdict, never the producer's words
	var check := SolverTools.check_line(solved(), problem())
	if not check.is_empty():
		desc = (desc + "\n\n" + check).strip_edges()
	var out := {"title": String(p.get("episode_title", "")).strip_edges(),
		"description": desc,
		"chapters": PackedStringArray(),
		"tags": PackedStringArray(p.get("tags", []) if p.get("tags") is Array else [])}
	var side := FileAccess.get_file_as_string(take.get_basename() + ".json") \
		if not take.is_empty() and FileAccess.file_exists(take.get_basename() + ".json") else ""
	var j := JSON.new()
	if side.is_empty() or j.parse(side) != OK or not (j.data is Dictionary):
		return out
	var words: Array = (j.data as Dictionary).get("words", [])
	var cards: Array = document().get("cards", [])
	# A show with no cards: a chapter a beat, by its name
	var beat_pos: Array = (((p.get("spread", {}) as Dictionary).get("positions", [])) as Array) if cardless() \
		and p.get("spread") is Dictionary else []
	var timed: Array = []
	for d: Dictionary in CardReading.chapters(script(), words):
		var label := String(d.get("name", ""))
		if label.is_empty():
			match String(d["kind"]):
				"intro":
					label = INTRO_CHAPTER
				"work":
					var b := int(d["card"])
					var bp: Variant = beat_pos[b - 1] if b >= 1 and b <= beat_pos.size() else {}
					label = String((bp as Dictionary).get("name", "")) if bp is Dictionary else ""
					if label.is_empty():
						label = "Part %d" % b
				"draw", "jumper", "deal", "show":
					var k := int(d["card"])
					var card: Dictionary = cards[k - 1] if k >= 1 and k <= cards.size() else {}
					label = card_chapter(String((card.get("position", {}) as Dictionary).get("name", "")),
						String(card.get("name", "Card %d" % k)), bool(card.get("reversed", false)), String(d["kind"]) == "jumper")
				"spread":
					label = CLOSE_CHAPTER
		timed.append({"t": float(d["t"]), "label": label})
	var end := -1.0
	if not words.is_empty() and words.back() is Dictionary:
		var bookend: Variant = (j.data as Dictionary).get("bookend", {})
		end = float((words.back() as Dictionary).get("t1", -1.0)) \
			+ (float((bookend as Dictionary).get("out", 0.0)) if bookend is Dictionary else 0.0)
	var chapters := PackedStringArray()
	for c: Variant in YouTube.fit_chapters(timed, end):
		chapters.append("%s %s" % [chapter_clock(int((c as Dictionary)["t"])), String((c as Dictionary)["label"])])
	out["chapters"] = chapters
	return out


## A card's chapter when its reader names none: its place in the spread, its name, how it fell.
static func card_chapter(position: String, name: String, reversed: bool, jumper := false) -> String:
	return "%s%s%s%s" % [(position + " - ") if not position.is_empty() else "", name,
		" (reversed)" if reversed else "", " - a jumper" if jumper else ""]


## [param t] seconds as a chapter's timestamp, as YouTube reads one: `m:ss`, `h:mm:ss` from an hour.
static func chapter_clock(t: int) -> String:
	return Clock.text(float(t))


## `upload.md` - what an upload of the episode says (see [method upload_notes]), its chapters timed from the take at [param take],
## the [param title] and the show's [param description] it goes up with in place of the plan's when given, and the show's [param
## tags], fitted to YouTube's limit. "" on success, else why not.
func write_upload_notes(take: String, tags := PackedStringArray(), description := "", title := "") -> String:
	var side := FileAccess.get_file_as_string(take.get_basename() + ".json")
	var j := JSON.new()
	if j.parse(side) != OK or not (j.data is Dictionary):
		return "the take's sidecar is unreadable"
	var n := upload_notes(take)
	var desc := description.strip_edges() if not description.strip_edges().is_empty() else String(n["description"])
	var head := title.strip_edges() if not title.strip_edges().is_empty() else String(n["title"])
	var lines := PackedStringArray(["# " + head, "", desc, "", "Chapters"])
	lines.append_array(n["chapters"] as PackedStringArray)
	var going: PackedStringArray = YouTube.fit_tags(Array(tags))
	if not going.is_empty():
		lines.append("")
		lines.append("Tags: " + ", ".join(going))
	return write_text("upload", "\n".join(lines) + "\n")


## The YouTube uploads made of this episode, oldest first (`youtube.json`, kept by youtube.gd).
func uploads() -> Array:
	return YouTube.uploads_in(file_of("youtube"))


# --- as a timeline -----------------------------------------------------------------------

## The episode as a [Timeline] on the voice's clock: the intro, each beat and the close a group,
## as long as its words take at the plan's pace ([constant Manuscript.SAID_WORD] a word) or its acts one after another,
## whichever is longer; each act a span on the `time` engine in the lane of the first thing it works ("work" for none), its
## `source` its place in `acts.json`; each `<!-- act: -->` cue a flag in lane "words" at the word it stands before, its `source`
## the passage and the cue's number in it. A first reading: the schedule the show plays ([method BeatsPart.place]) and a kept
## take's word times refine it.
func timeline() -> Dictionary:
	var raw: Variant = read_json("acts") if has("acts") else null
	var acts: Array = (raw as Dictionary).get("acts", []) if raw is Dictionary and (raw as Dictionary).get("acts") is Array \
		else []
	var told := _told_lengths(raw)
	var bare := cardless()
	var plan: Variant = read_json("plan")
	var pos: Array = (((plan as Dictionary).get("spread", {}) as Dictionary).get("positions", []) as Array) \
		if plan is Dictionary and (plan as Dictionary).get("spread") is Dictionary else []
	var beats: Array = [["intro", "Intro", ["say:intro"]]]
	for k in range(1, beat_count() + 1):
		var nm := String((pos[k - 1] as Dictionary).get("name", "")) if k - 1 < pos.size() and pos[k - 1] is Dictionary else ""
		var says := ["say:%d" % k] if bare else ["say:%d" % k, "say:work:%d" % k]
		beats.append([str(k), "%d. %s" % [k, nm] if not nm.is_empty() else "%s %d" % [beat_word(), k], says])
	beats.append(["close", "Close", ["say:close"]])
	var cue := RegEx.create_from_string(CardReading.ACT_MARK)
	var mark := RegEx.create_from_string("<!--.*?-->")
	var groups: Array = []
	var start := 0.0
	for b: Variant in beats:
		var g := Timeline.group(String(b[0]), String(b[1]), start, 0.0, "time")
		var said := 0.0
		for st: Variant in b[2]:
			if not has(String(st)):
				continue
			var text := read_text(String(st))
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
			var length := maxf(float(told.get(Manuscript.slug(String(a.get("name", ""))), 6.0)), 0.1)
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


## What each act of [param raw] (`acts.json`) takes, as its reader is told (as [method TableProducer._acts_of] tells it): its
## length made safe ([method Motions.sanitize_acts]), and a painting act what its strokes take ([method Skins.act_natural]).
## slug -> seconds.
func _told_lengths(raw: Variant) -> Dictionary:
	var out := {}
	if not (raw is Dictionary):
		return out
	var safe := Motions.sanitize_acts(raw, beat_count())
	var doc: Variant = read_json("skin") if has("skin") else null
	var folded := Skins.folded_coats((raw as Dictionary).get("acts", []), doc) if doc is Dictionary else {}
	for a in safe:
		var length := a.length
		if doc is Dictionary:
			var natural := Skins.act_natural(a, doc, read_json("table"),
				FileAccess.file_exists(dir.path_join("face_ref.png")), folded)
			if natural > 0.0:
				length = natural
		out[a.name] = length
	return out


## An act's length set by hand (the Timeline's block stretched): act [param i] of `acts.json` made
## [param seconds] long, what stood a version back, and the step kept - Generate never makes a hand's edit over. "" done.
func set_act_length(i: int, seconds: float) -> String:
	var raw: Variant = read_json("acts")
	var acts: Variant = (raw as Dictionary).get("acts") if raw is Dictionary else null
	if not (acts is Array) or i < 0 or i >= (acts as Array).size() or not ((acts as Array)[i] is Dictionary):
		return "there is no act %d to set" % (i + 1)
	((acts as Array)[i] as Dictionary)["length"] = snappedf(clampf(seconds, 0.3, Motions.MAX_LENGTH), 0.01)
	var err := write_json("acts", raw)
	return err if not err.is_empty() else set_kept("acts", true)


## A cue moved by hand (the Timeline's flag dragged): cue [param n] of passage [param step] put before the word said [param at]
## seconds into the passage (at [constant Manuscript.SAID_WORD] a word), what stood a version back, and the passage kept. ""
## done.
func move_cue(step: String, n: int, at: float) -> String:
	var text := read_text(step)
	var cues := RegEx.create_from_string(CardReading.ACT_MARK).search_all(text)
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
	var err := write_text(step, moved.strip_edges() + ("\n" if text.ends_with("\n") else ""))
	return err if not err.is_empty() else set_kept(step, true)


## What is wrong with the episode as it stands, in words - [] for nothing: a step's data that
## does not parse, what the acts' sanitizer says of them, the faults of its Timeline and every cue naming nothing, and each step
## made from something changed since. Reads only: what `--episode-check` prints, in seconds.
func problems() -> PackedStringArray:
	var out := PackedStringArray()
	if not has("plan"):
		out.append("there is no plan here (%s)" % dir)
		return out
	for st: Variant in ["plan", "draw", "table", "acts", "skin", "layers", "model"]:
		if has(st) and read_json(st) == null:
			out.append("%s does not parse as JSON" % file_of(st).get_file())
	if has("acts") and read_json("acts") != null:
		var notes := PackedStringArray()
		Motions.sanitize_acts(read_json("acts"), beat_count(), notes)
		for n in notes:
			out.append("acts: " + n)
	var tl := timeline()
	out.append_array(Timeline.check(tl))
	out.append_array(PackedStringArray(tl.get("problems", [])))
	for st: Variant in steps():
		if stale(String(st)):
			out.append("%s is stale: made from something that has changed since%s"
				% [String(st), " (kept)" if kept(String(st)) else ""])
	return out


# --- what the table is given ------------------------------------------------------------

## The episode as the table draws it, handed to the format beside the script (live, through the Generative panel's book document;
## in a render, through the take's sidecar). Plain data and absolute paths, because a render is a second process with no producer
## in it.
func document() -> Dictionary:
	var plan: Variant = read_json("plan")
	var draw: Variant = read_json("draw")
	var out := {"show": show, "seed": seed, "dir": dir, "plan": plan if plan is Dictionary else {},
		"images": {}, "cards": [],
		# the cards a box's draw left in it (TableProducer._make_draw): the table prints the unseen cards as them
		"left": (draw as Dictionary).get("left", []) if draw is Dictionary and (draw as Dictionary).get("left") is Array else [],
		# how many cards the deck the draw was shuffled from held (0: drawn before the draw counted them)
		"deck_n": int((draw as Dictionary).get("deck_n", 0)) if draw is Dictionary else 0}
	for k: Variant in ["back", "surface", "backdrop"]:
		if has("image:" + k):
			out["images"][k] = file_of("image:" + k)
	# What the session came to: the table's to stage ([WorkGame])
	if has("game"):
		out["game"] = game()
	if draw is Dictionary:
		var spread: Array = (((out["plan"] as Dictionary).get("spread", {}) as Dictionary)
			.get("positions", [])) as Array
		# A layout written into the episode, laid over the plan's positions: where each card lies (CardPositions)
		var laid := {}
		var layout: Variant = read_json("layout")
		for p: Variant in ((layout as Dictionary).get("positions", []) if layout is Dictionary else []):
			if p is Dictionary:
				laid[int((p as Dictionary).get("card", 0))] = p
		var i := 0
		for c: Variant in (draw as Dictionary).get("cards", []):
			i += 1
			# the draw keeps the cards themselves (see TableProducer._make_draw)
			var card := (c as Dictionary).duplicate()
			card["reversed"] = bool(card.get("reversed", false))
			card["righted"] = bool(card.get("righted", false))
			card["jumper"] = bool(card.get("jumper", false))
			card["position"] = (spread[i - 1] as Dictionary).duplicate() if i - 1 < spread.size() \
				and spread[i - 1] is Dictionary else {}
			if laid.has(i):
				for k: Variant in ["x", "z", "yaw", "face"]:
					if (laid[i] as Dictionary).has(k):
						(card["position"] as Dictionary)[k] = laid[i][k]
			var design: Variant = read_json("design:%d" % i)
			card["booklet"] = (design as Dictionary).get("booklet", {}) if design is Dictionary else {}
			# a written card's writing, which its face is ([constant TableLook.FRAMES] `written`)
			if design is Dictionary and (design as Dictionary).get("writing") is Dictionary:
				card["writing"] = (design as Dictionary)["writing"]
			card["art"] = file_of("image:card:%d" % i) if has("image:card:%d" % i) else ""
			(out["cards"] as Array).append(card)
	return out
