extends Node2D

## Main - the entry point: the session lifecycle and the global keys.
##
## Almost nothing lives here on purpose: the audio is owned by [Spectrum] and the
## visuals by [Director]. main owns the *session lifecycle* - showing the notes list,
## opening a note in the workspace its components name ([method Components.workspace_of]),
## and tearing it back down to the list (the ⌂) - and maps the global keys. Scenes are added
## as children here.

const Bake := preload("res://src/audio/bake.gd")

## What main opens or asks, named by path and loaded when first used ([method _script]): a script named here by its
## class or a preload compiles, with everything it names, before the notes list can show. The workspaces are most of
## the app; the furniture and the notes list form one cycle the phone shell never shows.
const CHROME := "res://src/app/chrome.gd"
const NOTES_LIST := "res://src/app/notes_list.gd"
const FEEDBACK := "res://src/app/feedback.gd"
const SHOWCASE := "res://src/app/showcase.gd"
const PORTFOLIO_KEEPER := "res://src/app/portfolio_keeper.gd"
const STILL_TAKER := "res://src/app/still_taker.gd"
const AUTO_DOCS := "res://src/app/auto_docs.gd"
const STAGE_MAIN := "res://src/app/stage_main.gd"
const SUCCESSOR := "res://src/app/successor.gd"
const SHOWCASE_RECORDER := "res://src/app/showcase_recorder.gd"
const NOTE_PANEL := "res://src/app/note_panel.gd"
const READING_PANEL := "res://src/reading/reading_panel.gd"
const NOTE_UPLOAD := "res://src/reading/note_upload.gd"
const MASK_EDITOR := "res://src/masking/mask_editor.gd"
const EPISODE := "res://src/note/episode.gd"
const NOTE_AGENTS := "res://src/agent/note_agents.gd"
const THING_LIBRARY := "res://src/world/thing_library.gd"
const CITY_STAGES := "res://src/world/city_stages.gd"
const NOTE_CARDS := "res://src/ui/note_cards.gd"
## An audit run's recorder, by its path: named, it and all it names would be compiled before the home screen.
const RENDER_AUDIT := "res://src/export/render_audit.gd"
const CARTOON_TOOL := "res://src/agent/cartoon_tool.gd"
const POSE_TOOL := "res://src/world/pose_tool.gd"
const WORLD_WRITER := "res://src/app/world_writer.gd"
const NOTE_SKETCHES := "res://src/format/sketches.gd"
## ...and the exporter, for `--deps`, which asks it whether a render really draws on its display of its own.
const EXPORTER := "res://src/export/exporter.gd"
## ...and the ghost beside a portrait picture, which a wide render alone draws here.
const GHOST_SIDES := "res://src/show/ghost_sides.gd"
const GHOST_EYE := "res://src/show/ghost_eye.gd"

## How long the show clock may stand still in a render before it is reported, in seconds of render time.
const CLOCK_STALL_WARN := 0.5

var _list: Node = null               # the notes list, while no note is open (step 8)
var _note_panel: Node = null         # a note with nothing attached (NotePanel)
var _note := ""                      # the note open now, "" on the list
var _feedback: Node = null
var _chrome: Shell = null            # shared session furniture (exporter/assistant/feedback)
var _mask_editor: Node = null
var _generative: Node = null         # the reading's panel, when a reading or a table show is up
var _subtitles: Subtitles = null     # karaoke overlay, present when the audio has a sidecar
var _status_t := 0.0     # throttle for writing render progress (export mode)

# The stage: scenes render in a SubViewport shown through a TextureRect under the UI, so the governor
# can run the stage every 2nd, 3rd or 6th frame while the UI composites at full rate. Export mode
# bypasses the governor. Its pixel size is the Graphics menu's Resolution row (_sync_stage_size): the
# frame in canvas units unless chosen, 1920 x 1080 at any window.
var _stage: SubViewport = null
var _shaders_ahead: ShadersAhead = null   # what a show is drawn with, made ready as it is built (null in a render)
var _stage_view: TextureRect = null
var _front: StageFront = null        # the stage in a process of its own, null where the show plays in this one
## The stage is shown once the show put up on it has been advanced a frame ([method Director.has_advanced]).
var _stage_due := false
# What the show is carried on (format.gd). Mounted inside the stage, so the governor stops the format
# and every panel viewport nested under it together. Persists across a note's takes (rebuilding it per
# take would discard the page and its render targets); `_clear_stage` removes it with the note.
var _format: Format = null
# The governor (stage_governor.gd) reads this thread's own time on every frame, from the frame's first
# `_process` (_frame_begins) to the moment it is handed to the renderer (_frame_handed), never the whole
# frame's time (which includes the graphics card and the display), and acts on what the stage adds to it.
var _governor := StageGovernor.new()
var _detail := DetailGovernor.new()
var _detail_on := false
var _stage_fit := StageFit.new()     # when the stage's pixels follow a window or a panel being dragged (_follow_room)
var _frame_began := 0                # ticks (usec) as this frame's processing began
var _frame_own_ms := 0.0             # what the last frame cost this thread, until the renderer took it
var _slow_said := false              # slow frames this thread is not behind: said once a scene
var _slow_t := -1.0                  # seconds the stage's time on the card has been measured for that, -1 when not

# Export render mode: the exporter relaunched this instance in Movie Maker mode (--export). It runs
# the session with no overlays and quits when the song ends.
var _export_mode := false
## An audit run (`--audit-run`, beside `--export`, [AuditSteps]): the export's render headless, nothing recorded, its show
## audited.
var _audit_run := false
var _filter_said := ""               # last look printed, so a resize does not repeat it
## --until <seconds>: stop there. 0 means "the whole thing".
var _until := 0.0
## Whether to report a stalled show clock. On for every render; a plain session can ask with `--clock-watch`
## (needs no encoder and runs at the speed of the audio).
var _clock_watch := false
# The render clock watch. Every scene and the karaoke line are driven by `Spectrum.current.time` while a
# render writes one video frame per engine iteration; if that clock stops while iterations continue, the
# output holds a still while the audio plays on. Export only: a live session drops frames for ordinary
# reasons and would only produce noise.
var _clock_t := -1.0
var _clock_stuck := 0.0
var _clock_frames := 0
## The draw watch (RenderWatch): a render whose frames stop being drawn - its window hidden or the screen locked, on a
## desktop - stops itself rather than record stills. `--fault-file` is where it tells the exporter why.
var _draw_watch := RenderWatch.new()
var _fault_file := ""
# an audit run's, which records nothing ([RenderAudit], `--audit-run`); null in an export
var _render_audit: RefCounted = null    # a RenderAudit, by its path ([constant RENDER_AUDIT])
var _audit_parted := false              # ...which has parted from the run it was kept beside

