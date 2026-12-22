extends RefCounted
class_name AgentsHere

## AgentsHere - what the agents do for the app, registered with it as it starts ([Asking]): a row each, told by what is asked for.
## With [method leave] they are gone, and the app goes on without them.
##
## It is compiled before the home screen is drawn, so what names a world (a designer, a painter of figures) is named by its path
## ([method Asking.register_at]), never by its class: tests/app/boot_reach_check.gd.
##
## Test: tests/agent/no_agent_check.gd.


## The one queue of agents' work ([AgentJobs]), as whoever asks sees it.
class Queue extends Asking.Jobs:
	func submit(spec: Dictionary) -> String:
		return AgentJobs.submit(spec)

	func state(id: String) -> String:
		return AgentJobs.state(id)

	func result(id: String) -> Dictionary:
		return AgentJobs.result(id)

	func activity(id: String) -> String:
		return AgentJobs.activity(id)

	func cancel(id: String) -> void:
		AgentJobs.cancel(id)

	func forget(id: String) -> void:
		AgentJobs.forget(id)

	func pump() -> void:
		AgentJobs.pump()

	func closed() -> String:
		return AgentJobs.NOT_HERE if AgentJobs.read_only() else ""

	func read_only() -> bool:
		return AgentJobs.read_only()

	func run(key: String, spec: Dictionary, tools: Object = null, said := Callable()) -> Dictionary:
		return await AgentJobs.run(key, spec, tools, said)

	func at_work(key: String) -> bool:
		return AgentJobs.at_work(key)

	func line_of(key: String) -> String:
		return AgentJobs.line_of(key)

	func error_of(key: String) -> String:
		return AgentJobs.error_of(key)

	func give_up(key: String) -> void:
		AgentJobs.give_up(key)


## The tools an agent works with beside a text, by what the text is of.
const TOOLS := {
	"delivery": "res://src/agent/delivery_tools.gd",
	"environment_sound": "res://src/agent/environment_sound_tools.gd",
	"feedback": "res://src/agent/feedback_tools.gd",
	"figure": "res://src/agent/figure_tools.gd",
	"figure_acting": "res://src/agent/figure_acting_tools.gd",
	"ornament": "res://src/agent/ornament_tools.gd",
	"prop": "res://src/agent/prop_tools.gd",
	"sound": "res://src/agent/sound_tools.gd",
	"song": "res://src/agent/song_tools.gd",
	"things": "res://src/agent/things_tools.gd",
}


## The tools served to a job that has no text of its own.
const SERVED := {
	"rigger": "res://src/agent/rigger_tools.gd",
	"surveyor": "res://src/agent/surveyor_tools.gd",
}


# The tools [param key], each of their fields set from [param told].
static func _tools(key: String, told: Dictionary) -> Object:
	var tools: Object = (load(String(TOOLS[key])) as GDScript).new()
	for field: String in told:
		tools.set(field, told[field])
	return tools


# What a rigger or a surveyor works with, served over ghost's MCP server to a job in [param dir].
static func _at_hand(key: String, dir: String, with: Array, told: Dictionary) -> Dictionary:
	var tools: AgentToolset = (load(String(SERVED[key])) as GDScript).callv("new", with)
	for field: String in told:
		tools.set(field, told[field])
	var url := AgentTools.open(dir, tools)
	return {"tools": tools, "url": url, "looks": tools.get("looks")} if not url.is_empty() else {}


static func _put_away(tools: AgentToolset, url: String) -> void:
	AgentTools.close(url)
	tools.release()


static func _painters() -> Dictionary:
	var out := {}
	for key: String in ImageGen.REGISTRY:
		out[key] = Registry.label(ImageGen.REGISTRY, key)
	return out


static func _no_painter(key: String) -> String:
	return "" if ImageGen.make(key).available() else "%s is not installed" % Registry.label(ImageGen.REGISTRY, key)


static func _agents_of(role: String) -> Dictionary:
	return {"writer": TextGen.REGISTRY, "painter": ImageGen.REGISTRY}.get(role, {})


static func _installed(role: String, key: String) -> bool:
	return ImageGen.make(key).available() if role == "painter" else TextGen.make(key).available()


# Model [param key] as [param agent]'s picker names it ("opus" is "Opus"), the key itself where it lists none.
static func _model_label(agent: String, key: String) -> String:
	var cls: Variant = Registry.field(TextGen.REGISTRY, agent, "backend", null)
	if cls is GDScript:
		for m: Variant in (cls as GDScript).call("models"):
			if String((m as Dictionary).get("key", "")) == key:
				return String((m as Dictionary)["label"])
	return key


## Registered, and gone as the app closes: a Callable still held as the engine shuts down crashes it.
static func register() -> void:
	_till_closed.call_deferred()
	Asking.take_jobs(Queue.new())
	Asking.register("who", NoteAgents.pick)
	Asking.register("who_said", NoteAgents.said)
	Asking.register("steps", func(of: ShowProducer) -> StepAsker: return AskedSteps.new(of))
	Asking.register("talk", WriterChat.at)
	Asking.register("talk_live", WriterChat.live)
	Asking.register("talks", func() -> Array: return WriterChat._live.values())
	Asking.register("tools", _tools)
	Asking.register("at_hand", _at_hand)
	Asking.register("put_away", _put_away)
	Asking.register("agents_answer", AgentJobs.answers)
	Asking.register("given_to", DraftTools.given_to)
	Asking.register("held_in", DraftTools.held_in)
	Asking.register("looks_of", AgentToolset.looks_of)
	Asking.register("agents_of", _agents_of)
	Asking.register("agent_installed", _installed)
	Asking.register("painters", _painters)
	Asking.register("no_painter", _no_painter)
	Asking.register("painter", ImageGen.make)
	Asking.register("doing", TextGen.status_of)
	Asking.register("effort_label", TextGen.effort_label)
	Asking.register("model_label", _model_label)
	Asking.register("count", TextGen.count)
	Asking.register("reports_said", AgentJobs.reports_said)
	Asking.register_at("design", "res://src/agent/role_design.gd", &"design")
	Asking.register_at("design_head", "res://src/agent/role_design.gd", &"head")
	Asking.register_at("design_stop", "res://src/agent/role_design.gd", &"stop")
	Asking.register_at("turnaround", "res://src/agent/turnaround_painter.gd", &"paint")
	Asking.register_at("turnaround_read", "res://src/agent/turnaround_painter.gd", &"read_again")
	Asking.register("draft_tools", DraftTools.of)
	Asking.register_at("scene_talk", "res://src/agent/scene_tools.gd", &"chat")
	Asking.register_at("living_talk", "res://src/agent/living_tools.gd", &"chat")
	Asking.register_at("figure_stages", "res://src/agent/figure_tools.gd", &"stages_said")


static func leave() -> void:
	Asking.clear()


# Deferred: a script run by itself may register before there is a tree.
static func _till_closed() -> void:
	var root := (Engine.get_main_loop() as SceneTree).root
	if not root.tree_exiting.is_connected(leave):
		root.tree_exiting.connect(leave)
