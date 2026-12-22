extends RefCounted
class_name NoteAgents

## NoteAgents - who does each job agents do for a note, by role ([constant ROLES]), and the choice the note open makes for each:
## `{agent, model, effort}`, kept in its `agents:` block and chosen on its Agents card, the one place a role is chosen. Every
## maker that hands a role work asks [method pick] as it hands it; a role the note does not set is its row's `agent`, with the
## CLI's own model and effort. A role marked `app` is every note's, kept in ghost.cfg (the assistant's `[assistant]`), never in a
## note.
##
## The note open's choices are held here, set as each note opens ([method take]: its block, or none), so no note runs with
## another's. [method adopted] moves what a note kept on the cards that chose its agents before into its block, once.
##
## The agents' registries are named by path ([constant KINDS]), so naming this compiles none of them.
##
## Test: tests/agent/note_agents_unit.gd.

## The block it keeps under a note's `ghost:` key.
const KEY := "agents"

## The roles, in the order the card lists them. `kind` names the registry its agents come from ([constant KINDS]); `agent` is the
## one a note that sets none has ("" for none: Off); `app` marks a role kept for every note.
const ROLES := {
	"writer": {"label": "Writer", "kind": "text", "agent": "claude",
		"blurb": "Writes the words a show is made of - an episode's plan, script and booklet, a cartoon's storyboard, what the references and a thumbnail say, an actor's footage labeled, a letter's sketches - looks at the pictures made, and talks the note's words over with you in their Refine…: the note's copies, the Direction, an episode's script."},
	"painter": {"label": "Painter", "kind": "image", "agent": "codex",
		"blurb": "Paints every picture the note has: the Pictures card's, an episode's, the references', a cartoon's sets and puppets, and the thumbnail."},
	"designer": {"label": "Designer", "kind": "text", "agent": "claude",
		"blurb": "Designs the things a show sets down - a prop, a role's make, a table and its cloths, a head's phrases, a pop-up's spreads, an ornament or a texture, a character's 3D figure - and refines them in a conversation."},
	"composer": {"label": "Composer", "kind": "text", "agent": "claude",
		"blurb": "Designs what is heard as numbers it listens to: each sound effect, a heard element round the scene, a studio act's sound, a delivery - and writes the songs composed for an episode."},
	"animator": {"label": "Animator", "kind": "text", "agent": "claude",
		"blurb": "Writes the actions 3D figures act - key poses on a timeline, for every figure of a class - and works on them with you in a figure's view, seeing each take on the figure."},
	"rigger": {"label": "Rigger", "kind": "text", "agent": "claude",
		"blurb": "Rigs each puppet from its drawings: cuts them off the paper, places the bones, joints, eyes and mouth, and checks that it moves as it should."},
	"assistant": {"label": "Assistant", "kind": "assistant", "agent": "", "app": true,
		"blurb": "Takes a note left in the feedback console (the backtick key) and makes the fix in the copy of Ghost Notes it runs from. Every note's, kept for the app: Off sends nothing."},
}

## The registry each kind of role takes its agents from, by path.
const KINDS := {
	"text": "res://src/agent/text_gen.gd",
	"image": "res://src/agent/image_gen.gd",
	"assistant": "res://src/agent/assistant_backends.gd",
}

## The section of ghost.cfg an `app` role is kept in, by role: its `backend`, `model` and `effort`.
const APP_SECTIONS := {"assistant": "assistant"}

