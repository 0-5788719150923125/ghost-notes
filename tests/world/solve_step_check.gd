extends SceneTree

## The test of work a computer checks at the table ([Evidence], data/toolsets/solution.json, the `solve` step):
## the problem a plan fixes, the step it makes, what the solver can do and hand in, and what the roles after it are told. No
## renderer, no writer, no Lean: what Lean or a run would answer is written as their answer would be.
##
##   godot --headless --path . --script res://tests/world/solve_step_check.gd
##
## - a plan's problem lands only sound: a proof states `theorem main` (its `:=` and proof cut off, a forbidden name with a space
##   dropped), a computation says what it computes, and a computation where no code can run is refused; no problem is none (the
##   controls: a proof with another theorem's name and a computation that says nothing are refused).
## - it makes its step: a plan with a problem has `solve` before the table, made from the plan, and the acts and the intro wait
##   for it. The control: a plan with none has no `solve`, and nothing waits on one.
## - the solver's tools: a proof's are the notebook, Lean and submit (and runs where code can run), a computation's the
##   notebook, runs and submit; the notebook keeps its sections in order; a result is accepted only with runs that ran to their
##   end (the controls: none named, a run that failed, a run that is not there).
## - its session lands honestly: a proof handed in is `verified`, a result `computed`; a run that handed in nothing is tried
##   again, then goes on unchecked if it left a notebook - and fails if it left none.
## - what the roles after it are told: a verified proof is said accepted, an unfinished one never (two-sided); the upload says
##   what checked it, and says nothing with no solve.
## - no notation in what is said: a passage with TeX in its words is caught, a mark's underscore is not, and plain words are
##   not (the control); a letter in brackets stays to be said, a direction in brackets goes.

const YouTube := preload("res://src/export/youtube.gd")
var _fails := 0
const ROOT := "user://solve_step_check"


func _init() -> void:
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails += 1
		print("  FAIL: " + what)


