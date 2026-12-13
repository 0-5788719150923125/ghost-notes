extends RefCounted
class_name Substances

## Substances - what small hard things are made of, as rows (data/substances/, [constant SCHEMA]): how one looks under a color of
## its own ([method look]), how it slides, bounces and weighs when it is thrown, and what it rings as when it is hit. A throw's
## dice, a dropped coin, a handful of stones.
##
## Test: tests/world/substances_unit.gd.

const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What it is called."},
	"blurb": {"type": "text", "required": true, "blurb": "What it is like, in a few words."},
	"friction": {"type": "fraction", "required": true, "blurb": "How hard it is to slide."},
	"bounce": {"type": "fraction", "required": true, "blurb": "How much of a fall it comes back up with."},
	"mass": {"type": "number", "required": true, "min": 0.05, "max": 20.0, "blurb": "How heavy one is, against a plastic one."},
	"sound": {"type": "text", "required": true, "blurb": "What a hit on it rings as, by the name the work's sounds know it by."},
	"metal": {"type": "fraction", "default": 0.0, "blurb": "How far it shines as a metal does."},
	"rough": {"type": "fraction", "default": 0.4, "blurb": "How dull its surface is."},
	"clear": {"type": "fraction", "default": 0.0, "blurb": "How much is seen through it."},
}}
## What a thing is made of where it does not say, or says none there is.
const PLAIN := "plastic"


## Substance [param name]'s row; [constant PLAIN]'s where there is none.
static func of(name: String) -> Dictionary:
	return Data.read("substances", name if has(name) else PLAIN, SCHEMA)


static func has(name: String) -> bool:
	return names().has(name)


static func names() -> PackedStringArray:
	return Data.keys("substances")


## Substance [param name] in [param color], as a thing made of it is drawn.
static func look(name: String, color: Color) -> StandardMaterial3D:
	var row := of(name)
	var out := StandardMaterial3D.new()
	out.albedo_color = color
	out.metallic = float(row["metal"])
	out.roughness = float(row["rough"])
	if float(row["clear"]) > 0.0:
		out.albedo_color = Color(color, 1.0 - float(row["clear"]))
		out.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return out
