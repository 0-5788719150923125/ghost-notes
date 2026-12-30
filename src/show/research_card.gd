extends VBoxContainer
class_name ResearchCard

## ResearchCard - pictures of the note's shows kept for a paper ([Portfolio]), one of each episode: which paper, a button that
## keeps the picture on the stage now, with what the episode comes to ([method facts]), and what is in the paper's portfolio
## already, newest first, an entry each - a click opens one at full size.
##
## IT TAKES ONE OF EACH EPISODE BY ITSELF: as one the paper has no picture of plays, the stage is looked at every [constant
## LOOK_S] seconds, and the look with the most to see ([method Portfolio.graded]) is kept once the show ends, or is left after
## [constant ENOUGH] looks. An episode the paper has a picture of is never looked at again; the button puts another in its place.
##
## A picture file is never taken away: the one an episode had stays in the paper's folder. Each remembers what it is of, and is
## taken again as that changes ([PortfolioKeeper]).
##
## Test: tests/show/research_card_check.gd.

const KEY := "research"
const PAPER := "paper"
const AUTO := "auto"
const LOOK_S := 3.0
## How many looks are enough to keep the best of, where the show is left before its end.
const ENOUGH := 8
const THUMB := 56

var _block := {}
var _workspace: Object = null
var _paper: OptionButton
var _auto: CheckButton
var _take: Button
var _said: Label
var _list: VBoxContainer
var _papers := PackedStringArray()
var _window: PictureWindow = null
var _look_in := LOOK_S
var _of := ""                  # the episode being looked at
var _best: Image = null
var _best_grade := 0.0
var _best_line := ""
var _best_title := ""
var _best_facts := {}
var _best_from := {}
var _looks := 0
var _busy := false


## The card for a note's panel, from [param ctx] ([method NoteCards.make]).
static func for_note(ctx: Dictionary) -> ResearchCard:
	var c := ResearchCard.new()
	c._workspace = ctx.get("workspace")
	return c


func _init() -> void:
	add_theme_constant_override("separation", 6)
	_paper = OptionButton.new()
	_paper.tooltip_text = "The paper its pictures go in: a markdown file of the research folder. The three worked on last stand where it asks for them, the rest at its foot."
	_paper.clip_text = true
	_paper.item_selected.connect(func(i: int) -> void:
		_block[PAPER] = _papers[i]
		_fill())
	add_child(_paper)
	_auto = CheckButton.new()
	_auto.text = "One of each episode"
	_auto.tooltip_text = "As an episode the paper has no picture of plays, the best look at it is kept by itself."
	_auto.button_pressed = true
	_auto.toggled.connect(func(on: bool) -> void: _block[AUTO] = on)
	add_child(_auto)
	_take = Controls.button("Take a picture", "Keep what the stage shows now as this episode's picture in the paper.", take)
	add_child(_take)
	_said = Controls.words("", 12)
	_said.visible = false
	add_child(_said)
	_list = Controls.column(4)
	add_child(_list)


func _ready() -> void:
	_offer()
	_fill()


func capture() -> Dictionary:
	return _block.duplicate(true)


func apply(block: Dictionary) -> void:
	_block = block.duplicate(true)
	_auto.set_pressed_no_signal(bool(_block.get(AUTO, true)))
	if is_inside_tree():
		_offer()
		_fill()


## The paper its pictures go in: the one chosen, else the first there is; "" with none.
func paper() -> String:
	var said := String(_block.get(PAPER, ""))
	var of := said if not said.is_empty() else (_papers[0] if not _papers.is_empty() else "")
	# (an app running from a copy of its source keeps them in the source)
	return Boot.checkout().path_join(of.trim_prefix("res://")) if of.begins_with("res://") else of


## The picture on the stage now kept in the paper.
func take() -> void:
	var image := stage_picture()
	_keep(image, title_now(), line_at(position_now()), facts(), from_at(position_now()))


## What the stage shows now, null where it shows nothing: the other process's where the show plays in one.
func stage_picture() -> Image:
	if Director.away != null:
		return Director.away.picture
	if not is_inside_tree() or DisplayServer.get_name() == "headless":
		return null
	var whole := get_viewport().get_texture().get_image()
	var at := Rect2i(get_viewport().get_screen_transform()
		* Director.frame_rect).intersection(Rect2i(Vector2i.ZERO, whole.get_size()))
	return whole.get_region(at) if at.has_area() else whole


func position_now() -> float:
	return float(Director.away.state.get("position", 0.0)) if Director.away != null else Spectrum.scrub_position()


## What the episode playing is called, else the note's show.
func title_now() -> String:
	var feed := _feed()
	var named := feed.episode_title() if feed != null else ""
	if named.is_empty() and feed != null:
		named = feed.show_title()
	return named if not named.is_empty() else "Untitled"


## The line under a picture taken [param at] seconds into what plays.
func line_at(at: float) -> String:
	var feed := _feed()
	var parts := PackedStringArray()
	if feed != null and not feed.show_title().is_empty() and feed.show_title() != feed.episode_title():
		parts.append(feed.show_title())
	parts.append("at " + Clock.text(at))
	if feed != null and feed.seed() != 0:
		parts.append("seed %d" % feed.seed())
	return ", ".join(parts)


## What the episode playing comes to, as the paper says it: how much was written to place its things, and how many stand.
func facts() -> Dictionary:
	var feed := _feed()
	var format := Director.shown_format()
	var placed := int(Director.away.state.get("placed", 0)) if Director.away != null else format.placed if format != null else 0
	return Portfolio.facts_of(feed.folder() if feed != null else "", placed)


