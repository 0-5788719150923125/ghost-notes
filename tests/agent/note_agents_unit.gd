extends "res://tests/unit_ok_case.gd"

## note_agents_unit - who does each job agents do for a note ([NoteAgents]): its roles, what the note open holds, and what a note
## kept on the cards that chose its agents before moved into its `agents:` block. No tree, no Settings, no agent.
##
##   a unit of tests/agent/agent_units_check.gd (`-- --only=note_agents_unit`)
##
## - Every role's row has a label, a blurb and a kind whose registry holds its default agent (the assistant's is Off); only the
##   assistant is the app's.
## - A note that sets nothing has every role at its default; one taken sets what it names and nothing else; a choice the role's
##   registry cannot do (a painter as the writer, a name of nothing) is the default (control: one it can is kept whole). Another
##   note taken holds none of the last's.
## - The block a note keeps names every role of the note's whole and never the app's; the defaults name the same roles.
## - An unknown role is reported once and answered with the writer's default (control: a known one is not reported).
## - Adopted: each old card's agent, model and effort moves into its roles and out of the old block (the Direction's writer the
##   Writer, which refines a note's words); a role two cards chose takes
##   the first listed; a role the note's own block sets keeps it; a choice that is the role's default writes nothing, and a note
##   with nothing to move gets no block (controls); an agent the role cannot do moves nothing.


