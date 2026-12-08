extends RefCounted
class_name PropVersions

## PropVersions - where a section's props keep their versions and are refined ([PropSection.versions_of], [PropViewer]): a prop is
## kept by a name, and refining it adds a version beside the rest, which a person steps through and makes the one used - never
## another prop. The library's ([LibraryVersions]) is the one there is; these defaults keep none.
##
## A prop here is a section's [method PropSection.prop_of]: `{name, thing, materials, hash}`.


## The name prop [param prop] is kept or held as a draft by, by the hash of any of its versions; "" where it is neither.
func name_of(_prop: Dictionary) -> String:
	return ""


## Whether prop [param prop] can be refined: it is written as parts and materials (a thing a scene builds by code is not).
func refinable(_prop: Dictionary) -> bool:
	return false


## Prop [param prop] held as a draft where it is not kept yet - a home for its versions, kept by no one until a person keeps it -
## to be refined: `{name}`, or `{error}` saying why not.
func keep(_prop: Dictionary) -> Dictionary:
	return {"error": "nothing here keeps versions"}


## The versions of the prop kept as [param name], oldest first: each `{note, by, made, hash, name, line}` (the direction that made
## it, who did, when, what it is ([method ThingLibrary.hash_of]), and what it is called and said to be - the prop takes them when
## it is used).
func list(_name: String) -> Array:
	return []


## Version [param i] of [param name] called [param to] - the prop too, where it is the version used. "" done, else why not.
func name_version(_name: String, _i: int, _to: String) -> String:
	return "nothing here keeps versions"


## Prop [param prop] kept in the library a person has, said by [param line] - with every version it has where it is held as a
## draft already; one kept already is left as it is. "" done, else why not.
func keep_in_library(_prop: Dictionary, _line: String) -> String:
	return "nothing here keeps props"


## Whether [param name] is kept: in the library a person has, not a draft.
func kept(_name: String) -> bool:
	return false


## Which of [param name]'s versions is the one used, -1 for none.
func used(_name: String) -> int:
	return -1


## Version [param i] of [param name] built whole, to be turned ([method PropSection.model_of]'s shape) - by [param _shown]
## where its scene dresses it ([method PropSection.shown_as]); waits for it.
func model(_name: String, _i: int, _shown := Callable()) -> Dictionary:
	return {}


## The draft [param name]'s designer last rendered as it works (`{thing, materials, hash}`, [method DesignChat.show_draft]); {}
## for none.
func draft(_name: String) -> Dictionary:
	return {}


## Draft [param _d] ([method draft]) built whole, to be turned, as [method model] builds a version.
func draft_model(_d: Dictionary, _shown := Callable()) -> Dictionary:
	return {}


## Version [param i] of [param name] made the one used, the prop taking its name where it has one of its own ([method name_of] its
## hash finds it after). "" done, else why not.
func use(_name: String, _i: int) -> String:
	return "nothing here keeps versions"


## The Refine… of [param name] as a toggle, begun on version [param from] and standing in [param scene] ([method
## PropSection.scene_of]): a conversation with its designer docked where [param host] is, or folded away where it stands open,
## [param button] shown pressed while it is open; what it says and what comes of it are [PropRefining]'s. Whether it is open now.
func refine_toggle(_name: String, _from: int, _scene: Dictionary, _host: Node, _button: BaseButton = null) -> bool:
	return false


## Whether the Refine… of [param name] stands open.
func refine_open(_name: String) -> bool:
	return false


## The next turn of [param name]'s Refine… begun on version [param from], standing in [param scene]: the version shown changed.
func refine_from(_name: String, _from: int, _scene: Dictionary) -> void:
	pass


## The Refine… of [param name] folded away where it stands open: the view it is docked into closed.
func refine_fold(_name: String) -> void:
	pass


## Version [param from] of [param name] refined by its designer as the app asks in [param direction] - one turn of the design's
## quiet conversation, never the one a person opens ([method DesignChat.ask]) - by who [param pick] chooses (`{agent, model,
## effort}`): a new version added after the rest, not yet used, its note [param noted] (what a person reads of what asked for
## it). [param told] hears what the designer is doing as it works (`(line: String) -> void`). Waits for it: `{index, name}`, the
## new version's and what it is called, `{moved}` where it placed the prop or its scene's things in [param scene] (no version;
## both where it did both), or `{error}`.
func refine(_name: String, _from: int, _direction: String, _pick: Dictionary, _told: Callable, _scene := {}, _noted := "") \
	-> Dictionary:
	return {"error": "nothing here can be refined"}


## The refining of [param name] under way given up.
func stop(_name: String) -> void:
	pass


## Whether an agent is refining [param name] now.
func busy(_name: String) -> bool:
	return false
