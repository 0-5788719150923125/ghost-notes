extends CanvasLayer
class_name Exporter

## Exporter - renders the visualization to a video in the background, as separate processes polled by PID.
##
## Persistent (main creates it once, never frees it), so an in-flight export and its status survive the song ending and the
## return to the home screen. The Export button asks for a quality (720p@30 / 1080p@60 / 1440p@60 / 4K@60) and
## a path, then:
##
##   1. Bake (headless): a one-shot `bake_runner` process analyzes the song into a spectrum cache, kept per song.
##   2. Render (Movie Maker): a second process loads the cache (`--bake-file`) and records the visualization and audio to a
##      scratch AVI. Its window is moved off-screen by main.
##   3. Transcode (ffmpeg): the AVI is encoded to the chosen MP4 (H.264 + AAC) while it is written; on Linux what has been
##      encoded is given back as it goes and the scratch leaves the folder (see [member _live_encode]). Godot writes only
##      AVI, whose 32-bit RIFF sizes corrupt past ~4 GB; the MP4 uses 64-bit offsets and is far smaller.
##   4. Upload (only an export the note's Upload card sends somewhere): the saved MP4 goes up as the card
##      describes it, see [member upload_provider], [YouTubeCard], youtube.gd and tiktok.gd - to YouTube, then to TikTok,
##      as its targets say. YouTube's sign-in is settled as the export starts, beside the render; TikTok's is the card's,
##      and an export it is not ready for is refused before it renders. The menu says nothing of either: the card holds the
##      choice, the clients, the sign-ins and a waiting upload's resume.
##
## ONE TAKE, AS MANY VIDEOS AS ARE ASKED FOR: where the Upload card lists exports ([ExportList], [member exports_provider]) the
## button offers those, each by name or all of them, and no quality: each is rendered, encoded and sent up in turn
## ([member _plans]), in its own frame. The longest is how long the show plays ([method Director.played_length]); a shorter one
## is that take's opening: rendered as the show at its own length, outro and all, and cut there, what sounds on under it going
## out as its picture does ([method cut_fade]).
##
## Status ("Analyzing… / Rendering… / Finalizing… / Saved ✓") shows in the main window, and is logged ([StatusLog]); a line saying
## how an export ended stays until the window has been looked at ([method RowStatus.window_seen]). An export audits nothing: the
## show is audited before it, on the note's Pipeline card ([AuditSteps]).

const Bake := preload("res://src/audio/bake.gd")
const YouTube := preload("res://src/export/youtube.gd")
const TikTok := preload("res://src/export/tiktok.gd")
## What the ⤓ says on hover once there is something to render.
const READY_TIP := "Render the note's video to a file, in the background"
## The color of a line saying an export ended well.
const SAID_DONE := Color(0.82, 0.95, 0.86)

# Output quality presets, offered when the Export button is pressed. `w`/`h` is the file's resolution and `fps` what Movie
# Maker records at.
#
# `ss` is the supersample factor: the render runs at ss x the output and ffmpeg resolves it back down. This is the only
# antialiasing there is: everything is drawn as flat CanvasItem triangles (see TriBatch), a wireframe edge is a thin quad,
# and Godot's msaa_2d is inert in the export (frames at msaa_2d 0, 4x and 8x are byte-identical). At 1.5x the excess energy
# near Nyquist falls from +114% to +16% of ground truth before the codec, and edge pixels with no partial coverage from
# 61-73% to 12-19%.
#
# 1.5x rather than 2x because the cost is the scratch file, not time: the MJPEG intermediate grows 80%, which pulls Godot's
# 4 GiB AVI wrap in from ~5.7 to ~3.1 minutes of 60 fps video (2x wraps at ~2.0 minutes). 4K stays native: 1.5x of it wraps
# in about a minute.
#
# A render past the wrap is still whole: the encoder follows the AVI as it is written, while its header says "size unknown",
# and reads its chunks straight through ([method _start_transcode] with `follow`); one encoded after the render has its
# wrapped sizes repaired first ([method _repair_avi_sizes]). 4K at 60 fps passes 4 GiB in under two minutes, landscape or
# portrait, and a long 4K export is made whole this way. A frame's cost is mostly the show's, not its pixels': a 4K export
# renders about as fast as a 1080p one, both near 13x real time.
#
# The encode is x264 at one quality for every preset ([method transcode_args]), which picks the H.264 level from the size and
# rate: 5.2 for 4K at 60 fps in either orientation (32400 macroblocks a frame), 5.1 for 1440 x 2560 at 60.
const QUALITIES := [
	{"label": "720p · 30 fps  (HD, smaller file)", "w": 1280, "h": 720, "fps": 30, "tag": "720p", "ss": 1.5},
	{"label": "1080p · 60 fps  (Full HD)", "w": 1920, "h": 1080, "fps": 60, "tag": "1080p", "ss": 1.5},
	{"label": "1440p · 60 fps  (QHD)", "w": 2560, "h": 1440, "fps": 60, "tag": "1440p", "ss": 1.5},
	{"label": "4K · 60 fps  (UHD, full resolution)", "w": 3840, "h": 2160, "fps": 60, "tag": "4k", "ss": 1.0},
]
## The usual preset's place in every frame's list (Full HD at 60 fps), whose rate an audit counts frames at ([method
## AuditSteps.fps]).
const DEFAULT_QUALITY := 1
## The portrait presets: the landscape ones turned, smallest first. A portrait video
## longer than [constant SHORT_MAX] goes up to YouTube as a regular video, played at up to 2160 x 3840, and TikTok takes up
## to 4096 pixels a side. 1440 x 2560 is supersampled from 2160 x 3840 and 4K is native, so the two render alike: the 4K
## the sharper, the 1440 the smoother edges and the smaller file.
const PORTRAIT_QUALITIES := [
	{"label": "720 x 1280 · 30 fps  (portrait: Shorts, Reels, TikTok)", "w": 720, "h": 1280, "fps": 30, "tag": "720p-portrait",
		"ss": 1.5},
	{"label": "1080 x 1920 · 60 fps  (portrait, Full HD)", "w": 1080, "h": 1920, "fps": 60, "tag": "1080p-portrait", "ss": 1.5},
	{"label": "1440 x 2560 · 60 fps  (portrait, QHD)", "w": 1440, "h": 2560, "fps": 60, "tag": "1440p-portrait", "ss": 1.5},
	{"label": "2160 x 3840 · 60 fps  (portrait 4K, full resolution)", "w": 2160, "h": 3840, "fps": 60, "tag": "4k-portrait",
		"ss": 1.0},
]
## The standard (4:3) presets, an old screen's shape: a terminal's, a television's.
const STANDARD_QUALITIES := [
	{"label": "960 x 720 · 30 fps  (4:3, smaller file)", "w": 960, "h": 720, "fps": 30, "tag": "720p-standard", "ss": 1.5},
	{"label": "1440 x 1080 · 60 fps  (4:3, Full HD)", "w": 1440, "h": 1080, "fps": 60, "tag": "1080p-standard", "ss": 1.5},
]
## A portrait video longer than this is not a Short (seconds).
const SHORT_MAX := 180.0

## The menu's items where the note lists its exports: the first of them, and all of them.
const EXPORT_ID := 2000
const ALL_ID := 1002
## The quality menu's "A stretch again" ([method _ask_stretch]; [Stitch]).
const STRETCH_ID := 1001
## The status line's widest (see [method _place_status]).
const STATUS_W := 588.0
## What the status line says while Google's page is open. Its "Access blocked" page never comes back to Ghost Notes, so it is
## named before it is met.
const SIGN_WAIT := "⇪  Signing in to YouTube%s in the browser: choose the account that owns the channel, and allow uploads."
const SIGN_BLOCKED := (" \"Access blocked\"? While the Cloud project %s is in Testing, only its own test users sign in: add "
	+ "your account under Google Auth Platform, Audience, or pick another Client on the Upload card.")

## Set by a mode that owns its own export path (Masking: a headless relaunch against the session json), so the shared button
## steps aside. That mode builds its own button at the same bottom-right offsets; this layer is 250 and the editor's is 100,
## so without this the shared button would sit over the working one and eat its clicks.
var suppressed := false
## How far up the current mode has asked the bottom-right row to sit. See
## Chrome.bottom_inset.
var _inset := 0.0

var _btn: Button
var _status: Label
var _dialog: FileDialog
var _quality_menu: PopupMenu
## idle | baking | rendering | transcoding | stitching | upload_wait | uploading | done: a change is work begun or ended
## ([WorkWatch]).
var _state := "idle":
	set(v):
		if v != _state:
			_state = v
			WorkWatch.moved()
## A stretch rendered again ([Stitch]): {old, t0, t1, span} while one is under way, {} otherwise.
var _stretch := {}
var _stretch_dialog: ConfirmationDialog
var _stretch_old: LineEdit
var _stretch_from: LineEdit
var _stretch_to: LineEdit
var _stitch_steps: Array = []    # the ffmpeg runs still to go, each an argv
var _stitch_pid := -1
var _bake_pid := -1
var _render_pid := -1
var _transcode_pid := -1
## The sliding window. The transcode runs during the render, reading the AVI as Movie Maker writes it (`-follow`), and on
## Linux the bytes it has read are released from disk behind it (`fallocate --punch-hole`), so the scratch holds seconds of
## video, not the film.
var _live_encode := false        # the transcode is following the render
var _punched := 0                # bytes released from the head of the AVI so far
var _punch_t := 0.0
## The scratch also leaves the folder. A release frees blocks but cannot shorten the file: Movie Maker writes at its own
## offset, so the AVI's length still grows to the whole film, which is what a file manager shows. Once a release has worked,
## the name is unlinked. The render and the encoder go on through the handles they hold; ghost holds one more ([member _hold],
## reached by path as [member _held]) to measure and release through, and the kernel frees the file when the last closes.
var _hold: FileAccess = null
var _held := ""                  # /proc/<ghost>/fd/<n> for _hold; "" = reach the scratch by name
var _unlinked := false           # the scratch's name is gone from the folder
var _released := false           # some of it was given back, so it can never be encoded again
## True when this render runs on the real desktop rather than a display of its own, where burying the window corrupts the
## picture. Shown to the user before it can be spoiled.
var _note_no_virtual_display := false
var _on_virtual := false         # this render was started on a virtual display of its own
var _out := ""           # the final file the user chose (.mp4)
var _avi := ""           # the intermediate Movie Maker AVI (transcoded away, then deleted)
var _song := ""
var _cache := ""
var _done_t := 0.0
var _pct := 0            # last progress read from the render/bake process
var _song_dur := 0.0     # song length captured at export START (the live song may end mid-transcode)
var _quality: Dictionary = QUALITIES[DEFAULT_QUALITY]
var _announced := false  # one-shot console note the first time export becomes ready
var _note_t := 0.0       # countdown for self-clearing informational notes
var _prepping := false   # a provider take is rendering (async) - ignore re-clicks
var _stall_t := 0.0      # seconds since the render last showed ANY sign of life
var _stall_frac := -1.0  # high-water fractional progress the watchdog has seen
var _stall_size := 0     # high-water size of the movie file being written
var _yt: YouTube               # the sign-in and the upload
var _tk: TikTok                 # TikTok's sign-in and upload (tiktok.gd)
var _tiktok_next := false      # a TikTok upload is queued for this export, to go once YouTube's is done
var _tiktok_said := ""         # why this export's TikTok upload could not be queued
var _tiktok_before := ""       # what the line said of the rest of the export, kept while TikTok's goes
var _client_dialog: FileDialog # the Google client file, where the person has it already
var _setup: Window            # the steps that make a Google client ([GoogleSetup]), once asked for ([method _google])
var _client_then := Callable() # what an imported client leads on to
var _setup_sign := Callable() # what the last of those steps does
var _upload_this := false      # this export goes to YouTube once it is saved
var _upload_meta := {}         # what it goes up as: asked of the mode once the take was rendered
var _upload_file := ""         # the file going up (an earlier export's, on a resume)
var _thumb_why := ""           # why the YouTube card's thumbnail could not be had for it, "" when it could
var _sign := ""                # the sign-in an upload needs: "" | checking | client | signing_in | ok | failed
var _sign_why := ""
var _sign_attempt := 0         # which sign-in may still report: a newer one, or a cancel, moves it on
var _sign_then := Callable()   # what the sign-in leads on to, kept for "Try again"
var _sign_scopes: Array = []   # ...and what it asks Google for
var _sign_channel := ""        # ...and the channel it is for: "" for whichever the person picks
var _sign_named := ""          # ...called this, when the card knows
var _sign_through := ""        # ...the client the card picked, "" for the channel's own (YouTube.client_for)
var _sign_move := false        # ...and whether the person asked to sign a channel still signed in in again
var _sign_landed := ""         # the channel the last sign-in that settled is for
var _offered: Array = []       # the exports the menu lists
var _plans: Array = []         # the exports still to make ([ExportList]'s entries), after the one being made
var _plan := {}                # the one being made; {} for the show as it stands
var _later := false            # ...and it is not the first of them
var _cut_at := 0.0             # it ends here, faded out (seconds), 0 for the take's own end
var _first_said := ""          # what the line said as the one before ended, kept in front of this one's
var _whole_dur := 0.0          # the whole take's length, where this one is cut short of it

# The watchdog exists for one failure: a render that can never finish (the audio failed to load, so the session has no end
# and Movie Maker records silence until the disk fills). It must never fire on a render that is merely slow.
#
# Liveness is two fine-grained signals, the fractional playback position and the movie file growing on disk; either counts,
# with a long fuse. Integer percent is too coarse: one percent of a 344 s take is 3.4 s of video, which a heavy scene can
# spend over a minute producing.
const STALL_LIMIT := 300.0
## How long the following encoder waits on a file that has stopped growing before it decides the render is over
## (microseconds, ffmpeg's unit). A render that pauses longer is caught by [method _encoder_quit_early].
const FOLLOW_TIMEOUT_US := 60000000
## Seconds the render's virtual display outlives its last client (see [method virtual_display]).
const XVFB_LINGER := 10
## What a render on a virtual display is run with ([method virtual_display]): Mesa's Vulkan presenting to Xvfb by a copy, and
## a Wayland display that does not exist.
const VIRTUAL_ENV := ["MESA_VK_WSI_DEBUG=sw", "WAYLAND_DISPLAY=ghost-xvfb-only"]
## Where a render says why it stopped itself ([RenderWatch]; the render's `--fault-file`).
const FAULT_FILE := "user://export_fault.txt"
## What a render's engine says ([method Subprocess.own_log]).
const RENDER_LOG := "user://logs/render.log"
## The show settings a render is handed ([method Director.write_show_settings]), written as it starts.
const SHOW_FILE := "user://export_show.cfg"
## A video shorter than asked for by more than this many seconds, or 1% of it, is not saved as a success ([method is_short]).
const SHORT_SLACK := 2.0
## How long [method display_check] waits for ghost to come up on the virtual display and say where it is (seconds).
const DISPLAY_CHECK_S := 60
## The head of the AVI is never released: Movie Maker seeks back there to finish its header.
const PUNCH_KEEP := 1 << 20
## ...and the release stays this far behind the encoder's read position.
const PUNCH_BEHIND := 8 << 20
const STALL_MIN_GROWTH := 65536   # bytes; below this the file is not really moving

## A mode whose audio is made on demand (a reading: its voices are a function of its words and settings) registers a
## provider that renders the current take to disk and returns its path, so export works from the first moment.
var take_provider := Callable()

## The take provider makes the export's audio even while a file plays: a reading's kept take plays as a file ([method
## ReadingStream.play]), and its export still pins its episode and writes what goes with the take ([method
## ReadingPanel.export_take], which hands over the kept take).
var take_first := false

