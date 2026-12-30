extends "res://tests/unit_ok_case.gd"

## agents_at_work_unit - what a person is told of the agents' jobs ([method AgentJobs.going], [method AgentJobs.lately]) and how
## the Agents panel says it ([AgentsAtWork]). No tree, no agent.
##
##   a unit of tests/agent/agent_units_check.gd (`-- --only=agents_at_work_unit`)
##
## - A job is the role's its spec names, else its kind's (a picture the Painter's, words the Writer's).
## - One that ended is remembered with its error, picture and words, read again from the file; one withdrawn before it ran is not
##   (control: one that ran is). No more are kept than said.
## - Data answered is not shown as words (control: words are).
## - A role's line: what runs, how many more run and wait; what failed and why; when the last was done; none for one that did
##   nothing.

const DIR := "user://agents_at_work_unit"


func _init() -> void:
	AgentJobs.lately_path = DIR + "/lately.json"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	_kept()
	_lines()
	AgentJobs._running.clear()
	AgentJobs._queue.clear()
	AgentJobs._ended.clear()
	AgentJobs.lately_path = AgentJobs.LATELY_PATH
	AgentJobs._lately_read = ""
	Files.remove_tree(ProjectSettings.globalize_path(DIR))
	print("agents_at_work_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _kept() -> void:
	AgentJobs._queue = [{"id": "q", "kind": "image", "label": "picture:4"}, {"id": "r", "kind": "text", "role": "designer"}]
	AgentJobs._running = {"w": {"id": "w", "kind": "text", "label": "script", "started": 5, "_status_at": 0}}
	var going := AgentJobs.going()
	_ok(going.map(func(j: AgentJobs.Job) -> String: return j.role + " " + j.state) ==
		["writer running", "painter queued", "designer queued"], "each is its role's, those running first")
	AgentJobs.cancel("q")
	_ok(AgentJobs.lately().is_empty() and AgentJobs.state("q") == "failed", "one withdrawn while it waited did nothing")
	AgentJobs._end("w", AgentJobs._running["w"], {"ok": true, "text": "Twelve phrases.", "path": ""})
	AgentJobs._end("p", {"id": "p", "kind": "image", "label": "picture:3"},
		{"ok": false, "text": "", "path": "", "error": "no room"})
	AgentJobs._end("d", {"id": "d", "kind": "text"}, {"ok": true, "text": "{\"beats\": []}", "path": ""})
	AgentJobs._lately_read = ""
	var back := AgentJobs.lately()
	_ok(back.size() == 3 and back[1].error == "no room" and back[1].role == "painter" and back[1].state == "failed"
		and back[2].started == 5, "those that ran are read again, newest first")
	_ok(back[2].said == "Twelve phrases." and back[0].said.is_empty(), "words are shown, data is not")
	for i in AgentJobs.LATELY + 5:
		AgentJobs._end("n%d" % i, {"id": "n%d" % i, "kind": "text"}, {"ok": true, "text": "", "path": ""})
	_ok(AgentJobs.lately().size() == AgentJobs.LATELY and AgentJobs.lately()[0].id == "n%d" % (AgentJobs.LATELY + 4),
		"no more are kept than said")


func _lines() -> void:
	var none: Array[AgentJobs.Job] = []
	_ok(AgentsAtWork.line_of(none, 100).is_empty() and AgentsAtWork.standing(none) == "", "with nothing done, nothing is said")
	var jobs: Array[AgentJobs.Job] = [_job("running", "city script"), _job("running", "b"), _job("queued", "c")]
	_ok(AgentsAtWork.line_of(jobs, 100) == "City script · 1 more at work, 1 waiting", "what runs, and how much more")
	var failed: Array[AgentJobs.Job] = [_job("failed", "prop_design", 40, "the limit was reached")]
	_ok(AgentsAtWork.line_of(failed, 160) == "Prop design - failed 2 min ago: the limit was reached", "what failed and why")
	var done: Array[AgentJobs.Job] = [_job("done", "plan", 100)]
	_ok(AgentsAtWork.line_of(done, 7300) == "Plan - done 2 h ago" and AgentsAtWork.standing(done) == "done",
		"when the last was done")


func _job(state: String, label: String, ended := 0, error := "") -> AgentJobs.Job:
	var j := AgentJobs.Job.new()
	j.id = label
	j.state = state
	j.label = label
	j.ended = ended
	j.error = error
	return j
