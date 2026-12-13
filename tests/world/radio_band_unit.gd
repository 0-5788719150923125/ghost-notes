extends "res://tests/unit_ok_case.gd"

## radio_band_unit - what comes in on a receiver ([RadioBand], [ReceiverPart]), with no tree, on a walkie-talkie: a narrow
## channel, its static swells, a carrier one column wide. It holds:
##
## - its row reads, and its band is as wide as it says: its filter shows, its carrier is the middle column alone (control: the
##   shortwave band's spreads to the columns beside it);
## - a storm its row says swells lifts the band evenly; one it does not is pops (control: the same storm, on a row with no
##   swells);
## - the part opens under each voice heard through it, for the acts its settings name and no other's, until `tail` past the last
##   word; two close together are one stretch; a voice not heard yet keeps it open;
## - its rows are still made where the show they are for has gone (control: its method's own Callable is gone with it);
## - a `static` mark says its seconds, its storm and whether the camera leaves it.
##
##     a unit of tests/world/world_units_check.gd (`-- --only=radio_band_unit`)

const HANDHELD := {"label": "Handheld", "blurb": "A walkie-talkie's channel.", "span": 8000.0, "columns": 81, "black": -112.0,
	"white": -20.0,
	"floor": -110.0, "level": -41.0, "filter": {"flat": 1500.0, "edge": 2500.0}, "swells": {"surf": 0.05},
	"voice": {"level": -18.0, "low": 300.0, "top": 2000.0, "high": 2600.0}, "carrier": {"level": -30.0}}


## A format whose acts are handed to it.
class Watch extends Format:
	var plan := {}

	func act_plan() -> Dictionary:
		return plan


func _init() -> void:
	_ok(Schema.problems(HANDHELD, RadioBand.SCHEMA, "row").is_empty(), "the handheld's row reads")
	var band := RadioBand.new(HANDHELD)
	var none := PackedFloat32Array()
	var call := {"t": 10.0, "t1": 20.0, "storm": "surf", "seed": 4, "under": [[1.0, 8.0]], "words": [[1.2, 7.5]]}
	var idle := band.row_at(5.0, [call], none, true)
	_ok(idle.size() == 81 and _mean(idle, band, 0.0, 1500.0) > _mean(idle, band, 2600.0, 4000.0) + 0.05 and band.freq_of(80)
		== 4000.0,
		"its band is as wide as it says, and its filter shows")
	var keyed := band.row_at(14.0, [call], none, true)
	var wide := RadioBand.new(Data.read("bands", "shortwave"))
	var spread := wide.row_at(14.0, [call], none, true)
	_ok(keyed[40] > 0.8 and keyed[41] < keyed[40] - 0.2 and spread[101] > spread[104] + 0.1,
		"its carrier is one column wide (control: the shortwave's is more)")
	var pops := HANDHELD.duplicate(true)
	pops.erase("swells")
	var popping := RadioBand.new(pops)
	var swell := 0.0
	var pop := 0.0
	for k in 60:
		swell += _mean(band.row_at(15.0 + float(k) / 24.0, [call], none, true), band, 200.0, 1500.0) / 60.0
		pop += _mean(popping.row_at(15.0 + float(k) / 24.0, [call], none, true), popping, 200.0, 1500.0) / 60.0
	_ok(swell > _mean(idle, band, 200.0, 1500.0) + 0.1 and absf(swell - pop) > 0.02,
		"a storm its row says swells lifts it (%.3f; control, as pops %.3f)" % [swell, pop])

	var brief := RadioBand.new(HANDHELD)
	var rows := brief.rows(RadioBand.Stretches.of([call]), true, 1.0 / 24.0)
	brief = null
	var other := RadioBand.new(HANDHELD)
	var loose := other.rows_at
	other = null
	_ok(rows.is_valid() and rows.call(14.0, null) == keyed and not loose.is_valid(),
		"its rows can be made after whoever asked for them is gone (control: its method alone cannot)")

	var f := Watch.new()
	f.plan = {"acts": [{"kind": "talk", "heard": "radio", "from": 0, "to": 2}, {"kind": "talk", "heard": "", "from": 2, "to": 3},
		{"kind": "talk", "heard": "radio", "from": 3, "to": 4}, {"kind": "shout", "heard": "radio", "from": 4, "to": 5},
		{"kind": "talk", "heard": "radio", "from": 5, "to": 6}],
		"t0": PackedFloat32Array([1.0, 3.0, 3.5, 10.0, 20.0]), "sp": PackedFloat32Array([1.0, 1.0, 1.0, 1.0, 1.0])}
	var said := ReadingFollower.new()
	said.said0 = PackedFloat32Array([1.5, 2.0, 3.0, 4.0, 10.0, ReadingFollower.NO_TIME])
	said.said1 = PackedFloat32Array([1.9, 2.5, 3.4, 4.5, 11.0, ReadingFollower.NO_TIME])
	var radio := ReceiverPart.new()
	radio.format = f
	radio.settings = {"heard": "radio", "voiced": ["talk"], "tail": 0.3, "join": 1.0}
	radio.build(3, said, 6)
	var open := radio.stretches()
	_ok(open.size() == 2 and is_equal_approx(float(open[0]["t"]), 1.0) and is_equal_approx(float(open[0]["t1"]), 4.8)
		and (open[0]["words"] as Array).size() == 3,
		"it opens under the voices heard through it, two close together one stretch (%s)" % [open.map(func(o: Dictionary) -> Array: return [o["t"], o["t1"]])])
	_ok(radio.storm_at(10.5).is_empty() and not radio.storm_at(4.6).is_empty() and radio.storm_at(5.0).is_empty(),
		"...and shut under no other act (control: open before its tail ends)")
	_ok(float(open[1]["t1"]) == INF, "a voice not heard yet keeps it open")
	var told := ReceiverPart.static_of("3, surf, unwatched")
	_ok(float(told["secs"]) == 3.0 and String(told["kind"]) == "surf" and bool(told[ScriptWalk.UNWATCHED])
		and not bool(ReceiverPart.static_of("")[ScriptWalk.UNWATCHED]), "a `static` mark is read")
	radio.free()
	f.free()
	print("radio_band_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


## The mean level of [param row]'s columns from [param lo] to [param hi] Hz either side of the carrier.
func _mean(row: PackedFloat32Array, band: RadioBand, lo: float, hi: float) -> float:
	var sum := 0.0
	var n := 0
	for c in row.size():
		var hz := absf(band.freq_of(c))
		if hz >= lo and hz <= hi:
			sum += row[c]
			n += 1
	return sum / float(maxi(n, 1))
