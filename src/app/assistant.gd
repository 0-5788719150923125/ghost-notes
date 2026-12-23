extends CanvasLayer
class_name Assistant

## Assistant - the feedback browser and, opt-in, the hand-off of each feedback submission to a CLI agent.
##
## This node exists unconditionally (main.gd / mask_editor.gd): it is also the only UI for reviewing
## and deleting feedback console submissions (feedback.gd).
##
## Dispatch is gated on the Assistant chosen and on that CLI being installed ([method
## AssistantBackends.runnable] reads as Off without it; a follow-up or resume needs its own pinned
## CLI). With a backend chosen, each submission is handed to a fresh permission-bypassed run
## (`claude -p --dangerously-skip-permissions`, or Codex or Grok Build); the agent, model and level
## are chosen on any note's Agents card, kept for the app in `[assistant]` ([NoteAgents]), and this
## panel says who runs it. What differs between CLIs (command
## line, resume, event stream, cost) lives in [AssistantBackends]; each entry remembers which CLI
## started it so a follow-up never lands on another CLI's session. With it Off, submissions are
## listed (status "orphaned") and never sent on their own.
##
## Every submission starts at once, however many are running. Each run edits the same working tree,
## so the dispatch prompt tells the agent to scope its edit narrowly.
##
## Conversations persist to feedback/NNNN.assistant.json (beside the console's NNNN.json/.png) and are
## resumable: a typed follow-up continues the same session via --resume.
##
## UI: the Agents panel, opened by the button in the corner (its color says where the note's making stands, its number how many
## are at work), closed by default. What the note makes is listed there under who makes it, and its Generate is at the foot
## ([PipelineCard]). It is the
## Agents card's other end ([AgentsAtWork]): an entry a role, saying what that agent does now and did last, larger than the note's
## cards and on the other edge of the window. The Assistant's own entry, open as the panel first opens, holds the notes left in
## the feedback console, each expandable to the full exchange, with a delete button.

## The corner button's mark, and the color it is said in by where the making stands ([PipelineState]).
const HEAD := "⚙"
## The line a finished run's answer ends with when it waits on the person ([method needs_of]), and its color there.
const NEEDS := "NEEDS YOU:"
const NEEDS_COLOR := Color(1.0, 0.8, 0.3)
## The colors are the Pipeline's own, so the button and the steps it speaks for say a state alike ([OpenPipeline]).
const HEAD_COLORS := {"active": OpenPipeline.RUNNING, "stopping": OpenPipeline.QUEUED, "failed": OpenPipeline.FAILED,
	"unfinished": OpenPipeline.STALE, "stale": OpenPipeline.STALE}

## The muted caption under the picker.
const COL_USES := Color(0.42, 0.48, 0.58)

const DIR := "res://feedback"
## Where the notes are, for a test: a folder of its own, never the author's. "" is the app's.
static var root := ""


static func _feedback_dir() -> String:
	if not root.is_empty():
		return root
	return FeedbackFile.dir()
const PANEL_W := 540.0
## A test's hold: while set, nothing queued is started. Never set by the app.
var hold := false
## The open note's things for a run to be served: `() -> Object`, a toolset or null ([method NotePanel.agent_tools]).
var note_tools: Callable = Callable()

## The pure half: per-backend command lines and stream parsing. Preloaded rather than named by class so
## a headless run does not depend on the class cache.
const Backends := preload("res://src/agent/assistant_backends.gd")

var _repo_root := ""

var _entries: Array = [] # Array[Dictionary], newest first - see enqueue()
var _running_count := 0 # how many entries are actively running right now
var _timer_tick := 0.0 # throttles the running-entry elapsed-timer repaint to ~1/sec
## Set the instant the app starts closing (see _notification). Once true, _process stops polling
## dispatched runs and nothing is finished: the app's close kills every run with everything it started
## ([Subprocess]), and an entry still saved as running loads as interrupted (_load_existing).
var _closing := false

var _panel: Control
var _list_col: VBoxContainer
var _work: AgentsAtWork             # an entry a role; the Assistant's holds its notes
var _toggle_btn: Button
var _scroll: ScrollContainer
var _pinned: PinnedHead
var _from_end := 0.0                 # how far over its end the list is scrolled
var _staying := false
var _content: Control               # all the panel scrolls
var _told := ""                     # what the corner button says, as it was last told
var _pipe_foot: HBoxContainer       # the open note's Pipeline button, at the panel's foot
var _expanded := false # closed by default - see _build_ui


## A restart requested (the editor's F5, or after a run edits code) but held until every agent has
## returned, so it cannot corrupt another agent's edits. Fired by _maybe_reload when idle.
var _pending_reload: Callable = Callable()


func _ready() -> void:
	add_to_group("assistant") # the mask editor asks us to defer its reload until idle
	layer = 126 # below the feedback console itself (128), above ordinary scene UI
	_resolve_repo_root()
	_ensure_dir()
	_build_ui()
	_load_existing()
	_refresh_list()
	FeedbackFile.feed().written.connect(_on_written)


# A record written by another than the console (an agent's report, [AgentTools]): listed at once, never sent on its own.
func _on_written(index: int, query: String, stem: String) -> void:
	if stem.get_base_dir() != _feedback_dir():
		return
	for e: Variant in _entries:
		if int((e as Dictionary).index) == index:
			return
	enqueue(index, query, stem, false)
	(_entries[0] as Dictionary)["from"] = "agent"
	_refresh_list()


## The real binary for a backend. A GUI launch's path differs from a shell's, so it is resolved through
## [Deps], the same answer the Setup panel reports.
func _bin_for(backend: String) -> String:
	var bin := Backends.dep(backend)
	var path := Deps.resolve(bin)
	return path if not path.is_empty() else bin


## Which CLI an entry belongs to. Recorded at first dispatch and never changed, because a session id
## only means something to the CLI that issued it; an entry saved before backends were recorded was Claude's.
func _backend_of(entry: Dictionary) -> String:
	var b := String(entry.get("backend", ""))
	if Backends.has(b):
		return b
	var chosen := AssistantBackends.choice()
	return chosen if Backends.has(chosen) else Backends.LEGACY


## "" when the CLI this entry runs on is installed, else "<that CLI> is not installed". A follow-up or
## resume is pinned to the CLI that started it, whatever the dropdown says now.
func _missing_cli(entry: Dictionary) -> String:
	var b := _backend_of(entry)
	return "" if AssistantBackends.installed().has(b) else "%s is not installed" % Backends.label(b)


## An agent works in the checkout, never in a copy of it this app may run from ([method Boot.checkout]), and sees the same
## Claude.md and git context as an interactive session.
func _resolve_repo_root() -> void:
	_repo_root = Boot.checkout().simplify_path()


func _ensure_dir() -> void:
	var dir := ProjectSettings.globalize_path(_feedback_dir())
	if not DirAccess.dir_exists_absolute(dir):
		DirAccess.make_dir_recursive_absolute(dir)
	#Kept out of Godot's scan: under res:// an editor scan imports every screenshot as a texture. Nothing
	#loads a note's files as resources; an agent reads them from disk. (Never from a test.)
	var ignore := dir.path_join(".gdignore")
	if _feedback_dir().begins_with("res://") and not FileAccess.file_exists(ignore) \
			and not Settings.is_read_only() and not Settings.is_probe_launch(OS.get_cmdline_args()):
		Files.write_text(ignore, "")


# --- public API ----------------------------------------------------------------

