extends "res://tests/unit_ok_case.gd"

## browsing_unit - ghost's own browser for the person's browsing ([Browsing]): what it is started with, and where a page is shown.
##
##   a unit of tests/platform/platform_units_check.gd (`-- --only=browsing_unit`)
##
## - NO SOCKET: nothing a window the person signs in by is started with lets a program speak to it (control: one ghost fills has
##   one).
## - its profile is the one ghost fills pages in, so one sign-in is both's, and is the owner's alone; nobody holds it (control: a
##   browser that was killed leaves its name there).
## - every site of the start page is over https.
## - a test opens nothing; with a place for pages inside the app, a page goes there.

const WebWindow := preload("res://src/platform/web_window.gd")
const TikTokPage := preload("res://src/export/tiktok_page.gd")
const ROOT := "user://browsing_unit"


func _initialize() -> void:
	var dir := ProjectSettings.globalize_path(ROOT)
	var mine := Browsing.args(dir, "https://example.org")
	var spoken := func(args: PackedStringArray) -> bool:
		return Array(args).any(func(a: String) -> bool: return a.contains("remote-debugging"))
	_ok(not spoken.call(mine) and spoken.call(WebWindow._args(dir, "https://example.org", true)),
		"no program can speak to it (THE CONTROL: one that is filled, it can)")
	var filled := TikTokPage.new()
	filled._ready()
	_ok(filled._window._profile == Browsing.profile, "its profile is the one a page is filled on")
	filled.free()
	if OS.get_name() != "Windows":
		OS.execute("ln", ["-s", "here-%d" % OS.get_process_id(), dir.path_join("SingletonLock")])
	_ok(Browsing.holder(dir) == 0 and Browsing.holder(dir + "/none") == 0, "...and no other program's number holds it")
	if OS.get_name() != "Windows":
		_ok(FileAccess.get_unix_permissions(dir) & 0x3f == 0, "...and the owner's alone")
	_ok(Browsing.SITES.all(func(s: Dictionary) -> bool:
		return String(s["url"]).begins_with("https://")), "every site is over https")
	_ok(not Browsing.open("https://example.org").is_empty(), "a test opens no browser")
	var heard := []
	Browsing.opener = heard.append
	_ok(Browsing.open("https://example.org").is_empty() and heard == ["https://example.org"], "...and hears what would be")
	Browsing.opener = Callable()
	heard.clear()
	Browsing.shown_in = func(url: String) -> String:
		heard.append(url)
		return ""
	_ok(Browsing.open("https://example.org").is_empty() and heard == ["https://example.org"],
		"a page goes to the place inside the app")
	Browsing.shown_in = Callable()
	Files.remove_tree(ROOT)
	quit(1 if _fails > 0 else 0)