## Optional companion to [member take_provider]: true when the provider has something worth rendering (a reading: words and
## a voice to read them). When false the button grays out.
var take_ready := Callable()
## Why the note may not be exported yet, asked as the export is pressed: () -> String, "" for nothing in the way (what the show
## plays still being made - a render plays only what is made). Unset, nothing is.
var blocked_provider := Callable()

## What the video is called, when the mode knows: a name without an extension (an episode's title), or "" for the exporter's
## own `ghost_notes_<quality>`. Asked as the save dialog opens; goes through [method safe_name].
var name_provider := Callable()

## What an upload of the take at the given path says: `{title, description, chapters, tags, privacy, playlist,
## playlist_title, channel, channel_name, record}` - `channel` the id of the channel it goes to ("" when the note has none
## yet), `record` a file the upload's result is kept in - plus the thumbnail as the YouTube card chose it: `thumbnail` (a
## picture), `thumbnail_at` (a moment of the video to take a frame at) or neither, `thumbnail_why` saying why the choice
## could not be had. {} when nothing is to go up (no Upload card, or no export of it sent anywhere). Asked with "" as the
## save path is chosen, which decides whether this export goes up; asked again with the take once rendered, so a mode can
## time chapters from it.
var upload_provider := Callable()
## The videos the note is exported as: `() -> Array` of [ExportList]'s entries (the Upload card's). Unset or none, the button asks
## for a quality and the video is only saved.
var exports_provider := Callable()
## What goes beside a video, once it is saved: `(video, made, seconds) -> String` (awaited; what was written, in words), `made`
## the file the render kept what the show makes in ([MadeApart]); and whether there is anything to: `() -> bool`, asked once the
## take is rendered ([method ReadingPanel.beside_files]).
var beside_provider := Callable()
var beside_ready := Callable()
## What the note's show is (`() -> Dictionary`, a panel's `show_plan()`): the storyboard the render must walk comes from the
## note, not from what the Director holds (a reading that is not playing has let its storyboard go). Unset (the command
## line), the Director's own is used.
var show_provider := Callable()


## The group the session's exporter is found by ([method of]).
const GROUP := "ghost_exporter"


## The exporter in this tree, or null - for what sits beside it in `export/` and needs it (the YouTube card's sign-in).
static func of(n: Node) -> Exporter:
	if n == null or not n.is_inside_tree():
		return null
	return n.get_tree().get_first_node_in_group(GROUP) as Exporter


func _ready() -> void:
	add_to_group(GROUP)
	layer = 250          # above the notes list (200), so status shows there too
	# remove a stale override.cfg left by a killed render - never from a read-only process (a probe, the README's recording),
	# which may run beside the author's own export
	_clear_override()
	_build_ui()
	_place_status()
	get_viewport().size_changed.connect(_place_status)


## An export does not survive the app. Every step is a separate process (see the class doc) and `OS.create_process` detaches
## them, so on close the bake, the render and the transcode are stopped here. The pids go through [Subprocess], so `Boot`
## would reap them anyway; this does it first and also clears the render's `override.cfg`, which the generic reap cannot
## know about. The scratch AVI goes with the render: nothing resumes a render.
##
## WM_CLOSE_REQUEST reaches every node when the window is asked to close; EXIT_TREE covers programmatic quits. Both, because
## either can be the one that happens.
func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_CLOSE_REQUEST and what != NOTIFICATION_EXIT_TREE:
		return
	if _state == "idle" or _state == "done" or _state == "space_wait":
		return
	if _state in ["preparing", "upload_wait", "uploading", "tiktok"]:
		# the video is saved and the upload waits in pending.json: nothing to stop or clear
		print("ghost: upload interrupted - ghost is closing; resume it from a note's Upload card")
		return
	for pid: Variant in [_bake_pid, _render_pid, _transcode_pid]:
		Subprocess.stop(int(pid))
	_bake_pid = -1
	_render_pid = -1
	_transcode_pid = -1
	_clear_override()
	_drop_scratch()
	print("ghost: export stopped - ghost is closing")


func _build_ui() -> void:
	_btn = Button.new()
	_btn.icon = Icons.texture("render", 20)
	_btn.tooltip_text = READY_TIP
	_btn.focus_mode = Control.FOCUS_NONE
	_btn.custom_minimum_size = Vector2(40, 40)
	_btn.visible = false
	_btn.modulate.a = 0.0       # fade in elegantly when it becomes eligible
	_btn.pressed.connect(_on_export)
	# The row's (Chrome.row_button): hidden, it closes up rather than leaving a hole. With no Chrome (a test building an
	# exporter by hand), at its old slot in the row.
	var ch := Shell.of(self)
	if ch != null:
		ch.row_button(&"export", _btn)
	else:
		Shell.in_corner(_btn, 0.0, 1)
		add_child(_btn)

	_status = Label.new()
	_status.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_status.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	# wrapped, growing up and left, never toward the buttons or past the screen's edge (see _place_status)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_status.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_status.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	_status.add_theme_constant_override("shadow_offset_x", 1)
	_status.add_theme_constant_override("shadow_offset_y", 1)
	_status.visible = false
	add_child(_status)
	Accessibility.place(_status)
	_place_status()

	# Quality picker, shown first when Export is pressed, before the save dialog; filled for the show's frame as it opens.
	_quality_menu = PopupMenu.new()
	_fill_qualities("landscape")
	_quality_menu.id_pressed.connect(_on_quality)
	add_child(_quality_menu)
	_build_stretch_dialog()

	_dialog = FileDialog.new()
	_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_dialog.use_native_dialog = true
	_dialog.title = "Export video"
	_dialog.filters = PackedStringArray(["*.mp4 ; Video (MP4, H.264 + AAC)"])
	_dialog.current_file = "ghost_notes.mp4"
	# Default to the Downloads folder so an export lands somewhere predictable.
	var downloads := OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
	if not downloads.is_empty():
		_dialog.current_dir = downloads
	_dialog.size = Vector2i(800, 560)
	_dialog.file_selected.connect(_on_path)
	add_child(_dialog)

	# The author's Google client file, asked for the first time an upload is ticked and kept from then on (see youtube.gd).
	_client_dialog = FileDialog.new()
	_client_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_client_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_client_dialog.use_native_dialog = true
	_client_dialog.title = "Import your Google OAuth client (the JSON file from Google Cloud)"
	_client_dialog.filters = PackedStringArray(["*.json ; Google OAuth client (JSON)"])
	if not downloads.is_empty():
		_client_dialog.current_dir = downloads
	_client_dialog.size = Vector2i(800, 560)
	_client_dialog.file_selected.connect(_on_client_file)
	add_child(_client_dialog)
	_yt = YouTube.new()
	add_child(_yt)
	_tk = TikTok.new()
	add_child(_tk)
	# The sign-in, visible while it waits: the page can open behind another window, and Google's "Access blocked" never comes
	# back, so the person sees what is awaited.
	_build_space_dialog()


func _process(dt: float) -> void:
	match _state:
		"baking":
			if Subprocess.alive(_bake_pid):
				_poll_pct()
				_set_status("⏳  Analyzing audio…  %d%%" % _pct, Color(0.95, 0.92, 0.7))
			elif FileAccess.file_exists(_cache):
				_start_render()                  # bake finished -> render from the cache
			else:
				_fail("⚠  Bake failed (is ffmpeg on PATH?)")
		"rendering":
			_tick_render(dt)
		"transcoding":
			_tick_transcode(dt)
		"stitching":
			_tick_stitch()
		"preparing":
			_set_status("⇪  Taking the thumbnail for %s…" % _out.get_file(), Color(0.95, 0.92, 0.7))
		"upload_wait":
			# the video is saved and queued; it goes up once the sign-in settles
			match _sign:
				"ok":
					_run_upload()
				"failed":
					if YouTube.signed_in(str(YouTube.pending().get("channel", ""))):
						_run_upload()        # a sign-in is kept: what failed was reaching Google - try now
					else:
						_state = "done"
						_done_t = 60.0
						_set_status("⚠  Not uploaded: %s - resume it from the Upload card" % _sign_why,
							Color(1.0, 0.7, 0.6))
						_start_tiktok(_status.text)
				"client":
					_set_status("⇪  %s waits for your Google client file" % _upload_file.get_file(),
						Color(0.95, 0.92, 0.7))
				"signing_in":
					_set_status("⇪  %s waits for the YouTube sign-in in the browser" % _upload_file.get_file(),
						Color(0.95, 0.92, 0.7))
				_:
					_set_status("⇪  Checking the YouTube sign-in…", Color(0.95, 0.92, 0.7))
		"uploading":
			_set_status("⇪  Uploading %s to YouTube …  %d%%" % [_upload_file.get_file(),
				int(round(_yt.progress * 100.0))], Color(0.95, 0.92, 0.7))
		"tiktok":
			var said := ("⇪  TikTok is processing %s - this can take a few minutes" % _upload_file.get_file()) \
				if _tk.phase == "processing" else "⇪  Close the browser, and TikTok's page opens in it" \
				if _tk.page_held_up() else "⇪  Filling in TikTok's page - sign in there if it asks" \
				if _tk.phase == "filling" else ("⇪  Sending %s to TikTok …  %d%%" % [_upload_file.get_file(),
				int(round(float(_tk.progress) * 100.0))])
			_set_status((_tiktok_before + "   " if not _tiktok_before.is_empty() else "") + said, Color(0.95, 0.92, 0.7))
		"done":
			if not _plans.is_empty():
				_start_next()
				return
			if _window_seen():
				_done_t -= dt
			if _done_t <= 0.0:
				_status.visible = false
				_state = "idle"
	# the take renders with the state still idle: keep its line, and the sign-in beside it, current
	if _prepping and _upload_this:
		_set_status("⏳  Rendering the take…", Color(0.95, 0.92, 0.7))
	# The button fades in once eligible (idle, not mid-export, past the delay) and out otherwise.
	# an informational note (e.g. "nothing to export yet") clears itself
	if _note_t > 0.0 and _state == "idle":
		_note_t -= dt
		if _note_t <= 0.0:
			_status.visible = false
	# A panel open above the row (the log, the Assistant, the Environment) has the space the progress line uses: the line steps
	# aside while one is open.
	var ch := Shell.of(self)
	_status.modulate.a = 0.0 if ch != null and ch.panel_open() else 1.0
	if suppressed:
		_btn.visible = false
		_btn.modulate.a = 0.0
		# The status line stays: an export started before the mode took over is still running.
		return
	var want := _state == "idle" and _can_export()
	if want and not _announced:
		_announced = true
		print("ghost: export ready (⤓ bottom-right)")
	_btn.modulate.a = lerpf(_btn.modulate.a, 1.0 if want else 0.0, 1.0 - exp(-6.0 * dt))
	_btn.visible = _btn.modulate.a > 0.02
	# grayed, never gone: nothing to render yet
	var content := _has_content()
	_btn.disabled = not content
	_btn.tooltip_text = READY_TIP if content else (
		"Nothing to render yet - the voice needs words to read, and a moment to start" if take_provider.is_valid()
		else "Nothing to render yet - give the note a voice to read it, or a sound to play")


func _tick_render(dt: float) -> void:
	if not Subprocess.alive(_render_pid):
		_clear_override()                # render finished -> restore live resolution
		# A render that stopped itself said why ([RenderWatch]): what it wrote is not the show.
		var fault := RenderWatch.read_fault(fault_path())
		if not fault.is_empty():
			_refuse_render(fault)
			return
		# The render reports success only by PID exit; check it produced the AVI (a crashed Movie Maker exits too) before
		# transcoding nothing.
		if _live_encode:
			# the encoder has been following all along; it finishes by itself once the file stops growing (FOLLOW_TIMEOUT_US)
			_state = "transcoding"
		elif FileAccess.file_exists(_avi) and _file_size(_avi) > 65536:
			_repair_avi_sizes(_avi)
			_start_transcode()
		elif _on_virtual:
			# Godot that cannot start on the virtual display has nowhere else to go (see virtual_display)
			_fail("⚠  Render produced no file - it may not start on its display of its own: Setup's (⚙) xvfb-run row checks"
				+ " (see console)", true)
		else:
			_fail("⚠  Render produced no file (see console)")
		return
	_poll_pct()
	# stall watchdog (see the consts): alive = the playback position advanced at all, or the movie file grew
	_stall_t += dt
	var frac := Bake.read_progress()
	if frac > _stall_frac:
		_stall_frac = frac
		_stall_t = 0.0
	var sz := _scratch_len()
	if not _live_encode and _transcode_pid <= 0 and sz > 65536:
		_start_transcode(true)
	if _live_encode and not Subprocess.alive(_transcode_pid) and _riff_size() == 0:
		_encoder_quit_early()
		if _state != "rendering":
			return
	if _live_encode:
		_punch_t -= dt
		if _punch_t <= 0.0:
			_punch_t = 2.0
			_punch_behind_encoder()
	if sz > _stall_size + STALL_MIN_GROWTH:
		_stall_size = sz
		_stall_t = 0.0
	if _stall_t > STALL_LIMIT:
		Subprocess.stop(_render_pid)
		_clear_override()
		_drop_scratch()
		_fail("⚠  Render stalled at %d%% - frozen for %d min (see console)"
			% [_pct, int(STALL_LIMIT / 60.0)])
		push_warning("ghost export: render stalled (no frames, no progress); killed pid %d"
			% _render_pid)
		return
	# one decimal: whole percents on a long take sit still for minutes on heavy scenes, which reads as a freeze
	# the warning rides the progress line: it is the only text on screen for hours
	var how := " …  %.1f%%" % (maxf(_stall_frac, 0.0) * 100.0)
	if _note_no_virtual_display:
		how += "   ⚠ leave the render window visible"
	_watch_space(dt)
	how += _space_note
	_set_status("⏺  Rendering %s%s" % [_out.get_file(), how],
		Color(0.95, 0.92, 0.7))


func _tick_transcode(dt: float) -> void:
	if Subprocess.alive(_transcode_pid):
		_watch_space(dt)
		_set_status("⏳  Finalizing %s …  %d%%%s" % [_out.get_file(), _read_transcode_pct(), _space_note],
			Color(0.95, 0.92, 0.7))
		return
	_space_note = ""
	if _space_dialog != null and _space_dialog.visible:
		_space_dialog.hide()
	var made := FileAccess.file_exists(_out) and _file_size(_out) > 4096
	# A file that plays is not yet the show: one shorter than asked for is kept to look at, never put back or uploaded.
	var short := _shortfall() if made else ""
	if not short.is_empty():
		_drop_scratch()
		_plans = []
		var not_done := ("not put back into " + String(_stretch["old"]).get_file()) if not _stretch.is_empty() else "not uploaded"
		_fail("⚠  %s - kept at %s, %s" % [short, _out, not_done], true)
	elif made and not _stretch.is_empty():
		_drop_scratch()
		_start_stitch()                   # a stretch: put back into the earlier export
	elif made:
		var apart := _made_to
		_made_to = ""
		_drop_scratch()                   # transcode ok -> the scratch goes, and its space with it
		_remember_rate()
		_state = "done"
		_done_t = 30.0
		_set_status("✓  Saved  %s%s" % [_out, _shorts_note()], SAID_DONE)
		print("ghost: exported -> ", _out)
		if not _later:
			_save_beside(apart)
		if _upload_this:
			_queue_upload()
	elif _released:
		# what the encoder read was given back as it went, so there is no whole AVI to keep
		_upload_this = false
		_plans = []
		_drop_scratch()
		_state = "done"
		_done_t = 30.0
		_set_status("⚠  Transcode failed (see console)", Color(1.0, 0.7, 0.6))
		push_warning("ghost export: transcode failed")
	else:
		# Transcode failed (ffmpeg missing or errored): keep the raw AVI so the work is not lost.
		_upload_this = false
		_plans = []
		_drop_scratch(false)
		_state = "done"
		_done_t = 30.0
		_set_status("⚠  Transcode failed; raw file kept: %s" % _avi, Color(1.0, 0.7, 0.6))
		push_warning("ghost export: transcode failed; kept AVI at " + _avi)


