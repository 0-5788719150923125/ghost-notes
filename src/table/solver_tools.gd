extends AgentToolset
class_name SolverTools

## SolverTools - work a computer checks, for any show whose plan has a problem in it ([method TableEpisode.wants_solve]): the
## solver keeps a lab notebook, checks a Lean file with Lean, runs code, and submits what it finished. Served as tools
## ([AgentTools]) like the set dresser's, so any writer that takes tools works with them; every call is kept in the job's
## `tools.jsonl` (next/desk.md). Nothing here names a kind of show: a lesson's theorem, a puzzle's answer, an alchemist's yield
## are each a problem the plan fixes, and the brief says whether its episodes have one.
##
## The work shown is the work done: what the solver writes, checks and runs here is the trace the puppeteer writes on a page and
## the reader teaches from, so nothing on screen claims a check that did not happen.
##
## A check is Lean's own answer: `hosts/math/lean_unit.py` runs the Lean REPL in ghost's Mathlib workbench ([method
## Provision.workbench_path]) and answers with Lean's errors, the goals before every tactic, the facts each used, the axioms and
## a verdict. VERIFIED means no error, no `sorry`, only Lean's three standard axioms, no forbidden fact (Mathlib's own copy of
## the theorem, caught through the facts used) and the theorem `main` stated. A check costs 12-40 s with a warm disk (nearly
## all of it `import Mathlib`), more when the cache is cold.
##
## Not every claim is a theorem: a claim about a model, a simulation or data is settled by code that ran. `run` hands Python to
## `hosts/compute/run.py`, which runs it in a sandbox (bubblewrap: the system read-only, one folder to write in, no network,
## nothing of the author's; its memory, time and files capped) in the compute environment (numpy, SciPy, SymPy). Each run is kept
## in the episode's `runs.json` - its code and what it printed - and the series it kept with `keep()` in `data.json`, which a
## page's drawings plot by name (figure.py). Where there is no sandbox the tool is not offered ([method can_run]), and a problem
## framed as a computation is not solved.
##
## What is submitted depends on the problem's `check` ([method kind_of]): a "proof" is a Lean file, accepted only VERIFIED; a
## "computation" is the result in words with the runs that show it, each one that ran to its end. What the solver reads of its
## tools and their answers, and what a viewer is told of the check, is rules/table/solver.yaml's.

const RULES := "table/solver"

## The file a submission is written to, in the job's folder: what the producer lands.
const SUBMITTED := "submitted.json"
## The most checks one solver may make: a runaway loop ends here, not in the author's quota.
const MAX_CHECKS := 40
## The most runs one solver may make, and the longest one may take (seconds; the host also stops one whose folder grows past
## its limit).
const MAX_RUNS := 60
const RUN_SECONDS := 300.0
const RUN_SECONDS_DEFAULT := 60.0

## The compute environment runs are made in. Moved aside only by a probe, to run in a scratch one.
static var venv := "user://compute_venv"

const RESUME_FIELDS := ["checks", "runs", "submitted"]

const TOOLS := {
	"notebook": {"args": {"text": {"type": "string"}}, "required": ["text"], "writes": "episode", "by": "_add_section"},
	"lean": {"args": {"code": {"type": "string"}}, "required": ["code"], "writes": "episode", "by": "_check_lean",
		"when": "_proving"},
	"run": {"args": {"code": {"type": "string"}, "seconds": {"type": "number"}}, "required": ["code"], "writes": "episode",
		"by": "_run_program", "when": "_runnable"},
	"submit_result": {"tool": "submit", "args": {"result": {"type": "string"}, "runs": {"type": "array",
			"items": {"type": "integer"}}}, "required": ["result", "runs"],
		"writes": "job", "by": "_hand_in_result", "when": "_computing"},
	"submit_proof": {"tool": "submit", "args": {"code": {"type": "string"}}, "required": ["code"], "writes": "job",
		"by": "_hand_in_proof", "when": "_proving"},
}

var episode: TableEpisode
var problem: Dictionary
var job_dir := ""
var checks := 0
var runs := 0
var submitted := false
var _running := false


func _init(ep: TableEpisode, fixed: Dictionary, dir: String) -> void:
	episode = ep
	problem = fixed
	job_dir = dir


