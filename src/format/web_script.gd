extends FormatPart
class_name WebScript

## WebScript - a chapter written as somebody browsing the web: the grammar a definition names as its part `web` (its `MARKS`,
## `REGIONS`, `BLOCKS` and [method classify], [ScriptGrammar]), so a script for that format is read on its definition's grammar
## ([method parse]); any device that shows web pages browses by its walk (the tablet format's screen, [BrowsingPart]; the Dispatch
## desk's tablet, [TabletPart]; both on one browsing engine, [ScreenBrowsing]). The chapter is ordinary markdown (what is on each
## page) plus own-line marks for what the hand does between them:
##
##     <!-- url: www.duckduckduck.mom -->    the page that follows lives at this address; with
##                                             nothing written under it, it is the real page there,
##                                             shown as a capture ([PageCapture])
##     <!-- search: What is the 7th Realm? -->   type this into the page's search box; the
##                                             results page follows
##     <!-- new tab -->                        open a blank tab (the next url is typed into it)
##     <!-- back -->                           back to the page before, scrolled where it was left
##     <!-- landscape -->  <!-- portrait -->   turn the picture (the camera turns, not the tablet)
##     <!-- skip -->                           shown, not read: the rest of this paragraph from the
##                                             end of its sentence, or on its own line, the whole
##                                             paragraph below it
##     <!-- filler: 3 -->                      three placeholder stories (squiggles) here
##     <!-- nav: Forums | Members | Rules -->  the site's own menu, in the row under its name (a later page of
##                                             the site keeps it); with none, that row is squiggles
##     <!-- post: nightlog | Member · 1,204 posts | Tue 22:14 -->   a forum post: who wrote it, what the forum
##                                             says of them (parted by ·), and when; what follows is its body
##                                             until the next post, a heading, a rule or the page's end - set
##                                             beside an author's column with an avatar, as a forum sets it
##     <!-- pager: 245 -->                     Back (grayed), the page numbers to 245 with the first marked, and Next:
##                                             a listing's first page of many (a forum board's threads)
##     > words                                 a quote, set in a tinted box (a forum reply quoting another)
##     <!-- chat: 3 --> ... <!-- /chat -->     a live chat ([method chat_of]): the page fits the screen and never
##                                             scrolls, the chat filling what is left under what is written, its
##                                             messages streaming in drawn from a bank, paid ones standing above
##                                             them, a message box at the foot
##
## How a page is reached is inferred. The first url opens the browser from the home screen on a blank
## tab and is typed into it; a url linked from the page on screen (`[word](url)`) is scrolled to and
## tapped; any other url is typed into the address bar (the address of the page already up replaces it:
## nothing is added to go back to). A page grows a search box when a search is made on it; a search with
## no page up, or in a blank tab, is typed into the address bar. A heading with no text under it gets
## squiggles for a body, and every page is padded with placeholder stories so there is something to
## scroll past ([member WebPage.placeholders]). `<br>` in a line breaks it; in a table cell, what follows it is the
## cell's detail, set smaller (a forum board's description under its name).
##
## Nothing is read off the screen: no title is announced, text before the first url is not spoken, and
## a page's own opening title (its first `#` heading) is shown and skipped. A source cited in parentheses, (Author, 2015), is
## shown and never read; footnoted ([Citations], the browsing part's rows), its mark rides on the word before it (`cites`).
##
## A reader skims: wherever the reading passes over something it does not read (a skipped tail or
## paragraph, a picture, placeholder stories) the hand gets a skim - a beat of stillness, then a slow
## drag down the page, stopping on each picture, to the next words read. The voice rests for it like any
## other action. A skip mark set mid-sentence takes effect at the end of that sentence.
##
## One walk, two readers: [method parse] builds the pages and words the format draws and, in the same
## pass, the text the voice reads ([member speakable]): skipped text removed, link targets dropped, and
## every run of actions replaced by one rest long enough to perform them (`<!-- action-hold: S -->`,
## which the Generative panel splices like a hesitation). The rest and the format's schedule come from
## the same [method phases].
##
## The Dispatch desk's script ([DispatchScript]) writes its page fences and marks out as these marks, and each action says which
## mark made it (`mark`).

## What a chapter is read by ([method ScriptGrammar.blocks]): own-line actions (each mark's verb its handler), a live chat as a
## region ([method chat_of]), and markdown's blocks ([method classify]); a paragraph's lines, stripped, run on with a space, its
## notes and voice marks kept in it, and a comment over several lines kept as written. [method parse] walks them ([method
## ScriptGrammar.each_block]).
const MARKS := {"url": "on_url", "search": "on_search", "new tab": "on_new_tab", "back": "on_back", "landscape": "on_turn",
	"portrait": "on_turn", "rotate": "on_turn", "filler": "on_filler", "redirect": "on_redirect", "notify": "on_notify",
	"nav": "on_nav", "post": "on_post", "pager": "on_pager"}
const REGIONS := {"chat": "chat_of"}
const BLOCKS := {"para": "on_para", "item": "on_item", "quote": "on_quote", "table": "on_table", "heading": "on_heading",
	"rule": "on_rule", "image": "on_image", "outro": "on_outro", "skip": "on_skip", "speaker": "on_speaker", "chat": "on_chat"}
