extends RefCounted
class_name DispatchSet

## DispatchSet - the desk and everything on it, built (next/dispatch.md): one heavy dark desk with a worn green blotter in
## a hollow under the ground, seen from the chair - the terminal (a beige CRT on a flat case, a narrow keyboard on a
## coiled cable), a dozen flip phones in two rows with their names on masking tape, the round green radar scope, the
## shortwave receiver (dial at 20.1, needle meter, speaker, a small oscilloscope on it, headphones, two wires up into the
## dark) and the little modern SDR screen standing on its oscilloscope, the dot-matrix printer feeding its paper off the
## desk's end into a heap, three small screens (a security monitor, a flat satellite monitor on an arm, a little television),
## the switch box (GOOD above, BAD below), the chart, the
## handbook, the mug, the gooseneck lamp, the patch panel, the GPS tracker; and the empty chair. Where the script uses them,
## a small flip clock and a tablet lying dark beside the keyboard ([method build]'s `wants`).
##
## Every thing on it is a prop played by a role ([PropMakes], next/library.md): its make - the role's own, shipped in
## `data/props/`, or one chosen and kept in the note ([member makes]) - built off the tree and placed here, its working
## parts played through its rig ([member rigs], [PropRig]: its faces, lights and named parts). What is the desk's own is built
## here: the room, the desk, the chair, the satellite monitor's arm, and what runs between things (cables, wires, the printer's
## paper and its heap, the ring of old coffee), each laid from a make's named points. In meters: the desk's top at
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
## The chair: the seated eye, a little higher than a seated eye.
const EYE := Vector3(0.0, 1.24, 0.80)
## The phones: closed, a phone's width, length and thickness (m); the rows - the first phone's middle, the step along a
## row and between the rows; where a phone laid open on the desk lies (the first, and the step).
const PHONE := Vector3(0.05, 0.022, 0.096)
const PHONE_AT := Vector2(-1.04, -0.06)
const PHONE_STEP := Vector2(0.105, 0.155)
const ROW := 6
const HELD_AT := Vector2(-0.94, 0.318)
const HELD_STEP := 0.135
## How many phones may lie open on the desk at once, side by side, and how far each is turned off the last (degrees).
const HELD_SLOTS := 3
const HELD_FAN := 6.0
## The lid opens this far (degrees) about its hinge.
const LID_OPEN := 158.0
## The surfaces a thing held in the camera's frame keeps clear of ([method held_clear]): points this far apart (m), well under
## an opened phone's box at its thinnest with its gap, kept by the cube of this side (m) they fall in.
const SOLID_STEP := 0.015
const SOLID_CELL := 0.04
## The terminal: where its case stands and its keyboard, and the case's size, which the cable and the switch's wire are laid
## by where a make names no point for them.
const CASE := Vector3(0.44, 0.115, 0.40)
const CASE_AT := Vector2(0.0, -0.24)
const KEYBOARD_AT := Vector2(0.0, 0.14)
## Where each of the radar, receiver, printer, screens and lamp stands (x, z) on the desk: each clear of the others
## however the desk turns and shifts them ([constant JITTER]).
const RADAR_AT := Vector2(0.50, 0.02)
## How far under the radar's glass its close-up aims (m), so the knobs under the scope are in it too.
const RADAR_LOOK_LOW := 0.03
## The scale printed round the radar's gain knob ([DispatchScreens]'s `gain` face, on the make's `scale` face): the knob's radius
## and the face's width it is drawn for (m), and how far its numbers run round from one to ten (degrees, over the top) - as the
## radar's own make turns its knob ([method gain_angle]).
const GAIN_KNOB_R := 0.012
const GAIN_FACE := 0.044
const GAIN_SWING := 270.0
const RECEIVER_AT := Vector2(1.02, -0.33)
const PRINTER_AT := Vector2(-0.96, -0.36)
const FEED_AT := Vector2(-0.53, -0.42)
const TV_AT := Vector2(0.66, -0.47)
const LAMP_AT := Vector2(-0.32, -0.26)
## The satellite's monitor on its arm ([method _satellite]): the panel where its make gives none, the most its two segments reach,
## the step its clamp's place along the back edge is looked for at, and where it may hold the panel's middle - how far out from
## the desk's middle, how far back (+z the chair's edge) and how high over the desk's top (m), all on the phones' side.
const SAT_PANEL := Vector3(0.36, 0.235, 0.025)
const ARM_LEN := 0.30
const ARM_CLAMP_STEP := 0.02
## How far below the arm's head its post stops (m), and what each meter of the arm's reach costs where it chooses (a short arm,
## close behind the panel, before a long one).
const ARM_DROP := 0.10
const ARM_REACH_COST := 1.5
## How far past the panel's outline, and behind its back, the arm keeps wherever it crosses it (m): it holds the panel from
## behind. How far behind the desk's back edge its elbow may lean (m): no further than that from where the roots hang.
const ARM_CLEAR := 0.025
const ARM_BEHIND := 0.08
## How far the elbow leans sideways off its upward bend, in the order tried ([method _arm_fold]): away from the chair, more and
## more, then straight up, then toward the chair.
const ARM_LEANS := [0.35, 0.7, 1.2, 2.0, 0.0, -0.35]
const ARM_X := [0.66, 0.74, 0.82, 0.90]
const ARM_Z := [-0.52, -0.47, -0.42]
const ARM_H := [0.34, 0.38, 0.42, 0.46]
## The stage's width for its height ([method in_frame]).
const FRAME_ASPECT := 16.0 / 9.0
## The printer's paper ([Fanfold]): the ways it may leave the slot (degrees back from straight up, toward the desk's end), tried
## in turn until one lays its folds on the heap; the links a panel is cut in; how far past the desk's end the heap's near edge
## is (m); and the step the desk's end is told to the nearest of where the paper is settled (m), so desks alike share it.
const PAPER_LEANS := [15.0, 22.0, 8.0, 30.0, 45.0]
const PAPER_LINKS := 10
const HEAP_GAP := 0.02
const PAPER_END_STEP := 0.005
## How near the desk's end the paper may come down over it (m), draping from the rest to the floor: what is over the desk nearer
## its end than this is the paper that hangs, and the rest of what is over the desk stays high over it.
const PAPER_DRAPE := 0.03
## How far each end of the desk's things may stand off its authored place (m, outward, and back or forward), and each big
## thing turn off its own (degrees), desk by desk.
const JITTER := 0.025
const JITTER_TURN := 5.0
## How far over the desk's top a flat thing lies (m): a make is seated on its lowest point, so a sheet would be in the top's
## own plane, and the two would fight for every pixel as the camera moves.
const FLAT_LIFT := 0.0015
## The small things, packed in this order ([method _pack]), each by the box its own meshes fill turned as it stands ([method
## bounds]): where it may go - `side` the radio's things', the phones', or either; `x` how far across from the middle, `z` how far
## back (+z the chair's edge) - and how it turns about up: `turn` drawn between (degrees), or `face` its local direction turned to
## the chair, give or take `give`. `flat`: a sheet, laid [constant FLAT_LIFT] over the desk, nothing stands on it, roots go round
## it, and it lies wholly off the blotter ([constant BLOTTER]); `low`: it may lie in the chair's reach before the keyboard and
## over the desk's near edge a little ([constant LOW_OVER]); `want`: built only where the script uses it; `anywhere`: tried
## anywhere on the desk once half its tries found no room in its region; `spare`: left off a desk with no room for it. What the
## camera reads is packed first. The mug stays at arm's reach beside the keyboard, 25 to 40 cm in from the edge.
const PACK := {
	"handbook": {"side": "radio", "x": Vector2(0.72, 1.0), "z": Vector2(-0.02, 0.22), "face": Vector2(-1.0, 0.0), "give": 8.0},
	"clock": {"side": "phones", "x": Vector2(0.20, 0.52), "z": Vector2(-0.14, 0.12), "face": Vector2(0.0, 1.0), "give": 6.0,
		"want": true, "anywhere": true},
	"chart": {"side": "either", "x": Vector2(0.43, 0.95), "z": Vector2(0.10, 0.32), "turn": Vector2(-3.0, 3.0), "flat": true,
		"anywhere": true},
	"tablet": {"side": "radio", "x": Vector2(0.20, 0.85), "z": Vector2(0.04, 0.32), "turn": Vector2(-7.2, 7.2), "want": true,
		"anywhere": true, "low": true},
	"mug": {"side": "either", "x": Vector2(0.20, 0.62), "z": Vector2(-0.02, 0.15), "turn": Vector2(-156.0, -84.0)},
	"switch": {"side": "either", "x": Vector2(0.18, 0.50), "z": Vector2(-0.02, 0.30), "turn": Vector2(-12.0, 12.0),
		"anywhere": true},
	"tracker": {"side": "either", "x": Vector2(0.2, 0.95), "z": Vector2(-0.12, 0.33), "turn": Vector2(18.0, 42.0),
		"anywhere": true},
	"cup": {"side": "either", "x": Vector2(0.24, 0.40), "z": Vector2(-0.30, -0.06), "turn": Vector2(-120.0, 120.0),
		"spare": true},
	"stamp": {"side": "either", "x": Vector2(0.05, 1.0), "z": Vector2(0.22, 0.33), "turn": Vector2(-12.0, 12.0), "spare": true},
}
## Room left round each small thing (m), and how many places each is tried at; where none is clear, the least bad tried
## (a spare thing is left off).
const PACK_MARGIN := 0.015
## The camera over the chart ([method _chart_spot]): its eye's distance from the sheet's middle (m), how steeply it looks
## down at it (degrees from level), and its lens (degrees, vertical).
const CHART_LOOK_AWAY := 0.39
const CHART_LOOK_DOWN := 62.0
const CHART_LOOK_FOV := 26.0
## A flat thing's room (the chart, taped down): to the desk's edge, and against what stands round it.
const FLAT_MARGIN := 0.005
## How far a low thing may lie out over the desk's near edge (m).
const LOW_OVER := 0.02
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
		"type": "enum", "options": ["mixed", "own"], "labels": {"mixed": "Each its own", "own": "All the make's"},
			"default": "mixed"},
	"palette": {"label": "Palette", "blurb": "The colors the phones are drawn in.", "type": "enum",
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
		"type": "enum", "options": ["figure", "sweep"], "default": "figure", "roll": ["figure", "sweep"]},
}
## The security monitor's properties ([Roll]; kept in the block's `feed_screen`, [DispatchProps]): how much snow shows over its
## picture. With nothing on it, it is all snow whatever this says.
const FEED_FIELDS := {
	"static": {"label": "Static",
		"blurb": "How much snow shows over the monitor's picture: 0 a clean picture, 1 nothing but snow.",
		"type": "float", "min": 0.0, "max": 1.0, "step": 0.01, "default": 0.12, "roll": [0.04, 0.2]},
}
## The material a terminal make's lamps wear (its power light, its case's light), which take the hue of its text.
const TERMINAL_LAMP := "green light"
const PACK_TRIES := 300
## What the camera turns to keeps in sight ([method _sights]): of each face read (a label, a dial, a screen, the clock's
## cards), at most this share hidden by a nearer thing packed in front of it, seen from the chair and from its own spot...
const HIDE_MOST := 0.04
## ...or of a thing only watched, never read, this much.
const HIDE_MOST_OF := {"mug": 0.3}
## A mesh that is a cable or a wire - laid here, or a make's rod (a `tube`: an antenna, a lamp's neck) - no part of the box its
## thing fills ([method bounds]).
const THIN := &"thin"

## The tablet held to be read low over the desk's near edge (x, height above the desk, z), tipped toward the chair this far
## from flat.
const TABLET_HELD := Vector3(0.0, 0.11, 0.36)
const TABLET_TILT := 50.0

## The heap of printed paper on the floor past the desk's end, under where the paper hangs: how high it is (knee-high) and how
## thick each of its layers; a panel of the paper, across and along (m).
const HEAP_H := 0.44
const HEAP_LAYER := 0.012
const SHEET := Vector2(0.38, 0.28)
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
var _sat_panel := SAT_PANEL       # the satellite's make: its panel's size and its glass's, which the arm is reckoned by
var _sat_glass := Vector2(0.33, 0.206)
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
	for k in SPOTS:
		var s := spot_of(String(k))
		if not s.is_empty():
			spots[k] = s
	for k in things:
		if things[k] != null:
			_solid_of(things[k], bounds_xf(things[k]))
	for k in bodies:
		# what stands on the desk or over it too low for a root to pass under, never what is held high over it
		var foot := Rect2()
		for part in _parts[k]:
			var b: AABB = (part as Dictionary)["box"]
			if b.position.y < DESK_Y + ROOT_HEADROOM:
				var r := Rect2(b.position.x, b.position.z, b.size.x, b.size.z)
				foot = r if not foot.has_area() else foot.merge(r)
		if foot.has_area():
			footprints.append(foot)
	return root


