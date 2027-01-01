extends VBoxContainer
class_name AgentsAtWork

## AgentsAtWork - the Agents card seen from its other end: on the note's card each role is who does it, here each is what it is
## doing. An entry a role ([constant NoteAgents.ROLES]), framed by how it stands, its line what it does now or did last; a click
## opens it to what it is at, what waits behind that, and what it did lately - the words it said, the picture it made, why one
## failed. What the role is for and who does it are on hover over its name. One with nothing to say is its name alone.
## Nothing is set here.
##
## IT RUNS UPWARD, as a feed does that pushes what is past away from you: an entry's name is at its foot, what it does now stands
## over that, and each older thing over the one after it.
##
## THE ENTRIES ARE THE BACK OF THE NOTE'S CARDS: each stands against the window's edge (the right one where its layout is
## mirrored, [Accessibility]), what is on it lying from there inward, the open one highest and the rest under it, those with the
## most to say first ([constant ORDER]) and those at rest lowest, alike ones in the note's order turned round. One at work, waiting, open
## or done in the last [constant FRESH_S] is out, whole; every other is tucked under those in the [member fan], only its name at
## its foot showing, deeper ones further back; a role with no job to show is not shown at all. A click brings one out. Whoever
## scrolls the rest takes the fan and stands it beneath.
##
## WHAT THE NOTE MAKES STANDS HERE TOO ([PipelineCard], by [OpenPipeline]): each step in the entry of the role that
## makes it, what no agent makes in the Builder's ([constant BUILDER]), first of all, and the tally of it all at the panel's
## foot ([method PipelineCard.bar]).
##
## Read from [AgentJobs], once a second while it is seen. A role whose runs are not jobs of that queue (the Assistant's) is
## told by its owner: [method tell] its line, and what it opens to put in its [method card]'s `options`.
##
## Test: tests/agent/agents_at_work_unit.gd.

## The entry of what the app makes by itself, with no agent ([constant PipelineRow.BUILDER]), first of all.
const BUILDER := {PipelineRow.BUILDER: {"label": "Builder",
	"blurb": "What the app makes by itself, with no agent: places laid out, voices said, what plays warmed up. It costs the computer's time and no tokens."}}
## The colors a state is said in: the Pipeline's, so a role's border, its steps and the corner button agree.
const WORKING := OpenPipeline.RUNNING
const WAITING := Color(OpenPipeline.QUEUED, 1.0)
const DONE := OpenPipeline.MADE
const FAILED := OpenPipeline.FAILED
const REST := Color(0.55, 0.6, 0.7)
const STATES := {
	"running": {"glyph": "⚙", "color": WORKING},
	"queued": {"glyph": "⏳", "color": WAITING},
	"done": {"glyph": "✓", "color": DONE},
	"failed": {"glyph": "✕", "color": FAILED},
	"": {"glyph": "○", "color": REST},
}
## The states from the highest on the panel to the lowest.
const ORDER: Array[String] = ["running", "queued", "failed", "done", ""]
## Letters, larger than the note's own cards': this end is the nearer one.
const NAME_SIZE := 19
const LINE_SIZE := 13
const BODY_SIZE := 14
## How much further in a rib reaches at work or open than at rest.
const REACH := 40
## How much further back each card in the fan is than the one over it, and its letters.
const STEP := 12
const TUCKED_SIZE := 14
## How long one that has ended stays out (seconds).
const FRESH_S := 900
const ROLE := &"role"
## How long a rib takes to reach or draw back (seconds).
const REACHES := 0.22
## The edge every rib stands on: how thick it is drawn.
const SPINE := 5
## How many ended jobs an open entry lists, and how tall a picture stands there.
const SHOWN := 8
const PICTURE_TALL := 150.0
const PICTURE_WIDE := 420.0
const LOOK_S := 1.0
## Ribs on a solid ground: the show lies behind them.
const GROUND := Color(0.085, 0.09, 0.105, 0.96)

## An entry was opened or closed.
signal toggled(role: String, open: bool)

