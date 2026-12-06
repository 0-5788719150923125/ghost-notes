extends RefCounted
class_name TurnaroundPainter

## TurnaroundPainter - a character's turnaround painted over its stand-in ([StandInGuide]), so each of its five drawings is
## turned as the stand-in is, built to the character's proportions, and what it carries ([CarriedKit]) stays on its own side
## however it turns: how its words build it and what they carry are read by a writer first where those words were never read
## ([method CarriedKit.prompt]), the stand-in built to that build ([method FigureFit.fitted]) and carrying that kit is built on a
## worker and drawn as a guide, and the picture library paints it with the guide attached last ([method Illustrations.generate],
## its `guide`), told what the guide is and what each darker shape is (rules/cartoon/carried.yaml `turnaround`, `guide`).
## The Reference card's character sheets and the Animation format's are painted through it.
##
## [method paint] starts it and returns at once; it goes on by itself, a frame at a time, while [method working] says so and
## [method doing] what, and what the library paints after the turnaround waits for it meanwhile ([method
## Illustrations.making_ready]); [method error_of] says why one stopped. Nothing here runs in a read-only session.

## Where each character's guide is kept, by its picture's key.
const GUIDES := "user://library/carried/guides"
## What it says it is doing while its words are read.
const READING := "reading its build and what it carries"

static var _doing := {}          # key -> what it is doing
static var _errors := {}         # key -> why it stopped


## Character [param name]'s turnaround [param image] (a picture row, [method References.pictures_of]) painted over its stand-in,
## what [param words] carry read by [param writer] (`{agent, model, effort}`; {} the first writer) where they never were. "" once
## started, else why not.
static func paint(image: Dictionary, name: String, words: String, writer := {}) -> String:
	var key := String(image.get("key", ""))
	if Illustrations.read_only():
		return "this session is read-only (a render or a probe) - nothing is painted here"
	if key.is_empty():
		return "no picture to paint"
	if working(key) or Illustrations.status(key) in ["queued", "running"]:
		return ""
	_errors.erase(key)
	_doing[key] = READING
	Illustrations.making_ready(key, true)
	_ready_then_paint(image.duplicate(true), name, words, writer)
	return ""


## What [param words] carry read again by [param writer], kept for them: "" once started, else why not. Done when [method working]
## is false for [param key].
static func read_again(key: String, name: String, words: String, writer := {}) -> String:
	if Illustrations.read_only():
		return "this session is read-only (a render or a probe) - nothing is read here"
	if working(key):
		return ""
	_errors.erase(key)
	_doing[key] = READING
	_reread(key, name, words, writer)
	return ""


## Whether [param key]'s turnaround is being made ready to paint.
static func working(key: String) -> bool:
	return _doing.has(key)


## What it is doing for [param key], "" when nothing.
static func doing(key: String) -> String:
	return String(_doing.get(key, ""))


## Why [param key]'s turnaround stopped before it was painted, "" when it did not.
static func error_of(key: String) -> String:
	return String(_errors.get(key, ""))


## What a painter is told of a turnaround's guide carrying [param kit].
static func guide_text(kit: Array) -> String:
	var said := Rules.say("cartoon/carried.turnaround")
	if not kit.is_empty():
		said += "\n" + Rules.say("cartoon/carried.guide", {"carried": CarriedKit.told(kit)})
	return said


# [method _run], what is painted after the turnaround waiting until it is asked for or has stopped.
static func _ready_then_paint(image: Dictionary, name: String, words: String, writer: Dictionary) -> void:
	await _run(image, name, words, writer)
	Illustrations.making_ready(String(image["key"]), false)


static func _run(image: Dictionary, name: String, words: String, writer: Dictionary) -> void:
	var key := String(image["key"])
	var kit: Variant = CarriedKit.kept_for(words)
	var build: Variant = CarriedKit.build_for(words)
	if kit == null or build == null:
		var read: Variant = await _read(key, name, words, writer)
		if read == null:
			_doing.erase(key)
			return
		kit = (read as Dictionary)["kit"]
		build = (read as Dictionary)["build"]
	_doing[key] = "drawing its stand-in"
	var held: Array = kit
	var body: Dictionary = build
	var b: Dictionary = await Workers.away(func() -> Dictionary: return StandInGuide.built(held, body), "stand-in guide", {})
	var img: Image = null
	if b.has("fig"):
		img = await StandInGuide.turnaround(b)
		(b["fig"]["node"] as Node).queue_free()
	if img == null:
		_stop(key, "its stand-in was not drawn: %s" % String(b.get("error", "")))
		return
	var guide := GUIDES.path_join(key + ".png")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(GUIDES))
	var why := Files.save_image(img, guide)
	if not why.is_empty():
		_stop(key, "its guide was not kept: %s" % why)
		return
	image["guide"] = ProjectSettings.globalize_path(guide)
	image["guide_text"] = guide_text(held)
	_doing.erase(key)
	why = Illustrations.generate(image)
	if not why.is_empty():
		_errors[key] = why


static func _reread(key: String, name: String, words: String, writer: Dictionary) -> void:
	await _read(key, name, words, writer)
	_doing.erase(key)


# How [param words] build their character and what they carry, read by [param writer] and kept for them: `{kit, build}`; null
# (and why, for [param key]) where it was not read.
static func _read(key: String, name: String, words: String, writer: Dictionary) -> Variant:
	var asked := CarriedKit.prompt(name, words)
	var id := AgentJobs.submit({"kind": "text", "backend": String(writer.get("agent", "")), "tier": "fast",
		"dir": ProjectSettings.globalize_path(GUIDES.path_join("read_" + key)), "system": String(asked["system"]),
		"prompt": String(asked["prompt"]), "label": "how %s is built and what it carries" % name,
		"model": String(writer.get("model", "")),
		"effort": String(writer.get("effort", ""))})
	if id.is_empty():
		_errors[key] = "this session cannot start agents (read-only)"
		return null
	var tree := Engine.get_main_loop() as SceneTree
	while AgentJobs.state(id) in ["queued", "running"]:
		AgentJobs.pump()
		await tree.process_frame
	var res := AgentJobs.result(id)
	AgentJobs.forget(id)
	var kit: Variant = CarriedKit.from_reply(String(res.get("text", ""))) if bool(res.get("ok", false)) else null
	if kit == null:
		_errors[key] = "what it carries was not read: %s" % (String(res.get("error", "")).left(200) if not bool(res.get("ok",
			false)) else "the reply named nothing on the list")
		return null
	var build := CarriedKit.build_from_reply(String(res.get("text", "")))
	var why := CarriedKit.keep(words, kit, build)
	if not why.is_empty():
		_errors[key] = "what it carries was not kept: %s" % why
		return null
	return {"kit": kit, "build": build}


static func _stop(key: String, why: String) -> void:
	_errors[key] = why
	_doing.erase(key)
