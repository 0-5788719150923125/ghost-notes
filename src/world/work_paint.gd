extends WorkMember
class_name WorkPaint

## WorkPaint - the painted surface, played: a member of a format's work ([Work], [WorkMember]), made
## and joined by the member that wants it (the table's for its laws and its skins). Every part with a `skin` on the set, the
## design painted on it ([Skins], as the work's members hand it - [method Work.painting]), and the `paint` law ([Motions]) that
## lays it on: a tool fetched from where it rests, loaded from its paint, pressed onto the surface and moved over each
## element as its program has it ([method Skins.program]), back to the paint when it runs dry, and back where it rests
## when the act is done.
##
## A pure function of show time, as all the work is: each element is shown where its tool has been by its reveal map and
## the moments the schedule gives its strokes ([method spans]); a tool's place, the bend of its hairs, the paint on its
## tip and the give of a sponge are worked out from the time ([method pose], [method tick]). The paint is composed in
## 2D, an element a sprite in its order, in two small viewports of the skin's own (its color, and what its finish is -
## rough, metallic, glittering), which the part's own shader lays over it from its front (prop.gdshader).
##
## A held tool stands in nothing: it is held the way its work asks - a brush by its tip, a pad flat, a sponge flat to
## spread and by its corner to dab and to dip ([method _contact_for]) - and at every place its program keeps, found
## before the bake begins, it points the way nearest a hand's that keeps its own surface out of the surface it works on
## and what holds it ([method _cleared]), and out of the wall of the pot it dips into ([method _pot_clear]); a sponge
## pressed in gives back to the surface it is pressed on ([constant GIVE]).
##
## What it reads of the work is the work's own data (its things, acts and channels, its node, a spot [method Work.spot]) and
## what its members answer (the designs and the picture they copy, [method Work.painting]; the paces a show tunes, [method
## Work.tuned]; a breath on a worker, [method Work.breathe]; a vessel's water, the physics'), never a format's.

## The words said of it, each a part of rules/table/work_paint.md: WORDS + its name.
const WORDS := "table/work_paint."
## The brush each element of a design is timed for, as the set's parts say it ([method report]): millimeters across.
const SAID_BRUSH := 6.0
## The skin's composed pictures, pixels a millimeter.
const CANVAS_PX := Skins.PX_MM


## A tool ([member tools]) as a frame reads it ([method _tick_tool]): its hairs' and sponges' materials, its kind, its hairs, how
## it was built and the ways it is held ([ContactView]), typed - made once the tool is. Of no tool (null), `none`.
class ToolView:
	var tool: PaintTool = null
	var none := false
	var node: Node3D = null
	var tufts: Array[ShaderMaterial] = []
	var sponges: Array[ShaderMaterial] = []
	var sponge_meshes: Array = []
	var len := 0.0
	var bends := 1.0
	var is_sponge := false
	var center: Variant = null
	var kind := ""
	var flat := false
	var mm := 20.0
	var hair_len := 0.01                # its hairs' length as built (`len`)
	var tip := Vector3.ZERO             # its own tip (its node's space)
	var has_hair := false
	var hair_root := Vector3.ZERO
	var hair_axis := Vector3.ZERO
	var x0 := Transform3D.IDENTITY
	var has_across := false
	var across := Vector3.ZERO
	var box := AABB()
	var points := PackedVector3Array()
	var contact_name := ""
	var contact_or_tip := ""            # its own way, "tip" where it names none ([method WorkPaint._contact_for])
	var ch := ""                        # its channel, and whether it was built in place ([method WorkPaint.tool_of])
	var has_x0 := false
	var has_face := false               # whether it is held by its face too
	var mm_or_6 := 6.0                  # its width (millimeters), 6 where it has none ([method WorkPaint._reach_of_v])
	var contacts := {}                  # name -> [ContactView]
	var own: ContactView = null         # the way it is held where a name is none of its ways ([method WorkPaint._contact])

	static func of(tool: PaintTool) -> ToolView:
		var out := ToolView.new()
		out.tool = tool
		if tool == null:
			out.contact_or_tip = "tip"
			out.mm = 20.0
			out.hair_len = 0.01
			out.own = ContactView.of({"tip": Vector3.ZERO, "grip": Vector3.UP, "give": 0.0, "bend": 0.0, "reach": 0.01})
			out.none = true
			return out
		for nm: Variant in tool.contacts:
			out.contacts[nm] = ContactView.of(tool.contacts[nm])
		out.contact_name = tool.contact
		out.contact_or_tip = tool.contact
		out.mm_or_6 = tool.mm
		out.own = out.contacts[out.contact_name] if out.contacts.has(out.contact_name) \
			else ContactView.of({"tip": tool.tip, "grip": tool.grip, "give": 0.0, "bend": 0.0, "reach": 0.01})
		out.kind = tool.kind
		out.flat = tool.flat
		out.mm = tool.mm
		out.hair_len = tool.len
		out.has_hair = tool.has_hairs
		out.hair_root = tool.hair_root
		out.hair_axis = tool.hair_axis
		out.x0 = tool.x0
		out.tip = tool.tip
		out.has_x0 = true
		out.has_face = out.contacts.has("face")
		out.ch = tool.ch
		out.has_across = tool.has_across
		out.across = tool.across
		out.box = tool.box
		out.points = tool.points
		out.bends = tool.bends
		out.is_sponge = out.kind == "sponge"
		out.center = tool.center
		out.node = tool.node
		for tf: Variant in tool.tufts:
			out.tufts.append((tf as Dictionary)["mat"])
		for sp: Variant in tool.sponges:
			out.sponges.append((sp as Dictionary)["mat"])
			out.sponge_meshes.append((sp as Dictionary).get("mesh"))
		out.len = tool.len if not out.tufts.is_empty() else 0.0
		return out
		out.node = tool.node
		for tf: Variant in tool.tufts:
			out.tufts.append((tf as Dictionary)["mat"])
		for sp: Variant in tool.sponges:
			out.sponges.append((sp as Dictionary)["mat"])
			out.sponge_meshes.append((sp as Dictionary).get("mesh"))
		out.len = tool.len if not out.tufts.is_empty() else 0.0
		return out

	## The way it is held named [param name], or its own ([method WorkPaint._contact]).
	func contact(name: String) -> ContactView:
		return contacts[name] if contacts.has(name) else own


## A skin's canvas as a frame reads it ([method WorkPaint.tick]): each element's materials and when it is laid, blended and swept,
## and each stone with where it seats and when it is carried.
class SkinView:
	var items: Array[ItemView] = []
	var stones: Array[StoneView] = []

	static func of(sd: PaintSkin) -> SkinView:
		var out := SkinView.new()
		for id: Variant in sd.items:
			var it: Dictionary = sd.items[id]
			var iv := ItemView.new()
			for m: Variant in it["mats"]:
				iv.mats.append(m as ShaderMaterial)
			iv.spans = [it.get("span", ItemView.NEVER), it.get("blend", ItemView.NEVER), it.get("sweep", ItemView.NEVER)]
			out.items.append(iv)
		for d: Dictionary in sd.stones:
			var sv := StoneView.new()
			sv.node = d["node"]
			sv.seat = d["seat"]
			sv.when = d.get("t", Vector2(INF, INF))
			sv.tool = String(d.get("tool", ""))
			out.stones.append(sv)
		return out


## An element of a skin's canvas ([SkinView]): its materials, and the spans it is laid, blended and swept over.
class ItemView:
	const NEVER := Vector2(1e9, 1e9)
	var mats: Array[ShaderMaterial] = []
	var spans: PackedVector2Array = []

	## Whether show time [param t] is within a second of any of its spans.
	func live(t: float) -> bool:
		for sp in spans:
			if t >= sp.x - 1.0 and t <= sp.y + 1.0:
				return true
		return false


## A stone of a skin's canvas ([SkinView]): its node and seat, when it is carried (INF: never) and the tool that carries it.
class StoneView:
	var node: MeshInstance3D = null
	var seat := Transform3D.IDENTITY
	var when := Vector2(INF, INF)
	var tool := ""


## A way a tool is held ([member ToolView.contacts], [method tool_of]'s `contacts`) as a frame reads it: where its tip and grip
## are (its node's space), how far it gives, bends and reaches, how far it leans.
class ContactView:
	var tip := Vector3.ZERO
	var grip := Vector3.UP
	var has_tip := false
	var give := 0.0
	var reach := 0.01
	var lean := 0.0

	static func of(c: Dictionary) -> ContactView:
		var out := ContactView.new()
		out.has_tip = c.get("tip") != null
		out.tip = c.get("tip", Vector3.ZERO)
		out.grip = c.get("grip", Vector3.UP)
		out.give = float(c.get("give", 0.0))
		out.reach = float(c.get("reach", 0.01))
		out.lean = float(c.get("lean", 0.0))
		return out


## A skin's holder ([method WorkPaint.holder_world]) as a frame reads it: its thing, and where it stood (the table's space).
class HolderView:
	var ti := -1
	var rest := Transform3D.IDENTITY


## A program ([method Skins.program]) of a phase of a [PlanView] as a frame reads it: its keys and the side each place is dabbed
## with (`way_at`), its pot, how its tool is held and the key its holds are kept by, and those holds ([HeldKeys]) as last read.
class ProgView:
	var prog: Dictionary = {}
	var keys: Array = []
	var way_at := {}
	var pot := ""
	var contact := ""
	var key := ""
	var kept: Variant = null
	var kp: HeldKeys = null

	## Whether the holds kept for it are others than last read.
	func kept_changed(k: Dictionary) -> bool:
		return not is_same(kept, k)

	func keep_kept(k: Dictionary) -> void:
		kept = k
		kp = HeldKeys.of(k)


## How a tool is held clear at each key of a program ([method WorkPaint._held_keys]), typed: its axis and stand-off, its way,
## its lift between keys and the way each stroke goes.
class HeldKeys:
	var held := PackedVector4Array()
	var ways := PackedByteArray()
	var arcs := PackedFloat32Array()
	var dirs := PackedVector2Array()

	static func of(kept: Dictionary) -> HeldKeys:
		var out := HeldKeys.new()
		out.held = kept.get("held", PackedVector4Array())
		out.ways = kept.get("ways", PackedByteArray())
		out.arcs = kept.get("arcs", PackedFloat32Array())
		out.dirs = kept.get("dirs", PackedVector2Array())
		return out


## What stands over a skin ([method _obstacles]) as a frame reads it: its grid of heights and the skin's place into its part's.
class ObstacleView:
	var at := Vector2.ZERO
	var n := Vector2i.ZERO
	var z := PackedFloat32Array()
	var cell := CLEAR_CELL
	var to_part := Transform3D.IDENTITY


## A sponge laid over a pot's mouth ([method _drape_at]): prop_common.gdshaderinc's `drape_*` and `flat_*`.
class DrapeView:
	var on := Vector4.ZERO
	var at := Vector4.ZERO
	var by := Vector4.ZERO
	var flat_on := Vector4.ZERO
	var flat_by := Vector3.ZERO
	var flat_at := Vector3.ZERO


## How a pad or a sponge is pressed onto a skin ([method _press_of]): where its way of holding it meets the skin and the way up
## from it toward the hand (the front's space), that way in its node's space, and how far its face sags.
class PressHold:
	var tip := Vector3.ZERO
	var up := Vector3.ZERO
	var up_own := Vector3.ZERO
	var sag := 0.0


## A channel's paint entries as a frame reads them ([method _tick_tool]): when each runs, its track and its skin, made once a
## plan.
class PaintEntries:
	var src: Array = []
	var n := 0
	var t0 := PackedFloat64Array()
	var t1 := PackedFloat64Array()
	var entries: Array = []
	var tracks: Array[ActTrack] = []
	var skins := PackedInt64Array()
	var views: Array = []             # each entry's [PlanView], or null until a frame reads it
	var plans: Array = []             # each entry's plan ([method WorkPaint._plan_in]), or null until a frame reads it...
	var plan_d := PackedFloat64Array()   # ...and the length it was made for

	static func of(list: Array) -> PaintEntries:
		var out := PaintEntries.new()
		out.src = list
		out.n = list.size()
		for ed: Dictionary in list:
			var tr: ActTrack = ed["track"]
			if tr.law != "paint":
				continue
			out.t0.append(float(ed["t0"]))
			out.t1.append(float(ed["t1"]))
			out.entries.append(ed)
			out.tracks.append(tr)
			out.skins.append(tr.skin)
			out.views.append(null)
			out.plans.append(null)
			out.plan_d.append(0.0)
		return out


## A paint entry's plan ([method plan_of]) as a frame reads it ([method _held_in], [method _end_in]): each phase's span, kind and
## program, its skin, and its track's tool and hand - made once a plan, again when the tracks are told anew ([member _plan_gen]).
class PlanView:
	var plan: Dictionary = {}
	var tr: ActTrack = null
	var gen := -1
	var phases: Array = []
	var n := 0
	var si := -1
	var a := PackedFloat64Array()
	var b := PackedFloat64Array()
	var kinds := PackedStringArray()
	var ph_from := PackedStringArray()  # each phase's paint taken from, its paint and its side ([method WorkPaint._trip_hold])
	var ph_paint := PackedStringArray()
	var ph_side := PackedStringArray()
	var trips := PackedByteArray()      # 1 where the phase is a trip ([constant TRIPS])
	var has_prog := PackedByteArray()
	var progs: Array = []               # each phase's program, or null
	var naturals := PackedFloat64Array()
	var tool: PaintTool = null         # its channel's tool ([method tool_of])
	var tool_end: PaintTool = null      # ...or none for a track with no channel ([method _tool_or_none])
	var tip := Vector3.ZERO
	var seed := 0
	var keep := false
	# its tool ([member tool]) and no tool or its own ([member tool_end]) as a frame reads them
	var tv: ToolView = null
	var tv_end: ToolView = null
	var prog_views: Array = []          # each phase's program as a frame reads it ([ProgView]), or null
	var from_name := ""                 # what its track takes its paint from, and its skin's kept holds as last read
	var held_gen := -1
	var held: Dictionary = {}
	var has_home := false               # where its act puts its tool back ([method WorkPaint._home_of]), from where it began
	var home_from := Transform3D.IDENTITY
	var home := Transform3D.IDENTITY

	## Whether where its act puts its tool back is to be found again: never found, or found from where else it began.
	func home_changed(from: Transform3D) -> bool:
		return not has_home or home_from != from

	func keep_home(from: Transform3D, at: Transform3D) -> void:
		home_from = from
		home = at
		has_home = true

	## Whether its skin's kept holds were made anew since last read ([member WorkPaint._held_gen]).
	func held_changed(gen: int) -> bool:
		return held_gen != gen

	func keep_held(gen: int, h: Dictionary) -> void:
		held_gen = gen
		held = h


## Where a paint entry holds its tool ([method WorkPaint._hold_in]): its plan as a frame reads it, the tool, when its act runs and
## for how long, where the tool begins, was built and is put back.
class HoldAt:
	var pv: PlanView = null
	var tv: ToolView = null
	var t0 := 0.0
	var d := 0.0
	var from: Variant = null
	var x0 := Transform3D.IDENTITY
	var home := Transform3D.IDENTITY


## A skin's surface as a frame reads it ([method at_mm]): its grid of points and normals a [constant SURFACE_STEP] apart, which
## of them lie on it, the mesh a ray meets, which way it faces, and the skin's box and place in its holder - made once a skin.
class SurfaceView:
	var nx := 0
	var ny := 0
	var pos := PackedVector3Array()
	var nrm := PackedVector3Array()
	var hit := PackedByteArray()
	var mesh: TriangleMesh = null
	var front := Vector3.ZERO
	var box := AABB()
	var xform := Transform3D.IDENTITY
	var holder: Node3D = null
	var frame := Vector2.ZERO


## What stands over a skin as a pad or a sponge presses onto it ([method _press_field]): where its grid of heights begins (the
## skin's front's space, meters) and the picture of them.
class PressView:
	var at := Vector2.ZERO
	var tex: Texture2D = null


## A paint on the table ([member _creams]): its color, where it is taken up from (the table's space, as it stood), the thing it
## is in and that thing's name, and whether it is a powder.
class Cream:
	var color := Color.BLACK
	var at := Vector3.ZERO
	var ti := -1
	var name := ""
	var powder := false


## How a tool is held clear inside a pot's mouth ([method _pot_clear]): its axis (the table's space), its tip moved across the
## mouth, and how far it is lifted (meters).
class PotClear:
	var axis := Vector3.UP
	var off := Vector3.ZERO
	var lift := 0.0

	func _init(a: Vector3, o: Vector3, l: float) -> void:
		axis = a
		off = o
		lift = l


## An act's own steps (seconds, at a hand's pace): fetched from where the tool rests to its work, a load from its paint, a rinse,
## a move between elements, and back where it was.
const FETCH := 2.0
const LOAD := 3.2
const RINSE := 4.0
const MOVE := 1.4
const RETURN := 2.0
## How far an act's strokes may be slowed (a share of a hand's pace) before what is left is rests between its elements, the
## longest one rest (seconds), and how far they may be hurried. Slowed rather than put down, so a voice slower than the plan's
## guess is not waited out with tools put down. (Numbers a show may tune, `slow_most` and `rest_most`, as its members answer them
## - [method Work.tuned]; these are the defaults.)
const SLOW_MOST := 2.5
const REST_MOST := 6.0
const QUICK_MOST := 0.4
## The least an act that paints is hurried to, of its natural length: hardly at all, a face is never rushed.
const LEAST := 0.85
## How far over a surface a tool's tip is held as it touches, and how high it lifts on its way from where it rests (meters).
const TOUCH := 0.00025
## A brush's tip pressed past its point, so it is forced to bend and more or less of its bristles touch: at its hardest this share
## of its hairs' length, as deep as its belly is laid ([constant BELLY_PUSH]); a line presses it as far as the share of the brush
## it is wide ([method Skins.program], `LINE_PRESS_LEAST` at the least).
const TIP_PUSH := 0.2
## A key is pressed at more than this (0-1): a line pressed as far as it is wide, a fill eased off its edge, are pressed however
## lightly.
const PRESSED := 0.05
const FETCH_LIFT := 0.08
## How a tool is held over the surface: its handle out of the surface, up along it and out to the side its work is on - never
## toward the camera, nor across what it has painted (shares, then made a direction); over its paint, upright and leaning toward
## the camera. THE HANDLE IS THE HAND'S, NEVER THE STROKE'S: its back end rests in a hand that the arm carries, so it points the
## same way whichever way the tip is drawn, and its hairs alone trail ([method _tick_tool]); a handle leaning the way its stroke
## goes is thrown over at every row of a fill.
const HELD_OUT := 0.55
const HELD_UP := 0.35
## ...a brush laying a fill or blending held low, on the side of its hairs (`belly`): this much out of the surface where
## HELD_OUT is held, about 30 degrees off it.
const HELD_LOW := 0.2
## ...and pressed in this share of its hairs' length, so they bow and lay their side on it ([method _bend_to_surface]).
const BELLY_PUSH := 0.2
const HELD_SIDE := 0.6
## ...out to the left at the face's left edge and to the right at its right, turned evenly between (a share of its width each side
## of its middle): turned over within a narrow band, the handle would swing as a line crosses the nose.
const HELD_SIDE_EDGE := 0.5
## ...a sponge's corner within this much of the middle: pressed and lifted, it is turned in the air, and clears a nose by its
## side.
const CORNER_SIDE_EDGE := 0.15
## What a brush's handle stands out of is the face round its tip, this far (millimeters): a wrist rides over a lid or a lip's
## edge, it does not rock with it.
const HELD_ROUND := 16.0
## How a brush's handle goes from how a hand holds it at one place to the next: eased over this long either side (seconds; [method
## _steadied]).
const STEADY := 0.6
## ...and where the handle would pass through what stands over its work (a nose, over a mouth's row), the wrist is up before it
## gets there ([method _raised]): as far as clears it and this much more (degrees), kept up from one such place to another this
## near (seconds), so a fill's rows are not rocked over it one by one, and raised and let down over this long either side.
const RAISE_MORE := 1.5
const RAISE_KEPT := 3.0
const RAISE_EASE := 0.8
## A trip (to the paint, the water, the towel): how far over its place a tool comes and leaves, how far across a towel it is wiped
## (meters).
const TRIP_LIFT := 0.012
const WIPE := 0.015
## ...and over a pot's or a cup's rim it comes in and leaves at least this far (meters): from over its paint alone, a
## brush comes in to the water cup through its wall.
const RIM_CLEAR := 0.01
## The way between places goes over what stands in it ([method _lift_over]), as a carry's does ([method Work._clearance]):
## what stands where the tools go is mapped once as they are prepared, the highest surface over each cell this wide (meters), this
## far past the places they go, and looked at as far round the tip as the tool is wide plus this much more (meters).
const TOPS_CELL := 0.01
const TOPS_MARGIN := 0.08
const TOPS_BESIDE := 0.005
const TRIPS := ["load", "rinse", "dry"]
const DRY := 2.6
## A sponge rinsed as a hand rinses one ([method _sponge_trip]): squeezed in the water as it soaks, never in the air (no hand is
## drawn: a sponge squeezed over the cup goes flat by itself), then blotted on the towel in firm presses, each on a fresh place.
## Its rinse and dry take this long (seconds), the carry there this share of it; squeezed this many times on the cup's floor
## (where a rinse goes, [method _source_of]), between this little and this much of a full squeeze; blotted this many times, held
## pressed this much of each, lifted this far between (meters) and stepped this far across the towel.
const SPONGE_RINSE := 8.0
const SPONGE_DRY := 4.6
const SPONGE_GO := 0.2
const SOAKS := 3
const SOAK_EASE := 0.0
const SOAK_PRESS := 0.8
const BLOTS := 3
const BLOT_HELD := 1.6
const BLOT_LIFT := 0.008
const BLOT_STEP := 0.012
## ...going over to the next place in this much of each blot, lifted
const BLOT_OVER := 0.15
## ...and squeezed in the hand, at its hardest, this much thinner across its broad faces ([method _squeeze_of]), the press
## reaching this share of half its narrower broad side ([method _squeeze_reach_box]) - pinched in its middle by a finger and
## thumb.
const SQUEEZE_REACH := 0.6
const SQUEEZE_MOST := 0.5
## A design's colors are the table's paints: an element is laid in the paint of the pot it is taken from ([method _pot_of]), as
## thick as brings that paint over a face this light to the design's lightness ([method _thickness], [constant THIN_LEAST] at the
## least); one laid thinner than [constant THIN_WET] is taken up on a brush wetted first; one with an edge this soft (millimeters)
## or softer goes on crisp and is softened as its tool goes back over it.
const FACE_LIGHT := 0.85
const THIN_LEAST := 0.2
const THIN_WET := 0.75
const SOFT_GONE_OVER := 2.0
## Water clouds by what is rinsed into it ([method cloud_at]), never at once: the paint a rinse carries out (a sponge's face this
## deep a film of it in meters, a brush's belly this share of its hairs' bulk) as a share of the water turns its color toward it
## (1 - e^(-TINTS * share)) and clouds it (its clearness times e^(-CLOUDS * share)). A sponge's rinse in a glass of water clouds
## it about a tenth.
const RINSED_FILM := 0.0005
const RINSED_BELLY := 0.05
const TINTS := 90.0
const CLOUDS := 60.0
## ...in this much water where its vessel's is not known (milliliters)
const WATER_ML := 250.0
## A spray: how long its tool is held ready before and after, how far off the surface (millimeters), and the mist's puffs.
const SPRAY_STANDOFF := 120.0
## ...and which way from it: out of the surface, to its right, up along it (shares, then made a direction).
const SPRAY_FROM := Vector3(0.6, 0.7, 0.3)
## A sponge gives this far where it is pressed hardest (meters): pushed in that far, squashed back to the surface.
const GIVE := 0.003
## ...and a pad (a powder puff) this far, drawn squashed onto it as a sponge is: stiff, it would otherwise stand off a curved
## face.
const PAD_GIVE := 0.008
## Pressed onto a skin, a pad or a sponge takes its shape: each bit of it is drawn from the skin's own heights ([method
## press_lands], prop_common.gdshaderinc's `press_lands`, the same arithmetic): what would go in it lies on it, PRESS_LIFT over
## it, softened over PRESS_SOFT; a pad's face sags into a hollow within PRESS_REACH of it, PRESS_SAG of what it gives (a sponge's
## denser foam does not); its back is kept PRESS_THIN of its own depth over the skin. What is drawn as low as a bit standing
## [constant TOUCH_BAND] over the skin touches.
const PRESS_SOFT := 0.0003
const PRESS_LIFT := 0.0002
const PRESS_THIN := 0.3
const PRESS_REACH := 0.008
const PRESS_SAG := 0.4
## ...its shape read this finely (meters), this far past the skin's frame all round ([method _press_field]); coarser, a nose's
## ridge peaks between samples and goes through a sponge laid on it.
const PRESS_CELL := 0.001
const PRESS_BEYOND := 0.012
## ...and is pushed into its paint this far to take it up (meters), a puff into its powder this far, held there for this share of
## the dip. Pressed, it is pressed flat: what would go under its paint's surface is drawn on it, the [constant FLAT_BAND] over it
## squeezed and spread by [constant FLAT_SPREAD] of what it gave ([method _flat_lift], prop_common.gdshaderinc's `flat_on`),
## dabbed into it two or three times ([constant LOAD_EASE] between, never out of it).
const LOAD_PRESS := 0.012
const LOAD_PRESS_PAD := 0.004
const LOAD_HELD := 1.8
const LOAD_EASE := 0.35
## A brush dips into its paint this far (meters), its hairs in it as it turns.
const BRUSH_DIP := 0.003
## ...and worked into it ([method _brush_load]): swirled round this many times, out this far from where it went in (meters).
const LOAD_TURNS := 2.0
const LOAD_SWIRL := 0.004
## A brush is laid on what it is pressed onto off the face (its paint in its pot, the water cup's floor, the towel): its handle
## leaning the first of [constant LAY_LEANS] (degrees off upright) that keeps it inside the pot's wall, out toward the side of the
## table the pot is on and a little toward the camera ([constant LAY_OUT]), and pushed straight down until [constant LAY_SHARE] of
## its hairs' length lies along the surface, the rest bowed down to it ([method _laid_hold], [method Bristles.laid]), their middle
## line [constant LAY_CLEAR] over it. A flat brush is leaned across its broadside, so its flat lies down ([method _roll_toward]).
## The last lean is nearly upright, for a cup too deep and narrow for any other.
const LAY_LEANS := [55.0, 45.0, 35.0, 25.0, 15.0, 5.0]
## ...come to at a hand's pace the brush keeps up with ([method _brush_laid]): its way there takes at least as long as this many
## meters a second, on average, brings it (the solver carries a held thing near others no faster than about 58 cm a second,
## [constant RigidParts.STEP_MOST] x [constant RigidParts.PIECES_MOST] a frame, and a hand's way peaks near twice its average),
## and at most this share of the trip, the rest its press.
const TRIP_PACE := 0.25
## ...and from one element to the next, on average (m/s), over its whole way - up over what stands between, down, its handle swung
## - eased in and out.
const MOVE_PACE := 0.25
## ...and from one key of an element's program to the next (m/s, over the way its body goes - [method _pace_keys]): a stroke goes
## far slower, but between two strokes drawn opposite ways a brush's handle swings from one lean to the other.
const KEY_PACE := 0.35
## ...and its tool turned in the hand no faster than this, on average (radians a second): about 170 degrees a second, a little
## over twice that at its quickest.
const TURN_PACE := 3.0
## A brush's hairs laid behind the way it goes along what it is laid on ([method _lay_on_plane]): wholly at this speed (m/s), the
## way taken over this long before the moment (s).
const TRAIL_SPEED := 0.01
const TRAIL_LAG := 0.1
## ...wholly upright, less as it leans, none this far over (degrees).
const TRAIL_LEAN_MOST := 70.0
## ...its reveal maps carried to its new times through a table of this many steps of its length ([method _warp_maps]).
const WARP_LUT := 4096
const TRIP_GO_MOST := 0.6
const LAY_OUT := Vector2(0.8, 0.6)
const LAY_SHARE := 0.3
const LAY_CLEAR := 0.0003
## ...and is never stood off what it paints further than this (meters, [method _cleared]): its hairs bend against what it meets.
const BRUSH_STAND_MOST := 0.0015
const FLAT_BAND := 0.008
const FLAT_SPREAD := 0.2
## A face too broad for its pot's mouth is laid over it, flat: it rests this far over the rim ([method _pot_hold]); pressed, its
## face's middle goes down past the paint's surface this far, its back this much further under the finger, the finger as wide as
## this share of the mouth ([method _drape_on], prop_common.gdshaderinc's `drape_at`).
const DRAPE_CLEAR := 0.0005
const DRAPE_INTO := 0.0015
const DRAPE_DENT := 0.004
const DRAPE_FINGER := 0.35
## How a sponge is held by its corner ([constant Skins.FLAT_MANNERS]): its middle out of the surface, up along it and out to the
## side its work is on (shares, as [constant HELD_OUT]), nearer upright than a brush's handle; by its face, flat on the surface.
const CORNER_HELD := Vector3(0.85, 0.3, 0.3)
## ...and tipped onto its corner only as far as the work needs: its face tipped this many degrees toward its corner, a small wedge
## of it touching, its hand leaning that share of a corner's lean. The ways [constant WAYS] names them; the corner itself, held
## through its middle (about 60 degrees), is left to what is not laid from the picture.
const TILTS := {"tilt12": 12.0, "tilt25": 25.0, "tilt40": 40.0}
## A held tool stands in nothing: its own surface ([member tools]' `points`) is held clear of the surface it works on and what
## holds it, and of the pot it dips into, by the way it points nearest how a hand holds it there ([method _cleared], [method
## _pot_clear]) - tried this far from the surface's normal (degrees), each this many ways round it - and stood off only as far as
## it must.
const CLEAR_TILTS := [15.0, 30.0, 45.0, 60.0]
const CLEAR_ROUND := 12
## ...measured against the surface where it lies, every this far (meters), and this far past it all round (what holds it) - read
## across its slope, never straight down it (read down a cliff, a corner on a rim reads deep in it);
const CLEAR_CELL := 0.002
const CLEAR_BEYOND := 0.04
## ...the highest of it kept over blocks this many cells across, so what stands well over it is never looked at closer;
const CLEAR_BLOCK := 8
## ...and read across it no more than this much shallower than straight down;
const SLOPE_MOST := 1.5
## ...what a way of holding it a radian further from how a hand holds it costs, in how far it stands off the surface (meters), and
## how far a sponge's face may stand off before its corner is tried there ([method _held_keys]);
const CLEAR_TURN := 0.006
const FLAT_MOST := 0.004
## ...and the way between two places looked at, unless they are this close (millimeters) and turned less than this (degrees) -
## every that far along it and that much of its turn, at most so many times;
const ARC_STEP := 3.0
const ARC_TURN := 4.0
const ARC_LOOKS := 40
## ...clear of the surface by this much where it is not pressed onto it (meters).
const ARC_CLEAR := 0.003
## ...looked at only this far from either key (shares of the way): nearer, the key's own clearance is what holds it.
const ARC_ENDS := 0.15
## A tool moved to a place at least this far off on the surface (millimeters) is lifted off and carried over in an arc ([method
## _carried]): as high at its middle as this share of the way, between these (meters), and over the surface under its way by this
## much at least, looked at so many times along it - a hand never skims a face's every rise a few millimeters over it, turning to
## each.
const CARRY_FROM := 3.0
const CARRY_SHARE := 0.25
const CARRY_LEAST := 0.006
const CARRY_MOST := 0.05
const CARRY_CLEAR := 0.006
const CARRY_LOOKS := 12
## ...and every pose it is drawn at, whatever its plan ([method _kept_out]): standing in what it paints past what gives by no more
## than this (meters), turned up about its tip at most this far (degrees, found to within its halvings), else lifted out in at
## most this many steps.
const KEEP_OUT := 0.0005
## ...its handle and ferrule read off the surface itself, not its cells, within this of them (meters, [method _sunk_exact]), found
## every this far over their faces ([method tool_of]'s `stiff_dense`).
const EXACT_BAND := 0.003
const KEEP_EVERY := 0.002
## ...those points taken this many at a time, by the ball round them: a length of handle well over the surface is never looked at
## point by point.
const BALL_OF := 48
const KEEP_TURN_MOST := 40.0
const KEEP_HALVINGS := 7
const KEEP_LIFTS := 6
## ...a pot's wall kept this far from (meters, past the swirl of a rinse);
const CLEAR_WALL := 0.0055
## ...and the tool's surface found across each face of its box every this far (meters), at least two and at most POINTS_MOST a
## side: coarser, a sponge's flat face and a ferrule's lip stand in a mask's nose between samples.
const POINTS_EVERY := 0.005
const POINTS_MOST := 40
const POINTS_RIM := 0.0015
## ...its outermost rays this far inside its box's edges (meters): a part's faces are pushed apart along themselves ([constant
## Props.NUDGE], under a tenth of a millimeter), so a ray along an edge passes between two faces and the tool's edges and corners
## go unread.
const POINTS_INSET := 0.0002
## What a pressing tool touches is what it paints ([method _touched]): its surface found this finely (meters), and a bit of it
## touches the face within this of it, or in it (a sponge pushed in gives, and is drawn squashed onto it) - for the manners a tool
## presses on.
const TOUCH_EVERY := 0.001
const TOUCH_BAND := 0.0006
## ...a cell of what stands over the skin this much higher at one corner than another is a wall, read as high as it stands
## ([method _touched]).
const TOUCH_STEEP := 0.002
const TOUCHED := ["stipple", "pat"]
## ...and a brush's hairs, bent as they are drawn, paint what of them touches the face: for these manners, each line looked at
## every BRUSH_SAMPLE millimeters (a fill, twice that), the hairs from this far up them (what can reach the face).
const BRUSH_TOUCHED := ["line", "sweep", "dab"]
const BRUSH_SAMPLE := 0.5
## ...on a map this many pixels a millimeter, each bit of a hair that touches laid this wide (millimeters).
const BRUSH_PX := 4.0
const BRUSH_SPOT := 0.45
const HAIR_TOUCH_FROM := 0.35
## How near its aim a brush's hairs touch for it to have met it (millimeters, [method _gaps_in]).
const AIM_MET := 1.0
## A brush's tip is bent onto the face ([method _bend_to_surface]) by the least bend that brings it there: looked for in steps
## from this (meters), each twice the last, the step it is found in halved this many times, no further than this many times what
## would bring it there over a flat face.
const TIP_STEP := 0.00025
const TIP_HALVES := 5
const TIP_REACH := 2.0
## A brush keeps inside what it fills ([method _keep_inside]): its hairs may touch this far past its shape (millimeters), a moment
## touching past that at this many points or more has run past it, and its ways are looked at this many times;
const SPILL_MOST := 0.5
const SPILL_LEAST := 1
const SPILL_ROUNDS := 6
## ...eased off where it runs past, at the least this hard (a share of how hard it lays the rest).
const SPILL_LIGHTEST := 0.25
## A hand goes back over what it missed ([method _cover_gaps]): this many looks at what its presses touched, a gap as large as
## this worth a press (square millimeters), and a press put in after the first look this much harder (a soft sponge pushed into a
## crease).
const GAP_ROUNDS := 5
const GAP_LEAST := 1.0
const PRESS_HARD := 1.8
## The manners an element laid from the picture is laid in ([method _from_picture]): a sponge's dabs, a brush's dots, pulls and
## lines.
const PICTURE_MANNERS := ["stipple", "dab", "sweep", "line", "blend"]
## ...each in no more than this share of the time its shape's program took (the length the readers' words were written to); with
## no end the work runs past its words, and at 1.1 it stops with most of the picture's detail never begun.
const PICTURE_SLACK := 1.25
## ...and its readers told this share of its shape's time: what the operations laid from the picture took, all together
## (most finish before their time, once nothing worth a mark is left).
const PICTURE_TOLD := 1.0
## ...and a painter's operation (the painter's tools) as long as it took the painter, and this share more; worked this far round
## the region it drew where it meant it (millimeters)
const PLANNED_SLACK := 1.15
const PAINTER_GROW := 2.0
## ...a line's or dots' traced path as rough as a fill's shape is, and thinner: worked this far round it (millimeters)
const PICTURE_GROW_LINE := 15.0
## ...and a blend's softening of what was laid from the picture held to this many mip levels of its canvas
const PICTURE_BLEND_LOD := 1.0
## ...a foundation whole whatever its first coat takes, its goings-back over what is still thin held to this share of its shape's
## time: a corner's own dabs, each a thin film, take four times the dabs and two or three to a point; worked area by area, each
## print lighter at its edge and fainter as the load runs out, its broad prints fading over a share of their width and pressed
## hardest in their middles - never mostly a miss, its loads lasting, its last thin places evened.
const FOUNDATION_SLACK := 2.5
## ...and a sponge's dab laid from the picture this share of its touch's width across (a laid area is not larger than the
## corner that touched).
const PICTURE_CORNER := 0.25
## ...each point a press touched stamped on its reveal map this far round it (pixels of [constant Skins.WHEN_PX]): a point of the
## map is touched where its middle lies within it ([method Skins.touch_map]), and the look stamps as the map does ([method
## _gaps_left]).
const PRESS_SPOT := 0.75
## The ways a key may be held other than its program's own ([method _held_keys]' `ways`): 1 a sponge's or pad's corner, 2 a
## sponge's long end, held along its length, 3 its face, flat, 4 to 6 its face tipped onto its corner a little, more and most
## ([constant TILTS]).
const WAYS := ["", "corner", "end", "face", "tilt12", "tilt25", "tilt40"]
## ...and a press put in where the first missed, held its own way, touching no nearer where it is aimed than [constant AIM_MET],
## is held another way where that touches this much nearer it (millimeters, [method _press_miss]).
const REACH_BETTER := 0.3
## The paint on a brush's tip: as much as it shows just loaded, what never comes out until it is rinsed, and how long it takes to
## lay most of it (seconds).
const TIP_FULL := 0.9
const TIP_LEFT := 0.5
const TIP_LASTS := 18.0
## How long a tool's hairs take to settle after its act (seconds): it is posed that long after.
const SETTLE := 0.6
## How finely a skin's surface is found (millimeters between rays), and how far its edge may face away from its front (the cosine)
## or lie under the surface beside it (meters) before it counts as past the surface ([method _surface_of]).
const SURFACE_STEP := 2.0
const EDGE_FACING := 0.35
const EDGE_CLIFF := 0.004
## How far a stone's middle stands out of the surface (a share of its radius; below 0, under it): set into its glue, about two
## thirds of its radius shows.
const STONE_OUT := -0.05

const _CANVAS := preload("res://shaders/skin_paint.gdshader")

## The engine it is a member of (weak: the engine holds its members).
var work: Work:
	get:
		return null if _work_ref == null else _work_ref.get_ref() as Work
	set(v):
		_work_ref = null if v == null else weakref(v)
var _work_ref: WeakRef = null
## Every skin on the table: `{ti, name, part, holder, meshes, xform (its part into its holder's space), box (its own, meters),
## frame (millimeters), outline, shape, design, surface, canvas: [color viewport, finish viewport], items: {id: {...}}, stones,
## clear (what stands over it, [method _obstacles]), held ([method _held_keys])}`
var skins: Array[PaintSkin] = []
## Each tool a paint track works ("w3:pose"/"t1:pose" -> {tip, grip, kind, mm, tufts, sponges, node, len, x0, center, points,
## contact, contacts: {name: {tip, grip, give, bend, reach}}})
var tools := {}
## A trip's hold over its pot, found as it is first asked ([method _pot_clear]) - each its own, the bake's twin as the app's.
var _pots := {}
## The paint on each tool's tip over time: channel -> [[t, color or null], ...] in order ([method spans]).
var _loads := {}
## The programs made, kept across a puppeteer's acts written again: key -> {program, cover, when, rect}.
var _made := {}
## Which act lays each element, and which go over it again: "skin|id" -> {act, manner, tool}; and the order acts lay them.
var _layers := {}
var _host_doc := {}       # the painter at the table's elements, read once a build (`paint/elements.json` - [method _from_host])
var _dust: Array = []         # [{t, p}] a pat's puff of powder, and a sweep's
var _drawn_t := NAN
var _tool_views := {}         # channel -> its tool as a frame reads it ([ToolView], [method _tool_view])
var _surf_views: Array[SurfaceView] = []   # each skin's surface as a frame reads it ([method _surface_view])
var _press_views: Array[PressView] = []    # ...and what stands over it, pressed onto ([method _press_view])
var _paint_ents := {}         # channel -> its paint entries as a frame reads them ([PaintEntries], [method _paint_entries])
var _obstacle_views: Array[ObstacleView] = []   # what stands over each skin as a frame reads it ([method _obstacle_view])
var _no_tool: ToolView = ToolView.of(null)        # no tool, as a frame reads it ([method _tv_of])
var _skin_views: Array[SkinView] = []    # each skin's canvas as a frame reads it ([method _skin_views_now])
var _canvas_version := 0                 # moves when a canvas is made or its spans placed
var _canvas_seen := -1                   # ...the version [member _skin_views] were made at
var _no_kept := {}            # no holds kept ([method _surface_hold_pv])
var _held_gen := 0            # counts the times a skin's kept holds were made anew ([member PlanView.held])
var _holder_views: Array[HolderView] = []       # each skin's holder as a frame reads it ([method _holder_view])
# counts the times the tools or what the tracks keep were made anew: a [PlanView] of another is stale
var _plan_gen := 0
var _last_view: PlanView = null   # the plan last read through [method _held_at]
var _active: Array = []       # items whose time is now, as last found
var _creams: Array[Cream] = []   # the paints on the table, creams and powders
## What stands where the tools go ([method _map_tops]): the highest surface over each [constant TOPS_CELL] (-INF where none); its
## first cell's corner (the table's x, z) and how many cells across x and z. Made before the bake begins, only read after.
var _tops := PackedFloat32Array()
var _tops_at := Vector2.ZERO
var _tops_n := Vector2i.ZERO
## What has been found, by what it was found from, so a hand going back over what it missed finds again only what is new
## ([method _cover_gaps]): a tool held clear at a place ([method _cleared], by skin, place, way and tool), lifted between two keys
## ([method _held_keys]' arcs, by the two), and what it touches held so ([method _touched], by the hold). This thread's alone.
var _clear_memo := {}
var _arc_memo := {}
var _touch_memo := {}
# (how a tool was held clear at a place by a side, when the picture's dabs asked what it touched there - [method _side_touch])
var _side_held := {}
## ...and what a stroke touched, by the stroke itself (its places, its pace, what was on the tool): a dab put in moves when it is
## laid, not what it touches ([method _stroke_touches]).
var _stroke_memo := {}


## The laws it answers for in the work ([WorkMember]): paint laid, and a cloud of paint mixing in water.
const WORK_LAWS := ["paint", "cloud"]


func work_laws() -> PackedStringArray:
	return PackedStringArray(WORK_LAWS)


func work_pose(e: Dictionary, tau: float, d: float, T: float, from: Transform3D, x0: Transform3D, _q0: Vector3) -> Transform3D:
	var tr: ActTrack = e["track"]
	return pose(e, tr, tau, d, T, from, x0) if tr.law == "paint" else from


func work_color(e: Dictionary, tau: float, d: float, _T: float) -> Color:
	var tr: ActTrack = e["track"]
	return cloud_at(tr.for_track, e["from"], tau, d, _water_ml(tr)) if tr.law == "cloud" else e["from"]


## A thing taken: its skins to paint.
func work_took(ti: int, _t: Dictionary, b: Dictionary, _node: Node3D, _first: int) -> void:
	if not (b.get("skins", []) as Array).is_empty():
		take(ti, b)


func work_build_first(_sound: Dictionary) -> void:
	# (...the painter's elements read again: this member is kept across sets, and a painting made again keeps its folder's name)
	_host_doc = {}
	set_designs(work.painting().get("designs", {}))


func work_fitted() -> void:
	prepare()


## A plan made: each painted element laid from where its act now runs.
func work_planned() -> void:
	var painting: Array = []
	for ch: Variant in work._chan:
		for e: Variant in work._chan[ch]:
			if ((e as Dictionary)["track"] as ActTrack).law == "paint":
				painting.append(e)
	spans(painting)


func work_rebind_first() -> void:
	set_designs(work.painting().get("designs", {}))


func work_clear() -> void:
	clear()


## Each frame: what it lays as the acts run.
func work_tick_after(t: float) -> void:
	tick(t, work._chan)


## The painter stays the work's across sets.
func work_kept() -> bool:
	return true


## What can be painted, its design element by element, and what paints, to the agents ([method Work.parts_report]).
func work_report() -> PackedStringArray:
	return PackedStringArray(report())


## What act [param act] paints, and what no act paints yet ([method Work.check]).
func work_said_of(act: Act, t0: float, t1: float) -> PackedStringArray:
	var out := said(act, t0, t1)
	var left := unpainted()
	if not left.is_empty() and out.size() > 0:
		out.append(Rules.say(WORDS + "unpainted", {"ids": ", ".join(Array(left).map(func(x: String) -> String: return "\"%s\"" % x))}))
	return out


## A painting tool meets what it paints and the pots, water and towel it goes to, at any depth ([method touches]).
func work_meets(tr: ActTrack) -> Array:
	return touches(tr) if tr.law == "paint" else []


## A paint track keeps the act it paints for.
func work_track_taken(act: Act, tr: ActTrack) -> void:
	if tr.law == "paint":
		tr.act_name = act.name


## A paint track found on what it paints ([method resolve]); a part's copies paint nothing together.
func work_resolved(track: ActTrack) -> String:
	if track.law != "paint":
		return ""
	if track.ch.begins_with("g"):
		return Rules.say(WORDS + "fault_copies", {"part": track.part})
	return resolve(track)


## The water a brush is rinsed in clouds with what is rinsed out of it ([method cloud_at]).
func work_more_tracks(_act: Act, kept: Array[ActTrack]) -> Array[ActTrack]:
	var out: Array[ActTrack] = []
	for tr in kept:
		if tr.law == "paint" and not tr.rinse.is_empty():
			var cloud := _cloud_of(tr)
			if cloud != null:
				out.append(cloud)
	return out


func _init(w: Work) -> void:
	work = w


## A breath for the app's thread, in a long loop on a set built on a worker ([method Work.breathe]).
func _breathe() -> void:
	if work != null:
		work.breathe()


## The bake's own ([WorkPhysics]'s twin, [param w]): the same skins, tools, programs and paints, found before the bake began
## and only read on its thread - two threads share nothing either writes.
func twin_for(w: Work) -> WorkPaint:
	var t := WorkPaint.new(w)
	t.skins = skins
	t.tools = tools
	t._made = _made
	t._layers = _layers
	t._creams = _creams
	t._tops = _tops
	t._tops_at = _tops_at
	t._tops_n = _tops_n
	return t


func clear() -> void:
	for s in skins:
		for vp: Variant in s.canvas:
			if is_instance_valid(vp):
				(vp as Node).queue_free()
		for st: Variant in s.stone_nodes:
			if is_instance_valid(st):
				(st as Node).queue_free()
	skins = []
	_surf_views = []
	_press_views = []
	_obstacle_views = []
	_holder_views = []
	tools = {}
	_plan_gen += 1
	_clear_memo = {}
	_arc_memo = {}
	_raise_memo = {}
	_touch_memo = {}
	_side_held = {}
	_stroke_memo = {}
	_pots = {}
	_loads = {}
	_layers = {}
	_dust = []
	_active = []
	_drawn_t = NAN


# --- what is on the table ----------------------------------------------------------------------------

## Thing [param ti]'s skins as [method Props.build] made them ([param b]'s `skins`).
func take(ti: int, b: Dictionary) -> void:
	for s: Variant in b.get("skins", []):
		skins.append(PaintSkin.of(s as Dictionary, ti, String(work.things[ti].name)))
		_held_gen += 1


## Skin [param si]'s holds kept clear ([method _held_keys]) made [param held]: every plan view reads them anew ([member
## _held_gen]).
func keep_held(si: int, held: Dictionary) -> void:
	skins[si].held = held
	_held_gen += 1


## The skin a thing's name (and its part's, if it gives one) names, or -1.
func skin_named(thing: String, part := "") -> int:
	for k in skins.size():
		var s := skins[k]
		if String(s.name).to_lower() == thing.strip_edges().to_lower() \
			and (part.is_empty() or String(s.part).to_lower() == part.strip_edges().to_lower()):
			return k
	return -1


## The designs ([param doc], `skin.json` as parsed) on the skins they name - before the acts are found on the table, which
## name their elements.
func set_designs(doc: Dictionary) -> void:
	tools = {}
	_plan_gen += 1
	_pots = {}
	for s in skins:
		var sd := s
		sd.design = {}
		for d: Variant in doc.get("designs", []):
			if not (d is Dictionary):
				continue
			var dd: Dictionary = d
			if String(dd.get("thing", "")).to_lower() == String(sd.name).to_lower() and (String(dd.get("part", "")).is_empty()
					or String(dd.get("part", "")).to_lower() == String(sd.part).to_lower()):
				sd.design = Skins.sanitize(dd, sd.frame, String(sd.outline))
		if sd.surface == null:
			sd.surface = _surface_of(sd)


## The acts that paint ([member Work.acts], found on the table): each element's program for the tool that lays it, its
## pictures and its reveal map, its sprites in its skin's canvas - and each paint act's length at a hand's pace (`natural`,
## the least it is hurried to `min_length`), which the schedule and the readers go by.
func prepare() -> void:
	_layers = {}
	# The paints on the table, where each is taken up from - before the elements are given theirs ([method _pot_of]). A
	# powder is one too: patted on from its pot, it is a paint of its own, never folded into the nearest cream's coat
	_creams = []
	var cream := int((Props.MATERIALS["cream"] as Dictionary)["code"])
	var powder := int((Props.MATERIALS["powder"] as Dictionary)["code"])
	for ti in work.things.size():
		for m: Variant in work.things[ti].meshes:
			var mi := m as MeshInstance3D
			var mat := mi.material_override as ShaderMaterial
			if mat == null or mat.get_shader_parameter("kind") == null \
				or not int(mat.get_shader_parameter("kind")) in [cream, powder]:
				continue
			var box: AABB = work._world_of(mi) * mi.get_aabb()
			var cr := Cream.new()
			cr.color = mat.get_shader_parameter("color")
			cr.at = Vector3(box.get_center().x, box.end.y + 0.001, box.get_center().z)
			cr.ti = ti
			cr.name = String(work.things[ti].name)
			cr.powder = int(mat.get_shader_parameter("kind")) == powder
			_creams.append(cr)
	# Who lays each element: the first act that paints it, in the order the reading comes to them; any later one goes over it
	var pots := {}
	for a in _in_reading_order(work.acts):
		for t in a.tracks:
			if t.law != "paint":
				continue
			var si := t.skin
			if si < 0:
				continue
			var tool := tool_of(t.ch, t)
			for id: Variant in t.elements:
				var key := "%d|%s" % [si, String(id).to_lower()]
				if not _layers.has(key):
					var el := element(si, String(id))
					if el.is_empty():
						continue
					var manner := Skins.manner_of(el, tool.kind, t.manner)
					var mm := _width(tool, t, manner)
					# ...a tool that presses laid as wide as what of it touches, pressed as it is pressed ([method _touch_width]),
					# whatever width its track says
					if manner in TOUCHED and tool.has_touch:
						mm = _touch_width(tool, _contact_for(tool, manner))
					# ...in the paint of its pot, as thick as its color asks ([method _pot_of], [method _thickness]) - a smear the
					# paint it drags
					var pot := _pot_of(t, el) if String(el["kind"]) != "smear" \
						else String(pots.get(String(el["paint"]), el["paint"]))
					pots[String(el["paint"])] = pots.get(String(el["paint"]), pot)
					var thick := _thickness(Color.html(String(el["paint"])), Color.html(pot)) \
						if String(el["kind"]) in ["fill", "line", "dots"] else 1.0
					_layers[key] = {"act": a.name, "manner": manner, "mm": mm, "pot": pot,
						"thick": thick,
						"soft_over": float(el.get("soft", 0.0)) >= SOFT_GONE_OVER and String(el["kind"]) in ["fill", "line"]
							and tool.kind in ["brush", "sponge"]}
	_one_coat()
	_one_after_another()
	for si in skins.size():
		skins[si].rest_world = work._world_of(skins[si].holder)
		_canvas(si)
	_holder_views = []
	# ...what stands where the tools go, for their ways over it
	_map_tops()
	# ...what the painter at the table laid, played as it wrote it ([method _from_hosts]) - and what the picture wants, laid by
	# the tools element by element, where the surface was painted first ([method _from_picture])
	_from_hosts()
	_from_picture()
	# ...a hand going back over what it missed, before any act's length is known ([method _cover_gaps])
	_cover_gaps()
	# ...and how each tool is held at every place its programs keep, clear of what it works on ([method _cleared]): found here, on
	# this thread, before the bake reads them - and so each way inside an element is given the time its body needs ([method
	# _pace_keys])
	_hold_all()
	_pace_keys()
	# ...and each act's length at a hand's pace (every program it asks made now, before the bake reads them) - and how much of it
	# is its trips and moves, which an act given more time than it takes never slows ([method BeatsPart.place]'s `fixed`)
	for a in work.acts:
		var natural := 0.0
		var fixed := 0.0
		var paints := false
		for tr in a.tracks:
			if tr.law == "paint":
				paints = true
				var pl := _unhurried(a, tr)
				if float(pl["natural"]) > natural:
					natural = float(pl["natural"])
					fixed = maxf(natural - float(pl.get("work", 0.0)), 0.0)
		if paints:
			a.keep_natural(natural, natural * LEAST)
			a.fixed = fixed
			if not a.under:
				a.length = maxf(a.length, natural * LEAST)
			else:
				a.length = natural
	# ...and what a pressing tool touches, held so, is what it paints ([method _touch_all])
	_touch_all()
	# ...and where a blending brush goes over what was laid, softened there alone ([method _blend_touches])
	_blend_touches()
	# ...and what a pad or a sponge pressed onto a skin takes the shape of, found here, on this thread, never as it plays ([method
	# _press_field])
	for a in work.acts:
		for t in a.tracks:
			if t.law == "paint" and t.skin >= 0 and not t.ch.is_empty() \
				and (tool_of(t.ch, t).kind == "sponge" or tool_of(t.ch, t).flat):
				_press_field(skins[t.skin])


## How wide tool [param tool] lays paint for track [param tr] in [param manner] (millimeters): the track's `size`, else its own
## ([method Skins.width_for]).
static func _width(tool: PaintTool, tr: ActTrack, manner: String) -> float:
	return tr.size if tr.has_size else Skins.width_for(tool.kind, tool.mm, manner)


## Every paint track's tool held clear at each place of each program it goes through ([method _held_keys]), kept by its skin -
## each skin's whole map new, so what the bake reads is never written; what was found before for the same program and tool, kept.
func _hold_all() -> void:
	var fresh: Array = []
	for si in skins.size():
		_obstacles(skins[si])
		fresh.append({})
	for a in work.acts:
		for t in a.tracks:
			if t.law != "paint" or t.ch.is_empty() or t.skin < 0:
				continue
			var si := t.skin
			var ch := t.ch
			var tool := tool_of(ch, t)
			var was: Dictionary = skins[si].held
			var plan := plan_of(t, a.natural)
			for ph: Variant in plan["phases"]:
				if not (ph as Dictionary).has("prog"):
					continue
				var prog: Dictionary = (ph as Dictionary)["prog"]
				var contact := _contact_for(tool, String(prog.get("manner", "")))
				var key := _held_key(prog, ch, contact)
				if (fresh[si] as Dictionary).has(key):
					continue
				(fresh[si] as Dictionary)[key] = was[key] if was.has(key) else _held_keys(si, prog, tool, contact)
	for si in skins.size():
		keep_held(si, fresh[si])


static func _held_key(prog: Dictionary, ch: String, contact: String) -> String:
	return "%s|%s|%s" % [prog.get("id", ""), ch, contact]


## The map of what stands where the tools go ([member _tops]): over the things every paint track names - what it paints, its
## tool's own, its pots, water and towel, every paint on the table - the highest surface over each cell, as the table was built. A
## thing an act carries off is mapped where it stands until then; the tool's own place is low.
func _map_tops() -> void:
	_tops = PackedFloat32Array()
	var tis: Array = []
	for a in work.acts:
		for t in a.tracks:
			if t.law != "paint" or t.ch.is_empty():
				continue
			for ti in touches(t):
				if not tis.has(ti):
					tis.append(ti)
			var wi := t.wi
			if wi >= 0 and not tis.has(int(work.works[wi].thing)):
				tis.append(int(work.works[wi].thing))
	if tis.is_empty():
		return
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for ti: Variant in tis:
		var box: AABB = work._world_rest_thing(int(ti)) * (work.things[int(ti)].box as AABB)
		lo = lo.min(Vector2(box.position.x, box.position.z))
		hi = hi.max(Vector2(box.end.x, box.end.z))
	lo -= Vector2.ONE * TOPS_MARGIN
	hi += Vector2.ONE * TOPS_MARGIN
	var n := Vector2i(ceili((hi.x - lo.x) / TOPS_CELL), ceili((hi.y - lo.y) / TOPS_CELL))
	# ...every solid as it was built: the things' own and their parts'
	var meshes: Array = []
	for tj in work.things.size():
		var tm := work._mesh_of(tj)
		if tm != null:
			meshes.append([tm, Transform3D.IDENTITY, work.things[tj].mesh_box])
	for wi in work.works.size():
		var tm: Variant = work.works[wi].mesh
		if tm != null:
			meshes.append([tm, Transform3D.IDENTITY, work.works[wi].mesh_box])
	var raw := PackedFloat32Array()
	raw.resize(n.x * n.y)
	for k in n.y:
		_breathe()
		for i in n.x:
			var c := Vector3(lo.x + (float(i) + 0.5) * TOPS_CELL, 0.0, lo.y + (float(k) + 0.5) * TOPS_CELL)
			raw[k * n.x + i] = work._top_under([c], -1, 0.0, -1, meshes)
	_tops = raw
	_tops_at = lo
	_tops_n = n


## The highest thing mapped within [param reach] (meters, level) of [param p] ([method _map_tops]), or -INF.
func _top_at(p: Vector3, reach: float) -> float:
	if _tops.is_empty():
		return -INF
	var r := ceili(reach / TOPS_CELL)
	var i0 := floori((p.x - _tops_at.x) / TOPS_CELL)
	var k0 := floori((p.z - _tops_at.y) / TOPS_CELL)
	var top := -INF
	for k in range(maxi(k0 - r, 0), mini(k0 + r, _tops_n.y - 1) + 1):
		for i in range(maxi(i0 - r, 0), mini(i0 + r, _tops_n.x - 1) + 1):
			top = maxf(top, _tops[k * _tops_n.x + i])
	return top


## How far round its tip the tool of view [param tv] is as wide (meters, level).
static func _reach_of_v(tv: ToolView) -> float:
	return tv.mm_or_6 * 0.0005 + TOPS_BESIDE


## How high a way from [param pa] to [param pb] must lift (meters, at its highest; [param seed] its hand's) for a tool [param
## reach] wide round its tip ([method _reach_of_v]) to pass [constant Work.CLEAR_GAP] over what stands under it, looked at
## through its middle as a carry's is ([method Work._clearance]) - none for a way shorter than [constant
## Work.CLEAR_FROM], or nothing in it.
func _lift_over(pa: Vector3, pb: Vector3, seed: int, reach: float) -> float:
	if _tops.is_empty() or pa.distance_to(pb) < Work.CLEAR_FROM:
		return 0.0
	var need := 0.0
	for k in Work.CLEAR_SAMPLES:
		var u := lerpf(Work.CLEAR_SPAN.x, Work.CLEAR_SPAN.y, float(k) / float(Work.CLEAR_SAMPLES - 1))
		var shape := Hands.lift_at(u)
		if shape < Work.CLEAR_SHAPE:
			continue
		var p := Hands.carried(pa, pb, Vector3.ZERO, Vector3.ZERO, 0.0, u, seed)
		var top := _top_at(p, reach)
		if top > -INF:
			need = maxf(need, (top + Work.CLEAR_GAP - p.y) / shape)
	return minf(need, Work.CLEAR_MOST)


## The things paint track [param tr]'s tool goes into, as it is meant to: what it paints, and the pots, the water and the towel it
## goes to (one loaded with no `from` goes to whichever paint is nearest its color: every paint on the table) - pressed onto,
## never passing through ([method Work._pressed_by], [method WorkPhysics._painted_by]).
func touches(tr: ActTrack) -> PackedInt32Array:
	var out := PackedInt32Array()
	var names := [tr.press]
	for k: String in [tr.loads_from, tr.rinse, tr.dry]:
		names.append(k.get_slice("/", 0).get_slice(".", 0))
	for nm: Variant in names:
		var ti := work._thing_named(String(nm)) if not String(nm).is_empty() else -1
		if ti >= 0 and not out.has(ti):
			out.append(ti)
	if tr.loads_from.is_empty():
		for cr in _creams:
			if cr.ti >= 0 and not out.has(cr.ti):
				out.append(cr.ti)
	return out


static func _in_reading_order(acts: Array[Act]) -> Array[Act]:
	var rank := func(b: String) -> int: return 0 if b == "intro" else (100000 if b == "close" else int(b))
	var order: Array = []
	for i in acts.size():
		order.append([rank.call(acts[i].beat), i])
	order.sort()
	var out: Array[Act] = []
	for o: Variant in order:
		out.append(acts[int((o as Array)[1])])
	return out


## Element [param id] of skin [param si]'s design, or empty.
func element(si: int, id: String) -> Dictionary:
	for e: Variant in (skins[si].design as Dictionary).get("elements", []):
		if String((e as Dictionary)["id"]).to_lower() == id.strip_edges().to_lower():
			return e
	return {}


## What a paint track [param tr] needs on the table ([method Work._resolve]): the skin it paints (`skin`) and the
## elements it names there - "" when found, else why not.
func resolve(tr: ActTrack) -> String:
	var on := tr.on
	var thing := on.get_slice("/", 0)
	var part := on.get_slice("/", 1) if on.contains("/") else ""
	var si := skin_named(thing, part)
	if si < 0:
		var have := PackedStringArray()
		for s in skins:
			have.append(String(s.name)
				+ ("/" + String(s.part) if not String(s.part).is_empty() else ""))
		return Rules.say(WORDS + "fault_no_surface", {"on": on, "surfaces": ", ".join(have)})
	tr.skin = si
	var design: Dictionary = skins[si].design
	# A surface with no design has nothing to paint, and the act is told so rather than pressing its tool into the bare surface
	if (design.get("elements", []) as Array).is_empty():
		tr.elements = PackedStringArray()
		return Rules.say(WORDS + "fault_no_design", {"on": on})
	var kept := PackedStringArray()
	var missing := PackedStringArray()
	for id: Variant in tr.elements:
		if element(si, String(id)).is_empty():
			missing.append(String(id))
		else:
			kept.append(String(id))
	tr.elements = kept
	if not missing.is_empty():
		work.notes.append(Rules.say(WORDS + "fault_no_element", {"on": on,
			"ids": ", ".join(Array(missing).map(func(m: String) -> String: return "\"%s\"" % m))}))
	return "" if not kept.is_empty() else Rules.say(WORDS + "fault_no_elements", {"on": on, "ids": ", ".join(_ids(si))})


func _ids(si: int) -> PackedStringArray:
	var out := PackedStringArray()
	for e: Variant in (skins[si].design as Dictionary).get("elements", []):
		out.append(String((e as Dictionary)["id"]))
	return out


## What a tool is, found once for channel [param ch]: its tip and grip (its node's space, meters), what kind of tool it is
## ("brush" for a tuft, "sponge", or "tool"), how wide it works (millimeters), its tufts' and sponges' materials, its own surface
## (`points`) and the ways it is held (`contacts`: each a tip, a grip it points along, `give` (how far it is pressed in where
## hardest), `bend` (how far its hairs reach) and `reach` (how far its tip is from its middle)): a brush and a pad by their tip, a
## sponge by its face and by its corner.
func tool_of(ch: String, tr: ActTrack) -> PaintTool:
	if tools.has(ch):
		return tools[ch]
	var node: Node3D = null
	var pts := {}
	var meshes: Array = []
	if ch.begins_with("w"):
		var wi := tr.wi
		node = work.works[wi].node
		pts = work.works[wi].w.points
		meshes = node.find_children("*", "MeshInstance3D", true, false)
	else:
		var ti := tr.ti
		node = work.things[ti].node
		meshes = work.things[ti].meshes
	var tufts: Array = []
	var sponges: Array = []
	var box := AABB()
	var first := true
	var inv := work._world_of(node).affine_inverse()
	var faces := PackedVector3Array()
	# (...its hairs' apart from the rest - [method _sunk_node] lets hairs alone bend and give)
	var hair_faces := PackedVector3Array()
	var hair_box := AABB()
	var stiff_faces := PackedVector3Array()
	var stiff_box := AABB()
	for m: Variant in meshes:
		var mi := m as MeshInstance3D
		var mat := mi.material_override as ShaderMaterial
		var to_node := inv * work._world_of(mi)
		var b: AABB = to_node * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
		if mi.mesh != null:
			var own := to_node * MeshFaces.of(mi.mesh)
			faces.append_array(own)
			if mat != null and mat.has_meta("tuft"):
				hair_box = b if hair_faces.is_empty() else hair_box.merge(b)
				hair_faces.append_array(own)
			else:
				stiff_box = b if stiff_faces.is_empty() else stiff_box.merge(b)
				stiff_faces.append_array(own)
		if mat == null:
			continue
		if mat.has_meta("tuft"):
			tufts.append({"mat": mat, "mesh": mi, "tuft": mat.get_meta("tuft")})
		var kd: Variant = mat.get_shader_parameter("kind")
		if kd != null and int(kd) == int((Props.MATERIALS["sponge"] as Dictionary)["code"]):
			sponges.append({"mat": mat, "mesh": mi})
	var out := PaintTool.new()
	out.node = node
	out.tufts = tufts
	out.sponges = sponges
	out.box = box
	if not tufts.is_empty():
		var tf: Dictionary = (tufts[0] as Dictionary)["tuft"]
		out.kind = "brush"
		out.mm = float(tf["mm"])
		out.len = float(tf["len"])
		# (...as far as its hairs bend at all: a cotton swab's bud, wound tight on its stick, a little - [constant
		# Bristles.KINDS])
		out.bends = Bristles.bends_of(String(tf["kind"]))
		# its tip the tuft's, its grip back along the handle
		var to_node := inv * work._world_of((tufts[0] as Dictionary)["mesh"])
		var root: Vector3 = to_node * (tf["root"] as Vector3)
		var axis: Vector3 = (to_node.basis * (tf["axis"] as Vector3)).normalized()
		out.tip = root + axis * float(tf["len"])
		out.grip = root - axis * maxf(box.size.length() * 0.6, 0.05)
		# ...and its hairs' points, the lower two thirds of each (what can reach the face), with how far up its hair each is -
		# bent as the shader bends them, what of them touches the face is what it paints ([method _touched])
		var hp := PackedVector3Array()
		var hs := PackedFloat32Array()
		var hc := PackedByteArray()
		var seen_h := {}
		for td: Variant in tufts:
			var tmi: MeshInstance3D = (td as Dictionary)["mesh"]
			if tmi.mesh == null:
				continue
			var arr := tmi.mesh.surface_get_arrays(0)
			var tv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var tu2: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2] if arr[Mesh.ARRAY_TEX_UV2] != null else PackedVector2Array()
			var tu: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV] if arr[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
			if tu2.size() != tv.size():
				continue
			var tn := inv * work._world_of(tmi)
			for i in tv.size():
				if tu2[i].x < HAIR_TOUCH_FROM:
					continue
				var q := tn * tv[i]
				var key := Vector3i(roundi(q.x * 2500.0), roundi(q.y * 2500.0), roundi(q.z * 2500.0))
				if seen_h.has(key):
					continue
				seen_h[key] = true
				hp.append(q)
				hs.append(tu2[i].x)
				# (...the core's drawn in and down under the hairs as they splay - [method Bristles.core_at])
				hc.append(1 if i < tu.size() and tu[i].x > Bristles.CORE_MARK - 0.5 else 0)
		if not hp.is_empty():
			out.has_touch = true
			out.has_hairs = true
			out.touch = hp
			out.touch_s = hs
			out.touch_core = hc
			out.hair_root = root
			out.hair_axis = axis
	elif not sponges.is_empty():
		out.kind = "sponge"
		var dims := [box.size.x, box.size.y, box.size.z]
		dims.sort()
		out.mm = sqrt(float(dims[1]) * float(dims[2])) * 1000.0 * 0.7
		out.tip = Vector3(box.get_center().x, box.position.y, box.get_center().z)
		out.grip = Vector3(box.get_center().x, box.end.y, box.get_center().z)
	else:
		var dims := [box.size.x, box.size.y, box.size.z]
		var sorted := dims.duplicate()
		sorted.sort()
		var c := box.get_center()
		out.mm = clampf(float(dims.min()) * 1000.0, 3.0, 40.0)
		# A pad (a puff, a pad of cotton, a stamp): pressed with its face, as wide as that face - it is far thinner one way than
		# the others
		if float(sorted[0]) < float(sorted[1]) * 0.5 and float(sorted[1]) > float(sorted[2]) * 0.5:
			var thin := dims.find(sorted[0])
			var axis := Vector3.ZERO
			axis[thin] = box.size[thin] * 0.5
			out.mm = clampf(sqrt(float(sorted[1]) * float(sorted[2])) * 1000.0 * 0.7, 3.0, 60.0)
			out.tip = c - axis
			out.grip = c + axis
			out.flat = true
			# ...soft, as a puff is: drawn squashed where it is pressed ([constant PAD_GIVE], [method _tick_tool])
			for m: Variant in meshes:
				var pm := (m as MeshInstance3D).material_override as ShaderMaterial
				if pm != null:
					sponges.append({"mat": pm, "mesh": m})
		elif box.size.y >= box.size.x and box.size.y >= box.size.z:
			out.tip = Vector3(c.x, box.position.y, c.z)
			out.grip = Vector3(c.x, box.end.y, c.z)
		elif box.size.x >= box.size.z:
			out.tip = Vector3(box.position.x, c.y, c.z)
			out.grip = Vector3(box.end.x, c.y, c.z)
		else:
			out.tip = Vector3(c.x, c.y, box.end.z)
			out.grip = Vector3(c.x, c.y, box.position.z)
	for k: Variant in pts:
		if String(k).to_lower() == "tip":
			out.tip = pts[k]
		elif String(k).to_lower() == "grip":
			out.grip = pts[k]
	if tr.has_size:
		out.mm = tr.size
	# ...and how it is held, its own surface clear of what it works on
	var c := box.get_center()
	var tm: TriangleMesh = Work._ray_mesh(faces) if not faces.is_empty() else null
	out.x0 = work._rest.get(ch, work._world_of(node))
	# ...and a flat brush's broad way, its node's space ([method _node_at] turns it to its stroke)
	if not tufts.is_empty() and String(((tufts[0] as Dictionary)["tuft"] as Dictionary)["kind"]) in ["flat", "fan"] \
		and ((tufts[0] as Dictionary)["tuft"] as Dictionary).has("across"):
		var to_node_t := inv * work._world_of((tufts[0] as Dictionary)["mesh"])
		out.has_across = true
		out.across = (to_node_t.basis * (((tufts[0] as Dictionary)["tuft"] as Dictionary)["across"] as Vector3)).normalized()
	out.center = c
	# ...a brush's handle and ferrule found apart from its hairs, the first `stiff` of its points: only its hairs bend and give as
	# it is pressed ([method _sunk_node]). Read forgiving the hairs' bend, a ferrule laid low on its belly stands in the mask's
	# nose where the clearance reads it clear. And its rims as its mesh has them, a point every POINTS_RIM: rays across its box
	# graze a ferrule's lip, its lowest edge laid low, and a flat brush's on a nose's ridge
	if out.kind == "brush" and not stiff_faces.is_empty() and not hair_faces.is_empty():
		var stiff := _surface_points(Work._ray_mesh(stiff_faces), stiff_box)
		var seen := {}
		for v in stiff_faces:
			var cell := Vector3i((v / POINTS_RIM).round())
			if not seen.has(cell):
				seen[cell] = true
				stiff.append(v)
		out.stiff = stiff.size()
		# ...and, for a pose as it is drawn ([method _kept_out]), its handle and ferrule found every KEEP_EVERY over each of their
		# faces: between points 5 mm apart a ferrule's lip laid on a nose's ridge stands in it
		out.has_stiff_dense = true
		out.stiff_dense = _up_from(_dense_points(stiff_faces, KEEP_EVERY), out.tip, out.grip)
		out.stiff_balls = _balls_of(out.stiff_dense)
		stiff.append_array(_surface_points(Work._ray_mesh(hair_faces), hair_box))
		out.points = stiff
	else:
		out.points = _surface_points(tm, box)
	var kind := out.kind
	var bends := out.bends
	var held := {"tip": out.tip, "grip": out.grip, "give": GIVE if kind == "sponge"
		else (out.len * TIP_PUSH * bends if kind == "brush" else (PAD_GIVE if out.flat else 0.0)),
		"bend": out.len * bends if kind == "brush" else 0.001}
	out.ch = ch
	out.contact = "face" if kind == "sponge" or out.flat else "tip"
	out.contacts = {out.contact: held}
	# A brush laying a fill pressed deeper, its belly brought down onto the face ([constant BELLY_PUSH]; held low, [constant
	# HELD_LOW])
	if kind == "brush":
		out.contacts["belly"] = {"tip": out.tip, "grip": out.grip, "give": out.len * BELLY_PUSH
			* bends, "bend": out.len * bends}
	# A sponge's corner: the point of its surface toward a corner of its box, held through its middle
	if kind == "sponge":
		var corner := box.position
		var hit := Work._ray(tm, corner + (corner - c).normalized() * 0.01, (c - corner).normalized()) if tm != null else {}
		out.contacts["corner"] = {"tip": hit["position"] if not hit.is_empty() else corner, "grip": c,
			"give": GIVE, "bend": 0.001}
		# ...and its face tipped onto that corner a little ([constant TILTS]): the corner down, held along a way between the
		# face's and the corner's, as far from the corner as its middle is
		var c_tip: Vector3 = hit["position"] if not hit.is_empty() else corner
		var flat_up := ((held["grip"] as Vector3) - (held["tip"] as Vector3)).normalized()
		var to_mid := (c - c_tip).normalized()
		var steepest := flat_up.angle_to(to_mid)
		for nm: Variant in TILTS:
			var share := clampf(deg_to_rad(float(TILTS[nm])) / maxf(steepest, 1e-3), 0.0, 1.0)
			out.contacts[nm] = {"tip": c_tip, "grip": c_tip + flat_up.slerp(to_mid, share)
				* c_tip.distance_to(c), "give": GIVE,
				"bend": 0.001, "lean": share}
		# ...and that corner held along its length, toward the middle of its far end: how it is dipped into its paint - its long
		# side steep and its end's corner down, as a hand dips a wedge. Through its middle, balanced on the corner, a box is as
		# wide as it can be just over it, and a pot's rim kept all but the corner out of the cream
		var long := 0 if box.size.x >= box.size.y and box.size.x >= box.size.z else (1 if box.size.y >= box.size.z else 2)
		var far := c
		far[long] = box.end[long]
		out.contacts["end"] = {"tip": hit["position"] if not hit.is_empty() else corner, "grip": far,
			"give": GIVE, "bend": 0.001}
	for nm: Variant in out.contacts:
		var hd: Dictionary = out.contacts[nm]
		hd["reach"] = maxf(((hd["tip"] as Vector3) - c).dot(((hd["tip"] as Vector3) - (hd["grip"] as Vector3)).normalized()),
			0.002)
	# ...a pad tipped onto its edge where its face cannot reach (round a nose, a puff's 45 mm face held off the creases beside
	# it): the point of its edge toward a corner of its box, held through its middle, as a sponge's corner is ([method
	# _held_keys])
	if out.flat:
		var corner_p := box.position
		var hit_p := Work._ray(tm, corner_p + (corner_p - c).normalized() * 0.01, (c - corner_p).normalized()) if tm != null \
			else {}
		out.contacts["corner"] = {"tip": hit_p["position"] if not hit_p.is_empty() else corner_p, "grip": c,
			"give": PAD_GIVE, "bend": 0.001,
			"reach": maxf(((hit_p["position"] if not hit_p.is_empty() else corner_p) as Vector3 - c).length(), 0.002)}
	# ...and its surface found finely, for what of it touches the face ([method _touched]): a sponge's, a pad's
	if kind == "sponge" or out.flat:
		var tn: Array = []
		out.has_touch = true
		out.touch = _surface_points(tm, box, TOUCH_EVERY, 90, tn)
		out.touch_n = PackedVector3Array(tn)
	tools[ch] = out
	return out


## Where a tool's own surface is (its node's space): rays straight in from across each face of its box [param box], every
## [constant POINTS_EVERY], where each meets [param tm] - a box's corners and its faces to their edges alike. Given an Array
## [param normals], the way each faces is put in it. Points over each of triangles [param faces] (three a face) no further than
## [param every] apart along each of its two edges, one kept each [constant POINTS_RIM], so a long, thin face is looked at along
## its length.
static func _dense_points(faces: PackedVector3Array, every: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	var seen := {}
	for k in range(0, faces.size() - 2, 3):
		var a := faces[k]
		var e1 := faces[k + 1] - a
		var e2 := faces[k + 2] - a
		var nu := maxi(ceili(e1.length() / every), 1)
		var nv := maxi(ceili(e2.length() / every), 1)
		for i in nu + 1:
			for j in nv + 1:
				var u := float(i) / float(nu)
				var v := float(j) / float(nv)
				if u + v > 1.0001:
					continue
				var p := a + e1 * u + e2 * v
				var cell := Vector3i((p / POINTS_RIM).round())
				if not seen.has(cell):
					seen[cell] = true
					out.append(p)
	return out


## Points [param pts] in order from [param tip] toward [param grip].
static func _up_from(pts: PackedVector3Array, tip: Vector3, grip: Vector3) -> PackedVector3Array:
	var along := (grip - tip).normalized()
	var by: Array[Vector2] = []
	for i in pts.size():
		by.append(Vector2((pts[i] - tip).dot(along), i))
	by.sort()
	var out := PackedVector3Array()
	for v in by:
		out.append(pts[int(v.y)])
	return out


## A ball (its middle, its radius) round each [constant BALL_OF] of points [param pts], in order.
static func _balls_of(pts: PackedVector3Array) -> PackedVector4Array:
	var out := PackedVector4Array()
	for from in range(0, pts.size(), BALL_OF):
		var box := AABB(pts[from], Vector3.ZERO)
		for i in range(from, mini(from + BALL_OF, pts.size())):
			box = box.expand(pts[i])
		var c := box.get_center()
		out.append(Vector4(c.x, c.y, c.z, box.size.length() * 0.5))
	return out


## Where rays straight in across each face of [param box] meet mesh [param tm], every [param every] (at most [param most] a side),
## the outermost [constant POINTS_INSET] inside its edges; and, into [param normals] where given, which way the surface faces at
## each.
static func _surface_points(tm: TriangleMesh, box: AABB, every := POINTS_EVERY, most := POINTS_MOST,
	normals: Variant = null) -> PackedVector3Array:
	var out := PackedVector3Array()
	if tm == null:
		return out
	var b := box.grow(0.002)
	var inset := Vector3(minf(POINTS_INSET, box.size.x * 0.25), minf(POINTS_INSET, box.size.y * 0.25),
		minf(POINTS_INSET, box.size.z * 0.25))
	var lo := box.position + inset
	var hi := box.end - inset
	for ax in 3:
		var u := (ax + 1) % 3
		var v := (ax + 2) % 3
		var nu := clampi(ceili(box.size[u] / every) + 1, 2, most)
		var nv := clampi(ceili(box.size[v] / every) + 1, 2, most)
		for side in 2:
			var into := Vector3.ZERO
			into[ax] = 1.0 if side == 0 else -1.0
			for i in nu:
				for j in nv:
					var q := b.position
					q[ax] = b.position[ax] if side == 0 else b.end[ax]
					q[u] = lerpf(lo[u], hi[u], float(i) / float(nu - 1))
					q[v] = lerpf(lo[v], hi[v], float(j) / float(nv - 1))
					var hit := Work._ray(tm, q, into)
					if not hit.is_empty():
						out.append(hit["position"])
						# (...and, asked for, which way it faces there - out, against the ray that found it)
						if normals != null:
							var hn: Vector3 = hit["normal"]
							(normals as Array).append(-hn if hn.dot(into) > 0.0 else hn)
	return out


## Where tool [param tool] touches skin [param si] held [param h] (the table's space, the skin as it rests): every bit of its
## surface ([method tool_of]'s `touch`) within [constant TOUCH_BAND] of what stands over the skin, or in it - a sponge pushed in
## gives and is drawn squashed onto it - as millimeters across and down the skin's front ([method at_mm]'s).
func _touched(si: int, tool: PaintTool, h: Array, bend := Vector3.ZERO, splay := 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	var pts: PackedVector3Array = tool.touch
	if pts.is_empty():
		return out
	# (a press is looked at again round after round, and kept; a brush's every moment is its own)
	var keep := not tool.has_hairs
	var tk := ""
	if keep:
		tk = "%d|%s|%s|%s|%s|%s" % [si, tool.ch, h[0], h[1], h[2], _contact_of(h)]
		if _touch_memo.has(tk):
			return _touch_memo[tk]
	# ...a brush's hairs bent [param bend] aside and splayed [param splay] (its node's space, [method Bristles.target]), as
	# prop_common's `bristle_bend` draws them: an arc as long as each hair, spread out from the middle
	if tool.has_hairs and (bend.length_squared() > 1e-12 or splay > 0.0):
		var hs: PackedFloat32Array = tool.touch_s
		var hc: PackedByteArray = tool.touch_core
		var root: Vector3 = tool.hair_root
		var ax: Vector3 = tool.hair_axis
		var hl := maxf(tool.len, 1e-4)
		var aside := bend - ax * bend.dot(ax)
		var side := aside.length()
		var th := Bristles.arc_angle(minf(side / hl, Bristles.ASIDE_MOST))
		var along := aside / side if side > 1e-9 else Vector3.ZERO
		var rr := hl / th if th > 1e-4 else 0.0
		var bent := PackedVector3Array()
		bent.resize(pts.size())
		for i in pts.size():
			var sv := hs[i]
			var p := pts[i]
			var off := p - root
			var out_by := splay * sv * 1.2
			if i < hc.size() and hc[i] == 1:
				var core := Bristles.core_at(sv, splay)
				p -= ax * off.dot(ax) * core.y
				sv = core.x
				out_by = core.z
			var q := p + (off - ax * off.dot(ax)) * out_by
			if th > 1e-4:
				q += ax * (rr * sin(th * sv) - hl * sv) + along * rr * (1.0 - cos(th * sv))
			bent[i] = q
		pts = bent
	var sd := skins[si]
	var g := _obstacles(sd)
	var to_front: Transform3D = (g["to_part"] as Transform3D) * _node_at(h, tool, tool.x0)
	var qs: PackedVector3Array = to_front * pts
	var box: AABB = sd.box
	var at: Vector2 = g["at"]
	var n: Vector2i = g["n"]
	var Z: PackedFloat32Array = g["z"]
	var top: PackedFloat32Array = g["top"]
	var bn: Vector2i = g["bn"]
	# ...a pad pressed onto it takes its shape as it is drawn ([method _press_point]): what of it is drawn within the band of it
	# touches, where it is drawn - its face sagged into a hollow beside what it is pressed onto, what would go into it laid on it.
	# (A sponge, whose foam does not sag, touches by the reading below, its stipple's go-back loop tuned to it.)
	var nn: PackedVector3Array = tool.touch_n
	if nn.size() == pts.size() and h.size() > 3 and bool(h[3]) and tool.flat:
		var ps := _press_of(tool, h, to_front)
		var pf := _press_field(sd)
		# (looked at closer under what stands highest round it read every 2 mm, and as far over it as a ridge between those
		# stands)
		var reach := TOUCH_BAND + ps.sag + CLEAR_CELL
		var low := _press_touches()
		for idx in qs.size():
			var q := qs[idx]
			var fx := (q.x - at.x) / CLEAR_CELL
			var fy := (q.y - at.y) / CLEAR_CELL
			if fx < 0.0 or fy < 0.0 or fx > float(n.x - 1) or fy > float(n.y - 1):
				continue
			if q.z - top[(mini(int(fy), n.y - 2) / CLEAR_BLOCK) * bn.x + mini(int(fx), n.x - 2) / CLEAR_BLOCK] > reach:
				continue
			var lands := _press_point(pf, ps, q, nn[idx])
			if not is_nan(lands.w) and lands.w <= low:
				out.append(Vector2((lands.x - box.position.x) * 1000.0, (box.end.y - lands.y) * 1000.0))
		if keep:
			_touch_memo[tk] = out
		return out
	for q in qs:
		var fx := (q.x - at.x) / CLEAR_CELL
		var fy := (q.y - at.y) / CLEAR_CELL
		if fx < 0.0 or fy < 0.0 or fx > float(n.x - 1) or fy > float(n.y - 1):
			continue
		var i := mini(int(fx), n.x - 2)
		var j := mini(int(fy), n.y - 2)
		# (a point over the highest of what is round it touches nothing there: most of a brush's hairs, most of the time)
		if q.z - top[(j / CLEAR_BLOCK) * bn.x + i / CLEAR_BLOCK] > TOUCH_BAND:
			continue
		var k := j * n.x + i
		var z00 := Z[k]
		var z10 := Z[k + 1]
		var z01 := Z[k + n.x]
		var z11 := Z[k + n.x + 1]
		var z := -INF
		if z00 == -INF or z10 == -INF or z01 == -INF or z11 == -INF:
			# (by the rim, part of the cell off the surface: the highest of it there is - skipped, a band along the rim would
			# never show)
			z = maxf(maxf(z00, z10), maxf(z01, z11))
			if z == -INF:
				continue
		else:
			var a := fx - float(i)
			z = lerpf(lerpf(z00, z10, a), lerpf(z01, z11, a), fy - float(j))
			# (...and where it falls steeply across the cell - a rim's wall - as high as it stands there: read between, a point on
			# the wall's top would stand over a surface dropped to the board beside it)
			var hi := maxf(maxf(z00, z10), maxf(z01, z11))
			if hi - minf(minf(z00, z10), minf(z01, z11)) > TOUCH_STEEP:
				z = hi
		if q.z - z <= TOUCH_BAND:
			out.append(Vector2((q.x - box.position.x) * 1000.0, (box.end.y - q.y) * 1000.0))
	if keep:
		_touch_memo[tk] = out
	return out


## How wide tool [param tool] touches held [param contact] and pressed its hardest, on something flat (millimeters): as wide as a
## disc as large as what of it touches ([method _touched]'s test) - a sponge's corner pushed in as far as it gives, a puff's face.
func _touch_width(tool: PaintTool, contact: String) -> float:
	var pts: PackedVector3Array = tool.touch
	if pts.is_empty():
		return tool.mm
	var axis := (Vector3.UP * CORNER_HELD.x + Vector3.BACK * CORNER_HELD.y).normalized() if contact == "corner" else Vector3.UP
	var give := float(_contact(tool, contact)["give"])
	var hold := [Vector3(0.0, TOUCH, 0.0) - axis * give, axis, 1.0, true, TRIP_LIFT, contact]
	var x := _node_at(hold, tool, tool.x0)
	# (...drawn as it takes the shape of what it is pressed onto - [method press_lands] - in the flat's own front: across, along,
	# out)
	var nn: PackedVector3Array = tool.touch_n
	var ps: PressHold = _press_of(tool, hold, Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP).inverse(),
		Vector3.ZERO) * x) if nn.size() == pts.size() and tool.flat else null
	var cells := {}
	var qs := x * pts
	var low := _press_touches() if ps != null else TOUCH_BAND
	for i in qs.size():
		var q := qs[i]
		var hh := q.y
		if ps != null:
			var qf := Vector3(q.x, -q.z, q.y)
			hh = press_lands(q.y, maxf((qf - ps.tip).dot(ps.up), 0.0), smoothstep(-0.2, 0.2, nn[i].normalized().dot(ps.up_own)),
				ps.sag)
		if hh <= low:
			cells[Vector2i(floori(q.x / TOUCH_EVERY), floori(q.z / TOUCH_EVERY))] = true
	var mm2 := float(cells.size()) * pow(TOUCH_EVERY * 1000.0, 2.0)
	return clampf(sqrt(mm2 * 4.0 / PI), 2.0, tool.mm)


## The painting is the design ([PaintLayers]): where the surface was painted first as a picture (`ref` of
## [method Work.painting]), each element a tool lays by dabs, pulls or lines is an operation (its act's tool, pot, manner, and its
## shape grown a little) laid from the picture on one canvas, element by element in the order the reading comes to their acts:
## strokes only where the canvas still differs from the picture and the tool's footprint fits, each made by the program the show
## plays and drawn as the tool lays it. That program, paint (the marks' own coverage) and reveal are the element's, with no gap
## loop or touch map. An element whose fill is the whole surface, first, is a foundation: its own paint, laid by the corner's own
## dabs, each a thin film, gone back over until whole, never spreading past where a dab touched. The decorator's shape says where,
## the picture what, the tool how.
func _from_picture() -> void:
	var given := work.painting()
	var ref: Image = given.get("ref")
	if ref == null:
		return
	var on := String(given.get("ref_on", ""))
	var si := skin_named(on.get_slice("/", 0), on.get_slice("/", 1) if on.contains("/") else "") if not on.is_empty() \
		else (0 if not skins.is_empty() else -1)
	if si < 0:
		return
	var sd := skins[si]
	var frame: Vector2 = sd.frame
	var creams: Array = []
	for cr in _creams:
		if not cr.powder:
			creams.append(cr.color)
	if creams.is_empty():
		return
	# (...the elements as their acts come in the reading, and the paint of the first that fills the whole surface the picture's
	# ground)
	var ops: Array = []
	var ground := Color(-1, -1, -1)
	for a in _in_reading_order(work.acts):
		for t in a.tracks:
			if t.law != "paint" or t.skin != si or t.ch.is_empty():
				continue
			for id: Variant in t.elements:
				var lay: Dictionary = _layers.get("%d|%s" % [si, String(id).to_lower()], {})
				var ed := element(si, String(id))
				if lay.is_empty() or ed.is_empty() or lay.get("act") != a.name:
					continue
				# (...a smear too, laid as a line of the paint it drags)
				if String(ed["kind"]) != "smear" \
					and (not String(lay["manner"]) in PICTURE_MANNERS or not String(ed["kind"]) in ["fill", "line", "dots"]):
					continue
				var whole := String(ed["kind"]) == "fill" and String(ed.get("d", "")) == "all"
				if whole and ground.r < 0.0:
					ground = Color.html(String(lay.get("pot", ed["paint"])))
				ops.append({"id": String(id).to_lower(), "ed": ed, "lay": lay, "track": t, "base": whole and ops.is_empty()})
	if ops.is_empty():
		return
	if ground.r < 0.0:
		ground = creams[0]
		for c: Variant in creams:
			if (c as Color).get_luminance() > ground.get_luminance():
				ground = c
	# (...the surface where its own outline says, never where the picture's clear edge does)
	var surface := PackedByteArray()
	var whole_cov := Skins.cover({"kind": "fill", "d": "all"}, Rect2(Vector2.ZERO, frame), PaintLayers.PX,
		String(sd.outline), frame)
	if whole_cov != null:
		surface = covered_in(whole_cov)
	# (...its canvas begun only for an element it lays itself: the painter at the table's elements bring their own)
	var pl: PaintLayers = null
	for od: Dictionary in ops:
		var ed: Dictionary = od["ed"]
		var lay: Dictionary = od["lay"]
		var item: Dictionary = (sd.items as Dictionary).get(String(od["id"]), {})
		if item.is_empty():
			continue
		var made: PaintMade = item["made"]
		# (...laid by the painter at the table: played as it wrote it, never laid again here - [method _from_hosts])
		if not _host_of(ed).is_empty():
			continue
		# (...as long as its act was planned: the program its shape made, the length the readers' words were written to - kept
		# from the first build, before it is laid)
		if not (made.shape_natural != null):
			made.shape_natural = float((made.program as Dictionary).get("natural", 0.0))
		# (...its picture as wide as its tool reaches round where it works, its sprites made to fit)
		var reach := float(lay["mm"]) * 0.5 + PaintLayers.RAGGED + PaintLayers.EDGE_SOFT + PaintLayers.REGION_GROW + 1.0
		var rect := Skins.rect_of(ed, frame, reach)
		made.rect = rect
		var blank := Image.create(maxi(int(ceil(rect.size.x * CANVAS_PX)), 1), maxi(int(ceil(rect.size.y * CANVAS_PX)), 1), false,
			Image.FORMAT_L8)
		blank.fill(Color.WHITE)
		made.cover_tex = ImageTexture.create_from_image(blank)
		for sp: Variant in item["sprites"]:
			(sp as Sprite2D).texture = made.cover_tex
			(sp as Sprite2D).position = rect.position * CANVAS_PX
		if pl == null:
			pl = PaintLayers.begin(ref, frame, _bare_of(sd), creams, ground, surface)
		var region := PackedByteArray()
		var cov := Skins.cover(ed, Rect2(Vector2.ZERO, frame), PaintLayers.PX, String(sd.outline), frame)
		if cov != null and cov.get_width() == pl.w and cov.get_height() == pl.h:
			region = covered_in(cov)
		# (...a sponge's dab as wide as its corner touches - its touch's width is the widest it ever presses, half again what a
		# press lays)
		var r_mark := float(lay["mm"]) * (PICTURE_CORNER if String(lay["manner"]) == "stipple" else 0.5)
		var smear := String(ed["kind"]) == "smear"
		if smear:
			r_mark = maxf(float(ed.get("width", 1.2)) * 0.5, 0.6)
		# ...and a sponge dabbed with whichever side the work needs, judged by what that side really touches there, as the show
		# will pose it
		var od_tr: ActTrack = od["track"]
		var tool := tool_of(od_tr.ch, od_tr)
		var sides: Array = []
		var touch := Callable()
		if String(lay["manner"]) == "stipple" and tool.kind == "sponge" and not smear:
			# (...the broadest first, then tipped onto its corner more and more - never further than 40 degrees: a corner held
			# through its middle turns the sponge 60)
			for side: Variant in ["face", "tilt12", "tilt25", "tilt40"]:
				if tool.contacts.has(side):
					sides.append(side)
			touch = func(xy: Vector2, side: String, press: float) -> PackedVector2Array: return _side_touch(si, tool, side, xy, press)
		var res := pl.lay({"id": od["id"], "manner": "line" if smear else String(lay["manner"]),
			"paint": Color.html(String(lay.get("pot", ed["paint"]))),
			"opacity": clampf(float(ed.get("opacity", 1.0)) * float(lay.get("thick", 1.0)), 0.1, 1.0), "r": r_mark,
			"region": PackedByteArray() if bool(od["base"]) else region, "base": bool(od["base"]), "rect": made.rect,
				"frame": frame,
			"grow": PAINTER_GROW if ed.get("plan") is Dictionary
				else (PICTURE_GROW_LINE if String(ed["kind"]) in ["line", "dots", "smear"] else PaintLayers.REGION_GROW),
			"seed": hash([String(od["id"]), String(lay["manner"])]),
			"budget": _picture_budget(ed, made, bool(od["base"])),
			"mix": ((ed.get("plan", {}) as Dictionary).get("mix", []) as Array).map(func(c: Variant) -> Color: return Color.html(String(c))) if ed.get("plan") is Dictionary else [],
			"touch": touch, "sides": sides})
		var prog: Dictionary = res["program"]
		# (...by which its holds are kept - [method _held_keys]: a program laid again on another canvas is another program)
		prog["id"] = "%s|picture|%d" % [String(od["id"]), hash(prog["keys"])]
		prog["pot"] = String(lay.get("pot", ed["paint"]))
		made.program = prog
		made.planned = prog
		made.laid = true
		made.foot = res["coverage"]
		made.foot_tex = ImageTexture.create_from_image(res["coverage"])
		made.when = res["when"]
		made.when_tex = ImageTexture.create_from_image(res["when"])
		# (...and built up as it was laid: each point at what the marks so far have laid there - [method PaintLayers.render])
		made.built_tex = [ImageTexture.create_from_image((res["built"] as Array)[0]),
			ImageTexture.create_from_image((res["built"] as Array)[1])]
		made.built_when = res["built_when"]
		made.built_when_tex = [ImageTexture.create_from_image((res["built_when"] as Array)[0]),
			ImageTexture.create_from_image((res["built_when"] as Array)[1])]
		# (...in the colors its marks carry, where they carry their own - mixed on the palette, or taken up from the surface by a
		# clean brush)
		made.tint_tex = ImageTexture.create_from_image(res["tint"]) if res.get("tint") is Image else null
		for m: Variant in item["mats"]:
			var mat := m as ShaderMaterial
			mat.set_shader_parameter("tinted", made.tint_tex != null)
			if made.tint_tex != null:
				mat.set_shader_parameter("tint_map", made.tint_tex)
			mat.set_shader_parameter("foot", made.foot_tex)
			mat.set_shader_parameter("footed", true)
			mat.set_shader_parameter("when_map", made.when_tex)
			mat.set_shader_parameter("laid_map", (made.built_tex as Array)[0])
			mat.set_shader_parameter("laid_when", (made.built_when_tex as Array)[0])
			mat.set_shader_parameter("laid_map2", (made.built_tex as Array)[1])
			mat.set_shader_parameter("laid_when2", (made.built_when_tex as Array)[1])
			mat.set_shader_parameter("laid_on", true)
			# (...the marks' own coverage is the paint - its film, its load, its thinness laid in it already)
			mat.set_shader_parameter("pressed", 0)
			mat.set_shader_parameter("opacity", 1.0)
			# (...softened by a blend no more than [constant PICTURE_BLEND_LOD]: the planner never sees a blend's blur, and
			# blurred whole a blended element's every detail goes)
			var lods: Vector2 = mat.get_shader_parameter("lods")
			mat.set_shader_parameter("lods", Vector2(0.0, minf(lods.y, PICTURE_BLEND_LOD)))


## An element the painter at the table laid (hosts/paint/export.py): its program - the hand's keys and
## strokes, on the show's own pace - and its maps - what each point holds after each of its marks and when, what it comes
## to, its own colors - read from `paint/elements.json` as the host wrote them, and played as they are. Every element the
## painter laid is played from its program and maps - whatever act it falls in, its manner, or whether the surface has a
## picture - never laid again by the show's own painter.
func _from_hosts() -> void:
	for si in skins.size():
		var items: Dictionary = skins[si].items
		for id: Variant in items:
			var item: Dictionary = items[id]
			var host_id := _host_of(item["el"])
			if not host_id.is_empty():
				_from_host(item, host_id, String(id), si)


## The painter host's element design element [param ed] plays; "" when the show lays it itself.
static func _host_of(ed: Dictionary) -> String:
	return String((ed.get("plan", {}) as Dictionary).get("host", "")) if ed.get("plan") is Dictionary else ""


## Element [param id] of skin [param si] ([param item]) played from the painter host's element [param host_id]: its box, its maps
## on its sprites' material, and its program - the tool's way over the surface, on the same clock as the maps.
func _from_host(item: Dictionary, host_id: String, id: String, si: int) -> void:
	var el := _host_element(host_id)
	if el.is_empty():
		push_warning("ghost: table - the painter's element %s is missing" % host_id)
		return
	var made: PaintMade = item["made"]
	var r: Array = el["rect"]
	var rect := Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3]))
	made.rect = rect
	var blank := Image.create(maxi(int(ceil(rect.size.x * CANVAS_PX)), 1), maxi(int(ceil(rect.size.y * CANVAS_PX)), 1), false,
		Image.FORMAT_L8)
	blank.fill(Color.WHITE)
	made.cover_tex = ImageTexture.create_from_image(blank)
	for sp: Variant in item["sprites"]:
		(sp as Sprite2D).texture = made.cover_tex
		(sp as Sprite2D).position = rect.position * CANVAS_PX
	var maps: Dictionary = el["maps"]
	var w := int(maps["w"])
	var h := int(maps["h"])
	var cover := _host_map(maps, "cover", w, h, Image.FORMAT_L8)
	var when := _host_map(maps, "when", w, h, Image.FORMAT_RGBH)
	var built := [_host_map(maps, "built0", w, h, Image.FORMAT_RGBA8), _host_map(maps, "built1", w, h, Image.FORMAT_RGBA8)]
	var built_when := [_host_map(maps, "built_when0", w, h, Image.FORMAT_RGBAH),
		_host_map(maps, "built_when1", w, h, Image.FORMAT_RGBAH)]
	var tint := _host_map(maps, "tint", w, h, Image.FORMAT_RGB8)
	if cover == null or when == null or tint == null or built.has(null) or built_when.has(null):
		push_warning("ghost: table - the painter's maps for %s could not be read" % host_id)
		return
	cover.generate_mipmaps()
	var p: Dictionary = el["program"]
	var strokes: Array = []
	# ...each press held by the side the painter pressed it with: its `side`, by its place, as a program laid from the picture
	# says it ([method _held_keys]' `way_at`)
	var way_at := {}
	for sd2: Dictionary in p.get("strokes", []):
		var pts := PackedVector2Array()
		for q: Variant in sd2["pts"]:
			pts.append(Vector2(float((q as Array)[0]), float((q as Array)[1])))
		strokes.append({"pts": pts, "t": PackedFloat32Array(sd2["t"]), "r": float(sd2["r"]),
			"load": PackedFloat32Array(sd2["load"]),
			"press": PackedFloat32Array(sd2["press"])})
		var side := WAYS.find(String(sd2.get("side", "")))
		if pts.size() == 1 and side > 0:
			way_at[pts[0]] = side
	var keys: Array = []
	for ka: Array in p.get("keys", []):
		keys.append([float(ka[0]), float(ka[1]), float(ka[2]), float(ka[3]), float(ka[4]), int(ka[5])])
	var prog := {"keys": keys, "strokes": strokes, "stones": [], "pats": [], "mists": [],
		"natural": maxf(float(p.get("natural", 0.1)), 0.1)}
	var lay: Dictionary = _layers.get("%d|%s" % [si, id], {})
	prog["manner"] = String(lay.get("manner", ""))
	# (...and the paint its trips back to the pot go to - [method _surface_hold])
	prog["pot"] = String(lay.get("pot", el.get("color", "")))
	prog["way_at"] = way_at
	prog["id"] = "%s|host|%d" % [id, hash(keys)]
	made.shape_natural = float(prog["natural"])
	made.program = prog
	made.planned = prog
	made.laid = true
	made.foot = cover
	made.foot_tex = ImageTexture.create_from_image(cover)
	made.when = when
	made.when_tex = ImageTexture.create_from_image(when)
	made.built_tex = [ImageTexture.create_from_image(built[0]), ImageTexture.create_from_image(built[1])]
	made.built_when = built_when
	made.built_when_tex = [ImageTexture.create_from_image(built_when[0]), ImageTexture.create_from_image(built_when[1])]
	made.tint_tex = ImageTexture.create_from_image(tint)
	for m: Variant in item["mats"]:
		var mat := m as ShaderMaterial
		mat.set_shader_parameter("foot", made.foot_tex)
		mat.set_shader_parameter("footed", true)
		mat.set_shader_parameter("when_map", made.when_tex)
		mat.set_shader_parameter("laid_map", (made.built_tex as Array)[0])
		mat.set_shader_parameter("laid_when", (made.built_when_tex as Array)[0])
		mat.set_shader_parameter("laid_map2", (made.built_tex as Array)[1])
		mat.set_shader_parameter("laid_when2", (made.built_when_tex as Array)[1])
		mat.set_shader_parameter("laid_on", true)
		mat.set_shader_parameter("tinted", true)
		mat.set_shader_parameter("tint_map", made.tint_tex)
		mat.set_shader_parameter("pressed", 0)
		mat.set_shader_parameter("opacity", 1.0)
		mat.set_shader_parameter("lods", Vector2(0.0, 0.0))


## The painter at the table's element [param host_id], as `paint/elements.json` keeps it; {} none. Read once a build.
func _host_element(host_id: String) -> Dictionary:
	var dir := String(work.painting().get("dir", ""))
	if _host_doc.is_empty() or String(_host_doc.get("_dir", "")) != dir:
		_host_doc = {"_dir": dir, "by": {}}
		var path := dir.path_join("paint/elements.json")
		var j := JSON.new()
		if FileAccess.file_exists(path) and j.parse(FileAccess.get_file_as_string(path)) == OK and j.data is Dictionary:
			for e: Variant in (j.data as Dictionary).get("elements", []):
				(_host_doc["by"] as Dictionary)[String((e as Dictionary)["id"])] = e
	return ((_host_doc["by"] as Dictionary).get(host_id, {}) as Dictionary)


## One of an element's maps, as the painter wrote it (raw, [param fmt], [param w] by [param h]); null when it cannot be read.
func _host_map(maps: Dictionary, tag: String, w: int, h: int, fmt: Image.Format) -> Image:
	var path := String(work.painting().get("dir", "")).path_join("paint").path_join(String(maps.get(tag, "")))
	if not FileAccess.file_exists(path):
		return null
	var bytes := FileAccess.get_file_as_bytes(path)
	var want: int = w * h \
		* {Image.FORMAT_L8: 1, Image.FORMAT_RGB8: 3, Image.FORMAT_RGBA8: 4, Image.FORMAT_RGBH: 6, Image.FORMAT_RGBAH: 8}[fmt]
	if bytes.size() != want:
		return null
	return Image.create_from_data(w, h, false, fmt, bytes)


## How long an element laid from the picture may take (seconds): a painter's operation as long as it took when the painter laid it
## (a little more, the table's sponge pressing its real sides), else its shape's program's time and the share more it may run
## to ([constant PICTURE_SLACK]; a foundation's, whole, the most).
static func _picture_budget(ed: Dictionary, made: PaintMade, base: bool) -> float:
	var planned := float((ed.get("plan", {}) as Dictionary).get("seconds", 0.0)) if ed.get("plan") is Dictionary else 0.0
	if planned > 0.0:
		return planned * PLANNED_SLACK
	return float(made.shape_natural) * (FOUNDATION_SLACK if base else PICTURE_SLACK) if float(made.shape_natural) > 0.0 \
		else INF


## What a sponge dabbed at [param xy] (millimeters of skin [param si]) held by its [param side], pressed [param press], touches -
## held clear ([method _cleared]) and posed as the show poses it ([method _skin_hold]), its touch found as every press's is
## ([method _touched]); kept by where, which side and how hard ([member _touch_memo]).
func _side_touch(si: int, tool: PaintTool, side: String, xy: Vector2, press: float) -> PackedVector2Array:
	var key := "side|%d|%s|%s|%s|%.2f" % [si, tool.ch, side, xy.snapped(Vector2(0.1, 0.1)), press]
	if _touch_memo.has(key):
		return _touch_memo[key]
	var held := _cleared(si, xy, tool, side)
	_side_held["%d|%s|%s|%s" % [si, tool.ch, side, xy]] = held
	var got := _touched(si, tool, _skin_hold(si, xy, 0.0, press, 0.0, tool, side, held, held, 0.0))
	_touch_memo[key] = got
	return got


## The surface's own color, as its first mesh is drawn (the bare face the paint goes on).
func _bare_of(sd: PaintSkin) -> Color:
	for m: Variant in sd.meshes:
		var mat := (m as MeshInstance3D).material_override as ShaderMaterial if m is MeshInstance3D else null
		if mat != null and mat.get_shader_parameter("color") is Color:
			return mat.get_shader_parameter("color")
	return Color("#c89e80")


## A hand goes back over what it missed: each element a tool presses on, its presses planned ([method Skins.press_places]), held
## as they will be drawn ([method _held_keys]), and what they touched looked at ([method _gaps_left]) - every gap no press
## touched, [constant GAP_LEAST] or more, given a press right after the press nearest it, and looked at again up to [constant
## GAP_ROUNDS] times; a gap a press did not reach is pressed [constant PRESS_HARD] as hard.
func _cover_gaps() -> void:
	for a in work.acts:
		for t in a.tracks:
			if t.law != "paint" or t.skin < 0 or t.ch.is_empty():
				continue
			var si := t.skin
			var tool := tool_of(t.ch, t)
			if not tool.has_touch:
				continue
			var sd := skins[si]
			for id: Variant in t.elements:
				var lay: Dictionary = _layers.get("%d|%s" % [si, String(id).to_lower()], {})
				if lay.is_empty() or lay.get("act") != a.name:
					continue
				# (...laid from the picture, it is what was laid: nothing to go back for - [method _from_picture])
				var laid_it: Dictionary = (sd.items as Dictionary).get(String(id).to_lower(), {})
				if not laid_it.is_empty() and bool((laid_it["made"] as PaintMade).laid):
					continue
				if tool.kind == "brush" and String(lay["manner"]) in ["line", "sweep"]:
					_brush_gaps(si, t, tool, String(id), lay)
					continue
				if not String(lay["manner"]) in TOUCHED:
					continue
				# (...but a powder: a finish nearly the color it is pressed over - gone back over for every point a puff's pats
				# missed, it would take minutes for what no one sees)
				if String(element(si, String(id)).get("finish", "")) == "powder":
					continue
				var item: Dictionary = (sd.items as Dictionary).get(String(id).to_lower(), {})
				if item.is_empty():
					continue
				var made: PaintMade = item["made"]
				_as_planned(made)
				var ed := element(si, String(id))
				var manner := String(lay["manner"])
				var mm := float(lay["mm"])
				var rect: Rect2 = made.rect
				var contact := _contact_for(tool, manner)
				var cov := Skins.cover(ed, rect, Skins.WHEN_PX, String(sd.outline), sd.frame)
				if cov == null:
					continue
				var inside := covered_in(cov)
				var last_look := {}
				var places: Array = Skins.press_places(manner, mm, cov, rect)
				var named := String((made.program as Dictionary)["id"])
				# (what was left bare at each look, square millimeters - for a probe to say)
				var bare_at := PackedFloat32Array()
				for round in GAP_ROUNDS + 1:
					var prog: Dictionary = made.program
					var key := _held_key(prog, t.ch, contact)
					var held: Dictionary = sd.held
					if not held.has(key):
						held[key] = _held_keys(si, prog, tool, contact)
						sd.held = held
						_held_gen += 1
					var left := _gaps_left(si, prog, t, tool, cov, rect, mm, inside)
					made.touches = left["touches"]
					last_look = left
					var gaps: Array = left["at"]
					var aside: Array = left["aside"]
					bare_at.append(float(left["bare"]))
					made.gaps = bare_at
					if gaps.is_empty() or round == GAP_ROUNDS:
						break
					# ...each put in after the press nearest it, the latest first so the places before stay where they are
					var at: Array = []
					for g: Variant in gaps:
						var gv: Vector2 = (g as Array)[0]
						var best := 0
						for i in places.size():
							if Vector2((places[i] as Vector3).x, (places[i] as Vector3).y).distance_squared_to(gv) \
									< Vector2((places[best] as Vector3).x, (places[best] as Vector3).y).distance_squared_to(gv):
								best = i
						# ...put right as soon as it is seen: right after the press that last laid paint round it, not after the
						# press it is nearest
						var seen := int((g as Array)[1])
						# ...aimed so what it touches lands on it: a corner touches to one side of where it is aimed, the way it
						# leans, so a press aimed at a gap's middle touches beside it - aimed off by as much as the press nearest
						# it touched off its own place
						var off: Vector2 = aside[best] if best < aside.size() else Vector2.ZERO
						at.append([seen if seen >= 0 else best,
							Vector3(gv.x - off.x, gv.y - off.y, 1.0 if round == 0 else PRESS_HARD)])
					at.sort_custom(func(x: Array, y: Array) -> bool: return int(x[0]) > int(y[0]))
					for ins: Variant in at:
						places.insert(int(ins[0]) + 1, ins[1])
					var again := Skins.pressed(ed, manner, mm, places)
					again["id"] = "%s|again %d" % [named, round + 1]
					made.program = again
				# ...and what no press reached, painted all the same by the press nearest it ([method _painted_anyway])
				made.touches = _painted_anyway((made.touches if made.touches != null else []), last_look.get("islands", []),
					last_look.get("firsts", []))


## A brush goes back over what it missed ([method _cover_gaps], as a sponge does): element [param id] of skin [param si] laid by
## track [param tr]'s brush [param tool] ([param lay]), its strokes looked at as they will be drawn ([method _stroke_touches]),
## and every gap of what it covers no hair touched given a dab of the brush right after the planned stroke that last laid paint
## round it ([method Skins.program]'s `inserts`), looked at again, up to [constant GAP_ROUNDS] times.
func _brush_gaps(si: int, tr: ActTrack, tool: PaintTool, id: String, lay: Dictionary) -> void:
	var sd := skins[si]
	var item: Dictionary = (sd.items as Dictionary).get(id.to_lower(), {})
	if item.is_empty():
		return
	var made: PaintMade = item["made"]
	_as_planned(made)
	var ed := element(si, id)
	var manner := String(lay["manner"])
	# ...a line is never put right after: laid as the band its hairs sweep, it leaves no gaps to go back for ([method
	# Skins.band_map])
	if manner == "line":
		return
	var mm := float(lay["mm"])
	var rect: Rect2 = made.rect
	var contact := _contact_for(tool, manner)
	var cov1 := Skins.cover(ed, rect, Skins.WHEN_PX, String(sd.outline), sd.frame)
	var cov := Skins.cover(ed, rect, BRUSH_PX, String(sd.outline), sd.frame)
	if cov == null or cov1 == null:
		return
	var inside := covered_in(cov)
	var named := String((made.program as Dictionary)["id"])
	var inserts := {}
	var bare_at := PackedFloat32Array()
	var last_look := {}
	# ...a fill's strokes kept inside it first, and every dab put in after that would run past a fill or a line left out ([method
	# _keep_inside]): laid where they touch, dabs along a line's bare edge stand out of it as blobs
	var allowed := _allowed(si, ed, rect) if manner in ["sweep", "line"] else PackedByteArray()
	var as_planned: Dictionary = made.program
	var ways: Variant = _keep_inside(si, tr, tool, made, ed, manner, mm, cov1, contact, allowed) if manner == "sweep" else null
	# ...but a fill too fine for its brush, nothing of it left that keeps inside even eased off: laid as it was planned, its paint
	# cut to its shape ([method _touch_all]) - a hand would take a finer brush, or pull each point out with the tip, and neither
	# is built
	if ways is Array and (ways as Array).is_empty():
		made.program = as_planned
		made.too_fine = true
		ways = null
		allowed = PackedByteArray()
	for round in GAP_ROUNDS + 1:
		var prog: Dictionary = made.program
		var key := _held_key(prog, tr.ch, contact)
		var held: Dictionary = sd.held
		if not held.has(key):
			held[key] = _held_keys(si, prog, tool, contact)
			sd.held = held
			_held_gen += 1
		var touches := _stroke_touches(si, prog, tr, tool, manner)
		made.touches = touches
		var left := _gaps_in(touches, cov, rect, BRUSH_PX, mm, tool.len * 1000.0, inside)
		last_look = left
		bare_at.append(float(left["bare"]))
		made.gaps = bare_at
		var gaps: Array = left["at"]
		# (...and no further once a look at what it pressed hard puts little more right: what is left is out of its reach - the
		# first dabs are laid as lightly as the strokes, and what they hardly touched is covered by the hard ones after)
		if gaps.is_empty() or round == GAP_ROUNDS or (round > 1 and bare_at[round] > bare_at[round - 1] * 0.9):
			break
		var origin: PackedInt32Array = prog.get("origin", PackedInt32Array())
		var press := 1.0 if round == 0 else PRESS_HARD
		for g: Variant in gaps:
			var seen := int((g as Array)[1])
			var planned_k := origin[seen] if seen >= 0 and seen < origin.size() \
				else (origin[origin.size() - 1] if not origin.is_empty() else 0)
			if not inserts.has(planned_k):
				inserts[planned_k] = []
			var gv: Vector2 = (g as Array)[0]
			# ...aimed where a dab touches it, looked at before it is laid: at it, or off by as much as the hairs aimed nearest it
			# touched off their aim ([method _gaps_in]) - a fill brush held low under a lip's bulge touches the bulge, so a dab is
			# aimed off where it touched all round its aim
			var off: Vector2 = (g as Array)[2]
			var aim := gv
			if off.length_squared() > 1e-6 and _dab_miss(si, tool, contact, gv, press, gv) \
				> _dab_miss(si, tool, contact, gv - off, press, gv):
				aim = gv - off
			if not allowed.is_empty() and _spills(_dab_touch(si, tool, contact, aim, press), rect, allowed) >= SPILL_LEAST:
				continue
			(inserts[planned_k] as Array).append(Vector3(aim.x, aim.y, press))
		var again := Skins.program(ed, manner, mm, cov1, rect, inserts, ways, skins[si].frame)
		again["id"] = "%s|again %d" % [named, round + 1]
		made.program = again
	# ...and what no hair reached, painted all the same by the moment nearest it ([method _painted_anyway])
	made.touches = _painted_anyway((made.touches if made.touches != null else []), last_look.get("islands", []))


## An element's making [param made] ([method _made_for], kept between builds) back as it was planned, before a hand goes back over
## what it missed ([method _cover_gaps], [method _brush_gaps]): what the last build put in, and what it found, left out, so a
## rework starts from the planned presses and never adds to the last build's.
static func _as_planned(made: PaintMade) -> void:
	made.as_planned()


## What no tool reached, painted all the same: [param touches] ([method _stroke_touches]'s, each with its `aim`) with every point
## of [param islands] (what the last look found bare) laid as the touch aimed nearest it is laid: when the press or stroke put in
## for it, or the nearest, comes down there. Each such touch says `anyway`. And what one press alone reached, made whole: given
## [param firsts] (each island point's first touch, its `st`; -1 none), a point a touch has reached is laid again by the touch
## aimed nearest it of those after that one, so it is not left a single press's thin film.
static func _painted_anyway(touches: Array, islands: Array, firsts: Array = []) -> Array:
	if islands.is_empty() or touches.is_empty():
		return touches
	var aims := PackedVector2Array()
	var sts := PackedInt32Array()
	var of: Array = []
	for tc: Variant in touches:
		if (tc as Dictionary).has("aim"):
			aims.append((tc as Dictionary)["aim"])
			sts.append(int((tc as Dictionary).get("st", 0)))
			of.append(tc)
	if aims.is_empty():
		return touches
	var given := {}
	for ii in islands.size():
		var isl: PackedVector2Array = islands[ii]
		var by: PackedInt32Array = firsts[ii] if ii < firsts.size() else PackedInt32Array()
		for qi in isl.size():
			var q := isl[qi]
			var after := by[qi] if qi < by.size() else -1
			var best := -1
			var bd := INF
			for i in aims.size():
				if after >= 0 and sts[i] <= after:
					continue
				var dd := aims[i].distance_squared_to(q)
				if dd < bd:
					bd = dd
					best = i
			# (...none after it - its press the last there is - laid by the nearest)
			if best < 0:
				for i in aims.size():
					var dd := aims[i].distance_squared_to(q)
					if dd < bd:
						bd = dd
						best = i
			# (a packed array read out of a dictionary is a copy: added to, it is put back)
			var got: PackedVector2Array = given.get(best, PackedVector2Array())
			got.append(q)
			given[best] = got
	var out := touches.duplicate()
	for i: Variant in given:
		var d: Dictionary = of[i]
		out.append({"u": d["u"], "load": d.get("load", 1.0), "pts": given[i], "st": d.get("st", 0), "aim": d["aim"],
			"anyway": true})
	return out


## Which points of picture [param cov] are covered (one a point, row by row; its alpha over a half), read at once.
static func covered_in(cov: Image) -> PackedByteArray:
	var img := cov
	if img.get_format() != Image.FORMAT_RGBA8:
		img = cov.duplicate()
		img.convert(Image.FORMAT_RGBA8)
	var data := img.get_data()
	var out := PackedByteArray()
	out.resize(img.get_width() * img.get_height())
	for k in out.size():
		out[k] = 1 if data[k * 4 + 3] > 127 else 0
	return out


## How far from (x, y) millimeters [param at] the nearest of what brush [param tool] held [param contact] touches dabbed at [param
## xy], pressed [param press], on skin [param si] (millimeters; INF where it touches nothing) - its hairs bent as [method
## _stroke_touches] bends them at a dab's bottom, standing still.
func _dab_miss(si: int, tool: PaintTool, contact: String, xy: Vector2, press: float, at: Vector2) -> float:
	var near := INF
	for q in _dab_touch(si, tool, contact, xy, press):
		near = minf(near, q.distance_to(at))
	return near


## What a brush dabbed at [param xy] millimeters of skin [param si], pressed [param press], touches there ([method _touched]).
func _dab_touch(si: int, tool: PaintTool, contact: String, xy: Vector2, press: float) -> PackedVector2Array:
	var cl := _cleared(si, xy, tool, contact)
	var h := _skin_hold(si, xy, 0.0, press, 0.0, tool, contact, cl, cl, 0.0)
	var axis: Vector3 = (h[1] as Vector3).normalized()
	var n: Vector3 = h[7]
	var tg := Bristles.target(Vector3.ZERO, press, tool.len, axis, -(axis - n * axis.dot(n)),
		tool.bends)
	var bend: Vector3 = _node_at(h, tool, tool.x0).basis.inverse() * _bend_to_surface(si, tool, h, tg[0] as Vector3)
	return _touched(si, tool, h, bend, float(tg[1]))


## A brush keeps inside what it fills ([constant Skins.CUT_IN]): element [param ed]'s sweep looked at as it will be drawn ([method
## _stroke_touches]) and each of its ways eased off where its hairs touch the face past its shape by more than [constant
## SPILL_MOST] millimeters at [constant SPILL_LEAST] points or more (pressed half as hard, down to [constant SPILL_LIGHTEST]) and
## cut back where it still does so lightly ([method _ease_off]); looked at again up to [constant SPILL_ROUNDS] times. What is left
## bare is for [method _brush_gaps] to put right. The ways kept; `made`'s `spill` says how many moments ran past at each look.
func _keep_inside(si: int, tr: ActTrack, tool: PaintTool, made: PaintMade, ed: Dictionary, manner: String, mm: float,
	cov1: Image,
		contact: String, allowed: PackedByteArray) -> Variant:
	var sd := skins[si]
	var rect: Rect2 = made.rect
	var named := String((made.program as Dictionary)["id"])
	var ways: Array = (made.program as Dictionary).get("ways", [])
	var spilt := PackedInt32Array()
	if ways.is_empty() or allowed.is_empty():
		return null
	for round in SPILL_ROUNDS + 1:
		var prog: Dictionary = made.program
		var key := _held_key(prog, tr.ch, contact)
		var held: Dictionary = sd.held
		if not held.has(key):
			held[key] = _held_keys(si, prog, tool, contact)
			sd.held = held
			_held_gen += 1
		var bad := PackedVector2Array()
		for tc: Variant in _stroke_touches(si, prog, tr, tool, manner):
			if (tc as Dictionary).has("aim") and _spills(tc["pts"], rect, allowed) >= SPILL_LEAST:
				bad.append(tc["aim"])
		spilt.append(bad.size())
		made.spill = spilt
		if bad.is_empty() or round == SPILL_ROUNDS:
			break
		ways = _ease_off(ways, bad, Skins.ROW_KEYS * 0.5)
		var again := Skins.program(ed, manner, mm, cov1, rect, {}, ways, skins[si].frame)
		again["id"] = "%s|inside %d" % [named, round + 1]
		made.program = again
	return ways


## How many of [param pts] (millimeters of skin) lie outside what [param allowed] holds over [param rect] at [constant BRUSH_PX]
## pixels a millimeter (one a point, row by row) - or past its rect.
static func _spills(pts: PackedVector2Array, rect: Rect2, allowed: PackedByteArray) -> int:
	var w := maxi(int(ceil(rect.size.x * BRUSH_PX)), 1)
	var h := maxi(int(ceil(rect.size.y * BRUSH_PX)), 1)
	var n := 0
	for q in pts:
		var px := Vector2i(((q - rect.position) * BRUSH_PX).floor())
		if px.x < 0 or px.y < 0 or px.x >= w or px.y >= h or allowed[px.y * w + px.x] == 0:
			n += 1
	return n


## [param ways] (`{pts, press}`, millimeters) eased off where they ran past: each point within [param reach] of any of [param bad]
## pressed half as hard, and one already as light as [constant SPILL_LIGHTEST] taken out, the way broken there into what is left -
## none shorter than [constant Skins.CUT_LEAST].
static func _ease_off(ways: Array, bad: PackedVector2Array, reach: float) -> Array:
	var out: Array = []
	for w: Variant in ways:
		var pts: PackedVector2Array = (w as Dictionary)["pts"]
		var press: PackedFloat32Array = (w as Dictionary)["press"]
		var cur := PackedVector2Array()
		var cur_p := PackedFloat32Array()
		var runs: Array = []
		for k in pts.size():
			var near := false
			for b in bad:
				if pts[k].distance_squared_to(b) <= reach * reach:
					near = true
					break
			var pr := press[k]
			if near and pr <= SPILL_LIGHTEST + 1e-4:
				if cur.size() >= 2:
					runs.append({"pts": cur, "press": cur_p})
				cur = PackedVector2Array()
				cur_p = PackedFloat32Array()
				continue
			cur.append(pts[k])
			cur_p.append(maxf(pr * 0.5, SPILL_LIGHTEST) if near else pr)
		if cur.size() >= 2:
			runs.append({"pts": cur, "press": cur_p})
		for r: Variant in runs:
			# (a fine fill's spine keeps its line's pace - [method Skins._spine])
			if (w as Dictionary).has("speed"):
				(r as Dictionary)["speed"] = (w as Dictionary)["speed"]
			var rp: PackedVector2Array = (r as Dictionary)["pts"]
			var length := 0.0
			for k in range(1, rp.size()):
				length += rp[k - 1].distance_to(rp[k])
			if length >= Skins.CUT_LEAST:
				out.append(r)
	return out


## What a brush may touch laying element [param ed] over [param rect] ([constant BRUSH_PX] pixels a millimeter, one a point, row
## by row): its shape and [constant SPILL_MOST] millimeters round it.
func _allowed(si: int, ed: Dictionary, rect: Rect2) -> PackedByteArray:
	var sd := skins[si]
	var cov := Skins.cover(ed, rect, BRUSH_PX, String(sd.outline), sd.frame)
	if cov == null:
		return PackedByteArray()
	var inside := covered_in(cov)
	var w := cov.get_width()
	var h := cov.get_height()
	var rp := SPILL_MOST * BRUSH_PX
	var r := ceili(rp)
	var out := inside.duplicate()
	for y in h:
		for x in w:
			if inside[y * w + x] == 0:
				continue
			for dy in range(-r, r + 1):
				for dx in range(-r, r + 1):
					var qx := x + dx
					var qy := y + dy
					if qx >= 0 and qy >= 0 and qx < w and qy < h and dx * dx + dy * dy <= rp * rp:
						out[qy * w + qx] = 1
	return out


## What none of [param touches] touched of what [param cov] covers over [param rect] ([param px] pixels a millimeter; each touch's
## `st` the stroke it was laid by, `aim` where it was aimed): each gap of at least [constant GAP_LEAST] square millimeters as the
## places a tool touching [param mm] across would dab it, with the stroke that last laid paint round it and how far the hairs
## aimed nearest it touched off their aim - `{at: [[Vector2(x, y), stroke, Vector2 off]], bare: mm2, islands: [every point of each
## gap]}`.
func _gaps_in(touches: Array, cov: Image, rect: Rect2, px: float, mm: float, reach_mm := INF,
	inside := PackedByteArray()) -> Dictionary:
	var aims := PackedVector2Array()
	var offs := PackedVector2Array()
	for tc: Variant in touches:
		var got: PackedVector2Array = (tc as Dictionary)["pts"]
		if got.is_empty() or not (tc as Dictionary).has("aim"):
			continue
		var aim: Vector2 = (tc as Dictionary)["aim"]
		var mid_t := Vector2.ZERO
		var on_it := false
		for q in got:
			mid_t += q
			on_it = on_it or q.distance_squared_to(aim) < AIM_MET * AIM_MET
		aims.append(aim)
		offs.append(Vector2.ZERO if on_it else (mid_t / float(got.size()) - aim).limit_length(reach_mm))
	var w := cov.get_width()
	var h := cov.get_height()
	# (what it covers, read once)
	if inside.size() != w * h:
		inside = covered_in(cov)
	var first := PackedFloat32Array()
	first.resize(w * h)
	first.fill(-1.0)
	var reach := maxf(BRUSH_SPOT * px, 0.75)
	for tc: Variant in touches:
		var st := float((tc as Dictionary)["st"])
		for p: Variant in (tc as Dictionary)["pts"]:
			var pc := ((p as Vector2) - rect.position) * px
			for y in range(maxi(int(pc.y - reach), 0), mini(int(pc.y + reach) + 1, h)):
				for x in range(maxi(int(pc.x - reach), 0), mini(int(pc.x + reach) + 1, w)):
					if first[y * w + x] < 0.0:
						first[y * w + x] = st
	Skins.closed_in(first, PackedFloat32Array(), w, h, inside)
	var out: Array = []
	var islands: Array = []
	var bare := 0.0
	var seen := PackedByteArray()
	seen.resize(w * h)
	for k in w * h:
		if seen[k] == 1 or first[k] >= 0.0 or inside[k] == 0:
			continue
		var island := PackedInt32Array([k])
		seen[k] = 1
		var head := 0
		var mid := Vector2.ZERO
		var closed := -1
		while head < island.size():
			var c := island[head]
			head += 1
			mid += Vector2(float(c % w), float(c / w))
			for d: Variant in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var x: int = c % w + d.x
				var y: int = c / w + d.y
				if x < 0 or y < 0 or x >= w or y >= h:
					continue
				var nk := y * w + x
				if first[nk] >= 0.0:
					closed = maxi(closed, int(first[nk]))
				elif seen[nk] == 0 and inside[nk] != 0:
					seen[nk] = 1
					island.append(nk)
		var mm2 := float(island.size()) / (px * px)
		var where := PackedVector2Array()
		for c in island:
			where.append(Vector2(rect.position.x + (float(c % w) + 0.5) / px, rect.position.y + (float(c / w) + 0.5) / px))
		islands.append(where)
		if mm2 < GAP_LEAST:
			continue
		bare += mm2
		mid /= float(island.size())
		var best := island[0]
		for c in island:
			if Vector2(float(c % w), float(c / w)).distance_squared_to(mid) \
				< Vector2(float(best % w), float(best / w)).distance_squared_to(mid):
				best = c
		var chosen := PackedInt32Array([best])
		var many := clampi(ceili(mm2 / (PI * mm * mm * 0.25 * 0.6)), 1, 12)
		while chosen.size() < many:
			var far := -1.0
			var pick := -1
			for c in island:
				var near := INF
				for q in chosen:
					near = minf(near,
						Vector2(float(c % w), float(c / w)).distance_squared_to(Vector2(float(q % w), float(q / w))))
				if near > far:
					far = near
					pick = c
			if pick < 0 or far < 1.0:
				break
			chosen.append(pick)
		for c in chosen:
			var gv := Vector2(rect.position.x + (float(c % w) + 0.5) / px, rect.position.y + (float(c / w) + 0.5) / px)
			var near := -1
			for i in aims.size():
				if near < 0 or aims[i].distance_squared_to(gv) < aims[near].distance_squared_to(gv):
					near = i
			out.append([gv, closed, offs[near] if near >= 0 else Vector2.ZERO])
	return {"at": out, "bare": bare, "islands": islands}


## What no press of program [param prog] touched, or one alone did, of what [param cov] covers over [param rect] (track [param
## tr]'s tool [param tool] held at each as it will be drawn, [method _touched]; each point stamped as its reveal map stamps it,
## [constant PRESS_SPOT]): each gap of at least [constant GAP_LEAST] square millimeters, as the places a tool touching [param mm]
## across would press it (the point nearest its middle, then each the point furthest from those, as many as it is large), and the
## press after which a hand would see it (the last to lay paint round it, -1 none) - `{at: [[Vector2(x, y), that press]], bare:
## mm2, aside: [how far off its own place each press touched (millimeters)], touches: what each press touched ([method
## _stroke_touches]), islands: [every point of each gap]}`.
func _gaps_left(si: int, prog: Dictionary, tr: ActTrack, tool: PaintTool, cov: Image, rect: Rect2, mm: float,
		inside := PackedByteArray()) -> Dictionary:
	var w := cov.get_width()
	var h := cov.get_height()
	if inside.size() != w * h:
		inside = covered_in(cov)
	var hit := PackedByteArray()
	hit.resize(w * h)
	var aside: Array = []
	var first := PackedInt32Array()
	first.resize(w * h)
	first.fill(-1)
	# (how many presses reached each point, two at most)
	var times_hit := PackedByteArray()
	times_hit.resize(w * h)
	var last_hit := PackedInt32Array()
	last_hit.resize(w * h)
	last_hit.fill(-1)
	var si_k := -1
	# (a press found before - the same place, as hard, held the same way - is what it touched before: only a press put in is
	# looked at anew)
	var contact := _contact_for(tool, String(prog.get("manner", "")))
	var kept: Dictionary = (skins[si].held as Dictionary).get(_held_key(prog,
		tr.ch, contact), {})
	var kh: PackedVector4Array = kept.get("held", PackedVector4Array())
	var kw: PackedByteArray = kept.get("ways", PackedByteArray())
	var keys: Array = prog["keys"]
	var key_at := {}
	for k in keys.size():
		key_at[snappedf(float((keys[k] as Array)[0]), 0.0001)] = k
	var natural := maxf(float(prog["natural"]), 1e-3)
	var touches: Array = []
	for st: Variant in prog["strokes"]:
		si_k += 1
		var ts: PackedFloat32Array = (st as Dictionary)["t"]
		var ld: PackedFloat32Array = (st as Dictionary).get("load", PackedFloat32Array())
		var aim: Vector2 = ((st as Dictionary)["pts"] as PackedVector2Array)[0]
		var kk := int(key_at.get(snappedf(ts[0], 0.0001), -1))
		var gk := ""
		if kk >= 0 and kk < kh.size():
			gk = "%d|%s|%s|%s|%d|%s" \
				% [si, aim, (keys[kk] as Array)[4], kh[kk], kw[kk] if kk < kw.size() else 0, tr.ch]
		var got: PackedVector2Array
		if not gk.is_empty() and _touch_memo.has(gk):
			got = _touch_memo[gk]
		else:
			got = _touched(si, tool, _hold_of(_surface_hold(si, prog, ts[0], 0.0, tr), tool))
			if not gk.is_empty():
				_touch_memo[gk] = got
		touches.append({"u": ts[0] / natural, "load": ld[0] if not ld.is_empty() else 1.0, "pts": got, "st": si_k, "aim": aim})
		var mid_t := Vector2.ZERO
		for p in got:
			mid_t += p
		aside.append(mid_t / float(got.size()) - aim if not got.is_empty() else Vector2.ZERO)
		# ...each point it touched stamped as its reveal map stamps it, a point of the map as touched only where its middle lies
		# within [constant PRESS_SPOT] ([method Skins.touch_map]): read as every point from a spot's lowest to its highest, the
		# look would stamp up to nine where the map lays one to four
		for p in got:
			var pc := (p - rect.position) * Skins.WHEN_PX
			for y in range(maxi(int(pc.y - PRESS_SPOT), 0), mini(int(pc.y + PRESS_SPOT) + 1, h)):
				for x in range(maxi(int(pc.x - PRESS_SPOT), 0), mini(int(pc.x + PRESS_SPOT) + 1, w)):
					if Vector2(float(x) + 0.5, float(y) + 0.5).distance_to(pc) > PRESS_SPOT:
						continue
					hit[y * w + x] = 1
					if first[y * w + x] < 0:
						first[y * w + x] = si_k
					if last_hit[y * w + x] != si_k:
						last_hit[y * w + x] = si_k
						times_hit[y * w + x] = mini(int(times_hit[y * w + x]) + 1, 2)
	# ...as it will show: what presses spread into, closed in where it is all but surrounded ([method Skins.closed_in])
	var times := PackedFloat32Array()
	times.resize(w * h)
	for k in w * h:
		times[k] = float(first[k]) if hit[k] == 1 else -1.0
	Skins.closed_in(times, PackedFloat32Array(), w, h, inside)
	for k in w * h:
		if hit[k] == 0 and times[k] >= 0.0:
			hit[k] = 1
			first[k] = int(times[k])
	# ...and what is thin wants filling too, put right while the hand is there: a point one press alone reached is thin, however
	# loaded the tool was (one dab leaves an uneven film of only most of its paint, skin_paint.gdshader's `FIRST`, `UNEVEN`; a
	# second press fills it, `again`). Called thin only where the tool had run all but dry, specks of 1-3 mm stay in a base. A
	# point the map closes round is laid whole ([method Skins.touch_map]), and is not thin.
	for k in w * h:
		if hit[k] == 1 and times_hit[k] == 1:
			hit[k] = 0
	var out: Array = []
	var islands: Array = []
	var firsts: Array = []
	var bare := 0.0
	var seen := PackedByteArray()
	seen.resize(w * h)
	for k in w * h:
		if seen[k] == 1 or hit[k] == 1 or inside[k] == 0:
			continue
		var island := PackedInt32Array([k])
		seen[k] = 1
		var head := 0
		var mid := Vector2.ZERO
		var closed := -1
		while head < island.size():
			var c := island[head]
			head += 1
			mid += Vector2(float(c % w), float(c / w))
			# (...a thin point is seen once its own press has laid it, too)
			closed = maxi(closed, first[c])
			for d: Variant in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var x: int = c % w + d.x
				var y: int = c / w + d.y
				if x < 0 or y < 0 or x >= w or y >= h:
					continue
				var nk := y * w + x
				if hit[nk] == 1:
					# (the press that last laid paint round it: when it was there to be seen)
					closed = maxi(closed, first[nk])
				elif seen[nk] == 0 and inside[nk] != 0:
					seen[nk] = 1
					island.append(nk)
		var mm2 := float(island.size()) / (Skins.WHEN_PX * Skins.WHEN_PX)
		var where := PackedVector2Array()
		var by := PackedInt32Array()
		for c in island:
			where.append(Vector2(rect.position.x + (float(c % w) + 0.5) / Skins.WHEN_PX, rect.position.y + (float(c / w) + 0.5)
				/ Skins.WHEN_PX))
			by.append(first[c])
		islands.append(where)
		firsts.append(by)
		if mm2 < GAP_LEAST:
			continue
		bare += mm2
		mid /= float(island.size())
		var best := island[0]
		for c in island:
			if Vector2(float(c % w), float(c / w)).distance_squared_to(mid) \
				< Vector2(float(best % w), float(best / w)).distance_squared_to(mid):
				best = c
		var chosen := PackedInt32Array([best])
		var many := clampi(ceili(mm2 / (PI * mm * mm * 0.25 * 0.6)), 1, 16)
		while chosen.size() < many:
			var far := -1.0
			var pick := -1
			for c in island:
				var near := INF
				for q in chosen:
					near = minf(near,
						Vector2(float(c % w), float(c / w)).distance_squared_to(Vector2(float(q % w), float(q / w))))
				if near > far:
					far = near
					pick = c
			if pick < 0 or far < 1.0:
				break
			chosen.append(pick)
		for c in chosen:
			out.append([Vector2(rect.position.x + (float(c % w) + 0.5) / Skins.WHEN_PX, rect.position.y + (float(c / w) + 0.5)
				/ Skins.WHEN_PX), closed])
	return {"at": out, "bare": bare, "aside": aside, "touches": touches, "islands": islands, "firsts": firsts}


## What a pressing tool touches is what it paints: each element a sponge stipples or a puff pats shown only where the tool, held
## as it is drawn at each press ([method _surface_hold]), touches the face ([method _touched], [method Skins.touch_map]) - a
## reveal map from the program alone would show every point the nearest press's, so a corner's touch would show a whole patch
## round it.
func _touch_all() -> void:
	for a in work.acts:
		for t in a.tracks:
			if t.law != "paint" or t.skin < 0 or t.ch.is_empty():
				continue
			var si := t.skin
			var tool := tool_of(t.ch, t)
			if not tool.has_touch:
				continue
			var brush := tool.kind == "brush"
			for id: Variant in t.elements:
				var lay: Dictionary = _layers.get("%d|%s" % [si, String(id).to_lower()], {})
				if lay.is_empty() or lay.get("act") != a.name:
					continue
				if not (String(lay["manner"]) in TOUCHED or (brush and String(lay["manner"]) in BRUSH_TOUCHED)):
					continue
				var item: Dictionary = (skins[si].items as Dictionary).get(String(id).to_lower(), {})
				if item.is_empty():
					continue
				var made: PaintMade = item["made"]
				if bool(made.laid):
					continue
				var prog: Dictionary = made.program
				var natural := maxf(float(prog["natural"]), 1e-3)
				# (a brush's last look at what it missed has them already, for this program - [method _brush_gaps])
				var touches: Array = made.touches if (made.touches != null) \
					else _stroke_touches(si, prog, t, tool, String(lay["manner"]))
				var wm: Image
				var foot: Array = []
				if brush and String(lay["manner"]) == "line":
					# ...a line the band its hairs sweep, smooth, its tail thinning ([method Skins.band_map])
					wm = Skins.band_map(prog, made.rect, BRUSH_PX, foot)
				elif brush:
					# ...a brush lays its paint where its hairs touched, its element's shape or not - the shape is what its
					# strokes keep to ([method _keep_inside]), never what cuts its paint off; a fill too fine for its brush cut to
					# it still
					wm = Skins.touch_map(touches, made.rect, BRUSH_PX, BRUSH_SPOT, PackedByteArray(), 0.0, null
						if bool(made.too_fine) else foot)
				else:
					# ...a press's, its edge's moment carried past the element's edge as far as its ragged edge reads ([method
					# Skins.touch_map])
					var cov := Skins.cover(element(si, String(id)), made.rect, Skins.WHEN_PX,
						String(skins[si].outline), skins[si].frame)
					wm = Skins.touch_map(touches, made.rect, Skins.WHEN_PX, PRESS_SPOT / Skins.WHEN_PX, covered_in(cov) if cov
						!= null else PackedByteArray(),
						Skins.PRESS_RAGGED)
				made.when = wm
				made.when_tex = ImageTexture.create_from_image(wm)
				if not foot.is_empty():
					made.foot = foot[0]
					made.foot_tex = ImageTexture.create_from_image(foot[0])
				for m: Variant in item["mats"]:
					(m as ShaderMaterial).set_shader_parameter("when_map", made.when_tex)
					if not foot.is_empty():
						(m as ShaderMaterial).set_shader_parameter("foot", made.foot_tex)
						(m as ShaderMaterial).set_shader_parameter("footed", true)


## Where a blending brush goes over what was laid, and there alone, it is softened: each element a brush's act goes over and
## another lays, its blend held as it is drawn ([method plan_of]'s blend, [method _stroke_touches]) and what its hairs touched
## mapped by when ([method Skins.touch_map]) over the element's own picture - skin_paint.gdshader's `blend_map`.
func _blend_touches() -> void:
	for a in work.acts:
		for t in a.tracks:
			if t.law != "paint" or t.skin < 0 or t.ch.is_empty():
				continue
			var si := t.skin
			var tool := tool_of(t.ch, t)
			if tool.kind != "brush":
				continue
			for id: Variant in t.elements:
				var lay: Dictionary = _layers.get("%d|%s" % [si, String(id).to_lower()], {})
				var item: Dictionary = (skins[si].items as Dictionary).get(String(id).to_lower(), {})
				var ed := element(si, String(id))
				if lay.is_empty() or item.is_empty() or String(ed.get("finish", "")) == "powder" \
						or (lay.get("act") == a.name and not bool(lay.get("soft_over", false))):
					continue
				var manner := Skins.blend_manner(tool.kind)
				var prog: Dictionary = _made_for(si, ed, manner, _width(tool, t, manner))["program"]
				var made: PaintMade = item["made"]
				var bm := Skins.touch_map(_stroke_touches(si, prog, t, tool, manner), made.rect, BRUSH_PX, BRUSH_SPOT)
				made.blend_when = bm
				made.blend_tex = ImageTexture.create_from_image(bm)
				for m: Variant in item["mats"]:
					(m as ShaderMaterial).set_shader_parameter("blend_map", made.blend_tex)
					(m as ShaderMaterial).set_shader_parameter("blend_touched", true)


## A brush's hairs bent [param bend] (the table's space, [method Bristles.target]) held [param h] on skin [param si], made to keep
## their tip on the face: what of the bend goes toward the face or away from it is as much as brings the tip back to it from where
## the hold put it (a liner pressed lightly bows hardly at all), and what goes along the face, a drag aside, is kept. Never toward
## the face: what touches only pushes hairs away. How far over the face the tip is, is read off the face's heights along the
## skin's part's depth, not its normal; the least bend either way that brings it onto the face is looked for in growing steps and
## then halved ([constant TIP_STEP]).
func _bend_to_surface(si: int, tool: PaintTool, h: Array, bend: Vector3) -> Vector3:
	return _bend_to_surface_v(si, _tv_of(tool), h, bend)


## [method _bend_to_surface] of tool view [param tv].
func _bend_to_surface_v(si: int, tv: ToolView, h: Array, bend: Vector3) -> Vector3:
	if h.size() < 8 or (h[7] as Vector3).length_squared() < 0.5 or not tv.has_hair:
		return bend
	var axis: Vector3 = (h[1] as Vector3).normalized()
	var n: Vector3 = (h[7] as Vector3).normalized()
	var m := n - axis * axis.dot(n)
	if m.length() < 0.05:
		return bend
	m = m.normalized()
	var g := _obstacle_view(si)
	var held := _node_at_v(h, tv, tv.x0)
	var to_part: Transform3D = g.to_part * held
	var to_node := held.basis.inverse()
	# (...a stiff tip - a cotton swab's bud - as little as its hairs bend: [constant Bristles.KINDS]' `bends`)
	var most := tv.hair_len * 0.6 * tv.bends
	var kept := bend - m * bend.dot(m)
	# how far over the face the tip is, bent toward m this far (meters; NAN off the face - [method _over_face])
	var o0 := _over_face(g, to_part, to_node, tv, kept, m, 0.0)
	if is_nan(o0):
		return bend
	# ...standing off it, not bent toward it: only the drag aside is kept
	if o0 >= 0.0:
		return kept
	# ...no further than TIP_REACH times what would bring it there over a flat face (the part's depth it goes for each meter of
	# bend): a brush held near upright, pressed into the crease between two lips, would otherwise slide its tip up the lower one
	var mp := g.to_part.basis * m
	most = minf(most, TIP_REACH * absf(o0) / maxf(mp.z, 0.2 * mp.length()))
	# ...away from the face where it is in it: the first step past the face, then halved - and none past it within reach, the bend
	# of those that came nearest
	var way := 1.0
	var lo := 0.0
	var hi := NAN
	var nearest := 0.0
	var near_o := absf(o0)
	var step := TIP_STEP
	while step <= most * 2.0:
		var t := minf(step, most)
		var o := _over_face(g, to_part, to_node, tv, kept, m, way * t)
		if is_nan(o):
			break
		if (o >= 0.0) == (o0 < 0.0):
			hi = t
			break
		if absf(o) < near_o:
			nearest = t
			near_o = absf(o)
		lo = t
		if t >= most:
			break
		step *= 2.0
	if is_nan(hi):
		return kept + m * way * nearest
	for _halve in TIP_HALVES:
		var mid := (lo + hi) * 0.5
		var o := _over_face(g, to_part, to_node, tv, kept, m, way * mid)
		if not is_nan(o) and (o >= 0.0) == (o0 < 0.0):
			hi = mid
		else:
			lo = mid
	return kept + m * way * hi


## How far over the face of [param g] a brush's tip is, its hairs bent [param kept] and [param t] further along [param m] (the
## table's space; its node's place into the part's [param to_part], the table's into its node's [param to_node]): meters, NAN off
## the face ([method _bend_to_surface]).
static func _over_face(g: ObstacleView, to_part: Transform3D, to_node: Basis, tv: ToolView, kept: Vector3, m: Vector3,
		t: float) -> float:
	var tip := to_part * _bent_tip_at(tv.hair_root, tv.hair_axis, tv.hair_len, to_node * (kept + m * t))
	var face := _front_z_at(g.at, g.n, g.z, g.cell, tip)
	return NAN if face == -INF else tip.z - face


## What stands over skin [param si] as a frame reads it ([ObstacleView], [method _obstacles]), made once a skin.
func _obstacle_view(si: int) -> ObstacleView:
	if _obstacle_views.size() != skins.size():
		_obstacle_views.resize(skins.size())
	var got: ObstacleView = _obstacle_views[si]
	if got != null:
		return got
	var g := _obstacles(skins[si])
	var v := ObstacleView.new()
	v.at = g["at"]
	v.n = g["n"]
	v.z = g["z"]
	v.cell = float(g.get("cell", CLEAR_CELL))
	v.to_part = g["to_part"]
	_obstacle_views[si] = v
	return v


## A brush's hairs held [param h] on a level surface - its paint in a pot, the water cup's floor, the towel - whose height is the
## hold's `h[6]` and whose normal its `h[7]` ([method _laid_hold], [method _trip]): laid on it as far as their root is pushed down
## to it ([method Bristles.laid]) - reaching it, bent away across the hairs until the tip is on it, never toward it; lower, a
## share of them lying along it on their side, bowed away from the handle's lean. Out of its reach, bent [param bend] (the table's
## space) as they were. Returns `[bend, lay (prop_common's `bristle_lay`: the share lying along it, the arc's angle)]`. Laid as it
## is drawn, where [param drawn] says (its node in the table's space, as the solver carries it), else as the hold has it: a tool
## held short of its hand by what is under it would otherwise curl its hairs in the water over the floor.
func _lay_on_plane(tool: PaintTool, h: Array, bend: Vector3, drawn: Variant = null, goes := Vector3.ZERO) -> Array:
	return _lay_on_plane_v(_tv_of(tool), h, bend, drawn, goes)


## [method _lay_on_plane] of tool view [param tv].
func _lay_on_plane_v(tv: ToolView, h: Array, bend: Vector3, drawn: Variant = null, goes := Vector3.ZERO) -> Array:
	if h.size() < 8 or (h[7] as Vector3).length_squared() < 0.5 or not tv.has_hair or is_nan(float(h[6])):
		return [bend, Vector2.ZERO]
	var x: Transform3D = drawn if drawn is Transform3D else _node_at_v(h, tv, tv.x0)
	var n: Vector3 = (h[7] as Vector3).normalized()
	var d := (x.basis * tv.hair_axis).normalized()
	var root := x * tv.hair_root
	var hl := tv.hair_len
	# (away from the handle's lean along the surface, the way its hairs lean - held straight down onto it, the way its node's own
	# x goes)
	var m := d - n * d.dot(n)
	if m.length() < 0.05:
		m = x.basis.x - n * x.basis.x.dot(n)
	m = m.normalized()
	# ...and behind the way it goes along it, [param goes] (m/s): swirled round a pot or the cup's floor they trail round after
	# it, leaning against the way they lie half the time ([method Bristles.laid_leaning]); pulled across the towel, behind the
	# pull - away from the lean, as they were. As far as it stands upright: leaning far over, landed on the towel still going
	# sideways, the hairs would fold back under the handle
	var along := goes - n * goes.dot(n)
	var lean_most := cos(deg_to_rad(TRAIL_LEAN_MOST))
	var upright := clampf((-d.dot(n) - lean_most) / (1.0 - lean_most), 0.0, 1.0)
	var w := clampf(along.length() / TRAIL_SPEED, 0.0, 1.0) * upright if along.length_squared() > 1e-10 else 0.0
	if w > 0.0:
		var blend := m * (1.0 - w) - along.normalized() * w
		m = blend.normalized() if blend.length() > 0.05 else -along.normalized()
	# (...each hair an arc in the plane of its root's way and the way it is laid, the surface as low as "down" reaches in that
	# plane)
	var aside := m - d * m.dot(d)
	aside = aside.normalized() if aside.length() > 1e-6 else m
	var into := -d.dot(n)
	var across := -aside.dot(n)
	var reach := maxf(sqrt(into * into + across * across), 0.1)
	var lay := Bristles.laid_leaning(((root - Vector3(root.x, float(h[6]), root.z)).dot(n) - LAY_CLEAR) / reach,
		atan2(-across, into), hl)
	# (...a cotton tip, wound tight on its stick, only bends, a little - [constant Bristles.KINDS]' `bends`)
	var bends := tv.bends
	if bends < 1.0:
		lay = Vector2(0.0, minf(lay.y, Bristles.arc_angle(0.6 * bends)))
	if lay.y <= 0.0:
		return [bend, Vector2.ZERO]
	return [m * Bristles.laid_at(1.0, lay, hl).x, lay]


## Where brush [param tool]'s tip is, its hairs bent [param bend] (its node's space) as [method _touched] bends them: an arc as
## long as the hairs, from their root - or, laid on a surface ([param lay], [method _lay_on_plane]), as [method Bristles.laid_at]
## lays them, bowed the way [param bend] goes.
static func _bent_tip(tool: PaintTool, bend: Vector3, lay := Vector2.ZERO) -> Vector3:
	return _bent_tip_at(tool.hair_root, tool.hair_axis, tool.len, bend, lay)


## [method _bent_tip] of hairs from [param root] along [param ax], [param len] long.
static func _bent_tip_at(root: Vector3, ax: Vector3, len: float, bend: Vector3, lay := Vector2.ZERO) -> Vector3:
	var hl := maxf(len, 1e-4)
	var aside := bend - ax * bend.dot(ax)
	var side := aside.length()
	if lay.y > 1e-4 and side > 1e-9:
		var at := Bristles.laid_at(1.0, lay, hl)
		return root + ax * at.y + aside / side * at.x
	var th := Bristles.arc_angle(minf(side / hl, Bristles.ASIDE_MOST))
	if th <= 1e-4:
		return root + ax * hl
	var rr := hl / th
	return root + ax * rr * sin(th) + aside / side * rr * (1.0 - cos(th))


## The face's height (along its part's depth) under point [param q] (the part's space) of obstacle grid [param g] ([method
## _obstacles]): between its cells, as high as a cell stands where it meets the rim; -INF off it. Where it falls steeply it is
## read between too, not as high as the wall stands as [method _touched] reads it: a tip put onto the steep underside of a lip
## would otherwise read as lifted onto the lip.
static func _front_z(g: Dictionary, q: Vector3) -> float:
	return _front_z_at(g["at"], g["n"], g["z"], float(g.get("cell", CLEAR_CELL)), q)


## [method _front_z] of a grid of heights [param Z], [param n] cells across and up from [param at], [param cell] apart.
static func _front_z_at(at: Vector2, n: Vector2i, Z: PackedFloat32Array, cell: float, q: Vector3) -> float:
	var fx := (q.x - at.x) / cell
	var fy := (q.y - at.y) / cell
	if fx < 0.0 or fy < 0.0 or fx > float(n.x - 1) or fy > float(n.y - 1):
		return -INF
	var i := mini(int(fx), n.x - 2)
	var j := mini(int(fy), n.y - 2)
	var k := j * n.x + i
	var z00 := Z[k]
	var z10 := Z[k + 1]
	var z01 := Z[k + n.x]
	var z11 := Z[k + n.x + 1]
	var hi := maxf(maxf(z00, z10), maxf(z01, z11))
	if z00 == -INF or z10 == -INF or z01 == -INF or z11 == -INF:
		return hi
	var a := fx - float(i)
	return lerpf(lerpf(z00, z10, a), lerpf(z01, z11, a), fy - float(j))


## What tool [param tool] touches through program [param prog] (laid in [param manner]) on skin [param si], held as track [param
## tr] holds it: a press where it is pressed, a stroke every BRUSH_SAMPLE millimeters along it (a fill twice that), a brush's
## hairs bent as they are at that moment - `[{u, load, pts, st}]` (when, 0-1 of the program; what was on it; the skin's
## millimeters it touched; which stroke).
func _stroke_touches(si: int, prog: Dictionary, tr: ActTrack, tool: PaintTool, manner: String) -> Array:
	var t := tr
	var touches: Array = []
	var brush := tool.kind == "brush"
	var natural := maxf(float(prog["natural"]), 1e-3)
	var sk := -1
	for st: Variant in prog["strokes"]:
		sk += 1
		var s: Dictionary = st
		var ts: PackedFloat32Array = s["t"]
		var sp: PackedVector2Array = s["pts"]
		var ld: PackedFloat32Array = s.get("load", PackedFloat32Array())
		# (a stroke found before, the same places at the same pace, is what it touched then, moved to when it is laid now)
		var rel := PackedFloat32Array()
		for v in ts:
			rel.append(snappedf(v - ts[0], 0.0001))
		var mk := hash([si, tool.ch, manner, sp, rel, ld, s.get("press", PackedFloat32Array())])
		if _stroke_memo.has(mk):
			for e: Variant in _stroke_memo[mk]:
				touches.append({"u": (ts[0] + float((e as Dictionary)["dt"])) / natural, "load": (e as Dictionary)["load"],
					"pts": (e as Dictionary)["pts"], "st": sk, "aim": (e as Dictionary)["aim"]})
			continue
		var found: Array = []
		# ...a press where it is pressed; a stroke every BRUSH_SAMPLE millimeters along it
		var at_t := PackedFloat32Array([ts[0]])
		var at_l := PackedFloat32Array([ld[0] if not ld.is_empty() else 1.0])
		var at_a := PackedVector2Array([sp[0]])
		var every := BRUSH_SAMPLE if manner == "line" else BRUSH_SAMPLE * 2.0
		for k in range(1, sp.size()):
			var many := maxi(ceili(sp[k - 1].distance_to(sp[k]) / every), 1)
			for j in range(1, many + 1):
				var f := float(j) / float(many)
				at_t.append(lerpf(ts[k - 1], ts[k], f))
				at_l.append(lerpf(ld[k - 1], ld[k], f) if ld.size() == sp.size() else 1.0)
				at_a.append(sp[k - 1].lerp(sp[k], f))
		var holds: Array = []
		for i in at_t.size():
			holds.append(_hold_of(_surface_hold(si, prog, at_t[i], 0.0, t), tool))
		for i in at_t.size():
			var h: Array = holds[i]
			var bend := Vector3.ZERO
			var splay := 0.0
			if brush:
				# (the hairs bent as they are at that moment: dragged back across themselves, folded the way the tip goes as
				# pressed - how fast it goes read off the places either side along the stroke, or a moment either side of a press)
				var h0: Array = holds[i - 1] if i > 0 else _hold_of(_surface_hold(si, prog, at_t[i] - 0.03, 0.0, t), tool)
				var h1: Array = holds[i + 1] if i + 1 < at_t.size() \
					else _hold_of(_surface_hold(si, prog, at_t[i] + 0.03, 0.0, t), tool)
				var dt := (at_t[i + 1] if i + 1 < at_t.size() else at_t[i] + 0.03) - (at_t[i - 1] if i > 0 else at_t[i] - 0.03)
				var axis: Vector3 = (h[1] as Vector3).normalized()
				var n_h: Vector3 = h[7] if h.size() > 7 else Vector3.ZERO
				var ahead := -(axis - n_h * axis.dot(n_h)) if n_h.length_squared() > 0.5 else Vector3.ZERO
				var tg := Bristles.target(((h1[0] as Vector3) - (h0[0] as Vector3)) / maxf(dt, 1e-3), float(h[2]),
					tool.len, axis, ahead,
					tool.bends)
				bend = _node_at(h, tool, tool.x0).basis.inverse() * _bend_to_surface(si, tool, h, tg[0] as Vector3)
				splay = float(tg[1])
			var got := _touched(si, tool, h, bend, splay)
			touches.append({"u": at_t[i] / natural, "load": at_l[i], "pts": got, "st": sk, "aim": at_a[i]})
			found.append({"dt": at_t[i] - ts[0], "load": at_l[i], "pts": got, "aim": at_a[i]})
		_stroke_memo[mk] = found
	return touches


## Tool [param tool] as a frame reads it ([ToolView]): its channel's own view ([method _tool_view]), else made; of none, none.
func _tv_of(tool: PaintTool) -> ToolView:
	if tool == null:
		return _no_tool
	for ch: Variant in tools:
		if is_same(tools[ch], tool):
			return _tool_view(ch, tool)
	return ToolView.of(tool)


## The way tool [param tool] is held named [param name] ([method tool_of]'s `contacts`), or its own way.
static func _contact(tool: PaintTool, name: String) -> Dictionary:
	if tool == null:
		return {"tip": Vector3.ZERO, "grip": Vector3.UP, "give": 0.0, "bend": 0.0, "reach": 0.01}
	var cs: Dictionary = tool.contacts
	if cs.has(name):
		return cs[name]
	if cs.has(tool.contact):
		return cs[tool.contact]
	return {"tip": tool.tip, "grip": tool.grip, "give": 0.0, "bend": 0.0, "reach": 0.01}


## How tool [param tool] is held for what [param manner] lays, or for trip [param trip] (load, rinse, dry, pick): a sponge flat
## for the manners that spread and onto a towel, by its corner for every other ([constant Skins.FLAT_MANNERS]), and into its paint
## by its end's corner, along its length ([method tool_of]'s `end`).
static func _contact_for_v(tv: ToolView, manner: String, trip := "") -> String:
	if tv.kind != "sponge":
		if tv.kind == "brush" and trip.is_empty() and manner in Skins.FLAT_MANNERS:
			return "belly"
		return tv.contact_or_tip
	if not trip.is_empty():
		return "face" if trip == "dry" else "end"
	return "face" if manner in Skins.FLAT_MANNERS else "corner"


## [method _contact_for_v] of tool [param tool].
static func _contact_for(tool: PaintTool, manner: String, trip := "") -> String:
	if tool == null:
		return "tip"
	if tool.kind != "sponge":
		# ...a brush laying a fill or blending by the side of its hairs, held low ([constant HELD_LOW]) - its tip's own contact
		# otherwise
		if tool.kind == "brush" and trip.is_empty() and manner in Skins.FLAT_MANNERS:
			return "belly"
		return tool.contact
	if not trip.is_empty():
		return "face" if trip == "dry" else "end"
	return "face" if manner in Skins.FLAT_MANNERS else "corner"


## The way a hold [param h] holds its tool ("" its own).
static func _contact_of(h: Array) -> String:
	return String(h[5]) if h.size() > 5 else ""


# --- the skin's surface ------------------------------------------------------------------------------

## A skin's surface seen from its front, found once: a grid every [constant SURFACE_STEP] millimeters of where the surface
## is and which way it faces, in its holder's space - from rays straight in along the part's front.
func _surface_of(sd: PaintSkin) -> Dictionary:
	var faces := PackedVector3Array()
	for m: Variant in sd.meshes:
		var mi := m as MeshInstance3D
		if mi.mesh != null:
			faces.append_array(MeshFaces.of(mi.mesh))
	var frame: Vector2 = sd.frame
	var nx := int(ceil(frame.x / SURFACE_STEP)) + 1
	var ny := int(ceil(frame.y / SURFACE_STEP)) + 1
	var pos := PackedVector3Array()
	var nrm := PackedVector3Array()
	var hit := PackedByteArray()
	pos.resize(nx * ny)
	nrm.resize(nx * ny)
	hit.resize(nx * ny)
	var xf: Transform3D = sd.xform
	var box: AABB = sd.box
	var front := (xf.basis * Vector3.BACK).normalized()
	if faces.is_empty():
		return {"nx": nx, "ny": ny, "pos": pos, "nrm": nrm, "hit": hit, "front": front}
	var tm := Work._ray_mesh(faces)
	for j in ny:
		_breathe()
		for i in nx:
			var x := box.position.x + minf(float(i) * SURFACE_STEP * 0.001, box.size.x)
			var y := box.end.y - minf(float(j) * SURFACE_STEP * 0.001, box.size.y)
			var from := xf * Vector3(x, y, box.end.z + 0.02)
			var got := Work._ray(tm, from, -front)
			var k := j * nx + i
			if got.is_empty():
				# none here: the plane the front stands in, facing out
				pos[k] = xf * Vector3(x, y, box.position.z + box.size.z * 0.5)
				nrm[k] = front
				continue
			pos[k] = got["position"]
			var n: Vector3 = (got["normal"] as Vector3).normalized()
			nrm[k] = n if n.dot(front) >= 0.0 else -n
			hit[k] = 1
	# ...facing as its surface slopes, never as the one facet a ray happened to land on: the grid's rays fall on the face's own
	# points, a vertex several facets share, and which of them answers is luck. From its neighbors either way, as far as they are
	# on it; a place with none beside it keeps its facet's.
	var sloped := PackedVector3Array(nrm)
	for j in ny:
		for i in nx:
			var k := j * nx + i
			if hit[k] == 0:
				continue
			var e := pos[k + 1] if i + 1 < nx and hit[k + 1] == 1 else pos[k]
			var w := pos[k - 1] if i > 0 and hit[k - 1] == 1 else pos[k]
			var s := pos[k + nx] if j + 1 < ny and hit[k + nx] == 1 else pos[k]
			var u := pos[k - nx] if j > 0 and hit[k - nx] == 1 else pos[k]
			var c := (e - w).cross(u - s)
			if (e - w).length_squared() > 0.0 and (u - s).length_squared() > 0.0 and c.length_squared() > 1e-16:
				c = c.normalized()
				sloped[k] = c if c.dot(front) >= 0.0 else -c
	nrm = sloped
	# ...its edge, where it falls away sideways beside nothing, is past it too: a tool sent to a mask's rim would otherwise go to
	# the foot of the shell's outer edge, under the face beside it ...and so is a lip at the foot of it (a shell's back, beside
	# nothing, far under the face beside it)
	var edge := PackedInt32Array()
	for k in hit.size():
		if hit[k] == 0:
			continue
		var i0 := k % nx
		var j0 := k / nx
		var bare := false
		var over := -INF
		for dj in range(-2, 3):
			for di in range(-2, 3):
				var x := i0 + di
				var y := j0 + dj
				if x < 0 or y < 0 or x >= nx or y >= ny:
					continue
				if hit[y * nx + x] == 0:
					bare = true
				else:
					over = maxf(over, pos[y * nx + x].dot(front))
		if bare and (nrm[k].dot(front) < EDGE_FACING or over - pos[k].dot(front) > EDGE_CLIFF):
			edge.append(k)
	for k in edge:
		hit[k] = 0
	# Off the surface (past a mask's rim), the nearest place on it: a tool sent there goes to the edge, never into the air
	var queue := PackedInt32Array()
	var near := PackedByteArray(hit)
	for k in hit.size():
		if hit[k] == 1:
			queue.append(k)
	var head := 0
	while head < queue.size():
		var k := queue[head]
		head += 1
		for d: Variant in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
			var x: int = k % nx + d[0]
			var y: int = k / nx + d[1]
			if x < 0 or y < 0 or x >= nx or y >= ny:
				continue
			var nk := y * nx + x
			if near[nk] == 0:
				near[nk] = 1
				pos[nk] = pos[k]
				nrm[nk] = nrm[k]
				queue.append(nk)
	return {"nx": nx, "ny": ny, "pos": pos, "nrm": nrm, "hit": hit, "front": front, "mesh": tm}


## Where (x, y) millimeters on skin [param si] IS, in its holder's space: `[point, normal]`.
func at_mm(si: int, xy: Vector2) -> Array:
	var sf := _surface_view(si)
	var nx := sf.nx
	var ny := sf.ny
	var fx := clampf(xy.x / SURFACE_STEP, 0.0, float(nx - 1))
	var fy := clampf(xy.y / SURFACE_STEP, 0.0, float(ny - 1))
	var i := mini(int(fx), nx - 2)
	var j := mini(int(fy), ny - 2)
	var a := fx - float(i)
	var b := fy - float(j)
	var P := sf.pos
	var N := sf.nrm
	var k := j * nx + i
	var p := P[k].lerp(P[k + 1], a).lerp(P[k + nx].lerp(P[k + nx + 1], a), b)
	var n := N[k].lerp(N[k + 1], a).lerp(N[k + nx].lerp(N[k + nx + 1], a), b)
	# ...on the surface itself wherever there is one under it: the grid's corners only bound it and a face curves between them; by
	# its edge (a corner of the cell off it) their blend would hang in front of a surface curving away, so its paint is laid all
	# the same, projected straight in along its front. There it faces as it does.
	var H := sf.hit
	if sf.mesh != null and (H[k] == 1 or H[k + 1] == 1 or H[k + nx] == 1 or H[k + nx + 1] == 1):
		var box := sf.box
		var front := sf.front
		var from: Vector3 = sf.xform \
			* Vector3(box.position.x + xy.x * 0.001, box.end.y - xy.y * 0.001, box.end.z + 0.02)
		var got := Work._ray(sf.mesh, from, -front)
		if not got.is_empty():
			p = got["position"]
			if not (H[k] == 1 and H[k + 1] == 1 and H[k + nx] == 1 and H[k + nx + 1] == 1):
				var hn: Vector3 = got["normal"]
				n = hn if hn.dot(front) > 0.0 else -hn
	return [p, n.normalized() if n.length() > 1e-6 else sf.front]


## Which way skin [param si]'s surface faces at (x, y) millimeters, in its holder's space ([method at_mm]'s, with no ray).
func _normal_mm(si: int, xy: Vector2) -> Vector3:
	var sf := _surface_view(si)
	var nx := sf.nx
	var ny := sf.ny
	var fx := clampf(xy.x / SURFACE_STEP, 0.0, float(nx - 1))
	var fy := clampf(xy.y / SURFACE_STEP, 0.0, float(ny - 1))
	var i := mini(int(fx), nx - 2)
	var j := mini(int(fy), ny - 2)
	var N := sf.nrm
	var k := j * nx + i
	var n := N[k].lerp(N[k + 1], fx - float(i)).lerp(N[k + nx].lerp(N[k + nx + 1], fx - float(i)), fy - float(j))
	return n.normalized() if n.length() > 1e-6 else sf.front


## What stands over skin [param si] as a frame presses onto it ([method _press_field]'s corner and picture of its heights), made
## once a skin.
func _press_view(si: int) -> PressView:
	if _press_views.size() != skins.size():
		_press_views.resize(skins.size())
	var got: PressView = _press_views[si]
	if got != null:
		return got
	var g := _press_field(skins[si])
	var v := PressView.new()
	v.at = g["at"]
	v.tex = g["tex"]
	_press_views[si] = v
	return v


## Skin [param si]'s surface as a frame reads it ([SurfaceView]), made once a skin.
func _surface_view(si: int) -> SurfaceView:
	if _surf_views.size() != skins.size():
		_surf_views.resize(skins.size())
	var got: SurfaceView = _surf_views[si]
	if got != null:
		return got
	var sd := skins[si]
	var sf: Dictionary = sd.surface
	var v := SurfaceView.new()
	v.nx = int(sf["nx"])
	v.ny = int(sf["ny"])
	v.pos = sf["pos"]
	v.nrm = sf["nrm"]
	v.hit = sf["hit"]
	v.mesh = sf.get("mesh")
	v.front = sf["front"]
	v.box = sd.box
	v.xform = sd.xform
	v.holder = sd.holder
	v.frame = sd.frame
	_surf_views[si] = v
	return v


## Skin [param si]'s holder where it is at show time [param T], in the table's space.
func holder_world(si: int, T: float) -> Transform3D:
	var hv := _holder_view(si)
	return work._thing_world(hv.ti, T) * work._world_rest_thing(hv.ti).affine_inverse() * hv.rest


## Skin [param si]'s holder as a frame reads it ([HolderView]): made once a skin, again once each holder is found anew.
func _holder_view(si: int) -> HolderView:
	if _holder_views.size() != skins.size():
		_holder_views.resize(skins.size())
	var got: HolderView = _holder_views[si]
	if got != null:
		return got
	var sd := skins[si]
	if not (sd.rest_world != null):
		sd.rest_world = work._world_of(sd.holder)
	var v := HolderView.new()
	v.ti = int(sd.ti)
	v.rest = sd.rest_world
	_holder_views[si] = v
	return v


# --- the canvas ---------------------------------------------------------------------------------------

## Skin [param si]'s canvas: two viewports of its own - its color, and its finish - an element a sprite in each, every element
## an act lays; and the part's material told where they are.
func _canvas(si: int) -> void:
	var sd := skins[si]
	for vp: Variant in sd.canvas:
		if is_instance_valid(vp):
			(vp as Node).queue_free()
	for st: Variant in sd.stone_nodes:
		if is_instance_valid(st):
			(st as Node).queue_free()
	sd.canvas = []
	sd.items = {}
	sd.stone_nodes = []
	sd.stones = []
	_canvas_version += 1
	var design: Dictionary = sd.design
	if (design.get("elements", []) as Array).is_empty():
		_skin_material(sd, null, null)
		return
	var frame: Vector2 = sd.frame
	var size := Vector2i(maxi(int(ceil(frame.x * CANVAS_PX)), 8), maxi(int(ceil(frame.y * CANVAS_PX)), 8))
	var vps: Array = []
	for k in 2:
		var vp := SubViewport.new()
		vp.name = "Skin %d %s" % [si, "color" if k == 0 else "finish"]
		vp.size = size
		vp.transparent_bg = true
		vp.disable_3d = true
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
		if work.node != null:
			work.node.add_child(vp)
		vps.append(vp)
	sd.canvas = vps
	var outline := String(sd.outline)
	for ed: Dictionary in design["elements"]:
		var lay: Dictionary = _layers.get("%d|%s" % [si, String(ed["id"]).to_lower()], {})
		if lay.is_empty():
			continue
		if String(ed["kind"]) == "stones":
			_stones_of(si, ed)
			continue
		var made := _made_for(si, ed, String(lay["manner"]), float(lay["mm"]))
		if made == null or made.cover == null:
			continue
		var fin: Dictionary = Skins.FINISHES[String(ed["finish"])]
		# (...a fill blended, softened no further than its own middle allows - [constant Skins.BLEND_SHARE]; a line feathered as
		# it was)
		var reach := float(made.reach) if String(ed["kind"]) == "fill" else INF
		var lods := Vector2(_lod(float(ed["soft"])),
			_lod(maxf(float(ed["soft"]), minf(Skins.BLEND_SOFT, reach * Skins.BLEND_SHARE))))
		# (...a soft edge goes on crisp, and softens as its tool goes back over it - [constant SOFT_GONE_OVER])
		if bool(lay.get("soft_over", false)):
			lods.x = _lod(0.0)
		var item := {"el": ed, "made": made, "sprites": [], "mats": []}
		for k in 2:
			var sp := Sprite2D.new()
			sp.centered = false
			sp.texture = made.cover_tex
			sp.position = (made.rect as Rect2).position * CANVAS_PX
			var mat := ShaderMaterial.new()
			mat.shader = _CANVAS
			mat.set_shader_parameter("cover", made.cover_tex)
			mat.set_shader_parameter("when_map", made.when_tex)
			mat.set_shader_parameter("paint", Color.html(String(lay.get("pot", ed["paint"]))))
			mat.set_shader_parameter("finish", Color(float(fin["rough"]), float(fin["metal"]), float(fin["glitter"]), 1.0))
			mat.set_shader_parameter("finish_pass", k == 1)
			mat.set_shader_parameter("opacity", float(ed["opacity"]) * float(lay.get("thick", 1.0)))
			mat.set_shader_parameter("pressed", {"stipple": 1, "pat": 2}.get(String(lay["manner"]), 0))
			mat.set_shader_parameter("lods", lods)
			mat.set_shader_parameter("swept", Skins.SWEPT if String(ed["finish"]) == "powder" else 1.0)
			mat.set_shader_parameter("mm", (made.rect as Rect2).size)
			# A mist lays no color: only its sheen, which dries down
			if String(ed["kind"]) == "mist":
				mat.set_shader_parameter("color_alpha", 0.0)
				mat.set_shader_parameter("finish", Color(Skins.DEW, 0.0, 0.0, 1.0))
				mat.set_shader_parameter("dries", Skins.DEW_DRIES)
				mat.set_shader_parameter("dried", Skins.DEW_LEFT)
			mat.set_shader_parameter("span", Vector2(1e9, 1e9 + 1.0))
			mat.set_shader_parameter("blend_span", Vector2(1e9, 1e9 + 1.0))
			mat.set_shader_parameter("sweep_span", Vector2(1e9, 1e9 + 1.0))
			sp.material = mat
			(vps[k] as SubViewport).add_child(sp)
			(item["sprites"] as Array).append(sp)
			(item["mats"] as Array).append(mat)
		(sd.items as Dictionary)[String(ed["id"]).to_lower()] = item
	_skin_material(sd, (vps[0] as SubViewport).get_texture(), (vps[1] as SubViewport).get_texture())


## The mip level that softens an edge [param mm] millimeters.
static func _lod(mm: float) -> float:
	return log(maxf(mm * CANVAS_PX, 1.0)) / log(2.0)


## What element [param ed] of skin [param si] is, laid in [param manner] by a tool [param mm] across: its program, its pictures
## and its reveal map - made once, kept.
func _made_for(si: int, ed: Dictionary, manner: String, mm: float) -> PaintMade:
	var sd := skins[si]
	var key := "%s|%s|%s|%.2f|%s" % [sd.name, hash(ed), manner, mm, sd.frame]
	if _made.has(key):
		return _made[key]
	var frame: Vector2 = sd.frame
	var outline := String(sd.outline)
	# (...and a brush's paint as far past it as its hairs reach: laid where they touch - [method _touch_all])
	var margin := maxf(float(ed["soft"]), Skins.BLEND_SOFT) * 1.5 + (mm if manner in BRUSH_TOUCHED else 0.0)
	var rect := Skins.rect_of(ed, frame, margin)
	var cov1 := Skins.cover(ed, rect, Skins.WHEN_PX, outline, frame)
	var prog := Skins.program(ed, manner, mm, cov1, rect, {}, null, frame)
	# (by which its holds are kept, [method _held_keys])
	prog["id"] = key
	var out := PaintMade.new()
	out.program = prog
	out.planned = prog
	out.rect = rect
	out.reach = Skins.inner_reach(cov1)
	if String(ed["kind"]) != "stones":
		var cov := Skins.cover(ed, rect, CANVAS_PX, outline, frame)
		if cov != null:
			cov.generate_mipmaps()
			out.cover = cov
			out.cover_tex = ImageTexture.create_from_image(cov)
			var wm := Skins.when_map(prog, rect)
			out.when = wm
			out.when_tex = ImageTexture.create_from_image(wm)
	if _made.size() > 400:
		_made.clear()
	_made[key] = out
	return out


## Its stones, things of their own on the skin's holder: each a small faceted crystal, seen once a tool has picked it up.
func _stones_of(si: int, ed: Dictionary) -> void:
	var sd := skins[si]
	var lay: Dictionary = _layers.get("%d|%s" % [si, String(ed["id"]).to_lower()], {})
	var made := _made_for(si, ed, "place", float(lay.get("mm", 4.0)))
	var holder: Node3D = sd.holder
	var m := Props.sanitize_material({"kind": "crystal", "color": String(ed["paint"]), "clarity": 0.55, "polish": 0.95,
		"play": "fire"}, String(ed["paint"]))
	for k in (ed["stones"] as Array).size():
		var c: Array = ed["stones"][k]
		var r := float(c[2]) * 0.001
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([sd.name, ed["id"], k])
		var g := Props._ball(Vector3(r, r * 0.7, r) * 200.0, 0.0, true, rng)
		var mi := MeshInstance3D.new()
		mi.mesh = g.placed([Transform3D.IDENTITY]).mesh()
		mi.material_override = Props.material(m, {}, r * 600.0, r * 140.0, hash([ed["id"], k]), true, true)
		mi.visible = false
		holder.add_child(mi)
		(sd.stone_nodes as Array).append(mi)
		var on := at_mm(si, Vector2(float(c[0]), float(c[1])))
		var n: Vector3 = on[1]
		var b := Basis(Quaternion(Vector3.UP, n)) if n.dot(Vector3.UP) > -0.999 else Basis.IDENTITY
		(sd.stones as Array).append({"node": mi, "el": String(ed["id"]).to_lower(), "k": k,
			"seat": Transform3D(b, (on[0] as Vector3) + n * r * STONE_OUT),
			"t": Vector2(INF, INF), "tool": ""})


## The part's own material told of its skin: where its front is, and the two pictures composed for it.
func _skin_material(sd: PaintSkin, color: Texture2D, finish: Texture2D) -> void:
	var xf: Transform3D = sd.xform
	var box: AABB = sd.box
	var M := xf.affine_inverse()
	var row := func(r: int) -> Vector4:
		return Vector4(M.basis.x[r], M.basis.y[r], M.basis.z[r], M.origin[r])
	var rx: Vector4 = row.call(0)
	var ry: Vector4 = row.call(1)
	var u := Vector4(rx.x, rx.y, rx.z, rx.w - box.position.x) / maxf(box.size.x, 1e-6)
	var v := Vector4(-ry.x, -ry.y, -ry.z, box.end.y - ry.w) / maxf(box.size.y, 1e-6)
	for m: Variant in sd.meshes:
		var mat := (m as MeshInstance3D).material_override as ShaderMaterial
		if mat == null:
			continue
		mat.set_shader_parameter("skinned", color != null)
		mat.set_shader_parameter("skin_u", u)
		mat.set_shader_parameter("skin_v", v)
		mat.set_shader_parameter("skin_side", (xf.basis * Vector3.BACK).normalized())
		if color != null:
			mat.set_shader_parameter("skin_color", color)
			mat.set_shader_parameter("skin_finish", finish)


# --- an act that paints -------------------------------------------------------------------------------

## The plan of paint track [param tr], [param d] seconds long: its phases in seconds from its start - `{phases: [{kind (fetch,
## load, rinse, move, el, rest, back, still), a, b, ...}], natural, work}` - `work` the part of `natural` its elements take, the
## rest its trips and moves. An element's phase carries its program and how much it is slowed (`k`); a load the paint it takes up
## and from where.
func plan_of(tr: ActTrack, d: float) -> Dictionary:
	var si := tr.skin
	var ch := tr.ch
	var tool := tool_of(ch, tr)
	var parts: Array = []
	# (...still holding the paint its last act ended with, where this one begins in it - [method _one_after_another])
	var loaded := String(tr.loaded) if tr.loaded != null else ""
	# ...and the mix on it, once this act loaded one: a new mix from the same pot is rinsed off and taken up again
	var loaded_as := ""
	for id: Variant in tr.elements:
		var ed := element(si, String(id))
		if ed.is_empty():
			continue
		var lay: Dictionary = _layers.get("%d|%s" % [si, String(id).to_lower()], {})
		var mine: bool = not lay.is_empty() and lay.get("act") == tr.act_name
		var manner := String(lay.get("manner", "")) if mine else Skins.blend_manner(tool.kind)
		if String(ed["kind"]) == "stones" and not mine:
			continue
		# (the program its paint is shown by, [member _layers]'s - or its blend's)
		var made := _made_for(si, ed, manner, float(lay["mm"])) if mine else _made_for(si, ed, manner, _width(tool, tr, manner))
		var prog: Dictionary = made.program
		# (...laid from the picture, and nothing of it wanted there: no part of its act - [method _from_picture])
		if mine and bool(made.laid) and (prog.get("strokes", []) as Array).is_empty():
			continue
		var role := "paint" if mine else ("sweep" if String(ed["finish"]) == "powder" else "blend")
		var pre: Array = []
		var pot := String(lay.get("pot", ed["paint"]))
		if role == "paint" and String(lay.get("manner", "")) == "blend":
			# (...a blend taken up on nothing: the brush rinsed clean of what it held, and dried - [method PaintLayers._blend_op])
			if not tr.rinse.is_empty() and not loaded.is_empty():
				pre.append({"kind": "rinse", "len": _trip_len("rinse", tool), "out": loaded})
				if not tr.dry.is_empty():
					pre.append({"kind": "dry", "len": _trip_len("dry", tool)})
			loaded = ""
			loaded_as = ""
		elif role == "paint" and not String(ed["kind"]) in ["stones", "smear", "mist"] \
				and (pot != loaded or (not loaded_as.is_empty() and String(ed["paint"]) != loaded_as)):
			# (...a thin one taken up on a brush wetted first - rinsed and not dried, or dipped clean - [constant THIN_WET]; never
			# one still damp from the rinse that ended its last act)
			var thin := float(ed["opacity"]) * float(lay.get("thick", 1.0)) < THIN_WET \
				and not (loaded.is_empty() and tr.damp)
			if not tr.rinse.is_empty() and (not loaded.is_empty() or thin):
				pre.append({"kind": "rinse", "len": _trip_len("rinse", tool), "out": loaded})
				if not tr.dry.is_empty() and not thin:
					pre.append({"kind": "dry", "len": _trip_len("dry", tool)})
			pre.append({"kind": "load", "len": LOAD, "paint": pot, "from": tr.loads_from,
				"side": _side_after(prog.get("way_at", {}), prog.get("keys", []), -1)})
			loaded = pot
			loaded_as = String(ed["paint"])
			if not prog.has("pot"):
				prog["pot"] = pot
		parts.append({"el": String(ed["id"]).to_lower(), "pre": pre, "prog": prog, "role": role, "finish": String(ed["finish"])})
		# ...and a soft edge gone over again as soon as it is laid, nothing more taken up ([constant SOFT_GONE_OVER])
		if mine and bool(lay.get("soft_over", false)):
			var bm := Skins.blend_manner(tool.kind)
			parts.append({"el": String(ed["id"]).to_lower(), "pre": [],
				"prog": _made_for(si, ed, bm, _width(tool, tr, bm))["program"], "role": "blend",
				"finish": String(ed["finish"])})
	# ...and cleaned before it goes back, where there is water for it - unless its next act begins in the paint it holds
	var clean: Array = []
	if not tr.rinse.is_empty() and not loaded.is_empty() and not tr.keep:
		clean.append({"kind": "rinse", "len": _trip_len("rinse", tool), "out": loaded})
		if not tr.dry.is_empty():
			clean.append({"kind": "dry", "len": _trip_len("dry", tool)})
	# ...nothing to lay or go over, nothing taken up: the tool stays where it rests ([method _one_coat] - an act whose coat is the
	# one before's)
	if parts.is_empty() and clean.is_empty():
		return {"phases": [], "natural": 0.1, "work": 0.0, "d": d, "si": si}
	# ...each way as long as its length needs: a move from one element to the next or a trip takes a hand's time ([constant MOVE],
	# a trip's own), at most MOVE_PACE (m/s) between elements and TRIP_PACE out to a trip's place in the share its flight has
	# ([constant TRIP_GO_MOST]). A held tool's body is carried at about 0.58 m/s; a shorter time leaves it behind its hand.
	_paced(si, tr, parts, clean)
	var natural := FETCH + RETURN
	for q: Variant in clean:
		natural += float((q as Dictionary)["len"])
	var work_len := 0.0
	for p: Variant in parts:
		for q: Variant in (p as Dictionary)["pre"]:
			natural += float((q as Dictionary)["len"])
		natural += float((p as Dictionary).get("move", MOVE)) + float(((p as Dictionary)["prog"] as Dictionary)["natural"])
		work_len += float(((p as Dictionary)["prog"] as Dictionary)["natural"])
	var fixed := natural - work_len
	# Slowed, then rested, as long as the act is; hurried, if it must be
	var k := 1.0
	var rest := 0.0
	var after := 0.0
	if d > natural and work_len > 0.0:
		k = minf((d - fixed) / work_len, work.tuned("slow_most", SLOW_MOST))
		var left := d - fixed - work_len * k
		rest = minf(left / float(maxi(parts.size(), 1)), work.tuned("rest_most", REST_MOST))
		after = maxf(left - rest * float(parts.size()), 0.0)
	elif d < natural and work_len > 0.0:
		k = maxf((d - fixed * minf(d / natural, 1.0)) / work_len, QUICK_MOST)
	var squeeze := minf(d / maxf(fixed + work_len * k + rest * float(parts.size()), 1e-3), 1.0)
	var phases: Array = []
	var clock := [0.0]            # (a lambda's own copy of a number would never move on)
	var add := func(kind: String, len: float, extra: Dictionary) -> void:
		var ph := extra.duplicate()
		ph["kind"] = kind
		ph["a"] = float(clock[0])
		ph["b"] = float(clock[0]) + len * squeeze
		phases.append(ph)
		clock[0] = float(ph["b"])
	add.call("fetch", FETCH, {})
	for i in parts.size():
		var p: Dictionary = parts[i]
		for q: Variant in p["pre"]:
			add.call(String((q as Dictionary)["kind"]), float((q as Dictionary)["len"]), q as Dictionary)
		add.call("move", float(p.get("move", MOVE)), {"el": p["el"], "prog": p["prog"]})
		add.call("el", float((p["prog"] as Dictionary)["natural"]) * k,
			{"el": p["el"], "prog": p["prog"], "role": p["role"], "finish": p["finish"]})
		add.call("rest", rest, {"el": p["el"], "prog": p["prog"]})
	for q: Variant in clean:
		add.call(String((q as Dictionary)["kind"]), float((q as Dictionary)["len"]), q as Dictionary)
	# (...and never put down where its next act goes straight on with it - [method _one_after_another])
	if not tr.keep:
		add.call("back", RETURN, {})
	if after > 0.0:
		add.call("still", after, {})
	return {"phases": phases, "natural": natural, "work": work_len, "d": d, "si": si}


## Each move and trip of an act as long as its way needs ([method plan_of]): [param parts]' `move` (seconds, from where the tool
## was to its element's first key) and each trip's `len` in their `pre` and in [param clean] (from where the tool was to the
## trip's place), measured on the table as it stands - never shorter than they were.
func _paced(si: int, tr: ActTrack, parts: Array, clean: Array) -> void:
	if not paced or si < 0 or si >= skins.size():
		return
	var hw := holder_world(si, 0.0)
	var on := func(xy: Vector2) -> Vector3: return hw * (at_mm(si, xy)[0] as Vector3)
	var place := func(q: Dictionary) -> Vector3:
		var kind := String(q.get("kind", ""))
		return _source_of(kind, (tr.rinse if kind == "rinse" else tr.dry) if kind in ["rinse", "dry"]
			else String(q.get("from", tr.loads_from)),
			String(q.get("paint", "")), 0.0)
	var tool := tool_of(tr.ch, tr)
	var trip := func(q: Dictionary, here: Vector3, here_lean: Vector3) -> Vector3:
		var to: Vector3 = place.call(q)
		if here != Vector3.INF and to != Vector3.INF:
			# (...its handle stood up into the pot from however it leaned - [method _way_length])
			q["len"] = maxf(float(q["len"]), _way_length(here, to, here_lean, Vector3.UP, tool) / (TRIP_PACE * TRIP_GO_MOST))
		return to
	# (...and how a hand holds it there: its handle swung from one lean to the next sweeps further than its tip goes - [method
	# _held_axis])
	var lean := func(xy: Vector2, prog: Dictionary) -> Vector3:
		if tool == null:
			return Vector3.UP
		return _held_axis(si, xy, (at_mm(si, xy)[1] as Vector3).normalized(), tool,
			_contact_for(tool, String(prog.get("manner", ""))))
	var here := Vector3.INF
	var here_lean := Vector3.ZERO
	for pd: Dictionary in parts:
		for q: Variant in pd["pre"]:
			here = trip.call(q as Dictionary, here, here_lean)
			here_lean = Vector3.UP
		var keys: Array = (pd["prog"] as Dictionary).get("keys", [])
		if keys.is_empty():
			continue
		var xy0 := Vector2(float((keys[0] as Array)[1]), float((keys[0] as Array)[2]))
		var start: Vector3 = on.call(xy0)
		var start_lean: Vector3 = lean.call(xy0, pd["prog"])
		if here != Vector3.INF:
			pd["move"] = maxf(MOVE, _way_length(here, start, here_lean, start_lean, tool)
				/ work.tuned("move_pace", MOVE_PACE))
		var last: Array = keys[keys.size() - 1]
		var xy1 := Vector2(float(last[1]), float(last[2]))
		here = on.call(xy1)
		here_lean = lean.call(xy1, pd["prog"])
	for q: Variant in clean:
		here = trip.call(q as Dictionary, here, here_lean)
		here_lean = Vector3.UP


## Each way inside an element as long as its length needs: a body carried near what it paints goes no faster than about 0.58 m/s,
## so a handle swinging from one lean to the other between two strokes falls behind its hand if the program gives it less time.
## Where a program gives a way less than [constant KEY_PACE] needs ([method _key_ways]), its times and every reveal map of it are
## stretched there ([method _warp_program], [method _warp_maps]), before any act's length is known. Never twice: a way given its
## time needs no more.
func _pace_keys() -> void:
	if not paced:
		return
	# (each program once, at the most time any track's tool needs over each of its ways)
	var needs := {}
	for a in work.acts:
		for t in a.tracks:
			if t.law != "paint" or t.ch.is_empty() or t.skin < 0:
				continue
			var si := t.skin
			var tool := tool_of(t.ch, t)
			if tool == null:
				continue
			var held_of: Dictionary = skins[si].held
			for pd: Dictionary in plan_of(t, 0.0)["phases"]:
				if String(pd["kind"]) != "el":
					continue
				var prog: Dictionary = pd["prog"]
				var contact := _contact_for(tool, String(prog.get("manner", "")))
				var least := _key_ways(si, prog, tool, contact, held_of.get(_held_key(prog, t.ch, contact), {}))
				var id := String(prog.get("id", ""))
				if needs.has(id):
					var most: PackedFloat32Array = (needs[id] as Array)[1]
					for k in mini(most.size(), least.size()):
						most[k] = maxf(most[k], least[k])
					(needs[id] as Array)[1] = most
				else:
					needs[id] = [prog, least]
	for id: Variant in needs:
		var prog: Dictionary = (needs[id] as Array)[0]
		var times := _warp_program(prog, (needs[id] as Array)[1])
		if times.is_empty():
			continue
		# ...and what shows its paint, by its new times: every made thing laying it, and the materials of each element shown by
		# one
		var warped: Array = []
		for made: Variant in _made.values():
			if made is Dictionary and is_same(made.program, prog):
				_warp_maps(made, times)
				warped.append(made)
		for si in skins.size():
			var items: Dictionary = skins[si].items
			for item_id: Variant in items:
				var item: Dictionary = items[item_id]
				var made: PaintMade = item.get("made")
				if not is_same(made.program, prog):
					continue
				if not warped.any(func(m: Variant) -> bool: return is_same(m, made)):
					_warp_maps(made, times)
					warped.append(made)
				for m: Variant in item["mats"]:
					var mat := m as ShaderMaterial
					if (made.when_tex != null):
						mat.set_shader_parameter("when_map", made.when_tex)
					if (not made.built_when_tex.is_empty()):
						mat.set_shader_parameter("laid_when", (made.built_when_tex as Array)[0])
						mat.set_shader_parameter("laid_when2", (made.built_when_tex as Array)[1])


## The least time each way of program [param prog] needs, from each key to the next (seconds; none where its time is a trip's, a
## spray's or no time at all): its tip's way over skin [param si], up and down and over its arc, and its handle swung from how it
## is held at the one to how at the other ([param kept], [method _held_keys]; none found, as a hand holds it - [method
## _skin_hold]), at [constant KEY_PACE].
func _key_ways(si: int, prog: Dictionary, tool: PaintTool, contact: String, kept: Dictionary) -> PackedFloat32Array:
	var keys: Array = prog["keys"]
	var out := PackedFloat32Array()
	out.resize(maxi(keys.size() - 1, 0))
	if keys.size() < 2:
		return out
	var held: PackedVector4Array = kept.get("held", PackedVector4Array())
	var arcs: PackedFloat32Array = kept.get("arcs", PackedFloat32Array())
	var ways: PackedByteArray = kept.get("ways", PackedByteArray())
	var arm := _arm_of(tool)
	var hw := holder_world(si, 0.0)
	var places: Array = []
	for k in keys.size():
		var kk: Array = keys[k]
		if int(kk[5]) == 3:
			places.append(null)
			continue
		var xy := Vector2(float(kk[1]), float(kk[2]))
		var on := at_mm(si, xy)
		var n: Vector3 = (on[1] as Vector3).normalized()
		var hk := held[k] if k < held.size() else Vector4.ZERO
		var ax := Vector3(hk.x, hk.y, hk.z)
		if ax.length_squared() < 0.5:
			ax = _held_axis(si, xy, on[1], tool, contact)
		places.append([hw * ((on[0] as Vector3) + n * float(kk[3]) * 0.001 + ax * hk.w), (hw.basis * ax).normalized()])
		if k % 64 == 63:
			_breathe()
	for k in keys.size() - 1:
		var a: Array = keys[k]
		var b: Array = keys[k + 1]
		if int(a[5]) != 0 or int(b[5]) != 0 or float(b[0]) - float(a[0]) < 1e-5 or places[k] == null or places[k + 1] == null:
			continue
		var pa: Array = places[k]
		var pb: Array = places[k + 1]
		var arc := arcs[k] if k < arcs.size() else 0.0
		# (...carried up off the face to a place further off - [method _carried])
		var dmm := Vector2(float(a[1]), float(a[2])).distance_to(Vector2(float(b[1]), float(b[2])))
		if float(a[4]) <= PRESSED and float(b[4]) <= PRESSED and dmm >= CARRY_FROM:
			arc = maxf(arc, clampf(dmm * 0.001 * CARRY_SHARE, CARRY_LEAST, CARRY_MOST))
		var turn := (pa[1] as Vector3).angle_to(pb[1] as Vector3)
		# (...and turned in the hand from one way of holding it to another - its face, then its corner: held through another point
		# of it, it turns though its handle's way may not)
		var wa: String = WAYS[ways[k]] if k < ways.size() and ways[k] > 0 else contact
		var wb: String = WAYS[ways[k + 1]] if k + 1 < ways.size() and ways[k + 1] > 0 else contact
		if wa != wb:
			var cwa := _contact(tool, wa)
			var cwb := _contact(tool, wb)
			turn += ((cwa["grip"] as Vector3) - (cwa["tip"] as Vector3)).angle_to((cwb["grip"] as Vector3)
				- (cwb["tip"] as Vector3))
		out[k] = maxf(((pa[0] as Vector3).distance_to(pb[0] as Vector3) + 2.0 * arc + turn * arm) / KEY_PACE, turn / TURN_PACE)
	return out


## Program [param prog]'s times stretched wherever a way from one key to the next has less than [param least] (seconds) - its
## keys, its strokes' points, its pats, mists and stones, and its length, each new (a program laid again may share the old) - and
## `[old moments, new moments, old length, new length]` (the start's, each key's and the end's), or none where every way had its
## time.
static func _warp_program(prog: Dictionary, least: PackedFloat32Array) -> Array:
	var keys: Array = prog["keys"]
	var old_t := PackedFloat32Array([0.0])
	var new_t := PackedFloat32Array([0.0])
	var shift := 0.0
	for k in keys.size():
		var t := float((keys[k] as Array)[0])
		if k > 0:
			var span := t - float((keys[k - 1] as Array)[0])
			var want := least[k - 1] if k - 1 < least.size() else 0.0
			# (...more than a millisecond short: a way given its time is never stretched again)
			if span > 1e-5 and want > span + 0.001:
				shift += want - span
		old_t.append(maxf(t, old_t[old_t.size() - 1]))
		new_t.append(maxf(t + shift, new_t[new_t.size() - 1]))
	if shift <= 0.0:
		return []
	var was := maxf(float(prog["natural"]), old_t[old_t.size() - 1])
	old_t.append(was)
	new_t.append(was + shift)
	var at := func(t: float) -> float: return _warp_t(t, old_t, new_t)
	var new_keys: Array = []
	for k in keys.size():
		var kk: Array = (keys[k] as Array).duplicate()
		kk[0] = new_t[k + 1]
		new_keys.append(kk)
	prog["keys"] = new_keys
	var strokes: Array = []
	for st: Variant in prog.get("strokes", []):
		var sd: Dictionary = (st as Dictionary).duplicate()
		var ts := PackedFloat32Array(sd["t"])
		for i in ts.size():
			ts[i] = at.call(ts[i])
		sd["t"] = ts
		strokes.append(sd)
	prog["strokes"] = strokes
	if prog.has("pats"):
		var pats := PackedFloat32Array()
		for pt: Variant in prog["pats"]:
			pats.append(at.call(float(pt)))
		prog["pats"] = pats
	for field: Variant in ["mists", "stones"]:
		var rows: Array = []
		for row: Variant in prog.get(field, []):
			var r: Array = (row as Array).duplicate()
			# (a mist's moment first; a stone's picked and laid)
			for i: Variant in ([0] if field == "mists" else [0, 1]):
				r[i] = at.call(float(r[i]))
			rows.append(r)
		if prog.has(field):
			prog[field] = rows
	prog["natural"] = was + shift
	return [old_t, new_t, was, was + shift]


## Moment [param t] of a program, by the times it was stretched from ([param old_t]) to ([param new_t]): straight between two of
## them, and past either end as far past its new one.
static func _warp_t(t: float, old_t: PackedFloat32Array, new_t: PackedFloat32Array) -> float:
	var n := old_t.size()
	if t <= old_t[0]:
		return t - old_t[0] + new_t[0]
	if t >= old_t[n - 1]:
		return t - old_t[n - 1] + new_t[n - 1]
	var i := clampi(old_t.bsearch(t, false) - 1, 0, n - 2)
	var seg := old_t[i + 1] - old_t[i]
	return new_t[i] + ((t - old_t[i]) * (new_t[i + 1] - new_t[i]) / seg if seg > 1e-9 else 0.0)


## What showed a program's paint by its old times, by its new ([method _warp_program]'s [param times]): each moment in made thing
## [param made]'s reveal maps (shares of the program's length - Skins.NEVER, and a touch map's "never again", left as they are)
## and its touches. Each map a new image: a host's or a picture's may be another build's too.
func _warp_maps(made: PaintMade, times: Array) -> void:
	var old_t: PackedFloat32Array = times[0]
	var new_t: PackedFloat32Array = times[1]
	var was := float(times[2])
	var now := float(times[3])
	var share := func(u: float) -> float: return _warp_t(u * was, old_t, new_t) / now
	# (...the shares through a table of them: a picture's map is a few hundred thousand points)
	var lut := PackedFloat32Array()
	lut.resize(WARP_LUT + 1)
	for i in WARP_LUT + 1:
		lut[i] = share.call(float(i) / float(WARP_LUT))
	if made.when is Image:
		made.when = _warped_map(made.when, lut, [0, 2], share)
		made.when_tex = ImageTexture.create_from_image(made.when)
	if made.built_when is Array and (made.built_when as Array).size() == 2:
		var bw: Array = []
		for img: Variant in made.built_when:
			bw.append(_warped_map(img, lut, [0, 1, 2, 3], share))
		made.built_when = bw
		made.built_when_tex = [ImageTexture.create_from_image(bw[0]), ImageTexture.create_from_image(bw[1])]
	if made.touches is Array:
		var touches: Array = []
		for tc: Variant in made.touches:
			var d: Dictionary = (tc as Dictionary).duplicate()
			d["u"] = share.call(float(d["u"]))
			touches.append(d)
		made.touches = touches


## Map [param img] with each moment in its channels [param chans] mapped through [param lut] (shares 0-1; just past 1, by [param
## share] itself; anything else - never - left), as a new image in floats.
func _warped_map(img: Image, lut: PackedFloat32Array, chans: Array, share: Callable) -> Image:
	var fmt := img.get_format()
	var to: int = {Image.FORMAT_RH: Image.FORMAT_RF, Image.FORMAT_RGH: Image.FORMAT_RGF, Image.FORMAT_RGBH: Image.FORMAT_RGBF,
		Image.FORMAT_RGBAH: Image.FORMAT_RGBAF}.get(fmt, fmt)
	var per: int = {Image.FORMAT_RF: 1, Image.FORMAT_RGF: 2, Image.FORMAT_RGBF: 3, Image.FORMAT_RGBAF: 4}.get(to, 0)
	if per == 0:
		return img
	var im := img.duplicate() as Image
	if to != fmt:
		im.convert(to)
	var v := im.get_data().to_float32_array()
	var last := lut.size() - 1
	for c: Variant in chans:
		if int(c) >= per:
			continue
		var i := int(c)
		var row := 0
		while i < v.size():
			var u := v[i]
			if u >= 0.0 and u <= 1.0:
				v[i] = lut[int(u * float(last) + 0.5)]
			elif u > 1.0 and u < 2.0:
				v[i] = share.call(u)
			i += per
			row += 1
			if row % 65536 == 0:
				_breathe()
	return Image.create_from_data(im.get_width(), im.get_height(), im.has_mipmaps(), to, v.to_byte_array())


## The water a tool is rinsed in, at [param tau] into paint track [param tr]'s act of [param d] seconds, from [param from] (as it
## was as the act began), [param water_ml] of it: toward the color each rinse takes out of the tool and clouded by it, by how much
## paint that is in that much water ([constant TINTS], [constant CLOUDS]), as it is swished there - a pure function of time. Its
## alpha is how clear it is left (1 clean; prop_liquid.gdshaderinc's `murk` is the rest).
func cloud_at(tr: ActTrack, from: Color, tau: float, d: float, water_ml := WATER_ML) -> Color:
	var plan := plan_of(tr, d)
	var share := rinsed_ml(tools.get(tr.ch)) / maxf(water_ml, 1.0)
	var c := from
	for pd: Dictionary in plan["phases"]:
		if String(pd["kind"]) != "rinse" or String(pd.get("out", "")).is_empty() or tau <= float(pd["a"]):
			continue
		var w := clampf((tau - float(pd["a"])) / maxf(float(pd["b"]) - float(pd["a"]), 1e-4), 0.0, 1.0)
		c = clouded(c, Color.html(String(pd["out"])), share, Hands.smooth(clampf((w - 0.4) / 0.6, 0.0, 1.0)))
	return c


## Water [param c] (its alpha how clear it is) with [param share] of its volume of [param paint] rinsed into it, [param into] of
## the way through the rinse: toward the paint's color, and clouded ([constant TINTS], [constant CLOUDS]).
static func clouded(c: Color, paint: Color, share: float, into := 1.0) -> Color:
	var rgb := Color(c.r, c.g, c.b).lerp(paint, (1.0 - exp(-TINTS * share)) * into)
	return Color(rgb.r, rgb.g, rgb.b, c.a * exp(-CLOUDS * share * into))


## The paint a rinse takes out of tool [param tool] ([method tool_of]), milliliters: a brush's belly ([constant RINSED_BELLY] of
## its hairs' bulk), anything else's face ([constant RINSED_FILM] deep).
static func rinsed_ml(tool: PaintTool) -> float:
	var w := (tool.mm if tool != null else 6.0) / 1000.0
	if tool != null and tool.kind == "brush":
		return w * w * maxf(tool.len, 0.002) * RINSED_BELLY * 1e6
	return w * w * RINSED_FILM * 1e6


## Act [param act]'s track [param tr] at a hand's pace: [method plan_of]'s plan, its `natural` and the `work` of it its elements
## take.
func _unhurried(act: Act, tr: ActTrack) -> Dictionary:
	tr.act_name = act.name
	return plan_of(tr, 0.0)


## Where the tool is at [param tau] seconds into its act (of [param d]): its node in the table's space - fetched from
## [param from], over its work, and back where it rests ([method _home_of]). [param x0]: its node at rest.
func pose(e: Dictionary, tr: ActTrack, tau: float, d: float, T: float, from: Transform3D, x0: Transform3D) -> Transform3D:
	var plan := _plan_entry(e, tr, d)
	var tool := tool_of(tr.ch, tr)
	var home := _home_of(e, from)
	var held: Variant = _held_at(plan, tr, tau, T, from, x0, home)
	var x: Transform3D = held if held is Transform3D else _node_at(held as Array, tool, x0)
	var si := int(plan.get("si", -1))
	if _in_air(held):
		x.origin += _flown_over(plan, tr, tau, T, from, x0, home)
	return _kept_out(si, tool, x, held, T)


## A tool on its way through the air - to a pot, back, fetched, put down - goes out round what it paints before it gets there: how
## far out it must be ([method _out_of]), looked at every [constant FLOWN_STEP] seconds of the way, is come to and left over this
## long either side, sooner only where the way itself begins or ends nearer.
const FLOWN_STEP := 0.05
const FLOWN_EASE := 0.5


## What each way through the air was found to need ([method _flown_over]), and the plans it was found for.
var _flown := {}
var _flown_of := Vector2i(-1, -1)


static func _in_air(held: Variant) -> bool:
	return held is Transform3D or not bool((held as Array)[3])


## How far out a tool in the air at [param tau] into [param plan] is carried (the table's space; [constant FLOWN_EASE]): each
## moment's need, found once, its share by how near it is in time. Where its act begins and ends it is where it was and is left.
func _flown_over(plan: Dictionary, tr: ActTrack, tau: float, T: float, from: Transform3D, x0: Transform3D,
		home: Transform3D) -> Vector3:
	var si := int(plan.get("si", -1))
	var d_all := float(plan.get("d", 0.0))
	if not keep_out or si < 0 or si >= skins.size() or not (skins[si].rest_world != null) or tau <= 0.0 or tau >= d_all:
		return Vector3.ZERO
	# (kept by the way it goes, not by its plan: a live reading plans the same acts again at every sentence)
	if _flown_of != Vector2i(_plan_gen, _held_gen):
		_flown_of = Vector2i(_plan_gen, _held_gen)
		_flown = {}
	var key := [tr.get_instance_id(), d_all, from, home]
	if not _flown.has(key):
		_flown[key] = {}
	var need: Dictionary = _flown[key]
	var tool := tool_of(tr.ch, tr)
	var span := ceili(FLOWN_EASE / FLOWN_STEP)
	var mid := roundi(tau / FLOWN_STEP)
	# (a moment on the surface is -1, and one before its act or after: the way ends there)
	var look := func(i: int) -> float:
		if need.has(i):
			return need[i]
		var ti := float(i) * FLOWN_STEP
		var d := -1.0
		var h: Variant = _held_at(plan, tr, ti, T - tau + ti, from, x0, home) if ti > 0.0 and ti < d_all \
			else [null, null, 0.0, true]
		if _in_air(h):
			d = _out_of(si, tool, h if h is Transform3D else _node_at(h as Array, tool, x0), h, T - tau + ti)
		need[i] = d
		return d
	var most := 0.0
	for step: int in [-1, 1]:
		for q in range(0 if step == 1 else 1, span + 1):
			var i := mid + q * step
			var d: float = look.call(i)
			if d < 0.0:
				break
			if d <= most:
				continue
			# ...how long there is to come to it, on the side this moment is
			var side := 1 if float(i) * FLOWN_STEP < tau else -1
			var room := 1
			while room < span and float(look.call(i + room * side)) >= 0.0:
				room += 1
			var off := maxf(absf(tau - float(i) * FLOWN_STEP) - FLOWN_STEP, 0.0)
			most = maxf(most, d * Hands.smooth(clampf(1.0 - off / (float(room) * FLOWN_STEP), 0.0, 1.0)))
	return ((holder_world(si, T) * (skins[si].xform as Transform3D)).basis * Vector3.BACK).normalized() * most


## How far out along the front of skin [param si] tool [param tool] at [param x] must go to stand in nothing of it (meters).
func _out_of(si: int, tool: PaintTool, x: Transform3D, held: Variant, T: float) -> float:
	var sd := skins[si]
	if tool == null or tool.points.is_empty():
		return 0.0
	var g := _obstacles(sd)
	var contact := _contact_of(held as Array) if held is Array else ""
	if contact.is_empty():
		contact = tool.contact
	var rest: Transform3D = sd.rest_world
	var xr := rest * holder_world(si, T).affine_inverse() * x
	var out := ((rest * (sd.xform as Transform3D)).basis * Vector3.BACK).normalized()
	var far := 0.0
	for it in KEEP_LIFTS:
		var d := _sunk_exact(sd, g, tool, contact, Transform3D(xr.basis, xr.origin + out * far), 0.0, INF)
		if d <= KEEP_OUT:
			break
		far += d * SLOPE_MOST + KEEP_OUT
	return far


## A test's switch: off, an act's moves and trips take a hand's fixed times, however far they go ([method _paced]). Never set by
## the show.
var paced := true


## A test's switch: off, a drawn pose is left as its plan places it ([method _kept_out]). Never set by the show.
var keep_out := true


## The drawn tool stands in nothing, whatever its plan: every pose a painting tool is drawn at (over its work, between two
## elements, on a trip, fetched or put back) is looked at against what stands over the surface it paints ([method _obstacles]),
## its handle and ferrule never in it, its hairs and a sponge no deeper than they give ([method _sunk_node]). One that is, is
## turned up about its tip, as little as clears it (at most [constant KEEP_TURN_MOST]), else lifted out along the surface's front.
## The physics, which leaves a tool painting a surface where its law puts it ([method WorkPhysics._painted_by]), draws this pose.
## [param held]: the hold it was placed from (an Array), or the node itself (fetched, put back, turned in the hand).
func _kept_out(si: int, tool: PaintTool, x: Transform3D, held: Variant, T: float) -> Transform3D:
	if not keep_out or si < 0 or si >= skins.size() or tool == null \
		or tool.points.is_empty():
		return x
	var sd := skins[si]
	if not (sd.rest_world != null):
		return x
	var g := _obstacles(sd)
	var contact := _contact_of(held as Array) if held is Array else ""
	if contact.is_empty():
		contact = tool.contact
	var press := float((held as Array)[2]) if held is Array and (held as Array).size() > 2 else 0.0
	# (...in the skin's frame as it rests, where its field was found - carried with its holder as it is now)
	var rest: Transform3D = sd.rest_world
	var to_rest := rest * holder_world(si, T).affine_inverse()
	var xr := to_rest * x
	if _sunk_exact(sd, g, tool, contact, xr, press, KEEP_OUT) <= KEEP_OUT:
		return x
	var deep := _sunk_exact(sd, g, tool, contact, xr, press)
	var out := ((rest * (sd.xform as Transform3D)).basis * Vector3.BACK).normalized()
	var c := _contact(tool, contact)
	var tip := xr * (c["tip"] as Vector3)
	var along := (xr.basis * ((c["grip"] as Vector3) - (c["tip"] as Vector3))).normalized()
	var spin := along.cross(out)
	# ...turned up about its tip toward the surface's front, as little as clears it
	if spin.length() > 0.05:
		spin = spin.normalized()
		var most := minf(deg_to_rad(KEEP_TURN_MOST), along.angle_to(out))
		var turned := func(a: float) -> Transform3D:
			var r := Basis(spin, a)
			return Transform3D(r * xr.basis, tip + r * (xr.origin - tip))
		if _sunk_exact(sd, g, tool, contact, turned.call(most), press, KEEP_OUT) <= KEEP_OUT:
			var lo := 0.0
			var hi := most
			for it in KEEP_HALVINGS:
				var mid := (lo + hi) * 0.5
				if _sunk_exact(sd, g, tool, contact, turned.call(mid), press, KEEP_OUT) <= KEEP_OUT:
					hi = mid
				else:
					lo = mid
			return to_rest.affine_inverse() * (turned.call(hi) as Transform3D)
		# (...and not at all where a turn does not help: it would only be thrown over)
		if _sunk_exact(sd, g, tool, contact, turned.call(most), press) < deep * 0.5:
			xr = turned.call(most)
	# ...else lifted out along its front until it is clear (read across a slope, a depth is at most SLOPE_MOST times shallower)
	for it in KEEP_LIFTS:
		var dd := _sunk_exact(sd, g, tool, contact, xr, press, INF)
		if dd <= KEEP_OUT:
			break
		xr = Transform3D(xr.basis, xr.origin + out * (dd * SLOPE_MOST + KEEP_OUT))
	return to_rest.affine_inverse() * xr


## Where entry [param e]'s act puts its tool back: where it was as the act began ([param from]) - or, begun with it still in hand
## from the act straight before (`loaded`, [method _one_after_another]), where that act took it from. Put back where the act
## found it: a tool kept in hand from one act into the next would otherwise be set down in the air where the first had left it.
func _home_of(e: Dictionary, from: Transform3D) -> Transform3D:
	var tr: ActTrack = e["track"]
	if tr.loaded == null:
		return from
	# (...the entry before it on its channel, by when it begins - never by which copy of the entry this is: the physics holds a
	# tool by a copy, its `from` where the body was ([method WorkPhysics._held_pose]), and a copy matches no entry. Laid down in
	# order, the last before it is also the one while this one's own end is still being worked out.)
	var before: Dictionary = {}
	for o: Variant in work._chan.get(tr.ch, []):
		if float((o as Dictionary)["t0"]) >= float(e["t0"]) - 1e-6:
			break
		before = o
	if before.is_empty() or not (before["track"] as ActTrack).keep \
		or not (before.get("from") is Transform3D):
		return from
	return _home_of(before, before["from"])


## The plan of entry [param e], made once for its length.
func _plan_entry(e: Dictionary, tr: ActTrack, d: float) -> Dictionary:
	var got: Variant = e.get("_paint")
	if got is Dictionary and absf(float((got as Dictionary)["d"]) - d) < 1e-4:
		return got
	var plan := plan_of(tr, d)
	e["_paint"] = plan
	return plan


## Where the tip is and which way the tool points at [param tau] into [param plan] - a hold, `[tip, axis, pressed (0-1), on the
## surface, how far over a pot it comes in, the way it is held ([method _contact])]` (the table's space) - or, fetched, put back
## or turned in the hand from one way of holding it to another, the node's own place (a Transform3D). [param home]: where it is
## put back ([method _home_of]).
func _held_at(plan: Dictionary, tr: ActTrack, tau: float, T: float, from: Transform3D, x0: Transform3D,
	home: Transform3D) -> Variant:
	if _last_view == null or not is_same(_last_view.plan, plan) or not is_same(_last_view.tr, tr) or _last_view.gen != _plan_gen:
		_last_view = _plan_view(plan, tr)
	return _held_in(_last_view, tau, T, from, x0, home)


## [method _held_at] of plan view [param pv].
func _held_in(pv: PlanView, tau: float, T: float, from: Transform3D, x0: Transform3D, home: Transform3D) -> Variant:
	if pv.n == 0:
		return from
	var si := pv.si
	var i := pv.n - 1
	for k in pv.n:
		if tau <= pv.b[k]:
			i = k
			break
	var len := maxf(pv.b[i] - pv.a[i], 1e-4)
	var s := clampf((tau - pv.a[i]) / len, 0.0, 1.0)
	var tool := pv.tool
	var seed := pv.seed
	var kind := pv.kinds[i]
	match kind:
		"fetch", "back", "still":
			# From where it rests to its first place, and back - as a carry goes, the tip arcing, the tool turning on its way
			var a := from
			var b := _node_at_v(_end_in(pv, T, 0), pv.tv, x0)
			if kind != "fetch":
				if kind == "still":
					# (held where it is, kept in hand for the act straight after - else back where it rests)
					return _node_at_v(_end_in(pv, T, i - 1), pv.tv, x0) if pv.keep and i > 0 else home
				a = _node_at_v(_end_in(pv, T, i - 1), pv.tv, x0)
				b = home
			var tip_l := pv.tip
			var pa := a * tip_l
			var pb := b * tip_l
			var lin := Hands.timing(s)
			var p := Hands.carried(pa, pb, Vector3.ZERO, Vector3.ZERO,
				maxf(FETCH_LIFT, _lift_over(pa, pb, seed, _reach_of_v(pv.tv))), s, seed)
			var rb := Basis(Quaternion(a.basis.orthonormalized()).slerp(Quaternion(b.basis.orthonormalized()), lin))
			var basis := rb.scaled(a.basis.get_scale())
			return Transform3D(basis, p - basis * tip_l)
		"load", "rinse", "dry":
			# To its paint, the water or the towel, from wherever it last was, and there - it leaves in what comes next
			# (...a flat brush leaned across its broadside as it comes rolled from there - [method _laid_hold])
			var came := _end_in(pv, T, i - 1)
			return _trip(came, _trip_hold_in(pv, i, T, came), s, seed + i * 7919, kind, tool, pv.b[i] - pv.a[i])
		"move":
			return _between_v(_end_in(pv, T, i - 1), _hold_of_v(_surface_hold_pv(pv, i, 0.0, T), pv.tv), s, seed, pv.tv)
		"rest":
			var h := _hold_of_v(_surface_hold_pv(pv, i, pv.naturals[i], T), pv.tv)
			h[0] = (h[0] as Vector3) + (Hands.drift(T, seed, 1.0)[0] as Vector3)
			return h
		"el":
			return _surface_hold_pv(pv, i, s * pv.naturals[i], T)
	return from


## Plan [param plan] of track [param tr] as a frame reads it ([PlanView]).
func _plan_view(plan: Dictionary, tr: ActTrack) -> PlanView:
	var pv := PlanView.new()
	pv.plan = plan
	pv.tr = tr
	pv.gen = _plan_gen
	pv.phases = plan["phases"]
	pv.n = pv.phases.size()
	pv.si = int(plan.get("si", -1))
	for pd: Dictionary in pv.phases:
		var kind := String(pd["kind"])
		pv.a.append(float(pd["a"]))
		pv.b.append(float(pd["b"]))
		pv.kinds.append(kind)
		pv.ph_from.append(String(pd.get("from", "")))
		pv.ph_paint.append(String(pd.get("paint", "")))
		pv.ph_side.append(String(pd.get("side", "")))
		pv.trips.append(1 if kind in TRIPS else 0)
		pv.has_prog.append(1 if pd.has("prog") else 0)
		var prog: Variant = pd.get("prog")
		pv.progs.append(prog)
		pv.naturals.append(float((prog as Dictionary).get("natural", 0.0)) if prog is Dictionary else 0.0)
	if pv.n > 0:
		pv.tool = tool_of(tr.ch, tr)
		pv.tip = pv.tool.tip
		pv.tool_end = _tool_or_none(tr)
	pv.seed = tr.hand_seed
	pv.keep = tr.keep
	pv.tv = _tv_of(pv.tool)
	pv.tv_end = _tv_of(pv.tool_end)
	pv.from_name = tr.loads_from
	var tv_hold := _tv_of(_tool_or_none(tr))
	for prog: Variant in pv.progs:
		if not (prog is Dictionary):
			pv.prog_views.append(null)
			continue
		var pg := ProgView.new()
		pg.prog = prog
		pg.keys = (prog as Dictionary)["keys"]
		pg.way_at = (prog as Dictionary).get("way_at", {})
		pg.pot = String((prog as Dictionary).get("pot", ""))
		pg.contact = _contact_for_v(tv_hold, String((prog as Dictionary).get("manner", ""))) if not tv_hold.none else ""
		pg.key = _held_key(prog, tr.ch, pg.contact)
		pv.prog_views.append(pg)
	return pv


## Entry [param k] of [param pe]'s plan [param plan] (of track [param tr]) as a frame reads it, kept with the entries.
func _entry_view(pe: PaintEntries, k: int, plan: Dictionary, tr: ActTrack) -> PlanView:
	var pv: PlanView = pe.views[k]
	if pv == null or not is_same(pv.plan, plan) or not is_same(pv.tr, tr) or pv.gen != _plan_gen:
		pv = _plan_view(plan, tr)
		pe.views[k] = pv
	return pv


## Where phase [param i] of plan view [param pv] leaves the tool: an element's end over the surface, over the pot, cup or towel a
## trip went to, or - before anything - where the first phase after the fetch begins.
func _end_in(pv: PlanView, T: float, i: int) -> Array:
	var tool := pv.tool_end
	if i <= 0:
		for k in range(1, pv.n):
			if pv.trips[k] == 1:
				return _lifted(_trip_hold_in(pv, k, T))
			if pv.has_prog[k] == 1:
				return _hold_of_v(_surface_hold_pv(pv, k, 0.0, T), pv.tv_end)
		return [Vector3.ZERO, Vector3.UP, 0.0, false]
	var j := mini(i, pv.n - 1)
	if pv.trips[j] == 1:
		# (...rolled as the tool was where it came from, as the trip itself kept it - a flat brush never turned back at its end)
		var came := _end_in(pv, T, i - 1)
		return _lifted(_trip_hold_in(pv, j, T, came), came, tool)
	if pv.kinds[j] == "move":
		return _hold_of_v(_surface_hold_pv(pv, j, 0.0, T), pv.tv_end)
	if pv.has_prog[j] == 1:
		return _hold_of_v(_surface_hold_pv(pv, j, pv.naturals[j], T), pv.tv_end)
	return _end_in(pv, T, i - 1)


## The node's place for a hold [param h] ([tip, axis], held its way) - turned from where it rests as [method pose] turns it.
func _node_at(h: Array, tool: PaintTool, x0: Transform3D) -> Transform3D:
	return _node_at_v(h, _tv_of(tool), x0)


## [method _node_at] of tool view [param tv].
static func _node_at_v(h: Array, tv: ToolView, x0: Transform3D) -> Transform3D:
	var c := tv.contact(_contact_of(h))
	var tip_l := c.tip
	var grip_l := c.grip
	var v0 := (x0.basis * (grip_l - tip_l)).normalized()
	var A: Vector3 = (h[1] as Vector3).normalized()
	var r := Basis(Quaternion(v0, A)) if v0.dot(A) > -0.999 else Basis(Vector3.RIGHT, PI)
	# A flat brush turned to its stroke: laying a fill, broadside across the way it goes; drawing a line, on its edge along it -
	# whichever way round it was at the key before, its way kept in sign along the program ([method _dirs_of]). Chosen against how
	# it would be held with no turn (its rest turned onto the handle's lean), the choice would flip as that lean swings from
	# stroke to stroke and roll the flat over half a turn between two keys.
	if tv.has_across and h.size() > 8 and (h[8] as Vector3).length_squared() > 0.5:
		var goes: Vector3 = h[8]
		var n_s: Vector3 = h[7]
		var want: Vector3 = n_s.cross(goes) if _contact_of(h) == "belly" else goes
		want -= A * want.dot(A)
		if want.length_squared() > 1e-8:
			want = want.normalized()
			var u0 := x0.basis * tv.across
			u0 = (u0 - v0 * u0.dot(v0)).normalized()
			var from := Basis(v0, u0, v0.cross(u0))
			var to := Basis(A, want, A.cross(want))
			r = to * from.inverse()
	return Transform3D(r, (h[0] as Vector3) - r * (x0 * tip_l)) * x0


## [param v] as a hold: a node's place ([method _held_at]) as the tip and axis of tool [param tool]'s own way of holding it.
static func _hold_of(v: Variant, tool: PaintTool) -> Array:
	if v is Array:
		return v
	var x: Transform3D = v
	var c := _contact(tool, "")
	return [x * (c["tip"] as Vector3), (x.basis * ((c["grip"] as Vector3) - (c["tip"] as Vector3))).normalized(), 0.0, false,
		TRIP_LIFT, ""]


## [method _hold_of] of tool view [param tv].
static func _hold_of_v(v: Variant, tv: ToolView) -> Array:
	if v is Array:
		return v
	var x: Transform3D = v
	var c := tv.contact("")
	return [x * c.tip, (x.basis * (c.grip - c.tip)).normalized(), 0.0, false, TRIP_LIFT, ""]


## Paint track [param tr]'s tool, or none (a puff of powder placed with no tool).
func _tool_or_none(tr: ActTrack) -> PaintTool:
	var ch := tr.ch
	return null if ch.is_empty() else tool_of(ch, tr)


## [method _way] of tool view [param tv].
static func _way_v(tv: ToolView, h: Array) -> String:
	var n := _contact_of(h)
	return n if not n.is_empty() else tv.contact_name


## The way hold [param h] holds tool [param tool], named: its own, or the tool's.
static func _way(tool: PaintTool, h: Array) -> String:
	var n := _contact_of(h)
	return n if not n.is_empty() or tool == null else tool.contact


## [method _trip_hold] of phase [param i] of plan view [param pv].
func _trip_hold_in(pv: PlanView, i: int, T: float, near: Array = []) -> Array:
	return _pot_hold_v(pv.kinds[i], pv.ph_from[i], pv.ph_paint[i], T, pv.tr, pv.tv_end, pv.ph_side[i], near)


## The hold over trip [param ph]'s pot, cup or towel - a load on the side its element's first dab is pressed with - coming from
## [param near].
func _trip_hold(ph: Dictionary, T: float, tr: ActTrack, near: Array = []) -> Array:
	return _pot_hold(String(ph["kind"]), String(ph.get("from", "")), String(ph.get("paint", "")), T, tr,
		String(ph.get("side", "")), near)


## The side a program's next dab after key [param k] of [param keys] is pressed with ([param at], its `way_at`: by its place - a
## program laid from the picture, [method _from_picture]), or "" - what a trip back to the pot loads.
static func _side_after(at: Dictionary, keys: Array, k: int) -> String:
	if at.is_empty():
		return ""
	for j in range(k + 1, keys.size()):
		var kk: Array = keys[j]
		if int(kk[5]) == 0 and float(kk[4]) > 0.0:
			var w := int(at.get(Vector2(float(kk[1]), float(kk[2])), 0))
			return String(WAYS[w]) if w > 0 else ""
	return ""


## A hold [param h] lifted clear over where it is (a trip's place, left upward - over its rim) - rolled as it was there, else as
## tool [param tool] was at [param near] ([method _way_from]).
func _lifted(h: Array, near: Array = [], tool: PaintTool = null) -> Array:
	var rise := float(h[4]) if h.size() > 4 else TRIP_LIFT
	# (...a hold that says its own way keeps it, turned end for end to the way it came from - a brush laid broadside, [method
	# _laid_hold])
	if _says_way(h):
		return _way_from([(h[0] as Vector3) + Vector3.UP * rise, h[1], 0.0, false, rise, _contact_of(h), NAN, Vector3.ZERO, h[8]],
			near if near.size() > 8 else h, tool) as Array
	return _way_from([(h[0] as Vector3) + Vector3.UP * rise, h[1], 0.0, false, rise, _contact_of(h)], h if h.size() > 8 else near,
		tool) as Array


## Hold [param h] rolled as tool [param tool] was at [param near] (`h[8]`, the table's space - [method _node_at]), so a flat brush
## on a trip to its pot, the water or the towel and back stays rolled as it was: its broadside as it lay at [param near], tilted
## with the handle as the hand turns it there, never twisted. With no tool, or none with a broadside, [param near]'s own way. Made
## as long as [method _skin_hold] makes one where it is shorter (6 none, 7 no normal); a Transform3D, or a hold [param near] gives
## no way to, as it was.
func _way_from(h: Variant, near: Array, tool: PaintTool = null) -> Variant:
	var tv := _tv_of(tool)
	if not (h is Array) or near.size() <= 8 or not (near[8] is Vector3) or (near[8] as Vector3).length_squared() < 0.5:
		return h
	var way: Vector3 = near[8]
	if tv.has_across and tv.has_x0 and (h as Array).size() > 1:
		var across := (_node_at_v(near, tv, tv.x0).basis * tv.across).normalized()
		var an := (near[1] as Vector3).normalized()
		var ah := ((h as Array)[1] as Vector3).normalized()
		way = Basis(Quaternion(an, ah)) * across if an.dot(ah) > -0.999 else across
	# (...laid on its belly there, broadside across the way it went, it stays broadside held by its tip: across that way - [method
	# _node_at])
	elif _contact_of(near) == "belly" and _contact_of(h as Array) != "belly" and near.size() > 7 and near[7] is Vector3 \
		and (near[7] as Vector3).length_squared() > 0.5:
		way = (near[7] as Vector3).cross(way)
	var out: Array = (h as Array).duplicate()
	while out.size() < 8:
		match out.size():
			4:
				out.append(TRIP_LIFT)
			5:
				out.append("")
			6:
				out.append(NAN)
			_:
				out.append(Vector3.ZERO)
	if out.size() == 8:
		out.append(way)
	elif _says_way(out):
		# (...a hold that says its own way keeps it - a brush laid broadside on its paint, [method _laid_hold] - turned end for
		# end to the nearer of the two, so a flat brush is never rolled more than a quarter turn to it)
		out[8] = (out[8] as Vector3) * (-1.0 if (out[8] as Vector3).dot(way) < 0.0 else 1.0)
	else:
		out[8] = way
	return out


## Where the tool is at [param tau] (seconds, a hand's own pace) into program [param prog] on skin [param si]: a hold (the table's
## space), or - turned in the hand, on a trip to its paint or from its face to its corner - its node's place. [param making]: the
## holds being found for it ([method _held_keys]), in place of its skin's.
func _surface_hold(si: int, prog: Dictionary, tau: float, T: float, tr: ActTrack, making: Dictionary = {}) -> Variant:
	var keys: Array = prog["keys"]
	if keys.is_empty():
		return [Vector3.ZERO, Vector3.UP, 0.0, true]
	var tv := _tv_of(_tool_or_none(tr))
	var contact := _contact_for_v(tv, String(prog.get("manner", ""))) if not tv.none else ""
	# How it is held at each key, clear of the surface ([method _held_keys]; none found, as a hand holds it)
	var kept: Dictionary = making if not making.is_empty() \
		else (skins[si].held as Dictionary).get(_held_key(prog, tr.ch, contact),
		{})
	return _surface_hold_at(si, keys, contact, HeldKeys.of(kept), tau, T, tv, tr, tr.loads_from,
		String(prog.get("pot", "")), tr.hand_seed, prog.get("way_at", {}))


## Phase [param i] of plan view [param pv] at [param tau] (seconds, a hand's own pace) into its program ([method
## _surface_hold]), at show time [param T].
func _surface_hold_pv(pv: PlanView, i: int, tau: float, T: float) -> Variant:
	var pg: ProgView = pv.prog_views[i]
	if pg.keys.is_empty():
		return [Vector3.ZERO, Vector3.UP, 0.0, true]
	if pv.held_changed(_held_gen):
		pv.keep_held(_held_gen, skins[pv.si].held)
	var kept: Dictionary = pv.held.get(pg.key, _no_kept)
	if pg.kept_changed(kept):
		pg.keep_kept(kept)
	return _surface_hold_at(pv.si, pg.keys, pg.contact, pg.kp, tau, T, pv.tv_end, pv.tr, pv.from_name, pg.pot, pv.seed,
		pg.way_at)


## [method _surface_hold] of a program's [param keys] (each place's side [param way_at]), held [param contact], kept clear as
## [param kp] says, by tool view [param tv] of track [param tr] (whose paint is from [param from_name], its program's pot [param
## pot], its hand [param seed]).
func _surface_hold_at(si: int, keys: Array, contact: String, kp: HeldKeys, tau: float, T: float, tv: ToolView, tr: ActTrack,
		from_name: String, pot_name: String, seed: int, way_at: Dictionary) -> Variant:
	var tool := tv.tool
	# the key it is past (they are in order of time)
	var lo := 0
	var hi := keys.size() - 1
	while lo < hi:
		var mid := (lo + hi + 1) >> 1
		if float((keys[mid] as Array)[0]) <= tau:
			lo = mid
		else:
			hi = mid - 1
	var k := lo
	var kb := mini(k + 1, keys.size() - 1)
	var a: Array = keys[k]
	var b: Array = keys[kb]
	var span := float(b[0]) - float(a[0])
	var s := clampf((tau - float(a[0])) / span, 0.0, 1.0) if span > 1e-5 else 1.0
	var at_a := int(a[5])
	var at_b := int(b[5])
	var held := kp.held
	var ways := kp.ways
	var ha := held[k] if k < held.size() else Vector4.ZERO
	var hb := held[kb] if kb < held.size() else Vector4.ZERO
	var ca: String = WAYS[ways[k]] if k < ways.size() and ways[k] > 0 else contact
	var cb: String = WAYS[ways[kb]] if kb < ways.size() and ways[kb] > 0 else contact
	var arcs := kp.arcs
	var arc := arcs[k] if k < arcs.size() and kb > k else 0.0
	if at_a == 3 or at_b == 3:
		# Aimed from a hand's length off (a spray): over what it sprays and up from it, pointed at it
		var xy3 := Vector2(float(a[1]), float(a[2])).lerp(Vector2(float(b[1]), float(b[2])), Hands.smooth(s))
		return _spray_hold(si, xy3, float(a[3]) * 0.001, lerpf(float(a[4]), float(b[4]), s), T)
	if at_a in [1, 2] and at_b in [1, 2]:
		# A trip inside the element: to its paint (1) or its stones' dish (2), and back to where it goes on
		# (...each end the way its stroke goes, so a flat brush leaves and comes back rolled as it was - [method _node_at])
		var trip_dirs := kp.dirs
		var near := _skin_hold_v(si, Vector2(float(a[1]), float(a[2])), float(a[3]), 0.0, T, tv, ca, ha, ha, 0.0,
			trip_dirs[k] if k < trip_dirs.size() else Vector2.ZERO)
		var next := _skin_hold_v(si, Vector2(float(b[1]), float(b[2])), float(b[3]), 0.0, T, tv, cb, hb, hb, 0.0,
			trip_dirs[kb] if kb < trip_dirs.size() else Vector2.ZERO)
		# ...to the paint it was loaded from: a track naming no `from` goes to the spot kept for none, not to the pot it began
		# from
		var trip_kind := "load" if at_a == 1 else "pick"
		var pot := _pot_hold_v(trip_kind, from_name, pot_name if at_a == 1 else "", T, tr, tv, _side_after(way_at, keys, k), near)
		# (...its way back to the work as large a share of the trip as its length needs - its program's trip is the painter's,
		# three and a half seconds wherever the pot stands - and its way out told how long it has, [method _trip])
		var trip_s := maxf(float(b[0]) - float(a[0]), 0.1)
		var back := clampf((pot[0] as Vector3).distance_to(next[0] as Vector3) / (TRIP_PACE * trip_s), 0.3, 0.5)
		var there := 1.0 - back
		if s < there:
			return _trip(near, pot, s / there, seed + k * 7919, "load", tool, trip_s * there)
		return _between_v(_lifted(pot, near, tool), next, (s - there) / back, seed, tv)
	# ...carried to a place further off, unpressed at both ends: up, over and down ([method _carried])
	var xa := Vector2(float(a[1]), float(a[2]))
	var xb := Vector2(float(b[1]), float(b[2]))
	if kb > k and float(a[4]) <= PRESSED and float(b[4]) <= PRESSED and xa.distance_to(xb) >= CARRY_FROM:
		var cdirs := kp.dirs
		var ea := _skin_hold_v(si, xa, float(a[3]), 0.0, T, tv, ca, ha, ha, 0.0, cdirs[k] if k < cdirs.size() else Vector2.ZERO)
		var eb := _skin_hold_v(si, xb, float(b[3]), 0.0, T, tv, cb, hb, hb, 0.0, cdirs[kb] if kb < cdirs.size() else Vector2.ZERO)
		var ce := Hands.smooth(s)
		var up := _carry_lift(si, xa, xb, ea[0], eb[0], ce, T)
		if ca == cb:
			return _carried(ea, eb, ce, up)
		# (...turned in the hand on its way from the one way of holding it to the other, as it goes)
		var ca_x := _node_at_v(ea, tv, tv.x0)
		var cb_x := _node_at_v(eb, tv, tv.x0)
		var c_turned := Basis(Quaternion(ca_x.basis.orthonormalized()).slerp(Quaternion(cb_x.basis.orthonormalized()),
			ce)).scaled(ca_x.basis.get_scale())
		return Transform3D(c_turned, ca_x.origin.lerp(cb_x.origin, ce) + up)
	# down and up are eased as a hand eases them; along a stroke it goes steadily
	var e := Hands.smooth(s) if float(a[4]) != float(b[4]) or float(a[3]) != float(b[3]) else s
	var xy := Vector2(float(a[1]), float(a[2])).lerp(Vector2(float(b[1]), float(b[2])), e if float(a[4]) != float(b[4]) else s)
	var lift := lerpf(float(a[3]), float(b[3]), e) + arc * 1000.0 * sin(PI * s)
	var press := lerpf(float(a[4]), float(b[4]), e)
	# ...going the way the stroke goes there ([method _held_keys]' `dirs`), for a flat brush turned to it ([method _node_at])
	var dirs := kp.dirs
	var dir := Vector2.ZERO
	if k < dirs.size() and kb < dirs.size():
		# (...never snapped over halfway between two keys: the ways are kept in sign along the program, a quarter turn apart at
		# most)
		dir = dirs[k].lerp(dirs[kb], s)
	if ca == cb:
		return _skin_hold_v(si, xy, lift, press, T, tv, ca, ha, hb, e, dir)
	# ...turned in the hand between two keys held two ways (its face, then its corner): from the one to the other where it is,
	# eased off the surface as it turns
	var x0 := tv.x0
	var na := _node_at_v(_skin_hold_v(si, xy, lift, 0.0, T, tv, ca, ha, ha, 0.0), tv, x0)
	var nb := _node_at_v(_skin_hold_v(si, xy, lift, 0.0, T, tv, cb, hb, hb, 0.0), tv, x0)
	var w := Hands.smooth(s)
	var turned := Basis(Quaternion(na.basis.orthonormalized()).slerp(Quaternion(nb.basis.orthonormalized()),
		w)).scaled(na.basis.get_scale())
	return Transform3D(turned, na.origin.lerp(nb.origin, w))


## The tool over (x, y) millimeters of skin [param si], lifted [param lift] millimeters, pressed [param press], held [param
## contact]: pointing as it is held clear at the keys either side ([param ha], [param hb] - each its axis in the holder's space
## and how far it must stand off, `e` of the way between), else as a hand holds it there ([method _held_axis]). A brush's hairs
## are pressed in along the surface; a sponge is pushed in along the way it points, and gives back to the surface ([method
## _tick_tool]).
func _skin_hold(si: int, xy: Vector2, lift: float, press: float, T: float, tool: PaintTool, contact: String, ha := Vector4.ZERO,
		hb := Vector4.ZERO, e := 0.0, dir := Vector2.ZERO) -> Array:
	return _skin_hold_v(si, xy, lift, press, T, _tv_of(tool), contact, ha, hb, e, dir)


## [method _skin_hold] of tool view [param tv].
func _skin_hold_v(si: int, xy: Vector2, lift: float, press: float, T: float, tv: ToolView, contact: String, ha := Vector4.ZERO,
		hb := Vector4.ZERO, e := 0.0, dir := Vector2.ZERO) -> Array:
	var on := at_mm(si, xy)
	var hw := holder_world(si, T)
	var p: Vector3 = hw * (on[0] as Vector3)
	var n: Vector3 = (hw.basis * (on[1] as Vector3)).normalized()
	var ca := Vector3(ha.x, ha.y, ha.z)
	var cb := Vector3(hb.x, hb.y, hb.z)
	var axis_l: Vector3
	var off := 0.0
	if ca.length_squared() > 0.5:
		var both := cb.length_squared() > 0.5
		axis_l = ca.slerp(cb, e) if both and ca.dot(cb) > -0.99 else ca
		off = lerpf(ha.w, hb.w if both else ha.w, e)
	else:
		axis_l = _held_axis_v(si, xy, on[1], tv, contact)
	var axis := (hw.basis * axis_l).normalized()
	var give := tv.contact(contact).give * press if not tv.none else 0.0
	var into := n * give if tv.kind != "sponge" else axis * give
	# (...and the way the surface faces there, after the floor a trip's hold has - [method _tick_tool] folds a brush's hairs along
	# it - and the way the stroke goes along it, the table's space: [param dir] millimeters across and down the skin's front)
	var goes := Vector3.ZERO
	if dir.length_squared() > 1e-6:
		var xf := _surface_view(si).xform
		var g := hw.basis * (xf.basis * Vector3(dir.x, -dir.y, 0.0))
		g -= n * g.dot(n)
		goes = g.normalized() if g.length_squared() > 1e-10 else Vector3.ZERO
	return [p + n * (TOUCH + lift * 0.001) + axis * off - into, axis, press, true, TRIP_LIFT, contact, NAN, n, goes]


## How far a tool carried over skin [param si] from (x, y) millimeters [param xa] to [param xb], its tip from [param ta] to
## [param tb], is up off the straight way between at [param e] (0-1, eased) of the way: an arc [constant CARRY_SHARE] of the way
## high, and over what the surface does under it by [constant CARRY_CLEAR].
func _carry_lift(si: int, xa: Vector2, xb: Vector2, ta: Vector3, tb: Vector3, e: float, T: float) -> Vector3:
	var hw := holder_world(si, T)
	var out_w: Vector3 = (hw.basis * ((skins[si].surface as Dictionary)["front"] as Vector3)).normalized()
	var high := clampf(ta.distance_to(tb) * CARRY_SHARE, CARRY_LEAST, CARRY_MOST)
	for fi in CARRY_LOOKS:
		var f := (float(fi) + 0.5) / float(CARRY_LOOKS)
		var under: Vector3 = hw * (at_mm(si, xa.lerp(xb, f))[0] as Vector3)
		high = maxf(high, ((under - ta.lerp(tb, f)).dot(out_w) + CARRY_CLEAR) / sin(PI * f))
	return out_w * high * sin(PI * e)


## A tool carried from hold [param ea] to [param eb] (one way of holding it, [method _skin_hold_v]), [param e] (0-1, eased) of the
## way, lifted [param up] ([method _carry_lift]): its tip along the straight way between and up, its lean turned evenly from the
## one end's to the other's - a hold in the air.
static func _carried(ea: Array, eb: Array, e: float, up: Vector3) -> Array:
	var aa: Vector3 = ea[1]
	var ab: Vector3 = eb[1]
	var axis := aa.slerp(ab, e) if aa.dot(ab) > -0.99 else (aa if e < 0.5 else ab)
	return [(ea[0] as Vector3).lerp(eb[0] as Vector3, e) + up, axis.normalized(), 0.0, false, TRIP_LIFT, ea[5]]


## How a hand holds tool [param tool] by [param contact] at (x, y) millimeters of skin [param si], whose surface faces [param n]
## there (the holder's space): a brush's handle out of the surface round it ([constant HELD_ROUND]), up along it and out to the
## side its work is on, whichever way it is drawn; a sponge's corner nearer upright ([constant CORNER_HELD]); a face flat on it.
func _held_axis(si: int, xy: Vector2, n: Vector3, tool: PaintTool, contact: String) -> Vector3:
	return _held_axis_v(si, xy, n, _tv_of(tool), contact)


## [method _held_axis] of tool view [param tv].
func _held_axis_v(si: int, xy: Vector2, n: Vector3, tv: ToolView, contact: String) -> Vector3:
	if contact == "face":
		# ...flat on what is under all of it, never on the one point it is over (under a nose, the surface faces down)
		var r := tv.mm * 0.6
		var sum := n.normalized()
		for k in 12:
			var ph := TAU * float(k) / 12.0
			sum += _normal_mm(si, xy + Vector2(cos(ph), sin(ph)) * r * (0.5 if k % 2 == 0 else 1.0))
		return sum.normalized()
	var sv := _surface_view(si)
	var frame := sv.frame
	var xf := sv.xform
	var right := (xf.basis * Vector3.RIGHT).normalized()
	var up := (xf.basis * Vector3.UP).normalized()
	var edge := HELD_SIDE_EDGE if tv.kind == "brush" else CORNER_SIDE_EDGE
	var side := clampf((xy.x - frame.x * 0.5) / maxf(frame.x * edge, 1e-3), -1.0, 1.0)
	if contact == "corner":
		return (n * CORNER_HELD.x + up * CORNER_HELD.y + right * side * CORNER_HELD.z).normalized()
	if TILTS.has(contact):
		# (...tipped a little, its hand leaning as little: that share of a corner's lean)
		var lean := tv.contact(contact).lean
		return (n * CORNER_HELD.x + (up * CORNER_HELD.y + right * side * CORNER_HELD.z) * lean).normalized()
	if tv.kind == "brush":
		var sum := n.normalized()
		for k in 12:
			var ph := TAU * float(k) / 12.0
			sum += _normal_mm(si, xy + Vector2(cos(ph), sin(ph)) * HELD_ROUND * (0.5 if k % 2 == 0 else 1.0))
		n = sum.normalized()
	if contact == "belly":
		return (n * HELD_LOW + up * HELD_UP + right * side * HELD_SIDE).normalized()
	return (n * HELD_OUT + up * HELD_UP + right * side * HELD_SIDE).normalized()


# --- held clear -----------------------------------------------------------------------------------------

## What stands over skin [param sd] seen from its front, found once: the highest surface of its whole thing (the surface and what
## holds it, a mask's board) every [constant CLEAR_CELL], [constant CLEAR_BEYOND] past its frame all round, in its part's own
## frame (meters along its front, -INF where nothing is; read across between cells, and over an edge the highest beside it -
## [method _sunk]): `{at: its first cell (the part's x, y), n: cells across and up, z, to_part: the table's space as the skin
## rests into its part's, top: the highest over each block of [constant CLEAR_BLOCK] cells and those beside it, bn: blocks across
## and up}`.
func _obstacles(sd: PaintSkin) -> Dictionary:
	var got: Dictionary = sd.clear
	if got.has("top"):
		return got
	var to_part := ((sd.rest_world as Transform3D) * (sd.xform as Transform3D)).affine_inverse()
	var faces := PackedVector3Array()
	for m: Variant in work.things[int(sd.ti)].meshes:
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		var xf := to_part * work._world_of(mi)
		for v in MeshFaces.of(mi.mesh):
			faces.append(xf * v)
	var box: AABB = sd.box
	var at := Vector2(box.position.x, box.position.y) - Vector2.ONE * CLEAR_BEYOND
	var n := Vector2i(ceili((box.size.x + CLEAR_BEYOND * 2.0) / CLEAR_CELL) + 1,
		ceili((box.size.y + CLEAR_BEYOND * 2.0) / CLEAR_CELL) + 1)
	var z := PackedFloat32Array()
	z.resize(n.x * n.y)
	z.fill(-INF)
	# (...and the surface itself, kept to read under a point where the cells are too coarse - [method _sunk_exact])
	var ray_mesh: TriangleMesh = null
	var ray_from := -INF
	if not faces.is_empty():
		var top := -INF
		for v in faces:
			top = maxf(top, v.z)
		var tm := Work._ray_mesh(faces)
		ray_mesh = tm
		ray_from = top + 0.01
		for j in n.y:
			_breathe()
			for i in n.x:
				var hit := Work._ray(tm, Vector3(at.x + float(i) * CLEAR_CELL, at.y + float(j) * CLEAR_CELL, top + 0.01),
					Vector3(0.0, 0.0, -1.0))
				if not hit.is_empty():
					z[j * n.x + i] = (hit["position"] as Vector3).z
	# ...and the highest of it over each block of cells and the cells beside it, for what stands well over it
	var bn := Vector2i(ceili(float(n.x) / CLEAR_BLOCK), ceili(float(n.y) / CLEAR_BLOCK))
	var top := PackedFloat32Array()
	top.resize(bn.x * bn.y)
	top.fill(-INF)
	for j in n.y:
		for i in n.x:
			var zk := z[j * n.x + i]
			if zk == -INF:
				continue
			for bj in range(maxi((j - 1) / CLEAR_BLOCK, 0), mini((j + 1) / CLEAR_BLOCK, bn.y - 1) + 1):
				for bi in range(maxi((i - 1) / CLEAR_BLOCK, 0), mini((i + 1) / CLEAR_BLOCK, bn.x - 1) + 1):
					top[bj * bn.x + bi] = maxf(top[bj * bn.x + bi], zk)
	var out := {"at": at, "n": n, "z": z, "to_part": to_part, "top": top, "bn": bn, "mesh": ray_mesh, "mesh_from": ray_from}
	sd.clear = out
	return out


## How deep tool [param tool], held [param contact] with its tip at [param p] pointing along [param a] (the table's space, the
## skin as it rests), stands in what stands over skin [param sd] ([method _obstacles] [param g]) past what that way of holding it
## lets it (meters; clear, none over 0) - its hairs bend, a sponge gives. Past [param stop], looked at no further.
func _sunk(sd: PaintSkin, g: Dictionary, tool: PaintTool, contact: String, p: Vector3, a: Vector3, stop := INF,
		press := 1.0) -> float:
	var c := _contact(tool, contact)
	var tip_l: Vector3 = c["tip"]
	var grip_l: Vector3 = c["grip"]
	var x0: Transform3D = tool.x0
	var v0 := (x0.basis * (grip_l - tip_l)).normalized()
	var r := Basis(Quaternion(v0, a)) if v0.dot(a) > -0.999 else Basis(Vector3.RIGHT, PI)
	return _sunk_node(sd, g, tool, contact, Transform3D(r, p - r * (x0 * tip_l)) * x0, press, stop)


## How deep tool [param tool], its node at [param x] (the table's space, the skin as it rests), stands in what stands over skin
## [param sd] ([method _obstacles] [param g]) past what holding it [param contact], pressed [param press], lets it ([method
## _sunk]).
func _sunk_node(sd: PaintSkin, g: Dictionary, tool: PaintTool, contact: String, x: Transform3D, press: float, stop := INF,
	margin := 0.0) -> float:
	var c := _contact(tool, contact)
	var tip_l: Vector3 = c["tip"]
	var grip_l: Vector3 = c["grip"]
	var M := (g["to_part"] as Transform3D) * x
	# ...as deep as it gives back: each point as far as it is squashed from the tool's middle (the whole of a pressed face, a
	# corner's tip most - [method _tick_tool]), and near its tip as far as its hairs bend and its surface is found no finer than
	# its cells - all but a brush's handle and ferrule, its first `stiff` points ([method tool_of]), which neither bend nor give
	var near := float(c["bend"]) + CLEAR_CELL
	var stiff := tool.stiff
	var give := float(c["give"]) * press
	var mid: Vector3 = tool.center
	var into := (tip_l - grip_l).normalized()
	var reach := float(c.get("reach", 0.01))
	# (what stands over it, read here inline: a few hundred points a way it is tried, dozens of ways a place)
	var at: Vector2 = g["at"]
	var n: Vector2i = g["n"]
	var Z: PackedFloat32Array = g["z"]
	var top: PackedFloat32Array = g["top"]
	var bn: Vector2i = g["bn"]
	var pts: PackedVector3Array = tool.points
	# (all of it placed at once; and a point over the highest of what is round it, never looked at closer)
	var qs: PackedVector3Array = M * pts
	var worst := -INF
	for idx in qs.size():
		var q := qs[idx]
		var fx := (q.x - at.x) / CLEAR_CELL
		var fy := (q.y - at.y) / CLEAR_CELL
		if fx < 0.0 or fy < 0.0 or fx > float(n.x - 1) or fy > float(n.y - 1):
			continue
		var i := mini(int(fx), n.x - 2)
		var j := mini(int(fy), n.y - 2)
		if q.z > top[(j / CLEAR_BLOCK) * bn.x + i / CLEAR_BLOCK] + margin:
			continue
		var s := pts[idx]
		var k := j * n.x + i
		var z00 := Z[k]
		var z10 := Z[k + 1]
		var z01 := Z[k + n.x]
		var z11 := Z[k + n.x + 1]
		var d := 0.0
		if z00 == -INF or z10 == -INF or z01 == -INF or z11 == -INF:
			d = maxf(maxf(z00, z10), maxf(z01, z11)) - q.z
			if is_inf(d):
				continue
		else:
			# ...across its slope: how far under its surface's own plane there
			var u := fx - float(i)
			var v := fy - float(j)
			var gx := lerpf(z10 - z00, z11 - z01, v) / CLEAR_CELL
			var gy := lerpf(z01 - z00, z11 - z10, u) / CLEAR_CELL
			d = (lerpf(lerpf(z00, z10, u), lerpf(z01, z11, u), v) - q.z) / minf(sqrt(1.0 + gx * gx + gy * gy), SLOPE_MOST)
		d += margin
		if idx >= stiff:
			d -= give * clampf((s - mid).dot(into) / reach, 0.0, 1.0) + maxf(near - s.distance_to(tip_l), 0.0)
		if d > worst:
			worst = d
			if worst > stop:
				return worst
	return worst


## How deep tool [param tool]'s node at [param x] stands in what stands over skin [param sd], as [method _sunk_node] measures it -
## but each of its handle's and ferrule's points within [constant EXACT_BAND] of its cell's surface read off the surface itself,
## straight down under it: between two cells a nose's ridge reads low, and across its slope shallower still. What a drawn pose is
## held to ([method _kept_out]).
func _sunk_exact(sd: PaintSkin, g: Dictionary, tool: PaintTool, contact: String, x: Transform3D, press: float,
	stop := INF) -> float:
	var worst := _sunk_node(sd, g, tool, contact, x, press, stop)
	var tm: Variant = g.get("mesh")
	if worst > stop or not (tm is TriangleMesh):
		return worst
	var pts: PackedVector3Array = (tool.stiff_dense if tool.has_stiff_dense else tool.points)
	var stiff := pts.size() if tool.has_stiff_dense else mini(tool.stiff, pts.size())
	var M := (g["to_part"] as Transform3D) * x
	var at: Vector2 = g["at"]
	var n: Vector2i = g["n"]
	var Z: PackedFloat32Array = g["z"]
	var from := float(g["mesh_from"])
	var top: PackedFloat32Array = g["top"]
	var bn: Vector2i = g["bn"]
	var balls := tool.stiff_balls
	var wide := M.basis.get_scale()
	var scale_most := maxf(wide.x, maxf(wide.y, wide.z))
	var idx := -1
	while idx + 1 < stiff:
		idx += 1
		if idx % BALL_OF == 0 and tool.has_stiff_dense:
			var ball := balls[idx / BALL_OF]
			var m := M * Vector3(ball.x, ball.y, ball.z)
			var r := ball.w * scale_most
			var under := -INF
			for bj in range(maxi(floori((m.y - r - at.y) / CLEAR_CELL / CLEAR_BLOCK), 0),
					mini(floori((m.y + r - at.y) / CLEAR_CELL / CLEAR_BLOCK), bn.y - 1) + 1):
				for bi in range(maxi(floori((m.x - r - at.x) / CLEAR_CELL / CLEAR_BLOCK), 0),
						mini(floori((m.x + r - at.x) / CLEAR_CELL / CLEAR_BLOCK), bn.x - 1) + 1):
					under = maxf(under, top[bj * bn.x + bi])
			if m.z - r > under + EXACT_BAND:
				idx += BALL_OF - 1
				continue
		var q := M * pts[idx]
		var fx := (q.x - at.x) / CLEAR_CELL
		var fy := (q.y - at.y) / CLEAR_CELL
		if fx < 0.0 or fy < 0.0 or fx > float(n.x - 1) or fy > float(n.y - 1):
			continue
		var k := mini(int(fy), n.y - 2) * n.x + mini(int(fx), n.x - 2)
		if q.z > maxf(maxf(Z[k], Z[k + 1]), maxf(Z[k + n.x], Z[k + n.x + 1])) + EXACT_BAND:
			continue
		var hit := Work._ray(tm, Vector3(q.x, q.y, from), Vector3(0.0, 0.0, -1.0))
		if hit.is_empty():
			continue
		var d := (hit["position"] as Vector3).z - q.z
		if d > worst:
			worst = d
			if worst > stop:
				return worst
	return worst


## The ways a tool is tried, held [param contact], nearest [param want] first: round each of [param about] (the surface's normal
## where it touches, and the way the whole surface faces - at a mask's rim the one faces sideways, and a hand comes from the
## other), itself and [constant CLEAR_ROUND] ways round it at each of [constant CLEAR_TILTS].
static func _ways_round(about: Array, want: Vector3, contact: String) -> Array:
	var out: Array = []
	for a: Variant in about:
		var n := (a as Vector3).normalized()
		var e1 := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
		var e2 := n.cross(e1).normalized()
		out.append([n.angle_to(want), n])
		for tilt: Variant in CLEAR_TILTS:
			var tr := deg_to_rad(float(tilt))
			for k in CLEAR_ROUND:
				var ph := TAU * float(k) / float(CLEAR_ROUND)
				var ax := (n * cos(tr) + (e1 * cos(ph) + e2 * sin(ph)) * sin(tr)).normalized()
				out.append([ax.angle_to(want), ax])
	out.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
	return out


## How tool [param tool] is held at (x, y) millimeters of skin [param si] by [param contact], its tip on the surface, its own
## surface in nothing: the way it points nearest how a hand holds it there ([method _held_axis]), each other way tried costing its
## turn ([constant CLEAR_TURN]) and how far it must stand off the surface, back along itself, to be clear ([method _sunk]) -
## `Vector4(axis (the holder's space), off (meters))`. Pressed in as far as it ever is at [param press] (a press put in where the
## first missed goes [constant PRESS_HARD] as deep, and is drawn kept out at that depth - [method _kept_out]).
func _cleared(si: int, xy: Vector2, tool: PaintTool, contact: String, press := 1.0) -> Vector4:
	var sd := skins[si]
	var g := _obstacles(sd)
	var on := at_mm(si, xy)
	var n_l: Vector3 = (on[1] as Vector3).normalized()
	var want := _held_axis(si, xy, n_l, tool, contact)
	if tool == null or tool.points.is_empty():
		return Vector4(want.x, want.y, want.z, 0.0)
	var hw: Transform3D = sd.rest_world
	var n := (hw.basis * n_l).normalized()
	var base: Vector3 = hw * (on[0] as Vector3) + n * TOUCH
	var give := float(_contact(tool, contact)["give"]) * press
	var sponge := tool.kind == "sponge"
	var sunk := func(ax_l: Vector3, off: float, stop: float) -> float:
		var ax := (hw.basis * ax_l).normalized()
		return _sunk(sd, g, tool, contact, base + ax * off - (ax if sponge else n) * give, ax, stop, press)
	if float(sunk.call(want, 0.0, 0.0)) <= 0.0:
		return Vector4(want.x, want.y, want.z, 0.0)
	var front: Vector3 = (sd.surface as Dictionary)["front"]
	var best := want
	var cost := INF
	for w: Variant in _ways_round([n_l, front] if n_l.angle_to(front) > deg_to_rad(CLEAR_TILTS[0]) else [n_l], want, contact):
		var turn := float((w as Array)[0]) * CLEAR_TURN
		# (the rest are turned further: none of them can cost less)
		if turn >= cost:
			break
		var ax: Vector3 = (w as Array)[1]
		var rate := maxf(ax.dot(front), 0.3)
		var d := float(sunk.call(ax, 0.0, (cost - turn) * rate))
		if turn + maxf(d, 0.0) / rate < cost:
			cost = turn + maxf(d, 0.0) / rate
			best = ax
	# ...stood off back along itself until it is clear - a brush no further than its hairs give: past that it would paint in the
	# air; its hairs bend against what it meets, as a painter's do
	var off := 0.0
	for it in 6:
		var d := float(sunk.call(best, off, INF))
		if d <= 0.0:
			break
		off += d / maxf(best.dot(front), 0.3) + 0.0003
	if tool.kind == "brush":
		off = minf(off, BRUSH_STAND_MOST)
	return Vector4(best.x, best.y, best.z, off)


## How far from (x, y) millimeters [param xy] of skin [param si] the nearest of what tool [param tool] touches is, held [param
## way] clear as [param held] says ([method _cleared]) and pressed [param press] there (millimeters; INF where it touches
## nothing).
func _press_miss(si: int, xy: Vector2, tool: PaintTool, way: String, held: Vector4, press: float) -> float:
	var near := INF
	for q in _touched(si, tool, _skin_hold(si, xy, 0.0, press, 0.0, tool, way, held, held, 0.0)):
		near = minf(near, q.distance_to(xy))
	return near


## Each key of program [param prog] on skin [param si] held clear ([method _cleared]) by tool [param tool] held [param contact],
## in order - a key where the one before it is, as that one; a spray's, none (it is held off the surface) - `{held: [Vector4 ...],
## ways: [1 where it is held by its corner instead], arcs: [how high it is lifted on its way to the next (meters, at the
## middle)]}`. A sponge spreading flat turns to its corner where its face would stand off the surface more than [constant
## FLAT_MOST] and its corner costs less.
func _held_keys(si: int, prog: Dictionary, tool: PaintTool, contact: String) -> Dictionary:
	var out := PackedVector4Array()
	var ways := PackedByteArray()
	var last_xy := Vector2.INF
	var last := Vector4.ZERO
	var last_way := 0
	var all_keys: Array = prog["keys"]
	for ki in all_keys.size():
		var kk: Array = all_keys[ki]
		_breathe()
		if int(kk[5]) == 3:
			out.append(Vector4.ZERO)
			ways.append(0)
			continue
		var xy := Vector2(float(kk[1]), float(kk[2]))
		if xy != last_xy:
			# (how hard it presses here: the keys at this place, its way down and up among them)
			var hard := 0.0
			var kj := ki
			while kj < all_keys.size() and Vector2(float((all_keys[kj] as Array)[1]), float((all_keys[kj] as Array)[2])) == xy:
				hard = maxf(hard, float((all_keys[kj] as Array)[4]))
				kj += 1
			var hard_press := hard > PRESS_HARD - 0.01
			# (...held clear as deep as it presses there: a hard press held as a light one is drawn lifted out of the face)
			var deep := hard if hard_press and tool.kind != "brush" else 1.0
			# (...held by the side it was laid with, where a program laid from the picture says - [method _from_picture])
			var chosen := int((prog.get("way_at", {}) as Dictionary).get(xy, 0))
			var mk := "%d|%s|%s|%s|%s|%d" % [si, xy, contact, tool.ch, hard_press, chosen]
			if tool.kind == "brush":
				# (a brush as a hand holds it there, its whole way then eased and raised clear as one movement, below: a way found
				# for each place by itself goes now this side of a nose and now that)
				last_way = chosen if chosen > 0 and tool.contacts.has(String(WAYS[chosen])) else 0
				var ax := _held_axis(si, xy, (at_mm(si, xy)[1] as Vector3).normalized(), tool,
					String(WAYS[last_way]) if last_way > 0 else contact)
				last = Vector4(ax.x, ax.y, ax.z, 0.0)
			elif _clear_memo.has(mk):
				last = (_clear_memo[mk] as Array)[0]
				last_way = (_clear_memo[mk] as Array)[1]
			elif chosen > 0 and tool.contacts.has(String(WAYS[chosen])):
				var sk := "%d|%s|%s|%s" % [si, tool.ch, String(WAYS[chosen]), xy]
				last = _side_held[sk] if _side_held.has(sk) and deep == 1.0 \
					else _cleared(si, xy, tool, String(WAYS[chosen]), deep)
				last_way = chosen
				# (...a face that would stand off a ridge - a nose - further than [constant FLAT_MOST] by its corner, where that
				# costs less, as a face held the tool's own way is below)
				if String(WAYS[chosen]) == "face" and last.w > FLAT_MOST \
					and tool.contacts.has("corner"):
					var by_corner := _cleared(si, xy, tool, "corner", deep)
					if _held_cost(si, xy, tool, "corner", by_corner) < _held_cost(si, xy, tool, "face", last):
						last = by_corner
						last_way = 1
				_clear_memo[mk] = [last, last_way]
			else:
				last = _cleared(si, xy, tool, contact, deep)
				last_way = 0
				if contact == "face" and (tool.kind == "sponge" or tool.flat) and last.w \
					> FLAT_MOST:
					var by_corner := _cleared(si, xy, tool, "corner", deep)
					if _held_cost(si, xy, tool, "corner", by_corner) < _held_cost(si, xy, tool, contact, last):
						last = by_corner
						last_way = 1
				# ...a press put in where the first missed, held the way that reaches it, looked at before it is laid ([method
				# _press_miss]): by its long end into the crease beside a nose, as a pencil is held; flat under a chin, where the
				# corner, come at from above, meets the chin up its slope and stands off its underside
				if hard_press and tool.kind != "brush":
					var own: String = WAYS[last_way] if last_way > 0 else contact
					var miss := _press_miss(si, xy, tool, own, last, hard)
					# (only where its own way misses it: a puff's face that touches where it is aimed covers more of a gap than
					# its corner)
					for w: Variant in (range(1, WAYS.size()) if miss > AIM_MET else []):
						var wn: String = WAYS[w]
						if wn == own or not tool.contacts.has(wn):
							continue
						var by_way := _cleared(si, xy, tool, wn, deep)
						var m := _press_miss(si, xy, tool, wn, by_way, hard)
						if m < miss - REACH_BETTER:
							miss = m
							last = by_way
							last_way = w
				_clear_memo[mk] = [last, last_way]
			last_xy = xy
		out.append(last)
		ways.append(last_way)
	if tool.kind == "brush":
		out = _raised(si, all_keys, _steadied(all_keys, out, ways), ways, tool, contact)
	# ...and lifted on its way from one to the next where it would go into the surface between them, as a hand lifts a tool
	# between presses: each stretch over the surface looked along ([constant ARC_STEP]) - a sponge's corner between two dabs
	# either side of a nose, turned from the one way to the other, would otherwise go into it
	var keys: Array = prog["keys"]
	var arcs := PackedFloat32Array()
	arcs.resize(keys.size())
	if tool == null:
		return {"held": out, "ways": ways, "arcs": arcs, "dirs": _dirs_of(prog["keys"])}
	var sd := skins[si]
	var g := _obstacles(sd)
	var front: Vector3 = (sd.surface as Dictionary)["front"]
	var making := {"held": out, "ways": ways, "arcs": PackedFloat32Array()}
	var tr := ActTrack.new()
	tr.ch = tool.ch
	var x0: Transform3D = tool.x0
	for k in range(keys.size() - 1):
		var a: Array = keys[k]
		var b: Array = keys[k + 1]
		_breathe()
		if int(a[5]) != 0 or int(b[5]) != 0 or float(b[0]) - float(a[0]) < 1e-5:
			continue
		# (along a stroke, pressed the whole way - a line, a sweep's row - every pose is on the surface: lifted there it would
		# paint in the air)
		if float(a[4]) > PRESSED and float(b[4]) > PRESSED:
			continue
		var xa := Vector2(float(a[1]), float(a[2]))
		var xb := Vector2(float(b[1]), float(b[2]))
		var turn := Vector3(out[k].x, out[k].y, out[k].z).angle_to(Vector3(out[k + 1].x, out[k + 1].y, out[k + 1].z))
		# (along a stroke, a step of a few millimeters and hardly turned: the keys either side are clear, and so is the way
		# between)
		if xa.distance_to(xb) < ARC_STEP and turn < deg_to_rad(ARC_TURN) and ways[k] == ways[k + 1]:
			continue
		var ak := "%d|%s|%s|%s|%s|%s|%s|%s|%s|%d|%d|%s" \
			% [si, xa, xb, a[3], b[3], a[4], b[4], out[k], out[k + 1], ways[k], ways[k + 1], tool.ch]
		if _arc_memo.has(ak):
			arcs[k] = float(_arc_memo[ak])
			continue
		var need := 0.0
		var looks := clampi(maxi(ceili(xa.distance_to(xb) / ARC_STEP), ceili(rad_to_deg(turn) / ARC_TURN)), 3, ARC_LOOKS)
		for fi in looks:
			var f := (float(fi) + 0.5) / float(looks)
			# (beside a key its own clearance holds it: the arc's lift there is next to nothing, and what it found divided by that
			# would lift a sweep far)
			if f < ARC_ENDS or f > 1.0 - ARC_ENDS:
				continue
			# ...posed as it will be, but for the lift this finds
			var v: Variant = _surface_hold(si, prog, lerpf(float(a[0]), float(b[0]), f), 0.0, tr, making)
			var x: Transform3D = v if v is Transform3D else _node_at(v as Array, tool, x0)
			var way := _way(tool, v as Array) if v is Array else contact
			var press := float((v as Array)[2]) if v is Array else 0.0
			# ...and clear of it by a little, as a hand gives what it goes past room (read near a nose's steep side, its depth is
			# a guess)
			var d := _sunk_node(sd, g, tool, way, x, press, INF, ARC_CLEAR * (1.0 - press))
			if d > 0.0:
				var n_l := (at_mm(si, xa.lerp(xb, f))[1] as Vector3).normalized()
				need = maxf(need, (d / maxf(n_l.dot(front), 0.3) + 0.0005) / sin(PI * f))
		arcs[k] = need
		_arc_memo[ak] = need
	return {"held": out, "ways": ways, "arcs": arcs, "dirs": _dirs_of(keys)}


## [param held] ([method _held_keys]) eased along program [param keys] ([constant STEADY]), each key as long as it is held.
static func _steadied(keys: Array, held: PackedVector4Array, ways: PackedByteArray) -> PackedVector4Array:
	var n := keys.size()
	var out := held.duplicate()
	var t := PackedFloat32Array()
	t.resize(n)
	for k in n:
		t[k] = float((keys[k] as Array)[0])
	var lo := 0
	for k in n:
		if held[k] == Vector4.ZERO:
			continue
		while t[k] - t[lo] > STEADY * 2.0:
			lo += 1
		var sum := Vector3.ZERO
		for j in range(lo, n):
			if t[j] - t[k] > STEADY * 2.0:
				break
			if held[j] == Vector4.ZERO or ways[j] != ways[k]:
				continue
			# (keys come thick along a line and thin along a row)
			var long := clampf((t[mini(j + 1, n - 1)] - t[maxi(j - 1, 0)]) * 0.5, 0.01, 0.5)
			sum += Vector3(held[j].x, held[j].y, held[j].z) * exp(-0.5 * pow((t[j] - t[k]) / STEADY, 2.0)) * long
		if sum.length_squared() > 1e-8:
			var to := sum.normalized()
			out[k] = Vector4(to.x, to.y, to.z, held[k].w)
	return out


## How deep a tool stands at each place and lean [method _raised] has looked at: a program gone back over keeps most of its
## places.
var _raise_memo := {}


## [param held] ([method _held_keys]) with the handle raised over what it would pass through ([constant RAISE_KEPT]), measured as
## a drawn pose is ([method _sunk_exact]): what [method _kept_out] would otherwise do to single frames, planned as one slow
## movement.
func _raised(si: int, keys: Array, held: PackedVector4Array, ways: PackedByteArray, tool: PaintTool,
		contact: String) -> PackedVector4Array:
	var n := keys.size()
	var sd := skins[si]
	if tool.points.is_empty() or not (sd.rest_world != null):
		return held
	var g := _obstacles(sd)
	var front := ((sd.xform as Transform3D).basis * Vector3.BACK).normalized()
	var to_rest: Transform3D = (sd.rest_world as Transform3D) * holder_world(si, 0.0).affine_inverse()
	var x0: Transform3D = tool.x0
	var t := PackedFloat32Array()
	var need := PackedFloat32Array()
	t.resize(n)
	need.resize(n)
	for k in n:
		t[k] = float((keys[k] as Array)[0])
	var most := 0.0
	# (the last place that asked for a raise, and how much: a place soon after it is raised as high whatever it needs, so it is
	# looked at only raised so)
	var last := -1
	for k in n:
		_breathe()
		var kk: Array = keys[k]
		if held[k] == Vector4.ZERO or int(kk[5]) != 0:
			continue
		var kept := need[last] if last >= 0 and t[k] - t[last] <= RAISE_KEPT else 0.0
		var way: String = WAYS[ways[k]] if ways[k] > 0 else contact
		var xy := Vector2(float(kk[1]), float(kk[2]))
		# ...at the key, and along the way to the next where that is far: lifted over from one stroke to another it passes what
		# neither end is under
		var kn: Array = keys[mini(k + 1, n - 1)]
		var xn := Vector2(float(kn[1]), float(kn[2]))
		var goes := k < n - 1 and int(kn[5]) == 0 and held[k + 1] != Vector4.ZERO and ways[k + 1] == ways[k]
		var looks := clampi(ceili(xy.distance_to(xn) / ARC_STEP), 1, ARC_LOOKS) if goes else 1
		for q in looks:
			var e := float(q) / float(looks)
			var press := lerpf(float(kk[4]), float(kn[4]), e)
			var lift := lerpf(float(kk[3]), float(kn[3]), e)
			var now_at := xy.lerp(xn, e)
			var v := held[k]
			if q > 0:
				var ax := Vector3(v.x, v.y, v.z).slerp(Vector3(held[k + 1].x, held[k + 1].y, held[k + 1].z), e)
				v = Vector4(ax.x, ax.y, ax.z, lerpf(v.w, held[k + 1].w, e))
			var sunk := func(a: float, stop: float) -> float:
				var u := _toward(v, front, a)
				var mk := [si, tool.ch, way, now_at, lift, press, u, stop]
				if not _raise_memo.has(mk):
					_raise_memo[mk] = _sunk_exact(sd, g, tool, way, to_rest
						* _node_at(_skin_hold(si, now_at, lift, press, 0.0, tool,
						way, u, u), tool, x0), press, stop)
				return _raise_memo[mk]
			if float(sunk.call(maxf(kept, need[k]), KEEP_OUT)) <= KEEP_OUT:
				continue
			var now := float(sunk.call(0.0, INF))
			if now <= KEEP_OUT:
				continue
			var lo := 0.0
			var hi := Vector3(v.x, v.y, v.z).angle_to(front)
			# (in a crease its hairs stand in both sides however it is held: raised as far as helps)
			var clear := maxf(KEEP_OUT, float(sunk.call(hi, INF)) + KEEP_OUT)
			if now <= clear:
				continue
			for it in KEEP_HALVINGS:
				var mid := (lo + hi) * 0.5
				if float(sunk.call(mid, clear)) <= clear:
					hi = mid
				else:
					lo = mid
			need[k] = maxf(need[k], hi + deg_to_rad(RAISE_MORE))
			last = k
			if q > 0:
				need[k + 1] = maxf(need[k + 1], need[k])
				last = k + 1
			most = maxf(most, need[k])
	if most <= 0.0:
		return held
	# As high as the highest place within RAISE_KEPT and its ease, then evened over the ease: never lower than a place needs
	var high := PackedFloat32Array()
	high.resize(n)
	for k in n:
		if need[k] <= 0.0:
			continue
		for step: int in [-1, 1]:
			var j := k
			while j >= 0 and j < n and absf(t[j] - t[k]) <= RAISE_KEPT + RAISE_EASE:
				high[j] = maxf(high[j], need[k])
				j += step
	var out := held.duplicate()
	for k in n:
		if held[k] == Vector4.ZERO:
			continue
		# (looked at evenly in time, never by key: keys come thick along a line and thin along a row)
		var sum := 0.0
		var all := 0.0
		var j := k
		while j > 0 and t[j] > t[k] - RAISE_EASE:
			j -= 1
		for q in range(1, 16):
			var at := float(q) / 8.0 - 1.0
			var tq := t[k] + at * RAISE_EASE
			while j < n - 1 and t[j + 1] <= tq:
				j += 1
			var w := 0.5 + 0.5 * cos(PI * at)
			sum += w * maxf(high[j], high[mini(j + 1, n - 1)])
			all += w
		if sum > 0.0:
			out[k] = _toward(held[k], front, sum / all)
	return out


## Held [param v] (its axis, and how far it stands off) with its axis turned [param a] (radians) toward [param front], at most
## onto it.
static func _toward(v: Vector4, front: Vector3, a: float) -> Vector4:
	var ax := Vector3(v.x, v.y, v.z)
	var far := ax.angle_to(front)
	if a <= 0.0 or far < 1e-4:
		return v
	var to := ax.slerp(front, minf(a / far, 1.0)).normalized()
	return Vector4(to.x, to.y, to.z, v.w)


## The way program [param keys]' tool goes at each key across the skin (millimeters, unit; none where it is never drawn along),
## which [method _node_at] turns a flat brush to (only a brush with an edge across reads it): the way its stroke goes ([method
## _pulls_of]), lifted the way it was last pressed and then the way it is next pressed, never the way it travels in the air, and
## kept in sign along the program so a stroke drawn back the way the last came does not roll it over half a turn between two keys.
static func _dirs_of(keys: Array) -> PackedVector2Array:
	var out := _pulls_of(keys)
	# ...where it stands still, the way it last went, else the way it goes next
	for k in range(1, out.size()):
		if out[k] == Vector2.ZERO:
			out[k] = out[k - 1]
	for k in range(out.size() - 2, -1, -1):
		if out[k] == Vector2.ZERO:
			out[k] = out[k + 1]
	# ...and kept in sign along it: never more than a quarter turn from the key before
	for k in range(1, out.size()):
		if out[k].dot(out[k - 1]) < 0.0:
			out[k] = -out[k]
	return out


## ...the way of a stretch of a stroke, never of one step of it: a traced line's keys a fraction of a millimeter apart wobble a
## few degrees, and each key's way would roll the brush with it. A key's way is its stroke's chord from [constant PULL_SPAN]
## millimeters behind it to as far ahead, a corner sharper than [constant PULL_CORNER] degrees still turned at; the brush stays
## turned as it was until the way is [constant PULL_HOLD] degrees from it, turned to it whole only where a stroke begins past it.
const PULL_SPAN := 5.0
const PULL_CORNER := 60.0
const PULL_HOLD := 20.0


## The way a brush is drawn at each key of [param keys] across the skin (millimeters, unit): pressed, the way its stroke goes
## there ([constant PULL_SPAN]; at a corner, between the two), held until it is [constant PULL_HOLD] off; lifted where it was last
## pressed, the way it went there - else the way it next goes, so it comes down already turned to its stroke. None for a dab,
## which goes nowhere.
static func _pulls_of(keys: Array) -> PackedVector2Array:
	var n := keys.size()
	var xy := PackedVector2Array()
	xy.resize(n)
	var pressed := PackedByteArray()
	pressed.resize(n)
	for k in n:
		var a: Array = keys[k]
		pressed[k] = 1 if float(a[4]) > PRESSED and int(a[5]) == 0 else 0
		xy[k] = Vector2(float(a[1]), float(a[2]))
	# The legs: each pressed run, cut where one step turns from the last sharper than PULL_CORNER - that key the end of the one
	# and the start of the next
	var legs: Array = []
	var corner := PackedByteArray()
	corner.resize(n)
	var cos_c := cos(deg_to_rad(PULL_CORNER))
	var k0 := 0
	while k0 < n:
		if pressed[k0] == 0:
			k0 += 1
			continue
		var leg := PackedInt32Array([k0])
		var came := Vector2.ZERO
		var k := k0 + 1
		while k < n and pressed[k] == 1:
			var d := xy[k] - xy[k - 1]
			if d.length() > 0.05:
				var u := d.normalized()
				if came != Vector2.ZERO and came.dot(u) < cos_c:
					corner[k - 1] = 1
					legs.append(leg)
					leg = PackedInt32Array([k - 1])
				came = u
			leg.append(k)
			k += 1
		legs.append(leg)
		k0 = k
	# ...each key's way, its leg's chord over PULL_SPAN either side (at a corner, the way in and the way out together)
	var raw := PackedVector2Array()
	raw.resize(n)
	var out_of := {}
	for leg: PackedInt32Array in legs:
		var m := leg.size()
		var s := PackedFloat32Array()
		s.resize(m)
		for j in range(1, m):
			s[j] = s[j - 1] + xy[leg[j]].distance_to(xy[leg[j - 1]])
		var jb := 0
		var ja := 0
		for j in m:
			var tb := maxf(s[j] - PULL_SPAN, 0.0)
			var ta := minf(s[j] + PULL_SPAN, s[m - 1])
			while jb < m - 1 and s[jb + 1] < tb:
				jb += 1
			while ja < m - 1 and s[ja + 1] < ta:
				ja += 1
			var pb := xy[leg[jb]].lerp(xy[leg[jb + 1]], (tb - s[jb]) / (s[jb + 1] - s[jb])) if jb < m - 1 and s[jb + 1] > s[jb] \
				else xy[leg[jb]]
			var pa := xy[leg[ja]].lerp(xy[leg[ja + 1]], (ta - s[ja]) / (s[ja + 1] - s[ja])) if ja < m - 1 and s[ja + 1] > s[ja] \
				else xy[leg[ja]]
			var w := (pa - pb).normalized() if pa.distance_to(pb) > 0.05 else Vector2.ZERO
			var kk := leg[j]
			if corner[kk] == 1:
				raw[kk] += w
				if j == 0:
					out_of[kk] = w
			else:
				raw[kk] = w
	for kk: Variant in out_of:
		raw[kk] = raw[kk].normalized() if raw[kk].length() > 0.1 else (out_of[kk] as Vector2)
	# ...and held: leaning as it did until the way is PULL_HOLD from it - along a stroke following it no nearer, where one begins
	# (or a corner turns it) turned to it whole
	var out := PackedVector2Array()
	out.resize(n)
	var hold := deg_to_rad(PULL_HOLD)
	var held := Vector2.ZERO
	for k in n:
		if pressed[k] == 0 or raw[k] == Vector2.ZERO:
			continue
		var w := raw[k]
		var ang := held.angle_to(w) if held != Vector2.ZERO else 0.0
		if held == Vector2.ZERO or corner[k] == 1 or (k > 0 and corner[k - 1] == 1):
			held = w
		elif absf(ang) > hold:
			held = w if k == 0 or pressed[k - 1] == 0 else w.rotated(-signf(ang) * hold)
		out[k] = held
	# ...and lifted: where it was last pressed, as it was there; elsewhere as it is when it is next pressed
	var last_k := -1
	for k in n:
		if pressed[k] == 1:
			last_k = k
			continue
		if last_k >= 0 and xy[k].distance_to(xy[last_k]) < 0.05:
			out[k] = out[last_k]
			continue
		var next_k := k + 1
		while next_k < n and pressed[next_k] == 0:
			next_k += 1
		out[k] = out[next_k] if next_k < n else (out[last_k] if last_k >= 0 else Vector2.ZERO)
	return out


## What holding tool [param tool] by [param contact] as [param v] ([method _cleared]) at (x, y) of skin [param si] costs: how far
## it stands off, and how far it is turned from how a hand holds it there ([constant CLEAR_TURN]).
func _held_cost(si: int, xy: Vector2, tool: PaintTool, contact: String, v: Vector4) -> float:
	var want := _held_axis(si, xy, (at_mm(si, xy)[1] as Vector3).normalized(), tool, contact)
	return v.w + Vector3(v.x, v.y, v.z).angle_to(want) * CLEAR_TURN


## A tool aimed at (x, y) millimeters of skin [param si] from [param off] meters away: out from the surface, to its right and a
## little up along it - in the picture, never between the surface and the lens - pointed at the place, its tip toward it.
func _spray_hold(si: int, xy: Vector2, off: float, press: float, T: float) -> Array:
	var on := at_mm(si, xy)
	var hw := holder_world(si, T)
	var p: Vector3 = hw * (on[0] as Vector3)
	var n: Vector3 = (hw.basis * (on[1] as Vector3)).normalized()
	var xf := _surface_view(si).xform
	var up := (hw.basis * (xf.basis * Vector3.UP)).normalized()
	var right := (hw.basis * (xf.basis * Vector3.RIGHT)).normalized()
	var away := (n * SPRAY_FROM.x + right * SPRAY_FROM.y + up * SPRAY_FROM.z).normalized()
	return [p + away * off, away, press, false]


## Over its paint (a load: its pot; a rinse: the water; a pick: the stones' dish), pressed in: `[tip, axis, 1, false, how far over
## it the tool comes in and leaves, the way it is held]` - a sponge by its corner (onto a towel, flat), its own surface inside the
## pot's mouth ([method _pot_clear]), lifted where it cannot be - a brush laid on what is under it, coming from [param near]
## ([method _laid_hold]).
func _pot_hold(kind: String, from: String, paint: String, T: float, tr: ActTrack, side := "", near: Array = []) -> Array:
	return _pot_hold_v(kind, from, paint, T, tr, _tv_of(_tool_or_none(tr)), side, near)


## [method _pot_hold] by tool view [param tv] (track [param tr]'s tool, or none).
func _pot_hold_v(kind: String, from: String, paint: String, T: float, tr: ActTrack, tv: ToolView, side := "",
		near: Array = []) -> Array:
	var name := (tr.rinse if kind == "rinse" else tr.dry) if kind in ["rinse", "dry"] else from
	var p := _source_of(kind, name, paint, T)
	var tool := tv.tool
	var contact := _contact_for_v(tv, "", kind) if not tv.none else ""
	# ...loaded on the side it dabs with: its face pressed onto the paint for the face's prints, a corner tapped for a corner's
	if kind == "load" and not side.is_empty() and tv.contacts.has(side):
		# (...a face tipped onto its corner presses its face beside the corner: loaded by its face)
		contact = "face" if TILTS.has(side) and tv.has_face else side
	var axis := Vector3.UP if contact == "face" else (Vector3.UP * 0.9 + Vector3.BACK * 0.35).normalized()
	# ...coming in over its rim: a cup's water lies well under it ([constant RIM_CLEAR])
	if name.is_empty() and kind == "load" and not paint.is_empty():
		var cr := _cream_near(paint)
		if cr != null and cr.ti >= 0:
			name = cr.name
	var rise := TRIP_LIFT
	var mouth: Work.Mouth = null
	if not name.is_empty() and not name.contains("."):
		mouth = work._mouth_at(name, T)
		if mouth != null:
			rise = maxf(rise, mouth.at.y + RIM_CLEAR - p.y)
	# ...a brush laid on its paint, the cup's floor or the towel, a share of its hairs on their side along it ([method
	# _laid_hold])
	if kind in ["load", "rinse", "dry"]:
		var laid := _laid_hold(kind, name, tv, contact, p, rise, null if kind == "dry" else mouth, T, near)
		if not laid.is_empty():
			return laid
	# ...and its body inside the mouth as it is drawn, never through the wall - pressed flat on its paint, a load ([method
	# _flat_lift])
	var floor_y := p.y - 0.001 if kind == "load" and not tv.none and _pressed_into_v(tv, contact) > 0.0 \
		and tv.kind != "brush" else NAN
	# ...or, a face too broad for the mouth, laid over it flat: resting on the rim either side, its middle pushed down into the
	# paint as it is pressed ([constant DRAPE_CLEAR], [method _drape_on]) - its hold's last, the mouth (`Vector4(x, rim, z, how
	# wide inside its wall)`)
	if kind == "load" and contact == "face" and not is_nan(floor_y) and mouth != null \
		and _wider_than_v(tv, contact, mouth.r - POT_WALL):
		var at := mouth.at
		return [Vector3(p.x, at.y + DRAPE_CLEAR, p.z), Vector3.UP, 1.0, false, TRIP_LIFT, contact, floor_y, Vector3.ZERO,
			Vector3.ZERO,
			Vector4(p.x, at.y, p.z, mouth.r - POT_WALL)]
	var lifted := 0.0
	if not tv.none and mouth != null and kind != "dry":
		var cl := _pot_clear(name, tool, contact, p, axis, mouth, floor_y)
		axis = cl.axis
		p += cl.off + Vector3.UP * cl.lift
		rise = maxf(rise - cl.lift, TRIP_LIFT)
		lifted = cl.lift
	# ...a brush on its paint or the towel, pressed onto it and kept on it ([method _lay_on_plane]): how high the surface is under
	# it - the paint's own, under where it goes in, not its pot's box - and which way it faces; none where it had to be lifted
	# clear of the pot's wall, which pressing it down would go through
	if tv.kind == "brush" and kind in ["load", "dry"] and lifted <= 0.0:
		var level := p.y if kind == "dry" \
			else (work._surface_under(name, p, T) if not name.is_empty() and not name.contains(".") else NAN)
		if not is_nan(level):
			return [p, axis, 1.0, false, rise, contact, level, Vector3.UP]
	return [p, axis, 1.0, false, rise, contact, floor_y]


## The brush of view [param tv] laid on its paint, the water cup's floor or the towel ([constant LAY_SHARE]): the hold for trip
## [param kind]
## to [param name], its straight tip over [param p] (where its paint is taken, [method _source_of]), coming in [param rise] over
## that, held [param contact] - pushed down until that share of its hairs lie along the surface, `[tip, axis, 1, false, how far
## over it the tool comes in and leaves, the way it is held, the surface's height, its normal, the way a flat brush lies
## broadside]`. Leaned the first of [constant LAY_LEANS] that keeps it inside [param mouth] (none: anywhere); none where nothing
## lies under it, nothing of that lean keeps inside, or its hairs hardly bend (a cotton tip's, [constant Bristles.KINDS]'
## `bends`). A flat brush coming from [param near] keeps the roll it had there ([method _way_from]) and is leaned across its
## broadside, so its flat lies on the surface.
func _laid_hold(kind: String, name: String, tv: ToolView, contact: String, p: Vector3, rise: float, mouth: Work.Mouth,
	T: float, near: Array = []) -> Array:
	if tv.kind != "brush" or not tv.has_hair or tv.bends < 0.5:
		return []
	var level := p.y if kind == "dry" \
		else (work._surface_under(name, p, T) if not name.is_empty() and not name.contains(".") else NAN)
	if is_nan(level):
		return []
	var rolled := tv.has_across and near.size() > 8 and near[8] is Vector3 and (near[8] as Vector3).length_squared() > 0.5
	# (found once for each pot and each way a flat brush comes rolled)
	var key := "laid|%s|%s|%s|%s|%.5f|%.5f|%.5f|%.5f|%s" % [kind, name, tv.ch, contact, p.x, p.y, p.z, level,
		(str(near[1]) + str(near[8]) + _contact_of(near)) if rolled else ""]
	if _pots.has(key):
		return (_pots[key] as Array).duplicate()
	# (out toward the side of the table it is on, a little toward the camera - and a flat brush broadside across that)
	var side := 1.0 if p.x >= _work_spot().x else -1.0
	var out_h := Vector3(LAY_OUT.x * side, 0.0, LAY_OUT.y).normalized()
	var across0 := Vector3.ZERO
	var an := Vector3.UP
	if rolled:
		across0 = (_node_at_v(near, tv, tv.x0).basis * tv.across).normalized()
		an = (near[1] as Vector3).normalized()
	var hl := tv.hair_len
	var found: Array = []
	for lean: Variant in LAY_LEANS:
		var a := deg_to_rad(float(lean))
		var lean_h := out_h
		var goes := Vector3.UP.cross(out_h).normalized()
		if rolled:
			# (...its broadside as the handle carries it there, [method _way_from] - leaned square across that, out of the work's
			# way)
			for _k in 3:
				var ah := (Vector3.UP * cos(a) + lean_h * sin(a)).normalized()
				goes = Basis(Quaternion(an, ah)) * across0 if an.dot(ah) > -0.999 else across0
				var flat := Vector3(goes.x, 0.0, goes.z)
				if flat.length() < 0.05:
					break
				var w := Vector3.UP.cross(flat).normalized()
				lean_h = w if w.dot(out_h) + 1e-3 * w.x * side >= 0.0 else -w
			var ah2 := (Vector3.UP * cos(a) + lean_h * sin(a)).normalized()
			goes = Basis(Quaternion(an, ah2)) * across0 if an.dot(ah2) > -0.999 else across0
		var h := [p, (Vector3.UP * cos(a) + lean_h * sin(a)).normalized(), 1.0, false, rise, contact, level, Vector3.UP, goes]
		var x := _node_at_v(h, tv, tv.x0)
		var d := (x.basis * tv.hair_axis).normalized()
		var down_by := (x * tv.hair_root).y - (level + LAY_CLEAR + Bristles.lay_over(-d.y, hl, LAY_SHARE))
		h[0] = p - Vector3.UP * down_by
		h[4] = rise + down_by
		if mouth == null or _laid_inside(h, tv, mouth):
			found = h
			break
	_pots[key] = found
	return found.duplicate()


## Whether the brush of view [param tv] held laid as [param h] ([method _laid_hold]) keeps inside [param mouth]: its own surface
## under the rim, and its hairs' tip laid out along its paint, inside the wall - with room to be worked round in it ([constant
## LOAD_SWIRL]) and drawn toward its handle as it comes up, half as far again ([method _load_swirl]).
func _laid_inside(h: Array, tv: ToolView, mouth: Work.Mouth) -> bool:
	var x := _node_at_v(h, tv, tv.x0)
	var at := mouth.at
	var r := mouth.r
	for s in tv.points:
		var q := x * (s as Vector3)
		if q.y < at.y and Vector2(q.x - at.x, q.z - at.z).length() > r - CLEAR_WALL - LOAD_SWIRL * 1.5:
			return false
	var on := _lay_on_plane_v(tv, h, Vector3.ZERO)
	var tip := x * _bent_tip_at(tv.hair_root, tv.hair_axis, tv.hair_len, x.basis.inverse() * (on[0] as Vector3), on[1] as Vector2)
	return Vector2(tip.x - at.x, tip.z - at.z).length() <= r - POT_WALL - LOAD_SWIRL


## The pots' ways tried across a mouth (shares of its room, [method _pot_clear]): its middle first - as far as a corner going in
## beside the wall, the end it is the corner of lying across the mouth.
const POT_OFFS := [0.0, 0.3, 0.55, 0.75, 0.9]
const POT_OFF_ROUND := 8
## ...and its wall kept off a tool drawn pressed flat on its paint this far: its outline is its own edges, sampled along them
## ([constant CLEAR_WALL] is a rigid tool's, its points [constant POINTS_EVERY] apart).
const POT_WALL := 0.002


## Whether tool [param tool], held upright by [param contact] (its grip straight over its tip), stands further than [param r]
## (meters) out from the line through its tip anywhere - a face too broad for a mouth that wide.
static func _wider_than_v(tv: ToolView, contact: String, r: float) -> bool:
	var c := tv.contact(contact)
	var tip_l := c.tip
	var up := (c.grip - tip_l).normalized()
	for q in tv.points:
		var rel := (q as Vector3) - tip_l
		if (rel - up * rel.dot(up)).length() > r:
			return true
	return false


## How tool [param tool] is held in a pot, held [param contact] with its tip at [param p] and pushed in its [method
## _pressed_into]: of every part of it under the rim of [param mouth] as it is drawn (what would go under the paint's surface
## [param floor_y] (none: NAN) pressed flat on it, [method _flat_lift]) none past its wall ([constant CLEAR_WALL]). The way
## nearest [param want] with its tip nearest the mouth's middle that is ([constant POT_OFFS] across it), else the least past,
## lifted until what is past is over the rim - found once ([member _pots]).
func _pot_clear(name: String, tool: PaintTool, contact: String, p: Vector3, want: Vector3, mouth: Work.Mouth,
	floor_y := NAN) -> PotClear:
	var tv := _tv_of(tool)
	var key := "%s|%s|%s|%.4f" % [name, tv.ch, contact, p.y]
	if _pots.has(key):
		return _pots[key]
	var c := _contact(tool, contact)
	var tip_l: Vector3 = c["tip"]
	var grip_l: Vector3 = c["grip"]
	var x0b: Basis = tv.x0.basis
	var v0 := (x0b * (grip_l - tip_l)).normalized()
	var at := mouth.at
	var flat := not is_nan(floor_y)
	var r := mouth.r - (POT_WALL if flat else CLEAR_WALL)
	var pts: PackedVector3Array = tv.points
	# (as far into its paint as it is ever pushed, [method _trip])
	var give := _pressed_into_v(tv, contact)
	# how far past the wall it stands, and how far under the rim what is past it is
	var past := func(ax: Vector3, off: Vector3, stop: float) -> Vector2:
		var B := (Basis(Quaternion(v0, ax)) if v0.dot(ax) > -0.999 else Basis(Vector3.RIGHT, PI)) * x0b
		var base := p + off - ax * give
		var deep := 0.0
		if flat:
			for s in pts:
				deep = maxf(deep, floor_y - (base + B * ((s as Vector3) - tip_l)).y)
		var worst := -INF
		var under := 0.0
		for s in pts:
			var q: Vector3 = base + B * ((s as Vector3) - tip_l)
			var lift := _flat_lift(q.y - floor_y, deep) if flat else 0.0
			if q.y + lift >= at.y:
				continue
			# (spread out as it is squeezed: at most that much further from the middle)
			var o := Vector2(q.x - at.x, q.z - at.z).length() + lift * FLAT_SPREAD - r
			if o > 0.0:
				under = maxf(under, at.y - q.y - lift)
			if o > worst:
				worst = o
				if worst > stop:
					break
		return Vector2(worst, under)
	var out := PotClear.new(want, Vector3.ZERO, 0.0)
	if not pts.is_empty() and (past.call(want, Vector3.ZERO, 0.0) as Vector2).x > 0.0:
		var ways := _ways_round([Vector3.UP], want, contact)
		var best := want
		var best_off := Vector3.ZERO
		var least := INF
		var found := false
		# (held as near upright as it can be, and moved across the mouth for it - a hand moves a sponge aside before it lays it
		# over)
		var offs: Array = []
		for share: Variant in POT_OFFS:
			for k in (1 if float(share) == 0.0 else POT_OFF_ROUND):
				var ph := TAU * float(k) / float(POT_OFF_ROUND)
				offs.append(Vector3(cos(ph), 0.0, sin(ph)) * float(share) * r)
		for w: Variant in ways:
			var ax: Vector3 = (w as Array)[1]
			for off: Variant in offs:
				var o: Vector2 = past.call(ax, off, least)
				if o.x <= 0.0:
					out = PotClear.new(ax, off, 0.0)
					found = true
					break
				if o.x < least:
					least = o.x
					best = ax
					best_off = off
			if found:
				break
		if not found:
			out = PotClear.new(best, best_off, (past.call(best, best_off, INF) as Vector2).y + RIM_CLEAR * 0.3)
	_pots[key] = out
	return out


## How far a point [param s] over the surface it is pressed onto (meters; under it, less than 0) is drawn lifted, the deepest of
## what it is part of [param deep] past it: what would go under the surface drawn on it, the [constant FLAT_BAND] over it giving -
## squeezed hardest nearest it, and as the foam was at the band's top. prop_common.gdshaderinc's `flat_on` draws it.
static func _flat_lift(s: float, deep: float) -> float:
	if deep <= 0.0 or s >= FLAT_BAND:
		return 0.0
	var u := clampf((s + deep) / (FLAT_BAND + deep), 0.0, 1.0)
	return FLAT_BAND * pow(u, (FLAT_BAND + deep) / FLAT_BAND) - s


## How high a bit of a pressed pad or sponge is drawn over the skin (meters; prop_common.gdshaderinc's `press_lands`, the same
## arithmetic), standing [param fs] over it as it is held (along the skin's depth; in it, under 0), [param zf] up from its face
## toward the hand, facing the hand [param back] (0 its face, 1 its back): its face sagged [param sag] into what hollow is near it
## and laid softly on whatever it would go into ([constant PRESS_SOFT]); its back kept [constant PRESS_THIN] of its depth over it.
## Never lower for standing higher, so nothing of it passes through the rest.
static func press_lands(fs: float, zf: float, back: float, sag: float) -> float:
	var g := fs - sag * (1.0 - back) * (1.0 - smoothstep(0.0, PRESS_REACH, fs))
	var h := PRESS_LIFT + PRESS_SOFT * log(1.0 + exp((g - PRESS_LIFT) / PRESS_SOFT)) if g - PRESS_LIFT < PRESS_SOFT * 20.0 else g
	return maxf(h, PRESS_THIN * zf * back)


## How tool [param tool] held [param h] is pressed onto a skin, its node's space into the skin's front's [param m]: `{tip, up}`
## (where its way of holding it meets the skin and the way up from it toward the hand, the front's space), `up_own` (that way, its
## node's) and `sag` (how far a pad's face sags into a hollow, pressed as it is - [constant PRESS_SAG] of what it gives). [method
## press_lands], [method _press_on].
func _press_of(tool: PaintTool, h: Array, m: Transform3D) -> PressHold:
	return _press_of_v(_tv_of(tool), h, m)


## [method _press_of] of tool view [param tv].
static func _press_of_v(tv: ToolView, h: Array, m: Transform3D) -> PressHold:
	var c := tv.contact(_contact_of(h))
	var tip_l := c.tip
	var up_own := (c.grip - tip_l).normalized()
	var out := PressHold.new()
	out.sag = c.give * float(h[2]) * PRESS_SAG if tv.flat else 0.0
	out.tip = m * tip_l
	out.up = (m.basis * up_own).normalized()
	out.up_own = up_own
	return out


## How low a pressed bit that touches is drawn ([method press_lands]): as low as a bit standing [constant TOUCH_BAND] over the
## skin is.
static func _press_touches() -> float:
	return press_lands(TOUCH_BAND, 0.0, 0.0, 0.0)


## Where bit [param q] of a pressed pad or sponge is drawn (the skin's front's space, as it is held), facing [param n_own] (its
## node's space), pressed as [param ps] says ([method _press_of]) onto what stands over the skin ([method _obstacles] [param g]):
## `Vector4(x, y, z, how high over the skin)` - as high over the skin there as [method press_lands] says, along its depth; its
## height NAN off the skin. prop_common.gdshaderinc, the same arithmetic.
static func _press_point(g: Dictionary, ps: PressHold, q: Vector3, n_own: Vector3) -> Vector4:
	var zs := _front_z(g, q)
	if zs == -INF:
		return Vector4(q.x, q.y, q.z, NAN)
	var fs := q.z - zs
	var zf := maxf((q - ps.tip).dot(ps.up), 0.0)
	var back := smoothstep(-0.2, 0.2, n_own.normalized().dot(ps.up_own))
	var hh := press_lands(fs, zf, back, ps.sag)
	if absf(hh - fs) <= 1e-6:
		return Vector4(q.x, q.y, q.z, fs)
	return Vector4(q.x, q.y, zs + hh, hh)


## The paint on the table nearest [param paint]'s color ([member _creams]) - of its powders alone, its creams alone ([param
## powder] 1, 0), or of either (-1) - or null.
func _cream_near(paint: String, powder := -1) -> Cream:
	var best := INF
	var got: Cream = null
	var want := Color.html(paint)
	for cr in _creams:
		if powder >= 0 and cr.powder != (powder == 1):
			continue
		var c := cr.color
		var dd := Vector3(c.r - want.r, c.g - want.g, c.b - want.b).length()
		if dd < best:
			best = dd
			got = cr
	return got


## The work's spot, where a thing is brought to be worked ([method Work.spot] `work`); the set's origin where no member names one.
func _work_spot() -> Vector3:
	var at: Variant = work.spot("work")
	return at if at != null else work.set_origin


## Where a tool takes its paint: [param from] named (a thing, "thing/part", or "thing.point") - its mouth, down to what is in
## it - or the paint on the table nearest [param paint]'s color, or - none - over the middle of the table near the work.
func _source_of(kind: String, from: String, paint: String, T: float) -> Vector3:
	if not from.is_empty():
		if from.contains("."):
			return work.place_of(from, _work_spot(), T)
		var mouth := work._mouth_at(from, T)
		if mouth != null:
			var at := mouth.at
			var y := work._surface_under(from.get_slice("/", 0), at, T)
			# ...a dry, or a thing with no inside (its "mouth" its top), at its surface: the millimeter over a vessel's floor
			# would hold every dry that far over the towel
			if not is_nan(y) and (kind == "dry" or (mouth.r <= 0.0101 and at.y - y < 0.002)):
				return Vector3(at.x, y, at.z)
			return Vector3(at.x, (y + 0.001) if not is_nan(y) and y < at.y else at.y - (0.02 if kind == "rinse" else 0.006), at.z)
		var ti := work._thing_named(from.get_slice("/", 0))
		if ti >= 0:
			return work.place_of(from.get_slice("/", 0) + ".top", _work_spot(), T)
	if not paint.is_empty():
		var cr := _cream_near(paint)
		if cr != null:
			return cr.at
	var spot := _work_spot()
	return spot + Vector3(0.12, 0.06, 0.05)


## How long a trip [param kind] takes tool [param tool] (seconds): a sponge's rinse and dry as a hand gives them ([method
## _sponge_trip]).
static func _trip_len(kind: String, tool: PaintTool) -> float:
	var sponge := tool != null and tool.kind == "sponge"
	match kind:
		"rinse":
			return SPONGE_RINSE if sponge else RINSE
		"dry":
			return SPONGE_DRY if sponge else DRY
	return LOAD


## A trip: from [param near] to [param pot], over [param s] of the way - there, then down into it and up: a load dips and turns
## once, a rinse swishes round twice, a dry presses onto the cloth and wipes across it - a sponge or a puff pushed into its paint
## and held there as it turns ([method _pressed_into]); a sponge rinsed and dried as a hand does it ([method _sponge_trip]). It
## ends lifted over the place. A hold, or - turned in the hand on the way - its node's place.
func _trip(near: Array, pot: Array, s: float, seed: int, kind: String, tool: PaintTool, secs := 0.0) -> Variant:
	var tv := _tv_of(tool)
	if tv.kind == "sponge" and kind in ["rinse", "dry"]:
		return _sponge_trip(near, pot, s, seed, kind, tool)
	if tv.kind == "brush" and _says_way(pot) and not is_nan(float(pot[6])):
		return _brush_laid(near, pot, s, seed, kind, tool, secs)
	if tv.kind == "brush" and kind == "load":
		return _brush_load(near, pot, s, seed, tool)
	var go := 0.4
	var rise := float(pot[4]) if pot.size() > 4 else TRIP_LIFT
	var over: Vector3 = (pot[0] as Vector3) + Vector3.UP * rise
	if s < go:
		# (...going the way its last stroke went, there and back - [method _way_from])
		return _way_from(_between(near, _way_from([over, pot[1], 0.0, false, rise, _contact_of(pot)], near, tool), s / go, seed,
			tool), near, tool)
	var w := (s - go) / (1.0 - go)
	var deep := _pressed_into_v(tv, _contact_of(pot)) if kind == "load" else 0.0
	# ...held down as it turns, where it takes up as much as it can
	var dip := clampf(sin(w * PI) * LOAD_HELD, 0.0, 1.0) if deep > 0.0 else sin(w * PI)
	# ...dabbed into it two or three times, eased between, never out of it
	var pumped := deep > 0.0 and tv.kind != "brush"
	var pumps := 2 + absi(hash([seed, "pumps"])) % 2
	var press := dip * lerpf(LOAD_EASE, 1.0, pow(sin(w * PI * float(pumps)), 2.0)) if pumped else dip
	var way := Vector3.ZERO
	match kind:
		"rinse":
			way = Vector3(cos(w * TAU * 2.0), 0.0, sin(w * TAU * 2.0)) * 0.004 * dip
		"dry":
			way = Vector3(lerpf(-WIPE, WIPE, Hands.smooth(w)), 0.0, 0.0)
		_:
			# (a brush turned once in its paint; what is pressed into it pumps, and never swirls into the pot's wall)
			way = Vector3(cos(w * TAU), 0.0, sin(w * TAU)) * 0.0025 * dip if not pumped else Vector3.ZERO
	var into := Vector3.ZERO
	# (...laid over a mouth too narrow for it, it rests on the rim and only bends - [method _pot_hold])
	var draped := pot.size() > 9 and (pot[9] as Vector4).w > 0.0
	if deep > 0.0 and not draped:
		into = (pot[1] as Vector3).normalized() * deep * press
	elif tv.kind == "sponge" and not draped:
		into = (pot[1] as Vector3).normalized() * tv.contact(_contact_of(pot)).give * dip
	# ...a brush dried pressed onto the towel, as far as its hairs give, as a sponge is - wiped across it, they trail and fold
	# along it ([method _lay_on_plane])
	var on_towel := tv.kind == "brush" and kind == "dry" and pot.size() > 7 and not is_nan(float(pot[6]))
	if on_towel:
		into = (pot[1] as Vector3).normalized() * tv.contact(_contact_of(pot)).give * dip
	# (and where its paint's surface is, which it is drawn pressed flat on - [method _tick_tool])
	var out := [(pot[0] as Vector3) + Vector3.UP * (rise * (1.0 - dip)) + way - into, pot[1], press, false, rise,
		_contact_of(pot),
		float(pot[6]) if pot.size() > 6 and (pumped or on_towel) else NAN]
	if on_towel:
		out.append(pot[7])
	if draped:
		# (...pressed only once it rests on the rim, never bent in the air on its way down)
		out[2] = press * smoothstep(0.85, 1.0, dip)
		out.append_array([Vector3.ZERO, Vector3.ZERO, pot[9]])
	return _way_from(out, near, tool)


## A brush worked into its paint: down onto it and pressed past its surface as far as its hairs give (at least [constant
## BRUSH_DIP]), swirled round [constant LOAD_TURNS] times out to [constant LOAD_SWIRL] and back to its middle, its hairs dragged
## through the paint ([method Bristles.target]), then drawn once across it as it comes up - from [param near] to [param pot] over
## [param s] of the way. A hold, or its node's place on the way there.
func _brush_load(near: Array, pot: Array, s: float, seed: int, tool: PaintTool) -> Variant:
	var tv := _tv_of(tool)
	var go := 0.35
	var rise := float(pot[4]) if pot.size() > 4 else TRIP_LIFT
	var at: Vector3 = pot[0]
	if s < go:
		return _way_from(_between(near,
			_way_from([at + Vector3.UP * rise, pot[1], 0.0, false, rise, _contact_of(pot)], near, tool), s / go, seed, tool),
			near, tool)
	var w := (s - go) / (1.0 - go)
	var down := Hands.smooth(clampf(w / 0.12, 0.0, 1.0)) * (1.0 - Hands.smooth(clampf((w - 0.88) / 0.12, 0.0, 1.0)))
	var way := _load_swirl(w, seed, Vector3(1.0 if hash([seed, "turn"]) % 2 == 0 else -1.0, 0.0, 0.0))
	# ...pressed onto its paint, not dipped through it: from the paint's own surface under where it goes in ([method _pot_hold]'s
	# `h[6]`), its tip pushed as far past it as its hairs give - as on a face - and its hairs kept on it, folded along it away
	# from the handle's lean ([method _lay_on_plane]). Dipped [constant BRUSH_DIP] from a millimeter over its pot's box, a 2 mm
	# point would go into the cream straight and nothing would bend.
	var axis_n := (pot[1] as Vector3).normalized()
	if pot.size() > 7 and not is_nan(float(pot[6])):
		var give := maxf(tv.contact(_contact_of(pot)).give, BRUSH_DIP)
		# (...as deep as along the handle, but straight down, so it is still swirled round the middle it went in at)
		var low := Vector3(at.x, float(pot[6]) - give * maxf(axis_n.y, 0.5), at.z)
		return _way_from([low.lerp(at + Vector3.UP * rise, 1.0 - down) + way, pot[1], down, false, rise, _contact_of(pot),
			float(pot[6]), pot[7]], near, tool)
	var into := axis_n * BRUSH_DIP * down
	return _way_from([at + Vector3.UP * rise * (1.0 - down) + way - into, pot[1], down, false, rise, _contact_of(pot), NAN], near,
		tool)


## The way a brush is worked round in its paint [param w] (0-1) of its time there ([method _brush_load]): swirled round [constant
## LOAD_TURNS] times out to [constant LOAD_SWIRL] and back to its middle, the way round [param seed]'s, then drawn once along
## [param across] as it comes up (meters, the table's space).
static func _load_swirl(w: float, seed: int, across: Vector3) -> Vector3:
	var spun := (1.0 if hash([seed, "turn"]) % 2 == 0 else -1.0)
	if w < 0.7:
		var u := clampf((w - 0.1) / 0.6, 0.0, 1.0)
		return Vector3(cos(u * TAU * LOAD_TURNS * spun), 0.0, sin(u * TAU * LOAD_TURNS * spun)) * LOAD_SWIRL * sin(u * PI)
	return across * LOAD_SWIRL * 1.5 * Hands.smooth(clampf((w - 0.7) / 0.25, 0.0, 1.0))


## A brush laid on its paint, the water cup's floor or the towel ([method _laid_hold]): from [param near] (a flat brush leaned
## across its broadside, the rest of a turn turned on the way, [method _roll_toward]) down onto it and pushed straight down until
## [constant LAY_SHARE] of its hairs lie along it on their side ([method _lay_on_plane]); held there, a load worked round in its
## paint ([method _load_swirl]) and drawn once toward its handle as it comes up, a rinse swished round twice on the cup's floor, a
## dry pulled across the towel toward its handle, its hairs trailing - over [param s] of the way. It ends lifted over the place. A
## hold, or its node's place.
func _brush_laid(near: Array, pot: Array, s: float, seed: int, kind: String, tool: PaintTool, secs := 0.0) -> Variant:
	var go := 0.35 if kind == "load" else 0.4
	var rise := float(pot[4])
	var at: Vector3 = pot[0]
	var to: Array = _way_from([at + Vector3.UP * rise, pot[1], 0.0, false, rise, _contact_of(pot), NAN, Vector3.ZERO, pot[8]],
		near, tool)
	# ...its way there as long as it takes a hand that the brush keeps up with, the trip [param secs] long: in a trip's fixed
	# share a brush going to a far towel would lag its hand and arrive too late for its hairs to be laid on it
	if secs > 0.0:
		go = clampf(_way_length(near[0], to[0], near[1], to[1], tool) / (TRIP_PACE * secs), go, TRIP_GO_MOST)
	if s < go:
		return _roll_toward(_between(near, to, s / go, seed, tool), near, to, Hands.smooth(s / go), tool)
	var w := (s - go) / (1.0 - go)
	var down := Hands.smooth(clampf(w / 0.12, 0.0, 1.0)) * (1.0 - Hands.smooth(clampf((w - 0.88) / 0.12, 0.0, 1.0)))
	# (toward its handle, along the surface)
	var back := Vector3((pot[1] as Vector3).x, 0.0, (pot[1] as Vector3).z).normalized()
	var way := Vector3.ZERO
	match kind:
		"dry":
			way = back * lerpf(-WIPE, WIPE, Hands.smooth(w)) * down
		"rinse":
			way = Vector3(cos(w * TAU * 2.0), 0.0, sin(w * TAU * 2.0)) * 0.004 * down
		_:
			way = _load_swirl(w, seed, back)
	return _way_from([at + Vector3.UP * rise * (1.0 - down) + way, pot[1], down, false, rise, _contact_of(pot), float(pot[6]),
		pot[7], pot[8]],
		near, tool)


## Hold [param h] on its way from [param near] to [param to], a hold that says its own way (a brush laid broadside on its paint,
## [method _laid_hold]): a flat brush rolled from as [method _way_from] carries it toward that way, [param k] (0-1) of the turn -
## turned in the hand as it goes, never all at once at the end. Anything else as [method _way_from] has it.
func _roll_toward(h: Variant, near: Array, to: Array, k: float, tool: PaintTool) -> Variant:
	var tv := _tv_of(tool)
	var out: Variant = _way_from(h, near, tool)
	if not (out is Array) or not tv.has_across or not _says_way(to):
		return out
	var o: Array = (out as Array).duplicate()
	var from_way := (_node_at_v(o, tv, tv.x0).basis * tv.across).normalized()
	var to_way := (to[8] as Vector3).normalized()
	while o.size() < 9:
		o.append([TRIP_LIFT, "", NAN, Vector3.ZERO, Vector3.ZERO][o.size() - 4])
	o[8] = from_way.slerp(to_way, k) if from_way.dot(to_way) > -0.999 else to_way
	return o


## Whether hold [param h] says its own way (`h[8]`, the broadside of a brush laid on its paint - [method _laid_hold]), which
## [method _way_from] keeps.
static func _says_way(h: Array) -> bool:
	return h.size() > 8 and h[8] is Vector3 and (h[8] as Vector3).length_squared() > 0.5


## A sponge rinsed and dried as a hand does it ([constant SPONGE_RINSE]), from [param near] to [param pot] over [param s] of the
## way. A rinse: down into the water, onto the cup's floor, and squeezed there [constant SOAKS] times as it soaks, its paint let
## go, then lifted out over the cup. A dry: [constant BLOTS] firm presses onto the towel, each
## held a while and on a fresh place, lifted a little between. Squeezed as hard as its hold's press says ([method _tick_tool]'s
## squash); it ends lifted over the place.
func _sponge_trip(near: Array, pot: Array, s: float, seed: int, kind: String, tool: PaintTool) -> Variant:
	var tv := _tv_of(tool)
	var rise := float(pot[4]) if pot.size() > 4 else TRIP_LIFT
	var contact := _contact_of(pot)
	var at: Vector3 = pot[0]
	var into_n := (pot[1] as Vector3).normalized()
	if s < SPONGE_GO:
		return _way_from(_between(near, _way_from([at + Vector3.UP * rise, pot[1], 0.0, false, rise, contact], near, tool), s
			/ SPONGE_GO, seed, tool), near, tool)
	var w := (s - SPONGE_GO) / (1.0 - SPONGE_GO)
	var press := 0.0
	var p := at
	if kind == "rinse":
		# (down into it, squeezed as it soaks, up over the cup)
		var down := Hands.smooth(clampf(w / 0.1, 0.0, 1.0)) * (1.0 - Hands.smooth(clampf((w - 0.85) / 0.1, 0.0, 1.0)))
		var soak := clampf((w - 0.1) / 0.7, 0.0, 1.0)
		press = down * lerpf(SOAK_EASE, SOAK_PRESS, pow(sin(soak * PI * float(SOAKS)), 2.0))
		# (...where it went down: squeezed on the floor it stays put, never carried round it)
		p = at + Vector3.UP * rise * (1.0 - down)
	else:
		# (blotted: down, held pressed, up a little and over to a fresh place - from over the towel and back over it)
		# (over to its place while lifted, then down and pressed - never slid along the towel pressed)
		var b := w * float(BLOTS)
		var k := mini(int(b), BLOTS - 1)
		var u := b - float(k)
		var held := clampf(sin(clampf((u - BLOT_OVER) / (1.0 - BLOT_OVER), 0.0, 1.0) * PI) * BLOT_HELD, 0.0, 1.0)
		var lift := BLOT_LIFT
		if (k == 0 and u < 0.5) or (k == BLOTS - 1 and u >= 0.5):
			lift = rise
		var step := float(k) - float(BLOTS - 1) * 0.5
		var x := step - (1.0 - Hands.smooth(clampf(u / BLOT_OVER, 0.0, 1.0))) if k > 0 else step
		var give := tv.contact(contact).give
		p = at + Vector3.RIGHT * x * BLOT_STEP + Vector3.UP * lift * (1.0 - held) - into_n * give * held
		# (...squashed only as far as it is pushed into the towel: in the air on its way down it keeps its shape)
		press = clampf((give * held - lift * (1.0 - held)) / maxf(give, 1e-4), 0.0, 1.0)
	# (...a blot drawn flat on the towel's top where it goes past it ([method _flat_on_pts]): resting on it, never squashed toward
	# its own middle over it)
	return _way_from([p, pot[1], press, false, rise, contact, NAN if kind == "rinse" else at.y], near, tool)


## How far tool [param tool], held [param contact], is pushed into its paint to take it up (meters): a sponge its [constant
## LOAD_PRESS], squashed against it, a pad (a puff) [constant LOAD_PRESS_PAD], a brush's hairs [constant BRUSH_DIP].
static func _pressed_into_v(tv: ToolView, contact: String) -> float:
	if tv.kind == "sponge":
		return LOAD_PRESS
	if tv.kind == "brush":
		return BRUSH_DIP
	if tv.flat and tv.contact(contact).has_tip:
		return LOAD_PRESS_PAD
	return 0.0


## [method _pressed_into_v] of tool [param tool].
static func _pressed_into(tool: PaintTool, contact: String) -> float:
	if tool == null:
		return 0.0
	if tool.kind == "sponge":
		return LOAD_PRESS
	if tool.kind == "brush":
		return BRUSH_DIP
	if tool.flat and _contact(tool, contact).get("tip") != null:
		return LOAD_PRESS_PAD
	return 0.0


## How far tool [param tool]'s body goes between a tip at [param pa] leaning [param la] and one at [param pb] leaning [param lb]
## (meters), as [method _between] takes it: the tip's way, up over what stands between and down again, and its handle swung from
## the one lean to the other. What a way is paced by.
func _way_length(pa: Vector3, pb: Vector3, la: Vector3, lb: Vector3, tool: PaintTool) -> float:
	var tv := _tv_of(tool)
	var reach := _reach_of_v(tv) if not tv.none else TOPS_BESIDE
	var dist := pa.distance_to(pb)
	var lift := maxf(clampf(dist * 0.25, 0.0, 0.06), _lift_over(pa, pb, 0, reach))
	var arm := _arm_of(tool)
	var swing := la.normalized().angle_to(lb.normalized()) * arm if la.length_squared() > 0.5 and lb.length_squared() > 0.5 \
		else 0.0
	return dist + 2.0 * lift + swing


## How far tool [param tool]'s body goes a radian it is turned about its tip (meters): twice its grip's way from its tip - a
## liner's 0.26 m, where the solver's own measure ([method RigidParts._span]: its middle's way and its turn times its radius) is
## 0.21. None without a tool.
func _arm_of(tool: PaintTool) -> float:
	var tv := _tv_of(tool)
	if tv.none:
		return 0.0
	var c0 := tv.contact("")
	return (c0.grip - c0.tip).length() * 2.0


## From hold [param a] to hold [param b], as a hand goes - lifted on its way between places apart, and over what stands between.
## From one way of holding tool [param tool] to another (a sponge's corner out of its paint, its face onto the surface) it is
## turned in the hand on the way: its node's place.
func _between(a: Array, b: Array, s: float, seed: int, tool: PaintTool) -> Variant:
	return _between_v(a, b, s, seed, _tv_of(tool))


## [method _between] of tool view [param tv].
func _between_v(a: Array, b: Array, s: float, seed: int, tv: ToolView) -> Variant:
	if not tv.none and _way_v(tv, a) != _way_v(tv, b):
		var x0 := tv.x0
		var na := _node_at_v(a, tv, x0)
		var nb := _node_at_v(b, tv, x0)
		var c: Vector3 = tv.center
		var ca := na * c
		var cb := nb * c
		var lift_c := maxf(clampf(ca.distance_to(cb) * 0.25, 0.0, 0.06), _lift_over(ca, cb, seed, _reach_of_v(tv)))
		var q := Hands.carried(ca, cb, Vector3.ZERO, Vector3.ZERO, lift_c, s, seed)
		var rb := Basis(Quaternion(na.basis.orthonormalized()).slerp(Quaternion(nb.basis.orthonormalized()), Hands.timing(s)))
		var basis := rb.scaled(na.basis.get_scale())
		return Transform3D(basis, q - basis * c)
	var pa: Vector3 = a[0]
	var pb: Vector3 = b[0]
	var reach := _reach_of_v(tv) if not tv.none else TOPS_BESIDE
	var lift := maxf(clampf(pa.distance_to(pb) * 0.25, 0.0, 0.06), _lift_over(pa, pb, seed, reach))
	var p := Hands.carried(pa, pb, Vector3.ZERO, Vector3.ZERO, lift, s, seed)
	var axis := (a[1] as Vector3).slerp((b[1] as Vector3).normalized(), Hands.timing(s)) \
		if (a[1] as Vector3).dot(b[1] as Vector3) > -0.99 else (b[1] as Vector3)
	return [p, axis, 0.0, false, TRIP_LIFT, _contact_of(b) if not _contact_of(b).is_empty() else _contact_of(a)]


# --- when everything happens --------------------------------------------------------------------------

## Each element's moments - laid, gone over, swept - its stones', the paint on each tool's tip, and the puffs a pat raises - from
## every paint act where the schedule has put it.
func spans(entries: Array) -> void:
	_dust = []
	_loads = {}
	var spans_of := {}            # "si|id" -> {span, blend, sweep}
	for s in skins:
		for st: Variant in s.stones:
			(st as Dictionary)["t"] = Vector2(INF, INF)
	for e: Dictionary in entries:
		var tr: ActTrack = e["track"]
		var t0 := float(e["t0"])
		var d := maxf(float(e["t1"]) - t0, 1e-3)
		var plan := _plan_entry(e, tr, d)
		var si := int(plan["si"])
		var ch := tr.ch
		if not _loads.has(ch):
			_loads[ch] = []
		for pd: Dictionary in plan["phases"]:
			var a := t0 + float(pd["a"])
			var b := t0 + float(pd["b"])
			match String(pd["kind"]):
				"load":
					(_loads[ch] as Array).append([lerpf(a, b, 0.5), String(pd["paint"])])
				"rinse":
					(_loads[ch] as Array).append([lerpf(a, b, 0.5), ""])
				"el":
					var key := "%d|%s" % [si, String(pd["el"])]
					if not spans_of.has(key):
						spans_of[key] = {}
					var role := String(pd["role"])
					var sp: Dictionary = spans_of[key]
					if not sp.has(role):
						sp[role] = Vector2(a, b)
					var prog: Dictionary = pd["prog"]
					var k := (b - a) / maxf(float(prog["natural"]), 1e-3)
					for pt: Variant in prog.get("pats", PackedFloat32Array()):
						if _dust.size() < 400:
							_dust.append({"t": a + float(pt) * k, "si": si, "prog": prog, "tau": float(pt), "look": "dust"})
					for mm: Variant in prog.get("mists", []):
						if _dust.size() < 400:
							_dust.append({"t": a + float((mm as Array)[0]) * k, "si": si, "prog": prog,
								"tau": float((mm as Array)[0]), "look": "mist"})
					# ...and each time it goes back to its paint for more, in the middle of it
					if role == "paint":
						var keys: Array = prog["keys"]
						for q in range(1, keys.size()):
							if int((keys[q] as Array)[5]) == 1 and int((keys[q - 1] as Array)[5]) == 1:
								var paint_of: String = String((_layers.get("%d|%s" % [si, String(pd["el"])],
									{}) as Dictionary).get("pot", element(si, String(pd["el"])).get("paint", "")))
								if not paint_of.is_empty():
									(_loads[ch] as Array).append([a + float((keys[q] as Array)[0]) * k, paint_of])
					var stones: Array = prog.get("stones", [])
					for j in stones.size():
						_stone_at(si, String(pd["el"]), j, stones[j] as Array, a, k, ch)
	for s_i in skins.size():
		var sd := skins[s_i]
		var order: Array = []
		for id: Variant in sd.items:
			var it: Dictionary = sd.items[id]
			var sp: Dictionary = spans_of.get("%d|%s" % [s_i, id], {})
			var span: Vector2 = sp.get("paint", Vector2(1e9, 1e9 + 1.0))
			it["span"] = span
			it["blend"] = sp.get("blend", Vector2(1e9, 1e9 + 1.0))
			it["sweep"] = sp.get("sweep", Vector2(1e9, 1e9 + 1.0))
			for m: Variant in it["mats"]:
				var mat := m as ShaderMaterial
				mat.set_shader_parameter("span", span)
				mat.set_shader_parameter("blend_span", it["blend"])
				mat.set_shader_parameter("sweep_span", it["sweep"])
			order.append([span.x, id])
		# What goes on later lies over what went on before
		order.sort()
		for k in order.size():
			var it: Dictionary = sd.items[order[k][1]]
			for sp: Variant in it["sprites"]:
				var spr := sp as Sprite2D
				if spr.get_parent() != null:
					spr.get_parent().move_child(spr, k)
	for ch: Variant in _loads:
		(_loads[ch] as Array).sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
	_canvas_version += 1
	_drawn_t = NAN


func _stone_at(si: int, el: String, j: int, st: Array, a: float, k: float, ch: String) -> void:
	for sd: Dictionary in skins[si].stones:
		if String(sd["el"]) == el and int(sd["k"]) == j and (sd["t"] as Vector2).x == INF:
			sd["t"] = Vector2(a + float(st[0]) * k, a + float(st[1]) * k)
			sd["tool"] = ch
			return


## The puffs of powder the work raises, as a cue's bursts are placed: `[{t, p}]`.
func dust(look := "dust") -> Array:
	var out: Array = []
	for d: Dictionary in _dust:
		if String(d.get("look", "dust")) != look:
			continue
		var h := _hold_of(_surface_hold(int(d["si"]), d["prog"], float(d["tau"]), float(d["t"]), ActTrack.new()), null)
		# ...thrown the way the tool points, at what it is sprayed on (a burst throws along its moment's up)
		var toward := -(h[1] as Vector3).normalized() if look == "mist" else Vector3.UP
		var side := toward.cross(Vector3.FORWARD if absf(toward.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
		out.append({"t": float(d["t"]), "p": h[0], "basis": Basis(side, toward, side.cross(toward).normalized())})
	return out


# --- drawn --------------------------------------------------------------------------------------------

## The paint at show time [param t] (its canvas draws every frame - two small 2D pictures: a frame that asked for one draw could
## be followed by another, in a render or a probe, before the first was ever drawn): what is laid shows where its tool has been,
## its stones where they are, each tool's hairs bent as they are pulled and pressed, its tip the color it was loaded with, a
## sponge given where it is pressed.
func tick(t: float, chan: Dictionary) -> void:
	var jumped := is_nan(_drawn_t) or absf(t - _drawn_t) > 0.25
	for sv in _skin_views_now():
		for it in sv.items:
			var live := it.live(t) or (not is_nan(_drawn_t) and it.live(_drawn_t))
			if jumped or live:
				for m in it.mats:
					m.set_shader_parameter("now", t)
		for st in sv.stones:
			_tick_stone(st, t)
	for ch: Variant in tools:
		_tick_tool(String(ch), t, chan)
	_drawn_t = t


## Each skin's canvas as a frame reads it, made again when a canvas is made or its spans placed.
func _skin_views_now() -> Array[SkinView]:
	if _canvas_seen != _canvas_version or _skin_views.size() != skins.size():
		_canvas_seen = _canvas_version
		_skin_views = []
		for s in skins:
			_skin_views.append(SkinView.of(s))
	return _skin_views


func _tick_stone(sv: StoneView, t: float) -> void:
	var mi := sv.node
	var when := sv.when
	if t < when.x or when.x == INF:
		mi.visible = false
		return
	mi.visible = true
	if t >= when.y:
		mi.transform = sv.seat
		return
	# ...carried at the tool's tip
	var ch := sv.tool
	var tool: PaintTool = tools.get(ch)
	if tool == null:
		mi.transform = sv.seat
		return
	var tv := _tool_view(ch, tool)
	var tip_w := work._world_of(tv.node) * tv.tip
	var holder := mi.get_parent() as Node3D
	mi.transform = Transform3D(Basis.IDENTITY, work._world_of(holder).affine_inverse() * tip_w)


## A tool's hairs, tip and give at show time [param t]: the entry of its channel that holds it now (or just let it go).
func _tick_tool(ch: String, t: float, chan: Dictionary) -> void:
	var tool: PaintTool = tools[ch]
	var tv := _tool_view(ch, tool)
	var pe := _paint_entries(ch, chan.get(ch, []))
	var e: Dictionary = {}
	var k_on := -1
	for k in pe.t0.size():
		if t >= pe.t0[k] and t <= pe.t1[k] + SETTLE:
			e = pe.entries[k]
			k_on = k
	# The paint on its tip: the last it took up, unless rinsed since
	var tip := Color(0, 0, 0, 0)
	var since := 0.0
	for ld: Variant in _loads.get(ch, []):
		if float(ld[0]) <= t:
			tip = Color.html(String(ld[1])) if not String(ld[1]).is_empty() else Color(0, 0, 0, 0)
			since = t - float(ld[0])
	# ...thinner as it is used, down to what never comes out of a brush until it is rinsed
	var load := lerpf(TIP_LEFT, TIP_FULL, exp(-since / TIP_LASTS)) if tip.a > 0.0 else 0.0
	for mat in tv.tufts:
		mat.set_shader_parameter("tip_paint", Color(tip.r, tip.g, tip.b, load))
	if e.is_empty():
		for mat in tv.tufts:
			mat.set_shader_parameter("bristle_bend", Vector3.ZERO)
			mat.set_shader_parameter("bristle_splay", 0.0)
			mat.set_shader_parameter("bristle_lay", Vector2.ZERO)
		for mat in tv.sponges:
			mat.set_shader_parameter("squash", Vector4.ZERO)
			mat.set_shader_parameter("squeeze", Vector4.ZERO)
			mat.set_shader_parameter("flat_by", Vector3.ZERO)
			mat.set_shader_parameter("press_cells", Vector4.ZERO)
			mat.set_shader_parameter("drape_at", Vector4.ZERO)
		return
	var tr: ActTrack = pe.tracks[k_on]
	var si := pe.skins[k_on]
	var t0 := pe.t0[k_on]
	var d := maxf(pe.t1[k_on] - t0, 1e-3)
	var pv := _entry_view(pe, k_on, _plan_in(pe, k_on, e, tr, d), tr)
	var from: Variant = e["from"]
	if pv.home_changed(from):
		pv.keep_home(from, _home_of(e, from))
	var hold := HoldAt.new()
	hold.pv = pv
	hold.tv = tv
	hold.t0 = t0
	hold.d = d
	hold.from = from
	hold.x0 = work._rest.get(ch, Transform3D.IDENTITY)
	hold.home = pv.home
	var node_w := work._world_of(tv.node)
	if not tv.tufts.is_empty():
		# (...the hairs' spring followed over its last steps, [method Bristles.response])
		var wts := Bristles.weights()
		var bend_sum := Vector3.ZERO
		var splay_sum := 0.0
		for k in wts.size():
			var got := _bristle_target(hold, t - float(k) * Bristles.SPRING_STEP)
			bend_sum += (got[0] as Vector3) * wts[k]
			splay_sum += float(got[1]) * wts[k]
		var bent: Array = [bend_sum, maxf(splay_sum, 0.0)]
		# ...bent no further than keeps its tip on the face it is pressed on ([method _bend_to_surface]) - and only while it is
		# pressed (a lifted brush's hold still says it is over the face); on its paint, the cup's floor or the towel, laid on that
		# as far as the brush as drawn reaches it, and straight where it does not ([method _lay_on_plane]: it either touches the
		# bottom, so the curves make sense, or does not, and its hairs stay straight in the water)
		var h_now := _hold_in(hold, t)
		var lay := Vector2.ZERO
		if bool(h_now[3]) and float(h_now[2]) > 0.0 and si >= 0:
			bent[0] = _bend_to_surface_v(si, tv, h_now, bent[0] as Vector3)
		elif not bool(h_now[3]) and float(h_now[2]) > 0.0 and h_now.size() > 7 and not is_nan(float(h_now[6])):
			var on := _lay_on_plane_v(tv, h_now, bent[0] as Vector3, node_w,
				((h_now[0] as Vector3) - (_hold_in(hold, t - TRAIL_LAG)[0] as Vector3)) / TRAIL_LAG)
			lay = on[1]
			bent[0] = on[0] if lay.y > 0.0 else Vector3.ZERO
		var inv := node_w.basis.inverse()
		for mat in tv.tufts:
			mat.set_shader_parameter("bristle_bend", inv * (bent[0] as Vector3))
			mat.set_shader_parameter("bristle_splay", float(bent[1]))
			mat.set_shader_parameter("bristle_lay", lay)
	# ...a sponge being rinsed is squeezed in the hand, its broad faces together ([method _squeeze_of])
	var rinsing := tv.is_sponge and _phase_kind_in(pv, clampf(t - t0, 0.0, d)) == "rinse"
	for n in tv.sponges.size():
		var mat2 := tv.sponges[n]
		var h := _hold_in(hold, t)
		mat2.set_shader_parameter("squeeze", _squeeze_box(tv.box, float(h[2])) if rinsing else Vector4.ZERO)
		mat2.set_shader_parameter("squeeze_reach", _squeeze_reach_box(tv.box))
		# ...laid over a pot's mouth too narrow for it, bent down into it as it is pressed ([method _drape_on])
		var drape: Vector4 = h[9] if h.size() > 9 and h[9] is Vector4 else Vector4.ZERO
		mat2.set_shader_parameter("drape_at", Vector4.ZERO)
		if drape.w > 0.0 and not rinsing:
			var dr := _drape_at(node_w, drape, float(h[6]) if h.size() > 6 else NAN, float(h[2]), tv.points)
			mat2.set_shader_parameter("press_cells", Vector4.ZERO)
			mat2.set_shader_parameter("squash", Vector4.ZERO)
			mat2.set_shader_parameter("squash_at", tv.center)
			mat2.set_shader_parameter("drape_on", dr.on)
			mat2.set_shader_parameter("drape_at", dr.at)
			mat2.set_shader_parameter("drape_by", dr.by)
			mat2.set_shader_parameter("flat_by", dr.flat_by)
			mat2.set_shader_parameter("flat_on", dr.flat_on)
			mat2.set_shader_parameter("flat_at", dr.flat_at)
			continue
		if rinsing:
			mat2.set_shader_parameter("press_cells", Vector4.ZERO)
			mat2.set_shader_parameter("squash", Vector4.ZERO)
			mat2.set_shader_parameter("squash_at", tv.center)
			mat2.set_shader_parameter("flat_by", Vector3.ZERO)
			continue
		# ...on a skin, taking its shape ([method _press_on]) - held over it, or turned in the hand between its face and its
		# corner; never at its paint, its water or its towel (a trip's hold)
		if si >= 0 and (bool(h[3]) or h.size() <= 6):
			_press_on(mat2, si, tv, h, tv.sponge_meshes[n])
			mat2.set_shader_parameter("squash", Vector4.ZERO)
			mat2.set_shader_parameter("squash_at", tv.center)
			mat2.set_shader_parameter("flat_by", Vector3.ZERO)
			continue
		mat2.set_shader_parameter("press_cells", Vector4.ZERO)
		var into := -(h[1] as Vector3).normalized()
		var dir_m := (node_w.basis.inverse() * into).normalized()
		# ...giving back to the surface what it was pushed into it ([method _skin_hold]): squashed from its middle that much at
		# its tip
		var way := tv.contact(_contact_of(h))
		# ...in its paint (a trip's hold, off the surface) pushed in deeper ([method _trip])
		var pushed := _pressed_into_v(tv, _contact_of(h)) if not bool(h[3]) else way.give
		var give := pushed * float(h[2]) / way.reach
		# ...pressed into its paint, drawn flat on its surface ([method _flat_lift]) - in its own space, as far as the deepest of
		# it went
		var floor_y := float(h[6]) if h.size() > 6 else NAN
		var flat := _flat_on_pts(node_w, floor_y, tv.points) if not is_nan(floor_y) else []
		mat2.set_shader_parameter("squash", Vector4(dir_m.x, dir_m.y, dir_m.z, minf(give, 0.5)) if flat.is_empty()
			else Vector4.ZERO)
		mat2.set_shader_parameter("squash_at", tv.center)
		mat2.set_shader_parameter("flat_by", Vector3.ZERO if flat.is_empty() else flat[1])
		if not flat.is_empty():
			mat2.set_shader_parameter("flat_on", flat[0])
			mat2.set_shader_parameter("flat_at", flat[2])


## Where a tool is held at show time [param tt] ([method _held_in]), as a hold ([method _hold_of]) - the entry's plan, the tool,
## when its act runs and where it begins, was built and is put back, as [HoldAt] has them.
func _hold_in(at: HoldAt, tt: float) -> Array:
	return _hold_of_v(_held_in(at.pv, clampf(tt - at.t0, 0.0, at.d), tt, at.from, at.x0, at.home), at.tv)


## What a brush's hairs are pulled toward at show time [param tt] ([method Bristles.target]): the way its tip goes and how hard
## it is pressed then, held as [param at] holds it.
func _bristle_target(at: HoldAt, tt: float) -> Array:
	var h0 := _hold_in(at, tt - 0.03)
	var h1 := _hold_in(at, tt + 0.03)
	var v := ((h1[0] as Vector3) - (h0[0] as Vector3)) / 0.06
	var press := (float(h0[2]) + float(h1[2])) * 0.5
	var axis: Vector3 = ((h0[1] as Vector3) + (h1[1] as Vector3)).normalized()
	# ...pressed, its tip goes along the surface away from where the handle leans over it ([method _skin_hold]'s normal)
	var n: Vector3 = h1[7] if h1.size() > 7 else Vector3.ZERO
	var ahead := -(axis - n * axis.dot(n)) if n.length_squared() > 0.5 else Vector3.ZERO
	return Bristles.target(v, press, at.tv.len, axis, ahead, at.tv.bends)


## Entry [param e] (the [param k]th of [param pe]) of track [param tr]'s plan for [param d] seconds ([method _plan_entry]), kept
## with the entries.
func _plan_in(pe: PaintEntries, k: int, e: Dictionary, tr: ActTrack, d: float) -> Dictionary:
	var got: Variant = pe.plans[k]
	if got != null and absf(pe.plan_d[k] - d) < 1e-4:
		return got
	var plan := _plan_entry(e, tr, d)
	pe.plan_d[k] = float(plan["d"])
	pe.plans[k] = plan
	return plan


## Tool [param tool] of channel [param ch] as a frame reads it, made again when the tool is another.
func _tool_view(ch: String, tool: PaintTool) -> ToolView:
	var tv: ToolView = _tool_views.get(ch)
	if tv == null or not is_same(tv.tool, tool):
		tv = ToolView.of(tool)
		_tool_views[ch] = tv
	return tv


## Channel [param ch]'s paint entries of [param list] as a frame reads them, made again when the list is another or has grown.
func _paint_entries(ch: String, list: Array) -> PaintEntries:
	var pe: PaintEntries = _paint_ents.get(ch)
	if pe == null or not is_same(pe.src, list) or pe.n != list.size():
		pe = PaintEntries.of(list)
		_paint_ents[ch] = pe
	return pe


## One coat of a paint, never two: of each design's fills over all of its surface, those in one pot are one application - the
## first, as thick as they all come to together (its own `opacity` made that, so a table prepared again finds the same), the rest
## taken out of the design; an act left nothing to lay takes nothing up ([method plan_of]).
func _one_coat() -> void:
	for si in skins.size():
		var sd := skins[si]
		var els: Array = (sd.design as Dictionary).get("elements", [])
		var first_of := {}
		var clear := {}
		var gone := {}
		for ed: Dictionary in els:
			var key := "%d|%s" % [si, String(ed["id"]).to_lower()]
			# (...never one the painter host laid: its own coat, as it laid it)
			if String(ed["kind"]) != "fill" or String(ed["d"]) != "all" or not _layers.has(key) or not _host_of(ed).is_empty():
				continue
			var lay: Dictionary = _layers[key]
			var pot := String(lay.get("pot", ed["paint"]))
			var o := clampf(float(ed["opacity"]) * float(lay.get("thick", 1.0)), 0.0, 1.0)
			if not first_of.has(pot):
				first_of[pot] = ed
				clear[pot] = 1.0 - o
			else:
				clear[pot] = float(clear[pot]) * (1.0 - o)
				gone[String(ed["id"]).to_lower()] = true
				_layers.erase(key)
		if gone.is_empty():
			continue
		for pot: Variant in first_of:
			var fd: Dictionary = first_of[pot]
			var lay: Dictionary = _layers["%d|%s" % [si, String(fd["id"]).to_lower()]]
			fd["opacity"] = clampf((1.0 - float(clear[pot])) / maxf(float(lay.get("thick", 1.0)), 1e-3), float(fd["opacity"]),
				1.0)
		(sd.design as Dictionary)["elements"] = els.filter(func(e: Dictionary) -> bool: return not gone.has(String(e["id"]).to_lower()))


## A tool's acts one after another: each paint track told what the same tool's acts either side of it leave it - one whose next
## act comes straight after and begins in the paint it ends with keeps it, uncleaned and never put down (`keep`), and that act
## begins holding it (`loaded`); one that ends rinsed leaves the next damp, wetted for nothing thin (`damp`). An act left
## nothing to do (its coat folded into another's by [method _one_coat]) is no act here: it does not stand as the tool's next act.
func _one_after_another() -> void:
	_plan_gen += 1
	var by_tool := {}
	var order := {}
	for a in _in_reading_order(work.acts):
		var idle := true
		for tr in a.tracks:
			idle = idle and _paints_nothing(tr)
		if not idle:
			order[a.name] = order.size()
		for t in a.tracks:
			if t.law != "paint" or t.ch.is_empty() or t.skin < 0:
				continue
			t.keep = false
			t.loaded = null
			t.damp = false
			t.act_name = a.name
			if _paints_nothing(t):
				continue
			if not by_tool.has(t.ch):
				by_tool[t.ch] = []
			(by_tool[t.ch] as Array).append(t)
	for ch: Variant in by_tool:
		var list: Array = by_tool[ch]
		for i in range(list.size() - 1):
			var t: ActTrack = list[i]
			var nxt: ActTrack = list[i + 1]
			var ends := _pots_laid(t)
			var begins := _pots_laid(nxt)
			# (...kept in hand only for the act that comes straight after - never held up through another tool's work between)
			var next_now := int(order.get(nxt.act_name, -9)) == int(order.get(t.act_name, -9)) + 1
			if next_now and not ends.is_empty() and not begins.is_empty() and ends[ends.size() - 1] == begins[0]:
				t.keep = true
				nxt.loaded = begins[0]
			elif not t.rinse.is_empty() and not ends.is_empty():
				nxt.damp = true


## Whether track [param tr] is a paint track with nothing of its design left to lay or go over (each element it names taken out -
## [method _one_coat]): its act takes nothing up and its tool stays where it rests.
func _paints_nothing(tr: ActTrack) -> bool:
	if tr.law != "paint" or tr.skin < 0:
		return false
	for id: Variant in tr.elements:
		if not element(tr.skin, String(id)).is_empty():
			return false
	return true


## The pots paint track [param tr] takes up, in the order its elements are laid ([method _pot_of]) - those it lays, never those it
## goes over.
func _pots_laid(tr: ActTrack) -> PackedStringArray:
	var out := PackedStringArray()
	var si := tr.skin
	for id: Variant in tr.elements:
		var lay: Dictionary = _layers.get("%d|%s" % [si, String(id).to_lower()], {})
		var ed := element(si, String(id))
		if lay.is_empty() or ed.is_empty() or lay.get("act") != tr.act_name \
			or String(ed["kind"]) in ["stones", "smear", "mist"]:
			continue
		var pot := String(lay.get("pot", ed["paint"]))
		if out.is_empty() or out[out.size() - 1] != pot:
			out.append(pot)
	return out


## The paint element [param el] is laid in by paint track [param tr]: the paint in the pot its act takes from (`from`), or the pot
## its design names (`plan.pot`), a cream or a powder, else the paint on the table nearest its color of its own kind (a powder's
## finish a powder, any other a cream; either where the table has none of it) - as "#rrggbb" - or its own where it takes none
## (stones, a mist) or the table has none.
func _pot_of(tr: ActTrack, el: Dictionary) -> String:
	var own := String(el.get("paint", ""))
	if String(el.get("kind", "")) in ["stones", "mist", "smear"] or _creams.is_empty() or own.is_empty():
		return own
	var powder := String(el.get("finish", "")) == "powder"
	var from := tr.loads_from
	# ...the pot the painter named: never the cream nearest its color, which may be another pot
	if from.is_empty() and el.get("plan") is Dictionary:
		from = String((el["plan"] as Dictionary).get("pot", ""))
	if not from.is_empty():
		var ti := work._thing_named(from.get_slice("/", 0).get_slice(".", 0))
		var got: Cream = null
		for cr in _creams:
			if cr.ti == ti and (got == null or cr.powder == powder):
				got = cr
		if got != null:
			return "#" + got.color.to_html(false)
	var near := _cream_near(own, 1 if powder else 0)
	if near == null:
		near = _cream_near(own)
	return "#" + near.color.to_html(false) if near != null else own


## How thick a pot's paint [param pot] is laid for an element designed [param paint] (0-1, times its opacity): as thin as brings
## it over a face [constant FACE_LIGHT] light to the design's lightness - a lighter plum a thinner plum - and whole where the
## design is as dark as its pot or darker.
static func _thickness(paint: Color, pot: Color) -> float:
	var lp := pot.get_luminance()
	var ld := paint.get_luminance()
	if ld <= lp + 0.02:
		return 1.0
	return clampf((FACE_LIGHT - ld) / maxf(FACE_LIGHT - lp, 0.05), THIN_LEAST, 1.0)


## The kind of phase of [param plan] ([method plan_of]) at [param tau] seconds into its act ("" between phases).
static func _phase_kind(plan: Dictionary, tau: float) -> String:
	for p: Variant in plan.get("phases", []):
		if tau >= float((p as Dictionary)["a"]) and tau <= float((p as Dictionary)["b"]):
			return String((p as Dictionary)["kind"])
	return ""


## [method _phase_kind] of plan view [param pv].
static func _phase_kind_in(pv: PlanView, tau: float) -> String:
	for k in pv.n:
		if tau >= pv.a[k] and tau <= pv.b[k]:
			return pv.kinds[k]
	return ""


## A sponge squeezed in the hand as hard as [param press] (0-1): across its broad faces - its box's thinnest way, in its own space
## - that much of [constant SQUEEZE_MOST] thinner, prop_common.gdshaderinc's `squeeze`. Squeezed on its wider edge, never
## lengthwise.
static func _squeeze_of(tool: PaintTool, press: float) -> Vector4:
	return _squeeze_box(tool.box if tool != null else AABB(), press)


## [method _squeeze_of] of a sponge whose box is [param box].
static func _squeeze_box(box: AABB, press: float) -> Vector4:
	var k := 0 if box.size.x <= box.size.y and box.size.x <= box.size.z else (1 if box.size.y <= box.size.z else 2)
	var across := Vector3.ZERO
	across[k] = 1.0
	return Vector4(across.x, across.y, across.z, clampf(press, 0.0, 1.0) * SQUEEZE_MOST)


## Where a finger and thumb pinch a sponge whose box is [param box]: how far from its middle the press reaches (its own space),
## a share of half its narrower broad side (prop_common.gdshaderinc's `squeeze_reach`).
static func _squeeze_reach_box(box: AABB) -> float:
	var k := 0 if box.size.x <= box.size.y and box.size.x <= box.size.z else (1 if box.size.y <= box.size.z else 2)
	var broad := INF
	for i in 3:
		if i != k:
			broad = minf(broad, box.size[i])
	return broad * 0.5 * SQUEEZE_REACH if broad < INF else 0.0


## What stands over skin [param sd] as a pressed pad takes its shape ([constant PRESS_CELL]), found once as the table is built, as
## [method _obstacles] finds its own - `{at, n, z, cell, tex}` (`tex` its heights as a picture, far under it where nothing is,
## prop_common.gdshaderinc's `press_z`) - or its obstacles', where it was not found.
func _press_field(sd: PaintSkin) -> Dictionary:
	var got: Dictionary = sd.press_field
	if not got.is_empty():
		return got
	var g := _obstacles(sd)
	var faces := PackedVector3Array()
	var to_part: Transform3D = g["to_part"]
	for m: Variant in work.things[int(sd.ti)].meshes:
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		var xf := to_part * work._world_of(mi)
		for v in MeshFaces.of(mi.mesh):
			faces.append(xf * v)
	var box: AABB = sd.box
	var at := Vector2(box.position.x, box.position.y) - Vector2.ONE * PRESS_BEYOND
	var n := Vector2i(ceili((box.size.x + PRESS_BEYOND * 2.0) / PRESS_CELL) + 1,
		ceili((box.size.y + PRESS_BEYOND * 2.0) / PRESS_CELL) + 1)
	var z := PackedFloat32Array()
	z.resize(n.x * n.y)
	z.fill(-INF)
	if not faces.is_empty():
		var top := -INF
		for v in faces:
			top = maxf(top, v.z)
		var tm := Work._ray_mesh(faces)
		for j in n.y:
			_breathe()
			for i in n.x:
				var hit := Work._ray(tm, Vector3(at.x + float(i) * PRESS_CELL, at.y + float(j) * PRESS_CELL, top + 0.01),
					Vector3(0.0, 0.0, -1.0))
				if not hit.is_empty():
					z[j * n.x + i] = (hit["position"] as Vector3).z
	var zs := z.duplicate()
	for i in zs.size():
		if zs[i] == -INF:
			zs[i] = -1.0
	var out := {"at": at, "n": n, "z": z, "cell": PRESS_CELL,
		"tex": ImageTexture.create_from_image(Image.create_from_data(n.x, n.y, false, Image.FORMAT_RF, zs.to_byte_array()))}
	sd.press_field = out
	return out


## A pad or a sponge's material [param mat] (on [param mesh]) told it is pressed onto skin [param si] held [param h]
## (prop_common.gdshaderinc's `press_`, [method press_lands]): what stands over the skin as a picture of its heights ([method
## _press_field]), this mesh as it is drawn now into the skin's front as it stands now and back, and how it is pressed ([method
## _press_of]).
func _press_on(mat: ShaderMaterial, si: int, tv: ToolView, h: Array, mesh: Node3D) -> void:
	var g := _press_view(si)
	var sv := _surface_view(si)
	var to_front := (work._world_of(sv.holder) * sv.xform).affine_inverse()
	var m_world := work._world_of(mesh)
	var node_to_front := to_front * work._world_of(tv.node)
	var ps := _press_of_v(tv, h, node_to_front)
	var to_mesh := m_world.affine_inverse() * work._world_of(tv.node)
	var at := g.at
	mat.set_shader_parameter("press_z", g.tex)
	mat.set_shader_parameter("press_cells", Vector4(at.x, at.y, PRESS_CELL, ps.sag))
	mat.set_shader_parameter("press_in", to_front * m_world)
	mat.set_shader_parameter("press_out", (to_front * m_world).affine_inverse())
	mat.set_shader_parameter("press_tip", ps.tip)
	mat.set_shader_parameter("press_up", ps.up)
	mat.set_shader_parameter("press_up_own", (to_mesh.basis * ps.up_own).normalized())


## Where vertex [param v] (facing [param n], its mesh's own space) of a pad or a sponge is drawn as its material [param mat] has
## it pressed onto skin [param si] ([method _press_on]; itself where it is not): prop_common.gdshaderinc's own arithmetic, for a
## test to judge what is drawn.
func pressed_drawn(mat: ShaderMaterial, si: int, v: Vector3, n: Vector3) -> Vector3:
	var cells: Variant = mat.get_shader_parameter("press_cells")
	if not cells is Vector4 or (cells as Vector4).z <= 0.0:
		return v
	var as_xf := func(x: Variant) -> Transform3D: return x if x is Transform3D else Transform3D(x as Projection)
	var p_in: Transform3D = as_xf.call(mat.get_shader_parameter("press_in"))
	var p_out: Transform3D = as_xf.call(mat.get_shader_parameter("press_out"))
	var ps := PressHold.new()
	ps.tip = mat.get_shader_parameter("press_tip")
	ps.up = mat.get_shader_parameter("press_up")
	ps.up_own = (mat.get_shader_parameter("press_up_own") as Vector3).normalized()
	ps.sag = (cells as Vector4).w
	var lands := _press_point(_press_field(skins[si]), ps, p_in * v, n)
	return v if is_nan(lands.w) else p_out * Vector3(lands.x, lands.y, lands.z)


## A tool whose own surface is [param pts] (its node's space), its node at [param node_w], pressed onto the level surface at
## [param floor_y] (the table's space): in its node's space, `[Vector4(the surface's normal toward it, how far along that the
## surface is), Vector3(how far the deepest of it went past it, the band over it that gives, how far it spreads - [constant
## FLAT_BAND], [constant FLAT_SPREAD]), the deepest of it]` - empty when none of it is past the surface.
## prop_common.gdshaderinc's `flat_on`, `flat_by` and `flat_at`.
static func _flat_on_pts(node_w: Transform3D, floor_y: float, pts: PackedVector3Array) -> Array:
	# a point's height over it is its node's `row` (the world's up, in the node's space) - scaled as the node is
	var row := Vector3(node_w.basis.x.y, node_w.basis.y.y, node_w.basis.z.y)
	var k := row.length()
	if k < 1e-6:
		return []
	var n := row / k
	var w := (floor_y - node_w.origin.y) / k
	var deep := 0.0
	var at := Vector3.ZERO
	for q in pts:
		var d := w - n.dot(q)
		if d > deep:
			deep = d
			at = q
	if deep <= 0.0:
		return []
	return [Vector4(n.x, n.y, n.z, w), Vector3(deep, FLAT_BAND / k, FLAT_SPREAD), at]


## Tool [param tool], its node at [param node_w], laid over a pot's mouth [param drape] (`Vector4(x, rim, z, how wide inside its
## wall)`, the table's space - [method _pot_hold]) and pressed [param press] (0-1) toward its paint's surface [param floor_y]: in
## its node's space, the way up and how high its face is (`on`), the mouth's middle and width (`at`), how far its face's middle
## goes down, its back further under the finger, how thick it is and how wide the finger presses (`by`) -
## prop_common.gdshaderinc's `drape_*` - and the paint's surface its middle is drawn flat on (`flat_on`, `flat_by`, `flat_at`, as
## [method _flat_on_pts]'s).
static func _drape_on(node_w: Transform3D, drape: Vector4, floor_y: float, press: float, tool: PaintTool) -> Dictionary:
	var dv := _drape_at(node_w, drape, floor_y, press, tool.points if tool != null else PackedVector3Array())
	return {"on": dv.on, "at": dv.at, "by": dv.by, "flat_on": dv.flat_on, "flat_by": dv.flat_by, "flat_at": dv.flat_at}


## [method _drape_on] of a tool's own surface [param pts] (its node's space), typed.
static func _drape_at(node_w: Transform3D, drape: Vector4, floor_y: float, press: float, pts: PackedVector3Array) -> DrapeView:
	var row := Vector3(node_w.basis.x.y, node_w.basis.y.y, node_w.basis.z.y)
	var k := maxf(row.length(), 1e-6)
	var n := row / k
	var lo := INF
	var hi := -INF
	for q in pts:
		lo = minf(lo, n.dot(q))
		hi = maxf(hi, n.dot(q))
	if lo == INF:
		lo = 0.0
		hi = 0.0
	var mid := node_w.affine_inverse() * Vector3(drape.x, drape.y, drape.z)
	var surface := floor_y if not is_nan(floor_y) else drape.y - DRAPE_CLEAR
	var down := (drape.y + DRAPE_CLEAR - surface + DRAPE_INTO) * clampf(press, 0.0, 1.0)
	var past := maxf(down - (drape.y + DRAPE_CLEAR - surface), 0.0)
	var face_mid := mid + n * (lo - n.dot(mid))
	var out := DrapeView.new()
	out.on = Vector4(n.x, n.y, n.z, lo)
	out.at = Vector4(mid.x, mid.y, mid.z, drape.w / k)
	out.by = Vector4(down / k, DRAPE_DENT * clampf(press, 0.0, 1.0) / k, maxf(hi - lo, 1e-4), DRAPE_FINGER)
	out.flat_on = Vector4(n.x, n.y, n.z, (surface - node_w.origin.y) / k)
	out.flat_at = face_mid
	if past > 0.0 and not is_nan(floor_y):
		out.flat_by = Vector3(past / k, FLAT_BAND / k, FLAT_SPREAD)
	return out


# --- telling the agents -------------------------------------------------------------------------------

## What can be painted and what paints, as the puppeteer reads it ([method Work.parts_report]).
func report() -> PackedStringArray:
	var out := PackedStringArray()
	for si in skins.size():
		var sd := skins[si]
		var nm := String(sd.name) + ("/" + String(sd.part) if not String(sd.part).is_empty() else "")
		var els: Array = (sd.design as Dictionary).get("elements", [])
		if els.is_empty():
			out.append(Rules.say(WORDS + "surface_bare", {"name": nm, "across": roundi((sd.frame as Vector2).x),
				"down": roundi((sd.frame as Vector2).y)}))
			continue
		out.append(Rules.say(WORDS + "surface", {"name": nm, "n": els.size()}))
		for ed: Dictionary in els:
			var r := Skins.bounds(ed, sd.frame)
			var line := Rules.say(WORDS + "element", {"id": ed["id"], "stage": String(ed["stage"]), "kind": ed["kind"],
				"paint": ed["paint"], "finish": ed["finish"], "w": roundi(r.size.x), "h": roundi(r.size.y)})
			for m: Variant in ["brush", "sponge", "tool"]:
				var manner := Skins.manner_of(ed, m)
				var made := _made_for(si, ed, manner, SAID_BRUSH if m == "brush"
					else (Skins.width_for(m, 24.0, manner) if m == "sponge" else 20.0))
				# (...a manner of its own - a line, a dab, a stone placed - is said by its name, and no other tool lays it)
				var own := manner in ["line", "dab", "place"]
				line += Rules.say(WORDS + "element_tool", {"secs": roundi(float((made.program as Dictionary)["natural"])),
					"tool": manner if own else Rules.say(WORDS + "tool_" + String(m), {"mm": roundi(SAID_BRUSH)})})
				if own:
					break
			out.append(line)
	for ti in work.things.size():
		for w: Variant in work.things[ti].works:
			var wk := work.works[int(w)]
			if String(wk.kind) != "free":
				continue
			var tufted := false
			for mi in (wk.node as Node).find_children("*", "MeshInstance3D", true, false):
				var mat := (mi as MeshInstance3D).material_override as ShaderMaterial
				if mat != null and mat.has_meta("tuft"):
					var tf: Dictionary = mat.get_meta("tuft")
					out.append(Rules.say(WORDS + "brush", {"part": work._part_label(int(w)), "kind": String(tf["kind"]),
						"mm": "%.0f" % float(tf["mm"])}))
					tufted = true
					break
			if tufted:
				continue
	return out


## What an act paints, as `act` answers ([method Work.check]): each element, how long it takes at this act's pace, and
## what of each design is left unpainted by every act there is.
func said(act: Act, t0: float, t1: float) -> PackedStringArray:
	var out := PackedStringArray()
	for t in act.tracks:
		if t.law != "paint":
			continue
		var plan := plan_of(t, t1 - t0)
		var bits := PackedStringArray()
		for pd: Dictionary in plan["phases"]:
			if String(pd["kind"]) == "el":
				var done := Rules.say(WORDS + "done_" + String(pd["role"]))
				bits.append(Rules.say(WORDS + "said_element", {"id": pd["el"], "done": done,
					"secs": "%.0f" % (float(pd["b"]) - float(pd["a"]))}))
		var natural := float(plan["natural"])
		out.append(Rules.say(WORDS + "said", {"elements": ", ".join(bits), "natural": "%.0f" % natural,
			"hurried": "%.0f" % (t1 - t0) if t1 - t0 < natural * 0.95 else ""}))
	return out


## Whether anything here raises [param look]: "dust" - a powder laid or swept, or anything patted on; "mist" - anything sprayed.
func raises(look := "dust") -> bool:
	for k: Variant in _layers:
		var si := int(String(k).get_slice("|", 0))
		var ed := element(si, String(k).get_slice("|", 1))
		var manner := String((_layers[k] as Dictionary)["manner"])
		if look == "mist" and manner == "spray":
			return true
		if look == "dust" and (manner == "pat" or String(ed.get("finish", "")) == "powder"):
			return true
	return false


## What no act lays, of every design on the table.
func unpainted() -> PackedStringArray:
	var out := PackedStringArray()
	for si in skins.size():
		for e: Variant in (skins[si].design as Dictionary).get("elements", []):
			if not _layers.has("%d|%s" % [si, String((e as Dictionary)["id"]).to_lower()]):
				out.append(String((e as Dictionary)["id"]))
	return out


## Whether act [param a] paints ([WorkPaint]).
static func _paints(a: Act) -> bool:
	for t in a.tracks:
		if t.law == "paint":
			return true
	return false


## How much water cloud track [param tr] ([method _cloud_of]) clouds, milliliters: its vessel's as the
## physics found it drawn, or a glass's ([constant WorkPaint.WATER_ML]).
func _water_ml(tr: ActTrack) -> float:
	var physics := work.physics()
	if physics != null:
		for L in physics.liquids:
			if L.wi == (tr.wi if tr.wi >= 0 else -2) and L.built_v > 0.0:
				return L.built_v * 1e6
	return WorkPaint.WATER_ML


## The water paint track [param tr] rinses its brush in, as a track of its own on the water's color - or
## null where what it names holds no liquid with a name.
func _cloud_of(tr: ActTrack) -> ActTrack:
	var rinse := tr.rinse
	var ti := work._thing_named(rinse.get_slice("/", 0))
	if ti < 0:
		return null
	var want := rinse.get_slice("/", 1).to_lower() if rinse.contains("/") else ""
	var liquid := int(Props.MATERIALS["liquid"]["code"])
	for wv: Variant in work.things[ti].works:
		var wk := work.works[int(wv)]
		var nm := String(wk.name)
		if nm.is_empty() or (not want.is_empty() and nm.to_lower() != want):
			continue
		for m: Variant in wk.mats:
			var kd: Variant = (m as ShaderMaterial).get_shader_parameter("kind")
			if kd != null and int(kd) == liquid:
				var track := ActTrack.new()
				track.thing = String(work.things[ti].name)
				track.part = nm
				track.state = "tint"
				track.law = "cloud"
				track.for_track = tr
				return track if work._resolve(track).is_empty() else null
	return null
