extends RefCounted
class_name DispatchSet

## DispatchSet - the desk and everything on it, built: one heavy dark desk with a worn green blotter in
## a hollow under the ground, seen from the chair - the terminal (a beige CRT on a flat case, a narrow keyboard on a
## coiled cable), a dozen flip phones in two rows with their names on masking tape, the round green radar scope, the
## shortwave receiver (dial at 20.1, needle meter, speaker, a small oscilloscope on it, headphones, two wires up into the
## dark) and the little modern SDR screen standing on its oscilloscope, the dot-matrix printer feeding its paper off the
## desk's end into a heap, three small screens (a security monitor, a flat satellite monitor on an arm, a little television),
## the switch box (GOOD above, BAD below), the chart, the
## handbook, the mug, the gooseneck lamp, the patch panel, the GPS tracker; and the empty chair. Where the script uses them,
## a small flip clock and a tablet lying dark beside the keyboard ([method build]'s `wants`).
##
## Every thing on it is a prop played by a role ([PropMakes]): its make - the role's own, shipped in
## `data/props/`, or one chosen and kept in the note ([member makes]) - built off the tree and placed here, its working
## parts played through its rig ([member rigs], [PropRig]: its faces, lights and named parts). What is the desk's own is built
## here: the room, the desk, the chair, the satellite monitor's arm, and what runs between things (cables, wires, the printer's
## paper and its heap, the ring of old coffee), each laid from a make's named points - where they go laid by the primitives its
## layout recipe sets ([constant LAYOUT]: [PanelArm], [CordLay], [Growth]). In meters: the desk's top at
## [constant DESK_Y], its near edge (the chair's) at +z, x across from the chair. What shows something is a make's face the format
## hands a picture.

## The worn green blotter on the desk's top (x, z: m) and its turn (degrees): a flat thing taped down lies wholly off it, on
## the desk's own top ([method _misfit]) - laid across its edge it would be taped to both and lie under it.
const BLOTTER := Rect2(-0.33, -0.05, 0.66, 0.44)
const BLOTTER_TURN := -1.5
## The desk: its top's height, its width and depth, where its near and far edges are.
const DESK_Y := 0.76
const DESK_W := 2.4
const DESK_D := 0.95
const NEAR := 0.40
const FAR := -0.55
## The top's edges as the layout reads them ([method Layout.on_surface]): half its width, its far edge, its near edge.
const EDGES := [DESK_W * 0.5, FAR, NEAR]
## The chair: the seated eye, a little higher than a seated eye.
const EYE := Vector3(0.0, 1.24, 0.80)
## The phones: closed, a phone's width, length and thickness (m). Their rows are [constant LAYOUT]'s `phones` ([method
## Layout.row_at]; its `stand` the first phone's middle), and where those laid open lie its `held` ([method Layout.fan_at]).
const PHONE := Vector3(0.05, 0.022, 0.096)
## The lid opens this far (degrees) about its hinge.
const LID_OPEN := 158.0
## The surfaces a thing held in the camera's frame keeps clear of ([method held_clear]): points this far apart (m), well under
## an opened phone's box at its thinnest with its gap, kept by the cube of this side (m) they fall in.
const SOLID_STEP := 0.015
const SOLID_CELL := 0.04
## The terminal's case's size, which the cable and the switch's wire are laid by where a make names no point for them (where it
## and its keyboard stand, and each big thing, are [constant LAYOUT]'s).
const CASE := Vector3(0.44, 0.115, 0.40)
## The scale printed round the radar's gain knob ([DispatchScreens]'s `gain` face, on the make's `scale` face): the knob's radius
## and the face's width it is drawn for (m), and how far its numbers run round from one to ten (degrees, over the top) - as the
## radar's own make turns its knob ([method gain_angle]).
const GAIN_KNOB_R := 0.012
const GAIN_FACE := 0.044
const GAIN_SWING := 270.0
## The satellite's monitor on its arm ([method _satellite]): its panel and its glass where its make gives none.
const SAT_PANEL := Vector3(0.36, 0.235, 0.025)
const SAT_GLASS := Vector2(0.33, 0.206)
## The desk's layout, a recipe of data/layouts/ ([Layout]): where each big thing stands and how far it may stand off its place,
## desk by desk (`stand`), where each small thing may be packed and how it turns (`fit`), and the primitives that lay the rest -
## the roots ([Growth]), the satellite's arm ([PanelArm]), the patch panel's cables and the printer's paper
## ([CordLay]).
const LAYOUT := "dispatch"
## The desk's roles ([PropMakes]), each with the salt its own make is drawn with from the desk's number ([method _rig]):
## renaming one redraws every desk's.
## The small things a desk can do without, taken off by a person ([PropMakes]' `{aside: true}`) as one with no room for it is left
## off: nothing else stands on them.
const SPARE := ["handbook", "switch", "stamp", "tracker", "chart", "pencil_cup", "sdr"]
const MAKE_SALTS := {"mug": "mug", "pencil_cup": "cup", "terminal": "terminal", "keyboard": "keyboard", "phone": "phone",
	"radar": "radar", "receiver": "receiver", "printer": "printer", "feed": "feed", "satellite": "satellite", "tv": "tv",
	"tv_stand": "tv_stand", "lamp": "lamp", "switch": "switch", "handbook": "handbook", "stamp": "stamp", "tracker": "tracker",
	"chart": "chart", "clock": "clock", "tablet": "tablet", "sdr": "sdr"}
## What of each thing the camera reads, by its make's faces ([member _faces]): what is packed is kept from hiding them.
const READ := {"terminal": ["screen"], "radar": ["scope", "scale"], "receiver": ["dial", "meter", "scope"], "sdr": ["screen"],
	"feed": ["screen"],
	"satellite": ["screen"], "tv": ["screen"], "switch": ["good", "bad"], "handbook": ["spine"], "chart": ["chart"],
		"clock": ["cards"]}
## The material each phone's make wears in a color of its own, drawn phone by phone from its palette ([constant PHONE_FIELDS]).
const PHONE_TINT := "body"
## The phones' properties ([Roll]; kept in the block's `phones`, [DispatchProps]): each a color of its own from a palette, or all
## the make's own; and the palettes, each a few colors a phone is drawn in.
const PHONE_FIELDS := {
	"colors": {"label": "Colors",
		"blurb": "Each phone a color of its own, drawn from the palette, or every one in its make's own.",
		"type": "choice", "options": ["mixed", "own"], "labels": {"mixed": "Each its own", "own": "All the make's"},
			"default": "mixed"},
	"palette": {"label": "Palette", "blurb": "The colors the phones are drawn in.", "type": "choice",
		"options": ["office", "bright", "metal", "pastel"],
		"labels": {"office": "Office (dark plastics)", "bright": "Bright", "metal": "Metal", "pastel": "Pastel"},
		"default": "office", "roll": ["office", "office", "bright", "metal", "pastel"]},
}
const PHONE_PALETTES := {
	"office": [Color(0.08, 0.08, 0.09), Color(0.42, 0.43, 0.46), Color(0.07, 0.10, 0.18), Color(0.18, 0.18, 0.2),
		Color(0.30, 0.06, 0.06)],
	"bright": [Color(0.62, 0.07, 0.06), Color(0.06, 0.22, 0.58), Color(0.78, 0.6, 0.06), Color(0.08, 0.42, 0.18),
		Color(0.85, 0.36, 0.05)],
	"metal": [Color(0.62, 0.63, 0.66), Color(0.27, 0.28, 0.3), Color(0.66, 0.57, 0.42), Color(0.16, 0.16, 0.17),
		Color(0.45, 0.47, 0.5)],
	"pastel": [Color(0.86, 0.6, 0.66), Color(0.58, 0.8, 0.7), Color(0.58, 0.72, 0.88), Color(0.72, 0.64, 0.86),
		Color(0.9, 0.86, 0.68)],
}
## The terminal's and the radar's glass colors ([Roll]; kept in the block's `terminal_screen` and `radar_screen`,
## [DispatchProps]): any color picked, green until then, a roll drawing among a few phosphors. Each default is [constant
## DispatchScreens.PHOSPHOR] and [constant RadarPart.GLOW] to 8 bits.
const TERMINAL_FIELDS := {
	"text": {"label": "Text color",
		"blurb": "The color the screen's text glows in. The light the screen throws and the power light take its hue.",
		"type": "color", "default": "#6eff81", "roll": ["#6eff81", "#ffb000", "#e8eef2"]},
}
const RADAR_FIELDS := {
	"glow": {"label": "Glow color",
		"blurb": "The color the scope's sweep, rings and blips glow in. The light the radar throws takes its hue.",
		"type": "color", "default": "#45ff5b", "roll": ["#45ff5b", "#ffa31a", "#d9ff4d"]},
}
## The receiver's properties ([Roll]; kept in the block's `receiver_glow`): its oscilloscope's trace, the lamp behind its dial and
## the dial's face, any color picked, the scope's default [constant ReceiverPart.SCOPE_GLOW] to 8 bits; and how its scope draws
## ([Oscilloscope]).
const RECEIVER_FIELDS := {
	"scope": {"label": "Scope color", "blurb": "The color the oscilloscope's grid and trace glow in.",
		"type": "color", "default": "#49ff60", "roll": ["#49ff60", "#ffb000", "#7fd4ff"]},
	"dial": {"label": "Dial light", "blurb": "The color of the lamp lighting the tuning dial and the needle meter from behind.",
		"type": "color", "default": "#ffd98c", "roll": ["#ffd98c", "#ffc070", "#b8ffc8"]},
	"paper": {"label": "Dial face",
		"blurb": "The color of the tuning dial's face, behind its markings, and of the needle meter's.",
		"type": "color", "default": "#c7a86b", "roll": ["#c7a86b", "#d9d2bf", "#b8c9b0"]},
	"trace": {"label": "Scope", "blurb": "How the scope draws what the receiver plays: a figure (it against morphed copies of itself, turning in depth) or a sweep (it over time).",
		"type": "choice", "options": ["figure", "sweep"], "default": "figure", "roll": ["figure", "sweep"]},
}
## The security monitor's properties ([Roll]; kept in the block's `feed_screen`, [DispatchProps]): how much snow shows over its
## picture. With nothing on it, it is all snow whatever this says.
const FEED_FIELDS := {
	"static": {"label": "Static",
		"blurb": "How much snow shows over the monitor's picture: 0 a clean picture, 1 nothing but snow.",
		"type": "fraction", "default": 0.12, "roll": [0.04, 0.2]},
}
## The material a terminal make's lamps wear (its power light, its case's light), which take the hue of its text.
const TERMINAL_LAMP := "green light"
## What the camera turns to keeps in sight ([method _sights]): of each face read (a label, a dial, a screen, the clock's
## cards), at most this share hidden by a nearer thing packed in front of it, seen from the chair and from its own spot...
const HIDE_MOST := 0.04
## ...or of a thing only watched, never read, this much.
const HIDE_MOST_OF := {"mug": 0.3}

## The room: the hollow's floor, ceiling and walls.
const CEILING := 3.4
const ROOM := Vector3(3.2, 0.0, 2.6)

