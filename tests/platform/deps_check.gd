extends SceneTree

## Is the dependency table still true, and does resolution still behave?
##
## - The table must not go stale: the test reads the source, and every bare program name handed to [Subprocess]
##   or [method Deps.execute] anywhere in `src/` must be a [constant Deps.TOOLS] row's or provided by a
##   [constant Deps.FETCHED] one.
## - The hints must cover every platform: what stays the machine's own is installed by the user with the
##   command `install` names per platform, so every such row carries a hint for every platform it applies to.
##   (What ghost fetches is tests/platform/provision_check.gd's.)
## - The resolver's invariants: a miss stays a miss, an absolute path passes through, and `venv_bin` puts things
##   where this platform puts them.
##
##   godot --headless --path . --script tests/platform/deps_check.gd

## Programs every platform provides as part of itself, excluded from the drift scan.
const ASSUMED := ["sleep", "true", "false", "sh", "bash", "cmd", "env", "powershell"]

var _fails: Array = []


func _init() -> void:
	_table_shape()
	_platform_hints()
	_source_drift()
	_resolver()
	_reporting()
	if _fails.is_empty():
		print("deps_check: ALL OK")
		quit(0)
	else:
		print("deps_check: %d FAILURE(S)" % _fails.size())
		for f: Variant in _fails:
			print("   ", f)
		quit(1)


func _check(ok: bool, msg: String) -> void:
	print(("   ok   " if ok else "   FAIL ") + msg)
	if not ok:
		_fails.append(msg)


# --- the table ---------------------------------------------------------------

func _table_shape() -> void:
	print("-- table shape")
	var keys := {}
	for table: Variant in [Deps.TOOLS, Deps.FETCHED, Deps.MANAGED]:
		for t: Dictionary in table:
			var key := String(t.get("key", ""))
			_check(not key.is_empty(), "every row has a key")
			_check(not keys.has(key), "key '%s' is unique across the tables" % key)
			keys[key] = true
			_check(not String(t.get("name", "")).is_empty(), "%s has a display name" % key)
			# The description is the panel's tooltip and the report's explanation.
			_check(String(t.get("used_for", "")).length() > 30,
				"%s says what it is used for" % key)
			_check(Deps.entry(key) == t, "Deps.entry finds %s" % key)
	for t: Dictionary in Deps.TOOLS:
		var key := String(t.get("key", ""))
		_check(not Array(t.get("bins", [])).is_empty(), "%s is actually probeable (bins)" % key)
	for t: Dictionary in Deps.FETCHED:
		var key := String(t.get("key", ""))
		_check(int(t.get("kind", -1)) == Deps.KIND_FETCHED, "%s is marked fetched" % key)
		_check(not Array(t.get("provides", [])).is_empty(), "%s names the programs it provides" % key)
		_check(not String(t.get("size", "")).is_empty(), "%s says what it costs to download" % key)
	for m: Dictionary in Deps.MANAGED:
		var key := String(m.get("key", ""))
		_check(int(m.get("kind", -1)) == Deps.KIND_MANAGED, "%s is marked managed" % key)
		_check(key == "python" or not String(m.get("check", "")).is_empty()
			or not String(m.get("path", "")).is_empty()
			or not String(m.get("workbench", "")).is_empty(),
			"%s knows where it lives" % key)


## A row whose `install` map only has a "linux" key is useless to everyone else; ghost is developed on Linux, so
## only an assertion catches it.
func _platform_hints() -> void:
	print("-- install hints cover every platform a row applies to")
	for t: Dictionary in Deps.TOOLS:
		var key := String(t.get("key", ""))
		var only: Array = t.get("platforms", [])
		var wanted: Array = only if not only.is_empty() else ["linux", "macos", "windows"]
		var install: Dictionary = t.get("install", {})
		for plat: Variant in wanted:
			_check(not String(install.get(plat, "")).strip_edges().is_empty(),
				"%s has an install hint for %s" % [key, plat])
		for plat: Variant in install.keys():
			_check(wanted.has(String(plat)),
				"%s's '%s' hint is for a platform it claims" % [key, plat])
		_check(String(t.get("site", "")).begins_with("http"),
			"%s links somewhere to download it" % key)


## Read every script and collect the bare program names actually spawned. A name with a slash is a path (a venv
## binary, `OS.get_executable_path()`) and nobody's dependency to declare; a name behind a variable cannot be seen
## from here and is out of scope.
func _source_drift() -> void:
	print("-- every spawned program name has a table row")
	var declared := {}
	for t: Dictionary in Deps.TOOLS:
		for b: Variant in t.get("bins", []):
			declared[String(b)] = true
	for t: Dictionary in Deps.FETCHED:
		for b: Variant in t.get("provides", []):
			declared[String(b)] = true
	for a: Variant in ASSUMED:
		declared[a] = true

	var re := RegEx.new()
	re.compile("(?:Subprocess\\.start(?:_with_pipe|_detached|_logged|_redirected)?|Deps\\.execute|OS\\.execute)"
		+ "\\(\\s*\"([^\"/\\\\]+)\"")
	var seen := {}
	for path in _scripts():
		var src := FileAccess.get_file_as_string(path)
		if src.is_empty():
			continue
		for m in re.search_all(src):
			var prog := m.get_string(1)
			if prog.is_empty() or prog.begins_with("-"):
				continue
			if not seen.has(prog):
				seen[prog] = []
			(seen[prog] as Array).append(path.get_file())
	_check(not seen.is_empty(), "the scan found spawn sites at all (the regex still matches)")
	for prog: Variant in seen.keys():
		_check(declared.has(prog), "'%s' (spawned in %s) has a Deps row"
			% [prog, ", ".join(PackedStringArray(seen[prog]))])

	# No POSIX-only program paths: the redirects `/bin/bash` was used for are Subprocess.start_logged /
	# start_redirected; Subprocess itself owns the one `/bin/sh`, on the Unix branch.
	var abs_re := RegEx.new()
	abs_re.compile("(?:Subprocess\\.start\\w*|Deps\\.execute|OS\\.execute|OS\\.create_process"
		+ "|OS\\.execute_with_pipe)\\(\\s*\"(/[^\"]*)\"")
	var posix := PackedStringArray()
	for path in _scripts():
		for m in abs_re.search_all(FileAccess.get_file_as_string(path)):
			posix.append("%s in %s" % [m.get_string(1), path.get_file()])
	_check(posix.is_empty(), "no script spawns a POSIX-only absolute path (%s)"
		% ", ".join(posix))