# What the render kept apart at [param made] taken away, with what is said of it; nothing for "".
static func _drop_made(made: String) -> void:
	for f: String in [made, made.get_basename() + ".json"] if not made.is_empty() else []:
		if FileAccess.file_exists(f):
			Files.remove(f)


# What goes beside the video just saved ([member beside_provider]), written while whatever follows goes on, and said after it.
func _save_beside(made: String) -> void:
	if not beside_provider.is_valid():
		return
	_besides = true
	var long := _media_seconds(_out)
	var said := String(await beside_provider.call(_out, made, long if long > 0.0 else _song_dur))
	_besides = false
	_drop_made(made)
	if said.is_empty():
		return
	print("ghost: saved beside it - ", said)
	if _state == "done":
		_done_t = 60.0
		_set_status(_status.text + "  " + said, SAID_DONE)


var _made_to := ""            # where the render keeps what the show makes, "" for nothing kept
var _besides := false         # what goes beside a video is being written


# --- a stretch again ([Stitch]) ------------------------------------------------------------------

func _build_stretch_dialog() -> void:
	_stretch_dialog = ConfirmationDialog.new()
	_stretch_dialog.title = "A stretch again"
	_stretch_dialog.ok_button_text = "Render the stretch"
	var col := VBoxContainer.new()
	var say := Label.new()
	say.text = ("The earlier export, and the stretch of it to render again. Only that stretch is rendered - widened to the "
		+ "video's keyframes, every two seconds - and put back in its place; the rest is copied as it was. The note must be "
		+ "the one the export was made from, with the same words.")
	say.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	say.custom_minimum_size = Vector2(480, 0)
	col.add_child(say)
	_stretch_old = _stretch_field(col, "The earlier export (.mp4)")
	_stretch_from = _stretch_field(col, "From (m:ss or seconds)")
	_stretch_to = _stretch_field(col, "To (m:ss or seconds)")
	_stretch_dialog.add_child(col)
	_stretch_dialog.confirmed.connect(_on_stretch)
	add_child(_stretch_dialog)


func _stretch_field(col: Container, label: String) -> LineEdit:
	var l := Controls.label(label)
	col.add_child(l)
	var e := LineEdit.new()
	col.add_child(e)
	return e


func _ask_stretch() -> void:
	if _stretch_old.text.strip_edges().is_empty() and not _out.is_empty() and FileAccess.file_exists(_out):
		_stretch_old.text = _out
	_stretch_dialog.popup_centered(Vector2i(560, 0))


## [param s] ("1:23", "83", "1:02:03") as seconds, -1 for nothing readable.
static func clock_seconds(s: String) -> float:
	var parts := s.strip_edges().split(":")
	var t := 0.0
	for p in parts:
		if not p.strip_edges().is_valid_float():
			return -1.0
		t = t * 60.0 + float(p)
	return t if not parts.is_empty() else -1.0


## The stretch asked for: the earlier export read (its size and rate must be one of the qualities, so the stretch is encoded as
## it was), and the export's own way taken from there with only the stretch rendered.
func _on_stretch() -> void:
	var old := _stretch_old.text.strip_edges()
	var t0 := clock_seconds(_stretch_from.text)
	var t1 := clock_seconds(_stretch_to.text)
	if not FileAccess.file_exists(old) or t0 < 0.0 or t1 <= t0:
		_fail("⚠  A stretch needs an earlier export that is there, and a From before its To")
		return
	var probe: Array = []
	OS.execute("ffprobe", ["-v", "error", "-select_streams", "v:0", "-show_entries", "stream=width,height,r_frame_rate",
		"-of", "csv=p=0", old], probe)
	var got := String("".join(probe)).strip_edges().split(",")
	var fit := {}
	if got.size() >= 3:
		var rate := got[2].split("/")
		var fps := float(rate[0]) / maxf(1.0, float(rate[1])) if rate.size() == 2 else float(rate[0])
		for f: String in ExportList.SHAPES:
			var q := quality_of(f, int(got[0]), int(got[1]), fps)
			if not q.is_empty():
				fit = q
				_plan = {"frame": f}
	if fit.is_empty():
		_fail("⚠  %s is no export of a quality made here, so a stretch could not be encoded to match it" % old.get_file())
		return
	_quality = fit
	_stretch = {"old": old, "t0": t0, "t1": t1}
	_on_path(old.get_basename() + ".stretch.mp4")


## The stretch put back ([Stitch]): the earlier export's head and tail copied, the stretch's pictures, joined under its whole
## sound.
func _start_stitch() -> void:
	var old := String(_stretch["old"])
	var sp: Vector2 = _stretch.get("span", Vector2.ZERO)
	var parts_dir := old.get_basename() + ".stitch"
	DirAccess.make_dir_recursive_absolute(parts_dir)
	var length := _media_seconds(old)
	var parts: Array = []
	_stitch_steps = []
	var head := parts_dir.path_join("head.mp4")
	var head_args := Stitch.head_args(old, sp.x, float(_quality.fps), head)
	if not head_args.is_empty():
		_stitch_steps.append(head_args)
		parts.append(head)
	var pic := parts_dir.path_join("stretch.mp4")
	_stitch_steps.append(Stitch.picture_args(_out, pic))
	parts.append(pic)
	var tail := parts_dir.path_join("tail.mp4")
	var tail_args := Stitch.tail_args(old, sp.y, length, tail)
	if not tail_args.is_empty():
		_stitch_steps.append(tail_args)
		parts.append(tail)
	var list := parts_dir.path_join("parts.txt")
	if not Files.write_text(list, Stitch.list_text(parts)).is_empty():
		_fail("⚠  Could not write the stitch's list")
		return
	_stitch_steps.append(Stitch.join_args(list, old, parts_dir.path_join("whole.mp4")))
	_stitch_pid = -1
	_state = "stitching"


func _tick_stitch() -> void:
	if _stitch_pid > 0 and Subprocess.alive(_stitch_pid):
		_set_status("⏳  Putting the stretch back into %s…" % String(_stretch["old"]).get_file(), Color(0.95, 0.92, 0.7))
		return
	if not _stitch_steps.is_empty():
		_stitch_pid = Subprocess.start("ffmpeg", _stitch_steps.pop_front(), "stitch")
		if _stitch_pid <= 0:
			_fail("⚠  Could not start ffmpeg to put the stretch back")
			_stretch = {}
		return
	var old := String(_stretch["old"])
	var parts_dir := old.get_basename() + ".stitch"
	var whole := parts_dir.path_join("whole.mp4")
	if not FileAccess.file_exists(whole) or _file_size(whole) < 4096:
		_fail("⚠  The stretch could not be put back (see the console); %s is as it was, the stretch at %s"
			% [old.get_file(), _out])
		_stretch = {}
		return
	var kept := Stitch.kept_name(old)
	if DirAccess.rename_absolute(old, kept) != OK or DirAccess.rename_absolute(whole, old) != OK:
		_fail("⚠  Could not put the stitched video in place: it is at %s" % whole)
		_stretch = {}
		return
	Files.remove_tree(parts_dir)
	Files.remove(_out)
	var sp: Vector2 = _stretch.get("span", Vector2.ZERO)
	_state = "done"
	_done_t = 30.0
	_set_status("✓  %s - %s put back into %s (the earlier one kept as %s)"
		% [Clock.text(sp.x), Clock.text(sp.y), old.get_file(), kept.get_file()],
		SAID_DONE)
	print("ghost: a stretch %.1f-%.1fs put back into %s; the earlier kept as %s" % [sp.x, sp.y, old, kept])
	_stretch = {}


## How long a video is, seconds (ffprobe), 0 when it cannot be read.
static func _media_seconds(path: String) -> float:
	var got: Array = []
	OS.execute("ffprobe", ["-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", path], got)
	return float(String("".join(got)).strip_edges())


# The button is always visible. It may only be disabled (grayed, with a tooltip saying why) when there is no content: no
# song loaded and no provider that could make one. It is never gated on timing: a reading restarted by an edit resets the
# playback clock, so a time gate could never be satisfied.
func _can_export() -> bool:
	return true


func _has_content() -> bool:
	if not Spectrum.audio_path().is_empty():
		return true
	if not take_provider.is_valid():
		return false
	return not take_ready.is_valid() or bool(take_ready.call())


# Refresh the cached percentage from the worker process (ignore mid-write misreads).
func _poll_pct() -> void:
	var p := Bake.read_progress()
	if p >= 0.0:
		_pct = int(round(p * 100.0))


# Step 0: pick the output resolution / fps; the menu pops up by the button. The pickers come first (quality, then path, then
# the background pipeline): a take that needs rendering is made in _on_path, after the user commits. A click with
# nothing to export and no way to make it explains itself instead of opening a doomed dialog.
func _on_export() -> void:
	if _prepping:
		return
	# Every export ends in an ffmpeg transcode. ghost downloads FFmpeg itself, so on a first run it may still be on its way:
	# say so now rather than after the render.
	if not Deps.has("ffmpeg"):
		Provision.ensure("ffmpeg")
		_note_t = 6.0
		_set_status("⏳  " + Deps.hint("ffmpeg"), Color(1.0, 0.85, 0.6))
		return
	_song = "" if take_first and take_provider.is_valid() else Spectrum.audio_path()
	if _song.is_empty() and not take_provider.is_valid():
		_note_t = 4.0
		_set_status("⚠  Nothing to export yet - give the note a voice to read it, or a sound to play",
			Color(1.0, 0.85, 0.6))
		return
	# What the show plays still being made: a render cannot make it, and would export it silent or missing
	var blocked := String(blocked_provider.call()) if blocked_provider.is_valid() else ""
	if not blocked.is_empty():
		_note_t = 10.0
		_set_status("⏳  Not yet - " + blocked, Color(1.0, 0.85, 0.6))
		return
	# An upload whose title cannot be made (the note's YouTube card names a macro the note does not fill, YouTubeCard.why_not)
	# says so now, before the render it would follow
	var refused := str(_upload_peek().get("refused", ""))
	if not refused.is_empty():
		_note_t = 8.0
		_set_status("⚠  " + refused, Color(1.0, 0.85, 0.6))
		return
	_label_qualities()
	var btn_rect := _btn.get_global_rect()
	_quality_menu.reset_size()
	var pos := Vector2i(btn_rect.position) + Vector2i(0, -int(_quality_menu.get_contents_minimum_size().y) - 8)
	_quality_menu.position = pos
	_quality_menu.popup()


func _on_quality(id: int) -> void:
	if id == STRETCH_ID:
		_ask_stretch()
		return
	if id == ALL_ID or id >= EXPORT_ID:
		var chosen: Array = _offered if id == ALL_ID else _offered.slice(id - EXPORT_ID, id - EXPORT_ID + 1)
		if not chosen.is_empty():
			_stretch = {}
			_plan = chosen[0]
			_plans = chosen.slice(1)
			_ask_path()
		return
	var list := qualities_for(Director.resolved_frame())
	if id < 0 or id >= list.size():
		return
	_stretch = {}            # a whole export, never a stretch left from before
	_plan = {"quality": String(list[id].tag)}
	_plans = []
	_ask_path()


# Where the (first) video goes, asked.
func _ask_path() -> void:
	_quality = ExportList.quality_of(_plan, Director.resolved_frame())
	var named := safe_name(String(name_provider.call())) if name_provider.is_valid() else ""
	_dialog.current_file = ("%s%s.mp4" % [named, ExportList.suffix_of(_plan, Director.resolved_frame())]) \
		if not named.is_empty() else "ghost_notes_%s.mp4" % _quality.tag
	_dialog.popup_centered()


## [param title] as a file name every system accepts, still reading as the title: a colon becomes
## " -", the characters Windows refuses go, whitespace collapses, no trailing dot or space, and
## it stops at a word before 120 characters. "" when nothing is left.
static func safe_name(title: String) -> String:
	var t := title.replace(":", " -")
	var out := ""
	for ch in t:
		if ch.unicode_at(0) >= 32 and not "/\\*?\"<>|".contains(ch):
			out += ch
	out = Manuscript._rx("\\s+").sub(out, " ", true).strip_edges()
	if out.length() > 120:
		out = out.substr(0, 120)
		var cut := out.rfind(" ")
		if cut > 60:
			out = out.substr(0, cut)
	while out.ends_with(".") or out.ends_with(" "):
		out = out.left(-1)
	return out


func _on_path(out_path: String) -> void:
	# Re-entrancy guard: this method awaits a take render, and the native file dialog can deliver file_selected more than once.
	# Two overlapping runs would render the same take file from two threads and a reader in another process could open it
	# mid-write.
	if _prepping:
		return
	# The uploads are decided with the path, by the note's Upload card, and the sign-in starts now, while the person is still
	# at the machine to answer the browser, asking for what they need (a playlist needs more than an upload). It runs beside
	# the render rather than in front of it.
	_later = false
	_first_said = ""
	# (a stretch goes back into a file, and the file goes up once it is whole, if at all)
	if not _stretch.is_empty():
		_plans = []
	var all := [_plan] + _plans
	var peek := _upload_peek()
	_upload_this = _stretch.is_empty() and not peek.is_empty() and not peek.has("refused") \
		and not ExportList.targets(all).is_empty()
	_upload_meta = {}
	if _upload_this and ExportList.targets(all).has("youtube"):
		_check_sign_in(Callable(), scopes_for(peek), str(peek.get("channel", "")), str(peek.get("channel_name", "")),
			str(peek.get("client", "")), false, false)
	elif _upload_this:
		_sign = ""               # no YouTube sign-in is this export's: the line says none
	# _song was resolved at click time (_on_export): the live audio path. A session without a finished take renders one
	# now, after quality and path are committed: the provider is a coroutine, and the await is required.
	if _song.is_empty() and take_provider.is_valid():
		_prepping = true
		_set_status("⏳  Rendering the take…", Color(0.95, 0.92, 0.7))
		_song = String(await take_provider.call())
		_prepping = false
	if _song.is_empty():
		_song = Spectrum.audio_path()
	if _song.is_empty():
		_fail("⚠  No song to export")
		return
	_out = out_path
	if _out.get_extension().to_lower() != "mp4":
		_out += ".mp4"
	# Capture the duration now: the transcode runs for minutes, and the live song may have ended and Spectrum.song_length()
	# read 0.
	_song_dur = Spectrum.song_length()
	if _song_dur <= 0.0 and _song.get_extension().to_lower() == "wav":
		# a provider-rendered take Spectrum has not finished streaming: the file itself says how long it is ([method
		# _wav_seconds])
		_song_dur = _wav_seconds(_song)
	_whole_dur = _song_dur
	_described()
	# Say what was decided, in the terminal: which file and how long are what export failures disagree about, and neither is
	# visible from the UI.
	print("ghost/export: take=%s  %.2fs @ %d Hz  ->  %s"
		% [_song, _song_dur, _wav_rate(_song) if _song.get_extension().to_lower() == "wav" else 0, _out])
	if _song_dur <= 1.0:
		printerr("ghost/export: WARNING - the take reads as %.2fs, so the render "
			% _song_dur + "will stop there. Check the text in the panel.")

	# Movie Maker records to this intermediate AVI (beside the final file, on the same disk), encoded to the chosen .mp4 as it
	# is written and on Linux taken out of the folder (see _hold). It is scratch only, so its 4 GB RIFF limit never reaches
	# the user.
	_avi = _out.get_basename() + ".render.avi"
	_cache = Bake.cache_path(_song)
	_space_asked = false
	if _ask_space():
		return
	_set_off()