## The root of everything, and its parts the format poses.
var root: Node3D
var rigs := {}                    # a thing -> its make's rig ([PropRig]): every thing but the phones, which are each their own
var phones: Array = []            # each {label, node, rig, inner, outer, tape, home: Transform3D}
var terminal_screen: MeshInstance3D   # the faces the format hands pictures ([PropRig.face]; null where a make has none)
var radar_screen: MeshInstance3D
var scope_screen: MeshInstance3D
var spectrum_screen: MeshInstance3D   # the SDR's screen ([method _sdr]; null where it is taken off)
var dial: MeshInstance3D
var meter: MeshInstance3D           # the receiver's needle meter's card, lit as the dial is
# the paper coming up out of the printer, over its rest and down to the heap ([method feed_paper])
var paper: MeshInstance3D
var paper_print: Material         # what its printed side wears (the format's picture of it); its back is the heap's paper
var paper_from := 0.0             # how much of it this desk begins with fed (m): where along a fold it starts
var heap: Node3D                  # the printed paper's heap on the floor
var heap_top: MeshInstance3D
var screens := {}                 # feed / satellite / tv -> {mesh, rig, node}
var mug: Node3D
var mug_home := Transform3D()
var mug_radius := 0.04
var _cable_nodes: Array = []      # the patch panel's cables as laid ([method lay_cables])
# ...and their paths (the set's space) # how far the mug reaches out from its middle (m), for what it must clear when carried
var cable_paths: Array = []
var lamp: Light3D                 # the lamp's light (its make's `lamp`), lit by the format's feed
var chair: Node3D
var clock_face: MeshInstance3D    # the flip clock's cards (null without a clock)
var tablet: Node3D                # the tablet, posed by the format (null without one)
var tablet_screen: MeshInstance3D
var tablet_home := Transform3D()
var tablet_box := AABB()            # the tablet's own box, in its own space: what is carried ([method slab_clear])
# Rect2s of what is on the desk (x, z), for the roots to go round - the chart too, which a root lying on the desk would pass
# through
var footprints: Array = []
## How high over the desk's top a part's underside must be (m) for it to stay out of its thing's footprint ([member footprints]):
## anything lower would rest on a root lying under it, as a body standing out past its own base does.
const ROOT_HEADROOM := 0.12
var clear: Array = []             # AABBs of what fills the air by the desk, which no root goes through: the paper, its heap
var bodies := {}                  # a thing -> the box its meshes fill, in the set's space ([method bounds])
var things := {}                  # a thing -> its node, as built
var makes := {}                   # the makes chosen for the desk's parts in place of its own ({role: choice}, [DispatchProps])
var desk := {}                    # the desk itself, as the note keeps it ([DispatchDesk]: `{seed, <its fields set>}`; {} its own)
var misfit := {}                  # a small thing -> how badly it fits where it was packed ([method _misfit]; 0: it fits)
## The spots the camera turns to, and `look:` names (the set's `spots` say where each is, [method AttentionPart.spot_of]).
const SPOTS := {
	"home": {"label": "The desk", "blurb": "The whole desk, seen from the chair."},
	"terminal": {"label": "The terminal", "blurb": "Close on the terminal's screen, near enough to read it."},
	"keyboard": {"label": "The keyboard", "blurb": "Down at the keyboard."},
	"phones": {"label": "The phones", "blurb": "The two rows of phones, their names on the tape."},
	"radar": {"label": "The radar", "blurb": "The round green scope, its sweep and the blip."},
	"receiver": {"label": "The receiver", "blurb": "The shortwave receiver, its dial, needle and the scope on it."},
	"printer": {"label": "The printer", "blurb": "The printer at the desk's end and its paper falling to the heap."},
	"chart": {"label": "The chart", "blurb": "The chart of the council's hours, taped down."},
	"handbook": {"label": "The handbook", "blurb": "The fat binder labeled HANDBOOK."},
	"switch": {"label": "The switch", "blurb": "The switch box, GOOD above and BAD below."},
	"mug": {"label": "The mug", "blurb": "The mug in its ring of old coffee."},
	"feed": {"label": "The security monitor", "blurb": "The little black-and-white monitor."},
	"satellite": {"label": "The satellite's monitor", "blurb": "The flat monitor that looks down from orbit."},
	"tv": {"label": "The television", "blurb": "The small old television with its rabbit ears."},
	"clock": {"label": "The clock", "blurb": "Close on the little flip clock's cards."},
	"tablet": {"label": "The tablet", "blurb": "The tablet held up before the eye."},
}
var spots := {}                   # what the camera can turn to ([constant SPOTS] keys) -> {aim, eye, fov}

## The desk's layout, drawn from its number. [member flip]: which side the radio's things stand (the radar, the receiver,
## the television on its crate) and which the phones, the printer and its heap - the desk mirrored, each turn with it;
## each big thing a little off its place and turned ([method _lay_out]); and the small things packed where there is room
## ([method _pack], as the letter's desk packs its things, [DeskLook]): the mug at arm's reach beside the keyboard and
## never at the edge, the switch by the keyboard, the handbook, the chart near the edge, the pencil cup, the stamp, the
## tracker. Nothing packed stands in another thing, or between the chair and what the camera turns to ([method _sights]).
## Whatever a mark works and wherever the camera turns follows them ([method spot_of]).
var flip := 1.0
var at := {}                      # a thing -> where it stands (x, z)
var turn := {}                    # a thing -> how it is turned (degrees about up)

var _labels: PackedStringArray
var _seed := 1
var _faces := {}                  # a thing the camera turns to -> what of it must be seen ([method _sights]): Node3Ds
var _parts := {}                  # a thing -> its parts as it stands ([method _parts_of]): what is packed keeps clear of them
# a cube of the set's space (Vector3i) -> points of the surfaces of the things in it ([method held_clear])
var _solid := {}
var phone_box := AABB()           # a phone opened, in its own space: what is held in the camera's frame ([method held_clear])
var _blocks := {}                 # a thing -> each of its meshes' boxes as it stands: what a line to a face may pass through
var _wants := {}                  # the things built only where the script uses them: clock, tablet
var _tex := {}
var _mats := {}
var arm: PanelArm                 # the satellite's arm ([method _satellite]): where it holds the panel, how it bends
var _paper_baked := {}            # what the paper does as it feeds ([method Fanfold.baked])
var _paper_at := -1.0             # the length fed its mesh is made for


## Build the desk for phones [param labels] (their names, in order) and desk number [param seed], out of the tree (on a worker,
## as the table's is: nothing here may need the tree); [param tex] holds what [DispatchScreens] draws for it ([method
## DispatchScreens.textures]): the chart, the dial, the keypad, the gain scale. [param wants]: the things built only where the
## script uses them (`clock`, `tablet`).
func build(labels: PackedStringArray, seed: int, tex: Dictionary, wants := {}) -> Node3D:
	_labels = labels
	_seed = seed
	_wants = wants
	_tex = tex
	root = Node3D.new()
	root.name = "DispatchSet"
	_lay_out()
	_materials()
	_room()
	_desk()
	_terminal()
	_phones()
	_radar()
	_receiver()
	_sdr()
	_printer()
	_things_back()
	_monitors()
	_things()
	_chair()
	for k: Variant in SPOTS:
		var s := spot_of(String(k))
		if not s.is_empty():
			spots[k] = s
	for k: Variant in things:
		if things[k] != null:
			_solid_of(things[k], bounds_xf(things[k]))
	for k: Variant in bodies:
		# what stands on the desk or over it too low for a root to pass under, never what is held high over it
		var foot := Rect2()
		for part: Variant in _parts[k]:
			var b: AABB = (part as Dictionary)["box"]
			if b.position.y < DESK_Y + ROOT_HEADROOM:
				var r := Rect2(b.position.x, b.position.z, b.size.x, b.size.z)
				foot = r if not foot.has_area() else foot.merge(r)
		if foot.has_area():
			footprints.append(foot)
	return root


## The Dispatch desk as a set generator ([constant SetPart.GENERATORS] `dispatch`): [param inputs] `{labels, seed, tex, wants,
## makes}` built off the tree - the desk and its things ([method build]), the roots round it ([Growth]) with the patch panel's
## cables laid again over those lying on the desk, and the tablet's way off it ([method DispatchSet.tablet_drawn]): `{root,
## things: [{key, role, rig}], desk, roots, tablet_drawn, tablet_route, tablet_secs, phones, feed_paper, sheet, wear_print,
## lit_cards, card_glow, tablet_home, desk_root, lift_home, lift_tall, lift_radius, way_clear, phone_box, held_xf, held_clear,
## floor}` (`floor` how high the hollow's floor is, [Resting]; the desk's top is a thing's own), each thing its role's rig,
## `phones` each phone as [member phones] has it ([PhonesPart]), the printer's paper fed and dressed ([method feed_paper], [method
## wear_print], [PrinterPart]), the cards lit by the grid ([StatesPart]), where the tablet lies and the desk its ways are in
## ([TabletPart]), and the mug lifted to the mouth ([LiftPart]). Touches no tree.
static func generate(inputs: Dictionary, _told: Dictionary) -> Dictionary:
	var makes: Dictionary = inputs.get("makes", {})
	var seed := int(inputs.get("seed", 1))
	var s := DispatchSet.new()
	s.makes = makes
	s.desk = makes.get("desk", {})
	var node := s.build(inputs.get("labels", PackedStringArray()), seed, inputs.get("tex", {}), inputs.get("wants", {}))
	var r := DispatchSet.roots(s.roots_feet(), s.clear)
	r.grow(seed, makes.get("roots", {}))
	var rn := r.node()
	s.lay_cables(r.over("top"), r.off_surfaces())
	var drawn := tablet_drawn(s)
	var route := tablet_route(s, drawn)
	var root := Node3D.new()
	root.add_child(node)
	root.add_child(rn)
	var things: Array = []
	for k: Variant in s.rigs:
		things.append({"key": String(k), "role": String(k), "rig": s.rigs[k]})
	return {"root": root, "things": things, "desk": s, "roots": r, "tablet_drawn": drawn, "tablet_route": route,
		"tablet_secs": tablet_secs(s, drawn, route), "phones": s.phones,
		"feed_paper": s.feed_paper, "sheet": CordLay.sheet(paper_rule()), "wear_print": s.wear_print,
			"lit_cards": [s.dial, s.meter],
			"card_glow": DIAL_GLOW, "tablet_home": s.tablet_home,
		"desk_root": s.root, "lift_home": s.mug_home, "lift_tall": s.mug_tall(), "lift_radius": s.mug_radius,
			"way_clear": s.way_clear,
		"phone_box": s.phone_box, "held_xf": s.held_xf, "held_clear": s.held_clear, "spots": s.spots, "phone_spot": s.phone_spot,
		"stands_at": s.stands_at, "work_nodes": {"mug": s.mug, "tablet": s.tablet}, "tablet_held": s.tablet_held_xf,
		"over_time": [r.show_at], "floor": 0.0}


## The hollow's roots round this desk ([Growth]), by [constant LAYOUT]'s `roots` row ([method roots_row]): kept off [param feet]
## on the desk's top (Rect2s in x, z) and out of [param clear] (AABBs), to be grown ([method Growth.grow]).
static func roots(feet: Array, clear: Array) -> Growth:
	var top: Array[Rect2] = []
	for f: Rect2 in feet:
		top.append(Rect2(f.position + Vector2(DESK_W * 0.5, -FAR), f.size))
	return Growth.new(roots_row(), {
		"measures": {"ceiling": CEILING, "half": ROOM.x, "w": DESK_W, "d": DESK_D, "y": DESK_Y, "far": FAR, "near": NEAR},
		"surfaces": {
			"top": {"origin": Vector3(-DESK_W * 0.5, DESK_Y, FAR), "across": Vector3.RIGHT, "along": Vector3.BACK,
				"size": Vector2(DESK_W, NEAR - FAR), "feet": top},
			"floor": {"origin": Vector3(-ROOM.x, 0.0, -ROOM.z), "across": Vector3.RIGHT, "along": Vector3.BACK,
				"size": Vector2(ROOM.x, ROOM.z) * 2.0, "feet": []}},
		"clear": clear})


## The recipe's row the hollow's roots grow by ([Growth]).
static func roots_row() -> Dictionary:
	return Layout.recipe(LAYOUT)["roots"]


## What the roots keep off on the desk's top: what stands there, and where a phone is laid open.
func roots_feet() -> Array:
	var held := held_rect()
	return footprints + ([held] if held.has_area() else [])


## Every thing's working parts at show time [param t] ([PropRig.pose]), each fed what [param feeds] holds for it by its key
## ([member rigs]); a phone is posed with its own ([member phones]' `rig`).
func pose(t: float, feeds: Dictionary) -> void:
	for k: Variant in rigs:
		(rigs[k] as PropRig).pose(t, feeds.get(k, {}))


# --- the layout -------------------------------------------------------------------------------------------------------

## The big things' places for this desk ([member at], [member turn]), stood by its layout ([constant LAYOUT]'s `stand`, [method
## Layout.stand]): the authored desk's, the radio's things at the right, mirrored or not, each end a little off as one and each
## thing turned a little. The terminal and keyboard stay put.
func _lay_out() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash([_seed, "layout"])
	var stood := Layout.stand(Layout.recipe(LAYOUT)["stand"], r)
	flip = float(stood["flip"])
	at = stood["at"]
	turn = stood["turn"]


## Where [param k] stands on the desk (x, z).
func at_of(k: String) -> Vector2:
	return at.get(k, Vector2.ZERO)


## Where [param k] stands, in the world, on the desk's top.
func desk_at(k: String) -> Vector3:
	return _desk_pos(at_of(k))


## The small things packed where there is room ([param made]: each built at the origin, unturned), in the order of the rows of
## [constant LAYOUT]'s `fit` ([method Layout.fit_one]): each tried at places and turns drawn in its own region until one fits
## ([method _misfit]), else the least bad of them, then put in the set - a `spare` one with no room left off, a `flat` one laid
## its `flat_lift` over the desk (a make is seated on its lowest point, so a sheet would be in the top's own plane, and the two
## would fight for every pixel as the camera moves).
func _pack(made: Dictionary) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash([_seed, "pack"])
	var held := held_rect()
	var rule: Dictionary = Layout.recipe(LAYOUT)["fit"]
	var reach := Layout.rect(rule["reach"], {})
	var names := {"half_w": DESK_W * 0.5, "far": FAR, "near": NEAR}
	var rows: Dictionary = rule["rows"]
	for k: Variant in rows:
		if not made.has(k):
			continue
		var row: Dictionary = rows[k]
		var node: Node3D = made[k]
		var shape := Layout.shape(node)
		var sights := _sights()
		var got := Layout.fit_one(rule, row, r, flip, DESK_Y, Vector2(EYE.x, EYE.z), names,
			func(xf: Transform3D) -> float: return _misfit(k, node, shape, xf, held, reach, sights))
		var best := float(got["bad"])
		var best_xf: Transform3D = got["xf"]
		misfit[k] = best
		if best > 0.0 and bool(row.get("spare", false)):
			at.erase(k)
			turn.erase(k)
			node.free()
			continue
		if bool(row.get("flat", false)):
			best_xf.origin.y += float(rule["flat_lift"])
		node.transform = best_xf
		at[k] = Vector2(best_xf.origin.x, best_xf.origin.z)
		turn[k] = rad_to_deg(best_xf.basis.get_euler().y)
		root.add_child(node)
		_body(k, node, true)


