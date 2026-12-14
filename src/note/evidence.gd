extends RefCounted
class_name Evidence

## Evidence - what a computer checked of an episode's problem, and the code that ran for it: checked, run, kept in the episode and
## told to whoever comes after.
##
## A problem is a plan's `problem` ([method problem_kept]): a "proof", a Lean statement to prove, or a "computation", a claim
## settled by code that ran. Its words are rules/table/solver.md's, its tools data/toolsets/solution.json.
##
## A CHECK IS LEAN'S OWN ANSWER ([method checked]): `hosts/math/lean_unit.py` runs the Lean REPL in ghost's Mathlib workbench and
## answers with Lean's errors, the goals before every tactic, the facts each used, the axioms and a verdict. VERIFIED means no
## error, no `sorry`, only Lean's three standard axioms, no forbidden fact (Mathlib's own copy of the theorem, caught through the
## facts used) and the theorem `main` stated. It costs 12 to 40 s with a warm disk, nearly all of it `import Mathlib`.
##
## A RUN ([method ran]) is Python in a sandbox (`hosts/compute/run.py`, bubblewrap: the system read-only, one folder to write in,
## no network), kept in the episode's `runs` with what it printed, and the series it kept by `keep()` in `data`, which a page's
## drawings plot by name. Where there is no sandbox nothing runs ([method can_run]) and no problem is a computation.
##
## THE WORK SHOWN IS THE WORK DONE: what is told of a check is what came of it, so nothing on screen claims one that did not
## happen.
##
## Test: tests/world/solve_step_check.gd.

const WORDS := "table/solver"
## The folder of its job a step's runs work in: scratch, what they did being in the episode's `runs`.
const SCRATCH := "compute"
## The most characters of the runs of code told whole ([method runs_told]); past it, a line each.
const RUNS_SHOWN := 40000


# --- the problem a plan fixes ---------------------------------------------------------------------

## Whether code can be run on this machine: Linux, with bubblewrap for the sandbox.
static func can_run() -> bool:
	return Deps.platform().begins_with("linux") and not Deps.resolve("bwrap").is_empty()


## What [param problem] is worked with, as [Deps] rows: Lean, Mathlib and the math environment for a proof, the compute
## environment wherever code can run.
static func needs_of(problem: Dictionary) -> Array:
	var keys: Array = ["compute_venv"] if _computes(problem) else ["mathlib", "math_venv"]
	if can_run() and not keys.has("compute_venv"):
		keys.append("compute_venv")
	return keys


static func _computes(problem: Dictionary) -> bool:
	return String(problem.get("check", "")) == "computation"


## [param plan] (or the `{error}` it came to) with the problem it fixes in the shape everyone after it reads, or taken out where
## it has none; or `{error}`, why it cannot stand.
static func problem_kept(plan: Dictionary) -> Dictionary:
	if plan.has("error"):
		return plan
	var got := problem_of(plan.get("problem"), can_run())
	if got.has("error"):
		return got
	var out := plan.duplicate()
	out.erase("problem")
	return out if got.is_empty() else out.merged({"problem": got})


