extends "res://tests/check_case.gd"

## made_record_probe - what every step of an episode is made from, written down to be held against another run
## ([code]scripts/pose_diff.py[/code]): the steps an episode has in order, what each needs, its row, and for each step an agent
## makes the words it would be sent, the pictures it would be shown and the tools it would be offered. NOTHING IS SENT: a prompt
## is caught where the queue would take it ([member AskedSteps._submit_job]), no process is started and nothing is installed,
## and the queue's own places are held taken, so a job that slipped past could not start.
##
## Making a prompt writes in the episode's folder, so it is handed a COPY, set afresh from the kept one before each run:
##
##   rsync -a --delete dist/records_src/ dist/records_work/
##   godot --headless --path . --log-file <scratch> --script tests/note/made_record_probe.gd -- --out=dist/records/a.jsonl
##       [--root=dist/records_work] [--show=NAME] [--seed=N]
##
## [code]<root>/table/<show>/<seed>/[/code] the episodes, [code]<root>/notes/<show>.md[/code] the note a show's brief and deck
## are read from (a brief of one line where there is none). A line of JSON a step. A step whose inputs are not made says what it
## waits on; one made by a process here (the painter's host, a pose bank) says what it is handed.

const FixtureDeck := preload("res://tests/fixture_deck.gd")
## The show's voices and who writes and paints, the same in every record.
const VOICES := ["Reader", "Second", "Third"]


## The table's maker with what would leave it caught.
class Caught extends ShowProducer:
	var got := {}

	func _init(ep: Episode, sp: Dictionary) -> void:
		super(ep, sp)
		asker = CaughtSteps.new(self)

	func _start_program(_step: String, key: String, _told_it: Dictionary, _cut := false) -> void:
		got = {"host": "painter", "layers": made.fact("layers")} if key == "paint" else {"host": "cut"}

	func _make_run(step: String) -> void:
		var k := int(StepPlan.k_of(step))
		got = {"host": "poses", "wanted": made.fact("poses_now", k),
			"carries": CarriedKit.sanitized(DataPath.record(made.read_json("kit:%d" % k)).get("carries", []))}

	func _lacking(_needs: PackedStringArray) -> String:
		return ""

	# What an earlier night or the library holds is not asked: the painter's words are what is recorded.
	func _there(_step: String) -> Dictionary:
		return {}

	func _made(_step: String, by: String) -> void:
		got = {"kept": by}

	func _finish(_step: String, err: String, by := "code") -> void:
		got = {"here": err} if by == "code" else {"kept": by}

	func caught(step: String) -> Dictionary:
		got = {}
		var asks: CaughtSteps = asker
		asks._submit_job = func(job: Dictionary) -> String:
			got = {"system": job["system"], "prompt": job["prompt"], "images": job.get("images", []), "tier": job["tier"]}
			return "caught"
		# (as a step tried once already: what its first try takes away stays for the steps after it)
		_tries[step] = 1
		_make_step(step)
		_jobs.clear()
		var t: Dictionary = asks._tools.get(step, {})
		if not t.is_empty():
			got["tools"] = (t["set"] as AgentToolset).list_tools().map(
				func(d: Dictionary) -> String: return String(d["name"]))
			got["tools_told"] = (t["set"] as AgentToolset).list_tools()
			if String(t["url"]).is_empty():
				asks._tools.erase(step)
			else:
				asks.close_tools(step)
		if _errors.has(step):
			got["error"] = String(_errors[step])
		_errors.clear()
		_tries.clear()
		return got


## What its steps would be asked, a picture's words with them.
class CaughtSteps extends AskedSteps:
	func paint(step: String, prompt: String, refs: Array, _target := "") -> void:
		(show as Caught).got = {"prompt": _with_asked(step, prompt),
			"images": refs.map(func(r: Variant) -> Dictionary: return {"path": String(r)})}