func release() -> void:
	_released = true


## "proof" (a Lean statement to prove) or "computation" (a claim settled by code that runs) - the plan's `check`.
static func kind_of(p: Dictionary) -> String:
	return "computation" if String(p.get("check", "")) == "computation" else "proof"


## Whether code can be run on this machine: Linux, with bubblewrap for the sandbox.
static func can_run() -> bool:
	return Deps.platform().begins_with("linux") and not Deps.resolve("bwrap").is_empty()


## What [param p] runs on, as [Deps] rows: Lean, Mathlib and the math environment for a proof, the compute environment for
## runs of code wherever they can run.
static func needs_of(p: Dictionary) -> Array:
	var keys: Array = ["compute_venv"] if kind_of(p) == "computation" else ["mathlib", "math_venv"]
	if can_run() and not keys.has("compute_venv"):
		keys.append("compute_venv")
	return keys


func instructions() -> String:
	return say("instructions", {"proof": kind_of(problem) != "computation", "run": can_run()})


func _words() -> Dictionary:
	return {"seconds": int(RUN_SECONDS_DEFAULT), "most": int(RUN_SECONDS)}


func _refuse(_name: String) -> Dictionary:
	if _released:
		return {"text": reply("closed"), "error": true}
	return {}


func _no_tool(name: String) -> Dictionary:
	return {"text": "", "error": reply("no_tool", {"name": name})}


func _computing() -> bool:
	return kind_of(problem) == "computation"


func _proving() -> bool:
	return kind_of(problem) != "computation"


func _runnable() -> bool:
	return can_run()


func _add_section(args: Dictionary) -> Dictionary:
	return _notebook(str(args.get("text", "")))


func _check_lean(args: Dictionary) -> Dictionary:
	return await _lean(str(args.get("code", "")), false)


func _run_program(args: Dictionary) -> Dictionary:
	return await _run(str(args.get("code", "")), args.get("seconds", RUN_SECONDS_DEFAULT))


func _hand_in_result(args: Dictionary) -> Dictionary:
	return _submit_result(str(args.get("result", "")), args.get("runs", []))


func _hand_in_proof(args: Dictionary) -> Dictionary:
	return await _lean(str(args.get("code", "")), true)


func _notebook(text: String) -> Dictionary:
	if text.strip_edges().is_empty():
		return {"text": "", "error": reply("nothing_to_add")}
	var old := episode.read_text("notebook")
	var err := episode.write_text("notebook", (old.strip_edges() + "\n\n" if not old.strip_edges().is_empty() else "")
		+ text.strip_edges() + "\n")
	return {"text": reply("added")} if err.is_empty() else {"text": "", "error": err}


func _lean(code: String, submitting: bool) -> Dictionary:
	if code.strip_edges().is_empty():
		return {"text": "", "error": reply("empty_file")}
	if checks >= MAX_CHECKS:
		return {"text": "", "error": reply("no_checks", {"made": checks})}
	checks += 1
	# the Lean file as it stands is kept, whatever Lean says of it
	episode.write_text("proof", code)
	var got: Dictionary = await check(code, Array(problem.get("forbidden", [])), "main")
	if not bool(got.get("ok", false)):
		return {"text": "", "error": str(got["report"]) if got.has("report") else _unrun("check_unrun")}
	var report := str(got.get("report", ""))
	if not submitting:
		return {"text": report}
	if not bool(got.get("verified", false)):
		return {"text": reply("not_accepted", {"report": report})}
	submitted = true
	var err := Files.write_text(job_dir.path_join(SUBMITTED), JSON.stringify({"code": code,
		"axioms": got.get("axioms", {}), "checks": checks, "seconds": got.get("seconds", 0.0)}, "\t"))
	if not err.is_empty():
		return {"text": "", "error": err}
	return {"text": reply("accepted_proof", {"report": report})}