## The problem [param said] in its shape: its words, its TeX, where it comes from, and how it is checked - a "proof" with a Lean
## statement that names `main` and stops before its proof and the facts it may not cite, or a "computation" with what is computed.
## `{}` for none, `{error}` for one that cannot stand; a computation never does where no code [param runs].
static func problem_of(said: Variant, runs := true) -> Dictionary:
	var p := DataPath.record(said)
	if p.is_empty():
		return {}
	var out := {}
	for k: String in ["statement", "latex", "lean", "history", "computation"]:
		out[k] = str(p.get(k, "")).strip_edges()
	if String(out["statement"]).is_empty():
		return {"error": _wrong("no_statement")}
	out["check"] = "computation" if str(p.get("check", "")).strip_edges().to_lower() == "computation" else "proof"
	out["forbidden"] = []
	if _computes(out):
		if not runs:
			return {"error": _wrong("no_run")}
		if String(out["computation"]).is_empty():
			return {"error": _wrong("no_computation")}
		out["lean"] = ""
		return out
	# (a statement handed back with its proof, or its `:=`, keeps only the statement)
	var lean := String(out["lean"]).get_slice(":=", 0).strip_edges()
	out["lean"] = lean.trim_prefix("```lean").trim_suffix("```").strip_edges()
	if not RegEx.create_from_string("^theorem\\s+main\\b").search(String(out["lean"])):
		return {"error": _wrong("no_main")}
	for f: Variant in (p["forbidden"] if p.get("forbidden") is Array else []):
		var named := str(f).strip_edges()
		if not named.is_empty() and not named.contains(" "):
			(out["forbidden"] as Array).append(named)
	out["computation"] = ""
	return out


static func _wrong(flag: String) -> String:
	return Rules.say(WORDS + ".problem_wrong", {flag: true})


# --- worked: what is kept in the episode as it is done ----------------------------------------------

## Step [param step] of [param ep] begun afresh: what is kept with it goes a version back, and the folder its runs worked in is
## taken away.
static func afresh(ep: Episode, step: String) -> bool:
	var beside: Dictionary = ep.pipeline.said(step, "with_files", {})
	for k: String in beside:
		if FileAccess.file_exists(ep.file_of(k)):
			ep.keep_version(k, true)
			Files.remove(ep.file_of(k))
	Files.remove_tree(ep.job_dir(step).path_join(SCRATCH))
	return true


## [param text] added to the notebook of [param ep], a section after the others; `{error}` where it could not be written.
static func noted(ep: Episode, text: String) -> Dictionary:
	var old := ep.read_text("notebook").strip_edges()
	var err := ep.write_text("notebook", (old + "\n\n" if not old.is_empty() else "") + text.strip_edges() + "\n")
	return {} if err.is_empty() else {"error": err}


## The runs [param ep] keeps, oldest first.
static func runs_of(ep: Episode) -> Array:
	var r: Variant = ep.read_json("runs")
	return r if r is Array else []


## Lean file [param code] kept as [param ep]'s proof as it stands, and checked, [param forbidden] the facts it may not use: what
## Lean answered - `{verified, report, axioms, seconds...}` - or `{error}` where it could not be checked.
static func checked(ep: Episode, code: String, forbidden: Array) -> Dictionary:
	ep.write_text("proof", code)
	var bench := Provision.workbench_path()
	var lake := Provision.tool_path("lean", "lake")
	if bench.is_empty() or lake.is_empty() or Provision.repl_path().is_empty():
		return {"error": _unmade("no_lean")}
	var got: Dictionary = await BundledHosts.answered("res://hosts/math/lean_unit.py", "user://math_venv",
		{"code": code, "bench": bench, "lake": lake, "forbidden": forbidden, "theorem": "main"},
		ProjectSettings.globalize_path("user://lean/checks"), "lean check")
	if got.has("stopped"):
		return {"error": _unmade({"bare": "no_math", "unstarted": "check_unstarted", "failed": "check_failed"}.get(got["stopped"],
			"check_unrun"), String(got["log"]))}
	return got if bool(got.get("ok", false)) else {"error": str(got["report"]) if got.has("report") else _unmade("check_unrun")}


