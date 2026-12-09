extends FormatPart
class_name SpinePart

## SpinePart - what every scripted format repeats (next/formats_as_data.md, "The spine"): it follows the heard words ([member
## SpineState.follower]), has the acts placed by the placing part the definition names (the part answering `place` and
## `forget_begun`, e.g. [RestsPart]) and asks the format what follows from where they fell (its `planned()`), again only as more
## is heard; and its [member state] answers the opening and the close: the fades and the black (`fade` acts: `to` black or up,
## over `secs`), the opening's moment (a settle before the first word or the first act, [method Openings.settle]), where the close
## begins (the last word and what is done after it) and the focus pull as the black has it. The part reading the document hands
## the words it says to that state ([method SpineState.follow_words]).
##
## A pure function of the acts as placed ([method Format.act_plan]) and the words heard: a render draws what the live reading
## drew. More heard far ahead of the show's time changes nothing seen or heard yet: in the app the plan is made again as the
## reading comes within `plan_ahead` of what it knows, never for every sentence a paused reading makes; a render and a test make
## it at once.
##
## Test: tests/world/spine_unit.gd (its phases), tests/legacy/bespoke/dispatch_check.gd,
## tests/legacy/bespoke/dispatch_seek_check.gd (the Dispatch desk's plan and its blacks), tests/studio/studio_live_check.gd,
## tests/legacy/bespoke/letter_check.gd.

const FIELDS := {
	"plan_ahead": {"label": "Plan ahead", "type": "seconds", "max": 120.0, "default": null,
		"blurb": "How far ahead of the show's time the plan knows the reading before more heard makes it again (none: it is made again whenever more is heard)."},
	"word_est": {"label": "A word", "type": "seconds", "default": 0.4,
		"blurb": "A word not heard yet is reckoned said this long after the one before it."},
	"black_lead": {"label": "Black from", "type": "seconds", "default": 0.6,
		"blurb": "A show that opens in the black goes down to it from this long before its opening, as its title goes."},
	"black_tail": {"label": "Black by", "type": "seconds", "default": 0.3,
		"blurb": "...and is black this long after it."},
	"captions": {"label": "Captions", "type": "toggle", "default": true,
		"blurb": "Whether the spine says which words are captioned (off: the format shows its words its own way)."},
}

## The plan made at once in a test running in the tree, as in the app (a test that times what a live reading holds back).
static var away_in_tests := false

## What the parts round it read ([SpineState]): the words as heard and matched to the script's ([member SpineState.follower]), how
## many words the script says ([member SpineState.spoken_n]) and how many the plan was last made with
## ([member SpineState.built_n]: -1, none yet), and the fades, the black, the opening and the close worked out from the acts.
var state := SpineState.new()
## The end of the last word heard as the plan was last made.
var known_to := -INF


## Its state told the format and the settings it answers by, once the format's parts are made.
func took_parts() -> void:
	state.format = format
	_take_settings()


func settings_changed() -> void:
	_take_settings()


func _take_settings() -> void:
	state.word_est = float(setting("word_est"))
	state.black_lead = float(setting("black_lead"))
	state.black_tail = float(setting("black_tail"))


## The words heard so far, matched, and the plan made again where more came ([param again]: the show was sought back, and what had
## begun lets go); the format and its parts told before ([method _tell]).
func take_words(words: Array, again: bool) -> void:
	var placer := _placer()
	if again:
		if placer != null:
			placer.call("forget_begun")
		state.built_n = -1
	var grown := words.size() != state.built_n
	var more := state.built_n > 0 and words.size() > state.built_n
	if grown and not more:
		if placer != null:
			placer.call("forget_begun")
		_tell("forget_past")
	elif grown:
		_tell("hold_past")
	state.follower.extend(words)
	if not grown:
		return
	var now := format.now() if format != null else 0.0
	var ahead: Variant = setting("plan_ahead")
	if more and is_inside_tree() and (away_in_tests or not ShowFeed.render_waits()) and ahead != null \
			and known_to - now > float(ahead):
		return
	state.built_n = words.size()
	plan()


## The plan made again: every act placed by the placing part against the words heard, then what follows from where they fell
## ([method plan_after]).
func plan() -> void:
	var known := state.follower.known_last()
	var heard := state.word_t1(known) if known >= 0 else INF
	known_to = heard if heard < INF else -INF
	var placer := _placer()
	if placer != null:
		placer.call("place", state.follower, state.spoken_n, format.now() if format != null else 0.0)
	plan_after()