## How badly small thing [param k] ([param node], its [param shape]) fits standing as [param xf] ([method Layout.misfit], by
## [constant LAYOUT]'s `fit` row's `misfit` terms) - 0 where it fits: on the desk, off where a phone laid open lies ([param held])
## and out of the chair's reach before the keyboard ([param reach]), a flat thing wholly off the blotter; clear of every part of
## every thing standing; and hiding no more of a face the camera turns to than it allows ([param sights], [method _sights]) nor
## hidden more itself.
func _misfit(k: String, node: Node3D, shape: Dictionary, xf: Transform3D, held: Rect2, reach: Rect2, sights: Array) -> float:
	node.transform = xf
	at[k] = Vector2(xf.origin.x, xf.origin.z)
	turn[k] = rad_to_deg(xf.basis.get_euler().y)
	var rule: Dictionary = Layout.recipe(LAYOUT)["fit"]
	var names := {"half_w": DESK_W * 0.5, "near": NEAR, "held": held, "reach": reach, "blotter": BLOTTER,
		"blotter_turn": BLOTTER_TURN}
	var own := func(box: AABB) -> Array:
		var out: Array = []
		if _faces.has(k):
			var eyes := [EYE, spot_of(k).get("eye", EYE)]
			for f: Variant in _faces[k]:
				var pts := _face_points(f, box if f == node else null)
				for eye: Variant in eyes:
					out.append(_sight(pts, eye, k))
		return out
	return Layout.misfit(rule, rule["rows"][k], shape, xf, names, {"bodies": bodies, "parts": _parts, "blocks": _blocks}, sights,
		own)


## What the camera turns to, as it must be seen: each face ([member _faces]) of each thing standing, from the chair and from
## the thing's own spot ([method spot_of]) - [method _sight]s.
func _sights() -> Array:
	var out: Array = []
	for k: Variant in _faces:
		if not bodies.has(k):
			continue
		var eyes := [EYE, spot_of(k).get("eye", EYE)]
		for f: Variant in _faces[k]:
			var pts := _face_points(f, bodies[k] if f == things.get(k) else null)
			for eye: Variant in eyes:
				out.append(_sight(pts, eye, k))
	return out


## Where a face ([param f]) is looked at, in the set's space: a grid over it where it is flat (a screen, a label), else over
## the top and the chair's side of [param box] (the box it fills where null).
func _face_points(f: Node3D, box: Variant = null) -> PackedVector3Array:
	var out := PackedVector3Array()
	var mi := f as MeshInstance3D
	if mi != null and Layout.lies_flat(mi):
		var size: Vector2 = mi.get_meta("size") if mi.has_meta("size") else (mi.mesh as QuadMesh).size
		var xf := bounds_xf(f)
		for i in 5:
			for j in 3:
				out.append(xf * Vector3((0.2 * i - 0.4) * size.x, (0.35 * j - 0.35) * size.y, 0.0))
		return out
	var b: AABB = box if box is AABB else bounds(f)
	for i in 5:
		for j in 3:
			var u := 0.1 + 0.2 * i
			var v := 0.15 + 0.35 * j
			out.append(Vector3(lerpf(b.position.x, b.end.x, u), b.end.y, lerpf(b.position.z, b.end.z, v)))
			out.append(Vector3(lerpf(b.position.x, b.end.x, u), lerpf(b.position.y, b.end.y, v), b.end.z))
	return out


## A face's [param points], thing [param k]'s, as [param eye] sees them ([method Layout.sight]), as much of it hidden as [constant
## HIDE_MOST_OF] lets it be.
static func _sight(points: PackedVector3Array, eye: Vector3, k: String) -> Dictionary:
	return Layout.sight(points, eye, k, float(HIDE_MOST_OF.get(k, HIDE_MOST)))


## The box [param node]'s meshes fill, in the set's space, whether it is in the set yet or not: every vertex of each, a
## cable's and a wire's left out ([constant Layout.THIN]). A node with no mesh is a point where it stands.
func bounds(node: Node3D) -> AABB:
	var xf := bounds_xf(node)
	var pts := Layout.gather(node, xf)
	if pts.is_empty():
		return AABB(xf.origin, Vector3.ZERO)
	var b := AABB(pts[0], Vector3.ZERO)
	for p in pts:
		b = b.expand(p)
	return b


## [param node]'s transform in the set's space, whether it is in the set yet or not.
func bounds_xf(node: Node3D) -> Transform3D:
	var xf := node.transform
	var p := node.get_parent()
	while p != null and p != root and p is Node3D:
		xf = (p as Node3D).transform * xf
		p = p.get_parent()
	return xf


## [param node]'s parts, as it stands: each mesh's outline from above, how high it reaches and its box ([method Layout.part_at]),
## a flat one's (a screen, a label: on something already) and a thin one's left out; or the whole of it as one part where
## [param whole] (a small thing, a row of phones).
func _parts_of(node: Node3D, whole: bool) -> Array:
	var xf := bounds_xf(node)
	if whole:
		var pts := Layout.gather(node, xf)
		return [] if pts.is_empty() else [Layout.part_of(pts)]
	var out: Array = []
	Layout.mesh_parts(node, xf, out, EDGES)
	return out


## [param node] stands on the desk as thing [param k]: it, the box its meshes fill, its parts ([method _parts_of]; one part where
## [param whole]) and each mesh's box kept ([member things], [member bodies]) - boxed in its own frame and placed where it stands,
## as [method _pack] weighs it ([method Layout.shape], [method Layout.blocks_at]), so how it is turned never changes what it
## hides.
func _body(k: String, node: Node3D, whole := false) -> void:
	things[k] = node
	bodies[k] = bounds(node)
	_parts[k] = _parts_of(node, whole)
	var own: Array = []
	Layout.mesh_boxes(node, Transform3D.IDENTITY, own)
	_blocks[k] = Layout.blocks_at({"boxes": own}, bounds_xf(node))


## Where a phone laid open lies (x, z): the whole of the first of [constant LAYOUT]'s `held` `slots` laid open as they lie - the
## base and the lid opened out past its hinge (up to 14 cm past the base), each turned as [method held_xf] lays it - and a
## centimeter round.
func held_rect() -> Rect2:
	var lid := -PHONE.z * 0.5 - PHONE.z * absf(cos(deg_to_rad(180.0 - LID_OPEN)))
	var corners: Array[Vector3] = [Vector3(-PHONE.x * 0.5, 0, PHONE.z * 0.5), Vector3(PHONE.x * 0.5, 0, PHONE.z * 0.5),
		Vector3(-PHONE.x * 0.5, 0, lid), Vector3(PHONE.x * 0.5, 0, lid)]
	var first := held_xf(0) * corners[0]
	var out := Rect2(Vector2(first.x, first.z), Vector2.ZERO)
	for k in int(held_rule()["slots"]):
		var xf := held_xf(k)
		for c in corners:
			var w := xf * c
			out = out.expand(Vector2(w.x, w.z))
	return out.grow(0.01)


# --- materials --------------------------------------------------------------------------------------------------------

## What the desk's own is made of: the cables, the arm, the chair, the heap's paper and the hollow's earth (the desk is its own
## prop's, [DispatchDesk]).
func _materials() -> void:
	_mats["beige_dark"] = _std(Color(0.62, 0.58, 0.49), 0.6)
	_mats["black"] = _std(Color(0.035, 0.035, 0.04), 0.4)
	_mats["dark"] = _std(Color(0.10, 0.10, 0.11), 0.5)
	_mats["metal"] = _std(Color(0.55, 0.56, 0.58), 0.3, 0.85)
	_mats["cable"] = _std(Color(0.08, 0.08, 0.085), 0.6)
	_mats["cable_blue"] = _std(Color(0.10, 0.28, 0.72), 0.45)
	_mats["cable_yellow"] = _std(Color(0.85, 0.70, 0.10), 0.45)
	_mats["paper"] = _std(Color(0.88, 0.87, 0.82), 0.9)
	_mats["fabric"] = _std(Color(0.10, 0.10, 0.11), 0.95)
	_mats["earth"] = _earth()


static func _std(c: Color, rough: float, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


## The hollow's earth: dark, rough, its grain from noise.
func _earth() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var n := FastNoiseLite.new()
	n.seed = _seed
	n.frequency = 0.04
	n.fractal_octaves = 5
	var tex := NoiseTexture2D.new()
	tex.noise = n
	tex.seamless = true
	tex.width = 512
	tex.height = 512
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.035, 0.028, 0.022))
	ramp.set_color(1, Color(0.13, 0.10, 0.075))
	tex.color_ramp = ramp
	m.albedo_texture = tex
	var nrm := NoiseTexture2D.new()
	nrm.noise = n
	nrm.seamless = true
	nrm.as_normal_map = true
	nrm.bump_strength = 6.0
	nrm.width = 512
	nrm.height = 512
	m.normal_enabled = true
	m.normal_texture = nrm
	m.roughness = 0.95
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(0.6, 0.6, 0.6)
	return m


# --- geometry helpers -------------------------------------------------------------------------------------------------

## A rounded box [param size] (m) with its edges rounded [param r], its middle at its origin: a cube's faces cut in a grid
## and laid on the rounded box (the point's nearest on the box shrunk by r, pushed back out by r along the way to it), as
## [Props]' block is made.
static func rbox(size: Vector3, r: float, n := 6) -> ArrayMesh:
	var h := size * 0.5
	r = minf(r, minf(h.x, minf(h.y, h.z)) * 0.98)
	var inner := h - Vector3(r, r, r)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := [[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.UP, Vector3.FORWARD],
		[Vector3.UP, Vector3.BACK, Vector3.RIGHT], [Vector3.DOWN, Vector3.FORWARD, Vector3.RIGHT],
		[Vector3.BACK, Vector3.UP, Vector3.LEFT], [Vector3.FORWARD, Vector3.UP, Vector3.RIGHT]]
	for f: Variant in faces:
		var nrm: Vector3 = f[0]
		var u: Vector3 = f[1]
		var v: Vector3 = f[2]
		var grid: Array = []
		for j in n + 1:
			var row: Array = []
			for i in n + 1:
				var a := _rb_step(float(i) / float(n), h, r, v)
				var b := _rb_step(float(j) / float(n), h, r, u)
				var q := Vector3(nrm.x * h.x, nrm.y * h.y, nrm.z * h.z) + v * a + u * b
				var c := q.clamp(-inner, inner)
				var d := q - c
				var nn := d.normalized() if d.length() > 1e-9 else nrm
				row.append([c + nn * r if d.length() > 1e-9 else q, nn, Vector2(float(i) / n, 1.0 - float(j) / n)])
			grid.append(row)
		for j in n:
			for i in n:
				var p00: Array = grid[j][i]
				var p10: Array = grid[j][i + 1]
				var p01: Array = grid[j + 1][i]
				var p11: Array = grid[j + 1][i + 1]
				# clockwise from outside: Godot's front faces
				for t: Variant in [p00, p11, p01, p00, p10, p11]:
					st.set_normal(t[1])
					st.set_uv(t[2])
					st.add_vertex(t[0])
	return st.commit()


## Where the [param k] (0-1) way across a face lands along [param axis]: crowded into the rounded edges.
static func _rb_step(k: float, h: Vector3, r: float, axis: Vector3) -> float:
	var half := absf(axis.dot(h))
	var flat := half - r
	if k < 0.2:
		return -half + r * (1.0 - cos(k / 0.2 * PI * 0.5))
	if k > 0.8:
		return half - r * (1.0 - cos((1.0 - k) / 0.2 * PI * 0.5))
	return -flat + 2.0 * flat * (k - 0.2) / 0.6