## Python [param code] run in the sandbox for at most [param seconds], working in [param folder], and kept in [param ep]: the run
## as whoever asked for it is told it (`{n, exit, seconds, fault, printed, errors, kept}`), or `{error}` where it could not run.
static func ran(ep: Episode, folder: String, code: String, seconds: float) -> Dictionary:
	if not can_run():
		return {"error": _unmade("no_sandbox")}
	var io := folder.path_join("run_io")
	var inner := io.path_join("%d_%d" % [Time.get_ticks_usec(), randi()])
	var got: Dictionary = await BundledHosts.answered("res://hosts/compute/run.py", "user://compute_venv",
		{"code": code, "work": folder.path_join(SCRATCH), "io": inner, "seconds": seconds, "bwrap": Deps.resolve("bwrap")}, io,
			"solver run")
	Files.remove_tree(inner)
	if got.has("stopped"):
		return {"error": _unmade({"bare": "no_compute", "failed": "run_failed"}.get(got["stopped"], "run_unstarted"),
			String(got["log"]))}
	if not bool(got.get("ok", false)):
		return {"error": str(got["error"]) if got.has("error") else _unmade("run_unstarted")}
	return run_kept(ep, code, got)


## Run [param got] (the host's `{exit, timed_out, seconds, stdout, stderr, error, kept}`) of [param code] kept in [param ep], as
## it is told.
static func run_kept(ep: Episode, code: String, got: Dictionary) -> Dictionary:
	var all := runs_of(ep)
	var n := all.size() + 1
	var series := DataPath.record(got.get("kept"))
	all.append({"n": n, "code": code, "exit": int(got.get("exit", -1)), "timed_out": bool(got.get("timed_out", false)),
		"seconds": float(got.get("seconds", 0.0)),
		"stdout": str(got.get("stdout", "")), "stderr": str(got.get("stderr", "")), "error": str(got.get("error", "")),
			"kept": series.keys()})
	var err := ep.write_json("runs", all)
	if err.is_empty() and not series.is_empty():
		var data := DataPath.record(ep.read_json("data"))
		for k: Variant in series:
			data[k] = {"points": (series[k] as Dictionary).get("points", []),
				"about": str((series[k] as Dictionary).get("about", "")), "run": n}
		err = ep.write_json("data", data)
	return run_told(all[n - 1], series) if err.is_empty() else {"error": err}


## Run [param r] with the series it kept, as whoever asked for it is told it.
static func run_told(r: Dictionary, series: Dictionary) -> Dictionary:
	var said := PackedStringArray()
	for k: Variant in series:
		said.append("%s (%s)" % [k, _ranged((series[k] as Dictionary).get("points"))])
	return {"n": int(r.get("n", 0)), "exit": int(r.get("exit", -1)), "seconds": "%.1f" % float(r.get("seconds", 0.0)),
		"fault": str(r.get("error", "")),
		"printed": str(r.get("stdout", "")).strip_edges(), "errors": str(r.get("stderr", "")).strip_edges(),
			"kept": ", ".join(said)}


# Why a run or a check could not be made, [param log] the end of what its host wrote.
static func _unmade(flag: String, log := "") -> String:
	return Rules.say(WORDS + ".unrun", {flag: true, "log": log})


# --- landed, and told -----------------------------------------------------------------------------

## What was handed in ([param reply]), as its step keeps it: a proof was VERIFIED as it was handed in, and a result names runs
## that ran to their end, so it is `verified` or `computed`, with the [param checks] made and what checked it. What its runs
## worked in, in [param job], is taken away.
static func landed(reply: String, ep: Episode, job: String, checks: int) -> Dictionary:
	Files.remove_tree(job.path_join(SCRATCH))
	var d := DataPath.record(JSON.parse_string(reply))
	var made := runs_of(ep).size()
	if bool(d.get("computed", false)):
		return {"verified": false, "computed": true, "checks": checks, "runs": made, "result": String(d.get("result", "")),
			"evidence": d.get("runs", [])}
	return {"beside": {ep.file_of("proof").get_file(): String(d.get("code", ep.read_text("proof")))},
		"keeps": {"verified": true, "checks": int(d.get("checks", checks)), "runs": made, "axioms": d.get("axioms", {}),
			"seconds": d.get("seconds", 0.0),
			"lean": String(Provision.installed("lean").get("version", "")),
				"mathlib": String(Provision.workbench().get("tag", ""))}}


