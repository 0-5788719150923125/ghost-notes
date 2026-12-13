extends RefCounted
class_name MakeDress

## MakeDress - a make dressed by what a note keeps of it in a form ([Roll]: `{seed, <its fields set>}`, drawn or set): its lights
## and lamps take a hue picked ([method tint]), its faces are handed what is printed on them, lit from behind or not ([method
## printed]), and one of many copies wears a color of a palette ([method colored]) - by the rows of a recipe's thing ([constant
## INK], [constant PRINT], [constant MANY]).
##
## Test: tests/world/make_dress_unit.gd.

## The form a row reads and which of the note's makes keeps it.
const _FORM := {"type": "ref", "to": "forms", "required": true}

## A hue picked for a make: its lights, and its parts of `material`, take it in place of the form's own.
const INK := {"type": "record", "fields": {
	"form": _FORM, "kept": {"type": "key", "required": true, "blurb": "What keeps it in the note."},
	"field": {"type": "key", "required": true, "blurb": "The form's color."},
	"material": {"type": "text", "default": "", "blurb": "The parts of the make that glow in it too (its power light)."}}}

## Which value of what a note keeps a part reads ([method told]).
const TOLD := {"form": _FORM, "kept": {"type": "key", "required": true, "blurb": "What keeps it in the note."},
	"field": {"type": "key", "required": true, "blurb": "The form's field."}}

## What is printed on a make's face: a picture, or a plain card, under the room's light or lit from behind.
const PRINT := {"type": "record", "fields": {
	"picture": {"type": "key", "default": "",
		"blurb": "Which of the pictures handed; with none handed the face is left as made."},
	"form": {"type": "ref", "to": "forms", "default": ""}, "kept": {"type": "key", "default": ""},
	"rough": {"type": "number", "default": 1.0},
	"clear": {"type": "toggle", "default": false, "blurb": "Seen through where nothing is printed."},
	"card": {"type": "key", "default": "", "blurb": "The form's color of the card it is printed on..."},
	"card_takes": {"type": "number", "default": 1.0, "blurb": "...and how much of the room's light it takes."},
	"lamp": {"type": "text", "default": "", "blurb": "What lights it from behind: the form's color by name, or a color."},
	"glow": {"type": "number", "default": 1.0, "blurb": "How strongly it does."},
	"powered": {"type": "toggle", "default": false, "blurb": "It goes dark with the power ([StatesPart])."}}}

## Many copies of one make, each in a color of its own.
const MANY := {"type": "record", "fields": {
	"form": _FORM, "kept": {"type": "key", "required": true},
	"choose": {"type": "key", "default": "colors", "blurb": "The form's choice of whether: copies differ where it is `mixed`."},
	"palette": {"type": "key", "default": "palette", "blurb": "The form's choice of palette."},
	"palettes": {"type": "map", "of": {"type": "list", "of": {"type": "color"}}},
	"material": {"type": "text", "default": "body", "blurb": "The make's material that takes it."},
	"dull": {"type": "list", "of": {"type": "number"}, "default": [0.3, 0.55],
		"blurb": "How far each is from polished, drawn between."}}}


## Form [param form] as [param spec] keeps it, every field.
static func kept(form: String, spec: Dictionary) -> Dictionary:
	return Roll.own_or_drawn(Data.read("forms", form), spec)


## Color [param field] of form [param form] as [param spec] keeps it, and as it is until one is picked.
static func ink(form: String, field: String, spec: Dictionary) -> Color:
	return Color.html(String(kept(form, spec)[field]))


static func own_ink(form: String, field: String) -> Color:
	return Color.html(String((Data.read("forms", form)[field] as Dictionary)["default"]))


## What row [param row] (`{form, kept, field}`) reads of what [param makes] keep: a color's text, a number, a choice.
static func told(row: Dictionary, makes: Dictionary) -> Variant:
	return kept(String(row["form"]), makes.get(String(row["kept"]), {}))[String(row["field"])]


## Color [param c], made to go with the form's own color of row [param row], as it goes with the one [param makes] keep.
static func going_with(c: Color, row: Dictionary, makes: Dictionary) -> Color:
	return Glass.tinted(c, own_ink(String(row["form"]), String(row["field"])), Color.html(String(told(row, makes))))


## [param rig]'s lights, and its parts of the material row [param row] ([constant INK]) names, made to go with the hue [param
## makes] keep in place of the form's own, the color the make was made with ([method Glass.tinted]).
static func tint(rig: PropRig, row: Dictionary, makes: Dictionary) -> void:
	var own := own_ink(String(row["form"]), String(row["field"]))
	var now := ink(String(row["form"]), String(row["field"]), makes.get(String(row["kept"]), {}))
	for l: Light3D in rig.lights():
		l.light_color = Glass.tinted(l.light_color, own, now)
	var lamp := String(row.get("material", ""))
	if lamp.is_empty():
		return
	var done := {}
	for mat in worn(rig, lamp):
		if not done.has(mat):
			done[mat] = true
			mat.set_shader_parameter("color", Glass.tinted(mat.get_shader_parameter("color"), own, now))


## The materials [param rig]'s parts of material [param named] wear, a part each.
static func worn(rig: PropRig, named: String) -> Array[ShaderMaterial]:
	var out: Array[ShaderMaterial] = []
	for mi: MeshInstance3D in rig.node.find_children("*", "MeshInstance3D", true, false):
		var mat := mi.material_override as ShaderMaterial
		if mat != null and String(mi.get_meta("material", "")) == named:
			out.append(mat)
	return out


## What row [param row] ([constant PRINT], filled) prints, from [param pictures] by name and what [param makes] keep: null where
## its picture is not handed.
static func printed(row: Dictionary, pictures: Dictionary, makes: Dictionary) -> StandardMaterial3D:
	var named := String(row["picture"])
	if not named.is_empty() and not pictures.has(named):
		return null
	var tex: Texture2D = pictures.get(named)
	var form := String(row["form"])
	var v := kept(form, makes.get(String(row["kept"]), {})) if not form.is_empty() else {}
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.roughness = float(row["rough"])
	if bool(row["clear"]):
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if v.has(String(row["card"])):
		var card := Color.html(String(v[String(row["card"])]))
		var takes := float(row["card_takes"])
		m.albedo_color = Color(card.r * takes, card.g * takes, card.b * takes)
	var lamp := String(row["lamp"])
	if not lamp.is_empty():
		m.emission_enabled = true
		m.emission_texture = tex
		m.emission = Color.html(String(v.get(lamp, lamp)))
		m.emission_energy_multiplier = float(row["glow"])
	return m


## One copy's color by row [param row] ([constant MANY], filled), drawn from [param r]: `{color, polish}`, or {} where the copies
## are all the make's own (drawn all the same, so what is drawn after never moves).
static func colored(row: Dictionary, makes: Dictionary, r: RandomNumberGenerator) -> Dictionary:
	var v := kept(String(row["form"]), makes.get(String(row["kept"]), {}))
	var palettes: Dictionary = row["palettes"]
	var colors: Array = palettes.get(String(v[String(row["palette"])]), palettes.values()[0])
	var color := Color.html(String(colors[r.randi_range(0, colors.size() - 1)]))
	var dull: Array = row["dull"]
	var polish := 1.0 - r.randf_range(float(dull[0]), float(dull[1]))
	return {"color": color, "polish": polish} if String(v[String(row["choose"])]) == "mixed" else {}