## The Dispatch desk as a set generator ([constant SetPart.GENERATORS] `dispatch`): [param inputs] `{labels, seed, tex, wants,
## makes}` built off the tree - the desk and its things ([method build]), the roots round it ([DispatchRoots]) with the patch
## panel's cables laid again over those lying on the desk, and the tablet's way off it ([method DispatchSet.tablet_drawn]):
## `{root, things: [{key, role, rig}], desk, roots, tablet_drawn, tablet_route, tablet_secs, phones, feed_paper, sheet,
## wear_print, lit_cards, card_glow, tablet_home, desk_root, lift_home, lift_tall, lift_radius, way_clear, phone_box, held_xf,
## held_clear}`, each thing its role's rig, `phones` each phone as [member phones] has it ([PhonesPart]), the printer's paper fed
## and dressed ([method feed_paper], [method wear_print], [PrinterPart]), the cards lit by the grid ([PowerPart]), where the
## tablet lies and the desk its ways are in ([TabletPart]), and the mug lifted to the mouth ([LiftPart]). Touches no tree.
static func generate(inputs: Dictionary, _told: Dictionary) -> Dictionary:
	var makes: Dictionary = inputs.get("makes", {})
	var seed := int(inputs.get("seed", 1))
	var s := DispatchSet.new()
	s.makes = makes
	s.desk = makes.get("desk", {})
	var node := s.build(inputs.get("labels", PackedStringArray()), seed, inputs.get("tex", {}), inputs.get("wants", {}))
	var r := DispatchRoots.new()
	var rn := r.build(seed, s.footprints, s.held_rect(), s.clear, makes.get("roots", {}))
	s.lay_cables(r.lying, r.hanging)
	var drawn := tablet_drawn(s)
	var route := tablet_route(s, drawn)
	var root := Node3D.new()
	root.add_child(node)
	root.add_child(rn)
	var things: Array = []
	for k in s.rigs:
		things.append({"key": String(k), "role": String(k), "rig": s.rigs[k]})
	return {"root": root, "things": things, "desk": s, "roots": r, "tablet_drawn": drawn, "tablet_route": route,
		"tablet_secs": tablet_secs(s, drawn, route), "phones": s.phones,
		"feed_paper": s.feed_paper, "sheet": SHEET, "wear_print": s.wear_print, "lit_cards": [s.dial, s.meter],
			"card_glow": DIAL_GLOW, "tablet_home": s.tablet_home,
		"desk_root": s.root, "lift_home": s.mug_home, "lift_tall": s.mug_tall(), "lift_radius": s.mug_radius,
			"way_clear": s.way_clear,
		"phone_box": s.phone_box, "held_xf": s.held_xf, "held_clear": s.held_clear, "spots": s.spots, "phone_spot": s.phone_spot,
		"stands_at": s.stands_at, "work_nodes": {"mug": s.mug, "tablet": s.tablet}, "tablet_held": s.tablet_held_xf,
		"over_time": [r.grow]}


## Every thing's working parts at show time [param t] ([PropRig.pose]), each fed what [param feeds] holds for it by its key
## ([member rigs]); a phone is posed with its own ([member phones]' `rig`).
func pose(t: float, feeds: Dictionary) -> void:
	for k in rigs:
		(rigs[k] as PropRig).pose(t, feeds.get(k, {}))


# --- the layout -------------------------------------------------------------------------------------------------------

## The big things' places for this desk ([member at], [member turn]): the authored desk's ([constant RADAR_AT] and the
## rest, the radio's things at the right), mirrored or not, each end a little off as one and each thing turned a little.
## The terminal and keyboard stay put.
func _lay_out() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash([_seed, "layout"])
	flip = -1.0 if r.randf() < 0.5 else 1.0
	at = {"case": CASE_AT, "keyboard": KEYBOARD_AT}
	turn = {"case": 0.0, "keyboard": 0.0}
	var base := {"radar": [RADAR_AT, -14.0], "receiver": [RECEIVER_AT, -30.0], "printer": [PRINTER_AT, 90.0],
		"feed": [FEED_AT, 12.0], "tv": [TV_AT, -18.0], "lamp": [LAMP_AT, 0.0],
		"phones": [PHONE_AT, 0.0], "held": [HELD_AT, 0.0], "patch": [Vector2(0.02, -0.515), 0.0]}
	# each end of the desk moves as one, outward and back or forward a little, so what stands close together stays close;
	# the screens along the back move only back and forth
	var groups := {"radio": ["radar", "receiver", "tv"], "phones": ["phones", "printer", "feed", "lamp", "held"],
		"back": ["patch"]}
	var shifts := {}
	for g in groups:
		var out := r.randf_range(0.0, JITTER) if g != "back" else 0.0
		shifts[g] = Vector2(out, r.randf_range(-JITTER, JITTER) * (0.3 if g == "back" else 1.0))
	for k in base:
		var b: Array = base[k]
		var p: Vector2 = b[0]
		var shift := Vector2.ZERO
		for g in groups:
			if k in (groups[g] as Array):
				shift = shifts[g]
		var placed := Vector2(p.x * flip, p.y)
		at[k] = placed + Vector2(signf(placed.x) * shift.x, shift.y)
		turn[k] = float(b[1]) * flip \
			+ (r.randf_range(-JITTER_TURN, JITTER_TURN) if k not in ["printer", "phones", "held"] else 0.0)
	turn["printer"] = 90.0 * flip


## Where [param k] stands on the desk (x, z).
func at_of(k: String) -> Vector2:
	return at.get(k, Vector2.ZERO)


## Where [param k] stands, in the world, on the desk's top.
func desk_at(k: String) -> Vector3:
	return _desk_pos(at_of(k))


## The small things packed where there is room ([param made]: each built at the origin, unturned), in [constant PACK]'s
## order: each tried at places and turns drawn in its own region until one fits ([method _misfit]), else the least bad of
## them, then put in the set.
func _pack(made: Dictionary) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash([_seed, "pack"])
	var held := held_rect()
	var reach := Rect2(-0.26, 0.26, 0.52, 0.2)
	for k in PACK:
		if not made.has(k):
			continue
		var row: Dictionary = PACK[k]
		var node: Node3D = made[k]
		var shape := _shape(node)
		var sights := _sights()
		var best := INF
		var best_xf := Transform3D()
		for t in PACK_TRIES:
			var side := String(row["side"])
			var sgn := flip if side == "radio" else (-flip if side == "phones" else (1.0 if r.randf() < 0.5 else -1.0))
			var xs: Vector2 = row["x"]
			var zs: Vector2 = row["z"]
			var cand := Vector2(sgn * r.randf_range(xs.x, xs.y), r.randf_range(zs.x, zs.y))
			if t >= PACK_TRIES / 2 and bool(row.get("anywhere", false)):
				cand = Vector2(r.randf_range(-DESK_W * 0.5, DESK_W * 0.5), r.randf_range(FAR, NEAR))
			var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(_yaw(row, cand, r))), _desk_pos(cand))
			var bad := _misfit(k, node, shape, xf, held, reach, sights)
			if bad < best:
				best = bad
				best_xf = xf
			if bad <= 0.0:
				break
		misfit[k] = best
		if best > 0.0 and bool(row.get("spare", false)):
			at.erase(k)
			turn.erase(k)
			node.free()
			continue
		if bool(row.get("flat", false)):
			best_xf.origin.y += FLAT_LIFT
		node.transform = best_xf
		at[k] = Vector2(best_xf.origin.x, best_xf.origin.z)
		turn[k] = rad_to_deg(best_xf.basis.get_euler().y)
		root.add_child(node)
		_body(k, node, true)


## A small thing's turn at [param place] (degrees about up), drawn from [param r]: between its row's `turn`, or its `face`
## turned to the chair, give or take its `give`. Turned by a about up, a direction (sin b, cos b) in (x, z) goes to
## (sin (a + b), cos (a + b)).
func _yaw(row: Dictionary, place: Vector2, r: RandomNumberGenerator) -> float:
	if row.has("face"):
		var a: Vector2 = row["face"]
		var to := Vector2(EYE.x, EYE.z) - place
		var give := float(row["give"])
		return rad_to_deg(atan2(to.x, to.y) - atan2(a.x, a.y)) + r.randf_range(-give, give)
	var t: Vector2 = row["turn"]
	return r.randf_range(t.x, t.y)


## How badly small thing [param k] ([param node], its [param shape]) fits standing as [param xf] - 0 where it fits: on the
## desk, off where a phone laid open lies ([param held]) and out of the chair's reach before the keyboard ([param reach]);
## its outline and a margin clear of every part of every thing standing ([method _meets]); and hiding no more of a face the
## camera turns to than it allows ([param sights], [method _sights]) nor hidden more itself. Off the desk outweighs standing
## in a thing, and that outweighs anything hidden.
func _misfit(k: String, node: Node3D, shape: Dictionary, xf: Transform3D, held: Rect2, reach: Rect2, sights: Array) -> float:
	var box := _box_at(shape, xf)
	node.transform = xf
	at[k] = Vector2(xf.origin.x, xf.origin.z)
	turn[k] = rad_to_deg(xf.basis.get_euler().y)
	var flat := bool(PACK[k].get("flat", false))
	var low := bool(PACK[k].get("low", false))
	var margin := FLAT_MARGIN if flat else PACK_MARGIN
	var foot := Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
	var bad := 0.0
	var edge := NEAR + LOW_OVER if low else NEAR - margin
	if foot.position.x < -DESK_W * 0.5 + 0.03 or foot.end.x > DESK_W * 0.5 - 0.03 or foot.end.y > edge:
		bad += 10000.0
	if foot.grow(margin).intersects(held) or not (flat or low) and foot.intersects(reach):
		bad += 10000.0
	# a flat thing lies wholly off the blotter (its turn's few millimeters counted)
	if flat and foot.intersects(BLOTTER.grow(BLOTTER.size.x * 0.5 * absf(sin(deg_to_rad(BLOTTER_TURN))) + FLAT_MARGIN)):
		bad += 10000.0
	var part := _part_at(shape, xf)
	var room := box.grow(margin)
	var grown := Geometry2D.offset_polygon(part["outline"], margin)
	var outline: PackedVector2Array = grown[0] if not grown.is_empty() else part["outline"]
	for o in bodies:
		if room.intersects(bodies[o]) and _meets(outline, float(part["lo"]) - margin, float(part["hi"]) + margin, _parts[o]):
			bad += 1000.0
	var blocks := _blocks_at(shape, xf)
	for s in sights:
		bad += maxf(hidden(blocks, s) - float(s["most"]), 0.0)
	if _faces.has(k):
		var eyes := [EYE, spot_of(k).get("eye", EYE)]
		for f in _faces[k]:
			var pts := _face_points(f, box if f == node else null)
			for eye in eyes:
				var s := _sight(pts, eye, k)
				for o in bodies:
					bad += maxf(hidden(_blocks[o], s) - float(s["most"]), 0.0)
	return bad


## What the camera turns to, as it must be seen: each face ([member _faces]) of each thing standing, from the chair and from
## the thing's own spot ([method spot_of]) - [method _sight]s.
func _sights() -> Array:
	var out: Array = []
	for k in _faces:
		if not bodies.has(k):
			continue
		var eyes := [EYE, spot_of(k).get("eye", EYE)]
		for f in _faces[k]:
			var pts := _face_points(f, bodies[k] if f == things.get(k) else null)
			for eye in eyes:
				out.append(_sight(pts, eye, k))
	return out


## Where a face ([param f]) is looked at, in the set's space: a grid over it where it is flat (a screen, a label), else over
## the top and the chair's side of [param box] (the box it fills where null).
func _face_points(f: Node3D, box: Variant = null) -> PackedVector3Array:
	var out := PackedVector3Array()
	var mi := f as MeshInstance3D
	if mi != null and _flat(mi):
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


## A face's [param points], thing [param k]'s, as [param eye] sees them: `{k, eye, points, seen, most}`, `seen` the angles
## across and up they span ([method _seen]), `most` how much of it may be hidden ([constant HIDE_MOST_OF]).
static func _sight(points: PackedVector3Array, eye: Vector3, k: String) -> Dictionary:
	return {"k": k, "eye": eye, "points": points, "seen": _seen(points, eye), "most": float(HIDE_MOST_OF.get(k, HIDE_MOST))}


## [param points] as [param eye] sees them, looking toward -z: the angles across and up they span (radians).
static func _seen(points: PackedVector3Array, eye: Vector3) -> Rect2:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in points:
		var d := p - eye
		var a := Vector2(atan2(d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))
		lo = lo.min(a)
		hi = hi.max(a)
	return Rect2(lo, hi - lo)


## How much of a face ([param s], a [method _sight]) a thing made of [param blocks] ([method _block]) hides: the share of its
## points whose line from the eye passes through one of the blocks on the way - each its mesh's own box, turned as the mesh
## is - of the blocks standing wholly before that eye.
static func hidden(blocks: Array, s: Dictionary) -> float:
	var eye: Vector3 = s["eye"]
	var near: Array = []
	for b in blocks:
		var w: AABB = (b as Dictionary)["world"]
		if w.end.z > eye.z - 0.02:
			continue
		var corners := PackedVector3Array()
		for i in 8:
			corners.append(w.get_endpoint(i))
		if _seen(corners, eye).intersects(s["seen"]):
			near.append(b)
	if near.is_empty():
		return 0.0
	var pts: PackedVector3Array = s["points"]
	var n := 0
	for p in pts:
		var to := p.lerp(eye, 0.01)
		for b in near:
			var inv: Transform3D = (b as Dictionary)["inv"]
			if ((b as Dictionary)["box"] as AABB).intersects_segment(inv * eye, inv * to) != null:
				n += 1
				break
	return float(n) / maxf(float(pts.size()), 1.0)