## Called by whoever owns the FeedbackConsole right after it writes feedback/NNNN.json (feedback.gd's
## `submitted` signal). Fires at once only if the console's Ask box was on ([param ask]) and a backend
## is selected; otherwise the entry is listed in the "orphaned" state, with its Send button.
func enqueue(index: int, query: String, stem: String, ask: bool = true) -> void:
	var entry := {
		"index": index, "query": query, "stem": stem,
		"status": "queued", "session_id": "", "response": "", "cost_usd": 0.0,
		"pid": - 1, "out_path": "", "err_path": "", "error_text": "", "expanded": true,
		"pending_prompt": "", "backend": "", "usage": "",
	}
	_entries.push_front(entry)
	if not sends(ask, AssistantBackends.runnable()):
		entry.status = "orphaned"
		_refresh_list()
		return
	_save_entry(entry)
	_refresh_list()
	_pump_queue()


## Whether a submission is dispatched the moment it lands: the Ask box was on and a backend is chosen.
static func sends(ask: bool, backend: String) -> bool:
	return ask and backend != ""


# --- dispatch --------------------------------------------------------------------

## Anything still running or waiting to run: the window in which a restart would clobber an agent's edits.
func is_busy() -> bool:
	if _running_count > 0:
		return true
	for e: Variant in _entries:
		if e.status == "queued":
			return true
	return false


## Defer a restart until every agent has returned. Fires at once if already idle.
func reload_when_idle(cb: Callable) -> void:
	_pending_reload = cb
	if is_busy():
		var me := get_tree().get_first_node_in_group("mask_editor")
		if me != null and me.has_method("_set_status"):
			me.call("_set_status", "⟳  Reload pending - restarting once assistant runs finish (%d active)" % _running_count)
	_maybe_reload()


func _maybe_reload() -> void:
	if not _pending_reload.is_valid() or is_busy():
		return
	#Hold the reload until the feedback console closes, as main.gd's _end_session does.
	var fc := get_tree().get_first_node_in_group("feedback_console")
	if fc != null and is_instance_valid(fc) and fc.call(&"is_open"):
		if not fc.is_connected(&"closed", _maybe_reload):
			fc.connect(&"closed", _maybe_reload, CONNECT_ONE_SHOT)
		return
	var cb := _pending_reload
	_pending_reload = Callable()
	cb.call()


## Newest modification time across ghost's own source (src/ + shaders/, subfolders included). A dispatch
## records it at start (see _dispatch); if it is higher at _finish, that run edited code and the app
## should reload.
func _max_ghost_source_mtime(dirs: Array = ["res://src", "res://shaders"]) -> float:
	var best := 0.0
	for d: Variant in dirs:
		var da := DirAccess.open(d)
		if da == null:
			continue
		for fn in da.get_files():
			if fn.ends_with(".gd") or fn.ends_with(".gdshader") or fn.ends_with(".gdshaderinc"):
				var m := float(FileAccess.get_modified_time(ProjectSettings.globalize_path("%s/%s" % [d, fn])))
				if m > best:
					best = m
		var subs: Array = []
		for sub in da.get_directories():
			subs.append("%s/%s" % [d, sub])
		if not subs.is_empty():
			best = maxf(best, _max_ghost_source_mtime(subs))
	return best


func _pump_queue() -> void:
	if hold:
		return
	for e: Dictionary in _entries.duplicate():
		if e.status == "queued":
			var pending: String = e.get("pending_prompt", "")
			e.pending_prompt = ""
			_dispatch(e, pending if pending != "" else _build_prompt(e))


## `prompt` is the initial dispatch prompt or a typed follow-up; either lands on the same session once
## `entry.session_id` is set, via --resume.
func _dispatch(entry: Dictionary, prompt: String) -> void:
	#Never launch a CLI that is not there: the buttons are grayed without it, so this is the backstop. The
	#entry is parked as a resumable error, picked up by its own button once the CLI is installed.
	var missing := _missing_cli(entry)
	if not missing.is_empty():
		entry.status = "interrupted" if String(entry.session_id) != "" else "orphaned"
		entry.error_text = missing + " - install it, then rescan on the home screen"
		_save_entry(entry)
		_refresh_list()
		return
	entry.code_mtime = _max_ghost_source_mtime() # baseline: detect if THIS run edits code
	_running_count += 1
	entry.status = "running"
	entry.started_at = Time.get_ticks_msec()
	entry.read_offset = 0
	_log(entry).begin()
	entry.log_from = _log(entry).steps.size()
	var base := ProjectSettings.globalize_path(_feedback_dir())
	entry.out_path = "%s/%04d.out.json" % [base, int(entry.index)]
	entry.err_path = "%s/%04d.err.log" % [base, int(entry.index)]
	var prompt_path := "%s/%04d.prompt.txt" % [base, int(entry.index)]
	#A run reads only its own stream: a run the app died under leaves files behind and feedback numbering
	#restarts, so a new run can share their name and this frame's _poll_progress could read the old one.
	_delete_file(entry.out_path)
	_delete_file(entry.err_path)
	#Pinned on first dispatch: a follow-up or resume must reach the same CLI whatever the dropdown says now.
	var backend := _backend_of(entry)
	entry.backend = backend
	var run := _run_for(entry, prompt_path)
	#The run's stdout is a stream of JSON events, one per line: _poll_progress tails it each frame for a
	#live "what's it doing" line; _finish reads the whole thing once the process exits. The prompt reaches
	#the CLI on stdin from a file, never argv or shell source (see AssistantBackends). Bound like every
	#child: the run and whatever it starts end with the app.
	var wrote := Files.write_text(prompt_path, prompt).is_empty()
	var cli := Backends.argv(backend, _bin_for(backend), String(entry.session_id), _repo_root, run)
	if wrote:
		cli.append_array(_note_tools_for(entry, backend))
	entry.pid = Subprocess.start_redirected(cli[0], cli.slice(1), {"cwd": _repo_root,
		"stdin": prompt_path, "out": entry.out_path, "err": entry.err_path, "kept": true}, "assistant") \
		if wrote else -1
	if int(entry.pid) < 0:
		#The launch failed outright. _process only calls _finish() on an actual pid, so without this the
		#entry would sit at "running" and block the queue.
		entry.status = "error"
		entry.error_text = "failed to start the %s subprocess (launch returned %d)" \
			% [Backends.label(backend), int(entry.pid)]
		_running_count -= 1
		_save_entry(entry)
		_refresh_list()
		_pump_queue()
		return
	_save_entry(entry)
	_refresh_list()


## The open note's things, served to a Claude run of [param entry] beside its own tools ([member note_tools], [AgentTools]):
## the arguments that point it at them, [] where no note is open or the CLI is another. Closed as the run ends ([method _finish]).
func _note_tools_for(entry: Dictionary, backend: String) -> PackedStringArray:
	_close_note_tools(entry)
	var tools: Object = note_tools.call() if note_tools.is_valid() and backend == "claude_cli" else null
	if tools == null:
		return PackedStringArray()
	var dir := String(entry.stem).get_base_dir()
	var url := AgentTools.open(dir, tools)
	if url.is_empty():
		return PackedStringArray()
	var cfg := String(entry.stem) + ".mcp.json"
	if not Files.write_text(cfg, JSON.stringify({"mcpServers": {"ghost": {"type": "http", "url": url,
			"timeout": TextGen.Claude.TOOL_TIMEOUT_MS}}}, "\t")).is_empty():
		AgentTools.close(url)
		return PackedStringArray()
	entry["tools_url"] = url
	return PackedStringArray(["--mcp-config", cfg])


func _close_note_tools(entry: Dictionary) -> void:
	if not String(entry.get("tools_url", "")).is_empty():
		AgentTools.close(String(entry["tools_url"]))
		entry["tools_url"] = ""


