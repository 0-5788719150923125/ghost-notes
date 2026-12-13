extends ShowProducer
class_name TableProducer

## TableProducer - the table's makers: what makes each step of a table show's episode, its prompts and its tools.
##
## The loop is [ShowProducer]'s: every [method ShowProducer.tick] starts each step whose inputs exist and whose own file does
## not, and hands a job that ended back here to be checked and written into the episode ([method _land]). The steps are the
## episode's ([method TableEpisode.steps]); each is made by the `_make_*` its row's key calls here ([method _make_step]), and its
## row of [constant StepGraph.STEPS] says who that is, whether it is made with no agent and whether a draft of it resumes:
##
##   plan       the producer plans the episode: title, angle, how many cards (the spread), the deck's whole look
##   draw       the deck is shuffled and cut (here, from the seed - no agent touches it)
##   design:K   the deck's creator draws up card K: its illustration and its booklet entry
##   image:*    the painter makes the back, the cloth, the room, then each card in turn
##   check:K    the art director looks at card K's painting beside what it was asked to show and what
##              is printed with it, and keeps it or sends it back to be painted again
##   table      the set dresser sets the reader's table, looking at the cloth - and, given a writer
##              that takes tools, looking at what it builds as it builds it ([SetDresserTools])
##   say:intro  the reader opens the video, shuffling, knowing no card
##   say:K      the reader turns over card K - knowing cards 1..K and what it said before, and
##              looking at card K's painting, so the words are about the picture on screen
##   say:close  the reader closes, with the whole spread on the table
##   acts       the puppeteer blocks the work the plan has done at the table (next/table_work.md), on the
##              set table with the cards as drawn - through [PuppeteerTools] when its writer takes tools
##   say:work:K the reader talks card K's work through as it is done, told its acts and no later beat's
##   script     the passages and the marks between them, ready for the voice
##   solve      work a computer checks, where the plan fixes a problem ([SolverTools], next/desk.md): the solver works it
##              with a lab notebook, Lean checks and runs of code before the table is set, and the puppeteer and the reader
##              are handed what it really found ([method _plan]'s `worked`)
##   ink        what the work writes that TeX lays out - a formula, a drawing, words with math - laid out once the acts are
##              blocked ([WorkInk], here, no agent)
##   prep       a game (next/tabletop.md): the game master prepares, in secret: the world, and every player's sheet and want
##   say:K ...and in a game each is a stretch of the session, played live through [GameTools], the players asked as it goes, the
##   words and the dice written as they happen image:map:K, image:figure:K, image:reveal:K ...painted after it is played: whatever
##   it turned out to need
##
## How many cards, and whether any, are the producer's: the brief says in its own words what its episodes draw, and the plan's
## spread is the draw - as many cards as it has positions, at most [constant SPREAD_MOST].
## New plans keep a runtime range in `minutes`; readers share its word budget at the chosen voice's pace. A generated
## passage substantially below its requested word count is retried, then left failed for review instead of shortening the show.
##
## A show that draws no cards (its producer plans beats, [method TableEpisode.cardless]) is planned in beats: no deck, no design,
## no card painted or checked - the plan, the cloth and the room, the table, the work, and a passage per beat said while its work
## is done.
##
## No cheating: the reader's passages are made strictly in drawing order, each from the passages before it and the cards drawn so
## far ([method _drawn] stops at K), so an early passage is written, and kept, before any later card is put in front of a writer.
## The painter and the designer see the cards they make and nothing of the reading; the reader never sees their prompts, only the
## booklet entry printed for a card that has been turned over.
##
## Nothing runs on its own: [method start] is a person pressing Generate, because every step spends the author's quota, and a
## person asking for one part ([param only]) gets that part - what follows from it waits for Generate. Only the two steps that
## cost nothing and are a pure function of what they follow (the shuffle, assembling the script) come along on their own.
## Further requests join the current run; queued steps wait for their inputs and any inputs being remade farther upstream.
##
## ONE PRODUCER PER EPISODE ([method of]): what it was asked carries on with the settings it was started with, whatever is
## changed meanwhile. A note opened again (a format picked, a card attached or taken off) is a panel built anew: its card
## hands the producer over ([method hand_over]) and the card the note comes up with takes it up where it is.

## A step whose job fails is tried this many more times before the episode stops on it.
const RETRIES := 1
## How much of a refused reply its warning quotes (characters).
const REPLY_QUOTED := 200
## A show's names, filled in its byline ([method _byline]).
const Macros := preload("res://src/core/macros.gd")
## The most beats a show that draws no cards is planned in, between its intro and its close.
const BEATS_MOST := 12
## The most cards an episode draws: a spread planned longer is cut to it ([method _land_plan]).
const SPREAD_MOST := 10
## How many times the art director may send one card's painting back ([method _land_check]): past
## that the last painting stands, and the reader is told what it gets wrong.
const REPAINTS := 2
## Where a set's or an angle's stage guide is kept in its painting's job ([method PageStaging.stage_guide]).
const STAGE_GUIDE := "stage_guide.png"
## The picture painted first is painted again in this many layers at the least and the most ([method _land_layers]).
const LAYERS_LEAST := 3
const LAYERS_MOST := 16
## The most lines a written card's designer may write on it ([method _land_design]).
const WRITING_MOST := 16
## How much of the deck goes into a card's references: the back, the first card (which set the
## hand) and the most recent - the [Illustrations] chain, for the same reason: more attachments
## make a painter worse at matching, not better.
const CHAIN_MAX := 2
## The chance the first card is a jumper, when the plan lets one fly (`staging.jumpers`).
const JUMPER_CHANCE := 0.3
## Characters that are notation, never words: a voice is never handed them ([method notation_in]).
const NOTATION := ["$", "\\", "^", "_", "{", "}"]
## The rows' facts under the names what reads them uses: the steps made here with no agent ([method StepGraph.local_of]), who
## makes each kind of step ([method StepGraph.makers]) and the tools each resumable step resumes with ([method
## StepGraph.resumes_of]).
static var LOCAL: Array = StepGraph.STEPS.keys().filter(func(k: String) -> bool: return StepGraph.local_of(k))
static var MAKERS: Dictionary = StepGraph.makers()
static var RESUMABLE: Dictionary = _resumable_rows()
## The solver, tried more: a safeguard sometimes stops a sound run part way, and its run is the episode's work. It may work this
## long (seconds).
const SOLVE_RETRIES := 2
const SOLVE_TIMEOUT := 3600
## The most figures' own pictures a page of a game's book is painted beside ([method _page_refs]); its earlier pages are
## [constant TableEpisode.PAGE_WINDOW] more.
const PAGE_FIGURES := 3
## How much of the story a page's painter is told, in words: what was said just before the page came up, and what is said over it
## ([method page_story]).
const STORY_BEFORE := 90
const STORY_OVER := 120
## Beside a sticker's painting, what it was painted for ([method _painted_fits]).
const KEY_SIDE := ".key"
## Beside a character's model as painted: the digest of the sheet its author painted of it, where it was painted from one.
const SHEET_SIDE := ".sheet"

## The episode it makes ([member ShowProducer.made], typed). Its [member ShowProducer.spec]: {title, byline, names, brief, deck,
## chooses, writer, painter} - how many cards are drawn, whether they come up reversed and whether one jumps are the plan's
## ([method _land_plan], [method TableLook.staging_of]), never the author's.
var episode: TableEpisode
## One layer laid again ([method lay_layer]; next/editing.md step 4): its index from 0, -1 for the whole painting.
var skin_layer := -1


func _init(ep: TableEpisode, sp: Dictionary) -> void:
	episode = ep
	made = ep
	spec = sp


static func _resumable_rows() -> Dictionary:
	var out := {}
	for key: Variant in StepGraph.STEPS:
		if not StepGraph.resumes_of(key).is_empty():
			out[key] = StepGraph.resumes_of(key)
	return out


## The producer for [param ep]: the one making it now, else a new one.
static func of(ep: TableEpisode) -> TableProducer:
	var p: TableProducer = _live.get(ep.dir)
	if p != null and (p.running or p.busy() or not p.again.is_empty()):
		return p
	_live.erase(ep.dir)
	return TableProducer.new(ep, {})


## Make what is missing ([method ShowProducer.begin]), [param layer] the one layer of the painting laid again ([member
## skin_layer]) where it is one.
func start(steps: Array = [], remake := false, note := "", layer := -1, follow := false) -> void:
	# a direction too long for an agent stops the run, on its step, until it is shortened
	var over := Direction.problem(String(spec.get("direction", "")))
	if not over.is_empty():
		_errors["direction"] = over
		changed.emit()
		return
	_errors.erase("direction")
	if not (running or busy() or not again.is_empty()) or layer >= 0:
		skin_layer = layer
	begin(steps, remake, note, follow)


## An episode takes up the direction as its plan is first made ([Direction]): the Direction card's words, handed in the spec
## (`direction`), written into an episode that has no plan and no direction yet - its first step, recorded as the author's. A made
## episode keeps its own; taking the card up again into it is its row's ⟳ ([method _make]).
func _take_direction() -> void:
	var d := String(spec.get("direction", "")).strip_edges()
	if d.is_empty() or episode.has("plan") or episode.has("direction"):
		return
	var err := episode.write_text("direction", d + "\n")
	if not err.is_empty():
		push_warning("ghost: table direction - %s" % err)
		return
	_made("direction", "author")


## [param system] (an agent's system prompt) with where the author took this episode after it ([method TableEpisode.direction],
## rules/table/show.md `direction`) and the references it is made with ([method TableEpisode.references], `references`) -
## every agent behind the episode told them, above the brief, but [param step]'s own where it writes the references - or as it
## is, given none.
func with_direction(system: String, step := "") -> String:
	var d := episode.direction()
	var out := system if d.is_empty() else system + "\n\n" + Rules.say("table/show.direction", {"direction": d})
	var refs := References.text_of(episode.references()) if step != References.STEP else ""
	return out if refs.is_empty() else out + "\n\n" + Rules.say("table/show.references", {"references": refs})


## What [param step]'s agent is doing now ([method AgentJobs.activity]); "" when it is not being made.
func activity_of(step: String) -> String:
	if _hosts.has(step) and (_hosts[step] as Dictionary).get("poser") is PoseMaker:
		return ((_hosts[step] as Dictionary)["poser"] as PoseMaker).activity()
	if _hosts.has(step) and step == "ink":
		return "laying out what is written with TeX"
	if _hosts.has(step) and bool((_hosts[step] as Dictionary).get("cut", false)):
		return "cutting it off its ground"
	if _hosts.has(step):
		# (...the painter host's last line: which layer, how far)
		var lines := FileAccess.get_file_as_string(String((_hosts[step] as Dictionary)["log"])).strip_edges().split("\n")
		return "the painter: " + String(lines[lines.size() - 1]).strip_edges() if not lines.is_empty() \
			else "the painter is starting"
	if _waiting.has(step):
		return String(_waiting[step])
	if not _jobs.has(step):
		return ""
	var said := AgentJobs.activity(String(_jobs[step]))
	# ...and the solver's checks and runs so far
	var t: Dictionary = _tools.get(step, {})
	if not t.is_empty() and t["set"] is SolverTools:
		var set: SolverTools = t["set"]
		if set.checks > 0:
			said += " · %d Lean check%s" % [set.checks, "" if set.checks == 1 else "s"]
		if set.runs > 0:
			said += " · %d run%s" % [set.runs, "" if set.runs == 1 else "s"]
	return said


# --- what the loop asks of the table ------------------------------------------------------------

## [param step] made by its row's maker: the draw and the script, made here, finished with what they return.
func _make_step(step: String) -> void:
	match StepGraph.row_of(step):
		"direction":
			_make_direction()
		"references":
			_make_references()
		"plan":
			_make_plan()
		"draw":
			_finish(step, _make_draw())
		"prep":
			_make_prep()
		"diorama", "minis":
			_make_models(step)
		"model":
			_make_model()
		"solve":
			_make_solve()
		"design:K":
			_make_design(int(StepPlan.k_of(step)))
		"table":
			if episode.own_set():
				_land_own_table()
			else:
				_make_table()
		"check:face":
			_make_face_check()
		"layers":
			_make_layers()
		"skin":
			_make_skin()
		"acts":
			_make_acts()
		"ink":
			_make_ink()
		"check:K":
			_make_check(int(StepPlan.k_of(step)))
		"say:intro", "say:K", "say:work:K", "say:close":
			_make_say(step.substr(step.find(":") + 1))
		"script":
			_finish(step, _make_script())
		"check:set:K", "check:angle:K", "check:model:K", "check:pose:K", "check:thing:K":
			_make_sticker_check(step)
		"kit:K":
			_make_kit(step)
		"poses:K":
			_make_poses(step)
		"page_look":
			_make_page_look()
		"acting":
			_make_acting()
		var key when key.begins_with("image:"):
			_make_image(step)


func _by(step: String) -> String:
	return StepGraph.by_of(step)


func _local(step: String) -> bool:
	return StepGraph.local_of(step)


func _resumable(step: String) -> String:
	return StepGraph.resumes_of(step)


## The depth may stay missing: a height map that does not lie under the painting is removed ([method _land_height]).
func _optional(step: String) -> bool:
	return step == "image:height"


func _opening() -> void:
	_take_direction()


func _job_label(step: String) -> String:
	return "table %s" % step


## A sticker cut off its ground once its painting has landed ([method _start_cut]).
func _go_on(step: String) -> void:
	_start_cut(step)


## A character's poses being painted into its bank ([method _make_poses]) end when its maker is done; any other host when its
## process is.
func _host_ended(step: String, h: Dictionary) -> bool:
	if h.get("poser") is PoseMaker:
		var m: PoseMaker = h["poser"]
		m.pump()
		return not m.busy()
	return super(step, h)


func _end_host(step: String, h: Dictionary) -> void:
	if h.get("poser") is PoseMaker:
		(h["poser"] as PoseMaker).stop()
		return
	super(step, h)


## A host ended ([param h]): a character's poses painted into its bank, a sticker cut off its ground ([method _start_cut]), TeX's
## layout of what the work writes, or the painter host's skin.
func _land_host(step: String, h: Dictionary) -> void:
	if h.get("poser") is PoseMaker:
		var m: PoseMaker = h["poser"]
		var why := m.error if not m.error.is_empty() else _keep_poses(step, m.where, Array(m.wanted))
		if not why.is_empty():
			_errors[step] = "%s's poses: %s" % [m.name, why]
		else:
			_made(step, "painter")
		return
	# ...a sticker cut off its ground; a painting that will not cut is painted again, as a painting that failed is, until it is
	# out of tries
	if bool(h.get("cut", false)):
		var cut := _land_cut(step, h)
		if not cut.is_empty():
			push_warning("ghost: table %s - %s" % [step, cut])
			Files.remove(episode.painted_of(step))
			Files.remove(episode.painted_of(step) + KEY_SIDE)
			if int(_tries.get(step, 0)) > RETRIES:
				_errors[step] = cut
		else:
			_made(step, "painter")
		return
	# ...tex's layout of what the work writes: ghost's own, no painter's
	if step == "ink":
		var why := _land_ink(h)
		if not why.is_empty():
			_errors[step] = why
			push_warning("ghost: table ink - %s" % why)
		else:
			_made("ink", "code")
		return
	var err := _land_skin_host(h)
	if not err.is_empty():
		_errors[step] = err
		# ...said in the log as an agent's failure is, with the host's own last lines (its traceback), or it shows only on the
		# card
		push_warning("ghost: table %s - %s" % [step, err])
		var tail := FileAccess.get_file_as_string(String(h["log"])).strip_edges().split("\n")
		print("ghost: table %s - the painter's log (%s) ends:\n%s"
			% [step, String(h["log"]), "\n".join(tail.slice(maxi(tail.size() - 12, 0)))])
	else:
		_made(step, "painter host")


## Before checkpoints existed, Work's journal kept every completed edit and watch.
func _legacy_resume(step: String, dir: String) -> Dictionary:
	return _legacy_work(dir) if step == "acts" and not episode.has(step) else {}


## A cancelled solver run can finish writing its numbered evidence before returning to the closed endpoint: that evidence is kept
## and its budget charged even though its reply was not delivered.
func _resumed(_step: String, toolset: Object) -> void:
	if toolset is SolverTools:
		(toolset as SolverTools).runs = maxi((toolset as SolverTools).runs, (toolset as SolverTools)._runs().size())


func _resume_note(step: String) -> String:
	return "SAVED NOTEBOOK:\n" + episode.read_text("notebook") if step == "solve" else ""


# --- making one step ---------------------------------------------------------------------

## [param prompt] for [param step], with the author's note where it was asked again with one ([member asked]).
func _with_asked(step: String, prompt: String) -> String:
	return prompt if not asked.has(step) else prompt + "\n\n" + Rules.say("table/show.asked", {"note": String(asked[step])})


## All inputs, including pictures and direction: a draft is resumed only against the same episode.
func _resume_inputs(step: String) -> Dictionary:
	var out := {}
	for key: Variant in episode.needs(step) + ["direction"]:
		out[String(key)] = episode.digest(String(key))
	return out


func _legacy_work(dir: String) -> Dictionary:
	var entries := AgentResume.history(dir)
	if entries.is_empty() or not FileAccess.file_exists(dir.path_join("prompt.txt")):
		return {}
	# No old fingerprint exists: be conservative about inputs edited since the run began.
	var began := int((entries[0] as Dictionary).get("at", 0))
	for key: Variant in episode.needs("acts") + ["direction"]:
		var path := episode.file_of(String(key))
		if FileAccess.file_exists(path) and int(FileAccess.get_modified_time(path)) > began:
			return {}
	var images := 0
	for entry: Dictionary in entries:
		for name: Variant in entry.get("images", []):
			images = maxi(images, String(name).trim_prefix("look_").get_basename().to_int())
	var system := dir.path_join("system.txt")
	return {"legacy": true, "entries": entries,
		"checkpoint": {"calls": entries.size(), "images": images, "log_bytes": FileAccess.get_size(dir.path_join("tools.jsonl"))},
		"request": {"version": AgentResume.VERSION, "step": "acts", "script": StepGraph.resumes_of("acts"), "spec": spec,
			"inputs": _resume_inputs("acts"), "from": episode.made_from("acts"), "output": "",
			"job": {"kind": "text", "backend": String(spec.get("writer", "claude")), "tier": "best",
				"system": FileAccess.get_file_as_string(system) if FileAccess.file_exists(system) else "",
				"prompt": FileAccess.get_file_as_string(dir.path_join("prompt.txt")), "images": [],
				"model": String(spec.get("writer_model", "")), "effort": String(spec.get("writer_effort", ""))}}}


## Create only known authoring tools, keeping their files. Live renderers and processes are rebuilt;
## the saved data, counters, draft order and submit guards are restored before tools are served.
func _resume_tools(step: String, saved_spec: Dictionary) -> Object:
	var dir := episode.job_dir(step)
	match step:
		"acts":
			return PuppeteerTools.new(episode, _plan(), dir, episode.read_json("table"), true)
		"table":
			return SetDresserTools.new(episode, _plan(), dir, String(saved_spec.get("title", "")),
				_byline(), saved_spec.get("fixed", {}), true)
		"model":
			return ModelTools.new(dir, true)
		"skin":
			var tools := DecoratorTools.new(dir, Skins.skins_of(episode.read_json("table")), true)
			tools.reference = episode.dir.path_join("face_ref.png") if episode.has("image:face") else ""
			return tools
		"solve":
			return SolverTools.new(episode, episode.problem(), dir)
	return null


## The direction taken up again from the card (its row's ⟳): what was made from the old words goes stale.
func _make_direction() -> void:
	_finish("direction", episode.write_text("direction", String(spec.get("direction", "")).strip_edges() + "\n"))


## The references the episode is made with, written from the brief ([References], rules/table/references.md): of those it stands
## on ([method References.of_episode]: its own, or the episode's it was begun from) each locked one is kept as it is and the
## writer writes the rest anew; carried with every one locked, they are this episode's as they stand, nothing asked. The pictures
## of the look the author attached on the Pictures card ([method Illustrations.references]) are shown to this writer alone, who
## writes the look from them: every agent after works from the words.
func _make_references() -> void:
	var of := References.of_episode(episode.dir)
	var stands: Dictionary = of["block"]
	var kept := References.locked_of(stands, EpisodeOwn.read(episode.dir))
	# ...every one locked stands as it is, but what a deleted episode left is only what was locked: the rest is written anew
	if not again.has(References.STEP) and not bool(of.get("kept", false)) and not kept.is_empty() \
			and kept.size() == References.entries(stands).size():
		_finish(References.STEP, episode.write_json(References.STEP, {"entries": kept}))
		return
	var shown := Illustrations.references("image")
	var p := TablePrompts.references(String(spec.get("title", "")), String(spec.get("brief", "")), kept, shown.size())
	var images: Array = []
	for i in shown.size():
		images.append({"path": ProjectSettings.globalize_path(String(shown[i])), "flip": false, "edge": TextGen.LOOK_EDGE,
			"label": Rules.say("table/references.style_picture", {"n": i + 1})})
	p["images"] = images
	_submit_text(References.STEP, p, "best")


## The references written ([method _make_references]): the locked ones as they stood, then each the writer wrote, made a new entry
## (one of an unknown kind, or named as a kept one of its kind is, left out). "" kept, else why not.
func _land_references(text: String) -> String:
	var d: Variant = TextGen.extract_json(text)
	var wrote: Variant = (d as Dictionary).get("references") if d is Dictionary else d
	if not (wrote is Array):
		return "the references were not JSON"
	var kept := References.locked_of(References.of_episode(episode.dir)["block"], EpisodeOwn.read(episode.dir))
	var block := {"entries": kept}
	var named := {}
	for e: Dictionary in kept:
		named["%s|%s" % [String(e["kind"]), String(e.get("title", "")).strip_edges().to_lower()]] = true
	for w: Variant in wrote:
		var r: Dictionary = w if w is Dictionary else {}
		var kind := String(r.get("kind", ""))
		var title := String(r.get("title", "")).strip_edges()
		var at := "%s|%s" % [kind, title.to_lower()]
		if not References.KINDS.has(kind) or title.is_empty() or named.has(at):
			continue
		named[at] = true
		var made := References.added(block, kind, title, String(r.get("text", "")))
		block = References.edited(made["block"], String(made["made"]), "called", ", ".join(Array(References.called_of(r))))
	return episode.write_json(References.STEP, block)


## The table of a format that sets it itself (a desk's pad and pen, the studio's things), landed as a set dresser's table is.
func _land_own_table() -> void:
	var own: Variant = _format_answer("own_table")
	_finish("table", _land_table(JSON.stringify(own)) if own is Dictionary else "the format has no table of its own")


## [param extra]: more of the job's spec - its tools and their timeout (see [method _make_table]).
## Whether the writer picked, on the model picked for it, takes tools ([method AgentBackend.takes_tools]).
func _writer_takes_tools() -> bool:
	return TextGen.make(String(spec.get("writer", "claude"))).takes_tools(String(spec.get("writer_model", "")))


func _submit_text(step: String, p: Dictionary, tier: String, extra: Dictionary = {}) -> void:
	_tries[step] = int(_tries.get(step, 0)) + 1
	if not p.has("system") or not p.has("prompt"):
		_errors[step] = "its prompt could not be built (see the log)"
		_close_tools(step)
		return
	var job := {"kind": "text", "backend": String(spec.get("writer", "claude")),
		"tier": tier, "dir": episode.job_dir(step), "system": with_direction(String(p["system"]), step),
		"prompt": _with_asked(step, String(p["prompt"])), "images": p.get("images", []), "label": "table %s" % step,
		"model": String(spec.get("writer_model", "")), "effort": String(spec.get("writer_effort", ""))}
	job.merge(extra, true)
	var t: Dictionary = _tools.get(step, {})
	if not t.is_empty() and not AgentResume.fields(t["set"]).is_empty():
		var saved := job.duplicate(true)
		saved.erase("tools_url")
		var err := AgentResume.write_json(episode.job_dir(step).path_join(AgentResume.REQUEST), {
			"version": AgentResume.VERSION, "step": step, "script": ((t["set"] as Object).get_script() as Script).resource_path,
			"job": saved, "spec": spec, "inputs": _resume_inputs(step), "from": _from.get(step, {}),
				"output": episode.digest(step)})
		if not err.is_empty():
			_errors[step] = err
			_close_tools(step)
			return
	var id: String = _submit_job.call(job)
	if id.is_empty():
		_errors[step] = "this session cannot start agents (read-only)"
		_close_tools(step)
		return
	_jobs[step] = id


## [param target]: where the picture goes, the step's own file unless given (a sticker's painting, cut into the step's file
## after).
func _submit_image(step: String, prompt: String, refs: Array, target := "") -> void:
	_tries[step] = int(_tries.get(step, 0)) + 1
	# (the painter writes its picture straight over the one there: that one a version back first)
	episode.keep_version(step)
	var id := AgentJobs.submit({"kind": "image", "backend": String(spec.get("painter", "codex")),
		"dir": episode.job_dir(step), "prompt": _with_asked(step, prompt), "refs": refs,
		"target": episode.file_of(step) if target.is_empty() else target, "label": "table %s" % step,
		"model": String(spec.get("painter_model", "")), "effort": String(spec.get("painter_effort", ""))})
	if id.is_empty():
		_errors[step] = "this session cannot start agents (read-only)"
		return
	_jobs[step] = id