## The box [param node]'s meshes fill, in the set's space, whether it is in the set yet or not: every vertex of each, a
## cable's and a wire's left out ([constant THIN]). A node with no mesh is a point where it stands.
func bounds(node: Node3D) -> AABB:
	var xf := bounds_xf(node)
	var pts := _gather(node, xf)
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


## Every vertex under [param n] (its own meshes and its children's), placed by [param xf], but a thin mesh's.
static func _gather(n: Node3D, xf: Transform3D) -> PackedVector3Array:
	var pts := PackedVector3Array()
	var mi := n as MeshInstance3D
	if mi != null and mi.mesh != null and not mi.mesh.has_meta(THIN):
		pts = xf * mi.mesh.get_faces()
	for c in n.get_children():
		var c3 := c as Node3D
		if c3 != null:
			pts.append_array(_gather(c3, xf * c3.transform))
	return pts


## [param node]'s own shape, at the origin unturned: the outline of its vertices seen from above, how high they reach and
## each mesh's own box ([method _mesh_boxes]) - what [method _box_at] and [method _blocks_at] turn and move.
static func _shape(node: Node3D) -> Dictionary:
	var pts := _gather(node, Transform3D.IDENTITY)
	var boxes: Array = []
	_mesh_boxes(node, Transform3D.IDENTITY, boxes)
	if pts.is_empty():
		return {"outline": PackedVector2Array([Vector2.ZERO]), "lo": 0.0, "hi": 0.0, "boxes": boxes}
	var flat := PackedVector2Array()
	var lo := INF
	var hi := -INF
	for p in pts:
		flat.append(Vector2(p.x, p.z))
		lo = minf(lo, p.y)
		hi = maxf(hi, p.y)
	return {"outline": Geometry2D.convex_hull(flat), "lo": lo, "hi": hi, "boxes": boxes}


## Each mesh under [param n] placed by [param xf] as a block ([method _block]), a flat one's and a thin one's left out: the
## smaller of its own box turned as it is - square to its part where a make's mesh says where its part stands in it (its
## `xform` meta, [method Props.build]) - and the box its vertices fill square to [param xf]'s frame (a shape turned on its own
## axis, as the terminal's four-sided body is, fills its own box only half).
static func _mesh_boxes(n: Node3D, xf: Transform3D, out: Array) -> void:
	var mi := n as MeshInstance3D
	if mi != null and mi.mesh != null and not mi.mesh.has_meta(THIN) and not _flat(mi):
		var own := mi.mesh.get_aabb()
		var own_xf := xf
		if mi.has_meta("xform"):
			var px: Transform3D = mi.get_meta("xform")
			var local := px.affine_inverse() * mi.mesh.get_faces()
			if not local.is_empty():
				own = AABB(local[0], Vector3.ZERO)
				for q in local:
					own = own.expand(q)
				own_xf = xf * px
		var pts := xf * mi.mesh.get_faces()
		var square := AABB(pts[0], Vector3.ZERO) if not pts.is_empty() else AABB()
		for p in pts:
			square = square.expand(p)
		out.append(_block(square, Transform3D.IDENTITY) if square.get_volume() < own.get_volume() else _block(own, own_xf))
	for c in n.get_children():
		var c3 := c as Node3D
		if c3 != null:
			_mesh_boxes(c3, xf * c3.transform, out)


## Whether [param mi] is flat on something already: a make's face (its `size` meta, [method Props.build]) or a quad.
static func _flat(mi: MeshInstance3D) -> bool:
	return mi.has_meta("size") or mi.mesh is QuadMesh


## A mesh's own box [param box] placed by [param xf]: `{box, xf, inv}` and `world`, the box it fills square to the set.
static func _block(box: AABB, xf: Transform3D) -> Dictionary:
	return {"box": box, "xf": xf, "inv": xf.affine_inverse(), "world": xf * box}


## A [method _shape]'s blocks turned about up and moved by [param xf].
static func _blocks_at(shape: Dictionary, xf: Transform3D) -> Array:
	var out: Array = []
	for b in shape["boxes"]:
		out.append(_block(b["box"], xf * (b["xf"] as Transform3D)))
	return out


## The box a [method _shape] fills turned about up and moved by [param xf].
static func _box_at(shape: Dictionary, xf: Transform3D) -> AABB:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for q in shape["outline"]:
		var w := xf * Vector3(q.x, 0.0, q.y)
		lo = lo.min(Vector2(w.x, w.z))
		hi = hi.max(Vector2(w.x, w.z))
	return AABB(Vector3(lo.x, xf.origin.y + float(shape["lo"]), lo.y),
		Vector3(hi.x - lo.x, float(shape["hi"]) - float(shape["lo"]), hi.y - lo.y))


## A [method _shape] turned about up and moved by [param xf]: its outline from above in the set's space and how high it
## reaches, `{outline, lo, hi, box}` - one part ([method _parts_of]).
static func _part_at(shape: Dictionary, xf: Transform3D) -> Dictionary:
	var outline := PackedVector2Array()
	for q in shape["outline"]:
		var w := xf * Vector3(q.x, 0.0, q.y)
		outline.append(Vector2(w.x, w.z))
	return {"outline": outline, "lo": xf.origin.y + float(shape["lo"]), "hi": xf.origin.y + float(shape["hi"]),
		"box": _box_at(shape, xf)}


## Whether [param outline], from [param lo] to [param hi] high, meets any of [param parts] ([method _parts_of]).
static func _meets(outline: PackedVector2Array, lo: float, hi: float, parts: Array) -> bool:
	for part in parts:
		var pd: Dictionary = part
		if float(pd["hi"]) < lo or float(pd["lo"]) > hi:
			continue
		if not Geometry2D.intersect_polygons(outline, pd["outline"]).is_empty():
			return true
	return false


## [param node]'s parts, as it stands: each mesh's outline from above, how high it reaches and its box ([method _part_at]),
## a flat one's (a screen, a label: on something already) and a thin one's left out; or the whole of it as one part where
## [param whole] (a small thing, a row of phones).
func _parts_of(node: Node3D, whole: bool) -> Array:
	var xf := bounds_xf(node)
	if whole:
		var pts := _gather(node, xf)
		return [] if pts.is_empty() else [_part_of(pts)]
	var out: Array = []
	_mesh_parts(node, xf, out)
	return out


## Each mesh under [param n] a part ([method _part_of]) - two where it reaches past the desk's edges: what is over the desk and
## what is past it, so the printer's paper, high over the desk and falling past its end, closes nothing under it on the desk.
static func _mesh_parts(n: Node3D, xf: Transform3D, out: Array) -> void:
	var mi := n as MeshInstance3D
	if mi != null and mi.mesh != null and not mi.mesh.has_meta(THIN) and not _flat(mi):
		var pts := xf * mi.mesh.get_faces()
		var over := PackedVector3Array()
		var past := PackedVector3Array()
		for q in pts:
			if _on_desk(q):
				over.append(q)
			else:
				past.append(q)
		if not over.is_empty() and not past.is_empty():
			# where an edge of a triangle crosses the desk's edge, the point it crosses at belongs to both
			for t in range(0, pts.size() - 2, 3):
				for e in [[t, t + 1], [t + 1, t + 2], [t + 2, t]]:
					var a := pts[int(e[0])]
					var b := pts[int(e[1])]
					if _on_desk(a) != _on_desk(b):
						var c := _desk_crossing(a, b)
						over.append(c)
						past.append(c)
		for some in [over, past]:
			if (some as PackedVector3Array).size() >= 3:
				out.append(_part_of(some))
	for c in n.get_children():
		var c3 := c as Node3D
		if c3 != null:
			_mesh_parts(c3, xf * c3.transform, out)


## Whether [param q] (the set's space) is over the desk's top, seen from above, or within a centimeter of its edge.
static func _on_desk(q: Vector3) -> bool:
	return absf(q.x) <= DESK_W * 0.5 + 0.01 and q.z >= FAR - 0.01 and q.z <= NEAR + 0.01


## Where the segment from [param a] to [param b], one end over the desk and one past it, crosses the desk's edge.
static func _desk_crossing(a: Vector3, b: Vector3) -> Vector3:
	var inside := a if _on_desk(a) else b
	var outside := b if _on_desk(a) else a
	for i in 12:
		var m := inside.lerp(outside, 0.5)
		if _on_desk(m):
			inside = m
		else:
			outside = m
	return inside


## One part round [param pts] (in the set's space): their outline from above, how high they reach, their box.
static func _part_of(pts: PackedVector3Array) -> Dictionary:
	var flat := PackedVector2Array()
	var b := AABB(pts[0], Vector3.ZERO)
	for p in pts:
		flat.append(Vector2(p.x, p.z))
		b = b.expand(p)
	return {"outline": Geometry2D.convex_hull(flat), "lo": b.position.y, "hi": b.end.y, "box": b}


## [param node] stands on the desk as thing [param k]: it, the box its meshes fill, its parts ([method _parts_of]; one part
## where [param whole]) and each mesh's box kept ([member things], [member bodies]) - boxed in its own frame and placed where it
## stands, as [method _pack] weighs it ([method _shape], [method _blocks_at]), so how it is turned never changes what it hides.
func _body(k: String, node: Node3D, whole := false) -> void:
	things[k] = node
	bodies[k] = bounds(node)
	_parts[k] = _parts_of(node, whole)
	var own: Array = []
	_mesh_boxes(node, Transform3D.IDENTITY, own)
	_blocks[k] = _blocks_at({"boxes": own}, bounds_xf(node))


## Where a phone laid open lies (x, z): the whole of the first [constant HELD_SLOTS] laid open as they lie - the base and
## the lid opened out past its hinge (up to 14 cm past the base), each turned as [method held_xf] lays it - and a
## centimeter round.
func held_rect() -> Rect2:
	var lid := -PHONE.z * 0.5 - PHONE.z * absf(cos(deg_to_rad(180.0 - LID_OPEN)))
	var corners: Array[Vector3] = [Vector3(-PHONE.x * 0.5, 0, PHONE.z * 0.5), Vector3(PHONE.x * 0.5, 0, PHONE.z * 0.5),
		Vector3(-PHONE.x * 0.5, 0, lid), Vector3(PHONE.x * 0.5, 0, lid)]
	var first := held_xf(0) * corners[0]
	var out := Rect2(Vector2(first.x, first.z), Vector2.ZERO)
	for k in HELD_SLOTS:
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
	for f in faces:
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
				for t in [p00, p11, p01, p00, p10, p11]:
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
			for p in [a, d, c, a, b, d]:
				st.set_normal(p[1])
				st.add_vertex(p[0])
	var m := st.commit()
	m.set_meta(THIN, true)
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
	root.add_child(DispatchDesk.build(DispatchDesk.values_of(desk), int(desk["seed"]) if own else _seed))


# --- the makes ----------------------------------------------------------------------------------------------------------

## Role [param role]'s make on this desk, built and rigged ([method PropMakes.made], [PropRig]): the one [member makes] chooses,
## else the role's own, drawn from the desk's number and the role's salt ([constant MAKE_SALTS]). Its node stands at the origin,
## its foot on y = 0, its front toward +z; its rods are thin ([constant THIN]). Touches no tree.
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
			(mi as MeshInstance3D).mesh.set_meta(THIN, true)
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
	for f in READ.get(k, []):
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
## own], the glass color its make was made with ([method DispatchScreens.tinted]): a screen's light and a power light take the hue
## picked.
func _tint(rig: PropRig, lamp: String, own: Color, ink: Color) -> void:
	for l in rig.lights():
		(l as Light3D).light_color = DispatchScreens.tinted((l as Light3D).light_color, own, ink)
	if lamp.is_empty():
		return
	var done := {}
	for mi in rig.node.find_children("*", "MeshInstance3D", true, false):
		var mat := (mi as MeshInstance3D).material_override as ShaderMaterial
		if mat == null or done.has(mat) or String((mi as MeshInstance3D).get_meta("material", "")) != lamp:
			continue
		done[mat] = true
		mat.set_shader_parameter("color", DispatchScreens.tinted(mat.get_shader_parameter("color"), own, ink))


