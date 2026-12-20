extends ProgressNotice

## ProvisionBadge - a small notice at the top of the frame while ghost installs or updates its own
## dependencies, in every mode. Chrome furniture, because an install can start from anywhere (the voice's
## environment, FFmpeg for a clip, an update at launch). Hidden the rest of the time.
##
## It shows the first running job (what it is doing, how far along, for how long) and how many are queued
## behind it; the Setup panel has the full list. It never takes a click.

var _tick := 0.0


func _ready() -> void:
	super()
	var agent := Provision.agent()
	if agent != null:
		agent.connect("changed", _refresh)
	_refresh("")


func _process(dt: float) -> void:
	# The elapsed time in the line moves even when the job reports nothing new (uv resolving).
	_tick += dt
	if _tick >= 0.5:
		_tick = 0.0
		_refresh("")


func _refresh(_key: String) -> void:
	var keys := Provision.active()
	set_process(not keys.is_empty())
	if keys.is_empty():
		done()
		return
	var key := keys[0]
	var s := Provision.state(key)
	var line := ("Updating " if String(s.get("action", "")) == "update" else "Installing ") \
		+ Provision.describe(key, s)
	if keys.size() > 1:
		line += "   (+%d more)" % (keys.size() - 1)
	say(line, float(s.get("fraction", -1.0)))