func _run() -> void:
	AgentsHere.register()
	await process_frame
	for check: Variant in [_problem, _steps, _tools, _lands, _told, _spoken]:
		var done: Variant = await (check as Callable).call()
		_ok(done == true, "%s stopped part way (a script error - see above)" % (check as Callable).get_method())
	Files.remove_tree(ROOT)
	print("solve_step_check: %s (%d failure%s)" % ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	quit(1 if _fails > 0 else 0)


## An episode on disk under the test's root: a plan of two beats, with [param problem] fixed in it when given.
func _episode(seed: int, problem: Dictionary = {}) -> Episode:
	Episode.root = ROOT
	var ep := Episode.open("solve-show", seed)
	if DirAccess.dir_exists_absolute(ep.dir):
		Files.remove_tree(ep.dir)
	var plan := {"episode_title": "Why Primes Go On", "premise": "a proof at a desk", "topic": "primes", "audience": "everyone",
		"reader_mood": "calm", "description": "We prove there is no largest prime.", "tags": ["primes"],
		"spread": {"name": "", "positions": [{"name": "The question", "asks": "", "work": "the question is written"},
			{"name": "The proof", "asks": "", "work": "the proof is written"}]},
		"staging": EpisodePlan.staging_of({"staging": {"source": "none"}}), "look": PrintedFace.look_safe({})}
	if not problem.is_empty():
		plan["problem"] = problem
	ep.write_json("plan", plan)
	return ep


const PROOF := {"statement": "There is no largest prime.", "latex": "\\forall n, \\exists p \\ge n, p \\text{ prime}",
	"check": "proof", "lean": "theorem main (n : ℕ) : ∃ p, n ≤ p ∧ Nat.Prime p := by sorry",
	"forbidden": ["Nat.exists_infinite_primes", "not a name"], "history": "Euclid proved it."}


func _problem() -> bool:
	var got := Evidence.problem_of(PROOF, true)
	_ok(not got.has("error") and String(got["lean"]) == "theorem main (n : ℕ) : ∃ p, n ≤ p ∧ Nat.Prime p",
		"a proof keeps its statement and loses its proof (%s)" % str(got.get("lean", got.get("error", ""))))
	_ok(got.get("forbidden") == ["Nat.exists_infinite_primes"], "a forbidden name with a space in it is dropped (%s)"
		% str(got.get("forbidden")))
	var other := PROOF.duplicate()
	other["lean"] = "theorem euclid (n : ℕ) : ∃ p, n ≤ p ∧ Nat.Prime p"
	_ok(Evidence.problem_of(other, true).has("error"), "CONTROL: a proof that does not state theorem main is refused")
	var comp := {"statement": "How far a ball rolls.", "latex": "d", "check": "computation",
		"computation": "simulate it, dt halved to check"}
	_ok(not Evidence.problem_of(comp, true).has("error") and String(Evidence.problem_of(comp, true)["lean"]).is_empty(),
		"a computation that says what it computes lands, with no Lean statement")
	var silent := comp.duplicate()
	silent.erase("computation")
	_ok(Evidence.problem_of(silent, true).has("error"),
		"CONTROL: a computation that does not say what it computes is refused")
	_ok(Evidence.problem_of(comp, false).has("error"), "a computation where no code can run is refused")
	_ok(Evidence.problem_of({}, true).is_empty() and Evidence.problem_of(null, true).is_empty(), "no problem is none")
	_ok(Evidence.problem_of({"latex": "x"}, true).has("error"), "a problem with no statement is refused")
	return true


func _steps() -> bool:
	var ep := _episode(1, Evidence.problem_of(PROOF, true))
	var steps := ep.steps()
	_ok((ep.says("problem") > 0.0) and steps.has("solve") and steps.find("solve") < steps.find("table"),
		"a plan with a problem works it before the table is set (%s)" % str(steps))
	_ok(ep.needs("solve") == ["plan"], "the solve is made from the plan (%s)" % str(ep.needs("solve")))
	_ok(ep.needs("acts").has("solve"), "the acts wait for the work (%s)" % str(ep.needs("acts")))
	_ok(ep.needs("say:intro").has("solve"), "the intro waits for the work (%s)" % str(ep.needs("say:intro")))
	var bare := _episode(2)
	_ok(not (bare.says("problem") > 0.0) and not bare.steps().has("solve") and not bare.needs("acts").has("solve")
		and not bare.needs("say:intro").has("solve"),
		"CONTROL: a plan with no problem has no solve, and nothing waits on one")
	return true


# What the roles after the solver are told of [param work].
static func _worked(work: Dictionary) -> Dictionary:
	var ep := PaperEpisode.of("table", {}, {})
	ep.known["worked"] = work
	return ep.fact("work_done")


# The tools a computation is worked with in [param ep].
static func _computed(ep: Episode, dir: String) -> DraftTools:
	return DraftTools.of("solution", dir,
		{"episode": ep, "problem": {"statement": "s", "check": "computation", "computation": "c"}, "had": 0})


## What Lean answers is what is said, counted whatever it says, and only a VERIFIED file is handed in (the answer is given here:
## no host is begun); a run is kept with what it printed and the series it left.
func _checks(proof: DraftTools, ep: Episode) -> void:
	proof.file = proof.file.duplicate(true)
	for tool: String in ["lean", "submit_proof"]:
		proof.file["tools"][tool]["finds"] = {"name": "answer"}
	proof.given["answer"] = {"ok": true, "verified": false, "report": "line 3: unsolved goals"}
	_ok(String((await proof.call_tool("lean", {"code": "theorem main"})).get("text", "")) == "line 3: unsolved goals",
		"what Lean answers is what is said")
	var refused := await proof.call_tool("submit", {"code": "theorem main"})
	_ok(not proof.submitted and String(refused["text"]).contains("Not accepted") and String(refused["text"]).contains("line 3"),
		"CONTROL: a file not VERIFIED is not handed in")
	proof.given["answer"] = {"error": "Lean is not here"}
	var none := await proof.call_tool("lean", {"code": "theorem main"})
	_ok(bool(none.get("error", false)) and String(none["text"]) == "Lean is not here", "a check that could not be made says why")
	_ok(proof.so_far().contains("3 Lean checks"), "each is counted (%s)" % proof.so_far())
	proof.given["answer"] = {"ok": true, "verified": true, "report": "VERIFIED", "axioms": {"main": ["propext"]}, "seconds": 2.0}
	var took := await proof.call_tool("submit", {"code": "theorem main := by simp"})
	var handed: Variant = JSON.parse_string(FileAccess.get_file_as_string(proof.dir.path_join(AgentToolset.SUBMISSION)))
	_ok(proof.submitted and String(took["text"]).contains("The proof is handed in") and handed is Dictionary
		and int(handed["checks"]) == 4 and (handed["axioms"] as Dictionary).has("main"),
		"a VERIFIED file is handed in with its axioms and the checks made (%s)" % str(handed))
	var run := Evidence.run_kept(ep, "keep('d', [1, 3])",
		{"ok": true, "exit": 0, "seconds": 0.2, "stdout": "two\n", "kept": {"d": {"points": [[0, 1], [1, 3]], "about": "odd"}}})
	_ok(int(run["n"]) == 1 and String(run["kept"]).contains("2 points") and Evidence.runs_of(ep).size() == 1
		and int(ep.read_json("data")["d"]["run"]) == 1,
		"a run is kept with the series it left (%s)" % str(run))


func _names(tools: Array) -> Array:
	return tools.map(func(t: Dictionary) -> String: return String(t["name"]))


func _tools() -> bool:
	var ep := _episode(3, Evidence.problem_of(PROOF, true))
	var dir := ep.job_dir("solve")
	DirAccess.make_dir_recursive_absolute(dir)
	var proof := PaperEpisode.tools_of(ep, "solve")
	var want := ["notebook", "lean"] + (["run"] if Evidence.can_run() else []) + ["submit"]
	_ok(_names(proof.list_tools()) == want, "a proof's tools are the notebook, Lean, submit%s (%s)" % [
		" and runs" if Evidence.can_run() else "", str(_names(proof.list_tools()))])
	await proof.call_tool("notebook", {"text": "## Small cases\n2, 3, 5, 7."})
	await proof.call_tool("notebook", {"text": "## The idea\nn! + 1."})
	var nb := ep.read_text("notebook")
	_ok(nb.find("Small cases") >= 0 and nb.find("Small cases") < nb.find("The idea"), "the notebook keeps its sections in order")
	_ok(bool((await proof.call_tool("notebook", {"text": "  "})).get("error", false)), "an empty section is refused")
	await _checks(proof, ep)
	var comp := _computed(ep, dir)
	var cwant := ["notebook"] + (["run"] if Evidence.can_run() else []) + ["submit"]
	_ok(_names(comp.list_tools()) == cwant, "a computation's tools are the notebook%s and submit (%s)" % [
		", runs" if Evidence.can_run() else "", str(_names(comp.list_tools()))])
	ep.write_json("runs", [{"n": 1, "code": "print(2)", "exit": 0, "timed_out": false, "stdout": "2"},
		{"n": 2, "code": "1/0", "exit": 1, "timed_out": false, "stdout": ""}])
	_ok(String((await comp.call_tool("submit", {"result": "it is two", "runs": []})).get("text", "")).contains("name the runs"),
		"CONTROL: a result naming no runs is refused")
	_ok(bool((await comp.call_tool("submit", {"result": "it is two", "runs": [2]})).get("error", false)),
		"CONTROL: a result naming a run that failed is refused")
	_ok(bool((await comp.call_tool("submit", {"result": "it is two", "runs": [9]})).get("error", false)),
		"CONTROL: a result naming a run that is not there is refused")
	var took := (await comp.call_tool("submit", {"result": "it is two", "runs": [1]}))
	var handed: Variant = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join(AgentToolset.SUBMISSION)))
	_ok(not took.has("error") and comp.submitted and handed is Dictionary and bool((handed as Dictionary).get("computed", false)),
		"a result with a run that ran to its end is handed in (%s)" % str(took))
	comp.release()
	_ok(bool((await comp.call_tool("notebook", {"text": "late"})).get("error", false)),
		"nothing is taken once the work is handed in")
	return true