func _ready() -> void:
	# the stage process of another Ghost Notes: what plays the note, and none of the window ([StageMain], named by path)
	if StageFront.is_stage():
		(load(STAGE_MAIN) as GDScript).call(&"begin", get_tree())
		queue_free()
		return
	# ...and one that takes a single picture of an episode for a paper ([StillTaker])
	if OS.get_cmdline_user_args().has("--still"):
		(load(STAGE_MAIN) as GDScript).call(&"begin", get_tree(), STILL_TAKER)
		queue_free()
		return
	#window-close runs _shutdown (see _notification): the WM close button must run our teardown
	get_tree().set_auto_accept_quit(false)
	#F11 from whichever window has the keyboard: an in-app window's keys never reach _unhandled_input
	WindowKeys.watch(get_tree(), &"app_keys", _window_key)
	#a click anywhere else lets a text box go, in every window ([FieldFocus], loaded by path: nothing more compiled at boot)
	load("res://src/ui/field_focus.gd").call("watch", get_tree())
	#what the agents do here, registered where the app asks for it ([Asking]): nothing else of the app names one
	AgentsHere.register()
	#...and the actors a script's writer may give lines to ([SampleBank], by its path: nothing of it compiled before the list). A
	# method of this node, never a lambda: a static holds it past this script at quit, and a lambda's script freed under it
	# corrupts the heap as the static goes
	TextTools.actors = _actors_told
	var args := OS.get_cmdline_user_args()
	if args.has("--apply-update"):
		get_tree().quit(AppUpdate.run_helper(args))
		return
	if args.has("--update-smoke-hold"):
		await get_tree().create_timer(3.0).timeout
		get_tree().quit()
		return
	#`--write-defaults`: the defaults the code falls back on written to data/defaults.yaml where it differs (NoteDefaults), and
	#what is wrong with any file under data/ said ([method Data.problems]);
	#`--rewrite-notes [path ...]`: notes written once as a note keeps them now (NoteRewrite). Both read-only to the settings.
	#(named by path: what they name, every card, would compile into every launch)
	if args.has("--write-defaults"):
		for problem: String in Data.problems():
			push_error("Data: " + problem)
		get_tree().quit(int((load("res://src/app/note_defaults.gd") as Script).call(&"write")))
		return
	if args.has("--rewrite-notes"):
		get_tree().quit(int((load("res://src/app/note_rewrite.gd") as Script).call(&"run", args)))
		return
	if args.has("--rewrite-props"):
		get_tree().quit(int((load("res://src/app/prop_rewrite.gd") as Script).call(&"run", args)))
		return
	if args.has("--app-version"):
		print(JSON.stringify(AppUpdate.build_info()))
		get_tree().quit()
		return
	#`--display-check` (with `--export`, so it boots as a render does: settings read-only, nothing provisioned, the window
	#out of the way): which display driver came up and what graphics card draws it, then out. Run on the render's virtual
	#display by Exporter.display_check, so Setup can say whether a render would really draw there.
	if args.has("--display-check"):
		print("ghost display: %s | %s" % [DisplayServer.get_name(), RenderingServer.get_video_adapter_name()])
		get_tree().quit()
		return
	#Export templates ignore --script, so the exported app enters its offline analyzer through the main
	#scene; the editor uses bake_runner.gd.
	if args.has("--bake-song"):
		get_tree().quit(SpectrumBake.run_cli(args))
		return
	if args.has("--export-smoke"):
		var note_path := _arg_value(args, "--export-smoke-note")
		if not note_path.is_empty():
			var raw := FileAccess.get_file_as_string(note_path)
			var block := FrontMatter.read_block(raw)
			if raw.is_empty() or not block.ok or not Components.attached_of(block.data).has("table"):
				printerr("ghost/export-smoke: could not recognize a Table note: ", note_path,
					" (", block.error, ")")
				get_tree().quit(1)
				return
		var paths := ["res://hosts/voice/host.py", "res://hosts/voice/requirements.txt",
			"res://hosts/capture/capture.py", "res://hosts/face/face_track.py"]
		for path: Variant in paths:
			if BundledHosts.path(path).is_empty():
				printerr("ghost/export-smoke: missing ", path)
				get_tree().quit(1)
				return
		for face: String in Fonts.FACES.keys() + Fonts.TEXT.keys():
			if Fonts.face(face) == ThemeDB.fallback_font:
				printerr("ghost/export-smoke: missing card font ", face)
				get_tree().quit(1)
				return
		#The git this build carries for this machine, unpacked and put to work.
		if Provision.bundled("git").is_empty() and OS.get_name() in ["Linux", "Windows", "macOS"]:
			printerr("ghost/export-smoke: this build carries no git for ", Provision.platform_key())
			get_tree().quit(1)
			return
		if not Provision.bundled("git").is_empty():
			var took := Provision.take_bundled("git", PackedStringArray(["git"]), Deps.platform() == "windows")
			Deps.forget_all()
			var git_says: String = await Git.proof(ProjectSettings.globalize_path("user://cache/git_proof")) if bool(took["ok"]) \
				else String(took["error"])
			if not git_says.is_empty():
				printerr("ghost/export-smoke: the git it carries does not work here: ", git_says)
				get_tree().quit(1)
				return
		var feedback_probe: Node = _script(FEEDBACK).new()
		var feedback_dir := String(feedback_probe.get(&"dir"))
		feedback_probe.free()
		if Boot.project_dir() != OS.get_executable_path().get_base_dir() \
				or not Boot.project_args().is_empty() \
				or feedback_dir != "user://feedback" \
				or String(_script(MASK_EDITOR).call("_masks_dir")) != "user://masks":
			printerr("ghost/export-smoke: exported paths are not physical/user data paths")
			get_tree().quit(1)
			return
		print("ghost/export-smoke: PASS")
		get_tree().quit(0)
		return
	#`--deps` is handled before everything else so it needs no mode, window or audio device. Pairs with
	#`--headless`; exits non-zero when something a feature needs is missing.
	if args.has("--deps"):
		var rows := Deps.report()
		_script(EXPORTER).call(&"mark_display", rows, true)
		print(Deps.format_report(rows))
		get_tree().quit(0 if Deps.verdict(rows).is_empty() else 1)
		return
	#`--provision [all|update]`: install ghost's own dependencies now, printing each step (the jobs an
	#ordinary launch runs in the background). Exits non-zero if anything asked for could not be had.
	if args.has("--provision"):
		_provision(_arg_value(args, "--provision"))
		return
	#`--bring-home <file or folder>`: notes kept elsewhere copied into the notes folder with all they have, then exit.
	if args.has("--bring-home"):
		get_tree().quit(int(await _script("res://src/app/note_home.gd").call(&"run_cli", _arg_value(args, "--bring-home"))))
		return
	#`--episode-check <dir>`: print what is wrong with an episode as it stands, then exit; non-zero when
	#anything is.
	if args.has("--episode-check"):
		var said: PackedStringArray = (_script(EPISODE).call("at_dir", _arg_value(args, "--episode-check")) as Object) \
			.call(&"problems")
		for p in said:
			print("ghost: episode - " + p)
		print("ghost: episode - %s" % ("nothing wrong" if said.is_empty() else "%d problem(s)" % said.size()))
		get_tree().quit(0 if said.is_empty() else 1)
		return
	#`--cartoon <note>`: a cartoon's agents run on that note, each step waited for, then exit.
	if args.has("--cartoon"):
		add_child(_script(CARTOON_TOOL).new())
		return
	#`--world <code>|<kind>|any [--out <dir>]`: a world drawn from its code, or anew, and written to a folder, with no agent, then played (or exit).
	if args.has("--world"):
		add_child(_script(WORLD_WRITER).new())
		return
	#`--poses <name>`: a character's key poses painted, then exit (src/world/pose_tool.gd).
	if args.has("--poses") or args.has("--poses-again"):
		add_child(_script(POSE_TOOL).new())
		return
	if args.has("--showcase-now"):
		add_child(_script(SHOWCASE).new())
		return
	if args.has("--stills-now"):
		add_child(_script(PORTFOLIO_KEEPER).new())
		return
	#The phone shell: on a phone, or with --handheld, only the notes list and editor - no
	#stage, transport, furniture or agent.
	if Boot.handheld():
		add_child(_script("res://src/app/phone_shell.gd").new() as Node)
		return
	#Before anything loads a show's shaders; a render waits for its frames anyway.
	if Engine.get_write_movie_path().is_empty():
		_shaders_ahead = ShadersAhead.new()
		add_child(_shaders_ahead)
	#Mask mode is a standalone authoring tool (see mask_editor.gd) tied to one clip, not the audio-reactive
	#show: it does not touch the Director (a live editor conducts only the transport) and is checked
	#before everything else.
	if args.has("--mask-render"):
		_begin_mask_render(_arg_value(args, "--mask-render"))
		return
	_export_mode = args.has("--export")
	_audit_run = _export_mode and args.has("--audit-run")
	if not _arg_value(args, "--until").is_empty():
		_until = float(_arg_value(args, "--until"))
	_clock_watch = _export_mode or args.has("--clock-watch")
	if _export_mode:
		#Boot (first autoload) already hid the window, and the exporter's override.cfg set the output
		#resolution and stretch mode at engine startup (Movie Maker locks resolution before any script
		#runs). Run clean and quit when the song ends.
		_fault_file = _arg_value(args, "--fault-file")
		var drawn := Graphics.take_args(_arg_value(args, "--graphics"))
		if not drawn.is_empty():
			_stop_export(drawn)
			return
		# (told outright, a render draws far things as lightly as a live show that cannot keep up)
		WorldTiers.eased = maxi(int(Graphics.overrides.get("detail", 0)), 0)
		var display := DisplayServer.get_name()
		print("ghost export: display %s | %s%s" % [display, RenderingServer.get_video_adapter_name(),
			" | an audit run: nothing drawn or recorded" if _audit_run else ""])
		# (an audit run's progress is its audit file's own: the exporter's status file is an export's beside it)
		SpectrumBake.quiet = _audit_run
		#The exporter put it on a display of its own (Exporter.virtual_display). Anywhere else is the desktop, where the
		#recording can be frozen - and the author's screen.
		if args.has("--virtual-display") and display != "X11":
			_stop_export("it was to draw on a display of its own (xvfb-run) but came up on %s" % display)
			return
		Spectrum.song_finished.connect(func() -> void:
			if _render_audit != null:
				_render_audit.call(&"finish")
			get_tree().quit())
		_begin_session()
		#A portrait show rendered wide: the ghost of what lies past the picture beside it, drawn as the live viewer draws it
		if args.has("--wide-sides") and not _audit_run:
			_ghost_beside()
		if _audit_run:
			_render_audit = (load(RENDER_AUDIT) as GDScript).new(_format, _arg_value(args, "--audit-file"),
				func() -> float: return Spectrum.current.time)
			_render_audit.set(&"length", Spectrum.song_length())
			if not _arg_value(args, "--audit-onto").is_empty():
				_render_audit.call(&"onto", _arg_value(args, "--audit-onto"), float(_arg_value(args, "--audit-from")))
			_render_audit.connect(&"parted_now", func() -> void: _audit_parted = true)
			_render_audit.call(&"watch", self)
		#`--from <seconds>`: render only a stretch from there (Stitch puts it back into the earlier export)
		var from := float(_arg_value(args, "--from")) if not _arg_value(args, "--from").is_empty() else 0.0
		if from > 0.0 and Spectrum.has_audio():
			Spectrum.render_from(from)
			Director.seek_show(from)
			print("ghost export: rendering from %.2fs" % from)
		#A render with no audio has no end (song_finished never fires), so report a failure and exit
		#non-zero instead of recording silence forever.
		if not Spectrum.has_audio():
			printerr("ghost: EXPORT ABORTED - the audio did not load (%s)" %
				_arg_value(args, "--audio"))
			get_tree().quit(1)
			return
		return
	#The live window stretches in "canvas_items" mode (project.godot): 2D rasterizes at the window's
	#native resolution while the coordinate system scales proportionally. (Export overrides this; see
	#_apply_export_resolution.)
	#The chrome is the shared session furniture (exporter, assistant, feedback console), created once
	#here for every interactive mode; it persists across sessions so an in-flight export and a queued
	#assistant dispatch survive the return to the home screen.
	_chrome = _script(CHROME).new()
	add_child(_chrome)
	# (the Assistant's runs are served the open note's things, as its cards set them)
	(_chrome.get("assistant") as Node).set(&"note_tools", func() -> Object:
		return _note_panel.call(&"agent_tools") if _note_panel != null and is_instance_valid(_note_panel) else null)
	#something docked under the show took, or gave back, part of the frame: the stage refits
	_chrome.stage_room_changed.connect(_follow_room)
	if args.has("--showcase"):
		add_child(_made(SHOWCASE_RECORDER, {"main": self, "work": _arg_value(args, "--showcase")}))
		return
	add_child(_made(SUCCESSOR, {"main": self, "taken": _begin_writing}))
	_begin_front()
	_begin_visits()
	Spectrum.song_finished.connect(_on_song_finished)
	#every save kept from here on ([History]), what was kept before moved in the first time
	if Settings.successor.is_empty():
		_begin_writing()
	_adopt_old_episodes()
	#each note's format, moved once into its `format:` block
	_adopt_old_media()
	#...and the agents its cards chose, once into its `agents:` block
	_adopt_old_agents()
	#the demo note, made once on a machine (the phone shell returned above, so never on a phone)
	_seed_demo_note()
	if args.has("--mask-edit"):
		start_workspace("clip", _arg_value(args, "--mask-edit"))
		return
	# --table: straight into the Table workspace (its document is the one it last had open)
	if args.has("--table"):
		start_workspace("table")
		return
	# --note <path>: open one note, run by whatever its blocks say it is
	if args.has("--note"):
		open_note(_arg_value(args, "--note"))
		return
	if _wants_direct_boot():
		_begin_session()                 # CLI flags: straight into a song session
	else:
		_show_list()