## What a run of [param entry] takes ([method AssistantBackends.argv]'s `run`), on the CLI pinned to it:
## the picker's model and level while the picker names that CLI, else what the entry last ran on. Grok
## is handed the id a fresh run takes: its opening event has none.
func _run_for(entry: Dictionary, prompt_path: String) -> Dictionary:
	var backend := String(entry.backend)
	var c := NoteAgents.pick("assistant")
	if String(c.get("agent", "")) == backend:
		entry.model = String(c["model"])
		entry.effort = String(c["effort"])
	var run := {"model": String(entry.get("model", "")), "effort": String(entry.get("effort", "")),
		"prompt_path": prompt_path}
	if backend == "grok_cli" and String(entry.session_id).is_empty():
		entry.fresh = Backends.new_session_id()
		run["fresh"] = entry.fresh
	return run


## Points the fresh session at the feedback record and screenshot and lets it read them itself; the
## record carries the full resolved layer stack, markers and playhead. Claude.md is named explicitly so
## the run reads the repo's orientation and its framework contract before it starts on files. A report is
## taken as one instance of a class, fixed where that class is owned, and checked on the real thing before
## the run says it is done. Its words are rules/agents/assistant.md's `dispatch`.
func _build_prompt(entry: Dictionary) -> String:
	return Rules.say("agents/assistant.dispatch", {"report": String(entry.stem).trim_prefix("res://"), # "feedback/0051"
		"note": String(entry.query)})


## WM_CLOSE_REQUEST reaches every node when the main window is asked to close; EXIT_TREE/PREDELETE cover
## programmatic quits. Latching here, before the frame's _process, prevents the ECHILD race (see _closing).
func _notification(what: int) -> void:
	# (the note's Pipeline button outlives this panel)
	if what == NOTIFICATION_PREDELETE and _pipe_foot != null:
		for c in _pipe_foot.get_children():
			_pipe_foot.remove_child(c)
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_EXIT_TREE \
			or what == NOTIFICATION_PREDELETE:
		_closing = true
		#a note's files being deleted are finished, never abandoned half-way
		_reap_deleting(true)


func _process(_dt: float) -> void:
	if _closing:
		return
	if not _deleting.is_empty():
		_reap_deleting()
	_tell_head()
	var any_running := false
	for e: Variant in _entries:
		if e.status == "running" and int(e.pid) >= 0:
			any_running = true
			_poll_progress(e)
			if not Subprocess.alive(int(e.pid)):
				_finish(e)
	#What a run says is brought up to date about once a second, in place.
	if any_running:
		_timer_tick += _dt
		if _timer_tick >= 1.0:
			_timer_tick = 0.0
			_tell_running()


## What each run under way says now, on its own row and on the Assistant's line.
func _tell_running() -> void:
	_refresh_head()
	for e: Dictionary in _entries:
		if String(e.status) != "running" or not is_instance_valid(e.get("_row")):
			continue
		(e._title as Button).text = _title(e)
		(e._title as Button).tooltip_text = _title_tip(e)
		if is_instance_valid(e.get("_view")):
			(e._view as AgentLogView).tell(_log(e), true)


## What [param entry]'s agent has said and done.
static func _log(entry: Dictionary) -> AgentLog:
	if not entry.get("log") is AgentLog:
		entry.log = AgentLog.new()
	return entry.log


## Tails entry.out_path for newly written, complete stream-json lines (a partial trailing line is left
## for the next poll) into the entry's [AgentLog], kept with the entry as soon as something is said.
func _poll_progress(entry: Dictionary) -> void:
	if not FileAccess.file_exists(entry.out_path):
		return
	var since := Backends.lines_since(entry.out_path, int(entry.get("read_offset", 0)))
	entry.read_offset = since.offset
	for raw: Variant in since.lines:
		var line := String(raw).strip_edges()
		if line == "":
			continue
		#(what a tool answered may be a picture's megabytes: that it answered is all there is to know)
		if line.begins_with("{\"type\":\"user\""):
			_log(entry).answered()
			continue
		var evt: Variant = Backends.json_object(line)
		if evt is Dictionary:
			#Persist the session id the instant it first appears (Claude's init event, Codex's thread.started),
			#so a run interrupted by a crash can still be resumed (see _load_existing).
			if String(entry.session_id) == "":
				var sid := Backends.session_of(_backend_of(entry), evt)
				#a run handed its id (Grok) has it once it has said something
				if sid == "" and String((evt as Dictionary).get("type", "")) == "assistant":
					sid = String(entry.get("fresh", ""))
				if sid != "":
					entry.session_id = sid
					_save_entry(entry)
			var said := _log(entry).read(_backend_of(entry), evt)
			if said:
				_save_entry(entry)


## Dig a session id out of a captured output/error blob when the field was never saved (an interrupted run).
func _recover_session_id(text: String, backend: String = Backends.LEGACY) -> String:
	return Backends.recover_session(backend, text)


func _finish(entry: Dictionary) -> void:
	_close_note_tools(entry)
	var backend := _backend_of(entry)
	_poll_progress(entry)
	var out_text := _read_file(entry.out_path)
	var res: Dictionary = Backends.result(backend, Backends.events_in(out_text))
	if bool(res.ok):
		entry.status = "done"
		entry.response = String(res.response)
		if String(res.session) != "":
			entry.session_id = String(res.session)
		entry.cost_usd = float(res.cost_usd)
		entry.usage = String(res.usage)
		entry.error_text = ""
	else:
		var err_text := _read_file(entry.err_path)
		if String(entry.session_id) == "":
			entry.session_id = String(res.session)
		#No clean result, but it may have emitted its first event and so have a session id: then it is
		#resumable, not a dead end.
		if String(entry.session_id) == "":
			entry.session_id = _recover_session_id(out_text + "\n" + err_text, backend)
		if String(entry.session_id) != "":
			entry.status = "interrupted"
			entry.error_text = "did not finish - Resume to continue this session"
			if String(res.error) != "":
				entry.error_text = "%s: %s - Resume to continue this session" \
					% [Backends.label(backend), String(res.error)]
		else:
			entry.status = "error"
			entry.error_text = err_text if err_text != "" else \
				(out_text if out_text != "" else "(no output - the process may have failed to start)")
	_delete_file(entry.out_path)
	_delete_file(entry.err_path)
	_delete_file(String(entry.out_path).replace(".out.json", ".prompt.txt"))
	entry.pid = -1
	_save_entry(entry)
	_refresh_list()
	_running_count -= 1
	_pump_queue()
	#If this run edited ghost's own code, arrange a restart, held by reload_when_idle until other running
	#agents return. Routed through _reload_requested so it also defers to an in-flight export.
	if entry.status == "done" and _max_ghost_source_mtime() > float(entry.get("code_mtime", 0.0)):
		var me := get_tree().get_first_node_in_group("mask_editor")
		if me != null and me.has_method("_reload_requested"):
			reload_when_idle(Callable(me, "_reload_requested"))
	_maybe_reload()


func _read_file(path: String) -> String:
	if path == "" or not FileAccess.file_exists(path):
		return ""
	var fa := FileAccess.open(path, FileAccess.READ)
	if fa == null:
		return ""
	var s := fa.get_as_text()
	fa.close()
	return s


func _delete_file(path: String) -> void:
	if path != "" and FileAccess.file_exists(path):
		Files.remove(path)


# --- a fresh Ghost Notes taking this one's place ([Successor]) -------------------

## Whether every run goes on where this app closes for a fresh one ([method hand_on]): none is waiting to start.
func can_hand() -> bool:
	return not hold and _entries.all(func(e: Dictionary) -> bool:
		return String(e.status) != "queued" and (String(e.status) != "running" or Subprocess.can_hand(int(e.pid))))


