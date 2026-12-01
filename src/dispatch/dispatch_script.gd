extends RefCounted
class_name DispatchScript

## DispatchScript - a note as the dispatch desk plays it (next/dispatch.md): what the voice reads, the words it says, and
## everything the desk does between and alongside them.
##
## The note is the script, word for word. An ordinary paragraph is said by whoever the last speaker cue names; the first
## name cued is the room's voice (the man at the desk, never seen), every other voice is heard through a phone. The
## desk's marks, each on a line of its own:
##
##     <!-- call: AISLE -->            the phone labeled AISLE lifts out of its row, flips open and is held to the ear:
##                                     dialed and ringing twice in the earpiece before anyone answers; answered at once if
##                                     it was ringing, picked back up if it lay open on the desk. Another in hand is laid
##                                     down open first (on hold).
##     <!-- /call -->, <!-- /call: VAN -->   the phone in hand (or the one named, lying open) snaps shut and goes home; what
##                                     moves it next in the same silence waits for it to get there.
##     <!-- ring: LIGHTS -->           that phone buzzes and rattles against its neighbors; a call to it straight after
##                                     answers it, and with none it rings out.
##     <!-- text: AISLE | words -->    a chime and a buzz, and the phone comes up out of its row, flips open and is held up
##                                     to be read: the words on its screen, never said or captioned. It goes home after,
##                                     unless it texts again in a moment.
##     <!-- reply -->, <!-- reply: AISLE -->   the room's next words are typed into that phone (the last to text) as they are
##                                     said, a key at a time, under the message, and sent. `reply: tablet` types them into
##                                     the message box at the foot of the tablet's page as they are said, and sends them.
##     <!-- ping: a place | 110, 2.9 -->   the target comes to that place on the radar: a ping, the place written beside
##                                     the blip (the first: the radar finds him there). The numbers place it as a radar
##                                     reports a contact: bearing in degrees clockwise from the scope's top, range in range
##                                     rings out from the desk (`bearing 110, range 2.9` too). He goes there along a track
##                                     while the voice goes on, the sweep painting him a step further each round, from where
##                                     a `moving` mark says he set off, else over the moments before. A place named again
##                                     bare is the same spot; one with no numbers ever is laid out from the words, and warned
##                                     of.
##     <!-- moving -->                 the target sets off from where he is, toward the next ping's place: the radar sounds
##                                     its alarm and the camera turns to it. Straight after a ping he passes through it (a
##                                     place on the way: `driving south`) with no alarm.
##     <!-- plane -->                  an aircraft comes in over the radar's edge as it is reached and drifts across, as the
##                                     ones that pass now and then do; the voice never waits and the camera stays where it
##                                     is (a `look: radar` before it sees it come in).
##     <!-- sound: jet, ... -->        a sound of [member SOUNDS], named by its key among the words.
##     <!-- static: 5 -->, <!-- static: 5, surf -->   the receiver opens up for that many seconds: Io-B's crackle, or surf.
##                                     `<!-- static: 5, surf, unwatched -->`: heard with the camera left where it is.
##     <!-- print -->                  the printer prints what was typed since it last printed (struck blocks aside).
##     <!-- sleep -->                  the terminal's screen goes dark.
##     <!-- off: tv -->                a screen goes dark (tv, feed, satellite).
##     <!-- look: radar -->            the camera turns to that thing ([constant DispatchSet.SPOTS]) until something
##                                     else is active.
##     <!-- lift: mug -->              a thing on the desk is lifted toward the chair, held for a sip and set back down.
##     <!-- switch: BAD -->            the switch box's toggle is thrown to that side.
##     <!-- live: tv -->               that screen shows this desk, live, seen from just behind the empty chair (words
##                                     after a comma say so for a reader: `live: tv, this desk from behind the chair`);
##                                     `live: tablet` plays it into the player on the tablet's page.
##     <!-- tablet --> ... <!-- /tablet -->   the tablet is picked up and held before the eye, its screen waking, and laid
##                                     back down unhurried, its screen left lit until it locks itself half a minute on, to
##                                     come back up on the page it was left on. Each ```page fence
##                                     while it is up is a page, in the tablet format's own markdown ([TabletScript]), its
##                                     first line `url: address` or `search: words`, then any `nav: A | B` (the site's menu);
##                                     set with no placeholders ([member TabletPage.placeholders]). It is browsed as the tablet
##                                     format browses ([method TabletPart.browsing]): a page the one up links to is tapped, any
##                                     other address typed into the bar; a search is typed into the box of a search engine's page
##                                     (a page that is little but its name), else into the bar; the address of the page up again
##                                     is that page reloaded. Shown and never said; it follows the room's words, scrolling what is
##                                     read off it into view (a sentence read whole off it lit as it is said), else easing slowly
##                                     down to where its writing ends. `<!-- player -->` on a page is a video player. `<!-- said:
##                                     words -->` on a line of a page, over a picture or a paragraph: the page is brought there as
##                                     the room says those words, and stays; a page with one goes only where they say, its top
##                                     until the first (what is said over it is narration, never read off it).
##     <!-- back -->                   the tablet's back arrow is tapped: the page before in this tab, scrolled where it
##                                     was left (with none behind it, warned of).
##     <!-- new tab -->                a blank tab is opened on the tablet; the next page is typed into its bar.
##     <!-- replay: tablet | words --> the room's own earlier words said again through the tablet's speaker, as the
##                                     video's soundtrack (found among what was said, else warned of); `replay: tv`
##                                     through the television's, as the soundtrack of what it shows (`live: tv`).
##     <!-- image (feed): words -->    a picture on that screen (feed, satellite, tv) until the next there or `off`, the
##                                     camera turning to it; `image (feed, unwatched): words` lands it with the camera left
##                                     on what it was on.
##     <!-- video (tv): clip.webm | words -->   a moving picture on that screen, looping under its snow, until the next
##                                     there or `off`: the clip imported on the Pictures card for those words (the file
##                                     name a hint for the author); the screen's static until one is. `(tv, unwatched)` as
##                                     a picture's.
##     <!-- image (full): words --> ... <!-- /image -->   a picture over the whole screen for the passage, one straight
##                                     after another dissolving into it.
##     <!-- strike -->                 after a typed line: the writer stops to decide, then backspaces it off the screen.
##     <!-- gain: 9 -->                the radar's gain knob is turned to that number (1 to 10; it starts at 3), a click a
##                                     step. Above 3 the scope paints clutter round the target, more the higher it is;
##                                     from 9, one more on the desk itself, the chair's.
##     <!-- bell -->                   the terminal's bell, one short beep as the block after it goes up.
##     <!-- lamp: off -->, <!-- lamp: on -->   the gooseneck lamp is switched off (or on), with a click.
##     <!-- power: off -->, <!-- power: on -->   the grid goes down (or comes back): every thing on the desk that runs on it
##                                     goes dark at once - the lamp, the terminal and every screen (a tube collapsing to its
##                                     dot), the radar, the receiver and its glows, every little light - with a thunk; the
##                                     phones and the tablet run on their batteries. A film played after it lights its screen
##                                     all the same.
##     <!-- environment: shafts off, beams on -->   the Environment's elements, each named by its kind or the name it was
##                                     kept under, switched on or off there (a bare number: the seconds it takes, 0.4 bare).
##                                     An element a mark names is, before its first mark, the other way: `beams on` keeps the
##                                     beams off until then. `shafts` with no shafts on the Environment is the hollow's own.
##     <!-- play (terminal): ERROR ME FOUND -->   a film on that screen (terminal, feed, satellite, tv): a note's own show by
##                                     its title, made once at the screen's shape (the Pipeline card), or a video file by its
##                                     path - its picture on the glass and its sound in the room. Marks written after it in
##                                     the same silence happen while it plays; the voice waits for the rest of it where the
##                                     silence ends. `(terminal, mono)` shows it in the screen's own phosphor; `unwatched`
##                                     leaves the camera where it is; `loop` plays it round and round under all that follows,
##                                     the voice never waiting for it, until something else is put on its screen (`off: tv`),
##                                     the camera on it as a `look:` holds, until something else turns it.
##     <!-- fade: to-black, 4 -->      the picture goes down to black over that many seconds (2 bare), the voice waiting.
##                                     In the black the desk is still heard; what is marked there happens unseen and at
##                                     once (a hesitation holds the black, a sound plays in it, a voice may speak in it).
##     <!-- fade: from-black, 01:14, 3 -->   the picture comes back up (2 seconds bare) on the clock, its cards turning over
##                                     to that time, held a beat, before the camera eases to the desk; the clock runs on a
##                                     minute a minute. The first mark of a note may be one: the night opens on the clock.
##                                     The first ping after it puts the target where it says, with no track across the
##                                     black. A said line opening on a time (`22:54.`) more than five minutes off the
##                                     clock, by a steady voice's estimate, is warned of.
##
## The terminal is one program on a fixed screen, worked through ```terminal blocks ([TerminalProgram] says every line kind):
## commands typed on the command line, panels kept by id that come back as they last stood, lines typed into them, rows changed in
## place, waits and alerts, the desk's marks at their points. A block is silent and the voice waits for it, except a `type:` line,
## typed and said behind the keys as the room's words; `type (Name):` says it in that voice. A block's last `key:` lines that the
## paragraph straight after it opens by saying are typed ahead of its words the same way ([method TerminalPart.said_keys]): the
## typing is never all done before the voice that reads it begins. A `read:` line is typed by the other side of the glass (the
## target, live on the mirror) and read aloud by the room the same way; it is not the room's typing, so a print or a strike passes
## it over. Said lines of one kind one straight after another in one voice are one passage: the keys run on over each line's end,
## one to three words ahead of the voice at an even pace ([constant TerminalProgram.AHEAD_MOST]), and the voice reads it through
## as a page is read, never stopping for a line. The glass is simulated through the whole note, so each action at the terminal
## carries the glass it starts from.
##
## A voice with no phone on the desk comes in on the receiver ([constant ScriptWalk.RECEIVER]): its paragraphs (unless a phone is
## at the ear: then it is somebody in the caller's room) and the lines typed in its name are heard through it, the receiver
## opening under them on the storm it last opened on (Io-B's crackle when it has not). `<!-- heard: tablet -->` on the line after
## a cue says what that turn is heard through, over what the desk works out from its phones.
##
## Redacted words, on any line of a terminal block but a said one: `NAME ........ <!-- redact: DOE, JANE -->`. The words are
## put up as any others and hidden over the camera's finished picture ([CensorPart]), never replaced by a word. A
## redacted character travels as itself moved into a private plane of Unicode ([constant TerminalProgram.REDACT_BASE]), so typing,
## wrapping, scrolling and a strike count it as the one character it is; the screens take it back out ([method
## unredacted]). A `type:` line is said, and the voice cannot say what is hidden: there the mark is warned of and its words
## left out.
##
## The voice opens on [constant ScriptWalk.OPENING] seconds of the desk at rest, the camera home, before any action or word. What
## moves on the radar moves under the voice: a walk is the words between a `moving` and a `ping`, and the camera turns
## to the radar at its sounds (the alarm as he sets off, the ping as he arrives). `<!-- act: ... -->` is plain words for
## a puppeteer that is not built here, and stays a note; every other comment is a note too.
##
## The desk acts in the rests the voice leaves for it: every action the voice waits for writes a rest into what it reads
## (`<!-- action-hold: S -->`), and the format places each action in its rest ([RestsPart]), from the
## next word back by what is written after it in the same silence.
##
## A voice through a phone is heard through one ([constant Manuscript.HEARD]): a turn of a voice whose phone is in hand
## is marked `phone`; one whose phone lies open on the desk, `desk`; a voice with no phone of its own open, `far`. Worked
## out here from the calls.

