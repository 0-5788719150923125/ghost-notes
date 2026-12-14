extends FormatPart
class_name DealtPart

## DealtPart - flat things drawn, shown, laid, turned and mixed ([Dealt]) as they are seen: a mesh for each, what is printed on it
## ([PrintedCard], drawn once by [Faces] on foil, [FoilPrint]) and drawn again as its picture lands, those nobody drew lying in
## the thing of the set they are kept in ([Stocked], [DrawnOut]), and a page of one beside it as it is held up.
##
## Whoever plans the show fills a [Dealt] of this part's row (`of`) and hands it over through the format, at its moments
## ([constant Format.QUESTIONS]): an empty one ([method to_deal]), made anew ([method dealt_made]), its mixes planned round what
## stands ([method dealt_round]), its pictures as they land ([method dealt_pictures]) and every frame, before the eye and what
## follows it ([method pose_dealt]). What they are kept in is a thing of the set like another: what moves it ([SetPart]'s `moves`)
## takes what lies in it along, and may begin at the moment they are first reached for ([method moment_at] `opening`).
##
## Every one is posed from the acts each frame, so a render draws what the live show drew and a scrub lands them where the words
## are.
##
## Test: tests/world/dealt_part_unit.gd, tests/world/dealt_part_check.gd, tests/world/table_staging_check.gd,
## tests/world/deck_turns_check.gd.

const FIELDS := {
	"of": {"type": "key", "default": "cards", "blurb": "What is dealt (data/dealt/)."}}


## One face printed: how it is drawn, the foil it wears, and the files its picture is, the first that is there - keyed to it or
## not.
class Print extends RefCounted:
	var shown: Faces.Shown
	var mat: ShaderMaterial
	var files := PackedStringArray()
	var keyed := false
	## How much of the show's foil it has, and its frame's (clear: none).
	var share := 1.0
	var accent := Color.TRANSPARENT


## A printing: its back, and the fronts and backs of those nobody drew.
class Printing extends RefCounted:
	var back: Print
	var fronts: Array[Print] = []
	var blanks: Array[Print] = []


## What was handed over last, null before any was.
var dealt: Dealt = null
## A mesh for each drawn thing, and for each of the pile's, the bottom one first.
var things: Array[MeshInstance3D] = []
var pile: Array[MeshInstance3D] = []
## What is printed: each printing, each drawn one's front, and its own back (null: its printing's).
var printings: Dictionary[String, Printing] = {}
var fronts: Array[Print] = []
var backs: Array[Print] = []
## The thing they are kept in as the set stood it, null for none: what lies in it ([method _fill]), one MultiMesh a printing and
## face; the small things with them; those a search looks at, one in each place, or the one lent for a look where none is kept for
## it; and the one looked at at the moment posed.
var kept_in: Node3D = null
var files: Array[MultiMeshInstance3D] = []
var objects: Array[Node3D] = []
var searched: Array[MeshInstance3D] = []
var lent: MeshInstance3D = null
var looking: MeshInstance3D = null
## What goes beside one held up.
var page: MeshInstance3D = null

var _inside: Node3D = null                # what is in it hangs from, moved as it is: beside it, for what walks a thing's meshes
var _edge := StandardMaterial3D.new()     # a thing's edge, and the side of a pile's that is never seen
var _under := StandardMaterial3D.new()
var _unseen: Array = []
var _page_canvas: PrintedCard.Page = null
var _page_vp: SubViewport = null
var _page_of := -1
var _page_held: HeldUp = null             # how one held up's page is held, and how far off it comes from
var _page_from := 0.0
var _kept_as := ""                        # the thing of the set they are in, by its name
var _breath := Vector2.ZERO               # how long a breath of foil is, held up and lying, and when a glint crosses
var _glint := Vector2.ZERO
var _posed := Dealt.Posed.new()           # a thing's pose, filled again for each a frame
var _starts := PackedFloat32Array()       # when each search begins and how long it lasts, as last read
var _lasts := PackedFloat32Array()
var _lit: SetLight = null                 # the light beside it, null for none


