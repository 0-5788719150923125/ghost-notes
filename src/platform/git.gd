extends RefCounted
class_name Git

## Git - the git ghost runs, over a repository of its own: one program started with a list of words, waited for while the frames
## go on, its answer read back ([method run]). It is fetched as ghost's other programs are ([constant Deps.FETCHED]), and every
## desktop build carries it ([method Provision.take_bundled], scripts/package_git.py), so it is there with no network.
##
## A REPOSITORY A PERSON KEEPS IS NEVER NAMED HERE: each run says the repository it is for (`--git-dir`), so git never goes
## looking for one in the folder it stands in, and what it reads of the machine's own settings is nothing (a person's hooks,
## signing, line endings and identity never reach the history) - but where it goes to the network ([param online]), as how a
## person signs in to their host is theirs, kept by their own git.
##
## Nothing is asked in a terminal nobody sees: a host that wants a name and a password is refused by git, and [method why] says
## so.
##
## Test: tests/platform/git_check.gd.

## Who the history's commits are by, and the address git wants of them: nobody's.
const ADDRESS := "history@ghost-notes.invalid"
## An empty file's content in every repository.
const EMPTY := "e69de29bb2d1d6434b8b29ae775ad8c2e48c5391"

## Where each run's answer is written, taken away as it is read.
static var _runs := 0


## Is there a git to run?
static func ready() -> bool:
	return Deps.has("git")


## git run over the repository [param repo] (its folder, absolute; "" for none) with [param args]: its exit `code` (-1 where it
## could not start), what it answered (`out`, bytes) and what it said of it (`err`). [param stdin] is a file it reads whole. Await
## it; never from a worker.
static func run(repo: String, args: PackedStringArray, stdin := "", online := false) -> Dictionary:
	_runs += 1
	var at := OS.get_temp_dir().path_join("ghost-git-%d-%d" % [OS.get_process_id(), _runs])
	var words := PackedStringArray()
	if not repo.is_empty():
		words.append("--git-dir=" + repo)
	words.append_array(args)
	var pid := Subprocess.start_redirected("git", words, {"stdin": stdin, "out": at + ".out", "err": at + ".err",
		"env": env(online)}, "git")
	if pid <= 0:
		return {"code": -1, "out": PackedByteArray(), "err": "git could not be started"}
	var tree := Engine.get_main_loop() as SceneTree
	while Subprocess.alive(pid):
		await tree.process_frame
	var code := OS.get_process_exit_code(pid)
	var got: Variant = await Workers.away(func() -> Array:
		var out := FileAccess.get_file_as_bytes(at + ".out")
		var err := FileAccess.get_file_as_string(at + ".err")
		Files.remove(at + ".out")
		Files.remove(at + ".err")
		return [out, err], "git's answer", [PackedByteArray(), "git's answer could not be read"])
	return {"code": code, "out": (got as Array)[0], "err": String((got as Array)[1]).strip_edges()}


## What a run is told of the machine it is on: none of its settings, but where it goes [param online]; no question asked; and
## where the parts of ghost's own git are, which it was built to find somewhere else.
static func env(online := false) -> Dictionary:
	var windows := Deps.platform() == "windows"
	var out := {"GIT_TERMINAL_PROMPT": "0", "GCM_INTERACTIVE": "never", "LC_ALL": "C", "GIT_OPTIONAL_LOCKS": "0"}
	# (said outright, or git asks the machine, and the network, who and where it is)
	for who: String in ["AUTHOR", "COMMITTER"]:
		out["GIT_%s_NAME" % who] = "Ghost Notes"
		out["GIT_%s_EMAIL" % who] = ADDRESS
	if not online:
		out["GIT_CONFIG_NOSYSTEM"] = "1"
		out["GIT_CONFIG_GLOBAL"] = "NUL" if windows else "/dev/null"
	out.merge(home_env(Provision.tool_path("git", "git"), windows, OS.get_environment("PATH")))
	return out


## Where the parts of the git at [param program] are, for it to be told: {} for one the machine installed, which knows.
static func home_env(program: String, windows: bool, path: String) -> Dictionary:
	if program.is_empty():
		return {}
	var home := program.get_base_dir().get_base_dir()
	# (git starts itself by its name, to pack and to check: its own folder comes first)
	if windows:
		# (its helpers stand beside it, and the shell it starts them with two folders up; Windows' own certificates are the ones
		# it checks a host against)
		var sh := home.get_base_dir().path_join("usr/bin")
		return {"PATH": ";".join(PackedStringArray([home.path_join("bin"), sh, path])).replace("/", "\\"),
			"GIT_CONFIG_COUNT": "1", "GIT_CONFIG_KEY_0": "http.sslBackend", "GIT_CONFIG_VALUE_0": "schannel"}
	var out := {"PATH": home.path_join("bin") + ":" + path, "GIT_EXEC_PATH": home.path_join("libexec/git-core")}
	for part: Array in [["GIT_TEMPLATE_DIR", "share/git-core/templates"], ["GIT_SSL_CAINFO", "ssl/cacert.pem"]]:
		var at := home.path_join(String(part[1]))
		if FileAccess.file_exists(at) or DirAccess.dir_exists_absolute(at):
			out[part[0]] = at
	return out


