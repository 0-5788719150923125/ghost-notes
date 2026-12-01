extends Format

## A format for spine_unit: writes each of the plan's phases and the words' turns it is told into its log.

var log: Array = []


func planned_first() -> void:
	log.append("format planned")


func all_planned() -> void:
	log.append("format all_planned")


func hold_past() -> void:
	log.append("hold past")


func forget_past() -> void:
	log.append("forget past")
