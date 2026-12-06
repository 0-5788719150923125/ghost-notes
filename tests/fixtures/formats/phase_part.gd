extends FormatPart

## A part for spine_unit: writes each of the plan's phases it is told into the format's log.


func planned() -> void:
	(format.get("log") as Array).append("part planned")


func looked() -> void:
	(format.get("log") as Array).append("part looked")
