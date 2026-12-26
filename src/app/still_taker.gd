extends "res://src/app/stage_main.gd"

## StillTaker - one picture of one episode at one moment, as the stage process draws it ([StageMain]) and for nobody's window:
## started with `--still <folder>` by [PortfolioKeeper], on a display of its own. It reads the author's things and writes nothing
## but what is in that folder:
##
##   job.json   {note (a path), seed, at (seconds; under 0, the one of [constant LOOKS] moments through it with the most to see),
##              size [w, h]}
##   still.png  the picture, without the subtitles or the opening's blur
##   said.json  {at, placed, files: what its show was made of, for the next look at whether that moved} - or {why}: there is none
##
## Test: tests/app/portfolio_keeper_unit.gd holds what is done with what it leaves.

## How long the show stands with nothing being made before it is believed, how long before its moment it is played from (what
## the camera comes near is made then), how far past it is still its moment, how long a moment is waited for once played towards,
## by the clock, and how long all of it may take (seconds).
const SETTLED := 4.0
const DRAWN := 6.0
const LATE := 2.0
const WAITED := 120.0
const LONGEST := 1200.0
const LOOKS := 7

var _folder := ""
var _seed := 0
var _at := 0.0
var _moments: Array[float] = []        # the ones still to be looked at
var _best: Image = null
var _best_at := 0.0
var _to := 0.0                # ...as far as the show goes
var _began := 0               # how many times it was past its moment before it could be taken
var _step := ""
var _since := 0.0             # when its moment was first played towards, 0 for not yet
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
	IntroBlur.never = true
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
	if _took > LONGEST and _best != null:
		_keep_best()
		return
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
				if _moments.is_empty():
					_moments = moments(_at, Spectrum.scrub_length())
				_to = _moments[0]
				# (played into it: a reading begun in its middle opens from black, as one begun at its top does)
				Spectrum.transport_play()
				Spectrum.seek(maxf(_to - DRAWN, 0.0))
				print("ghost still: %d s, played from %.1f s to %.1f s of %.1f" % [roundi(_took), maxf(_to - DRAWN, 0.0), _to,
					Spectrum.scrub_length()])
				_since = _since if _since > 0.0 else _took
				_step = "looking"
		"looking":
			for s in get_tree().root.find_children("*", "Subtitles", true, false):
				(s as CanvasLayer).visible = false
			var at := Spectrum.scrub_position()
			if _stood > 1.0 and at >= _to and (at < _to + LATE or _began > 1):
				_look_at()
			elif _stood > 1.0 and at >= _to + LATE:
				_began += 1
				_step = "standing"
			elif _took - _since > WAITED:
				# (a show read live waits for its voice, and may never come to a moment)
				print("ghost still: %d s, %.1f s was not come to: it is at %.1f s" % [roundi(_took), _to, at])
				_next("the show never came to %.1f s: it stood at %.1f s" % [_to, at])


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


## The moments a show of [param length] seconds is looked at for the picture asked for at [param at].
static func moments(at: float, length: float) -> Array[float]:
	var out: Array[float] = []
	for i in LOOKS if at < 0.0 else 1:
		out.append(clampf(length * (i + 1) / (LOOKS + 1) if at < 0.0 else at, 0.0, maxf(length - 0.5, 0.0)))
	return out


# This moment looked at, and kept where there is more to see in it than in those before; then the next, or the end.
func _look_at() -> void:
	_step = ""
	await RenderingServer.frame_post_draw
	var image := _picture.get_texture().get_image()
	var at := Spectrum.scrub_position()
	if _best == null or Portfolio.graded(image) > Portfolio.graded(_best):
		_best = image
		_best_at = at
	print("ghost still: at %.1f s, %.2f to see" % [at, Portfolio.graded(image)])
	_next("")


# The next moment, or the end: the best of those seen, or [param why] there is none.
func _next(why: String) -> void:
	_moments.pop_front()
	if _moments.is_empty() and _best == null:
		_failed(why)
		return
	if _moments.is_empty():
		_keep_best()
		return
	_began = 0
	_since = 0.0
	_stood = 0.0
	_step = "standing"


func _keep_best() -> void:
	var why := Files.save_image(_best, _folder.path_join(PortfolioKeeper.STILL))
	if not why.is_empty():
		_failed(why)
		return
	_end({"at": _best_at, "placed": _placed(), "files": Array(Showcase.loaded_files())}, "taken")


func _failed(why: String) -> void:
	_end({"why": why}, why)


func _end(said: Dictionary, in_words: String) -> void:
	_step = ""
	Files.write_json(_folder.path_join(PortfolioKeeper.SAID), said)
	print("ghost still: %s" % in_words)
	# (nothing of it is to be kept, and a show half made is not waited for)
	Subprocess.reap_all()
	OS.kill(OS.get_process_id())
