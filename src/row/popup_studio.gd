extends RefCounted
class_name PopupStudio

## PopupStudio - a pop-up book photographed for whoever designs it ([PopupTools]): the book drawn from [param doc] (the
## reading's document - its words, its design, its desk and its light) in a viewport of its own with nothing moving. A spread is
## seen open on its scene from the views asked: as the show sees it (`front`, its wide camera), from straight above (`above`:
## where every foot stands) and from its right side (`side`: what stands upright, what leans, what is in front of what). The
## cover is seen as the show opens on it: the book closed, before it opens ([method look_cover]). The book's own format draws it
## ([PopupPart]), so what is seen is what plays.
##
## One at a time; nothing is drawn where this session can take no pictures ([method PropStudio.can_see]).

const SIZE := Vector2i(1024, 576)
const VIEWS := PopupTools.VIEWS
## Show seconds the cover is photographed at - the book faded in ([constant BoundBookPart.FADE_IN]) - and the voice's lead
## then, so the book opens long after.
const COVER_AT := 2.0
const COVER_LEAD := 60.0
static var _busy := false


## The views [param views] of scene [param scene] of the book [param doc] draws: an Image each, in that order ([] where none
## can be taken).
static func look(doc: Dictionary, scene: int, views: Array) -> Array:
	if not PropStudio.can_see():
		return []
	var st: Stand = await _stand(doc, StudioFeed.new())
	var lay := st.med.typeset.get(&"_layout") as PopupLayout
	var out: Array = []
	if lay != null:
		var s := lay.scene_of.find(scene)
		st.med.bound.set(&"_spread", maxi(s, 0))
		(st.fmt.part(PageCameraPart) as PageCameraPart).snap()
		for i in 4:
			st.fmt.advance(null, 0.1, 1.0)
		for v: Variant in views:
			if String(v) != "front":
				_aim(st.med, String(v))
			var img: Image = await PropStudio.render(st.vp, PropStudio.FRAMES)
			if img != null:
				out.append(img)
	_sit(st)
	return out


## The cover of the book [param doc] draws, as the show opens on it: closed, from the camera's own place for it. One Image ([]
## where none can be taken).
static func look_cover(doc: Dictionary) -> Array:
	if not PropStudio.can_see():
		return []
	var feed := StudioFeed.new()
	feed.at = COVER_AT
	feed.held = COVER_LEAD
	var st: Stand = await _stand(doc, feed)
	(st.fmt.part(PageCameraPart) as PageCameraPart).snap()
	for i in 4:
		st.fmt.advance(null, 0.1, 1.0)
	var out: Array = []
	var img: Image = await PropStudio.render(st.vp, PropStudio.FRAMES)
	if img != null:
		out.append(img)
	_sit(st)
	return out


## The book of [param doc] mounted in a viewport of its own on [param feed]'s clock, its session begun: waits its turn.
static func _stand(doc: Dictionary, feed: ShowFeed) -> Stand:
	var tree := PropStudio.tree()
	while _busy:
		await tree.process_frame
	_busy = true
	var st := Stand.new()
	st.vp = SubViewport.new()
	st.vp.size = SIZE
	st.vp.own_world_3d = true
	st.vp.transparent_bg = false
	st.vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	tree.root.add_child(st.vp)
	st.fmt = Format.make("popup")
	st.fmt.feed = feed
	st.fmt.mount(st.vp)
	st.med = st.fmt.part(PopupPart) as PopupPart
	# by path at the moment it is wanted: the subtitles read the show's clock, which a bare test has none of
	var subs: Node = (load("res://src/show/subtitles.gd") as GDScript).new()
	subs.set("words", [])
	subs.set("document", doc)
	subs.set("overlay_hidden", true)
	st.vp.add_child(subs)
	st.fmt.bind_captions(subs)
	st.fmt.begin_session()
	st.fmt.advance(null, 0.1, 1.0)
	return st


## The studio's viewport taken down, and the next look let in.
static func _sit(st: Stand) -> void:
	st.vp.queue_free()
	_busy = false


## The camera of [param med] put where view [param view] looks from (the book's middle, in the world).
static func _aim(med: PopupPart, view: String) -> void:
	var w := PopupPart.BOOK_M
	var mid: Vector3 = (med.bound.get(&"_book") as Node3D).position + Vector3(0.0, 0.05, -0.1) * w
	var cam: Camera3D = med.bound.get(&"_cam")
	if view == "above":
		cam.position = mid + Vector3(0.0, 5.6 * w, 0.001)
		cam.look_at(mid, Vector3(0.0, 0.0, -1.0))
	else:
		# from the right and a little in front, above the desk's things (a candle low beside the book would fill the picture)
		cam.position = mid + Vector3(5.2 * w, 1.9 * w, 1.6 * w)
		cam.look_at(mid + Vector3(0.0, 0.14 * w, -0.05 * w), Vector3.UP)


## A book mounted for a look: its viewport, its format and the pop-up part.
class Stand:
	extends RefCounted
	var vp: SubViewport
	var fmt: Format
	var med: PopupPart


## The show's clock for a still: long open with no end in sight, so the book stands open and nothing turns - or, at a time
## [member at] well inside the voice's lead ([member held]), closed on its cover.
class StudioFeed:
	extends ShowFeed
	var at := 1000.0
	var held := 0.0

	func session_seed() -> int:
		return 1

	func show_time() -> float:
		return at

	func lead() -> float:
		return held