func _init() -> void:
	_edge.albedo_color = Color(0.9, 0.88, 0.82)
	_edge.roughness = 0.8
	_under.albedo_color = Color(0.92, 0.9, 0.85)


func took_parts() -> void:
	var by := format.part_by("light")
	_lit = by.get(&"rig") if by != null else null


## An empty one of its row, for whoever plans the show to fill.
func to_deal() -> Dealt:
	return Dealt.of(String(setting("of")))


# --- made -----------------------------------------------------------------------------------------

## [param what] made: each thing drawn with its front and back, the pile as many as it holds, and the page.
func dealt_made(what: Dealt) -> void:
	dealt = what
	dealt.begin()
	_kept_as = String(dealt.row["kept_in"]["thing"])
	var shines: Dictionary = dealt.row["shines"]
	_breath = Vector2(float(shines["breath"]), float(shines["back_breath"]))
	_glint = Vector2(float(shines["glint"][0]), float(shines["glint"][1]))
	for m: MeshInstance3D in things + pile:
		m.queue_free()
	things = []
	pile = []
	_print_all()
	var root: Node3D = format.world_root
	_paged(root)
	for k in dealt.things.size():
		var th := dealt.things[k]
		var m := PrintedCard.worn(_slab(th.print, dealt.thick), fronts[k].mat,
			backs[k].mat if backs[k] != null else printings[th.print].back.mat, _edge)
		m.visible = false
		root.add_child(m)
		things.append(m)
	for i in dealt.pile.count:
		var m := PrintedCard.worn(_slab("", dealt.pile.thick), _under, printings[""].back.mat, _edge)
		root.add_child(m)
		pile.append(m)


func _slab(of: String, thick: float) -> ArrayMesh:
	return dealt.prints[of].slab(thick, dealt.foot().x)


func _paged(root: Node3D) -> void:
	var of: Dictionary = dealt.row["page"]
	_page_held = HeldUp.of(String(of["hold"])) if not String(of["hold"]).is_empty() else null
	_page_from = float(of["from"])
	if _page_held == null or not dealt.prints.has(""):
		return
	var printing := dealt.prints[""]
	var px := printing.page_px()
	if page == null:
		page = MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(float(of["tall"]) * px.x / px.y, float(of["tall"]))
		page.mesh = quad
		_page_canvas = PrintedCard.Page.new()
		_page_canvas.printing = printing
		_page_vp = PrintedCard.viewport(self, _page_canvas, Vector2i(px))
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = _page_vp.get_texture()
		mat.emission_enabled = true
		mat.emission_texture = _page_vp.get_texture()
		mat.emission_energy_multiplier = 0.32
		mat.roughness = 0.85
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		page.material_override = mat
		root.add_child(page)
	page.visible = false
	_page_canvas.printing = printing
	_page_canvas.seed = dealt.seed
	_page_of = -1


## What stands round the pile stands: the mixes are planned past the first taken as it is [param reckoned] to come (seconds, INF:
## none is), their tables worked as [param when] says ([enum GroupLaws.Worked]).
func dealt_round(reckoned: float, when: int) -> void:
	if dealt != null:
		dealt.mixes.plan(reckoned, when as GroupLaws.Worked, dealt.flown_out_of() if dealt.flies else null)


# --- what is printed ------------------------------------------------------------------------------

## Every face there is, drawn anew: each printing's back; each drawn one's front, and its own back where what it says is there;
## and the faces of those nobody drew that are kept - a few, since one among many is glanced at, never read.
func _print_all() -> void:
	release()
	var shines: Dictionary = dealt.row["shines"]
	var main := dealt.prints[""].color_of("accent") if dealt.prints.has("") else Color.TRANSPARENT
	for name in dealt.prints:
		var p := Printing.new()
		p.back = _printed(name, {}, true)
		p.back.keyed = true
		p.back.share = float(shines["back"])
		p.back.accent = main
		p.back.mat.set_shader_parameter("lift", float(shines["lift"]))
		_on_stock(p.back)
		var left := _left(name)
		for v in left.size() if not left.is_empty() else int(shines["unseen"]):
			var says: Dictionary = left[v] if not left.is_empty() else {"key": "unseen %d" % v}
			if dealt.hollow and dealt.reads:
				p.blanks.append(_read_back(name, says, left.is_empty()))
			if dealt.hollow:
				p.fronts.append(_stand_in(name, says, left.is_empty()))
		printings[name] = p
	for th in dealt.things:
		var f := _front(th.print, th.says)
		f.files = [th.picture]
		f.accent = main
		fronts.append(f)
		backs.append(_read_back(th.print, th.says, false) if dealt.reads else null)
	if dealt.prints.has(""):
		_edge.albedo_color = dealt.prints[""].color_of("stock").darkened(0.08)