## The roles whose owner tells them ([method tell]).
var told: PackedStringArray = []
## Which entries are open, by role.
var held := {}
## Those with nothing on, tucked under one another.
var fan := UnderFan.new()
var _fresh := {}                 # role -> whether it ended something lately
var _moves := {}                 # role -> the Tween of its reach
var _turned := false             # the side the ribs were last drawn for
var _ribs := {}                  # role -> its MarginContainer
var _cards := {}                 # role -> its EntryCard
var _glyphs := {}                # role -> the Label of its state
var _states := {}                # role -> its state, a key of STATES
var _signs := {}                 # role -> which jobs its open entry was drawn from
var _lines := {}                 # a running job's id -> the AgentLogView of what it says
var _since := 0.0


func _init(by_owner: PackedStringArray = []) -> void:
	told = by_owner
	add_theme_constant_override("separation", 5)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(fan)
	for role: String in roles():
		_build(role)


func _ready() -> void:
	visibility_changed.connect(look)
	look()


func _notification(what: int) -> void:
	if what == NOTIFICATION_LAYOUT_DIRECTION_CHANGED and not _ribs.is_empty():
		_frame()
	# (the steps shown here are the note's, and outlive this panel)
	if what == NOTIFICATION_PREDELETE:
		for role: String in _cards:
			var steps := _steps(role)
			if steps != null and steps.get_parent() != null and is_ancestor_of(steps):
				steps.get_parent().remove_child(steps)


func _process(dt: float) -> void:
	_since += dt
	if _since >= LOOK_S and is_visible_in_tree():
		look()


## Every entry's role, the builder's first, then the note's agents' ([constant NoteAgents.ROLES]).
static func roles() -> Dictionary:
	return BUILDER.merged(NoteAgents.ROLES)


# What the open note's [PipelineCard] lists for [param role], null for nothing.
func _steps(role: String) -> VBoxContainer:
	var p := OpenPipeline.card
	if p == null or not (p.call(&"roles") as PackedStringArray).has(role):
		return null
	return p.call(&"list_of", role)


# How the builder stands, by what it makes: at work, waiting, failed, or at rest; and its line.
func _builder() -> Array:
	var p := OpenPipeline.card
	var rows: Array[PipelineRow] = []
	if p != null:
		rows = p.call(&"rows_of", PipelineRow.BUILDER)
	var how := ""
	for want: Array in [["running", "running"], ["queued", "queued"], ["failed", "failed"]]:
		if how.is_empty() and rows.any(func(r: PipelineRow) -> bool: return r.state == want[0]):
			how = want[1]
	var at := rows.filter(func(r: PipelineRow) -> bool: return r.state in ["running", "queued"])
	var line := "Nothing to make" if rows.is_empty() else ", ".join(at.map(func(r: PipelineRow) -> String: return r.label)) \
		if not at.is_empty() else "%d made of %d" % [rows.filter(func(r: PipelineRow) -> bool: return r.state == "made").size(),
		rows.filter(func(r: PipelineRow) -> bool: return PipelineRow.counted(r.state)).size()]
	return [how, line, not rows.is_empty()]


## Role [param role]'s entry.
func card(role: String) -> EntryCard:
	return _cards.get(role)


## How role [param role] stands, a key of [constant STATES].
func state(role: String) -> String:
	return String(_states.get(role, ""))


## Role [param role]'s entry said by its owner: how it stands ([constant STATES]) and its line.
func tell(role: String, how: String, line: String) -> void:
	var c: EntryCard = _cards[role]
	c.line_label.text = line
	GhostWave.on(c.line_label, how == "running")
	var row: Dictionary = STATES[how]
	var l: Label = _glyphs[role]
	l.text = String(row["glyph"])
	l.add_theme_color_override("font_color", row["color"])
	c.name_label.add_theme_color_override("font_color", (row["color"] as Color).lerp(Color.WHITE, 0.45))
	c.tint = Color(row["color"], 0.9 if how != "" else 0.5)
	if _states.get(role) != how or _out(role) != ((_ribs[role] as Control).get_parent() == self):
		_states[role] = how
		_stand(role)
	else:
		c.line_label.visible = _out(role) and not line.is_empty()
		c.tooltip_text = "" if _out(role) else line