## A mesh instance of [param mesh] in [param mat] at [param at] under [param parent].
static func put(parent: Node3D, mesh: Mesh, mat: Material, at: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = at
	m.rotation_degrees = rot
	parent.add_child(m)
	return m


static func box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


static func cyl(r_top: float, r_bottom: float, h: float, sides := 24) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r_top
	c.bottom_radius = r_bottom
	c.height = h
	c.radial_segments = sides
	c.rings = 1
	return c


static func quad(size: Vector2) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = size
	return q


## A tube along [param path] (m), [param radius] round (or [param radii], one a point), [param sides] round: a cable, a
## wire, a coil.
static func tube(path: PackedVector3Array, radius: float, sides := 8, radii := PackedFloat32Array()) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := path.size()
	if n < 2:
		return st.commit()
	var rings: Array = []
	var up := Vector3.UP
	for i in n:
		var t := (path[mini(i + 1, n - 1)] - path[maxi(i - 1, 0)]).normalized()
		if absf(t.dot(up)) > 0.95:
			up = Vector3.RIGHT
		var bx := t.cross(up).normalized()
		var by := bx.cross(t).normalized()
		up = by
		var rr := radii[i] if i < radii.size() else radius
		var ring: Array = []
		for k in sides + 1:
			var a := TAU * float(k) / float(sides)
			var d := bx * cos(a) + by * sin(a)
			ring.append([path[i] + d * rr, d])
		rings.append(ring)
	for i in n - 1:
		for k in sides:
			var a: Array = rings[i][k]
			var b: Array = rings[i][k + 1]
			var c: Array = rings[i + 1][k]
			var d: Array = rings[i + 1][k + 1]
			for p: Variant in [a, d, c, a, b, d]:
				st.set_normal(p[1])
				st.add_vertex(p[0])
	var m := st.commit()
	m.set_meta(Layout.THIN, true)
	return m


## A cable's path: from [param a] to [param b], sagging [param sag] and lying on the desk where it would ([param floor_y]),
## [param n] points.
static func sag_path(a: Vector3, b: Vector3, sag: float, floor_y: float, n := 24) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in n + 1:
		var u := float(i) / float(n)
		var p := a.lerp(b, u)
		p.y -= sag * 4.0 * u * (1.0 - u)
		p.y = maxf(p.y, floor_y)
		out.append(p)
	return out


func _desk_pos(at: Vector2, up := 0.0) -> Vector3:
	return Vector3(at.x, DESK_Y + up, at.y)


# --- the room ---------------------------------------------------------------------------------------------------------

## The hollow: an earthen floor, ceiling and walls round the desk, mostly lost in the dark.
func _room() -> void:
	var earth: Material = _mats["earth"]
	var w := ROOM.x * 2.0
	var d := ROOM.z * 2.0
	put(root, box(Vector3(w, 0.1, d)), earth, Vector3(0, -0.05, -0.6))
	put(root, box(Vector3(w, 0.2, d)), earth, Vector3(0, CEILING + 0.1, -0.6))
	put(root, box(Vector3(w, CEILING, 0.3)), earth, Vector3(0, CEILING * 0.5, -0.6 - ROOM.z - 0.15))
	put(root, box(Vector3(0.3, CEILING, d)), earth, Vector3(-ROOM.x - 0.15, CEILING * 0.5, -0.6))
	put(root, box(Vector3(0.3, CEILING, d)), earth, Vector3(ROOM.x + 0.15, CEILING * 0.5, -0.6))
	put(root, box(Vector3(w, CEILING, 0.3)), earth, Vector3(0, CEILING * 0.5, -0.6 + ROOM.z + 0.15))


# --- the desk ---------------------------------------------------------------------------------------------------------

## The desk: its own prop ([DispatchDesk]) as [member desk] keeps it - unrolled, the desk the hollow has always had, its grain
## drawn from the desk's number; rolled, from its own.
func _desk() -> void:
	var own := typeof(desk.get("seed")) in [TYPE_INT, TYPE_FLOAT]
	root.add_child(DispatchDesk.build(DeskMake.values_of(desk), int(desk["seed"]) if own else _seed))


# --- the makes ----------------------------------------------------------------------------------------------------------

## Role [param role]'s make on this desk, built and rigged ([method PropMakes.made], [PropRig]): the one [member makes] chooses,
## else the role's own, drawn from the desk's number and the role's salt ([constant MAKE_SALTS]). Its node stands at the origin,
## its foot on y = 0, its front toward +z; its rods are thin ([constant Layout.THIN]). Touches no tree.
## Whether role [param role] is taken off this desk: a spare thing ([constant SPARE]) a person took off.
func aside(role: String) -> bool:
	return role in SPARE and (makes.get(role, {}) as Dictionary).get("aside") == true


func _rig(role: String) -> PropRig:
	var choice: Variant = makes.get(role, {})
	var b := PropMakes.made(role, choice if PropMakes.valid(choice) else {}, hash([_seed, String(MAKE_SALTS.get(role, role))]))
	if not (b.get("node") is Node3D):
		b = {"node": Node3D.new(), "size": AABB()}
	var rig := PropRig.new(b)
	rig.node.name = role.to_pascal_case()
	for mi in rig.node.find_children("*", "MeshInstance3D", true, false):
		if String((mi as MeshInstance3D).get_meta("shape", "")) == "tube" and (mi as MeshInstance3D).mesh != null:
			(mi as MeshInstance3D).mesh.set_meta(Layout.THIN, true)
	return rig


## Role [param role]'s make stood on the desk at [param at] (the set's space), turned [param yaw] degrees about up: in [member
## rigs] and in the set.
func _place(role: String, at: Vector3, yaw: float) -> PropRig:
	var rig := _rig(role)
	rig.node.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at)
	root.add_child(rig.node)
	rigs[role] = rig
	return rig


## Where thing [param k]'s make has point [param name] (the set's space), or [param fallback] where it names none.
func _point(k: String, name: String, fallback: Vector3) -> Vector3:
	var rig: PropRig = rigs.get(k)
	var p: Variant = rig.point(name) if rig != null else null
	return bounds_xf(rig.node) * (p as Vector3) if p is Vector3 else fallback


## The faces of thing [param k]'s make the camera reads ([constant READ]) that it has.
func _read(k: String) -> Array:
	var out: Array = []
	var rig: PropRig = rigs.get(k)
	for f: Variant in READ.get(k, []):
		if rig != null and rig.face(String(f)) != null:
			out.append(rig.face(String(f)))
	return out


## The desk's own number for [param k]'s picture ([constant MAKE_SALTS]) - what [DispatchProps] pictures it as.
static func own_seed(k: String, seed: int) -> int:
	return hash([seed, String(MAKE_SALTS.get(k, k))])


# --- the terminal -----------------------------------------------------------------------------------------------------

## The terminal's text color as [param spec] keeps it (`{seed, <its fields set>}`, [constant TERMINAL_FIELDS]): its own until set
## or rolled.
static func terminal_ink(spec: Dictionary) -> Color:
	return Color.html(String(Roll.own_or_drawn(TERMINAL_FIELDS, spec)["text"]))


## The radar's glow as [param spec] keeps it ([constant RADAR_FIELDS]).
static func radar_ink(spec: Dictionary) -> Color:
	return Color.html(String(Roll.own_or_drawn(RADAR_FIELDS, spec)["glow"]))


## The receiver's oscilloscope's color and its dial's lamp ([constant RECEIVER_FIELDS]) as [param spec] keeps them, and the dial's
## face: `{scope, dial, paper}`.
static func receiver_inks(spec: Dictionary) -> Dictionary:
	var v := Roll.own_or_drawn(RECEIVER_FIELDS, spec)
	return {"scope": Color.html(String(v["scope"])), "dial": Color.html(String(v["dial"])),
		"paper": Color.html(String(v["paper"]))}


## How much snow shows over the security monitor's picture ([constant FEED_FIELDS] `static`) as [param spec] keeps it.
static func feed_static(spec: Dictionary) -> float:
	return float(Roll.own_or_drawn(FEED_FIELDS, spec)["static"])


## How the receiver's scope draws ([constant RECEIVER_FIELDS] `trace`) as [param spec] keeps it: `figure` or `sweep`.
static func scope_trace(spec: Dictionary) -> String:
	return String(Roll.own_or_drawn(RECEIVER_FIELDS, spec)["trace"])


## [param rig]'s lights, and its parts of material [param lamp] ("" for none), made to go with [param ink] in place of [param
## own], the glass color its make was made with ([method Glass.tinted]): a screen's light and a power light take the hue
## picked.
func _tint(rig: PropRig, lamp: String, own: Color, ink: Color) -> void:
	for l: Variant in rig.lights():
		(l as Light3D).light_color = Glass.tinted((l as Light3D).light_color, own, ink)
	if lamp.is_empty():
		return
	var done := {}
	for mi in rig.node.find_children("*", "MeshInstance3D", true, false):
		var mat := (mi as MeshInstance3D).material_override as ShaderMaterial
		if mat == null or done.has(mat) or String((mi as MeshInstance3D).get_meta("material", "")) != lamp:
			continue
		done[mat] = true
		mat.set_shader_parameter("color", Glass.tinted(mat.get_shader_parameter("color"), own, ink))


## The terminal and its keyboard, their makes ([PropMakes] `terminal`, `keyboard`) standing where the desk keeps them, and the
## keyboard's coiled cable laid from the keyboard's `cable` point to the terminal's. The glass ([member terminal_screen]) is the
## format's to hand a picture; its lights and lamps take the hue of its text ([method _tint]).
func _terminal() -> void:
	var t := _place("terminal", _desk_pos(at_of("case")), 0.0)
	terminal_screen = t.face("screen")
	_tint(t, TERMINAL_LAMP, DispatchScreens.PHOSPHOR, terminal_ink(makes.get("terminal_screen", {})))
	_body("terminal", t.node)
	_faces["terminal"] = _read("terminal")
	var kb := _place("keyboard", _desk_pos(at_of("keyboard")), 0.8)
	_body("keyboard", kb.node)
	# the coiled cable: from the keyboard's back, a coil on the desk, up into the case's front
	var path := PackedVector3Array()
	var a := _point("keyboard", "cable", Vector3(0.0, DESK_Y + 0.012, at_of("keyboard").y - 0.067))
	var b := _point("terminal", "cable", Vector3(0.16, DESK_Y + 0.02, at_of("case").y + CASE.z * 0.5))
	for i in 120:
		var u := float(i) / 119.0
		var p := a.lerp(b, u)
		var ang := u * TAU * 11.0
		var coil := 0.008 * sin(u * PI)
		p += Vector3(cos(ang) * coil, sin(ang) * coil + 0.008 * sin(u * PI), 0.0)
		p.x += 0.07 * sin(u * PI)
		path.append(p)
	put(root, tube(path, 0.0022, 6), _mats["beige_dark"], Vector3.ZERO)


# --- the phones -------------------------------------------------------------------------------------------------------

## The phones' properties ([constant PHONE_FIELDS]) as kept in [param spec] (`{seed, <its fields set>}`): their own until rolled,
## then drawn by their own number.
static func phones_of(spec: Dictionary) -> Dictionary:
	return Roll.own_or_drawn(PHONE_FIELDS, spec)


## The phones, two rows of six (or as many as there are labels): each the phone's make ([PropMakes] `phone`) lying lid up, its
## name handed to its `tape` face, its `body` in a color of its own ([constant PHONE_TINT]) from the palette its properties choose
## ([method phones_of]), or all the make's own; its lid opens as the format feeds it
## (`open`). Each phone's node is posed by the format from its place in the row ([member phones]' `home`).
func _phones() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash([_seed, "phones"])
	var n := _labels.size()
	var v := phones_of(makes.get("phones", {}))
	var mixed := String(v["colors"]) == "mixed"
	var colors: Array = PHONE_PALETTES.get(String(v["palette"]), PHONE_PALETTES["office"])
	# one make built, each phone a copy of it with its own materials ([method PropRig.copy])
	var made := _rig("phone") if n > 0 else null
	for i in n:
		var row := i / int(phones_rule()["per_row"])
		var col := i % int(phones_rule()["per_row"])
		var at := _phone_spot(col, row)
		var tint: Color = colors[r.randi_range(0, colors.size() - 1)]
		var polish := 1.0 - r.randf_range(0.3, 0.55)
		var rig := made if i == n - 1 else made.copy()
		var node := rig.node
		node.name = "Phone %s" % _labels[i]
		var home := Layout.row_home(phones_rule(), at, DESK_Y, r)
		node.transform = home
		root.add_child(node)
		rig.say("tape", _labels[i])
		for mi in node.find_children("*", "MeshInstance3D", true, false) if mixed else []:
			var mat := (mi as MeshInstance3D).material_override as ShaderMaterial
			if mat != null and String((mi as MeshInstance3D).get_meta("material", "")) == PHONE_TINT:
				mat.set_shader_parameter("color", tint)
				mat.set_shader_parameter("polish", polish)
		var pad := rig.face("keypad")
		if pad != null and _tex.has("keypad"):
			pad.material_override = _keypad_mat()
		phones.append({"label": _labels[i], "node": node, "rig": rig, "inner": rig.face("inner"), "outer": rig.face("outer"),
			"tape": rig.face("tape"), "home": home})
	# the rows stand as one, so nothing is packed or grows between them; each phone is seen
	var row_box := AABB()
	_faces["phones"] = []
	for i in phones.size():
		var node: Node3D = (phones[i] as Dictionary)["node"]
		var b := bounds(node)
		row_box = b if i == 0 else row_box.merge(b)
		if (phones[i] as Dictionary)["tape"] != null:
			(_faces["phones"] as Array).append((phones[i] as Dictionary)["tape"])
	if made != null:
		made.pose(0.0, {"open": 1.0})
		var opened := Layout.gather(made.node, Transform3D.IDENTITY)
		if not opened.is_empty():
			phone_box = Layout.part_of(opened)["box"]
		made.pose(0.0, {"open": 0.0})
	if not phones.is_empty():
		bodies["phones"] = row_box
		var pts := PackedVector3Array()
		for ph: Variant in phones:
			var node: Node3D = (ph as Dictionary)["node"]
			pts.append_array(Layout.gather(node, node.transform))
		_parts["phones"] = [Layout.part_of(pts)]
		var blocks: Array = []
		for ph: Variant in phones:
			var node: Node3D = (ph as Dictionary)["node"]
			Layout.mesh_boxes(node, node.transform, blocks)
		_blocks["phones"] = blocks


## Where the phone in column [param col], row [param row] lies (x, z): the rows run from the desk's end in toward the middle.
func _phone_spot(col: int, row: int) -> Vector2:
	return Layout.row_at(phones_rule(), at_of("phones"), flip, col, row)


## [constant LAYOUT]'s `phones` row: the phones' rows ([method Layout.row_at], [method Layout.row_home]).
static func phones_rule() -> Dictionary:
	return Layout.recipe(LAYOUT)["phones"]