## The terminal and its keyboard, their makes ([PropMakes] `terminal`, `keyboard`) standing where the desk keeps them, and the
## keyboard's coiled cable laid from the keyboard's `cable` point to the terminal's. The glass ([member terminal_screen]) is the
## format's to hand a picture; its lights and lamps take the hue of its text ([method _tint]).
func _terminal() -> void:
	var t := _place("terminal", _desk_pos(CASE_AT), 0.0)
	terminal_screen = t.face("screen")
	_tint(t, TERMINAL_LAMP, DispatchScreens.PHOSPHOR, terminal_ink(makes.get("terminal_screen", {})))
	_body("terminal", t.node)
	_faces["terminal"] = _read("terminal")
	var kb := _place("keyboard", _desk_pos(KEYBOARD_AT), 0.8)
	_body("keyboard", kb.node)
	# the coiled cable: from the keyboard's back, a coil on the desk, up into the case's front
	var path := PackedVector3Array()
	var a := _point("keyboard", "cable", Vector3(0.0, DESK_Y + 0.012, KEYBOARD_AT.y - 0.067))
	var b := _point("terminal", "cable", Vector3(0.16, DESK_Y + 0.02, CASE_AT.y + CASE.z * 0.5))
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
		var row := i / ROW
		var col := i % ROW
		var at := _phone_spot(col, row)
		var tint: Color = colors[r.randi_range(0, colors.size() - 1)]
		var polish := 1.0 - r.randf_range(0.3, 0.55)
		var rig := made if i == n - 1 else made.copy()
		var node := rig.node
		node.name = "Phone %s" % _labels[i]
		var home := Transform3D(Basis(Vector3.UP, deg_to_rad(r.randf_range(-6.0, 6.0))),
			Vector3(at.x + r.randf_range(-0.006, 0.006), DESK_Y, at.y + r.randf_range(-0.006, 0.006)))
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
		var opened := _gather(made.node, Transform3D.IDENTITY)
		if not opened.is_empty():
			phone_box = _part_of(opened)["box"]
		made.pose(0.0, {"open": 0.0})
	if not phones.is_empty():
		bodies["phones"] = row_box
		var pts := PackedVector3Array()
		for ph in phones:
			var node: Node3D = (ph as Dictionary)["node"]
			pts.append_array(_gather(node, node.transform))
		_parts["phones"] = [_part_of(pts)]
		var blocks: Array = []
		for ph in phones:
			var node: Node3D = (ph as Dictionary)["node"]
			_mesh_boxes(node, node.transform, blocks)
		_blocks["phones"] = blocks


## Where the phone in column [param col], row [param row] lies (x, z): the rows run from the desk's end in toward the middle.
func _phone_spot(col: int, row: int) -> Vector2:
	var o := at_of("phones")
	return Vector2(o.x + flip * float(col) * PHONE_STEP.x, o.y + float(row) * PHONE_STEP.y)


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
		if m.mesh == null or m.mesh.has_meta(THIN) or _flat(m):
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
	var end := ceilf((DESK_W * 0.5 - absf(out.x)) / PAPER_END_STEP) * PAPER_END_STEP
	# (where no way lays its folds, the first)
	_paper_baked = {}
	for lean in PAPER_LEANS:
		var baked := Fanfold.baked(paper_scene(t.node, slot, out.y, end, float(lean)))
		if _paper_baked.is_empty() or bool(baked["laid"]):
			_paper_baked = baked
		if bool(baked["laid"]):
			break
	var r := RandomNumberGenerator.new()
	r.seed = hash([_seed, "heap"])
	paper_from = snappedf(r.randf() * 2.0 * SHEET.y, 0.001)
	paper = MeshInstance3D.new()
	paper.name = "Paper"
	var strip := ArrayMesh.new()
	strip.set_meta(THIN, true)
	paper.mesh = strip
	paper.position = slot
	t.node.add_child(paper)
	feed_paper(0.0)
	heap = Node3D.new()
	heap.name = "Heap"
	var under := xf * (slot + Vector3(0.0, 0.0, -(end + HEAP_GAP + SHEET.y * 0.5)))
	heap.position = Vector3(under.x, 0.0, under.z)
	root.add_child(heap)
	var layers := int(HEAP_H / HEAP_LAYER)
	for k in layers:
		var y := float(k) * HEAP_LAYER
		var m := put(heap, box(Vector3(SHEET.x, HEAP_LAYER, SHEET.y)), _mats["paper"],
			Vector3(r.randf_range(-0.015, 0.015), y + HEAP_LAYER * 0.5, r.randf_range(-0.012, 0.012)),
			Vector3(0, 90 + r.randf_range(-4.0, 4.0), 0))
		m.name = "Layer %d" % k
	heap_top = put(heap, box(Vector3(SHEET.x, HEAP_LAYER, SHEET.y)), _mats["paper"], Vector3(0, HEAP_H + HEAP_LAYER * 0.5, 0),
		Vector3(0, 90, 0))
	_body("printer", t.node)
	# everywhere the paper goes as it feeds is the printer's too: over the desk a part of it (high over the desk, so a cable
	# goes under it), what hangs past the desk's end and drapes over it another ([constant PAPER_DRAPE]), and with the heap what
	# no root grows through ([DispatchRoots])
	var over := PackedVector3Array()
	var past := PackedVector3Array()
	for q in Fanfold.swept(_paper_baked):
		for x in [-SHEET.x * 0.5, SHEET.x * 0.5]:
			var w := xf * (slot + Vector3(float(x), q.y, -q.x))
			if q.x < end - PAPER_DRAPE:
				over.append(w)
			else:
				past.append(w)
	for pts in [over, past]:
		if (pts as PackedVector3Array).size() >= 3:
			var part := _part_of(pts)
			(_parts["printer"] as Array).append(part)
			(_blocks["printer"] as Array).append(_block(part["box"], Transform3D.IDENTITY))
			bodies["printer"] = (bodies["printer"] as AABB).merge(part["box"])
			clear.append(part["box"])
	clear.append(bounds(heap))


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
	var front: Array = Fanfold.arrays(Fanfold.profile(_paper_baked, at), SHEET.x, 1.0 / paper_length())
	strip.clear_surfaces()
	strip.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, front)
	strip.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, Fanfold.turned(front))
	strip.surface_set_material(0, paper_print if paper_print != null else _mats["paper"])
	strip.surface_set_material(1, _mats["paper"])
	return at


## How much of the paper its picture shows ([constant PrinterPart.PAPER_SIZE]), from the slot back (m).
static func paper_length() -> float:
	return float(PrinterPart.PAPER_SIZE.y) / (PrinterPart.PAPER_LINE * float(PrinterPart.PAPER_FOLD)) * SHEET.y


## The printer's paper's scene ([method Fanfold.bake]) in its own plane (x out behind the slot, toward the desk's end; y up from
## it): make [param node] with its `slot` at [param slot] (its own space), standing with the slot [param high] over the floor and
## [param end] short of the desk's end (m), the paper leaving it [param lean] degrees back from straight up - what of the make it
## lies on, the desk, the heap past the desk's end and the floor.
static func paper_scene(node: Node3D, slot: Vector3, high: float, end: float, lean: float) -> Dictionary:
	var solids := []
	_side_outlines(node, Transform3D.IDENTITY, slot, solids)
	var floor_y := snappedf(-high, 0.001)
	var desk_y := snappedf(DESK_Y - high, 0.001)
	solids.append(PackedVector2Array([Vector2(-2.0, floor_y), Vector2(end, floor_y), Vector2(end, desk_y),
		Vector2(-2.0, desk_y)]))
	var top := snappedf(HEAP_H + HEAP_LAYER - high, 0.001)
	var exit := Vector2(sin(deg_to_rad(lean)), cos(deg_to_rad(lean))).snappedf(0.0001)
	return {"exit": exit, "solids": solids, "heap": Vector2(end + HEAP_GAP, top), "floor": floor_y, "panel": SHEET.y,
		"links": PAPER_LINKS}


## What of [param n]'s meshes the paper lies on, in the paper's own plane ([Fanfold]: x out behind [param slot], y up from it):
## each mesh the strip passes over, its outline from the side, placed by [param xf] in the printer's own space.
static func _side_outlines(n: Node3D, xf: Transform3D, slot: Vector3, out: Array) -> void:
	var mi := n as MeshInstance3D
	if mi != null and mi.mesh != null and not mi.mesh.has_meta(THIN) and not _flat(mi):
		var side := PackedVector2Array()
		var lo := INF
		var hi := -INF
		for q in xf * mi.mesh.get_faces():
			lo = minf(lo, q.x)
			hi = maxf(hi, q.x)
			side.append(Vector2(slot.z - q.z, q.y - slot.y))
		if side.size() >= 3 and lo < SHEET.x * 0.5 - 0.01 and hi > -SHEET.x * 0.5 + 0.01:
			var hull := _thinned(Geometry2D.convex_hull(side))
			if hull.size() >= 3:
				out.append(hull)
	for c in n.get_children():
		var c3 := c as Node3D
		if c3 != null:
			_side_outlines(c3, xf * c3.transform, slot, out)


## Outline [param hull] with the points that turn it less than 2 mm left out, each told to the millimeter.
static func _thinned(hull: PackedVector2Array) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for q in hull:
		var s := q.snappedf(0.001)
		if pts.is_empty() or not s.is_equal_approx(pts[pts.size() - 1]):
			pts.append(s)
	if pts.size() > 1 and pts[0].is_equal_approx(pts[pts.size() - 1]):
		pts.remove_at(pts.size() - 1)
	var cut := true
	while cut and pts.size() > 3:
		cut = false
		for i in pts.size():
			var a := pts[(i - 1 + pts.size()) % pts.size()]
			var c := pts[(i + 1) % pts.size()]
			if absf((c - a).cross(pts[i] - a)) < 0.002 * maxf((c - a).length(), 1.0e-6):
				pts.remove_at(i)
				cut = true
				break
	return pts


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


## The satellite's flat monitor on an arm, low over the printer and the security monitor at the phones' end of the desk: its
## clamp on the desk's back edge where it is free nearest behind the panel, a short post, two segments bent up at the elbow
## and a head holding the panel, turned to the chair. Of the places it may hold it ([constant ARM_X], [constant ARM_Z],
## [constant ARM_H]) it takes the one where most of its glass is seen - from the chair and from its own close-up - hiding
## none of the faces round it, clamp, arm and panel clear of everything standing and the arm short ([method _arm_misfit]).
func _satellite() -> void:
	var panel := _rig("satellite")
	var pb: AABB = panel.built.get("size", AABB())
	if pb.has_volume():
		_sat_panel = pb.size
	if panel.face("screen") != null:
		_sat_glass = panel.face_size("screen")
	var side := -flip
	var r := RandomNumberGenerator.new()
	r.seed = hash([_seed, "satellite arm"])
	var sights := _sights()
	var free: Array = []
	var cx := 0.12
	while cx < DESK_W * 0.5 - 0.04:
		var at_edge := Vector2(side * cx, FAR + 0.04)
		if not _clamp_in(at_edge):
			free.append(at_edge)
		cx += ARM_CLAMP_STEP
	var best := INF
	var best_xf := Transform3D()
	var best_clamp := Vector2(side * 0.3, FAR + 0.04)
	for x in ARM_X:
		for z in ARM_Z:
			for h in ARM_H:
				var c := Vector3(side * float(x), DESK_Y + float(h), float(z))
				var b := Basis.looking_at(c - EYE, Vector3.UP).rotated(Vector3.UP,
					deg_to_rad(r.randf_range(-JITTER_TURN, JITTER_TURN)))
				var xf := Transform3D(b, c)
				var head := xf * Vector3(0, 0, -_sat_panel.z * 0.5 - 0.05)
				var clamp := best_clamp
				var near := INF
				for f in free:
					var dd := (f as Vector2).distance_to(Vector2(head.x, head.z))
					if dd < near:
						near = dd
						clamp = f
				var bad := _arm_misfit(xf, clamp, sights, best) + r.randf() * 0.01
				if bad < best:
					best = bad
					best_xf = xf
					best_clamp = clamp
	at["satellite"] = best_clamp
	var s := Node3D.new()
	s.name = "Satellite"
	root.add_child(s)
	# the panel's make held by its middle where the arm holds it
	panel.node.transform = best_xf * Transform3D(Basis.IDENTITY, -(panel.built.get("size", AABB()) as AABB).get_center())
	s.add_child(panel.node)
	rigs["satellite"] = panel
	_arm(s, _arm_fold(best_xf, best_clamp), best_clamp, best_xf)
	screens["satellite"] = {"mesh": panel.face("screen"), "rig": panel, "node": panel.node}
	_body("satellite", s)
	_faces["satellite"] = _read("satellite")


## The arm under [param parent], its [param joints] ([method _arm_joints]) from its clamp at [param clamp] to the panel standing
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
	_rod(parent, head, xf * Vector3(0, 0, -_sat_panel.z * 0.5 - 0.01), metal, Vector2(0.018, 0.018))


## Where the arm bends to hold a panel standing as [param xf] from its clamp at [param clamp]: the post's top (a little below
## the head), the elbow and the head behind the panel - or [] where it does not reach. Its segments are long enough that the
## elbow always bends: up over the line between them, as a monitor arm's does, leaning [param lean] to the side (away from the
## chair where it is more than nought, toward it where less).
func _arm_joints(xf: Transform3D, clamp: Vector2, lean: float = ARM_LEANS[0]) -> Array:
	var head := xf * Vector3(0, 0, -_sat_panel.z * 0.5 - 0.05)
	var top := Vector3(clamp.x, head.y - ARM_DROP, clamp.y)
	var span := head - top
	var d := span.length()
	if d > ARM_LEN * 2.0 or d < 0.05:
		return []
	var len := maxf(ARM_LEN * 0.4, d * 0.62)
	var dir := span / d
	var up := (Vector3.UP - dir * dir.y).normalized()
	var across := Vector3(span.z, 0.0, -span.x).normalized()
	if across.z > 0.0:
		across = -across
	var bend := (up * 0.8 + across * lean).normalized()
	bend = (bend - dir * bend.dot(dir)).normalized()
	var elbow := (top + head) * 0.5 + bend * sqrt(maxf(len * len - d * d * 0.25, 0.0))
	return [top, elbow, head]