## Role [param role]'s entry kept out of the [member fan] ([param on]), where its line is read, by its owner; said before [method
## tell].
func bring_out(role: String, on: bool) -> void:
	_fresh[role] = on


## Every entry brought up to what its agents do now.
func look() -> void:
	_since = 0.0
	if not is_visible_in_tree():
		return
	if _turned != is_layout_rtl():
		_frame()
	var by := {}
	for role: String in _cards:
		by[role] = [] as Array[AgentJobs.Job]
	for j in AgentJobs.going() + AgentJobs.lately():
		if by.has(j.role):
			(by[j.role] as Array[AgentJobs.Job]).append(j)
	var now := int(Time.get_unix_time_from_system())
	for role: String in _cards:
		if told.has(role):
			continue
		if role == PipelineRow.BUILDER:
			var b := _builder()
			tell(role, b[0], b[1])
			if (_ribs[role] as Control).visible != bool(b[2]):
				(_ribs[role] as Control).visible = b[2]
				_frame()
			if (_cards[role] as EntryCard).open:
				_fill(role, [] as Array[AgentJobs.Job], now)
			continue
		var jobs: Array[AgentJobs.Job] = by[role]
		_fresh[role] = not jobs.is_empty() and jobs[0].ended > 0 and now - jobs[0].ended < FRESH_S
		tell(role, standing(jobs), line_of(jobs, now))
		# (a role with nothing to show is not shown: one never used here takes no room)
		var offered := not jobs.is_empty() or (_cards[role] as EntryCard).open
		if (_ribs[role] as Control).visible != offered:
			(_ribs[role] as Control).visible = offered
			_frame()
		if (_cards[role] as EntryCard).open:
			_fill(role, jobs, now)


## How a role with [param jobs] (those going, then those that ended, newest first) stands.
static func standing(jobs: Array[AgentJobs.Job]) -> String:
	return jobs[0].state if not jobs.is_empty() else ""


## What a role with [param jobs] is doing at [param now], or did last, in a line.
static func line_of(jobs: Array[AgentJobs.Job], now: int) -> String:
	if jobs.is_empty():
		return ""
	var first := jobs[0]
	var running := jobs.filter(func(j: AgentJobs.Job) -> bool: return j.state == "running").size()
	var waiting := jobs.filter(func(j: AgentJobs.Job) -> bool: return j.state == "queued").size()
	var what := title_of(first)
	match first.state:
		"running":
			var doing := AgentJobs.activity(first.id)
			var more := PackedStringArray()
			if running > 1:
				more.append("%d more at work" % (running - 1))
			if waiting > 0:
				more.append("%d waiting" % waiting)
			return what + (" - " + doing if not doing.is_empty() else "") \
				+ (" · " + ", ".join(more) if not more.is_empty() else "")
		"queued":
			return what + " - waiting its turn" + (", and %d more" % (waiting - 1) if waiting > 1 else "")
		"failed":
			return "%s - failed %s: %s" % [what, ago(now - first.ended), first.error]
	return "%s - done %s" % [what, ago(now - first.ended)]


## What [param j] is for, as its title.
static func title_of(j: AgentJobs.Job) -> String:
	var t := j.label.replace("_", " ").strip_edges()
	return t.left(1).to_upper() + t.substr(1) if not t.is_empty() else "A picture" if j.role == "painter" else "Some words"


## [param s] seconds since, in words.
static func ago(s: int) -> String:
	if s < 60:
		return "just now"
	if s < 3600:
		return "%d min ago" % (s / 60)
	if s < 86400:
		return "%d h ago" % (s / 3600)
	var days := s / 86400
	return "%d day%s ago" % [days, "" if days == 1 else "s"]


