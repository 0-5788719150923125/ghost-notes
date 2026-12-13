extends "res://tests/unit_ok_case.gd"

## Is a set's work lit by what burns round it as it can take ([method SetFlames.fit])? On a shelf a person reads labels on, a
## candle by one end and a taper far off:
##
## - THE WORK NEVER BURNS OUT: what each throws, where it falls hardest on the palest of the work, is no hotter than [constant
##   SetFlames.WORK_HEAT] (control: the near one at a key's full strength is).
## - WHERE THE FLAMES LEAD, the one that lights the work most is its key and the rest are fills; where they do not, all are.
## - PALER WORK IS LIT LESS, and work turned lower down the light's slant takes it as its distance says.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=flames_fit_unit`)

const SHELF := AABB(Vector3(-0.4, 0.9, -0.1), Vector3(0.8, 0.02, 0.2))


static func _burning(at: Array[Vector3]) -> SetFlames:
	var flames := SetFlames.new()
	for p in at:
		var th := SetFlames.Thing.new()
		th.middle = p
		th.tall = 1.0
		th.candles.append(SetLight.Candle.new())
		flames.things.append(th)
	return flames


static func _thrown(flames: SetFlames, i: int) -> float:
	return flames.things[i].candles[0].energy


func _init() -> void:
	var near_by := Vector3(-0.55, 1.25, 0.0)
	var far_off := Vector3(1.4, 1.5, 0.3)
	var flames := _burning([far_off, near_by])
	flames.fit({"onto": SHELF, "lum": 0.8, "leads": true})
	var hot := PackedFloat32Array()
	for i in 2:
		hot.append(_thrown(flames, i) * 0.8 * SetFlames.falls_on(flames.light_of(i), SHELF).y)
	var full := SetFlames.KEY * 0.8 * SetFlames.falls_on(flames.light_of(1), SHELF).y
	_ok(hot[0] <= SetFlames.WORK_HEAT + 1e-4 and hot[1] <= SetFlames.WORK_HEAT + 1e-4 and full > SetFlames.WORK_HEAT,
		"neither lights the shelf past what it takes (%s; control: the near one at full strength, %.2f)" % [hot, full])
	var led := _thrown(flames, 1)
	_ok(led > SetFlames.FILL and is_equal_approx(_thrown(flames, 0), SetFlames.FILL * Flame.bright_of(1.0)),
		"the one that lights it most leads, the other fills (%.3f, %.3f)" % [led, _thrown(flames, 0)])
	flames.fit({"onto": SHELF, "lum": 0.8, "leads": false})
	_ok(_thrown(flames, 1) <= SetFlames.FILL * Flame.bright_of(1.0) + 1e-6,
		"control: where the flames do not lead, it fills too (%.3f)"
		% _thrown(flames, 1))
	flames.fit({"onto": SHELF, "lum": 0.08, "leads": true})
	_ok(_thrown(flames, 1) > led, "darker work is lit more (%.3f, %.3f)" % [_thrown(flames, 1), led])
	_ok(SetFlames.falls_on(near_by, SHELF).y > SetFlames.falls_on(near_by + Vector3.UP, SHELF).y * 2.0,
		"a light falls the harder the nearer it stands")
	print("flames_fit_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)