## Every run given to process [param to], going on as this app closes, and the panel as it stands: what [method take_on] takes.
## Nothing here watches or saves a run from now on.
func hand_on(to: int) -> Dictionary:
	var runs: Array = []
	var open: Array = []
	var drafts := {}
	for e: Dictionary in _entries.duplicate():
		if String(e.status) == "running" and not Subprocess.alive(int(e.pid)):
			_finish(e)
		if bool(e.get("expanded", false)):
			open.append(int(e.index))
		for k: String in ["draft_followup", "draft_resume"]:
			if not String(e.get(k, "")).is_empty():
				drafts["%d %s" % [int(e.index), k]] = String(e[k])
		if String(e.status) != "running":
			continue
		var word := Subprocess.hand(int(e.pid), to)
		if not word.is_empty():
			runs.append({"index": int(e.index), "pid": int(e.pid), "word": word, "out": e.out_path, "err": e.err_path,
				"for": Time.get_ticks_msec() - int(e.started_at), "said": int(e.get("log_from", 0)),
					"code": float(e.get("code_mtime", 0.0))})
	_closing = true
	return {"runs": runs, "open": open, "drafts": drafts, "shown": _expanded, "roles": _work.held}


## What the app before this one handed over ([method hand_on]): its runs watched here from where they are, the notes read again
## (one may have come since this app began), the panel as it stood.
func take_on(told: Dictionary) -> void:
	_load_existing()
	var by := {}
	for e: Dictionary in _entries:
		by[int(e.index)] = e
	for r: Dictionary in told.get("runs", []):
		var e: Dictionary = by.get(int(r["index"]), {})
		if e.is_empty() or not Subprocess.adopt(int(r["pid"]), String(r["word"]), "assistant"):
			continue
		e.merge({"status": "running", "error_text": "", "pid": int(r["pid"]), "out_path": String(r["out"]),
			"err_path": String(r["err"]), "read_offset": 0, "started_at": Time.get_ticks_msec() - int(r["for"]),
			"code_mtime": float(r["code"])}, true)
		#its stream is read again from its start, so what it said so far is
		e.log_from = int(r.get("said", 0))
		_log(e).steps.resize(mini(int(e.log_from), _log(e).steps.size()))
		_log(e).begin()
		_running_count += 1
		_save_entry(e)
	for i: Variant in told.get("open", []):
		if by.has(int(i)):
			(by[int(i)] as Dictionary).expanded = true
	var drafts: Dictionary = told.get("drafts", {})
	for k: String in drafts:
		var e: Dictionary = by.get(int(k.get_slice(" ", 0)), {})
		if not e.is_empty():
			e[k.get_slice(" ", 1)] = String(drafts[k])
	var roles: Dictionary = told.get("roles", {})
	for role: String in roles:
		if NoteAgents.ROLES.has(role):
			_work.open(role, bool(roles[role]))
	if bool(told.get("shown", false)):
		_set_expanded(true)
	else:
		_refresh_list()


# --- persistence -------------------------------------------------------------

func _save_entry(entry: Dictionary) -> void:
	var path := "%s.assistant.json" % ProjectSettings.globalize_path(String(entry.stem))
	var data := {
		"index": entry.index, "query": entry.query, "status": entry.status,
		"session_id": entry.session_id, "response": entry.response,
		"cost_usd": entry.cost_usd, "error_text": entry.get("error_text", ""),
		"backend": entry.get("backend", ""), "usage": entry.get("usage", ""),
		"model": entry.get("model", ""), "effort": entry.get("effort", ""), "from": entry.get("from", ""),
		"log": _log(entry).told(),
		"tally": _log(entry).tally.told(),
	}
	Files.write_text(path, JSON.stringify(data, "\t"))


## Conversations from a prior run of the app, rebuilt from the persisted summaries (see _save_entry). A
## run still queued or running when the app closed died with the editor, so it is surfaced as an error
## (or as resumable, see below).
func _load_existing() -> void:
	var dir := DirAccess.open(_feedback_dir())
	if dir == null:
		return
	var loaded := []
	var has_record := {} # feedback index -> true, for every entry ALREADY reconciled below
	for fn in dir.get_files():
		if not fn.ends_with(".assistant.json"):
			continue
		var fa := FileAccess.open("%s/%s" % [_feedback_dir(), fn], FileAccess.READ)
		if fa == null:
			continue
		var data: Variant = JSON.parse_string(fa.get_as_text())
		fa.close()
		if not (data is Dictionary):
			continue
		var idx := int((data as Dictionary).get("index", 0))
		var status := str((data as Dictionary).get("status", "error"))
		var error_text := str((data as Dictionary).get("error_text", ""))
		var sid := str((data as Dictionary).get("session_id", ""))
		#No key = saved before backends were recorded, which means Claude.
		var backend := str((data as Dictionary).get("backend", ""))
		if not Backends.has(backend):
			backend = Backends.LEGACY
		if sid == "":
			sid = _recover_session_id(error_text, backend) # older logs stashed the init event in error_text
		#A run that was mid-flight when the editor closed (or errored without a clean result) is resumable if
		#its session id is known: continue it via --resume. Only an unidentifiable run is a dead "error".
		if status == "running" or status == "queued" or (status == "error" and sid != ""):
			if sid != "":
				status = "interrupted"
				error_text = "did not finish before the editor closed - Resume to continue this session"
			else:
				status = "error"
				error_text = "interrupted - the editor closed before this run could be identified"
		loaded.append({
			"index": idx, "query": str((data as Dictionary).get("query", "")), "stem": "%s/%04d" % [_feedback_dir(), idx],
			"status": status, "session_id": sid,
			"response": str((data as Dictionary).get("response", "")),
				"cost_usd": float((data as Dictionary).get("cost_usd", 0.0)),
			"pid": - 1, "out_path": "", "err_path": "", "error_text": error_text, "expanded": false,
			"pending_prompt": "", "backend": backend, "usage": str((data as Dictionary).get("usage", "")),
			"model": str((data as Dictionary).get("model", "")), "effort": str((data as Dictionary).get("effort", "")),
			"from": str((data as Dictionary).get("from", "")), "log": AgentLog.of((data as Dictionary).get("log")),
		})
		(loaded[-1]["log"] as AgentLog).tally = AgentTally.of((data as Dictionary).get("tally"))
		has_record[idx] = true
	#Orphaned feedback: a NNNN.json with no matching NNNN.assistant.json (submitted while the picker was
	#Off). Listed, never auto-dispatched, so turning the assistant on cannot fire a permission-bypassed
	#run against ancient feedback; each needs its own click (the "orphaned" status in _build_body).
	for fn in dir.get_files():
		if not fn.ends_with(".json") or fn.ends_with(".assistant.json"):
			continue
		var stem_name := fn.get_basename()
		if not stem_name.is_valid_int():
			continue
		var idx := int(stem_name)
		if has_record.has(idx):
			continue
		var fa := FileAccess.open("%s/%s" % [_feedback_dir(), fn], FileAccess.READ)
		if fa == null:
			continue
		var data: Variant = JSON.parse_string(fa.get_as_text())
		fa.close()
		var query := String((data as Dictionary).get("query", "")) if data is Dictionary else ""
		if query == "":
			continue
		loaded.append({
			"index": idx, "query": query, "stem": "%s/%04d" % [_feedback_dir(), idx],
			"status": "orphaned", "session_id": "", "response": "", "cost_usd": 0.0,
			"pid": - 1, "out_path": "", "err_path": "", "error_text": "", "expanded": false,
			"pending_prompt": "", "backend": "", "usage": "", "from": str((data as Dictionary).get("from", "")),
		})
	loaded.sort_custom(func(a: Variant, b: Variant) -> Variant: return int(a.index) > int(b.index))
	_entries = loaded
	_refresh_list()


# --- deleting -------------------------------------------------------------------
# Rows are built only while the panel is open, a removed note leaves the list at once, and its files
# are deleted on a worker (the list rebuild and symbol-font search were the cost, not the disk).

## The deleting under way: WorkerThreadPool task ids, each waited for once done (_process) or as the app closes.
var _deleting: Array = []


