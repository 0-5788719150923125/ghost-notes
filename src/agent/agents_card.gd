extends VBoxContainer
class_name AgentsCard

## AgentsCard - the Agents component's card: who does each job agents do for the note, a row a role ([NoteAgents], [AgentPick]):
## the agent, the model it runs and how hard it thinks. It lists the roles the note's components hand work to ([method
## Components.roles_of]; the Format's narrowed to the format shown, [method Format.roles_of], a part that comes with others
## counted through them), the Writer (every note's words are refined by it), and under them the assistant every note shares. A
## role nothing uses now is kept and not shown; with no component handing a role work and no block of the note's own, the card
## stands away.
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


## The card for a note's panel ([method NoteCards.make]): from [param ctx], `attached` (the components the panel shows, else read
## off its `blocks`), `blocks` (the note's, as it opened) and `workspace` (told of a change).
static func for_note(ctx: Dictionary) -> AgentsCard:
	var c := AgentsCard.new()
	var blocks: Dictionary = ctx.get("blocks", {}) if ctx.get("blocks") is Dictionary else {}
	c._attached = Components.with_required(ctx.get("attached", Components.attached_of(blocks)) as Array)
	c._own = blocks.get(KEY) is Dictionary
	c._workspace = ctx.get("workspace")
	return c


func _init() -> void:
	add_theme_constant_override("separation", 6)
	_list = Controls.column(4)
	add_child(_list)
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


# --- the block ---------------------------------------------------------------------------------------------------------

## The block for a document: every role of the note's as chosen ([method NoteAgents.block]); null while the note carries none and
## nothing was chosen, so a note this card only stands beside keeps no block.
func capture() -> Variant:
	return NoteAgents.block() if _own else null


## ...and back.
func apply(block: Dictionary) -> void:
	_own = true
	NoteAgents.take(block)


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


## Every row at its role's choice, shown while it is in use; the card stood while a component hands a role work, or the note
## keeps a block of its own.
func _show() -> void:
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
	if _workspace != null and is_instance_valid(_workspace) and _workspace.has_method(&"touch"):
		_workspace.call(&"touch")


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