const IN_PARA := ["voice", "note", "heard"]
const PARA_JOIN := " "
const PARA_STRIP := true
const RUN_RAW := true
const LINES := true
## A redirect: `<!-- redirect -->` before a page's url sends the tap (or typed address) through a chain
## of addresses the reader never asked for, each in the address bar for HOP_S with a blank
## "Redirecting…" page between. Bare, REDIRECT_HOPS hops made up from the page's own site
## (`auto_hops`); or `<!-- redirect: a.example/x, b.example/y -->` names them.
const HOP_S := 1.1
## Six: a scam's chain bounces through a good many - three was "too quick for my taste".
const REDIRECT_HOPS := 6
## A notification: `<!-- notify: Sender | Subject | Preview -->` drops a banner from the top of the
## screen NOTE_IN after the next word read begins, holds it NOTE_HOLD and slides it away in NOTE_SLIDE.
## Not read aloud, and the voice does not wait for it.
const NOTE_IN := 1.0
## Six seconds: at 3.6 a banner was "barely long enough to even read it".
const NOTE_HOLD := 6.0
const NOTE_SLIDE := 0.35
## The notification mark anywhere in a paragraph, and the token it leaves in its place so its banner is
## timed from the word read after it.
const NOTIFY := "<!--\\s*notify\\s*:\\s*([\\s\\S]*?)\\s*-->"
const NOTE_MARK := "\uE0F5"
## A live chat on a page ([constant REGIONS]), its lines between `<!-- chat: 3 -->` and `<!-- /chat -->` (or the next action),
## never read aloud: `<!-- chat: 3 -->` (about
## that many messages a second, [constant CHAT_RATE] without a number), then lines of
##     names: owl_at_three, juniper.k, ...     the names messages are drawn from (as many lines as wanted)
##     - lights off, headphones on             a message in the bank, drawn at random, each by a name drawn at random
##     $2 juniper.k: could you say "home"?     a paid message standing above the stream from the start
##     me: nightdesk                           the name a reply sent on this page goes out under ([WebPage])
##     tip: $5                                 what that reply pays: sent, it stands at the top of the paid ones, lit
## The stream is a pure function of show time and the page's address, so it plays the same live and in an export.
const CHAT_PAID := "^\\s*(\\S*\\d\\S*)\\s+([^:]+?)\\s*:\\s*(.+)$"
const CHAT_RATE := 2.5
## Inline or own-line: stop reading here.
const SKIP := "<!--\\s*skip\\s*-->"
const LINK := "\\[([^\\]]+)\\]\\(([^)\\s]+)\\)"
## A list item: `- `, `* `, `+ ` or `1.` / `1)` at the start of a line. Each item is its own block (set
## with a bullet, read as its own short paragraph); a list ends on a pager.
const LIST_ITEM := "^\\s*([-*+]|\\d+[.)])\\s+(.+)$"
## A quote: `> ` at the start of a line; lines one after another are one quote.
const QUOTE := "^\\s*>\\s?(.*)$"
## A line break inside a line (`<br>`), and the token it leaves among the words: the word after it carries `brk`.
const BREAK := "(?i)\\s*<br\\s*/?>\\s*"
const BREAK_MARK := "\uE0F6"
## Round a citation's words among a paragraph's ([constant Manuscript.CITATION]): what they fence is shown, never spoken.
const CITE_OPEN := "\uE0F8"
const CITE_CLOSE := "\uE0F9"
## A table: lines that start with a pipe. With the `|---|---|` rule as its second line the first row is
## a header, shown and not read. The body is read row by row, cell by cell, each cell a sentence; a
## `<!-- skip -->` in a cell keeps the rest of that cell off the voice.
const TABLE_ROW := "^\\s*\\|"
const TABLE_RULE := "^\\s*\\|?\\s*:?-{2,}:?\\s*(\\|\\s*:?-{2,}:?\\s*)*\\|?\\s*$"
## What makes a chapter a browsing one: nothing is rewritten for any other.
const WEB_MARK := "<!--\\s*(?:url|search)\\s*:"
## Whose results a search typed into the address bar brings up before any search engine has been used.
const ENGINE := "search"
const SKIP_MARK := ""

## Seconds per typed character, on average (a lazy typist on glass). Each letter is a little early or
## late ([method char_times]), and a word break costs WORD_PAUSE more.
const CHAR := 0.21
const WORD_PAUSE := 0.3
## How long a reader lingers on a real page before moving on: it is not read aloud, so as long as a
## skim past a picture and a screenful of text.
const REAL_LINGER_WORDS := 120
## Seconds a page that has just come up is looked at, still, before anything else happens on it, so the
## viewer can orient to the context switch. A page come back to is known: a shorter look.
const ARRIVE_LOOK := 3.0
## The pause before a new tab: deciding what to look for next.
const THINK := 2.2
## Seconds a link is looked at, still, between the scroll that brings it into view and the tap. A link
## already on screen is looked at for as long.
const LINK_LOOK := 1.2
const RETURN_LOOK := 1.5
## Seconds a skim holds still on where it stopped before the reading there starts.
const SKIM_LOOK := 2.0
## What a skim costs each picture it passes: a drag to it, then a look at it.
const PICTURE_DRAG := 1.4
const PICTURE_HOLD := 3.0
const PICTURE_DWELL := PICTURE_DRAG + PICTURE_HOLD
## A skim is owed for this many unread words, or for any picture or placeholder story.
const SKIM_WORDS := 12


## [param pattern] compiled once ([method Manuscript._rx], safe from a worker).
static func _rx(pattern: String) -> RegEx:
	return Manuscript._rx(pattern)


## Does [param body] use the browsing marks at all?
static func is_web(body: String) -> bool:
	return _rx(WEB_MARK).search(body) != null


## [param body] as the voice should read it - see the class note. Any other chapter is
## returned untouched.
static func speakable(body: String) -> String:
	if not is_web(body):
		return body
	return String(parse(body)["speakable"])


## The timing of each action, in seconds from its start: every key is a moment the format draws
## something at, `end` is how long the voice rests for it. Scaled as a whole when a reading leaves less
## room than this.
##
## Every arrival ends on a look: an action that brings up a page (open, link, type, search) runs on for
## [constant ARRIVE_LOOK] after the page shows, so the new page sits still while the viewer takes it in.
## Back, to a page already seen, looks for [constant RETURN_LOOK].
##
## A link or typed address sent through [param hops] redirects shows its page HOP_S later per hop: the
## hops run from `hops0`.
static func phases(kind: String, text := "", n := 0, m := 0, hops := 0) -> Dictionary:
	var hop := HOP_S * float(hops)
	match kind:
		"skim":
			# past [param n] words nobody reads and [param m] pictures somebody looks at: a moment, then
			# a slow drag, a pause on each picture, a look at where it stopped, and on to the next words
			var e := clampf(1.8 + 0.025 * float(n), 2.0, 4.5) + PICTURE_DWELL * float(m)
			return {"rest": 0.8, "scroll0": 0.8, "scroll1": e - 0.35, "end": e - 0.35 + SKIM_LOOK}
		"wake":
			# a moment dark, the screen comes up, a beat on the home screen (the format starts the wake
			# at once and spends any slack on the home screen)
			return {"on0": 1.0, "on1": 1.8, "end": 3.2}
		"open":
			return {"tap": 0.3, "open0": 0.55, "open1": 1.05, "load0": 1.05, "show": 1.6,
				"load1": 1.9, "end": 1.6 + ARRIVE_LOOK}
		"link":
			# scroll to it if it is off screen, look at it, tap
			var tap := 1.5 + LINK_LOOK
			return {"scroll0": 0.0, "scroll1": 1.5, "tap": tap, "load0": tap + 0.15, "hops0": tap + 0.35,
				"show": tap + 0.75 + hop, "load1": tap + 1.05 + hop, "end": tap + 0.75 + hop + ARRIVE_LOOK}
		"type", "search":
			# reach for the field, the keyboard rises, type, look at it, go, wait for the page
			var c0 := 1.6
			var c1 := c0 + float(char_times(text)[text.length()])
			var go := c1 + 0.8
			return {"tap": 0.5, "edit": 0.85, "kb1": 1.3, "chars0": c0, "chars1": c1,
				"go": go, "kb0": go + 0.45, "load0": go + 0.1, "hops0": go + 0.5, "show": go + 1.0 + hop,
				"load1": go + 1.4 + hop, "end": go + 1.0 + hop + ARRIVE_LOOK}
		"tab":
			# A new tab is a decision: the hand rests on the page it is leaving while the reader thinks,
			# then reaches for the +
			return {"think": THINK, "tap": THINK + 0.6, "add": THINK + 1.05, "end": THINK + 2.2}
		"back":
			# the page was seen already: it comes straight back, no load to wait for
			return {"tap": 0.6, "show": 1.0, "end": 1.0 + RETURN_LOOK}
		"rotate":
			# the camera turns with the old layout still on the screen, then the new layout dissolves in
			return {"cam1": 1.5, "fade0": 1.3, "fade1": 1.9, "end": 2.2}
	return {"end": 0.0}