## The next of the exports asked for: the same take, rendered, encoded and sent up as it says.
func _start_next() -> void:
	var before := _plan
	_plan = _plans.pop_front()
	_first_said = _status.text
	_later = true
	_quality = ExportList.quality_of(_plan, Director.resolved_frame())
	_out = ExportList.beside(_out, before, _plan, Director.resolved_frame())
	_song_dur = _whole_dur
	_described()
	print("ghost/export: next, %dx%d, %.2fs -> %s" % [int(_quality.w), int(_quality.h), _song_dur, _out])
	_avi = _out.get_basename() + ".render.avi"
	_cache = Bake.cache_path(_song)
	_state = "idle"
	_space_asked = false
	if _ask_space():
		return
	_set_off()


# The export being made, settled now that its take exists: where it is cut, and what its upload says (a mode times chapters
# from the take).
func _described() -> void:
	var to := ExportList.length_of(_plan, Director.video_length)
	_cut_at = to if _stretch.is_empty() and to > 0.0 and Director.played_past > to and _whole_dur > to else 0.0
	if _cut_at > 0.0:
		_song_dur = _cut_at
	_upload_this = false
	_upload_meta = {}
	if not _stretch.is_empty() or ExportList.to_of(_plan).is_empty() or not upload_provider.is_valid():
		return
	var said: Variant = upload_provider.call(_song)
	var meta: Dictionary = said if said is Dictionary else {}
	if meta.has("refused"):
		push_warning("ghost export: %s - the video is only saved" % str(meta["refused"]))
	_upload_meta = ExportList.meta_of(meta, _plan, Director.resolved_frame())
	_upload_this = not _upload_meta.is_empty()
	if not _upload_this:
		push_warning("ghost export: nothing was described to upload - the video is only saved")
	elif _cut_at > 0.0 and _upload_meta.has("chapters"):
		_upload_meta["chapters"] = YouTube.lines_within(Array(_upload_meta["chapters"]), _cut_at)


## The videos the note is exported as ([member exports_provider]).
func _exports() -> Array:
	var said: Variant = exports_provider.call() if exports_provider.is_valid() else []
	return said if said is Array else []


## The frame the export being made is drawn in: a ghosted one is the upright show in a wide window.
func _frame() -> String:
	return "portrait" if ExportList.sides(_plan, Director.resolved_frame()) \
		else ExportList.frame_of(_plan, Director.resolved_frame())


# How far past the show's own length the export being made plays, `{length, fade}`; {} where it ends with the show.
func _played_on() -> Dictionary:
	# (a stretch is cut out of whichever export it goes back into: as the show plays)
	if not _stretch.is_empty():
		return {"length": Director.played_past, "fade": Director.played_fade} if Director.played_past > Director.video_length \
			else {}
	return ExportList.longest([_plan], Director.video_length)


# The show settings at [param path] played to where this export ends: [param on], past the show's own length, or {}, closing as
# the show does at its own end, its outro and all.
static func _played_to(path: String, on: Dictionary) -> Error:
	var cfg := Settings.load_apart(path)
	if cfg == null:
		return ERR_FILE_CANT_READ
	cfg.set_value("director", "played", float(on.get("length", 0.0)))
	cfg.set_value("director", "played_fade", float(on.get("fade", 0.0)))
	return OK if Files.save_config(cfg, path).is_empty() else ERR_FILE_CANT_WRITE


## The pipeline started: straight to the render when the take is already analyzed, else the bake first.
func _set_off() -> void:
	if FileAccess.file_exists(_cache):
		_start_render()
	else:
		_start_bake()


# --- disk space ([ExportSpace]) ---------------------------------------------------------------------------------------
#
# Asked before the render, when the estimate is more than the disk has; watched while it renders, where a shortfall is said
# on the progress line and in a dialog that never stops the export: the render goes on while the person makes room. The
# dialog opens once an export, before or during; after that only the progress line says it.

## Seconds between in-flight checks.
const SPACE_EVERY := 5.0

var _space_dialog: AcceptDialog
var _space_stop: Button           # the dialog's Cancel before the render, Stop the export during it
var _space_t := 0.0
var _space_asked := false        # this export has asked once, before or during: it never asks again
var _space_note := ""            # the shortfall on the progress line, "" when there is room
var _space_before := false       # the dialog is asking before the render (Cancel = never start), not during it


func _build_space_dialog() -> void:
	# closed with its × or Escape, it changes nothing: a render goes on, and one not yet started does not start
	_space_dialog = AcceptDialog.new()
	_space_dialog.title = "The disk may run short"
	_space_dialog.dialog_autowrap = true
	_space_dialog.exclusive = false
	_space_stop = _space_dialog.add_button("Stop the export", true, "stop")
	_space_dialog.confirmed.connect(_on_space_go)
	_space_dialog.canceled.connect(_on_space_closed)
	_space_dialog.custom_action.connect(func(_a: StringName) -> void:
		_space_dialog.hide()
		_on_space_stop())
	add_child(_space_dialog)


## Output pixels a second, and rendered pixels a second (the supersampled size Movie Maker writes).
func _px_s() -> float:
	return float(_quality.w) * float(_quality.h) * float(_quality.fps)


func _render_px_s() -> float:
	return float(_render_w()) * float(_render_h()) * float(_quality.fps)


## The scratch is given back behind the encoder here ([method _punch_behind_encoder]).
static func _gives_back() -> bool:
	return OS.get_name() == "Linux" and Deps.has("fallocate")


## Before the render: true when the estimate is more than the disk has and the person is being asked ([method _on_space_go]
## starts it).
func _ask_space() -> bool:
	var free := ExportSpace.free_at(_out)
	if free < 0 or _song_dur <= 0.0:
		return false
	var bpp := ExportSpace.rate_for(String(_quality.tag), Settings.read(ExportSpace.SECTION, ExportSpace.KEY, {}))
	var extra := 0
	if not _stretch.is_empty():
		extra = 2 * _file_size(String(_stretch["old"]))      # the head, tail and whole copies of the earlier export
	var need := ExportSpace.need_before(_song_dur, _px_s(), _render_px_s(), bpp, _gives_back(), extra)
	print("ghost/export: about %s needed, %s free on the disk it is saved to" % [ExportSpace.size_text(need),
		ExportSpace.size_text(free)])
	if need <= free:
		return false
	_space_before = true
	_space_dialog.ok_button_text = "Export anyway"
	_space_stop.text = "Cancel"
	_space_dialog.dialog_text = ("%s may need about %s, and the disk it is saved to has %s free. The estimate is generous: "
		+ "a busy %s show takes the most, a calm one far less.\n\nDo you want to proceed?") % [_out.get_file(),
		ExportSpace.size_text(need), ExportSpace.size_text(free), String(_quality.tag)]
	_pop_space()
	_state = "space_wait"
	return true


## While it renders and encodes: every [constant SPACE_EVERY] seconds, what is still to be written against what is free.
func _watch_space(dt: float) -> void:
	if _space_dialog == null:
		return                           # built by hand, without its furniture
	_space_t -= dt
	if _space_t > 0.0:
		return
	_space_t = SPACE_EVERY
	var free := ExportSpace.free_at(_out)
	if free < 0:
		return
	var rendered := maxf(_stall_frac, 0.0) * _song_dur if _state == "rendering" else _song_dur
	var scratch_more := 0 if _released else int((_song_dur - rendered) * _render_px_s() * ExportSpace.MJPEG_BYTES_PER_PX)
	# until the encoder starts, its progress file and the file at the path are an earlier export's
	var need := ExportSpace.need_more(_song_dur, _encoded_seconds(), _file_size(_out), scratch_more) \
		if _transcode_pid > 0 else -1
	if need < 0 and _state == "rendering" and not _live_encode:
		# nothing encodes until the render ends: the whole MP4 is still to come, at the planned rate
		var bpp := ExportSpace.rate_for(String(_quality.tag), Settings.read(ExportSpace.SECTION, ExportSpace.KEY, {}))
		need = ExportSpace.padded(ExportSpace.mp4_bytes(_song_dur, _px_s(), bpp) + scratch_more)
	if need < 0:
		return                           # too early to project
	if need <= free:
		_space_note = ""
		if _space_dialog.visible and not _space_before:
			_space_dialog.dialog_text = ("There is room now: about %s more is needed and %s is free.\n\nThe export goes on."
				% [ExportSpace.size_text(need), ExportSpace.size_text(free)])
		return
	_space_note = "   ⚠ the disk may run short: about %s more needed, %s free" % [ExportSpace.size_text(need),
		ExportSpace.size_text(free)]
	if _space_dialog.visible or not _space_asked:
		_space_before = false
		_space_dialog.ok_button_text = "Continue"
		_space_stop.text = "Stop the export"
		_space_dialog.dialog_text = ("%s looks like it will need about %s more by the time it is finished, and the disk it "
			+ "is saved to has %s free.\n\nThe export keeps going while you decide, so there is time to free up some space. "
			+ "Do you want to proceed?") % [_out.get_file(), ExportSpace.size_text(need), ExportSpace.size_text(free)]
		if not _space_dialog.visible:
			print("ghost/export: the disk may run short - about %s more needed, %s free" % [ExportSpace.size_text(need),
				ExportSpace.size_text(free)])
			_pop_space()


func _pop_space() -> void:
	_space_asked = true
	_space_dialog.popup_centered(Vector2i(560, 0))
	Shell.center_beside(_space_dialog, self)


func _on_space_go() -> void:
	if _space_before:
		_space_before = false
		_state = "idle"
		_set_off()


func _on_space_closed() -> void:
	if _space_before:
		_on_space_stop()


func _on_space_stop() -> void:
	if _space_before:
		_space_before = false
		_fail("⚠  Export not started - the disk it is saved to may be too small for it")
		return
	if _state != "rendering" and _state != "transcoding":
		return
	for pid: Variant in [_render_pid, _transcode_pid]:
		Subprocess.stop(int(pid))
	_render_pid = -1
	_transcode_pid = -1
	_live_encode = false
	_drop_scratch()
	if FileAccess.file_exists(_out):
		Files.remove(_out)          # a cut-off MP4 has no index and plays nowhere
	_fail("⚠  Export stopped - %s was not finished" % _out.get_file())


## The rate this export's MP4 took, kept for the next one's estimate ([method ExportSpace.remember]).
func _remember_rate() -> void:
	if not _stretch.is_empty():
		return
	var bpp := ExportSpace.measured(_file_size(_out), _song_dur, _px_s())
	if bpp <= 0.0:
		return
	var kept: Dictionary = Settings.read(ExportSpace.SECTION, ExportSpace.KEY, {})
	Settings.write(ExportSpace.SECTION, ExportSpace.KEY, ExportSpace.remember(kept, String(_quality.tag), bpp))
	print("ghost/export: %s took %.4f bits a pixel (%.1f Mbps)" % [_quality.tag, bpp, bpp * _px_s() / 1e6])


# Step 1: headless analysis (no window). Writes the spectrum cache, then exits.
func _start_bake() -> void:
	_pct = 0
	Bake.write_progress(0.0)
	var exe := OS.get_executable_path()
	var args := Subprocess.own_log("bake") + PackedStringArray(["--headless"])
	args.append_array(Boot.project_args())
	if OS.has_feature("editor"):
		args.append_array(PackedStringArray(["--script", "res://src/audio/bake_runner.gd"]))
	args.append_array(PackedStringArray(["--", "--bake-song", _song, "--bake-out", _cache]))
	_bake_pid = Subprocess.start(exe, args, "bake")
	if _bake_pid > 0:
		_state = "baking"
		print("ghost: analyzing audio (pid ", _bake_pid, ") -> ", _cache)
	else:
		_fail("⚠  Could not start the analysis process")


# Step 2: Movie Maker render that loads the cache (--bake-file) and draws at once.
func _start_render() -> void:
	# The show settings as they stand now (the note's look, subtitles, camera, bookends...): the render is handed them rather
	# than reading the shared settings file, which holds whatever note is opened next
	var show := ProjectSettings.globalize_path(SHOW_FILE)
	var err := Director.write_show_settings(show)
	if err == OK:
		err = _played_to(show, _played_on())
	if err != OK:
		_fail("⚠  Could not write the show's settings for the render (error %d). Nothing was rendered." % err, true)
		return
	_pct = 0
	_begin_scratch()
	_space_t = SPACE_EVERY
	_space_note = ""
	Bake.write_progress(0.0)
	# Movie Maker locks its output resolution to the project's viewport size at engine startup, so the only way to drive it is
	# override.cfg, which Godot reads from the project root at boot. The chosen resolution is written there in "viewport"
	# stretch mode (an offscreen buffer of exactly that size, independent of the display) and removed when the render
	# finishes. Render at the supersampled size; the transcode resolves it back to w x h (see QUALITIES).
	_write_override(_render_w(), _render_h())
	var exe := OS.get_executable_path()
	# where the render says why, if it stops itself ([RenderWatch]); an earlier render's reason must not be read as this one's
	RenderWatch.clear_fault(fault_path())
	var args := Subprocess.own_log("render") + Boot.project_args() + PackedStringArray([
		"--write-movie", _avi, "--fixed-fps", str(_quality.fps), "--"])
	args.append_array(show_args(_song, _cache, show, _storyboard_arg(), _frame()))
	args.append_array(PackedStringArray(["--fault-file", fault_path()]))
	_made_to = ""
	if not _later and _stretch.is_empty() and beside_ready.is_valid() and bool(beside_ready.call()):
		_made_to = _out.get_basename() + ".made.f32"
		args.append_array(PackedStringArray(["--made-to", _made_to]))
	if ExportList.sides(_plan, Director.resolved_frame()):
		args.append("--wide-sides")
	if _cut_at > 0.0:
		args.append_array(PackedStringArray(["--until", "%.3f" % _cut_at]))
	# A STRETCH ONLY ([Stitch]): from the keyframe before it to the one after
	if not _stretch.is_empty():
		var sp := Stitch.span(float(_stretch["t0"]), float(_stretch["t1"]), _song_dur)
		_stretch["span"] = sp
		args.append_array(PackedStringArray(["--from", "%.3f" % sp.x, "--until", "%.3f" % sp.y]))
	# A display of its own, so the desktop cannot freeze the recording. Godot does not render while the compositor is not
	# drawing its window (`window_can_draw()`), and the movie writer then re-captures the last buffer while the audio clock
	# advances: the film holds a still for as long as the window is minimized, covered or throttled. On its own X display
	# there is no compositor; the NVIDIA driver still renders on the real GPU (tests/run_quiet.sh relies on that).
	#
	# Not required: without xvfb the render works, and the caller is told the cost. Either way the render stops itself the
	# moment its frames stop being drawn ([RenderWatch]) rather than record stills for hours.
	var runner := exe
	var run_args := args
	_note_no_virtual_display = false
	_on_virtual = false
	# When Setup found xvfb-run installed but a render unable to draw on it ([method display_check]), the render goes on the
	# desktop instead, with the warning below; a check not yet run leaves the virtual display to prove itself.
	var known := display_known()
	var virtual := PackedStringArray()
	if known.is_empty() or bool(known.get("ok", false)):
		virtual = virtual_display(exe, args + PackedStringArray(["--virtual-display"]))
	if not virtual.is_empty():
		runner = virtual[0]
		run_args = virtual.slice(1)
		_on_virtual = true
		print("ghost export: rendering on a virtual display (xvfb-run); the render stops itself if it comes up anywhere else")
	else:
		# xvfb-run is Linux-only; elsewhere the advice is the whole message.
		var fix := ("  " + Deps.hint("xvfb")) if OS.get_name() == "Linux" else ""
		if not known.is_empty():
			fix = "  xvfb-run is installed, but a render cannot draw on it: %s" % String(known.get("why", ""))
		push_warning("ghost export: no virtual display; the render window must stay drawable "
			+ "for the WHOLE render. Minimizing, burying it or locking the screen stops the render." + fix)
		_note_no_virtual_display = true
	var held := Background.within(PackedStringArray([runner]) + run_args)
	_render_pid = Subprocess.start(held[0], held.slice(1), "render")
	if _render_pid > 0:
		_state = "rendering"
		_stall_t = 0.0
		_stall_frac = -1.0
		_stall_size = 0
		if _render_w() != int(_quality.w):
			print("ghost: rendering %dx%d -> %dx%d @ %d fps (pid %d) -> %s" % [
				_render_w(), _render_h(), _quality.w, _quality.h, _quality.fps, _render_pid, _avi])
		else:
			print("ghost: rendering %dx%d @ %d fps (pid %d) -> %s" % [
				_quality.w, _quality.h, _quality.fps, _render_pid, _avi])
	else:
		_clear_override()
		_fail("⚠  Could not start the render process")


