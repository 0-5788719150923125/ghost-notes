extends "res://tests/unit_ok_case.gd"

## placed_take_unit - a take placed in its room again only where it changed ([PlacedTake]), on sentences of tones with rests:
##
## - a sentence in the middle said otherwise, and longer: what is placed again is that one and the room settling after it, and
##   the take is the one placed from nothing to within hearing, no step where the two meet (control: with nothing kept, all of it
##   is placed);
## - one taken out, and the same take again: as little, and none;
## - lines laid at times of their own and moved together are the same pieces;
## - its voice's room changed: all of it (control);
## - a bed in the room goes by its own clock: everything after the change, to the bit as placed from nothing;
## - what is kept of it on the disk does as well, the oldest going (control: one never kept is none);
## - as many ticks of the meter as the take has come to, however often it was met.

const SR := 8000

var _cfg := {}


func _init() -> void:
	_cfg = ((load("res://src/reading/reading_panel.gd") as GDScript).get("SLOT_DEFAULTS") as Dictionary).duplicate()
	_cfg["room"] = 0.3
	var was := _placed([220.0, 247.0, 262.0, 294.0, 330.0, 349.0], {}, _cfg)
	var whole := float(was.box["whole"])
	_ok(is_equal_approx(float(was.box["again"]), whole), "CONTROL: with nothing kept all %.1f s are placed" % whole)
	var other := [220.0, 247.0, 415.0, 294.0, 330.0, 349.0]
	var again := _placed(other, was.take.placing, _cfg, 2.3)
	var fresh := _placed(other, {}, _cfg, 2.3)
	_ok(float(again.box["again"]) < 6.0, "a sentence said otherwise: %.1f s of %.1f placed again" % [again.box["again"],
		again.box["whole"]])
	_near(again.take, fresh.take, "...the take it is from nothing")
	_ok(_apart(was.take.wet, fresh.take.wet) > 0.05, "CONTROL: the sentence changed the take")
	_ok(again.take.meter.size() == fresh.take.meter.size(), "...its meter as long: %d, %d" % [again.take.meter.size(),
		fresh.take.meter.size()])
	var less := _placed([220.0, 262.0, 294.0, 330.0, 349.0], was.take.placing, _cfg)
	_ok(float(less.box["again"]) < 4.5, "one taken out: %.1f s placed again" % less.box["again"])
	_near(less.take, _placed([220.0, 262.0, 294.0, 330.0, 349.0], {}, _cfg).take, "...the take it is from nothing")
	var second := _placed(other, again.take.placing, _cfg, 2.3)
	_ok(not second.box.has("again") and second.take.wet == again.take.wet, "the same take again: none")
	var room := _cfg.duplicate()
	room["room"] = 0.6
	var wider := _placed(other, again.take.placing, room, 2.3)
	_ok(is_equal_approx(float(wider.box["again"]), float(wider.box["whole"])), "CONTROL: another room: all of it")
	var bed := _cfg.duplicate()
	bed["ambience"] = 0.5
	var under := _placed([220.0, 247.0, 262.0, 294.0], {}, bed)
	var on := _placed([220.0, 247.0, 415.0, 294.0], under.take.placing, bed)
	_ok(on.take.wet == _placed([220.0, 247.0, 415.0, 294.0], {}, bed).take.wet and float(on.box["kept_from"]) > 2.0
		and float(on.box["again"]) + float(on.box["kept_from"]) > float(on.box["whole"]) - 0.01,
		"over a bed, everything from the change on, to the bit")
	# another language's lines, each begun when its written line is: the first says more, and all the rest are later
	var laid := [0.0, 2.1, 4.3, 6.4, 8.6]
	var tones := [220.0, 262.0, 294.0, 330.0, 349.0]
	var later := laid.map(func(t: float) -> float: return t + (3457.0 / SR if t > 0.0 else 0.0))
	var said := _placed(tones, {}, _cfg, 1.5, laid)
	var moved := _placed([233.0] + tones.slice(1), said.take.placing, _cfg, 1.5, later)
	_ok(float(moved.box["again"]) < 5.0, "lines laid at times, all but the first only later: %.1f s of %.1f placed again" % [
		moved.box["again"], moved.box["whole"]])
	_on_disk(was.take, other)
	print("placed_take_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


# What is kept of a take on the disk does as well as what was in hand, and only so many are kept.
func _on_disk(was: PlacedTake, other: Array) -> void:
	var usual: String = PlacedTake.root
	PlacedTake.root = "user://placed_take_unit"
	FinishedLine.keeps = func() -> bool: return true
	PlacedTake.keep("one", was.placing)
	var on := _placed(other, PlacedTake.last("one"), _cfg, 2.3)
	_ok(on.take.wet == _placed(other, was.placing, _cfg, 2.3).take.wet and float(on.box["again"]) < 6.0, "the same from the disk")
	_ok(PlacedTake.last("two").is_empty(), "CONTROL: one never kept is none")
	for i in PlacedTake.MOST + 2:
		PlacedTake.keep("more %d" % i, {"made": PlacedTake.MADE})
	_ok(DirAccess.get_files_at(PlacedTake.root).size() == PlacedTake.MOST, "the oldest go")
	FinishedLine.keeps = Callable()
	Files.remove_tree(PlacedTake.root)
	PlacedTake.root = usual


class Made:
	var take: PlacedTake
	var box := {}


# Sentences of tones `hz`, a second and a half each and half a second's rest, the third `third` long.
func _placed(hz: Array, was: Dictionary, cfg: Dictionary, third := 1.5, on := []) -> Made:
	var join := ReadingJoin.new(SR, [], 0)
	var chunks := hz.map(func(h: float) -> Dictionary: return {"speaker": "A", "near": {}, "holds": [], "words": [], "text": str(h)})
	for i in on.size():
		chunks[i]["on"] = on[i]
	var pcm := PackedFloat32Array()
	for i in hz.size():
		var long := int((third if i == 2 and third != 1.5 else 1.5) * SR)
		var one := PackedFloat32Array()
		one.resize(long + SR / 2)
		for k in long:
			one[k] = 0.3 * sin(TAU * float(hz[i]) * k / SR) * minf(1.0, minf(k, long - k) / 80.0)
		pcm.append_array(join.add(chunks, i, one, [], cfg, 1.0))
	var fx := VoiceFX.new()
	fx.pad_seed = 3
	fx.setup(SR)
	fx.metering = true
	var made := Made.new()
	made.take = PlacedTake.of(join, pcm, func(_who: String) -> Dictionary: return cfg, {}, fx, was, made.box)
	return made


func _apart(a: PackedVector2Array, b: PackedVector2Array) -> float:
	var most := 0.0
	for i in mini(a.size(), b.size()):
		most = maxf(most, a[i].distance_to(b[i]))
	return most


func _near(a: PlacedTake, b: PlacedTake, what: String) -> void:
	var off := _apart(a.wet, b.wet)
	_ok(a.wet.size() == b.wet.size() and off < PlacedTake.SETTLED * 2.0, "%s (%.1f dB off)" % [what, linear_to_db(off + 1e-9)])
