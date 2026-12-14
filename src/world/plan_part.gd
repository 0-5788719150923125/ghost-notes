extends FormatPart
class_name PlanPart

## PlanPart - a part that works from the acts as they are placed ([Format.ActPlan]) and the words as they are heard: both read
## once into its own fields ([method read_plan], first in every method that reads them), its own typed index of the acts made
## again only where they are another list ([method _index]), and the questions every such part asks of them. A part that works
## from acts extends this and keeps no plan of its own.
##
## Test: tests/legacy/bespoke/dispatch_check.gd (the Dispatch desk's parts).

## The acts in the order they are written, each one's start (INF until placed) and speed, and each typed act's keys.
var acts: Array = []
var t0s := PackedFloat32Array()
var sps := PackedFloat32Array()
var chars := {}
## When each spoken word began and ended, and how many the script says.
var said0 := PackedFloat32Array()
var said1 := PackedFloat32Array()
var spoken_n := 0
var _indexed: Variant = null          # the acts last indexed, and how many there were
var _indexed_n := -1


## The acts and the words as they stand now; [method _index] where the acts are another list.
func read_plan() -> void:
	var plan := format.held_plan() if format != null else Format.ActPlan.new()
	acts = plan.acts
	t0s = plan.t0
	sps = plan.sp
	chars = plan.chars
	var w := format.held_words() if format != null else Format.WordsHeld.new()
	said0 = w.follower.said0 if w.follower != null else PackedFloat32Array()
	said1 = w.follower.said1 if w.follower != null else PackedFloat32Array()
	spoken_n = w.spoken_n
	if not is_same(acts, _indexed) or acts.size() != _indexed_n:
		_indexed = acts
		_indexed_n = acts.size()
		_index()


## The part's own typed index of [member acts], as a frame reads them.
func _index() -> void:
	pass


## The acts indexed again the next time they are read.
func reindex() -> void:
	_indexed = null


## When spoken word [param si] begins and ends being said; INF where it is not heard yet.
func word_t0(si: int) -> float:
	return INF if si < 0 or si >= said0.size() or said0[si] == ReadingFollower.NO_TIME else said0[si]


func word_t1(si: int) -> float:
	return INF if si < 0 or si >= said1.size() or said1[si] == ReadingFollower.NO_TIME else said1[si]


## Show time [param x] of act [param i] as the reading has it (the spine's `on_reading`).
func on_reading_of(i: int, x: float) -> float:
	return float(format.asked("on_reading", [i, x], x))


## The moment [param secs] (at speed 1) into act [param i].
func into(i: int, secs: float) -> float:
	return t0s[i] + secs / sps[i]


## What [param table] says is heard as [param doing] laid on [param out] with what the plan knows of it ([param told]: `t`, `at`,
## ...); nothing where the table has no such row.
static func heard_as(out: Array, table: Dictionary, doing: String, told: Dictionary) -> void:
	if table.has(doing):
		told.merge(table[doing])
		out.append(told)