## Run [param code] in the sandbox (see the class note), one run at a time - the folder is shared. The run is kept in the
## episode's `runs.json` and what it kept in `data.json`, whatever it did.
func _run(code: String, seconds: Variant) -> Dictionary:
	if code.strip_edges().is_empty():
		return {"text": "", "error": reply("empty_program")}
	if runs >= MAX_RUNS:
		return {"text": "", "error": reply("no_runs", {"made": runs})}
	var tree := Engine.get_main_loop() as SceneTree
	while _running:
		await tree.create_timer(0.25).timeout
	_running = true
	var limit := clampf(float(seconds) if (seconds is float or seconds is int) else RUN_SECONDS_DEFAULT, 1.0, RUN_SECONDS)
	var got: Dictionary = await run_code(code, job_dir.path_join("compute"), job_dir.path_join("run_io"), limit)
	_running = false
	if not bool(got.get("ok", false)):
		return {"text": "", "error": str(got["error"]) if got.has("error") else _unrun("run_unstarted")}
	runs += 1
	var all := _runs()
	var n := all.size() + 1
	var kept: Dictionary = got["kept"] if got.get("kept") is Dictionary else {}
	var entry := {"n": n, "code": code, "exit": int(got.get("exit", -1)), "timed_out": bool(got.get("timed_out", false)),
		"seconds": float(got.get("seconds", 0.0)), "stdout": str(got.get("stdout", "")),
		"stderr": str(got.get("stderr", "")), "error": str(got.get("error", "")), "kept": kept.keys()}
	all.append(entry)
	var err := episode.write_json("runs", all)
	if err.is_empty() and not kept.is_empty():
		var data: Dictionary = episode.read_json("data") if episode.read_json("data") is Dictionary else {}
		for k: Variant in kept:
			data[k] = {"points": (kept[k] as Dictionary).get("points", []),
				"about": str((kept[k] as Dictionary).get("about", "")), "run": n}
		err = episode.write_json("data", data)
	if not err.is_empty():
		return {"text": "", "error": err}
	return {"text": run_report(entry, kept)}


## The runs made so far, oldest first.
func _runs() -> Array:
	var r: Variant = episode.read_json("runs")
	return r if r is Array else []


## A run as the solver is shown it: how it ended, what it printed, its errors, what it kept.
static func run_report(entry: Dictionary, kept: Dictionary) -> String:
	var said := PackedStringArray()
	for k: Variant in kept:
		said.append("%s (%s)" % [k, series_summary((kept[k] as Dictionary).get("points", []))])
	return Rules.say(RULES + ".run_report", {"n": int(entry.get("n", 0)), "exit": int(entry.get("exit", -1)),
		"seconds": "%.1f" % float(entry.get("seconds", 0.0)), "error": str(entry.get("error", "")),
		"printed": str(entry.get("stdout", "")).strip_edges(), "errors": str(entry.get("stderr", "")).strip_edges(),
		"kept": ", ".join(said)})


## A kept series in a few words: how many points, and the range of each coordinate.
static func series_summary(points: Variant) -> String:
	var pts: Array = points if points is Array else []
	if pts.is_empty():
		return Rules.say(RULES + ".series", {"count": 0})
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p: Variant in pts:
		if p is Array and (p as Array).size() == 2:
			var v := Vector2(float(p[0]), float(p[1]))
			lo = Vector2(minf(lo.x, v.x), minf(lo.y, v.y))
			hi = Vector2(maxf(hi.x, v.x), maxf(hi.y, v.y))
	return Rules.say(RULES + ".series", {"count": pts.size(), "many": pts.size() != 1, "x_lo": _short(lo.x),
		"x_hi": _short(hi.x), "y_lo": _short(lo.y), "y_hi": _short(hi.y)})


static func _short(v: float) -> String:
	if absf(v) < 1e9 and is_equal_approx(v, roundf(v)):
		return str(int(roundf(v)))
	return String.num(v, 4) if absf(v) >= 0.001 else "%.3e" % v