# The show in a process of its own ([StageFront]), where it is wanted and can be: started now, so a note opened finds it up.
func _begin_front() -> void:
	if not StageFront.wanted() or _wants_direct_boot():
		return
	_front = StageFront.new()
	add_child(_front)
	move_child(_front, 0)
	_front.said.connect(_front_said)
	_front.gave_up.connect(_front_gone)
	_front.gives_way = func() -> bool: return _chrome != null and is_instance_valid(_chrome) and _chrome.exporter != null \
		and bool(_chrome.exporter.call(&"rendering"))
	get_viewport().size_changed.connect(_follow_room)
	Director.frame_changed.connect(_follow_room)
	_look_over()
	var why := _front.warm()
	if not why.is_empty():
		_front_gone(why)


# The home screen's ghost, who drops in on a show now and then ([GhostVisit]): in the window a person has open, and no other.
func _begin_visits() -> void:
	if _export_mode or Settings.is_read_only() or not Engine.get_write_movie_path().is_empty():
		return
	var visits := GhostVisit.new()
	visits.picture = func() -> Rect2: return _frame_rect() if not _note.is_empty() else Rect2()
	visits.over = func() -> Node: return _front if _front != null else _stage
	visits.playing = func() -> bool: return not _note.is_empty() and Spectrum.transport_playing()
	visits.light = func(at: Vector2) -> Color: return _front.color_at(at) if _front != null else Color(0.6, 0.6, 0.64)
	visits.soon = OS.get_cmdline_user_args().has("--ghost-visit")
	add_child(visits)


func _front_said(text: String) -> void:
	if _generative != null and is_instance_valid(_generative):
		_generative.call(&"status", text)
	elif _note_panel != null and is_instance_valid(_note_panel):
		_note_panel.call(&"status", text)


# No stage process here, or none that stays: the note open is shown in this one, as any is from now on.
func _front_gone(why: String) -> void:
	push_warning("ghost: the show runs in this process: " + why)
	if _front != null:
		_front.queue_free()
	_front = null
	if not _note.is_empty() and _mask_editor == null:
		reopen_note.call_deferred(_note)


# The note open, its panel up, played by the stage process. (Its storyboard is known here too: an export is handed it.)
func _play_apart() -> void:
	var panel: Node = _generative if _generative != null else _note_panel
	if not await _stands(panel) or _front == null:
		return
	var board: Dictionary = (panel.call(&"show_plan") as Dictionary).get("board", {})
	if not board.is_empty():
		Director.load_board(board)
	_front.document = panel.call(&"doc_source")
	_front.conduct()
	_follow_room()


## What only a session that may write begins: the docs after the code, the history, what ghost installs (which began by itself,
## but for one that took over from another).
func _begin_writing() -> void:
	History.begin()
	_upkeep()
	if not Settings.successor.is_empty():
		Provisioner.begin()


## The seconds a launch has to itself before its upkeep begins, at least.
const SETTLED_S := 5.0


## The upkeep of a launch, each its own process: the docs and the defaults written again ([AutoDocs]), the README's animation
## ([Showcase]), the papers' pictures ([PortfolioKeeper]). Begun once the launch has settled - every script asked for ahead
## compiled - so none of it is waited for, or takes the processor from what is.
func _upkeep() -> void:
	await get_tree().create_timer(SETTLED_S).timeout
	var kept: Array[String] = [AUTO_DOCS, SHOWCASE, PORTFOLIO_KEEPER]
	ScriptsAhead.ask(kept)
	while not ScriptsAhead.idle():
		await get_tree().create_timer(1.0).timeout
	for path in kept:
		add_child(_script(path).new() as Node)


# A CLI flag means "I know what I want" (authoring, automation, headless): boot straight into a song
# session, past the list, so the --audio/--scene/--storyboard flows and headless tests are unchanged.
func _wants_direct_boot() -> bool:
	var args := OS.get_cmdline_user_args()
	return args.has("--audio") or args.has("--scene") or args.has("--storyboard")


## The script at [param path], compiled the first time it is asked for (see [constant CHROME]).
static func _script(path: String) -> GDScript:
	return load(path) as GDScript


## A node of the script at [param path], each of [param props] set on it: what main opens is named by path, never by class.
static func _made(path: String, props := {}) -> Node:
	var n: Node = _script(path).new()
	for k: String in props:
		n.set(k, props[k])
	return n


## What the mode up now hands the exporter ([member Shell.exporter]) - its take, name, upload and show - each by its field.
func _hand_exporter(hooks: Dictionary) -> void:
	var ex: Node = _chrome.exporter if _chrome != null and is_instance_valid(_chrome) else null
	if ex != null:
		for k: String in hooks:
			ex.set(k, hooks[k])


func _show_list() -> void:
	var list := _made(NOTES_LIST, {"open_note": open_note, "scripts_of": _scripts_of})
	_list = list
	_note = ""
	add_child(list)
	_make_ahead()
	if _shaders_ahead != null:
		_shaders_ahead.resting = true
	if _chrome != null and is_instance_valid(_chrome):
		_chrome.set_home(Callable())
		_chrome.set_note("")


## What a note opened later is made of, compiled while none is: its panel and cards, then every format's parts; and the props
## kept, which every card that offers them asks for, read and held.
func _make_ahead() -> void:
	var ahead := _panel_scripts()
	ahead.append_array(FormatPart.scripts())
	ScriptsAhead.ask(ahead)
	Workers.release(WorkerThreadPool.add_task(func() -> void:
		((load(THING_LIBRARY) as GDScript).get(&"shelf") as Library).entries(), false, "the props kept"))
	while not ScriptsAhead.idle():
		await get_tree().process_frame
	# (by its path: named, it and all it names would be compiled before the home screen)
	Workers.release(WorkerThreadPool.add_task(func() -> void: (load(CITY_STAGES) as GDScript).call(&"hold"), false,
		"the code a city is built by"))


## What any note's panel is made of, by path: the workspaces, every card and what a card holds by name.
func _panel_scripts() -> Array[String]:
	var out: Array[String] = [NOTE_PANEL, READING_PANEL]
	# (by its path: named, the cards and all they name would be compiled before the home screen)
	for s: Variant in (load(NOTE_CARDS) as GDScript).call(&"scripts"):
		out.append(String(s))
	out.append_array(Facets.PANELS.values())
	return out


## The scripts opening the note at [param path] needs: its panel's, and the parts of the format it is shown in.
func _scripts_of(path: String) -> Array[String]:
	var out := _panel_scripts()
	var shown: Variant = NoteStore.blocks_of(path).get("format")
	var definition: Variant = Format.REGISTRY.get(String((shown as Dictionary).get("use", ""))) if shown is Dictionary else null
	if definition is Dictionary:
		for entry: Dictionary in (definition as Dictionary).get("parts", []):
			out.append_array(FormatPart.scripts_of(String(entry.get("part", ""))))
	return out


## Moves the episodes' folder from `user://cards/` to [constant Episode.ROOT] once (a rename in
## place, nothing copied). Never in a process that may not write the author's things, and never over a
## folder already there. Remove once it has run.
func _adopt_old_episodes() -> void:
	var old := ProjectSettings.globalize_path("user://cards")
	if Settings.is_read_only() or not DirAccess.dir_exists_absolute(old):
		return
	var episodes := _script(EPISODE)
	var now := ProjectSettings.globalize_path(String(episodes.get(&"ROOT")))
	if String(episodes.get(&"root")) != String(episodes.get(&"ROOT")) or DirAccess.dir_exists_absolute(now):
		return
	if DirAccess.rename_absolute(old, now) != OK:
		push_warning("ghost: could not move the episodes from %s to %s" % [old, now])
		return
	print("ghost: the episodes moved to %s" % now)