## The show's byline as this episode shows it under the show's name: its macros filled from the show's names (the spec's
## `names`: title, author, book) and this episode's title and seed - what the set dresser is told and its preview draws.
func _byline() -> String:
	var v: Dictionary = (spec["names"] as Dictionary).duplicate() if spec.get("names") is Dictionary else {}
	v["episode"] = String(_plan().get("episode_title", "")).strip_edges()
	v["seed"] = str(episode.seed)
	return Macros.line(String(spec.get("byline", "")), v)


func _plan() -> Dictionary:
	var p: Variant = episode.read_json("plan")
	if not (p is Dictionary):
		return {}
	# ...the deliveries its script may say, as the note's Voice card has them ([method ReadingPanel.delivery_told])
	if not String(spec.get("deliveries", "")).is_empty():
		(p as Dictionary)["deliveries_told"] = String(spec["deliveries"])
	# ...what is being built, for everyone after whoever designed it ([method TableEpisode.model_words])
	var words := episode.model_words()
	if not words.is_empty():
		(p as Dictionary)["model_words"] = words
	# ...the show's fixed things, standing on every table as its brief writes them ([FixedTable])
	var fixed: Dictionary = spec.get("fixed", {}) if spec.get("fixed") is Dictionary else {}
	if not (fixed.get("things", []) as Array).is_empty():
		var said := PackedStringArray()
		var to_place := PackedStringArray()
		for t: Variant in fixed["things"]:
			if not (t is Dictionary):
				continue
			if (t as Dictionary).has("at"):
				said.append("\"%s\" at %s" % [String((t as Dictionary).get("name", "")), JSON.stringify((t as Dictionary)["at"])])
			else:
				# ...and those written with no place, which the set dresser places
				to_place.append("\"%s\"" % String((t as Dictionary).get("name", "")))
		if not said.is_empty():
			(p as Dictionary)["fixed_things"] = ", ".join(said)
		if not to_place.is_empty():
			(p as Dictionary)["fixed_to_place"] = ", ".join(to_place)
	# ...AND what is painted, element by element, for whoever lays it on ([Skins])
	var doc: Variant = episode.read_json("skin") if episode.has("skin") else null
	if doc is Dictionary:
		var lines := PackedStringArray()
		for g: Variant in (doc as Dictionary).get("designs", []):
			if not (g is Dictionary):
				continue
			var gd: Dictionary = g
			var fr: Array = gd.get("frame", [150.0, 210.0])
			var made := Skins.sanitize(gd, Vector2(float(fr[0]), float(fr[1])))
			lines.append(Rules.say("table/puppeteer.painted_design", {"name": made["name"], "thing": gd.get("thing", ""),
				"part": String(gd.get("part", ""))}))
			lines.append_array(Skins.summary(made, Vector2(float(fr[0]), float(fr[1]))))
		if not lines.is_empty():
			(p as Dictionary)["painted_design"] = "\n".join(lines)
	# ...AND the work really done, where the plan fixed a problem and the solver worked it ([TablePrompts.worked_vars]): for the
	# puppeteer, who writes it at the table, and the reader, who talks it through
	if episode.wants_solve() and episode.has("solve"):
		(p as Dictionary)["worked"] = {"problem": episode.problem(), "solve": episode.solved(),
			"notebook": episode.read_text("notebook"),
			"proof": episode.read_text("proof"), "runs": episode.read_json("runs") if episode.read_json("runs") is Array else [],
			"data": episode.read_json("data") if episode.read_json("data") is Dictionary else {}}
	return p


func _look() -> Dictionary:
	var l: Variant = _plan().get("look", {})
	return l if l is Dictionary else {}


## The deck the show reads with (see [CardDeck]): the one its brief lists, handed over in the spec -
## or, when the producer chooses it (`chooses`, [method CardDeck.chooses]), the one in this episode's
## plan, and none before the plan is made. No deck is built in.
func _deck() -> Array:
	var d: Variant = _plan().get("deck", []) if bool(spec.get("chooses", false)) else spec.get("deck", [])
	return d if d is Array else []


## The most cards this episode may draw: [constant SPREAD_MOST], and never more than the show's own deck
## holds - a deck the producer chooses is made for the spread, at least twice its size ([method _land_box]).
func _spread_most() -> int:
	return SPREAD_MOST if bool(spec.get("chooses", false)) else mini(SPREAD_MOST, _deck().size())


func _make_plan() -> void:
	var p := TablePrompts.producer(String(spec.get("title", "")), String(spec.get("brief", "")),
		episode.seed, Fonts.FACES, TableLook.frames(), TableEpisode.archive(episode.show, episode.seed), _deck(),
			bool(spec.get("chooses", false)),
		String(spec.get("uploads_as", "")), _spread_most(), _offers())
	_submit_text("plan", p, "best")


## The shuffle and the cut, from the seed alone - and, in a show that draws no cards, a draw of none.
func _make_draw() -> String:
	var plan := _plan()
	if TableLook.cardless(plan):
		return episode.write_json("draw", {"seed": episode.seed, "cards": [], "left": [], "deck_n": 0})
	var n := ((plan.get("spread", {}) as Dictionary).get("positions", []) as Array).size()
	if n <= 0:
		return "the plan has no spread"
	# the show's own deck, shuffled from the seed - and each card written into the draw, so the
	# episode keeps the cards it drew whatever the show's deck becomes later
	var deck := CardDeck.shuffled(_deck(), episode.seed, TableLook.reverses(plan))
	if deck.size() < n:
		return "the deck has %d cards and this spread needs %d (the plan was made for a bigger deck: New episode)" \
			% [deck.size(), n]
	var jumper := jumps(episode.seed, plan)
	var read := TableLook.reads_reversed(plan)
	var cards: Array = []
	for i in n:
		var c: Dictionary = (deck[i] as Dictionary).duplicate()
		c["jumper"] = jumper and i == 0
		# A card that came out upside down and is righted in the hand is read the right way up
		if bool(c.get("reversed", false)) and not read:
			c["reversed"] = false
			c["righted"] = true
		cards.append(c)
	# ...and, of a box, the cards it left in: what the table prints the cards nobody drew as
	# (CardsPart._left_in). The table's alone - no writer is handed a card that was not drawn.
	var left: Array = []
	if String(TableLook.staging_of(plan)["source"]) == "box":
		for card: Dictionary in deck.slice(n):
			left.append({"key": card.get("key", ""), "name": card.get("name", ""), "numeral": card.get("numeral", ""),
				"group": card.get("group", ""), "series": card.get("series", ""), "meaning": card.get("meaning", "")})
	# ...and how many cards the deck held: the table stands, shuffles and washes that many
	# (TablePlan.deck_count)
	return episode.write_json("draw", {"seed": episode.seed, "cards": cards, "left": left, "deck_n": deck.size()})


## Whether a card jumps in episode [param seed], staged by [param plan]: the plan lets one fly
## (`staging.jumpers`, the producer's choice), and the seed says whether one does - how the reading
## goes, never which card. a jumper flies out of a shuffle: never out of a box, and never into a card
## not drawn by hand.
static func jumps(seed: int, plan: Dictionary) -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, "tarot-jumper"])
	var jumper := bool(TableLook.staging_of(plan)["jumpers"]) and rng.randf() < JUMPER_CHANCE
	var listed: Array = ((plan.get("spread", {}) as Dictionary).get("positions", []) as Array) \
		if plan.get("spread") is Dictionary else []
	var first_pos: Variant = listed[0] if not listed.is_empty() else {}
	if first_pos is Dictionary and String((first_pos as Dictionary).get("comes", "drawn")) != "drawn":
		jumper = false
	return jumper


## Card [param k] (1-based) as drawn: the deck's card, the way up it came, its place in the
## spread and - once designed - its booklet entry.
func _card(k: int) -> Dictionary:
	var draw: Variant = episode.read_json("draw")
	if not (draw is Dictionary):
		return {}
	var list: Array = (draw as Dictionary).get("cards", [])
	if k < 1 or k > list.size():
		return {}
	var card := (list[k - 1] as Dictionary).duplicate()
	card["reversed"] = bool(card.get("reversed", false))
	card["righted"] = bool(card.get("righted", false))
	card["jumper"] = bool(card.get("jumper", false))
	var design: Variant = episode.read_json("design:%d" % k)
	if design is Dictionary:
		card["booklet"] = (design as Dictionary).get("booklet", {})
		card["art"] = String((design as Dictionary).get("art", ""))
		if (design as Dictionary).get("writing") is Dictionary:
			card["writing"] = (design as Dictionary)["writing"]
	return card


## The cards the reader may know at a step: those turned over so far - 1..k for card k, none for
## the intro, all of them for the close. The only way a card reaches a reader prompt. (None at all in
## a show that draws none.)
func _drawn(upto: int) -> Array:
	var out: Array = []
	for k in range(1, mini(upto, episode.card_count()) + 1):
		out.append(_card(k))
	return out


## Card [param k]'s design, shown the pictures of the cards designed before it in this draw (so the designs do not repeat each
## other's poses).
func _make_design(k: int) -> void:
	var card := _card(k)
	var siblings: Array = []
	for j in range(1, k):
		var c := _card(j)
		if not String(c.get("art", "")).is_empty():
			siblings.append({"k": j, "name": String(c.get("name", "")), "art": String(c["art"])})
	var p := TablePrompts.designer(String(spec.get("title", "")), String(spec.get("brief", "")),
		TableLook.look_of(_look(), card), card, TableLook.reads_reversed(_plan()) or bool(card.get("reversed", false)),
		TableEpisode.archive(episode.show, episode.seed),
		String(TableLook.staging_of(_plan())["text"]), siblings)
	_submit_text("design:%d" % k, p, "fast")


func _make_image(step: String) -> void:
	var look := _look()
	# the painter saves into its own job directory; the queue moves the picture into the episode
	# whole (see AgentJobs.paint_target)
	var target := AgentJobs.paint_target(episode.job_dir(step))
	var parts := step.split(":")
	var printed := String(TableLook.staging_of(_plan())["text"]) == "back"
	if parts.size() == 3 and String(parts[1]) == "card":
		var k := int(parts[2])
		var design: Variant = episode.read_json("design:%d" % k)
		var art := String((design as Dictionary).get("art", "")) if design is Dictionary else ""
		var refs: Array = []
		# In its own printing's hand: that printing's back, and the cards drawn before it in that printing
		var key := episode.printing_of(k)
		var back := "image:back" if key.is_empty() else "image:back:%s" % key
		var has_back := episode.has(back)
		if has_back:
			refs.append(episode.file_of(back))
		var chain: Array = []
		for j in range(1, k):
			if episode.has("image:card:%d" % j) and episode.printing_of(j) == key:
				chain.append(episode.file_of("image:card:%d" % j))
		if chain.size() > CHAIN_MAX:
			chain = [chain[0]] + chain.slice(chain.size() - (CHAIN_MAX - 1))
		refs.append_array(chain)
		# What the art director sent back of this card's earlier paintings, every fault once
		var faults := PackedStringArray()
		for round: Variant in episode.sent_back(k):
			for f in DataPath.strings(round):
				if not faults.has(f):
					faults.append(f)
		_submit_image(step, TablePrompts.card_image(TableLook.look_of(look, _card(k)), _card(k), art, target, has_back,
			chain.size(), String(TableLook.staging_of(_plan())["text"]) == "front", faults), refs)
		return
	if parts.size() == 3 and String(parts[1]) == "back":
		# A printing's own back, even when none of its cards happened to be drawn.
		var name := ""
		for s: Variant in look.get("series", []) if look.get("series") is Array else []:
			if s is Dictionary and TableLook.series_key(String((s as Dictionary).get("name", ""))) == String(parts[2]):
				name = String((s as Dictionary)["name"])
				break
		_submit_image(step, TablePrompts.back_image(TableLook.look_of(look, {"series": name}), target,
			TableLook.reads_reversed(_plan()), printed), [])
		return
	# A sticker book's set, character, pose or thing (next/tabletop.md): painted once and stuck on every page it is in
	if parts.size() == 3 and String(parts[1]) in ["set", "angle", "model", "pose", "thing"]:
		_make_sticker(step, look)
		return
	# What the session asked to have painted ([method TableEpisode.game]), the map's own in its look, a figure's on the card it
	# stands on
	if parts.size() == 3 and TableEpisode.GAME_PICTURES.values().has(String(parts[1])):
		var key := String(TableEpisode.GAME_PICTURES.find_key(String(parts[1])))
		var list: Array = episode.game().get(key, [])
		var k := int(parts[2]) - 1
		var thing: Dictionary = list[k] if k >= 0 and k < list.size() and list[k] is Dictionary else {}
		# ...a page beside what it shares with the story so far, each attachment told what it is for, and told the story around it
		var attached := _page_refs(k + 1, thing) if String(parts[1]) == "page" else []
		var refs: Array = attached.map(func(a: Dictionary) -> String: return String(a["file"]))
		var story := page_story(episode.read_text("script"), _page_event(k + 1), _people()) if String(parts[1]) == "page" else {}
		# ...in the brief's own hand, where it fixes one ([method TablePrompts.hand_of]): the same in every episode
		var hand := String(spec.get("hand", ""))
		var in_hand := look.duplicate()
		if not hand.is_empty():
			in_hand["art"] = hand
			in_hand["own_hand"] = true
		_submit_image(step,
			TablePrompts.game_image(in_hand, String(parts[1]), thing, target, not refs.is_empty(), attached, story,
			String(parts[1]) == "page" and episode.tall()), refs)
		return
	# A layer of the picture painted first: painted over the one before (the bare surface, for the first), the picture itself its
	# guide
	if parts.size() == 3 and String(parts[1]) == "layer":
		_make_layer(step, int(parts[2]), look, target)
		return
	match String(parts[1]):
		"face":
			_make_face(step, look, target)
		"back":
			_submit_image(step, TablePrompts.back_image(look, target, TableLook.reads_reversed(_plan()), printed), [])
		"surface":
			_submit_image(step, TablePrompts.surface_image(look, target), [])
		"height":
			# the painting's depth, redrawn from the painting - an edit of it, checked as it lands
			_submit_image(step, TablePrompts.height_image(look, target), [episode.file_of("image:surface")])
		"backdrop":
			# The view it is asked for, kept beside it: the table projects the picture from the camera's eye, tilted as it was
			# asked, and keeps a picture made before (none beside it) as it always stood
			var view := episode.dir.path_join("backdrop.json")
			var seen := TableLook.backdrop_view(episode.seed)
			Files.write_text(view, JSON.stringify(seen))
			_submit_image(step, TablePrompts.backdrop_image(look, target, seen), [])


# --- a sticker book (next/tabletop.md) ------------------------------------------------------------------------------------------

## Sticker step [param step] made: a set its author painted as a place on the Reference card is that picture ([method
## TableEpisode.place_of]); else kept from the library or an earlier night of this show where the same set, character, pose or
## thing was drawn ([method _reused]); else painted in the show's hand - a set as it is, the rest on a flat ground cut away once
## it lands ([method _start_cut]), a pose beside its character's model. A painting whose cut is owed (its environment was being
## installed), or one made for this very entry that was never cut ([method _painted_fits]), is cut, not painted again - unless it
## is asked for again.
func _make_sticker(step: String, look: Dictionary) -> void:
	if _owed_more.has(step) or (not again.has(step) and not episode.has(step) and _painted_fits(step)):
		_start_cut(step)
		return
	var kind := step.get_slice(":", 1)
	var entry := episode.picture_entry(step)
	if entry.is_empty():
		_errors[step] = "the session names no such picture"
		return
	var place := episode.place_of(int(step.get_slice(":", 2))) if kind == "set" else ""
	if not place.is_empty():
		episode.keep_version(step)
		var copied := Files.copy(place, episode.file_of(step))
		if copied.is_empty():
			_made(step, "reference")
		else:
			_errors[step] = copied
		return
	var by := _reused(step, kind, entry) if kind != "angle" else ""
	if not by.is_empty():
		if episode.has(step):
			_made(step, by)
		else:
			_errors[step] = "what was kept could not be copied in"
		return
	var hand := String(spec.get("hand", ""))
	var in_hand := look.duplicate()
	if not hand.is_empty():
		in_hand["art"] = hand
		in_hand["own_hand"] = true
	var who := {}
	if kind == "angle":
		var w := episode.set_of_angle(step)
		who = (episode.game().get("sets", []) as Array)[w - 1] if w > 0 else {"name": String(entry.get("set", ""))}
	if kind == "pose":
		var m := episode.model_of_pose(step)
		who = (episode.game().get("cast", []) as Array)[m - 1] if m > 0 else {"name": String(entry.get("who", ""))}
	# ...a set or an angle painted to the stage it is seen on: its guide the last image attached
	if kind in ["set", "angle"]:
		var why := Files.save_image(PageStaging.of("front_row").stage_guide(String(entry.get("angle", "")) if kind == "angle" else "wide"),
			episode.job_dir(step).path_join(STAGE_GUIDE))
		if not why.is_empty():
			_errors[step] = why
			return
	var refs := _sticker_refs(step)
	var target := "" if kind in ["set", "angle"] else episode.painted_of(step)
	if not target.is_empty():
		DirAccess.make_dir_recursive_absolute(target.get_base_dir())
		Files.remove(target)
		# ...what it is painted for, beside it: a painting never cut is cut later only for the entry it was made for
		Files.write_text(target + KEY_SIDE, episode.sticker_key(step))
		Files.remove(target + SHEET_SIDE)
		if kind == "model" and not refs.is_empty():
			Files.write_text(target + SHEET_SIDE, episode.sheet_digest(int(step.get_slice(":", 2))))
	# ...told what the art director sent back of its earlier paintings, every fault once ([method _land_check])
	var faults := PackedStringArray()
	for round: Variant in episode.sent_back(TableEpisode.sent_key(step)):
		for f in DataPath.strings(round):
			if not faults.has(f):
				faults.append(f)
	# ...and a character told what it carries, as its `kit:K` step read it
	var k := int(step.get_slice(":", 2)) if kind == "model" else episode.model_of_pose(step) if kind == "pose" else 0
	var carried := CarriedKit.told(episode.kit_of(k)) if k > 0 else ""
	_submit_image(step, TablePrompts.sticker_image(in_hand, kind, entry, AgentJobs.paint_target(episode.job_dir(step)), who,
		String(entry.get("pose", entry.get("angle", ""))), refs.size() > (1 if kind in ["set", "angle"] else 0), faults,
		carried), refs, target)


## What sticker step [param step] is painted beside, in the order its brief names them: an angle's set as first painted (the same
## place, seen from elsewhere), a pose's character as painted, and a set's or an angle's stage guide last.
func _sticker_refs(step: String) -> Array:
	var kind := step.get_slice(":", 1)
	var refs: Array = []
	if kind == "angle":
		var w := episode.set_of_angle(step)
		if w > 0 and episode.has("image:set:%d" % w):
			refs.append(episode.file_of("image:set:%d" % w))
	if kind == "pose":
		var m := episode.model_of_pose(step)
		var painted := episode.painted_of("image:model:%d" % m)
		if m > 0 and FileAccess.file_exists(painted):
			refs.append(painted)
		elif m > 0 and episode.has("image:model:%d" % m):
			refs.append(episode.file_of("image:model:%d" % m))
	# ...a character's model, the sheet its author painted of it, where there is one
	if kind == "model":
		var sheet := episode.sheet_of(int(step.get_slice(":", 2)))
		if not sheet.is_empty():
			refs.append(sheet)
	var guide := episode.job_dir(step).path_join(STAGE_GUIDE)
	if kind in ["set", "angle"] and FileAccess.file_exists(guide):
		refs.append(guide)
	return refs


## The art director's look at sticker painting [param step] (`check:<kind>:K`) as it came in, beside its painter's brief word for
## word and what the painter was given, so what the brief asked and the picture lacks is seen before anything is cut from it or
## stood on it. A picture copied in from one kept ([method _reused]) had no brief here, and stands as it was kept.
## How character K is built and what it carries or wears on its body, read from its looks ([CarriedKit]): what was already read
## from those words, its build among it, is kept as it is; else a writer reads them (rules/cartoon/carried.md `read`).
func _make_kit(step: String) -> void:
	var who := _cast_of(step)
	if who.is_empty():
		_errors[step] = "the session names no such character"
		return
	var looks := String(who.get("looks", ""))
	var kept: Variant = CarriedKit.kept_for(looks)
	var built: Variant = CarriedKit.build_for(looks)
	if kept is Array and built is Dictionary:
		var why := episode.write_json(step, {"carries": kept, "build": built})
		if why.is_empty():
			_made(step, "library")
		else:
			_errors[step] = why
		return
	_submit_text(step, CarriedKit.prompt(String(who.get("name", "")), looks), "fast")


# The cast entry step [param step] (`<kind>:K`) is of, {} for none.
func _cast_of(step: String) -> Dictionary:
	var k := int(step.get_slice(":", 1))
	var cast: Array = episode.game().get("cast", [])
	return cast[k - 1] if k >= 1 and k <= cast.size() and cast[k - 1] is Dictionary else {}


## How a writer read character K is built and what it carries from its looks: kept as the step's file, and for those words in
## the library. "" or why not.
func _land_kit(step: String, text: String) -> String:
	var kit: Variant = CarriedKit.from_reply(text)
	if kit == null:
		return "the reply was not the JSON asked for" if TextGen.extract_json(text) == null \
			else "the reply's JSON has no list of what the character carries"
	var build := CarriedKit.build_from_reply(text)
	var looks := String(_cast_of(step).get("looks", ""))
	if not looks.strip_edges().is_empty():
		CarriedKit.keep(looks, kit, build)
	return episode.write_json(step, {"carries": kit, "build": build})


func _make_sticker_check(step: String) -> void:
	var painting := "image:" + step.trim_prefix("check:")
	var brief := FileAccess.get_file_as_string(episode.job_dir(painting).path_join("prompt.txt")).strip_edges()
	if brief.is_empty():
		var err := episode.write_json(step, {"kept": true, "copied": true})
		if err.is_empty():
			_made(step, "")
		else:
			_errors[step] = err
		return
	var painted := episode.painted_of(painting)
	var images: Array = [{"path": painted if FileAccess.file_exists(painted) else episode.file_of(painting),
		"label": Rules.say("table/art_director.picture_face"), "flip": false, "edge": TextGen.LOOK_EDGE}]
	var refs := _sticker_refs(painting)
	for i in refs.size():
		images.append({"path": refs[i], "label": Rules.say("table/art_director.picture_given", {"n": i + 1}), "flip": false,
			"edge": TextGen.LOOK_EDGE})
	var p := TablePrompts.sticker_check(String(spec.get("title", "")), String(spec.get("brief", "")), brief, refs.size())
	p["images"] = images
	_submit_text(step, p, "best")


## A character's poses (`poses:K`): what the episode needs of it ([method TableEpisode.poses_for]: its starter, what its pages
## stand it in, the closes of its waist-up pages, what its acting asked) where its bank ([PoseMaker], kept with its puppet in the
## library for every later night) lacks any of it, painted over the stand-in from its model as painted and cut into the bank,
## with its faces on each view's head ([method PoseMaker.faces_lack]); where the bank has it all already, only written down. A
## drawing an acting beat asked for is painted told that beat's moment. The step's file says which bank and which poses.
func _make_poses(step: String) -> void:
	var k := int(step.get_slice(":", 1))
	var cast: Array = episode.game().get("cast", [])
	if k < 1 or k > cast.size():
		_errors[step] = "the session names no such character"
		return
	var name := String((cast[k - 1] as Dictionary).get("name", ""))
	var wanted := episode.poses_for(k)
	var bank := PoseBank.folder_of(name)
	var bad := PoseMaker.unknown(Array(wanted))
	if not bad.is_empty():
		_errors[step] = "%s's poses: %s" % [name, bad]
		return
	var model := "image:model:%d" % k
	var front := episode.painted_of(model) if FileAccess.file_exists(episode.painted_of(model)) else episode.file_of(model)
	# ...kept as it is where it has its whole kit, painted from this model, and its faces on every view's head
	if PoseMaker.drawn_from(bank) == StickerLibrary.sha(front) and PoseMaker.lacks(bank, Array(wanted)).is_empty() \
			and PoseMaker.faces_lack(bank).is_empty():
		var why := _keep_poses(step, bank, Array(wanted))
		if why.is_empty():
			_made(step, "library")
		else:
			_errors[step] = why
		return
	# ...never painted anew from here: the bank is every episode's, and a pose another one stands in is kept
	var m := PoseMaker.new(name, {"agent": String(spec.get("painter", "codex")), "model": String(spec.get("painter_model", "")),
		"effort": String(spec.get("painter_effort", ""))}, false)
	m.wanted = wanted
	m.where = bank
	# ...each sheet looked at by the show's writer before it is cut ([member PoseMaker.looker])
	m.looker = {"agent": String(spec.get("writer", "claude")), "model": String(spec.get("writer_model", "")),
		"effort": String(spec.get("writer_effort", ""))}
	m.front = front
	m.cut = episode.file_of(model)
	# ...carrying what it carries on every guide, its stand-in's legs as long as its looks have them
	m.carries = episode.kit_of(k)
	m.body = episode.body_of(k)
	m.moments = _moments(name)
	var err := m.start()
	if not err.is_empty():
		_errors[step] = "%s's poses: %s" % [name, err]
		return
	_hosts[step] = {"poser": m}


