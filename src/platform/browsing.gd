extends RefCounted
class_name Browsing

## Browsing - ghost's own browser: the machine's Chromium (`browser` in [Deps]) on one profile of its own ([member profile]), so
## what a person signs in to there is there the next time, apart from the browser they use elsewhere.
##
##   Browsing.open("https://...")     # a page, shown inside the app ([BrowserPanel])
##
## ONE PROFILE, SO ONE SIGN-IN: a page ghost fills ([WebWindow]) is opened on it too. A page shown inside the app is spoken to as
## one that is filled is, by a socket on 127.0.0.1 at a port only its profile's folder names: GHOST SHOWS IT AND HANDS IT WHAT THE
## PERSON DOES, AND READS AND FILLS NOTHING IN IT. A window the person signs in by has no socket ([method args]).
##
## A profile is one browser's at a time ([method holder]): what ghost fills waits while the person is looking at theirs, and is
## never a reason to close it.
##
## A machine with none of those browsers opens the page in its own. A test opens nothing, and hears what would be ([member
## opener]).
##
## Test: tests/platform/browsing_unit.gd.

## The start page's tiles.
const SITES := [
	{"name": "YouTube Studio", "url": "https://studio.youtube.com", "color": "#ff5c5c"},
	{"name": "TikTok Studio", "url": "https://www.tiktok.com/tiktokstudio", "color": "#5ce1e6"},
	{"name": "Gmail", "url": "https://mail.google.com", "color": "#f2c14e"},
]
## Where the profile is kept.
const ROOT := "user://browser"
## The profile, which every sign-in made in ghost's browser is kept in; a test's own.
static var profile := ROOT + "/profile"
## Where a page is shown inside the app ([BrowserPanel]): handed an address, it says "" or why not.
static var shown_in := Callable()
## ...a page ghost has open with no window ([WebWindow]), for the person to see and work there.
static var page_shown := Callable()
## ...and asked to let the profile go, by a page ghost fills that waits for it.
static var gives_way := Callable()

## What opens a page in place of a browser, for a test: handed its address.
static var opener := Callable()


## Open [param url] for the person, inside the app where it has a place for pages: "" once it is on its way, else why not.
static func open(url: String) -> String:
	if opener.is_valid():
		opener.call(url)
		return ""
	if shown_in.is_valid():
		return shown_in.call(url)
	if Files.is_probe_launch(OS.get_cmdline_args()):
		return "a test opens no browser"
	var prog := program()
	if not prog.is_empty():
		# left to outlive ghost: its tabs are the person's, and a second start only hands the page to the window already up
		if Subprocess.start_detached(prog, args(ProjectSettings.globalize_path(profile), url)) > 0:
			return ""
	return "" if OS.shell_open(url) == OK else "no browser opened"


## The browser's program on this machine, "" where there is none.
static func program() -> String:
	for b: Variant in Deps.entry("browser").get("bins", []):
		var at := Deps.resolve(String(b))
		if not at.is_empty():
			return at
	return ""


## What the browser is started with on the profile at [param dir], at [param url]; the folder is made, the owner's alone.
static func args(dir: String, url: String) -> PackedStringArray:
	own_folder(dir)
	return PackedStringArray(["--user-data-dir=" + dir, "--password-store=basic", "--no-first-run",
		"--no-default-browser-check", url])


## A profile's folder [param dir], made where there is none and the owner's alone.
static func own_folder(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	if OS.get_name() != "Windows":
		FileAccess.set_unix_permissions(dir, FileAccess.UNIX_READ_OWNER | FileAccess.UNIX_WRITE_OWNER
			| FileAccess.UNIX_EXECUTE_OWNER)


## The browser running on the profile at [param dir], by its process id; 0 where none is.
static func holder(dir: String) -> int:
	if OS.get_name() == "Windows":
		return 1 if FileAccess.file_exists(dir.path_join("lockfile")) else 0    # there only while one runs
	var d := DirAccess.open(dir)
	var named := d.read_link(dir.path_join("SingletonLock")) if d != null and d.is_link(dir.path_join("SingletonLock")) else ""
	var pid := named.get_slice("-", named.get_slice_count("-") - 1).to_int()
	if pid <= 0:
		return 0
	# (a browser that was killed leaves its name there: it counts only while it runs, and is that browser)
	if OS.get_name() == "Linux":
		var f := FileAccess.open("/proc/%d/cmdline" % pid, FileAccess.READ)
		var words := f.get_buffer(8192) if f != null else PackedByteArray()
		for i in words.size():
			if words[i] == 0:
				words[i] = 32                  # its words are parted by zeros, which would end the text
		return pid if words.get_string_from_utf8().contains(dir) else 0
	return pid if OS.execute("kill", ["-0", str(pid)]) == 0 else 0