## The files of [param entry], absolute: its record and screenshot (and the screenshot's import file),
## its conversation, and a run's stream, error log and prompt - by its number, since an entry loaded
## from an earlier session knows no paths of its own.
func _files_of(entry: Dictionary) -> PackedStringArray:
	var g := ProjectSettings.globalize_path(String(entry.stem))
	var out := PackedStringArray()
	for ext: Variant in [".assistant.json", ".json", ".png", ".png.import", ".out.json", ".err.log", ".prompt.txt"]:
		out.append(g + ext)
	out.append_array(FeedbackFile.pictures_of(g))
	return out


## Delete [param paths] on a worker: what is listed has already left the list.
func _remove_away(paths: PackedStringArray) -> void:
	if not paths.is_empty():
		_deleting.append(WorkerThreadPool.add_task(_remove.bind(paths), false, "feedback delete"))


static func _remove(paths: PackedStringArray) -> void:
	for p in paths:
		if FileAccess.file_exists(p):
			Files.remove(p)


## Every task id whose deleting is done, let go of. With [param all], wait for the rest (the app closing).
func _reap_deleting(all := false) -> void:
	for id: Variant in _deleting.duplicate():
		if all or WorkerThreadPool.is_task_completed(int(id)):
			WorkerThreadPool.wait_for_task_completion(int(id))
			_deleting.erase(id)


func _delete_entry(entry: Dictionary) -> void:
	if entry.status == "running" and int(entry.pid) >= 0:
		Subprocess.stop(int(entry.pid))
	_entries.erase(entry)
	_remove_away(_files_of(entry))
	if entry.status == "running":
		_running_count -= 1
		_pump_queue()
	#Its row alone goes: rebuilding the other rows is what a delete would otherwise cost.
	var row: Variant = entry.get("_row")
	if _expanded and is_instance_valid(row):
		(row as Control).queue_free()
		_refresh_head()
		call_deferred("_resize_panel")
	else:
		_refresh_list()


## A note an agent is working on or waiting to: never taken by a bulk delete.
static func _at_work(entry: Dictionary) -> bool:
	return String(entry.status) == "running" or String(entry.status) == "queued"


# --- UI ------------------------------------------------------------------------

const _TOGGLE_SIZE := Shell.ROW_BUTTON
const _TOGGLE_GAP := 4.0 # between the toggle button and the panel above it
const _PANEL_TOP_MARGIN := 28.0 # never crowd closer to the viewport top than this, even when full of entries
## See Chrome.bottom_inset.
var _bottom_inset := 0.0

func _build_ui() -> void:
	#Closed by default: the toggle in the bottom-right corner is the whole UI until clicked; the panel
	#exists on screen only while expanded.
	_toggle_btn = Button.new()
	_toggle_btn.text = HEAD
	_toggle_btn.tooltip_text = "Making and agents"
	_toggle_btn.focus_mode = Control.FOCUS_NONE
	_toggle_btn.custom_minimum_size = Vector2(_TOGGLE_SIZE, _TOGGLE_SIZE)
	_toggle_btn.pressed.connect(func() -> void:
		_set_expanded(not _expanded))
	#The row's, when this is the Chrome's own Assistant (Chrome.row_button); a --mask-edit Masking session
	#has no Chrome and keeps its own, at the old slot.
	var ch := Chrome.of(self)
	if ch != null and get_parent() == ch:
		#Above the home screen (200), like the row, so the panel and its picker can be seen and clicked. The
		#feedback console closes it when it opens (Chrome.panel_opened).
		layer = Shell.ROW_LAYER - 1
		ch.row_button(&"assistant", _toggle_btn)
		ch.register_panel(&"assistant", func() -> void:
			_expanded = false
			_refresh_list())
	else:
		Shell.in_corner(_toggle_btn)
		add_child(_toggle_btn)

	_panel = Control.new()
	#BOTTOM_RIGHT (not RIGHT_WIDE) so the panel stands above the toggle and grows upward:
	#offset_top and offset_bottom are both measured from the viewport's bottom edge (see _resize_panel).
	_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_panel.offset_right = -Shell.ROW_MARGIN
	_panel.offset_left = -Shell.ROW_MARGIN - PANEL_W
	_panel.offset_bottom = -Shell.ROW_TOP - _TOGGLE_GAP # above the toggle, not overlapping it
	_panel.offset_top = _panel.offset_bottom # sized properly on the first _resize_panel() call
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.visible = false
	add_child(_panel)

	var inside := Control.new()
	inside.set_anchors_preset(Control.PRESET_FULL_RECT)
	inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(inside)
	var scroll := ScrollContainer.new()
	_scroll = scroll
	var bar := scroll.get_v_scroll_bar()
	bar.changed.connect(_stay)
	bar.value_changed.connect(func(v: float) -> void:
		if not _staying:
			_from_end = maxf(bar.max_value - bar.page - v, 0.0))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	inside.add_child(scroll)
	var frames := ScrollFrames.new(scroll)
	frames.parts = func() -> Array:
		return AgentsAtWork.roles().keys().map(func(role: String) -> Control: return _work.card(role))
	inside.add_child(frames)
	_pinned = PinnedHead.new(scroll)
	_pinned.heads = _heads
	inside.add_child(_pinned)
	var over := PinnedHead.new(scroll)
	over.top = true
	over.over_view = true
	over.heads = _heads
	inside.add_child(over)
	Accessibility.place(_panel, inside)
	var col := Controls.column(6)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(col)


	_work = AgentsAtWork.new(["assistant"])
	col.add_child(_work)
	#the fan of those at rest is the panel's foot, under what scrolls and always in sight
	_work.fan.reparent(inside, false)
	inside.move_child(_work.fan, 0)
	_work.fan.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_work.fan.minimum_size_changed.connect(_resize_panel)
	_pipe_foot = HBoxContainer.new()
	# (from the edge the entries stand on, as they do)
	_pipe_foot.alignment = BoxContainer.ALIGNMENT_BEGIN
	_pipe_foot.visible = false
	inside.add_child(_pipe_foot)
	_pipe_foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_pipe_foot.minimum_size_changed.connect(_resize_panel)
	#Godot lays out no invisible control, and an autowrapped label mid-reflow reports an inflated minimum height:
	#recomputing whenever the minimum size actually changes converges on the true content height.
	col.minimum_size_changed.connect(_resize_panel)
	_content = col

	var own := _work.card("assistant")
	_build_backend_pick(own.options)
	_list_col = Controls.column(4)
	_list_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#the notes end at the card's name, with nothing between: who runs them is said over the oldest
	own.options.add_child(_list_col)
	own.open = true
	_work.held["assistant"] = true
	_work.toggled.connect(func(role: String, on: bool) -> void:
		if role == "assistant":
			_refresh_list()
		else:
			_resize_panel.call_deferred()
		if on:
			_bring_in(_work.card(role)))


func _refresh_list() -> void:
	_refresh_head()
	for c in _list_col.get_children():
		c.queue_free()
	#Rows only while the panel is open: building every row at startup and each second a run was under way
	#was most of what the panel cost.
	if not _expanded or not _work.card("assistant").open:
		return
	# (the newest at the foot, nearest its name)
	for e: Variant in _entries:
		var row := _build_row(e)
		e._row = row
		_list_col.add_child(row)
		_list_col.move_child(row, 0)
	#Deferred: new rows have no layout pass yet, so autowrapped labels report no accurate minimum height.
	call_deferred("_resize_panel")


## What the panel says above its list - the header, the badge - with no row built.
func _refresh_head() -> void:
	var running := 0
	var queued := 0
	for e: Variant in _entries:
		if e.status == "running":
			running += 1
		elif e.status == "queued":
			queued += 1
	_tell_own(running, queued)
	_tell_head()
	_panel.visible = _expanded


