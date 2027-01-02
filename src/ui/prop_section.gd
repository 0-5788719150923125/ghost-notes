extends ShelfSection
class_name PropSection

## PropSection - the props a presentation sets down, handed to the panel's Props card ([PropsCard]) by whatever shows them: the
## card draws, the section does, and with no section there is no card. No component
## names the card and the card names no component. What can be added is its shelves on the Dex ([ShelfSection], [DexWindow]).
##
## A row is a prop as it stands now: `{key, name, line, group, picture, on, verbs}` - an entry on the card ([EntryCard]) -
## `picture` an Image (null until it is taken), `on` whether the scene uses it (null for a row with no tick; `on_tip` its tick's
## words on hover), `remove_tip` what its × does where it can be taken off ([method remove]) or `remove_off` why it cannot,
## `verbs` the buttons it has, each `{key, label, tip}` with `pressed` (a toggle's state) and `off` (grayed, `tip` saying why)
## where they apply, done by [method act] - or with `opens`, which opens the Dex on what may take the row's place ([method
## choices]), or with `choices` (`[{key, label}]`, `chosen` the key picked now), a picker whose pick is done by [method act] as
## `<verb>:<choice>`. A row may carry `locked` (whether the next episode keeps it; `lock_tip` its padlock's words on hover),
## pressed by [method set_locked]. Rows are shown under their group ([method groups]). A row's prop whole, to be looked at in 3D,
## is [method prop_of] and [method model_of]; a section whose props do not turn ([method ShelfSection.turns]) opens nothing, and a
## row with no `picture` key shows none.
##
## A row may carry the properties a person can tune on it ([Roll]): `fields` (key -> a field row, [SchemaForm]'s shape, each unset
## field's `default` what it is now) and `values` (what is set), shown once its entry is opened - or always, with `open`, which
## has no × - and each change done by [method set_field]. These defaults show nothing.
##
## A row's or an offer's picture is its prop's ([method prop_of]), taken where [method ShelfSection.pictures_from] says: a section
## says where, and what a prop is as written, worked out once, it keeps through [method made_once].

## The one shelf every prop stands on ([method shelves]).
const SHELF := {"key": "props", "label": "Props",
	"tip": "Every prop: every one made for you or an episode, and the ones a scene comes with. Open one to turn it in 3D."}

var _props_once := {}            # what [method made_once] worked out, by its key


func title() -> String:
	return "Props"


func category() -> String:
	return "Props"


## The props' one shelf in the Dex: every prop, kept, made for an episode or one a scene comes with, with nothing between them.
## An offer's own `shelf` says where it comes from.
func shelves() -> Array:
	return [SHELF]


func turns() -> bool:
	return true


func file_kind() -> Dictionary:
	return {"ext": ".prop.json", "label": "Props"}


## The groups rows stand under, in order: each `{key, label, tip}`.
func groups() -> Array:
	return []


## The rows standing now ([PropSection]'s note), in their groups' order.
func rows() -> Array:
	return []


## Whether something it lists is being made now, its rows saying how that goes: they are read again every second then.
func busy() -> bool:
	return false


## Row [param key] used ([param on] true) or set aside. "" done, else why not.
func set_on(_key: String, _on: bool) -> String:
	return "nothing here sets props down"


## Row [param key] taken off: its × pressed ([EntryCard]). "" done, else why not.
func remove(_key: String) -> String:
	return "nothing here takes it off"


## Every unlocked prop taken off at once: the button its [method adds] names in `clears`. "" done, else why not.
func clear() -> String:
	return "nothing here takes props off"


## Row [param key] locked ([param on]: the next episode keeps it) or unlocked: its padlock pressed. "" done, else why not.
func set_locked(_key: String, _on: bool) -> String:
	return "nothing here is kept from one episode to the next"


## Row [param key]'s padlock as it stands, for another card that shows the same thing (the Environment card's lit and heard
## things): `{locked, lock_tip}`, {} where nothing of it is kept from one episode to the next.
func lock_of(_key: String) -> Dictionary:
	return {}


## What a row's padlock says: [param on] locked; else [param replacing], carried unlocked from the episode before; where a new
## episode [param anew] in place of a thing unlocked ("designs another").
static func lock_tip(on: bool, replacing: bool, anew: String) -> String:
	if on:
		return "Locked: the next episode keeps this. Press to unlock it, and a new episode %s." % anew
	if replacing:
		return "Unlocked: Generate %s for this episode. Press to lock it and keep this one." % anew
	return "Unlocked: a new episode %s. Press to lock it and keep it." % anew


## Property [param field] of row [param key] set to [param value] (null: unset, back to what it would be). "" done, else why not.
func set_field(_key: String, _field: String, _value: Variant) -> String:
	return "nothing here is tuned"


## Row or offer [param key]'s prop whole, to be built and looked at ([PropViewer]): `{name, thing, materials, hash}` - a [Props]
## spec and the materials its parts use - or {} where it has none.
func prop_of(_key: String) -> Dictionary:
	return {}