## Where the cards that chose a note's agents before kept them, first first: `block`, the key the agent was under (its model and
## effort under `<key>_model` and `<key>_effort`, or the three in a map under it), and the roles it chose. A role two of them
## chose takes the first; one the note's own block already sets keeps it.
const OLD := [
	{"block": "table", "key": "writer", "roles": ["writer"]},
	{"block": "table", "key": "painter", "roles": ["painter"]},
	{"block": "cartoon", "key": "writer", "roles": ["writer", "rigger"]},
	{"block": "format", "key": "rigger", "roles": ["rigger"]},
	{"block": "format", "key": "writer", "roles": ["writer"]},
	{"block": "actor", "key": "writer", "roles": ["writer"]},
	{"block": "illustrations", "key": "painter", "roles": ["painter"]},
	{"block": "youtube", "key": "thumbnail_writer", "roles": ["writer"]},
	{"block": "youtube", "key": "thumbnail_painter", "roles": ["painter"]},
	{"block": "sound", "key": "designer", "roles": ["composer"]},
	{"block": "direction", "key": "writer", "roles": ["writer"]},
]

## Roles a note may still keep under an older key, by that key: read as the role they became.
const RENAMED := {"sound_designer": "composer"}

## Says a choice changed or another note opened: what shows a role draws it again.
class Feed extends RefCounted:
	signal changed

static var _feed: Feed = null
static var _held := {}           # the note open's choices: role -> {agent, model, effort}
static var _told := {}           # the unknown roles asked for, each reported once


## The feed that says a choice changed ([signal Feed.changed]).
static func feed() -> Feed:
	if _feed == null:
		_feed = Feed.new()
	return _feed


## The note now open's block [param block] (its `agents:`, or null for a note without one): every role it does not set at its
## row's default.
static func take(block: Variant) -> void:
	_held = {}
	if block is Dictionary:
		for k: Variant in block:
			var r := String(RENAMED.get(k, k))
			if ROLES.has(r) and not is_app(r) and block[k] is Dictionary and not (r != k and (block as Dictionary).has(r)):
				_held[r] = _choice((block[k] as Dictionary), r)
	feed().changed.emit()


## The block a note keeps: every role of the note's as it is chosen now, each written whole so a default changed later never
## changes it ([Defaults] drops what is the snapshot's).
static func block() -> Dictionary:
	var out := {}
	for r: String in ROLES:
		if not is_app(r):
			out[r] = pick(r)
	return out


## Who does role [param role] for the note open: `{agent, model, effort}` ("" model and effort: the CLI's own). An unknown role is
## an error, answered with the writer's default.
static func pick(role: String) -> Dictionary:
	if not _known(role):
		return default_of("writer")
	if is_app(role):
		return _app_pick(role)
	return (_held[role] as Dictionary).duplicate() if _held.has(role) else default_of(role)


## [param choice] (`{agent, model, effort}`) as who does [param role] for the note open: an `app` role's written to ghost.cfg as a
## person's change ([method Settings.write_by_hand]). An agent the role's registry has not is not taken.
static func choose(role: String, choice: Dictionary) -> void:
	if not _known(role):
		return
	var c := _choice(choice, role)
	if is_app(role):
		var st := Files.settings()
		if st == null:
			return
		var section := String(APP_SECTIONS[role])
		st.call("write_by_hand", section, "model", String(c["model"]))
		st.call("write_by_hand", section, "effort", String(c["effort"]))
		st.call("write_by_hand", section, "backend", String(c["agent"]))
	else:
		_held[role] = c
	feed().changed.emit()


## Who does role [param role] now, as a line said on hover where it works: its label, the agent, and its model and effort where
## they are chosen.
static func said(role: String) -> String:
	var c := pick(role)
	var a := String(c["agent"])
	var how := PackedStringArray()
	for k: String in ["model", "effort"]:
		if not String(c[k]).is_empty():
			how.append("%s %s" % [k, String(c[k])])
	var app := is_app(role)
	return "Done by %s %s: %s%s - chosen on %s Agents card." % ["the" if app else "the note's",
		Registry.label(ROLES, role), Registry.label(agents_of(role), a) if not a.is_empty() else "no one (Off)",
		(", " + ", ".join(how)) if not how.is_empty() else "", "any note's" if app else "its"]


## Whether an unknown role [param role] was asked for, and reported.
static func told(role: String) -> bool:
	return _told.has(role)