## The note, the episode and the moment, [param at] seconds in, a picture is of: what it is taken again from as its show changes
## ([PortfolioKeeper]). {} for what is no episode.
func from_at(at: float) -> Dictionary:
	var feed := _feed()
	var note := String(_workspace.get(&"note_path")) if _workspace != null and &"note_path" in _workspace else ""
	if feed == null or feed.folder().is_empty() or note.is_empty():
		return {}
	return {"note": note.get_file().get_basename(), "show": feed.folder().get_base_dir().get_file(),
		"seed": feed.folder().get_file().to_int(), "at": snappedf(at, 0.01)}


func _feed() -> EpisodeFeed:
	return _workspace.call(&"episode_feed") as EpisodeFeed if _workspace != null and _workspace.has_method(&"episode_feed") \
		else null


func _process(delta: float) -> void:
	_look_in -= delta
	if _look_in > 0.0 or _busy:
		return
	_look_in = LOOK_S
	_look()


# One look at what plays, where the paper has no picture of it: the best is remembered, and kept once the show is over or left.
func _look() -> void:
	var feed := _feed()
	var of := title_now() if feed != null and not feed.folder().is_empty() else ""
	var playing := bool(Director.away.state.get("playing", false)) if Director.away != null else Spectrum.transport_playing()
	var long := float(Director.away.state.get("length", 0.0)) if Director.away != null else Spectrum.scrub_length()
	var over := long > 0.0 and position_now() > long - LOOK_S * 1.5
	if not _of.is_empty() and (of != _of or over):
		_keep_best(over)
	if of != _of:
		_of = of
		_forget()
	if of.is_empty() or not playing or over or not bool(_block.get(AUTO, true)) or paper().is_empty() or has_one(of):
		return
	var image := stage_picture()
	if image == null or image.is_empty():
		return
	var at := position_now()
	var mine := image.duplicate() as Image
	_busy = true
	var grade := float(await Workers.away(func() -> float: return Portfolio.graded(mine), "a picture graded", 0.0))
	if not is_instance_valid(self):
		return
	_busy = false
	if of != _of:
		return
	_looks += 1
	if grade > _best_grade:
		_best_grade = grade
		_best = mine
		_best_title = of
		_best_line = line_at(at)
		_best_facts = facts()
		_best_from = from_at(at)


## Whether the paper has a picture of what is called [param title].
func has_one(title: String) -> bool:
	return Portfolio.shown(paper()).any(func(e: Dictionary) -> bool: return String(e["title"]) == title)


func _keep_best(over: bool) -> void:
	if _best != null and (over or _looks >= ENOUGH) and not has_one(_best_title):
		_keep(_best, _best_title, _best_line, _best_facts, _best_from)
	_forget()


func _forget() -> void:
	_best = null
	_best_grade = 0.0
	_looks = 0


# (its file is written and the picture shrunk on a worker: a show plays beside it)
func _keep(image: Image, title: String, line: String, counted: Dictionary, from: Dictionary) -> void:
	var to := paper()
	if to.is_empty():
		_say("There is no paper to keep it in: a markdown file in the research folder.")
		return
	if image == null or image.is_empty():
		_say("The stage shows nothing yet.")
		return
	var mine := image.duplicate() as Image
	_take.disabled = true
	_busy = true
	var why := String(await Workers.away(func() -> String: return Portfolio.add(to, mine, title, line, counted, from), "a picture kept", "It could not be kept."))
	if not is_instance_valid(self):
		return
	_busy = false
	_take.disabled = false
	_say(why if not why.is_empty() else "Kept: %s, %s" % [title, line])
	_fill()


func _say(text: String) -> void:
	_said.text = text
	_said.visible = not text.is_empty()


func _offer() -> void:
	_papers = Portfolio.papers()
	var said := String(_block.get(PAPER, ""))
	if not said.is_empty() and not _papers.has(said):
		_papers.append(said)
	_paper.clear()
	for p in _papers:
		_paper.add_item(p.get_file().get_basename().capitalize())
	_paper.select(maxi(_papers.find(said), 0) if not _papers.is_empty() else -1)
	_paper.visible = not _papers.is_empty()
	_take.disabled = _papers.is_empty()
	if _papers.is_empty():
		_say("No paper here: a markdown file in the research folder.")


func _fill() -> void:
	for c in _list.get_children():
		c.queue_free()
	var all := Portfolio.shown(paper())
	all.reverse()
	for e in all:
		var entry := EntryCard.new(String(e["title"]), String(e["line"]), "Click to select it, again to see it whole.")
		var pic := TextureRect.new()
		pic.custom_minimum_size = Vector2(THUMB, THUMB)
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		entry.set_picture(pic)
		entry.on_open = _open.bind(e)
		_list.add_child(entry)
		_show_small(pic, String(e["path"]))


# Picture file [param path] read and shrunk on a worker, then shown in [param pic].
func _show_small(pic: TextureRect, path: String) -> void:
	var image := await Workers.away(_small.bind(ProjectSettings.globalize_path(path)), "a picture read") as Image
	if image != null and is_instance_valid(pic):
		Comings.picture(pic, ImageTexture.create_from_image(image))


static func _small(path: String) -> Image:
	var image := Image.load_from_file(path) if FileAccess.file_exists(path) else null
	if image == null or image.is_empty():
		return null
	var by := float(THUMB) / maxf(image.get_width(), image.get_height())
	image.resize(maxi(roundi(image.get_width() * by), 1), maxi(roundi(image.get_height() * by), 1), Image.INTERPOLATE_BILINEAR)
	return image


func _open(e: Dictionary) -> void:
	if _window == null:
		_window = PictureWindow.new()
		add_child(_window)
	_window.fill(String(e["title"]), String(e["path"]), String(e["line"]), 0, 1)
	_window.open_over(self)