## The argv that runs `exe args` on a virtual display of its own (see [method _start_render]), or [] without xvfb-run. `-a`
## picks a free display number; the screen must be at least the size of the window (the 480x270 floater), never of the
## recorded viewport. [param screen] is for a caller that records the window itself ([Showcase]).
##
## Godot dies with its wrapper: Subprocess binds xvfb-run's shell to ghost, but a pact does not pass to the shell's
## children, so Godot gets a pact with the shell, and Xvfb ends [constant XVFB_LINGER] seconds after its last client leaves
## (the delay covers a connection a client opens and closes before its own).
##
## NEVER ON THE AUTHOR'S SCREEN: inside the virtual display Godot's X11 driver must start, or Godot falls back to Wayland, and
## with the session's WAYLAND_DISPLAY that is a window on the desktop (the author, 2026-11-23, an Intel laptop under Plasma: "it's
## opening a render window, hijacking my screen"). Mesa's Vulkan cannot present to Xvfb, which has no DRI3: [constant VIRTUAL_ENV]
## has it present by a copy, the rendering still on the GPU (NVIDIA ignores it), and names a Wayland display that does not exist,
## so a display that fails anyway fails there. Unsetting WAYLAND_DISPLAY is not enough: libwayland then tries `wayland-0`, the
## usual name of the session's own (this laptop's happens to be wayland-1). WAYLAND_SOCKET, an inherited connection, goes too.
##
## A render on it is also told so (`--virtual-display`), and stops itself if it came up on anything but X11; [method
## display_check] asks the same question ahead of a render, for Setup.
static func virtual_display(exe: String, args: PackedStringArray, screen := Vector2i(960, 540)) -> PackedStringArray:
	var xvfb := Deps.resolve("xvfb-run")
	if xvfb.is_empty():
		return PackedStringArray()
	# (`env` execs xvfb-run in its own place, so the process Subprocess binds is still the wrapper)
	var argv := PackedStringArray(["env", "-u", "WAYLAND_SOCKET"] + VIRTUAL_ENV)
	argv.append_array([xvfb, "-a", "-s", "-screen 0 %dx%dx24 -terminate %d" % [screen.x, screen.y, XVFB_LINGER]])
	argv.append_array(Subprocess.pact_prefix())
	argv.append(exe)
	argv.append_array(args)
	return argv


# --- does a render really draw on its display of its own? (Setup's xvfb-run row) -------------------------------------------

static var _display := {}
static var _display_lock := Mutex.new()


## Whether a render on a display of its own ([method virtual_display]) really draws there: ghost itself is started on one with
## `--display-check`, which says what display driver came up and what graphics card draws it, and quits. Installed is not
## enough: Setup said "xvfb-run: installed" while every render on the author's Intel laptop fell back to a window on the
## desktop (2026-11-23). A few seconds - it boots the app - so Setup asks from its probe thread, and the answer is kept for
## the session ([method forget_display]). `{ok, display, adapter, why}`, or {} where there is no xvfb-run.
static func display_check() -> Dictionary:
	var known := display_known()
	if not known.is_empty():
		return known
	# booted as a render is (`--export`): settings read-only, nothing provisioned, a log of its own
	var args := Subprocess.own_log("display_check") + Boot.project_args() \
		+ PackedStringArray(["--", "--export", "--display-check"])
	var argv := virtual_display(OS.get_executable_path(), args)
	if argv.is_empty():
		return {}
	# read as it comes, with a deadline of its own: a Godot that hangs on the display must not take the probe thread with it
	var p := OS.execute_with_pipe(argv[0], argv.slice(1), false)
	var pid := int(p.get("pid", -1))
	var said := PackedByteArray()
	var code := -1
	if pid > 0:
		var io: FileAccess = p["stdio"]
		var err: FileAccess = p["stderr"]
		var t0 := Time.get_ticks_msec()
		while true:
			said.append_array(io.get_buffer(65536))
			said.append_array(err.get_buffer(65536))
			if not OS.is_process_running(pid):
				code = OS.get_process_exit_code(pid)
				break
			if Time.get_ticks_msec() - t0 > DISPLAY_CHECK_S * 1000:
				OS.kill(pid)            # xvfb-run's shell: Godot's pact takes it along, and Xvfb ends behind its last client
				code = 124
				break
			OS.delay_msec(100)
		said.append_array(io.get_buffer(65536))
		said.append_array(err.get_buffer(65536))
		io.close()
		err.close()
	var r := read_display_check(said.get_string_from_utf8(), code)
	print("ghost export: display check - %s"
		% (("draws on X11 | " + String(r["adapter"])) if bool(r["ok"]) else String(r["why"])))
	_display_lock.lock()
	_display = r
	_display_lock.unlock()
	return r


## What a `--display-check` run printed, read ([method display_check]): its own line when it got that far, else the first
## error, else how it ended.
static func read_display_check(text: String, code: int) -> Dictionary:
	var said := RegEx.create_from_string("ghost display: (\\S+) \\| ([^\\n]*)").search(text)
	if said != null and said.get_string(1) == "X11":
		return {"ok": true, "display": "X11", "adapter": said.get_string(2).strip_edges(), "why": ""}
	if said != null:
		return {"ok": false, "display": said.get_string(1), "adapter": said.get_string(2).strip_edges(),
			"why": "Godot came up on %s, not on the virtual display" % said.get_string(1)}
	if code == 124:
		return {"ok": false, "display": "", "adapter": "", "why": "Godot did not answer within %d s" % DISPLAY_CHECK_S}
	for line in text.split("\n"):
		var l := line.strip_edges()
		if l.begins_with("ERROR:"):
			return {"ok": false, "display": "", "adapter": "", "why": l.trim_prefix("ERROR:").strip_edges()}
	return {"ok": false, "display": "", "adapter": "", "why": "Godot did not start on it (exit %d)" % code}


## The last [method display_check]'s answer, {} when none has run this session.
static func display_known() -> Dictionary:
	_display_lock.lock()
	var r := _display.duplicate()
	_display_lock.unlock()
	return r


## Forget the answer, so the next [method display_check] asks again (Setup's Rescan).
static func forget_display() -> void:
	_display_lock.lock()
	_display = {}
	_display_lock.unlock()


## Setup's xvfb-run row, told whether a render really draws there: which card draws it when it does; when it does not, the
## row is a problem (`broken`) with the reason (`why`). [param run]: ask now if nobody has ([method display_check], blocking);
## otherwise only an answer already had is written in.
static func mark_display(rows: Array, run: bool) -> void:
	for r: Dictionary in rows:
		if String(r.get("key", "")) != "xvfb" or not bool(r.get("found", false)):
			continue
		var d := display_check() if run else display_known()
		if d.is_empty():
			return
		if bool(d.get("ok", false)):
			var card := String(d.get("adapter", ""))
			var soft := card.to_lower().contains("llvmpipe") or card.to_lower().contains("swiftshader")
			r["version"] = "renders on it · %s%s" % [card, " (in software: slow)" if soft else ""]
		else:
			r["found"] = false
			r["broken"] = true
			r["version"] = ""
			r["note"] = "a render can't draw on it"
			r["why"] = String(d.get("why", ""))
		return


# Step 3: transcode the scratch AVI into the chosen MP4 (H.264 + AAC) via ffmpeg. `-fflags +genpts` re-derives timestamps so
# a damaged AVI index is bypassed; audio is re-encoded from decoded PCM.
func _start_transcode(follow := false) -> void:
	var dur := _song_dur
	if not follow:
		_pct = 0              # reset from the render's 100% so "Finalizing" starts fresh, not stuck full
	_progress_reset()
	var args := transcode_args(_quality, _avi, _out, ProjectSettings.globalize_path(_PROGRESS_FILE), follow,
		cut_fade(_song_dur if float(_played_on().get("length", 0.0)) > 0.0 else _cut_at,
			float(_played_on().get("fade", 0.0)) if float(_played_on().get("fade", 0.0)) > 0.0 else Director.outro_hold))
	_transcode_pid = Subprocess.start("ffmpeg", args, "transcode")
	if follow:
		_live_encode = _transcode_pid > 0
		_punched = PUNCH_KEEP
		_punch_t = 2.0
		if _live_encode:
			_hold_scratch()
			print("ghost: encoding while rendering (pid %d) %s -> %s" % [_transcode_pid, _avi, _out])
		return
	if _transcode_pid > 0:
		_state = "transcoding"
		print("ghost: transcoding (pid %d, %.0fs) %s -> %s" % [_transcode_pid, dur, _avi, _out])
	else:
		# No ffmpeg: the MP4 cannot be made. Leave the raw AVI so the render is not wasted.
		_state = "done"
		_done_t = 30.0
		_set_status("⚠  ffmpeg not found; raw file kept: %s" % _avi, Color(1.0, 0.7, 0.6))


## When the sound of a show cut at [param cut] s goes out, and over how long: with its picture, over the outro hold [param outro]
## ([method Director._bookend_fade]). From -1 where nothing is cut.
static func cut_fade(cut: float, outro: float) -> Vector2:
	if cut <= 0.0:
		return Vector2(-1.0, 0.0)
	var over := clampf(outro, 0.5, cut)
	return Vector2(cut - over, over)


## ffmpeg's arguments for encoding the render's AVI at [param avi] into [param out] as preset [param q] has it ([method
## _start_transcode]), its progress written to [param progress]; [param follow] reads the AVI as the render writes it.
## [param fade] fades the sound out from its x over its y seconds, where x is 0 or more: what the take holds past a cut (the
## place under a show played on past it).  The picture closes in the render.
static func transcode_args(q: Dictionary, avi: String, out: String, progress: String, follow := false,
		fade := Vector2(-1.0, 0.0)) -> PackedStringArray:
	# Color signaling. Godot's MJPEG is yuvj420p (full range, BT.601) and ffmpeg passes the pixels through untouched, but did
	# not say so: without a `colr` box a player guesses BT.709 limited range for 1080p, which crushes the quarter to half of
	# the frame below code 16 to black (this content is mostly shadow).
	#
	# `setparams` is required: the bare -color_primaries/-color_trc output options are silently ignored by ffmpeg 8.x;
	# setparams stamps the frames, which the encoder reads. The matrix stays bt470bg because that is what Godot's writer
	# used. Do not use ffmpeg's `colorspace` filter to force limited range: it clamps instead of scaling.
	# a keyframe every 2 s - YouTube's guidance (x264 defaults to 250), and where a stretch is cut ([Stitch])
	var gop := int(float(q.fps) * Stitch.GOP_S)
	# The downscale is the antialiasing resolve (see QUALITIES). lanczos rather than bicubic, which lands ~18% below ground
	# truth in near-Nyquist energy (slightly soft). It must come before setparams, which stamps the outgoing frames.
	var vf := "setparams=color_primaries=bt709:color_trc=bt709:colorspace=bt470bg:range=pc"
	if render_size(q).x != int(q.w):
		vf = "scale=%d:%d:flags=lanczos," % [int(q.w), int(q.h)] + vf
	# following the render: read the AVI as it grows, and take a quiet file as the end of it
	var input := PackedStringArray(["-i", avi])
	if follow:
		input = PackedStringArray(["-nostdin", "-follow", "1", "-rw_timeout", str(FOLLOW_TIMEOUT_US),
			"-i", "file:" + avi])
	var args := PackedStringArray(["-y", "-fflags", "+genpts"]) + input + PackedStringArray([
		"-vf", vf,
		# crf 20: the MJPEG intermediate is the quality floor (crf 16 gains +0.1 dB for +51% size). `-tune grain` is what pays:
		# the default settings smear fine procedural detail (93.3% of high-frequency energy kept, 99.6% with grain tuning for
		# +1% size). `format` rather than `fast` because grain tuning needs the extra analysis.
		"-c:v", "libx264", "-crf", "20", "-preset", "medium", "-tune", "grain", "-pix_fmt", "yuv420p",
		"-color_range", "pc", "-colorspace", "bt470bg",
		"-color_primaries", "bt709", "-color_trc", "bt709", "-chroma_sample_location", "center",
		# +faststart puts the index at the front: Instagram's API requires it
		"-g", str(gop), "-keyint_min", str(gop), "-movflags", "+write_colr+faststart",
		"-c:a", "aac", "-b:a", "192k"]) + (PackedStringArray(["-af", "afade=t=out:st=%.3f:d=%.3f:curve=hsin" % [fade.x, fade.y]])
			if fade.x >= 0.0 and fade.y > 0.0 else PackedStringArray()) + PackedStringArray([
		"-progress", progress, "-nostats", "-loglevel", "error",
		out])
	return args


## Release the AVI's bytes the following encoder has already read. Linux only (a punched hole frees the blocks while the file
## keeps its length); the encoder's read position comes from /proc. Elsewhere the encode still follows the render but the
## space comes back only at the end.
func _punch_behind_encoder() -> void:
	if OS.get_name() != "Linux" or _transcode_pid <= 0 or not Deps.has("fallocate"):
		return
	# Only while the header says "size unknown": mid-render Movie Maker writes 0 for the RIFF size, so the encoder reads
	# straight through and everything behind it is done with. A finished header names the index at the end, and a reader that
	# jumps there would have its unread data released under it.
	if _riff_size() != 0:
		return
	var pos := _encoder_read_pos()
	var upto := (pos - PUNCH_BEHIND) / 4096 * 4096
	if pos < 0 or upto <= _punched:
		return
	var target := _release_target()
	if target.is_empty():
		return
	var out: Array = []
	var code := Deps.execute("fallocate", ["--punch-hole", "--offset", str(_punched),
		"--length", str(upto - _punched), target], out)
	if code == 0:
		_punched = upto
		_released = true
		_unlink_scratch()
	else:
		push_warning("ghost export: could not release scratch space (%s) - the file will grow" % str(out))
		_punched = 1 << 62               # stop trying