## The arm's [param joints] meeting anything standing or off the desk's top (where the roots hang): how many points along it
## do, a point every few centimeters.
func _arm_in(joints: Array) -> int:
	var n := 0
	for i in 2:
		var a: Vector3 = joints[i]
		var b: Vector3 = joints[i + 1]
		for k in 9:
			var p := a.lerp(b, float(k) / 8.0)
			if p.z < FAR - ARM_BEHIND or absf(p.x) > DESK_W * 0.5:
				n += 1
				continue
			var sq := PackedVector2Array([Vector2(p.x - 0.02, p.z - 0.02), Vector2(p.x + 0.02, p.z - 0.02),
				Vector2(p.x + 0.02, p.z + 0.02),
				Vector2(p.x - 0.02, p.z + 0.02)])
			for o in bodies:
				if (bodies[o] as AABB).grow(0.02).has_point(p) and _meets(sq, p.y - 0.02, p.y + 0.02, _parts[o]):
					n += 1
	return n


## How many points along the arm's [param joints] are within the outline of the panel standing as [param xf] (and [constant
## ARM_CLEAR] round it) but not behind its back by that much: in it, or across its glass. None, and the arm holds it from behind.
func _arm_through(joints: Array, xf: Transform3D) -> int:
	if joints.is_empty():
		return 0
	var to_panel := xf.affine_inverse()
	var half := _sat_panel * 0.5
	var n := 0
	for i in 2:
		for k in 17:
			var p: Vector3 = to_panel * (joints[i] as Vector3).lerp(joints[i + 1] as Vector3, float(k) / 16.0)
			if absf(p.x) < half.x + ARM_CLEAR and absf(p.y) < half.y + ARM_CLEAR and p.z > -half.z - ARM_CLEAR:
				n += 1
	return n


## Whether a clamp at [param clamp] (and its post) meets anything standing.
func _clamp_in(clamp: Vector2) -> bool:
	var sq := PackedVector2Array([clamp + Vector2(-0.03 - PACK_MARGIN, -0.04), clamp + Vector2(0.03 + PACK_MARGIN, -0.04),
		clamp + Vector2(0.03 + PACK_MARGIN, 0.035 + PACK_MARGIN), clamp + Vector2(-0.03 - PACK_MARGIN, 0.035 + PACK_MARGIN)])
	for o in bodies:
		if _meets(sq, DESK_Y, DESK_Y + 0.5, _parts[o]):
			return true
	return false


## The arm's joints for a panel standing as [param xf]: the elbow leaning each way of [constant ARM_LEANS] in turn, the first
## clear of what stands there and of the panel itself ([method _arm_in], [method _arm_through]) - with none, the one that meets
## least; [] where it does not reach.
func _arm_fold(xf: Transform3D, clamp: Vector2) -> Array:
	var best: Array = []
	var least := 1 << 30
	for lean in ARM_LEANS:
		var joints := _arm_joints(xf, clamp, float(lean))
		if joints.is_empty():
			return joints
		var meets := _arm_in(joints) + _arm_through(joints, xf)
		if meets == 0:
			return joints
		if meets < least:
			least = meets
			best = joints
	return best


## How badly the satellite's panel stands as [param xf] on its arm from [param clamp]: out of the arm's reach, or panel or
## arm in something standing, outweigh the share of its glass hidden - from the chair and from its close-up - or out of the
## chair's picture ([method in_frame]), what it hides of each face in [param sights] past what that face allows, and how
## far the arm reaches ([constant ARM_REACH_COST]). Past [param beat] it stops counting.
func _arm_misfit(xf: Transform3D, clamp: Vector2, sights: Array, beat := INF) -> float:
	var joints := _arm_fold(xf, clamp)
	if joints.is_empty():
		return 10000.0
	var bad := 0.0
	var panel := _block(AABB(-_sat_panel * 0.5, _sat_panel), xf)
	var corners := PackedVector3Array()
	var flat := PackedVector2Array()
	for i in 8:
		var w: Vector3 = xf * (panel["box"] as AABB).get_endpoint(i)
		corners.append(w)
		flat.append(Vector2(w.x, w.z))
	var lo := INF
	var hi := -INF
	for w in corners:
		lo = minf(lo, w.y)
		hi = maxf(hi, w.y)
	var grown := Geometry2D.offset_polygon(Geometry2D.convex_hull(flat), PACK_MARGIN)
	var room := (panel["world"] as AABB).grow(PACK_MARGIN)
	for o in bodies:
		if room.intersects(bodies[o]) and _meets(grown[0], lo - PACK_MARGIN, hi + PACK_MARGIN, _parts[o]):
			bad += 1000.0
	bad += 1000.0 * (_arm_in(joints) + _arm_through(joints, xf))
	# a short arm, low behind the panel
	bad += ((joints[2] as Vector3) - (joints[0] as Vector3)).length() * ARM_REACH_COST
	if bad >= beat:
		return bad
	var pts := PackedVector3Array()
	for i in 5:
		for j in 3:
			pts.append(xf * Vector3((0.2 * i - 0.4) * _sat_glass.x, (0.35 * j - 0.35) * _sat_glass.y, _sat_panel.z * 0.5 + 0.001))
	for eye in [EYE, _glass_eye(xf * Vector3(0, 0, _sat_panel.z * 0.5), xf.basis.z)]:
		var mine := _sight(pts, eye, "satellite")
		for o in bodies:
			bad += hidden(_blocks[o], mine)
	bad += 1.0 - in_frame(pts, spot_of("home"))
	for sg in sights:
		bad += maxf(hidden([panel], sg) - float(sg["most"]), 0.0)
	return bad


## The share of [param points] inside the picture a camera at [param spot] ([method spot_of]) takes, its lens [constant
## FRAME_ASPECT] wide for its height.
static func in_frame(points: PackedVector3Array, spot: Dictionary) -> float:
	var eye: Vector3 = spot["eye"]
	var f := ((spot["aim"] as Vector3) - eye).normalized()
	var right := f.cross(Vector3.UP).normalized()
	var up := right.cross(f)
	var t := tan(deg_to_rad(float(spot["fov"]) * 0.5))
	var n := 0
	for p in points:
		var v := p - eye
		var z := v.dot(f)
		if z > 0.0 and absf(v.dot(up)) <= t * z and absf(v.dot(right)) <= t * FRAME_ASPECT * z:
			n += 1
	return float(n) / maxf(float(points.size()), 1.0)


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
	var e := c + nrm * 0.55 + Vector3(0, 0.06, 0) + (EYE - c).normalized() * 0.05
	return EYE + (e - EYE).limit_length(0.42)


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
		for l in lt.lights():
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


## The patch panel's cables ([method lay_cables]): each a soft cord ([Rope]) from one of its sockets, laid first as a hand would
## lay it - round everything standing on the desk ([method _desk_grid]), along its back where it can, beside the cables laid
## before it - wandering a little where it has room ([method _roomy]), then let fall and settled: draped over the roots lying in
## its way and those beside the desk ([param lying], [param hanging]: [member DispatchRoots.lying], [member
## DispatchRoots.hanging]) and over the cables laid before it where it crosses them, resting on the desk, never through what
## stands there. It runs to a thing that takes a cable ([constant CABLED]), plugged into the part it stands on, on the side that
## faces the panel ([method ports_of]); the sockets go to the things in order from the left. The rest are laid round the panel to
## the desk's far edge and fall over it, down out of sight. Laid again whenever the roots are known.
func lay_cables(lying: Array = [], hanging: Array = []) -> void:
	for n in _cable_nodes:
		if is_instance_valid(n):
			(n as Node).free()
	_cable_nodes = []
	cable_paths = []
	if not things.has("patch"):
		return
	var pp: Vector3 = _desk_pos(at_of("patch"))
	var r := RandomNumberGenerator.new()
	r.seed = hash([_seed, "patch"])
	var ports: Array = []             # each thing's ports, the likeliest first
	for k in CABLED:
		var some := ports_of(k, Vector2(pp.x, pp.z), r)
		if not some.is_empty():
			ports.append(some)
	ports.sort_custom(func(a: Array, b: Array) -> bool: return ((a[0] as Dictionary)["at"] as Vector3).x < ((b[0] as Dictionary)["at"] as Vector3).x)
	var grid := _desk_grid()
	var low := DESK_Y + CABLE_R
	var solids := _cable_solids()
	var caps := _cable_capsules(lying + hanging)
	var roots_caps := caps.duplicate()
	_over_roots_dear(grid, caps)
	var panel_front: float = pp.z + 0.025
	# each socket's plug, which the other cables keep clear of
	var stubs: Array = []
	for k in CABLES:
		var s0 := pp + Vector3(-0.19 + float(k) * 0.034, 0.03, 0.026)
		stubs.append([s0, s0 + Vector3(0.0, 0.0, CABLE_PLUG), CABLE_R + CABLE_GAP])
	for k in CABLES:
		var a := pp + Vector3(-0.19 + float(k) * 0.034, 0.03, 0.026)
		var from := Vector2(a.x, panel_front + CABLE_PLUG + CABLE_ROOM)
		var pts: Array = [a, a + Vector3(0.0, 0.0, CABLE_PLUG)]
		var laid := false
		var plug_out := Vector3.ZERO      # the way the cable comes out of the port it is plugged into
		for port in (ports[k] if k < ports.size() else []):
			var at: Vector3 = (port as Dictionary)["at"]
			var out: Vector3 = (port as Dictionary)["out"]
			var near := Vector3(at.x, low, at.z) + out * 0.03
			if _in_capsules(at + out * CABLE_PLUG, caps, CABLE_R) or _in_capsules(near, caps, CABLE_R):
				continue                    # (a root pressed against that side)
			var way := _lay(grid, from, Vector2(near.x, near.z),
				maxf(maxf(near.z, from.y), float(port.get("front", near.z)) + CABLE_ROOM) + CABLE_AHEAD, true)
			if way.is_empty():
				continue
			for q in way:
				pts.append(Vector3((q as Vector2).x, low, (q as Vector2).y))
			# into its port level, as a plug goes in: straight out of it, then down to the desk
			pts.append(at + out * CABLE_PLUG)
			pts.append(at)
			plug_out = out
			laid = true
			break
		if not laid:
			# round the panel to the desk's far edge beside it and over the edge, down out of sight: on its own side where the way
			# along the edge there crosses no root, else on the other, else where it was going
			var side := signf(a.x - pp.x + 0.001)
			var off := 0.24 + 0.012 * float(maxi(k - ports.size(), 0)) + r.randf_range(0.0, 0.03)
			var edge_x := pp.x + side * off
			var found := false
			for way_side in [side, -side]:
				for step in 12:
					var x: float = pp.x + way_side * (off + 0.025 * float(step))
					if absf(x) > DESK_W * 0.5 - 0.05:
						break
					if not _edge_crosses_root(pp.x + way_side * 0.22, x, roots_caps):
						edge_x = x
						found = true
						break
				if found:
					break
			var way := _lay(grid, from, Vector2(edge_x, FAR + 0.012))
			for q in way:
				pts.append(Vector3((q as Vector2).x, low, (q as Vector2).y))
			var x := (way[way.size() - 1] as Vector2).x if not way.is_empty() else edge_x
			pts.append(Vector3(x, low + 0.003, FAR - 0.004))
			pts.append(Vector3(x, DESK_Y - 0.02, FAR - 0.014))
			pts.append(Vector3(x + r.randf_range(-0.03, 0.03), DESK_Y - 0.34, FAR - 0.03))
		# a rope laid along that way, as long as it and a little over it, let fall and settled on what is under it ([Rope]) (along
		# the way as laid - a curve drawn through its corners can overshoot into a loop the rope would keep - each corner on the
		# desk's top turned on an arc of the rope's least bend and set out from what it turns round so the arc clears it ([method
		# _stood_off]), the rest - over an edge, up to a plug - rounded off; no longer than its way, or what lies flat on the desk
		# takes the extra in ripples)
		var way := _floored(PackedVector3Array(_stood_off(pts, low, 2)), low)
		var rope := Rope.resampled(Rope.rounded(Rope.filleted(way, _bend(), 2, CABLE_FILLET_STEP, _flat_corners(way, low)),
			CABLE_ROUND,
			2, 2), CABLE_LINK)
		var laid_rope := rope
		rope = _roomy(Rope.meandered(rope, CABLE_MEANDER.x, CABLE_MEANDER.y, r.randf_range(0.0, TAU), CABLE_PLUG + CABLE_LINK
			* 2.0),
			laid_rope, grid)
		# (never wandered off the desk: what was laid on its top stays on it, back from its edges - a point laid nearer an edge
		# than that never pulled back from it, which would hook the cable where it goes over)
		for i in rope.size():
			var was := laid_rope[i]
			if was.y <= low + 0.01 and _on_desk(was):
				rope[i].z = clampf(rope[i].z, minf(was.z, FAR + CABLE_EDGE_KEEP), maxf(was.z, NEAR - CABLE_EDGE_KEEP))
				rope[i].x = clampf(rope[i].x, minf(was.x, -DESK_W * 0.5 + CABLE_EDGE_KEEP),
					maxf(was.x, DESK_W * 0.5 - CABLE_EDGE_KEEP))
		for i in range(1, rope.size() - 1):
			rope[i].y += CABLE_DROP
		rope = Rope.lifted_over(rope, caps, CABLE_R)
		# the first link straight out of its socket, the last straight out of its port: held so, the bend begins past them
		rope[1] = rope[0] + Vector3(0.0, 0.0, 1.0) * rope[0].distance_to(rope[1])
		if laid:
			var n := rope.size()
			rope[n - 2] = rope[n - 1] + plug_out * rope[n - 1].distance_to(rope[n - 2])
		# held at its socket, and at its port where it is plugged in, straight for a link out of each as a plug holds it; one
		# fallen over the edge held where it crosses it and where it hangs down out of sight, so its weight never pulls the rest
		# taut
		var pins := [0, 1, rope.size() - 2, rope.size() - 1] if laid else [0, 1, rope.size() - 1]
		if not laid:
			# and where it goes over the edge, so what hangs never drags what lies on the desk
			for i in range(2, rope.size() - 1):
				if rope[i].z < FAR:
					pins.append(i)
					break
		var settled := Rope.settle(rope, pins, CABLE_R, CABLE_STIFF, solids, caps + stubs.slice(0, k) + stubs.slice(k + 1), 0.0,
			0.0,
			CABLE_GAP)
		# what the next cables lie on: this one, where it crosses their way
		for i in settled.size() - 1:
			caps.append([settled[i], settled[i + 1], CABLE_R + CABLE_GAP])
		var path := curve(Array(settled), 3)
		cable_paths.append(path)
		var mat: Material = _mats["cable_blue"] if k % 2 == 0 else _mats["cable_yellow"]
		_cable_nodes.append(put(root, tube(path, CABLE_R, 6), mat, Vector3.ZERO))