func _init() -> void:
	_rows()
	_held()
	_kept()
	_unknown()
	_adopted()
	NoteAgents.take(null)
	print("note_agents_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _rows() -> void:
	var bad: Array = []
	for r: String in NoteAgents.ROLES:
		var row: Dictionary = NoteAgents.ROLES[r]
		var reg := NoteAgents.agents_of(r)
		var a := String(row.get("agent", ""))
		if String(row.get("label", "")).is_empty() or String(row.get("blurb", "")).is_empty() or reg.is_empty() \
				or not NoteAgents.KINDS.has(String(row.get("kind", ""))) or (not a.is_empty() and not reg.has(a)) \
				or (a.is_empty() and not NoteAgents.is_app(r)):
			bad.append(r)
	_ok(bad.is_empty(), "every role has a label, a blurb, a kind and a default its registry holds (%s)" % str(bad))
	var app: Array = NoteAgents.ROLES.keys().filter(func(r: String) -> bool: return NoteAgents.is_app(r))
	_ok(app == ["assistant"] and NoteAgents.APP_SECTIONS.has("assistant"), "only the assistant is the app's (%s)" % str(app))


func _held() -> void:
	NoteAgents.take(null)
	_ok(NoteAgents.pick("writer") == {"agent": "claude", "model": "", "effort": ""}
		and NoteAgents.pick("painter") == {"agent": "codex", "model": "", "effort": ""},
		"a note that sets nothing has every role at its default")
	NoteAgents.take({"writer": {"agent": "codex", "model": "m", "effort": "high"}, "painter": {"agent": "claude"},
		"rigger": {"agent": "nothing at all"}, "assistant": {"agent": "codex_cli"}, "nope": {"agent": "claude"}})
	_ok(NoteAgents.pick("writer") == {"agent": "codex", "model": "m", "effort": "high"},
		"control: a choice the role can do is kept whole")
	_ok(NoteAgents.pick("painter") == NoteAgents.default_of("painter"), "a writer named as the painter is the painter's default")
	_ok(NoteAgents.pick("rigger") == NoteAgents.default_of("rigger"), "a name of nothing is the role's default")
	_ok(NoteAgents.pick("designer") == NoteAgents.default_of("designer"), "a role the note does not name is its default")
	_ok(not NoteAgents.told("nope"), "a role a block names that is no role is left, never asked for")
	NoteAgents.choose("designer", {"agent": "grok", "model": "", "effort": "low"})
	_ok(NoteAgents.pick("designer") == {"agent": "grok", "model": "", "effort": "low"}, "a role chosen is held")
	NoteAgents.take({"rigger": {"agent": "grok"}})
	_ok(NoteAgents.pick("writer") == NoteAgents.default_of("writer") and NoteAgents.pick("designer")
		== NoteAgents.default_of("designer")
		and NoteAgents.pick("rigger")["agent"] == "grok", "another note taken holds none of the last's")


func _kept() -> void:
	NoteAgents.take({"sound_designer": {"agent": "codex", "model": "", "effort": "low"}})
	_ok(NoteAgents.pick("composer")["effort"] == "low" and not NoteAgents.block().has("sound_designer"),
		"a role kept under its older key is read as the role it became, and written under its new one")
	NoteAgents.take({"composer": {"agent": "codex", "model": "", "effort": "medium"}})
	var b := NoteAgents.block()
	var note_roles: Array = NoteAgents.ROLES.keys().filter(func(r: String) -> bool: return not NoteAgents.is_app(r))
	_ok(b.keys() == note_roles and not b.has("assistant"), "the block names every role of the note's, never the app's (%s)"
		% str(b.keys()))
	_ok(b["composer"] == {"agent": "codex", "model": "", "effort": "medium"} and b["writer"]
		== NoteAgents.default_of("writer"),
		"each written whole, as chosen")
	_ok(NoteAgents.note_defaults().keys() == note_roles, "the defaults name the same roles")


func _unknown() -> void:
	_ok(NoteAgents.pick("scribe") == NoteAgents.default_of("writer") and NoteAgents.told("scribe"),
		"an unknown role is reported and answered with the writer's default")
	_ok(not NoteAgents.told("writer"), "control: a known role is not reported")


func _adopted() -> void:
	var old := {
		"table": {"show": "s", "writer": "codex", "writer_model": "m1", "writer_effort": "high", "painter": "grok"},
		"cartoon": {"writer": "grok", "writer_model": "", "writer_effort": "low"},
		"sound": {"designer": {"agent": "codex", "model": "", "effort": "low"}, "songs": []},
		"youtube": {"thumbnail_writer": "claude", "thumbnail_writer_model": "", "thumbnail_writer_effort": ""},
		"direction": {"text": "Words.", "writer": "grok"},
	}
	var got := NoteAgents.adopted(old)
	var own: Dictionary = got.get(NoteAgents.KEY, {})
	_ok(own.get("writer") == {"agent": "codex", "model": "m1", "effort": "high"},
		"the table's writer is the note's Writer, model and effort too")
	_ok(own.get("painter") == {"agent": "grok", "model": "", "effort": ""}, "the table's painter is its Painter")
	_ok(own.get("rigger") == {"agent": "grok", "model": "", "effort": "low"},
		"a role two cards chose takes the first listed: the cartoon's writer rigs, the table's writes")
	_ok(own.get("composer") == {"agent": "codex", "model": "", "effort": "low"} and not own.has("refiner"),
		"the Sound card's designer moves into its role, and the Direction's writer is the Writer the table's came first for")
	var direction := NoteAgents.adopted({"direction": {"text": "Words.", "writer": "grok", "writer_effort": "high"}})
	_ok((direction[NoteAgents.KEY] as Dictionary).get("writer") == {"agent": "grok", "model": "", "effort": "high"},
		"the Direction's writer alone is the note's Writer, which refines its words")
	var t: Dictionary = got["table"]
	_ok(t == {"show": "s"} and not (got["cartoon"] as Dictionary).has("writer") and got["sound"] == {"songs": []}
		and not (got["youtube"] as Dictionary).has("thumbnail_writer") and got["direction"] == {"text": "Words."},
		"each old key leaves its block, and only those (%s)" % str(got))
	_ok(not own.has("designer"), "a role no card chose is not written")
	_ok((old["table"] as Dictionary).has("writer"), "the blocks handed are left as they were")
	var kept := NoteAgents.adopted({NoteAgents.KEY: {"writer": {"agent": "grok", "model": "", "effort": ""}},
		"table": {"writer": "codex"}})
	_ok(kept[NoteAgents.KEY]["writer"]["agent"] == "grok" and not (kept["table"] as Dictionary).has("writer"),
		"a role the note's own block sets keeps it, and the old key still leaves")
	var plain := NoteAgents.adopted({"table": {"writer": "claude", "writer_model": "", "writer_effort": ""}, "voice": {}})
	_ok(not plain.has(NoteAgents.KEY) and not (plain["table"] as Dictionary).has("writer"),
		"control: a choice that is the role's default writes no block")
	var none := NoteAgents.adopted({"voice": {}, "text": {"x": 1}})
	_ok(none == {"voice": {}, "text": {"x": 1}}, "control: a note with nothing to move is unchanged")
	var wrong := NoteAgents.adopted({"illustrations": {"painter": "claude"}})
	_ok(not wrong.has(NoteAgents.KEY), "an agent the role cannot do moves nothing")
