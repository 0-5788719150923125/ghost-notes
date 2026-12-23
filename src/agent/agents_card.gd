extends VBoxContainer
class_name AgentsCard

## AgentsCard - the Agents component's card: who does each job agents do for the note, a row a role ([NoteAgents], [AgentPick]):
## the agent, the model it runs and how hard it thinks. It lists the roles the note's components hand work to ([method
## Components.roles_of]; the Format's narrowed to the format shown, [method Format.roles_of], a part that comes with others
## counted through them), the Writer (every note's words are refined by it), and under them the assistant every note shares. A
## role nothing uses now is kept and not shown; with no component handing a role work and no block of the note's own, the card
## stands away.
##
## Below the roles, the note's small agents ([SmallAgentsList], [SmallAgent]): small 3D agents that live in its world, listed as
## Props are, each generated, rolled and refined: those of the open episode, followed as it changes. They are kept as the block's
## `small` list, handed to the shows in the document's `agents` / `small` ([SmallAgentsPart]) and to a playing one as they change.
## The list shows where the format shown flies them or the note keeps some. Dragons a note kept as an Environment element are
## moved onto it once, as the note is read ([method SmallAgent.moved]): the note is saved with them here and the element gone.
##
## AN AGENT IS AN AGENT, WHEREVER IT IS KEPT: the list holds the note's and, while an episode is open, those the episode keeps of
## its own (what its Creatures step wrote, [Creatures]: its living things, each a designed thing of its as its body), listed
## together and changed alike; the note keeps its own, and each of the episode's a hand changes is kept back in its folder (one
## ticked for every episode becomes the note's). Under those, what lives laid out in its place - its birds, animals and people
## ([LivingRows]).
##
## It stands beside every component that names roles and is attached by itself with "+" ([method Components.stands_with]). It
## keeps the note's `agents:` block through [NoteAgents], which every maker asks as it hands work, and writes none until a role is
## chosen (or the note carries one): a note shown beside nothing that runs agents gets no block. The assistant's row is
## ghost.cfg's `[assistant]`, followed as it changes under it (Ctrl+Z). It follows the format as the Director resolves it.
##
## Test: tests/agent/agents_card_check.gd.

const KEY := "agents"
## The roles shown on every note that has the card: the Writer its words' Refine… is answered by, and the assistant.
const ALWAYS := ["writer", "assistant"]

var _attached: Array = []
var _workspace: Object = null
var _own := false                # the note carries its own block (attached with "+", or a role chosen)
var _rows := {}                  # role -> AgentPick
var _list: VBoxContainer
var _app_head: Label
var _syncing := false
var _card: Control = null
var _stood := true
var _format := ""
var _small: SmallAgentsList
var _dir := ""                     # the open episode's folder, where the agents it keeps of its own are ([Creatures])
var _seed := 0
var _kept_said: Array = []         # what was last read or kept there, and the note's own as last told
var _noted_said: Array = []
var _keeping := false
var _shelving := false             # whether the agents listed are about to be kept in the Dex ([method _shelve])
var _was: Array = []             # the small agents the note kept as it opened
var _moved: Array = []           # the dragons its Environment kept, moved onto them ([method SmallAgent.moved])


## The card for a note's panel ([method NoteCards.make]): from [param ctx], `attached` (the components the panel shows, else read
## off its `blocks`), `blocks` (the note's, as it opened) and `workspace` (told of a change).
static func for_note(ctx: Dictionary) -> AgentsCard:
	var c := AgentsCard.new()
	var blocks: Dictionary = ctx.get("blocks", {}) if ctx.get("blocks") is Dictionary else {}
	c._attached = Components.with_required(ctx.get("attached", Components.attached_of(blocks)) as Array)
	c._own = blocks.get(KEY) is Dictionary
	c._workspace = ctx.get("workspace")
	c._was = SmallAgent.list_of(blocks)
	c._moved = SmallAgent.moved(blocks)
	c._small.folder = String(ctx.get("folder", ""))
	c._small.title = String(ctx.get("path", "")).get_file().get_basename()
	c._noted_said = c._was
	c._small.show_list(c._was + c._moved)
	var living := LivingRows.on(c._workspace as ReadingPanel)
	c.add_child(living)
	c.move_child(living, c._small.get_index() + 1)
	if c._workspace is Object and is_instance_valid(c._workspace) and c._workspace.has_signal(&"episode_changed"):
		c._workspace.connect(&"episode_changed", c._episode_moved, CONNECT_DEFERRED)
		c._episode_moved()
	if not c._moved.is_empty():
		c._own = true
	var parts: Variant = c._workspace.get(&"document_parts") if c._workspace is Object and is_instance_valid(c._workspace) \
		else null
	if parts is Dictionary:
		var me: WeakRef = weakref(c)
		(parts as Dictionary)[KEY] = func() -> Dictionary:
			var card: AgentsCard = me.get_ref()
			return {KEY: card.document_block()} if card != null else {}
	return c