## What makes a note a dispatch script: nothing is rewritten for any other.
const IS_DISPATCH := "(?m)^\\s*(?:<!--\\s*(?:call|ring|ping)\\s*:|```\\s*terminal\\s*$)"


## A sound with no row of its own: a rest this long, and nothing heard.
const SOUND_BARE := 3.0


## Does [param body] use the desk's marks at all?
static func is_dispatch(body: String) -> bool:
	return ScriptWalk.rx(IS_DISPATCH).search(Manuscript.strip_frontmatter(body)) != null


## [param body] as the voice should read it (see the class note).
static func speakable(body: String, films := {}, sounds := {}) -> String:
	return String(parse(body, films, sounds)["speakable"])


## What each `play` mark of [param body] plays (a note's title, a video file's path), once each, in order.
static func films_in(body: String) -> PackedStringArray:
	var out := PackedStringArray()
	for b in blocks(body):
		if String((b as Dictionary)["kind"]) == "play":
			var what := String((b as Dictionary)["what"])
			if not what.is_empty() and not out.has(what):
				out.append(what)
	return out


## The note's `desk:` block, as written ({} for none).
static func desk_of(body: String) -> Dictionary:
	return FrontMatter.read_block(body, "desk").get("data", {})


## What a script is read by, gathered here once, on the app's thread: then a worker reading one only ever reads it.
static func warm() -> void:
	if not _warm:
		parse("")
		_warm = true


