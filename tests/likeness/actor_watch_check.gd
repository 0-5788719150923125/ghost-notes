extends SceneTree

## actor_watch_check - an actor's cards and builder read nothing off the disk while nothing moves ([ActorFolder], [ActorBuilder],
## [ActorPipeline], [FileWatch]). It holds:
##
## - the folders' version moves on each write through the folder (the data saved, a step stamped) and on a forget, and never on a
##   question (a step's state, a token); the steps' rows are worked out again by it alone;
## - an idle builder's tick does nothing, and a running one's keeps what the folder read while its run goes on (control: the run
##   landed, it is forgotten and read again);
## - a running step's progress is its file as the watch last saw it: written again, the row says what it said until the watch
##   looks, then the new share; a log that stood still past STALL_S is stalled, and grown, told by the watch, is not (the
##   control);
## - the watch holds no builder: one dropped is freed and its files no longer watched (control: a lambda's capture holds it).
##
##   godot --headless --path . --script tests/likeness/actor_watch_check.gd

const ROOT := "user://actor_watch_check"

var _fails := 0


func _init() -> void:
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails += 1


func _run() -> void:
	Actors.use_for_test(ROOT)
	var folder := ProjectSettings.globalize_path(ROOT).path_join("footage_in")
	DirAccess.make_dir_recursive_absolute(folder)
	var f := FileAccess.open(folder.path_join("A talk.mp4"), FileAccess.WRITE)
	f.store_string("not really a video")
	f.close()
	var actor := Actors.create("A Person")
	ActorSources.add_folder(actor, folder)
	actor.save()
	var vid := "v:" + String(actor.ticked()[0])
	# the version: writes move it, questions do not
	var rows := ActorPipeline.new("Actor", ActorSteps.ORDER)
	rows.show_actor(actor, ActorBuilder.new(actor))
	var v0 := ActorFolder.version()
	var key0 := rows._rows_key()
	actor.state_of("survey", vid)
	actor.token_of("fetch", vid)
	var asked := ActorFolder.version() == v0 and rows._rows_key() == key0
	actor.save()
	var saved := ActorFolder.version() > v0 and rows._rows_key() != key0
	var v1 := ActorFolder.version()
	actor.put_stamp("probe", vid, "probed")
	var stamped := ActorFolder.version() > v1
	var v2 := ActorFolder.version()
	actor.forget()
	_ok(asked and saved and stamped and ActorFolder.version() > v2,
		"the version moves on a save, a stamp and a forget, never on a question - and the rows' key with it")
	# an idle tick does nothing; a running one keeps what was read until its run lands
	var b := ActorBuilder.new(actor)
	actor.token_of("fetch", vid)
	var read := actor._cache.size()
	b.tick()
	var idle_kept := actor._cache.size() == read and read > 0
	b.running = true
	b._hosts[ActorFolder.step_of("probe", vid)] = {"step": "probe", "scope": vid, "lane": "quick", "kind": "agent", "job": "none"}
	b._looked = ActorFolder.version()
	b.tick()
	var running_kept := actor._cache.size() == read
	(b._hosts[ActorFolder.step_of("probe", vid)] as Dictionary)["kind"] = "landed"
	b.running = false
	b.tick()
	_ok(idle_kept and running_kept and actor._cache.is_empty() and b._hosts.is_empty(),
		"an idle tick and a running one keep what the folder read (control: the run landed, it is forgotten)")
	# progress and the log, told by the watch
	var logs := ProjectSettings.globalize_path(ROOT).path_join("logs")
	DirAccess.make_dir_recursive_absolute(logs)
	var run := {"step": "survey", "scope": vid, "lane": "quick", "kind": "process", "pid": 0,
		"log": logs.path_join("survey.log"), "progress": logs.path_join("survey.progress")}
	b._hosts[ActorFolder.step_of("survey", vid)] = run
	b._watch_run(run)
	_write(String(run["progress"]), "0.25")
	_write(String(run["log"]), "surveying\n")
	FileWatch.look()
	var first := b._progress_of(run)
	_write(String(run["progress"]), "0.5")
	var unlooked := b._progress_of(run)
	await _write_seen(String(run["progress"]), "0.75")
	FileWatch.look()
	_ok(is_equal_approx(first, 0.25) and is_equal_approx(unlooked, 0.25) and is_equal_approx(b._progress_of(run), 0.75),
		"progress is the file as the watch saw it: %.2f, still %.2f once written again, %.2f once looked at" % [first, unlooked,
		b._progress_of(run)])
	run["log_at"] = Time.get_ticks_msec() - (ActorBuilder.STALL_S + 1) * 1000
	var stood := b._stalled(run)
	await _write_seen(String(run["log"]), "surveying\nstill surveying\n")
	FileWatch.look()
	_ok(stood and not b._stalled(run), "a log that stood still is stalled; grown, told by the watch, it is not (the control)")
	var watched := FileWatch.count()
	b._release(run)
	b._hosts.erase(ActorFolder.step_of("survey", vid))
	_ok(FileWatch.count() == watched - 2, "released, its log and progress are no longer watched")
	# the watch holds no builder
	var other := ActorBuilder.new(actor)
	var gone: WeakRef = weakref(other)
	var run2 := {"step": "head", "scope": "", "log": logs.path_join("head.log"), "progress": logs.path_join("head.progress")}
	other._hosts["head"] = run2
	other._watch_run(run2)
	other = null
	FileWatch.look()
	var freed: bool = gone.get_ref() == null
	var held := ActorBuilder.new(actor)
	var still: WeakRef = weakref(held)
	FileWatch.watch(logs.path_join("held.log"), held, func(_p: String) -> void: held.waiting = "changed")
	held = null
	FileWatch.look()
	_ok(freed and FileWatch.count() == watched - 2 + 1 and still.get_ref() != null,
		"a builder dropped while it watches is freed and its files dropped (control: a lambda's capture holds one)")
	FileWatch.unwatch("", still.get_ref())
	Actors._remove_tree(ProjectSettings.globalize_path(ROOT))
	Actors.root = Actors.ROOT
	print("actor_watch_check: %s (%d failure%s)" % ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	quit(1 if _fails > 0 else 0)


## [param text] written to [param path] so the watch can tell: a file's stamp is its time to the second, so it is written again,
## a moment apart, until its stamp is not the one the watch holds (a measured wait, never a guess at the clock).
func _write_seen(path: String, text: String) -> void:
	var held := FileWatch.stamp(path)
	for i in 30:
		_write(path, text)
		if FileWatch.stamp(path) != held:
			return
		await create_timer(0.1).timeout


static func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()
