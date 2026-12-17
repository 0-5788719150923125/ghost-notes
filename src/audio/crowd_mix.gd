extends RefCounted
class_name CrowdMix

## CrowdMix - how a crowd is heard, set by hand as it plays: its Level (the whole crowd against the voices it is heard under), its
## Spread (how far apart its loud voices and its quiet ones are round its middle voice: their levels are drawn in decibels, a
## log-normal of loudness, and Spread scales how wide it is), how far it goes down while those voices speak (Duck), and each of
## its tiers' own level. A pure function of what a card keeps (`{level, spread, duck, tiers: {name: dB}}`, {} as drawn) and a
## voice's drawn level and tier ([method db_of]), asked as the crowd is mixed ([ChorusBed]), so a dial is heard within a moment
## and nothing is said again.
##
## Test: tests/audio/crowd_mix_unit.gd.

## The least Level, the crowd off; the dials.
const LEVEL_LEAST := -30.0
const ROWS := {
	"level": {"type": "level", "label": "Level", "min": LEVEL_LEAST, "max": 24.0, "default": 0.0,
		"blurb": "How loud the whole crowd is against the voices it is heard under, in decibels: 0 about ten under them, +10 as loud, and all the way down is off. Heard within a moment; nothing is said again."},
	"spread": {"type": "times", "label": "Spread", "min": 0.0, "max": 2.5, "default": 1.0,
		"blurb": "How far apart its loud voices and its quiet ones are, round its middle voice: each voice's loudness is drawn in decibels, and this scales how wide that draw is. 1 as drawn; 0 every voice alike; 2 twice as far apart, the near ones louder and the far ones fainter."},
	"duck": {"type": "number", "label": "Duck", "min": 0.0, "max": 24.0, "default": VoiceDuck.DUCK, "suffix": " dB",
		"blurb": "How far the crowd goes down while the voices it is heard under speak, coming back up as they pause. 0 never; higher, the voices stand further in front."},
}
## A tier's own level, its row's shape.
const TIER_ROW := {"type": "level", "min": -30.0, "max": 18.0, "default": 0.0}


## A voice drawn at [param level] dB in tier [param tier], of a crowd whose middle voice is at [param middle] dB, as [param mix]
## has it heard (dB).
static func db_of(level: float, tier: String, middle: float, mix: Dictionary) -> float:
	var spread := clampf(float(mix.get("spread", 1.0)), 0.0, 2.5)
	var tiers: Dictionary = mix.get("tiers", {}) if mix.get("tiers") is Dictionary else {}
	return middle + (level - middle) * spread + float(mix.get("level", 0.0)) + float(tiers.get(tier, 0.0))


## [method db_of] as the gain it is mixed at: none where the crowd's Level is at its least.
static func gain_of(level: float, tier: String, middle: float, mix: Dictionary) -> float:
	if float(mix.get("level", 0.0)) <= LEVEL_LEAST:
		return 0.0
	return db_to_linear(db_of(level, tier, middle, mix))


## How far [param mix] has the crowd go down under the voices (dB).
static func duck_of(mix: Dictionary) -> float:
	return clampf(float(mix.get("duck", VoiceDuck.DUCK)), 0.0, 24.0)


## The middle of [param levels] (dB): the level half the crowd is louder than.
static func middle_of(levels: PackedFloat32Array) -> float:
	if levels.is_empty():
		return 0.0
	var sorted := levels.duplicate()
	sorted.sort()
	var n := sorted.size()
	return sorted[n / 2] if n % 2 == 1 else 0.5 * (sorted[n / 2 - 1] + sorted[n / 2])


## A row for each of [param tiers]' own level, keyed by its name.
static func tier_rows(tiers: PackedStringArray) -> Dictionary:
	var out := {}
	for t in tiers:
		var row := TIER_ROW.duplicate()
		row["label"] = t.capitalize()
		row["blurb"] = "How loud the crowd's %s voices are over how they were drawn, in decibels: up, they come forward; down, they fall back." % t
		out[t] = row
	return out