## The props of rows or offers [param keys], as their pictures are asked for: each `[hash, thing, materials]`.
func pictured(keys: Array) -> Array:
	var out: Array = []
	for k: Variant in keys:
		var p := prop_of(String(k))
		if not p.is_empty():
			out.append([String(p["hash"]), p["thing"], p["materials"]])
	return out


## The picture of row or offer [param key]'s prop if it is to hand, null otherwise; never asks for one.
func picture(key: String) -> Variant:
	var by: Object = pictures_from()
	if by == null:
		return null
	var p := prop_of(key)
	return by.call(&"image", String(p["hash"])) if not p.is_empty() else null


## A prop as written, `[hash, thing, materials]` (its hash "" where there is no thing): [param make] (`() -> [hash, thing,
## materials]`) worked out once and kept under [param key] - a kept prop's key says the hash its file holds now
## ([method PropMakes.now_key]), so a library change makes it again.
func made_once(key: String, make: Callable) -> Array:
	if not _props_once.has(key):
		_props_once[key] = make.call()
	return _props_once[key]


## What number its rows are at, -1 where it says nothing (and they are read as ever): two looks with the same number show the same
## rows.
func version() -> int:
	return -1


## How any version of prop [param _key] is built to be turned as its scene has it - `(thing, materials, hash) -> model`, a
## coroutine ([method model_of]'s shape) - where the scene dresses it (a book's own title and painted cover); an empty Callable
## where a version is shown as written.
func shown_as(_key: String) -> Callable:
	return Callable()


## Where its props keep their versions and are refined ([PropVersions]), null where they have none.
func versions_of() -> PropVersions:
	return null


## Whether row [param key] is refined by the section itself rather than through versions: its 3D view's Refine… is then the row's
## own (`refine`, [method act]) - a table show's table.
func refines(_key: String) -> bool:
	return false


## What row or offer [param key]'s prop is said to be as it is kept ([method PropVersions.keep]): "" says nothing.
func keep_line(_key: String) -> String:
	return ""


## Row or offer [param key] is now played by the prop kept as [param name] - kept so it could be refined, or another of its
## versions made the one used: the scene follows where it should (a desk's part chooses it; a table's thing takes its version). ""
## done, else why not.
func refined(_key: String, _name: String) -> String:
	return ""


## The things it sets down that throw light: `[{key, name, burns, row}]` - `key` the name the scene reads its light by ([method
## Surroundings.share_of]), the thing's name in [Things], `burns` where its light is a flame's, whose flicker is tuned too
## ([method Surroundings.flicker_of]), and `row` the key of the row it stands in (its `key` where it says none). Its `light` facet
## is tuned on its row and on the Environment card, one value ([PropsCard], [EnvironmentSection]). None by default. A SECTION
## THAT SETS BUILT THINGS DOWN LISTS EVERY ONE `Props.lights_of` ANSWERS FOR, never by a rule of its own.
func lit() -> Array:
	return []


## The things it sets down that make a sound of their own: `[{key, name, row}]` as [method lit]'s, `key` the name the scene reads
## its loudness by ([method Surroundings.heard_of]). Its `heard` facet is turned up or down on its row and on the Environment
## card. None by default.
func heard() -> Array:
	return []


## The scene row [param key]'s prop stands in, for a refine that may place it there as well as change it ([PropViewer],
## [PropVersions]): `{role, now, fields, roles, needs, lacks, place, place_role, look}` - `role` its name in the scene, `now` (`()
## -> Dictionary`) where it is placed (`fields` what a place is written as), `roles` (`() -> Array`) every thing the scene can
## place (`{role, label, now}`) - WHAT CHANGES AS A DESIGNER WORKS IS A CALLABLE, ASKED AGAIN EACH TIME, never a value read once -
## `needs` what the scene works on it (a text) and `lacks` (`(thing) -> PackedStringArray`) what a version of it lacks of that,
## `place` (`(place: Dictionary) -> String`, "" done) puts it there and `place_role` (`(role, place) -> String`) another of them -
## neither a version of a prop - and `look` (`(dir: String, draft: Dictionary) -> {report, views, drafted}`, awaited) the scene as
## it stands with the prop as `draft` has it (`{name, thing, materials}`, {} for the version kept): a report in numbers, the paths
## of pictures and whether the draft stands in them. A scene that dresses the prop says so too, placing or not: `wears` (`(thing)
## -> String`: what it lays on that version of the prop that it does not write, and which of its parts decide it) and `views`
## (`(thing, materials, hash, dir) -> Array`, awaited: the prop's own pictures taken dressed, [method PropStudio.views]'s shape).
## {} where the prop stands in no scene.
func scene_of(_key: String) -> Dictionary:
	return {}


## The whole of what it sets down refined in a conversation, the card's Refine… over its rows ([PropsCard], [TextRefine]):
## `{chat, what, tip}` - the conversation ([TalkedOver]) with an agent that looks at the whole scene and changes it, what it is of
## ("the study") and the button's words on hover; {} where the scene is refined a prop at a time only.
func refines_all() -> Dictionary:
	return {}


## What may take row [param key]'s place, offered on the Dex (a choice of mugs for the mug), whose Use puts the one picked there;
## null where nothing can.
func choices(_key: String) -> PropSection:
	return null
