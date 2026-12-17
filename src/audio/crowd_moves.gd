extends RefCounted
class_name CrowdMoves

## CrowdMoves - the voices of a crowd that move as they talk, each one straight walk past the listener: some WALK BY, each line said
## by someone passing briskly at an angle (its sound going from one side to the other, loudest as they pass, at the middle of the
## line), and some COME AND GO, a slow walk from far off ahead, past one side and away behind (heard growing for a long while,
## then fading), over and over on the show's clock. Heard at the inverse of their distance, their voice at its own level where
## they pass nearest; between the ears by where they are.
##
## Which voices move is drawn from each voice's seed among the nearer half of the crowd (a level at or over its middle: the far
## murmur stays where it is), as many as the card's shares say ([constant ROWS], `{walk_by, come_go, walk}` in the crowd's mix,
## [CrowdMix]); where it is passing, how near and how fast from the same seed, and for a walk-by from each line's own draw. A pure
## function of the mix, the voice and the clock, asked as the crowd is mixed ([ChorusBed]), so a dial is heard within a moment.
##
## Test: tests/audio/crowd_moves_unit.gd.

const ROWS := {
	"walk_by": {"type": "fraction", "label": "Walk by", "default": 0.3,
		"blurb": "How many of the crowd's nearer voices are people walking briskly past as they talk: each line goes from one side to the other, loudest as they pass. 0 none."},
	"come_go": {"type": "fraction", "label": "Come and go", "default": 0.25,
		"blurb": "How many of them start talking far off, slowly louder as they come nearer, and fade as they walk away behind, again and again. 0 none."},
	"walk": {"type": "times", "label": "Walk", "min": 0.4, "max": 2.5, "default": 1.0,
		"blurb": "How fast the moving voices walk, against a person's pace: higher, a walk-by sweeps past quicker and one that comes and goes is gone sooner."},
}
## A person walking briskly past, and strolling (m/s), at Walk 1.
const BRISK := 1.6
const STROLL := 0.9
## How near each passes (m): a walk-by, one that comes and goes.
const PASS_NEAR := Vector2(1.2, 3.0)
const STROLL_NEAR := Vector2(1.5, 4.0)
## How far off to the side a walk-by passes nearest, either way (degrees from straight ahead); where one that comes and goes
## passes, off to one side.
const PASS_ANGLE := 35.0
const STROLL_ANGLE := Vector2(55.0, 85.0)
## Seconds from one walk to the next of a voice that comes and goes, at Walk 1.
const STROLL_EVERY := Vector2(60.0, 140.0)
## How far between the ears a moving voice goes, a share of the way to one.
const PAN := 0.95


## How the voice of seed [param seed], drawn at [param level] dB in a crowd whose middle voice is at [param middle] dB, moves as
## [param mix] has it: `{kind: "walk_by" | "come_go", near (m), speed (m/s), angle (degrees), way (1 or -1), every (s), phase}`,
## or {} for a voice that stays where it is.
static func of(seed: int, level: float, middle: float, mix: Dictionary) -> Dictionary:
	if level < middle:
		return {}
	var walk_by := clampf(float(mix.get("walk_by", ROWS["walk_by"]["default"])), 0.0, 1.0)
	var come_go := clampf(float(mix.get("come_go", ROWS["come_go"]["default"])), 0.0, 1.0)
	var walk := clampf(float(mix.get("walk", 1.0)), 0.4, 2.5)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, "moves"])
	var u := rng.randf()
	var near := rng.randf()
	var pace := rng.randf_range(0.85, 1.2)
	var angle := rng.randf()
	var way := 1 if rng.randf() < 0.5 else -1
	var every := rng.randf()
	var phase := rng.randf()
	if u < walk_by:
		return {"kind": "walk_by", "near": lerpf(PASS_NEAR.x, PASS_NEAR.y, near), "speed": BRISK * walk * pace, "angle": 0.0,
			"way": way, "every": 0.0, "phase": 0.0}
	if u < walk_by + come_go:
		return {"kind": "come_go", "near": lerpf(STROLL_NEAR.x, STROLL_NEAR.y, near), "speed": STROLL * walk * pace,
			"angle": float(way) * lerpf(STROLL_ANGLE.x, STROLL_ANGLE.y, angle), "way": way,
			"every": lerpf(STROLL_EVERY.x, STROLL_EVERY.y, every) / walk, "phase": phase}
	return {}


## Where a moving voice is at show time [param t], heard as each ear's gain (`Vector2(left, right)`): moving as [param moves]
## ([method of]) has it, saying a line from [param line_at] for [param line_s] seconds, that line's own draw [param who]. Both 1 for
## a voice that stays where it is.
static func ears(moves: Dictionary, t: float, line_at: float, line_s: float, who: int) -> Vector2:
	if moves.is_empty():
		return Vector2.ONE
	var near := maxf(float(moves["near"]), 0.1)
	var along := 0.0
	var angle := float(moves["angle"])
	var way := float(moves["way"])
	var fade := 1.0
	if String(moves["kind"]) == "walk_by":
		# each line someone passing, nearest at its middle, from whichever side and at whatever angle the line draws
		along = float(moves["speed"]) * (t - line_at - line_s * 0.5)
		angle = (float(who % 1001) / 1000.0 * 2.0 - 1.0) * PASS_ANGLE
		way = 1.0 if (who / 1001) % 2 == 0 else -1.0
	else:
		var every := maxf(float(moves["every"]), 1.0)
		var u := fposmod(t / every + float(moves["phase"]), 1.0)
		along = float(moves["speed"]) * every * (u - 0.5)
		# silent at the ends of its walk, where one walk gives way to the next
		fade = sin(PI * u)
	var gain := fade * near / sqrt(near * near + along * along)
	var pan := clampf(sin(deg_to_rad(angle) + way * atan2(along, near)), -1.0, 1.0) * PAN
	return Vector2(cos((pan + 1.0) * PI * 0.25), sin((pan + 1.0) * PI * 0.25)) * sqrt(2.0) * gain