## When each letter of [param text] is typed, from the first: `n + 1` offsets, the last being when typing
## ends. Uneven on purpose and the same every time for the same text, since the voice's rest and the
## screen are both sized from it.
static func char_times(text: String) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var t := 0.0
	for i in text.length():
		out.append(t)
		var jitter := float(hash([text, i]) & 0xFF) / 255.0
		t += CHAR * lerpf(0.7, 1.35, jitter)
		if text[i] == " ":
			t += WORD_PAUSE
	out.append(t)
	return out


## The hops a bare `<!-- redirect -->` sends a page through, made up from its own site as a scam's
## funnel runs: the site's own tracker, an ad network's click, a partner's redirect, the partner's
## "deal", a payment gateway, and the partner's checkout.
static func auto_hops(url: String) -> Array:
	var host := host_of(url)
	var name := host.get_slice(".", 0)
	var h := "%06x" % (hash(url_key(url)) & 0xFFFFFF)
	return ["%s/out?ref=%s" % [host, h.substr(0, 4)],
		"adserve.trk%s.net/click?c=%s" % [h.substr(4, 2), h],
		"%s-partners.click/r/%s" % [name, h],
		"offers.%s-partners.click/deal/%s" % [name, h.substr(2, 4)],
		"pay.gateway-%s.io/session/%s" % [h.substr(0, 4), h],
		"secure.%s-partners.click/checkout?auto=1" % name]


## How a redirect chain's time is split between its hops: unevenly, as real redirects are, summing to
## HOP_S a hop. Fixed by the addresses.
static func hop_spans(hops: Array) -> PackedFloat32Array:
	var w := PackedFloat32Array()
	var total := 0.0
	for h: Variant in hops:
		var x := 0.5 + _unit(String(h))
		w.append(x)
		total += x
	for i in w.size():
		w[i] = w[i] / total * HOP_S * float(hops.size())
	return w


## Whether the page of hop [param url] shows anything at all. Most show nothing: the page goes white and
## stays white while the addresses change over it.
static func hop_shows(url: String) -> bool:
	return _unit(url + "|shows") < 0.4


static func _unit(s: String) -> float:
	return float(hash(s) & 0xFFFF) / 65535.0


## An address as a key: no scheme, no `www.`, no trailing slash, lower case.
static func url_key(url: String) -> String:
	var u := url.strip_edges().to_lower()
	for p: String in ["https://", "http://"]:
		if u.begins_with(p):
			u = u.substr(p.length())
	if u.begins_with("www."):
		u = u.substr(4)
	return u.rstrip("/")


static func host_of(url: String) -> String:
	return url_key(url).get_slice("/", 0).get_slice("?", 0)


## The chapter, walked once:
##
##     pages:   [{url, host, blocks, links: {url_key: word}, search_box, query, results}]
##     words:   [{text, norm, link, emph, spoken, page, block}]   page -1 = not on screen
##     spoken:  word indices the voice reads, in order
##     actions: [{kind, after, dur, text, page, from, word, to}]  `after` = spoken words before it
##     speakable: the text for the voice
##
## An action a url, search, new tab or back mark made also says which (`mark`, their count before it),
## the tab it is in (`tab`) and how many pages are behind it there (`behind`); `again` on an address that
## was the page's own.
##
## Text before the first url is on no page and is neither shown nor read.
##
## Read on the grammar of the definition keyed [param format_key] (its parts' marks, lines and fences with these), or on this
## grammar alone where none is named; a block another part answers is passed by ([method before_block]): it is that part's to act
## on, never a browsing page's.
static func parse(source: String, format_key := "") -> Dictionary:
	var w := _Walk.new()
	var g := ScriptGrammar.grammar(format_key, WebScript)
	w.run(ScriptGrammar.blocks(source, g), g)
	return {"pages": w.pages, "words": w.words, "spoken": w.spoken, "actions": w.actions,
		"notes": w.notes, "speakable": "\n".join(w.say)}


## Whether block [param blk] is this grammar's to walk ([method ScriptGrammar.each_block]): a mark of its own `MARKS`, a block of
## its own `BLOCKS`; another part's passed by.
static func before_block(_w: Object, blk: Dictionary, _bi: int) -> bool:
	if String(blk["kind"]) == "mark":
		return _verbs().has(String(blk.get("verb", "")))
	return BLOCKS.has(String(blk["kind"]))


static var _own_verbs := {}

## Its own marks' verbs as a grammar keys them (spaces dropped).
static func _verbs() -> Dictionary:
	if _own_verbs.is_empty():
		for verb: Variant in MARKS:
			_own_verbs[String(verb).replace(" ", "")] = true
	return _own_verbs


## What a format browsing these pages shows as pictures ([method Format.pictures_of], the note's Pictures card): the chapter's
## pictures, then its real pages, captured from the web and never painted (a row with a `url`, [PageCapture]).
static func pictures_in(body: String) -> Array:
	return Manuscript.images(body) + snapshots(body)


## The real pages of [param body], as picture rows for the Pictures card:
## `[{key, prompt, url, placement: "page"}]` - captured rather than painted.
static func snapshots(body: String) -> Array:
	if not is_web(body):
		return []
	var out: Array = []
	var seen := {}
	for p: Variant in parse(body)["pages"]:
		var pg: Dictionary = p
		if bool(pg.get("real", false)) and not seen.has(String(pg["snap"])):
			seen[String(pg["snap"])] = true
			out.append({"key": String(pg["snap"]), "prompt": String(pg["url"]), "url": String(pg["url"]),
				"placement": "page"})
	return out