## The result of a computation, handed in: the words and the runs that show it, each one that ran to its end ([constant
## SUBMITTED]).
func _submit_result(result: String, cited: Variant) -> Dictionary:
	if result.strip_edges().is_empty():
		return {"text": "", "error": reply("no_result")}
	var all := _runs()
	var picked: Array = []
	for v: Variant in (cited if cited is Array else []):
		var n := int(v)
		if n < 1 or n > all.size():
			return {"text": "", "error": reply("no_such_run", {"n": n, "made": all.size()})}
		var r: Dictionary = all[n - 1]
		if int(r.get("exit", -1)) != 0 or bool(r.get("timed_out", false)):
			return {"text": "", "error": reply("unfinished_run", {"n": n})}
		if not picked.has(n):
			picked.append(n)
	if picked.is_empty():
		return {"text": "", "error": reply("no_runs_named")}
	var err := Files.write_text(job_dir.path_join(SUBMITTED), JSON.stringify({"computed": true,
		"result": result.strip_edges(), "runs": picked, "count": all.size()}, "\t"))
	if not err.is_empty():
		return {"text": "", "error": err}
	submitted = true
	return {"text": reply("accepted_result")}


## Run [param code] in the sandbox ([code]hosts/compute/run.py[/code]), [param work] its folder, [param io_root] where each
## run's own files go (removed after): the host's answer - `{ok, exit, timed_out, seconds, stdout, stderr, kept, work_mb,
## error}` - or `{ok: false, error}` when it could not run (no sandbox, the compute environment missing). Awaits the host.
static func run_code(code: String, work: String, io_root: String, seconds: float) -> Dictionary:
	var bwrap := Deps.resolve("bwrap")
	if bwrap.is_empty():
		return {"ok": false, "error": _unrun("no_sandbox")}
	var py := Deps.venv_bin(venv, "python")
	var host := BundledHosts.path("res://hosts/compute/run.py")
	if not FileAccess.file_exists(py) or host.is_empty():
		return {"ok": false, "error": _unrun("no_compute")}
	DirAccess.make_dir_recursive_absolute(io_root)
	var stamp := "%d_%d" % [Time.get_ticks_usec(), randi()]
	var io := io_root.path_join(stamp)
	var spec := io_root.path_join("run_%s.json" % stamp)
	var out := io_root.path_join("run_%s.out.json" % stamp)
	var log := io_root.path_join("run_%s.log" % stamp)
	var err := Files.write_text(spec, JSON.stringify({"code": code, "out": out, "work": work, "io": io,
		"seconds": seconds, "bwrap": bwrap}))
	if not err.is_empty():
		return {"ok": false, "error": err}
	var pid := Subprocess.start_logged(py, PackedStringArray(["-I", host, spec]), log, "solver run")
	if pid <= 0:
		return {"ok": false, "error": _unrun("run_unstarted")}
	var tree := Engine.get_main_loop() as SceneTree
	while Subprocess.alive(pid):
		await tree.create_timer(0.25).timeout
	var answer: Variant = JSON.parse_string(FileAccess.get_file_as_string(out)) if FileAccess.file_exists(out) else null
	for f: String in [spec, out]:
		Files.remove(f)
	Files.remove_tree(io)
	if not (answer is Dictionary):
		var said := FileAccess.get_file_as_string(log)
		return {"ok": false, "error": _unrun("run_failed", said.strip_edges().right(600))}
	Files.remove(log)
	return answer


## Check [param code] with Lean (see the class note): the host's answer - `{ok, verified, report, messages, tactics, axioms,
## forbidden_used, seconds}` - or `{ok: false, report}` when it could not run (Lean or Mathlib not installed yet, the math
## environment missing). Awaits the host.
static func check(code: String, forbidden: Array, theorem := "main") -> Dictionary:
	var bench := Provision.workbench_path()
	var lake := Provision.tool_path("lean", "lake")
	if bench.is_empty() or lake.is_empty() or Provision.repl_path().is_empty():
		return {"ok": false, "report": _unrun("no_lean")}
	var py := Deps.venv_bin("user://math_venv", "python")
	var host := BundledHosts.path("res://hosts/math/lean_unit.py")
	if not FileAccess.file_exists(py) or host.is_empty():
		return {"ok": false, "report": _unrun("no_math")}
	var work := ProjectSettings.globalize_path("user://lean/checks")
	DirAccess.make_dir_recursive_absolute(work)
	var stamp := "%d_%d" % [Time.get_ticks_usec(), randi()]
	var spec := work.path_join("check_%s.json" % stamp)
	var out := work.path_join("check_%s.out.json" % stamp)
	var log := work.path_join("check_%s.log" % stamp)
	var err := Files.write_text(spec, JSON.stringify({"code": code, "out": out, "bench": bench, "lake": lake,
		"forbidden": forbidden, "theorem": theorem}))
	if not err.is_empty():
		return {"ok": false, "report": err}
	var pid := Subprocess.start_logged(py, PackedStringArray(["-I", host, spec]), log, "lean check")
	if pid <= 0:
		return {"ok": false, "report": _unrun("check_unstarted")}
	var tree := Engine.get_main_loop() as SceneTree
	while Subprocess.alive(pid):
		await tree.create_timer(0.25).timeout
	var answer: Variant = JSON.parse_string(FileAccess.get_file_as_string(out)) if FileAccess.file_exists(out) else null
	for f: String in [spec, out]:
		Files.remove(f)
	if not (answer is Dictionary):
		var said := FileAccess.get_file_as_string(log)
		return {"ok": false, "report": _unrun("check_failed", said.strip_edges().right(600))}
	Files.remove(log)
	return answer