static var _warm := false


## The note as blocks, in order ([method ScriptGrammar.blocks]), as the desk's parts and the desk read them.
static func blocks(body: String) -> Array:
	return ScriptGrammar.blocks(body, grammar())


## What the desk reads a script by ([method ScriptGrammar.grammar]): its definition's parts and its own.
static func grammar() -> Dictionary:
	return ScriptGrammar.grammar("dispatch", DispatchScript)


## The sounds a `sound:` mark can name: the desk's recipes that say how long the voice waits for them (data/sounds/dispatch.json,
## [method Synth.marked]): key -> `{label, blurb, secs, tail}`.
static var SOUNDS: Dictionary = Synth.marked("dispatch")


## Which sound a `sound:` mark's words name: its first part if that is a key of [member SOUNDS], else the first key the words
## say; "" for none.
static func sound_of(arg: String) -> String:
	var head := arg.get_slice(",", 0).strip_edges().to_lower()
	if SOUNDS.has(head):
		return head
	var words := " " + ScriptWalk.rx("[^a-z]+").sub(arg.to_lower(), " ", true) + " "
	for k in SOUNDS:
		if words.contains(" %s " % String(k)):
			return String(k)
	return ""


## The whole note, walked: `{speakable, spoken, actions, spans, phones, room, warnings, terminal (its config), pages (the tablet's
## fences), tablet (those pages as the tablet format reads them, [method TabletPart.browsing]), dark (it opens in the black),
## rings, heard (each run of words heard through something: `{band, from, to}` in spoken words)}`.
##
## `actions`, in order, are each `{kind, after, rest, len, fwd, back, ...}`: `after` the spoken word it comes before (its count of
## words before it), `rest` what the voice waits for it, `len` how long it moves, and where it falls in its silence - `fwd` the
## seconds written into the silence before it (hesitations and the rests of the actions before it), `back` after it. A said line
## is an action too (its `rest` the lead before its words), with `from` and `to` its spoken words and `spans` where each is on the
## screen ([method ScriptWalk.typed_spans]); every action at the terminal carries the `glass` it starts from. `spans` are the
## pictures over the whole screen: `{key, prompt, from, to, blend, fwd, back}` in spoken words, `fwd` and `back` as an action's.
## [param sounds]: the sounds made from their marks' words (`{key: {secs, tail}}`, [method SoundEffects.made_in]) - a `sound:`
## mark with one waits its `secs` and runs on its `tail`, its action carrying `made` (the key).
static func parse(body: String, films := {}, sounds := {}) -> Dictionary:
	return ScriptWalk.read(body, films, sounds, "dispatch", DispatchScript, desk_of(body))