## The library key a real page's capture is kept under.
static func snap_key(url: String) -> String:
	return Manuscript.image_key("page: " + url_key(url))


## What a line of a chapter is, where it is markdown's ([method ScriptGrammar.classify]): a table's row (`runs`, one table with
## the rows after it), a picture on its own line, the outro, a skip on its own line, a rule, a heading, a quote's line (`runs`) or
## a list's item (`opens` a paragraph its lines go on); {} for a line of a paragraph.
static func classify(line: String) -> Dictionary:
	var s := line.strip_edges()
	if _rx(TABLE_ROW).search(s) != null:
		return {"kind": "table", "runs": true, "text": s}
	var im := _rx(Manuscript.IMAGE).search(s)
	if im != null and im.get_start() == 0 and im.get_end() == s.length():
		var prompt := im.get_string(3).strip_edges()
		var key := Manuscript.image_key(prompt)
		if im.get_string(1) == "sketch":
			key = Manuscript.image_key("sketch: " + prompt)
		return {"kind": "image", "prompt": prompt, "key": key}
	if _rx("^" + Manuscript.OUTRO + "$").search(s) != null:
		return {"kind": "outro"}
	if _rx("^" + SKIP + "$").search(s) != null:
		return {"kind": "skip"}
	if s == "---" or s == "***" or s == "* * *":
		return {"kind": "rule"}
	if s.begins_with("#"):
		var level := 0
		while level < s.length() and s[level] == "#":
			level += 1
		return {"kind": "heading", "level": level, "raw": s.substr(level).strip_edges()}
	var qm := _rx(QUOTE).search(line)
	if qm != null:
		return {"kind": "quote", "runs": true, "text": qm.get_string(1).strip_edges()}
	var li := _rx(LIST_ITEM).search(line)
	if li != null:
		return {"kind": "item", "opens": true, "text": li.get_string(2).strip_edges(), "mark": li.get_string(1)}
	return {}


## A live chat's lines as its block ([constant REGIONS]; [param arg] what its mark says, its rate): `{kind: "chat", rate, names,
## said, paid, me, tip}`.
static func chat_of(arg: String, lines: PackedStringArray) -> Array:
	var rate := float(arg) if not arg.is_empty() else CHAT_RATE
	var chat := {"kind": "chat", "rate": clampf(rate, 0.1, 20.0), "names": PackedStringArray(), "said": PackedStringArray(),
		"paid": [], "me": "", "tip": ""}
	var names: PackedStringArray = chat["names"]
	var said: PackedStringArray = chat["said"]
	for line in lines:
		var s := String(line).strip_edges()
		if s.is_empty():
			continue
		var low := s.to_lower()
		if low.begins_with("names:"):
			for n in s.substr(6).split(","):
				if not n.strip_edges().is_empty():
					names.append(n.strip_edges())
		elif low.begins_with("me:"):
			chat["me"] = s.substr(3).strip_edges()
		elif low.begins_with("tip:"):
			chat["tip"] = s.substr(4).strip_edges()
		elif s.begins_with("- ") or s.begins_with("* "):
			said.append(s.substr(2).strip_edges())
		else:
			var pm := _rx(CHAT_PAID).search(s)
			if pm != null:
				(chat["paid"] as Array).append({"amount": pm.get_string(1), "name": pm.get_string(2), "text": pm.get_string(3)})
			else:
				said.append(s)
	chat["names"] = names if not names.is_empty() else PackedStringArray(["viewer"])
	chat["said"] = said
	return [chat]


# --- the marks ([constant MARKS]) and blocks ([constant BLOCKS]), each handed to the walk -------------------------------------

## `<!-- url: ... -->`: the page that follows lives at that address.
static func on_url(w: _Walk, blk: Dictionary, _bi: int) -> void:
	w.counted(w._on_url, String(blk["arg"]))

## `<!-- search: ... -->`: typed into the page's search box, the results page following.
static func on_search(w: _Walk, blk: Dictionary, _bi: int) -> void:
	w.counted(w._on_search, String(blk["arg"]))

## `<!-- new tab -->`: a blank tab.
static func on_new_tab(w: _Walk, blk: Dictionary, _bi: int) -> void:
	w.counted(w._on_new_tab, String(blk["arg"]))

## `<!-- back -->`: back to the page before.
static func on_back(w: _Walk, blk: Dictionary, _bi: int) -> void:
	w.counted(w._on_back, String(blk["arg"]))

## `<!-- landscape -->`, `<!-- portrait -->`, `<!-- rotate -->`: the picture turned.
static func on_turn(w: _Walk, blk: Dictionary, _bi: int) -> void:
	w._on_turn(String(blk["verb"]))

## `<!-- filler: 3 -->`: placeholder stories.
static func on_filler(w: _Walk, blk: Dictionary, _bi: int) -> void:
	w._on_filler(String(blk["arg"]))

## `<!-- redirect -->`: the next page reached through a chain of addresses.
static func on_redirect(w: _Walk, blk: Dictionary, _bi: int) -> void:
	w._on_redirect(String(blk["arg"]))

## `<!-- notify: ... -->` on its own line: a banner from the next word read.
static func on_notify(w: _Walk, blk: Dictionary, _bi: int) -> void:
	w._on_notify(String(blk["arg"]))

## `<!-- nav: ... -->`: the site's own menu.
static func on_nav(w: _Walk, blk: Dictionary, _bi: int) -> void:
	w._on_nav(String(blk["arg"]))

## `<!-- post: ... -->`: a forum post.
static func on_post(w: _Walk, blk: Dictionary, _bi: int) -> void:
	w._on_post(String(blk["arg"]))

## `<!-- pager: 245 -->`: a listing's first page of many.
static func on_pager(w: _Walk, blk: Dictionary, _bi: int) -> void:
	w._on_pager(String(blk["arg"]))

## A paragraph.
static func on_para(w: _Walk, blk: Dictionary, _bi: int) -> void:
	w._paragraph(String(blk["text"]), {})

## A list's item, its lines run on: items one after another are one list, a blank line between them included.
static func on_item(w: _Walk, blk: Dictionary, _bi: int) -> void:
	if w._last_kind != "item":
		w._list_id += 1
	var mark := String(blk["mark"])
	w._paragraph(String(blk["text"]), {"list": w._list_id, "mark": mark if mark.is_valid_int() or mark.ends_with(".") \
		or mark.ends_with(")") else ""})