## How far into the AVI the encoder has read: its open descriptor's offset, from /proc.
func _encoder_read_pos() -> int:
	var dir := "/proc/%d/fd" % _transcode_pid
	var d := DirAccess.open(dir)
	if d == null:
		return -1
	var want := ProjectSettings.globalize_path(_avi)
	for fd in DirAccess.get_files_at(dir):
		var link := d.read_link(dir.path_join(fd))
		if link != want and link != want + " (deleted)":
			continue
		# read, not sized: /proc files report a length of 0
		var f := FileAccess.open("/proc/%d/fdinfo/%s" % [_transcode_pid, fd], FileAccess.READ)
		if f == null:
			return -1
		for line in f.get_buffer(4096).get_string_from_utf8().split("\n"):
			if line.begins_with("pos:"):
				return int(line.substr(4).strip_edges())
	return -1


## A fresh scratch for a new render. A file already at the path goes first: the live encoder starts on whatever is there.
func _begin_scratch() -> void:
	_drop_scratch(false)
	_unlinked = false
	_released = false
	_transcode_pid = -1
	_live_encode = false
	_punched = PUNCH_KEEP
	if not _avi.is_empty() and FileAccess.file_exists(_avi):
		Files.remove(_avi)


## Hold the scratch open and learn which descriptor holds it, so it can still be measured and released once its name is
## gone (see [member _hold]). The render and the encoder are other processes, so the one descriptor of ghost's that names
## the scratch is this one. Linux only (needs /proc); elsewhere the scratch keeps its name to the end.
func _hold_scratch() -> void:
	_drop_scratch(false)
	if OS.get_name() != "Linux":
		return
	_hold = FileAccess.open(_avi, FileAccess.READ)
	var dir := "/proc/%d/fd" % OS.get_process_id()
	var d := DirAccess.open(dir)
	if _hold == null or d == null:
		return
	var want := ProjectSettings.globalize_path(_avi)
	for fd in DirAccess.get_files_at(dir):
		if d.read_link(dir.path_join(fd)) == want:
			_held = dir.path_join(fd)
			return


## Take the scratch's name out of the folder, only once a release has worked through ghost's own handle.
func _unlink_scratch() -> void:
	if _unlinked or _held.is_empty():
		return
	if FileAccess.file_exists(_avi) and Files.remove(_avi).is_empty():
		_unlinked = true
		print("ghost: the scratch is given back as it is encoded - %s is out of the folder" % _avi.get_file())


## Where fallocate reaches the scratch: through ghost's own descriptor when there is one (checked to still be the scratch),
## else by name.
func _release_target() -> String:
	var want := ProjectSettings.globalize_path(_avi)
	if _held.is_empty():
		return "" if _unlinked else want
	var d := DirAccess.open(_held.get_base_dir())
	var link := d.read_link(_held) if d != null else ""
	return _held if link == want or link == want + " (deleted)" else ""


## Let go of the scratch: close ghost's handle; with [param remove], delete it if it still has a name.
func _drop_scratch(remove := true) -> void:
	if _hold != null:
		_hold.close()
		_hold = null
	_held = ""
	if remove and not _unlinked and not _avi.is_empty() and FileAccess.file_exists(_avi):
		Files.remove(_avi)
	_drop_made(_made_to)
	_made_to = ""


func _scratch_len() -> int:
	return _hold.get_length() if _hold != null else _file_size(_avi)


## The RIFF size in the scratch's header: 0 while Movie Maker is still writing, -1 when it cannot be read.
func _riff_size() -> int:
	var f := _hold if _hold != null else FileAccess.open(_avi, FileAccess.READ)
	if f == null:
		return -1
	f.seek(4)
	return f.get_32()


## The encoder quit while the render went on: the header is unfinished, so Movie Maker is still writing. A following
## encoder ends itself only after FOLLOW_TIMEOUT_US with nothing new, so this is a render stalled that long, or ffmpeg
## failing. Left alone, the render fills a file nobody reads and the export calls the short MP4 saved.
func _encoder_quit_early() -> void:
	if not _released:
		# nothing given back yet, so the AVI is whole: let the render finish and encode it then
		push_warning("ghost export: the encoder stopped early - encoding once the render finishes")
		_live_encode = false
		_drop_scratch(false)
		return
	var at := _read_transcode_pct()
	Subprocess.stop(_render_pid)
	_clear_override()
	_drop_scratch()
	if card_lost(FileAccess.get_file_as_string(ProjectSettings.globalize_path(RENDER_LOG))):
		_fail("⚠  The graphics card gave up at %d%%, most often because its memory is full: close what else uses it, and export again"
			% at, true)
		return
	_fail("⚠  Encoding stopped at %d%% while the render went on - export abandoned (see console)" % at)


## Whether a render's log [param said] ends in the graphics card's driver having given up on it.
static func card_lost(said: String) -> bool:
	return said.contains("print_lost_device_info") or said.contains("on_device_lost")


## The render stopped itself ([RenderWatch]): what it wrote is not the show, so none of it is kept, put back or uploaded. Its
## encoder is stopped rather than left to wait out the quiet file, and the MP4 it had begun goes: it is this export's own (the
## chosen path, which the encoder took over from its start, or a stretch's `.stretch.mp4`).
func _refuse_render(why: String) -> void:
	if Subprocess.alive(_transcode_pid):
		Subprocess.stop(_transcode_pid)
	_live_encode = false
	_drop_scratch()
	if not _out.is_empty() and FileAccess.file_exists(_out):
		Files.remove(_out)
	var advice := "  Keep the render window visible, or install xvfb-run." if _note_no_virtual_display else ""
	_fail("⚠  Render stopped: %s. Nothing was saved.%s" % [why, advice], true)


## Where a render says why it stopped itself, as a path the render (another process, maybe another project's user://) can use.
static func fault_path() -> String:
	return ProjectSettings.globalize_path(FAULT_FILE)


## Whether the window is being looked at: a line saying how an export ended counts down only then.
func _window_seen() -> bool:
	return RowStatus.window_seen(self)


const _PROGRESS_FILE := "user://transcode_progress.txt"


func _progress_reset() -> void:
	Files.write_text(_PROGRESS_FILE, "")


# ffmpeg writes `out_time_us=<microseconds>` lines to the progress file; the fraction of the captured song duration
# (`_song_dur`) it has reached is the transcode percent. Tolerates partial reads.
func _read_transcode_pct() -> int:
	if _song_dur <= 0.0:
		return _pct
	var best := _encoded_seconds()
	if best >= 0.0:
		_pct = clampi(int(round(best / _song_dur * 100.0)), 0, 99)
	return _pct


## How many seconds of video the encoder has written, -1 before it says.
func _encoded_seconds() -> float:
	if not FileAccess.file_exists(_PROGRESS_FILE):
		return -1.0
	var best := -1.0
	for line in FileAccess.get_file_as_string(_PROGRESS_FILE).split("\n"):
		if line.begins_with("out_time_us="):
			best = maxf(best, line.substr(12).to_float() / 1_000_000.0)
		elif line.begins_with("out_time_ms="):     # older ffmpeg (value is microseconds despite the name)
			best = maxf(best, line.substr(12).to_float() / 1_000_000.0)
	return best


## "" when the MP4 holds the whole of what the render was asked for, else what it came out as. Its length is the file's own
## (ffprobe), or what the encoder said it wrote when that cannot be read.
func _shortfall() -> String:
	var want := _wanted_seconds()
	var got := _media_seconds(_out)
	if got <= 0.0:
		got = _encoded_seconds()
	if not is_short(got, want):
		return ""
	return "The video came out %s long of the %s asked for" % [Clock.text(got), Clock.text(want)]


## How long the render was asked to be: a stretch's span ([Stitch]), else the whole take.
func _wanted_seconds() -> float:
	if not _stretch.is_empty():
		var sp: Vector2 = _stretch.get("span", Vector2.ZERO)
		return sp.y - sp.x
	return _song_dur


## Short of [param want] by more than an encode ends on - [constant SHORT_SLACK] seconds, or 1%, whichever is more. A length
## not known (0 or less, either one) is never short.
static func is_short(got: float, want: float) -> bool:
	if got <= 0.0 or want <= 0.0:
		return false
	return got < want - maxf(SHORT_SLACK, want * 0.01)


# Godot's AVI writer keeps 32-bit RIFF/LIST size fields; past 4 GiB the sizes wrap (mod 2^32) while the chunks after them
# stay correct. The repair sets the RIFF size and the movi LIST size to 0 ("size unknown, read to end of file"), so any
# demux becomes a sequential walk of the intact chunks. No-op under 4 GiB.
func _repair_avi_sizes(path: String) -> void:
	var f := Files.patch(path)
	if f == null:
		return
	if f.get_length() < 4294967296:
		f.close()
		return
	f.seek(4)
	f.store_32(0)                       # RIFF size -> unknown
	var pos := 12
	for i in 64:                        # walk top-level chunks to the movi LIST
		f.seek(pos)
		var tag := f.get_buffer(4).get_string_from_ascii()
		var csize := f.get_32()
		if tag == "LIST" and f.get_buffer(4).get_string_from_ascii() == "movi":
			f.seek(pos + 4)
			f.store_32(0)               # movi size -> unknown
			print("ghost export: repaired wrapped >4GiB AVI sizes in ", path.get_file())
			break
		if csize <= 0 or tag.is_empty():
			break
		pos += 8 + csize + (csize & 1)
	f.close()


## The sample rate a WAV declares, from its fmt chunk (canonical 44-byte header, rate at byte 24). Falls back to the
## formant synthesizer's rate if the file cannot be read.
static func _wav_rate(path: String) -> int:
	var f := FileAccess.open(path, FileAccess.READ)
	# (the voice by its path: named, it and all it names would be compiled before the home screen)
	var synth := int((load("res://src/voice/voice.gd") as GDScript).get_script_constant_map()["SR"])
	if f == null or f.get_length() < 44:
		return synth
	f.seek(24)
	var rate := f.get_32()
	f.close()
	return rate if rate > 0 else synth


## How long the PCM WAV at [param path] plays (seconds; 0 when unreadable) - [method _wav_seconds], for whoever else makes one.
static func wav_seconds(path: String) -> float:
	return _wav_seconds(path)


## How long a PCM WAV plays: its `data` chunk over the byte rate its `fmt ` chunk gives (rate x channels x bytes a sample),
## the chunks walked in case others come between; 0 when unreadable. Never from an assumed format: a neural voice renders at
## its model's rate (Piper's 22050), and a take is stereo when a voice leans ([VoiceFX]).
static func _wav_seconds(path: String) -> float:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null or f.get_length() < 12 or f.get_buffer(4).get_string_from_ascii() != "RIFF":
		return 0.0
	f.get_32()
	if f.get_buffer(4).get_string_from_ascii() != "WAVE":
		return 0.0
	var byte_rate := 0
	while f.get_position() + 8 <= f.get_length():
		var id := f.get_buffer(4).get_string_from_ascii()
		var size := f.get_32()
		var body := f.get_position()
		if id == "fmt " and size >= 16:
			f.seek(body + 8)
			byte_rate = f.get_32()
		elif id == "data":
			# a take still being written may say 0, or more than is there: what is there is what plays
			var have := f.get_length() - body
			return float(have if size == 0 or size > have else size) / float(byte_rate) if byte_rate > 0 else 0.0
		f.seek(body + size + (size & 1))
	return 0.0


func _file_size(path: String) -> int:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return 0
	var s := f.get_length()
	f.close()
	return s


# override.cfg lives in the project root only for the duration of a render; Godot reads it at startup to override
# project.godot (the export's output resolution and stretch mode). _ready() also clears a stale copy.
func _override_path() -> String:
	return Boot.project_dir().path_join("override.cfg")


## The size the scene is rendered at: the output size times the preset's supersample factor, rounded to an even number of
## pixels (yuv420p cannot encode an odd dimension). The output size is `_quality.w/h`; ffmpeg resolves one to the other.
func _render_w() -> int:
	return render_size(_quality).x


func _render_h() -> int:
	return render_size(_quality).y


## The size preset [param q] is rendered at ([method _render_w]).
static func render_size(q: Dictionary) -> Vector2i:
	var ss := float(q.get("ss", 1.0))
	return Vector2i(_even(int(q.w) * ss), _even(int(q.h) * ss))


static func _even(v: float) -> int:
	return int(round(v * 0.5)) * 2


## The presets a show in [param frame] is exported at.
static func qualities_for(frame: String) -> Array:
	match frame:
		"portrait": return PORTRAIT_QUALITIES
		"standard": return STANDARD_QUALITIES
	return QUALITIES


## The preset of [param frame]'s list an earlier export of [param w] x [param h] at [param fps] was made at, {} for none (a
## stretch is encoded as its export was, [method _on_stretch]).
static func quality_of(frame: String, w: int, h: int, fps: float) -> Dictionary:
	for q: Dictionary in qualities_for(frame):
		if int(q.w) == w and int(q.h) == h and absf(float(q.fps) - fps) < 0.01:
			return q
	return {}


## Why a frame offers fewer presets than landscape, said on the landscape ones it lacks.
const FEWER_WHY := {"standard": "Nothing finer in 4:3: an old screen's shape stops at 1080 lines."}


## The quality menu's items for a show in [param frame], `{id, text, disabled, tip}` each: its presets smallest first, each
## id its place in [method qualities_for]; then, where the frame has fewer than landscape, the rest of landscape's grayed
## with why.
static func quality_items(frame: String) -> Array[Dictionary]:
	var list := qualities_for(frame)
	var out: Array[Dictionary] = []
	for i in list.size():
		out.append({"id": i, "text": String(list[i].label), "disabled": false, "tip": ""})
	for i in range(list.size(), QUALITIES.size()):
		out.append({"id": i, "text": String(QUALITIES[i].label) + "  - landscape only", "disabled": true,
			"tip": String(FEWER_WHY.get(frame, ""))})
	return out


## The menu as the note and the show's frame have it.
func _label_qualities() -> void:
	_offered = _exports()
	_fill_qualities(Director.resolved_frame(), _offered)


## The menu filled with the note's [param exports], or with none the qualities of [param frame], and under it a stretch of an
## earlier export rendered again ([Stitch]).
func _fill_qualities(frame: String, exports: Array = []) -> void:
	_quality_menu.clear()
	for i in exports.size():
		_quality_menu.add_item("%s  (%s)" % [ExportList.name_of(exports[i], frame),
			ExportList.line_of(exports[i], frame, Director.video_length)], EXPORT_ID + i)
	if exports.size() > 1:
		_quality_menu.add_item("All of them", ALL_ID)
	for it: Dictionary in quality_items(frame) if exports.is_empty() else []:
		_quality_menu.add_item(String(it["text"]), int(it["id"]))
		var at := _quality_menu.get_item_index(int(it["id"]))
		_quality_menu.set_item_disabled(at, bool(it["disabled"]))
		_quality_menu.set_item_tooltip(at, String(it["tip"]))
	_quality_menu.add_separator()
	_quality_menu.add_item("A stretch again, into an earlier export…", STRETCH_ID)
	_quality_menu.set_item_tooltip(_quality_menu.get_item_index(STRETCH_ID),
		"Render only a stretch of an export you made before - a late fix - and put it back in its place: the rest of the\n"
		+ "video is copied as it was, never rendered again. The earlier file is kept beside it.")


