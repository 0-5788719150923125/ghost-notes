extends Node

## TikTokPage - TikTok's own upload page, filled for the author: opened in ghost's browser ([Browsing]'s profile, by [WebWindow]:
## signed in to TikTok in any window of it, the author is signed in here), the video given to it, the caption typed and the
## AI-generated label turned on. THE AUTHOR PRESSES POST, after looking it over and picking who sees it; nothing here ever does,
## and a question TikTok asks (a captcha, a code) is the author's to answer in the window. THE AUTHOR SIGNS IN BY HAND, in a
## window ghost cannot read, and closes it ([method WebWindow.by_hand]): Google, and others TikTok signs in through, refuse a
## browser a program speaks to.
##
##   var res: Dictionary = await page.fill(file, caption, true)    # {missed: [...]}, or {error}
##   page.posted                                                   # emitted once the author has posted it
##
## The page is found by what its parts are (a file input, a text editor, a switch beside the words "AI-generated"), never by its
## class names, which change. What cannot be filled is said in `missed`, for the author to do there, and never stops the rest.
##
## [method until] is when the kept sign-in lapses, as the browser said when last open (`page.json`; the cookie's value stays in
## the browser). Loaded by path (no class_name), by [TikTok].

const WebWindow := preload("res://src/platform/web_window.gd")

## The video the page holds was posted by the author.
signal posted

const UPLOAD := "https://www.tiktok.com/tiktokstudio/upload?lang=en"
const COOKIE := "sessionid"
## How long the page has to show its parts, in seconds.
const FORM_WAIT := 60.0
const EDITOR_WAIT := 60.0
const SWITCH_WAIT := 15.0
## Seconds between looks at the page, and for what TikTok writes in the caption itself to land before it is replaced.
static var look_every := 1.0
static var settle := 3.0
## The page opened: TikTok's, unless a test stands in for it.
static var address := UPLOAD

## What every look at the page starts with: the documents it is made of, and what can be seen of them.
const _LOOK := """
const docs = [document];
for (const f of document.querySelectorAll('iframe')) { try { if (f.contentDocument) docs.push(f.contentDocument); } catch (e) {} }
const all = (s) => docs.flatMap((d) => [...d.querySelectorAll(s)]);
const seen = (e) => { const r = e.getBoundingClientRect(); return r.width > 0 && r.height > 0; };
const editor = () => all('[contenteditable="true"]').find(seen);
const file = () => all('input[type="file"]').find((e) => /video|mp4/.test(e.accept)) || all('input[type="file"]')[0];
const on = (e) => e.checked === true || e.getAttribute('aria-checked') === 'true';
const label = () => {
	const said = all('span, div, label, p, h3, h4').filter((e) => seen(e) && e.children.length < 3
		&& /^AI-generated/i.test(e.textContent.trim()) && e.textContent.trim().length < 60);
	for (const e of said) for (let up = e, n = 0; up && n < 6; up = up.parentElement, n++) {
		const s = up.querySelectorAll('[role="switch"], input[type="checkbox"]');
		if (s.length === 1) return s[0];
		if (s.length > 1) break;
	}
	return null;
};
"""

var _window: WebWindow
var _watching := false
var _stop := false


func _ready() -> void:
	_window = WebWindow.new(Browsing.profile)
	add_child(_window)


## Is the page open, whether it is being filled or waits for the author?
func is_open() -> bool:
	return _window != null and _window.is_open()


## Does the page hold a video the author has not posted yet?
func waiting() -> bool:
	return _watching


## Can it be opened on this machine?
static func has_browser() -> bool:
	return not WebWindow.program().is_empty()


# --- the sign-in ---------------------------------------------------------------------------------

## Where what is known of the sign-in is kept, beside the account's (TikTok's `root`, which sets it).
static var folder := "user://tiktok"


static func _folder() -> String:
	return folder


## When the sign-in kept in the browser lapses, as unix seconds; 0 while there is none.
static func until() -> float:
	var d: Variant = Files.json(_folder().path_join("page.json"))
	var t := float((d as Dictionary).get("until", 0.0)) if d is Dictionary else 0.0
	return t if t > Time.get_unix_time_from_system() else 0.0