# What each pose the night's acting asks of [param name] is asked for at: {pose: the beat's moment}, those that say one.
func _moments(name: String) -> Dictionary:
	var out := {}
	for b: Variant in episode.game().get("acting", []) if episode.game().get("acting") is Array else []:
		var beat: Dictionary = b if b is Dictionary else {}
		var moment := String(beat.get("moment", "")).strip_edges()
		if String(beat.get("who", "")).to_lower() == name.to_lower() and beat.has("pose") and not moment.is_empty():
			out[String(beat["pose"]).strip_edges().to_lower()] = moment
	return out


## The step [param step]'s file: the bank at [param bank] and the poses of it this episode stands its character in. "" or why
## not.
func _keep_poses(step: String, bank: String, poses: Array) -> String:
	episode.keep_version(step)
	return Files.write_json(episode.file_of(step), {"bank": bank, "poses": poses})


## Whether sticker step [param step]'s painting, waiting in `painted/`, was made for its entry as it stands: the key written
## beside it when it was asked for, or - one asked for before keys were written - painted since the session was gathered.
func _painted_fits(step: String) -> bool:
	var painted := episode.painted_of(step)
	if not FileAccess.file_exists(painted):
		return false
	if FileAccess.file_exists(painted + KEY_SIDE):
		return FileAccess.get_file_as_string(painted + KEY_SIDE).strip_edges() == episode.sticker_key(step)
	return FileAccess.get_modified_time(painted) >= FileAccess.get_modified_time(episode.file_of("game"))


## The painting of sticker step [param step] cut off its flat ground into the step's own file, by the puppet host (`rig.py
## sticker`): the drawing with what is round it clear, its soft edge kept, cropped to it - or, for a pose that is its model with
## one thing changed ([method CutoutWords.same]), the model's sticker with only what changed laid on it.
func _start_cut(step: String) -> void:
	_waiting.erase(step)
	if not Provision.ensure("puppet_venv"):
		_waiting[step] = "waiting for the puppet environment to be installed (%s), to cut it off its ground" \
			% String(Deps.entry("puppet_venv").get("size", ""))
		_owed_more[step] = true
		return
	_owed_more.erase(step)
	var py := Deps.venv_bin(RiggerTools.VENV, "python")
	var host := BundledHosts.path(RiggerTools.HOST)
	if not FileAccess.file_exists(py) or host.is_empty():
		_errors[step] = "the puppet environment is not installed"
		return
	var dir := episode.job_dir(step).path_join("cut")
	DirAccess.make_dir_recursive_absolute(dir)
	Files.remove(dir.path_join("done.json"))
	var spec_path := dir.path_join("spec.json")
	var spec := {"src": episode.painted_of(step), "out": episode.file_of(step) + ".part.png", "dir": dir}
	# ...a pose that is its model with one thing changed: only what changed kept, on the model's own sticker
	if step.begins_with("image:pose:") and CutoutWords.same(String(episode.picture_entry(step).get("pose", ""))):
		var m := episode.model_of_pose(step)
		if m > 0 and episode.has("image:model:%d" % m):
			spec["base"] = episode.file_of("image:model:%d" % m)
	var err := Files.write_text(spec_path, JSON.stringify(spec))
	if not err.is_empty():
		_errors[step] = err
		return
	var log := dir.path_join("cut.log")
	var pid := Subprocess.start_logged(py, PackedStringArray(["-I", host, "sticker", spec_path]), log, "sticker " + step)
	if pid <= 0:
		_errors[step] = "could not start the puppet host to cut it"
		return
	_hosts[step] = {"pid": pid, "out": dir, "log": log, "cut": true}


func _made(step: String, by: String) -> void:
	super(step, by)
	_keep_sticker(step)
	if step == "table" and Library.writable():
		ThingLibrary.keep_table(episode.read_json("table"), "set dresser")


## What sticker step [param step] drew kept in the library ([StickerLibrary]), so a later night draws it the same: a set, or a
## character or thing with every pose drawn of it so far. Anything else, nothing.
func _keep_sticker(step: String) -> void:
	var kind := step.get_slice(":", 1)
	if not step.begins_with("image:") or not kind in ["set", "model", "thing", "pose"] or not episode.composed() \
		or not Library.writable():
		return
	var g := episode.game()
	var why := ""
	if kind == "set":
		var sets: Array = g.get("sets", [])
		var i := int(step.get_slice(":", 2)) - 1
		if i >= 0 and i < sets.size() and episode.has(step):
			var e: Dictionary = sets[i]
			why = StickerLibrary.keep_set(String(e.get("name", "")), String(e.get("looks", "")), episode.file_of(step))
	else:
		var m := episode.model_of_pose(step) if kind == "pose" else int(step.get_slice(":", 2))
		var list_kind := "thing" if kind == "thing" else "model"
		var list: Array = g.get("things" if kind == "thing" else "cast", [])
		var st := "image:%s:%d" % [list_kind, m]
		if m < 1 or m > list.size() or not episode.has(st):
			return
		var e: Dictionary = list[m - 1]
		var name := String(e.get("name", ""))
		var poses := {}
		var all: Array = g.get("poses", [])
		for j in all.size():
			var q: Dictionary = all[j]
			if list_kind == "model" and String(q.get("who", "")).to_lower() == name.to_lower() \
				and episode.has("image:pose:%d" % (j + 1)):
				poses[String(q.get("pose", ""))] = episode.file_of("image:pose:%d" % (j + 1))
		why = StickerLibrary.keep_character(name, String(e.get("looks", "")), float(e.get("height", 170.0)),
			episode.file_of(st), episode.painted_of(st), poses, list_kind == "thing")
	if not why.is_empty():
		push_warning("ghost: table %s - not kept in the library: %s" % [step, why])


## A cut ended ([param h], its host): its sticker moved into the step's file whole and the step made, or why not.
func _land_cut(step: String, h: Dictionary) -> String:
	var done: Variant = JSON.parse_string(FileAccess.get_file_as_string(String(h["out"]).path_join("done.json"))) \
		if FileAccess.file_exists(String(h["out"]).path_join("done.json")) else null
	if not (done is Dictionary) or not bool((done as Dictionary).get("ok", false)):
		return String((done as Dictionary).get("error", "")) if done is Dictionary else "the cut left no answer (%s)" \
			% String(h["log"])
	var part := episode.file_of(step) + ".part.png"
	if not FileAccess.file_exists(part):
		return "the cut wrote nothing"
	return "" if Files.put_in_place(part, episode.file_of(step)).is_empty() else "the sticker could not be put in place"


## Sticker step [param step] ([param kind], its session [param entry]) copied in from where the same was drawn before: the
## library's ([StickerLibrary], what the author kept), else this show's latest earlier night that drew it - a set, character or
## thing of the same name and looks (or one said by name alone), a pose of a character drawn from the very same model. Who it came
## from ("library", "earlier night"), or "" where nothing was.
func _reused(step: String, kind: String, entry: Dictionary) -> String:
	var name := String(entry.get("who" if kind == "pose" else "name", ""))
	var found := {}
	if kind == "pose":
		var m := episode.model_of_pose(step)
		var model := episode.digest("image:model:%d" % m) if m > 0 else ""
		if model.is_empty():
			return ""
		found = StickerLibrary.find_pose(name, String(entry.get("pose", "")), model)
		if found.is_empty():
			found = _earlier_pose(name, String(entry.get("pose", "")), model)
	else:
		found = StickerLibrary.find(kind, name, String(entry.get("looks", "")))
		if found.is_empty():
			found = _earlier(kind, name, String(entry.get("looks", "")))
	# ...a model, only one painted from the sheet its author painted of it now, where there is one ([constant SHEET_SIDE])
	var sheet := episode.sheet_digest(int(step.get_slice(":", 2))) if kind == "model" else ""
	if not found.is_empty() and kind == "model" and _sheet_beside(String(found.get("painted", ""))) != sheet:
		found = {}
	if found.is_empty():
		return ""
	episode.keep_version(step)
	if not Files.copy(String(found["file"]), episode.file_of(step)).is_empty():
		return ""
	if not String(found.get("painted", "")).is_empty() and FileAccess.file_exists(String(found["painted"])):
		DirAccess.make_dir_recursive_absolute(episode.painted_of(step).get_base_dir())
		Files.copy(String(found["painted"]), episode.painted_of(step))
		Files.remove(episode.painted_of(step) + SHEET_SIDE)
		if not sheet.is_empty():
			Files.write_text(episode.painted_of(step) + SHEET_SIDE, sheet)
	print("ghost: table %s - %s kept from %s" % [step, name, String(found["by"])])
	return String(found["by"])


# The digest of the sheet beside model painting [param painted] ([constant SHEET_SIDE]), "" for none.
static func _sheet_beside(painted: String) -> String:
	var side := painted + SHEET_SIDE
	return FileAccess.get_file_as_string(side).strip_edges() if not painted.is_empty() and FileAccess.file_exists(side) else ""


## The set, character or thing [param name] of [param kind] as this show's latest earlier night drew it: {file, painted, by}, {}
## for none. Its looks must be [param looks], or none be said now ([method StickerLibrary.same_looks]).
func _earlier(kind: String, name: String, looks: String) -> Dictionary:
	var list_key := String(TableEpisode.STICKER_PICTURES.find_key(kind))
	for h: Variant in TableEpisode.history(episode.show):
		var ep := TableEpisode.open(episode.show, int((h as Dictionary)["seed"]))
		if ep.seed == episode.seed:
			continue
		var list: Array = ep.game().get(list_key, [])
		for i in list.size():
			var e: Dictionary = list[i]
			if String(e.get("name", "")).to_lower() != name.to_lower() \
				or not StickerLibrary.same_looks(String(e.get("looks", "")), looks):
				continue
			var st := "image:%s:%d" % [kind, i + 1]
			if ep.has(st):
				return {"file": ep.file_of(st), "painted": ep.painted_of(st), "by": "earlier night"}
	return {}


## Pose [param pose] of [param name] as an earlier night drew it, from the very model this night has ([param model], its digest):
## {} for none.
func _earlier_pose(name: String, pose: String, model: String) -> Dictionary:
	for h: Variant in TableEpisode.history(episode.show):
		var ep := TableEpisode.open(episode.show, int((h as Dictionary)["seed"]))
		if ep.seed == episode.seed:
			continue
		var poses: Array = ep.game().get("poses", [])
		for i in poses.size():
			var q: Dictionary = poses[i]
			var st := "image:pose:%d" % (i + 1)
			if String(q.get("who", "")).to_lower() == name.to_lower() and String(q.get("pose", "")) == pose and ep.has(st):
				var m := ep.model_of_pose(st)
				if m > 0 and ep.digest("image:model:%d" % m) == model:
					return {"file": ep.file_of(st), "painted": ep.painted_of(st), "by": "earlier night"}
	return {}


# --- a game played at the table (next/tabletop.md) ------------------------------------------------------------------------------

## What page [param k] (1 up) of the night's book is painted beside, each with what it is for (the painter is told, attachment by
## attachment, [method TablePrompts.game_image]): the figures' own pictures of whoever it shows, for how they look; then the pages
## of its window ([method TableEpisode.window_of]), oldest first, for what it shares with them - each told what it shows that this
## page does not, so nobody walks in from the page before. Only what is painted already: a page waits for its window, so that is
## all of it. `[{file, figure, page, name, looks, shared, others}]`.
func _page_refs(k: int, page: Dictionary) -> Array:
	var out: Array = []
	var shows: Array = page.get("shows", []) if page.get("shows") is Array else []
	var mine := PackedStringArray(shows.map(func(v: Variant) -> String: return String(v).strip_edges().to_lower()))
	var figs: Array = episode.game().get("figures", [])
	for i in figs.size():
		var nm := String((figs[i] as Dictionary).get("name", ""))
		var f := episode.file_of("image:figure:%d" % (i + 1))
		if out.size() < PAGE_FIGURES and mine.has(nm.strip_edges().to_lower()) and FileAccess.file_exists(f):
			out.append({"file": f, "figure": true, "page": false, "name": nm,
				"looks": String((figs[i] as Dictionary).get("looks", ""))})
	var pages: Array = episode.game().get("pages", [])
	var window := TableEpisode.window_of(pages, k)
	window.reverse()
	for j: Variant in window:
		var f := episode.file_of("image:page:%d" % int(j))
		if not FileAccess.file_exists(f):
			continue
		var theirs: Dictionary = pages[int(j) - 1]
		var shared := PackedStringArray()
		var others := PackedStringArray()
		for v: Variant in theirs.get("shows", []) if theirs.get("shows") is Array else []:
			(shared if mine.has(String(v).strip_edges().to_lower()) else others).append(String(v).strip_edges())
		out.append({"file": f, "figure": false, "page": true, "name": String(theirs.get("name", "")),
			"looks": String(theirs.get("looks", "")),
			"shared": ", ".join(shared), "others": ", ".join(others), "has_shared": not shared.is_empty(),
				"has_others": not others.is_empty(),
			"just_before": int(j) == k - 1})
	for i in out.size():
		(out[i] as Dictionary)["n"] = i + 1
	return out


## The id of page [param k]'s event (1 up) in the session, where its mark stands in the script; -1 where there is none.
func _page_event(k: int) -> int:
	var n := 0
	for e: Variant in episode.events_before(""):
		if String((e as Dictionary).get("kind", "")) == "picture":
			n += 1
			if n == k:
				return int((e as Dictionary).get("id", -1))
	return -1


## The story round a page, for its painter ([param script], the episode's; [param id], the page's event; [param people], the game
## master first): `before`, the last [constant STORY_BEFORE] words said before the page came up, and `over`, what is said while it
## is up - up to the next page or the view's going back to the table, at most [constant STORY_OVER] words - each a line a speaker,
## by name. {} where the page's mark is not in the script.
static func page_story(script: String, id: int, people: PackedStringArray) -> Dictionary:
	if id < 0:
		return {}
	var mark := Manuscript._rx("<!--\\s*table:\\s*picture\\s+%d\\s*-->" % id).search(script)
	if mark == null:
		return {}
	var after := script.substr(mark.get_end())
	var stop := Manuscript._rx("<!--\\s*table:\\s*(?:picture|board)\\s+\\d+\\s*-->").search(after)
	var gm := people[0] if not people.is_empty() else ""
	var before := _story_lines(script.substr(0, mark.get_start()), people, gm)
	var over := _story_lines(after.substr(0, stop.get_start()) if stop != null else after, people, String(before["who"]))
	return {"before": "\n".join(_last_words(before["lines"], STORY_BEFORE)),
		"over": "\n".join(_first_words(over["lines"], STORY_OVER))}


## A stretch of the script as lines a speaker, `Name: words`, marks gone, the game master's under their own name; [param who]
## speaks until a cue says otherwise. `{lines, who}`, [param who] the last to speak.
static func _story_lines(text: String, people: PackedStringArray, who: String) -> Dictionary:
	var out := PackedStringArray()
	var cue := Manuscript._rx("<!--\\s*speaker\\s*:\\s*([^>]*?)\\s*-->")
	var any := Manuscript._rx("<!--[\\s\\S]*?-->")
	for block in text.split("\n\n", false):
		var m := cue.search(block)
		if m != null:
			who = m.get_string(1)
			if who == Manuscript.NARRATOR and not people.is_empty():
				who = people[0]
		var words := " ".join(any.sub(block, "", true).strip_edges().split("\n", false)).strip_edges()
		if not words.is_empty():
			out.append("%s: %s" % [who, words])
	return {"lines": out, "who": who}


## The lines of [param lines] from the last one back, until they hold [param most] words (the first of them whole).
static func _last_words(lines: PackedStringArray, most: int) -> PackedStringArray:
	var out := PackedStringArray()
	var n := 0
	for i in range(lines.size() - 1, -1, -1):
		if n >= most:
			break
		out.insert(0, lines[i])
		n += lines[i].split(" ", false).size()
	return out


## The lines of [param lines] from the first, until they hold [param most] words (the last of them whole).
static func _first_words(lines: PackedStringArray, most: int) -> PackedStringArray:
	var out := PackedStringArray()
	var n := 0
	for l in lines:
		if n >= most:
			break
		out.append(l)
		n += l.split(" ", false).size()
	return out


## Everyone at the table, the game master first: the show's voices, as its document spells them.
func _people() -> PackedStringArray:
	return PackedStringArray((spec.get("voices", []) as Array).map(func(v: Variant) -> String: return String(v)))


func _make_prep() -> void:
	_close_tools("prep")
	var people := _people()
	if people.size() < 2:
		_errors["prep"] = "a game needs a game master and a player: give the show at least two voices"
		return
	if not _writer_takes_tools():
		_errors["prep"] = "its writer cannot use tools, and a game is played with them: pick another"
		return
	var toolset := GamePrepTools.new(episode.job_dir("prep"), episode.seed, people.slice(1))
	var url := AgentTools.open(episode.job_dir("prep"), toolset)
	if url.is_empty():
		_errors["prep"] = "no tools can be served here"
		return
	_tools["prep"] = {"url": url, "set": toolset}
	_submit_text("prep",
		TablePrompts.game_prep(String(spec.get("title", "")), String(spec.get("brief", "")), _plan(), people,
		TableEpisode.archive(episode.show, episode.seed)), "best", {"tools_url": url})


func _land_prep(text: String) -> String:
	var got: Variant = JSON.parse_string(text)
	var wrong := GamePrepTools.problems(got, _people().slice(1))
	if not wrong.is_empty():
		return "; ".join(wrong)
	return episode.write_json("prep", got)


## The sheets as the preparation wrote them, by each person as the table spells them.
static func sheets_of(prep: Dictionary, people: PackedStringArray) -> Dictionary:
	var out := {}
	var all: Dictionary = prep.get("people", {}) if prep.get("people") is Dictionary else {}
	for who in people:
		var got: Variant = GamePrepTools._named(all, who)
		if got is Dictionary and (got as Dictionary).get("sheet") is Dictionary:
			out[who] = ((got as Dictionary)["sheet"] as Dictionary).duplicate(true)
	return out


## One stretch of the session: its tools hold the table as the last one left it, and the stretch is what they write. Once the game
## is over, a stretch is nothing: it was never played.
func _make_scene(who: String) -> void:
	var step := "say:" + who
	_close_tools(step)
	var prep: Variant = episode.read_json("prep")
	var prep_d: Dictionary = prep if prep is Dictionary else {}
	var people := _people()
	var past := episode.events_before(step)
	var diorama := _diorama()
	var ledger := Ledger.of("game", sheets_of(prep_d, people), past, PlayedKind.of("board").land.map_of(diorama) if not diorama.is_empty()
		else {})
	if ledger.over and who != "close":
		_finish(step, episode.write_text(step, ""))
		return
	var title := String(spec.get("title", ""))
	var plan := _plan().duplicate()
	plan["_show_title"] = title
	plan["_brief"] = String(spec.get("brief", ""))
	var before := _heard_so_far(step)
	var toolset := GameTools.new(episode, who, plan, prep_d, people, ledger, episode.job_dir(step), before)
	toolset.diorama = diorama
	# ...the players by the writer itself: its agent, model and effort
	toolset.players = {"backend": String(spec.get("writer", "claude")), "model": String(spec.get("writer_model", "")),
		"effort": String(spec.get("writer_effort", ""))}
	toolset.words_aim = TablePrompts.game_words(who, episode.beat_count(), _plan())
	toolset.picture_every = TablePrompts.picture_words(_plan())
	var url := AgentTools.open(episode.job_dir(step), toolset)
	if url.is_empty():
		_errors[step] = "no tools can be served here"
		return
	_tools[step] = {"url": url, "set": toolset}
	_submit_text(step,
		TablePrompts.game_master(title, String(spec.get("brief", "")), _plan(), people, who, episode.beat_count(), prep_d, ledger,
		before, toolset.words_aim, diorama, episode.tall()), "best", {"tools_url": url})


## The model of the land the game is played on ([ModeledLand]), {} where it has none.
func _diorama() -> Dictionary:
	var d: Variant = episode.read_json("diorama") if episode.has("diorama") else null
	return PlayedKind.of("board").land.sanitize(d) if d is Dictionary else {}


## The model maker at its bench ([DioramaTools]): the land from the preparation (`diorama`), or the night's figures from what was
## played (`minis`), each figure modeled for this show's earlier nights handed in already.
func _make_models(step: String) -> void:
	_close_tools(step)
	if not _writer_takes_tools():
		_errors[step] = "its writer cannot use tools, and a model is made with them: pick another"
		return
	var toolset := DioramaTools.new(episode.job_dir(step), episode.seed, "land" if step == "diorama" else "figures")
	var title := String(spec.get("title", ""))
	var p: Dictionary
	if step == "diorama":
		var prep: Variant = episode.read_json("prep")
		p = TablePrompts.diorama(title, String(spec.get("brief", "")), _plan(), prep if prep is Dictionary else {})
	else:
		toolset.wanted = episode.game().get("figures", [])
		var kept := _earlier_figures(toolset)
		p = TablePrompts.miniatures(title, String(spec.get("brief", "")), _plan(), toolset.wanted, kept)
	var url := AgentTools.open(episode.job_dir(step), toolset)
	if url.is_empty():
		_errors[step] = "no tools can be served here"
		return
	_tools[step] = {"url": url, "set": toolset}
	_submit_text(step, p, "best", {"tools_url": url})


## Every figure tonight wants that this show's latest earlier night modeled, handed to [param toolset] as it was (its materials
## beside the rest, renamed where two differ): the names handed.
func _earlier_figures(toolset: DioramaTools) -> Array:
	var want := {}
	for f: Variant in toolset.wanted:
		want[String((f as Dictionary)["name"]).to_lower()] = String((f as Dictionary)["name"])
	var handed: Array = []
	for h: Variant in TableEpisode.history(episode.show):
		var s := int((h as Dictionary)["seed"])
		if s == episode.seed:
			continue
		var m: Variant = TableEpisode.open(episode.show, s).read_json("minis")
		if not (m is Dictionary) or not ((m as Dictionary).get("figures") is Dictionary):
			continue
		var figs: Dictionary = (m as Dictionary)["figures"]
		var mats: Dictionary = (m as Dictionary).get("materials", {}) if (m as Dictionary).get("materials") is Dictionary else {}
		for name: Variant in figs:
			var mine := String(want.get(String(name).to_lower(), ""))
			if mine.is_empty() or toolset.figures.has(mine) or not (figs[name] is Dictionary):
				continue
			var placed := ThingLibrary.put_on({"things": [], "materials": toolset.materials},
				{"thing": figs[name], "materials": mats}, null)
			toolset.materials = placed["materials"]
			toolset.figures[mine] = (placed["things"] as Array)[0]
			handed.append(mine)
	return handed


## The land or the figures handed in, as they are: made safe again as they are read.
func _land_models(step: String, handed: String) -> String:
	var got: Variant = JSON.parse_string(handed)
	if not (got is Dictionary):
		return "what was handed in is not an object"
	return episode.write_json(step, got)


## What was said tonight, before [param step]: with names and rolls, as anyone at the table heard it.
func _heard_so_far(step: String) -> String:
	var out := PackedStringArray()
	var order := ["say:intro"]
	for k in range(1, episode.beat_count() + 1):
		order.append("say:%d" % k)
	order.append("say:close")
	for s: Variant in order:
		if String(s) == step:
			break
		var heard := FileAccess.get_file_as_string(_heard_file(String(s)))
		if not heard.is_empty():
			out.append(heard)
	return "\n".join(out)


func _heard_file(say: String) -> String:
	return episode.dir.path_join("heard_%s.txt" % say.trim_prefix("say:"))


## A stretch handed in: its events first, so words that are there have their events; what was heard, for those at the table next
## time; then its words.
func _land_scene(step: String, handed: String) -> String:
	var got: Variant = JSON.parse_string(handed)
	if not (got is Dictionary) or String((got as Dictionary).get("text", "")).strip_edges().is_empty():
		return "the scene handed in has nothing in it"
	var d: Dictionary = got
	var events: Array = d.get("events", []) if d.get("events") is Array else []
	if not Files.write_text(episode.events_file(step), JSON.stringify(events)).is_empty():
		return "could not write its events"
	Files.write_text(_heard_file(step), GameTools.transcript(d.get("items", []) if d.get("items") is Array else [], events))
	return episode.write_text(step, own_voices(String(d["text"]), _voices(), _reader_name()))


## The session, gathered for the table and the painter (`game.json`): everything that happened, who sits where with which dice,
## each thing it asked to be painted, once, and whether its pictures are held to ink (`ink`, [method TableLook.ink_of]); the pages
## the art director's look restaged laid over it ([method PageLookTools.staged]).
func _write_game() -> String:
	var staging: Variant = episode.read_json("page_look") if episode.has("page_look") else null
	var game := PageLookTools.staged(_gathered(), staging if staging is Dictionary else {})
	# ...with how its cast acts it, where that is written ([Acting])
	var acting: Variant = episode.read_json("acting") if episode.has("acting") else null
	if acting is Dictionary:
		game["acting"] = _paged((acting as Dictionary).get("beats", []), game)
	return episode.write_json("game", game)