## Whether the way along the desk's far edge from [param x0] to [param x1] passes a root of [param roots] ([constant
## CABLE_EDGE_CLEAR]), or the cable falling over the edge at [param x1] would.
static func _edge_crosses_root(x0: float, x1: float, roots: Array) -> bool:
	var n := maxi(1, ceili(absf(x1 - x0) / 0.01))
	for i in n + 1:
		var x := lerpf(x0, x1, float(i) / float(n))
		if _in_capsules(Vector3(x, DESK_Y + 0.01, FAR + 0.02), roots, CABLE_EDGE_CLEAR if i == n else 0.01):
			return true
	return false


## Whether [param p] is within [param radius] of a capsule of [param caps] (each `[from, to, radius]`).
static func _in_capsules(p: Vector3, caps: Array, radius: float) -> bool:
	for c in caps:
		var a: Vector3 = c[0]
		var b: Vector3 = c[1]
		var ab := b - a
		var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-9), 0.0, 1.0)
		if p.distance_to(a + ab * t) < float(c[2]) + radius:
			return true
	return false


## What a cable lies on and keeps out of ([Rope]): the desk's top, every part on it by its own outline from its foot to its top,
## and what fills the air beside it (the printer's paper and its heap).
func _cable_solids() -> Array:
	# (the desk as a deep block: a cable pulled hard into its top always comes out on top, never through)
	var out: Array = [AABB(Vector3(-DESK_W * 0.5, DESK_Y - 0.5, FAR), Vector3(DESK_W, 0.5, NEAR - FAR))]
	for k in _parts:
		for part in _parts[k]:
			var pd: Dictionary = part
			# (what stands on the desk reaches down into it, so a cable caught under its foot leaves by its side, never between
			# them)
			var lo := float(pd["lo"])
			if lo <= DESK_Y + 0.003:
				lo = DESK_Y - 0.5
			if (pd["outline"] as PackedVector2Array).size() >= 3:
				out.append({"outline": pd["outline"], "lo": lo, "hi": pd["hi"]})
			else:
				out.append(pd["box"])
	out.append_array(clear)
	return out


## [param pts] (a cable's way as [method lay_cables] lays it, [param low] its height on the desk) with each corner it turns on the
## desk set out from what it turns round, as far as the corner's arc ([method Rope.filleted], the rope's least bend) then
## passes clear of it - a rounding cut into a thing is pushed back out against the thing's own corner as the rope settles, and
## kinks there - and only where the way it then takes is clear too; its first and last [param keep] points as they are.
func _stood_off(pts: Array, low: float, keep: int) -> Array:
	var near: Array = []                  # [bounds, outline] of each part standing at the cable's height, grown by its reach
	for k in _parts:
		for part in _parts[k]:
			var pd: Dictionary = part
			if float(pd["lo"]) > low + CABLE_R or (pd["outline"] as PackedVector2Array).size() < 3:
				continue
			for g in Geometry2D.offset_polygon(pd["outline"], CABLE_R + CABLE_GAP + CABLE_CORNER_SPARE):
				var poly: PackedVector2Array = g
				var bb := Rect2(poly[0], Vector2.ZERO)
				for q in poly:
					bb = bb.expand(q)
				near.append([bb, poly])
	var out := pts.duplicate()
	for i in range(keep, out.size() - keep):
		var a: Vector3 = out[i - 1]
		var b: Vector3 = out[i]
		var c: Vector3 = out[i + 1]
		if not _on_top(a, b, c, low) or _rounding_clear(a, b, c, near):
			continue
		var bis := Vector2(a.x - b.x, a.z - b.z).normalized() + Vector2(c.x - b.x, c.z - b.z).normalized()
		if bis.length() < 1e-4:
			continue
		var away := -bis.normalized()
		for step in range(1, CABLE_CORNER_STEPS + 1):
			var b2 := b + Vector3(away.x, 0.0, away.y) * (CABLE_CORNER_STEP * float(step))
			if _rounding_clear(a, b2, c, near) and _run_clear(a, b2, near) and _run_clear(b2, c, near):
				out[i] = b2
				break
	return out


## Whether the corner [param a] [param b] [param c] of a cable's way lies flat on the desk's top, at [param low].
static func _on_top(a: Vector3, b: Vector3, c: Vector3, low: float) -> bool:
	return absf(a.y - low) <= 0.001 and absf(b.y - low) <= 0.001 and absf(c.y - low) <= 0.001


## Which corners of [param way] (a cable's, [param low] its height on the desk) lie flat on the desk's top ([method _on_top]): one
## byte a point, for [method Rope.filleted].
static func _flat_corners(way: PackedVector3Array, low: float) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(way.size())
	for i in range(1, way.size() - 1):
		out[i] = int(_on_top(way[i - 1], way[i], way[i + 1], low))
	return out


## Whether the corner [param a] [param b] [param c] of a cable's way, turned as [method lay_cables] turns it, keeps out of every
## grown outline of [param near] ([method _stood_off]).
static func _rounding_clear(a: Vector3, b: Vector3, c: Vector3, near: Array) -> bool:
	var r := Rope.filleted(PackedVector3Array([a, b, c]), _bend(), 1, CABLE_FILLET_STEP)
	for i in range(1, r.size() - 2):
		if not _run_clear(r[i], r[i + 1], near):
			return false
	return true


## The least radius a cable bends round ([method Rope.least_bend]): what each corner of its way is turned on.
static func _bend() -> float:
	return Rope.least_bend(CABLE_R, CABLE_STIFF)


## Whether the straight run from [param a] to [param b] keeps on the desk's top and out of every grown outline of [param near]
## ([method _stood_off]), looked at every few millimeters.
static func _run_clear(a: Vector3, b: Vector3, near: Array) -> bool:
	var n := maxi(1, ceili(a.distance_to(b) / 0.004))
	for s in n + 1:
		var q := a.lerp(b, float(s) / float(n))
		var at := Vector2(q.x, q.z)
		if at.y < FAR + CABLE_EDGE_KEEP or at.y > NEAR - CABLE_EDGE_KEEP or absf(at.x) > DESK_W * 0.5 - CABLE_EDGE_KEEP:
			return false
		for one in near:
			if (one[0] as Rect2).has_point(at) and Geometry2D.is_point_in_polygon(at, one[1]):
				return false
	return true


## The roots of [param paths] ([member DispatchRoots.lying], [member DispatchRoots.hanging]) down at the desk - on its top, or
## just past its far edge where a cable falls over it - as capsules a cable lies over ([Rope]): each `[from, to, radius]`.
func _cable_capsules(paths: Array) -> Array:
	var near := AABB(Vector3(-DESK_W * 0.5 - 0.05, DESK_Y - 0.4, FAR - 0.12), Vector3(DESK_W + 0.1, 0.55, NEAR - FAR + 0.12))
	var out: Array = []
	for path in paths:
		var pts: PackedVector3Array = (path as Dictionary)["points"]
		var rad: PackedFloat32Array = (path as Dictionary)["radii"]
		for j in pts.size() - 1:
			if near.has_point(pts[j]) or near.has_point(pts[j + 1]):
				out.append([pts[j], pts[j + 1], maxf(rad[j], rad[j + 1]) + CABLE_GAP])
	return out


## The desk's top as a grid a cable is laid over ([constant CABLE_CELL] a cell): every cell under something standing on the desk
## (a part whose foot is on it, a little round it) closed, and each cell dearer the nearer the desk's front it is, so a cable
## keeps to the back where it can.
func _desk_grid() -> AStarGrid2D:
	var g := AStarGrid2D.new()
	var cols := ceili(DESK_W / CABLE_CELL)
	var rows := ceili((NEAR - FAR) / CABLE_CELL)
	g.region = Rect2i(0, 0, cols, rows)
	g.cell_size = Vector2.ONE
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	g.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	g.update()
	for row in rows:
		var w := 1.0 + CABLE_FRONT * float(row) / float(rows)
		for col in cols:
			g.set_point_weight_scale(Vector2i(col, row), w)
			# (never along the very back edge or an end, where a nudge would tip a cable over it)
			var c := _at_cell(Vector2i(col, row))
			if c.y < FAR + CABLE_EDGE_ROOM or absf(c.x) > DESK_W * 0.5 - CABLE_EDGE_ROOM:
				g.set_point_solid(Vector2i(col, row), true)
	for k in _parts:
		for part in _parts[k]:
			var pd: Dictionary = part
			if float(pd["lo"]) > DESK_Y + 0.05 or (pd["outline"] as PackedVector2Array).size() < 3:
				continue
			for poly in Geometry2D.offset_polygon(pd["outline"], CABLE_ROOM):
				var outline: PackedVector2Array = poly
				var bb := Rect2(outline[0], Vector2.ZERO)
				for q in outline:
					bb = bb.expand(q)
				var c0 := _cell(bb.position)
				var c1 := _cell(bb.end)
				for row in range(maxi(c0.y, 0), mini(c1.y, rows - 1) + 1):
					for col in range(maxi(c0.x, 0), mini(c1.x, cols - 1) + 1):
						if Geometry2D.is_point_in_polygon(_at_cell(Vector2i(col, row)), outline):
							g.set_point_solid(Vector2i(col, row), true)
	return g


## The cells of [param grid] under a root of [param caps] ([method _cable_capsules]) made dearer the higher it stands off the desk
## there, so a cable is laid over a root where it is lowest and round where it stands up, as a hand would lay it - never under one
## (one well over the desk it passes beneath).
func _over_roots_dear(grid: AStarGrid2D, caps: Array) -> void:
	var dear := {}
	for c in caps:
		var a: Vector3 = c[0]
		var b: Vector3 = c[1]
		var rad := float(c[2])
		var n := maxi(1, ceili(a.distance_to(b) / CABLE_CELL))
		for i in n + 1:
			var q := a.lerp(b, float(i) / float(n))
			if q.y - rad > DESK_Y + 0.08:
				continue
			var top := q.y + rad - DESK_Y
			var w := 1.0 + pow(maxf(top, 0.0) / 0.02, 2.0)
			var reach := rad + CABLE_ROOM
			var c0 := _cell(Vector2(q.x - reach, q.z - reach))
			var c1 := _cell(Vector2(q.x + reach, q.z + reach))
			for row in range(maxi(c0.y, 0), mini(c1.y, grid.region.size.y - 1) + 1):
				for col in range(maxi(c0.x, 0), mini(c1.x, grid.region.size.x - 1) + 1):
					var cell := Vector2i(col, row)
					if _at_cell(cell).distance_to(Vector2(q.x, q.z)) <= reach:
						dear[cell] = maxf(float(dear.get(cell, 1.0)), w)
	for cell in dear:
		grid.set_point_weight_scale(cell, grid.get_point_weight_scale(cell) * float(dear[cell]))


## A cable laid over [param grid] from [param from] to [param to] (on the desk, x and z): the way round what stands there, its
## corners cut where nothing is in the way, ending at [param to] - and the cells it lies on made dearer, so the next lies beside
## it. [] where there is no way, or where the way comes further forward than [param ahead] (z): a cable is never laid round the
## front of what stands before it; or, [param exact], where [param to] itself is closed (a side of a thing that faces into
## another).
func _lay(grid: AStarGrid2D, from: Vector2, to: Vector2, ahead := INF, exact := false) -> Array:
	if exact and (not grid.region.has_point(_cell(to)) or grid.is_point_solid(_cell(to))):
		return []
	var c0 := _free_near(grid, _cell(from))
	var c1 := _free_near(grid, _cell(to))
	if c0.x < 0 or c1.x < 0:
		return []
	var cells := grid.get_id_path(c0, c1)
	if cells.is_empty() or cells.any(func(c: Vector2i) -> bool: return _at_cell(c).y > ahead):
		return []
	for c in cells:
		grid.set_point_weight_scale(c, grid.get_point_weight_scale(c) + CABLE_BESIDE)
	# its corners cut: from each point, on to the furthest it can see straight
	var out: Array = [_at_cell(cells[0])]
	var i := 0
	while i < cells.size() - 1:
		var j := cells.size() - 1
		while j > i + 1 and not _clear(grid, cells[i], cells[j]):
			j -= 1
		out.append(_at_cell(cells[j]))
		i = j
	out[out.size() - 1] = to
	return out