## The Assistant's own entry: what it is at, or what was left for it last.
func _tell_own(running: int, queued: int) -> void:
	var own := _work.card("assistant")
	var line := "Nothing yet: a note left with ` comes here"
	var how := ""
	if running + queued > 0:
		how = "running" if running > 0 else "queued"
		var at: Array = _entries.filter(func(e: Dictionary) -> bool: return String(e.status) == how)
		line = _preview(at[0])
		if running > 0:
			line = _log(at[0]).latest() if not _log(at[0]).latest().is_empty() else line
	elif not _entries.is_empty():
		var last: Dictionary = _entries[0]
		how = {"done": "done", "orphaned": "", "interrupted": "queued"}.get(String(last.status), "failed")
		line = _preview(last)
	# (open, its notes are there to see: its name stands alone, but for why none would be run)
	if own.open and not _entries.is_empty():
		line = _backend_row.text if not AssistantBackends.gap().is_empty() else ""
	_work.tell("assistant", how, line)
	own.set_tip(_backend_row.tooltip_text)
	own.line_label.tooltip_text = ""


static func _preview(entry: Dictionary) -> String:
	var t := String(entry.query).replace("\n", " ").strip_edges()
	return t if t.length() <= 90 else t.left(90).strip_edges() + "…"


## Where the note's making stands, on the corner button, wherever the person is: in its color (at work, failed, something to
## make), with how many are at work, and in words on hover; and the Pipeline's button at the panel's foot ([OpenPipeline]).
func _tell_head() -> void:
	var at := AgentJobs.busy()
	for e: Variant in _entries:
		if _at_work(e):
			at += 1
	var p := OpenPipeline.card
	_hold_bar(p)
	var now: PipelineState = p.get("state") if p != null else null
	var key := now.key if now != null else "idle"
	var said := "%s|%d|%s" % [key, at, now.said() if now != null else ""]
	if said == _told:
		return
	_told = said
	_toggle_btn.text = HEAD + (" %d" % at if at > 0 else "")
	_toggle_btn.add_theme_color_override("font_color", HEAD_COLORS.get(key, Color.WHITE))
	_toggle_btn.tooltip_text = "Making and agents" + ("\n" + now.said() if now != null else "") \
		+ ("\n%d at work" % at if at > 0 else "")


# The open note's Pipeline button at the panel's foot, once each note.
func _hold_bar(p: Control) -> void:
	var bar: HBoxContainer = p.call(&"bar") if p != null else null
	if bar != null and bar.get_parent() != _pipe_foot:
		if bar.get_parent() != null:
			bar.get_parent().remove_child(bar)
		_pipe_foot.add_child(bar)
	var shown := _pipe_foot.get_child_count() > 0
	if _pipe_foot.visible != shown:
		_pipe_foot.visible = shown
		_resize_panel.call_deferred()


# The list runs upward, so it is held by its end: what grows or comes pushes the rest up, and what is looked at stays.
func _stay() -> void:
	var bar := _scroll.get_v_scroll_bar()
	_staying = true
	bar.value = bar.max_value - bar.page - _from_end
	_staying = false


# What the list is scrolled through: the cards that are out, and the note open on the Assistant's.
func _heads() -> Array:
	var out: Array = []
	for role: String in AgentsAtWork.roles():
		var c := _work.card(role)
		if _work.is_ancestor_of(c) and not _work.fan.is_ancestor_of(c):
			out.append({"part": c, "name": c.name_label.text, "color": c.name_label.get_theme_color("font_color")})
			if role == "assistant":
				for e: Dictionary in _entries:
					if bool(e.expanded) and is_instance_valid(e.get("_row")) and is_instance_valid(e.get("_title")):
						out.append({"part": e._row, "name": _title(e), "color": _title_color(e.status)})
	return out


## How long what was just opened is followed as it takes its room (seconds), and how quickly the list goes to it, per second.
const _FOLLOWS := 0.8
const _GLIDES := 14.0


## Brings [param part], just opened in the list, into view whole, or its foot where it is taller than the panel: as what it opens
## to is laid out, the panel grows for it or the list goes to it. A wheel or a drag meanwhile is the person's, and ends it.
func _bring_in(part: Control) -> void:
	var t := 0.0
	var last := -1.0
	while t < _FOLLOWS:
		await get_tree().process_frame
		if not is_instance_valid(part) or not part.is_visible_in_tree():
			return
		var dt := get_process_delta_time()
		t += dt
		_resize_panel()
		var at := _scroll.get_v_scroll_bar().value
		if last >= 0.0 and absf(at - last) > 1.0 and at < _scroll.get_v_scroll_bar().max_value - _scroll.size.y - 1.0:
			return
		var y := part.global_position.y - _scroll.global_position.y
		var by := 0.0
		var under := y + part.size.y - _scroll.size.y + _pinned.room(part)
		if under > 0.0 or part.size.y >= _scroll.size.y:
			by = under
		elif y < 0.0:
			by = maxf(y, under)
		_scroll.get_v_scroll_bar().value = at + by * (1.0 if t >= _FOLLOWS else 1.0 - exp(-_GLIDES * dt))
		last = _scroll.get_v_scroll_bar().value


## Keeps the panel sized to its content (small by default, above the toggle): it grows upward, capped at
## _PANEL_TOP_MARGIN from the top of the screen, beyond which the panel's own ScrollContainer takes over.
func _resize_panel() -> void:
	if not is_instance_valid(_panel):
		return
	var offset_bottom := -Shell.ROW_TOP - _TOGGLE_GAP - _bottom_inset
	_panel.offset_bottom = offset_bottom
	var viewport_h := get_viewport().get_visible_rect().size.y
	var max_h: float = max(viewport_h + offset_bottom - _PANEL_TOP_MARGIN, 0.0)
	var wide := minf(PANEL_W, get_viewport().get_visible_rect().size.x - Shell.ROW_MARGIN * 2.0)
	_panel.offset_left = _panel.offset_right - wide
	var strip := _pipe_foot.get_combined_minimum_size().y + 4.0 if _pipe_foot.visible else 0.0
	_pipe_foot.offset_top = -strip
	_work.fan.offset_bottom = -strip
	var foot := _work.fan.get_combined_minimum_size().y + strip
	_work.fan.offset_top = -foot
	_scroll.offset_bottom = -foot
	# (more than fits: the list shrinks under a band kept at its top, where the name of a card scrolled past stands)
	var tall := _content.get_combined_minimum_size().y + foot
	var band := PinnedHead.BAND if tall > max_h else 0.0
	_scroll.offset_top = band
	_panel.offset_top = offset_bottom - clampf(tall + band, 0.0, max_h)


## Neon accent per status, distinct from the near-white body text and from each other, so a title reads
## at a glance even collapsed.
func _title_color(status: String) -> Color:
	match status:
		"running": return Color(0.3, 1.0, 0.85, 0.95) # cyan - alive right now
		"done": return Color(0.55, 1.0, 0.45, 0.95) # green - finished clean
		"interrupted": return Color(1.0, 0.75, 0.25, 0.95) # amber - paused, resumable
		"queued": return Color(0.7, 0.55, 1.0, 0.9) # violet - waiting
		"orphaned": return Color(0.55, 0.6, 0.7, 0.85) # dim - nothing happening yet
		_: return Color(1.0, 0.35, 0.55, 0.95) # pink - error