## Who did [param j]: its agent, and its model and effort where they were chosen.
static func who(j: AgentJobs.Job) -> String:
	var out := PackedStringArray()
	if not j.agent.is_empty():
		out.append(Registry.label(NoteAgents.agents_of(j.role), j.agent))
	for s: String in [j.model, j.effort]:
		if not s.is_empty():
			out.append(s)
	return ", ".join(out)


# --- the ribs ------------------------------------------------------------------------------------

func _build(role: String) -> void:
	var rib := MarginContainer.new()
	var ground := PanelContainer.new()
	rib.add_child(ground)
	var c := EntryCard.new(Registry.label(roles(), role), "", Registry.blurb(roles(), role))
	c.name_label.add_theme_font_size_override("font_size", NAME_SIZE)
	c.line_label.add_theme_font_size_override("font_size", LINE_SIZE)
	c.line_label.modulate = Color(1, 1, 1, 0.8)
	# (two rows at most: its name and one line of how it stands)
	c.line_label.max_lines_visible = 1
	c.line_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	c.options.add_theme_constant_override("separation", 8)
	c.upward = true
	var glyph := Controls.label("○", NAME_SIZE)
	glyph.custom_minimum_size.x = 30
	glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	glyph.mouse_filter = Control.MOUSE_FILTER_PASS
	ground.add_child(c)
	_ribs[role] = rib
	_cards[role] = c
	_glyphs[role] = glyph
	c.set_picture(glyph)
	if not told.has(role):
		c.fill_on_open(func() -> void: pass)
	c.toggled.connect(func(on: bool) -> void:
		# (one entry open at a time: opening it closes the others)
		if on:
			for other: String in _cards:
				if other != role and (_cards[other] as EntryCard).open:
					open(other, false)
		held[role] = on
		_signs.erase(role)
		_stand(role)
		look()
		toggled.emit(role, on))
	rib.set_meta(ROLE, role)
	tell(role, "", "")


## Role [param role]'s entry opened or closed, as a click does.
func open(role: String, on := true) -> void:
	var c: EntryCard = _cards[role]
	if c.open != on:
		c.open = on
		c.toggled.emit(on)


## The entry of whoever is at work opened, the highest of them, else of whoever waits its turn; with nobody at either none is: what
## is finished is opened by a click. For who shows the panel, as it comes up.
func open_active() -> void:
	look()
	var at := ""
	for role: String in _cards:
		if state(role) in ["running", "queued"] and (_ribs[role] as Control).visible and (at.is_empty() or _ahead(role, at)):
			at = role
	for role: String in _cards:
		if role != at:
			open(role, false)
	if not at.is_empty():
		open(at)


# Whether [param role] is out of the fan: at work, waiting, open, or only just done.
func _out(role: String) -> bool:
	return (_cards[role] as EntryCard).open or state(role) in ["running", "queued"] or bool(_fresh.get(role, false))


# Whether [param a] stands higher than [param b]: the open one, then as [method _ahead] says.
func _higher(a: String, b: String) -> bool:
	var open_a := (_cards[a] as EntryCard).open
	return open_a if open_a != (_cards[b] as EntryCard).open else _ahead(a, b)


# Whether [param a] has more to say than [param b]: by its state, then the later in the note's order.
func _ahead(a: String, b: String) -> bool:
	var by := ORDER.find(state(a)) - ORDER.find(state(b))
	var order: Array = roles().keys()
	return by < 0 or (by == 0 and order.find(a) > order.find(b))