## [constant LAYOUT]'s `held` row: where the phones laid open lie ([method Layout.fan_at]).
static func held_rule() -> Dictionary:
	return Layout.recipe(LAYOUT)["held"]


## A phone's keypad: the face [DispatchScreens] draws once ([constant DispatchScreens.KEYPAD_SIZE]: Send, End, the twelve
## keys), lit a little as a phone's keys are.
func _keypad_mat() -> Material:
	if _mats.has("keypad"):
		return _mats["keypad"]
	var m := StandardMaterial3D.new()
	m.roughness = 0.5
	if _tex.has("keypad"):
		m.albedo_texture = _tex["keypad"]
		m.emission_enabled = true
		m.emission_texture = _tex["keypad"]
		m.emission = Color(0.18, 0.22, 0.18)
	else:
		m.albedo_color = Color(0.4, 0.42, 0.44)
	_mats["keypad"] = m
	return m


# --- the radar --------------------------------------------------------------------------------------------------------

## The radar's make ([PropMakes] `radar`) where the desk keeps it, turned to the chair: its glass ([member radar_screen]) the
## format's, its gain knob turned as the format feeds it (`gain`), and the scale printed round the knob on its `scale` face; its
## light takes the hue of its glow ([method _tint]).
func _radar() -> void:
	var t := _place("radar", desk_at("radar"), turn["radar"])
	radar_screen = t.face("scope")
	_tint(t, "", RadarPart.GLOW, radar_ink(makes.get("radar_screen", {})))
	var sf := t.face("scale")
	if sf != null and _tex.has("gain"):
		var scale := StandardMaterial3D.new()
		scale.albedo_texture = _tex["gain"]
		scale.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		scale.roughness = 0.8
		sf.material_override = scale
	_body("radar", t.node)
	_faces["radar"] = _read("radar")


## How far the radar's own gain knob is turned at [param level] (radians, counterclockwise as the chair sees it, its pointer
## straight up at 0): one at the lower left, round over the top, ten at the lower right - where the scale round it is printed.
static func gain_angle(level: float) -> float:
	var u := (level - float(RadarPart.GAIN_LEAST)) / float(RadarPart.GAIN_MOST - RadarPart.GAIN_LEAST)
	return deg_to_rad(GAIN_SWING * (0.5 - u))


# --- the receiver -----------------------------------------------------------------------------------------------------

## The receiver's dial: how much of the room's light its card takes, and how much it glows from behind - a faint warmth, its
## scale and numbers read whole at the hollow's exposure, never blown out.
const DIAL_PAPER := 0.7
const DIAL_GLOW := 0.22


## The receiver's make ([PropMakes] `receiver`): its `dial` face printed with the frequency ([DispatchScreens]' dial, lit from
## behind by a lamp of the color its properties pick, [constant RECEIVER_FIELDS]), its `meter`'s card the same paper under the
## same lamp, its needle swinging as the format feeds it (`signal`), its oscilloscope's trace ([member scope_screen]) the
## format's; and two wires run up from its `antenna` points into the dark.
func _receiver() -> void:
	var t := _place("receiver", desk_at("receiver"), turn["receiver"])
	dial = t.face("dial")
	var inks := receiver_inks(makes.get("receiver_glow", {}))
	if dial != null and _tex.has("dial"):
		dial.material_override = _dial_face(inks, _tex["dial"])
	# the needle meter's card is the dial's paper under the same lamp
	meter = t.face("meter")
	if meter != null:
		meter.material_override = _dial_face(inks, null)
	scope_screen = t.face("scope")
	for k in 2:
		var named: Variant = t.point("antenna %d" % (k + 1))
		var a0: Vector3 = named if named is Vector3 else Vector3(-0.1 + float(k) * 0.08, 0.105, -0.12)
		var p := PackedVector3Array()
		for i in 40:
			var u := float(i) / 39.0
			p.append(a0 + Vector3(0.05 * sin(u * 3.0 + float(k)), u * (CEILING - DESK_Y - 0.2), -u * 0.5 - 0.06 * sin(u * PI)))
		put(t.node, tube(p, 0.0018, 5), _mats["cable"], Vector3.ZERO)
	_body("receiver", t.node)
	_faces["receiver"] = _read("receiver")


## A card of the receiver's lit from behind ([constant RECEIVER_FIELDS]): [param inks]' `paper` under the room's light, glowing in
## its `dial` lamp; [param tex] what is printed on it (the dial's scale), or a plain card with none (the meter's).
static func _dial_face(inks: Dictionary, tex: Texture2D) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var paper: Color = inks["paper"]
	m.albedo_texture = tex
	m.albedo_color = Color(paper.r * DIAL_PAPER, paper.g * DIAL_PAPER, paper.b * DIAL_PAPER)
	m.emission_enabled = true
	m.emission_texture = tex
	m.emission = inks["dial"]
	m.emission_energy_multiplier = DIAL_GLOW
	return m


# --- the SDR screen ---------------------------------------------------------------------------------------------------

## How far the SDR's coax comes straight out of its dongle (m), how thick it is, and where it goes into the receiver: beside
## its second antenna's jack, this far toward its right (m).
const COAX_OUT := 0.012
const COAX_R := 0.0022
const COAX_JACK := 0.035


## The SDR's make ([PropMakes] `sdr`), a hobbyist's addition to the old set: a little modern screen standing on the receiver,
## on its highest part over its oscilloscope's glass ([method atop]), turned as the receiver is - its `screen` face ([member
## spectrum_screen]) the format's ([SdrWaterfall]) - and a coax from its dongle (its make's `coax` point) over the back and
## down into the receiver beside its antenna's jack. Not where a person took it off.
func _sdr() -> void:
	var rc: PropRig = rigs.get("receiver")
	if rc == null or aside("sdr"):
		return
	var rxf := bounds_xf(rc.node)
	var on := atop(rc, rc.face("scope"))
	var t := _place("sdr", rxf * (on["at"] as Vector3), turn["receiver"])
	spectrum_screen = t.face("screen")
	if spectrum_screen != null:
		# its glass over the scope's, wherever its make has it
		t.node.position -= t.node.basis * Vector3(t.face_xf("screen").origin.x, 0.0, 0.0)
	var from: Variant = t.point("coax")
	var jack: Variant = rc.point("antenna 2")
	if from is Vector3 and jack is Vector3:
		var xf := bounds_xf(t.node)
		var a: Vector3 = xf * (from as Vector3)
		var side := rxf.basis.x.normalized()
		var back := -rxf.basis.z.normalized()
		var box: AABB = on["box"]
		# out of the dongle, over the back edge of what it stands on, down the receiver's back to its jack
		var tip := rxf.affine_inverse() * a
		var edge := rxf * Vector3(tip.x + 0.01, box.end.y + COAX_R, box.position.z - 0.004)
		var into := rxf * ((jack as Vector3) + Vector3(COAX_JACK, 0.0, 0.0))
		var way := PackedVector3Array([a, a + side * COAX_OUT, a + side * (COAX_OUT + 0.008) + back * 0.02 + Vector3.DOWN * 0.012,
			edge, edge + back * 0.012 + Vector3.DOWN * 0.03, into + back * 0.012 + Vector3.UP * 0.02, into])
		var inv := xf.affine_inverse()
		var local := PackedVector3Array()
		for p in _smooth(way, 6):
			local.append(inv * p)
		put(t.node, tube(local, COAX_R, 6), _mats["cable"], Vector3.ZERO)
	_body("sdr", t.node)
	_faces["sdr"] = _read("sdr")


## Where a thing may stand on [param rig]'s make, in the make's own frame: on the highest of its meshes under the middle of its
## face [param face] (under its own middle where it has none), at that mesh's middle in depth - `{at, box}`, the box stood on in
## the make's frame. Rods and flat faces are passed over.
static func atop(rig: PropRig, face: MeshInstance3D) -> Dictionary:
	var x := _within(rig.node, face).origin.x if face != null else 0.0
	var best := {"at": Vector3.ZERO, "box": AABB()}
	var top := -INF
	for mi in rig.node.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null or m.mesh.has_meta(Layout.THIN) or Layout.lies_flat(m):
			continue
		var box := _within(rig.node, m) * m.mesh.get_aabb()
		if box.position.x <= x and x <= box.end.x and box.end.y > top:
			top = box.end.y
			best = {"at": Vector3(x, box.end.y, box.get_center().z), "box": box}
	return best


## [param n]'s transform in [param top]'s own frame (what is between them, never [param top]'s own).
static func _within(top: Node3D, n: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var p: Node = n
	while p != null and p != top and p is Node3D:
		xf = (p as Node3D).transform * xf
		p = p.get_parent()
	return xf


## [param way] through each of its points smoothly (Catmull-Rom), [param steps] points between each two.
static func _smooth(way: PackedVector3Array, steps: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	var n := way.size()
	for i in n - 1:
		var p0 := way[maxi(i - 1, 0)]
		var p1 := way[i]
		var p2 := way[i + 1]
		var p3 := way[mini(i + 2, n - 1)]
		for s in steps:
			var u := float(s) / float(steps)
			out.append(0.5 * (2.0 * p1 + (p2 - p0) * u + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * u * u
				+ (3.0 * p1 - p0 - 3.0 * p2 + p3) * u * u * u))
	out.append(way[n - 1])
	return out


# --- the printer ------------------------------------------------------------------------------------------------------

## The printer's make ([PropMakes] `printer`) at the phones' end of the desk, its back to the end; its head runs across as the
## format feeds it (`head`). Its continuous paper ([member paper], [method feed_paper]) comes up out of its `slot`, lies back on
## whatever of the make is behind the slot, hangs past the desk's end and folds panel over panel onto a knee-high heap on the
## floor ([member heap]), which stands under where it hangs.
func _printer() -> void:
	var t := _place("printer", desk_at("printer"), turn["printer"])
	var named: Variant = t.point("slot")
	var slot: Vector3 = named if named is Vector3 else Vector3(0, 0.125, -0.06)
	var xf := bounds_xf(t.node)
	var out := xf * slot
	var rule := paper_rule()
	var end := CordLay.end_of(rule, DESK_W * 0.5, out.x)
	_paper_baked = CordLay.folded(rule, t.node, slot, out.y, end, DESK_Y)
	var r := RandomNumberGenerator.new()
	r.seed = hash([_seed, "heap"])
	paper_from = snappedf(r.randf() * 2.0 * CordLay.sheet(rule).y, 0.001)
	paper = MeshInstance3D.new()
	paper.name = "Paper"
	var strip := ArrayMesh.new()
	strip.set_meta(Layout.THIN, true)
	paper.mesh = strip
	paper.position = slot
	t.node.add_child(paper)
	feed_paper(0.0)
	var made := CordLay.heap(rule, r, _mats["paper"])
	heap = made["node"]
	heap_top = made["top"]
	heap.position = CordLay.heap_at(rule, xf, slot, end)
	root.add_child(heap)
	_body("printer", t.node)
	# everywhere the paper goes as it feeds is the printer's too: over the desk a part of it (high over the desk, so a cable
	# goes under it), what hangs past the desk's end and drapes over it another, and with the heap what no root grows through
	# ([Growth])
	for pts: Variant in CordLay.swept(rule, _paper_baked, xf, slot, end):
		if (pts as PackedVector3Array).size() >= 3:
			var part := Layout.part_of(pts)
			(_parts["printer"] as Array).append(part)
			(_blocks["printer"] as Array).append(Layout.block(part["box"], Transform3D.IDENTITY))
			bodies["printer"] = (bodies["printer"] as AABB).merge(part["box"])
			clear.append(part["box"])
	clear.append(bounds(heap))


## [constant LAYOUT]'s `paper` row: the printer's paper and its heap ([CordLay], way `fold`).
static func paper_rule() -> Dictionary:
	return Layout.recipe(LAYOUT)["paper"]


## The paper with [param fed] meters of it printed since the desk was built ([Fanfold]): its strip made again where that has
## changed, each crease further along it and the panel coming down on the heap further over. Returns all of it fed, with what
## the desk began with ([member paper_from]): a picture of the paper has its perforations a panel apart from there.
## The printer's printed side dressed in [param m] (the format's picture of it, [PrinterPart]).
func wear_print(m: Material) -> void:
	paper_print = m
	if paper != null and paper.mesh != null and paper.mesh.get_surface_count() > 0:
		paper.mesh.surface_set_material(0, m)


func feed_paper(fed: float) -> float:
	var at := snappedf(paper_from + fed, 0.0002)
	if paper == null or _paper_baked.is_empty() or is_equal_approx(at, _paper_at):
		return at
	_paper_at = at
	var strip := paper.mesh as ArrayMesh
	var front: Array = Fanfold.arrays(Fanfold.profile(_paper_baked, at), CordLay.sheet(paper_rule()).x, 1.0 / paper_length())
	strip.clear_surfaces()
	strip.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, front)
	strip.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, Fanfold.turned(front))
	strip.surface_set_material(0, paper_print if paper_print != null else _mats["paper"])
	strip.surface_set_material(1, _mats["paper"])
	return at


## How much of the paper its picture shows ([constant PrinterPart.PAPER_SIZE]), from the slot back (m).
static func paper_length() -> float:
	return float(PrinterPart.PAPER_SIZE.y) / (PrinterPart.PAPER_LINE * float(PrinterPart.PAPER_FOLD)) \
		* CordLay.sheet(paper_rule()).y