# The solver's run ended on [param prod], having handed in [param work] ("" for nothing) after [param checks] checks: "" where it
# landed.
static func _ended(prod: ShowProducer, work: String, checks: int) -> String:
	var ep: Episode = prod.made
	var tools := PaperEpisode.tools_of(ep, "solve")
	tools.kept["checks"] = checks
	DirAccess.make_dir_recursive_absolute(ep.job_dir("solve"))
	Files.remove(ep.job_dir("solve").path_join(AgentToolset.SUBMISSION))
	if not work.is_empty():
		Files.write_text(ep.job_dir("solve").path_join(AgentToolset.SUBMISSION), work)
	AskedSteps.of(prod)._tools["solve"] = {"url": "", "set": tools}
	return "" if AskedSteps.of(prod).land("solve", {"ok": true}) else "refused: " + prod.error_of("solve")


func _lands() -> bool:
	var ep := _episode(4, Evidence.problem_of(PROOF, true))
	var prod := ShowProducer.new(ep, {"title": "Primes", "brief": "a channel of proofs"})
	prod._tries["solve"] = 1
	var err := _ended(prod, JSON.stringify({"code": "theorem main ... := by exact foo", "checks": 3,
		"axioms": {"main": ["propext"]}}), 3)
	_ok(err.is_empty() and bool((ep.fact("solve_made") as Dictionary).get("verified", false))
		and ep.read_text("proof").contains("exact foo"),
		"a proof handed in lands verified, its file kept (%s)" % err)
	var ep2 := _episode(5, Evidence.problem_of({"statement": "s", "check": "computation", "computation": "c"}, true))
	var prod2 := ShowProducer.new(ep2, {})
	prod2._tries["solve"] = 1
	err = _ended(prod2, JSON.stringify({"computed": true, "result": "it is two", "runs": [1]}), 0)
	_ok(err.is_empty() and bool((ep2.fact("solve_made") as Dictionary).get("computed", false))
		and not bool((ep2.fact("solve_made") as Dictionary).get("verified", true)),
		"a result handed in lands computed (%s)" % err)
	var ep3 := _episode(6, Evidence.problem_of(PROOF, true))
	var prod3 := ShowProducer.new(ep3, {})
	prod3._tries["solve"] = 1
	_ok(not _ended(prod3, "", 2).is_empty() and not ep3.has("solve"),
		"a run that handed in nothing is tried again")
	prod3._tries["solve"] = int(ep3.pipeline.said("solve", "retries")) + 1
	_ok(not _ended(prod3, "", 2).is_empty() and not ep3.has("solve"),
		"CONTROL: out of tries with no notebook, it fails")
	ep3.write_text("notebook", "## What was tried\nInduction, which did not close.\n")
	err = _ended(prod3, "", 2)
	_ok(err.is_empty() and ep3.has("solve") and not bool((ep3.fact("solve_made") as Dictionary).get("verified", true))
		and not bool((ep3.fact("solve_made") as Dictionary).get("computed", true)),
		"out of tries with a notebook, it goes on honestly unchecked (%s)" % err)
	return true