# Beats [param beats], each copied with the index of the page of [param game] its words are said over (`page`, where found):
# the last `<!-- table: picture N -->` mark of the script before them ([method GameTools.transcript]), N an event whose page is
# its `pic`.
func _paged(beats: Variant, game: Dictionary) -> Array:
	var pic := {}
	for e: Variant in game.get("events", []) if game.get("events") is Array else []:
		if String((e as Dictionary).get("kind", "")) == "picture" and int((e as Dictionary).get("pic", 0)) >= 1:
			pic[int((e as Dictionary).get("id", 0))] = int((e as Dictionary)["pic"]) - 1
	var mark := RegEx.create_from_string("<!--\\s*table:\\s*picture\\s+(\\d+)\\s*-->")
	var cue := RegEx.create_from_string("^\\s*<!--\\s*speaker\\s*:\\s*(.+?)\\s*-->\\s*$")
	var said: Array = []   # [speaker, plain text of the turn so far, page]
	var page := -1
	var who := ""
	for line: String in (episode.read_text("script") if episode.has("script") else "").split("\n"):
		var c := cue.search(line)
		if c != null:
			who = c.get_string(1).to_lower()
			continue
		for m: RegExMatch in mark.search_all(line):
			page = int(pic.get(int(m.get_string(1)), page))
		var plain := _plain_words(mark.sub(line, " ", true))
		if not plain.is_empty():
			said.append([who, " %s " % plain, page])
	var out: Array = []
	for b: Variant in beats if beats is Array else []:
		var beat: Dictionary = (b as Dictionary).duplicate() if b is Dictionary else {}
		var at := _plain_words(String(beat.get("at", "")))
		var by := String(beat.get("says", "")).to_lower().strip_edges()
		for s: Variant in said:
			if not at.is_empty() and String((s as Array)[0]) == by and String((s as Array)[1]).contains(" %s " % at) \
					and int((s as Array)[2]) >= 0:
				beat["page"] = int((s as Array)[2])
				break
		out.append(beat)
	return out


# Text [param t]'s words, lower case, punctuation aside, one space between.
static func _plain_words(t: String) -> String:
	return " ".join(RegEx.create_from_string("[^a-z0-9']+").sub(t.to_lower(), " ", true).split(" ", false))


## The session gathered as it was played ([method _write_game]), with no look's restaging.
func _gathered() -> Dictionary:
	var people := _people()
	var prep: Variant = episode.read_json("prep")
	var prep_d: Dictionary = prep if prep is Dictionary else {}
	var diorama := _diorama()
	var game := PlayedKind.of("board").gather(episode.events_before(""), people, prep_d, spec.get("seats", {})
		if spec.get("seats") is Dictionary else {}, PlayedKind.of("board").land.map_of(diorama) if not diorama.is_empty() else {})
	var plan: Variant = episode.read_json("plan")
	if plan is Dictionary and TableLook.ink_of(plan as Dictionary):
		game["ink"] = true
	return game


## The art director's look at the laid pages ([PageLookTools]): the book as played, its pictures and its script, every page it may
## look at as the book lays it and restage; a look handed in before begins from the pages it restaged that are still as played.
func _make_page_look() -> void:
	_close_tools("page_look")
	if not _writer_takes_tools():
		_errors["page_look"] = "its writer cannot use tools, and the pages are looked at with them: pick another"
		return
	var played := _gathered()
	var kept: Variant = episode.read_json("page_look") if episode.has("page_look") else null
	var toolset := PageLookTools.new(episode.job_dir("page_look"), played, episode.dir, episode.read_text("script"),
		9.0 / 16.0 if episode.tall() else 16.0 / 9.0, kept if kept is Dictionary else {})
	var url := AgentTools.open(episode.job_dir("page_look"), toolset)
	if url.is_empty():
		_errors["page_look"] = "no tools can be served here"
		return
	_tools["page_look"] = {"url": url, "set": toolset}
	_submit_text("page_look", TablePrompts.page_look(String(spec.get("title", "")), String(spec.get("brief", "")), played,
		episode.tall()), "best", {"tools_url": url})


## How the cast acts the night ([Acting], rules/table/acting.md): the writer shown the script and each one's drawings - the poses
## it can be shown in ([method _acting_kits]), the faces and looks - writes beats on the words.
func _make_acting() -> void:
	_submit_text("acting", TablePrompts.acting(String(spec.get("title", "")), String(spec.get("brief", "")),
		episode.read_text("script"), _acting_kits(), String(_sent_back.get("acting", ""))), "best")


# Each character of the night's cast and the poses it can be shown in: `{name: [pose]}` - what its bank holds and its pages
# already asked ([method PoseMaker.kit_poses]); with [param beats], also the new poses they name, in order, while it has asked
# for fewer new drawings this episode than [method PoseMaker.asked_most].
func _acting_kits(beats := []) -> Dictionary:
	var out := {}
	var pages: Array = episode.game().get("pages", []) if episode.game().get("pages") is Array else []
	for c: Variant in episode.game().get("cast", []):
		var name := String((c as Dictionary).get("name", "")) if c is Dictionary else ""
		if name.is_empty():
			continue
		var kit := PoseMaker.kit_poses(name)
		var asked := 0
		for pg: Variant in pages:
			for m: Variant in (pg as Dictionary).get("cast", []) if (pg as Dictionary).get("cast") is Array else []:
				var pose := String((m as Dictionary).get("pose", ""))
				if String((m as Dictionary).get("who", "")).to_lower() == name.to_lower() and not pose.is_empty() \
						and not kit.has(pose):
					kit.append(pose)
					asked += 1
		for b: Variant in beats:
			var pose := String((b as Dictionary).get("pose", "")).strip_edges().to_lower() if b is Dictionary else ""
			if String((b as Dictionary).get("who", "") if b is Dictionary else "").to_lower() == name.to_lower() \
					and PoseMaker.vocabulary().has(pose) and not kit.has(pose) and asked < PoseMaker.asked_most():
				kit.append(pose)
				asked += 1
		out[name] = kit
	return out


## The writer's beats, each found on the script's words and in its one's kit ([method Acting.resolved]), kept as the step's file
## and laid in the night's book. What is wrong with any is sent back once; after that the beats that act are kept and the rest
## said. "" or why not.
func _land_acting(text: String) -> String:
	var got: Variant = TextGen.extract_json(text)
	if not (got is Dictionary) or not ((got as Dictionary).get("beats") is Array):
		return "the reply held no object with its beats"
	var beats: Array = (got as Dictionary)["beats"]
	var found := Acting.resolved(beats, Acting.script_words(episode.read_text("script")), _acting_kits(beats))
	var wrong: PackedStringArray = found["errors"]
	if not wrong.is_empty() and int(_tries.get("acting", 0)) <= RETRIES:
		_sent_back["acting"] = "\n".join(wrong)
		return "%d of its beats cannot be acted: %s" % [wrong.size(), "; ".join(wrong)]
	for why: String in wrong:
		push_warning("ghost: table acting - left out: %s" % why)
	_sent_back.erase("acting")
	var kept: Array = []
	for i in beats.size():
		if not Array(wrong).any(func(w: String) -> bool: return w.begins_with("beat %d:" % (i + 1))):
			kept.append(beats[i])
	var err := episode.write_json("acting", {"beats": kept})
	if err.is_empty():
		err = _write_game()
	return err if not err.is_empty() else _repaint_lacking()


## The pages the look restaged, kept as the step's file and laid over the night's book; a character they stand in a pose its bank
## lacks has its poses painted again ([method _make_poses]). "" or why not.
func _land_page_look(handed: String) -> String:
	var got: Variant = JSON.parse_string(handed)
	if not (got is Dictionary):
		return "what was handed in is not an object"
	var err := episode.write_json("page_look", got)
	if err.is_empty():
		err = _write_game()
	return err if not err.is_empty() else _repaint_lacking()


# Each character whose bank lacks what the night now needs of it ([method TableEpisode.poses_for]) has its poses painted again
# ([method _make_poses]): what the look restaged or the acting asked for. "".
func _repaint_lacking() -> String:
	if not episode.banked():
		return ""
	var cast: Array = episode.game().get("cast", [])
	for k in range(1, cast.size() + 1):
		var step := "poses:%d" % k
		var bank := PoseBank.folder_of(String((cast[k - 1] as Dictionary).get("name", "")))
		if episode.has(step) and not PoseMaker.lacks(bank, Array(episode.poses_for(k))).is_empty():
			episode.keep_version(step, true)
	return ""


## The art director looks at card [param k]'s painting before the reader does: shown the painting, the description it was painted
## from, what is printed with it and the cards of this draw painted before it, it keeps the painting or sends it back with what is
## wrong ([method _land_check]). A reversed card is shown as it was painted, the right way up.
func _make_check(k: int) -> void:
	var card := _card(k)
	var images: Array = [{"path": episode.file_of("image:card:%d" % k),
		"label": Rules.say("table/art_director.picture_painting", {"k": k, "name": String(card.get("name", ""))}),
		"flip": false, "edge": TextGen.LOOK_EDGE}]
	for j in range(1, k):
		if episode.has("image:card:%d" % j):
			images.append({"path": episode.file_of("image:card:%d" % j),
				"label": Rules.say("table/art_director.picture_earlier", {"k": j, "name": String(_card(j).get("name", ""))}),
				"flip": false})
	var p := TablePrompts.art_director(String(spec.get("title", "")), String(spec.get("brief", "")),
		TableLook.look_of(_look(), card), card, images.size() - 1, String(TableLook.staging_of(_plan())["text"]))
	p["images"] = images
	_submit_text("check:%d" % k, p, "best")


## The face painted first (next/painted_surface.md): the table's first surface shown bare from its front ([method
## Skins.face_canvas], kept beside the episode with where it lies in it), and the painter asked to paint the plan's `painted` onto
## that picture - so its features are the surface's own and every mark lands on them - told what the art director sent back of its
## earlier paintings.
func _make_face(step: String, look: Dictionary, target: String) -> void:
	var surfaces := Skins.skins_of(episode.read_json("table"))
	if surfaces.is_empty():
		_errors[step] = "the table has no surface to paint (no part with `skin`)"
		return
	var skin: Dictionary = surfaces[0]
	var canvas := Skins.face_canvas(skin)
	var bare := episode.dir.path_join("face_bare.png")
	DirAccess.make_dir_recursive_absolute(episode.dir)
	var kept := Files.save_image(canvas["image"] as Image, bare)
	if not kept.is_empty():
		_errors[step] = kept
		return
	var at: Vector2i = canvas["at"]
	var size: Vector2i = canvas["size"]
	var err := Files.write_text(episode.dir.path_join("face.json"), JSON.stringify({"on": "%s/%s" % [skin["thing"], skin["part"]],
		"at": [at.x, at.y], "size": [size.x, size.y], "px": float(canvas["px"])}, "\t"))
	if not err.is_empty():
		_errors[step] = err
		return
	var faults := PackedStringArray()
	for round: Variant in episode.sent_back("face"):
		for f in DataPath.strings(round):
			if not faults.has(f):
				faults.append(f)
	_submit_image(step,
		TablePrompts.face_image(look, _plan(), skin, target, faults, Skins.table_paints(episode.read_json("table"))), [bare])


## The face painted first, kept only if it lies on the surface ([method Skins.face_fit]) - then cut back to the surface's
## millimeters as it wears it (`face_ref.png`, [method Skins.face_reference]), which the decorator copies; or removed, and why
## said - to the painter of the next too ([method TableEpisode.send_back]).
func _land_face() -> String:
	var painted := Image.load_from_file(episode.file_of("image:face"))
	var bare := Image.load_from_file(episode.dir.path_join("face_bare.png"))
	var meta: Variant = JSON.parse_string(FileAccess.get_file_as_string(episode.dir.path_join("face.json")))
	var surfaces := Skins.skins_of(episode.read_json("table"))
	if painted == null or bare == null or painted.is_empty() or bare.is_empty() or not (meta is Dictionary) \
		or surfaces.is_empty():
		Files.remove(episode.file_of("image:face"))
		return "the face, its canvas or the surface could not be read"
	var wrong := Skins.face_fit(bare, painted)
	if not wrong.is_empty():
		# ...and the painter of the next told why, as the art director's faults are told it
		print("ghost: table image:face - %s" % wrong)
		Files.remove(episode.file_of("image:face"))
		episode.send_back("face", [wrong])
		return "the face did not lie on the surface: " + wrong
	var m: Dictionary = meta
	var canvas := {"at": Vector2i(int((m["at"] as Array)[0]), int((m["at"] as Array)[1])),
		"size": Vector2i(int((m["size"] as Array)[0]), int((m["size"] as Array)[1]))}
	var ref := Skins.face_reference(painted, bare, canvas, surfaces[0])
	return Files.save_image(ref, episode.dir.path_join("face_ref.png"))


## The painter at the table, as a host (next/painted_surface.md): the episode's layers laid with real marks by hosts/paint/run.py
## - each layer's thin parts traced on its own picture, its broad parts by strokes found by gradient descent - written as the show
## plays it (`paint/`): each element's program and maps. Waits while its environment is installed; landed by [method
## _land_skin_host].
func _make_skin_host() -> void:
	_waiting.erase("skin")
	if not Provision.ensure("paint_venv"):
		_waiting["skin"] = "waiting for the painter's environment to be installed (%s)" \
			% String(Deps.entry("paint_venv").get("size", ""))
		return
	var py := Deps.venv_bin("user://paint_venv", "python")
	var host := BundledHosts.path("res://hosts/paint/run.py")
	if not FileAccess.file_exists(py) or host.is_empty():
		_errors["skin"] = "the painter's environment is not installed"
		return
	var tbl: Variant = episode.read_json("table")
	var surfaces := Skins.skins_of(tbl)
	var meta: Variant = JSON.parse_string(FileAccess.get_file_as_string(episode.dir.path_join("face.json")))
	if surfaces.is_empty() or not (meta is Dictionary):
		_errors["skin"] = "the table has no surface, or the picture's place on it is lost"
		return
	var paints := {}
	for pd: Variant in (PainterTools.scan(tbl as Dictionary)["paints"] as Array):
		if not bool((pd as Dictionary)["powder"]) and not bool((pd as Dictionary)["finish"]):
			paints[String(pd["name"])] = "#" + (pd["color"] as Color).to_html(false)
	var images := PackedStringArray()
	var layers: Array = []
	for k in range(1, episode.layer_count() + 1):
		images.append(ProjectSettings.globalize_path(episode.file_of("image:layer:%d" % k)))
		var l: Dictionary = episode.layers()[k - 1]
		layers.append({"name": String(l.get("name", "")), "soft": bool(l.get("soft", false))})
	# ...into a folder of its own, so what stands plays on while it paints and is kept one back once it lands ([method
	# swap_paint])
	var out := ProjectSettings.globalize_path(episode.dir.path_join(PAINT_NEXT))
	DirAccess.make_dir_recursive_absolute(out)
	var m: Dictionary = meta
	var spec := out.path_join("spec.json")
	# (...pixels as whole numbers: JSON keeps no ints, and `face.json`'s `[0, 22]` comes back `[0.0, 22.0]`, which Python cannot
	# slice by)
	var at := [int((m["at"] as Array)[0]), int((m["at"] as Array)[1])]
	var size := [int((m["size"] as Array)[0]), int((m["size"] as Array)[1])]
	var fields := {"out": out, "bare_image": ProjectSettings.globalize_path(episode.dir.path_join("face_bare.png")),
		"at": at, "size": size, "px": float(m.get("px", 3.0)),
			"bare": String((surfaces[0] as Dictionary).get("color", "#c89e80")),
		"paints": paints, "layers": layers, "images": images}
	# ...one layer alone ([method lay_layer]): over the canvas the layers before it leave, the rest kept as they stand
	if skin_layer >= 0:
		fields["only"] = skin_layer
		fields["keep"] = ProjectSettings.globalize_path(episode.dir.path_join("paint"))
	var err := Files.write_text(spec, JSON.stringify(fields, "\t"))
	if not err.is_empty():
		_errors["skin"] = err
		return
	var log := out.path_join("painter.log")
	var pid := Subprocess.start_logged(py, PackedStringArray(["-I", host, spec]), log, "painter")
	if pid <= 0:
		_errors["skin"] = "the painter could not start"
		return
	_hosts["skin"] = {"pid": pid, "out": out, "log": log}


## The painter's work, kept as the design (`skin.json`): an element each run of one layer's marks with one tool in one paint, in
## order - its tool the table's nearest ([method _table_tool]), its pot its paint's, its beat where it begins in the painting's
## time ([method _element_beats]), and `plan.host` naming its program and maps in `paint/elements.json` (WorkPaint._from_host).
## "" kept, else why not.
func _land_skin_host(h: Dictionary) -> String:
	var out := String(h["out"])
	var done: Variant = JSON.parse_string(FileAccess.get_file_as_string(out.path_join("done.json"))) \
		if FileAccess.file_exists(out.path_join("done.json")) else null
	if not (done is Dictionary) or not bool((done as Dictionary).get("ok", false)):
		var said := String((done as Dictionary).get("error", "")) if done is Dictionary \
			else FileAccess.get_file_as_string(String(h["log"])).strip_edges().right(400)
		return "the painter failed: " + said
	if not FileAccess.file_exists(out.path_join("elements.json")):
		return "the painter laid nothing"
	var swapped := swap_paint(out)
	if not swapped.is_empty():
		return swapped
	out = ProjectSettings.globalize_path(episode.dir.path_join("paint"))
	var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string(out.path_join("elements.json")))
	var els: Array = (doc as Dictionary).get("elements", []) if doc is Dictionary else []
	if els.is_empty():
		return "the painter laid nothing"
	var tbl: Variant = episode.read_json("table")
	var scanned := PainterTools.scan(tbl as Dictionary)
	var skin: Dictionary = Skins.skins_of(tbl)[0]
	var beats := _element_beats(els)
	var elements: Array = []
	for ed: Dictionary in els:
		var tool := _table_tool(String(ed["tool"]), scanned["tools"])
		var r: Array = ed["rect"]
		var x0 := float(r[0])
		var y0 := float(r[1])
		var x1 := x0 + float(r[2])
		var y1 := y0 + float(r[3])
		elements.append({"id": String(ed["id"]), "stage": String(ed.get("layer_name", "")), "paint": String(ed["color"]),
			"opacity": 1.0,
			"finish": "matte", "fill": "M %.1f %.1f L %.1f %.1f L %.1f %.1f L %.1f %.1f Z" % [x0, y0, x1, y0, x1, y1, x0, y1],
			"plan": {"thing": String(tool.get("thing", "")), "part": String(tool.get("part", "")), "how": String(ed["how"]),
				"beat": String(beats[String(ed["id"])]), "seconds": float(ed["seconds"]),
					"pot": _pot_of_paint(String(ed["paint"]), scanned["paints"]),
				"host": String(ed["id"])}})
	# ...one layer laid again ([method lay_layer]): the design as it stood for every other layer - a hand's edits to them kept -
	# and this layer's new elements in its place among them
	if skin_layer >= 0 and episode.has("skin"):
		elements = merged_layer(episode.read_json("skin"), elements, episode.layers(), skin_layer)
	var design := {"thing": String(skin["thing"]), "part": String(skin["part"]),
		"frame": [(skin["frame"] as Vector2).x, (skin["frame"] as Vector2).y],
		"outline": String(skin.get("outline", "")), "name": String(_plan().get("painted", "")).left(60), "elements": elements}
	var wrote := episode.write_json("skin", {"designs": [design]})
	# ...AND the work that is made from it, where it stands and is not kept: it is the painting's own, made from it here in a
	# moment, and left it would block elements there are no longer. The words are left as they are: a cue names a layer, which a
	# repaint keeps ([method Work.resolve_cues]), and one that names nothing now is a problem shown (next/editing.md step 2)
	if wrote.is_empty() and episode.has("acts") and not episode.kept("acts"):
		var remade := _acts_from_painting()
		if remade.is_empty():
			_made("acts", "code")
		elif remade != NOT_PAINTED:
			push_warning("ghost: table acts - made again from the painting: " + remade)
	return wrote


## Layer [param k] (from 1) laid again on the table, alone (next/editing.md step 4): the host paints it over the canvas the layers
## before it leave and puts its new elements among the rest, and the design is made again from them. "" started, else why not.
func lay_layer(k: int) -> String:
	if k < 1 or k > episode.layer_count():
		return "there is no layer %d" % k
	if not FileAccess.file_exists(episode.dir.path_join("paint").path_join("elements.json")):
		return "the painting has not been laid on the table yet: make the design first"
	start(["skin"], true, "", k - 1)
	return ""


## The design's elements with one layer laid again: [param old] (`skin.json` as it stands, a hand's edits and all) for every layer
## but [param layer] (from 0, of [param layers] - an element's `stage` its layer's name), and [param fresh]'s elements of that
## layer in their place, the layers in their order. Pure: a test holds it.
static func merged_layer(old: Variant, fresh: Array, layers: Array, layer: int) -> Array:
	var names: Array = layers.map(func(l: Variant) -> String: return String((l as Dictionary).get("name", "")) if l is Dictionary else "")
	var redone := String(names[layer]) if layer >= 0 and layer < names.size() else ""
	var stood: Array = []
	for g: Variant in ((old as Dictionary).get("designs", []) if old is Dictionary else []):
		if g is Dictionary:
			stood = (g as Dictionary).get("elements", [])
			break
	var order := func(e: Variant) -> int: return names.find(String((e as Dictionary).get("stage", ""))) if e is Dictionary else -1
	var out: Array = []
	for e: Variant in stood:
		if order.call(e) >= 0 and order.call(e) < layer:
			out.append(e)
	for e: Variant in fresh:
		if e is Dictionary and String((e as Dictionary).get("stage", "")) == redone:
			out.append(e)
	for e: Variant in stood:
		if order.call(e) > layer:
			out.append(e)
	return out


## Where the painter host paints, beside what stands ([method swap_paint]).
const PAINT_NEXT := "paint_next"


## The host's new maps put in place, the old ones kept one back (next/editing.md step 1; half a gigabyte each, so moved, never
## copied): `paint/` to `versions/_paint_prev/` (the one before that gone), [param fresh] to `paint/`. "" done, else why not (and
## what stood stands).
func swap_paint(fresh: String) -> String:
	var live := ProjectSettings.globalize_path(episode.dir.path_join("paint"))
	if fresh == live:
		return ""
	var prev := ProjectSettings.globalize_path(episode.dir.path_join(TableEpisode.VERSIONS_DIR).path_join("_paint_prev"))
	if DirAccess.dir_exists_absolute(live):
		Files.remove_tree(prev)
		DirAccess.make_dir_recursive_absolute(prev.get_base_dir())
		if DirAccess.rename_absolute(live, prev) != OK:
			return "the painter's last maps could not be kept one back"
	if DirAccess.rename_absolute(fresh, live) != OK:
		if DirAccess.dir_exists_absolute(prev) and not DirAccess.dir_exists_absolute(live):
			DirAccess.rename_absolute(prev, live)
		return "the painter's new maps could not be put in place"
	return ""


## Each element's beat, by id: where its middle falls in the painting's time, each counted with the trips its run takes ([constant
## RUN_TRIPS]), spread over the intro and the beats - the ground in the intro, the close left to its words. Each beat gets its
## share by how long its words take, where they are written ([method _beat_seconds]), else evenly - the reader then writes them to
## the work.
func _element_beats(els: Array) -> Dictionary:
	var keys: Array = ["intro"]
	for k in range(1, episode.beat_count() + 1):
		keys.append(str(k))
	var said := _beat_seconds()
	var ends: Array = []
	var sum := 0.0
	for key: Variant in keys:
		# (...every beat's words, or none: a beat not written yet would be given nothing)
		if float(said.get(key, 0.0)) <= 0.0:
			sum = 0.0
			break
		sum += float(said.get(key, 0.0))
	var at_end := 0.0
	for key: Variant in keys:
		at_end += float(said.get(key, 0.0)) / sum if sum > 0.0 else 1.0 / float(keys.size())
		ends.append(at_end)
	var total := 0.0
	for e: Variant in els:
		total += float((e as Dictionary)["seconds"]) + RUN_TRIPS
	var out := {}
	var at := 0.0
	for ed: Dictionary in els:
		var took := float(ed["seconds"]) + RUN_TRIPS
		var mid := (at + took * 0.5) / maxf(total, 1e-3)
		var k := keys.size() - 1
		for b in keys.size():
			if mid < float(ends[b]):
				k = b
				break
		out[String(ed["id"])] = "intro" if int(ed["layer"]) == 0 else String(keys[k])
		at += took
	return out


## What a run of one tool in one paint takes in the show beyond its strokes (seconds): fetched, loaded, rinsed, dried, moved and
## put back.
const RUN_TRIPS := 18.0