## An empty repository made at [param repo] where there is none: no working files, its one branch `main`, LF kept as LF, nothing
## in it ever thrown away for being old. "" once it is there, else why not.
static func make(repo: String) -> String:
	if FileAccess.file_exists(repo.path_join("HEAD")):
		return ""
	DirAccess.make_dir_recursive_absolute(repo.get_base_dir())
	var r: Dictionary = await run("",
		PackedStringArray(["init", "--quiet", "--bare", "--template=", "--initial-branch=main", repo]))
	if int(r["code"]) != 0:
		return "the history could not be made: " + why(r)
	for kv: Array in [["core.autocrlf", "false"], ["core.eol", "lf"], ["core.precomposeunicode", "true"],
			["core.quotepath", "false"], ["gc.auto", "0"], ["gc.pruneExpire", "never"], ["gc.reflogExpire", "never"],
			["gc.reflogExpireUnreachable", "never"], ["core.logAllRefUpdates", "true"], ["core.fsync", "committed"]]:
		var c: Dictionary = await run(repo, PackedStringArray(["config", String(kv[0]), String(kv[1])]))
		if int(c["code"]) != 0:
			return "the history could not be set up: " + why(c)
	return ""


## The git this machine would run put to work in the folder [param dir] (absolute, made and taken away): a repository made, a
## commit put in, packed, checked and pushed to a folder, and its HTTPS helper started at a host that is not there, so a library
## missing from it says so with no network. "" where all of it did, else what did not.
static func proof(dir: String) -> String:
	Files.remove_tree(dir)
	var a := dir.path_join("a.git")
	var why := await make(a)
	if why.is_empty():
		why = await make(dir.path_join("b.git"))
	if why.is_empty():
		why = Files.write_text(dir.path_join("in"), "commit refs/heads/main\ncommitter A <%s> 1 +0000\ndata 2\nhi\n" % ADDRESS
			+ "M 100644 inline x\ndata 2\nab\n\ndone\n")
	for step: Array in [["fast-import", "--quiet"], ["gc", "--quiet", "--no-prune"], ["fsck", "--full"],
			["push", "--quiet", "--receive-pack=git receive-pack", dir.path_join("b.git"), "main"]]:
		if why.is_empty():
			var r: Dictionary = await run(a, PackedStringArray(step), dir.path_join("in") if step[0] == "fast-import" else "")
			why = "" if int(r["code"]) == 0 else "git %s: %s" % [step[0], String(r["err"])]
	if why.is_empty():
		var got: Dictionary = await run(dir.path_join("b.git"), PackedStringArray(["cat-file", "-p", "main:x"]))
		why = "" if (got["out"] as PackedByteArray).get_string_from_ascii() == "ab" else "what was pushed is not what was kept"
	if why.is_empty():
		var far: Dictionary = await run("", PackedStringArray(["ls-remote", "https://127.0.0.1:1/x"]))
		why = "" if String(far["err"]).contains("onnect") else "its HTTPS helper does not start: " + String(far["err"])
	Files.remove_tree(dir)
	return why


## Why run [param r] ([method run]) failed, in a line a person can act on.
static func why(r: Dictionary) -> String:
	var err := String(r.get("err", ""))
	for said: Array in [["could not read Username", "the host wants a sign-in and none is set up"],
			["Authentication failed", "the host refused the sign-in"], ["Permission denied", "the host refused the sign-in"],
			["Repository not found", "there is no such repository, or this sign-in may not see it"],
			["Could not resolve host", "the host could not be reached"], ["No space left", "the disk is full"]]:
		if err.contains(String(said[0])):
			return String(said[1])
	for line in err.split("\n", false):
		var s := line.strip_edges()
		for lead: String in ["fatal: ", "error: "]:
			if s.begins_with(lead):
				return s.trim_prefix(lead)
	return err.get_slice("\n", 0) if not err.is_empty() else "git stopped with code %d" % int(r.get("code", -1))


## The name git keeps [param bytes] under, as git works it out: the same words are the same name, wherever they are kept.
static func name_of(bytes: PackedByteArray) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA1)
	h.update(("blob %d" % bytes.size()).to_ascii_buffer() + PackedByteArray([0]))
	if not bytes.is_empty():
		h.update(bytes)
	return h.finish().hex_encode()