## Whether [param role] is a role; one that is not is reported, once.
static func _known(role: String) -> bool:
	if ROLES.has(role):
		return true
	if not _told.has(role):
		_told[role] = true
		push_error("NoteAgents: \"%s\" is no role (%s)" % [role, ", ".join(PackedStringArray(ROLES.keys()))])
	return false


## Role [param role] as a note that sets nothing has it.
static func default_of(role: String) -> Dictionary:
	return {"agent": String(Registry.field(ROLES, role, "agent", "")), "model": "", "effort": ""}


## Whether [param role] is every note's, kept for the app.
static func is_app(role: String) -> bool:
	return bool(Registry.field(ROLES, role, "app", false))


## The rows of the agents role [param role] may be done by: its kind's registry ([constant KINDS]).
static func agents_of(role: String) -> Dictionary:
	var path := String(KINDS.get(String(Registry.field(ROLES, role, "kind", "text")), ""))
	var script: GDScript = load(path) as GDScript if not path.is_empty() else null
	return script.get_script_constant_map().get("REGISTRY", {}) if script != null else {}


## What a note keeps of its roles where it says nothing ([Defaults]): every role of the note's at its row's default.
static func note_defaults() -> Dictionary:
	var out := {}
	for r: String in ROLES:
		if not is_app(r):
			out[r] = default_of(r)
	return out


## A note's blocks [param blocks] with what the cards that chose its agents before kept ([constant OLD]) moved into its `agents:`
## block: each choice that is not the role's default, and the old keys taken out. A copy; the note gets no `agents:` block where
## nothing moved into it and it had none.
static func adopted(blocks: Dictionary) -> Dictionary:
	var out := blocks.duplicate(true)
	var found := {}
	for row: Dictionary in OLD:
		var b: Variant = out.get(String(row["block"]))
		var k := String(row["key"])
		if not (b is Dictionary) or not (b as Dictionary).has(k):
			continue
		var v: Variant = b[k]
		var c := (v as Dictionary).duplicate() if v is Dictionary else {"agent": str(v),
			"model": str((b as Dictionary).get(k + "_model", "")), "effort": str((b as Dictionary).get(k + "_effort", ""))}
		for gone: String in [k, k + "_model", k + "_effort"]:
			(b as Dictionary).erase(gone)
		for r: String in row["roles"]:
			if not found.has(r) and not String(c.get("agent", "")).is_empty():
				found[r] = _choice(c, r)
	var own: Dictionary = (out[KEY] as Dictionary).duplicate(true) if out.get(KEY) is Dictionary else {}
	var moved := false
	for r: String in found:
		if not own.has(r) and found[r] != default_of(r):
			own[r] = found[r]
			moved = true
	if moved or out.get(KEY) is Dictionary:
		out[KEY] = own
	return out


## [param c] as role [param role] takes it: its agent where the role's registry has it, else the role's default and the CLI's own
## model and effort.
static func _choice(c: Dictionary, role: String) -> Dictionary:
	var a := str(c.get("agent", ""))
	if a.is_empty() and is_app(role):
		return {"agent": "", "model": "", "effort": ""}
	if not agents_of(role).has(a):
		return default_of(role)
	return {"agent": a, "model": str(c.get("model", "")), "effort": str(c.get("effort", ""))}


## An `app` role as ghost.cfg keeps it. A Claude assistant chosen before there was a model to choose runs Sonnet until another is.
static func _app_pick(role: String) -> Dictionary:
	var st := Files.settings()
	if st == null:
		return default_of(role)
	var section := String(APP_SECTIONS[role])
	var a := str(st.call("read", section, "backend", ""))
	var legacy := "sonnet" if role == "assistant" and a == "claude_cli" else ""
	return {"agent": a, "model": str(st.call("read", section, "model", legacy)),
		"effort": str(st.call("read", section, "effort", ""))}