## How long each beat's words take, by beat ("intro", "1"...): its passage's words at the reader's pace ([method _said_word]) and
## its silences - empty where no passage is written yet.
func _beat_seconds() -> Dictionary:
	var bare := episode.cardless()
	var out := {}
	for st: Variant in episode.steps():
		var step := String(st)
		if not step.begins_with("say:") or not episode.has(step):
			continue
		var beat := _beat_of(step, bare)
		if beat.is_empty() or beat == "close":
			continue
		var text := episode.read_text(step)
		var words := Manuscript._rx(Manuscript.COMMENT).sub(text, "", true).replace("\n", " ").split(" ", false).size()
		var quiet := 0.0
		for m in Manuscript._rx(Manuscript.QUIET).search_all(text):
			quiet += float(m.get_string(1))
		out[beat] = float(out.get(beat, 0.0)) + float(words) * _said_word() + quiet
	return out


## The table's tool nearest the painter's: a sponge for a sponge, else the brush nearest its width - a cotton swab for the
## painter's swab and for nothing else: its lifts go to a brush whose tip is a bud ([constant PainterTools.SWAB_TIP]) where the
## table has one, else to the brush nearest its width, a clean brush lifting as well; a swab, 5 mm across, is never the brush
## nearest a 6 mm round's.
static func _table_tool(name: String, tools: Array) -> Dictionary:
	var want := {"sponge": 30.0, "round": 6.0, "flat": 10.0, "liner": 2.0, "blender": 16.0, "fan": 12.0, "handle": 1.6,
		"pencil": 0.8,
		"lipstick": 4.0, "bud": 5.0, "finger": 12.0}
	var kind := "sponge" if name == "sponge" else "brush"
	var swab := name == "bud"
	var best := {}
	var bd := INF
	for pass_: Variant in ([true, false] if swab else [false]):
		for td: Dictionary in tools:
			if String(td["kind"]) != kind or (String(td.get("tip", "")) == PainterTools.SWAB_TIP) != bool(pass_):
				continue
			var d := absf(log(maxf(float(td["mm"]), 0.1) / float(want.get(name, 6.0))))
			if d < bd:
				bd = d
				best = td
		if not best.is_empty():
			break
	if best.is_empty():
		for t: Variant in tools:
			if String((t as Dictionary)["kind"]) in ["brush", "sponge"] \
				and (swab or String((t as Dictionary).get("tip", "")) != PainterTools.SWAB_TIP):
				return t
	return best


## The pot a paint is taken from: its own; a mix's, the paint there is most of; none for a clean brush. A mix of a mix too
## ("amber cream+olive cream+white paint 0.75 0.75": each paint after the first mixed in at its share) is read paint by paint.
static func _pot_of_paint(paint: String, paints: Array) -> String:
	if paint.is_empty():
		return ""
	var names := PackedStringArray()
	var shares: Array = []
	var num := RegEx.create_from_string("\\s+([0-9]*\\.?[0-9]+)$")
	for piece in paint.split("+"):
		var p := String(piece).strip_edges()
		var found: Array = []
		var m := num.search(p)
		while m != null:
			found.push_front(float(m.get_string(1)))
			p = p.substr(0, m.get_start()).strip_edges()
			m = num.search(p)
		shares.append_array(found)
		names.append(p)
	# (...the shares as they were written, in order: the second paint's first; a share over each paint after the first)
	var most := [1.0]
	for k in range(1, names.size()):
		var s: float = clampf(float(shares[k - 1]) if k - 1 < shares.size() else 0.5, 0.0, 1.0)
		for w in most.size():
			most[w] = float(most[w]) * (1.0 - s)
		most.append(s)
	var name := names[0]
	var best := -1.0
	for k in names.size():
		if float(most[k]) > best:
			best = float(most[k])
			name = names[k]
	for p: Variant in paints:
		if String((p as Dictionary)["name"]) == name:
			return String((p as Dictionary)["pot"])
	return ""


## The order the picture is painted in (lab/paint/layers_gen.py): the art director, shown the picture passed and the bare surface
## it was painted on, writes the layers a hand would lay it in, broad to fine, each in words a painter is told ([method
## _land_layers]).
func _make_layers() -> void:
	var images: Array = [{"path": episode.file_of("image:face"), "label": Rules.say("table/art_director.picture_finished"),
		"flip": false},
		{"path": episode.dir.path_join("face_bare.png"), "label": Rules.say("table/art_director.picture_bare"), "flip": false}]
	var surfaces := Skins.skins_of(episode.read_json("table"))
	var p := TablePrompts.face_layers(String(spec.get("title", "")), String(spec.get("brief", "")), _plan(),
		surfaces[0] if not surfaces.is_empty() else {}, Skins.table_paints(episode.read_json("table")))
	p["images"] = images
	_submit_text("layers", p, "best")


## The layers, kept: `{"layers": [{name, add, soft}]}` - between [constant LAYERS_LEAST] and [constant LAYERS_MOST] of them, each
## named and said; "" written, else why not.
func _land_layers(text: String) -> String:
	var d: Variant = TextGen.extract_json(text)
	var list: Variant = (d as Dictionary).get("layers", []) if d is Dictionary else []
	var out: Array = []
	for l: Variant in (list as Array) if list is Array else []:
		if l is Dictionary and not String((l as Dictionary).get("add", "")).strip_edges().is_empty():
			out.append({"name": String((l as Dictionary).get("name", "layer %d" % (out.size() + 1))).strip_edges(),
				"add": String((l as Dictionary)["add"]).strip_edges(), "soft": bool((l as Dictionary).get("soft", false))})
	if out.size() < LAYERS_LEAST or out.size() > LAYERS_MOST:
		return "the art director wrote %d layers (between %d and %d are wanted)" % [out.size(), LAYERS_LEAST, LAYERS_MOST]
	return episode.write_json("layers", {"layers": out})


## One layer painted: the picture as painted so far (the bare surface, for the first layer) with layer [param k] laid on it, as it
## is in the finished picture - and nothing else.
func _make_layer(step: String, k: int, look: Dictionary, target: String) -> void:
	var list := episode.layers()
	if k < 1 or k > list.size():
		_errors[step] = "there is no layer %d in the order written" % k
		return
	var before := episode.dir.path_join("face_bare.png") if k == 1 else episode.file_of("image:layer:%d" % (k - 1))
	var l: Dictionary = list[k - 1]
	_submit_image(step, TablePrompts.layer_image(look, String(l["add"]), target, k, list.size()),
		[before, episode.file_of("image:face")])


## A layer, kept only if it lies on the surface as the picture does ([method Skins.face_fit]); else removed, and why said.
func _land_layer(step: String) -> String:
	var painted := Image.load_from_file(episode.file_of(step))
	var bare := Image.load_from_file(episode.dir.path_join("face_bare.png"))
	if painted == null or bare == null or painted.is_empty() or bare.is_empty():
		Files.remove(episode.file_of(step))
		return "the layer or the bare surface could not be read"
	var wrong := Skins.face_fit(bare, painted)
	if not wrong.is_empty():
		Files.remove(episode.file_of(step))
		return "the layer did not lie on the surface: " + wrong
	return ""


## The art director looks at the face painted first before anything is copied from it ([method _land_check]): shown it and the
## bare surface it was painted on, it keeps it or sends it back with what is wrong.
func _make_face_check() -> void:
	var images: Array = [{"path": episode.file_of("image:face"), "label": Rules.say("table/art_director.picture_face"),
		"flip": false, "edge": TextGen.LOOK_EDGE},
		{"path": episode.dir.path_join("face_bare.png"), "label": Rules.say("table/art_director.picture_bare"), "flip": false,
			"edge": TextGen.LOOK_EDGE}]
	var surfaces := Skins.skins_of(episode.read_json("table"))
	var p := TablePrompts.face_check(String(spec.get("title", "")), String(spec.get("brief", "")), _plan(),
		surfaces[0] if not surfaces.is_empty() else {})
	p["images"] = images
	_submit_text("check:face", p, "best")


## The set dresser sets the table from the plan, looking at the cloth, told the things earlier
## episodes' tables held so this one holds others. A writer that takes tools works with
## [SetDresserTools]: it builds the table a few things at a time, looks at what it built and at the
## table as the camera will film it, fixes what it sees, and hands the table in - see [method _land].
## One that cannot is asked for the table in one reply, as before.
func _make_table() -> void:
	var seen: Array = []
	var airs: Array = []
	var tables: Array = []
	var lights: Array = []
	# ...never the things the show keeps on every table, which stand on this one too ([FixedTable])
	var mine := FixedTable.names(spec.get("fixed", {}) if spec.get("fixed") is Dictionary else {})
	for e: Variant in TableEpisode.archive(episode.show, episode.seed):
		for n: Variant in (e as Dictionary)["things"]:
			if not mine.has(String(n).strip_edges().to_lower()):
				seen.append(n)
		airs.append_array((e as Dictionary).get("air", []))
		if not String((e as Dictionary).get("furniture", "")).is_empty():
			tables.append((e as Dictionary)["furniture"])
		if not String((e as Dictionary).get("light", "")).is_empty():
			lights.append((e as Dictionary)["light"])
	var cloth := episode.has("image:surface")
	var room := episode.has("image:backdrop")
	_close_tools("table")
	# a table an earlier run handed in is not this run's answer, whoever writes this one
	Files.remove(episode.job_dir("table").path_join(SetDresserTools.SUBMITTED))
	var extra := {}
	if _writer_takes_tools():
		var toolset := SetDresserTools.new(episode, _plan(), episode.job_dir("table"), String(spec.get("title", "")),
			_byline(), spec.get("fixed", {}) if spec.get("fixed") is Dictionary else {})
		var url := AgentTools.open(episode.job_dir("table"), toolset)
		if not url.is_empty():
			_tools["table"] = {"url": url, "set": toolset}
			extra = {"tools_url": url}
		else:
			toolset.release()
	var p := TablePrompts.set_dresser(String(spec.get("title", "")), String(spec.get("brief", "")), _plan(),
		episode.seed, TableLook.headroom(episode.seed), seen.slice(0, 40), cloth,
		SetDresserTools.LOOKS if not extra.is_empty() else 0, airs.slice(0, 24), _byline(),
		tables.slice(0, 10), lights.slice(0, 10), room, jumps(episode.seed, _plan()))
	var images: Array = []
	if cloth:
		images.append({"path": episode.file_of("image:surface"),
			"label": Rules.say("table/set_dresser.picture_surface"), "flip": false})
	# The room, so the light agrees with it: where its windows are, which side its sun comes from
	if room:
		images.append({"path": episode.file_of("image:backdrop"), "label": Rules.say("table/set_dresser.picture_room"),
			"flip": false})
	if not images.is_empty():
		p["images"] = images
	_submit_text("table", p, "best", extra)


## How many pictures the set dresser has taken so far, -1 while none is working with tools.
## How many pictures the agent making [param step] with its tools has taken, and may in all: `[used, most]` -
## the set dresser's or the puppeteer's - or `[]` while it has no tools open.
func looks_of(step: String) -> Array:
	var t: Dictionary = _tools.get(step, {})
	if t.is_empty():
		return []
	if t["set"] is SetDresserTools:
		return [(t["set"] as SetDresserTools).looks_used(), SetDresserTools.LOOKS]
	if t["set"] is PuppeteerTools:
		return [(t["set"] as PuppeteerTools).looks_used(), PuppeteerTools.LOOKS]
	if t["set"] is ModelTools:
		return [(t["set"] as ModelTools).looks_used(), ModelTools.LOOKS]
	if t["set"] is DecoratorTools:
		return [(t["set"] as DecoratorTools).looks_used(), DecoratorTools.LOOKS]
	if t["set"] is PainterTools:
		return [(t["set"] as PainterTools).looks_used(), PainterTools.LOOKS]
	return []


## The modeler designs what is built ([ModelTools], [AssemblyModel]), told what the plan says it is and what earlier episodes
## built. Given a writer that takes tools, it writes shapes, is told what parts they come to, looks at them and fixes what it
## sees, and hands in only what holds together. One that cannot is asked for the model in one reply.
func _make_model() -> void:
	_close_tools("model")
	Files.remove(episode.job_dir("model").path_join(ModelTools.SUBMITTED))
	var earlier: Array = []
	for e: Variant in TableEpisode.archive(episode.show, episode.seed):
		if not String((e as Dictionary).get("model", "")).is_empty():
			earlier.append((e as Dictionary)["model"])
	var extra := {}
	var looks := 0
	if _writer_takes_tools():
		var toolset := ModelTools.new(episode.job_dir("model"))
		var url := AgentTools.open(episode.job_dir("model"), toolset)
		if not url.is_empty():
			_tools["model"] = {"url": url, "set": toolset}
			extra = {"tools_url": url}
			looks = ModelTools.LOOKS
		else:
			toolset.release()
	_submit_text("model",
		TablePrompts.modeler(String(spec.get("title", "")), String(spec.get("brief", "")), _plan(), episode.seed,
		earlier.slice(0, 16), looks), "best", extra)


## The decorator designs what is painted ([DecoratorTools], [Skins]; next/painted_surface.md), told what the plan says is painted,
## every surface the set table has to paint and what earlier episodes painted. Given a writer that takes tools, it writes
## elements, looks at them painted on the surface and fixes what it sees; one that cannot is asked for the design in one reply.
func _make_skin() -> void:
	# ...where the picture was painted again in layers, the painter at the table is the host that lays them
	# (next/painted_surface.md)
	if episode.layer_count() > 0:
		_make_skin_host()
		return
	_close_tools("skin")
	Files.remove(episode.job_dir("skin").path_join(DecoratorTools.SUBMITTED))
	var surfaces := Skins.skins_of(episode.read_json("table"))
	var earlier: Array = []
	for h: Variant in TableEpisode.history(episode.show):
		var s := int((h as Dictionary)["seed"])
		if s == episode.seed or earlier.size() >= 16:
			continue
		var d: Variant = TableEpisode.open(episode.show, s).read_json("skin")
		if d is Dictionary:
			for g: Variant in (d as Dictionary).get("designs", []):
				if g is Dictionary and not String((g as Dictionary).get("name", "")).is_empty():
					earlier.append(String((g as Dictionary)["name"]))
	# ...copying the face painted first, where there is one: shown it as the surface wears it, told its colors
	var face := episode.dir.path_join("face_ref.png")
	var ref := Image.load_from_file(face) if FileAccess.file_exists(face) else null
	var palette: Array = Skins.face_palette(ref) if ref != null and not ref.is_empty() else []
		# painted again at the table, an operation at a time, by a painter that sees each land (PainterTools), where there is a
		# picture and a writer that takes tools; else traced as a design
	if not palette.is_empty() and _writer_takes_tools():
		var tbl: Variant = episode.read_json("table")
		var painter := PainterTools.new(episode.job_dir("skin"), tbl if tbl is Dictionary else {}, _plan(), face)
		if painter.ready():
			var purl := AgentTools.open(episode.job_dir("skin"), painter)
			if not purl.is_empty():
				_tools["skin"] = {"url": purl, "set": painter}
				var pp := TablePrompts.painting(String(spec.get("title", "")), String(spec.get("brief", "")), _plan(),
					painter.beats(),
					PainterTools.BUDGET, PainterTools.LOOKS)
				pp["images"] = [{"path": face, "label": Rules.say("table/painting.picture", {"px": int(Skins.FACE_PX)}),
					"flip": false}]
				_submit_text("skin", pp, "best", {"tools_url": purl})
				return
		painter.release()
	var extra := {}
	var looks := 0
	if _writer_takes_tools():
		var toolset := DecoratorTools.new(episode.job_dir("skin"), surfaces)
		toolset.reference = face if not palette.is_empty() else ""
		var url := AgentTools.open(episode.job_dir("skin"), toolset)
		if not url.is_empty():
			_tools["skin"] = {"url": url, "set": toolset}
			extra = {"tools_url": url}
			looks = DecoratorTools.LOOKS
		else:
			toolset.release()
	var p := TablePrompts.decorator(String(spec.get("title", "")), String(spec.get("brief", "")), _plan(), episode.seed, surfaces,
		earlier, looks, palette)
	if not palette.is_empty():
		p["images"] = [{"path": face, "label": Rules.say("table/decorator.picture", {"px": int(Skins.FACE_PX)}), "flip": false}]
	_submit_text("skin", p, "best", extra)


## What the decorator handed in ([param text]: `{"designs": [...]}`, or one design for the table's first surface) made safe on the
## surfaces the table has, and kept as `skin.json` - each design with where it goes, its frame and its outline.
func _land_skin(text: String) -> String:
	var d: Variant = TextGen.extract_json(text)
	if not (d is Dictionary):
		return "the design was not JSON"
	var surfaces := Skins.skins_of(episode.read_json("table"))
	if surfaces.is_empty():
		return "the table has no surface to paint (no part with `skin`)"
	var list: Array = (d as Dictionary)["designs"] if (d as Dictionary).get("designs") is Array else [d]
	var out: Array = []
	for g: Variant in list:
		if not (g is Dictionary):
			continue
		var gd: Dictionary = g
		var on := "%s/%s" % [gd.get("thing", ""), gd.get("part", "")]
		var skin: Dictionary = surfaces[0]
		for sf: Variant in surfaces:
			if on.to_lower() == ("%s/%s" % [(sf as Dictionary)["thing"], (sf as Dictionary)["part"]]).to_lower() \
				or String(gd.get("thing", "")).to_lower() == String((sf as Dictionary)["thing"]).to_lower():
				skin = sf
		var made := Skins.sanitize(gd, skin["frame"], String(skin.get("outline", "")))
		if (made["elements"] as Array).is_empty():
			continue
		out.append({"thing": skin["thing"], "part": skin["part"],
			"frame": [(skin["frame"] as Vector2).x, (skin["frame"] as Vector2).y],
			"outline": skin["outline"], "name": made["name"], "elements": gd.get("elements", [])})
	if out.is_empty():
		return "the design has no element that can be painted"
	return episode.write_json("skin", {"designs": out})


## The puppeteer blocks the episode's work ([PuppeteerTools], next/table_work.md): told the plan's work beat
## by beat, the cards as they were drawn (the work is made of them) and what on the set table can be worked -
## and, given a writer that takes tools, writing acts, told what each does, watching them and handing them in.
## One that cannot is asked for the acts in one reply.
func _make_acts() -> void:
	_close_tools("acts")
	Files.remove(episode.job_dir("acts").path_join(PuppeteerTools.SUBMITTED))
	var painted := _acts_from_painting()
	if painted != NOT_PAINTED:
		_finish("acts", painted)
		return
	var table: Variant = episode.read_json("table")
	var tbl: Dictionary = table if table is Dictionary else {}
	var extra := {}
	var looks := 0
	if _writer_takes_tools():
		var toolset := PuppeteerTools.new(episode, _plan(), episode.job_dir("acts"), tbl)
		var url := AgentTools.open(episode.job_dir("acts"), toolset)
		if not url.is_empty():
			_tools["acts"] = {"url": url, "set": toolset}
			extra = {"tools_url": url}
			looks = PuppeteerTools.LOOKS
		else:
			toolset.release()
	var things: Array = TableLook.sanitize_table(tbl, _look())["things"] if not tbl.is_empty() else []
	var p := TablePrompts.puppeteer(String(spec.get("title", "")), String(spec.get("brief", "")), _plan(), episode.seed,
		_drawn(episode.card_count()), Motions.table_text(things), looks)
	_submit_text("acts", p, "best", extra)


## What [method _acts_from_painting] says of a design no painter laid.
const NOT_PAINTED := "-"


## The acts a painter's painting makes (PainterTools): its operations beat by beat in the order they were laid, each run of them
## with one tool and one way of laying an act - the hand putting one tool down and taking up the next as the work asks, the beat's
## passage spoken over all of them - each told what its operations took ([method Skins.act_natural]). Written as `acts.json`: ""
## done, else what was wrong; [constant NOT_PAINTED] for a design no painter laid (the puppeteer blocks it).
func _acts_from_painting() -> String:
	var got := acts_from_painting(episode.read_json("skin"), episode.read_json("table"), episode.beat_count())
	if got.is_empty():
		return NOT_PAINTED
	if (got["acts"] as Array).is_empty():
		return "the painting has no operation in any beat"
	return episode.write_json("acts", got)


## [method _acts_from_painting]'s acts, from the design [param doc] (`skin.json`) and table [param tbl] of an episode of [param
## beats] beats: `{acts: [...]}`, or empty for a design no painter laid.
static func acts_from_painting(doc: Variant, tbl: Variant, beats: int) -> Dictionary:
	if not (doc is Dictionary) or not (tbl is Dictionary):
		return {}
	var design: Dictionary = {}
	for g: Variant in (doc as Dictionary).get("designs", []):
		if g is Dictionary:
			design = g
			break
	var els: Array = design.get("elements", [])
	if els.is_empty() or not els.all(func(e: Variant) -> bool: return e is Dictionary and (e as Dictionary).get("plan") is Dictionary):
		return {}
	var on := String(design.get("thing", ""))
	var safe := Props.sanitize(tbl as Dictionary, [])
	var water := _clearest_liquid(safe)
	var towel := _towel(safe)
	var keys: Array = ["intro"]
	for k in range(1, beats + 1):
		keys.append(str(k))
	keys.append("close")
	var acts: Array = []
	for key: Variant in keys:
		var run: Array = []
		var run_of := ""
		var k := [0]           # (a lambda keeps a number as it was: counted in a list)
		var flush := func() -> void:
			if run.is_empty():
				return
			k[0] += 1
			var pl: Dictionary = (run[0] as Dictionary)["plan"]
			var how := String(pl["how"])
			var paints: PackedStringArray = []
			var layers: Array = []        # ...and the layers it lays, by the names they keep through a repaint (layers.json)
			for e: Variant in run:
				var pot := String(((e as Dictionary)["plan"] as Dictionary).get("pot", ""))
				if not pot.is_empty() and not paints.has(pot):
					paints.append(pot)
				var layer := Manuscript.slug(String((e as Dictionary).get("stage", "")))
				if not layer.is_empty() and not layers.has(layer):
					layers.append(layer)
			var track := {"thing": String(pl["thing"]), "part": String(pl["part"]), "law": "paint", "on": on,
				"paint": run.map(func(e: Dictionary) -> String: return String(e["id"])), "manner": String(Skins.PAINTER_HOWS.get(how, "pat"))}
			if not water.is_empty():
				track["rinse"] = water
			if not towel.is_empty():
				track["dry"] = towel
			acts.append({"name": "%s %d %s"
				% ["intro" if key == "intro" else ("close" if key == "close" else "stage " + String(key)), k[0],
				String(pl["part"])],
				"beat": key if key in ["intro", "close"] else int(key), "about": "%s with the %s: %s"
					% [how, String(pl["part"]), ", ".join(paints)],
				"length": "under", "cues": [], "tracks": [track], "layers": layers})
			run.clear()
		for e: Variant in els:
			var pl: Dictionary = (e as Dictionary)["plan"]
			if String(pl.get("beat", "")) != String(key):
				continue
			var of := "%s/%s/%s" % [pl["thing"], pl["part"], pl["how"]]
			if of != run_of:
				flush.call()
				run_of = of
			run.append(e)
		flush.call()
	return {"acts": acts.slice(0, Motions.MAX_ACTS)}


## The clearest liquid on table [param safe] (made safe): where a brush is rinsed; "" none.
static func _clearest_liquid(safe: Dictionary) -> String:
	var mats: Dictionary = safe.get("materials", {})
	var best := ""
	var clear := -1.0
	for t: Variant in safe.get("things", []):
		for pd: Variant in PainterTools._leaf_parts((t as Dictionary)["parts"]):
			var m: Dictionary = mats.get(String((pd as Dictionary).get("material", "")), {})
			if String(m.get("kind", "")) == "liquid" and float(m.get("clarity", 0.0)) > clear:
				clear = float(m.get("clarity", 0.0))
				best = String((t as Dictionary)["name"])
	return best


## A thing on table [param safe] all of cloth that nothing is taken from: where a tool is dried; "" none.
static func _towel(safe: Dictionary) -> String:
	var mats: Dictionary = safe.get("materials", {})
	for t: Variant in safe.get("things", []):
		var leaves := PainterTools._leaf_parts((t as Dictionary)["parts"])
		var cloth := not leaves.is_empty()
		for pd: Variant in leaves:
			if String((mats.get(String((pd as Dictionary).get("material", "")), {}) as Dictionary).get("kind", "")) != "fabric" \
				or (pd as Dictionary).has("work"):
				cloth = false
		if cloth:
			return String((t as Dictionary)["name"])
	return ""


## What an agent handed in with a tool for [param step] (its job's `submitted.json`), or "" - an
## answer that does not depend on its last words, or on its run ending cleanly.
func _handed_in(step: String) -> String:
	var path := episode.job_dir(step).path_join(SetDresserTools.SUBMITTED)
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""


func _make_say(who: String) -> void:
	if episode.wants_game():
		_make_scene(who)
		return
	if who.is_valid_int():
		var positions: Array = ((_plan().get("spread", {}) as Dictionary).get("positions", []) as Array)
		var k := int(who) - 1
		if k >= 0 and k < positions.size() and positions[k] is Dictionary \
				and String((positions[k] as Dictionary).get("comment", "")) == "none":
			_finish("say:" + who, episode.write_text("say:" + who, ""))
			return
	_submit_text("say:" + who, say_prompt(who), "best")


