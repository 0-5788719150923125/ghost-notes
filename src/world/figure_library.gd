extends RefCounted
class_name FigureLibrary

## FigureLibrary - the 3D figures kept in the library (next/figures_3d.md): the `figures` shelf, a figure a folder of its versions
## ([KeptVersions]), each version the figure's whole spec (as [FigureBuild] builds it: its joints, its pieces, its face, what it
## wears, its ink) - so a figure refined by its designer, or by a hand in its view, is one figure with versions, any one of them
## used again. Its pictures (a painted face) are kept in its folder beside its versions.
##
## ITS LOOK IS THE FIGURE'S, NOT A VERSION'S ([method set_look]): kept beside its versions, it stands over the look any version
## was kept with, so stepping through versions or a designer's version landing never changes how it is drawn.
##
## A CHARACTER'S FIGURE STARTS FROM THE PLAIN BODY ([method made_for]): data/figures/plain.json, every joint of the class with a
## face that moves, fitted to the build its words or its drawing give ([FigureFit]) - so the first look at a character in 3D is a
## body of its own proportions, never a blank, and its designer works from there. A figure made is kept as its view is left
## ([method FigureViewer._keep_left]), and a designer's version as it is made.
##
## Read as [KeptVersions] reads (held until its file changes; a worker may read it). Test: tests/world/figure_library_unit.gd.

const SHELF := "figures"
const PLAIN := "res://data/figures/plain.json"
## What a figure's spec keeps.
const OWN := ["name", "label", "class", "joints", "pieces", "face", "wears", "ink", "cut", "measured", "fitted", "look", "from"]
## The longest name a figure is kept under.
const NAME_MOST := 60

## The figures kept, by name: each a folder of versions.
static var shelf := Library.versioned(SHELF)
## What a version keeps: the spec, [constant OWN] of it.
static var kept := KeptVersions.new("figure", "by hand", func(v: Dictionary) -> Dictionary: return clean(v))
static var _plain := {}
## A test's answer to [method offered] in place of ghost.cfg's; null asks ghost.cfg.
static var offered_for_test: Variant = null


## Whether the app offers 3D figures: the Reference card's "3D figure…" and the Dex's figures shelf stand only where it does.
## One key of ghost.cfg (`[figures] offered`), off unless set there; no control writes it.
static func offered() -> bool:
	if offered_for_test != null:
		return bool(offered_for_test)
	var st := Files.settings()
	return st != null and bool(st.call("read", "figures", "offered", false))


## Spec [param v] as a figure keeps it ([constant OWN] of it), {} where it is no figure: no joints, or no pieces.
static func clean(v: Dictionary) -> Dictionary:
	if not (v.get("joints") is Dictionary) or (v["joints"] as Dictionary).is_empty() or not (v.get("pieces") is Array):
		return {}
	var out := {}
	for k: String in OWN:
		if v.has(k):
			out[k] = v[k]
	return out


## Every figure kept, by name, sorted.
static func names() -> Array:
	return shelf.names()


## Where figure [param name] keeps its versions and pictures (a folder, absolute).
static func folder_of(name: String) -> String:
	return shelf.path_of(name)


## The spec of the version of [param name] used now, {} where none is kept.
static func spec_of(name: String) -> Dictionary:
	return _looked(name, kept.now(folder_of(name)))


## Look [param look] ([FigureLook]) as how figure [param name] is drawn, whichever version is used: "" kept, else why not.
static func set_look(name: String, look: String) -> String:
	if not FigureLook.LOOKS.has(look):
		return "there is no look \"%s\"" % look
	var at := folder_of(name)
	if KeptVersions.versions(at).is_empty():
		return "%s is not kept" % name
	if String(KeptVersions.entry(at).get("look", "")) == look:
		return ""
	if not KeptVersions.put(at, {"look": look}):
		return "this session cannot write the library"
	shelf.changed()
	return ""


# Spec [param spec] of figure [param name] with the look the figure keeps beside its versions, where it keeps one.
static func _looked(name: String, spec: Dictionary) -> Dictionary:
	var look: Variant = KeptVersions.entry(folder_of(name)).get("look")
	if not spec.is_empty() and look is String and FigureLook.LOOKS.has(String(look)):
		spec["look"] = look
	return spec


## Figure [param name]'s versions, each as a picker lists it ([method KeptVersions.label_of]), and which is used now.
static func versions_of(name: String) -> Array:
	var at := folder_of(name)
	var out: Array = []
	for i in KeptVersions.versions(at).size():
		out.append(kept.label_of(at, i))
	return out


## Which of figure [param name]'s versions is used now, -1 for none.
static func used_of(name: String) -> int:
	return KeptVersions.used(folder_of(name))