# Rib [param role] where it belongs: whole among those that are out, else tucked in the fan under them.
func _stand(role: String) -> void:
	var rib: MarginContainer = _ribs[role]
	var out := _out(role)
	var c: EntryCard = _cards[role]
	var home: Node = self if out else fan
	if rib.get_parent() != home:
		if rib.get_parent() != null:
			rib.get_parent().remove_child(rib)
		home.add_child(rib)
		if out and is_inside_tree():
			Comings.fade(rib)
	# (those out run down from the highest; a fan's first child is its deepest)
	var before := home.get_children().filter(func(n: Node) -> bool:
		return n != rib and n.has_meta(ROLE) and _higher(n.get_meta(ROLE), role) == out)
	if rib.get_index() != before.size():
		home.move_child(rib, before.size())
	c.bare = not out
	c.line_label.visible = out and not c.line_label.text.is_empty()
	c.tooltip_text = "" if out else c.line_label.text
	c.name_label.add_theme_font_size_override("font_size", NAME_SIZE if out else TUCKED_SIZE)
	(_glyphs[role] as Label).add_theme_font_size_override("font_size", NAME_SIZE if out else TUCKED_SIZE)
	_frame()


# Every rib drawn as it stands: on its edge, those in the fan drawing back from the inner end and darker, the deeper they lie.
func _frame() -> void:
	_turned = is_layout_rtl()
	var tucked := fan.get_children().filter(func(n: Node) -> bool: return (n as Control).visible)
	for role: String in _ribs:
		var rib: MarginContainer = _ribs[role]
		var out := rib.get_parent() == self
		var under := 0 if out else maxi(tucked.size() - tucked.find(rib), 1)
		var box := Controls.box(GROUND.darkened(minf(0.1 * under, 0.5)), 5)
		var color: Color = (STATES[state(role)] as Dictionary)["color"]
		box.border_color = Color(color, 1.0 if state(role) != "" else 0.55).darkened(minf(0.1 * under, 0.5))
		box.border_width_left = 0 if _turned else SPINE
		box.border_width_right = SPINE if _turned else 0
		box.shadow_color = Color(0, 0, 0, 0.45)
		box.shadow_size = 5
		box.shadow_offset = Vector2(0, 2)
		if not out:
			box.content_margin_top = UnderFan.OVER
			box.border_width_bottom = 1
		(rib.get_child(0) as PanelContainer).add_theme_stylebox_override("panel", box)
		rib.add_theme_constant_override("margin_right" if _turned else "margin_left", 0)
		_reach(role, REACH + STEP * (under - 1) if under > 0 else 0)


# Rib [param role] drawn back from the inner end by [param to].
func _reach(role: String, to: int) -> void:
	var rib: MarginContainer = _ribs[role]
	var side := "margin_left" if _turned else "margin_right"
	var was: Tween = _moves.get(role)
	if was != null:
		was.kill()
		_moves.erase(role)
	var from := rib.get_theme_constant(side)
	if from == to:
		return
	if not is_visible_in_tree():
		rib.add_theme_constant_override(side, to)
		return
	var t := rib.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_method(func(v: float) -> void: rib.add_theme_constant_override(side, roundi(v)), float(from), float(to), REACHES)
	_moves[role] = t


# --- what one opens to ---------------------------------------------------------------------------

# Role [param role]'s open entry over [param jobs]: made again where they are others than before, and else what is going said
# anew.
func _fill(role: String, jobs: Array[AgentJobs.Job], now: int) -> void:
	var sign := ("" if role == PipelineRow.BUILDER else NoteAgents.said(role)) + "|%s" % _steps(role)
	for j in jobs:
		sign += "|%s %s" % [j.id, j.state]
	if _signs.get(role) == sign:
		for j in jobs:
			if j.state == "running" and is_instance_valid(_lines.get(j.id)):
				(_lines[j.id] as AgentLogView).tell(_log(j), true)
		return
	_signs[role] = sign
	for id: String in _lines.keys():
		if not is_instance_valid(_lines[id]):
			_lines.erase(id)
	var box := (_cards[role] as EntryCard).options
	var blurb := Registry.blurb(roles(), role)
	(_cards[role] as EntryCard).set_tip(blurb if role == PipelineRow.BUILDER else "%s\n\n%s" % [blurb, NoteAgents.said(role)])
	var steps := _steps(role)
	if steps != null and steps.get_parent() != null:
		steps.get_parent().remove_child(steps)
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	if jobs.is_empty() and steps == null:
		box.add_child(quiet(blurb))
	var ended := 0
	for j in jobs:
		if j.ended > 0:
			ended += 1
			if ended > SHOWN:
				break
		box.add_child(_job(j, now))
	_upward(box)
	# (what it makes over what it did: the steps stand furthest from its name)
	if steps != null:
		box.add_child(steps)
		box.move_child(steps, 0)