## The plan made again where a note set a setting it reads ([method Format.take_note]), once there are words to plan.
func plan_again() -> void:
	if state.spoken_n > 0:
		plan()


## What follows from where the acts fell, again (the acts kept where they are: a set stood anew): what holds the plan first (its
## `planned_first()`, asked of the format: the format's own, or the part that holds its acts), then each part's (what it works out
## from it), then where the eye turns ([method looks], once the eye has its spots: its `has_spots()`), then each part's that times
## its moves by where the eye is (its `looked()`), then the last word of what holds the plan (its `all_planned()`: what is heard,
## what a hand carries).
func plan_after() -> void:
	if format == null:
		return
	format.asked("planned_first")
	for p in format.parts:
		if p != self and p.has_method("planned"):
			p.call("planned")
	for p in format.parts:
		if p.has_method("settle") and p.has_method("look_at") and p.has_method("has_spots") and bool(p.call("has_spots")):
			looks(Callable(p, "spot_of"))
	for p in format.parts:
		if p != self and p.has_method("looked"):
			p.call("looked")
	format.asked("all_planned")


## The format, then each part that answers [param what], told it: `hold_past` before more of the same reading is taken (what has
## begun kept, before the new times move it), `forget_past` before a new one.
func _tell(what: String) -> void:
	if format == null:
		return
	if format.has_method(what):
		format.call(what)
	for p in format.parts:
		if p != self and p.has_method(what):
			p.call(what)


func _placer() -> FormatPart:
	if format == null:
		return null
	for p in format.parts:
		if p.has_method("place") and p.has_method("forget_begun"):
			return p
	return null


## Moment [param x] of act [param i] on the show's clock as the reading runs ([method SpineState.on_reading]).
func on_reading(i: int, x: float) -> float:
	return state.on_reading(i, x)


## The words as followed ([method Format.words_followed]).
func followed() -> Dictionary:
	return {"follower": state.follower, "spoken_n": state.spoken_n, "midway": state.midway, "heard_n": maxi(state.built_n, 0),
		"ends": state.ends}


var _words_held := Format.WordsHeld.new()


## The words as followed, typed ([method Format.held_words]).
func words_held() -> Format.WordsHeld:
	_words_held.follower = state.follower
	_words_held.spoken_n = state.spoken_n
	_words_held.midway = state.midway
	_words_held.heard_n = maxi(state.built_n, 0)
	return _words_held


## Where the eye turns, made again from where the acts fell: every part's looks for each act ([method Format.part_looks]) and the
## format's own (its `looks_for(i, spot)`), what happens in the black unseen (a fade up aside); settled and handed to the part
## that turns the eye (answering `settle` and `look_at`, e.g. [AttentionPart]), the eye's last word on them first (its
## `looks_settled(looks)`: the next look held for). [param spot]: where to look for a key ([method Format.part_looks]'s).
func looks(spot: Callable) -> void:
	var eye: FormatPart = null
	for p in format.parts:
		if p.has_method("settle") and p.has_method("look_at"):
			eye = p
	if eye == null:
		return
	var plan := format.act_plan()
	var acts: Array = plan.get("acts", [])
	var t0: PackedFloat32Array = plan.get("t0", PackedFloat32Array())
	var out: Array = []
	for i in mini(acts.size(), t0.size()):
		var a: Dictionary = acts[i]
		var t := t0[i]
		# what happens in the black is unseen (the clock it comes up on aside): it turns the eye to nothing
		if t == INF or bool(a.get("dark", false)) or (String(a["kind"]) != "fade" and state.fade_at(t) >= 0.999):
			continue
		var n0 := out.size()
		out.append_array(format.part_looks(i, spot))
		if format.has_method("looks_for"):
			out.append_array(format.call("looks_for", i, spot))
		if out.size() > n0:
			(out.back() as Dictionary)["kind"] = String(a["kind"])
			(out.back() as Dictionary)["i"] = i
	var home: Dictionary = spot.call("home", 0.0)
	out = eye.call("settle", out, home)
	if eye.has_method("looks_settled"):
		eye.call("looks_settled", out)
	eye.call("look_at", out, home)