## Writes each note's `picture:`, `letter:` or `dispatch:` block as the one `format:` block
## ([method Components.adopted_format]). Never in a process that may not write the author's things;
## once per machine (`[notes] media_moved`; a note that would not write is tried again next launch).
## Remove once it has run.
func _adopt_old_media() -> void:
	if Settings.is_read_only() or NoteStore.root != NoteStore.DEFAULT \
			or bool(Settings.read(NoteStore.SECTION, "media_moved", false)):
		return
	var moved := 0
	for row: Variant in NoteStore.list():
		var path := String((row as Dictionary)["path"])
		var blocks := NoteStore.blocks_of(path)
		var now := Components.adopted_format(blocks)
		if blocks.has("format") or not now.has("format"):
			continue
		var err := FrontMatter.write_block(path, now)
		if not err.is_empty():
			push_warning("ghost: could not move the format of %s into its `format:` block - %s" % [path.get_file(), err])
			return
		moved += 1
	Settings.write(NoteStore.SECTION, "media_moved", true)
	if moved > 0:
		print("ghost: %d note(s) keep their format in a `format:` block now" % moved)


## Writes the agents each note's cards chose (a table's writer and painter, a cartoon's, the pictures' painter ...) into its
## `agents:` block ([method NoteAgents.adopted]). Never in a process that may not write the author's things; once per machine
## (`[notes] agents_moved`; a note that would not write is tried again next launch). Remove once it has run.
func _adopt_old_agents() -> void:
	if Settings.is_read_only() or NoteStore.root != NoteStore.DEFAULT \
			or bool(Settings.read(NoteStore.SECTION, "agents_moved", false)):
		return
	var moved := 0
	var agents: GDScript = load(NOTE_AGENTS)
	var key := String(agents.get("KEY"))
	for row: Variant in NoteStore.list():
		var path := String((row as Dictionary)["path"])
		var blocks := NoteStore.blocks_of(path)
		var now: Dictionary = agents.call("adopted", blocks)
		# (a note whose cards chose only the defaults gets no block: what they kept goes as each card next writes its own)
		if Defaults.same(now.get(key), blocks.get(key)):
			continue
		var err := FrontMatter.write_block(path, now)
		if not err.is_empty():
			push_warning("ghost: could not move the agents of %s into its `agents:` block - %s" % [path.get_file(), err])
			return
		moved += 1
	Settings.write(NoteStore.SECTION, "agents_moved", true)
	if moved > 0:
		print("ghost: %d note(s) keep their agents in an `agents:` block now" % moved)


## Makes the demo note once ([method Showcase.make_demo_note]: the README's prism, its storyboard the
## note's own to edit): once per machine (`[notes] demo_made`), so a deleted demo stays deleted; never
## in a process that may not write the author's things, nor under a notes folder moved aside.
func _seed_demo_note() -> void:
	if Settings.is_read_only() or NoteStore.root != NoteStore.DEFAULT \
			or bool(Settings.read(NoteStore.SECTION, "demo_made", false)):
		return
	var showcase := _script(SHOWCASE)
	var path := String(showcase.call("make_demo_note"))
	if path.is_empty():
		return
	Settings.write(NoteStore.SECTION, "demo_made", true)
	print("ghost: the demo note \"%s\" is in the notes list (%s)" % [showcase.get(&"TITLE"), path])


## Open a note: every note opens the same way. What it has attached is read off its blocks
## ([method Components.attached_of]), and the workspace those components name runs it
## ([method Components.workspace_of]) - its own panel, unless something attached is an editor of
## its own (a voice's reading, a show of cards, a clip). A workspace that reads the
## note's text is pointed at the note before it is built; a clip is the note's own block's path.
##
## Every note starts from nothing: the last note's stage went with it ([method _clear_stage]), the
## picture settings go back to their defaults ([method Director.reset_show]) for the note's blocks to
## set, and nothing plays until Play.
func open_note(path: String) -> void:
	if path.is_empty() or not FileAccess.file_exists(path):
		push_warning("ghost: there is no note at '%s'" % path)
		_show_list()
		return
	var blocks := NoteStore.blocks_of(path)
	var ws := Components.workspace_of(Components.attached_of(blocks))
	_note = path
	if _shaders_ahead != null:
		_shaders_ahead.resting = false
	Director.reset_show()
	#who does each role is the note's own, never the last note's (named by path: the notes list compiles none of it)
	var agents: GDScript = load(NOTE_AGENTS)
	agents.call("take", blocks.get(String(agents.get("KEY"))))
	Settings.write("films", "frequency", null)     # the films' frequency as made
	# (the stage at work on it while its panel is put up here)
	if _front != null and ws != "clip":
		var why := _front.open(path)
		if not why.is_empty():
			_front_gone(why)
			return
	match ws:
		"reading", "table":
			var section := String((Components.WORKSPACES[ws] as Dictionary)["section"])
			Settings.write(section, "doc_path", path)
			Settings.write(section, "sync", true)
			start_workspace(ws, "", path)
			if _front != null:
				_play_apart()
		"clip":
			var clip: Variant = blocks.get("clip", {})
			start_workspace(ws, String((clip as Dictionary).get("path", "")) if clip is Dictionary else "", path)
		_:
			start_workspace(ws, "", path)
			if _front != null:
				_play_apart()


func reopen_note(path: String) -> void:
	_end_session(false)
	open_note(path)


## Open a file from disk as the note, from inside a note (its Script card's Open...). Like the list's
## "Existing note...": the file joins the list and opens through the one session path. Nothing is
## written into it, and the note left behind is left as it is. Returns "" once it is open, or why it
## could not be.
func open_file(path: String) -> String:
	var why := leave_blocker()
	if not why.is_empty():
		return why
	if not FileAccess.file_exists(path) or not NoteStore.add(path):
		return "There is no file at %s." % path
	_end_session(false)
	open_note(path.simplify_path())
	return ""


## The note open now was saved into another file (its Script card's Save...): [param to] is the note
## from here on - what the list shows and what opens next time. The panel has moved
## already ([signal DocSource.moved]). One note, one file: a note Ghost Notes kept in its own folder
## goes to the trash once the new file is written, a file added by hand leaves the list, and a file
## in an added folder stays listed with its folder; all of those are the author's files, left as they
## were. What was made for it, in folders named by its path (a letter's sketches, its steps' work), is
## moved to the new path's. Returns what became of [param from], as a sentence for the panel to say.
func note_moved(from: String, to: String) -> String:
	if _note.is_empty() or from.simplify_path() != _note.simplify_path() \
			or to.simplify_path() == from.simplify_path() or not FileAccess.file_exists(to):
		return ""
	_note = to
	NoteStore.add(to)
	if _front != null:
		_front.moved(to)
	if _chrome != null and is_instance_valid(_chrome):
		_chrome.set_note(_note, open_file)
	var kept := ""
	var may := not Settings.is_read_only()
	History.moved(from, to)
	for why: Variant in [_script(NOTE_SKETCHES).call("carry", from, to, may),
			_script(NOTE_UPLOAD).call("carry", from, to, may)]:
		if not String(why).is_empty():
			push_warning("ghost: " + String(why))
			kept += " " + String(why)
	if not FileAccess.file_exists(from):
		return kept.strip_edges()
	if NoteStore.is_own(from):
		var err := NoteStore.trash(from)
		if not err.is_empty():
			push_warning("ghost: " + err)
			return err + kept
		return "%s, which Ghost Notes was keeping for it, went to the trash.%s" % [from.get_file(), kept]
	if NoteStore.is_added(from):
		NoteStore.remove(from)
		return "%s is left as it was, and is off the list.%s" % [from.get_file(), kept]
	return "%s is left as it was.%s" % [from.get_file(), kept]


## Start a workspace - a key of [constant Components.WORKSPACES] - through one path: every note
## opened, and the command line's `--table` and `--mask-edit`. [param source] is the clip
## (the `clip` workspace); [param note] the note it runs, "" from the command line. Builds the note's
## own panel, a panel that reads the text, or Masking's editor (which never touches the Director or
## Spectrum).
func start_workspace(key: String, source := "", note := "") -> void:
	match key:
		"note":
			if note.is_empty():
				push_warning("ghost: a note's own panel needs a note - open one with --note")
				return
			_open_note_panel(note)
		"reading", "table":
			_open_reading(key)
		"clip":
			_open_mask_editor(source, note)
		_:
			push_warning("ghost: there is no workspace '%s'" % key)


func _open_note_panel(path: String) -> void:
	var here := _front == null
	var panel := _made(NOTE_PANEL, {"path": path, "reopen": reopen_note, "note_moved": note_moved, "away": not here,
		"begin_song": _begin_song if here else Callable(), "restage": _restage if here else Callable(),
			"begin_stream": _begin_note_stream, "end_stream": _end_note_stream, "live": not _export_mode})
	_note_panel = panel
	add_child(panel)
	_feedback = _chrome.attach_feedback()
	if _feedback != null:      # (none in the stage process)
		_feedback.set(&"frame", _frame_rect)
	_entered_mode()
	if not await _stands(panel):
		return
	# a song note's export goes up as its YouTube card says (nothing without one); a Sound's song is made for the export
	# where no file plays (a composed one, heard live as it is made)
	var hooks := {"upload_provider": Callable(panel, &"upload_meta"), "show_provider": Callable(panel, &"show_plan"),
		"exports_provider": Callable(panel, &"exports"), "blocked_provider": Callable(panel, &"export_blocked")}
	if panel.call(&"has_sound"):
		hooks.merge({"take_provider": Callable(panel, &"export_song"), "take_ready": Callable(panel, &"can_export_song")})
	_hand_exporter(hooks)