# What stands on [param col] the other way round: its first at the foot.
static func _upward(col: Control) -> void:
	for c in col.get_children():
		if not c.is_queued_for_deletion():
			col.move_child(c, 0)


func _job(j: AgentJobs.Job, now: int) -> Control:
	var row: Dictionary = STATES[j.state]
	var frame := PanelContainer.new()
	var style := Controls.box(Color(1, 1, 1, 0.035), 4)
	style.set_content_margin_all(7)
	frame.add_theme_stylebox_override("panel", style)
	var col := Controls.column(3)
	frame.add_child(col)
	var head := Controls.row(8)
	for l: Label in [Controls.label(String(row["glyph"]), BODY_SIZE), Controls.words(title_of(j), BODY_SIZE)]:
		l.add_theme_color_override("font_color", (row["color"] as Color).lerp(Color.WHITE, 0.25))
		head.add_child(l)
	(head.get_child(1) as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(head)
	var by := PackedStringArray()
	# (one at work is its title and what it does: who does it is on hover)
	if j.state == "running":
		(head.get_child(1) as Label).tooltip_text = who(j)
		(head.get_child(1) as Label).mouse_filter = Control.MOUSE_FILTER_PASS
	if j.ended > 0:
		by.append(ago(now - j.ended))
		by.append("took " + Clock.text(float(j.ended - j.started)))
	if j.state != "running" and not who(j).is_empty():
		by.append(who(j))
	if not by.is_empty():
		col.add_child(quiet(" · ".join(by)))
	if j.state == "running":
		var l := AgentLogView.new()
		l.tell(_log(j), true)
		col.add_child(l)
		_lines[j.id] = l
	if not j.error.is_empty():
		var e := FoldedWords.new(j.error, 6, BODY_SIZE)
		e.add_theme_color_override("font_color", Color(1.0, 0.6, 0.55, 0.95))
		col.add_child(e)
	if not j.said.is_empty():
		col.add_child(FoldedWords.new(j.said, 5, BODY_SIZE))
	if not j.reports.is_empty():
		col.add_child(quiet("Left " + j.reports))
	if not j.picture.is_empty():
		_picture(col, j.picture)
	_upward(col)
	return frame


# What [param j] has said and does now.
static func _log(j: AgentJobs.Job) -> AgentLog:
	return AgentLog.of_words(AgentJobs.said(j.id), AgentJobs.activity(j.id))


# The picture at [param path] under [param col], read away from the app's thread and stood as it comes.
static func _picture(col: Control, path: String) -> void:
	var at := TextureRect.new()
	at.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	at.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	at.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	at.visible = false
	col.add_child(at)
	var read := func() -> Image:
		var img := Image.new()
		if not FileAccess.file_exists(path) or img.load(path) != OK or img.is_empty():
			return null
		var tall := int(PICTURE_TALL * 2.0)
		if img.get_height() > tall:
			img.resize(maxi(img.get_width() * tall / img.get_height(), 1), tall)
		return img
	var got: Variant = await Workers.away(read, "an agent's picture")
	if is_instance_valid(at) and got is Image:
		var img := got as Image
		at.custom_minimum_size = Vector2(img.get_size()) * minf(PICTURE_TALL / img.get_height(), PICTURE_WIDE / img.get_width())
		at.visible = true
		Comings.picture(at, ImageTexture.create_from_image(img))


## Small words beside what is said.
static func quiet(text: String) -> Label:
	var l := Controls.words(text, LINE_SIZE)
	l.add_theme_color_override("font_color", Color(0.6, 0.68, 0.8, 0.9))
	return l