## The OS window an export records in, and the override's stretch: a window shaped like the frame. Under the project's
## `expand` aspect Godot widens the viewport to the window's shape, so a 1080x1920 render in a 480x270 window would lose the
## edges of the picture. A portrait or standard override shapes the window like the frame and
## says `aspect="keep"`; a landscape one is written plainly.
static func override_text(w: int, h: int) -> String:
	var wide := w * 9 == h * 16
	var win := Vector2i(480, 270)
	if not wide:
		win = Vector2i(270, _even(270.0 * float(h) / float(maxi(w, 1)))) if h > w \
			else Vector2i(_even(270.0 * float(w) / float(maxi(h, 1))), 270)
	var t := "[display]\n\nwindow/size/viewport_width=%d\nwindow/size/viewport_height=%d\nwindow/size/window_width_override=%d\nwindow/size/window_height_override=%d\nwindow/stretch/mode=\"viewport\"\n" % [w, h, win.x, win.y]
	if not wide:
		t += "window/stretch/aspect=\"keep\"\n"
	return t + "\n[editor]\n\nmovie_writer/video_quality=1.0\n"


## What the render is told to walk, "" for the seeded show: the note's storyboard as its panel plans it ([member
## show_provider]), else the one the Director is walking. A file's is its path; one a note keeps is written out in its loaded
## form beside the render's other scratch.
func _storyboard_arg() -> String:
	var plan: Variant = show_provider.call() if show_provider.is_valid() else {}
	return board_arg(plan if plan is Dictionary else {}, "user://export_storyboard.yaml")


## The words after a render's `--` that say what show it plays, the export's and an audit run's alike ([AuditSteps]): the take
## [param song], its spectrum [param cache] ("" for none: an audit run bakes its own, `--use-bake`), the show's settings written
## at [param show] ([method Director.write_show_settings]) and the storyboard [param board] ("" for none, [method board_arg]) -
## and the seed, the format and the frame the session has, or [param frame].
static func show_args(song: String, cache: String, show: String, board: String, frame := "") -> PackedStringArray:
	var args := PackedStringArray(["--export", "--audio", song, "--show-settings", show])
	if not cache.is_empty():
		args.append_array(PackedStringArray(["--bake-file", cache]))
	# The seed: pin it only when there is a live session to reproduce (passing session_seed() otherwise would pin the render to
	# 0). Omitting --seed lets the render resolve it from the audio's own fingerprint (see Director._resolve_seed), so the
	# same take always renders the same show.
	var seed_val := Director.session_seed()
	if seed_val != 0:
		args.append_array(PackedStringArray(["--seed", str(seed_val)]))
	# The format, passed explicitly: `--format` overrides the saved setting for one run, and the render must reproduce the
	# session, not the remembered default - and the frame, for the same reason
	args.append_array(PackedStringArray(["--format", Director.resolved_format(), "--frame", frame if not frame.is_empty()
		else Director.resolved_frame()]))
	if not board.is_empty():
		args.append_array(PackedStringArray(["--storyboard", board]))
	return args


## The storyboard a render of the show plays, as `--storyboard` takes it: a written one by its file, a drawn one written at
## [param scratch], from the mode's [param plan] (`board`, `source`) or the Director's own where it walks one by hand; "" for
## none.
static func board_arg(plan: Dictionary, scratch: String) -> String:
	var board: Variant = plan.get("board", {})
	if board is Dictionary and not (board as Dictionary).is_empty():
		var named := String(plan.get("source", ""))
		return named if not named.is_empty() else _write_board(Storyboard.raw_of(board as Dictionary), scratch)
	if not Director.is_manual():
		return ""
	var source := Director.storyboard_source()
	return source if not source.is_empty() else _write_board(Director.storyboard_data(), scratch)


static func _write_board(data: Dictionary, scratch: String) -> String:
	var path := ProjectSettings.globalize_path(scratch)
	if not Files.write_text(path, Storyboard.to_yaml(data)).is_empty():
		push_warning("ghost export: could not write the note's storyboard for the render (%s)" % path)
		return ""
	return path


func _write_override(w: int, h: int) -> void:
	# viewport_* set the rendered (recorded) resolution; window_*_override shrink the OS window to a floater. In "viewport"
	# stretch mode the two are independent. The window must stay drawable: minimizing it makes Godot skip rendering (see
	# boot.gd).
	# The intermediate's quality (the [editor] half of [method override_text]; see MaskExport.write_override): Godot writes
	# .avi as MJPEG in yuvj420p at `video_quality` 0.75, a lossy generation before x264 sees a frame (42.6 dB through the
	# default intermediate against 45.5 for a single generation). The bigger scratch file is deleted seconds later.
	if not Files.write_text(_override_path(), override_text(w, h)).is_empty():
		push_warning("ghost export: could not write override.cfg (resolution may default)")


## The render's override.cfg removed - never by a read-only process (a test, a probe), which may run beside a live export.
func _clear_override() -> void:
	if Settings.is_read_only():
		return
	var path := _override_path()
	if FileAccess.file_exists(path):
		Files.remove(path)


## [param sticky]: the line stays until the next export rather than for a few seconds - for what failed after a render that
## may have run for hours with nobody watching. The ⤓ comes back meanwhile.
func _fail(msg: String, sticky := false) -> void:
	_clear_override()
	_upload_this = false
	_plans = []
	_stretch = {}            # a stretch that failed is over: the next export is a whole one
	_space_note = ""
	if _space_dialog != null and _space_dialog.visible:
		_space_dialog.hide()
	_state = "done"
	_done_t = 8.0
	if sticky:
		_state = "idle"
		_note_t = 0.0
	_set_status(msg, Color(1.0, 0.7, 0.6))
	push_warning("ghost export: " + msg)


func _set_status(text: String, color: Color) -> void:
	var t := (_first_said + "   " if _later and not _first_said.is_empty() else "") + text + _sign_note()
	if t != _status.text:
		_status.text = t
		# back to one line's height after the text: a label grown by a long line does not shrink by itself
		_status.offset_top = -Shell.STATUS_TOP - _inset
		StatusLog.say("export", t)
	_status.add_theme_color_override("font_color", color)
	_status.visible = true


# --- YouTube -------------------------------------------------------------------------------------

## While an export going to YouTube is being made, how its sign-in stands, on the progress line.
func _sign_note() -> String:
	if not _upload_this or not (_prepping or _state in ["baking", "rendering", "transcoding"]):
		return ""
	match _sign:
		"client":
			return "   ⇪ import your Google client file"
		"signing_in":
			return "   ⇪ sign in to YouTube in the browser"
		"ok":
			var named := YouTube.name_of(YouTube.channel(_sign_landed))
			return "   ⇪ YouTube: " + (named if not named.is_empty() else "signed in")
		"failed":
			return "   ⇪ no upload: " + _sign_why
	return ""


## Is a mode's take being made for an export right now? The take is a coroutine on the mode's panel ([member
## take_provider]), so the mode must not be left meanwhile (see main.leave_blocker).
func preparing() -> bool:
	return _prepping


## Whether a render has the graphics card, or is about to.
func rendering() -> bool:
	return not _plans.is_empty() or _state in ["baking", "rendering"]


## Whether an export is being made, from its take to its last file: between one video and the next,
## too. Nothing heavy is begun beside one.
func making() -> bool:
	return _prepping or _besides or not _plans.is_empty() \
		or _state in ["space_wait", "baking", "rendering", "transcoding", "stitching"]


## Whether an export or what is done with it is under way: this window is not to go.
func at_work() -> bool:
	return making() or not _state in ["idle", "done", "failed"]


## What the mode would upload now, {} for nothing (see [member upload_provider]).
func _upload_peek() -> Dictionary:
	if not upload_provider.is_valid():
		return {}
	var m: Variant = upload_provider.call("")
	return m if m is Dictionary else {}


## Where an upload described by [param meta] goes: its card's targets, YouTube for a card that names none.
static func targets_of(meta: Dictionary) -> Array:
	var to: Variant = meta.get("targets", ["youtube"])
	return Array(to) if to is Array or to is PackedStringArray else ["youtube"]


## The scopes an upload described by [param meta] asks Google for: the upload's, and the
## playlists' when it joins one.
static func scopes_for(meta: Dictionary) -> Array:
	return [YouTube.SCOPE, YouTube.PLAYLIST_SCOPE] if not str(meta.get("playlist", "")).is_empty() else [YouTube.SCOPE]


# --- what a YouTube card asks of the exporter -----------------------------------------------------
#
# The sign-in, its dialog and the Google client's file dialog stay here, beside the upload that waits on them: the exporter
# outlives every note. A card ([YouTubeCard]) calls these and reads [method youtube].

## The sign-in and the upload (youtube.gd), for a card to read its phase and progress and to list playlists through.
func youtube() -> YouTube:
	return _yt


## Sets uploads up, visibly: the sign-in of channel [param channel] (called [param named]; "" for a new one) asking for
## [param scopes], when none is kept or it may not do all of them; and the Google client file first when a sign-in is
## needed and none is kept. A browser goes through the client [param through] names, "" for the channel's own ([method
## YouTube.client_for]); [param move] opens it even for a channel still signed in, which keeps that sign-in unless this one
## lands. [param then] runs once signed in, handed the channel's id; nothing runs on a cancel or a failure.
func youtube_sign_in(then := Callable(), scopes: Array = [YouTube.SCOPE], channel := "", named := "", through := "",
	move := false) -> void:
	_check_sign_in(then, scopes, channel, named, through, move)


# The window of the steps that make a Google client, compiled and made as it is first asked for: few launches open it.
func _google() -> Window:
	if _setup == null:
		_setup = (load("res://src/export/google_setup.gd") as GDScript).new()
		_setup.connect(&"file_asked", _client_dialog.popup_centered)
		_setup.connect(&"kept", _on_client_kept)
		_setup.connect(&"sign_in", _on_setup_sign)
		_setup.visibility_changed.connect(_on_setup_shown)
		add_child(_setup)
	return _setup


## The steps that make a Google client (another one, when one is kept): [param then] runs once it is imported, [param sign] as
## the last step, its sign-in, is pressed.
func youtube_setup(then: Callable, sign: Callable) -> void:
	_client_then = then
	_setup_sign = sign
	_google().call(&"begin")


## Sign out of channel [param channel] and take it off the list.
func youtube_sign_out(channel: String) -> void:
	_sign_out(channel)


## Send the upload that waits in pending.json (an earlier export's, from any note).
func youtube_resume() -> void:
	_resume_upload()


## The saved export this note's Upload card last sent (its record's latest upload), "" for none or one no longer on the disk.
func youtube_last_export() -> String:
	return String(_last_sent()[0])


# The newest saved file the note's uploads record, and the record it is in: of the show's own shape, or another's. ["", ""] for
# none.
func _last_sent() -> Array:
	var rec := str(_upload_peek().get("record", ""))
	var out := ["", ""]
	for r: String in [rec, ExportList.wide_record(rec)] if not rec.is_empty() else []:
		var ups := YouTube.uploads_in(r)
		var file := str((ups.back() as Dictionary).get("file", "")) if not ups.is_empty() else ""
		if not file.is_empty() and FileAccess.file_exists(file) and (String(out[0]).is_empty()
				or FileAccess.get_modified_time(file) > FileAccess.get_modified_time(String(out[0]))):
			out = [file, r]
	return out


## That export ([method youtube_last_export]) sent up again as the note's Upload card says now - its title, words, tags,
## thumbnail and playlist, worked out as an export's own upload is - queued and sent as one is: a new video beside the one before.
## "" begun, else why not.
func youtube_upload_again() -> String:
	if _prepping \
		or _state in ["baking", "rendering", "transcoding", "stitching", "preparing", "upload_wait", "uploading", "tiktok"]:
		return "an export or an upload is under way"
	var sent := _last_sent()
	var file := String(sent[0])
	if file.is_empty():
		return "this note has no saved export to send"
	var take := Spectrum.audio_path()
	var meta: Variant = upload_provider.call(take) if upload_provider.is_valid() else {}
	if not (meta is Dictionary) or (meta as Dictionary).is_empty():
		return "this note's Upload card describes nothing to send"
	if (meta as Dictionary).has("refused"):
		return str((meta as Dictionary)["refused"])
	_upload_meta = meta
	_upload_meta["record"] = sent[1]
	_out = file
	if take.get_extension().to_lower() == "wav":
		_song_dur = _wav_seconds(take)
	# the sign-in settled first, as an export settles it as it starts: the queued upload goes once it has
	if targets_of(meta).has("youtube"):
		_check_sign_in(Callable(), scopes_for(meta), str((meta as Dictionary).get("channel", "")),
			str((meta as Dictionary).get("channel_name", "")),
			str((meta as Dictionary).get("client", "")), false, false)
	_queue_upload()
	_set_status("⏳  Sending %s up again…" % file.get_file(), Color(0.85, 0.9, 1.0))
	return ""


## Is an upload on its way - its thumbnail being taken, its sign-in awaited, or its bytes going up?
func youtube_busy() -> bool:
	return _state in ["preparing", "upload_wait", "uploading"]


## Whether an upload or a sign-in is at work, or TikTok's page waits for the author to post it: what would be lost with this
## window.
func sending() -> bool:
	return youtube_busy() or (_yt != null and not String(_yt.phase).is_empty()) \
		or (_tk != null and (not String(_tk.phase).is_empty() or _tk.page_waiting()))


## TikTok's sign-in and upload (tiktok.gd), for a card to sign in through and read its phase and progress.
func tiktok() -> TikTok:
	return _tk


## Send the TikTok upload that waits (an earlier export's, from any note), unless an export or upload is under way.
func tiktok_resume() -> void:
	if _prepping \
		or _state in ["baking", "rendering", "transcoding", "stitching", "preparing", "upload_wait", "uploading", "tiktok"]:
		return
	if TikTok.pending().is_empty():
		return
	_upload_file = str(TikTok.pending().get("file", ""))
	_tiktok_next = true
	_tiktok_said = ""
	_start_tiktok("")


## The sign-in an upload needs, settled where the person can see it: channel [param channel]'s kept sign-in is renewed, and one
## that is missing, has lapsed or may not do all of [param scopes] (or a new channel's, "") opens the browser beside a dialog that
## says what is awaited, can open the page again, copy its link, and cancel; with no Google client kept, the steps that make one
## come first ([GoogleSetup]). A sign-in that lands on another channel than [param channel] (called [param named]) is kept for
## that one and fails this, saying so. A newer check replaces one still waiting. [param then] runs once signed in, handed the
## channel; the export's own check runs nothing (its upload waits on [member _sign]). [param through] and [param move]: see
## [method youtube_sign_in]. Only the person's own press moves a channel.
func _check_sign_in(then := Callable(), scopes: Array = [YouTube.SCOPE], channel := "", named := "", through := "",
	move := false, may_ask := true) -> void:
	_sign_attempt += 1
	var mine := _sign_attempt
	_sign_then = then
	_sign_scopes = scopes
	_sign_channel = channel
	_sign_named = named
	_sign_through = through
	_sign_move = move
	_sign_why = ""
	_sign = "checking"
	if YouTube.signed_in(channel) and not move:
		var tok: Dictionary = await _yt.access_token(channel)
		if mine != _sign_attempt:
			return
		if not tok.has("error") and YouTube.missing_scopes(scopes, channel).is_empty():
			_signed_in(then, channel)
			return
		if tok.has("error") and not tok.has("signed_out"):
			# Google could not be reached: a browser would not help
			_sign = "failed"
			_sign_why = str(tok["error"])
			if then.is_valid():
				_show_sign_failed(_sign_why)
			return
	# only a person's press opens a browser or a file dialog: an export, a resume or an upload sent again says what is missing
	if not may_ask:
		_sign = "failed"
		_sign_why = ("not signed in - press Sign in on the Upload card" if YouTube.has_client()
			else "no Google client - set it up on the Upload card")
		return
	if not YouTube.has_client():
		_sign = "client"
		youtube_setup(Callable(), func() -> void: _check_sign_in(then, scopes, channel, named, through, move))
		return
	# A sign-in replaces the one kept, so it asks again for what that one could already do
	var ask: Array = [YouTube.SCOPE]
	for sc: Variant in scopes + ([YouTube.PLAYLIST_SCOPE] if YouTube.granted(YouTube.PLAYLIST_SCOPE, channel) else []):
		if not ask.has(sc):
			ask.append(sc)
	_sign = "signing_in"
	_show_sign_wait()
	var got: Dictionary = await _yt.sign_in(ask, through, channel)
	if mine != _sign_attempt:
		return
	var err := str(got.get("error", ""))
	var landed: Dictionary = got.get("channel", {}) if got.get("channel") is Dictionary else {}
	var id := str(landed.get("id", ""))
	if err.is_empty() and not channel.is_empty() and id != channel:
		var meant := named if not named.is_empty() else YouTube.name_of(YouTube.channel(channel))
		meant = meant if not meant.is_empty() else "the channel this note uploads to"
		err = "that signed in to %s, not %s - sign in again and choose %s" % [YouTube.name_of(landed), meant, meant]
	if err.is_empty() and not YouTube.missing_scopes(scopes, id).is_empty():
		err = "Google signed in without letting Ghost Notes see and manage the channel's playlists"
	if err.is_empty():
		_signed_in(then, id)
		return
	_sign = "failed"
	_sign_why = err
	_show_sign_failed(err)