func _init() -> void:
	add_theme_constant_override("separation", 6)
	_list = Controls.column(4)
	add_child(_list)
	_small = SmallAgentsList.new()
	_small.changed.connect(_small_changed)
	add_child(_small)
	_app_head = Controls.label("Every note's", 11)
	_app_head.modulate = Color(1, 1, 1, 0.6)
	_app_head.tooltip_text = "Kept for the app, not this note: the same on every note's Agents card."
	_app_head.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_app_head)
	for r: String in NoteAgents.ROLES:
		var row := AgentPick.for_role(r)
		row.changed.connect(_chosen.bind(r))
		_rows[r] = row
		(self if NoteAgents.is_app(r) else _list as Node).add_child(row)
	NoteAgents.feed().changed.connect(_show)
	Director.resolved_format_changed.connect(_follow)
	visibility_changed.connect(func() -> void:
		if is_visible_in_tree():
			for r: String in _rows:
				(_rows[r] as AgentPick).mark_available())


func _ready() -> void:
	for k: String in ["backend", "model", "effort"]:
		Settings.watch(self, String(NoteAgents.APP_SECTIONS["assistant"]), k, _show)
	_follow()
	# (dragons moved from the Environment: the note saved with them here)
	if not _moved.is_empty():
		_touch.call_deferred()


# --- the block ---------------------------------------------------------------------------------------------------------

## The block for a document: every role of the note's as chosen ([method NoteAgents.block]); null while the note carries none and
## nothing was chosen, so a note this card only stands beside keeps no block.
func capture() -> Variant:
	if not _own:
		return null
	var b := NoteAgents.block()
	var noted := _noted()
	if not noted.is_empty():
		b[SmallAgent.KEY] = noted
	return b


## ...and back. Where it is the block the note opened with, the dragons moved from its Environment are added to its small agents
## again, until the note is saved with them.
func apply(block: Dictionary) -> void:
	_own = true
	NoteAgents.take(block)
	var small := SmallAgent.list_of({SmallAgent.BLOCK: block})
	if not _moved.is_empty() and small == _was:
		small = small + _moved
	_noted_said = small
	_small.show_list(small + _kept_said)
	_publish()
	_show()


## What the shows read of the card: the small agents in use, `{small}` ([SmallAgentsPart]).
func document_block() -> Dictionary:
	return {SmallAgent.KEY: SmallAgent.in_use(_noted())}


# The agents the note keeps: every one listed but those the open episode keeps of its own.
func _noted() -> Array:
	return _small.list.filter(func(a: Dictionary) -> bool: return a.get("kept") != SmallAgent.KEPT_EPISODE)


# ...and those it does, each kept for it alone.
func _kept() -> Array:
	return _small.list.filter(func(a: Dictionary) -> bool: return a.get("kept") == SmallAgent.KEPT_EPISODE)


## The episode open now, or a file of it, changed ([signal ReadingPanel.episode_changed]): its small agents listed.
func _episode_moved() -> void:
	if _workspace == null or not is_instance_valid(_workspace) or not _workspace.has_method(&"episode_feed"):
		return
	var feed: EpisodeFeed = _workspace.call(&"episode_feed")
	_small.episode = feed.seed() if feed != null else 0
	var dir := feed.folder() if feed != null else ""
	_small.dir = dir
	if dir != _dir:
		_keep_kept()
		_dir = dir
		_seed = _small.episode
	# (what the episode keeps of its own listed among the note's, read again as its file changes, unless a hand's change waits)
	if not _keeping:
		_kept_said = Creatures.of(dir).map(func(a: Dictionary) -> Dictionary:
			return a.merged({"kept": SmallAgent.KEPT_EPISODE, "only": _seed}, true))
		_small.show_list(_noted() + _kept_said)
	_show()


## The small agents' list, for a test.
func small_agents() -> SmallAgentsList:
	return _small