# --- the note as a document ----------------------------------------------------------------------------------------------

## The spare things on the desk ([constant DispatchSet.SPARE]) the script [param parsed] works, which cannot be taken off, as
## its parts say (their `works`: the switch, where it is thrown).
static func works_of(parsed: Dictionary) -> Dictionary:
	return ScriptWalk.gather(grammar(), "works", [parsed])


## What the desk builds only where the script uses it, for the script [param parsed] read from [param source], as its parts say
## (their `wants`: the clock, the tablet).
static func wants_of(parsed: Dictionary, source: String) -> Dictionary:
	return ScriptWalk.gather(grammar(), "wants", [parsed, desk_of(source)])


## The makes a document's [param dispatch] chooses for the desk's parts: `{role: choice}` ([DispatchProps], [PropMakes]) - and,
## where it keeps them otherwise than its own, the desk itself (`desk`, [DispatchDesk]), the roots (`roots`, [DispatchRoots]), the
## phones' colors (`phones`, [constant DispatchSet.PHONE_FIELDS]), the terminal's and the radar's glass colors (`terminal_screen`,
## `radar_screen`, [constant DispatchSet.TERMINAL_FIELDS], [constant DispatchSet.RADAR_FIELDS]), the receiver's glows
## (`receiver_glow`, [constant DispatchSet.RECEIVER_FIELDS]) and the security monitor's static (`feed_screen`, [constant
## DispatchSet.FEED_FIELDS]), each `{seed, <its fields set>}`.
static func makes_of(dispatch: Dictionary) -> Dictionary:
	var out := {}
	var things: Dictionary = dispatch.get("things", {}) if dispatch.get("things") is Dictionary else {}
	for role in things:
		if PropMakes.valid_for(String(role), things[role]) and not (things[role] as Dictionary).is_empty():
			out[String(role)] = (things[role] as Dictionary).duplicate(true)
	var parts := {"desk": DispatchDesk.FIELDS, "roots": DispatchRoots.FIELDS, "phones": DispatchSet.PHONE_FIELDS,
		"terminal_screen": DispatchSet.TERMINAL_FIELDS, "radar_screen": DispatchSet.RADAR_FIELDS,
			"receiver_glow": DispatchSet.RECEIVER_FIELDS,
		"feed_screen": DispatchSet.FEED_FIELDS}
	for part in parts:
		var spec := Roll.clean_spec(parts[part], dispatch.get(part))
		if not spec.is_empty():
			out[part] = spec
	return out


