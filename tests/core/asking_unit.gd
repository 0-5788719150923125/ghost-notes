extends "res://tests/unit_ok_case.gd"

## asking_unit - what can be asked of somebody here ([Asking]), and what is answered where nobody is.
##
##   a unit of tests/core/core_units_check.gd (`-- --only=asking_unit`)
##
## - With nobody registered a thing asked for is null, not offered, and a job is not taken, with why.
## - Registered (control), the same is offered and answered with its arguments, and a job is taken.
## - A conversation nobody answers is silent: what is sent is not taken, with why.


class Taker extends Asking.Jobs:
	func submit(spec: Dictionary) -> String:
		return String(spec["label"])


func _initialize() -> void:
	Asking.clear()
	_ok(not Asking.offers("sums") and Asking.ask("sums", [2, 3]) == null and String(Asking.who("writer")["agent"]).is_empty(),
		"nobody does it")
	_ok(Asking.jobs().submit({"label": "a"}).is_empty() and Asking.jobs().closed() == Asking.NOBODY, "and no job is taken")
	var silent := TalkedOver.at("user://nowhere")
	_ok(not TalkedOver.offered() and silent.send("Softer.", {}) == Asking.NOBODY and not silent.busy(),
		"and a conversation is silent")
	Asking.register("sums", func(a: int, b: int) -> int: return a + b)
	Asking.take_jobs(Taker.new())
	_ok(Asking.offers("sums") and Asking.ask("sums", [2, 3]) == 5 and Asking.jobs().submit({"label": "a"}) == "a",
		"control: registered, it is answered")
	Asking.clear()
	print("asking_unit: ", "ALL OK" if _fails == 0 else "%d FAILED" % _fails)
	quit(0 if _fails == 0 else 1)