# Every agent listed kept in the Dex once a hand rests a moment, one name one agent ([method AgentLibrary.keep]).
func _shelve() -> void:
	_shelving = false
	for a: Dictionary in _small.list:
		var why := AgentLibrary.keep(a)
		if not why.is_empty() and Library.writable():
			push_warning("ghost: AgentsCard - %s was not kept in the Dex: %s" % [String(a.get("name", "")), why])


# The episode's own agents kept in its folder once a hand rests a moment (a slider dragged is one change).
func _keep_kept() -> void:
	if not _keeping:
		return
	_keeping = false
	_kept_said = _kept()
	var why := Creatures.keep(_dir, _kept_said)
	if not why.is_empty():
		push_warning("ghost: AgentsCard - the episode's agents were not kept: %s" % why)


# A hand changed the list: what the note keeps told to the note and the show, what the episode keeps written to its folder, and
# each agent kept in the Dex. One of the episode's ticked for every episode is the note's from then on.
func _small_changed() -> void:
	for a: Dictionary in _small.list:
		if a.get("kept") == SmallAgent.KEPT_EPISODE and not a.has("only"):
			a.erase("kept")
	if _kept() != _kept_said and not _keeping:
		_keeping = true
		get_tree().create_timer(0.4).timeout.connect(_keep_kept)
	if not _shelving:
		_shelving = true
		get_tree().create_timer(1.0).timeout.connect(_shelve)
	if _noted() == _noted_said:
		_show()
		return
	_noted_said = _noted()
	_moved = []
	_own = true
	_publish()
	_touch()
	_show()


## The playing show handed the small agents as they are now.
func _publish() -> void:
	if _workspace != null and is_instance_valid(_workspace) and _workspace.has_method(&"publish_live_block"):
		_workspace.call(&"publish_live_block", KEY, document_block())


## The note told it changed.
func _touch() -> void:
	if _workspace != null and is_instance_valid(_workspace) and _workspace.has_method(&"touch"):
		_workspace.call(&"touch")


# --- the rows ----------------------------------------------------------------------------------------------------------

## The roles in use now, in the roles' order: what the note's components hand work to ([method named]), and [constant ALWAYS].
func in_use() -> Array:
	var named := named()
	return NoteAgents.ROLES.keys().filter(func(r: String) -> bool: return named.has(r) or ALWAYS.has(r))


## The roles the note's components hand work to now, the Format's those of the format shown. A part that only comes with
## others (`comes_with`: the Pictures) hands work through them, never by itself: a format shown with no pictures paints none.
func named() -> Array:
	var out: Array = []
	for k: String in _attached:
		if not (Registry.field(Components.REGISTRY, k, "comes_with", []) as Array).is_empty():
			continue
		out.append_array(Format.roles_of(_format) if String(Registry.field(Components.REGISTRY, k, "roles_by", "")) == "format"
			else Components.roles_of(k))
	return out


## The row of role [param role], for a test.
func row(role: String) -> AgentPick:
	return _rows.get(role)


func _follow() -> void:
	_format = Director.resolved_format()
	_show()


## Whether the small agents are shown: where the format shown flies them, or the note keeps some.
func shows_small() -> bool:
	return not _small.list.is_empty() or Format.names_part(_format, "small_agents")


## Every row at its role's choice, shown while it is in use; the card stood while a component hands a role work, or the note
## keeps a block of its own.
func _show() -> void:
	_small.visible = shows_small()
	var used := in_use()
	_syncing = true
	for r: String in _rows:
		var row: AgentPick = _rows[r]
		row.visible = used.has(r)
		var c := NoteAgents.pick(r)
		if row.choice() != c:
			row.set_choice(String(c["agent"]), String(c["model"]), String(c["effort"]))
	_syncing = false
	_stand(_own or not named().is_empty())


func _chosen(role: String) -> void:
	if _syncing:
		return
	NoteAgents.choose(role, (_rows[role] as AgentPick).choice())
	if NoteAgents.is_app(role):
		return
	_own = true
	_touch()


## The card it stands on stood or put away, and its chip with it.
func _stand(shows: bool) -> void:
	if _card == null or not is_instance_valid(_card):
		_card = Card.holding(self)
	if _card == null or shows == _stood:
		return
	_stood = shows
	_card.visible = shows
	var at := _card.get_parent()
	while at != null and not (at is SidePanel):
		at = at.get_parent()
	if at != null and (at as SidePanel).card_row != null:
		(at as SidePanel).card_row.follow()


func _notification(what: int) -> void:
	if what == NOTIFICATION_ENTER_TREE:
		_card = null
		_stood = true
		_show.call_deferred()
