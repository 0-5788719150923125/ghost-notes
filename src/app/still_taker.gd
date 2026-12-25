extends "res://src/app/stage_main.gd"

## StillTaker - one picture of one episode at one moment, as the stage process draws it ([StageMain]) and for nobody's window:
## started with `--still <folder>` by [PortfolioKeeper], on a display of its own. It reads the author's things and writes nothing
## but what is in that folder:
##
##   job.json   {note (a path), seed, at (seconds), size [w, h]}
##   still.png  the picture, without the subtitles
##   said.json  {at, placed, files: what its show was made of, for the next look at whether that moved} - or {why}: there is none
##
## Test: tests/app/portfolio_keeper_unit.gd holds what is done with what it leaves.

## How long the show stands with nothing being made before it is believed, how long before its moment it is played from (what
## the camera comes near is made then), how far past it is still its moment, and how long all of it may take (seconds).
const SETTLED := 4.0
const DRAWN := 6.0
const LATE := 2.0
const LONGEST := 1200.0

var _folder := ""
var _seed := 0
var _at := 0.0
var _to := 0.0                # ...as far as the show goes
var _began := 0               # how many times it was past its moment before it could be taken
var _step := ""
var _stood := 0.0
var _took := 0.0
var _said := "-"


static func job_folder() -> String:
	var args := OS.get_cmdline_user_args()
	return args[args.find(PortfolioKeeper.FLAG) + 1] if args.has(PortfolioKeeper.FLAG) and args.find(PortfolioKeeper.FLAG) + 1 \
		< args.size() else ""


func _ready() -> void:
	_picture = get_parent() as SubViewport
	_folder = job_folder()
	var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(_folder.path_join(PortfolioKeeper.JOB)))
	if not read is Dictionary:
		_failed("there is no job in %s" % _folder)
		return
	var job: Dictionary = read
	KeptStages.at_once = KeptStages.writable()
	# (a still is a picture to keep: all of a wide world, whatever it costs)
	Graphics.overrides["detail"] = 0
	_seed = int(job["seed"])
	_at = float(job["at"])
	var size: Array = job["size"]
	_picture.size = Vector2i(int(size[0]), int(size[1]))
	_picture.size_2d_override = _picture.size
	_set_up()
	_opening = String(job["note"])
	_wanted = _scripts_of(_opening)
	ScriptsAhead.first(_wanted)
	_step = "opening"


func _process(delta: float) -> void:
	if _step.is_empty():
		return
	_run(delta)
	# (by the clock: a frame says no more than an eighth of a second, however long it was)
	_took = Time.get_ticks_msec() / 1000.0
	var waits := _waits_for()
	if waits != _said:
		_said = waits
		print("ghost still: %d s, %s: %s" % [roundi(_took), _step, waits if not waits.is_empty() else "it stands"])
	if _took > LONGEST:
		_failed("the show was not up after %d minutes (%s)" % [roundi(LONGEST / 60.0), waits])
		return
	# (a long frame is not a long time of standing still: as long as one of a process given the least of the card, at most)
	_stood = _stood + minf(delta, 1.0 / CardShare.LEAST_FPS) if waits.is_empty() else 0.0
	match _step:
		"opening":
			if _opening.is_empty():
				_step = "standing" if _turn_to(_seed) else ""
				if _step.is_empty():
					_failed("the note has no episodes")
		"standing":
			if _stood > SETTLED:
				_stood = 0.0
				_to = clampf(_at, 0.0, maxf(Spectrum.scrub_length() - 0.5, 0.0))
				# (played into it: a reading begun in its middle opens from black, as one begun at its top does)
				Spectrum.transport_play()
				Spectrum.seek(maxf(_to - DRAWN, 0.0))
				_step = "looking"
		"looking":
			for s in get_tree().root.find_children("*", "Subtitles", true, false):
				(s as CanvasLayer).visible = false
			var at := Spectrum.scrub_position()
			if _stood > 1.0 and at >= _to and (at < _to + LATE or _began > 1):
				_keep_still()
			elif _stood > 1.0 and at >= _to + LATE:
				_began += 1
				_step = "standing"


# What the show is not up for yet, "" once it is.
func _waits_for() -> String:
	if _episode_shown().get_file() != str(_seed):
		return "episode %s is not the one shown (%s is)" % [_seed, _episode_shown().get_file()]
	if not Spectrum.timed() or Spectrum.scrub_length() <= 0.0:
		return "nothing is on its clock"
	return "being made: " + ", ".join(Spectrum.held_for()) if Spectrum.being_built() else ""


# Episode [param seed] opened and held. False with no episodes there.
func _turn_to(seed: int) -> bool:
	var cards := get_tree().root.find_children("*", "EpisodesCard", true, false)
	if cards.is_empty():
		return false
	(cards[0] as EpisodesCard).hold_episode(seed)
	return true


func _keep_still() -> void:
	_step = ""
	await RenderingServer.frame_post_draw
	var image := _picture.get_texture().get_image()
	var why := Files.save_image(image, _folder.path_join(PortfolioKeeper.STILL))
	if not why.is_empty():
		_failed(why)
		return
	_end({"at": Spectrum.scrub_position(), "placed": _placed(), "files": Array(Showcase.loaded_files())}, "taken")


func _failed(why: String) -> void:
	_end({"why": why}, why)


func _end(said: Dictionary, in_words: String) -> void:
	_step = ""
	Files.write_json(_folder.path_join(PortfolioKeeper.SAID), said)
	print("ghost still: %s" % in_words)
	# (nothing of it is to be kept, and a show half made is not waited for)
	Subprocess.reap_all()
	OS.kill(OS.get_process_id())