## A note's song, loaded and waiting at its start (a note opens stopped; the transport plays it).
## [param show] is what the note's cards say of its picture ([method _attach_show]); without a Format
## the song plays to an empty frame.
func _begin_song(path: String, show: Dictionary) -> void:
	Spectrum.lead_in = Director.intro_hold
	Spectrum.tail = Director.outro_hold
	Director.part_way = false      # a file plays its own clock: sought within, never begun again
	Spectrum.begin(path)
	if not Spectrum.has_audio():
		return
	Spectrum.transport_stop()
	_attach_show(show)
	_attach_subtitles()


## A composed song heard as it is made ([SongStream]): the session's one stream opened, the note's show put up on it
## and its words as subtitles, read by reference - a reading's stream ([method _begin_generative_stream]) for a song.
## Returns {playback, subtitles}.
func _begin_note_stream(fp: int, sr: int, words: Array) -> Dictionary:
	var held := Spectrum.paused
	Director.detach()
	Spectrum.stop()
	Spectrum.set_paused(held)
	var pb: AudioStreamGeneratorPlayback = Spectrum.begin_stream(fp, sr)
	_attach_show(_note_panel.call(&"show_plan") if _note_panel != null and is_instance_valid(_note_panel) else {"picture": false})
	if _subtitles != null and is_instance_valid(_subtitles):
		_subtitles.queue_free()
	var subs := preload("res://src/show/subtitles.gd").new()
	subs.words = words
	_subtitles = subs
	add_child(subs)
	_bind_captions(subs)
	return {"playback": pb, "subtitles": subs}


## The closing half of [method _begin_note_stream].
func _end_note_stream() -> void:
	Director.detach()
	Spectrum.stop()
	_hide_stage()
	if _subtitles != null and is_instance_valid(_subtitles):
		_subtitles.queue_free()
	_subtitles = null


## Put a note's show up as its components describe it - one path for a song's and a reading's.
## [param show]: `picture` (the note has one: the Director cuts scenes on the sound; without it there
## is no stage), `board` (the storyboard it walks, in its loaded form; {} where nothing is written and
## the seed chooses) and `source` (the file a render can load that board from, "" for one the note
## keeps itself).
func _attach_show(show: Dictionary) -> void:
	if not bool(show.get("picture", false)):
		return
	var board: Variant = show.get("board", {})
	if board is Dictionary and not (board as Dictionary).is_empty():
		Director.load_board(board as Dictionary, String(show.get("source", "")))
	Director.attach(_stage_host(), _format)


func _restage(show: Dictionary) -> void:
	if not Director.is_attached():
		return
	Director.detach()
	_attach_show(show)


func _begin_session(audio_path := "") -> void:
	#The bookend is decided before the first sample, since Spectrum.begin starts playback. Whether the
	#silence is held here or already baked into the audio is resolved inside begin(), which knows which
	#file got loaded.
	Spectrum.lead_in = Director.intro_hold
	Spectrum.tail = Director.outro_hold
	Director.part_way = false      # a file plays its own clock: sought within, never begun again
	Spectrum.begin(audio_path)
	Director.attach(_stage_host(), _format)
	_attach_subtitles()
	if _export_mode:
		#The view the show is laid out in, said once for the render's log: Movie Maker records a picture of
		#the viewport's size, so where the window's shape differs only the middle of a wider view is kept.
		# portrait_render_check reads it.
		var view := get_viewport().get_visible_rect().size
		print("ghost export: view %dx%d, frame %s" % [view.x, view.y, Director.resolved_frame()])
		return                         # render clean: no overlays (the Director fades the video ends)
	_feedback = _chrome.attach_feedback()   # press ` to critique a scene
	if _feedback != null:      # (none in the stage process)
		_feedback.set(&"frame", _frame_rect)
	_entered_mode()


# The song ended. Manual mode loops: restart the audio in place and keep the show running (the
# Director's walk, the storyboard's tail and the dial's modulations carry across). Whether the sequence
# replays is the board's own `loop` field. Auto stops at the end and stays in its note.
func _on_song_finished() -> void:
	#A reading's kept take ends as a reading does: over, the stage left as it is, Play from the top
	if _generative != null and is_instance_valid(_generative) and _generative.has_method("take_playing") \
			and _generative.call(&"take_playing"):
		_generative.call(&"take_ended")
		return
	if Director.is_manual():
		Spectrum.replay()
		print("ghost: song looped (manual session continues)")
		return
	#A song that ends leaves the note open and the transport waiting at the start.
	Spectrum.transport_stop()


func leave_mode() -> String:
	var why := leave_blocker()
	if not why.is_empty():
		return why
	_end_session()
	return ""


## Why the mode up now cannot be left this moment, or "" when it can: an export making its take from
## this mode (the take is a coroutine on the mode's panel; the export would wait on a freed panel
## forever), or the mode's own say (`leave_blocker()`: Masking while it exports).
func leave_blocker() -> String:
	if _chrome != null and is_instance_valid(_chrome) and _chrome.exporter != null \
			and _chrome.exporter.call(&"preparing"):
		return "An export is rendering this mode's take - leave once the render has started."
	for n: Variant in [_mask_editor, _generative, _note_panel]:
		if n != null and is_instance_valid(n) and (n as Node).has_method("leave_blocker"):
			var w := String((n as Node).call(&"leave_blocker"))
			if not w.is_empty():
				return w
	return ""


func _entered_mode() -> void:
	if _chrome != null and is_instance_valid(_chrome):
		_chrome.set_home(leave_mode, leave_blocker)
		_chrome.set_note(_note, open_file if not _note.is_empty() else Callable())


## Tear the session down and return to the notes list - the one teardown for every mode: the ⌂, and a
## note reopened as what a component attached to it made it ([param home] false). Every mode's nodes
## are freed (their `_exit_tree` saves and lets go of what they hold), the streams end, the Director is
## detached (which drops a storyboard), Spectrum stops and the stage is wiped. The persistent exporter
## is not freed (a render in progress and its status carry across), but what it asked of the mode is
## cleared.
func _end_session(home := true) -> void:
	#If the song ends while the feedback console is open and being typed in, defer the whole teardown
	#until they submit or cancel; the held scene stays frozen behind the modal.
	#The shell's console, whoever asked for it: Masking attaches it itself ([method
	#Shell.attach_feedback]), so the handle kept here is not the only way one comes to be open.
	var fb: Node = _chrome.feedback if _chrome != null and is_instance_valid(_chrome) else _feedback
	if fb != null and is_instance_valid(fb) and fb.call(&"is_open"):
		if not fb.is_connected(&"closed", _end_session):
			fb.connect(&"closed", _end_session.bind(home), CONNECT_ONE_SHOT)
		return
	for n: Variant in [_list, _subtitles, _generative, _mask_editor, _note_panel]:
		if n != null and is_instance_valid(n):
			(n as Node).queue_free()
	_chrome.detach_feedback()
	_feedback = null
	_subtitles = null
	_generative = null
	_mask_editor = null
	_note_panel = null
	_list = null
	_release_exporter()
	Director.detach()
	Spectrum.stop()
	_clear_stage()
	if _front != null:
		_front.close()
	(load(NOTE_AGENTS) as GDScript).call("take", null)
	if home:
		_show_list()


## Wipe the stage: the format a note was shown in goes with the note, and the stage is hidden until a
## show attaches again.
func _clear_stage() -> void:
	Director.format_override = ""
	if _format != null and is_instance_valid(_format):
		_format.retire()
	_format = null
	_hide_stage()


## Nothing is showing: no picture on the stage until a show attaches ([method _stage_host]).
func _hide_stage() -> void:
	_stage_due = false
	if _stage_view != null and is_instance_valid(_stage_view):
		_stage_view.visible = false


## The exporter as a session with no mode has it: the take, the name and the upload it asked of
## the mode go with the mode. An export already rendering carries on - it is Chrome's.
func _release_exporter() -> void:
	_hand_exporter({"take_provider": Callable(), "take_first": false, "take_ready": Callable(), "name_provider": Callable(),
		"upload_provider": Callable(), "show_provider": Callable(), "exports_provider": Callable(),
		"beside_provider": Callable(), "beside_ready": Callable()})