## [param wandered] (a cable's way [param laid] wandered, [method Rope.meandered]) kept as laid wherever its wander would take it
## where [param grid] ([method _desk_grid]) has no room - beside a thing, or by the desk's edges - and faded back to its wander
## over [constant CABLE_MEANDER_FADE] links either side: what it lies along it lies straight beside, never pressed into it, so
## the rope settles with no length to spare there to fold into a knot.
static func _roomy(wandered: PackedVector3Array, laid: PackedVector3Array, grid: AStarGrid2D) -> PackedVector3Array:
	var n := wandered.size()
	var blocked := PackedByteArray()
	blocked.resize(n)
	for i in n:
		var c := _cell(Vector2(wandered[i].x, wandered[i].z))
		blocked[i] = int(grid.region.has_point(c) and grid.is_point_solid(c))
	var out := wandered.duplicate()
	for i in n:
		var room := 1.0
		for j in range(maxi(i - CABLE_MEANDER_FADE, 0), mini(i + CABLE_MEANDER_FADE, n - 1) + 1):
			if blocked[j] != 0:
				room = minf(room, float(absi(j - i)) / float(CABLE_MEANDER_FADE + 1))
		out[i] = laid[i] + (wandered[i] - laid[i]) * smoothstep(0.0, 1.0, room)
	return out


## Whether the cells between [param a] and [param b] (in a straight line) are all open on [param grid].
static func _clear(grid: AStarGrid2D, a: Vector2i, b: Vector2i) -> bool:
	var n := maxi(absi(b.x - a.x), absi(b.y - a.y))
	for s in range(1, n):
		var c := Vector2i(roundi(lerpf(a.x, b.x, float(s) / float(n))), roundi(lerpf(a.y, b.y, float(s) / float(n))))
		if grid.is_point_solid(c):
			return false
	return true


## The open cell of [param grid] nearest [param c] (within 6 cells), or (-1, -1).
static func _free_near(grid: AStarGrid2D, c: Vector2i) -> Vector2i:
	var region := grid.region
	for ring in 7:
		for dy in range(-ring, ring + 1):
			for dx in range(-ring, ring + 1):
				if maxi(absi(dx), absi(dy)) != ring:
					continue
				var q := c + Vector2i(dx, dy)
				if region.has_point(q) and not grid.is_point_solid(q):
					return q
	return Vector2i(-1, -1)


## The cell of [method _desk_grid] a place on the desk (x, z) falls in, and the middle of a cell.
static func _cell(p: Vector2) -> Vector2i:
	return Vector2i(floori((p.x + DESK_W * 0.5) / CABLE_CELL), floori((p.y - FAR) / CABLE_CELL))


static func _at_cell(c: Vector2i) -> Vector2:
	return Vector2((float(c.x) + 0.5) * CABLE_CELL - DESK_W * 0.5, (float(c.y) + 0.5) * CABLE_CELL + FAR)


## Where a cable may plug into thing [param k] ([constant CABLED]), the likeliest first ([] where the desk has none): each `{at,
## out}` - on the part it stands on (of its parts on the desk, one whose foot is lowest and which reaches nearest the panel at
## [param panel]: the case of a terminal, the base of a lamp), on stretches of that part's outline facing other ways: its own back
## first (the way its make faces turned about), then its sides, never its front nor a side the chair sees ([constant PORT_FRONT])
## - a cable goes round to the back of what it plugs into, as one does; of two alike, the one facing the panel and a long one
## first. A little way along it ([param r]), half its height up (at most 3 cm) and just inside it; `out` the way that stretch
## faces, along the desk; `front` how far toward the chair that part comes (z), which a cable may go round it as far as.
func ports_of(k: String, panel: Vector2, r: RandomNumberGenerator) -> Array:
	var parts: Array = (_parts.get(k, []) as Array).filter(func(p: Dictionary) -> bool: return float(p["lo"]) >= DESK_Y - 0.02)
	if parts.is_empty():
		return []
	var lowest := INF
	for part in parts:
		lowest = minf(lowest, float((part as Dictionary)["lo"]))
	var best: Dictionary = {}
	var nearest := INF
	for part in parts:
		var pd: Dictionary = part
		if float(pd["lo"]) > lowest + 0.02 or float(pd["hi"]) - float(pd["lo"]) < 0.006 \
			or (pd["outline"] as PackedVector2Array).size() < 3:
			continue
		var b: AABB = pd["box"]
		var d := Vector2(clampf(panel.x, b.position.x, b.end.x), clampf(panel.y, b.position.z, b.end.z)).distance_to(panel)
		if d < nearest:
			nearest = d
			best = pd
	if best.is_empty():
		return []
	var hull: PackedVector2Array = best["outline"]
	var mid := Vector2.ZERO
	for q in hull:
		mid += q
	mid /= float(hull.size())
	var toward := (panel - mid).normalized() if panel.distance_to(mid) > 1e-4 else Vector2(0.0, -1.0)
	var rig: PropRig = rigs.get(k)
	var faces := rig.node.transform.basis.z if rig != null else Vector3.BACK
	var front := Vector2(faces.x, faces.z).normalized() if Vector2(faces.x, faces.z).length() > 1e-4 else Vector2(0.0, 1.0)
	var seen := (Vector2(EYE.x, EYE.z) - mid).normalized()
	var edges: Array = []             # [score, p0, p1, out]
	for i in hull.size():
		var p0: Vector2 = hull[i]
		var p1: Vector2 = hull[(i + 1) % hull.size()]
		var along := p1 - p0
		if along.length() < 0.001:
			continue
		var out := Vector2(along.y, -along.x).normalized()
		if out.dot((p0 + p1) * 0.5 - mid) < 0.0:
			out = -out
		if out.dot(front) > PORT_FRONT or out.dot(seen) > PORT_FRONT:
			continue
		edges.append([-out.dot(front) + 0.25 * out.dot(toward) + 0.2 * minf(along.length() / 0.1, 1.0), p0, p1, out])
	edges.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	var lo := float(best["lo"])
	var y := lo + clampf((float(best["hi"]) - lo) * 0.5, 0.004, 0.03)
	var out_ports: Array = []
	var tried: Array = []             # the ways the sides chosen face: each next one faces another way
	for e in edges:
		if out_ports.size() >= PORT_TRIES:
			break
		var facing: Vector2 = e[3]
		if tried.any(func(f: Vector2) -> bool: return f.angle_to(facing) < PORT_APART and f.angle_to(facing) > -PORT_APART):
			continue
		tried.append(facing)
		var at: Vector2 = (e[1] as Vector2).lerp(e[2], r.randf_range(0.3, 0.7)) - facing * 0.004
		out_ports.append({"at": Vector3(at.x, y, at.y), "out": Vector3(facing.x, 0.0, facing.y),
			"front": (best["box"] as AABB).end.z})
	return out_ports


## A smooth path through [param pts] (a Catmull-Rom curve, [param per] points between each two), from the first to the last.
static func curve(pts: Array, per := 6) -> PackedVector3Array:
	var out := PackedVector3Array()
	if pts.size() < 2:
		for p in pts:
			out.append(p)
		return out
	for i in pts.size() - 1:
		var p0: Vector3 = pts[maxi(i - 1, 0)]
		var p1: Vector3 = pts[i]
		var p2: Vector3 = pts[i + 1]
		var p3: Vector3 = pts[mini(i + 2, pts.size() - 1)]
		for j in per:
			var t := float(j) / float(per)
			var t2 := t * t
			var t3 := t2 * t
			out.append(0.5
				* ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3)
				* t3))
	out.append(pts[pts.size() - 1])
	return out


## [param path] kept off the desk's top: nowhere on the desk lower than [param low] (a curve may dip between its points).
static func _floored(path: PackedVector3Array, low: float) -> PackedVector3Array:
	for i in path.size():
		if path[i].z >= FAR and path[i].y < low:
			path[i].y = low
	return path


## The small things, each a make ([PropMakes]) built at the origin and then packed ([method _pack]): the handbook, the mug
## ([member mug], the format's to lift), the switch (thrown as the format feeds it, `side`), a pencil cup, a rubber stamp and its
## pad, the GPS tracker blinking by itself, the chart taped down (its `chart` face printed with the council's hours); the tablet
## and the flip clock where the script uses them. Then what lies by them: a ring of dried coffee beside the mug's foot ([method
## _coffee_ring]) and the switch's wire back into the terminal.
func _things() -> void:
	var made := {}
	for k in ["handbook", "switch", "stamp", "tracker", "chart"]:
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
	for k in ["handbook", "switch", "stamp", "tracker", "chart"]:
		if not at.has(k):
			rigs.erase(k)
	mug_home = mug.transform
	if tablet != null:
		tablet_home = tablet.transform
		var own := _gather(tablet, Transform3D.IDENTITY)
		if not own.is_empty():
			tablet_box = _part_of(own)["box"]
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
	var into := _point("terminal", side, Vector3(CASE_AT.x + 0.18 * signf(sw.x), DESK_Y + 0.05, CASE_AT.y - CASE.z * 0.5 + 0.02))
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
	for arc in arcs:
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
			for k in [0, 2, 1, 1, 2, 3]:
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
	for side in [-1.0, 1.0]:
		put(chair, box(Vector3(0.04, 0.03, 0.30)), _mats["dark"], Vector3(side * 0.26, 0.66, 0.02))
		put(chair, box(Vector3(0.025, 0.18, 0.025)), _mats["dark"], Vector3(side * 0.26, 0.56, 0.06))


# --- the tablet held --------------------------------------------------------------------------------------------------

## The tablet held to be read: low over the desk's near edge ([constant TABLET_HELD]), its screen tipped toward the chair
## ([constant TABLET_TILT]).
func tablet_held_xf() -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, deg_to_rad(TABLET_TILT)),
		Vector3(TABLET_HELD.x, DESK_Y + TABLET_HELD.y, TABLET_HELD.z))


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
				for p in (pts as Array):
					if grown.has_point(inv * (p as Vector3)):
						return false
	return true


## Every mesh's surface under [param n] over the desk's top, placed by [param xf], as points about [constant SOLID_STEP] apart
## kept by the cube they fall in ([member _solid]): each triangle in rows across it from its longest edge to the corner facing it,
## each point the middle of its stretch of its row (no edge twice), a triangle smaller than that its middle.
func _solid_of(n: Node3D, xf: Transform3D) -> void:
	var mi := n as MeshInstance3D
	if mi != null and mi.mesh != null and mi.visible:
		var f := xf * mi.mesh.get_faces()
		for t in range(0, f.size() - 2, 3):
			var c := [f[t], f[t + 1], f[t + 2]]
			if maxf(c[0].y, maxf(c[1].y, c[2].y)) < DESK_Y:
				continue
			var e := 0
			for i in [1, 2]:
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
	for k in _parts:
		if not k in skip:
			stands[k] = (_parts[k] as Array).filter(func(part: Dictionary) -> bool: return not let_off or not _meets(rest, -INF, INF, [part]))
	for step in way:
		var at := _slab_at(body, step)
		var box: AABB = at["box"]
		if box.position.y < DESK_Y - 0.001:
			return false
		for k in stands:
			if bodies.has(k) and not (bodies[k] as AABB).grow(gap).intersects(box):
				continue
			if _meets(at["outline"], box.position.y - gap, box.end.y, stands[k]):
				return false
	return true


## A slab ([param body], its box in its own space) at [param xf]: its outline from above, how high it reaches, its box
## ([method _part_of]).
static func _slab_at(body: AABB, xf: Transform3D) -> Dictionary:
	var pts := PackedVector3Array()
	for c in 8:
		pts.append(xf * body.get_endpoint(c))
	return _part_of(pts)


## Whether a thing [param radius] round and [param tall] high carried along [param way] (its foot at each point, the set's space)
## keeps [param gap] over everything standing on the desk under it but what [param skip] names - never through any part it passes.
func way_clear(way: PackedVector3Array, radius: float, tall: float, gap: float, skip: Array) -> bool:
	for p in way:
		for k in _parts:
			if k in skip:
				continue
			for part in _parts[k]:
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