## The note as written: [param body], with frontmatter [param head] on it where it has none of its own (a synced note's
## words are read without it, and the desk reads its `desk:` and `terminal:` blocks from it).
static func whole(body: String, head: String) -> String:
	if head.strip_edges().is_empty() or FrontMatter.split(body).has:
		return body
	return "---\n%s\n---\n%s" % [head, body]


# --- the desk's own marks ([ScriptWalk]) --------------------------------------------------------------------------------------

## The marks the desk answers itself (the rest are its parts', [ScriptWalk]).
const MARKS := {"sound": "mark_sound"}


## The `sound` mark ([ScriptWalk]).
static func mark_sound(c: ScriptWalk, _blk: Dictionary, _verb: String, arg: String, at: int) -> void:
	# a sound made from its words plays as made ([param sounds]); else one the desk knows by a word of it
	var key := sound_of(arg)
	var made_key := SoundEffects.key_of(arg)
	var secs := float(SOUNDS[key]["secs"]) if not key.is_empty() else SOUND_BARE
	var tail := float(SOUNDS[key].get("tail", 0.0)) if not key.is_empty() else 0.0
	var a := {"kind": "sound", "sound": key, "words": arg}
	if c.sounds.has(made_key):
		secs = float((c.sounds[made_key] as Dictionary).get("secs", secs))
		tail = float((c.sounds[made_key] as Dictionary).get("tail", 0.0))
		a["made"] = made_key
	c.act(at, a, secs, secs + tail)