## The stage the Director attaches scenes to (created on first session): a SubViewport with its own 3D
## world, shown through a TextureRect at child index 0, with all UI above it in the root viewport so
## the instrument stays responsive when a scene gets heavy.
func _stage_host() -> Node:
	if _stage != null:
		_sync_format()
		_stage_due = not _stage_view.visible
		return _stage
	_stage = SubViewport.new()
	_stage.own_world_3d = true
	_stage.transparent_bg = false
	_stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_stage)
	# a paused show looked over: a drag turns its eye, the wheel draws it in or out ([StageLook]); never in a render
	if Engine.get_write_movie_path().is_empty():
		_look_over()
	if _shaders_ahead != null:
		_shaders_ahead.stage = _stage
	#How finely it is drawn (see graphics.gd), the live viewer's choice or an export's - set before a
	#format is mounted, since a light takes its shadow's width from the filter's quality
	Graphics.bind_stage(_stage, _sync_stage_size)
	_stage_view = TextureRect.new()
	_stage_view.texture = _stage.get_texture()
	_stage_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_stage_view.stretch_mode = TextureRect.STRETCH_SCALE
	#the backdrop must never eat input: a fullscreen Control's default MOUSE_FILTER_STOP swallows clicks
	#that miss a panel
	_stage_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_view.visible = false
	_stage_due = true
	add_child(_stage_view)
	move_child(_stage_view, 0)       # the stage is the backdrop, always
	#The look (see filters.gd). The stage view is the one place the whole show is a single picture, so a
	#material here is a post-process over every scene at once and over nothing else (panels and the
	#karaoke line stay unfiltered).
	Director.filters_changed.connect(_sync_filters)
	#...and the look goes up and down with the picture's own fades
	Director.picture_lit.connect(func(light: float) -> void: Filters.light(_stage_view, light))
	get_viewport().size_changed.connect(_follow_room)
	#...and when the show's frame changes (a portrait note, a format without one): the stage refits
	Director.frame_changed.connect(_sync_stage_size)
	_sync_format()
	#every scene gets a fresh measurement, so a light scene after a heavy one is not held at the old
	#level while the sparse active samples forgive (~15 s)
	Director.scene_cut.connect(func() -> void:
		_slow_said = false
		if _governor.cut():
			_stage.process_mode = Node.PROCESS_MODE_INHERIT
			_stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			print("ghost: stage governor -> level 0 (scene cut)"))
	get_tree().process_frame.connect(_frame_begins)
	# (made partway through a frame: it counts from here, never from the app's launch)
	_frame_begins()
	RenderingServer.frame_pre_draw.connect(_frame_handed)
	_sync_stage_size()
	return _stage


# A paused show can be looked over ([StageLook]), in whichever process it plays.
func _look_over() -> void:
	if get_node_or_null("StageLook") == null:
		var look := StageLook.new()
		look.name = "StageLook"
		add_child(look)


func _frame_begins() -> void:
	_frame_began = Time.get_ticks_usec()


## Every `_process` and `_draw` of this frame has run, and nothing has been waited for yet.
func _frame_handed() -> void:
	_frame_own_ms = float(Time.get_ticks_usec() - _frame_began) / 1000.0


## Hand the Director's look to the stage view. Called when a filter changes, when the frame is
## resized, and once as the stage is built (an export render inherits the look through the same
## settings file).
func _sync_filters() -> void:
	if _stage_view == null or not is_instance_valid(_stage_view):
		return
	var look := Director.resolved_filters()
	Filters.apply(_stage_view, look, _stage_view.size, Director.picture_light)
	#Said once per change, not per call (this is reached by every window resize and every frame of a
	#dial being dragged): it tells a render's log what look it inherited.
	var said := Filters.describe(Director.resolved_filters(false))
	if said != _filter_said:
		_filter_said = said
		print("ghost: look %s" % said)


## A render that cannot go on to be the show: say why - on stderr, and to the exporter through `--fault-file` - and quit
## non-zero. Movie Maker closes its file as the engine quits; the exporter throws it away.
func _stop_export(why: String) -> void:
	printerr("ghost: EXPORT STOPPED - " + why)
	if not _fault_file.is_empty():
		Files.write_text(_fault_file, why)
	if _render_audit != null:
		_render_audit.call(&"finish")
	get_tree().quit(3)


## Say so when the show's clock stops while the render keeps writing frames. Reports the first frame
## of a stall and again when it ends, with what the audio player was doing: `Spectrum` takes the clock
## from `get_playback_position()`, and a stopped player and one reporting a position that does not
## move look identical in the video.
func _watch_render_clock(delta: float) -> void:
	var t := Spectrum.current.time
	_clock_frames += 1
	if t > _clock_t + 0.0001:
		if _clock_stuck >= CLOCK_STALL_WARN:
			print("ghost: CLOCK RESUMED at %.2fs after %.2fs of render (%d frames) held at %.2fs"
				% [t, _clock_stuck, _clock_frames, _clock_t])
		_clock_t = t
		_clock_stuck = 0.0
		_clock_frames = 0
		return
	_clock_stuck += delta
	#Once per stall, on the frame it crosses the threshold.
	if _clock_stuck >= CLOCK_STALL_WARN and _clock_stuck - delta < CLOCK_STALL_WARN:
		var pos := -1.0
		var playing := false
		if Spectrum._player != null:
			playing = Spectrum._player.playing
			pos = Spectrum._player.get_playback_position()
		print("ghost: CLOCK STALLED at %.2fs (%d frames) - player.playing=%s position=%.3f"
			% [_clock_t, _clock_frames, str(playing), pos])


## Rebuild the format if the setting changed since the last session. Director.set_format says the
## change lands on the next session, and this is where that happens: the stage is built once and
## reused for every take.
func _sync_format() -> void:
	var want := Director.resolved_format()
	if _format != null and is_instance_valid(_format):
		if _format.key == want and not _format.given_up:
			return
		_format.retire()
	_format = Format.make(want)
	_format.mount(_stage)
	_slow_said = false
	print("ghost: format '%s'" % _format.key)


## The ghost beside a portrait picture in a wide render ([GhostSides]): as the live viewer draws it, with a view every frame,
## over the window with the picture where [method _frame_rect] puts it.
func _ghost_beside() -> void:
	var sides := _script(GHOST_SIDES).new() as Control
	add_child(sides)
	var place := func() -> void: sides.call(&"place", Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size), _frame_rect())
	place.call()
	get_viewport().size_changed.connect(place)
	var eye := _script(GHOST_EYE).new(Callable(sides, &"take"), func() -> bool: return true) as Node
	eye.set(&"every", 0.0)
	add_child(eye)
	sides.set(&"light", Director.picture_light)
	Director.picture_lit.connect(func(light: float) -> void: sides.set(&"light", light))


## The stage shown in the room there is and drawn at its size, now: a show's frame changed, a resolution was chosen.
func _sync_stage_size() -> void:
	if _stage == null:
		return
	_place_stage()
	_fit_stage()


## The window or what stands beside the show changed its size, as it does many times a frame while an edge is dragged: the
## picture is scaled to the room at once, and the stage drawn at the room's size once it is still ([StageFit]). A render's
## frames are all the film's: it is sized at once.
func _follow_room() -> void:
	if _front != null and not _note.is_empty():
		var r := _frame_rect()
		Director.frame_rect = r
		_front.place(r)
	if _stage == null:
		return
	if _export_mode or not Engine.get_write_movie_path().is_empty():
		_sync_stage_size()
		return
	_place_stage()
	_stage_fit.moved()


## The stage's picture laid in the room there is, whatever size it is drawn at, and what lies over it with it.
func _place_stage() -> void:
	var r := _frame_rect()
	_stage_view.position = r.position
	_stage_view.size = r.size
	Director.frame_rect = r
	_sync_filters()
	if _subtitles != null and is_instance_valid(_subtitles):
		_subtitles.frame_rect = r


## The stage drawn at the size it is shown at. EVERY BUFFER IT HAS IS MADE AGAIN: never called from what a drag repeats.
func _fit_stage() -> void:
	_stage_fit.fitted()
	#The stage is drawn at the Graphics menu's Resolution row: the frame's own canvas units unless
	#chosen. What is on the stage is told the stage's size, what lies over it the frame's. Units of the
	#canvas a unit to a unit: an interface drawn larger (UiScale) has fewer of them, never a coarser show.
	_stage.size = Graphics.stage_size(_stage_view.size * get_window().content_scale_factor)
	# new buffers are empty: drawn this frame, though the governor has the stage sit it out
	if _stage.render_target_update_mode != SubViewport.UPDATE_ALWAYS:
		_stage.render_target_update_mode = SubViewport.UPDATE_ONCE
	if _format != null and is_instance_valid(_format):
		_format.on_stage_resized(Vector2(_stage.size))


## The preview is the frame: the stage is the show's frame - 16:9, or 9:16 for a
## portrait show - as large as the window holds it, centered, black beside it, so what is seen is what
## an export renders. In an export the window is the frame, and this is the whole of it.
##
## What is docked under the show, or stands open beside it, takes its room from it ([member
## Chrome.stage_bottom], [member Chrome.stage_side]): with the timeline or the storyboard's editor open the
## frame is fitted above it, and with a side panel open beside it - the whole window once the panel
## is hidden. Nothing claims any otherwise, and the fit is the window's; an export's is always the window.
func _frame_rect() -> Rect2:
	var vis := get_viewport().get_visible_rect().size
	var left := 0.0
	if _chrome != null and is_instance_valid(_chrome) and not _export_mode:
		if _chrome.stage_bottom > 0.0:
			vis.y = maxf(vis.y * 0.3, vis.y - _chrome.stage_bottom)
		if _chrome.stage_side > 0.0:
			left = minf(_chrome.stage_side, vis.x * 0.7)
	var whole := vis.x
	var room := Vector2(vis.x - left, vis.y)
	var fs := Vector2(Format.FRAME_SIZES[Director.shown_frame()])
	var k := minf(room.x / fs.x, room.y / fs.y)
	var size := (fs * k).round()
	return Accessibility.turned(Rect2((Vector2(left, 0.0) + (room - size) * 0.5).round(), size), whole)