## What is kept of one out of tries with nothing handed in ([param why]): the episode goes on unchecked and says so, where there
## is a notebook to work from.
static func left(why: String, ep: Episode, job: String, checks: int) -> Dictionary:
	var bare := ep.read_text("notebook").strip_edges().is_empty()
	var note := Rules.say(WORDS + ".stopped", {"why": why, "bare": bare})
	if bare:
		return {"error": note}
	Files.remove_tree(job.path_join(SCRATCH))
	return {"verified": false, "computed": false, "checks": checks, "runs": runs_of(ep).size(), "note": note}


## [param runs] as whoever comes after reads them: those the result names ([param evidence]) first, then the others that ran to
## their end, each with its code and what it printed while [constant RUNS_SHOWN] lasts; every other a line. "" for none.
static func runs_told(runs: Array, evidence: Array) -> String:
	var named := evidence.map(func(v: Variant) -> int: return int(v))
	var all := runs.filter(func(r: Variant) -> bool: return r is Dictionary)
	var is_named := func(r: Dictionary) -> bool: return named.has(int(r.get("n", 0)))
	var full := PackedStringArray()
	var short := PackedStringArray()
	var used := 0
	for d: Dictionary in all.filter(is_named) + all.filter(func(r: Dictionary) -> bool: return not is_named.call(r)):
		var whole := int(d.get("exit", -1)) == 0 and not bool(d.get("timed_out", false))
		var printed := str(d.get("stdout", "")).strip_edges()
		var block := Rules.say(WORDS + ".run_shown",
			{"n": int(d.get("n", 0)), "named": is_named.call(d), "code": str(d.get("code", "")).strip_edges(),
			"printed": printed})
		if whole and used + block.length() <= RUNS_SHOWN:
			full.append(block)
			used += block.length()
			continue
		var fault := str(d.get("error", ""))
		short.append(Rules.say(WORDS + ".run_line",
			{"n": int(d.get("n", 0)), "ran": whole, "why": fault if not fault.is_empty() or whole else "exit %d"
			% int(d.get("exit", -1)),
			"last": printed.get_slice("\n", printed.count("\n")).left(200)}))
	if not short.is_empty():
		full.append(Rules.say(WORDS + ".other_runs") + "\n" + "\n".join(short))
	return "\n\n".join(full)


## The series runs kept ([param data]), a line each: its name, its size and range, what it is, and the run that kept it. "" for
## none.
static func series_told(data: Dictionary) -> String:
	var names := data.keys()
	names.sort()
	return "\n".join(PackedStringArray(names.map(func(k: Variant) -> String:
		var d := DataPath.record(data[k])
		return Rules.say(WORDS + ".series_line",
			{"name": k, "summary": _ranged(d.get("points")), "about": str(d.get("about", "")).strip_edges(),
			"run": int(d.get("run", 0))}))))


# A kept series in a few words: how many points, and the range of each coordinate.
static func _ranged(points: Variant) -> String:
	var pts: Array = points if points is Array else []
	var lo := Vector2.INF
	var hi := -Vector2.INF
	for p: Variant in pts:
		if p is Array and (p as Array).size() == 2:
			var v := Vector2(float(p[0]), float(p[1]))
			lo = lo.min(v)
			hi = hi.max(v)
	if pts.is_empty():
		return Rules.say(WORDS + ".series", {"count": 0})
	return Rules.say(WORDS + ".series",
		{"count": pts.size(), "many": pts.size() != 1, "x_lo": _short(lo.x), "x_hi": _short(hi.x), "y_lo": _short(lo.y),
		"y_hi": _short(hi.y)})


static func _short(v: float) -> String:
	if absf(v) < 1e9 and is_equal_approx(v, roundf(v)):
		return str(int(roundf(v)))
	return String.num(v, 4) if absf(v) >= 0.001 else "%.3e" % v
