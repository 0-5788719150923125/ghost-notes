extends "res://tests/probe_case.gd"

## git_check - git as ghost runs it ([Git]), in folders of the test's own.
##
##   tests/run_boot_probe.sh tests/platform/git_check.gd 120
##
## The git this machine has does everything the history asks of it ([method Git.proof]: made, put in, packed, checked, pushed to a
## folder, its HTTPS helper started). A person's own settings never reach it: with a global config that names a user and turns
## line endings, a run reads neither. THE CONTROLS: where a run goes [param online] it does; and a run that fails says why. The
## environment made for a git of ghost's own has its own folder first on PATH, where git finds itself.

const SEAM := "res://dist/git_check"


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var at := ProjectSettings.globalize_path(SEAM)
	Files.remove_tree(at)
	Files.write_text(at.path_join(".gdignore"), "")
	if not Git.ready():
		_ok(false, "there is a git to run")
		get_tree().quit(1)
		return
	var why: String = await Git.proof(at.path_join("proof"))
	_ok(why.is_empty(), "git does all the history asks of it (%s)" % why)
	var repo := at.path_join("r.git")
	_ok((await Git.make(repo)).is_empty() and (await Git.make(repo)).is_empty(), "a repository is made once")
	var home := at.path_join("home")
	Files.write_text(home.path_join(".gitconfig"), "[user]\n\tname = Someone\n")
	var was := OS.get_environment("HOME")
	OS.set_environment("HOME", home)
	var ask := PackedStringArray(["config", "user.name"])
	var shut: Dictionary = await Git.run(repo, ask)
	var open: Dictionary = await Git.run(repo, ask, "", true)
	OS.set_environment("HOME", was)
	_ok((shut["out"] as PackedByteArray).is_empty(), "a person's own settings never reach it")
	_ok((open["out"] as PackedByteArray).get_string_from_utf8() == "Someone\n", "THE CONTROL: they do where it goes online")
	var bad: Dictionary = await Git.run(repo, PackedStringArray(["cat-file", "-p", "nothing"]))
	_ok(int(bad["code"]) != 0 and not Git.why(bad).is_empty() and not Git.why(bad).begins_with("fatal"),
		"a run that fails says why (%s)" % Git.why(bad))
	_ok(String(Git.home_env("/t/git/2/bin/git", false, "/usr/bin")["PATH"]) == "/t/git/2/bin:/usr/bin"
		and String(Git.home_env("C:/t/ucrt64/bin/git.exe", true, "C:\\W")["PATH"]) == "C:\\t\\ucrt64\\bin;C:\\t\\usr\\bin;C:\\W"
		and Git.home_env("", false, "/usr/bin").is_empty(),
			"ghost's own git finds itself first, and the machine's is left as it is")
	Files.remove_tree(at)
	print("git_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(1 if _fails > 0 else 0)
