extends RefCounted
class_name DeliveryLibrary

## DeliveryLibrary - deliveries kept to say any note's words with (next/delivery.md): the library's `deliveries` shelf
## ([Library]), one delivery a pair of files - `<slug>.json` (`{name, about, spec}`, the spec as its Lab or its designer left it,
## [method DeliveryBank.spec_of]) and `<slug>.wav` (its last test, to hear on the Dex). Kept by a person's Keep, never
## automatically. A delivery kept under a bank row's name or an act's ("excited", "drawn") is said that way in every note that
## says it, unless a note tunes its own; one under a new name is a word every note's script may say. Read once and held until a
## file of the shelf changes ([method Files.entries_held]).

const SHELF := "deliveries"
## Why a name cannot be a delivery's.
const SAY_NAME := "a delivery is named in lowercase words a script can say (not a degree, an axis or a shape)"

## The versions of a delivery a note tunes, each kept in the folder of its Lab beside the note ([KeptVersions]): its spec as it
## was then ([method DeliveryBank.spec_of]). The one used is the delivery as the note says it while the note's list says it is
## tuned ([DeliverySection]).
static var versions := KeptVersions.new("spec", "by hand")
## The shelf: a delivery a file, its last test beside it ([Library]). Its entries are held and shared: an asker that changes one
## duplicates it first.
static var shelf := Library.new(SHELF, _file_entry, PackedStringArray([".wav"]))


## The delivery kept in the file at [param path], {} for none (no spec, no name).
static func _file_entry(path: String) -> Dictionary:
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (j is Dictionary) or not ((j as Dictionary).get("spec") is Dictionary):
		return {}
	var e: Dictionary = j
	e["name"] = clean_name(String(e.get("name", "")))
	if String(e["name"]).is_empty():
		return {}
	e["wav"] = path.get_basename() + ".wav"
	return e


## Every delivery kept, as a note's tuning reads it ([method DeliveryBank.defs_for]): `{name: spec}`.
static func tuned() -> Dictionary:
	var out := {}
	for e: Variant in shelf.entries():
		out[String((e as Dictionary)["name"])] = (e as Dictionary)["spec"]
	return out


## What each delivery kept under a name of its own is, for what an agent is told ([method DeliveryBank.listed]): `{name: about}`.
static func about() -> Dictionary:
	var out := {}
	for e: Variant in shelf.entries():
		var n := String((e as Dictionary)["name"])
		if not DeliveryBank.is_named(n):
			out[n] = String((e as Dictionary).get("about", ""))
	return out


## [param name] as a script can say it: lowercase words of letters, hyphens and spaces; "" where nothing of it can be said, or it
## would read as something else (a degree, an axis given a number, a shape).
static func clean_name(name: String) -> String:
	var rx := RegEx.new()
	rx.compile("[^a-z\\- ]")
	var n := " ".join(rx.sub(name.to_lower(), "", true).split(" ", false)).strip_edges()
	if n.is_empty() or DeliveryBank.DEGREES.has(n) or DeliveryBank.AXES.has(n) or DeliveryBank.SHAPES.has(n):
		return ""
	return n.left(40)


## [param spec] kept as [param name], what it is said by [param about], its last test [param wav] beside it ("" for none). One
## kept under that name is written over. "" kept, else why not.
static func keep(name: String, spec: Dictionary, about_ := "", wav := "") -> String:
	var n := clean_name(name)
	if n.is_empty():
		return SAY_NAME
	if spec.is_empty():
		return "nothing to keep"
	var err := shelf.write(n, {"name": n, "about": about_.strip_edges().left(240), "spec": spec})
	if err.is_empty() and not wav.is_empty() and FileAccess.file_exists(wav):
		Files.copy(wav, shelf.where(shelf.find(n)).get_basename() + ".wav")
	return err


## The delivery kept as [param name] kept as [param new_name] instead. "" done, else why not.
static func rename(name: String, new_name: String) -> String:
	var e := shelf.find(name)
	var n := clean_name(new_name)
	if n.is_empty():
		return SAY_NAME
	return shelf.rename(name, n, {"name": n, "about": String(e.get("about", "")), "spec": e.get("spec", {})})