## The reader's prompt for passage [param who] ("intro", "1".."N", "close"): the passages before it and [method _drawn] up to its
## card - nothing else reaches it - and `images`, the paintings it talks about: card K's own for card K when K is one it may stop
## on ([method TablePrompts.remarks]), every card's for the close, none for the intro; and whether card K is one read with the
## cards already down ([method TablePrompts.links]). A reversed card is sent upside down, as the viewer sees it. Public so the
## gate can hold the producer itself, not only the prompt builder, to all of that.
func say_prompt(who: String) -> Dictionary:
	var n := episode.card_count()
	# the passages between the intro and the close: a card's each, or a beat's of a show that draws none
	var beats := episode.beat_count()
	var said: Array = []
	var drawn: Array = []
	# Card k's work passage (next/table_work.md): everything said through card K's own, the cards up to K
	var work_k := int(who.trim_prefix("work:")) if who.begins_with("work:") else 0
	if who == "intro":
		pass
	elif who == "close":
		said = _said(beats)
		drawn = _drawn(n)
	elif work_k > 0:
		said = _said(work_k, false)
		drawn = _drawn(episode.reveal_of(work_k))
	elif episode.cardless():
		# A beat of a show with no cards: everything said before it, and no card
		said = _said(int(who) - 1)
	else:
		var k := int(who)
		said = _said(k - 1)
		# The cards on the table by now: up to this one - or, swept out in a waterfall, up to its last
		drawn = _drawn(episode.reveal_of(k))
	# The paintings go with a passage only where the reader may stop on one ([method TablePrompts.remarks]):
	# a card left out reaches it by name and meaning alone
	var remark := true
	# ...and a share of the cards is read with the cards already down ([method TablePrompts.links])
	var link := false
	if who != "intro" and who != "close" and work_k == 0:
		var shares := TablePrompts.remarks(episode.seed, n)
		remark = int(who) - 1 < shares.size() and bool(shares[int(who) - 1])
		var links := TablePrompts.links(episode.seed, n)
		link = int(who) - 1 < links.size() and bool(links[int(who) - 1])
	var images: Array = []
	if who != "intro" and remark and work_k == 0:
		var plan_pos: Array = ((_plan().get("spread", {}) as Dictionary).get("positions", [])) as Array
		var first := 1 if who == "close" else int(who)
		for k in range(first, (drawn.size() if who == "close" else first) + 1):
			var c: Dictionary = drawn[k - 1]
			var pos: Variant = plan_pos[k - 1] if k - 1 < plan_pos.size() else {}
			var where := String((pos as Dictionary).get("name", "")) if pos is Dictionary else ""
			var label := Rules.say("table/reader.picture_" + ("now" if who != "close" else "closing"), {"k": k, "where": where,
				"name": String(c.get("name", "")), "reversed": bool(c.get("reversed", false))})
			# ...a written card has none: its writing is its face
			if episode.written_card(k):
				continue
			images.append({"path": episode.file_of("image:card:%d" % k), "label": label,
				"flip": bool(c.get("reversed", false))})
	var names: Array = []
	for c: Variant in _deck():
		names.append(String((c as Dictionary).get("name", "")))
	# ...and what its painting gets wrong, when the art director could not have it put right
	var misses: Array = []
	if who.is_valid_int():
		var check: Variant = episode.read_json("check:%s" % who)
		if check is Dictionary and not bool((check as Dictionary).get("kept", true)):
			misses = Array(DataPath.strings((check as Dictionary).get("faults", [])))
	var p := TablePrompts.reader(String(spec.get("title", "")), String(spec.get("brief", "")),
		_plan(), who, said, drawn, beats, not images.is_empty(), TableEpisode.archive(episode.show, episode.seed), names,
		_voices(), remark, link, misses, _acts_of(_beat_of("say:" + who, episode.cardless())).map(
			func(a: Act) -> Dictionary: return a.to_dict()), _said_word())
	p["images"] = images
	# ...and what the format the episode is shown in lets its reader write in a passage (the studio's acts), where it says - with
	# the passage's planned work, where the reader writes the work itself
	var told: Variant = _format_answer("reader_rules", [_own_work_of(who, p["words"])])
	if told is String and not (told as String).is_empty():
		p["prompt"] = String(p["prompt"]) + "\n\n" + String(told)
	# ...told why, where its last try was handed back
	var why := String(_sent_back.get("say:" + who, ""))
	if not why.is_empty():
		p["prompt"] = String(p["prompt"]) + "\n\n" \
			+ Rules.say("table/show.sent_back", {"why": why if why.ends_with(".") else why + "."})
	return p


## What a passage's reader is told of its work where it writes the work itself ([method TableEpisode.own_work]): `work` (its
## beat's, in the producer's words; "" for none), `beat` ("intro", "close" or its number), `words` (the words it is asked for),
## `said_word` (seconds a word), `quiet` (the share of the episode with no words, [method TablePrompts.quiet_of]), `show` (the
## show it is of), `episode` (its folder: what stands on its set), `adds` (what its plan brings onto the set, [method
## land_adds]) and `before` (the episode's topic and the work planned ahead of this beat's, where what it leaves unnamed was
## named). Empty where it does not.
func _own_work_of(who: String, words: Vector2i) -> Dictionary:
	if not episode.own_work():
		return {}
	var plan := _plan()
	var works := TableEpisode.work_of(plan)
	var before := PackedStringArray([String(plan.get("topic", ""))])
	for k: String in ["intro"] + range(1, TableLook.beats(plan) + 1).map(func(i: int) -> String: return str(i)) + ["close"]:
		if k == who:
			break
		before.append(String(works.get(k, "")))
	return {"work": String(works.get(who, "")), "before": "\n".join(before), "beat": who, "words": words,
		"said_word": _said_word(),
		"quiet": TablePrompts.quiet_of(plan), "show": episode.show, "episode": episode.dir,
		"adds": plan.get("adds", []) if plan.get("adds") is Array else []}


## A generated passage's word count, excluding voice and stage marks. A small tolerance allows for differing word counters.
static func short_passage(text: String, requested: Vector2i) -> String:
	var spoken := Manuscript._rx(Manuscript.COMMENT).sub(text, " ", true)
	var count := Manuscript._rx("\\S+").search_all(spoken).size()
	if count < floori(float(requested.x) * 0.9):
		return Rules.say("table/reader.short", {"count": count, "lo": requested.x, "hi": requested.y})
	return ""


## The intro and the passages for cards 1..upto, in order - each card's work passage after its own, but the
## last card's when [param last_work] is false (the work passage being written now).
func _said(upto: int, last_work := true) -> Array:
	var out := [episode.read_text("say:intro")]
	var works := episode.work_plan()
	for k in range(1, upto + 1):
		out.append(episode.read_text("say:%d" % k))
		if works.has(str(k)) and (k < upto or last_work) and episode.has("say:work:%d" % k):
			out.append(episode.read_text("say:work:%d" % k))
	return out


## The beat a passage's work belongs to ("intro", "close", a card's place for its work passage), or "" - and,
## in a show that draws no cards ([param bare]), a beat's own passage: it is said while its work is done.
static func _beat_of(step: String, bare := false) -> String:
	if step == "say:intro":
		return "intro"
	if step == "say:close":
		return "close"
	if step.begins_with("say:work:"):
		return step.trim_prefix("say:work:")
	if bare and step.trim_prefix("say:").is_valid_int():
		return step.trim_prefix("say:")
	return ""


## The acts of [param beat], as the puppeteer blocked them (`acts.json`, made safe) - none for a beat with no
## work, or before they are blocked. A reader is handed its own beat's alone: no cheating holds for the work.
func _acts_of(beat: String) -> Array[Act]:
	if beat.is_empty() or not episode.has("acts") or episode.own_work():
		return []
	var acts := Motions.of_beat(Motions.sanitize_acts(episode.read_json("acts"), episode.beat_count()), beat)
	# ...what is painted takes what its strokes take ([Skins]): a reader is told it, and its words leave room for it
	if episode.has("skin"):
		var doc: Variant = episode.read_json("skin")
		var all_acts: Variant = episode.read_json("acts")
		var folded := Skins.folded_coats((all_acts as Dictionary).get("acts", []) if all_acts is Dictionary else [], doc
			if doc is Dictionary else {})
		for a in acts:
			var natural := Skins.act_natural(a, doc if doc is Dictionary else {}, episode.read_json("table"),
				FileAccess.file_exists(episode.dir.path_join("face_ref.png")), folded)
			if natural > 0.0:
				a.natural = natural
				a.has_natural = true
				a.length = natural
	return acts


## The script edited whole, written back to its passages (next/editing.md, design point 3): [param text] split where its marks are
## ([method MarkedScript.split]) and each passage's words written to its step, then the script put together from them again, so
## neither is ever made over the other. Its table marks are the show's: the same moves in the same order ([method choreography]);
## the words between them, and every mark among the words (the studio's acts), are the hand's. A passage the same as in [param
## base] (the text as it was read) is left as the episode has it, so a passage made again under a window still open is never
## written back as it was. AN EDIT LOCKS NOTHING: it is taken as the passages stand ([method KeptSteps.carry_over]), so no passage
## after it goes stale, and the 🔒 stays the author's. A mark among the words that nothing plays ([method script_faults]) refuses
## it. A game's script is its play, as it was played. "" written, else why not (and nothing written).
func write_script(text: String, base := "") -> String:
	if episode.wants_game():
		return write_game_script(text)
	var moves := choreography(_plan(), _drawn(episode.card_count()))
	var parts := MarkedScript.of("table").split(text)
	if not String((parts[0] as Dictionary)["text"]).is_empty():
		return "the script has words before its first mark, where no passage is"
	var marked: Array = parts.slice(1)
	if marked.size() != moves.size():
		return "the script has %d marks where the show has %d moves: edit the words between them, and leave the marks as they are" % [marked.size(), moves.size()]
	var before: Array = MarkedScript.of("table").split(base).slice(1) if not base.is_empty() else []
	var marks := _format_marks()
	var writes := {}
	for i in moves.size():
		var mv: Dictionary = moves[i]
		var p: Dictionary = marked[i]
		if String(p["kind"]) != String(mv["kind"]) or int(p["card"]) != int(mv.get("card", 0)):
			return "mark %d is \"%s %d\" where the show has \"%s %d\": the marks are the show's moves" \
				% [i + 1, String(p["kind"]), int(p["card"]), String(mv["kind"]), int(mv.get("card", 0))]
		var say := String(mv.get("say", ""))
		if say.is_empty():
			if not String(p["text"]).is_empty():
				return "the words after mark %d (%s) have no passage to go in: that move has none" % [i + 1, String(mv["kind"])]
			continue
		# ...a passage not changed here stands as the episode has it
		if before.size() == marked.size() and String((before[i] as Dictionary)["text"]) == String(p["text"]):
			continue
		if episode.read_text(say).strip_edges() != String(p["text"]):
			var odd := odd_marks(String(p["text"]), marks)
			if not odd.is_empty():
				return "%s after mark %d (%s) is no mark the show plays: write it as one it knows, or take it out" \
					% [odd[0], i + 1, String(mv["kind"])]
			writes[say] = String(p["text"])
	if writes.is_empty():
		return ""
	# ...and the script put together again inside the same edit, so it too stands as made, never as a hand's change
	return episode.carry_over(func() -> String:
		for say: Variant in writes:
			var wrote := episode.write_text(String(say), String(writes[say]))
			if not wrote.is_empty():
				return wrote
		return _make_script())


## Every comment in passage [param text] that is no mark a passage may carry (what [method voice_marks_only] would drop: not the
## voice's, not a chapter, not one of [param marks], the format's own): nothing plays it, so it is said, never passed silently.
static func odd_marks(text: String, marks := "") -> PackedStringArray:
	var out := PackedStringArray()
	for m in Manuscript._rx(Manuscript.COMMENT).search_all(text):
		if voice_marks_only(m.get_string(), [], marks).strip_edges().is_empty():
			out.append(m.get_string())
	return out


## What the episode's script writer is told of the marks a passage may carry, where the format lets its reader write marks of its
## own (the studio's acts, its head and its eyes): the format's `reader_rules`, told what stands on this episode's set and nothing
## planned. "" where it lets none.
func writer_rules() -> String:
	var plan := _plan()
	var told: Variant = _format_answer("reader_rules", [{"show": episode.show, "episode": episode.dir,
		"adds": plan.get("adds", []) if plan.get("adds") is Array else []}])
	return String(told) if told is String else ""


## What is wrong with the marks of script [param text], passage by passage, as the format reads them - a mark nothing plays
## ([method odd_marks]) and what its `reader_check` finds (a word an act does not know, a quiet voice over loud hands): a line a
## passage, "" for nothing. What the script writer is told after each change it makes.
func script_faults(text: String) -> String:
	if episode.wants_game():
		return ""
	var marks := _format_marks()
	var out := PackedStringArray()
	for d: Dictionary in MarkedScript.of("table").split(text).slice(1):
		var t := String(d.get("text", ""))
		if t.is_empty():
			continue
		var said := PackedStringArray()
		var odd := odd_marks(t, marks)
		if not odd.is_empty():
			said.append(Rules.say("table/show.no_mark", {"marks": ", ".join(odd)}))
		var check: Variant = _format_answer("reader_check", [t, {"show": episode.show, "episode": episode.dir}])
		if check is String and not String(check).is_empty():
			said.append(String(check))
		if not said.is_empty():
			var card := int(d.get("card", 0))
			out.append(Rules.say("table/show.passage_faults", {"mark": "table: %s%s" % [String(d.get("kind", "")),
				(" %d" % card) if card > 0 else ""], "faults": "; ".join(said)}))
	return "\n".join(out)


# --- a game's script, read and edited (EpisodeScript) ------------------------------------------------------------------------

## A table mark with what it is after a bar: `<!-- table: KIND ID | what it is -->`.
const MARK_RX := "<!--\\s*table:\\s*([a-z_]+)(?:\\s+([a-z0-9-]+))?\\s*(?:\\|([^>]*?))?\\s*-->"


## A game's script with every table mark saying what it is ([method write_game_script] reads it back): a picture its name and what
## it shows, a throw who threw what and what came of it, a figure where it goes. What follows the bar is read back only from a
## picture's mark; every other mark's is for reading. [param text], a version of it there has been.
func readable_script(text := episode.read_text("script")) -> String:
	if not episode.wants_game():
		return text
	var by_id := {}
	for e: Variant in episode.events_before(""):
		by_id[int((e as Dictionary).get("id", 0))] = e
	var rx := RegEx.create_from_string(MARK_RX)
	var out := ""
	var at := 0
	for m in rx.search_all(text):
		out += text.substr(at, m.get_start() - at)
		var kind := m.get_string(1)
		var id := m.get_string(2)
		var said := _mark_said(kind, by_id.get(int(id), {}) if id.is_valid_int() else {})
		out += "<!-- table: %s%s%s -->" \
			% [kind, (" " + id) if not id.is_empty() else "", (" | " + said) if not said.is_empty() else ""]
		at = m.get_end()
	return out + text.substr(at)


## What a mark of [param kind] is, in a line, from its event [param e].
static func _mark_said(kind: String, e: Dictionary) -> String:
	var clean := func(v: Variant) -> String: return " ".join(String(v).replace("-->", "").replace("--", "-").replace(">", "").split("\n", false)).strip_edges()
	match kind:
		"picture":
			return "%s: %s" % [clean.call(e.get("name", "")), clean.call(e.get("looks", ""))] if not e.is_empty() else ""
		"roll", "move", "place", "turn":
			if e.is_empty():
				return ""
			return clean.call(Rules.say("table/show.mark_said_" + kind, {"who": e.get("who", ""),
				"notation": e.get("notation", ""), "why": e.get("why", ""), "words": e.get("words", ""),
				"figure": e.get("figure", ""), "to": str(e.get("to", "")), "at": str(e.get("at", ""))}))
		"fall", "rise", "remove":
			return clean.call("%s %s" % [e.get("figure", ""), kind]) if not e.is_empty() else ""
		"board":
			return Rules.say("table/show.mark_said_board")
	return ""


## A game's script written back ([method readable_script]'s, or as it is): the words between its stretches' marks go back to their
## passages, taken as they stand (no lock, [method KeptSteps.carry_over]); a picture's mark may be moved, taken out, given new
## words ("NAME: what it shows", painted again from them) or added (`picture new`); every other table mark must stand as it stood,
## in order - what was thrown was thrown. "" written, else why not.
func write_game_script(text: String) -> String:
	var rx := RegEx.create_from_string(MARK_RX)
	var events := episode.events_before("")
	var by_id := {}
	var next := 0
	for e: Variant in events:
		by_id[int((e as Dictionary).get("id", 0))] = e
		next = maxi(next, int((e as Dictionary).get("id", 0)))
	# ...every mark but a picture's, in order, as the script stands and as written
	var fixed := func(t: String) -> Array:
		var out: Array = []
		for m in rx.search_all(t):
			if m.get_string(1) != "picture":
				out.append("%s %s" % [m.get_string(1), m.get_string(2)])
		return out
	var was: Array = fixed.call(episode.read_text("script"))
	var now: Array = fixed.call(text)
	if was != now:
		for i in mini(was.size(), now.size()) + 1:
			if i >= was.size() or i >= now.size() or was[i] != now[i]:
				return "the table's marks are as they happened: \"%s\" is where \"%s\" was - edit the words and the pictures, and leave the rest as it stands" % [now[i] if i < now.size() else "nothing", was[i] if i < was.size() else "nothing"]
	# ...each picture's words taken; a new one made; every mark written back bare
	var renamed := {}
	var made: Array = []
	var bare := ""
	var at := 0
	for m in rx.search_all(text):
		bare += text.substr(at, m.get_start() - at)
		var kind := m.get_string(1)
		var id := m.get_string(2)
		if kind == "picture":
			var said := m.get_string(3).strip_edges()
			var colon := said.find(":")
			var name := said.substr(0, colon).strip_edges() if colon > 0 else ""
			var looks := said.substr(colon + 1).strip_edges() if colon > 0 else said
			if id == "new":
				if looks.is_empty():
					return "a new picture says what it shows: <!-- table: picture new | NAME: what it shows -->"
				next += 1
				id = str(next)
				made.append({"id": next, "kind": "picture", "name": name if not name.is_empty() else looks.left(40),
					"looks": looks, "shows": []})
			elif not id.is_valid_int() or not by_id.has(int(id)):
				return "there is no picture %s in this episode: a new one is written \"picture new\"" % id
			elif not looks.is_empty():
				var e: Dictionary = by_id[int(id)]
				if looks != String(e.get("looks", "")) or (not name.is_empty() and name != String(e.get("name", ""))):
					renamed[int(id)] = {"name": name if not name.is_empty() else String(e.get("name", "")), "looks": looks}
		bare += "<!-- table: %s%s -->" % [kind, (" " + id) if not id.is_empty() else ""]
		at = m.get_end()
	bare += text.substr(at)
	# ...written as an edit, no step's making: what was made from the passages and the script (the stretches after, the figures)
	# stays as fresh as it was, and a page goes stale by its own picture alone
	episode.pages_own_pictures()
	return episode.carry_over(func() -> String: return _write_game_words(bare, renamed, made, rx), false)


## The words and pictures of an edited script written back ([method write_game_script]): the session's events, each stretch's
## passage, and the script put together again. "" written, else why not.
func _write_game_words(bare: String, renamed: Dictionary, made: Array, rx: RegEx) -> String:
	# ...the session's events, each stretch's file, as the pictures now are: a new picture is the session's last, so no page that
	# is painted already changes its number
	var order := ["say:intro"]
	for k in range(1, episode.beat_count() + 1):
		order.append("say:%d" % k)
	order.append("say:close")
	var files: Array = []
	for st: Variant in order:
		if FileAccess.file_exists(episode.events_file(String(st))):
			files.append(episode.events_file(String(st)))
	if not renamed.is_empty() or not made.is_empty():
		for i in files.size():
			var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(String(files[i])))
			if not (got is Array):
				continue
			for e: Variant in got:
				if renamed.has(int((e as Dictionary).get("id", 0))):
					(e as Dictionary).merge(renamed[int((e as Dictionary)["id"])], true)
			if i == files.size() - 1:
				(got as Array).append_array(made)
			# ...beside it, then moved over: every write lands whole
			var wrote := Files.write_text(String(files[i]), JSON.stringify(got))
			if not wrote.is_empty():
				return wrote
	# ...the words, stretch by stretch: what lies between one stretch's mark and the next is its passage
	var moves: Array = []
	for mv: Dictionary in choreography(_plan(), _drawn(episode.card_count())):
		if not String(mv.get("say", "")).is_empty() \
			and not (String(mv["kind"]) == "work" and episode.read_text(String(mv["say"])).is_empty()):
			moves.append(mv)
	var starts: Array = []
	var mi := 0
	for m in rx.search_all(bare):
		if mi < moves.size() and m.get_string(1) == String(moves[mi]["kind"]) and int(m.get_string(2)) \
			== int((moves[mi] as Dictionary).get("card", 0)):
			starts.append({"say": String(moves[mi]["say"]), "from": m.get_end(), "mark": m.get_start()})
			mi += 1
	if starts.size() != moves.size():
		return "a stretch's own mark is missing: the script's stretches begin where they did"
	for i in starts.size():
		var end := bare.length() if i + 1 >= starts.size() else int(starts[i + 1]["mark"])
		var words := bare.substr(int(starts[i]["from"]), end - int(starts[i]["from"])).strip_edges()
		var say := String(starts[i]["say"])
		if words != episode.read_text(say).strip_edges():
			var err := episode.write_text(say, words)
			if not err.is_empty():
				return err
	return _make_script()


func _make_script() -> String:
	if episode.wants_game():
		var wrong := _write_game()
		if not wrong.is_empty():
			return wrong
	var n := episode.card_count()
	var passages: Array = []
	for mv: Dictionary in choreography(_plan(), _drawn(n)):
		var text := episode.read_text(String(mv["say"])) if not String(mv.get("say", "")).is_empty() else ""
		# (a stretch the game ended before was never played: no mark, no chapter)
		if episode.wants_game() and text.is_empty() and String(mv["kind"]) == "work":
			continue
		passages.append({"kind": mv["kind"], "card": mv.get("card", 0), "last": mv.get("last", mv.get("card", 0)), "text": text})
	return episode.write_text("script", MarkedScript.of("table").compose(passages))


## The moves of an episode, in order, from its [param plan]'s staging and positions and its [param cards] as drawn: `[{kind, card,
## last, say}]` - each a written verb ([Moves]) and the passage read after it (`say`, a step's name, or "" for a move with
## no words of its own). The opening (the shuffle, or the box opened) and the intro; then each card as its position says it comes
## - drawn (a jumper when it flew out), dealt, or swept out with the swept positions after it, each then shown - and the moves its
## position makes after its passage (`then`: tap, untap); the spread and the close. A show that draws no cards begins, and each of
## its beats opens with its work (`work K`, K the beat), said in its own passage.
static func choreography(plan: Dictionary, cards: Array) -> Array:
	var staging := TableLook.staging_of(plan)
	var pos: Array = ((plan.get("spread", {}) as Dictionary).get("positions", [])) as Array if plan.get("spread") is Dictionary \
		else []
	var out: Array = [{"kind": Moves.of("table").source_of(String(staging["source"])).opens, "card": 0,
		"say": "say:intro"}]
	if String(staging["source"]) == "none":
		for b in range(1, pos.size() + 1):
			out.append({"kind": "work", "card": b, "say": "say:%d" % b})
		out.append({"kind": "spread", "card": 0, "say": "say:close"})
		return out
	var n := cards.size()
	var k := 1
	var at := func(i: int) -> Dictionary: return pos[i - 1] if i >= 1 and i <= pos.size() and pos[i - 1] is Dictionary else {}
	while k <= n:
		var p: Dictionary = at.call(k)
		var comes := String(p.get("comes", "drawn"))
		if comes == "searched" and String(staging["source"]) == "box":
			out.append({"kind": "rummage", "card": 0, "say": ""})
		if comes == "swept":
			var last := k
			while last < n and String((at.call(last + 1) as Dictionary).get("comes", "")) == "swept":
				last += 1
			out.append({"kind": "fan", "card": k, "last": last, "say": ""})
			for j in range(k, last + 1):
				out.append({"kind": "show", "card": j, "say": "say:%d" % j})
				out.append_array(_then_moves(at.call(j), j))
				out.append_array(_work_move(plan, j))
			k = last + 1
			continue
		var kind := "deal" if comes == "dealt" \
			else ("jumper" if bool((cards[k - 1] as Dictionary).get("jumper", false)) else "draw")
		out.append({"kind": kind, "card": k, "say": "say:%d" % k})
		if bool(p.get("linger", false)) and String(p.get("comment", "")) == "none" and kind == "draw":
			out.append({"kind": "linger", "card": 0, "say": ""})
		out.append_array(_then_moves(p, k))
		out.append_array(_work_move(plan, k))
		k += 1
	out.append({"kind": "spread", "card": 0, "say": "say:close"})
	return out