## The patch panel's cables ([method lay_cables]): how many, how thick (radius, m), and the things on the desk they run to the
## back of; each a rope ([Rope]) of links this long (m), this stiff, let fall from this far over the way it is laid (m).
const CABLES := 12
const CABLE_R := 0.0024
const CABLE_LINK := 0.015
const CABLE_STIFF := 0.9
const CABLE_DROP := 0.012
## How far a cable comes straight out of a socket or a port before it bends (m): a plug's length, held as it is; and how far it
## keeps from a thing, a root or another cable (m: the curve drawn through its links cuts a bend by about a millimeter).
const CABLE_PLUG := 0.012
const CABLE_GAP := 0.002
## How far apart the points of the arc a cable's way turns each corner on the desk's top on are laid before it is cut into links
## (m): each turned on the rope's own least bend ([method Rope.filleted]), so it lies in curves, not runs and corners; and how far
## each of its other corners (over an edge, up to a plug) is rounded off along either side (m: at most; a quarter of a side where
## that is less).
const CABLE_FILLET_STEP := 0.005
const CABLE_ROUND := 0.025
## How far a corner of a cable's way may be set out from what it turns round so its rounding clears it ([method _stood_off]): in
## steps this long (m), at most this many; and how far clear of the thing its rounding keeps beyond where the rope keeps (m).
const CABLE_CORNER_STEP := 0.003
const CABLE_CORNER_STEPS := 8
const CABLE_CORNER_SPARE := 0.001
## How far a cable laid along the desk wanders to either side of its way, and how long a wander is (m): it lies in curves; and
## over how many links its wander fades out round a place it has no room to wander into ([method _roomy]).
const CABLE_MEANDER := Vector2(0.012, 0.28)
const CABLE_MEANDER_FADE := 4
## How far back from the desk's edges a cable laid on it is kept as it wanders (m), and how far from a root a cable falling over
## its far edge falls (m).
const CABLE_EDGE_KEEP := 0.008
## How far in from the desk's back edge and its ends a cable is laid along them (m).
const CABLE_EDGE_ROOM := 0.02
const CABLE_EDGE_CLEAR := 0.06
## A cable laid over the desk ([method _desk_grid]): the grid's cell (m), how much dearer the desk's front edge is than its back,
## and how much dearer a cell is once a cable lies on it.
const CABLE_CELL := 0.01
## How far from what stands on the desk a cable keeps (m).
const CABLE_ROOM := 0.0065
const CABLE_FRONT := 2.0
const CABLE_BESIDE := 1.5
## How far forward of where it comes at its port, or of the front of what it plugs into, a cable may be laid (m): no further, or
## it would go round the front of something else; and how many of a thing's sides a cable tries, its back first.
const CABLE_AHEAD := 0.06
const PORT_TRIES := 3
## How nearly a side may face the way its thing faces and still take a cable (the cosine): its front and the corners beside it
## never.
const PORT_FRONT := 0.5
## How far apart the ways the sides a cable tries face (radians): a round foot offers three ways, not three of one.
const PORT_APART := 0.7
const CABLED := ["terminal", "radar", "receiver", "printer", "feed", "satellite", "tv", "lamp"]


## The whole desk from the chair (the `home` spot): the same on every desk, so it can be asked before one is built.
static func home_spot() -> Dictionary:
	return {"aim": Vector3(0.0, DESK_Y + 0.17, -0.16), "eye": EYE, "fov": 54.0}


## The spot the camera turns to for [param k] ([constant SPOTS]; {} where this desk has none): what it aims
## at, where the eye is (the chair's, leaned toward it), and how wide the lens is (degrees, vertical). Read from where
## things stand now, so the packer asks it of a place it tries ([method _misfit]).
func spot_of(k: String) -> Dictionary:
	var y := DESK_Y
	match k:
		"home":
			return home_spot()
		"terminal":
			# square on its glass, wherever its make has it
			var glass := bounds_xf(terminal_screen).origin if terminal_screen != null \
				else Vector3(0.0, y + 0.35, CASE_AT.y + 0.18)
			return {"aim": glass, "eye": Vector3(glass.x, glass.y + 0.07, 0.44), "fov": 33.0}
		"keyboard":
			return {"aim": Vector3(0.0, y + 0.03, KEYBOARD_AT.y), "eye": EYE + Vector3(0, -0.05, -0.15), "fov": 36.0}
		"phones":
			var ph := (_phone_spot(0, 0) + _phone_spot(ROW - 1, 1)) * 0.5
			return {"aim": Vector3(ph.x + 0.0, y + 0.01, 0.0), "eye": EYE + Vector3(-0.30 * flip, -0.02, -0.12), "fov": 38.0}
		"radar":
			# a little under its glass, wherever its make has it: the scope and the knobs under it, the gain's scale whole
			var ra := at_of("radar")
			var scope := bounds_xf(radar_screen).origin if radar_screen != null \
				else Vector3(ra.x - 0.02 * flip, y + 0.18, ra.y + 0.13)
			return {"aim": scope - Vector3(0.0, RADAR_LOOK_LOW, 0.0), "eye": EYE + Vector3(0.18 * flip, -0.04, -0.12),
				"fov": 34.0}
		"receiver", "sdr":
			# a little higher where the SDR screen stands on it, so the two screens are seen one over the other
			var rc := at_of("receiver")
			var lift := 0.19 if spectrum_screen != null else 0.14
			return {"aim": Vector3(rc.x - 0.02 * flip, y + lift, rc.y), "eye": EYE + Vector3(0.42 * flip, 0.02, -0.10),
				"fov": 30.0}
		"printer":
			var pr := at_of("printer")
			return {"aim": Vector3(pr.x - 0.29 * flip, y - 0.18, pr.y + 0.14), "eye": EYE + Vector3(-0.42 * flip, 0.06, -0.02),
				"fov": 54.0}
		"chart":
			return _chart_spot()
		"handbook", "switch", "mug":
			if not at.has(k):
				return {}
			var lean: Array = {"handbook": [0.05, -0.08, -0.04, -0.12, 32.0], "switch": [0.04, 0.10, -0.06, -0.22, 24.0],
				"mug": [0.08, 0.10, -0.04, -0.12, 34.0]}[k]
			var p := at_of(k)
			var side := signf(p.x) if absf(p.x) > 0.05 else 1.0
			return {"aim": Vector3(p.x, y + float(lean[0]), p.y), "eye": EYE
				+ Vector3(absf(float(lean[1])) * side, float(lean[2]), float(lean[3])),
				"fov": float(lean[4])}
		"clock":
			if clock_face == null:
				return {}
			# close on its cards from the chair's own line to it, so what the chair sees past, this sees past
			var c := bounds(clock_face).get_center()
			return {"aim": c, "eye": EYE.lerp(c, 0.6) + Vector3(0, 0.02, 0), "fov": 26.0}
		"tablet":
			if tablet == null:
				return {}
			# down into the tablet held low over the desk, its screen filling most of the picture
			var c := tablet_held_xf().origin
			return {"aim": c + Vector3(0, 0.01, 0), "eye": EYE + Vector3(0, -0.05, -0.08), "fov": 32.0}
		"feed", "satellite", "tv":
			if not screens.has(k) or (screens[k] as Dictionary)["mesh"] == null:
				return {}
			var xf := bounds_xf((screens[k] as Dictionary)["mesh"])
			return {"aim": xf.origin, "eye": _glass_eye(xf.origin, (xf.basis * Vector3.BACK).normalized()), "fov": 26.0}
	return {}


## Over the chart, square on it: the eye on the sheet's own line from its foot to its head, leaned back from its middle
## and looking down at it steeply, so its rows lie level in the picture and it fills most of it - wherever and however
## it was taped down. {} where this desk has none.
func _chart_spot() -> Dictionary:
	if not at.has("chart"):
		return {}
	var faces: Array = _faces.get("chart", [])
	var mid := desk_at("chart")
	var head := Basis(Vector3.UP, deg_to_rad(float(turn.get("chart", 0.0)))) * Vector3.FORWARD
	if not faces.is_empty():
		var xf := bounds_xf(faces[0])
		mid = xf.origin
		head = xf.basis.y
	head = Vector3(head.x, 0.0, head.z).normalized()
	var down := deg_to_rad(CHART_LOOK_DOWN)
	return {"aim": mid, "eye": mid - head * CHART_LOOK_AWAY * cos(down) + Vector3.UP * CHART_LOOK_AWAY * sin(down),
		"fov": CHART_LOOK_FOV}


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
## another, its keypad toward the chair and its screen beyond - turned to face the chair, each a few degrees off the last
## ([constant HELD_FAN]) so they lie as a hand drops them.
func held_xf(k: int) -> Transform3D:
	var h := at_of("held")
	var spot := h + Vector2(flip * float(k) * HELD_STEP, 0.0)
	var toward := atan2(EYE.x - spot.x, EYE.z - spot.y)
	return Transform3D(Basis(Vector3.UP, toward + deg_to_rad((float(k) - 1.0) * HELD_FAN * flip)),
		Vector3(spot.x, DESK_Y, spot.y))


# --- the tablet's ways and a phone held before the eye ---------------------------------------------------------------

## How high over the desk's top the tablet is carried between its place and the hand (m): at the least, and at the most (above
## the hand only where no way round clears what stands under it, [method tablet_route]).
const TABLET_OVER := Vector2(0.05, 0.45)
## ...and, where the straight way is not clear, how far it is drawn out toward the chair past the hand before it is brought
## across (m, [method CarryWays.vias]).
const TABLET_DRAW := 0.25
## The tablet lying tucked under a thing's edge is slid out along the desk before it is lifted ([method tablet_drawn]): tried this
## far a step, at most this far, then this much further, so it rises clear of the edge by more than a touch (m); the slide takes
## at least this long (s).
const TABLET_SLIDE_STEP := 0.005
const TABLET_SLIDE_MOST := 0.12
const TABLET_SLIDE_MORE := 0.01
const TABLET_SLIDE := 0.35
## How far the tablet keeps clear of what stands under and beside its way as it is carried (m, [method tablet_route]).
const CARRY_GAP := 0.025


## How the tablet is carried from where it is slid out to on [param set]'s desk ([param drawn]; [method tablet_drawn] where none
## is given) to the hand: what its way bends by, as high as it is carried ([method CarryWays.carry]'s `by`). It keeps [constant
## CARRY_GAP] over what stands under it, by each thing's own outline, so it is never lifted over what it only passes beside
## ([method DispatchSet.slab_clear]): the straightest of [method CarryWays.vias] that clears no higher than the hand holds it, as
## low as it does; else the lowest that clears, by any of them; at [constant TABLET_OVER]'s most and straight where nothing does.
static func tablet_route(set: DispatchSet, drawn: Variant = null) -> Vector3:
	if set.tablet == null:
		return Vector3.ZERO
	var home: Transform3D = drawn if drawn is Transform3D else tablet_drawn(set)
	var held := set.tablet_held_xf()
	return CarryWays.route(home, held, CarryWays.vias(home.origin, held.origin, TABLET_DRAW), TABLET_OVER,
		func(via: Vector3, over: float) -> bool:
			return set.slab_clear(set.tablet_box, home, tablet_way(home, held, Vector3(via.x, home.origin.y + over, via.z)),
				CARRY_GAP, ["tablet"]))


## Where the tablet on [param set]'s desk is slid out to along it before it is lifted: where it lies, unless something reaches
## over it there (a lip it lies tucked under) - then the least way out along the desk ([constant TABLET_SLIDE_STEP] at a time, at
## most [constant TABLET_SLIDE_MOST]) from which it rises to the hand's height clear of everything, sliding clear of what stands
## beside it, and [constant TABLET_SLIDE_MORE] further where that is clear too: toward the hand first, then toward the chair, then
## either way across. Where it lies when none is clear.
static func tablet_drawn(set: DispatchSet) -> Transform3D:
	var home := set.tablet_home
	if set.tablet == null:
		return home
	return CarryWays.drawn(home, set.tablet_held_xf(), func(at: Transform3D) -> bool: return _rises_clear(set, at),
		func(from: Transform3D, out: Transform3D) -> bool: return _slides_clear(set, from, out), TABLET_SLIDE_STEP,
		TABLET_SLIDE_MOST, TABLET_SLIDE_MORE)


## Whether the tablet lying at [param at] on [param set]'s desk rises straight up to the hand's height clear of everything, what
## reaches over it counted ([method DispatchSet.slab_clear]).
static func _rises_clear(set: DispatchSet, at: Transform3D) -> bool:
	return set.slab_clear(set.tablet_box, at, CarryWays.rise(at, set.tablet_held_xf().origin.y - at.origin.y), CARRY_GAP,
		["tablet"], false)


## Whether the tablet slid along [param set]'s desk from [param home] to [param out] keeps clear of what stands beside it (what it
## lies tucked under is over it, none of its way).
static func _slides_clear(set: DispatchSet, home: Transform3D, out: Transform3D) -> bool:
	return set.slab_clear(set.tablet_box, home, CarryWays.slide(home, out), CARRY_GAP, ["tablet"])


## How long the tablet's way on [param set]'s desk takes (s): `(slide, carry)` - its slide out to [param drawn] (none where it is
## not slid; at least [constant TABLET_SLIDE]), and the least its carry by [param route] takes at the show audit's pace ([method
## ShowAudit.least_secs]).
static func tablet_secs(set: DispatchSet, drawn: Transform3D, route: Vector3) -> Vector2:
	if set.tablet == null:
		return Vector2.ZERO
	var home := set.tablet_home
	var held := set.tablet_held_xf()
	var mid := set.tablet_box.get_center()
	var slide := 0.0
	if not drawn.origin.is_equal_approx(home.origin):
		slide = maxf(TABLET_SLIDE, ShowAudit.least_secs(CarryWays.rate(func(u: float) -> Vector3: return home.interpolate_with(drawn, Hands.smooth(u)) * mid), 1.0))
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
	return slid and set.slab_clear(set.tablet_box, drawn, tablet_way(drawn, set.tablet_held_xf(), route), CARRY_GAP, ["tablet"])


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