# --- the small screens ------------------------------------------------------------------------------------------------

## The three screens along the desk's back, each a make ([PropMakes] `feed`, `tv` on its `tv_stand`, `satellite`) whose `screen`
## the format hands its picture, its glow on the desk fed (`glow`): the security monitor, the little television up on its stand so
## the chair sees it over the radar, and the satellite's flat monitor on its arm ([method _satellite]).
func _monitors() -> void:
	var f := _place("feed", desk_at("feed"), turn["feed"])
	screens["feed"] = {"mesh": f.face("screen"), "rig": f, "node": f.node}
	_body("feed", f.node)
	_faces["feed"] = _read("feed")
	# the little television, up on its stand so the chair sees it over the radar: the set stands as one thing
	var stand := _place("tv_stand", desk_at("tv"), turn["tv"])
	var tv := _rig("tv")
	tv.node.position = Vector3(0.0, (stand.built.get("size", AABB()) as AABB).end.y, 0.0)
	stand.node.add_child(tv.node)
	rigs["tv"] = tv
	screens["tv"] = {"mesh": tv.face("screen"), "rig": tv, "node": tv.node}
	_body("tv", stand.node)
	_faces["tv"] = _read("tv")
	_satellite()


## The satellite's flat monitor on an arm, low over the printer and the security monitor at the phones' end of the desk, held
## where [constant LAYOUT]'s `arm` row places it ([PanelArm], [member arm]) and turned to the chair.
func _satellite() -> void:
	var panel := _rig("satellite")
	var pb: AABB = panel.built.get("size", AABB())
	var panel_size := pb.size if pb.has_volume() else SAT_PANEL
	var glass := panel.face_size("screen") if panel.face("screen") != null else SAT_GLASS
	arm = PanelArm.new(Layout.recipe(LAYOUT)["arm"], {"w": DESK_W, "far": FAR, "y": DESK_Y}, panel_size, glass,
		{"bodies": bodies, "parts": _parts, "blocks": _blocks}, EYE)
	var r := RandomNumberGenerator.new()
	r.seed = hash([_seed, "satellite arm"])
	var held := arm.place(-flip, r, float(Layout.recipe(LAYOUT)["stand"]["jitter_turn"]), _sights(), _glass_eye, spot_of("home"))
	var best_xf: Transform3D = held["xf"]
	var best_clamp: Vector2 = held["clamp"]
	at["satellite"] = best_clamp
	var s := Node3D.new()
	s.name = "Satellite"
	root.add_child(s)
	# the panel's make held by its middle where the arm holds it
	panel.node.transform = best_xf * Transform3D(Basis.IDENTITY, -(panel.built.get("size", AABB()) as AABB).get_center())
	s.add_child(panel.node)
	rigs["satellite"] = panel
	_arm(s, arm.fold(best_xf, best_clamp), best_clamp, best_xf)
	screens["satellite"] = {"mesh": panel.face("screen"), "rig": panel, "node": panel.node}
	_body("satellite", s)
	_faces["satellite"] = _read("satellite")


## The arm under [param parent], its [param joints] ([method PanelArm.fold]) from its clamp at [param clamp] to the panel standing
## as [param xf]: the clamp gripping the desk's back edge (a block on its top, a jaw under it, a plate down its back), the
## post, a beam to the elbow with a gas spring under it, a lighter beam on to the head, and the head's knuckle and link into
## the plate behind the panel.
func _arm(parent: Node3D, joints: Array, clamp: Vector2, xf: Transform3D) -> void:
	var black: Material = _mats["black"]
	var metal: Material = _mats["metal"]
	var foot := _desk_pos(clamp)
	put(parent, box(Vector3(0.06, 0.03, 0.07)), black, foot + Vector3(0, 0.015, 0))
	put(parent, box(Vector3(0.06, 0.012, 0.07)), black, foot + Vector3(0, -0.051, 0))
	put(parent, box(Vector3(0.06, 0.07, 0.012)), black, Vector3(foot.x, DESK_Y - 0.018, FAR - 0.006))
	put(parent, cyl(0.008, 0.008, 0.03, 10), metal, foot + Vector3(0, -0.07, 0))
	if joints.is_empty():
		return
	var top: Vector3 = joints[0]
	var elbow: Vector3 = joints[1]
	var head: Vector3 = joints[2]
	put(parent, cyl(0.017, 0.017, top.y - DESK_Y - 0.03, 16), metal, Vector3(foot.x, (top.y + DESK_Y + 0.03) * 0.5, foot.z))
	put(parent, cyl(0.022, 0.022, 0.03, 16), black, top)
	_rod(parent, top, elbow, black, Vector2(0.034, 0.026))
	_rod(parent, top.lerp(elbow, 0.15) + Vector3(0, -0.02, 0), top.lerp(elbow, 0.8) + Vector3(0, -0.02, 0), metal,
		Vector2(0.01, 0.01))
	put(parent, cyl(0.022, 0.022, 0.045, 16), black, elbow)
	_rod(parent, elbow, head, black, Vector2(0.028, 0.022))
	put(parent, cyl(0.016, 0.016, 0.04, 12), black, head)
	_rod(parent, head, xf * Vector3(0, 0, -arm.panel.z * 0.5 - 0.01), metal, Vector2(0.018, 0.018))


## A beam from [param a] to [param b] under [param parent], [param size] across and high: one of the arm's segments.
func _rod(parent: Node3D, a: Vector3, b: Vector3, mat: Material, size: Vector2) -> void:
	var len := a.distance_to(b)
	if len < 0.001:
		return
	var m := put(parent, rbox(Vector3(size.x, size.y, len), minf(size.x, size.y) * 0.3), mat, (a + b) * 0.5)
	m.basis = Basis.looking_at(b - a, Vector3.UP if absf((b - a).normalized().y) < 0.95 else Vector3.BACK)


## Where the camera leans to look at a screen whose glass is at [param c], facing [param nrm]: before it and a little above,
## never further from the chair than a lean takes it.
static func _glass_eye(c: Vector3, nrm: Vector3) -> Vector3:
	var sr: Dictionary = spots_rule()["screen"]
	var e := c + nrm * float(sr["before"]) + Vector3(0, float(sr["up"]), 0) + (EYE - c).normalized() * float(sr["back"])
	return EYE + (e - EYE).limit_length(float(sr["lean"]))


# --- the switch, and the things ---------------------------------------------------------------------------------------

## The things at the desk's back, standing before the small things are packed round them: the lamp's make ([PropMakes] `lamp`)
## on the phones' side, its `base` where the desk keeps it and its neck bowing over toward the keyboard (mirrored on a desk drawn
## the other way round, its light ([member lamp]) aimed as it was made), lit as the format feeds it (`lit`); and the patch panel
## with its blue and yellow cables.
func _things_back() -> void:
	var lp := at_of("lamp")
	var lt := _rig("lamp")
	var mirror := Basis.from_scale(Vector3(flip, 1.0, 1.0))
	var basis := Basis(Vector3.UP, deg_to_rad(turn["lamp"])) * mirror
	var base: Variant = lt.point("base")
	lt.node.transform = Transform3D(basis, _desk_pos(lp) - basis * (base as Vector3 if base is Vector3 else Vector3.ZERO))
	root.add_child(lt.node)
	rigs["lamp"] = lt
	lamp = lt.light("lamp")
	# a light under a mirrored node is set square in the set, aimed where the mirrored make aims it
	if flip < 0.0:
		for l: Variant in lt.lights():
			var ln := l as Light3D
			var w := bounds_xf(ln)
			var aim := (w.basis * Vector3.FORWARD).normalized()
			ln.get_parent().remove_child(ln)
			root.add_child(ln)
			ln.transform = Transform3D(Basis.looking_at(aim, Vector3.UP if absf(aim.dot(Vector3.UP)) < 0.98 else Vector3.BACK),
				w.origin)
	_body("lamp", lt.node)
	var pa := at_of("patch")
	var pp := _desk_pos(pa)
	var panel := put(root, box(Vector3(0.44, 0.045, 0.05)), _mats["black"], pp + Vector3(0, 0.0225, 0))
	_body("patch", panel)


## The patch panel's cables, laid by [constant LAYOUT]'s `cables` row ([CordLay]): each from one of its sockets round
## everything standing on the desk, draped over the roots lying in its way and those beside the desk ([param lying], [param
## hanging]: [method Growth.over], [method Growth.off_surfaces]), to a thing of the row's `to` or over the desk's far
## edge. Laid again whenever the roots are known.
func lay_cables(lying: Array = [], hanging: Array = []) -> void:
	for n: Variant in _cable_nodes:
		if is_instance_valid(n):
			(n as Node).free()
	_cable_nodes = []
	cable_paths = []
	if not things.has("patch"):
		return
	var r := RandomNumberGenerator.new()
	r.seed = hash([_seed, "patch"])
	var row := cables_rule()
	var stands := {String(row["from"]["thing"]): {"at": _desk_pos(at_of(String(row["from"]["thing"]))), "faces": Vector3.BACK}}
	for k: Variant in row["to"]:
		var rig: PropRig = rigs.get(k)
		stands[String(k)] = {"at": Vector3.ZERO, "faces": rig.node.transform.basis.z if rig != null else Vector3.BACK}
	var lay := CordLay.new({"surface": {"w": DESK_W, "far": FAR, "near": NEAR, "y": DESK_Y}, "parts": _parts, "clear": clear,
		"over": lying + hanging, "stands": stands, "eye": EYE})
	cable_paths = lay.laid(row, r)
	for k in cable_paths.size():
		var mat: Material = _mats["cable_blue"] if k % 2 == 0 else _mats["cable_yellow"]
		_cable_nodes.append(put(root, tube(cable_paths[k], float(cables_rule()["radius"]), 6), mat, Vector3.ZERO))


## [constant LAYOUT]'s `cables` row: the patch panel's sockets (`from`), the things they run to (`to`), how thick a cable is
## (`radius`).
static func cables_rule() -> Dictionary:
	return Layout.recipe(LAYOUT)["cables"]


## The small things, each a make ([PropMakes]) built at the origin and then packed ([method _pack]): the handbook, the mug
## ([member mug], the format's to lift), the switch (thrown as the format feeds it, `side`), a pencil cup, a rubber stamp and its
## pad, the GPS tracker blinking by itself, the chart taped down (its `chart` face printed with the council's hours); the tablet
## and the flip clock where the script uses them. Then what lies by them: a ring of dried coffee beside the mug's foot ([method
## _coffee_ring]) and the switch's wire back into the terminal.
func _things() -> void:
	var made := {}
	for k: Variant in ["handbook", "switch", "stamp", "tracker", "chart"]:
		if aside(k):
			continue
		var rig := _rig(k)
		rigs[k] = rig
		made[k] = rig.node
		_faces[k] = _read(k)
	var cf: MeshInstance3D = (rigs["chart"] as PropRig).face("chart") if rigs.has("chart") else null
	if cf != null and _tex.has("chart"):
		var cm := StandardMaterial3D.new()
		cm.albedo_texture = _tex["chart"]
		cm.roughness = 0.9
		cf.material_override = cm
	mug = Node3D.new()
	mug.name = "Mug"
	var mr := _rig("mug")
	rigs["mug"] = mr
	mug.add_child(mr.node)
	var mug_rad := maxf((mr.built["size"] as AABB).size.z * 0.5, 0.01) if mr.built.get("size") is AABB else 0.04
	mug_radius = mug_rad
	made["mug"] = mug
	_faces["mug"] = [mug]
	if not aside("pencil_cup"):
		var cup := _rig("pencil_cup")
		rigs["pencil_cup"] = cup
		cup.node.name = "PencilCup"
		made["cup"] = cup.node
	if _wants.has("tablet"):
		var tb := _rig("tablet")
		rigs["tablet"] = tb
		tablet = tb.node
		tablet_screen = tb.face("screen")
		made["tablet"] = tablet
	if _wants.has("clock"):
		var cl := _rig("clock")
		rigs["clock"] = cl
		clock_face = cl.face("cards")
		if clock_face != null:
			clock_face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		made["clock"] = cl.node
		_faces["clock"] = _read("clock")
	_pack(made)
	# a spare thing left off a desk with no room for it plays nothing
	if not at.has("cup"):
		rigs.erase("pencil_cup")
	for k: Variant in ["handbook", "switch", "stamp", "tracker", "chart"]:
		if not at.has(k):
			rigs.erase(k)
	mug_home = mug.transform
	if tablet != null:
		tablet_home = tablet.transform
		var own := Layout.gather(tablet, Transform3D.IDENTITY)
		if not own.is_empty():
			tablet_box = Layout.part_of(own)["box"]
	# the ring of dried coffee: a thin, uneven, dull ring where a mug's foot dried on the lacquer, and an older arc beside
	# it - opaque and matte, lit and shadowed as the desk is (a translucent disc catches none of the lamp's light and
	# reads as glass) - a little off the mug's foot, so it shows beside it
	var mp := at_of("mug")
	var off := Vector2.from_angle(float(hash([_seed, "ring"]) % 628) / 100.0) * 0.014
	var ring := MeshInstance3D.new()
	ring.name = "CoffeeRing"
	ring.mesh = _coffee_ring(hash([_seed, "ring shape"]))
	ring.material_override = _std(Color(0.30, 0.20, 0.13), 0.95)
	ring.position = _desk_pos(mp + off, 0.0004)
	ring.scale = Vector3.ONE * (mug_rad / 0.0375)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ring)
	if not at.has("switch"):
		return
	var sw := at_of("switch")
	var side := "wire right" if sw.x > 0.0 else "wire left"
	var from := _point("switch", "wire", Vector3(sw.x - 0.02 * signf(sw.x), DESK_Y + 0.02, sw.y - 0.03))
	var into := _point("terminal", side,
		Vector3(at_of("case").x + 0.18 * signf(sw.x), DESK_Y + 0.05, at_of("case").y - CASE.z * 0.5 + 0.02))
	put(root, tube(sag_path(from, into, 0.06, DESK_Y + 0.003, 30), 0.0025), _mats["cable"], Vector3.ZERO)