## A quote, its lines one after another (an empty one keeps it going).
static func on_quote(w: _Walk, blk: Dictionary, _bi: int) -> void:
	var said := PackedStringArray()
	for t: Variant in blk["lines"]:
		if not String(t).is_empty():
			said.append(String(t))
	if not said.is_empty():
		w._paragraph(" ".join(said), {"quote": true})

## A table's rows.
static func on_table(w: _Walk, blk: Dictionary, _bi: int) -> void:
	w._table_of(PackedStringArray(blk["lines"]))

## A heading: it ends a forum post.
static func on_heading(w: _Walk, blk: Dictionary, _bi: int) -> void:
	w._in_post = 0
	w._block({"kind": "heading", "level": int(blk["level"]), "raw": String(blk["raw"])})

## A rule: it ends a forum post.
static func on_rule(w: _Walk, _blk: Dictionary, _bi: int) -> void:
	w._in_post = 0
	w._block({"kind": "rule"})

## A picture on its own line.
static func on_image(w: _Walk, blk: Dictionary, _bi: int) -> void:
	w._block({"kind": "image", "prompt": String(blk["prompt"]), "key": String(blk["key"])})

## The outro: the end starts here - a mark for the voice, nothing on the page.
static func on_outro(w: _Walk, blk: Dictionary, _bi: int) -> void:
	w.say.append(String(blk["line"]).strip_edges())
	w.say.append("")

## A skip on its own line: the paragraph below it shown, not read.
static func on_skip(w: _Walk, _blk: Dictionary, _bi: int) -> void:
	w._skip_next = true

## A speaker cue: the voice's.
static func on_speaker(w: _Walk, blk: Dictionary, _bi: int) -> void:
	w.say.append(String(blk["line"]).strip_edges())

## A live chat ([method chat_of]).
static func on_chat(w: _Walk, blk: Dictionary, _bi: int) -> void:
	w._block(blk)