## The words' captions are the spine's to say ([method captioned]): handed to the subtitles where they ask.
func bind_captions(subs: Variant) -> bool:
	if bool(setting("captions")) and subs != null and "captions" in subs:
		subs.captions = captioned
	return false


## Whether the words [param w0] to [param w1] (the subtitles' own) are captioned: speech is, unless a picture covers the frame
## (the format's `frame_covered()`) or every word of it is shown elsewhere - each part's `shown_words()` (`{spoken word: true}`:
## typed on a glass as it is said, lit on a page as it is read off it).
func captioned(w0: int, w1: int, _t: float) -> bool:
	if bool(format.asked("frame_covered", [], false)):
		return true
	var map: Array = state.follower.map
	var shown := {}
	var asked := false
	for w in range(w0, w1 + 1):
		var si := int(map[w]) if w >= 0 and w < map.size() else -1
		if si < 0:
			continue
		if not asked:
			for p in format.parts:
				if p.has_method("shown_words"):
					shown.merge(p.call("shown_words"))
			asked = true
		if not shown.has(si):
			return true
	return false


# --- in a script ([ScriptWalk]) -----------------------------------------------------------------------------------------------

## The marks of a script this part answers ([ScriptWalk]).
const MARKS := {"fade": "mark_fade"}
const CLOCK_BEAT := 1.4
## A fade (seconds): how long the picture takes to go down or come up, bare; on the clock, the beat its cards are held after
## they turn ([constant ClockPart.TURN]) before the camera eases to the desk. A said line's time this many minutes off the
## clock is warned of, the clock's time estimated at a steady voice's pace (seconds a word).
const FADE := 2.0
const FADE_MOST := 20.0
## A fade's words: `{to (bool), secs, clock (minutes into the day, -1 for none)}`; {} when it is neither way.
static func fade_of(arg: String) -> Dictionary:
	var out := {"secs": FADE, "clock": -1}
	var parts := arg.split(",", false)
	if parts.is_empty():
		return {}
	var way := String(parts[0]).strip_edges().to_lower().replace(" ", "-")
	if not way in ["to-black", "from-black"]:
		return {}
	out["to"] = way == "to-black"
	for k in range(1, parts.size()):
		var p := String(parts[k]).strip_edges()
		var hm := ScriptWalk.rx("^([0-9]{1,2}):([0-9]{2})$").search(p)
		if hm != null:
			out["clock"] = (int(hm.get_string(1)) % 24) * 60 + int(hm.get_string(2)) % 60
		elif p.is_valid_float():
			out["secs"] = clampf(float(p), 0.1, FADE_MOST)
		else:
			return {}
	return out


## The `fade` mark ([ScriptWalk]).
static func mark_fade(c: ScriptWalk, _blk: Dictionary, _verb: String, arg: String, at: int) -> void:
	var f := fade_of(arg)
	if f.is_empty():
		c.warnings.append("fade: %s - to-black or from-black, a time and seconds after it" % arg)
		return
	var down := bool(f["to"])
	if down == c.dark:
		c.warnings.append("fade: %s while the picture is %s" % [arg, "black" if c.dark else "up"])
	if not down and c.hush_from >= 0:
		c.hush(c.hush_from)
		c.hush_from = -1
	var secs := float(f["secs"])
	var turned := float(c.asked("clock_turn", [], 0.0)) + CLOCK_BEAT if int(f["clock"]) >= 0 else 0.0
	if down and int(f["clock"]) >= 0:
		c.warnings.append("fade: %s - the clock is shown coming up from black" % arg)
	c.act(at,
		{"kind": "fade", "to": down, "secs": secs, "clock": int(f["clock"]) if not down else -1},
		secs + (0.0 if down else turned), secs + (0.0 if down else turned))
	c.dark = down
	c.jump = c.jump or not down
	c.hush_from = c.actions.size() if down else -1


## Does the note open in the black: its first block that shows or says anything a fade up from it?
static func opens_dark(all: Array) -> bool:
	for blk: Dictionary in all:
		match String(blk["kind"]):
			"speaker", "heard", "voice":
				continue
			"mark":
				var f := fade_of(String(blk["arg"])) if String(blk["verb"]) == "fade" else {}
				return not f.is_empty() and not bool(f["to"])
			_:
				return false
	return false


## The walk done ([method ScriptWalk.read]): a note left in the black is said so.
static func walked(c: ScriptWalk) -> void:
	if c.dark:
		c.warnings.append("fade: the note ends in the black")