## The old coffee ring's shape, flat on the desk: a thin rim round where a mug stood - wider and narrower by turns, a gap
## where it dried away - and the arc of an older one a little off it, from [param seed].
static func _coffee_ring(seed: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var r := RandomNumberGenerator.new()
	r.seed = seed
	var gap_at := r.randf() * TAU
	var arcs := [[Vector2.ZERO, 0.0375, 0.0, TAU, 1.0],
		[Vector2(r.randf_range(-0.014, 0.014), r.randf_range(-0.014, 0.014)), 0.0365,
		r.randf() * TAU, r.randf_range(1.6, 2.6), 0.6]]
	var ph := r.randf() * TAU
	for arc: Variant in arcs:
		var c: Vector2 = arc[0]
		var rad := float(arc[1])
		var a0 := float(arc[2])
		var span := float(arc[3])
		var weight := float(arc[4])
		var n := int(96.0 * span / TAU)
		for i in n:
			var t0 := a0 + span * float(i) / float(n)
			var t1 := a0 + span * float(i + 1) / float(n)
			var gone := false
			if weight >= 1.0:
				gone = absf(angle_difference(t0, gap_at)) < 0.25
			if gone:
				continue
			var w0 := _rim_width(t0, ph, weight)
			var w1 := _rim_width(t1, ph, weight)
			var ri0 := rad + 0.0012 * sin(t0 * 3.0 + ph)
			var ri1 := rad + 0.0012 * sin(t1 * 3.0 + ph)
			var p := [Vector2.from_angle(t0) * ri0 + c, Vector2.from_angle(t0) * (ri0 + w0) + c,
				Vector2.from_angle(t1) * ri1 + c, Vector2.from_angle(t1) * (ri1 + w1) + c]
			# wound clockwise from above (Godot's front)
			for k: Variant in [0, 2, 1, 1, 2, 3]:
				var q: Vector2 = p[k]
				st.add_vertex(Vector3(q.x, 0.0, q.y))
	return st.commit()


## How wide the rim is at angle [param t] (m): thin, swelling and thinning round the ring, an older one thinner.
static func _rim_width(t: float, ph: float, weight: float) -> float:
	var w := 0.0022 + 0.0016 * (0.5 + 0.5 * sin(t * 2.0 + ph * 0.7)) + 0.0006 * sin(t * 7.0 + ph)
	if weight < 1.0:
		w *= weight * (0.5 + 0.5 * sin(t * 1.3 + ph))
	return maxf(w, 0.0004)


## The chair the viewer sits in: an empty office chair, seen only from behind it (the live picture on the television).
func _chair() -> void:
	chair = Node3D.new()
	chair.name = "Chair"
	chair.position = Vector3(EYE.x, 0.0, EYE.z + 0.08)
	root.add_child(chair)
	var fab: Material = _mats["fabric"]
	put(chair, rbox(Vector3(0.50, 0.08, 0.48), 0.03), fab, Vector3(0, 0.47, 0))
	put(chair, rbox(Vector3(0.48, 0.55, 0.07), 0.03), fab, Vector3(0, 0.82, 0.25), Vector3(-8, 0, 0))
	put(chair, cyl(0.025, 0.025, 0.36, 12), _mats["metal"], Vector3(0, 0.25, 0))
	for k in 5:
		var a := TAU * float(k) / 5.0
		put(chair, box(Vector3(0.03, 0.03, 0.30)), _mats["dark"], Vector3(sin(a) * 0.15, 0.06, cos(a) * 0.15),
			Vector3(0, rad_to_deg(a), 0))
	for side: Variant in [-1.0, 1.0]:
		put(chair, box(Vector3(0.04, 0.03, 0.30)), _mats["dark"], Vector3(side * 0.26, 0.66, 0.02))
		put(chair, box(Vector3(0.025, 0.18, 0.025)), _mats["dark"], Vector3(side * 0.26, 0.56, 0.06))


# --- the tablet held --------------------------------------------------------------------------------------------------

## The tablet held to be read: low over the desk's near edge, its screen tipped toward the chair ([method tablet_rule]'s `held`,
## `tilt`).
func tablet_held_xf() -> Transform3D:
	var rule := tablet_rule()
	var at := Vector3(rule["held"][0], rule["held"][1], rule["held"][2])
	return Transform3D(Basis(Vector3.RIGHT, deg_to_rad(float(rule["tilt"]))), Vector3(at.x, DESK_Y + at.y, at.z))



# --- what is held in the camera's frame -------------------------------------------------------------------------------

## Whether a box [param body] (its own space) placed at [param xf] keeps [param gap] from the surface of everything standing on
## the desk but the phones ([member _solid]) and stays over the desk's top - a phone held in the camera's frame, which floats
## wherever the camera has come to.
func held_clear(body: AABB, xf: Transform3D, gap: float) -> bool:
	var grown := body.grow(gap)
	var world := xf * grown
	if world.position.y < DESK_Y:
		return false
	var inv := xf.affine_inverse()
	var c0 := Vector3i((world.position / SOLID_CELL).floor())
	var c1 := Vector3i((world.end / SOLID_CELL).floor())
	for x in range(c0.x, c1.x + 1):
		for y in range(c0.y, c1.y + 1):
			for z in range(c0.z, c1.z + 1):
				var pts: Variant = _solid.get(Vector3i(x, y, z))
				if pts == null:
					continue
				for p: Variant in (pts as Array):
					if grown.has_point(inv * (p as Vector3)):
						return false
	return true


## Every mesh's surface under [param n] over the desk's top, placed by [param xf], as points about [constant SOLID_STEP] apart
## kept by the cube they fall in ([member _solid]): each triangle in rows across it from its longest edge to the corner facing it,
## each point the middle of its stretch of its row (no edge twice), a triangle smaller than that its middle.
func _solid_of(n: Node3D, xf: Transform3D) -> void:
	var mi := n as MeshInstance3D
	if mi != null and mi.mesh != null and mi.visible:
		var f := xf * MeshFaces.of(mi.mesh)
		for t in range(0, f.size() - 2, 3):
			var c := PackedVector3Array([f[t], f[t + 1], f[t + 2]])
			if maxf(c[0].y, maxf(c[1].y, c[2].y)) < DESK_Y:
				continue
			var e := 0
			for i: Variant in [1, 2]:
				if (c[(i + 1) % 3] - c[i]).length() > (c[(e + 1) % 3] - c[e]).length():
					e = i
			var p0: Vector3 = c[e]
			var p1: Vector3 = c[(e + 1) % 3]
			var apex: Vector3 = c[(e + 2) % 3]
			var base := p1 - p0
			var tall := (apex - p0).cross(base).length() / maxf(base.length(), 1e-6)
			if base.length() < SOLID_STEP:
				_solid_add((p0 + p1 + apex) / 3.0)
				continue
			var rows := maxi(1, ceili(tall / SOLID_STEP))
			for r in rows:
				var s := (float(r) + 0.5) / float(rows)
				var q0 := p0.lerp(apex, s)
				var q1 := p1.lerp(apex, s)
				var k := maxi(1, ceili(q0.distance_to(q1) / SOLID_STEP))
				for i in k:
					_solid_add(q0.lerp(q1, (float(i) + 0.5) / float(k)))
	for c in n.get_children():
		var c3 := c as Node3D
		if c3 != null and c3.visible:
			_solid_of(c3, xf * c3.transform)


## A point of a surface kept by its cube ([member _solid]), unless it is under the desk's top.
func _solid_add(p: Vector3) -> void:
	if p.y < DESK_Y:
		return
	var cell := Vector3i((p / SOLID_CELL).floor())
	if not _solid.has(cell):
		_solid[cell] = []
	(_solid[cell] as Array).append(p)


# --- where the camera looks -------------------------------------------------------------------------------------------

## Whether a slab ([param body], its box in its own space) carried from where it lies ([param lies]) through [param way] (where
## it is at each step, the set's space) keeps [param gap] over everything standing on the desk under it but what [param skip]
## names, and never dips into the desk's top - by each thing's own outline, as the desk is packed, so what it passes beside is
## not in its way. A part that reaches over where it lies (it lies tucked under it) is let off, none of what it must clear, as no
## height would clear it - unless [param let_off] is false: then it is cleared too (a way that slides it out from under first).
func slab_clear(body: AABB, lies: Transform3D, way: Array, gap: float, skip: Array, let_off := true) -> bool:
	var rest: PackedVector2Array = _slab_at(body, lies)["outline"]
	var stands := {}
	for k: Variant in _parts:
		if not k in skip:
			stands[k] = (_parts[k] as Array).filter(func(part: Dictionary) -> bool: return not let_off or not Layout.meets(rest, -INF, INF, [part]))
	for step: Variant in way:
		var at := _slab_at(body, step)
		var box: AABB = at["box"]
		if box.position.y < DESK_Y - 0.001:
			return false
		for k: Variant in stands:
			if bodies.has(k) and not (bodies[k] as AABB).grow(gap).intersects(box):
				continue
			if Layout.meets(at["outline"], box.position.y - gap, box.end.y, stands[k]):
				return false
	return true


## A slab ([param body], its box in its own space) at [param xf]: its outline from above, how high it reaches, its box
## ([method Layout.part_of]).
static func _slab_at(body: AABB, xf: Transform3D) -> Dictionary:
	var pts := PackedVector3Array()
	for c in 8:
		pts.append(xf * body.get_endpoint(c))
	return Layout.part_of(pts)


## Whether a thing [param radius] round and [param tall] high carried along [param way] (its foot at each point, the set's space)
## keeps [param gap] over everything standing on the desk under it but what [param skip] names - never through any part it passes.
func way_clear(way: PackedVector3Array, radius: float, tall: float, gap: float, skip: Array) -> bool:
	for p in way:
		for k: Variant in _parts:
			if k in skip:
				continue
			for part: Variant in _parts[k]:
				var b: AABB = (part as Dictionary)["box"]
				if p.y >= b.end.y + gap or p.y + tall <= b.position.y:
					continue
				if Rect2(b.position.x, b.position.z, b.size.x, b.size.z).grow(radius).has_point(Vector2(p.x, p.z)):
					return false
	return true


## How tall the mug is (m): its own make's height.
func mug_tall() -> float:
	var rig: PropRig = rigs.get("mug")
	return (rig.built["size"] as AABB).size.y if rig != null and rig.built.get("size") is AABB else 0.1


## The whole desk from the chair (the `home` spot): the same on every desk, so it can be asked before one is built.
static func home_spot() -> Dictionary:
	var h: Dictionary = spots_rule()["home"]
	return {"aim": _at(h["aim"], 0.0, DESK_Y, 0.0), "eye": EYE, "fov": float(h["fov"])}


## How the camera frames each spot, [constant LAYOUT]'s `spots` row: for each, its `fov` (degrees, vertical) and its offsets -
## `aim` from what it looks at, `eye` from the chair's (its x mirrored with the desk, or with the side the thing stands for the
## small things), and what its rule reads besides ([method spot_of]).
static func spots_rule() -> Dictionary:
	return Layout.recipe(LAYOUT)["spots"]


## Offset [param a] (`[x, y, z]`, its x times [param mx]) from (`x`, `y`, `z`), summed as the numbers they are before it is a
## point.
static func _at(a: Array, x: float, y: float, z: float, mx := 1.0) -> Vector3:
	return Vector3(x + float(a[0]) * mx, y + float(a[1]), z + float(a[2]))


## The spot the camera turns to for [param k] ([constant SPOTS]; {} where this desk has none): what it aims
## at, where the eye is (the chair's, leaned toward it), and how wide the lens is (degrees, vertical), by [method spots_rule].
## Read from where things stand now, so the packer asks it of a place it tries ([method _misfit]).
func spot_of(k: String) -> Dictionary:
	var y := DESK_Y
	var rule: Dictionary = spots_rule()
	match k:
		"home":
			return home_spot()
		"terminal":
			# square on its glass, wherever its make has it
			var sr: Dictionary = rule["terminal"]
			var glass := bounds_xf(terminal_screen).origin if terminal_screen != null \
				else _at(sr["glass"], 0.0, y, at_of("case").y)
			return {"aim": glass, "eye": Vector3(glass.x, glass.y + float(sr["eye_up"]), float(sr["eye_z"])),
				"fov": float(sr["fov"])}
		"keyboard":
			var sr: Dictionary = rule["keyboard"]
			return {"aim": _at(sr["aim"], 0.0, y, at_of("keyboard").y), "eye": EYE + _at(sr["eye"], 0.0, 0.0, 0.0),
				"fov": float(sr["fov"])}
		"phones":
			var sr: Dictionary = rule["phones"]
			var ph := (_phone_spot(0, 0) + _phone_spot(int(phones_rule()["per_row"]) - 1, 1)) * 0.5
			return {"aim": _at(sr["aim"], ph.x, y, 0.0), "eye": EYE + _at(sr["eye"], 0.0, 0.0, 0.0, flip),
				"fov": float(sr["fov"])}
		"radar":
			# a little under its glass, wherever its make has it: the scope and the knobs under it, the gain's scale whole
			var sr: Dictionary = rule["radar"]
			var ra := at_of("radar")
			var scope := bounds_xf(radar_screen).origin if radar_screen != null else _at(sr["glass"], ra.x, y, ra.y, flip)
			return {"aim": scope - Vector3(0.0, float(sr["low"]), 0.0), "eye": EYE + _at(sr["eye"], 0.0, 0.0, 0.0, flip),
				"fov": float(sr["fov"])}
		"receiver", "sdr":
			# a little higher where the SDR screen stands on it, so the two screens are seen one over the other
			var sr: Dictionary = rule["receiver"]
			var rc := at_of("receiver")
			var a: Array = (sr["aim"] as Array).duplicate()
			if spectrum_screen != null:
				a[1] = float(sr["sdr_up"])
			return {"aim": _at(a, rc.x, y, rc.y, flip), "eye": EYE + _at(sr["eye"], 0.0, 0.0, 0.0, flip), "fov": float(sr["fov"])}
		"printer":
			var sr: Dictionary = rule["printer"]
			var pr := at_of("printer")
			return {"aim": _at(sr["aim"], pr.x, y, pr.y, flip), "eye": EYE + _at(sr["eye"], 0.0, 0.0, 0.0, flip),
				"fov": float(sr["fov"])}
		"chart":
			return _chart_spot()
		"handbook", "switch", "mug":
			if not at.has(k):
				return {}
			var sr: Dictionary = rule[k]
			var p := at_of(k)
			var side := signf(p.x) if absf(p.x) > 0.05 else 1.0
			return {"aim": _at(sr["aim"], p.x, y, p.y), "eye": EYE + _at(sr["eye"], 0.0, 0.0, 0.0, side), "fov": float(sr["fov"])}
		"clock":
			if clock_face == null:
				return {}
			# close on its cards from the chair's own line to it, so what the chair sees past, this sees past
			var sr: Dictionary = rule["clock"]
			var c := bounds(clock_face).get_center()
			return {"aim": c, "eye": EYE.lerp(c, float(sr["toward"])) + _at(sr["eye"], 0.0, 0.0, 0.0), "fov": float(sr["fov"])}
		"tablet":
			if tablet == null:
				return {}
			# down into the tablet held low over the desk, its screen filling most of the picture
			var sr: Dictionary = rule["tablet"]
			var c := tablet_held_xf().origin
			return {"aim": c + _at(sr["aim"], 0.0, 0.0, 0.0), "eye": EYE + _at(sr["eye"], 0.0, 0.0, 0.0), "fov": float(sr["fov"])}
		"feed", "satellite", "tv":
			if not screens.has(k) or (screens[k] as Dictionary)["mesh"] == null:
				return {}
			var xf := bounds_xf((screens[k] as Dictionary)["mesh"])
			return {"aim": xf.origin, "eye": _glass_eye(xf.origin, (xf.basis * Vector3.BACK).normalized()),
				"fov": float(rule["screen"]["fov"])}
	return {}


## Over the chart, square on it: the eye on the sheet's own line from its foot to its head, leaned back from its middle
## and looking down at it steeply, so its rows lie level in the picture and it fills most of it - wherever and however
## it was taped down ([method spots_rule]'s `chart`: the eye's distance from the sheet's middle (m), how steeply it looks down
## (degrees from level), its lens). {} where this desk has none.
func _chart_spot() -> Dictionary:
	if not at.has("chart"):
		return {}
	var sr: Dictionary = spots_rule()["chart"]
	var faces: Array = _faces.get("chart", [])
	var mid := desk_at("chart")
	var head := Basis(Vector3.UP, deg_to_rad(float(turn.get("chart", 0.0)))) * Vector3.FORWARD
	if not faces.is_empty():
		var xf := bounds_xf(faces[0])
		mid = xf.origin
		head = xf.basis.y
	head = Vector3(head.x, 0.0, head.z).normalized()
	var down := deg_to_rad(float(sr["down"]))
	var away := float(sr["away"])
	return {"aim": mid, "eye": mid - head * away * cos(down) + Vector3.UP * away * sin(down), "fov": float(sr["fov"])}


## Where phone [param i] is in its row (world).
## A spot close on phone [param label] in its row, the lens [param fov] wide; on its lid's little screen for a text ([param lid]);
## the phones' row where no phone is so labeled.
func phone_spot(label: String, fov: float, lid := false) -> Dictionary:
	var i := _labels.find(label)
	if i < 0 or i >= phones.size():
		return spots.get("phones", spots.get("home", {}))
	var home := phone_home(i)
	var aim := home.origin + Vector3(0, PHONE.y, 0.02 if lid else 0.0)
	var eye := EYE + (aim - EYE).normalized() * (0.30 if lid else 0.18)
	return {"aim": aim, "eye": eye, "fov": fov}


## Where the thing playing [param role] stands on the desk (where it is heard from, [method Format.where]): a phone (`phone
## LABEL`) at its home in its row, anything else at its place on the desk.
func stands_at(role: String) -> Vector3:
	if role.begins_with("phone "):
		var li := _labels.find(role.trim_prefix("phone "))
		return phone_home(li).origin if li >= 0 and li < phones.size() else Vector3.ZERO
	return desk_at(role)


func phone_home(i: int) -> Transform3D:
	return (phones[i] as Dictionary)["home"]


## Where a phone laid open on the desk lies, the [param k]th laid down: on the phones' side, in toward the middle one after
## another, its keypad toward the chair and its screen beyond - turned to face the chair, each a few degrees off the last so they
## lie as a hand drops them ([method Layout.fan_at], [constant LAYOUT]'s `held`).
func held_xf(k: int) -> Transform3D:
	return Layout.fan_at(held_rule(), at_of("held"), flip, k, Vector2(EYE.x, EYE.z), DESK_Y)


# --- the tablet's ways and a phone held before the eye ---------------------------------------------------------------

## [constant LAYOUT]'s `tablet` row: where the tablet is held and the numbers of its ways ([CarryWays]) - `held` (x, height
## above the desk, z) and `tilt`, how high it is carried (`over`: least, most), how far it is drawn toward the chair past the
## hand, its slide out from under a lip (`slide_step`, `slide_most`, `slide_more`, `slide` its least time) and the `gap` it keeps.
static func tablet_rule() -> Dictionary:
	return Layout.recipe(LAYOUT)["tablet"]


## The tablet row's number [param k].
static func _tablet(k: String) -> float:
	return float(tablet_rule()[k])


## The tablet row's pair [param k] as a vector.
static func _tablet_pair(k: String) -> Vector2:
	return Vector2(tablet_rule()[k][0], tablet_rule()[k][1])


## How the tablet is carried from where it is slid out to on [param set]'s desk ([param drawn]; [method tablet_drawn] where none
## is given) to the hand: what its way bends by, as high as it is carried ([method CarryWays.carry]'s `by`). It keeps the row's
## `gap` over what stands under it, by each thing's own outline, so it is never lifted over what it only passes beside
## ([method DispatchSet.slab_clear]): the straightest of [method CarryWays.vias] that clears no higher than the hand holds it, as
## low as it does; else the lowest that clears, by any of them; at the row's `over` at most and straight where nothing does.
static func tablet_route(set: DispatchSet, drawn: Variant = null) -> Vector3:
	if set.tablet == null:
		return Vector3.ZERO
	var home: Transform3D = drawn if drawn is Transform3D else tablet_drawn(set)
	var held := set.tablet_held_xf()
	return CarryWays.route(home, held, CarryWays.vias(home.origin, held.origin, _tablet("draw")), _tablet_pair("over"),
		func(via: Vector3, over: float) -> bool:
			return set.slab_clear(set.tablet_box, home, tablet_way(home, held, Vector3(via.x, home.origin.y + over, via.z)),
				_tablet("gap"), ["tablet"]))


## Where the tablet on [param set]'s desk is slid out to along it before it is lifted: where it lies, unless something reaches
## over it there (a lip it lies tucked under) - then the least way out along the desk (`slide_step` at a time, at
## most `slide_most`) from which it rises to the hand's height clear of everything, sliding clear of what stands
## beside it, and `slide_more` further where that is clear too: toward the hand first, then toward the chair, then
## either way across. Where it lies when none is clear.
static func tablet_drawn(set: DispatchSet) -> Transform3D:
	var home := set.tablet_home
	if set.tablet == null:
		return home
	return CarryWays.drawn(home, set.tablet_held_xf(), func(at: Transform3D) -> bool: return _rises_clear(set, at),
		func(from: Transform3D, out: Transform3D) -> bool: return _slides_clear(set, from, out), _tablet("slide_step"),
		_tablet("slide_most"), _tablet("slide_more"))


## Whether the tablet lying at [param at] on [param set]'s desk rises straight up to the hand's height clear of everything, what
## reaches over it counted ([method DispatchSet.slab_clear]).
static func _rises_clear(set: DispatchSet, at: Transform3D) -> bool:
	return set.slab_clear(set.tablet_box, at, CarryWays.rise(at, set.tablet_held_xf().origin.y - at.origin.y), _tablet("gap"),
		["tablet"], false)


## Whether the tablet slid along [param set]'s desk from [param home] to [param out] keeps clear of what stands beside it (what it
## lies tucked under is over it, none of its way).
static func _slides_clear(set: DispatchSet, home: Transform3D, out: Transform3D) -> bool:
	return set.slab_clear(set.tablet_box, home, CarryWays.slide(home, out), _tablet("gap"), ["tablet"])


## How long the tablet's way on [param set]'s desk takes (s): `(slide, carry)` - its slide out to [param drawn] (none where it is
## not slid; at least the row's `slide`), and the least its carry by [param route] takes at the show audit's pace ([method
## ShowAudit.least_secs]).
static func tablet_secs(set: DispatchSet, drawn: Transform3D, route: Vector3) -> Vector2:
	if set.tablet == null:
		return Vector2.ZERO
	var home := set.tablet_home
	var held := set.tablet_held_xf()
	var mid := set.tablet_box.get_center()
	var slide := 0.0
	if not drawn.origin.is_equal_approx(home.origin):
		slide = maxf(_tablet("slide"), ShowAudit.least_secs(CarryWays.rate(func(u: float) -> Vector3: return home.interpolate_with(drawn, Hands.smooth(u)) * mid), 1.0))
	var carry := ShowAudit.least_secs(CarryWays.rate(func(u: float) -> Vector3: return CarryWays.carry(drawn, held, u, route) * mid), 1.0)
	return Vector2(slide, carry)


## Where the tablet is at each step of its carry from [param home] to [param held] by [param route] ([method tablet_route]), as
## its clearance is looked for ([method tablet_clear]) - past its first moment, where it still lies in its place.
static func tablet_way(home: Transform3D, held: Transform3D, route: Vector3) -> Array:
	return CarryWays.carry_way(home, held, route)


## Whether the tablet's whole way on [param set]'s desk keeps clear of what stands on it: slid out from where it lies to [param
## drawn] clear of what stands beside it, rising there clear of everything (what it lay tucked under counted), and carried by
## [param route] clear of what stands under its way ([method DispatchSet.slab_clear]).
static func tablet_clear(set: DispatchSet, drawn: Transform3D, route: Vector3) -> bool:
	var home := set.tablet_home
	var slid := drawn.origin.is_equal_approx(home.origin) or (_slides_clear(set, home, drawn) and _rises_clear(set, drawn))
	return slid \
		and set.slab_clear(set.tablet_box, drawn, tablet_way(drawn, set.tablet_held_xf(), route), _tablet("gap"), ["tablet"])


## A phone held at [param local] in the camera's frame, the camera at [param cam_xf], over [param set]'s desk, as the phones' part
## holds it by default ([method PhonesPart.held_in]): drawn in toward the eye as far as keeps it clear of the desk and its things.
## Public for a test.
static func held_in(set: DispatchSet, cam_xf: Transform3D, local: Transform3D) -> Transform3D:
	if set.phone_box.size == Vector3.ZERO:
		return cam_xf * local
	var gap := float(FormatPart.default_of("phones", "gap"))
	return CarryWays.held_before(cam_xf, local, func(xf: Transform3D) -> bool: return set.held_clear(set.phone_box, xf, gap),
		float(FormatPart.default_of("phones", "nearest")))


## A phone at the ear and a phone held up to be read, in the camera's frame, as the phones' part has them by default ([method
## PhonesPart.ear_local]).
static func ear_local() -> Transform3D:
	return Transform3D(Basis.from_euler(FormatPart.as_vec3(FormatPart.default_of("phones", "ear_turn")) * (PI / 180.0)),
		FormatPart.as_vec3(FormatPart.default_of("phones", "ear")))


static func read_local() -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, deg_to_rad(float(FormatPart.default_of("phones", "read_lean")))),
		FormatPart.as_vec3(FormatPart.default_of("phones", "read")))