func release() -> void:
	var all: Array[Print] = fronts.duplicate()
	all.append_array(backs)
	for p: Printing in printings.values():
		all.append(p.back)
		all.append_array(p.fronts)
		all.append_array(p.blanks)
	for f in all:
		if f != null and is_instance_valid(f.shown.canvas):
			f.shown.canvas.queue_free()
	fronts = []
	backs = []
	printings = {}
	_unseen = []


## A face of printing [param name] saying [param says], its back's picture on a [param back].
func _printed(name: String, says: Dictionary, back: bool) -> Print:
	var out := Print.new()
	out.shown = Faces.printed_by(self, dealt.prints[name], back, dealt.seed)
	out.shown.printed.card = says
	out.mat = FoilPrint.material(out.shown.texture())
	if back:
		out.files = [dealt.backs[name]] if name.is_empty() else [dealt.backs[name], dealt.backs[""]]
	return out


func _on_stock(f: Print) -> void:
	FoilPrint.stocked(f.mat, f.shown.printed.printing.color_of("stock"))


## The front of one that says [param says] in printing [param name], foil in its picture's window; [param anonymous]: of type
## nobody wrote.
func _front(name: String, says: Dictionary, anonymous := false) -> Print:
	var out := _printed(name, says, false)
	out.shown.printed.details = dealt.fronted
	out.shown.printed.anonymous = anonymous
	out.keyed = true
	FoilPrint.windowed(out.mat, out.shown.printed.clear_window(), out.shown.printed.printing.px)
	_on_stock(out)
	return out


## A back that is read: what [param says] says, over printing [param name]'s.
func _read_back(name: String, says: Dictionary, anonymous: bool) -> Print:
	var out := _printed(name, says, true)
	out.shown.printed.printed = true
	out.shown.printed.anonymous = anonymous
	out.share = float(dealt.row["shines"]["read"])
	out.mat.set_shader_parameter("lift", float(dealt.row["shines"]["read_lift"]))
	return out


## The front of one nobody drew, printed as a drawn one's is round a part of a drawn one's picture ([method PrintedCard.stand_in])
## - one of this printing's where there is any.
func _stand_in(name: String, says: Dictionary, anonymous: bool) -> Print:
	var own: Array[int] = []
	for i in dealt.things.size():
		if dealt.things[i].print == name:
			own.append(i)
	if own.is_empty():
		own.assign(range(dealt.things.size()))
	var out := _front(name, says, anonymous)
	var pick := hash([dealt.seed, name, String(says.get("key", "")), "stand-in"])
	out.shown.printed.part = dealt.prints[name].stand_in(pick)
	out.accent = dealt.prints[name].color_of("accent")
	if not own.is_empty():
		out.files = [dealt.things[own[absi(pick) % own.size()]].picture]
	return out