## Version [param i] of figure [param name] the one used from now: its spec, {} where there is none or it cannot be written.
static func use(name: String, i: int) -> Dictionary:
	var got := kept.use(folder_of(name), i)
	if not got.is_empty():
		shelf.changed()
	return _looked(name, got)


## Spec [param spec] kept as a version of figure [param name], asked for by [param note] and made by [param by] ("" a hand): ""
## kept, else why not. What it wears written in place is kept in the library as props first, and worn by name ([method
## FigureWear.kept_apart]). A hand's run of changes is one version ([method KeptVersions.set_hand]).
static func keep(name: String, spec: Dictionary, note := "", by := "") -> String:
	var n := name.strip_edges().left(NAME_MOST)
	if n.is_empty():
		return "a figure is kept under a name"
	var safe := clean(spec)
	if safe.is_empty():
		return "it is no figure: it has no joints or no pieces"
	var faults := checked(safe)
	if not faults.is_empty():
		return faults[0]
	if not Library.writable():
		return "this session cannot write the library"
	safe["name"] = n
	if safe.get("wears") is Array:
		safe["wears"] = FigureWear.kept_apart(safe["wears"], note, by)
	var at := folder_of(n)
	var i := kept.set_hand(at, safe) if note.is_empty() and by.is_empty() else kept.add(at, safe, note, by)
	if i < 0:
		return "it could not be kept"
	if String(KeptVersions.entry(at).get("name", "")) != n:
		KeptVersions.put(at, {"name": n})
	shelf.changed()
	return ""


## Figure [param name] taken to the trash with its versions and pictures: "" done, else why not.
static func forget(name: String) -> String:
	return shelf.remove(name)


## What is wrong with figure spec [param spec], each a line ([] for nothing): a class other than the body's, a joint there is none
## of, a piece following none, what it wears ([method FigureWear.checked]).
static func checked(spec: Dictionary) -> Array:
	var out: Array = []
	if String(spec.get("class", FigureBody.CLASS)) != FigureBody.CLASS:
		out.append("it is a figure of the class \"%s\": these are %s" % [spec.get("class"), FigureBody.CLASS])
	for j: Variant in (spec.get("joints", {}) as Dictionary):
		var name := String(j)
		if not FigureBody.JOINTS.has(name) and not (name.ends_with("_tip") and FigureBody.JOINTS.has(name.trim_suffix("_tip"))):
			out.append("its joint \"%s\" is none of the %s's" % [name, FigureBody.CLASS])
	for p: Variant in (spec.get("pieces", []) as Array):
		if not (p is Dictionary):
			out.append("a piece is not a piece")
			continue
		var styled := FigureForm.style_faults(p as Dictionary)
		out.append_array(styled)
		if (p as Dictionary).has("garment") and not FigureForm.styles("garment").has(String(p["garment"])):
			continue
		# (a garment's or plate's bones are its style's where it does not say them)
		var b_got: Variant = FigureForm.field(p as Dictionary, "bones", FigureForm.style_field(p as Dictionary, "bones", []))
		var bones: Array = b_got if b_got is Array else []
		if bones.is_empty():
			out.append("its piece \"%s\" follows no joint" % (p as Dictionary).get("name", "?"))
		for b: Variant in bones:
			if not FigureBody.JOINTS.has(String(b)):
				out.append("its piece \"%s\" follows \"%s\": no joint is called that" % [(p as Dictionary).get("name", "?"), b])
	if spec.get("wears") is Array:
		out.append_array(FigureWear.checked(spec["wears"]))
	return out


## The plain body every figure starts from, as written (a copy, the caller's own).
static func plain() -> Dictionary:
	if _plain.is_empty():
		var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(PLAIN))
		_plain = got if got is Dictionary else {}
	return _plain.duplicate(true)


## A figure for character [param name] made from the plain body fitted to [param build] (a build measured off its drawing or read
## from its words, [method FigureFit.fitted]; {} as written): named for it, never kept.
static func made_for(name: String, build: Dictionary) -> Dictionary:
	var spec := FigureFit.fitted(plain(), build) if not build.is_empty() else plain()
	spec["name"] = name.strip_edges().left(NAME_MOST)
	spec["label"] = spec["name"]
	spec["from"] = "plain"
	return spec


## Character [param name]'s figure: the version used now where one is kept, else one made for it ([method made_for] at
## [param build]). `[spec, kept]`.
static func of_character(name: String, build: Dictionary) -> Array:
	var got := spec_of(name)
	if not got.is_empty():
		return [got, true]
	return [made_for(name, build), false]