func _build_row(entry: Dictionary) -> Control:
	var row := PanelContainer.new()
	var col := Controls.column(4)
	row.add_child(col)

	var head := HBoxContainer.new()
	col.add_child(head)

	var toggle := Button.new()
	toggle.flat = true
	toggle.focus_mode = Control.FOCUS_NONE
	# (the ✕ at the end of the title's line, on the side the panel reads to: the color says how it stands)
	var del := Controls.button("✕", "Delete this feedback + conversation", func() -> void: _delete_entry(entry))
	del.custom_minimum_size = Vector2(28, 0) # guaranteed footprint regardless of the toggle's width
	head.add_child(del)
	toggle.text = _title(entry)
	entry._title = toggle
	toggle.tooltip_text = _title_tip(entry)
	# (white: how it stands is said by its status line, open)
	toggle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toggle.alignment = HORIZONTAL_ALIGNMENT_LEFT
	#clip_text, or the button's minimum width fits its full text, exceeds the panel's width and pushes the
	#delete button out of the row. SIZE_EXPAND_FILL takes whatever is left after `del` claims its width.
	toggle.clip_text = true
	toggle.pressed.connect(func() -> void:
		# (one at a time: the list is a list, and one of it is read)
		var on := not bool(entry.expanded)
		for e: Dictionary in _entries:
			e.expanded = false
		entry.expanded = on
		_refresh_list()
		if entry.expanded:
			_bring_in(entry["_row"]))
	head.add_child(toggle)
	if String(entry.status) == "running":
		var halt := Controls.button("⏸", "Interrupt: halt this run now, so you can add context and resume it",
			func() -> void: _interrupt_entry(entry))
		head.add_child(halt)
		head.move_child(halt, 1)
	elif String(entry.status) != "queued":
		# (where a running row's ⏸ stands: ✓ finished, ⚠ stopped before it finished)
		var done := String(entry.status) == "done"
		var waits := String(needs_of(String(entry.get("response", "")))[1]) if done else ""
		var mark := Controls.label("?" if not waits.is_empty() else "✓" if done else "⚠", 16)
		mark.add_theme_color_override("font_color", NEEDS_COLOR if not waits.is_empty()
			else _title_color("done" if done else "interrupted"))
		mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mark.custom_minimum_size.x = 28
		mark.tooltip_text = ("Finished, and needs you: " + waits) if not waits.is_empty() \
			else "Finished" if done else "Stopped before it finished"
		mark.mouse_filter = Control.MOUSE_FILTER_PASS
		head.add_child(mark)
		head.move_child(mark, 1)

	entry._view = null
	if entry.expanded:
		col.add_child(_build_body(entry))
		col.move_child(head, -1)
	return row


## What [param entry] is called on its row: one line, closed or open.
func _title(entry: Dictionary) -> String:
	var preview: String = String(entry.query)
	if preview.length() > 40:
		preview = preview.substr(0, 40) + "…"
	return "%s%s" % ["agent: " if String(entry.get("from", "")) == "agent" else "", preview]


## The whole note, and how long it has been at work.
static func _title_tip(entry: Dictionary) -> String:
	var out := PackedStringArray([String(entry.query)])
	if String(entry.get("from", "")) == "agent":
		out.append("Reported by an agent about what its tools could not do. Send hands it to the Assistant.")
	if String(entry.status) == "running":
		out.append(_time_of(entry))
	return "\n\n".join(out)


static func _time_of(entry: Dictionary) -> String:
	return "At work for " + Clock.text((Time.get_ticks_msec() - int(entry.get("started_at", Time.get_ticks_msec()))) / 1000.0)


## The last [param most] things [param entry]'s agent said and did, over its title.
func _add_log(body: Control, entry: Dictionary, most := AgentLogView.SHOWN) -> void:
	var view := AgentLogView.new(most)
	view.tell(_log(entry), String(entry.status) == "running")
	if view.shown().is_empty():
		view.free()
		return
	entry._view = view
	body.add_child(view)


func _build_body(entry: Dictionary) -> Control:
	var body := Controls.column(4)

	match String(entry.status):
		"orphaned":
			if AssistantBackends.runnable() != "":
				body.add_child(_dim_label("not sent automatically"))
				body.add_child(_build_send_row(entry))
			else:
				body.add_child(_dim_label("not sent - %s" % AssistantBackends.gap()))
		"queued":
			_add_log(body, entry)
			body.add_child(_dim_label("queued - waiting for the current run to finish"))
		"interrupted":
			_add_log(body, entry)
			body.add_child(_dim_label(String(entry.error_text)))
			body.add_child(_build_resume_row(entry))
		"running":
			_add_log(body, entry)
		"done":
			var read := needs_of(String(entry.response))
			if not String(read[1]).is_empty():
				body.add_child(_needs_box(String(read[1])))
			var resp := _reply_box(String(read[0]))
			body.add_child(resp)
			#Claude reports dollars; Codex reports tokens and no price. An entry saved before `usage` existed
			#still has its dollar figure.
			var usage := String(entry.get("usage", ""))
			if usage.is_empty():
				usage = "$%.3f" % float(entry.cost_usd)
			var ran := PackedStringArray([Backends.label(_backend_of(entry))])
			for k: Variant in ["model", "effort"]:
				if not String(entry.get(k, "")).is_empty():
					ran.append(String(entry[k]))
			resp.tooltip_text = "%s · %s" % [", ".join(ran), usage]
			body.add_child(_build_followup_row(entry))
		_:
			var err := FoldedWords.new(String(entry.error_text), 8)
			err.add_theme_color_override("font_color", Color(1.0, 0.6, 0.55, 0.9))
			_add_log(body, entry)
			body.add_child(err)
	return body


## [param response] read for what it waits on: `[words, needs]` - its words without a last line `NEEDS YOU: ...`, and that
## line's ask ("" where it waits on nobody; rules/agents/assistant.md asks for it).
static func needs_of(response: String) -> Array:
	var lines := response.strip_edges().split("\n")
	var last := lines[lines.size() - 1].strip_edges() if not lines.is_empty() else ""
	if not last.to_upper().begins_with(NEEDS):
		return [response.strip_edges(), ""]
	lines.remove_at(lines.size() - 1)
	return ["\n".join(lines).strip_edges(), last.substr(NEEDS.length()).strip_edges()]


func _dim_label(text: String) -> Label:
	var l := Controls.label(text)
	#These carry long status strings; without wrapping each reports its full one-line width as a minimum and
	#pushes the panel off the screen edge. WORD_SMART also breaks over-long tokens (paths).
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_color", Color(0.6, 0.68, 0.8, 0.8))
	return l


## An orphaned entry moves only once this button is pressed (see _load_existing).
func _build_send_row(entry: Dictionary) -> Control:
	var send := Button.new()
	#Not yet dispatched, so it goes wherever the dropdown points now.
	send.text = "Send to %s" % Backends.label(_backend_of(entry))
	send.focus_mode = Control.FOCUS_NONE
	send.pressed.connect(func() -> void:
		entry.status = "queued"
		_save_entry(entry)
		_refresh_list()
		_pump_queue())
	return send


## What a finished run waits on the person for, framed in its color above its answer.
func _needs_box(ask: String) -> Control:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", Controls.box(Color(NEEDS_COLOR, 0.12), 4, Color(NEEDS_COLOR, 0.8), 1))
	var l := Controls.label("Needs you: " + ask)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.add_theme_color_override("font_color", NEEDS_COLOR)
	box.add_child(l)
	return box


## A run's answer as a page: its Markdown drawn, left to right, in a box of its own inside the entry.
func _reply_box(words: String) -> Control:
	var box := PanelContainer.new()
	var st := Controls.box(Color(0.0, 0.0, 0.0, 0.22), 4)
	st.set_content_margin_all(8)
	box.add_theme_stylebox_override("panel", st)
	var l := RichTextLabel.new()
	l.bbcode_enabled = true
	l.fit_content = true
	l.scroll_active = false
	l.selection_enabled = true
	l.context_menu_enabled = true
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# (a page reads from its left whichever side the panel stands on)
	l.layout_direction = Control.LAYOUT_DIRECTION_LTR
	l.add_theme_font_size_override("normal_font_size", 14)
	l.add_theme_font_size_override("bold_font_size", 14)
	l.add_theme_font_size_override("mono_font_size", 13)
	l.text = TextRefine.markdown(words)
	box.add_child(l)
	return box