## Is the author signing in, in a window of their own that waits for them to close it?
func signing() -> bool:
	return _window != null and _window.in_hand()


## Is it waiting for the author to close a browser window of theirs, before it can go on?
func held_up() -> bool:
	return _window != null and _window.held_up


## The sign-in there already, else the page opened for the author to sign in and, once they have closed it, a look whether they
## did: "" then, else why not.
func sign_in() -> String:
	_stop = false
	var held := await _window.held_until(COOKIE, address)
	if held != 0.0:
		_keep(held)
		return ""
	if _stop:
		return "stopped"
	var err := await _open_signed(true)
	await _window.close()
	return err


## Forget the sign-in: TikTok's goes from the browser, and every other site's stays.
func sign_out() -> void:
	_watching = false
	_window.let_go()
	var err := await _window.forget(address)
	if not err.is_empty():
		print("ghost: TikTok - still signed in on its page: " + err)
		return
	Files.remove(_folder().path_join("page.json"))
	print("ghost: TikTok - signed out of its page")


## Stop waiting for the page or its sign-in.
func stop() -> void:
	_stop = true
	_window.let_go()


## The page opened for ghost to fill, the author signed in and it ready for a file: "" then, else why not. They sign in by hand
## first where the browser holds no sign-in; [param ask]: it was looked for and is not there.
func _open_signed(ask: bool) -> String:
	if not ask and until() == 0.0:
		ask = await _window.held_until(COOKIE, address) == 0.0
		if _stop:
			return "stopped"
	if ask:
		var err := await _window.by_hand(address)
		if not err.is_empty() or _stop:
			return "stopped" if _stop else err
	# (shown inside the app where it has a place for pages, else in a window)
	var inside := Browsing.page_shown.is_valid()
	var opened := await _window.open(address, inside)
	if not opened.is_empty():
		return opened
	if await _window.cookie_until(COOKIE, address) == 0.0:
		if ask:
			return "nobody signed in before its window was closed"
		await _window.close()
		return "stopped" if _stop else await _open_signed(true)
	return await _signed_in()


## Wait until the page takes a file: "" then, else why not.
func _signed_in() -> String:
	var form_since := 0.0
	var sent := _now()
	while true:
		if _stop:
			return "stopped"
		if not _window.is_open():
			return "its window was closed"
		var signed := await _window.cookie_until(COOKIE, address)
		if signed != 0.0:
			if await _window.run("(() => {%s return !!file(); })()" % _LOOK) == true:
				_keep(signed)
				return ""
			if form_since == 0.0:
				form_since = _now()
			if _now() - form_since > FORM_WAIT:
				return "its upload page did not come up"
			if _now() - sent > 10.0 and not (await _window.address()).contains("/upload"):
				sent = _now()           # signing in can land on another of its pages
				await _window.go(address)
		else:
			return "its sign-in has ended"
		await _wait(look_every)
	return ""


static func _keep(lapses: float) -> void:
	var err := Files.write_private(_folder().path_join("page.json"), JSON.stringify({"until": lapses}))
	if not err.is_empty():
		push_warning("ghost: TikTok - when its sign-in lapses could not be kept: " + err)
	print("ghost: TikTok - signed in on its page, %s" % ("until the browser closes" if lapses < 0.0
		else "until " + Time.get_date_string_from_unix_time(int(lapses))))


# --- the upload ----------------------------------------------------------------------------------

## Open the page with the video at [param file], [param caption] and, where [param aigc], the AI-generated label, and leave it to
## the author: `{missed}`, what is left for them to fill beside the post itself, or `{error}`.
func fill(file: String, caption: String, aigc: bool) -> Dictionary:
	_stop = false
	_watching = false
	var err := await _open_signed(false)
	if err.is_empty():
		err = await _window.give_file("(() => {%s return file(); })()" % _LOOK, file)
	if not err.is_empty():
		return {"error": err}
	var missed := PackedStringArray()
	if not await _until("!!editor()", EDITOR_WAIT):
		if not _window.is_open():
			return {"error": "its window was closed"}
		missed.append("the caption")
	else:
		await _wait(settle)
		if not await _write_caption(caption) and not await _write_caption(caption):
			missed.append("the caption")
	if aigc and not await _label():
		missed.append("the AI-generated switch")
	if not _window.is_open():
		return {"error": "its window was closed"}
	await _window.run(_WATCH)
	await _window.show_page()
	if Browsing.page_shown.is_valid():
		Browsing.page_shown.call(_window)
	_watch()
	return {"missed": missed}