## Every script under src/, in every folder of the stack.
func _scripts() -> PackedStringArray:
	var out := PackedStringArray()
	var queue := PackedStringArray(["res://src"])
	var i := 0
	while i < queue.size():
		var base := queue[i]
		i += 1
		var d := DirAccess.open(base)
		if d == null:
			continue
		for f in d.get_files():
			if f.ends_with(".gd") and f != "deps.gd":
				out.append(base + "/" + f)
		for sub in d.get_directories():
			queue.append(base + "/" + sub)
	return out


# --- the resolver ------------------------------------------------------------

func _resolver() -> void:
	print("-- resolution")
	var nope := "ghost-no-such-program-xyzzy"
	_check(Deps.resolve(nope).is_empty(), "a program that does not exist resolves to \"\"")
	_check(not Deps.has(nope), "and has() agrees")
	# Cached, so the second ask does not re-walk the search path; a regression in the cache key would change it.
	_check(Deps.resolve(nope).is_empty(), "and stays \"\" from the cache")
	_check(Deps.resolve("").is_empty(), "an empty name resolves to \"\"")

	var me := OS.get_executable_path()
	_check(Deps.resolve(me) == me, "an absolute path that exists passes straight through")
	_check(Deps.resolve(me + ".nope").is_empty(), "an absolute path that does not, does not")

	var dirs := Deps.search_dirs()
	_check(dirs.size() > 0, "there are directories to search")
	# PATH first: the user's own statement of intent must outrank our guesses.
	var path_env := OS.get_environment("PATH")
	if not path_env.is_empty():
		var first := String(path_env.split(":" if OS.get_name() != "Windows" else ";", false)[0])
		_check(dirs[0] == first, "PATH's first entry is searched first (%s)" % first)

	var vb := Deps.venv_bin("user://probe_venv", "python")
	if OS.get_name() == "Windows":
		_check(vb.contains("Scripts"), "a venv binary lands in Scripts\\ on Windows")
	else:
		_check(vb.ends_with("bin/python"), "a venv binary lands in bin/ elsewhere")
	_check(not vb.begins_with("user://"), "and comes back globalized, ready for the OS")

	_check(Deps.data_dir().to_lower().contains("ghost"),
		"the data directory is ghost's own (%s)" % Deps.data_dir())


# --- the report --------------------------------------------------------------

func _reporting() -> void:
	print("-- reporting")
	var rows := Deps.report()
	_check(rows.size() >= Deps.MANAGED.size() + Deps.FETCHED.size(), "the report has rows")
	for r: Dictionary in rows:
		_check(r.has("found") and r.has("name"), "%s row is shaped" % String(r.get("key", "?")))
		# Nothing on a platform's exclusion list should be reported there at all.
		var only: Array = r.get("platforms", [])
		_check(only.is_empty() or only.has(Deps.platform()),
			"%s applies here" % String(r.get("key", "?")))

	var text := Deps.format_report(rows)
	for r: Dictionary in rows:
		_check(text.contains(String(r.get("name", "?"))),
			"the text report mentions %s" % String(r.get("name", "?")))

	# verdict() is what `--deps`'s exit code reads, so it must agree with the rows. An environment is not
	# "missing" (it is built when its feature asks), but anything else a feature needs is.
	var missing_feature := false
	for r: Dictionary in rows:
		var env := int(r.get("kind", Deps.KIND_TOOL)) == Deps.KIND_MANAGED \
			and String(r.get("key", "")) != "python"
		if int(r.get("tier", Deps.TIER_EXTRA)) == Deps.TIER_FEATURE and not env \
				and not bool(r.get("found", false)):
			missing_feature = true
	_check(Deps.verdict(rows).is_empty() != missing_feature,
		"the verdict agrees with the rows")
	var fake := [{"key": "voice_venv", "kind": Deps.KIND_MANAGED, "tier": Deps.TIER_FEATURE,
		"found": false, "name": "Voice environment"}]
	_check(Deps.verdict(fake).is_empty(), "an environment not built yet is not a missing dependency")
	fake[0]["kind"] = Deps.KIND_FETCHED
	_check(not Deps.verdict(fake).is_empty(), "a program ghost has not fetched yet is")

	var snap := Deps.snapshot()
	_check(snap.has("host") and snap.has("tools"), "the feedback snapshot is shaped")
	_check(JSON.stringify(snap).length() > 0, "and it survives JSON encoding")