func _told() -> bool:
	var problem := Evidence.problem_of(PROOF, true)
	var told := func(solve: Dictionary) -> String:
		return Rules.say("table/solver.worked", _worked({"problem": problem, "solve": solve,
			"notebook": "## The idea\nn! + 1.", "proof": "theorem main ...", "runs": [], "data": {}}))
	var yes: String = told.call({"verified": true})
	var no: String = told.call({"verified": false, "computed": false})
	_ok(yes.contains("accepted") and not yes.contains("did NOT"), "a verified proof is told as accepted")
	_ok(no.contains("did NOT finish") and not no.contains("accepted"), "CONTROL: an unfinished check is never told as accepted")
	_ok(yes.contains("n! + 1"), "the roles after the solver are handed its notebook")
	_ok(int(_worked({}).get("worked", 1)) == 0, "with no solve made, nothing is told of the work")
	var asked := PaperEpisode.of("table", {}, {})
	asked.known.merge({"plan_now": {"episode_title": "Why Primes Go On", "premise": "p"}, "problem_set": problem})
	var with := asked.pipeline.told(asked, "solve", asked.pipeline.rows["solve"]["told"])
	var prompt := {"prompt": Rules.say("table/solver.prompt", with.merged({"run": false}, true))}
	_ok(String(prompt.get("prompt", "")).contains("theorem main")
		and String(prompt.get("prompt", "")).contains("Forbidden facts") \
		and not String(prompt.get("prompt", "")).contains("- run:"),
			"the solver is told the statement, the forbidden facts, and no runs where none can run")
	var ep := _episode(7, problem)
	ep.write_json("solve", {"verified": true, "lean": "4.35.0", "mathlib": "v4.35.0"})
	var up := String(YouTube.notes_of(ep)["description"])
	_ok(up.contains("We prove there is no largest prime.")
		and up.contains("checked by the Lean theorem prover (Lean 4.35.0, Mathlib v4.35.0)"),
		"the upload says what checked it (%s)" % up)
	var bare := _episode(8)
	_ok(not String(YouTube.notes_of(bare)["description"]).contains("Lean"),
		"CONTROL: an episode with no solve says nothing of a check")
	return true


func _spoken() -> bool:
	_ok(not PassageText.notation_in("Add up the first n odd numbers, and you get $n^2$.").is_empty(),
		"a passage with TeX in its words is caught")
	_ok(PassageText.notation_in("<!-- act: write_sum --> The sum is [n] squared.").is_empty(),
		"a mark's underscore is no notation")
	_ok(PassageText.notation_in("The sum is n squared.").is_empty(), "CONTROL: plain words are not caught")
	var calls := "<invoke name=\"Bash\">\n<parameter name=\"command\">ls</parameter>\n</invoke>\n\n<invoke name=\"Bash\">\n<parameter name=\"command\">echo 206</parameter>\n</invoke>"
	_ok(PassageText.not_words(calls), "a reply written as a tool's calls is not words to say: never kept as a passage")
	var stray := "One line of words.\nAnother line.\nA third.\nAnd x_1 once.\nA fifth line of words."
	_ok(not PassageText.not_words(stray), "CONTROL: a passage with one stray mark is still words")
	var said := PassageText.clean_spoken("[laughs] The side [a] is three.")
	_ok(said.contains("[a]") and not said.contains("laughs"), "a letter in brackets stays to be said, a direction goes (%s)"
		% said)
	return true
