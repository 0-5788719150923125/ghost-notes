extends VBoxContainer
class_name TimelineList

## TimelineList - the timeline open, as a list on the panel's Timeline card: every group and every item
## of the timeline editor open now ([constant TimelineDock.GROUP]: an episode's beats, acts and cues; a
## storyboard's entries, verbs and flags), in the order they come, each its time and its name; a row
## pressed picks it in the editor's inspector and moves the show there. The card is shown while an
## editor is open and hidden otherwise - the list follows the editor, never the other way: an editor tells
## the lists as it opens, closes or its items change ([method tell]).

## What its card is for, on the card's title bar and its chip ([member Card.blurb]).
const BLURB := "The open timeline as a list: every beat, cue or entry at its time. Press one to pick it and move the show there. Shown while a timeline is open."
const GROUP := &"timeline_lists"

var _editor: Node = null
var _seen := 0
var _rows: Array = []         # the rows' buttons, by item index


func _init() -> void:
	add_theme_constant_override("separation", 0)


func _ready() -> void:
	add_to_group(GROUP)
	refresh()


## Every list told that what the editor [param from] holds changed, opened or closed: each looks again once the frame's
## changes are in.
static func tell(from: Node) -> void:
	if from.is_inside_tree():
		from.get_tree().call_group_flags(SceneTree.GROUP_CALL_DEFERRED | SceneTree.GROUP_CALL_UNIQUE, GROUP, &"refresh")


## Every item of [param timeline] (`{groups: [{label, start, lanes: [{items}]}]}`) in the order it comes: each group, then its
## items - `{label, at (seconds of the timeline), kind ("group", "span" or "flag"), group, item}`.
static func items_of(timeline: Dictionary) -> Array:
	var out: Array = []
	var groups: Array = timeline.get("groups", [])
	for gi in groups.size():
		var g: Dictionary = groups[gi]
		out.append({"label": String(g["label"]), "at": float(g["start"]), "kind": "group", "group": gi})
		var its: Array = []
		for l: Variant in g["lanes"]:
			for it: Variant in (l as Dictionary)["items"]:
				its.append(it)
		its.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["at"]) < float(b["at"]))
		for it: Variant in its:
			out.append({"label": String((it as Dictionary).get("label", "")), "at": float(g["start"])
				+ float((it as Dictionary)["at"]),
				"kind": String((it as Dictionary)["kind"]), "group": gi, "item": it})
	return out


## What is open, looked at again: the card shown or hidden with it, the rows built again where its items changed.
func refresh() -> void:
	var ed := get_tree().get_first_node_in_group(TimelineDock.GROUP) if is_inside_tree() else null
	var items: Array = ed.call("timeline_items") if ed != null and ed.has_method("timeline_items") else []
	var card := Card.holding(self)
	if card != null:
		card.visible = ed != null and not items.is_empty()
	var h := hash([ed.get_instance_id() if ed != null else 0, JSON.stringify(items)])
	if h == _seen:
		return
	_seen = h
	_editor = ed
	show_items(items)


## [param items] ([method TimelineDock.timeline_items]) as rows: a group's a heading, an item's its time and name beneath it.
func show_items(items: Array) -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_rows = []
	for i in items.size():
		var e: Dictionary = items[i]
		var group := String(e.get("kind", "")) == "group"
		var b := Controls.button(("%s  %s" if group else "      %s  %s")
			% [Clock.text(float(e.get("at", 0.0))), String(e.get("label", ""))])
		b.flat = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.add_theme_font_size_override("font_size", 13 if group else 12)
		if not group:
			b.modulate = Color(1, 1, 1, 0.82)
		b.tooltip_text = "Pick %s in the timeline and go to it." % String(e.get("label", "it"))
		b.pressed.connect(press.bind(i))
		add_child(b)
		_rows.append(b)


## Row [param i] pressed: the editor picks it and the show goes there.
func press(i: int) -> void:
	if _editor != null and is_instance_valid(_editor) and _editor.has_method("pick_item"):
		_editor.call("pick_item", i)


## How many rows are shown.
func row_count() -> int:
	return _rows.size()