func _process(delta: float) -> void:
	# Pictures and agents' jobs are noticed here, before anything else can return early: this is the only `_process` that is
	# always running.
	Illustrations.pump()
	# ...and every other agent's writing and painting (the Table mode's episodes).
	Asking.jobs().pump()
	# the stage shown once the show put up on it has been advanced a frame: never the parts a format mounts, bare
	if _stage_due and Director.has_advanced():
		_stage_due = false
		_stage_view.visible = true
	if _clock_watch:
		_watch_render_clock(delta)
	if _until > 0.0 and Spectrum.current.time >= _until:
		print("ghost: --until %.1fs reached" % _until)
		if _render_audit != null:
			_render_audit.call(&"finish")
		get_tree().quit()
		return
	if _audit_run:
		if _audit_parted:
			get_tree().quit()
		return
	if _export_mode:
		if _draw_watch.step(Engine.get_frames_drawn(), delta, Spectrum.current.time):
			_stop_export("its window stopped drawing at %s (on %s): the screen was locked, or the window hidden, covered or minimized"
				% [Clock.text(_draw_watch.first_at), DisplayServer.get_name()])
			return
		_status_t += delta
		if _status_t >= 0.3:
			_status_t = 0.0
			var length := Spectrum.song_length()
			if length > 0.0:
				Bake.write_progress(Spectrum.current.time / length)
		return
	#The stage governor spaces out the stage's frames, never the UI's: a heavy scene blocks the whole main
	#loop for its full cost (stage_governor.gd). It is handed what the frame before cost this thread; a
	#frame that is slow for the graphics card's sake is not spaced out, and is said. Not while Movie Maker
	#records: every frame is one fixed step of show time, and a skipped stage frame would be held as a still.
	if _stage == null or not Engine.get_write_movie_path().is_empty():
		return
	if _governor.step(_frame_own_ms, delta):
		print("ghost: stage governor -> level %d (the stage costs this thread %.0f ms a frame, the rest %.0f)"
			% [_governor.level, _governor.stage_ms(), _governor.idle])
	# ...a frame it sits out at any level, one it measures the rest by at level 0 too
	if not _governor.active:
		_stage.process_mode = Node.PROCESS_MODE_DISABLED
	else:
		_stage.process_mode = Node.PROCESS_MODE_INHERIT
		if _governor.level > 0:
			_stage.render_target_update_mode = SubViewport.UPDATE_ONCE
		elif _stage.render_target_update_mode != SubViewport.UPDATE_ALWAYS:
			_stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	if _stage_fit.step(delta):
		_fit_stage()
	_ease_detail(delta)
	_say_slow_frames(delta)


# How much of a wide world is drawn: as the Graphics menu's Far detail says, or by what its frames cost while it plays
# ([DetailGovernor]). Nothing is measured where nothing is drawn in tiers.
func _ease_detail(delta: float) -> void:
	var asked: Variant = Graphics.value("detail")
	var governs := WorldTiers.shown() and asked != null and int(asked) < 0
	if governs != _detail_on:
		_detail_on = governs
		_detail.begin()
		Graphics.measure(governs, "detail")
	elif governs and Spectrum.transport_playing() \
			and _detail.step(Graphics.stage_ms(), Graphics.stage_cpu_ms() + _frame_own_ms, delta, WorldTiers.levels):
		print("ghost: far detail -> level %d of %d (a frame costs %.0f ms: the graphics card %.1f, the renderer %.1f, the show %.1f; frames are %.0f ms apart)"
			% [_detail.level, WorldTiers.levels, _detail.cost, Graphics.stage_ms(), Graphics.stage_cpu_ms(), _frame_own_ms, delta
				* 1000.0])
	WorldTiers.eased = _detail.level if governs else maxi(int(asked), 0) if asked != null else 0


## Said once a scene: frames are slow and this thread is not why, so the governor spaces nothing out.
## Reports what the stage took of the graphics card's time, measured for a second first.
func _say_slow_frames(delta: float) -> void:
	if _slow_said:
		return
	if not _governor.slow_elsewhere:
		if _slow_t >= 0.0:
			_slow_t = -1.0
			Graphics.measure(false, "governor")
		return
	if _slow_t < 0.0:
		_slow_t = 0.0
		Graphics.measure(true, "governor")
		return
	_slow_t += delta
	if _slow_t < 1.0:
		return
	_slow_said = true
	_slow_t = -1.0
	print("ghost: frames are %.0f ms apart and this thread spends %.0f ms of that: the rest is waited for - the graphics card (the stage, %d x %d, takes %.1f ms of its time a frame; something else may be using it) or the display. The stage is not held back for it."
		% [_governor.whole, _governor.cost, _stage.size.x, _stage.size.y, Graphics.stage_ms()])
	Graphics.measure(false, "governor")


## How long a close may take before it is made hard ([method _arm_close_watch]): the reap waits up to 3 s for its sweep.
const CLOSE_GRACE_MS := 8000
## How long a close waits for what workers are at, everything saved by then.
const CLOSE_WORK_MS := 500
var _close_watch: Thread = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_arm_close_watch()
		#Deferred: this notification is still propagating, so the children are locked ("calling or
		#emitting") and freeing them here errors. One idle frame later they are free to free.
		call_deferred("_shutdown")


## A close that does not finish (an `_exit_tree` waiting on a thread that never ends, the app's thread stuck) is made hard
## from a thread of its own after [constant CLOSE_GRACE_MS]: the same SIGKILL the clean close ends in, and every child goes
## with the app (the death pact and the guardian, [Subprocess]).
func _arm_close_watch() -> void:
	if _close_watch != null:
		return
	_close_watch = Thread.new()
	_close_watch.start(func() -> void:
		OS.delay_msec(CLOSE_GRACE_MS)
		print("ghost: closing took more than %d s - quitting hard" % (CLOSE_GRACE_MS / 1000))
		OS.kill(OS.get_process_id()))


## Workaround: with audio input enabled (the voice sampler's microphone; project.godot
## driver/enable_input) the engine's audio-driver teardown aborts in glibc on this system (PipeWire
## input stream finalization). App state persists on change and the stateful editors save in
## _exit_tree, so: free main's children (their save hooks run), then leave without the driver teardown.
## GHOST_CLEAN_EXIT=1 restores the normal quit path for debugging; remove when upstream is fixed.
func _shutdown() -> void:
	_arm_close_watch()
	if not OS.get_environment("GHOST_CLEAN_EXIT").is_empty():
		get_tree().quit()
		return
	#queue_free, never free(): something in the tree is mid-call at close time and free() errors on
	#locked objects; the end-of-frame free still runs every _exit_tree save hook.
	for child in get_children():
		child.queue_free()
	await get_tree().process_frame
	#Must be here, before the hard exit: `OS.kill(OS.get_process_id())` is a SIGKILL on ourselves, so no
	#autoload `_exit_tree` and no engine child reaping runs, and every background program ghost started
	#(bake, Movie Maker render, ffmpeg, mask prep, voice host) would be inherited by init and carry on.
	#This function is the single funnel for both ways out (the close request and Escape, which raises no
	#WM_CLOSE_REQUEST). `Subprocess` also binds each child to this process in the kernel, which covers a
	#ghost killed from outside.
	History.leave()
	Subprocess.reap_all()
	if not Workers.settle(CLOSE_WORK_MS):
		print("ghost: work still going was left as the app closed")
	#Likewise the --live-tap recording: Spectrum writes it in _exit_tree, which the hard exit never reaches.
	Spectrum._write_tap()
	_script(SUCCESSOR).call(&"left")
	print("ghost: bye (hard exit - audio-input teardown workaround, see main._shutdown)")
	OS.kill(OS.get_process_id())


func _unhandled_input(event: InputEvent) -> void:
	var ke := event as InputEventKey
	if ke != null and ke.pressed and _zooms(ke):
		get_viewport().set_input_as_handled()
		return
	if ke != null and ke.pressed and not ke.echo:
		match ke.keycode:
			KEY_F1:
				#the keys, every one (KeysWindow; a note's panel has it behind its "?"). Masking's F1 is its own,
				#taken before it reaches here.
				if _chrome != null and is_instance_valid(_chrome):
					KeysWindow.toggle(self)
			KEY_F11:
				_toggle_fullscreen()
			KEY_N:
				#Skip a scene. Space is the transport's everywhere (transport.gd). Mask mode never attaches the
				#Director, so a skip there would be meaningless.
				if _mask_editor == null or not is_instance_valid(_mask_editor):
					Director.next()
			KEY_ESCAPE:
				#the keys first, when they are up behind a click elsewhere: an Esc meant for them never quits
				var keys := get_tree().get_first_node_in_group(KeysWindow.GROUP) as Window
				if keys != null:
					keys.hide()
					return
				call_deferred("_shutdown")   # outside the input propagation
											 # (children are locked during it)


func _provision(scope: String) -> void:
	if not scope in ["all", "update"] and Deps.entry(scope).is_empty():
		scope = ""
	print("ghost: provisioning %s" % ("everything" if scope == "all"
		else "updates" if scope == "update" else "the core (uv, FFmpeg, Python)" if scope.is_empty()
		else "the core and %s" % String(Deps.entry(scope).get("name", scope))))
	var ok: bool = await Provisioner.run_cli(scope)
	print("")
	print(Deps.format_report())
	get_tree().quit(0 if ok else 1)


func _arg_value(args: PackedStringArray, flag: String) -> String:
	var i := args.find(flag)
	if i >= 0 and i + 1 < args.size():
		return args[i + 1]
	return ""


