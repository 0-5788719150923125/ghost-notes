extends "res://tests/unit_ok_case.gd"

## hands_hold_unit - the show held for the hands' sounds ([method HandsPart.hold_for_sounds]), on a part whose acts are set by
## hand: one act at 12 s, its one window made but not read.
##
## - A SHOW WAITS TO START: where playback begins, an act within [constant HandsPart.START_AHEAD] whose sound is not heard holds
##   the show there (CONTROL: once begun, the same act 12 s off holds nothing - only [constant HandsPart.WAIT_AHEAD] ahead does).
## - Once its sound is heard the show goes on, and as it plays on, nothing holds it.
## - A jump back is a beginning again: the act's sound let go, the show is held where it lands.
## - A start held past [constant HandsPart.START_MOST] lets go, and waits as it plays.
## - A window begun past where its act ends (and its hand lifts) is never laid, so it is never waited for (CONTROL: the same
##   window begun before the end is).
##
##   a unit of tests/legacy/bespoke/legacy_bespoke_units_check.gd (`-- --only=hands_hold_unit`)


## A feed that keeps what the show is held for.
class HeldFeed extends ShowFeed:
	var waits := {}

	func wait_for(who: String, on: bool) -> void:
		waits[who] = on


func _init() -> void:
	var format := Format.new()
	var feed := HeldFeed.new()
	format.feed = feed
	var hp := HandsPart.new()
	hp.format = format
	hp._act_i = PackedInt32Array([1])
	hp._act_open = PackedByteArray([0])
	hp._secs = PackedFloat64Array([8.0])
	hp._t0 = PackedFloat32Array([12.0])
	hp._t1 = PackedFloat32Array([20.0])
	hp._made = [{}]
	hp._keys = [PackedStringArray(["w"])]
	hp._starts = [PackedFloat32Array([0.0])]
	hp._heard = {0: "s"}
	hp._heard_need = {0: "s"}
	hp._sounds._specs = {"w": {"secs": 8.0}}
	hp._sounds._on_disk = {"w": true}
	var held := func() -> bool: return bool(feed.waits.get(HandsPart.WAIT_FOR, false))

	print("-- a show waits to start")
	hp._now = 0.0
	hp.hold_for_sounds()
	_ok(held.call(), "where playback begins, the act 12 s off is waited for there (%s)" % hp._held_for)
	hp._starting = false
	hp._waiting = false
	feed.waits = {}
	hp._now = 0.01
	hp.hold_for_sounds()
	_ok(not held.call(), "CONTROL: once begun, the same act 12 s off holds nothing")
	hp._now = 11.8
	hp._last_now = 11.8
	hp.hold_for_sounds()
	_ok(held.call(), "...it holds %.1f s before it, as it plays" % HandsPart.WAIT_AHEAD)

	print("-- heard, it goes on")
	hp._now = 0.0
	hp._last_now = 0.0
	hp._seen_now = false
	hp._sounds._clips["w"] = PackedVector2Array([Vector2.ZERO])
	hp.hold_for_sounds()
	_ok(not held.call() and not hp._starting, "its sound heard, the show goes on from its beginning")
	hp._now = 0.02
	hp.hold_for_sounds()
	_ok(not held.call(), "...and plays on unheld")

	print("-- a jump back begins again")
	hp._sounds._clips.erase("w")
	hp._now = 5.0
	hp._last_now = 5.0
	hp.hold_for_sounds()
	_ok(not held.call(), "CONTROL: playing on at 5 s, the act 7 s off holds nothing")
	hp._now = 1.0
	hp.hold_for_sounds()
	_ok(held.call() and hp._starting, "sought back to 1 s, the show is held where it lands")

	print("-- a start held too long lets go")
	hp._start_since -= int(HandsPart.START_MOST * 1000.0) + 1000
	hp._now = 1.0
	hp.hold_for_sounds()
	_ok(not held.call() and not hp._starting, "past %d s the start lets go and waits as it plays" % int(HandsPart.START_MOST))

	print("-- a window past where its act ends is never waited for")
	# (the act, 12 s to 20 s, has a second window begun past its end and its hand's lift: never laid, so never read)
	hp._sounds._clips["w"] = PackedVector2Array([Vector2.ZERO])
	hp._keys = [PackedStringArray(["w", "w2"])]
	hp._starts = [PackedFloat32Array([0.0, 8.0 + ContactSounds.RELEASE + 0.1])]
	hp._sounds._specs = {"w": {"secs": 8.0}, "w2": {"secs": 8.0}}
	hp._sounds._on_disk = {"w": true, "w2": true}
	hp._seen_now = false
	hp._starting = false
	hp._waiting = false
	feed.waits = {}
	hp._now = 5.0
	hp.hold_for_sounds()
	_ok(not held.call(), "begun at 5 s, the window past the act's end holds nothing (%s)" % hp._held_for)
	hp._starts = [PackedFloat32Array([0.0, 7.5])]
	hp._seen_now = false
	hp._now = 5.0
	hp.hold_for_sounds()
	_ok(held.call(), "CONTROL: the same window begun before the act ends is waited for")

	print("-- an act laid out again plays on over the windows it has")
	# (the act, 12 s to 20 s, one window over all of it, heard; what it is made from changed: being laid out again)
	hp._keys = [PackedStringArray(["w"])]
	hp._starts = [PackedFloat32Array([0.0])]
	hp._sounds._specs = {"w": {"secs": 8.0}}
	hp._heard_need = {0: "s again"}
	hp._seen_now = true
	hp._starting = false
	hp._waiting = false
	feed.waits = {}
	hp._now = 15.0
	hp._last_now = 15.0
	hp.hold_for_sounds()
	_ok(not held.call(), "mid-act, laid out again, its window sounding past now holds nothing (%s)" % hp._held_for)
	hp._sounds._specs = {"w": {"secs": 2.0}}
	hp._now = 15.01
	hp._last_now = 15.01
	hp.hold_for_sounds()
	_ok(held.call() and hp._held_for.contains("laid out again"),
		"CONTROL: its windows running out before the show (at 14 s), it is held until laid (%s)" % hp._held_for)

	hp._sounds.stop()
	hp.free()
	format.free()
	quit(1 if _fails > 0 else 0)