## The work after card [param k]'s passage (next/table_work.md), where the plan has any: the card goes down and
## its work begins, talked through in its own passage.
static func _work_move(plan: Dictionary, k: int) -> Array:
	return [{"kind": "work", "card": k, "say": "say:work:%d" % k}] if TableEpisode.work_of(plan).has(str(k)) else []


## The moves position [param p] makes after its passage: `then`'s `tap N`, `untap N`, each naming a card
## already on the table - one of 1..[param n].
static func _then_moves(p: Dictionary, n: int) -> Array:
	var out: Array = []
	for m: Variant in p.get("then", []) if p.get("then") is Array else []:
		var parts := String(m).strip_edges().to_lower().split(" ", false)
		if parts.size() == 2 and parts[0] in ["tap", "untap"] and parts[1].is_valid_int() \
				and int(parts[1]) >= 1 and int(parts[1]) <= n:
			out.append({"kind": String(parts[0]), "card": int(parts[1]), "say": ""})
	return out


# --- landing a job -------------------------------------------------------------------------

## Job [param step] ended with [param res], landed: whether its answer landed (written where it goes), or was refused - to be
## asked again, or failed for good ([member _errors]).
func _land(step: String, res: Dictionary) -> bool:
	# The solver's session, ended: what it handed in, or an honest account of a run that handed in nothing ([method _land_solve])
	if step == "solve":
		var t: Dictionary = _tools.get("solve", {})
		var checks := int((t["set"] as SolverTools).checks) if not t.is_empty() and t["set"] is SolverTools else 0
		var handed_in := _handed_in("solve")
		_close_tools("solve")
		if handed_in.is_empty() and not _resume_info(step).is_empty():
			_errors[step] = String(res.get("error", "The solver stopped before submitting; its progress can be resumed."))
			return false
		var why := _land_solve(handed_in, res, checks)
		if why.is_empty():
			# what the runs left in their folder was scratch: what they did is in runs.json
			Files.remove_tree(episode.job_dir("solve").path_join("compute"))
			_errors.erase(step)
			return true
		push_warning("ghost: table solve - %s" % why)
		if int(_tries.get(step, 0)) > SOLVE_RETRIES:
			_errors[step] = why
		return false
	var err := ""
	var had_tools := _tools.has(step)
	var handed := _handed_in(step) if had_tools else ""
	_close_tools(step)
	if not handed.is_empty():
		match String(step.split(":")[0]):
			"acts":
				err = _land_acts(handed)
			"model":
				err = _land_model(handed)
			"skin":
				err = _land_skin(handed)
			"prep":
				err = _land_prep(handed)
			"diorama", "minis":
				err = _land_models(step, handed)
			"say":
				err = _land_scene(step, handed)
			"page_look":
				err = _land_page_look(handed)
			_:
				err = _land_table(handed)
	elif episode.wants_game() and (step in ["prep", "diorama", "minis", "page_look"] or step.begins_with("say:")):
		err = String(res.get("error", "")) if not bool(res.get("ok", false)) else "it stopped without handing its work in"
	elif not bool(res.get("ok", false)):
		err = String(res.get("error", "the job failed"))
	else:
		match String(step.split(":")[0]):
			"plan":
				err = _land_plan(String(res.get("text", "")))
			"design":
				err = _land_design(step, String(res.get("text", "")))
			"layers":
				err = _land_layers(String(res.get("text", "")))
			"check":
				err = _land_check(step, String(res.get("text", "")))
			"kit":
				err = _land_kit(step, String(res.get("text", "")))
			"acting":
				err = _land_acting(String(res.get("text", "")))
			"references":
				err = _land_references(String(res.get("text", "")))
			"say":
				# ...keeping the act cues its own beat's acts may be started by ([MarkedScript], `<!-- act: name -->`)
				var beat_acts := _acts_of(_beat_of(step, episode.cardless()))
				var cues: Array = beat_acts.map(func(a: Act) -> String: return a.name)
				var t := own_voices(clean_spoken(String(res.get("text", "")), cues, _format_marks()), _voices(), _reader_name())
				t = fit_silence(t, beat_acts, _said_word())
								# no notation in what is said: a voice handed TeX reads its marks
				var notation := notation_in(t)
				var short := short_passage(t, say_prompt(step.trim_prefix("say:"))["words"]) if _plan().has("minutes") else ""
				# ...and what the episode's format finds wrong with the marks it lets its reader write, once (told why when asked
				# again)
				var who := step.trim_prefix("say:")
				var marked: Variant = _format_answer("reader_check", [t, _own_work_of(who, say_prompt(who)["words"])])
				var mark_fault := String(marked) if marked is String and int(_tries.get(step, 0)) <= RETRIES else ""
				if t.split(" ", false).size() < (1 if step.split(":")[1].is_valid_int() else 20):
					err = "the reader wrote nothing speakable"
				elif not short.is_empty():
					err = short
					_sent_back[step] = short
				elif not mark_fault.is_empty():
					err = mark_fault
					_sent_back[step] = mark_fault
				elif not_words(t):
					# (a stray mark is kept once asked again; a reply that is mostly notation is no passage, and is never kept)
					err = "it is not written as words to say"
				elif not notation.is_empty() and int(_tries.get(step, 0)) <= RETRIES:
					err = "its words carry notation the voice cannot say (%d line%s): %s" \
						% [notation.size(), "" if notation.size() == 1 else "s", notation[0]]
				else:
					if not notation.is_empty():
						push_warning("ghost: table %s - kept with notation in its words: %s" % [step, notation[0]])
					err = episode.write_text(step, t)
					_sent_back.erase(step)
			"image":
				# ...a sticker's painting lands beside the episode, and is cut into the step's own file ([method _start_cut])
				if step.get_slice(":", 1) in TableEpisode.STICKERS and step.get_slice(":", 2).is_valid_int():
					if not FileAccess.file_exists(episode.painted_of(step)):
						err = "the picture did not arrive"
					else:
						_start_cut(step)
					if err.is_empty():
						_errors.erase(step)
						return true
				err = "" if episode.has(step) else "the picture did not arrive"
				if err.is_empty() and step == "image:height":
					err = _land_height()
				if err.is_empty() and step == "image:face":
					err = _land_face()
				if err.is_empty() and step.begins_with("image:layer:"):
					err = _land_layer(step)
			"model":
				err = _land_model(String(res.get("text", "")))
				if not err.is_empty() and had_tools:
					err = "the modeler stopped without handing its model in"
			"skin":
				err = _land_skin(String(res.get("text", "")))
				if not err.is_empty() and had_tools:
					err = "the decorator stopped without handing its design in"
			"table":
				err = _land_table(String(res.get("text", "")))
				if not err.is_empty() and had_tools:
					err = "the set dresser stopped without handing its table in"
			"acts":
				err = _land_acts(String(res.get("text", "")))
				if not err.is_empty() and had_tools:
					err = "the puppeteer stopped without handing its work in"
	if err.is_empty():
		_errors.erase(step)
		return true
	# ...with what came back, so a reply refused can be read once the step is asked again (which writes over it)
	push_warning("ghost: table %s - %s%s" % [step, err, _replied(res)])
	if int(_tries.get(step, 0)) > RETRIES or not _resume_info(step).is_empty():
		_errors[step] = err
	return false


# The start of what job result [param res] said, on one line, as a warning quotes it: "" for nothing said.
static func _replied(res: Dictionary) -> String:
	var said := " ".join(String(res.get("text", "")).strip_edges().split("\n", false))
	if said.is_empty():
		return ""
	return " (it replied: \"%s\")" % (said if said.length() <= REPLY_QUOTED else said.left(REPLY_QUOTED) + "…")


## The height map, kept only if it lies under the painting ([method Tables.height_fit]) - or is flat
## ([constant Tables.FLAT_SPAN]) or alike everywhere ([constant Tables.EVEN_SPREAD]), which lie under
## anything: its score and shift written beside it (`height.json`, which the table reads), or the map
## removed and why.
func _land_height() -> String:
	var paint := Image.load_from_file(episode.file_of("image:surface")) if episode.has("image:surface") else null
	var h := Image.load_from_file(episode.file_of("image:height"))
	if paint == null or h == null or paint.is_empty() or h.is_empty():
		Files.remove(episode.file_of("image:height"))
		return "the height map or the painting could not be read"
	var span := Tables.height_span(h)
	if span < Tables.FLAT_SPAN:
		# a surface with no relief, drawn flat as asked: it lies under anything, as it is
		print("ghost: table image:height - flat (spans %.3f): the surface lies smooth" % span)
		return Files.write_text(episode.dir.path_join("height.json"),
			JSON.stringify({"score": 1.0, "shift": [0.0, 0.0], "flat": true}, "\t"))
	var fit := Tables.height_fit(paint, h)
	var score := float(fit["score"])
	print("ghost: table image:height - lies under the painting at %.2f, shifted %s" % [score, str(fit["shift"])])
	if score < Tables.FIT_LEAST:
		var spread := Tables.relief_spread(h)
		if spread < Tables.EVEN_SPREAD:
			# relief with no place of its own (a nap, a grain - the painting's pattern a print, not drawn)
			print("ghost: table image:height - alike everywhere (spread %.2f): it lies under the painting unmoved" % spread)
			return Files.write_text(episode.dir.path_join("height.json"),
				JSON.stringify({"score": score, "shift": [0.0, 0.0], "even": true}, "\t"))
		Files.remove(episode.file_of("image:height"))
		return "the height map did not line up with the painting (%.2f, %.2f needed): the painting's own detail stands in" \
			% [score, Tables.FIT_LEAST]
	var shift: Vector2 = fit["shift"]
	return Files.write_text(episode.dir.path_join("height.json"),
		JSON.stringify({"score": score, "shift": [shift.x, shift.y]}, "\t"))


func _land_plan(text: String) -> String:
	var d: Variant = TextGen.extract_json(text)
	if not (d is Dictionary):
		return "the plan was not JSON"
	var plan: Dictionary = d
	if plan.get("game") != true:
		var minutes := TablePrompts.minutes_of(plan)
		plan["minutes"] = [minutes.x, minutes.y]
	# A plan of beats draws no cards: the producer's own choice, read off the brief. a game is one that has none: it plans no
	# beats, for nobody knows what they will be (next/tabletop.md)
	if plan.get("game") == true or (plan.get("beats") is Array and not (plan.get("beats") as Array).is_empty()):
		return _land_beats(plan)
	var spread: Dictionary = plan.get("spread", {}) if plan.get("spread") is Dictionary else {}
	# Every field in the shape its readers expect: a position given as a bare name, tags as one
	# string - a reply of the wrong shape is reshaped here, once, or it stalls the episode later
	# inside a prompt builder, where it fails with nothing on screen
	var pos: Array = []
	# As many cards as the spread has positions, the producer's count - cut to the most it may draw
	var raw: Array = spread.get("positions", []) if spread.get("positions") is Array else []
	raw = raw.filter(func(q: Variant) -> bool: return q is Dictionary or not _str(q).is_empty()).slice(0, _spread_most())
	if raw.is_empty():
		return "the plan has no spread and no beats"
	var n := raw.size()
	for q: Variant in raw:
		if q is Dictionary:
			pos.append(_land_position(q as Dictionary, pos.size() + 1, n))
		else:
			pos.append({"name": _str(q), "asks": ""})
	spread["name"] = _str(spread.get("name", ""))
	for k: Variant in ["episode_title", "description", "audience", "topic", "premise", "reader_mood", "running_bit", "work_intro",
		"work_close", "build", "painted"]:
		plan[k] = _str(plan.get(k, ""))
	plan["episode_title"] = not_shouted(String(plan["episode_title"]))
	plan["game"] = plan.get("game") == true
	plan["table_note"] = _str(plan.get("table_note", ""))
	plan["beat_word"] = beat_word_of(plan.get("beat_word", ""))
	for k: Variant in ["tags", "habits"]:
		plan[k] = Array(DataPath.strings(plan.get(k, [])))
	spread["positions"] = pos
	plan["spread"] = spread
	if not (plan.get("look") is Dictionary):
		return "the plan has no look"
	plan["look"] = TableLook.sanitize_look(plan["look"] as Dictionary)
	# a show that draws cards never draws them from nowhere ([Moves] sources `none`)
	if plan.get("staging") is Dictionary and str((plan["staging"] as Dictionary).get("source", "")).strip_edges().to_lower() \
		== "none":
		(plan["staging"] as Dictionary)["source"] = "deck"
	plan["staging"] = TableLook.staging_of(plan)
	plan["look"] = TableLook.dealt_look(plan["look"] as Dictionary, plan["staging"] as Dictionary)
	for i in pos.size():
		var p: Dictionary = pos[i]
		if String((plan["staging"] as Dictionary)["source"]) != "box" and String(p.get("comes", "")) == "searched":
			p.erase("comes")
		if String(p.get("comment", "")) == "aside":
			if String((plan["staging"] as Dictionary)["source"]) == "box" and i > 0:
				p["destination"] = "box"
				if String(p.get("comes", "")) in ["dealt", "swept"]:
					p.erase("comes")
			else:
				p.erase("comment")
	runs_of_three(pos)
	back_only_passed(pos, plan["staging"])
	for i in pos.size():
		var p: Dictionary = pos[i]
		# A side pile grows only from the card immediately beneath this one. A returned card
		# cannot become the base of a pile just because an earlier card was kept.
		if String(p.get("destination", "")) == "stack":
			if i > 0 and String((pos[i - 1] as Dictionary).get("destination", "")) == "stack":
				p["on"] = true
			else:
				p.erase("on")
	if (plan["look"] as Dictionary).has("kind"):
		plan["look"]["kind"] = _str(plan["look"]["kind"])
	if bool(spec.get("chooses", false)):
		var box := _land_box(plan.get("deck"), n)
		if box.is_empty():
			return "the plan's deck has fewer than the %d cards the box needs" % int(TablePrompts.box_range(n)[0])
		plan["deck"] = box
	else:
		plan.erase("deck")
	# The table needs the full collection's size and printing mix, including cards never drawn.
	var inventory: Array = plan.get("deck", []) if bool(spec.get("chooses", false)) else _deck()
	var printings := {}
	for card: Variant in inventory:
		var name := TableLook.series_of(plan["look"], card as Dictionary)
		printings[name] = int(printings.get(name, 0)) + 1
	plan["inventory"] = {"count": inventory.size(), "printings": printings}
	plan["seed"] = episode.seed
	plan["dice"] = TablePrompts.dice(episode.seed)
	_land_format(plan)
	var bad := _land_problem(plan)
	if not bad.is_empty():
		return bad
	return episode.write_json("plan", plan)


## What [param plan] is shown in, as the note's Format card says now (the spec's `format`): the episode keeps it ([method
## TableEpisode.format]), so a show moved to another format keeps every episode made before as it was made.
func _land_format(plan: Dictionary) -> void:
	var shown := String(spec.get("format", "table"))
	plan["format"] = shown if Format.mode_of(shown) == "table" else "table"
	plan["adds"] = land_adds(plan.get("adds"), _offers())


## What the episode's format lets a plan bring onto its set ([method SetPart.adds_of], asked of the format): `{thing, label,
## blurb, many}` each, [] for none.
func _offers() -> Array:
	var got: Variant = _format_answer("adds_of")
	return got if got is Array else []


## A plan's `adds` as it lands, against what its format offers ([param offers], [method _offers]): each `{thing, words}` a thing
## offered and words saying what it is, a thing of one at most once - [] where nothing is offered. The words are the producer's,
## kept whole.
static func land_adds(raw: Variant, offers: Array) -> Array:
	var out: Array = []
	var once := {}
	for o: Variant in offers:
		once[String((o as Dictionary)["thing"])] = not bool((o as Dictionary).get("many", false))
	for a: Variant in raw if raw is Array else []:
		if not (a is Dictionary):
			continue
		var thing := _str((a as Dictionary).get("thing", ""))
		var words := _str((a as Dictionary).get("words", ""))
		if not once.has(thing) or words.is_empty():
			continue
		if bool(once[thing]) and out.any(func(x: Dictionary) -> bool: return String(x["thing"]) == thing):
			continue
		out.append({"thing": thing, "words": words})
	return out


## The plan of a show that draws no cards, as it lands: its beats (`beats`) kept as the spread's positions -
## each a name, what it does and its work - at least one and at most [constant BEATS_MOST]; its staging the
## one that draws none; no deck.
func _land_beats(plan: Dictionary) -> String:
	var raw: Variant = plan.get("beats")
	var pos: Array = []
	# A game's scenes are a ceiling, and nothing more (next/tabletop.md): nobody knows what they will turn out to be, and a
	# chapter is named as it is played
	if plan.get("game") == true:
		raw = []
		for k in clampi(int(plan.get("scenes", 6)), 1, BEATS_MOST):
			(raw as Array).append({"name": "Part %d" % (k + 1), "asks": ""})
	for q: Variant in raw if raw is Array else []:
		if pos.size() >= BEATS_MOST:
			break
		if q is Dictionary:
			var beat := {"name": _str((q as Dictionary).get("name", "")), "asks": _str((q as Dictionary).get("asks", ""))}
			var work := _str((q as Dictionary).get("work", ""))
			if not work.is_empty():
				beat["work"] = work.substr(0, 500)
			pos.append(beat)
		elif not _str(q).is_empty():
			pos.append({"name": _str(q), "asks": ""})
	if pos.is_empty():
		return "the plan has no beats"
	plan.erase("beats")
	plan["spread"] = {"name": "", "positions": pos}
	for k: Variant in ["episode_title", "description", "audience", "topic", "premise", "reader_mood", "running_bit", "work_intro",
		"work_close", "build", "painted"]:
		plan[k] = _str(plan.get(k, ""))
	plan["episode_title"] = not_shouted(String(plan["episode_title"]))
	plan["game"] = plan.get("game") == true
	plan["table_note"] = _str(plan.get("table_note", ""))
	if plan.has("previously"):
		plan["previously"] = _str(plan["previously"])
	plan["beat_word"] = "Part" if plan["game"] else beat_word_of(plan.get("beat_word", ""))
	# What the episode is made of: built from many small parts ([Assembly]) or not, and how much of it nobody talks through
	plan["assembly"] = plan.get("assembly") == true
	plan["quiet"] = TablePrompts.quiet_of(plan)
	for k: Variant in ["tags", "habits"]:
		plan[k] = Array(DataPath.strings(plan.get(k, [])))
	plan["look"] = TableLook.sanitize_look(plan["look"] as Dictionary if plan.get("look") is Dictionary else {})
	plan["staging"] = TableLook.staging_of({"staging": {"source": "none"}})
	plan.erase("deck")
	plan["inventory"] = {"count": 0, "printings": {}}
	plan["seed"] = episode.seed
	plan["dice"] = TablePrompts.dice(episode.seed)
	_land_format(plan)
	var bad := _land_problem(plan)
	if not bad.is_empty():
		return bad
	return episode.write_json("plan", plan)


## The problem [param plan] fixes, landed in place ([method SolverTools.land_problem]): kept in the shape the solver and everyone
## after it read, or taken out where the plan has none - "" - or why the plan cannot stand.
func _land_problem(plan: Dictionary) -> String:
	var got := SolverTools.land_problem(plan.get("problem"), SolverTools.can_run())
	if got.has("error"):
		return String(got["error"])
	if got.is_empty():
		plan.erase("problem")
	else:
		plan["problem"] = got
	return ""


## The solver, with its tools ([SolverTools]): waits while what it works with installs (Lean and Mathlib for a proof, the compute
## environment for runs of code - all fetched by ghost itself), and fails, saying so, on a writer that takes no tools or a
## computation where no sandbox can run it. A solve begun afresh begins from nothing - what an earlier one left goes a version
## back - and a retry keeps what the first try saved.
func _make_solve() -> void:
	_close_tools("solve")
	_waiting.erase("solve")
	var problem := episode.problem()
	var lacks := PackedStringArray()
	for k: Variant in SolverTools.needs_of(problem):
		if not Provision.ensure(String(k)):
			lacks.append(String(Deps.entry(String(k)).get("name", k)))
	if not lacks.is_empty():
		_waiting["solve"] = "waiting for %s to be installed" % " and ".join(lacks)
		return
	if not TextGen.has(String(spec.get("writer", "claude"))) or not _writer_takes_tools():
		_errors["solve"] = "the writer picked takes no tools, and a problem is worked with them: pick one that does"
		return
	if SolverTools.kind_of(problem) == "computation" and not SolverTools.can_run():
		_errors["solve"] = "this problem is settled by running code, and this machine has no sandbox to run it in: install bubblewrap (see the Setup panel)"
		return
	var dir := episode.job_dir("solve")
	DirAccess.make_dir_recursive_absolute(dir)
	Files.remove(dir.path_join(SolverTools.SUBMITTED))
	if int(_tries.get("solve", 0)) == 0:
		for k: Variant in ["notebook", "proof", "runs", "data"]:
			if FileAccess.file_exists(episode.file_of(String(k))):
				episode.keep_version(String(k), true)
				Files.remove(episode.file_of(String(k)))
		Files.remove_tree(dir.path_join("compute"))
	var toolset := SolverTools.new(episode, problem, dir)
	var url := AgentTools.open(dir, toolset)
	if url.is_empty():
		_errors["solve"] = "the tools could not be served (a read-only session?)"
		return
	_tools["solve"] = {"url": url, "set": toolset}
	_submit_text("solve",
		TablePrompts.solver(String(spec.get("title", "")), String(spec.get("brief", "")), _plan(), problem,
		SolverTools.can_run()),
		"best", {"tools_url": url, "timeout": SOLVE_TIMEOUT})


## The solver's session, ended. A handed-in proof was VERIFIED when it was handed in, and a handed-in result names runs that ran
## to their end (SolverTools accepts nothing else): `verified` or `computed`, with what checked it. With neither, the run is tried
## again; after that the episode goes on honestly unchecked, so long as there is a notebook to work from - and says so.
func _land_solve(handed: String, res: Dictionary, checks: int) -> String:
	var r: Variant = episode.read_json("runs")
	var runs := (r as Array).size() if r is Array else 0
	if not handed.is_empty():
		var sub: Variant = JSON.parse_string(handed)
		var d: Dictionary = sub if sub is Dictionary else {}
		if bool(d.get("computed", false)):
			return episode.write_json("solve", {"verified": false, "computed": true, "checks": checks,
				"runs": runs, "result": String(d.get("result", "")), "evidence": d.get("runs", [])})
		episode.write_text("proof", String(d.get("code", episode.read_text("proof"))))
		return episode.write_json("solve", {"verified": true, "checks": int(d.get("checks", checks)),
			"runs": runs, "axioms": d.get("axioms", {}), "seconds": d.get("seconds", 0.0),
			"lean": String(Provision.installed("lean").get("version", "")),
			"mathlib": String(Provision.workbench().get("tag", ""))})
	var why := ("the solver stopped without handing in a result" if SolverTools.kind_of(episode.problem()) == "computation"
		else "the solver stopped without handing in a verified proof")
	if not bool(res.get("ok", false)):
		why = "the solver stopped: %s" % String(res.get("error", "its run failed"))
	if int(_tries.get("solve", 0)) <= SOLVE_RETRIES:
		return why
	if episode.read_text("notebook").strip_edges().is_empty():
		return why + ", and left no notebook"
	return episode.write_json("solve", {"verified": false, "computed": false, "checks": checks, "runs": runs, "note": why})


## The ink: what the work writes that TeX lays out ([WorkInk]: formulas, drawings, words with math), set by ghost's own TeX in
## one run (hosts/math/typeset.py) - waiting while TeX and the math environment install. Landed by [method _land_ink].
func _make_ink() -> void:
	_waiting.erase("ink")
	var lacks := PackedStringArray()
	for k: Variant in ["tex", "math_venv"]:
		if not Provision.ensure(k):
			lacks.append(String(Deps.entry(k).get("name", k)))
	if not lacks.is_empty():
		_waiting["ink"] = "waiting for %s to be installed" % " and ".join(lacks)
		return
	var py := Deps.venv_bin("user://math_venv", "python")
	var host := BundledHosts.path("res://hosts/math/typeset.py")
	var latex := Provision.tool_path("tex", "latex")
	if host.is_empty() or latex.is_empty() or not FileAccess.file_exists(py):
		_errors["ink"] = "TeX or the math environment is missing"
		return
	var answer := episode.dir.path_join("ink.answer.json")
	var spec_path := episode.dir.path_join("ink.spec.json")
	var log := episode.dir.path_join("ink.log")
	Files.remove(answer)
	var data: Variant = episode.read_json("data")
	var err := Files.write_text(spec_path, JSON.stringify({"items": WorkInk.items_of(episode.read_json("acts")), "out": answer,
		"work": episode.dir.path_join("ink_work"), "width": WorkInk.PAD_WIDTH, "outlines": true,
		"bin": latex.get_base_dir(), "data": data if data is Dictionary else {}}))
	if not err.is_empty():
		_errors["ink"] = err
		return
	var pid := Subprocess.start_logged(py, PackedStringArray(["-I", host, spec_path]), log, "table ink")
	if pid <= 0:
		_errors["ink"] = "TeX's layout could not start"
		return
	_hosts["ink"] = {"pid": pid, "out": answer, "log": log}