## A completed conversation stays resumable: the follow-up is sent via --resume against entry.session_id
## (see _dispatch).
func _build_followup_row(entry: Dictionary) -> Control:
	var row := Controls.column(4)
	var edit := GrowingText.new(2, 10)
	edit.placeholder_text = "Answer, or ask for more..."
	edit.tooltip_text = "Shift+Enter sends; Enter starts a new line."
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.layout_direction = Control.LAYOUT_DIRECTION_LTR
	#_refresh_list() rebuilds every row when any entry's status changes; the draft is stashed on the entry
	#so that rebuild does not wipe what someone is typing.
	edit.text = String(entry.get("draft_followup", ""))
	edit.text_changed.connect(func() -> void: entry.draft_followup = edit.text)
	row.add_child(edit)
	var send := Controls.button("Send")
	send.size_flags_horizontal = Control.SIZE_SHRINK_END
	var missing := _missing_cli(entry)
	send.disabled = not missing.is_empty()
	if not missing.is_empty():
		send.tooltip_text = missing + " - a follow-up continues that CLI's own session"
	#The same queue as a fresh submission (enqueue/_pump_queue), which starts it at once.
	send.pressed.connect(func() -> void:
		var text := edit.text.strip_edges()
		if text.is_empty():
			return
		entry.status = "queued"
		entry.response = ""
		entry.pending_prompt = text
		_log(entry).ask(text)
		entry.draft_followup = ""
		_entries.erase(entry)
		_entries.push_front(entry)
		_save_entry(entry)
		_refresh_list()
		_pump_queue())
	#emitting `pressed` by hand bypasses `disabled`, so Shift+Enter asks it too
	edit.sent.connect(func() -> void:
		if not send.disabled:
			send.pressed.emit())
	row.add_child(send)
	return row


## Halts a live run without discarding it (unlike _delete_entry, which also wipes the feedback record).
## Kills the run and what it started; _finish then turns a run with a known session_id into "interrupted", the state
## _build_resume_row continues via --resume. The id is captured by _poll_progress at the first event.
func _interrupt_entry(entry: Dictionary) -> void:
	if entry.status != "running" or int(entry.pid) < 0:
		return
	Subprocess.stop(int(entry.pid))


## Resume an interrupted run: re-queue it against its saved session_id so --resume picks up the same
## session (see _dispatch). An optional typed note is folded into the resume prompt (rules/agents/assistant.md's `resume`);
## blank falls back to the plain "pick up where you left off" prompt.
func _build_resume_row(entry: Dictionary) -> Control:
	var col := Controls.column(4)

	var row := HBoxContainer.new()
	var edit := LineEdit.new()
	edit.placeholder_text = "extra context for the resume (optional)..."
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#Draft stash, as in _build_followup_row.
	edit.text = String(entry.get("draft_resume", ""))
	edit.text_changed.connect(func(t: Variant) -> void: entry.draft_resume = t)
	row.add_child(edit)

	var resume := Button.new()
	resume.text = "↻  Resume"
	resume.focus_mode = Control.FOCUS_NONE
	resume.tooltip_text = "Continue the same %s session (%s) where it left off" \
		% [Backends.label(_backend_of(entry)), String(entry.session_id)]
	var missing := _missing_cli(entry)
	resume.disabled = not missing.is_empty()
	if not missing.is_empty():
		resume.tooltip_text = missing + " - a resume continues that CLI's own session"
	var do_resume := func() -> void:
		var prompt := Rules.say("agents/assistant.resume", {"extra": edit.text.strip_edges()})
		entry.status = "queued"
		entry.response = ""
		entry.error_text = ""
		entry.pending_prompt = prompt
		_log(entry).ask(edit.text)
		entry.draft_resume = ""
		_entries.erase(entry)
		_entries.push_front(entry)
		_save_entry(entry)
		_refresh_list()
		_pump_queue()
	resume.pressed.connect(do_resume)
	edit.text_submitted.connect(func(_t: Variant) -> void:
		if not resume.disabled:
			do_resume.call())
	row.add_child(resume)

	col.add_child(row)
	return col


## Lift the toggle - and the panel above it - clear of whatever the mode has put along the bottom of the
## frame. See Chrome.bottom_inset.
func set_bottom_inset(v: float) -> void:
	_bottom_inset = v
	if _toggle_btn != null and _toggle_btn.get_parent() == self:      # in the row, the row moves it
		Shell.on_floor(_toggle_btn, v)
	_resize_panel()


## Open or close the panel - one panel above the row at a time (Chrome.panel_opened).
func _set_expanded(on: bool) -> void:
	_expanded = on
	var ch := Chrome.of(self)
	if ch != null and get_parent() == ch:
		if on:
			ch.panel_opened(&"assistant")
		else:
			ch.panel_closed(&"assistant")
	_refresh_list()


# --- which assistant runs ----------------------------------------------------------------------

const ASSIST_TIP := "Feedback left with ` gets handed to the assistant, one-shot, the moment you submit it."
const INSTALL_HINT := ("Install one or several of them, then press rescan in the Setup panel "
	+ "(⚙). Click an agent's row there for the command that installs it.")

## Why no note would be run, as a line over them; who runs one is said on hover over the Assistant's name: chosen on any note's
## Agents card ([NoteAgents], `[assistant]` in ghost.cfg), so a Masking session, which has no note's cards, runs the one chosen
## there.
var _backend_row: Label            # the line, measured by _resize_panel


func _build_backend_pick(parent: Control) -> void:
	# one line, cut where the panel ends and said whole on hover: a wrapped one is measured too tall before the panel is sized
	_backend_row = Controls.label("", 11)
	_backend_row.clip_text = true
	_backend_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_backend_row.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_backend_row.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(_backend_row)
	# ...and the line follows a choice written under it (another note's card, Ctrl+Z)
	for k: String in ["backend", "model", "effort"]:
		Settings.watch(_backend_row, "assistant", k, _follow_pick)
	_refresh_backend_pick()
	# A rescan after installing a CLI says so without a restart.
	var ch := Chrome.of(self)
	if ch != null and ch.environment != null:
		ch.environment.probed.connect(func() -> void:
			_refresh_backend_pick()
			_refresh_head())


## The line as `[assistant]` keeps it now, and the list with it.
func _follow_pick() -> void:
	_refresh_backend_pick()
	_refresh_list()


## Who runs a note, or why none can: a CLI that is not installed or none chosen sends nothing, and says so. The stored choice is
## never rewritten, so it comes back when its CLI is found.
func _refresh_backend_pick() -> void:
	var have := AssistantBackends.installed()
	var gap := AssistantBackends.gap()
	if have.is_empty():
		var names: Array = Backends.REGISTRY.keys().map(
			func(k: String) -> String: return Backends.label(k).replace(" ", "\u00a0"))
		_backend_row.text = "No AI assistant is installed: a note left with ` is only logged."
		_backend_row.tooltip_text = "\n\n".join(PackedStringArray([_backend_row.text,
			"Supported assistants: %s." % Capabilities.join_words(names, "and"), INSTALL_HINT]))
	elif not gap.is_empty():
		_backend_row.text = "%s: a note is only logged." % (gap.left(1).to_upper() + gap.substr(1))
		_backend_row.tooltip_text = "%s\n\n%s\n\nChoose one on a note's Agents card (+ Agents on any note)." \
			% [_backend_row.text, ASSIST_TIP]
	else:
		_backend_row.text = NoteAgents.said("assistant")
		_backend_row.tooltip_text = "%s\n\n%s" % [_backend_row.text, ASSIST_TIP]
	_backend_row.add_theme_color_override("font_color", COL_USES)
	_backend_row.visible = not gap.is_empty()
	_work.card("assistant").set_tip(_backend_row.tooltip_text)
