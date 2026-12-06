extends Node
class_name PictureRefine

## PictureRefine - Refine… on a painted picture, for every card that shows pictures (the Pictures card's [IllustrationPanel], the
## Reference card): the words docked into the window the picture is shown whole in ([PropRefine], [RefineDock]), and the
## painter changing only what the author says ([method Illustrations.refine]) into a new version, shown at once, the one it was
## made from kept as the version before. While it works, its painter's line is said in the Refine, open or folded, and under the
## picture where its window shows it ([method said_for] says it again as the window opens).
##
## Its owner shows the picture whole (`show`: `(im) -> PictureWindow`, the window's meta `key` the picture's key) and says which
## window that is (`preview`: `() -> PictureWindow` or null). It looks at the painter itself, only while one works; one refine
## at a time.

## A refine began or ended: what lists the picture's versions draws them again.
signal changed

var _show: Callable          # (im) -> PictureWindow: the picture shown whole
var _preview: Callable       # () -> PictureWindow or null: the owner's window
var _window: PropRefine = null
var _im := {}                # the picture it is open on
var _refining := ""          # the picture being refined, while its painter works
var _at := 0                 # which version it is refined from
var _n := 0                  # how many versions it had when asked
var _said := ""              # the last line said of a refining...
var _said_of := ""           # ...and the picture it was said of


func _init(show: Callable, preview: Callable) -> void:
	_show = show
	_preview = preview
	set_process(false)


## Refine… for picture [param im]: the words opened docked beside it, or folded where they stand open on it. Grayed with nothing
## painted ([param has_one]) to refine.
func button(im: Dictionary, has_one: bool) -> Button:
	var b := Button.new()
	b.text = "Refine…"
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = ("Have the painter change only what you say in the picture shown - a hand, a face, a thing held - and keep "
		+ "the rest. It makes a new version, shown at once; the one it was made from stays a version before it.")
	if not has_one:
		b.tooltip_text = "Nothing painted yet, so nothing to refine."
	b.disabled = not has_one or Illustrations.read_only()
	b.toggle_mode = true
	b.set_pressed_no_signal(_open_on(String(im["key"])))
	b.pressed.connect(func() -> void: _toggle(im, b))
	return b


## What was last said of picture [param key]'s refining, "" for nothing: said under it as its window opens.
func said_for(key: String) -> String:
	return _said if key == _said_of else ""


## The picture being refined, "" for none.
func refining() -> String:
	return _refining


func _process(_delta: float) -> void:
	_follow()


# Whether the words stand open on picture [param key].
func _open_on(key: String) -> bool:
	return _window != null and is_instance_valid(_window) and RefineDock.is_open(_window) and String(_im.get("key", "")) == key


func _toggle(im: Dictionary, b: BaseButton) -> void:
	if _open_on(String(im["key"])):
		_window.fold()
	else:
		_open(im)
	RefineDock.show_on(b, _window)


# The words opened on [param im], docked into the window its picture is shown whole in; its painter starts as the note's.
func _open(im: Dictionary) -> void:
	if _window == null or not is_instance_valid(_window):
		_window = PropRefine.new("picture", {"agent": Illustrations.backend(), "model": Illustrations.painter_model(),
			"effort": Illustrations.painter_effort()})
		add_child(_window)
		_window.asked.connect(_refine_asked)
		_window.stopped.connect(_stopped)
	var key := String(im["key"])
	if String(_im.get("key", "")) != key and _refining.is_empty():
		_window.say("")
	_im = im
	_window.open_for(short(String(im.get("prompt", ""))), _show.call(im))
	_window.working(_refining == key)


# Refining asked for: the picture shown handed to the painter picked, with the author's words.
func _refine_asked(direction: String, pick: Dictionary) -> void:
	if not _refining.is_empty():
		return
	var key := String(_im.get("key", ""))
	var at := Illustrations.current_index(key)
	var err := Illustrations.refine(_im, direction, pick)
	if not err.is_empty():
		_window.say("Not refined: %s." % err)
		return
	_refining = key
	_at = at
	_n = Illustrations.versions(key).size()
	set_process(true)
	_window.working(true)
	_say(key, "Starting…")
	# asked, the words fold away as a prop's do: the painter is followed under the picture, and Refine… opens them again, Stop
	# and all
	_window.set_direction("")
	_window.fold()
	if _shown(key) != null:
		_show.call(_im)
	changed.emit()


func _stopped() -> void:
	if _refining.is_empty():
		return
	var stopped := _refining
	Illustrations.stop([_refining])
	_refining = ""
	set_process(false)
	_window.working(false)
	_say(stopped, "Stopped: nothing was added.")
	changed.emit()


# While a picture is refined, its painter's line said; once it ends, what came of it, and the new version shown where its window
# shows that picture.
func _follow() -> void:
	if _refining.is_empty():
		set_process(false)
		return
	var key := _refining
	if Illustrations.status(key) in ["queued", "running"]:
		var doing := Illustrations.activity(key)
		_say(key, (doing.capitalize() if doing == "waiting its turn" else "A painter is refining it: " + doing) + "…"
			if not doing.is_empty() else "Working…")
		return
	_refining = ""
	set_process(false)
	if _window != null and is_instance_valid(_window):
		_window.working(false)
	var n := Illustrations.versions(key).size()
	if n > _n:
		_say(key, "Made version %d from version %d. It is shown now; ‹ previous steps back to the one before." % [n, _at + 1])
		if _shown(key) != null:
			_show.call(_im)
	else:
		var why := Illustrations.error_of(key)
		_say(key, "Not refined: %s." % (why if not why.is_empty() else "the painter made nothing"))
	changed.emit()


# [param line] said of picture [param key]'s refining: in the Refine, and under the picture where its window shows it - kept, so
# the window opened on it again says it still.
func _say(key: String, line: String) -> void:
	_said = line
	_said_of = key
	if _window != null and is_instance_valid(_window):
		_window.say(line)
	var w := _shown(key)
	if w != null:
		w.say(line)


# The owner's window where it stands open on picture [param key], else null.
func _shown(key: String) -> PictureWindow:
	var w: Variant = _preview.call()
	if not (w is PictureWindow) or not is_instance_valid(w):
		return null
	var pw := w as PictureWindow
	return pw if pw.visible and String(pw.get_meta("key", "")) == key else null


## [param words] cut to a title's length.
static func short(words: String) -> String:
	var w := words.strip_edges()
	return w if w.length() <= 48 else w.left(47).strip_edges() + "…"