## Those of printing [param name] nobody drew that are printed: at most the row's `written`, picked by the show's number.
func _left(name: String) -> Array:
	var out: Array = (dealt.left.get(name, []) as Array).duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([dealt.seed, name, String(dealt.row["shines"]["salt"])])
	for i in range(out.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap: Variant = out[i]
		out[i] = out[j]
		out[j] = swap
	return out.slice(0, int(dealt.row["shines"]["written"]))


## Those nobody drew in printing [param name], as `[front, back]` each: its own where they are printed, the shared back otherwise
## - on both sides where there is no front to show.
func unseen_in(name: String) -> Array:
	var p := printings[name]
	var out: Array = []
	for v in maxi(p.fronts.size(), maxi(p.blanks.size(), 1)):
		var back := p.blanks[v % p.blanks.size()].mat if not p.blanks.is_empty() else p.back.mat
		out.append([p.fronts[v % p.fronts.size()].mat if not p.fronts.is_empty() else back, back])
	return out


## Every printing's, one after another: what a search turns up.
func unseen() -> Array:
	if _unseen.is_empty():
		for name in printings:
			_unseen.append_array(unseen_in(name))
	return _unseen


func dealt_files() -> PackedStringArray:
	var out := PackedStringArray()
	if dealt != null:
		out.append_array(dealt.backs.values())
		for th in dealt.things:
			out.append(th.picture)
	return out


## The pictures in [param dir] that have landed since last looked, and the foil as it is now: what shows one is drawn again then,
## and only then.
func dealt_pictures(dir: String) -> void:
	if dealt == null or not dealt.picture.is_valid() or not dealt.prints.has(""):
		return
	var landed := {}
	for f in fronts + backs:
		_land(f, dir, landed)
	for p: Printing in printings.values():
		_land(p.back, dir, landed)
		for f in p.fronts + p.blanks:
			_land(f, dir, landed)


func _land(f: Print, dir: String, landed: Dictionary) -> void:
	if f == null:
		return
	for file in f.files:
		var path := dir.path_join(file)
		if not landed.has(path):
			landed[path] = dealt.picture.call(path)
		if landed[path] != null:
			if f.shown.shows(landed[path]) and f.keyed:
				FoilPrint.keyed(f.mat, dealt.picture_key.call(path))
			break
	if f.accent != Color.TRANSPARENT:
		FoilPrint.accented(f.mat, f.accent)
	f.mat.set_shader_parameter("foil", dealt.foil * f.share)


# --- what they are kept in ------------------------------------------------------------------------

## The set stood: they lie in the thing of it they are kept in, where it has one.
func stood(on: Dictionary) -> void:
	_empty()
	if dealt == null or not dealt.hollow or String(dealt.row["kept_in"]["stock"]).is_empty():
		return
	var rig: PropRig = (on.get("fixtures", {}) as Dictionary).get(_kept_as, (on.get("rigs", {}) as Dictionary).get(_kept_as))
	if rig != null:
		_fill(rig)


func _empty() -> void:
	if is_instance_valid(_inside):
		_inside.queue_free()
	kept_in = null
	_inside = null
	files = []
	objects = []
	searched = []
	lent = null
	looking = null
	if dealt != null:
		dealt.out = DrawnOut.new(Schema.whole({}, {"type": "record", "fields": DrawnOut.FIELDS}))
		for th in dealt.things:
			th.kept = false
		dealt.kept_anew()


## Those kept in [param rig], as their stock keeps them ([Stocked]): the drawn ones where they come out, the rest shared out among
## those printed for nobody drew; the small things with them; and those a search looks at, there before it and after.
func _fill(rig: PropRig) -> void:
	kept_in = rig.node
	_inside = Node3D.new()
	(format.world_root as Node3D).add_child(_inside)
	var salts: Dictionary = dealt.row["kept_in"]["salts"]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([dealt.seed, String(salts["filed"])])
	var puts := PackedByteArray()
	for th in dealt.things:
		puts.append(1 if th.back else 0)
	var world := kept_in.transform * (rig.built["size"] as AABB)
	var size := dealt.size
	var stock := Stocked.of(String(dealt.row["kept_in"]["stock"]), Filed.room_of(rig.built, kept_in.transform), size, dealt.thick,
		dealt.lidded)
	var way := stock.way_for(dealt.heaped != "file", puts)
	if way == "flat":
		dealt.out = DrawnOut.around(stock, Stocked.Kept.new(), world)
		dealt.out.kept.way = way
	else:
		var rest := _undrawn(stock.wanted(way, puts.size()), dealt.lidded or way != "piles")
		# on edge, its face to the front, so one comes up showing what every one left shows
		var kept := stock.kept(way, puts.size() + rest.size(), puts, Basis(Vector3(1, 0, 0), PI * 0.5) * Dealt.FACE_UP, rng,
			way == "piles" and dealt.heaped == "loose")
		dealt.out = DrawnOut.around(stock, kept, world, puts.count(1))
		_wait(stock, kept, String(salts["back"]))
		_file(kept, rest, rng)
		if kept.looked_kept:
			for i in kept.looked.size():
				searched.append(_one_of(i))
				searched[i].transform = kept.looked[i]
	lent = _one_of(0)
	lent.visible = false
	for item: Variant in dealt.keepsakes:
		var made := PropMakes.to_build("res://data/props/%s.prop.json" % item)
		if not made.is_empty():
			objects.append(Props.build(made["thing"], made["materials"], hash([dealt.seed, item]))["node"])
	rng.seed = hash([dealt.seed, String(salts["objects"])])
	for obj in objects:
		obj.transform = stock.beside(rng)
		_inside.add_child(obj)
	if dealt.lidded:
		# (one passing close to these walls throws a large, stair-stepped shadow across them in the atlas: its soft shade is
		# enough)
		for m: GeometryInstance3D in files + searched + things:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dealt.kept_anew()


## Each drawn one waits in its place in [param kept], the way round it comes up, and goes back there.
func _wait(stock: Stocked, kept: Stocked.Kept, salt: String) -> void:
	var before := 0
	for k in kept.taken.size():
		var th := dealt.things[k]
		var off := float(hash([dealt.seed, k, salt]) % 1000) / 1000.0 - 0.5
		# one that comes out upside down waits so: a half turn in its own plane takes the same room
		var round := Basis(Vector3.UP, PI if th.upside() else 0.0)
		th.kept = true
		th.kept_at = kept.taken[k]
		th.kept_at.basis = th.kept_at.basis * round
		if not th.back:
			continue
		th.back_at = stock.back_for(kept, k, before, off)
		before += 1
		if not kept.piled and th.reversed and not th.righted:
			# (one the hand righted goes back the way it turned it)
			th.back_at.basis = th.back_at.basis * round


## The rest of those [param kept], each in one of the printings [param of]: a MultiMesh for each printing and face.
func _file(kept: Stocked.Kept, of: Array[String], rng: RandomNumberGenerator) -> void:
	var per: Dictionary[String, Array] = {}
	for name in printings:
		per[name] = []
	for xf in kept.rest:
		if not of.is_empty():
			per[of.pop_at(rng.randi_range(0, of.size() - 1))].append(xf)
	for name in per:
		var faces := unseen_in(name)
		for which in faces.size():
			var places: Array = range(which, per[name].size(), faces.size()).map(func(i: int) -> Transform3D: return per[name][i])
			if places.is_empty():
				continue
			var mesh := _slab(name, dealt.thick).duplicate() as ArrayMesh
			mesh.surface_set_material(0, faces[which][0])
			mesh.surface_set_material(1, faces[which][1])
			mesh.surface_set_material(2, _edge)
			files.append(Stocked.drawn(mesh, places))
			_inside.add_child(files[-1])


## The printing of each one nobody drew: as the show says which are kept, else as those drawn - and where it is to be filled
## ([param fill]), the same ones over again up to [param want] with the drawn.
func _undrawn(want: int, fill: bool) -> Array[String]:
	var names: Array[String] = []
	names.assign(dealt.stocked)
	if names.is_empty():
		for th in dealt.things:
			names.append(th.print)
	if fill and not names.is_empty():
		var of := names.duplicate()
		while names.size() < want:
			names.append(of[names.size() % of.size()])
	for th in dealt.things:
		if not names.is_empty():
			names.remove_at(maxi(names.find(th.print), 0))
	return names


## A mesh in it wearing what the [param which]-th nobody drew does.
func _one_of(which: int) -> MeshInstance3D:
	var faces := unseen()
	var face: Array = faces[which % faces.size()]
	var out := PrintedCard.worn(_slab("", dealt.thick), face[0], face[1], _edge)
	_inside.add_child(out)
	return out


## They come out of it one by one from where they are seen (not off the top of those lying flat on its floor).
func shows() -> bool:
	return kept_in != null and dealt.out.kept.way != "flat" and not dealt.out.kept.taken.is_empty()


## Those a search looks at at [param t], one after another, each from its place and at its front: another at every look where one
## is lent for it.
func _search(t: float) -> void:
	looking = null
	lent.visible = false
	for i in searched.size():
		searched[i].transform = dealt.out.kept.looked[i]
	var at := dealt.out.looking(t, _starts, _lasts)
	if at.x < 0.0:
		return
	var which := int(at.x)
	if not searched.is_empty():
		looking = searched[which % searched.size()]
	elif at.y >= 0.05 and at.y <= 0.95:
		looking = lent
		var faces := unseen()
		var face: Array = faces[which % faces.size()]
		PrintedCard.wear(lent, face[0], face[1])
		lent.visible = true
	if looking != null:
		looking.transform = dealt.out.looked_at(which, at.y, dealt.eye, dealt.fov)


# --- each frame -----------------------------------------------------------------------------------

## [member dealt] as it is given now ([method Dealt.as_given]).
func dealing() -> Dealt:
	return dealt.as_given()


## When a moment by [param name] falls: `opening`, what they are kept in is first reached for.
func moment_at(name: String) -> float:
	return dealing().opening if dealt != null and name == "opening" else INF


## Every one at show time [param t].
func pose_dealt(t: float) -> void:
	if dealt == null:
		return
	var d := dealing()
	if kept_in != null:
		_starts.resize(d.searches.size())
		_lasts.resize(d.searches.size())
		for n in d.searches.size():
			_starts[n] = d.searches[n].at(0.0)
			_lasts[n] = d.search_secs() * d.searches[n].s
		_search(t)
	d.pose_pile(t)
	for i in pile.size():
		pile[i].transform = d.heap[i]
		pile[i].visible = i < d.heap_left
	var moved: Transform3D = format.asked("moved_at", [_kept_as, t], Transform3D.IDENTITY) if kept_in != null \
		else Transform3D.IDENTITY
	var comes := moved != Transform3D.IDENTITY
	if _inside != null:
		_inside.transform = moved
	var showing := -1
	var beside := 0.0
	for k in things.size():
		var m := things[k]
		d.pose(_posed, k, t)
		m.visible = _posed.visible
		if not _posed.visible:
			continue
		m.transform = moved * _posed.xf if comes else _posed.xf
		if _lit != null:
			# near the lens, its face is given what it lacks of the world's light, from behind the eye
			var fill := snappedf(_lit.held_fill(m.transform), 0.001)
			if not is_equal_approx(fill, float(m.get_meta("fill", 0.0))):
				m.set_meta("fill", fill)
				m.set_instance_shader_parameter("fill", fill)
		if _posed.beside > 0.0:
			showing = k
			beside = _posed.beside
		if _posed.up:
			FoilPrint.breathes(fronts[k].mat, t, _breath.x, float(k))
			FoilPrint.glints(fronts[k].mat, t - _posed.since, _glint.x, _glint.y)
	_pose_page(-1 if d.alone else showing, beside, t)
	if printings.has(""):
		FoilPrint.breathes(printings[""].back.mat, t, _breath.y)


func _pose_page(k: int, amount: float, t: float) -> void:
	if page == null:
		return
	page.visible = k >= 0 and amount > 0.001
	if not page.visible:
		return
	if k != _page_of:
		_page_of = k
		_page_canvas.card = dealt.things[k].says
		PrintedCard.redraw(_page_vp)
	# its mesh stands facing the eye, where a held thing lies face up
	var at := _page_held.held(dealt.eye, dealt.seed, k, t)
	at.basis = at.basis * Basis(Vector3.LEFT, Vector3.FORWARD, Vector3.DOWN)
	at.origin += dealt.eye.basis.x * (1.0 - amount) * _page_from
	page.transform = at


# --- what the air asks ----------------------------------------------------------------------------

func stands_in_air() -> Array:
	return [] if kept_in == null else [dealt.out.world]


func covered(p: Vector2, t: float, r: float) -> float:
	return dealing().covered(p, t, r) if dealt != null else -INF


func dealt_moments() -> Dictionary:
	return dealing().moments() if dealt != null else {}


# --- held still -----------------------------------------------------------------------------------------

## Every one down in its place, face down, what is left of the pile squared at its side.
func lay_all() -> void:
	dealing().pile.base = dealt.pile.side
	for i in pile.size():
		pile[i].transform = dealt.pile.rest(i)
	for k in things.size():
		var at: Dictionary = dealt.places[k]
		things[k].visible = true
		things[k].transform = Transform3D(Basis(Vector3.UP, float(at["yaw"])), (at["pos"] as Vector3)
			+ Vector3(0.0, dealt.thick * 0.5, 0.0))
	if page != null:
		page.visible = false


## The moment a burst `on` [param on] marks, staged at [param t0]: where what it marks is through it (`moments`, as [method
## dealt_moments] gives them) and how the one in it moves (`card`: `[[t, Transform3D], ...]`, empty for none).
func staged(on: String, t0: float) -> Dictionary:
	dealing()
	var card: Array = []
	var moments: Array = []
	match on:
		"shuffle":
			dealing().pile.base = dealt.pile.middle
			moments.append({"t": t0, "dur": 0.5, "from": "point",
				"path": [[t0, Transform3D(Basis.IDENTITY, (dealt.pile.middle as Vector3) + Vector3(0.0, 0.03, 0.0))]]})
		"jumper":
			# a card springing off the deck in the middle and flying to land, as a jumper does
			dealing().pile.base = dealt.pile.middle
			var fly: Array = dealt.row["flown"]["fly"]
			var path: Array = []
			for i in 9:
				path.append([t0 + (float(fly[1]) - float(fly[0])) * float(i) / 8.0,
					dealt.flying(0, float(i) / 8.0)])
			card = path
			moments.append({"t": t0, "dur": float(fly[1]) - float(fly[0]), "from": "card", "path": path})
		"reveal":
			var xf: Transform3D = dealt.held(0, t0)
			card = [[t0, xf]]
			moments.append({"t": t0, "dur": 0.3, "from": "card", "path": card})
		"pirouette":
			# a card held up and twirled round three times, winding down as a hand's flourish does
			var held: Transform3D = dealt.held(0, t0)
			var up: Vector3 = format.world_camera.transform.basis.y
			var path: Array = []
			for i in 17:
				var u := float(i) / 16.0
				var turn := PI + 5.0 * PI * (1.0 - pow(1.0 - u, 2.2))
				path.append([t0 + u * 1.8, Transform3D(Basis(up, turn) * held.basis, held.origin)])
			card = path
			moments.append({"t": t0, "dur": 1.8, "from": "card", "path": path})
		"lay":
			if not dealt.things.is_empty():
				card = [[t0, dealt.things[0].lies(dealt.thick)]]
				moments.append({"t": t0, "dur": 0.2, "from": "card", "path": card})
		"close":
			for k in things.size():
				moments.append({"t": t0, "dur": 0.8, "from": "card", "path": [[t0, dealt.things[k].lies(dealt.thick)]]})
	return {"moments": moments, "card": card}


## As it is at [param t] of the moment [param moment] staged `on` [param on] ([method staged]): all laid, or the pile in the
## middle where that is where it happens, and the one in it where it has got to.
func pose_staged(on: String, moment: Dictionary, t: float) -> void:
	lay_all()
	if on in ["shuffle", "jumper"]:
		dealing().pile.base = dealt.pile.middle
		for i in pile.size():
			pile[i].transform = dealt.pile.rest(i)
		for m in things:
			m.visible = false
	var path: Array = moment.get("card", [])
	if not path.is_empty() and not things.is_empty():
		things[0].visible = true
		things[0].transform = Effects._along(path, t)