# --- the problem, as a plan fixes it ----------------------------------------------------------------

## The problem a plan fixes ([param d], the plan's `problem`), in the shape every later step reads, or `{error}` - `{}` for none
## (a plan with no problem has no solve). Static and pure for the test.
##
## Its words, its TeX, how it is checked - `check` "proof" (Lean: a statement that names `main` and stops before its proof, and
## the facts it may not cite) or "computation" (what is computed, fixed as a statement is) - and where it comes from. A plan
## framed where no code can run is never a computation ([method can_run]).
static func land_problem(d: Variant, run := true) -> Dictionary:
	if not (d is Dictionary) or (d as Dictionary).is_empty():
		return {}
	var p: Dictionary = d
	var out := {}
	for k: Variant in ["statement", "latex", "lean", "history", "computation"]:
		out[k] = str(p.get(k, "")).strip_edges()
	if String(out["statement"]).is_empty():
		return {"error": _problem_wrong("no_statement")}
	out["check"] = "computation" if str(p.get("check", "")).strip_edges().to_lower() == "computation" else "proof"
	if out["check"] == "computation":
		if not run:
			return {"error": _problem_wrong("no_run")}
		if String(out["computation"]).is_empty():
			return {"error": _problem_wrong("no_computation")}
		out["lean"] = ""
		out["forbidden"] = []
		return out
	var lean := String(out["lean"])
	# a statement handed back with its proof, or its `:=`, keeps only the statement
	var at := lean.find(":=")
	if at >= 0:
		lean = lean.substr(0, at).strip_edges()
	lean = lean.trim_prefix("```lean").trim_suffix("```").strip_edges()
	out["lean"] = lean
	if not RegEx.create_from_string("^theorem\\s+main\\b").search(lean):
		return {"error": _problem_wrong("no_main")}
	var forbidden: Array = []
	for f: Variant in (p.get("forbidden", []) if p.get("forbidden") is Array else []):
		var name := str(f).strip_edges()
		if not name.is_empty() and not name.contains(" "):
			forbidden.append(name)
	out["forbidden"] = forbidden
	out["computation"] = ""
	return out


## What the check came to, in a sentence a viewer reads under the video: Lean's verdict with the versions it was checked in, a
## computation that ran, or a check that did not finish - "" with no solve.
static func check_line(solve: Dictionary, problem: Dictionary) -> String:
	var flag := ""
	if bool(solve.get("verified", false)):
		flag = "verified"
	elif bool(solve.get("computed", false)):
		flag = "computed"
	elif solve.is_empty():
		return ""
	else:
		flag = "unsettled" if kind_of(problem) == "computation" else "unfinished"
	return Rules.say(RULES + ".checked", {flag: true, "lean": str(solve.get("lean", "")),
		"mathlib": str(solve.get("mathlib", ""))})


## Why a run or a Lean check could not be made: the line of the rules' `unrun` that [param flag] names, [param log] the end of
## what its host wrote.
static func _unrun(flag: String, log := "") -> String:
	return Rules.say(RULES + ".unrun", {flag: true, "log": log})


## Why the plan's problem cannot stand: the line of the rules' `problem_wrong` that [param flag] names.
static func _problem_wrong(flag: String) -> String:
	return Rules.say(RULES + ".problem_wrong", {flag: true})