var _root := ""


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var told := {"out": "dist/records/record.jsonl", "root": "dist/records_work", "show": "", "seed": ""}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			told[a.get_slice("=", 0).trim_prefix("--")] = a.substr(a.find("=") + 1)
	var here := ProjectSettings.globalize_path("res://")
	_root = String(told["root"]) if String(told["root"]).is_absolute_path() else here.path_join(String(told["root"]))
	if not "dist/" in _root:
		print("made_record_probe: FAILED (it writes where it reads: %s is no copy under dist/)" % _root)
		quit(1)
		return
	root.get_node("Settings").set("_read_only", true)
	_hold_the_queue()
	AgentsHere.register()
	AgentJobs.allow_for_tool()
	Episode.root = _root.path_join("table")
	var out := PackedStringArray()
	var episodes := 0
	for show in DirAccess.get_directories_at(Episode.root):
		if not String(told["show"]).is_empty() and show != told["show"]:
			continue
		var spec := _spec(show)
		var seeds := Array(DirAccess.get_directories_at(Episode.root.path_join(show))).filter(
			func(s: String) -> bool: return s.is_valid_int() and (String(told["seed"]).is_empty() or s == told["seed"]))
		seeds.sort_custom(func(a: String, b: String) -> bool: return int(a) < int(b))
		for s: String in seeds:
			out.append_array(_record(show, int(s), spec))
			episodes += 1
	AgentJobs.allow_for_tool(false)
	_ok(AgentJobs._queue.is_empty(), "nothing was queued")
	var path := String(told["out"])
	var err := Files.write_text(path if path.is_absolute_path() else here.path_join(path), "\n".join(out) + "\n")
	_ok(err.is_empty(), "%d steps of %d episodes written to %s %s" % [out.size(), episodes, path, err])
	print("made_record_probe: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


# Every place the queue has, taken by this process itself, which is alive as long as the probe is.
func _hold_the_queue() -> void:
	for kind: String in AgentJobs.LIMITS:
		for i in int(AgentJobs.LIMITS[kind]):
			AgentJobs._running["held-%s-%d" % [kind, i]] = {"kind": kind, "pid": OS.get_process_id(), "away": true}


func _spec(show: String) -> Dictionary:
	var note := _root.path_join("notes").path_join(show + ".md")
	var body := Manuscript.strip_frontmatter(FileAccess.get_file_as_string(note)) if FileAccess.file_exists(note) else ""
	var deck := Dealt.listed(EpisodePlan.DEALT).of(body)
	return {"title": show.capitalize(), "byline": "", "names": {}, "uploads_as": "", "voices": VOICES, "seats": [],
		"brief": EpisodePlan.brief(body) if not body.is_empty() else "A brief.",
			"chooses": Dealt.listed(EpisodePlan.DEALT).chooses(body),
		"deck": deck if not deck.is_empty() else FixtureDeck.cards(), "fixed": CarriedProps.fixed_of(body),
		"hand": EpisodePlan.hand_of(body), "writer": "claude", "painter": "codex", "direction": ""}


func _record(show: String, seed: int, spec: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var ep := Episode.open(show, seed)
	var p := Caught.new(ep, spec.duplicate(true))
	var i := 0
	for step: String in ep.steps():
		i += 1
		var needs := ep.needs(step)
		var row := ep.pipeline
		var line := {"episode": "%s/%d" % [show, seed], "at": i, "step": step, "needs": needs, "by": row.by_of(step),
			"label": String(row.said(step, "label", "")),
			"local": bool(row.said(step, "local", false)), "rules": row.rules_of(ep, step)}
		var lacks := needs.filter(func(n: Variant) -> bool: return not ep.has(String(n)))
		if not lacks.is_empty():
			line["waits"] = lacks
		elif not bool(row.said(step, "local", false)):
			line.merge(p.caught(step))
		out.append(_plain(JSON.stringify(line)))
	print("  %s/%d: %d steps" % [show, seed, i])
	return out


# No path of this machine or this run: the copy's root and the repo's.
func _plain(line: String) -> String:
	return line.replace(_root, "<root>").replace(ProjectSettings.globalize_path("user://"), "<user>/") \
		.replace(ProjectSettings.globalize_path("res://"), "<repo>/")