func _signed_in(then: Callable, channel: String) -> void:
	_sign = "ok"
	_sign_landed = channel
	if _state == "idle":
		_note_t = 5.0
		_set_status("✓  Signed in to YouTube as %s" % YouTube.name_of(YouTube.channel(channel)), SAID_DONE)
	if then.is_valid():
		then.call(channel)


func _show_sign_wait() -> void:
	var meant := _sign_named if not _sign_named.is_empty() else YouTube.name_of(YouTube.channel(_sign_channel))
	_note_t = 0.0
	_set_status(SIGN_WAIT % (" as " + meant if not meant.is_empty() else "") + SIGN_BLOCKED % _sign_project(),
		Color(0.95, 0.92, 0.7))


func _show_sign_failed(why: String) -> void:
	var hint := SIGN_BLOCKED % _sign_project() if why.contains("timed out") or why.contains("access_denied") else ""
	if _state == "idle":
		_note_t = 20.0
	_set_status("⚠  The YouTube sign-in did not finish: %s.%s" % [why, hint], Color(1.0, 0.7, 0.6))


## The Cloud project the sign-in at hand goes through, which is whose test users Google asks after.
func _sign_project() -> String:
	return YouTube.client_name(YouTube.client_for(_sign_through, _sign_channel))


## The Google client file, picked: imported, as one the steps found is.
func _on_client_file(path: String) -> void:
	var err := String(_google().call(&"take", path))
	if not err.is_empty():
		_note_t = 10.0
		_set_status("⚠  " + err, Color(1.0, 0.7, 0.6))


func _on_client_kept(_key: String) -> void:
	_note_t = 6.0
	_set_status("✓  Google client imported - it stays on the Client list of every Upload card", SAID_DONE)
	if _client_then.is_valid():
		_client_then.call()


func _on_setup_sign() -> void:
	var sign := _setup_sign
	_setup_sign = Callable()
	if sign.is_valid():
		sign.call()


## The steps closed with no sign-in asked for: one that waited on them has failed, and an upload waiting on it stays resumable.
func _on_setup_shown() -> void:
	if _setup.visible:
		return
	_client_then = Callable()
	_client_failed.call_deferred("no Google client was set up" if String(_setup.get(&"client")).is_empty()
		else "the sign-in was left for later")


func _client_failed(why: String) -> void:
	if _sign != "client":
		return
	_sign_attempt += 1
	_sign = "failed"
	_sign_why = why


## The saved export joins the queue at once, so a quit, a lapsed sign-in or a dropped connection leaves it resumable, and
## goes up once the sign-in settles (see the `upload_wait` state).
func _queue_upload() -> void:
	_upload_this = false
	var to := targets_of(_upload_meta)
	_tiktok_next = false
	_tiktok_said = ""
	if to.has("tiktok"):
		_queue_tiktok()
	if not to.has("youtube"):
		_upload_file = _out
		_start_tiktok(_status.text)
		return
	# The thumbnail first, as the YouTube card chose it: a picture made for it, beside the video so the queued upload holds its
	# own; or a frame of the saved video at the moment named. One that cannot be had only costs the thumbnail, and the line
	# says why.
	var thumb := ""
	var given := str(_upload_meta.get("thumbnail", ""))
	var at := float(_upload_meta.get("thumbnail_at", -1.0))
	_thumb_why = str(_upload_meta.get("thumbnail_why", ""))
	if not given.is_empty():
		thumb = _beside(given, _out)
	elif at >= 0.0:
		_state = "preparing"
		thumb = await _take_thumbnail(_out, at)
	# the note's channel; a note with none yet goes to the one its sign-in lands on
	var channel := str(_upload_meta.get("channel", ""))
	if channel.is_empty() and _sign == "ok":
		channel = _sign_landed
	var q: Dictionary = YouTube.queue(_out, YouTube.video_body(_upload_meta, _out.get_file().get_basename()),
		channel, str(_upload_meta.get("record", "")), thumb, str(_upload_meta.get("playlist", "")),
		str(_upload_meta.get("management_policy", "none")))
	if q.has("error"):
		_state = "done"
		_done_t = 30.0
		_set_status("✓  Saved  %s   ⚠ not uploaded: %s" % [_out, q["error"]], Color(1.0, 0.85, 0.6))
		_start_tiktok(_status.text)
		return
	_upload_file = _out
	_state = "upload_wait"


## The saved export joins TikTok's queue, as the card described it (tiktok.gd's `post_of`); its result is recorded beside the
## mode's YouTube record. Why it could not is kept for the line.
func _queue_tiktok() -> void:
	var rec := str(_upload_meta.get("record", ""))
	var q: Dictionary = TikTok.queue(_out, TikTok.post_of(_upload_meta, _song_dur),
		rec.get_base_dir().path_join("tiktok.json") if not rec.is_empty() else "")
	if q.has("error"):
		_tiktok_said = "⚠ not sent to TikTok: %s" % q["error"]
		return
	_tiktok_next = true


## Once YouTube's part is over (or there is none), the TikTok upload queued for this export goes; [param before] is what the
## line said of the rest, kept in front of TikTok's.
func _start_tiktok(before: String) -> void:
	if not _tiktok_next:
		if not _tiktok_said.is_empty():
			_set_status(before + "   " + _tiktok_said, Color(1.0, 0.85, 0.6))
			_tiktok_said = ""
		return
	_tiktok_next = false
	_tiktok_before = before
	_run_tiktok()


func _run_tiktok() -> void:
	_state = "tiktok"
	var post: Dictionary = TikTok.pending().get("post", {}) if TikTok.pending().get("post") is Dictionary else {}
	var res: Dictionary = await _tk.resume()
	_state = "done"
	_done_t = 60.0
	var lead := (_tiktok_before + "   ") if not _tiktok_before.is_empty() else ""
	if res.has("error"):
		var later := "" if TikTok.pending().is_empty() else " - send it again from the Upload card"
		_set_status(lead + "⚠  TikTok: %s%s" % [res["error"], later], Color(1.0, 0.7, 0.6))
		return
	var url := str(res.get("url", ""))
	if not url.is_empty() and _tiktok_before.find("link copied") < 0:
		DisplayServer.clipboard_set(url)
	var said := ""
	match str(res.get("status", "")):
		"SEND_TO_USER_INBOX":
			said = ("✓  Sent to the inbox of TikTok's phone app: open its notification there to post it" if not TikTok.sandboxed()
				else "⚠  TikTok took the draft, but from a Sandbox app it may never show it: look in the phone app's inbox, or upload "
					+ "the video by hand")
		"ON_PAGE":
			var missed: PackedStringArray = res.get("missed", PackedStringArray())
			said = "✓  Ready on TikTok's page: look it over there and press Post" if missed.is_empty() \
				else "⚠  On TikTok's page, but %s could not be filled in: do that there, then press Post" % " and ".join(missed)
		"PUBLISH_COMPLETE":
			said = "✓  Posted to TikTok (%s)%s" % [str(TikTok.PRIVACIES.get(str(post.get("privacy", "")), "posted")),
				(": %s" % url) if not url.is_empty() else ""]
		_:
			said = "✓  Sent to TikTok - it is still processing there" if str(post.get("mode", "")) == "post" \
				else "✓  Sent to TikTok - it reaches your TikTok app's inbox once processed"
	_set_status(lead + said, SAID_DONE)


## A frame of [param video] at [param at] seconds, as a 1280x720 JPEG beside it (YouTube's thumbnail size): its path, or ""
## when ffmpeg could not make one.
func _take_thumbnail(video: String, at: float) -> String:
	var jpg := video.get_basename() + ".thumbnail.jpg"
	Files.remove(jpg)
	var pid := Subprocess.start("ffmpeg", thumbnail_args(video, jpg, at, int(_quality.h) > int(_quality.w)), "thumbnail")
	if pid <= 0:
		return ""
	var t0 := Time.get_ticks_msec()
	while Subprocess.alive(pid) and Time.get_ticks_msec() - t0 < 30000:
		await (Engine.get_main_loop() as SceneTree).process_frame
	if Subprocess.alive(pid):
		Subprocess.stop(pid)
		return ""
	if _file_size(jpg) < 1024:
		push_warning("ghost export: no thumbnail could be taken from %s at %.1f s" % [video.get_file(), at])
		return ""
	print("ghost: thumbnail taken at %.1f s -> %s" % [at, jpg])
	return jpg


## The picture at [param image] copied beside [param video] as its thumbnail: the copy's path, or the picture's own when it
## cannot be copied.
static func _beside(image: String, video: String) -> String:
	var to := video.get_basename() + ".thumbnail." + image.get_extension().to_lower()
	if not FileAccess.file_exists(image):
		return ""
	Files.remove(to)
	return to if Files.copy(image, to).is_empty() else image


## ffmpeg's arguments for [method _take_thumbnail]: seek, one frame, cut about its middle to YouTube's shape and scaled to
## 1280x720 (720x1280 for a portrait frame), as a painted one is cut ([method YouTubeThumbnail.fit]): a 4:3 frame loses its
## top and bottom, never stretched.
static func thumbnail_args(video: String, jpg: String, at: float, portrait := false) -> PackedStringArray:
	var cut := "crop=w=min(iw\\,ih*9/16):h=min(ih\\,iw*16/9)" if portrait else "crop=w=min(iw\\,ih*16/9):h=min(ih\\,iw*9/16)"
	return PackedStringArray(["-y", "-nostdin", "-loglevel", "error", "-ss", "%.3f" % maxf(at, 0.0), "-i", video,
		"-frames:v", "1", "-vf", "%s,scale=%s:flags=lanczos" % [cut, "720:1280" if portrait else "1280:720"], "-q:v", "2", jpg])


## What a finished portrait export says when it is too long to be a Short.
func _shorts_note() -> String:
	if int(_quality.h) > int(_quality.w) and _song_dur > SHORT_MAX:
		return "   - %s long, so not a Short (3:00 at most)" % Clock.text(_song_dur)
	return ""


func _resume_upload() -> void:
	var p: Dictionary = YouTube.pending()
	if p.is_empty():
		return
	_thumb_why = ""
	_upload_file = str(p.get("file", ""))
	_state = "upload_wait"
	_check_sign_in(Callable(), scopes_for(p), str(p.get("channel", "")), "", "", false, false)


## Send the queued upload; the state is set before the first await, so the frame loop starts it once. One queued before its
## note had a channel goes to the one its sign-in landed on.
func _run_upload() -> void:
	await _run_youtube()
	_start_tiktok(_status.text)


func _run_youtube() -> void:
	_state = "uploading"
	if _sign == "ok":
		YouTube.aim_pending(_sign_landed)
	# who it was meant for, read before the upload forgets its pending record
	var body: Variant = YouTube.pending().get("body", {})
	var status: Variant = (body as Dictionary).get("status", {}) if body is Dictionary else {}
	var asked := str((status as Dictionary).get("privacyStatus", YouTube.PRIVACY)) if status is Dictionary else YouTube.PRIVACY
	var res: Dictionary = await _yt.resume()
	_state = "done"
	_done_t = 60.0
	if res.has("error"):
		var later := "" if YouTube.pending().is_empty() else " - resume it from the Upload card"
		_set_status("⚠  The YouTube upload stopped: %s%s" % [res["error"], later], Color(1.0, 0.7, 0.6))
		return
	var url := str(res.get("url", ""))
	var privacy := str(res.get("privacy", ""))
	DisplayServer.clipboard_set(url)
	var thumb_err := str(res.get("thumbnail_error", "")) if not str(res.get("thumbnail_error", "")).is_empty() else _thumb_why
	if not thumb_err.is_empty():
		push_warning("ghost: YouTube - the thumbnail was not set: " + thumb_err)
	var list_err := str(res.get("playlist_error", ""))
	if not list_err.is_empty():
		push_warning("ghost: YouTube - the video was not added to its playlist: " + list_err)
	var warn := ("   ⚠ thumbnail not set: " + thumb_err) if not thumb_err.is_empty() else ""
	if not list_err.is_empty():
		warn += "   ⚠ not in the playlist: " + list_err
	var management: Dictionary = res.get("management", {})
	var policy_err := str(management.get("error", ""))
	if not policy_err.is_empty():
		warn += "   ⚠ playlist policy incomplete: " + policy_err
		push_warning("ghost: YouTube - playlist policy incomplete: " + policy_err)
	elif not management.is_empty():
		warn += "   Older videos unlisted: %d" % int(management.get("unlisted", 0))
	if not privacy.is_empty() and privacy != asked:
		# An unaudited Cloud project's upload may stay private; follow-up results still need to be shown.
		_set_status("✓  On YouTube, but YouTube kept it %s: %s (link copied)%s" % [privacy, url, warn], Color(1.0, 0.85, 0.6))
		push_warning("ghost: YouTube kept the upload %s - uploads from a Cloud project that has not "
			% privacy + "passed YouTube's API audit stay private until it does")
		return
	_set_status("✓  On YouTube (%s): %s  (link copied)%s" % [privacy if not privacy.is_empty() else asked, url, warn],
		SAID_DONE if thumb_err.is_empty() and list_err.is_empty() and policy_err.is_empty() else Color(1.0, 0.85, 0.6))


func _sign_out(channel: String) -> void:
	var named := YouTube.name_of(YouTube.channel(channel))
	await _yt.sign_out(channel)
	_note_t = 6.0
	_set_status("Signed out of %s and took it off the list (the Google client file stays imported)"
		% (named if not named.is_empty() else "the channel"), Color(0.95, 0.92, 0.7))


## Lift the button and its status line clear of whatever the mode has put along the bottom of the frame. See
## Chrome.bottom_inset.
func set_bottom_inset(v: float) -> void:
	_inset = v
	if _btn != null and _btn.get_parent() == self:      # in the row, the row moves it
		Shell.on_floor(_btn, _inset)
	_place_status()


## The status line has a row of its own above the buttons, and wraps: as wide as the window allows, never wider than
## [constant STATUS_W], ending at the row's right edge, extra lines growing upward. (See [method set_bottom_inset] for when
## a mode claims the bottom of the frame.)
func _place_status() -> void:
	if _status == null:
		return
	var w := STATUS_W
	var vp := get_viewport() if is_inside_tree() else null
	if vp != null:
		w = minf(STATUS_W, maxf(160.0, vp.get_visible_rect().size.x - 56.0))
	Shell.over_corner(_status, w, _inset)
