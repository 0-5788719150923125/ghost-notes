extends DesignChat
class_name SoundDesign

## SoundDesign - one sound being made and refined: the draft patch a designer works on through its tools
## ([SoundTools]), in a conversation ([DesignChat], kept in the sound's folder with rules/sound/designer.md), and what a turn
## leaves: a patch that changed and can be made is a new version of the sound ([method SoundEffects.add_version]), made into
## sound at once and played from then on, and kept in the library under the sound's name ([SoundLibrary]: one name, one sound,
## the newest made). Generate asks for it in the app's quiet conversation ([method generate], [method
## DesignChat.ask]); Refine… is a person's own conversation with the designer ([TextRefine]), which opens on their turns alone.
##
## The draft is the patch as JSON text, starting from the version used. A turn that leaves no valid patch keeps no version, and
## says why ([member error]).

var key := ""
var words := ""
## What the draft sounded like when last rendered.
var heard := {}

var _making := false


func _init(sound_key: String, sound_words: String, note_title := "") -> void:
	key = sound_key
	words = sound_words
	title = note_title
	var p := SoundEffects.patch_of(key)
	draft = JSON.stringify(p, "\t") if not p.is_empty() else ""
	_bind(SoundEffects.folder(key), "sound/designer", func(text: Object) -> Object:
		return Asking.ask("tools", ["sound", {"text": text, "key": key, "rendered": _heard}]), "composer")
	# what the app asked for, kept in the person's conversation before the app's had one of their own
	chat.set_aside(func(t: Dictionary) -> bool: return String(t.get("you", "")) == _make())


# What was rendered for the designer to hear, [param h]: heard here as it is.
func _heard(h: Dictionary) -> void:
	heard = h
	changed.emit()


## What the app asks the designer for: the sound made from its words.
func _make() -> String:
	return Rules.say("sound/designer.make", {"words": words})


## What the designer is told it works on: the system prompt's names (rules/sound/designer.md).
func about() -> Dictionary:
	var sources: Array = []
	for k: Variant in SoundEffects.SOURCES:
		sources.append({"key": k, "label": Registry.label(SoundEffects.SOURCES, k),
			"blurb": Registry.blurb(SoundEffects.SOURCES, k)})
	var fields: Array = []
	for k: Variant in SoundEffects.FIELDS:
		fields.append({"key": k, "label": Registry.label(SoundEffects.FIELDS, k),
			"blurb": Registry.blurb(SoundEffects.FIELDS, k)})
	return {"what": "the patch of a sound", "title": title, "words": words, "sources": sources, "fields": fields,
		"curve": SoundEffects.CURVE, "longest": "%d" % int(SoundEffects.LONGEST), "play": SoundEffects.PLAY}


## Whether a turn is under way, or a version is being made into sound.
func busy() -> bool:
	return super() or _making


## The sound made from its words by the designer [param pick] (`{agent, model, effort}`), asked by the app in its quiet
## conversation: its first turn, or a turn asking for it again where versions exist. "" once begun, else why not.
func generate(pick: Dictionary) -> String:
	error = ""
	var why := ask(_make(), pick, "made from its words")
	if not why.is_empty():
		error = why
		changed.emit()
	return why


## The turn that ended landed: what it went wrong with, and its draft, where it changed and can be made, a new version made
## into sound.
func _land() -> void:
	var last := last_turn()
	if not String(last.get("error", "")).is_empty():
		error = String(last["error"])
	var v := keep_draft()
	if v >= 0:
		make(v)


## The draft as a new version, where it changed and can be made: its index, -1 for none kept ([member error] says why, where
## something was wrong).
func keep_draft() -> int:
	var j := JSON.new()
	var p: Variant = j.data if not draft.strip_edges().is_empty() and j.parse(draft) == OK else null
	if not (p is Dictionary):
		if not draft.strip_edges().is_empty():
			error = "the patch the designer left is not valid JSON"
		return -1
	var why := problem(p)
	if not why.is_empty():
		error = why
		return -1
	if JSON.stringify(p) == JSON.stringify(SoundEffects.patch_of(key)):
		return -1
	return SoundEffects.add_version(key, words, p)


## Version [param v] made into sound (-1 the one used).
func make(v := -1) -> void:
	_making = true
	doing = "making the sound"
	changed.emit()
	var res: Dictionary = await SoundEffects.make(key, v, func(line: String) -> void:
		doing = line
		changed.emit())
	_making = false
	doing = ""
	if not bool(res.get("ok", false)):
		error = String(res.get("error", "the sound could not be made"))
	elif Library.writable():
		var why := SoundLibrary.keep(SoundLibrary.name_for(words), words, SoundEffects.patch_of(key),
			String(SoundEffects.made(key).get("wav", "")))
		if not why.is_empty():
			push_warning("ghost: sound %s - not kept in the library: %s" % [key, why])
	changed.emit()


## Why [param p] cannot be a sound's patch, "" when it can (what sound.py's own check would refuse, said before it is asked).
static func problem(p: Dictionary) -> String:
	if String(p.get("play", "")) != SoundEffects.PLAY:
		return "a patch is a recipe whose play is \"%s\"" % SoundEffects.PLAY
	var secs := float(p.get("secs", 0.0)) + float(p.get("tail", 0.0))
	if secs < 0.05 or secs > SoundEffects.LONGEST:
		return "the sound is %.1f s long; a sound is 0.05 to %d s" % [secs, int(SoundEffects.LONGEST)]
	var layers: Variant = p.get("layers")
	if not (layers is Array) or (layers as Array).is_empty():
		return "the patch has no layers"
	for ly: Variant in layers:
		if not (ly is Dictionary) or not SoundEffects.SOURCES.has(String((ly as Dictionary).get("source", "noise"))):
			return "a layer's source is none the patch knows"
	return ""