## TeX's layout landed ([param h], the host's run): written as the episode's ink - "" - or why not. What TeX refused is named in
## the log and left blank on its page ([method WorkWriting._order_writing] says so too): the rest is written all the same.
func _land_ink(h: Dictionary) -> String:
	var out := String(h["out"])
	var answer: Variant = JSON.parse_string(FileAccess.get_file_as_string(out)) if FileAccess.file_exists(out) else null
	Files.remove(out)
	if not (answer is Dictionary):
		return "TeX's layout failed: " + FileAccess.get_file_as_string(String(h["log"])).strip_edges().right(300)
	var broken := PackedStringArray()
	for r: Variant in (answer as Dictionary).get("items", []):
		if r is Dictionary and not bool((r as Dictionary).get("ok", false)):
			broken.append("%s: %s" % [String((r as Dictionary).get("id", "")), String((r as Dictionary).get("error", ""))])
	if not broken.is_empty():
		push_warning("ghost: table ink - TeX refused %d of what the work writes, left blank: %s"
			% [broken.size(), "; ".join(broken)])
	return episode.write_json("ink", answer)


## What in [param text] the voice would be handed that is notation, never words: each line of it (marks aside) carrying a
## character of [constant NOTATION], cut short - none when there is none. Math is said in words; a letter that names something is
## `[x]`.
static func notation_in(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	var said := Manuscript._rx("<!--[\\s\\S]*?-->").sub(text, "", true)
	for line in said.split("\n"):
		for c: Variant in NOTATION:
			if String(line).contains(c):
				out.append(String(line).strip_edges().substr(0, 120))
				break
	return out


## Whether [param text] is written as something other than words to say (a program, a tool's calls): a third or more of the
## lines it says (marks aside) carry notation ([constant NOTATION]) or a markup tag. A passage with a stray mark in it is not.
static func not_words(text: String) -> bool:
	var said := Manuscript._rx("<!--[\\s\\S]*?-->").sub(text, "", true)
	var tag := Manuscript._rx("</?[A-Za-z][^>]*>")
	var lines := 0
	var odd := 0
	for line in said.split("\n"):
		if String(line).strip_edges().is_empty():
			continue
		lines += 1
		if tag.search(line) != null or NOTATION.any(func(c: String) -> bool: return String(line).contains(c)):
			odd += 1
	return odd > 0 and odd * 3 >= lines


## A card goes back in the box only when it was passed over, or when every card does. In a spread where some cards stay out,
## [param positions] are held to it, in place, for [param staging]:
##
##   - a card with a `story` stays out, the way the others do (on the keep pile when the spread has one, else laid in its place);
##   - a card put back with no length asked for is looked at briefly (`comment: "brief"`), so putting it back reads as a choice -
##     [method passed] tells its reader so;
##   - a quick look, a silent one and an aside go back as planned.
##
## A spread that puts every card back is left alone. No card goes back into a box when the cards come from a deck, and none that
## was put straight down on the table (dealt, swept) is in a hand to be put back.
static func back_only_passed(positions: Array, staging: Dictionary) -> void:
	var boxed := String(staging.get("source", "deck")) == "box"
	var kept := 0
	var stacks := false
	for p: Dictionary in positions:
		if String(p.get("destination", "")) == "box" and (not boxed or String(p.get("comes", "")) in ["dealt", "swept"]):
			p.erase("destination")
		if String(p.get("destination", "")) != "box":
			kept += 1
		stacks = stacks or String(p.get("destination", "")) == "stack"
	if not boxed or kept == 0:
		return
	for p: Dictionary in positions:
		if String(p.get("destination", "")) != "box":
			continue
		match String(p.get("comment", "")):
			"story":
				if stacks:
					p["destination"] = "stack"
				else:
					p.erase("destination")
			"":
				if String(staging.get("pace", "")) != "quick":
					p["comment"] = "brief"


## A waterfall is a run, of three or more: [param positions] swept out with fewer next to them come out one at a time, in place
## (two cards a waterfall's step apart lie half on each other, a pile of two rather than a run the viewer sees at once).
const RUN_LEAST := 3


static func runs_of_three(positions: Array) -> void:
	var i := 0
	while i < positions.size():
		var j := i
		while j < positions.size() and String((positions[j] as Dictionary).get("comes", "")) == "swept":
			j += 1
		if j - i < RUN_LEAST:
			for k in range(i, j):
				(positions[k] as Dictionary).erase("comes")
		i = maxi(j, i + 1)


## Is position [param p] passed over in a plan of [param positions]: looked at, said a few words of and
## put back in its box, while other cards of the spread stay out ([method back_only_passed])? Its
## reader is told so, to say what makes it one to put back.
static func passed(p: Dictionary, positions: Array) -> bool:
	if String(p.get("destination", "")) != "box" or String(p.get("comment", "")) == "aside":
		return false
	return positions.any(func(q: Variant) -> bool:
		return q is Dictionary and String((q as Dictionary).get("destination", "")) != "box")


## A spread position as it lands: its name and question, and how its card comes and lies
## ([constant LaidFlat.COMES]) - only what the table knows, and only where it can be: the first card
## stacks on nothing, and `then` turns only a card already on the table by then (one of 1..[param k], or
## of its waterfall's) among the reading's [param n].
func _land_position(q: Dictionary, k: int, n: int) -> Dictionary:
	var out := {"name": _str(q.get("name", "")), "asks": _str(q.get("asks", ""))}
	var comes := _str(q.get("comes", "")).to_lower()
	if comes in LaidFlat.COMES and comes != "drawn":
		out["comes"] = comes
	if _str(q.get("lies", "")).to_lower() == "sideways":
		out["lies"] = "sideways"
	if q.get("on") == true and k > 1:
		out["on"] = true
	var destination := _str(q.get("destination", "")).to_lower()
	if destination in ["stack", "box"]:
		out["destination"] = destination
	var comment := _str(q.get("comment", "")).to_lower()
	if comment in ["none", "brief", "story", "aside"]:
		out["comment"] = comment
	if q.get("linger") == true and comment == "none" and comes not in ["dealt", "swept"]:
		out["linger"] = true
	var then: Array = []
	for m: Variant in q.get("then", []) if q.get("then") is Array else ([q.get("then")] if q.get("then") is String else []):
		var parts := _str(m).to_lower().split(" ", false)
		if parts.size() == 2 and parts[0] in ["tap", "untap"] and parts[1].is_valid_int() and int(parts[1]) >= 1 \
				and int(parts[1]) <= mini(n, k):
			then.append("%s %d" % [parts[0], int(parts[1])])
	if not then.is_empty():
		out["then"] = then
	# The work done at the table after this card is shown (next/table_work.md), in the producer's words
	var work := _str(q.get("work", ""))
	if not work.is_empty():
		out["work"] = work.substr(0, 500)
	return out


## The box a producer chose, in the shape [method CardDeck.parse] gives a listed deck - `{key, name,
## numeral, group, meaning}`, keys unique - or empty when it holds fewer than the box's least
## ([method TablePrompts.box_range]): a box the size of the spread would be the producer's pick of the
## cards, not the seed's. More than the most are cut.
func _land_box(v: Variant, n: int) -> Array:
	var r := TablePrompts.box_range(n)
	var out: Array = []
	var keys := {}
	for c: Variant in v if v is Array else []:
		var d: Dictionary = c if c is Dictionary else {"name": c}
		var name := _str(d.get("name", ""))
		if name.is_empty() or out.size() >= int(r[1]):
			continue
		var key := Manuscript.slug(name)
		var k := key
		var i := 2
		while keys.has(k):
			k = "%s-%d" % [key, i]
			i += 1
		keys[k] = true
		var card := {"key": k, "name": name, "numeral": "", "group": _str(d.get("group", "")),
			"meaning": _str(d.get("meaning", ""))}
		if not _str(d.get("series", "")).is_empty():
			card["series"] = _str(d["series"])
		out.append(card)
	return out if out.size() >= int(r[0]) else []


## The art director's word on a card's painting ([param step] `check:K`; or `check:face`, the face painted first's): kept, or sent
## back - its faults added to [method TableEpisode.send_back] for the painter of the next, and the painting deleted with what was
## made from it, so the producer paints it again and looks again - while it has been sent back fewer than [constant REPAINTS]
## times. Past that the last painting stands, and its faults are written into the check for the reader ([method say_prompt]).
func _land_check(step: String, text: String) -> String:
	var d: Variant = TextGen.extract_json(text)
	if not (d is Dictionary) or not (String((d as Dictionary).get("verdict", "")) in ["keep", "repaint"]):
		return "the art director's reply was not a verdict"
	var who := step.trim_prefix("check:")
	var painting := "image:card:%s" % who if who.is_valid_int() else "image:%s" % who
	var k: Variant = TableEpisode.sent_key(painting)
	var faults := Array(DataPath.strings((d as Dictionary).get("faults", [])))
	var rounds := episode.sent_back(k).size()
	if String((d as Dictionary)["verdict"]) == "keep" or faults.is_empty():
		return episode.write_json(step, {"kept": true, "sent_back": rounds})
	if rounds >= REPAINTS:
		print("ghost: table %s - painted %d times; it stands with: %s" % [step, rounds + 1, "; ".join(faults)])
		return episode.write_json(step, {"kept": false, "sent_back": rounds, "faults": faults})
	var err := episode.send_back(k, faults)
	if not err.is_empty():
		return err
	print("ghost: table %s - sent back: %s" % [step, "; ".join(faults)])
	episode.invalidate(painting, true)
	# ...a sticker's painting too, waiting in `painted/` to be cut: else it would be cut again, never painted ([method
	# _painted_fits])
	if FileAccess.file_exists(episode.painted_of(painting)):
		Files.remove(episode.painted_of(painting))
	# a new painting, and a new look at it: neither is a retry of a failed job
	_tries.erase(step)
	_tries.erase(painting)
	return ""


func _land_design(step: String, text: String) -> String:
	var d: Variant = TextGen.extract_json(text)
	var k := int(step.get_slice(":", 1))
	# A written card's writing ([method TableLook.frames] `written`): its title and its lines, kept as written -
	# and as its entry's text, a line to each, for every reader and the work that read a card's entry. It has no picture.
	if d is Dictionary and TableLook.written(TableLook.look_of(_look(), _card(k))):
		var w: Variant = (d as Dictionary).get("writing", {})
		var lines := DataPath.strings((w as Dictionary).get("lines", [])) if w is Dictionary else PackedStringArray()
		if lines.is_empty():
			return "the design has no writing: a written card needs its `writing`, a title and its lines"
		var writing := {"title": _str((w as Dictionary).get("title", "")), "lines": Array(lines.slice(0, WRITING_MOST))}
		if String(writing["title"]).is_empty():
			writing["title"] = String(_card(k).get("name", ""))
		return episode.write_json(step,
			{"writing": writing, "booklet": {"keywords": [], "upright": "\n".join(PackedStringArray(writing["lines"]))}})
	if not (d is Dictionary) or _str((d as Dictionary).get("art", "")).is_empty():
		return "the design was not JSON with an illustration"
	var b: Variant = (d as Dictionary).get("booklet", {})
	if not (b is Dictionary) or _str((b as Dictionary).get("upright", "")).is_empty():
		return "the design has no booklet entry"
	var booklet := {"keywords": Array(DataPath.strings((b as Dictionary).get("keywords", []))),
		"upright": _str((b as Dictionary).get("upright", ""))}
	if not _str((b as Dictionary).get("reversed", "")).is_empty():
		booklet["reversed"] = _str((b as Dictionary)["reversed"])
	return episode.write_json(step, {"art": _str((d as Dictionary)["art"]), "booklet": booklet})


## The work, kept as the puppeteer wrote it - made safe each time it is played ([method Motions.sanitize_acts]),
## so an edit by hand is read the same way - if any act in it can be kept.
func _land_acts(text: String) -> String:
	var d: Variant = TextGen.extract_json(text)
	if d is Array:
		d = {"acts": d}
	if not (d is Dictionary):
		return "the acts were not JSON"
	var notes := PackedStringArray()
	if Motions.sanitize_acts(d, episode.beat_count(), notes).is_empty():
		return "no act could be kept: %s" % "; ".join(notes)
	for n in notes:
		print("ghost: table acts - %s" % n)
	# ...AND the model stands by the end, whatever was written ([method Assembly.with_finish])
	if episode.wants_model():
		d = Assembly.with_finish(d as Dictionary, episode.model())
	return episode.write_json("acts", d)


## The model, as handed in by [ModelTools] (already made: `{raw, made}`), or as written in one reply and made here. Kept with its
## parts, so nothing need work them out again - if it comes to something.
func _land_model(text: String) -> String:
	var d: Variant = TextGen.extract_json(text)
	if not (d is Dictionary):
		return "the model was not JSON"
	var raw: Variant = (d as Dictionary).get("raw", d)
	var made: Dictionary = (d as Dictionary)["made"] if (d as Dictionary).get("made") is Dictionary \
		else ModelTools.safe(AssemblyModel.make(raw))
	if (made.get("parts", []) as Array).is_empty():
		return "the model came to no parts: %s" % "; ".join(PackedStringArray(made.get("notes", [])))
	return episode.write_json("model", {"raw": raw, "made": made})


## The table, kept as the set dresser wrote it - it is made safe each time it is built
## ([method TableLook.sanitize_table]), so an edit by hand is read the same way - if anything in
## it can be built.
func _land_table(text: String) -> String:
	var d: Variant = TextGen.extract_json(text)
	if not (d is Dictionary):
		return "the table was not JSON"
	# ...the show's fixed things stand in it as the brief writes them, whatever was handed in ([FixedTable])
	d = FixedTable.merge(d as Dictionary, spec.get("fixed", {}) if spec.get("fixed") is Dictionary else {})
	# ...a game's table is never smaller than its board and the room round it wants ([member SatRound.top]), whatever was written
	if episode.wants_game() and (d as Dictionary).get("top") is Dictionary:
		var top: Dictionary = (d as Dictionary)["top"]
		var asked: Variant = top.get("size")
		var w := float(asked[0]) if asked is Array and (asked as Array).size() >= 2 else 0.0
		var h := float(asked[1]) if asked is Array and (asked as Array).size() >= 2 else 0.0
		top["size"] = [maxf(w, roundf(PlayedKind.of("board").sat.top.x * 100.0)), maxf(h, roundf(PlayedKind.of("board").sat.top.y * 100.0))]
		if String(top.get("shape", "rect")) == "round":
			top["shape"] = "rect"
	if (TableLook.sanitize_table(d as Dictionary, _look())["things"] as Array).is_empty():
		return "nothing on the table could be built"
	# ...what is built on it goes with it: every table anywhere is stood from this one file
	var designed := episode.model()
	if not designed.is_empty():
		if not ((d as Dictionary).get("assembly") is Dictionary):
			(d as Dictionary)["assembly"] = {}
		((d as Dictionary)["assembly"] as Dictionary)["model"] = designed
	return episode.write_json("table", d)


## What the script of the format the episode is shown in answers to [param what], called with [param args] - its Format row's
## `script`, asked by path, as [EpisodeWalk] asks for `voiced` (a desk's table, the studio's marks and what its reader is told of
## them) - null where it answers nothing.
func _format_answer(what: String, args: Array = []) -> Variant:
	return Format.answer(episode.format(), what, args)


## The marks the episode's format lets its reader write in a passage (a pattern, [method _format_answer] `reader_marks`), "" for
## none.
func _format_marks() -> String:
	var m: Variant = _format_answer("reader_marks")
	return String(m) if m is String else ""


## A title is never shouted: one written with no small letter at all is set in sentence case - its first letter a capital, the
## rest small, "I" itself. Never a capital on every word: title case's small words want a list of words, and the writer is asked
## for title case itself. One with any small letter is the writer's own casing, kept: an acronym in a title as written stays.
static func not_shouted(title: String) -> String:
	var letters := 0
	for i in title.length():
		var c := title.substr(i, 1)
		if c.to_lower() != c.to_upper():
			letters += 1
			if c == c.to_lower():
				return title
	if letters < 4:
		return title
	var words := title.to_lower().split(" ")
	for i in words.size():
		var w := String(words[i])
		if w == "i" or w.begins_with("i'"):
			words[i] = "I" + w.substr(1)
	var out := " ".join(words)
	for i in out.length():
		var c := out.substr(i, 1)
		if c.to_lower() != c.to_upper():
			return out.substr(0, i) + c.to_upper() + out.substr(i + 1)
	return out


## A reply's field as text, whatever the writer made it (JSON numbers arrive as floats).
## What one beat is called (`beat_word`, the producer's from the brief - an Ingredient, a Card, a Coat; the
## episode's rows are named by it, [method TableEpisode.beat_word]): its first word, letters only, at most 16 of
## them, capitalized - "" for none.
static func beat_word_of(v: Variant) -> String:
	var w := _str(v).get_slice(" ", 0)
	var out := ""
	for i in w.length():
		var c := w.unicode_at(i)
		if (c >= 65 and c <= 90) or (c >= 97 and c <= 122) or c == 45 or c == 39:
			out += w[i]
	out = out.left(16)
	return out.left(1).to_upper() + out.substr(1)


static func _str(v: Variant) -> String:
	if v is String:
		return (v as String).strip_edges()
	if v is float and is_equal_approx(v, roundf(v)):
		return str(int(v))
	return "" if v == null else str(v).strip_edges()


## The reader's words as the voice gets them. The prompt asks for spoken words only; this is what is left to do when a writer adds
## a little anyway - wrapping quotes, a heading, a bracketed stage direction, a line that is nothing but an action in asterisks -
## and the em dash, which the voice reads as a pause either way and the subtitles show as a plain dash.
## The show's voices besides the reader's: the names its document gives them, in its order. The reader is its first voice,
## whatever the document calls it - a script cues it as [constant Manuscript.NARRATOR] ([method ReadingCast.reader]).
func _voices() -> Array:
	var out: Array = []
	var all: Array = spec.get("voices", [])
	for k in all.size():
		if k > 0 and String(all[k]) != Manuscript.NARRATOR and not out.has(String(all[k])):
			out.append(String(all[k]))
	return out


## How long a word takes the show's reader to say ([method ReadingCast.said_word], handed in the spec): what passages are written
## to.
func _said_word() -> float:
	return float(spec.get("said_word", Manuscript.SAID_WORD))


## The reader's own name in the show's document (its first voice), or empty when it has none.
func _reader_name() -> String:
	var all: Array = spec.get("voices", [])
	return String(all[0]) if not all.is_empty() else ""


## [param text] with every change of speaker naming one of the show's own [param voices] (or the reader), spelled as the show
## spells it; a cue naming anyone else is taken out, and its words stay with whoever was speaking (otherwise a writer's invented
## name would become a new voice in the show's document). A cue naming the reader by the show's own name for it ([param reader])
## hands the line back to the reader. A reader writes words and the voice's marks - a delivery, a hesitation, a change of speaker,
## how a word is said (`say:`, `always:`, read by the episode's reading wherever it stands in the script) - and nothing else
## (next/notes.md step 9): every other comment in a reply goes, a table mark above all (`<!-- table: draw 2 -->` would be parsed
## as an action when the script is composed - [method MarkedScript.parse] reads every own-line mark - and deal a card nobody drew;
## the table's actions are the producer's to write, [method MarkedScript.compose]).
##
## [param acts]: the names of the acts this passage may start at a word (`<!-- act: name -->`, [MarkedScript]); a cue naming any
## other is dropped as any mark is. A chapter the reader names (`<!-- chapter: name -->`) stays, its name one line: the export
## times it from the take ([method MarkedScript.chapters]).
static func voice_marks_only(text: String, acts: Array = [], marks := "") -> String:
	var keep := [Manuscript._rx(Manuscript.DELIVERY), Manuscript._rx(Manuscript.DELIVERY_END),
		Manuscript._rx(Manuscript.HESITATION),
		Manuscript._rx(Manuscript.SPEAKER), Manuscript._rx(Manuscript.QUIET), Manuscript._rx(Manuscript.SAY),
		Manuscript._rx(Manuscript.ALWAYS)]
	# ...and the marks the episode's format lets its reader write ([method _format_marks]: the studio's acts)
	if not marks.is_empty():
		keep.append(Manuscript._rx(marks))
	var cue := Manuscript._rx(MarkedScript.ACT_MARK)
	var chapter := Manuscript._rx(MarkedScript.CHAPTER_MARK)
	var out := ""
	var at := 0
	for m in Manuscript._rx(Manuscript.COMMENT).search_all(text):
		out += text.substr(at, m.get_start() - at)
		at = m.get_end()
		var c := m.get_string()
		var named := cue.search(c)
		if named != null:
			if acts.has(named.get_string(1).strip_edges().to_lower()):
				out += "<!-- act: %s -->" % named.get_string(1).strip_edges().to_lower()
			continue
		var part := chapter.search(c)
		if part != null:
			var title := " ".join(part.get_string(1).split("\n", false)).strip_edges()
			if not title.is_empty():
				out += "<!-- chapter: %s -->" % title
			continue
		if keep.any(func(r: RegEx) -> bool: return r.search(c) != null):
			out += c
	return out + text.substr(at)


## What the work takes, the voice leaves room for ([Assembly]; a reader is told how long its acts take, and words are only ever
## about that long): a passage whose words and silences come to less than the least its acts can be hurried to has the difference
## added as a silence before its last sentence - so the work never runs on past the talk, and the talk is never quickened. It adds
## nothing to a passage whose acts have no such floor, or that gives them room.
static func fit_silence(text: String, acts: Array[Act], said_word := Manuscript.SAID_WORD) -> String:
	var least := 0.0
	for a in acts:
		least += (a.natural if a.has_natural else 0.0) * SILENCE_FITS
	if least <= 0.0:
		return text
	var words := Manuscript._rx(Manuscript.COMMENT).sub(text, "", true).split(" ", false).size()
	var quiet := 0.0
	for m in Manuscript._rx(Manuscript.QUIET).search_all(text):
		quiet += float(m.get_string(1))
	var short := least - float(words) * said_word - quiet
	if short < SILENCE_LEAST:
		return text
	short = minf(short, Manuscript.QUIET_MOST)
	var mark := "<!-- quiet: %d --> " % roundi(short)
	# ...before its last sentence, its last words left for after it
	var at := -1
	for rx: Variant in [". ", "? ", "! "]:
		at = maxi(at, text.rstrip(" \n").rfind(rx))
	if at < 0:
		return mark + text
	return text.substr(0, at + 2) + mark + text.substr(at + 2)


## How much of what its acts take at an easy pace a passage must cover, and the least it is worth saying a silence for (seconds).
const SILENCE_FITS := 0.9
const SILENCE_LEAST := 6.0


static func own_voices(text: String, voices: Array, reader := "") -> String:
	var known := {Manuscript.NARRATOR.to_lower(): Manuscript.NARRATOR}
	if not reader.is_empty():
		known[reader.to_lower()] = Manuscript.NARRATOR
	for v: Variant in voices:
		known[String(v).to_lower()] = String(v)
	var cue := Manuscript._rx(Manuscript.SPEAKER)
	var out := ""
	var at := 0
	for m in Manuscript._rx(Manuscript.COMMENT).search_all(text):
		var c := cue.search(m.get_string())
		if c == null:
			continue
		out += text.substr(at, m.get_start() - at)
		at = m.get_end()
		var who := (c.get_string(1) if not c.get_string(1).is_empty() else c.get_string(2)).strip_edges()
		if known.has(who.to_lower()):
			out += "<!-- speaker: %s -->" % String(known[who.to_lower()])
	return out + text.substr(at)


static func clean_spoken(text: String, acts: Array = [], marks := "") -> String:
	# words said a way (`[words]{terms}`) are a delivery round them before any bracket is taken as a direction
	var t := voice_marks_only(Manuscript.delivered_as_marks(text.strip_edges()), acts, marks)
	if t.length() >= 2 and t.begins_with("\"") and t.ends_with("\""):
		t = t.substr(1, t.length() - 2)
	var keep := PackedStringArray()
	var action := Manuscript._rx("^\\s*(\\*[^*]+\\*|\\([^)]*\\)|\\[[^\\]]*\\])\\s*$")
	for line in t.split("\n"):
		var l := String(line)
		if l.strip_edges().begins_with("#") or action.search(l) != null:
			continue
		keep.append(l)
	t = "\n".join(keep)
	# (...a bracket round a direction goes; one round a single letter is the letter's name said, `[a]` - TextNorm's `letter` -
	# and one round a word's phonemes is the word said so, `[K AE T]`: [method Phonemes.spells_phones])
	var kept := ""
	var from := 0
	for m in Manuscript._rx("\\[(?![A-Za-z]\\])([^\\]]*)\\]").search_all(t):
		kept += t.substr(from, m.get_start() - from)
		if Phonemes.spells_phones(m.get_string(1)):
			kept += m.get_string()
		from = m.get_end()
	t = kept + t.substr(from)
	# (`**word**` stays as written: it is the harder of the two stresses, and shown in bold)
	t = t.replace("\u2014", " - ").replace("\u2013", " - ")
	t = Manuscript._rx("[ \\t]{2,}").sub(t, " ", true)
	t = Manuscript._rx("\\n{3,}").sub(t, "\n\n", true)
	return t.strip_edges()