## Write [param caption] in place of what the editor holds, a key for each line's end and a space after each hashtag (the page
## offers a list at each, which Enter would pick from): whether the page then holds it.
func _write_caption(caption: String) -> bool:
	await _window.run("""(() => {%s const e = editor(); e.focus(); const r = e.ownerDocument.createRange();
		r.selectNodeContents(e); const s = e.ownerDocument.getSelection(); s.removeAllRanges(); s.addRange(r); })()""" % _LOOK)
	await _wait(0.2)
	await _window.press("Backspace", 8)
	var lines := caption.split("\n")
	for i in lines.size():
		if i > 0:
			await _window.press("Enter", 13, "\r")
		for part: String in pieces(lines[i]):
			await _window.type(part)
			if part.begins_with("#"):
				await _wait(0.2)
				await _window.type(" ")
	await _wait(0.5)
	var held: Variant = await _window.run("(() => {%s return editor().innerText; })()" % _LOOK)
	return same_words(str(held), caption)


## [param line] as it is typed: its hashtags one by one, and what stands between them.
static func pieces(line: String) -> PackedStringArray:
	var out := PackedStringArray()
	var at := 0
	for m in RegEx.create_from_string("(?<=^|\\s)(#[\\p{L}\\p{N}_]+)(?:\\s|$)").search_all(line):
		if m.get_start() > at:
			out.append(line.substr(at, m.get_start() - at))
		out.append(m.get_string(1))
		at = m.get_end()
	if at < line.length():
		out.append(line.substr(at))
	return out


## Are [param a] and [param b] the same words, however they are spaced?
static func same_words(a: String, b: String) -> bool:
	var rx := RegEx.create_from_string("[\\s\\x{A0}\\x{200B}\\x{FEFF}]+")
	return rx.sub(a, "", true) == rx.sub(b, "", true)


## Turn the AI-generated label on, opening the page's "Show more" where it is folded away: whether it is on.
func _label() -> bool:
	if not await _until("!!label()", 2.0):
		await _window.run("""(() => {%s const m = all('button, div, span').filter((e) => seen(e)
			&& /^show more$/i.test(e.textContent.trim())).pop(); if (m) m.click(); })()""" % _LOOK)
		if not await _until("!!label()", SWITCH_WAIT):
			return false
	await _window.run("(() => {%s const s = label(); if (!on(s)) s.click(); })()" % _LOOK)
	return await _until("(() => { const s = label(); return !!s && on(s); })()", 3.0)


## Whether [param js] comes true on the page within [param within] seconds.
func _until(js: String, within: float) -> bool:
	var t0 := _now()
	while _window.is_open() and not _stop:
		if await _window.run("(() => {%s return %s; })()" % [_LOOK, js]) == true:
			return true
		if _now() - t0 > within:
			return false
		await _wait(minf(look_every, 0.5))
	return false


## Notes in the page that the author pressed its Post (or Schedule), so leaving the page another way is not taken for it.
const _WATCH := """(() => {%s for (const d of docs) d.addEventListener('click', (ev) => {
	const b = ev.target.closest('button');
	if (b && /^(post|post now|schedule)$/i.test(b.textContent.trim())) sessionStorage.setItem('ghost_pressed', '1');
}, true); sessionStorage.removeItem('ghost_pressed'); })()""" % _LOOK


## Watch the page until the author posts it (its Post pressed, and the page gone on) or closes the window.
func _watch() -> void:
	_watching = true
	while _watching and _window.is_open():
		await _wait(look_every)
		if await _window.run("sessionStorage.getItem('ghost_pressed') === '1' && !location.pathname.includes('/upload')") == true:
			_watching = false
			print("ghost: TikTok - posted on its page")
			posted.emit()
	_watching = false


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


static func _now() -> float:
	return Time.get_unix_time_from_system()