## The reading: a note read in its voices (a neural one the voice host makes, or Ghost Notes' own formant
## voice), run by [ReadingPanel].
##
## [param workspace] is which one the panel runs: a note read aloud, or a show of cards, whose reading
## is written by agents (its episode is a card on the same panel) - the same stream, export and
## subtitles.
func _open_reading(workspace := "reading") -> void:
	var editor := _made(READING_PANEL, {"workspace": workspace, "note_path": _note, "note_moved": note_moved,
		"reopen": reopen_note, "begin_stream": _begin_generative_stream, "end_stream": _end_generative_stream,
		"begin_take": _begin_generative_take,
		"away": _front.send if _front != null and not _note.is_empty() else Callable()})
	_generative = editor
	add_child(editor)
	_feedback = _chrome.attach_feedback()
	_entered_mode()
	if await _stands(editor):
		_hand_exporter({"take_provider": Callable(editor, &"export_take"), "take_first": true,
			"take_ready": Callable(editor, &"can_export_take"), "name_provider": Callable(editor, &"export_name"),
			"upload_provider": Callable(editor, &"upload_meta"), "show_provider": Callable(editor, &"show_plan"),
			"blocked_provider": Callable(editor, &"export_blocked"),
			"exports_provider": Callable(editor, &"exports"), "beside_provider": Callable(editor, &"beside_files"),
			"beside_ready": Callable(editor, &"has_beside")})


# Whether [param panel], a note's, is still the one open once it stands whole ([member ReadingPanel.up]): at once where it is
# built at once.
func _stands(panel: Node) -> bool:
	if panel.get(&"up") == false:
		await Signal(panel, &"came_up")
	return panel == _generative or panel == _note_panel


## One session for the whole chapter: a generator playback lets the editor push each chunk's PCM into a
## single continuous stream, so the show sees one unbroken take however many chunks it was made from
## (the Director does not re-cut, nor the harmonic seed re-derive, per chunk). Subtitles ride the same
## array, which Subtitles.words allows to keep growing.
## The closing half of _begin_generative_stream: lets go of everything it attaches - the stage, the
## audio stream and the subtitle overlay - so the editor's Stop can end a reading.
func _end_generative_stream() -> void:
	Director.detach()
	Spectrum.stop()
	_hide_stage()
	if _subtitles != null and is_instance_valid(_subtitles):
		_subtitles.queue_free()
	_subtitles = null
	if _generative != null and is_instance_valid(_generative):
		_generative.set(&"subtitles", null)


func _begin_generative_stream(fp: int, sr: int, words: Array) -> AudioStreamGeneratorPlayback:
	#Tear down first: this is called again every time the reading restarts (new text, voice or tone), and
	#a fresh Director stage must not be attached on top of the previous one.
	#A pause stays: a reading sought to while paused begins again paused (ReadingStream.seek_now)
	var held := Spectrum.paused
	Director.detach()
	Spectrum.stop()
	Spectrum.set_paused(held)
	var pb: AudioStreamGeneratorPlayback = Spectrum.begin_stream(fp, sr)
	#The reading's show is the note's: a Format attached puts the stage up, a Storyboard is what it
	#walks - and a voice alone is heard, with its words over an empty frame
	_attach_show(_generative.call(&"show_plan") if _generative != null and is_instance_valid(_generative)
		else {"picture": true})
	if _subtitles != null and is_instance_valid(_subtitles):
		_subtitles.queue_free()
	var subs := preload("res://src/show/subtitles.gd").new()
	subs.words = words          # shared by reference; the editor appends to it
	if _generative != null and is_instance_valid(_generative) and _generative.has_method("book_document"):
		subs.document = _generative.call(&"book_document")
	_subtitles = subs
	add_child(subs)
	_bind_captions(subs)
	if _generative != null and is_instance_valid(_generative):
		_generative.set(&"subtitles", subs)   # the editor re-bases its clock per frame
	return pb


## The reading's kept take, played whole ([method ReadingStream.play]): the file at
## [param path] opened as a render opens it ([method _begin_session]'s steps) - its bookend and words
## its sidecar's, the show the reading's - so a seek is a seek inside one file and the live show is the
## export's. False when it would not load (nothing is left playing).
func _begin_generative_take(path: String) -> bool:
	Director.detach()
	Spectrum.stop()
	Spectrum.lead_in = Director.intro_hold
	Spectrum.tail = Director.outro_hold
	Director.part_way = false      # a file plays its own clock: sought within, never begun again
	Spectrum.begin(path)
	if not Spectrum.has_audio() or Spectrum.audio_path() != path:
		Spectrum.stop()
		return false
	_attach_show(_generative.call(&"show_plan") if _generative != null and is_instance_valid(_generative)
		else {"picture": true})
	_attach_subtitles()
	if _generative != null and is_instance_valid(_generative):
		_generative.set(&"subtitles", _subtitles)
	return true


## Karaoke subtitles are session content, not editor chrome: whenever the session's audio has a sidecar
## timing map (a voice's take), attach the overlay - live sessions, reopened takes and export renders.
## Music without a sidecar gets nothing.
func _attach_subtitles() -> void:
	if _subtitles != null and is_instance_valid(_subtitles):
		_subtitles.queue_free()
	_subtitles = null
	var side: String = Subtitles.sidecar_for(Spectrum.audio_path())
	if side.is_empty():
		return
	var subs := preload("res://src/show/subtitles.gd").new()
	if subs.load_sidecar(side):
		# a sidecar times its words in its file's own seconds: where the intro is held before the file plays (a song's),
		# the session clock runs that far ahead of them (a reading bakes its intro into its take, and has none)
		subs.time_base = 0.0 if Spectrum.bookend_baked else Spectrum.lead_in
		_subtitles = subs
		add_child(subs)
		_bind_captions(subs)
		print("ghost: subtitles attached (%d words)" % (subs.words as Array).size())


## Hand a fresh caption source to the format. One that prints the words itself (the book) answers
## true, and the overlay then stops drawing; its clock and cursor keep running, because that format
## reads them.
func _bind_captions(subs: Subtitles) -> void:
	subs.frame_rect = _frame_rect()      # the subtitles lay out in the frame, not the window
	if _format != null and is_instance_valid(_format) and _format.bind_captions(subs):
		subs.overlay_hidden = true
	subs.show_other()


## --mask-render <session.json>: the export relaunch. No notes list, no Director - just the clip,
## shader and audio, autoplaying, quitting when the audio ends (mirrors _export_mode, one layer down).
func _begin_mask_render(session_path: String) -> void:
	var editor := _made(MASK_EDITOR, {"render_mode": true})
	add_child(editor)
	editor.call(&"open_source", session_path)


## --mask-edit [path]: the interactive editor. `path` is a session .json, a raw source video
## (transcoded once and cached), or empty (its panel asks for one). [param note] is the note it is,
## where a clip chosen in the editor is written.
func _open_mask_editor(path: String, note := "") -> void:
	var editor := _made(MASK_EDITOR, {"note_path": note, "reopen": reopen_note})
	_mask_editor = editor
	add_child(editor)
	editor.call(&"open_source", path)
	_entered_mode()


## Ctrl+= and Ctrl+- (Cmd on a Mac; the keypad's too) draw the interface a step larger or smaller, Ctrl+0 at this
## screen's own size again ([UiScale]); what it is now is said for a moment. True when [param k] was one of them.
func _zooms(k: InputEventKey) -> bool:
	if not k.is_command_or_control_pressed() or k.alt_pressed:
		return false
	var by := 0
	match k.keycode:
		KEY_EQUAL, KEY_PLUS, KEY_KP_ADD:
			by = 1
		KEY_MINUS, KEY_KP_SUBTRACT:
			by = -1
		KEY_0, KEY_KP_0:
			by = 0
		_:
			return false
	var said := UiScale.step(by)
	if said.is_empty():
		return false
	_say_for_a_moment(said)
	return true


var _moment: Label = null
var _moment_tween: Tween = null


## [param text] in the middle of the window for a moment, over everything (the interface's size as it changes).
func _say_for_a_moment(text: String) -> void:
	if _moment == null or not is_instance_valid(_moment):
		var layer := CanvasLayer.new()
		layer.layer = 254
		add_child(layer)
		_moment = Label.new()
		_moment.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_moment.add_theme_font_size_override("font_size", 15)
		var sb := Controls.box(Color(0.07, 0.08, 0.11), 6, Color(0.18, 0.21, 0.27), 1)
		sb.set_content_margin_all(12)
		_moment.add_theme_stylebox_override("normal", sb)
		_moment.set_anchors_preset(Control.PRESET_CENTER)
		_moment.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_moment.grow_vertical = Control.GROW_DIRECTION_BOTH
		layer.add_child(_moment)
	_moment.text = text
	_moment.offset_left = 0
	_moment.offset_right = 0
	_moment.offset_top = 0
	_moment.offset_bottom = 0
	_moment.modulate.a = 1.0
	if _moment_tween != null and _moment_tween.is_valid():
		_moment_tween.kill()
	_moment_tween = create_tween()
	_moment_tween.tween_interval(1.4)
	_moment_tween.tween_property(_moment, "modulate:a", 0.0, 0.4)


## A key pressed in a window the app opened ([WindowKeys]): F11 is full screen there as in the app's own window. Whether it took
## the key.
func _window_key(_w: Window, ke: InputEventKey) -> bool:
	if ke.keycode != KEY_F11:
		return false
	_toggle_fullscreen()
	return true


func _toggle_fullscreen() -> void:
	var mode := DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


## The Dex's actors as a script's writer is told them ([method SampleBank.told]), its script loaded by path.
func _actors_told() -> Array:
	return load("res://src/voice/sample_bank.gd").call("told")
