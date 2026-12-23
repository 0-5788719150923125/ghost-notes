extends "res://tests/unit_ok_case.gd"

## Every type an agent's tool names in what it takes is one a JSON Schema knows: each `TOOLS` table's `args` in src/agent/, and
## the report every job may make ([method AgentTools._tools_of]). A tool naming another is refused by the agent's side, and its
## whole toolset with it. Control: an argument typed "whole" is caught.

const KNOWN := ["string", "number", "integer", "boolean", "array", "object", "null"]


func _init() -> void:
	_ok(not _unknown({"seed": {"type": "whole"}}).is_empty(), "CONTROL: a type no JSON Schema knows is caught")
	var bad := PackedStringArray()
	var tables := 0
	for f in DirAccess.get_files_at("res://src/agent"):
		if not f.ends_with(".gd"):
			continue
		var tools: Variant = (load("res://src/agent".path_join(f)) as GDScript).get_script_constant_map().get("TOOLS")
		if not tools is Dictionary:
			continue
		for key: Variant in tools:
			var row: Variant = (tools as Dictionary)[key]
			if row is Dictionary and (row as Dictionary).get("args") is Dictionary:
				tables += 1
				for t in _unknown((row as Dictionary)["args"]):
					bad.append("%s %s: %s" % [f, key, t])
	_ok(tables > 5, "the tools' tables are read (%d)" % tables)
	var report: Dictionary = {}
	for d: Dictionary in AgentTools._tools_of(_NoTools.new()):
		if String(d["name"]) == AgentTools.REPORT:
			report = d["inputSchema"]
	_ok(not report.is_empty(), "the report's schema is read")
	for t in _unknown(report.get("properties", {})):
		bad.append("report: %s" % t)
	_ok(bad.is_empty(), "every tool's argument types are JSON Schema's (%s)" % ", ".join(bad))
	quit(0 if _fails == 0 else 1)


class _NoTools:
	extends RefCounted
	func list_tools() -> Array:
		return []


# The types under [param args] (an argument each, or an array's items) that no JSON Schema knows.
static func _unknown(args: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for k: Variant in args:
		var a: Variant = args[k]
		while a is Dictionary:
			var t := String((a as Dictionary).get("type", "string"))
			if not KNOWN.has(t):
				out.append("%s is %s" % [k, t])
			a = (a as Dictionary).get("items")
	return out