class _Walk:
	var pages: Array = []
	var words: Array = []
	var spoken := PackedInt32Array()
	var actions: Array = []
	var notes: Array = []            # notification banners: {sender, title, body, after}
	var say := PackedStringArray()

	var _cur := -1               # the page being written, -1 before the first url
	var _list_id := 0
	var _last_kind := ""            # the kind of the last block put on the page
	var _skip_next := false
	var _redirect: Variant = null   # hops for the next page reached: null none, [] made up
	var _browser := false
	var _fresh_tab := false
	var _landscape := false
	var _hold := 0.0             # seconds of action waiting for the next spoken words
	# what the reading has passed over since the last words read on this page
	var _skim_words := 0
	var _skim_fill := 0
	var _skim_pics: Array = []
	var _hist: Array = [[]]      # per tab: the pages behind the one shown
	var _tab := 0
	var _returned := false       # back on a page already written: nothing more may be added to it
	var _engine := ""            # the host of the search engine last searched on
	var _marks := 0              # the url, search, new tab and back marks walked
	var _mark := -1              # the one being walked, -1 outside one
	var _posts := 0              # the forum posts on the page being written
	var _in_post := 0            # the post the blocks being written belong to (1 the page's first), 0 outside one

	## Every block of the chapter walked ([method ScriptGrammar.each_block] on grammar [param g]), the last rest written and every
	## page finished.
	func run(all: Array, g: Dictionary) -> void:
		ScriptGrammar.each_block(all, g, self)
		if _hold > 0.0:
			say.append("<!-- action-hold: %.2f -->" % _hold)
		for p: Variant in pages:
			_finish_page(p)

	## A paragraph, a quote or a list's item ([param item]: {} for a paragraph) as a block - but a line of nothing but notes
	## neither prints nor reads.
	func _paragraph(raw: String, item: Dictionary) -> void:
		if WebScript._rx(Manuscript.COMMENT).sub(raw, "", true).strip_edges().is_empty() \
				and WebScript._rx(WebScript.SKIP).search(raw) == null:
			return
		if item.is_empty():
			_block({"kind": "para", "raw": raw})
		elif bool(item.get("quote", false)):
			_block({"kind": "quote", "raw": raw})
		else:
			_block({"kind": "item", "raw": raw, "list": int(item["list"]), "mark": String(item["mark"])})

	## A table's lines as a block: the header (when the rule follows it) and the rows, every row
	## padded to the widest.
	func _table_of(lines: PackedStringArray) -> void:
		var head: Array = []
		var rows: Array = []
		for k in lines.size():
			if k == 1 and WebScript._rx(WebScript.TABLE_RULE).search(lines[k]) != null:
				head = rows.pop_back()
				continue
			rows.append(_cells(lines[k]))
		var n := head.size()
		for r: Variant in rows:
			n = maxi(n, (r as Array).size())
		for r: Variant in [head] + rows:
			while not (r as Array).is_empty() and (r as Array).size() < n:
				(r as Array).append("")
		_block({"kind": "table", "head": head, "rows": rows})

	static func _cells(line: String) -> Array:
		var s := line.strip_edges().trim_prefix("|")
		if s.ends_with("|"):
			s = s.substr(0, s.length() - 1)
		var out: Array = []
		for c in s.split("|"):
			out.append(String(c).strip_edges())
		return out

	## Close a block: tokenize it onto the page, and hand what of it is spoken to the voice,
	## after any rest the hand is owed. Nothing before the first page exists.
	func _block(b: Dictionary) -> void:
		var lead_skip := _skip_next
		_skip_next = false
		if _cur < 0:
			return
		if _returned:
			# the page came back as it was left; writing more onto it would change a page already seen
			push_warning("tablet: text after <!-- back --> belongs to no page - follow it with a url, a search or another back")
			return
		var page: Dictionary = pages[_cur]
		var bi := (page["blocks"] as Array).size()
		if _in_post > 0 and String(b["kind"]) != "rule":
			b["post"] = _in_post
		# A page's opening title is shown, not read (a site's name, an article's title).
		if bi == 0 and String(b["kind"]) == "heading" and int(b["level"]) == 1:
			lead_skip = true
		match String(b["kind"]):
			"image":
				_skim_pics.append(bi)
			"filler":
				_skim_fill += int(b["n"])
		var table := String(b["kind"]) == "table"
		if b.has("raw") or table:
			var raw := ""
			var text := ""
			if table:
				for row: Variant in [b["head"]] + b["rows"]:
					for i in (row as Array).size():
						row[i] = _snap_skip(String(row[i]))
				text = _table_text(b, lead_skip)
			else:
				raw = _snap_skip(String(b["raw"]))
				b["raw"] = raw
				text = _spoken_text(raw, lead_skip)
			var skim := {}
			if not text.strip_edges().is_empty() and (_skim_words >= WebScript.SKIM_WORDS
					or _skim_fill > 0 or not _skim_pics.is_empty()):
				skim = {"kind": "skim", "from": _cur, "n": _skim_words + 20 * _skim_fill,
					"m": _skim_pics.size(), "pics": _skim_pics.duplicate()}
				_act(skim)
			b["words"] = _table_words(b, lead_skip, bi) if table else _tokenize(raw, lead_skip, bi)
			if not text.strip_edges().is_empty():
				_skim_words = 0
				_skim_fill = 0
				_skim_pics = []
				if _hold > 0.0:
					say.append("<!-- action-hold: %.2f -->" % _hold)
					say.append("")
					_hold = 0.0
				var hashes := "#".repeat(int(b["level"])) + " " if b["kind"] == "heading" else ""
				say.append(hashes + text)
				say.append("")
				page["read"] = true
			# words after the skip count toward the next skim (a citation's are passed over, not skimmed)
			for wi in (b["words"] as PackedInt32Array):
				if not bool((words[wi] as Dictionary)["spoken"]) and not (words[wi] as Dictionary).has("cited"):
					_skim_words += 1
			if not skim.is_empty():
				for wi in (b["words"] as PackedInt32Array):
					if bool((words[wi] as Dictionary)["spoken"]):
						skim["word"] = wi
						break
		(page["blocks"] as Array).append(b)
		_last_kind = String(b["kind"])

	## A skip mark mid-sentence moves to the end of that sentence; one with no sentence end after
	## it reads the paragraph to its end.
	static func _snap_skip(raw: String) -> String:
		var m := WebScript._rx(WebScript.SKIP).search(raw)
		if m == null:
			return raw
		var before := WebScript._rx("<!--[\\s\\S]*?-->").sub(raw.substr(0, m.get_start()), "", true).strip_edges()
		if before.is_empty() or WebScript._rx("[.!?:;][\"'\\)\\]”’*_]*$").search(before) != null:
			return raw
		var rest := raw.substr(m.get_end())
		var end := WebScript._rx("[.!?][\"'\\)\\]”’*_]*(?=\\s|$)").search(rest)
		var head := raw.substr(0, m.get_start()).rstrip(" ")
		if end == null:
			return head + " " + rest.strip_edges()
		return head + " " + rest.substr(0, end.get_end()).strip_edges() + " " \
			+ m.get_string() + " " + rest.substr(end.get_end()).strip_edges()

	## The words of [param raw], onto the global list: links kept as targets, emphasis as a
	## level, everything after a skip mark shown but not spoken, the first word `lead`.
	func _tokenize(raw: String, skipping: bool, block: int) -> PackedInt32Array:
		var out := PackedInt32Array()
		var text := WebScript._rx(Manuscript.HESITATION).sub(raw, "", true)
		text = WebScript._rx(WebScript.SKIP).sub(text, " " + WebScript.SKIP_MARK + " ", true)
		# a notification in the paragraph becomes a token of its own, timed from the word after it
		var inline_notes: Array = []
		for m in WebScript._rx(WebScript.NOTIFY).search_all(text):
			inline_notes.append(_note_of(m.get_string(1)))
		text = WebScript._rx(WebScript.NOTIFY).sub(text, " " + WebScript.NOTE_MARK + " ", true)
		text = _strip_other_notes(text)
		text = WebScript._rx(WebScript.BREAK).sub(text, " " + WebScript.BREAK_MARK + " ", true)
		text = WebScript._rx(Manuscript.CITATION).sub(text, " " + WebScript.CITE_OPEN + "$0" + WebScript.CITE_CLOSE, true)
		var citing := false
		var brk := false
		var segs: Array = []
		var at := 0
		for m in WebScript._rx(WebScript.LINK).search_all(text):
			segs.append([text.substr(at, m.get_start() - at), ""])
			segs.append([m.get_string(1), m.get_string(2)])
			at = m.get_end()
		segs.append([text.substr(at), ""])
		var emph := 0
		# a word written hard against the one before (a period after a link) is glued to it
		var tight := false
		for sg: Variant in segs:
			var link := String(sg[1])
			var first := true
			var seg := String(sg[0])
			var glue := tight and not seg.is_empty() and seg[0] != " "
			tight = not seg.is_empty() and seg[seg.length() - 1] != " "
			for tok in seg.split(" ", false):
				var t := String(tok).strip_edges()
				if t == WebScript.SKIP_MARK:
					skipping = true
					continue
				if t == WebScript.BREAK_MARK:
					brk = true
					continue
				if t == WebScript.NOTE_MARK:
					if not inline_notes.is_empty():
						var n: Dictionary = inline_notes.pop_front()
						n["after"] = spoken.size()
						notes.append(n)
					continue
				# a citation's words are shown and not spoken; a footnote's mark rides on the word before it
				var cite_ends := t.contains(WebScript.CITE_CLOSE)
				if t.contains(WebScript.CITE_OPEN):
					citing = true
				t = t.replace(WebScript.CITE_OPEN, "").replace(WebScript.CITE_CLOSE, "")
				var cites := Citations.marks_in(t)
				if not cites.is_empty():
					t = Citations.unmarked(t)
					if t.is_empty() and not out.is_empty():
						var was: PackedInt32Array = (words[out[out.size() - 1]] as Dictionary).get("cites", PackedInt32Array())
						was.append_array(cites)
						words[out[out.size() - 1]]["cites"] = was
				var unsaid := citing
				if cite_ends:
					citing = false
				if t.is_empty():
					continue
				# emphasis: a run of `*`/`_` opening a word turns a level on, closing one off
				var lvl := emph
				var open := _run_len(t, true)
				if open > 0:
					lvl = 2 if open >= 2 else 1
					emph = lvl
					t = t.substr(open)
				# a closing run may stand before the word's own punctuation (`members**,`)
				var tail := WebScript._rx("[*_]+([.,;:!?)\\]]+)$").search(t)
				var close := _run_len(t, false)
				if tail != null and tail.get_start() > 0:
					t = t.substr(0, tail.get_start()) + tail.get_string(1)
					emph = 0
				elif close > 0:
					t = t.substr(0, t.length() - close)
					emph = 0
				if t.is_empty():
					continue
				var wi := words.size()
				words.append({"text": t, "norm": WordMatch.norm(t), "link": link,
					"emph": lvl, "spoken": not skipping and not unsaid, "page": _cur, "block": block})
				if not cites.is_empty():
					words[wi]["cites"] = cites
				if unsaid:
					words[wi]["cited"] = true
				if glue:
					words[wi]["glue"] = true
					glue = false
				if brk:
					words[wi]["brk"] = true
					brk = false
				# the first word of a run of text set apart (a paragraph, heading, item or cell)
				if out.is_empty():
					words[wi]["lead"] = true
				out.append(wi)
				if not skipping and not unsaid:
					spoken.append(wi)
				if not link.is_empty() and first and _cur >= 0:
					var links: Dictionary = (pages[_cur] as Dictionary)["links"]
					var k := WebScript.url_key(link)
					if not links.has(k):
						links[k] = wi
				first = false
		return out

	## What the voice reads of a table: its body, row by row, each cell a sentence of its own.
	func _table_text(b: Dictionary, lead_skip: bool) -> String:
		var out := PackedStringArray()
		for row: Variant in b["rows"]:
			for c: Variant in row:
				var t := _spoken_text(String(c), lead_skip)
				if t.is_empty():
					continue
				if WebScript._rx("[.!?:;][\"'\\)\\]”’*_]*$").search(t) == null:
					t += "."
				out.append(t)
		return " ".join(out)

	## A table's words onto the global list in reading order, the header's shown only, and each
	## cell's words kept on the block (`head_cells`, `row_cells`) for the page to set in its grid.
	func _table_words(b: Dictionary, lead_skip: bool, bi: int) -> PackedInt32Array:
		var all := PackedInt32Array()
		var hc: Array = []
		for c: Variant in b["head"]:
			var w := _tokenize(String(c), true, bi)
			hc.append(w)
			all.append_array(w)
		var rc: Array = []
		for row: Variant in b["rows"]:
			var cells: Array = []
			for c: Variant in row:
				var w := _tokenize(String(c), lead_skip, bi)
				cells.append(w)
				all.append_array(w)
			rc.append(cells)
		b["head_cells"] = hc
		b["row_cells"] = rc
		return all

	static func _run_len(t: String, lead: bool) -> int:
		var n := 0
		var L := t.length()
		while n < L - 1:
			var c := t[n] if lead else t[L - 1 - n]
			if c != "*" and c != "_":
				break
			n += 1
		return n

	static func _strip_other_notes(text: String) -> String:
		return WebScript._rx("<!--[\\s\\S]*?-->").sub(text, "", true)

	## What the voice reads of [param raw]: up to a skip mark, links as their words, every note
	## but a hesitation gone (the panel turns those into rests).
	func _spoken_text(raw: String, lead_skip: bool) -> String:
		if lead_skip:
			return ""
		var m := WebScript._rx(WebScript.SKIP).search(raw)
		var t := raw.substr(0, m.get_start()) if m != null else raw
		t = Citations.unmarked(Manuscript.without_citations(t))
		t = WebScript._rx(WebScript.LINK).sub(t, "$1", true)
		t = WebScript._rx("([^.!?:;\\s])" + WebScript.BREAK).sub(t, "$1. ", true)
		t = WebScript._rx(WebScript.BREAK).sub(t, " ", true)
		var res := ""
		var at := 0
		for c in WebScript._rx(Manuscript.COMMENT).search_all(t):
			res += t.substr(at, c.get_start() - at)
			if WebScript._rx(Manuscript.HESITATION).search(c.get_string()) != null \
					or WebScript._rx(Manuscript.OUTRO).search(c.get_string()) != null:
				res += c.get_string()
			at = c.get_end()
		# a note taken out mid-sentence leaves its two spaces behind
		return WebScript._rx(" {2,}").sub(res + t.substr(at), " ", true).strip_edges()

	func _act(a: Dictionary) -> void:
		if actions.is_empty() and String(a["kind"]) != "wake":
			_act({"kind": "wake"})
		if _mark >= 0 and not String(a["kind"]) in ["wake", "skim"]:
			a["mark"] = _mark
			a["tab"] = _tab
			a["behind"] = (_hist[_tab] as Array).size()
		a["after"] = spoken.size()
		a["dur"] = float(WebScript.phases(String(a["kind"]), String(a.get("text", "")),
			int(a.get("n", 0)), int(a.get("m", 0)), (a.get("hops", []) as Array).size())["end"])
		actions.append(a)
		_hold += float(a["dur"])

	## Leaving the page on screen. A real page (nothing written for it) is not read, so it is looked at
	## before the hand moves on: a slow drag down it and a pause.
	func _leave() -> void:
		if _cur < 0 or _returned:
			return
		var page: Dictionary = pages[_cur]
		if (page["blocks"] as Array).is_empty() and not bool(page.get("lingered", false)):
			page["lingered"] = true
			_act({"kind": "skim", "from": _cur, "n": WebScript.REAL_LINGER_WORDS, "m": 1,
				"pics": [], "word": -1, "depth": 0.35})

	static func _written_blocks(p: Dictionary) -> int:
		var n := 0
		for b: Variant in p["blocks"]:
			if (b as Dictionary)["kind"] != "filler":
				n += 1
		return n

	func _new_page(url: String) -> int:
		_posts = 0
		_in_post = 0
		pages.append({"url": url, "host": WebScript.host_of(url), "blocks": [], "links": {},
			"search_box": false, "query": "", "results": false})
		return pages.size() - 1

	## A notification's fields from `Sender | Subject | Preview`.
	static func _note_of(arg: String) -> Dictionary:
		var f := arg.split("|")
		return {"sender": String(f[0]).strip_edges(),
			"title": String(f[1]).strip_edges() if f.size() > 1 else "",
			"body": String(f[2]).strip_edges() if f.size() > 2 else ""}

	## The redirect hops waiting for the next page, made concrete for [param dest] - and gone.
	func _take_redirect(dest: String) -> Array:
		if _redirect == null:
			return []
		var hops: Array = _redirect
		_redirect = null
		return hops if not hops.is_empty() else WebScript.auto_hops(dest)

	## [param f] (a mark's method) done with [param arg] as a counted mark: a url, search, new tab or back - each action it makes
	## says which (`mark`).
	func counted(f: Callable, arg: String) -> void:
		_mark = _marks
		_marks += 1
		f.call(arg)
		_mark = -1

	## A notification banner from the next word read.
	func _on_notify(arg: String) -> void:
		var n := _note_of(arg)
		n["after"] = spoken.size()
		notes.append(n)

	## The hops the next page is reached through.
	func _on_redirect(arg: String) -> void:
		var named: Array = []
		for h in arg.split(",", false):
			if not String(h).strip_edges().is_empty():
				named.append(String(h).strip_edges())
		_redirect = named

	## A page at an address.
	func _on_url(arg: String) -> void:
		if arg.is_empty():
			return
		_leave()
		var from := _cur
		var p := _new_page(arg)
		var hops := _take_redirect(arg)
		# A link that redirects opens a tab of its own: the page it was tapped on stays in its
		# tab and the new tab has no history to go back to
		var links: Dictionary = (pages[from] as Dictionary)["links"] if from >= 0 else {}
		var k := WebScript.url_key(arg)
		var by_link := _browser and not _fresh_tab and from >= 0 and links.has(k)
		var own_tab := by_link and not hops.is_empty()
		# The address of the page already up replaces it, as a browser does
		var again := _browser and not _fresh_tab and from >= 0 \
			and WebScript.url_key(String((pages[from] as Dictionary)["url"])) == k
		if own_tab:
			_hist.append([])
			_tab = _hist.size() - 1
		elif from >= 0 and not _fresh_tab and not again:
			(_hist[_tab] as Array).append(from)
		_returned = false
		if not _browser:
			# The browser opens on a blank tab and the first address is typed into it; the
			# open ends on the arrival look, so the empty tab is seen before the typing starts.
			_act({"kind": "open", "page": -1, "from": -1})
			_browser = true
			_act({"kind": "type", "text": arg, "page": p, "from": -1, "hops": hops})
		elif by_link:
			_act({"kind": "link", "page": p, "from": from, "word": int(links[k]), "hops": hops,
				"new_tab": own_tab})
		else:
			_act({"kind": "type", "text": arg, "page": p, "from": from, "hops": hops})
		if again:
			(actions.back() as Dictionary)["again"] = true
		_fresh_tab = false
		_cur = p
		_skim_words = 0
		_skim_fill = 0
		_skim_pics = []

	## A search typed where a browser takes it.
	func _on_search(arg: String) -> void:
		if arg.is_empty():
			push_warning("tablet: a search with no words - ignored")
			return
		_leave()
		# Where the query is typed: a search engine's page (a box and little else, or its
		# results) takes it in its own box; anywhere else does what a browser does: the query
		# goes in the address bar - of a blank tab too - and the results come from the engine
		# last used.
		var from := -1 if _fresh_tab else _cur
		var engine := false
		var host := _engine if not _engine.is_empty() else WebScript.ENGINE
		if from >= 0:
			(_hist[_tab] as Array).append(from)
			var fp: Dictionary = pages[from]
			engine = bool(fp["results"]) or bool(fp["search_box"]) or _written_blocks(fp) <= 3
			if engine:
				fp["search_box"] = true
				host = String(fp["host"])
				_engine = host
			elif _engine.is_empty():
				host = String(fp["host"])
		_returned = false
		if not _browser:
			_act({"kind": "open", "page": -1, "from": -1})
			_browser = true
		var p := _new_page("%s/?q=%s" % [host, arg.uri_encode()])
		(pages[p] as Dictionary)["query"] = arg
		(pages[p] as Dictionary)["results"] = true
		(pages[p] as Dictionary)["search_box"] = true
		_act({"kind": "search", "text": arg, "page": p, "from": from, "bar": not engine})
		_fresh_tab = false
		_cur = p
		_skim_words = 0
		_skim_fill = 0
		_skim_pics = []

	## A blank tab.
	func _on_new_tab(_arg: String) -> void:
		_leave()
		if not _browser:
			_act({"kind": "open", "page": -1, "from": -1})
			_browser = true
		else:
			_hist.append([])
			_tab = _hist.size() - 1
			_act({"kind": "tab"})
		_fresh_tab = true
		_returned = false

	## Back to the page before.
	func _on_back(_arg: String) -> void:
		var behind: Array = _hist[_tab]
		if behind.is_empty() or _cur < 0:
			push_warning("tablet: <!-- back --> with nothing to go back to - ignored")
			return
		# A page left unread is glanced at first: a reader who goes straight back has still looked.
		_leave()
		var page: Dictionary = pages[_cur]
		if not bool(page.get("lingered", false)) and (not bool(page.get("read", false))
				or _skim_words >= WebScript.SKIM_WORDS or _skim_fill > 0 or not _skim_pics.is_empty()):
			_act({"kind": "skim", "from": _cur, "n": _skim_words + 20 * _skim_fill,
				"m": _skim_pics.size(), "pics": _skim_pics.duplicate(), "word": -1})
		var p := int(behind.pop_back())
		_act({"kind": "back", "page": p, "from": _cur})
		_cur = p
		_skim_words = 0
		_skim_fill = 0
		_skim_pics = []
		_returned = true

	## The picture turned.
	func _on_turn(verb: String) -> void:
		var want := not _landscape if verb == "rotate" else verb == "landscape"
		if want != _landscape:
			_landscape = want
			_act({"kind": "rotate", "to": 1 if want else 0})

	## Placeholder stories.
	func _on_filler(arg: String) -> void:
		if _cur >= 0:
			_block({"kind": "filler", "n": maxi(1, int(arg)) if not arg.is_empty() else 1})

	## A listing's pager.
	func _on_pager(arg: String) -> void:
		if _cur >= 0:
			_block({"kind": "pager", "n": maxi(2, int(arg)) if arg.is_valid_int() else 0})

	## The site's own menu.
	func _on_nav(arg: String) -> void:
		if _cur >= 0 and not _returned:
			var labels := PackedStringArray()
			for l in arg.split("|" if arg.contains("|") else ",", false):
				if not String(l).strip_edges().is_empty():
					labels.append(String(l).strip_edges())
			(pages[_cur] as Dictionary)["nav"] = labels

	## A forum post.
	func _on_post(arg: String) -> void:
		if _cur >= 0:
			var f := arg.split("|")
			_in_post = 0
			_posts += 1
			_block({"kind": "post", "who": String(f[0]).strip_edges(),
				"meta": String(f[1]).strip_edges() if f.size() > 1 else "",
				"when": String(f[2]).strip_edges() if f.size() > 2 else "", "n": _posts})
			_in_post = _posts

	## A heading with nothing written under it before the next heading of its rank or above is a stub:
	## the page draws squiggles for its body.
	func _finish_page(p: Dictionary) -> void:
		var blocks: Array = p["blocks"]
		if blocks.is_empty() and not bool(p["results"]):
			p["real"] = true
			p["snap"] = WebScript.snap_key(String(p["url"]))
		for i in blocks.size():
			var b: Dictionary = blocks[i]
			if b["kind"] != "heading":
				continue
			var stub := true
			for j in range(i + 1, blocks.size()):
				var n: Dictionary = blocks[j]
				if n["kind"] == "heading" and int(n["level"]) <= int(b["level"]):
					break
				if n["kind"] != "filler" and n["kind"] != "rule":
					stub = false
					break
			b["stub"] = stub and int(b["level"]) >= 2
