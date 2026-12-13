extends SceneTree

## Test for the dispatch desk ([LaidTopPart]), mounted headless and played on a steady voice over
## tests/fixtures/dispatch_note.md ([method SteadyVoice.words]). It holds:
##
## - the Environment ([Surroundings]): with none the hollow is its own; a light chosen, its colors and its share of the lamp; the
##   brightness its exposure; shafts in the crack's place; what drifts; each lit thing at its share; candles where it burns them
##   (the control: none again, as it was);
## - actions fit the voice's rests: each placed and done before the next word; two pings a hesitation apart stay apart;
## - phones: the one called is at the ear while its voice speaks, the previous one laid open, picked back up, all back at the end;
##   on every desk, a phone held in the camera's frame at a close-up is drawn in toward the eye clear of the desk's things
##   wherever its line has room (the control: held where it floats, some close-up has it in a thing);
## - the desk is seen first: nothing happens and the camera stays home through the opening rest;
## - the terminal: dark until a block wakes it to its command line; a command typed there a key at a time and cleared as the
##   panel it opens comes up, the header at once and the body a line at a time; redacted words are one run on their row,
##   hidden over the frame by one box round them as the camera sees them, and covered whole from their first key; a typed
##   line is said behind its keys under the panel up; a strike removes it; after a block the camera stays on the glass while
##   the voice talks of it, however long, through to what comes next (control: a linger of 8 s goes home before it);
## - the camera cut across a seek and eased out of a stall of the app's thread as far as the clock ran (the control: the same move
##   in no time is a seek);
## - the black and the clock: fades down and up; in the black the camera is on the clock, its cards turned over to the time
##   given and running on a minute a minute, a later fade up turning from a minute before its own time (control: the clock as it
##   ran, before the black), and a reading started past the fade turns it where a whole reading does
##   (control: the fade counted from the far past a mid-way start places it in); what is marked in the black is unseen; no
##   track is drawn across it; a note opening in the black shows its title over the blurred desk first, going black as the
##   title goes, its blur never lifting on the desk (controls: no title, black from the start; the usual pull lifting by then);
## - two looks at the same thing are one, the camera held between them; in a live reading the camera holds on the glass for a
##   next look before its words are heard, a long talk away too (controls: a look at something else between; a look home);
## - the tablet: picked up and held low over the desk, the camera on it, and laid back in its place, the camera leaving it a
##   second into the laying down for the whole desk or what begins at once (the control: an ordinary look is held on to what
##   comes), its screen left lit as
##   it was, dimmed for the last seconds and locked dark half a minute on (the control: before it is woken it is dark); on
##   every desk it is carried clear of what stands under its way by each thing's outline, on most no higher than the hand
##   holds it (the control: straight and at its least height, something is in its way on some desk), and where it lies tucked
##   under a thing's edge it is slid out first, on most such desks (the control: lifted straight up there, it meets the edge); an
##   address typed into its bar, a
##   link on the page tapped; a page following the phrases read off it (control: a lone word said that is on it moves
##   nothing), else easing down, the words read off it lit as said and never captioned (control: the room's own words)
##   (control: a page nothing is read off); its player dark until the desk is played live into it;
## - the tablet browsed (tests/fixtures/dispatch_browsing.md): a link at a page's foot brought into view and tapped; back by
##   its arrow to the page before, scrolled where it was left (the control: a page come up is at its top), and a link tapped
##   on it; a new tab, blank beside the first, its bar taking the next address under the keyboard; a search typed into a search
##   engine's own box at the tablet format's pace, its results under what was searched for (the control: from an article, into
##   the bar); a reply typed into the page's message box as it is said, clear of the keyboard, and sent (the control: a page
##   that takes none has no box); the page loaded again where it was left, its box kept;
## - a clip: the screen's static until it is imported, then its frames looping;
## - the grid down, the Environment switched and a film on the terminal ([method _grid_and_film]);
## - a picture told `unwatched` lands on its screen with the camera left on what it was on (the control: the same picture
##   untold turns the camera to its screen); a static told `unwatched` is heard with the camera left on the terminal (the
##   control: untold, it turns to the receiver);
## - a picture over the whole screen written after a block comes in once the block's typing is done, never over it (the
##   control: written before the block, it comes in just after the word before); one written after a hesitation comes in
##   once the hesitation is over, before its passage's first word (the control: with none, just after the word before);
## - a said passage is typed at an even pace ahead of its voice: every word whole before it is said, never more than three
##   words ahead, its pace from word to word swinging less than half as much (the control: each word typed in the time of the
##   word two before it), on a voice whose words take as long as their letters and that rests at each sentence's end;
## - a block's last key: line that the paragraph after it says is typed ahead of those words: each word it says typed before
##   it is said, the first keys after the panel is up, the line's unsaid end typed on after (the control: the paragraph's
##   first word is said seconds before the whole line is typed);
## - a call's timer after a reading started mid-way: counted from where the call fell on the reading, as a whole reading
##   counts it (the control: from the far past the call is placed in, it is hours);
## - a call held across a black has been on the hours the clock jumped, past midnight too, shown with its hours, a reading started
##   past the black too (the controls: counted in the show's own time, it is a minute or two; the fades' own starts lie before
##   the call began);
## - the camera turns to what is active (terminal typing, receiver in a storm, ringing phone) and a look holds while nothing else
##   is; it goes to the radar only at its sounds; the radar target moves in small steps under the voice, never a jump, with its
##   old place in the readout until it arrives; his coordinates beside him, changing as he moves and hidden over the frame by a
##   box that follows them and clears the blip and the readout (control: at the old gap it meets the blip), the place held in a
##   readout centered at the scope's foot wherever he is (control: before the first ping, nothing to hide); a plane mark's
##   aircraft just off the glass at the mark and on it a few seconds on (control: gone once it has crossed); the receiver is
##   open only in its storm;
## - a voice with no phone comes in on the receiver, typed or said: open from the static before it straight on through its
##   words, the storm brought down under them and the needle swelling in a word, shut after its tail, one stretch of sound
##   (the control: the room's own typed line opens nothing);
## - a text is read on its phone (chime, phone up, message on screen, never captioned, reply typed as said and sent); a call
##   is speed-dialed (1 held, Send, ear);
## - captions: a typed word is read on the terminal, a spoken line is captioned;
## - a live reading, words arriving a sentence at a time: an action begun keeps its start when the plan is made again;
## - the roots: some on the desk, grown further at the end than at the start at a Growth of one half and whole from the start
##   at 1, none under an open phone or its lid, none
##   through the printer's paper or its heap (control: grown knowing nothing of them, they go through); none lying on the
##   desk nearer what stands there than it is thick (control: grown knowing nothing of what stands there, into it), nor under a
##   part held lower over it than its top (control: grown round each thing's base alone, a body past its base on one); each a
##   moderate reach across the top, some over the near edge and hanging down clear of the desk's front, some ending on it;
## - the desk is its number's: the same number is the same desk, across numbers it is mirrored and packed differently; on forty
##   desks no two things meet by their own meshes' outlines, nothing packed hides a label, dial, screen or the clock's cards from
##   the chair and nothing hides one in its own close-up (controls: a mug just before the clock hides it; a switch at the radar's
##   face meets it; the chart across the blotter's edge does not fit), the satellite's monitor is on its arm turned to the chair,
##   held from behind (control: the elbow leaning to the chair goes through it), the handbook's spine faces the chair, the chart
##   lies wholly off the blotter, the mug 25-40 cm in from the edge beside the keyboard; the keyboard's keys all on its case; an
##   open phone laid on the desk faces the chair;
## - the mug is drunk from: upright, brought to the mouth and out of the picture for the sip, back in its ring;
## - the gain knob turns from three to nine a click a step with the camera on the radar: at three only the target is on the
##   scope, at nine the clutter round it and the chair's own on the desk (not at eight), each blip painted once the sweep
##   has passed it; turned back, they fade;
## - the bell rings as the block after it goes up, an alert beeps; the lamp goes out at its click, the camera on the whole desk;
## - a seed changed while the note plays draws a new desk and keeps the reading's place (control: changed words load again);
## - built on a worker, as the app builds it: the show is held until it lands.
##
## Run: timeout 600 godot --headless --path . --script tests/legacy/bespoke/dispatch_check.gd (about 4 min: each of its 40-odd
## desks bakes its paper) Tier: scenario - a whole night played, desk after desk; run by `scripts/check.sh --scenario`, or by
## `--for` when its own folder changed.

## The terminal's grid (data/grids/terminal.json): its width and rows, and the first rows of its body, keys and command line.
var _prog := MenuProgram.of("panels")
var _grid_columns: int:
	get: return int(_prog.grid()["columns"])
var _body_top: int:
	get: return TextGrid.top(_prog.grid(), "body")
var _command_row: int:
	get: return TextGrid.top(_prog.grid(), "command")

const Desk := preload("res://tests/legacy/bespoke/dispatch_kit.gd")
const DESK_Y := 0.76
const NEAR := 0.4
const FAR := -0.55
const EYE := Vector3(0.0, 1.24, 0.8)
const AMBIENT := Color("#2e333d")
const FIXTURE := "res://tests/fixtures/dispatch_note.md"
const BROWSING := "res://tests/fixtures/dispatch_browsing.md"

## The chair's eye as Dispatch's definition sets it ([AttentionPart]).
var HOME_AFTER := float(Format.part_settings("dispatch", "attention").get("home_after", 0.0))
var LOOK_LEAST := float(Format.part_settings("dispatch", "attention").get("look_least", 0.0))
var LEAVE_BRIDGE := float(Format.part_settings("dispatch", "attention").get("leave_bridge", 0.0))

var _fails: Array = []


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_layout()
	_roots_clear()
	var body := FileAccess.get_file_as_string(FIXTURE)
	var parsed := ScriptWalk.read(body, {}, {}, "dispatch")
	var words := SteadyVoice.words(parsed, 0.32)
	var st := SubViewport.new()
	st.size = Vector2i(320, 180)
	st.own_world_3d = true
	root.add_child(st)
	var md: Desk = Desk.made()
	md.feed = ShowFeed.new()
	md.format.mount(st)
	(md.script() as ScriptPart).load_note(body, {"seed": 3})
	(md.script() as ScriptPart).now = 0.0
	md.format.take_words(words)
	var actions: Array = (md.script() as ScriptPart).acts
	var t0 := (md.script() as ScriptPart).t0
	var at := func(si: int) -> float: return float((words[si] as Dictionary)["t0"])
	# actions fit the voice's rests
	var placed := true
	var before := true
	for i in actions.size():
		var a: Dictionary = actions[i]
		if t0[i] == INF:
			placed = false
			continue
		var n := int(a["after"])
		if n < words.size() and t0[i] + float(a["rest"]) > at.call(n) + 0.01:
			before = false
	_ok(placed, "every action is placed")
	_ok(before, "every action is done before the word after it")
	_ok(absf((t0[1] - t0[0]) - (float(actions[0]["rest"]) + ScriptWalk.REST_PAD + 1.5)) < 0.05,
		"two pings a hesitation apart stay a hesitation apart (%.2f s)" % (t0[1] - t0[0]))
	# phones, at the words their voices say
	var si_of := func(word: String, from: int) -> int:
		var sp: PackedStringArray = parsed["spoken"]
		for k in range(from, sp.size()):
			if sp[k] == word:
				return k
		return -1
	var hello: int = si_of.call("hello", 0)
	var van: int = si_of.call("van", hello)
	var eight: int = si_of.call("eight", van)
	var door: int = si_of.call("door", eight)
	_ok(md.phone_at("AISLE", at.call(hello)) == "ear", "the phone called is at the ear while its voice speaks (%s)"
		% md.phone_at("AISLE", at.call(hello)))
	_ok(md.phone_at("AISLE", at.call(van)) == "desk" and md.phone_at("VAN", at.call(van)) == "ear",
		"calling another lays the first down open on the desk (%s, %s)"
			% [md.phone_at("AISLE", at.call(van)), md.phone_at("VAN", at.call(van))])
	_ok(md.phone_at("AISLE", at.call(eight)) == "ear" and md.phone_at("VAN", at.call(door)) == "desk",
		"a phone lying open is picked back up, the other laid down")
	# a call's timer runs from when it began, lying open on the desk and picked back up (the control: from when it was laid down,
	# it would start again)
	var aisle_began: Variant = (md.phones() as HandsetPart).call_began("AISLE", at.call(hello))
	var laid_at := INF
	for mv in (md.phones() as HandsetPart).moves():
		if mv.thing == "AISLE" and mv.to == "desk":
			laid_at = minf(laid_at, mv.t0)
	_ok((md.phones() as HandsetPart).call_began("AISLE", at.call(van)) == aisle_began
		and (md.phones() as HandsetPart).call_began("AISLE", at.call(eight))
		== aisle_began
		and laid_at > aisle_began + 1.0,
		"a call's timer runs from when it began, lying open on the desk and picked back up (began %.1f s; the control, laid down at %.1f s)" % [aisle_began, laid_at])
	var end_t := float((words.back() as Dictionary)["t1"]) + 5.0
	_ok(md.phone_at("AISLE", end_t) == "row" and md.phone_at("VAN", end_t) == "row" and md.phone_at("COUGH", end_t) == "row",
		"every phone is back in its row at the end")
	# terminal
	_ok(bool((md.terminal() as ProgramPart).terminal_at(0.5)["asleep"]), "the terminal opens asleep, dark")
	_ok(t0[0] >= ScriptWalk.OPENING and md.looking_at(t0[0] - 1.0) == "home",
		"THE DESK IS SEEN FIRST: nothing before the opening rest is over, the camera home (%.1f s)" % t0[0])
	var session_i := _first(actions, "session")
	var ops: Array = actions[session_i]["ops"]
	var s0 := t0[session_i]
	var pad := " ".repeat((_grid_columns - 60) / 2)
	var cmds: Array = ops.filter(func(o: Dictionary) -> bool: return String(o["op"]) == "command")
	var opens: Array = ops.filter(func(o: Dictionary) -> bool: return String(o["op"]) == "open")
	var woke: PackedStringArray = (md.terminal() as ProgramPart).terminal_at(s0 + 0.05)["lines"]
	var keys: PackedFloat32Array = cmds[0]["keys"]
	var typing: PackedStringArray = (md.terminal() as ProgramPart).terminal_at(s0 + keys[3] + 0.01)["lines"]
	var menu_up: PackedStringArray = (md.terminal() as ProgramPart).terminal_at(s0 + float(opens[0]["t"]) + 0.01)["lines"]
	var rec_t := s0 + float(opens[2]["t"])
	var rec_head: PackedStringArray = (md.terminal() as ProgramPart).terminal_at(rec_t + 0.01)["lines"]
	var rec_some: PackedStringArray = (md.terminal() as ProgramPart).terminal_at(rec_t + _prog.line_each
		* 1.5)["lines"]
	_ok(bool((md.terminal() as ProgramPart).terminal_at(s0 - 0.1)["asleep"]) and String(woke[_command_row]) == pad
		+ _prog.prompt
		and String(woke[0]).is_empty(),
		"a block wakes the terminal to its bare command line (%s)" % str(woke))
	_ok(String(typing[_command_row]) == pad + "> coun" and String(typing[0]).is_empty(),
		"a command is typed on the command line a key at a time, nothing opened yet (%s)"
			% String(typing[_command_row]))
	_ok(String(menu_up[0]).ends_with("MENU") and String(menu_up[_command_row]) == pad + _prog.prompt,
		"entered, the command line clears and the panel comes up (%s)" % String(menu_up[0]))
	_ok(String(rec_head[0]).ends_with("RECORD") and String(rec_head[_body_top]).is_empty()
		and String(rec_some[_body_top]).contains("NAME")
			and String(rec_some[_body_top + 2]).is_empty(),
		"a panel's header at once, its body drawn down the glass a line at a time")
	_ok(md.looking_at(s0 + keys[3]) == "terminal", "the camera is on the terminal through a block (%s)"
		% md.looking_at(s0 + keys[3]))
	var shown_t := s0 + float(actions[session_i]["rest"]) + 0.2
	var shown: Variant = (md.terminal() as ProgramPart).terminal_at(shown_t)
	var shown_lines: PackedStringArray = shown["lines"]
	var covers: Array = (md.terminal() as ProgramPart).redactions(shown_lines)
	var plate_row := _body_top + 2
	_ok(covers.size() == 1 and not "\n".join(shown_lines).contains("XKC")
		and String(Redacted.read(shown_lines[plate_row])["text"]).ends_with("XKC 4417")
		and absf((covers[0]["rect"] as Rect2).get_center().y
			- (_prog.glass.top + _prog.glass.line * float(plate_row) - float(_prog.glass.type) * 0.32)) < 1.0,
		"a panel's redacted words are one run on their row, and nowhere as written (%d runs)" % covers.size())
	_ok((md.terminal() as ProgramPart).redactions(PackedStringArray(["NAME ........ SUBJECT",
		"STATUS ...... CONTAINED"])).is_empty(),
		"the control: plain lines have no runs")
	# hidden over the frame: the camera on the terminal, one box round the plate as it sees it, a small part of the glass
	(md.script() as ScriptPart).now = shown_t
	(md.attention() as AttentionPart).snap()
	(md.attention() as AttentionPart).tick(0.016, (md.script() as ScriptPart).now)
	(md.part(CensorPart) as CensorPart).pose(shown_t)
	var curve := float(Glass.of_face((md.top.rigs["terminal"] as PropRig).face_part("screen"))["curve"])
	var plate_seen := Redaction.seen(covers[0]["rect"], (md.top.rigs["terminal"] as PropRig).face("screen"), curve, md.cam,
		ProgramPart.program().glass.size)
	var glass_seen := Redaction.seen(Rect2(Vector2.ZERO, ProgramPart.program().glass.size),
		(md.top.rigs["terminal"] as PropRig).face("screen"), curve,
		md.cam, ProgramPart.program().glass.size)
	var boxes: Array = (md.part(CensorPart) as CensorPart).covered()
	var box: Rect2 = boxes[0]["rect"] if boxes.size() == 1 else Rect2()
	_ok(md.looking_at(shown_t) == "terminal" and boxes.size() == 1 and (md.part(CensorPart) as CensorPart).showing()
		and plate_seen.size.x > 0.0
		and box.encloses(plate_seen)
		and glass_seen.encloses(box) and box.get_area() < glass_seen.get_area() * 0.1,
		"the plate is hidden over the frame: one box round it as the camera sees it, a small part of the glass (%s round %s, glass %s)" % [box, plate_seen, glass_seen])
	(md.part(CensorPart) as CensorPart).pose(0.5)
	_ok((md.part(CensorPart) as CensorPart).covered().is_empty() and not (md.part(CensorPart) as CensorPart).showing(),
		"the control: the terminal asleep, no box")
	# a redacted run being typed is covered whole from its first key (control: the key before it, as typed)
	var hid := ScriptWalk.read("```terminal\n> search <!-- redact: jane doe -->\npanel: MATCHES | 1 MATCH\n```\n\nThere.\n", {},
		{}, "dispatch")
	var ha: Dictionary = hid["actions"][0]
	var hcmd: Dictionary = (ha["ops"] as Array).filter(func(o: Dictionary) -> bool: return String(o["op"]) == "command")[0]
	var hkeys: PackedFloat32Array = hcmd["keys"]
	var typed_j := String(Redacted.read(String(_prog.at(ha["glass"], ha["ops"], hkeys[7]
		+ 0.001)["command"]))["text"])
	var whole_j := String(Redacted.read(String(_prog.at(ha["glass"], ha["ops"], hkeys[7] + 0.001,
		true)["command"]))["text"])
	var whole_before := String(Redacted.read(String(_prog.at(ha["glass"], ha["ops"], hkeys[6] + 0.001,
		true)["command"]))["text"])
	_ok(typed_j == "search j" and whole_j == "search jane doe" and whole_before == "search ",
		"a redacted run being typed is covered whole from its first key (%s / %s / %s)" % [typed_j, whole_j, whole_before])
	var type_i := _first(actions, "type")
	var ty: Dictionary = actions[type_i]
	var mid := int(ty["from"]) + 2
	var halfway := "\n".join((md.terminal() as ProgramPart).terminal_at(at.call(int(ty["from"])) + 0.05)["lines"])
	var done := "\n".join((md.terminal() as ProgramPart).terminal_at(at.call(int(ty["to"]) - 1) + 1.0)["lines"])
	_ok(halfway.contains("23:21. Grocery") and not halfway.contains("Watcher") and halfway.contains("22:40. Shift opened."),
		"the first words are typed under the panel up before the voice begins (the control: the rest is not typed all at once - %s)" % halfway.replace("\n", " / "))
	_ok(done.contains("Watcher in place."), "a typed line is typed out by its last word (%s)" % done.replace("\n", " / "))
	var keys_t: PackedFloat32Array = (md.script() as ScriptPart).chars.get(type_i, PackedFloat32Array())
	var behind := not keys_t.is_empty()
	var tspans: Array = ty["spans"]
	for k in tspans.size():
		var last_key := keys_t[int(tspans[k]["c1"]) - 1] if not keys_t.is_empty() else INF
		behind = behind and last_key < at.call(int(ty["from"]) + k)
	_ok(behind, "the voice says a typed word only once its keys are done: it reads behind the typing, never waits on it")
	var strike_i := _first(actions, "strike")
	var gone := "\n".join((md.terminal() as ProgramPart).terminal_at((md.script() as ScriptPart).end_of(strike_i) + 0.2)["lines"])
	var before_strike := "\n".join((md.terminal() as ProgramPart).terminal_at(t0[strike_i] + 0.5)["lines"])
	_ok(before_strike.contains("WHAT DO WE DO") and not gone.contains("WHAT DO WE DO") and gone.contains("Watcher in place."),
		"a strike backspaces the line off the glass, what was there before it kept")
	# camera, radar, receiver
	var static_i := _first(actions, "static")
	var ring_i := _first(actions, "ring")
	var look_i := _first(actions, "look")
	_ok(md.looking_at(at.call(mid)) == "terminal", "the camera is on the terminal while it types (%s)"
		% md.looking_at(at.call(mid)))
	_ok(md.looking_at(t0[static_i] + 1.0) == "receiver", "the camera is on the receiver in a storm (%s)"
		% md.looking_at(t0[static_i] + 1.0))
	_ok(md.looking_at(t0[ring_i] + 0.5) == "phone", "the camera is on a ringing phone (%s)" % md.looking_at(t0[ring_i] + 0.5))
	var keep: int = si_of.call("keep", 0)
	_ok(md.looking_at(at.call(keep + 3)) == "radar" and md.looking_at(t0[look_i] - 0.5) != "radar",
		"a look turns the camera and holds it while nothing else is active (%s)" % md.looking_at(at.call(keep + 3)))
	var moving_i := _first(actions, "moving")
	var stair_i := moving_i + 1
	var hall: Vector2 = (md.radar() as SweepPart).swept.legs[1].to
	var stair: Vector2 = (md.radar() as SweepPart).swept.legs[2].to
	var half := (t0[moving_i] + t0[stair_i]) * 0.5
	var going: Swept.Shown = (md.radar() as SweepPart).swept.at(half)
	var arrived: Swept.Shown = (md.radar() as SweepPart).swept.at(t0[stair_i] + 1.0)
	var mid_at := going.at
	var steps_ok := true
	var trail := going.trail
	var last_at := mid_at
	for tr in trail:
		if tr.at.distance_to(last_at) > hall.distance_to(stair) * 0.6:
			steps_ok = false
		last_at = tr.at
	_ok(hall.distance_to(stair) > 0.04, "the control: the hall and the stairwell are well apart on the scope (%.3f)"
		% hall.distance_to(stair))
	_ok(going.place == "THE HALL" and mid_at.distance_to(hall) > 0.01 and mid_at.distance_to(stair) > 0.01
		and steps_ok and trail.size() >= 1,
		"on his way, under the voice, the sweep paints him a step at a time, never a jump (%s, %d paints)"
			% [going.place, trail.size() + 1])
	_ok(arrived.place == "THE STAIRWELL" and arrived.at.distance_to(stair) < 0.03,
		"arrived, the stairwell is his place on the scope (%s)" % arrived.place)
	# his coordinates written beside him and hidden over the frame, one box following them; the place in a readout that stays put
	var r_glass := (md.radar() as SweepPart).swept.glass
	var r_mid := r_glass.middle
	var r_rad := r_glass.radius
	var arrived_t := t0[stair_i] + 1.0
	(md.radar() as SweepPart).show(arrived)
	var coords_there: Array = (md.radar() as SweepPart).redactions()
	(md.radar() as SweepPart).show(going)
	var coords_going: Array = (md.radar() as SweepPart).redactions()
	var ro_there := r_glass.held(arrived.place)
	var ro_box := ro_there.rect
	var ro_words := PackedStringArray()
	for l in ro_there.lines:
		ro_words.append(l.said)
	var inside := true
	for corner: Variant in [ro_box.position, ro_box.end, Vector2(ro_box.position.x, ro_box.end.y),
		Vector2(ro_box.end.x, ro_box.position.y)]:
		inside = inside and (corner as Vector2).distance_to(r_mid) < r_rad * 0.95
	_ok(coords_there.size() == 2 and coords_going.size() == 2 and int(coords_there[0]["key"]) == int(coords_going[0]["key"])
		and (coords_there[0]["rect"] as Rect2).position.distance_to((coords_going[0]["rect"] as Rect2).position) > 1.0
		and r_glass.coordinates(arrived.at) != r_glass.coordinates(going.at),
		"his coordinates are beside him and change as he moves, one run a line under the same keys (%s, %s)"
			% [r_glass.coordinates(going.at), r_glass.coordinates(arrived.at)])
	var foot := func(r: Rect2) -> Vector2: return Vector2(r.get_center().x, r.end.y)
	_ok((foot.call(r_glass.held(going.place).rect) as Vector2).is_equal_approx(foot.call(ro_box)) and inside
		and " ".join(ro_words)
		== arrived.place and absf(ro_box.get_center().x - r_mid.x) < 0.5
		and ro_box.position.y > r_mid.y + r_rad * 0.4,
		"the place is held in a readout centered at the scope's foot, inside its glass, wherever he is (%s: %s)"
			% [ro_words, ro_box])
	# the censor's box round them (padded, wavered out) clears the blip's halo and the readout, wherever he is on his way
	var halo := 11.0
	var cleared := true
	var near := INF
	for rr_st: Swept.Shown in [going, arrived, (md.radar() as SweepPart).swept.at(t0[moving_i] + 0.5)]:
		var rr_b_at := rr_st.at
		var rr_tag := r_glass.beside(rr_b_at, rr_st.place)
		var rr_box := rr_tag[0].rect.merge(rr_tag[1].rect)
		var rr_pad := Vector2(Redaction.PAD_X, Redaction.HALF_H) * r_glass.words.line
		rr_box = rr_box.grow_individual(rr_pad.x, rr_pad.y, rr_pad.x, rr_pad.y).grow(rr_box.size.y * Redaction.WAVER)
		var rr_p := r_mid + rr_b_at * r_rad
		var rr_gap := rr_p.distance_to(Vector2(clampf(rr_p.x, rr_box.position.x, rr_box.end.x),
			clampf(rr_p.y, rr_box.position.y, rr_box.end.y)))
		near = minf(near, rr_gap)
		cleared = cleared and rr_gap > halo \
			and not rr_box.intersects(r_glass.held(rr_st.place).rect)
	var old_gap := 12.0 - Redaction.PAD_X * r_glass.words.line
	_ok(cleared and old_gap < halo, "the box round his coordinates clears the blip's halo and the readout (nearest %.1f px; the control: at the old gap, %.1f, it meets the halo)" % [near, old_gap])
	(md.script() as ScriptPart).now = arrived_t
	(md.attention() as AttentionPart).snap()
	(md.attention() as AttentionPart).tick(0.016, (md.script() as ScriptPart).now)
	(md.radar() as SweepPart).show(arrived)
	(md.part(CensorPart) as CensorPart).pose(arrived_t)
	var r_curve := float(Glass.of_face((md.top.rigs["radar"] as PropRig).face_part("scope")).get("curve", 0.0))
	var coords_seen := Redaction.seen((coords_there[0]["rect"] as Rect2).merge(coords_there[1]["rect"]),
		(md.top.rigs["radar"] as PropRig).face("scope"), r_curve, md.cam,
		r_glass.size)
	var r_along := Redaction.seen_along((coords_there[0]["rect"] as Rect2).merge(coords_there[1]["rect"]),
		(md.top.rigs["radar"] as PropRig).face("scope"), r_curve, md.cam,
		r_glass.size)
	var r_covered := false
	for bx: Variant in (md.part(CensorPart) as CensorPart).covered():
		var held := not r_along.is_empty() and absf(angle_difference(float(bx["angle"]), float(r_along["angle"]))) \
			< deg_to_rad(0.5)
		for rp in (r_along.get("points", PackedVector2Array()) as PackedVector2Array):
			held = held and Redaction.inside(bx, rp)
		r_covered = r_covered or held
	_ok(md.looking_at(arrived_t) == "radar" and coords_seen.size.x > 0.0 and r_covered,
		"his coordinates are hidden over the frame as the camera sees them on the radar, the box along the scope's own axis (%s, %.1f degrees, %d boxes)"
		% [coords_seen, rad_to_deg(float(r_along.get("angle", 0.0))), (md.part(CensorPart) as CensorPart).covered().size()])
	(md.radar() as SweepPart).show((md.radar() as SweepPart).swept.at(0.5))
	_ok((md.radar() as SweepPart).redactions().is_empty(), "the control: before the first ping, no coordinates to hide")
	_ok(md.looking_at(t0[moving_i] + 1.0) == "radar", "the radar's alarm as he sets off turns the camera to it (%s)"
		% md.looking_at(t0[moving_i] + 1.0))
	# a plane mark's aircraft comes in over the glass's edge as the mark is reached (any action's moment stands in for one)
	var off_glass := _crossing(md, moving_i, t0[moving_i], t0[moving_i]).at.length()
	var on_glass := _crossing(md, moving_i, t0[moving_i], t0[moving_i] + 8.0).at.length()
	_ok(off_glass > 1.0 and off_glass < 1.03 and on_glass < 1.0,
		"a plane mark's aircraft is just off the glass at the mark and on it a few seconds on (%.3f, %.3f)"
			% [off_glass, on_glass])
	_ok(_crossing(md, moving_i, t0[moving_i], t0[moving_i] + float((md.radar() as SweepPart).swept.row["cross_secs"])
		+ 1.0) == null,
		"the control: once across, it is gone")
	# the camera goes to the radar only at its sounds: every look at it begins as it pings or sounds its alarm (or a look mark
	# asks) and none stays to watch it do nothing - a ping is held to its sentence's end at most, a walk to the ping where he
	# arrives; either runs on only into the next look
	var radar_spot: Dictionary = (md.attention() as AttentionPart).spot_of("radar", 0.0)
	var at_sounds := true
	for w: Variant in (md.attention() as AttentionPart).looks:
		var wd: Dictionary = w
		if wd["spot"] != radar_spot:
			continue
		var from := ""
		for i in actions.size():
			if absf(t0[i] - float(wd["t0"])) < 0.01 and String(actions[i]["kind"]) in ["ping", "moving", "sound", "look", "gain"]:
				from = String(actions[i]["kind"])
		var into_next := false
		for v: Variant in (md.attention() as AttentionPart).looks:
			if absf(float((v as Dictionary)["t0"]) - float(wd["t1"])) < 0.01 and v != wd:
				into_next = true
		# (a sound is watched as long as it is heard: the jet crosses the scope; a walk until he arrives)
		if from.is_empty() or (from == "ping" and not into_next and (float(wd["t1"]) - float(wd["t0"])
				> maxf(float((md.radar() as SweepPart).setting("ping_hold_most")), LOOK_LEAST) + 0.5
					or float(wd.get("linger", HOME_AFTER))
					> float((md.attention() as AttentionPart).setting("acts")["ping"]["linger"]) + 0.01)):
			at_sounds = false
		if from == "moving":
			var ends_at_ping := into_next
			for i in actions.size():
				if String(actions[i]["kind"]) == "ping" and t0[i] > float(wd["t0"]) and absf(t0[i] - float(wd["t1"])) < 0.01:
					ends_at_ping = true
			if not ends_at_ping:
				at_sounds = false
	_ok(at_sounds, "the camera goes to the radar only at its sounds - a ping held to its sentence's end, its alarm and the walk after it - and never stays to watch it do nothing")
	# a ping is held from its ring PING_HOLD at least, to a sentence's end within PING_HOLD_MOST
	var pings_held := true
	for i in actions.size():
		if String(actions[i]["kind"]) == "ping" and t0[i] < INF:
			var hold: Variant = (md.radar() as SweepPart)._ping_hold(i, t0[i], (md.script() as ScriptPart).end_of(i)) - t0[i]
			if hold < float((md.radar() as SweepPart).setting("ping_hold")) - 0.01 or hold \
				> float((md.radar() as SweepPart).setting("ping_hold_most")) + 0.31:
				pings_held = false
	_ok(pings_held, "every ping holds the radar at least %.0f s, to the end of a sentence within %.0f s"
		% [float((md.radar() as SweepPart).setting("ping_hold")), float((md.radar() as SweepPart).setting("ping_hold_most"))])
	_settling(md, radar_spot)
	# the mug is drunk from: upright all the way, brought to the mouth and out of the picture, then home in its ring
	var lift_i := _first(actions, "lift")
	# ...each way as long as the plan times it (the script's, or longer where the show audit's pace asks it)
	var ways: Vector2 = (md.lift() as LiftPart).ways_of(lift_i)
	var hold_t := t0[lift_i] + ways.x + LiftPart.LIFT_HOLD * 0.5 / (md.script() as ScriptPart).sp[lift_i]
	var up_t := t0[lift_i] + LiftPart.LIFT_UP * 0.5 / (md.script() as ScriptPart).sp[lift_i]
	var mug_home: Transform3D = (md.part("set") as SetPart).stood["generated"]["lift_home"]
	(md.part(WorkPart) as WorkPart).pose(up_t)
	var upright_on_way := (md.top.on.things["mug"] as Node3D).global_transform.basis.y.normalized().dot(Vector3.UP) > 0.999
	(md.part(WorkPart) as WorkPart).pose(hold_t)
	var held: Transform3D = (md.top.on.things["mug"] as Node3D).global_transform
	var at_mouth := held.origin.distance_to(md.cam.global_position) < 0.2 and held.basis.y.normalized().dot(Vector3.UP) > 0.999
	var unseen := true
	for q: Variant in [Vector3(0, 0.095, 0), Vector3(0, 0.095, -0.04), Vector3(0.04, 0.095, 0), Vector3(-0.04, 0.095, 0),
		Vector3(0, 0.05, -0.04)]:
		# looked at whichever way: down at the desk, and level
		for aim: Variant in [Vector3(0, -0.6, -1.0), Vector3(0, 0, -1.0)]:
			var cam_xf := Transform3D(Basis.looking_at(aim, Vector3.UP), md.cam.global_position)
			var mouth: Vector3 = cam_xf * (md.lift() as LiftPart).vec3("mouth")
			var local: Vector3 = cam_xf.affine_inverse() * (mouth + (q as Vector3))
			# inside the vertical half-angle of the widest lens the desk uses (27 degrees)?
			if local.z < 0.0 and absf(atan2(local.y, -local.z)) < deg_to_rad(27.0) and absf(atan2(local.x, -local.z)) \
				< deg_to_rad(45.0):
				unseen = false
	(md.part(WorkPart) as WorkPart).pose(t0[lift_i] - 0.5)
	_ok(upright_on_way and at_mouth and unseen
		and (md.top.on.things["mug"] as Node3D).global_transform.origin.distance_to(mug_home.origin)
		< 0.001,
		"the mug is drunk from: upright all the way, at the mouth and out of the picture for the sip, in its ring before (%s %s %s)" % [upright_on_way, at_mouth, unseen])
	# carried over what stands between it and the chair: a block 10 cm tall set just before the mug is never met, out or back
	# (the control: its arc at its least lift, as if nothing stood there, goes through it); and never higher than the mouth
	var mh := mug_home
	var toward := (md.cam.global_position - mh.origin) * Vector3(1, 0, 1)
	toward = toward.normalized()
	var block_at := mh.origin + toward * (md.top.size_of("mug").z * 0.5 + 0.05)
	var block := AABB(Vector3(block_at.x - 0.04, DESK_Y, block_at.z - 0.02), Vector3(0.08, 0.10, 0.04))
	md.top.on.parts["test block"] = [{"box": block}]
	var mug_box: AABB = md.top.on.bodies["mug"]
	var met := false
	var old_met := false
	var highest := -INF
	var mouth_y := INF
	for k in 41:
		var tt := t0[lift_i] + (LiftPart.LIFT_UP + LiftPart.LIFT_HOLD + LiftPart.LIFT_DOWN) * float(k) / 40.0 \
			/ (md.script() as ScriptPart).sp[lift_i]
		(md.part(WorkPart) as WorkPart).pose(tt)
		var off: Vector3 = (md.top.on.things["mug"] as Node3D).global_transform.origin - mh.origin
		met = met or AABB(mug_box.position + off, mug_box.size).grow(-0.002).intersects(block)
		var held_now := Transform3D(mh.basis, md.cam.global_transform * (md.lift() as LiftPart).vec3("mouth"))
		highest = maxf(highest, (md.top.on.things["mug"] as Node3D).global_transform.origin.y)
		mouth_y = minf(mouth_y, held_now.origin.y)
		var u := (tt - t0[lift_i]) * (md.script() as ScriptPart).sp[lift_i]
		var kk := Hands.smooth(u / LiftPart.LIFT_UP) if u < LiftPart.LIFT_UP \
			else (1.0 if u < LiftPart.LIFT_UP + LiftPart.LIFT_HOLD
			else 1.0 - Hands.smooth((u - LiftPart.LIFT_UP - LiftPart.LIFT_HOLD) / LiftPart.LIFT_DOWN))
		var old_off: Vector3 = CarryWays.arc(mh.origin, held_now.origin, (md.lift() as LiftPart).vec2("lift").x, kk,
			float((md.lift() as LiftPart).setting("nearer")),
			float((md.lift() as LiftPart).setting("under"))) - mh.origin
		old_met = old_met or AABB(mug_box.position + old_off, mug_box.size).grow(-0.002).intersects(block)
	md.top.on.parts.erase("test block")
	(md.part(WorkPart) as WorkPart).pose(t0[lift_i] - 0.5)
	_ok(not met and old_met, "the mug is carried over what stands between it and the chair, out and back (the control: its arc lifted only %.0f cm, as if nothing stood there, goes through; met %s, the control %s)"
		% [(md.lift() as LiftPart).vec2("lift").x * 100.0, met, old_met])
	_ok(highest <= mouth_y + 0.01,
		"it is never lifted higher than the mouth on its way - never over the head (%.2f m, the mouth %.2f m)"
		% [highest, mouth_y])
	# a real sip: at the mouth from the end of its rise to the end of its hold (at least 2.5 s), after a rise of at least 1.5 s,
	# the voice silent until the sip is done (control: before its rise is over it is not there yet)
	var sip0 := t0[lift_i] + ways.x
	var sip1 := sip0 + LiftPart.LIFT_HOLD / (md.script() as ScriptPart).sp[lift_i]
	var mouth_at := func(t: float) -> bool:
		(md.part(WorkPart) as WorkPart).pose(t)
		return (md.top.on.things["mug"] as Node3D).global_transform.origin.distance_to(md.cam.global_transform
			* (md.lift() as LiftPart).vec3("mouth")) \
			< 0.005
	var rising: bool = not mouth_at.call(sip0 - 0.4)
	var sipping: bool = mouth_at.call(sip0 + 0.05) and mouth_at.call(sip1 - 0.05)
	var said_after: bool = float(at.call(int(actions[lift_i]["after"]))) >= sip1
	(md.part(WorkPart) as WorkPart).pose(t0[lift_i] - 0.5)
	_ok(rising and sipping and sip1 - sip0 >= 2.5 and sip0 - t0[lift_i] >= 1.5 and said_after,
		"a real sip: brought up over %.1f s, held at the mouth %.1f s, the voice waiting for it (%s %s %s)"
			% [sip0 - t0[lift_i], sip1 - sip0, rising, sipping, said_after])
	var heard := (md.synth() as SynthPart).sound_plan()
	var alarm := heard.filter(func(x: Dictionary) -> bool: return String(x.get("what", "")) == "alarm" and absf(float(x["t"]) - t0[moving_i]) < 0.01).size()
	var ticks := heard.filter(func(x: Dictionary) -> bool: return String(x.get("what", "")) == "tick" and float(x["t"]) > t0[moving_i] and float(x["t"]) < t0[stair_i]).size()
	_ok(alarm == 1 and ticks >= 1,
		"the radar sounds its alarm as he sets off, and ticks as the sweep passes him on his way (%d, %d)" % [alarm, ticks])
	# passing through: a moving straight after a ping sounds no alarm and turns no camera
	var pass_i := -1
	for i in actions.size():
		if String(actions[i]["kind"]) == "moving" and bool((actions[i] as Dictionary).get("passing", false)):
			pass_i = i
	var pass_alarm := heard.filter(func(x: Dictionary) -> bool: return String(x.get("what", "")) == "alarm" and absf(float(x["t"]) - t0[pass_i]) < 0.01).size()
	var pass_look: Variant = (md.attention() as AttentionPart).looks.filter(func(w: Dictionary) -> bool: return absf(float(w["t0"]) - t0[pass_i]) < 0.01 and w["spot"] == radar_spot).size()
	_ok(pass_i >= 0 and pass_alarm == 0 and pass_look == 0,
		"passing through a place on the way, the radar sounds no alarm and the camera stays (%d, %d)" % [pass_alarm, pass_look])
	var stretch: Dictionary = {}
	for o: Variant in (md.receiver() as ReceiverPart).stretches():
		if float((o as Dictionary)["t"]) <= t0[static_i] + 1.0 and t0[static_i] + 1.0 < float(o["t1"]):
			stretch = o
	_ok(float((md.receiver() as ReceiverPart).storm_at(t0[static_i] + 1.0).get("level", 0.0)) > 0.0 and not stretch.is_empty()
		and (md.receiver() as ReceiverPart).storm_at(float(stretch["t1"]) + 0.5).is_empty()
		and (md.receiver() as ReceiverPart).storm_at(t0[static_i] - 0.5).is_empty(),
			"the receiver is open only in its storm and under the voice it carries")
	# a text is read on its phone: a chime, the phone up before the eye and open, the message on its screen, no caption
	var text_i := _first(actions, "text")
	var reply_i := _first(actions, "reply")
	# ...once its lift up to the eye has ended (as long as the script times it, or longer where the show audit's pace asks it)
	var read_t := t0[text_i] + (Handset.of("flip_phone").chime + Handset.of("flip_phone").read_lift) \
		/ (md.script() as ScriptPart).sp[text_i] + 0.2
	for m in (md.phones() as HandsetPart).moves():
		if m.thing == "AISLE" and m.to == "read" and m.t0 >= t0[text_i]:
			read_t = maxf(read_t, m.ends() + 0.2)
			break
	var shown_thread: Array = (md.phones() as HandsetPart).reading("AISLE", read_t)["thread"]
	_ok(md.phone_at("AISLE", read_t) == "read" and not shown_thread.is_empty()
		and (shown_thread[0] as SmallScreen.Message).words == "He smiled at me"
		and md.get("_caption") == null and md.looking_at(read_t) == "home",
		"a text: the phone up before the eye, the message on its screen, never captioned (%s, %d on it)"
			% [md.phone_at("AISLE", read_t), shown_thread.size()])
	var keys_r: PackedFloat32Array = (md.script() as ScriptPart).chars.get(reply_i, PackedFloat32Array())
	var half_r := (md.phones() as HandsetPart).reading("AISLE", keys_r[int(keys_r.size() * 0.5)] + 0.01)["thread"] as Array
	var sent_t: Variant = (md.phones() as HandsetPart).sent_at(reply_i)
	var after_r := (md.phones() as HandsetPart).reading("AISLE", sent_t + 0.05)["thread"] as Array
	var half_typed := half_r[1] as SmallScreen.Message
	var after_it := after_r[1] as SmallScreen.Message
	_ok(half_r.size() == 2 and half_typed.ours and half_typed.words.length() < "Good. Let him wonder.".length()
		and not half_typed.sent
		and after_it.words == "Good. Let him wonder." and after_it.sent,
		"the answer is typed, and sent once said (%s / %s)" % [half_typed.words, after_it.words])
	# typed on the phone's keypad at a thumb's pace, all of it before it is said (the control: under its words as they are said,
	# it would go at the voice's pace, far quicker)
	var reply_text := String(actions[reply_i]["text"])
	var keyed := keys_r[keys_r.size() - 1] - keys_r[0]
	var first_said: Variant = (md.spine() as SpinePart).state.word_t0(int(actions[reply_i]["from"]))
	var said_for: Variant = (md.spine() as SpinePart).state.word_t1(int(actions[reply_i]["to"]) - 1) - first_said
	var gaps := PackedFloat32Array()
	for c in range(1, keys_r.size()):
		gaps.append(keys_r[c] - keys_r[c - 1])
	var mean := 0.0
	for g in gaps:
		mean += g / float(gaps.size())
	var spread := 0.0
	for g in gaps:
		spread += (g - mean) * (g - mean) / float(gaps.size())
	spread = sqrt(spread) / maxf(mean, 1e-6)
	_ok(keyed >= float(keys_r.size() - 1) / Handset.of("flip_phone").pad.rate / (md.script() as ScriptPart).sp[reply_i] * 0.85
		and keys_r[keys_r.size() - 1]
		<= first_said
		and float(reply_text.length()) / said_for > Handset.of("flip_phone").pad.rate and spread > 0.2,
		"a reply is typed on the phone's keys at %.1f a second on the whole, unevenly (each key %.0f%% off the mean - the control, even keys, 0), %.1f s for its %d characters, before it is said (said, it goes by at %.1f a second)"
		% [Handset.of("flip_phone").pad.rate, spread * 100.0, keyed, reply_text.length(), float(reply_text.length()) / said_for])
	var home_t: Variant = sent_t + Handset.of("flip_phone").read_down + 0.3
	for m in (md.phones() as HandsetPart).moves():
		if m.thing == "AISLE" and m.to == "row" and m.t0 >= sent_t - 0.01:
			home_t = maxf(home_t, m.ends() + 0.3)
			break
	_ok(md.phone_at("AISLE", home_t) == "row", "then the phone goes home (%s)" % md.phone_at("AISLE", home_t))
	var plan_r := (md.synth() as SynthPart).sound_plan()
	var chimed := plan_r.filter(func(x: Dictionary) -> bool: return String(x.get("what", "")) == "chime" and absf(float(x["t"]) - t0[text_i]) < 0.01).size()
	var pads := plan_r.filter(func(x: Dictionary) -> bool: return String(x.get("what", "")) == "pad" and float(x["t"]) > t0[reply_i] and float(x["t"]) < sent_t).size()
	var sends := plan_r.filter(func(x: Dictionary) -> bool: return String(x.get("what", "")) == "sent").size()
	_ok(chimed == 1 and pads >= 10 and sends == 1,
		"it chimes as it comes, its keys tap as the answer is typed, and it is sent (%d, %d, %d)" % [chimed, pads, sends])
	# speed dial: up before the eye, 1 held, Send, then to the ear
	var dial_mv := HandsetPart.Carry.new()
	for m in (md.phones() as HandsetPart).moves():
		if (m as HandsetPart.Carry).how == "dial" and m.to == "read":
			dial_mv = m
			break
	var pressed_t := dial_mv.dialed + Handset.of("flip_phone").press + 0.1
	var dialed_one := 0
	for x: Variant in plan_r:
		var xd: Dictionary = x
		if String(xd.get("what", "")) == "dtmf" and int(xd.get("digit", -1)) == 1 \
				and absf(float(xd["t"]) - (dial_mv.dialed + Handset.of("flip_phone").press)) < 0.05:
			dialed_one += 1
	_ok(not dial_mv.thing.is_empty() and md.phone_at(dial_mv.thing, pressed_t) == "read" and dialed_one == 1
		and md.phone_at(dial_mv.thing, dial_mv.dialed + Handset.of("flip_phone").dial + 0.2) == "ear",
		"a call is speed-dialed: up before the eye, 1 held, then to the ear for the rings (%s)" % dial_mv.thing)
	# the far end rings until it answers: never on under its first word (the control: answered a second into the rings, they stop
	# there)
	var answered := dial_mv.answered
	var ring_from: Variant = dial_mv.dialed + Handset.of("flip_phone").dial / dial_mv.sp
	var rings_over := plan_r.filter(func(x: Dictionary) -> bool: return String(x.get("kind", "")) == "ringback" and absf(float(x["t"]) - ring_from) < 0.001 \
		and float(x["t1"]) > answered + 0.001).size()
	dial_mv.answered = ring_from + 1.0
	(md.synth() as SynthPart).plan()
	var early := (md.synth() as SynthPart).sound_plan().filter(func(x: Dictionary) -> bool: return String(x.get("kind", "")) == "ringback")
	dial_mv.answered = answered
	(md.synth() as SynthPart).plan()
	_ok(answered < INF and rings_over == 0 and early.size() >= 1
		and is_equal_approx(float((early[0] as Dictionary)["t1"]), ring_from + 1.0),
		"the far end rings until it answers, never on under its first word (the control: answered a second into its rings, they stop there)")
	var bell_block := _first(actions, "bell") + 1
	_gain_bell_lamp(md, actions, t0, plan_r, bell_block)
	_black_tablet_clip(md, actions, t0, plan_r, st)
	_clock_mid_way(md, body, parsed, words, st)
	# two small notes on one desk of their own (the same phones, so it is built once)
	var small: Desk = Desk.made()
	small.feed = md.feed
	small.format.mount(st)
	_unwatched(small)
	_picture_after_block(small)
	_picture_after_hesitation(small)
	_typing_cadence(small)
	_said_keys_typing(small)
	_call_across_black(small)
	_timer_mid_way(small)
	small.format.queue_free()
	_clock_skip(st, md.feed)
	_receiver(st, md.feed)
	_grid_and_film(st, md.feed)
	_browsing(st, md.feed)
	_glass_hold(st, md.feed)
	_opens_black(st)
	_bridge_live(st, md.feed)
	_environment(md)
	# captions
	(md.spine() as SpinePart).state.follower.extend(words)
	_ok(not (md.spine() as SpinePart).captioned(mid, mid, 0.0) and (md.spine() as SpinePart).captioned(hello, hello, 0.0),
		"a typed word is captioned, or a spoken one is not")
	# a word read off the tablet's page as it lights there is not captioned (the control: the room's own words after it are)
	var sp_all: PackedStringArray = (md.script() as ScriptPart).parsed["spoken"]
	var read_w := -1
	var own_w := -1
	for k in sp_all.size() - 1:
		if read_w < 0 and sp_all[k] == "three" and sp_all[k + 1] == "nights":
			read_w = (md.spine() as SpinePart).state.follower.map.find(k + 1)
		if own_w < 0 and sp_all[k] == "a" and sp_all[k + 1] == "word":
			own_w = (md.spine() as SpinePart).state.follower.map.find(k + 1)
	_ok(read_w >= 0 and own_w >= 0 and not (md.spine() as SpinePart).captioned(read_w, read_w, 0.0)
		and (md.spine() as SpinePart).captioned(own_w, own_w, 0.0),
		"a word read off the tablet as it lights is not captioned, the room's own words are (%d, %d)" % [read_w, own_w])
	# live reading
	var live: Desk = Desk.made()
	live.feed = md.feed
	live.format.mount(st)
	(live.script() as ScriptPart).load_note(body, {"seed": 3})
	var kept := -1
	var was := INF
	var moved := false
	var fed := 0
	var t := 0.0
	while t < end_t:
		t += 0.25
		while fed < words.size() and float((words[fed] as Dictionary)["t0"]) < t + 3.0:
			fed += 1
		(live.script() as ScriptPart).now = t
		live.format.take_words(words.slice(0, fed))
		if kept < 0:
			for i in actions.size():
				if (live.script() as ScriptPart).t0[i] < t - 0.5:
					kept = i
					was = (live.script() as ScriptPart).t0[i]
					break
		elif absf((live.script() as ScriptPart).t0[kept] - was) > 0.001:
			moved = true
	_ok(kept >= 0 and not moved, "a live reading's begun action keeps its start as the plan is made again")
	_reseed_live(live, body, words, end_t * 0.5)
	# roots
	var row := (Desk.recipe()["roots"] as Dictionary)
	_ok(md.grown.crossings().size() >= 2 and Growth.share(row, end_t + 2000.0, 0.5) > Growth.share(row, 0.0, 0.5),
		"roots reach onto the desk, and grow through the night at a Growth of one half (%d on the desk)"
			% md.grown.crossings().size())
	_ok(Growth.share(row, 0.0, 1.0) == 1.0 and Growth.share(row, end_t + 2000.0, 0.0) == Growth.share(row, 0.0, 0.0)
		and Growth.share(row, 0.0, 0.0) < 1.0, "a Growth of 1 is whole from the start, of 0 never grows past where it begins")
	# built on a worker, as the app builds it: the show held, the desk put in as it lands
	SetPart.away_in_tests = true
	var away: Desk = Desk.made()
	away.feed = md.feed
	away.format.mount(st)
	(away.script() as ScriptPart).load_note(body, {"seed": 3})
	var sp := away.part("set") as SetPart
	var on_worker := away.top == null and sp != null and sp._task >= 0 and sp._waiting
	# waited for as long as the build takes (CI runs four tests on four cores): the clock only stops a hang
	var held_all := true
	var frames := 0
	var a0 := Time.get_ticks_msec()
	while away.top == null and Time.get_ticks_msec() - a0 < 120000:
		held_all = held_all and sp._waiting
		away.format.advance(null, 0.016, 1.0)
		await process_frame
		frames += 1
	var away_ms := Time.get_ticks_msec() - a0
	SetPart.away_in_tests = false
	print("  the desk built on a worker in %d ms (%d frames)" % [away_ms, frames])
	_ok(on_worker and held_all and away.top != null and not sp._waiting and away.grown.crossings().size() >= 2
		and away.format.world_rigs.has("terminal") and is_same(away.format.world_rigs["terminal"], away.top.rigs["terminal"]),
		"in the app the desk is built on a worker by its set part, the show held until it lands, its rigs the world's (%d frames, %d ms)" % [frames, away_ms])
	md.format.queue_free()
	live.format.queue_free()
	away.format.queue_free()
	if _fails.is_empty():
		print("dispatch_check: ALL OK (%d actions over %.0f s)" % [actions.size(), end_t])
		quit(0)
	else:
		for f: Variant in _fails:
			print("dispatch_check: FAIL  " + f)
		quit(1)


## What a [LaidTopPart] reads of the reading's subtitles: its live document.
class LiveSubs extends RefCounted:
	var document := {}


## A seed changed in the live document while the note plays, [param at] seconds in: a new desk, the reading's place kept
## (every begun action where it began, the words heard still heard). Control: the note's words changed load it again.
func _reseed_live(md: Desk, body: String, words: Array, at: float) -> void:
	var subs := LiveSubs.new()
	subs.document = {"source": body, "dispatch": {"seed": 3}}
	md.format.bind_captions(subs)
	_document(md)
	var fed := 0
	while fed < words.size() and float((words[fed] as Dictionary)["t0"]) < at + 3.0:
		fed += 1
	(md.script() as ScriptPart).now = at
	md.format.take_words(words.slice(0, fed))
	var held:= (md.rests() as RestsPart).held().duplicate(true)
	var starts := (md.script() as ScriptPart).t0
	var set_was: LaidTop = md.top
	var feet_was := str(set_was.feet())
	(subs.document["dispatch"] as Dictionary)["seed"] = 11
	_document(md)
	var kept: Variant = not held.is_empty() and (md.rests() as RestsPart).held() == held \
		and (md.spine() as SpinePart).state.built_n == fed
	for i: Variant in held:
		kept = kept and absf((md.script() as ScriptPart).t0[i] - starts[i]) < 0.001
	_ok((md.script() as ScriptPart).seed == 11 and md.top != set_was and str(md.top.feet()) != feet_was
		and (md.radar() as SweepPart).swept._stands
		== (md.radar() as SweepPart).swept.clutter_of(11)
		and kept, "a new seed while the note plays draws a new desk and keeps the reading's place (%d begun actions)"
			% held.size())
	subs.document["source"] = body + "\n\nOne more line."
	_document(md)
	_ok((md.rests() as RestsPart).held().is_empty() and (md.spine() as SpinePart).state.built_n == -1,
		"control: the note's words changed load it again")


## The gain, the bell and the lamp, on the fixture's night.
func _gain_bell_lamp(md: Desk, actions: Array, t0: PackedFloat32Array, heard: Array, block_i: int) -> void:
	var up := _first(actions, "gain")
	var down := -1
	for i in range(up + 1, actions.size()):
		if String(actions[i]["kind"]) == "gain":
			down = i
	var turned: Variant = Swept.step_at((md.radar() as SweepPart)._turn_of[up], 9)
	var mid_turn: Variant = (Swept.step_at((md.radar() as SweepPart)._turn_of[up], 4) + turned) * 0.5
	md.pose(turned + 0.2)
	var knob_at := deg_to_rad((md.top.rigs["radar"] as PropRig).value("gain", "angle"))
	md.pose(t0[up] - 0.2)
	var knob_was := deg_to_rad((md.top.rigs["radar"] as PropRig).value("gain", "angle"))
	_ok(is_equal_approx((md.radar() as SweepPart).swept.gain_at(t0[up] - 0.1), 3.0)
		and is_equal_approx((md.radar() as SweepPart).swept.gain_at(turned + 0.05), 9.0)
		and (md.radar() as SweepPart).swept.gain_at(mid_turn) > 4.0 and (md.radar() as SweepPart).swept.gain_at(mid_turn) < 9.0
		and is_equal_approx(knob_at, Desk.gain_angle(9.0)) and is_equal_approx(knob_was, Desk.gain_angle(3.0))
			and knob_at < knob_was,
		"the gain knob stands at three, and is turned steadily to nine, clockwise (%.1f, %.1f)"
			% [(md.radar() as SweepPart).swept.gain_at(mid_turn), rad_to_deg(knob_at)])
	var clicks := heard.filter(func(x: Dictionary) -> bool: return String(x.get("what", "")) == "detent" and float(x["t"]) >= t0[up] and float(x["t"]) <= turned + 0.01).size()
	_ok(clicks == 6 and md.looking_at(turned + 0.5) == "radar",
		"a click a step as it turns, the camera on the radar (%d clicks, %s)" % [clicks, md.looking_at(turned + 0.5)])
	var before: Swept.Shown = (md.radar() as SweepPart).swept.at(t0[up] - 0.1)
	var full:= (md.radar() as SweepPart).swept.clutter_at(turned + float((md.radar() as SweepPart).swept.row["sweep"]) * 1.05)
	var early:= (md.radar() as SweepPart).swept.clutter_at(turned + 0.01)
	var him: Variant = (md.radar() as SweepPart).swept.target_at(turned)
	var round_him:= full.filter(func(c: Swept.Paint) -> bool: return not c.own)
	var chair:= full.filter(func(c: Swept.Paint) -> bool: return c.own)
	var near := true
	for c: Swept.Paint in round_him:
		if c.at.distance_to(him) \
			> ((md.radar() as SweepPart).swept._pair("clutter_room")).length() \
			+ float((md.radar() as SweepPart).swept.row["clutter_drift"]) + 0.01:
			near = false
	_ok(before.clutter.is_empty() and round_him.size() == (md.radar() as SweepPart).swept.clutter_n(9) and round_him.size() >= 20
		and near,
		"at three nothing on the scope but him (the control); at nine the clutter round him (%d blips)"
			% round_him.size())
	_ok(early.size() < full.size(),
		"each blip is painted only once the sweep has passed it since the knob reached it (the control: just turned, %d of %d)"
		% [early.size(), full.size()])
	# the chair's own blip at nine; the control: the same night with the knob stopped at eight
	var seated: Variant = chair.size() == 1 \
		and (chair[0] as Swept.Paint).at.distance_to(((md.radar() as SweepPart).swept._pair("own_at"))) \
		<= float((md.radar() as SweepPart).swept.row["clutter_jitter"]) * 1.5 \
		and ((md.radar() as SweepPart).swept._pair("own_at")).length() < 0.1
	# (each act edited here placed again, as the radar reads the acts once they are placed: [method SweepPart.planned])
	var gain_up: Dictionary = (md.script() as ScriptPart).acts[up]
	gain_up["to"] = 8
	(md.radar() as SweepPart).planned()
	var at_eight:= (md.radar() as SweepPart).swept.clutter_at(Swept.step_at((md.radar() as SweepPart)._turn_of[up], 8)
		+ float((md.radar() as SweepPart).swept.row["sweep"]) * 1.05)
	gain_up["to"] = 9
	(md.radar() as SweepPart).planned()
	var unseated: Variant = at_eight.filter(func(c: Swept.Paint) -> bool: return c.own).is_empty() and at_eight.size() == (md.radar() as SweepPart).swept.clutter_n(8)
	_ok(seated and unseated,
		"at nine the scope paints one more, on the desk at its middle; at eight it does not (the control: %d blips at eight)"
		% at_eight.size())
	var lowered: Variant = Swept.step_at((md.radar() as SweepPart)._turn_of[down], 3)
	var fading:= (md.radar() as SweepPart).swept.clutter_at(lowered + 0.5)
	var faded := true
	for c: Swept.Paint in fading:
		if c.fade >= 1.0:
			faded = false
	_ok(not fading.is_empty() and faded
		and (md.radar() as SweepPart).swept.clutter_at(lowered + float((md.radar() as SweepPart).swept.row["clutter_fade"])
			+ 0.1).is_empty(),
		"turned back to three, the clutter fades, and is gone in a sweep or two (%d fading)" % fading.size())
	# the bell, as the block after it goes up
	var rung := heard.filter(func(x: Dictionary) -> bool: return String(x.get("kind", "")) == "bell")
	var alert_i := _first(actions.slice(block_i + 1), "session") + block_i + 1
	_ok(rung.size() == 2 and absf(float(rung[0]["t"]) - t0[block_i]) < 0.01 and float(rung[0]["t1"]) > float(rung[0]["t"])
		and absf(float(rung[1]["t"]) - t0[alert_i]) < 0.01,
		"the bell rings as the block after it goes up, and an alert beeps as it does (%s)" % str(rung))
	# the lamp
	var lamp_i := _first(actions, "lamp")
	var click := t0[lamp_i] + float(StatesPart.row_in("dispatch", "lamp")["at"]) / (md.script() as ScriptPart).sp[lamp_i]
	md.pose(click - 0.05)
	var lit_before := ((md.top.rigs["lamp"] as PropRig).lights()[0] as Light3D).light_energy
	md.pose(click + float(StatesPart.row_in("dispatch", "lamp")["fade"]) + 0.05)
	var dark := ((md.top.rigs["lamp"] as PropRig).lights()[0] as Light3D).light_energy == 0.0 \
		and not ((md.top.rigs["lamp"] as PropRig).lights()[0] as Light3D).visible
	var clicked := heard.filter(func(x: Dictionary) -> bool: return String(x.get("what", "")) == "lamp" and absf(float(x["t"]) - click) < 0.01).size()
	var strength := float(((md.top.rigs["lamp"] as PropRig).built["lights"] as Array)[0]["energy"])
	_ok(is_equal_approx(lit_before, strength)
		and (md.part(StatesPart) as StatesPart).value_at("lamp", click + float(StatesPart.row_in("dispatch", "lamp")["fade"])
			* 0.3)
		< 1.0 and dark and clicked
		== 1
		and md.looking_at(click + 0.5) == "home",
		"the lamp goes out at its click, dark in a moment, the camera on the whole desk (the control: lit before - %.2f, %s, %d, %s)" % [lit_before, dark, clicked, md.looking_at(click + 0.5)])
	# the outro waits for the desk: what it does after the last word (lamp, hesitation, sleep) is seen before the fade
	# (control: timed from the last word alone, already fading)
	var last: Variant = (md.spine() as SpinePart).state.word_t1((md.spine() as SpinePart).state.spoken_n - 1)
	var after: Variant = (md.spine() as SpinePart).state.after_last()
	var outro := md.feed.tail()
	(md.script() as ScriptPart).now = last + 2.0
	var seen: Variant = (md.spine() as SpinePart).state.end_fade()
	(md.script() as ScriptPart).now = last + after + outro + 0.1
	var black: Variant = (md.spine() as SpinePart).state.end_fade()
	var by_word := ShowOpening.end_fade(last + 2.0, (md.spine() as SpinePart).state.follower,
		(md.spine() as SpinePart).state.spoken_n, outro)
	_ok(outro > 2.0 and after > 3.0 and is_equal_approx(seen, 1.0) and black < 0.001 and by_word < 1.0,
		"the outro waits for what the desk does after the last word, black as it runs out (the control: from the last word, %.2f at 2 s; %.1f s of desk)" % [by_word, after])


## A line typed in a voice with no phone, said as it comes in on the receiver after a static; then the room's own typed line
## (the control).
func _receiver(st: SubViewport, feed: ShowFeed) -> void:
	var body := ("---\ndesk:\n  phones: [VAN]\n---\n\n<!-- speaker: Control -->\n\nListen.\n\n<!-- static: 3 -->\n\n"
		+ "```terminal\ntype (Council): WHAT DO WE DO ABOUT HIM\n```\n\nAlways.\n\n"
		+ "```terminal\ntype: LOGGED\n```\n\nThere.\n")
	var md: Desk = Desk.made()
	md.feed = feed
	md.format.mount(st)
	(md.script() as ScriptPart).load_note(body, {"seed": 3})
	(md.script() as ScriptPart).now = 0.0
	md.format.take_words(SteadyVoice.words(ScriptWalk.read(body, {}, {}, "dispatch"), 0.32))
	var acts: Array = (md.script() as ScriptPart).acts
	var typed: Array = []
	for i in acts.size():
		if String((acts[i] as Dictionary)["kind"]) == "type":
			typed.append(i)
	var s_i := _first(acts, "static")
	var c_i := int(typed[0])
	var r_i := int(typed[1])
	var first0: Variant = (md.spine() as SpinePart).state.word_t0(int(acts[c_i]["from"]))
	var first1: Variant = (md.spine() as SpinePart).state.word_t1(int(acts[c_i]["from"]))
	var last1: Variant = (md.spine() as SpinePart).state.word_t1(int(acts[c_i]["to"]) - 1)
	var shut := -1.0
	var t := (md.script() as ScriptPart).t0[s_i] + 0.05
	while t < last1 + float((md.receiver() as ReceiverPart).setting("tail")) - 0.05:
		if (md.receiver() as ReceiverPart).storm_at(t).is_empty():
			shut = t
			break
		t += 0.05
	_ok(String((acts[c_i] as Dictionary).get("heard", "")) == ScriptWalk.RECEIVER and shut < 0.0
		and (md.receiver() as ReceiverPart).storm_at(last1 + float((md.receiver() as ReceiverPart).setting("tail"))
			+ 0.1).is_empty(),
		"the receiver is open from the static straight on through the voice that comes in on it, and shut after its tail (shut at %.2f)" % shut)
	var o: Dictionary = (md.receiver() as ReceiverPart).stretches()[0]
	var mid: Variant = (first0 + first1) * 0.5
	var plain := ReceiverSound.storm_level(String(o["storm"]), mid - float(o["t"]), int(o["seed"]), float(o["t1"])
		- float(o["t"]))
	var at_mid: Variant = (md.receiver() as ReceiverPart).storm_at(mid)
	_ok(is_equal_approx(float(at_mid["level"]), plain * ReceiverSound.UNDER) and float(at_mid["voice"]) > 0.4,
		"under the voice the storm is brought down and the needle swells in a word (%.3f of %.3f, voice %.2f)"
			% [float(at_mid["level"]), plain, float(at_mid["voice"])])
	var stretches := (md.synth() as SynthPart).sound_plan().filter(func(x: Dictionary) -> bool: return String(x.get("kind", "")) == "static")
	_ok(stretches.size() == 1 and not (stretches[0]["under"] as Array).is_empty(),
		"the static and the voice on it are one stretch of the receiver's sound (%d)" % stretches.size())
	var room_mid: Variant = (md.spine() as SpinePart).state.word_t0(int(acts[r_i]["from"])) + 0.05
	_ok(not (acts[r_i] as Dictionary).has("heard") and (md.receiver() as ReceiverPart).storm_at(room_mid).is_empty(),
		"the control: the room's own typed line opens nothing on the receiver")


## The grid down, the Environment switched and a film on the terminal, on a note of the test's own: the power whole until a beat
## into its rest, then gone, every rig's lights out with it but the tablet's (the control: before the mark, whole); a film's
## terminal lit all the same; the beams off until their mark and on after it, the shafts the other way (the control: an element no
## mark names is not listed); the film up on the glass from a moment after its mark, as far into it as the show is past that,
## until its last frame and a beat; its frames decoded from a video FFmpeg makes here, a later one not the first, a moment sought
## back to found again; its sound heard while it plays.
func _grid_and_film(st: SubViewport, feed: ShowFeed) -> void:
	var ffmpeg := Deps.resolve("ffmpeg")
	if ffmpeg.is_empty():
		_ok(false, "FFmpeg is needed to make the film fixture")
		return
	var dir := OS.get_temp_dir().path_join("ghost_dispatch_film_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(dir)
	var video := dir.path_join("fixture.mp4")
	var wav := dir.path_join("fixture.wav")
	OS.execute(ffmpeg, ["-y", "-nostdin", "-loglevel", "error", "-f", "lavfi", "-i", "testsrc=size=160x120:rate=10", "-t", "3",
		"-c:v", "libx264", "-pix_fmt", "yuv420p", "-g", "10", video])
	OS.execute(ffmpeg,
		["-y", "-nostdin", "-loglevel", "error", "-f", "lavfi", "-i", "sine=frequency=440:sample_rate=44100", "-t", "3",
		"-c:a", "pcm_s16le", wav])
	var films := {"fixture.mp4": {"kind": "file", "ready": true, "video": video, "sound": wav, "secs": 3.0,
		"size": Vector2i(160, 120), "fps": 10.0}}
	var body := ("---\ndesk:\n  phones: [VAN]\n---\n\n<!-- speaker: Control -->\n\nListen.\n\n<!-- power: off -->\n\n"
		+ "<!-- play (terminal): fixture.mp4 -->\n\n<!-- hesitation: 1 -->\n\n<!-- environment: shafts off, beams on, 0 -->\n")
	var md: Desk = Desk.made()
	md.feed = feed
	md.format.mount(st)
	(md.script() as ScriptPart).load_note(body, {"seed": 3, "films": films})
	(md.script() as ScriptPart).now = 0.0
	md.format.take_words(SteadyVoice.words(ScriptWalk.read(body, films, {}, "dispatch"), 0.32))
	var acts: Array = (md.script() as ScriptPart).acts
	var t0 := (md.script() as ScriptPart).t0
	var p_i := _first(acts, "power")
	var f_i := _first(acts, "play")
	var e_i := _first(acts, "environment")
	var gone := t0[p_i] + float(StatesPart.row_in("dispatch", "power")["at"]) \
		+ float(StatesPart.row_in("dispatch", "power")["fade"]) + 0.05
	md.pose(t0[p_i] - 0.05)
	var lit_before := (md.top.rigs["radar"] as PropRig).lights().all(func(l: Light3D) -> bool: return l.visible)
	md.pose(gone)
	var dark := (md.top.rigs["radar"] as PropRig).lights().all(func(l: Light3D) -> bool: return not l.visible)
	var lamp_dark := (md.top.rigs["lamp"] as PropRig).lights().all(func(l: Light3D) -> bool: return not l.visible) if md.top.rigs.has("lamp") else true
	_ok(is_equal_approx((md.part(StatesPart) as StatesPart).power_at(t0[p_i] - 0.05), 1.0)
		and is_equal_approx((md.part(StatesPart) as StatesPart).power_at(gone), 0.0)
		and lit_before and dark
		and lamp_dark,
		"the grid goes down a beat into its rest, the radar's and the lamp's lights with it (the control: before it, whole)")
	md.dress(Surroundings.sanitize({"elements": [{"kind": "shafts"}, {"kind": "beams"}, {"kind": "dust"}]}))
	var before: Dictionary = (md.part(EnvironmentPart) as EnvironmentPart).levels_at(t0[e_i] - 0.05)
	var after: Dictionary = (md.part(EnvironmentPart) as EnvironmentPart).levels_at(t0[e_i] + 0.05)
	_ok(is_equal_approx(float(before.get(0, -1.0)), 1.0) and is_equal_approx(float(before.get(1, -1.0)), 0.0)
		and is_equal_approx(float(after.get(0, -1.0)), 0.0) and is_equal_approx(float(after.get(1, -1.0)), 1.0)
			and not after.has(2),
		"the beams are off until their mark and on after it, the shafts the other way (the control: the dust, never named, is not listed) (%s %s)" % [before, after])
	var mid := t0[f_i] + float((md.films_part() as FilmsPart).setting("wake")) + 1.5
	var up:= (md.films_part() as FilmsPart).film_at("terminal", mid)
	_ok((md.films_part() as FilmsPart).film_at("terminal", t0[f_i] - 0.05).is_empty() and absf(float(up.get("at", -1.0)) - 1.5)
		< 0.01
		and bool(up.get("playing", false))
		and (md.films_part() as FilmsPart).film_at("terminal", t0[f_i] + float((md.films_part() as FilmsPart).setting("wake"))
			* 2.0 + 3.0
			+ float((md.films_part() as FilmsPart).setting("hold")) + 0.1).is_empty(),
		"the film is up on the glass after its mark, as far into it as the show is past that, and gone after its last frame and a beat (%s)" % up)
	var waking:= (md.films_part() as FilmsPart).film_at("terminal", t0[f_i]
		+ float((md.films_part() as FilmsPart).setting("wake")) * 0.5)
	var ending:= (md.films_part() as FilmsPart).film_at("terminal", t0[f_i]
		+ float((md.films_part() as FilmsPart).setting("wake")) * 1.5 + 3.0
		+ float((md.films_part() as FilmsPart).setting("hold")))
	_ok(bool(waking.get("rising", false)) and float(waking.get("power", 1.0)) < 1.0
		and not bool(up.get("rising", true)) and float(ending.get("power", 1.0)) < 1.0 and not bool(ending.get("rising", true))
		and not (md.part(StatesPart) as StatesPart).rising(gone),
		"a film's glass coming on is told it is rising (a warm-up, never the collapse backward); going down, it is not, nor the grid going down (%s %s)" % [waking, ending])
	md.pose(mid)
	var term_lit := (md.top.rigs["terminal"] as PropRig).lights().any(func(l: Light3D) -> bool: return l.visible)
	(md.films_part() as FilmsPart).hear(false)
	var player: ScreenFilm = (md.films_part() as FilmsPart)._players.get("fixture.mp4")
	_ok(term_lit and player != null and player._player != null and player._player.playing,
		"with the grid down the terminal a film plays on is lit, and the film is heard")
	var sf := ScreenFilm.new(films["fixture.mp4"])
	var a := sf.image_at(0.0, true)
	var b := sf.image_at(2.0, true)
	var c := sf.image_at(0.05, true)
	_ok(a != null and b != null and c != null and a.get_size() == Vector2i(160, 120) and a.get_data() != b.get_data()
		and c.get_data() == a.get_data(),
		"the film's frames are decoded by its time: a later one not the first, a moment sought back to found again")
	sf.stop()
	md.format.queue_free()
	Files.remove_tree(dir)


## The tablet browsed, on the browsing note: what its screen shows as each page is reached.
func _browsing(st: SubViewport, feed: ShowFeed) -> void:
	var body := FileAccess.get_file_as_string(BROWSING)
	var md: Desk = Desk.made()
	md.feed = feed
	md.format.mount(st)
	(md.script() as ScriptPart).load_note(body, {"seed": 3})
	(md.script() as ScriptPart).now = 0.0
	md.format.take_words(SteadyVoice.words(ScriptWalk.read(body, {}, {}, "dispatch"), 0.32))
	var acts: Array = (md.script() as ScriptPart).acts
	var at: Array = []                    # the page actions, by index
	for i in acts.size():
		if String(acts[i]["kind"]) == "page":
			at.append(i)
	var face := func(t: float) -> ScreenBrowsing.State: return (md.tablet() as BrowsedPart).tablet_at(t)
	var times := func(n: int) -> Browsed.Moments: return (md.tablet() as BrowsedPart).page_times(int(at[n]))
	var up := func(n: int) -> ScreenBrowsing.State:
		return (md.tablet() as BrowsedPart).tablet_at((md.tablet() as BrowsedPart).page_times(int(at[n])).shown + 0.05)
	var view := ScreenBrowsing.view(0)
	var down := func(f: ScreenBrowsing.State) -> Vector2: return Vector2(0.0, BrowserChrome.TOP - f.scroll)
	# the page a face shows ([ScreenBrowsing]'s page index laid out), null for none; its tabs by what they say
	var pg := func(f: ScreenBrowsing.State) -> WebPage: return (md.tablet() as BrowsedPart).screen.page(f.page)
	var titles := func(f: ScreenBrowsing.State) -> Array: return (md.tablet() as BrowsedPart).screen.titles(f)
	# a link at the page's foot, then back
	var forum: WebPage = pg.call(up.call(0))
	var words_tap: ScreenBrowsing.State = face.call((times.call(1) as Browsed.Moments).tap + 0.05)
	var left: Variant = (md.tablet() as BrowsedPart)._reach_scroll(int(at[0]), int(at[1]))
	_ok(pg.call(words_tap) == forum and words_tap.touched and left > view * 0.5
		and is_equal_approx(words_tap.scroll, snappedf(left, 0.5)),
		"a link at the page's foot is brought into view and tapped there (scrolled %.0f px)" % left)
	# a lone word said that is on the page moves nothing; a phrase read off one does (the control: the words page, read)
	var lone: Array = (md.tablet() as BrowsedPart).page_follow(int(at[0]), view, 99999.0).marks
	var on_page := false
	for w: Variant in (md.tablet() as BrowsedPart).page_on(int(acts[at[0]]["page"])).words:
		on_page = on_page or String((w as Array)[0]) == "books"
	var read_marks: Array = (md.tablet() as BrowsedPart).page_follow(int(at[1]), view, 99999.0).marks
	var opens := -1
	var spk: PackedStringArray = (md.script() as ScriptPart).parsed["spoken"]
	for k in spk.size() - 3:
		if spk[k] == "it" and spk[k + 1] == "was" and spk[k + 2] == "a" and spk[k + 3] == "white":
			opens = k
	var lit_si := (md.tablet() as BrowsedPart).page_follow(int(at[1]), view, 99999.0).lit.map(func(p: Array) -> int: return int(p[1]))
	_ok(opens >= 0 and lit_si.has(opens) and lit_si.has(opens + 3),
		"a passage read off a page is lit from its first word, the short ones before the phrase it was found by (%s)"
			% str(lit_si.has(opens)))
	_ok(on_page and lone.is_empty() and not read_marks.is_empty(),
		"a lone word said that is on the page never moves it, a phrase read off a page does (%d, %d marks)"
			% [lone.size(), read_marks.size()])
	var back_tap: ScreenBrowsing.State = face.call((times.call(2) as Browsed.Moments).tap + 0.05)
	var back_up: ScreenBrowsing.State = up.call(2)
	_ok(back_tap.touched and back_tap.touch == BrowserChrome.back_at() and pg.call(back_tap) == pg.call(up.call(1))
		and back_tap.can_back
		and pg.call(back_up) == forum and is_equal_approx(back_up.scroll, snappedf(left, 0.5))
			and not back_up.can_back
		and up.call(0).scroll == 0.0,
		"back is tapped on its arrow and the page before comes back scrolled where it was left (%.0f px; the control: a page come up is at its top)" % back_up.scroll)
	var tell_tap: ScreenBrowsing.State = face.call((times.call(3) as Browsed.Moments).tap + 0.05)
	_ok(String(acts[at[3]]["how"]) == "tap" and pg.call(tell_tap) == forum and tell_tap.touched
		and tell_tap.scroll < left - view * 0.3
		and up.call(3).url == "forum.board" and pg.call(up.call(3)) != forum,
		"a link on the page come back to is brought into view and tapped, never its address typed (%.0f px from %.0f)"
			% [tell_tap.scroll, left])
	# a new tab, and an address typed into it
	var plus: ScreenBrowsing.State = face.call((times.call(4) as Browsed.Moments).tap + 0.05)
	var blank: ScreenBrowsing.State = face.call((times.call(4) as Browsed.Moments).shown + 0.4)
	_ok(plus.touched and plus.touch == BrowserChrome.plus_rect(ScreenBrowsing.SIZE).get_center()
		and plus.tabs.size() == 1
		and pg.call(blank) == null and titles.call(blank) == [pg.call(up.call(3)).title, "New Tab"] and blank.tab == 1
			and blank.editing and blank.field == "bar"
		and blank.typed.is_empty() and blank.kb > 0.5 and not blank.can_back,
		"a new tab is opened by its plus: a blank tab beside the first, its bar ready and the keyboard up (%s)"
			% str(titles.call(blank)))
	var ducks_keys: PackedFloat32Array = (times.call(5) as Browsed.Moments).keys
	var ducks_typing: ScreenBrowsing.State = face.call(ducks_keys[4] + 0.01)
	var ducks: WebPage = pg.call(up.call(5))
	_ok(ducks_typing.typed == "ducks" and ducks_typing.editing and ducks_typing.kb == 1.0
		and ducks_typing.key == "s"
		and pg.call(ducks_typing) == null and ducks != null and up.call(5).kb < 1.0 and titles.call(up.call(5))
			== [pg.call(up.call(3)).title, ducks.title],
		"an address is typed into the blank tab's bar a key at a time under the keyboard, and its page comes up in that tab (%s)"
			% ducks_typing.typed)
	# a search in the engine's own box
	var box_keys: PackedFloat32Array = (times.call(6) as Browsed.Moments).keys
	var box_tap: ScreenBrowsing.State = face.call((times.call(6) as Browsed.Moments).tap + 0.05)
	var box_typing: ScreenBrowsing.State = face.call(box_keys[7] + 0.01)
	var results: ScreenBrowsing.State = up.call(6)
	_ok(ducks.search_rect.size != Vector2.ZERO
		and box_tap.touched and box_tap.touch == ducks.search_rect.get_center() + down.call(box_tap)
		and box_typing.field == "search" and box_typing.typed == "how many"
			and pg.call(box_typing) == ducks
		and box_typing.kb > 0.9 and ducks.search_rect.end.y + down.call(box_typing).y
			< ScreenBrowsing.SIZE.y * (1.0 - BrowserChrome.KEYBOARD),
		"a search on a search engine's page is typed into the page's own box, tapped first, clear of the keyboard - never into the address bar (%s)" % box_typing.typed)
	var lazy := (box_keys[box_keys.size() - 1] - box_keys[0]) / float(box_keys.size() - 1)
	_ok(results.url == "how many are there" and pg.call(results) != ducks and results.can_back
		and results.field != "search"
		and lazy > Browsed.of("tablet").key * 1.5,
		"...at the tablet format's pace, and its results come up under what was searched for (%.2f s a key, the bar's %.2f)"
			% [lazy, Browsed.of("tablet").key])
	var bar_keys: PackedFloat32Array = (times.call(8) as Browsed.Moments).keys
	var bar_typing: ScreenBrowsing.State = face.call(bar_keys[2] + 0.01)
	_ok(bar_typing.typed == "who" and bar_typing.editing and bar_typing.field == "bar"
		and (times.call(8) as Browsed.Moments).tap == INF,
		"the control: a search from an article is typed into the address bar")
	_ok(pg.call(up.call(11)) == ducks and not up.call(11).can_back and up.call(10).can_back,
		"back three times over is the tab's first page again, nothing behind it")
	# a reply typed into the page
	var post_i := _first(acts, "post")
	var keyed: PackedFloat32Array = (md.script() as ScriptPart).chars[post_i]
	var chat: WebPage = pg.call(up.call(12))
	var posting: ScreenBrowsing.State = face.call(keyed[5] + 0.01)
	var sent: Variant = (md.phones() as HandsetPart).sent_at(post_i)
	var after: ScreenBrowsing.State = face.call(sent + 0.1)
	_ok(chat.reply_rect.size != Vector2.ZERO and forum.reply_rect.size == Vector2.ZERO and posting.field == "reply"
		and posting.typed == "Be pat"
		and posting.kb > 0.9 and chat.reply_rect.end.y + down.call(posting).y < ScreenBrowsing.SIZE.y
			* (1.0 - BrowserChrome.KEYBOARD)
		and keyed[5] >= (md.spine() as SpinePart).state.word_t0(int(acts[post_i]["from"])) and sent < INF and after.field
			!= "reply"
		and after.touched and after.touch == chat.send_rect().get_center() + down.call(after),
		"a reply is typed into the page's message box as it is said, clear of the keyboard, and sent (the control: a page that takes none has no box - %s)" % posting.typed)
	var again: ScreenBrowsing.State = up.call(13)
	_ok(pg.call(again) != chat and pg.call(again).reply_rect.size != Vector2.ZERO
		and is_equal_approx(again.scroll,
			snappedf(minf((md.tablet() as BrowsedPart)._page_left(int(at[12])), maxf(pg.call(again).height - view, 0.0)), 0.5)),
		"the page loaded again comes up where it was left, its message box kept (%.0f px)" % again.scroll)
	md.format.queue_free()


## The camera on the terminal: after a block it stays on the glass while the voice talks of what is up, however long, through
## to what comes next, never pulled back to the whole desk for nothing (the controls: a block's look as it was, home within
## seconds; the same long talk with a linger of 8 s, home before the look).
func _glass_hold(st: SubViewport, feed: ShowFeed) -> void:
	var talk := "He keeps a log. Of course he keeps a log. He has a column for could be nothing, and he uses it for most of the night. "
	var made := func(paras: int) -> Desk:
		var body := ("<!-- speaker: Control -->\n\nHere.\n\n```terminal\n> x\npanel: menu = MENU | NIGHT 1\n  1  SUBJECTS\n  2  LOG\n```\n\n"
			+ "\n\n".join(range(paras).map(func(_n: int) -> String: return talk)) + "\n\n<!-- look: radar -->\n\nThere.\n")
		var md: Desk = Desk.made()
		md.feed = feed
		md.format.mount(st)
		(md.script() as ScriptPart).load_note(body, {"seed": 3})
		(md.script() as ScriptPart).now = 0.0
		md.format.take_words(SteadyVoice.words(ScriptWalk.read(body, {}, {}, "dispatch"), 0.32))
		return md
	var near: Desk = made.call(1)
	var s_i := _first((near.script() as ScriptPart).acts, "session")
	var done := (near.script() as ScriptPart).t0[s_i] + float((near.script() as ScriptPart).acts[s_i]["rest"])
	var look := (near.script() as ScriptPart).t0[_first((near.script() as ScriptPart).acts, "look")]
	var stays := true
	var t := done
	while t < look - 0.3:
		if near.looking_at(t) != "terminal":
			stays = false
		t += 0.5
	var bare := {"t0": (near.script() as ScriptPart).t0[s_i], "t1": (near.script() as ScriptPart).end_of(s_i) + 1.5,
		"spot": (near.attention() as AttentionPart).spot_of("terminal", 0.0)}
	var was: Array = (near.attention() as AttentionPart).looks
	(near.attention() as AttentionPart).looks = [bare]
	var old_home := near.looking_at(done + HOME_AFTER + 5.0) == "home"
	(near.attention() as AttentionPart).looks = was
	var far: Desk = made.call(12)
	var f_done := (far.script() as ScriptPart).t0[_first((far.script() as ScriptPart).acts, "session")] \
		+ float((far.script() as ScriptPart).acts[_first((far.script() as ScriptPart).acts, "session")]["rest"])
	var f_look := (far.script() as ScriptPart).t0[_first((far.script() as ScriptPart).acts, "look")]
	var held_on := true
	t = f_done
	while t < f_look - 0.3:
		held_on = held_on and far.looking_at(t) == "terminal"
		t += 1.0
	# the control: the same two looks settled with a linger of 8 s, as the glass once had
	var kept: Array = (far.attention() as AttentionPart).looks
	var fs := _first((far.script() as ScriptPart).acts, "session")
	(far.attention() as AttentionPart).looks = (far.attention() as AttentionPart).settle([{"t0": (far.script() as ScriptPart).t0[fs],
		"t1": (far.script() as ScriptPart).end_of(fs) + 1.5,
		"hold": (far.terminal() as ProgramPart)._glass_hold(fs, f_done), "linger": 8.0,
		"spot": (far.attention() as AttentionPart).spot_of("terminal", 0.0)},
			{"t0": f_look, "t1": INF, "spot": (far.attention() as AttentionPart).spot_of("radar", 0.0), "sticky": true}])
	var lingered_home := far.looking_at(f_look - 3.0) == "home"
	(far.attention() as AttentionPart).looks = kept
	_ok(stays and look - done > float((far.terminal() as ProgramPart).setting("glass_least")) and old_home and held_on and f_look
		- f_done > 40.0
		and lingered_home,
		"after a block the camera stays on the glass while the voice talks of it, %.0f s of talk too, through to what comes next (the controls: as it was, home by %.0f s; with a linger of 8 s, home before the look) - %s %.1f %s %s %s" % [f_look - f_done,
			HOME_AFTER + 5.0, stays, look - done, old_home, held_on, lingered_home])
	near.format.queue_free()
	far.format.queue_free()


## The black and the clock, the tablet and a clip, on the fixture's night.
## A reading started mid-way, a few words past the fade up, its words on its own clock (the first at 0) and how far in it
## starts handed: its clock turns to the next minute where the whole reading's does. Control: the fade counted from the far
## past the start places it in reads hours off.
func _clock_mid_way(md: Desk, body: String, parsed: Dictionary, words: Array, st: SubViewport) -> void:
	var up := -1
	for i in (md.script() as ScriptPart).acts.size():
		if String((md.script() as ScriptPart).acts[i]["kind"]) == "fade" and not bool((md.script() as ScriptPart).acts[i]["to"]):
			up = i
	var k := int((md.script() as ScriptPart).acts[up]["after"]) + 6
	var since := float((words[k] as Dictionary)["t0"])
	var later: Array = []
	for w: Variant in words.slice(k):
		var d: Dictionary = (w as Dictionary).duplicate()
		d["t0"] = float(d["t0"]) - since
		d["t1"] = float(d["t1"]) - since
		later.append(d)
	var spoken: PackedStringArray = parsed["spoken"]
	var mid: Desk = Desk.made()
	mid.feed = md.feed
	mid.format.mount(st)
	(mid.script() as ScriptPart).load_note(body, {"seed": 3}, spoken.slice(k, k + 8), k, since)
	(mid.script() as ScriptPart).now = 0.0
	mid.format.take_words(later)
	var turn := (md.script() as ScriptPart).t0[up] + SpinePart.FADE / (md.script() as ScriptPart).sp[up]
	var whole := [_clock_at(md, turn + 59.0).get("to", ""),
		_clock_at(md, turn + 61.0).get("to", "")]
	var part := [_clock_at(mid, turn + 59.0 - since).get("to", ""),
		_clock_at(mid, turn + 61.0 - since).get("to", "")]
	var far := (mid.script() as ScriptPart).t0[up] + SpinePart.FADE / (mid.script() as ScriptPart).sp[up]
	var counted := Counted.new(Data.read("counts", "flip_clock")).text(int((md.script() as ScriptPart).acts[up]["clock"])
		+ int(floor((turn + 61.0 - since - far) / 60.0)))
	_ok((mid.spine() as SpinePart).state.follower.start_si == k and far < -1000.0 and whole == ["23:40", "23:41"] and part
		== whole and counted
		!= "23:41",
		"a reading started past the fade turns its clock where a whole one does (%s, %s; counted from the far past %s)"
			% [part, whole, counted])
	mid.format.queue_free()


func _black_tablet_clip(md: Desk, actions: Array, t0: PackedFloat32Array, heard: Array, st: SubViewport) -> void:
	var down := -1
	var up := -1
	for i in actions.size():
		if String(actions[i]["kind"]) == "fade":
			if bool(actions[i]["to"]):
				down = i
			else:
				up = i
	var black0 := (md.script() as ScriptPart).end_of(down)
	var turn := t0[up] + SpinePart.FADE / (md.script() as ScriptPart).sp[up]
	var spine_st: SpineState = (md.spine() as SpinePart).state
	_ok(spine_st.fade_at(t0[down] - 0.1) == 0.0 and spine_st.fade_at(black0 + 0.01) == 1.0
		and spine_st.fade_at(t0[up] - 0.01) == 1.0
		and spine_st.fade_at(turn + 0.05) == 0.0
			and spine_st.fade_at(t0[up] + SpinePart.FADE * 0.5 / (md.script() as ScriptPart).sp[up]) > 0.0,
		"the picture goes down to black and comes back up over its fades")
	var before: Dictionary = _clock_at(md, turn - 0.2)
	var turning: Dictionary = _clock_at(md, turn + _clock_turn() * 0.5)
	var turned: Dictionary = _clock_at(md, turn + _clock_turn() + 0.1)
	var minute: Dictionary = _clock_at(md, turn + 60.0 + _clock_turn() + 0.1)
	_ok(String(before["to"]) == "23:39" and String(turning["from"]) == "23:39" and String(turning["to"]) == "23:40"
		and float(turning["u"]) > 0.0
		and float(turning["u"]) < 1.0 and String(turned["to"]) == "23:40" and float(turned["u"]) == 1.0 and String(minute["to"])
			== "23:41",
		"coming up, the clock's cards turn over to the time given, and it runs on a minute a minute (%s, %s, %s)"
			% [before, turned, minute])
	var clock_at_desk := md.top.stands_at("clock")
	var clicks := func(plan: Array, a: float, b: float) -> int:
		return plan.filter(func(x: Dictionary) -> bool: return String(x.get("what", "")) == "leaf" and x.get("at") == clock_at_desk \
			and float(x["t"]) > a and float(x["t"]) < b).size()
	var flips: int = clicks.call(heard, turn, turn + 1.0)
	# the clock runs on through a long outro: a click as each minute turns over, silence between - and none once the show is over
	# (the control: with the outro as it was, the show ends before the next minute)
	var past_end: int = clicks.call(heard, turn + 2.0, turn + 600.0)
	var outro_was := md.feed.outro_hold
	md.feed.outro_hold = 150.0
	(md.spine() as SpinePart).plan_after()
	var long_plan := (md.synth() as SynthPart).sound_plan()
	var minute_on: int = clicks.call(long_plan, turn + 60.0, turn + 61.0) + clicks.call(long_plan, turn + 120.0, turn + 121.0)
	var between: int = clicks.call(long_plan, turn + 20.0, turn + 40.0)
	md.feed.outro_hold = outro_was
	(md.spine() as SpinePart).plan_after()
	_ok(minute_on >= 2 and between == 0 and past_end == 0,
		"the clock clicks as its cards turn over each minute it runs (%d over two minutes) and is silent between (%d) - and past the show's end none (the control, %d)"
		% [minute_on, between, past_end])
	var held_t := t0[up] + float(actions[up]["rest"]) / (md.script() as ScriptPart).sp[up]
	_ok(md.looking_at(black0 + 0.5) == "clock" and md.looking_at(turn + 0.3) == "clock" and md.looking_at(held_t + 1.5) != "clock"
		and flips == 2,
		"in the black the camera is on the clock, held while two cards turn and a beat, then eases away (%s, %s, %d flips)"
			% [md.looking_at(turn + 0.3), md.looking_at(held_t + 1.5), flips])
	# the camera is put across a seek, and eased out of a stall of the app's thread (a note coming up on a screen)
	_ok(not ScriptPart.jumped(1.6, 1.6) and ScriptPart.jumped(30.0, 0.016) and ScriptPart.jumped(-5.0, 0.016),
		"a stall that moved the clock as far as the time it took is eased out of; a seek forward or back is cut across")
	_ok(ScriptPart.jumped(1.6, 0.0), "the control: the same move of the clock in no time is a seek")
	var thrown := actions.filter(func(a: Dictionary) -> bool: return String(a["kind"]) == "switch" and bool(a.get("dark", false)))
	var switch_looks:= (md.attention() as AttentionPart).looks.filter(func(w: Dictionary) -> bool: return w["spot"] == (md.attention() as AttentionPart).spot_of("switch", 0.0) and float(w["t0"]) > black0 - 0.1 and float(w["t0"]) < turn)
	_ok(thrown.size() == 1 and switch_looks.is_empty(), "what is marked in the black happens unseen: no look for it")
	var ping_back := -1
	for i in actions.size():
		if String(actions[i]["kind"]) == "ping" and bool((actions[i] as Dictionary).get("jump", false)):
			ping_back = i
	var leg: Swept.Leg = (md.radar() as SweepPart).swept.legs.filter(func(l: Swept.Leg) -> bool: return l.i == ping_back)[0]
	_ok(is_equal_approx(float(leg.t0), float(leg.t1)), "the first ping after the black has no track across it")
	# the tablet
	var tab_up := _first(actions, "tablet")
	var tab_down := -1
	for i in actions.size():
		if String(actions[i]["kind"]) == "tablet" and not bool(actions[i]["up"]):
			tab_down = i
	var held := t0[tab_up] + Browsed.of("tablet").up / (md.script() as ScriptPart).sp[tab_up] + 0.1
	md.pose(held)
	var in_hand := (md.top.on.things["tablet"] as Node3D).global_transform.origin.distance_to(md.top.taken.held.origin) < 0.001
	var laid := (md.script() as ScriptPart).end_of(tab_down)
	md.pose(laid + 0.2)
	var home := (md.top.on.things["tablet"] as Node3D).global_transform.origin.distance_to(md.top.taken.home.origin) < 0.001
	_ok(in_hand and home and (md.tablet() as BrowsedPart).tablet_at(t0[tab_up] - 0.1).on == 0.0 and md.looking_at(held + 2.0)
		== "tablet",
		"the tablet is picked up and held low over the desk, the camera on it, its screen woken, and laid back in its place")
	# laid down, the camera leaves where it was held a second on: for the whole desk, or straight on to what begins within
	# another second (the control: an ordinary look is held on through to what comes within its linger)
	var tab_spot: Dictionary = (md.attention() as AttentionPart).spot_of("tablet", 0.0)
	var term_spot: Dictionary = (md.attention() as AttentionPart).spot_of("terminal", 0.0)
	var laid_look := {"t0": 0.0, "t1": 20.0, "spot": tab_spot, "kind": "tablet", "linger": 0.0, "leaves": true}
	var left: Array = (md.attention() as AttentionPart).settle([laid_look.duplicate(),
		{"t0": 25.0, "t1": 30.0, "spot": term_spot, "kind": "session"}])
	var at_once: Array = (md.attention() as AttentionPart).settle([laid_look.duplicate(),
		{"t0": 20.0 + LEAVE_BRIDGE * 0.5, "t1": 30.0, "spot": term_spot, "kind": "session"}])
	var held_on: Array = (md.attention() as AttentionPart).settle([{"t0": 0.0, "t1": 20.0, "spot": tab_spot, "kind": "tablet"},
		{"t0": 25.0, "t1": 30.0, "spot": term_spot, "kind": "session"}])
	_ok(float(left[0]["t1"]) == 20.0 and is_equal_approx(float(at_once[0]["t1"]), float(at_once[1]["t0"]))
		and float(held_on[0]["t1"]) == 25.0
		and md.looking_at(t0[tab_down] + float((md.tablet() as BrowsedPart).setting("leave")) * 0.5) == "tablet"
			and md.looking_at(laid + 0.5)
			!= "tablet",
		"laid down, the camera leaves the tablet %.1f s on, for the whole desk or straight on to what begins at once - the control: an ordinary look held on to what comes (%.1f, %.1f, %.1f)"
			% [float((md.tablet() as BrowsedPart).setting("leave")), float(left[0]["t1"]), float(at_once[0]["t1"]),
				float(held_on[0]["t1"])])
	# laid down, its screen is left lit on the page it was left on and locks itself: dimmed for the last seconds, then dark
	var lock := ScreenBrowsing.LOCK
	var lain: ScreenBrowsing.State = (md.tablet() as BrowsedPart).tablet_at(laid + 0.2)
	var lit_late: float = (md.tablet() as BrowsedPart).tablet_at(laid + lock - ScreenBrowsing.DIM - 0.5).on
	var dimmed: float = (md.tablet() as BrowsedPart).tablet_at(laid + lock - 1.0).on
	var locked: float = (md.tablet() as BrowsedPart).tablet_at(laid + lock + ScreenBrowsing.OFF + 0.1).on
	_ok(lain.on == 1.0 and lain.page >= 0 and lit_late == 1.0 and dimmed > 0.0 and dimmed < 0.5
		and locked
		== 0.0
		and is_equal_approx((md.script() as ScriptPart).end_of(tab_down) - t0[tab_down], Browsed.of("tablet").down
			/ (md.script() as ScriptPart).sp[tab_down])
			and Browsed.of("tablet").down >= 1.5,
		"laid down unhurried, the tablet's screen stays lit on its page %.0f s, dimmed for the last of them, then locks dark (%.2f, %.2f, %.2f, %.2f)"
			% [lock, lain.on, lit_late, dimmed, locked])
	var pages: Array = []
	for i in actions.size():
		if String(actions[i]["kind"]) == "page":
			pages.append(i)
	var p1 := int(pages[0])
	var p2 := int(pages[1])
	var pt1 := (md.tablet() as BrowsedPart).page_times(p1)
	var typing: ScreenBrowsing.State = (md.tablet() as BrowsedPart).tablet_at(pt1.keys[4] + 0.01)
	var first_up: ScreenBrowsing.State = (md.tablet() as BrowsedPart).tablet_at(pt1.shown + 0.1)
	_ok(typing.typed == "forum" and typing.editing and first_up.page >= 0
		and first_up.url == "forum.board",
		"a page's address is typed into the bar a key at a time, then the page comes up (%s)" % typing.typed)
	var pt2 := (md.tablet() as BrowsedPart).page_times(p2)
	var tapping: ScreenBrowsing.State = (md.tablet() as BrowsedPart).tablet_at(pt2.tap + 0.1)
	var second_up: ScreenBrowsing.State = (md.tablet() as BrowsedPart).tablet_at(pt2.shown + 0.1)
	_ok(String((md.script() as ScriptPart).acts[p2]["how"]) == "tap" and tapping.touched and tapping.touch_dt >= 0.0
		and tapping.page == first_up.page
		and second_up.page != first_up.page and second_up.url == "forum.board"
			and second_up.can_back,
		"the next page is found on the one up and tapped, then it comes up")
	var follow: Array = (md.tablet() as BrowsedPart).page_follow(p1, ScreenBrowsing.view(0), 99999.0).marks
	var drift0: Variant = (md.tablet() as BrowsedPart)._page_scroll(p2, pt2.shown + Browsed.of("tablet").look + 0.5)
	var drift1: Variant = (md.tablet() as BrowsedPart)._page_scroll(p2, (md.tablet() as BrowsedPart)._page_end(p2) - 0.5)
	_ok(not follow.is_empty() and drift1 > drift0,
		"a page follows the words said that are on it, and with none, eases down (%d words followed, %.0f to %.0f px)"
		% [follow.size(), drift0, drift1])
	# words read off a page, a run of them read on, are lit as they are said (the control: the next page, nothing read off it)
	var read_si := -1
	var sp: PackedStringArray = (md.script() as ScriptPart).parsed["spoken"]
	for k in range(int((md.script() as ScriptPart).acts[p1]["after"]), sp.size() - 1):
		if sp[k] == "three" and sp[k + 1] == "nights":
			read_si = k + 1
			break
	var reading: LitWords = (md.tablet() as BrowsedPart)._page_lit(p1, (md.spine() as SpinePart).state.word_t0(read_si)
		+ 0.05) if read_si >= 0 else null
	var after_page: Variant = (md.tablet() as BrowsedPart)._page_lit(p2, (md.tablet() as BrowsedPart)._page_end(p2) - 0.5)
	_ok(reading != null and reading.said.size() >= 2 and reading.front >= 0
		and after_page == null,
		"words read off a page are lit as they are said (the control: a page nothing is read off lights nothing - %s)"
			% str(reading.said.size() + 1 if reading != null else 0))
	var live_i := -1
	for i in actions.size():
		if String(actions[i]["kind"]) == "live" and String(actions[i]["screen"]) == "tablet":
			live_i = i
	var player := Manuscript.image_key(BrowsedPart.PLAYER)
	(md.script() as ScriptPart).now = t0[live_i] - 0.05
	var dark_player: Variant = (md.tablet() as BrowsedPart).page_texture(player)
	(md.script() as ScriptPart).now = t0[live_i] + 0.5
	var live_player: Variant = (md.tablet() as BrowsedPart).page_texture(player)
	_ok(dark_player != null and dark_player != (md.part(LiveViewPart) as LiveViewPart).live_texture() and live_player
		== (md.part(LiveViewPart) as LiveViewPart).live_texture(),
		"the page's player is dark until the desk is played live into it")
	# laid down, the player plays on while the screen is lit, and stops as it locks
	(md.script() as ScriptPart).now = laid + 5.0
	var plays_on: bool = (md.tablet() as BrowsedPart).page_texture(player) \
		== (md.part(LiveViewPart) as LiveViewPart).live_texture()
	(md.script() as ScriptPart).now = laid + lock + ScreenBrowsing.OFF + 0.1
	var stopped: bool = (md.tablet() as BrowsedPart).page_texture(player) \
		!= (md.part(LiveViewPart) as LiveViewPart).live_texture()
	(md.script() as ScriptPart).now = t0[live_i] + 0.5
	_ok(t0[live_i] < t0[tab_down] and plays_on and stopped,
		"laid down, the tablet's player plays on until its screen locks (%s, %s)" % [plays_on, stopped])
	# a clip: the screen's static until one is imported, then its frames, looping
	var clip_i := -1
	for i in actions.size():
		if String(actions[i]["kind"]) == "picture" and (actions[i] as Dictionary).has("clip"):
			clip_i = i
	var on_tv := t0[clip_i] + 1.0
	(md.screens() as ScreensPart).pose(on_tv)
	var tv: ShaderMaterial = (md.screens() as ScreensPart).glass_of("tv")
	var snowing := float(tv.get_shader_parameter("snow")) > 0.5 and not bool(tv.get_shader_parameter("has_face"))
	var dir := OS.get_temp_dir().path_join("ghost_dispatch_clip_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(dir)
	for k in 3:
		var img := Image.create(16, 9, false, Image.FORMAT_RGB8)
		img.fill(Color(float(k) / 2.0, 0.2, 0.4))
		img.save_jpg(dir.path_join("%04d.jpg" % k))
	var key := String(actions[clip_i]["key"])
	(md.screens() as ScreensPart)._clips = {key: {"dir": dir, "fps": 12, "frames": 3, "size": Vector2i(16, 9)}}
	(md.screens() as ScreensPart)._clip_tex = {}
	(md.screens() as ScreensPart).pose(on_tv)
	var frames: Array = []
	for secs: Variant in [0.0, 1.0 / 12.0 + 0.001, 2.0 / 12.0 + 0.001, 3.0 / 12.0 + 0.001]:
		var tex: Variant = (md.screens() as ScreensPart).clip_frame(key, secs)
		frames.append(int((md.screens() as ScreensPart)._clip_tex[key]["i"]) if tex != null else -1)
	var showing := bool(tv.get_shader_parameter("has_face"))
	Files.remove_tree(dir)
	(md.screens() as ScreensPart)._clips = {}
	_ok(snowing and showing and frames == [0, 1, 2, 0],
		"a clip not imported is the screen's static; imported, its frames play at its pace and loop (%s %s %s)"
			% [snowing, showing, str(frames)])
	# a voice with no phone, said as a paragraph, comes in on the receiver
	var said_i := _first(actions, "receiver")
	var w0: Variant = (md.spine() as SpinePart).state.word_t0(int(actions[said_i]["from"]))
	var w1: Variant = (md.spine() as SpinePart).state.word_t1(int(actions[said_i]["from"]))
	_ok(float((md.receiver() as ReceiverPart).storm_at((w0 + w1) * 0.5).get("voice", 0.0)) > 0.0,
		"a paragraph in a voice with no phone comes in on the receiver, the needle moving with it")



## A picture told `unwatched` lands on its screen with the camera left where it is (the control: untold, the camera turns to it).
func _unwatched(md: Desk) -> void:
	var looked := {}
	for told: Variant in [", unwatched", ""]:
		var body := ("<!-- speaker: Control -->\n\nOne two three four five six seven eight.\n\n<!-- image (feed%s): an aisle with nobody in it -->\n\n"
			+ "Nine ten eleven twelve thirteen fourteen fifteen sixteen.\n\n<!-- ring: AISLE -->\n\nSeventeen.\n") % told
		(md.script() as ScriptPart).load_note(body, {"seed": 3})
		(md.script() as ScriptPart).now = 0.0
		md.format.take_words(SteadyVoice.words(ScriptWalk.read(body, {}, {}, "dispatch"), 0.32))
		var pic := _first((md.script() as ScriptPart).acts, "picture")
		var at := (md.script() as ScriptPart).t0[pic]
		looked[told] = [at < INF, String((md.script() as ScriptPart).acts[pic]["screen"]), md.looking_at(at + 1.0),
			(md.attention() as AttentionPart).look_key((md.script() as ScriptPart).acts[pic])]
	_ok(looked[", unwatched"] == [true, "feed", "home", ""] and looked[""] == [true, "feed", "feed", "feed"],
		"an unwatched picture lands on its screen with the camera left where it is; untold, the camera turns to it (%s, %s)"
			% [looked[", unwatched"], looked[""]])
	# a static told unwatched is heard with the camera left on the terminal; untold, the camera turns to the receiver
	var heard := {}
	for told: Variant in [", unwatched", ""]:
		var body := ("<!-- speaker: Control -->\n\nOne two three four.\n\n```terminal\n> m\npanel: MIRROR\nONE ROW\n```\n\n"
			+ "<!-- static: 3, surf%s -->\n\nFive six seven eight.\n") % told
		(md.script() as ScriptPart).load_note(body, {"seed": 3})
		(md.script() as ScriptPart).now = 0.0
		md.format.take_words(SteadyVoice.words(ScriptWalk.read(body, {}, {}, "dispatch"), 0.32))
		var st_i := _first((md.script() as ScriptPart).acts, "static")
		heard[told] = [md.looking_at((md.script() as ScriptPart).t0[st_i] + 1.5),
			(md.receiver() as ReceiverPart).storm_at((md.script() as ScriptPart).t0[st_i] + 1.5).is_empty()]
	_ok(heard[", unwatched"] == ["terminal", false] and heard[""] == ["receiver", false],
		"an unwatched static is heard with the camera left on the terminal; untold, the camera turns to the receiver (%s, %s)"
			% [heard[", unwatched"], heard[""]])


## A picture over the whole screen written after a block comes in once the block's typing is done (the control: written
## before the block, it comes in just after the word before, over the typing).
func _picture_after_block(md: Desk) -> void:
	var block := "```terminal\nkey: from ten thousand feet, it's all the same problems.\nkey: a roof. food. a ride. a doctor.\n```\n\n"
	var picture := "<!-- image (full): a small town seen from the air before dawn -->\n\n"
	var got := {}
	for order: Variant in ["after", "before"]:
		var body := "<!-- speaker: Control -->\n\nOne two three four.\n\n" \
			+ (block + picture if order == "after" else picture + block) \
			+ "Five six seven eight.\n"
		(md.script() as ScriptPart).load_note(body, {"seed": 3})
		(md.script() as ScriptPart).now = 0.0
		md.format.take_words(SteadyVoice.words(ScriptWalk.read(body, {}, {}, "dispatch"), 0.32))
		var sess := _first((md.script() as ScriptPart).acts, "session")
		var keys: Array = ((md.script() as ScriptPart).acts[sess]["ops"] as Array).filter(
			func(o: Dictionary) -> bool: return String(o["op"]) == "type")
		var last_key: Dictionary = keys.back()
		var typed_by := (md.script() as ScriptPart).t0[sess] + float((last_key["times"] as PackedFloat32Array)[-1]) \
			/ (md.script() as ScriptPart).sp[sess]
		var sp := (md.pictures() as PicturesPart).passages[0]
		got[order] = [(md.pictures() as PicturesPart).comes_in(sp), typed_by,
			(md.spine() as SpinePart).state.word_t1(sp.from - 1) + 0.1]
	var a: Array = got["after"]
	var b: Array = got["before"]
	_ok(float(a[0]) < INF and float(a[0]) > float(a[1]) and float(b[0]) < float(b[1])
		and is_equal_approx(float(b[0]), float(b[2])),
		"a picture written after a block comes in once its typing is done (%.1f s, typed by %.1f s); the control: written before it, just after the word before (%.1f s, typed by %.1f s)"
			% [float(a[0]), float(a[1]), float(b[0]), float(b[1])])


## A picture over the whole screen written after a hesitation comes in once the hesitation is over, before its passage's first
## word (the control: with no hesitation, just after the word before).
func _picture_after_hesitation(md: Desk) -> void:
	var block := "```terminal\n> m\npanel: MIRROR | HIS NOTES\nread: a roof. food. a ride. a doctor.\nread: we have the tools now.\n```\n\n"
	var picture := "<!-- image (full): a small town seen from the air before dawn -->\n\n"
	var got := {}
	for wait: String in ["<!-- hesitation: 3 -->\n\n", ""]:
		var body := "<!-- speaker: Control -->\n\nOne two three four.\n\n" + block + wait + picture + "Five six seven eight.\n"
		(md.script() as ScriptPart).load_note(body, {"seed": 3})
		(md.script() as ScriptPart).now = 0.0
		md.format.take_words(SteadyVoice.words(ScriptWalk.read(body, {}, {}, "dispatch"), 0.32))
		var sp := (md.pictures() as PicturesPart).passages[0]
		var from := sp.from
		got[wait.is_empty()] = [(md.pictures() as PicturesPart).comes_in(sp), (md.spine() as SpinePart).state.word_t1(from - 1),
			(md.spine() as SpinePart).state.word_t0(from)]
	var held: Array = got[false]
	var bare: Array = got[true]
	_ok(float(held[0]) >= float(held[1]) + 3.0 and float(held[0]) < float(held[2])
		and float(bare[0]) < float(bare[1]) + 0.5,
		"a picture written after a hesitation comes in once it is over (%.1f s, the word before ended %.1f s, the next at %.1f s); the control: with none, just after the word before (%.1f s, %.1f s)"
			% [float(held[0]), float(held[1]), float(held[2]), float(bare[0]), float(bare[1])])


## A said passage is typed at an even pace ahead of its voice (the control: each word typed in the time of the word two
## before it, as the keys once were), on a voice whose words take as long as their letters and that rests at sentence ends.
func _typing_cadence(md: Desk) -> void:
	var body := "<!-- speaker: Control -->\n\nOne two three four.\n\n```terminal\n> m\npanel: MIRROR\n" \
		+ "read: they say he was ahead of his time. he wasn't ahead of anything.\n" \
		+ "read: we line them up by year, and put ourselves at the end.\n" \
		+ "read: that's how we live it. it isn't how they did.\n```\n\nFive six seven eight.\n"
	var parsed := ScriptWalk.read(body, {}, {}, "dispatch")
	var ti := _first(parsed["actions"], "type")
	var ty: Dictionary = (parsed["actions"] as Array)[ti]
	var text := String(ty["text"])
	var spans: Array = ty["spans"]
	var from := int(ty["from"])
	var words := SteadyVoice.words(parsed, 0.32)
	var shift := 0.0
	for k in words.size():
		var w: Dictionary = words[k]
		w["t0"] = float(w["t0"]) + shift
		var long := 0.32
		var piece := ""
		if k >= from and k < from + spans.size():
			var sp: Dictionary = spans[k - from]
			piece = text.substr(int(sp["c0"]), int(sp["c1"]) - int(sp["c0"])).strip_edges()
			long = 0.1 + 0.045 * float(piece.length())
		w["t1"] = float(w["t0"]) + long * 0.9
		shift += long - 0.32 + (0.6 if piece.ends_with(".") or piece.ends_with("?") else 0.0)
	(md.script() as ScriptPart).load_note(body, {"seed": 3})
	(md.script() as ScriptPart).now = 0.0
	md.format.take_words(words)
	var keys: PackedFloat32Array = (md.script() as ScriptPart).chars.get(ti, PackedFloat32Array())
	var n := spans.size()
	var said := func(k: int) -> float: return (md.spine() as SpinePart).state.word_t0(from + k)
	var c0 := func(k: int) -> int: return int((spans[k] as Dictionary)["c0"])
	var c1 := func(k: int) -> int: return int((spans[k] as Dictionary)["c1"])
	var behind := 0
	var too_far := 0
	for k in n:
		if keys.is_empty() or keys[c1.call(k) - 1] >= said.call(k):
			behind += 1
		if k + _prog.typist.most + 1 < n and not keys.is_empty() and keys[c0.call(k + _prog.typist.most + 1)] \
			< said.call(k) - 0.001:
			too_far += 1
	var paces := PackedFloat32Array()
	var olds := PackedFloat32Array()
	for k in range(_prog.typist.ahead, n - 1):
		var chars := float(c0.call(k + 1) - c0.call(k))
		if not keys.is_empty():
			paces.append((keys[c0.call(k + 1)] - keys[c0.call(k)]) / chars)
		olds.append((float(said.call(k - 1)) - float(said.call(k - 2))) / chars)
	var swing: float = (float(Array(paces).max()) / maxf(float(Array(paces).min()), 1e-6)) if not paces.is_empty() else INF
	var old_swing: float = float(Array(olds).max()) / maxf(float(Array(olds).min()), 1e-6)
	_ok(behind == 0 and too_far == 0 and swing < old_swing * 0.5,
		"a said passage typed evenly ahead of its voice: %d words behind, %d more than %d ahead, its pace swinging %.1fx (the control, a word in the time of the word two before: %.1fx)"
			% [behind, too_far, _prog.typist.most, swing, old_swing])


## A block's last key: line that the paragraph after it says is typed ahead of its words, its unsaid end typed on after.
func _said_keys_typing(md: Desk) -> void:
	var body := "<!-- speaker: Control -->\n\nOne two three four.\n\n```terminal\n> m\npanel: MIRROR | HIS SCREEN\n" \
		+ "key: HIM: there was a man in a bathrobe at the end of the aisle again tonight. I used to get so angry at them. I don't anymore. if you can understand the rot of the whole, you can understand the struggle.\n" \
		+ "```\n\nThere was a man in a bathrobe at the end of the aisle again tonight. I used to get so angry at them. I don't anymore.\n\nFive six seven eight nine ten.\n"
	(md.script() as ScriptPart).load_note(body, {"seed": 3})
	(md.script() as ScriptPart).now = 0.0
	md.format.take_words(SteadyVoice.words(ScriptWalk.read(body, {}, {}, "dispatch"), 0.32))
	var ti := _first((md.script() as ScriptPart).acts, "type")
	var si := _first((md.script() as ScriptPart).acts, "session")
	var a: Dictionary = (md.script() as ScriptPart).acts[ti] if ti >= 0 else {}
	var keys: PackedFloat32Array = (md.script() as ScriptPart).chars.get(ti, PackedFloat32Array())
	var spans: Array = a.get("spans", [])
	var late := 0
	for k in spans.size():
		if keys.is_empty() or keys[int((spans[k] as Dictionary)["c1"]) - 1] \
			>= (md.spine() as SpinePart).state.word_t0(int((spans[k] as Dictionary)["word"])):
			late += 1
	var last_said: Variant = (md.spine() as SpinePart).state.word_t0(int((spans.back() as Dictionary)["word"])) \
		if not spans.is_empty() else INF
	var text_n := String(a.get("text", "")).length()
	var tail_done := keys[text_n - 1] if not keys.is_empty() else INF
	var panel_up := (md.script() as ScriptPart).t0[si] + float((md.script() as ScriptPart).acts[si]["rest"]) \
		/ (md.script() as ScriptPart).sp[si]
	var first_said: Variant = (md.spine() as SpinePart).state.word_t0(int(a.get("from", 0)))
	_ok(ti > si and late == 0 and not keys.is_empty() and keys[0] >= panel_up - 0.001 and tail_done < INF and tail_done
		> last_said
		and tail_done - first_said > 2.0,
		"a key: line the paragraph after says is typed ahead of its words (%d late of %d), after the panel is up, its unsaid end on after the last (%.1f s after it); the control: its first word said %.1f s before the line is typed whole"
			% [late, spans.size(), tail_done - last_said, tail_done - first_said])


## A call held across a black has been on the hours the clock jumped, past midnight, shown with its hours (the control: in
## the show's own time, a minute or two).
func _call_across_black(md: Desk) -> void:
	var body := "<!-- fade: from-black, 22:40 -->\n\n<!-- speaker: Control -->\n\nOne two three four five six.\n\n<!-- call: VAN -->\n\n" \
		+ "<!-- speaker: Van -->\n\nVan here, on the corner.\n\n<!-- speaker: Control -->\n\nStay on the line all night.\n\n" \
		+ "<!-- fade: to-black -->\n\n<!-- fade: from-black, 06:41 -->\n\nMorning now and he is still there with me.\n"
	(md.script() as ScriptPart).load_note(body, {"seed": 3})
	(md.script() as ScriptPart).now = 0.0
	md.format.take_words(SteadyVoice.words(ScriptWalk.read(body, {}, {}, "dispatch"), 0.32))
	var spoken: PackedStringArray = (md.script() as ScriptPart).parsed["spoken"]
	var late: Variant = (md.spine() as SpinePart).state.word_t0(spoken.find("morning")) + 1.0
	var secs: Variant = (md.phones() as HandsetPart).call_secs("VAN", late)
	var show_secs: Variant = late - (md.phones() as HandsetPart).call_began("VAN", late)
	var want := float((6 * 60 + 41 + 24 * 60) - (22 * 60 + 40)) * 60.0
	_ok(secs > want - 120.0 and secs < want + 120.0 and show_secs < 300.0 and HandsetPart.call_time(int(secs)).count(":") == 2
		and HandsetPart.call_time(2209) == "36:49",
		"a call held across a black has been on the hours the clock jumped (%s; the control, in the show's own time, %.0f s)"
			% [HandsetPart.call_time(int(secs)), show_secs])
	# the same reading started past the black: the fades before the start lie in the far past, behind the call's beginning
	var words := SteadyVoice.words(ScriptWalk.read(body, {}, {}, "dispatch"), 0.32)
	var k := spoken.find("morning")
	var since := float((words[k] as Dictionary)["t0"])
	var later: Array = []
	for w: Variant in words.slice(k):
		var d: Dictionary = (w as Dictionary).duplicate()
		d["t0"] = float(d["t0"]) - since
		d["t1"] = float(d["t1"]) - since
		later.append(d)
	(md.script() as ScriptPart).load_note(body, {"seed": 3}, spoken.slice(k, k + 8), k, since)
	(md.script() as ScriptPart).now = 0.0
	md.format.take_words(later)
	var mid_secs: Variant = (md.phones() as HandsetPart).call_secs("VAN", late - since)
	var began: Variant = (md.phones() as HandsetPart).call_began("VAN", late - since)
	var raw_fade := (md.script() as ScriptPart).t0[_first((md.script() as ScriptPart).acts, "fade")]
	_ok((md.spine() as SpinePart).state.follower.start_si == k and absf(mid_secs - secs) < 120.0 and raw_fade < began,
		"a call held across a black, the reading started past it, has been on the hours the clock jumped (%s, whole %s; the control: the fades' own starts lie before the call began, %.0f s against %.0f s)"
			% [HandsetPart.call_time(int(mid_secs)), HandsetPart.call_time(int(secs)), raw_fade, began])


## A call's timer after a reading started mid-way, past where the call began: counted from where the call fell on the reading, as
## a whole reading counts it (the control: counted from the far past the call is placed in, it is hours).
func _timer_mid_way(md: Desk) -> void:
	var body := ("<!-- speaker: Control -->\n\nOne two three four five six seven eight nine ten eleven twelve.\n\n<!-- call: AISLE -->\n\n"
		+ "<!-- speaker: Aisle -->\n\nHello there this is aisle seven and I am standing by the coffee right now.\n\n"
		+ "<!-- speaker: Control -->\n\nGood stay there and keep your eyes on him until I say so.\n\n"
		+ "<!-- speaker: Aisle -->\n\nHe is reading the back of a bag and has not looked up once.\n\n<!-- /call -->\n")
	var parsed := ScriptWalk.read(body, {}, {}, "dispatch")
	var words := SteadyVoice.words(parsed, 0.32)
	var spoken: PackedStringArray = parsed["spoken"]
	var k := spoken.find("good")
	var since := float((words[k] as Dictionary)["t0"])
	var at := float((words[spoken.find("bag")] as Dictionary)["t0"])
	(md.script() as ScriptPart).load_note(body, {"seed": 3})
	(md.script() as ScriptPart).now = 0.0
	md.format.take_words(words)
	var whole_secs: Variant = at - (md.phones() as HandsetPart).call_began("AISLE", at)
	var later: Array = []
	for w: Variant in words.slice(k):
		var d: Dictionary = (w as Dictionary).duplicate()
		d["t0"] = float(d["t0"]) - since
		d["t1"] = float(d["t1"]) - since
		later.append(d)
	(md.script() as ScriptPart).load_note(body, {"seed": 3}, spoken.slice(k, k + 8), k, since)
	(md.script() as ScriptPart).now = 0.0
	md.format.take_words(later)
	var mid_secs: Variant = (at - since) - (md.phones() as HandsetPart).call_began("AISLE", at - since)
	var far_secs := (at - since) - (md.script() as ScriptPart).t0[_first((md.script() as ScriptPart).acts, "call")]
	_ok((md.spine() as SpinePart).state.follower.start_si == k and whole_secs > 5.0 and absf(mid_secs - whole_secs) < 2.0
		and far_secs > 3600.0,
		"a call begun before a mid-way start has run as long as in a whole reading (%.1f s, whole %.1f s; from the far past %.0f s)"
			% [mid_secs, whole_secs, far_secs])


## A note that opens in the black, on a title: the title stands over the blurred desk, the camera home; the picture goes
## down to black as the title goes, the camera on the clock in it; then up on the clock (the control: with no title to
## open on, black from the start).
func _opens_black(st: SubViewport) -> void:
	var body := "<!-- fade: from-black, 22:40 -->\n\n<!-- speaker: Control -->\n\nTwenty to eleven. The quiet hours. Every night at this hour.\n"
	var made := func(opening: String) -> Desk:
		var feed := ShowFeed.new()
		feed.opening = opening
		var md: Desk = Desk.made()
		md.feed = feed
		md.format.mount(st)
		(md.script() as ScriptPart).load_note(body, {"seed": 3})
		(md.script() as ScriptPart).now = 0.0
		md.format.take_words(SteadyVoice.words(ScriptWalk.read(body, {}, {}, "dispatch"), 0.32, 0.35, 9.0))
		return md
	var titled: Desk = made.call("title")
	var spine_st: SpineState = (titled.spine() as SpinePart).state
	var op: Variant = spine_st.opening()
	var up := (titled.script() as ScriptPart).t0[_first((titled.script() as ScriptPart).acts, "fade")]
	var shows := ShowOpening.title_alpha("title", op - 2.0, op, true)
	var after: float = op + float((titled.spine() as SpinePart).setting("black_tail")) + 0.05
	_ok(op < INF and spine_st.fade_at(op - 2.0) == 0.0 and shows > 0.9 and titled.looking_at(op - 2.0) == "home"
		and spine_st.fade_at(after) == 1.0 and titled.looking_at(up - 0.5) == "clock"
		and spine_st.fade_at(up + SpinePart.FADE + 0.05) == 0.0,
		"opening in the black on a title: the title over the blurred desk, then black as it goes, then up on the clock (%.2f under the title, %.2f after)" % [
			spine_st.fade_at(op - 2.0), spine_st.fade_at(after)])
	# ...and played, its frame draws it: the title its opening part's, standing before the black; the picture black in the black
	# (the control that fails: a frame that never reaches its parts leaves the title unseen and the picture lit)
	var timed := TimedFeed.new()
	timed.opening = "title"
	titled.feed = timed
	timed.t = op - 2.0
	titled.format.advance(null, 0.016, 1.0)
	var opening_part := titled.part(OpeningPart) as OpeningPart
	var named := opening_part != null and opening_part.title() != null and opening_part.title().alpha > 0.9
	timed.t = op + float((titled.spine() as SpinePart).setting("black_tail")) + 0.05
	titled.format.advance(null, 0.016, 1.0)
	var dark := titled.env != null and titled.env.adjustment_brightness < 0.05
	_ok(named and dark, "...played, the desk's frame draws its opening: the title standing (%.2f) before the black, the picture black in it (%.2f)" % [
		opening_part.title().alpha if opening_part != null and opening_part.title() != null else -1.0,
		titled.env.adjustment_brightness if titled.env != null else -1.0])
	# an intro longer than the settle before the fade up: the name still goes as the black falls, never standing on it (the
	# control: a show opening on its picture keeps its name up to the hold's end)
	timed.intro_hold = up
	var worst := 0.0
	for k in 80:
		var at: float = op - 1.0 + float(k) * 0.05
		worst = maxf(worst, minf(opening_part.title_alpha_at(at), spine_st.fade_at(at)))
	var gone := opening_part.title_alpha_at(after)
	spine_st.dark0 = false
	var lit_name := opening_part.title_alpha_at(after)
	spine_st.dark0 = true
	_ok(up > op + 1.0 and gone == 0.0 and worst < 0.6 and lit_name > 0.5,
		"the name goes down with the picture however long the intro is held (%.2f on the black, at most %.2f crossing it; control, on a lit picture %.2f)" % [gone, worst, lit_name])
	var held: Variant = (titled.spine() as SpinePart).state.pull(op - 0.3, op) == 0.0 \
		and (titled.spine() as SpinePart).state.pull(op + float((titled.spine() as SpinePart).setting("black_tail")) + 0.05, op) \
			== 1.0
	var usual := ShowOpening.pull("title", op - 0.3, op, true) > 0.0
	_ok(held and usual, "...its blur never lifts on the desk: held as it goes black, gone in the black (the control: a show's usual pull is lifting by then)")
	var plain: Desk = made.call("none")
	_ok((plain.spine() as SpinePart).state.fade_at(0.5) == 1.0
		and (plain.spine() as SpinePart).state.fade_at((plain.spine() as SpinePart).state.opening() - 2.0) == 1.0,
		"the control: with no title to open on, black from the start")
	titled.format.queue_free()
	plain.format.queue_free()


## A live reading knows only the words heard so far: after a block, with the next look's words not heard yet, the camera
## holds on for it when it comes soon - the glass again, or the radar - rather than pull back to the whole desk for nothing
## (the control: the next look a long talk away - not held).
func _bridge_live(st: SubViewport, feed: ShowFeed) -> void:
	var talk := "He keeps a log. Of course he keeps a log. He has a column for could be nothing, and he uses it for most of the night. "
	var made := func(next: String, long := false) -> Array:
		var body := ("<!-- speaker: Control -->\n\nHere.\n\n```terminal\n> x\npanel: menu = MENU | NIGHT 1\n  1  SUBJECTS\n```\n\n"
			+ "Forty-one thousand of them on the council's books, and I only have the one.\n\n"
			+ ("\n\n".join(range(12).map(func(_n: int) -> String: return talk)) + "\n\n" if long else "") + next + "\n\nThere.\n")
		var words := SteadyVoice.words(ScriptWalk.read(body, {}, {}, "dispatch"), 0.32)
		var md: Desk = Desk.made()
		md.feed = feed
		md.format.mount(st)
		(md.script() as ScriptPart).load_note(body, {"seed": 3})
		(md.script() as ScriptPart).now = 0.0
		md.format.take_words(words.slice(0, 6))
		var last: Dictionary = (md.attention() as AttentionPart).looks.back() \
			if not (md.attention() as AttentionPart).looks.is_empty() else {}
		var held := float(last.get("t1", 0.0))
		md.format.queue_free()
		return [String(last.get("kind", "")), held]
	var again: Array = made.call("```terminal\n> 1\npanel: subjects = SUBJECTS\n```")
	var radar: Array = made.call("<!-- look: radar -->")
	var later: Array = made.call("<!-- look: radar -->", true)
	var home: Array = made.call("<!-- look: home -->", true)
	_ok(String(again[0]) == "session" and float(again[1]) == INF and float(radar[1]) == INF and float(later[1]) == INF
		and float(home[1]) < INF,
		"live, with the next look's words not heard yet, the camera holds on the glass for it, a long talk away too (the control: a look back to the whole desk is not held for - %s, %s, %s, %s)" % [str(again), str(radar), str(later), str(home)])


static func _first(actions: Array, kind: String) -> int:
	for i in actions.size():
		if String((actions[i] as Dictionary)["kind"]) == kind:
			return i
	return -1


## The desk is its number's.
func _layout() -> void:
	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	var t := ImageTexture.create_from_image(img)
	var tex := {"tape": t, "chart": t, "spine": t, "dial": t, "GOOD": t, "BAD": t}
	var labels := PackedStringArray(["AISLE", "VAN", "COUGH", "LIGHTS"])
	var flips := {}
	var mugs := {}
	var clear := ""
	var seen := ""
	var arm := ""
	var arm_through := ""
	var arm_front := 0
	var plate_off := 0.0
	var spine := ""
	var blotter_cross := ""
	var mug_reach := true
	var spots_follow := true
	var ring_ok := true
	var first: Dictionary = {}
	var carried := 0
	var carried_clear := 0
	var carried_low := 0
	var tucked := 0
	var slid_out := 0
	var straight_blocked := 0
	var held_tries := 0
	var held_met := 0
	var held_drawn := 0
	var held_bad := ""
	for seed in range(1, 41):
		var s := LaidTop.new(Desk.RECIPE, seed)
		var node := s.build(labels, tex, {"clock": true, "tablet": true} if seed % 2 == 0 else {})
		if s.taken != null:
			# the tablet's way between its place and the hand: slid out from under what it lies tucked under, then carried
			var lies := s.taken.home
			var hand := s.taken.held
			var drawn := s.taken.drawn()
			var route := s.taken.route(drawn)
			var mid := lies.origin.lerp(hand.origin, 0.5)
			carried += 1
			if s.taken.clear(drawn, route):
				carried_clear += 1
			# lifted straight up from where it lies, what it lies tucked under is met (the control for the slide)
			var rise: Array = [lies.translated(Vector3.UP * 0.02), lies.translated(Vector3.UP * 0.05)]
			if not s.on.slab_clear(s.taken.body, lies, rise, float((Desk.recipe()["tablet"] as Dictionary)["gap"]), ["tablet"],
				false):
				tucked += 1
				slid_out += int(not drawn.origin.is_equal_approx(lies.origin))
			if route.y <= hand.origin.y + 0.001:
				carried_low += 1
			if not s.on.slab_clear(s.taken.body, lies, CarryWays.carry_way(lies, hand,
					Vector3(mid.x, lies.origin.y + float((Desk.recipe()["tablet"]["over"] as Array)[0]), mid.z)),
						float((Desk.recipe()["tablet"] as Dictionary)["gap"]), ["tablet"]):
				straight_blocked += 1
		# a phone held in the camera's frame at each close-up, at the ear and up before the eye
		var spots := s.spots.offered()
		for key: String in spots:
			var sp: Dictionary = spots[key]
			var cam := Transform3D.IDENTITY.looking_at((sp["aim"] as Vector3) - (sp["eye"] as Vector3), Vector3.UP)
			cam.origin = sp["eye"]
			for local: Variant in [Desk.ear_local(), Desk.read_local()]:
				var as_held := cam * (local as Transform3D)
				var held := Desk.held_in(s, cam, local)
				var nearest := cam \
					* Transform3D((local as Transform3D).basis, (local as Transform3D).origin
						* float(FormatPart.default_of("phones", "nearest")))
				held_tries += 1
				held_met += int(not s.on.held_clear(s.opened, as_held, float(FormatPart.default_of("phones", "gap"))))
				held_drawn += int(not held.is_equal_approx(as_held))
				if held_bad.is_empty() and not s.on.held_clear(s.opened, held, float(FormatPart.default_of("phones", "gap"))) \
						and s.on.held_clear(s.opened, nearest, float(FormatPart.default_of("phones", "gap"))):
					held_bad = "%s on desk %d" % [key, seed]
		flips[int(s.flip)] = true
		var m: Vector2 = s.on.at["mug"]
		mugs[snappedf(m.x, 0.01)] = true
		if seed == 1:
			first = s.on.at.duplicate()
		var keys := s.on.bodies.keys()
		for i in keys.size():
			for j in range(i + 1, keys.size()):
				if clear.is_empty() and _meet(s, keys[i], keys[j]):
					clear = "%s and %s, desk %d" % [keys[i], keys[j], seed]
		if seen.is_empty():
			seen = _hidden_on(s, seed)
		var panel_rig: PropRig = s.rigs["satellite"]
		var panel := s.on.place_of(panel_rig.node) * Transform3D(Basis.IDENTITY, (panel_rig.built["size"] as AABB).get_center())
		var to := (EYE - panel.origin).normalized()
		var line: PackedVector3Array = s.held["points"]
		if arm.is_empty() and (line.is_empty() or panel.basis.z.dot(to) < 0.95):
			arm = "desk %d" % seed
		# held from behind: no part of the arm in the panel or across its glass (the control: the panel standing a little further
		# back)
		var sat_held: Dictionary = s.held["held"]
		if arm_through.is_empty() and SightFit.through(s.held["row"], line, sat_held, panel) > 0:
			arm_through = "desk %d" % seed
		arm_front += int(SightFit.through(s.held["row"], line, sat_held, panel.translated_local(Vector3(0, 0, -0.08))) > 0)
		# the arm's own plate meets the panel's back
		var arm_rig: PropRig = s.held["rig"]
		var plate: Vector3 = s.on.place_of(arm_rig.node) * (arm_rig.point("plate") as Vector3)
		plate_off = maxf(plate_off, absf((panel.affine_inverse() * plate).z + (sat_held["size"] as Vector3).z * 0.5))
		var label: Node3D = (s.on.faces["handbook"] as Array)[0]
		var spine_xf := s.on.place_of(label)
		if spine.is_empty() and spine_xf.basis.z.dot((EYE - spine_xf.origin).normalized()) < 0.5:
			spine = "desk %d" % seed
		if s.on.bodies.has("chart") and blotter_cross.is_empty():
			var cb: AABB = s.on.bodies["chart"]
			if Rect2(cb.position.x, cb.position.z, cb.size.x, cb.size.z).intersects(Rect2(-0.33, -0.05, 0.66, 0.44)):
				blotter_cross = "desk %d" % seed
		var inward := NEAR - m.y
		if inward < 0.24 or inward > 0.42 or absf(m.x) > 0.65:
			mug_reach = false
		if ((spots["mug"] as Dictionary)["aim"] as Vector3).distance_to(Vector3(m.x,
			((spots["mug"] as Dictionary)["aim"] as Vector3).y, m.y)) > 0.001 \
				or signf(((spots["radar"] as Dictionary)["aim"] as Vector3).x) != signf((s.on.at["radar"] as Vector2).x):
			spots_follow = false
		var ring := node.get_node_or_null("Ring") as MeshInstance3D
		var mat := ring.material_override as StandardMaterial3D if ring != null else null
		if mat == null or mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or ring.mesh == null \
			or ring.mesh.get_aabb().size.x > 0.11:
			ring_ok = false
		node.free()
	# the keyboard: every key on its case, none past its edge, the rows across most of it
	var probe_set := LaidTop.new(Desk.RECIPE, 2)
	var probe_node := probe_set.build(labels, tex)
	var kb: Node3D = (probe_set.rigs["keyboard"] as PropRig).node
	var case_box := _box_of(kb, ["beige"])
	var keys_box := _box_of(kb, ["key", "key gray"])
	var on_case := keys_box.has_volume() and keys_box.position.x >= case_box.position.x and keys_box.end.x <= case_box.end.x \
		and keys_box.position.z >= case_box.position.z and keys_box.end.z <= case_box.end.z and keys_box.size.x \
			> case_box.size.x * 0.85
	var old_floating := Rect2(Vector2(0.12, -0.074) - Vector2(0.008, 0.007), Vector2(0.081, 0.014))
	_ok(on_case and not Rect2(case_box.position.x, case_box.position.z, case_box.size.x, case_box.size.z).encloses(old_floating),
		"the keyboard's keys are all on its case, across most of it (the control: the old floating keys stood off it) - %s in %s"
			% [keys_box, case_box])
	probe_node.free()
	var again := LaidTop.new(Desk.RECIPE, 1)
	var again_node := again.build(labels, tex)
	_ok(again.on.at == first, "the control: the same number is the same desk")
	again_node.free()
	_ok(flips.size() == 2 and mugs.size() >= 4,
		"across numbers the desk is mirrored both ways and its small things packed elsewhere (%d mug places)" % mugs.size())
	_ok(clear.is_empty(), "no two things on the desk meet, by their own meshes' outlines - the satellite's arm and panel and the printer's paper too (%s)" % clear)
	_ok(seen.is_empty(), "nothing packed hides a label, dial, screen or the clock's cards from the chair, and nothing hides one in its own close-up (%s)" % seen)
	_ok(arm.is_empty(), "the satellite's monitor is held on its arm, turned to the chair (%s)" % arm)
	_ok(arm_through.is_empty() and arm_front > 0, "the satellite's arm holds its panel from behind, never through it (%s; the control: the panel 8 cm further back, %d desks)"
		% [arm_through, arm_front])
	_ok(plate_off < 0.003, "the arm's plate meets the panel's back (%.3f m off at most)" % plate_off)
	_ok(spine.is_empty(), "the handbook's spine faces the chair (%s)" % spine)
	_ok(blotter_cross.is_empty(), "the chart is taped down wholly on the desk's own top, never across the blotter (%s)"
		% blotter_cross)
	_layout_controls(labels, tex)
	_ok(mug_reach, "the mug is at arm's reach, 25 to 40 cm in from the edge, beside the keyboard")
	_ok(carried >= 15 and carried_clear == carried and carried_low * 4 >= carried * 3,
		"the tablet is carried clear of what stands under its way on every desk, on most no higher than the hand holds it (%d desks, %d clear, %d no higher)"
			% [carried, carried_clear, carried_low])
	_ok(tucked > 0 and slid_out * 10 >= tucked * 8,
		"lying tucked under a thing's edge, it is slid out along the desk before it is lifted, on most such desks (%d of %d; the control: lifted straight up there, it meets the edge)"
			% [slid_out, tucked])
	_ok(straight_blocked > 0,
		"the control: carried straight and at its least height, something stands in the tablet's way on %d desks"
		% straight_blocked)
	_ok(held_bad.is_empty() and held_drawn > 0 and held_tries > 0,
		"a phone held in the camera's frame is drawn in toward the eye clear of what the camera came close to, wherever its line has room (%d held, %d drawn in; %s)"
			% [held_tries, held_drawn, held_bad])
	_ok(held_met > 0,
		"the control: held where it floats, a phone in the camera's frame meets a thing on the desk at %d of %d close-ups"
		% [held_met, held_tries])
	_ok(spots_follow, "the camera turns to where each thing is")
	_ok(ring_ok, "the old coffee ring is a thin opaque rim, never a clear disc")


## The box the meshes under [param n] made of any of [param mats] fill, in [param n]'s space.
static func _box_of(n: Node3D, mats: Array) -> AABB:
	var box := AABB()
	var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		if not String((mi as MeshInstance3D).get_meta("material", "")) in mats:
			continue
		var xf := Transform3D.IDENTITY
		var at: Node = mi
		while at != null and at != n:
			xf = (at as Node3D).transform * xf
			at = at.get_parent()
		var b: AABB = xf * (mi as MeshInstance3D).mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


## Whether things [param a] and [param b] of desk [param s] meet: any part of one ([LaidTop]) inside any
## part of the other.
static func _meet(s: LaidTop, a: String, b: String) -> bool:
	if not (s.on.bodies[a] as AABB).intersects(s.on.bodies[b] as AABB):
		return false
	for part: Variant in s.on.parts[a]:
		if Layout.meets(part["outline"], part["lo"], part["hi"], s.on.parts[b]):
			return true
	return false


## The first face of desk [param s] hidden past what it allows ("" for none): from the chair by a thing packed, or of a thing
## packed by anything; from its own close-up by anything.
static func _hidden_on(s: LaidTop, seed: int) -> String:
	for k: Variant in s.on.faces:
		if not s.on.bodies.has(k):
			continue
		var eyes := {"chair": EYE, "close-up": s.spots.of(k).get("eye", EYE)}
		for f: Variant in s.on.faces[k]:
			var pts := s.on.face_points(f, s.on.bodies[k] if f == s.on.things.get(k) else null)
			for e: Variant in eyes:
				var sg := s.on.sight(pts, eyes[e], k)
				for o: Variant in s.on.bodies:
					if o == k or e == "chair" and not (_packed(o) or _packed(k)):
						continue
					var h := Layout.hidden(s.on.blocks[o], sg)
					if h > float(sg["most"]) + 0.001:
						return "%s hides %.0f%% of %s from the %s, desk %d" % [o, h * 100.0, k, e, seed]
	return ""


## The layout's measures can fail: the mug set just before the clock hides its cards from the chair; a switch at the foot of
## the radar's face, clear of the footprint the radar was once typed with (32 x 34 cm about its middle), meets the radar.
func _layout_controls(labels: PackedStringArray, tex: Dictionary) -> void:
	var s := LaidTop.new(Desk.RECIPE, 2)
	var node := s.build(labels, tex, {"clock": true})
	var face := s.on.bounds((s.rigs["clock"] as PropRig).face("cards"))
	var c := face.get_center()
	var toward := Vector2(EYE.x - c.x, EYE.z - c.z).normalized()
	var at := Vector2(c.x, c.z) + toward * 0.10
	var blocks: Array = []
	Layout.mesh_boxes(s.on.things["mug"],
		Transform3D((s.on.things["mug"] as Node3D).transform.basis, Vector3(at.x, DESK_Y, at.y)), blocks)
	var share := Layout.hidden(blocks, s.on.sight(s.on.face_points((s.rigs["clock"] as PropRig).face("cards")), EYE, "clock"))
	var radar := s.on.at_of("radar")
	var facing := Vector2(sin(deg_to_rad(float(s.on.turn["radar"]))), cos(deg_to_rad(float(s.on.turn["radar"]))))
	var foot := radar + facing * 0.22
	var sw := Rect2(foot - Vector2(0.045, 0.035), Vector2(0.09, 0.07))
	var typed := Rect2(radar - Vector2(0.16, 0.17), Vector2(0.32, 0.34))
	var outline := PackedVector2Array([sw.position, Vector2(sw.end.x, sw.position.y), sw.end, Vector2(sw.position.x, sw.end.y)])
	var meets := Layout.meets(outline, DESK_Y, DESK_Y + 0.055, s.on.parts["radar"])
	var chart: Node3D = s.on.things.get("chart")
	var on_blotter := 0.0
	if chart != null:
		var shape := Layout.shape(chart)
		on_blotter = s.on.misfit(Desk.recipe()["fit"], "chart", chart, shape,
			Transform3D(Basis.IDENTITY, Vector3(0.2, DESK_Y, 0.3)),
			s.names(), [])
	_ok(on_blotter >= 10000.0,
		"the control: the chart laid where it once was packed, across the blotter's edge, does not fit (%.0f)" % on_blotter)
	_ok(share > s.on.hide_most and meets and not typed.intersects(sw),
		"the control: a mug just before the clock hides %.0f%% of its cards; a switch at the radar's face meets it, though the radar's old typed footprint called it clear" % [share * 100.0])
	node.free()


## What the camera turns to ([LaidTopPart]), on looks made by hand, each against its control: a glance is
## let go of at once, a ping is gone in a second, the camera eases home between two looks at the radar, a swerve toward a
## phone being hung up, a turn away to the receiver and straight back.
func _settling(md: Desk, radar: Dictionary) -> void:
	var home: Dictionary = (md.attention() as AttentionPart).spot_of("home", 0.0)
	var phones: Dictionary = (md.attention() as AttentionPart).spot_of("phones", 0.0)
	var term: Dictionary = (md.attention() as AttentionPart).spot_of("terminal", 0.0)
	var recv: Dictionary = (md.attention() as AttentionPart).spot_of("receiver", 0.0)
	var kept: Array = (md.attention() as AttentionPart).looks
	var on := func(looks: Array, t: float) -> Dictionary:
		(md.attention() as AttentionPart).looks = looks
		return (md.attention() as AttentionPart).at(t)
	var always := func(looks: Array, spot: Dictionary, from: float, to: float) -> bool:
		(md.attention() as AttentionPart).looks = looks
		var t := from
		while t < to:
			if (md.attention() as AttentionPart).at(t) != spot:
				return false
			t += 0.25
		return true
	# a glance is held long enough to be seen, then let go of at once
	var glance := {"t0": 0.0, "t1": 1.0, "spot": radar,
		"linger": float((md.attention() as AttentionPart).setting("acts")["ping"]["linger"])}
	var held: Array = (md.attention() as AttentionPart).settle([glance.duplicate()])
	_ok(on.call(held, LOOK_LEAST - 0.3) == radar
		and on.call(held, LOOK_LEAST + float((md.attention() as AttentionPart).setting("acts")["ping"]["linger"]) + 0.5)
		== home
		and on.call([glance.duplicate()], 1.0 + float((md.attention() as AttentionPart).setting("acts")["ping"]["linger"]) + 0.5)
			== home,
		"a look is held %.0f s to be seen, then let go of (the control: as it was, gone after its linger)" % LOOK_LEAST)
	# a ping to its hold - and a hold gives way to what begins next, never gone back to
	var ping := {"t0": 0.0, "t1": 3.1, "hold": 8.0, "spot": radar,
		"linger": float((md.attention() as AttentionPart).setting("acts")["ping"]["linger"])}
	var phone := {"t0": 4.0, "t1": 6.0, "spot": phones}
	var never_back := true
	var cut: Array = (md.attention() as AttentionPart).settle([ping.duplicate(), phone.duplicate()])
	for t: Variant in [6.5, 7.5, 8.5, 9.5]:
		if on.call(cut, t) == radar:
			never_back = false
	var unyielding: Array = [{"t0": 0.0, "t1": 8.0, "spot": radar}, phone.duplicate()]
	_ok(on.call((md.attention() as AttentionPart).settle([ping.duplicate()]), 7.5) == radar and on.call([ping.duplicate()], 7.5)
		== home
		and never_back
		and on.call(unyielding, 6.5) == radar,
		"a ping holds the radar to its hold, and gives way to what begins next for good (the controls: gone at 7.5 s as it was; a hold that will not give way is gone back to)")
	# the camera stays on the radar from a ping to the walk that follows it, never easing home between
	var walk := [ping.duplicate(), {"t0": 9.0, "t1": 21.0, "spot": radar}]
	walk[0]["hold"] = 0.0
	_ok(always.call((md.attention() as AttentionPart).settle(walk.duplicate(true)), radar, 0.0, 21.0)
		and not always.call(walk.duplicate(true), radar, 0.0, 21.0),
		"the camera stays on the radar from a ping to the walk after it, never easing home between (the control: as it was, home and back)")
	# no swerve toward a phone being hung up as the radar pings
	var swerve := [{"t0": 0.0, "t1": 1.3, "spot": phones}, {"t0": 1.0, "t1": 6.0, "spot": radar}]
	_ok(on.call((md.attention() as AttentionPart).settle(swerve.duplicate(true)), 0.5) != phones
		and on.call((md.attention() as AttentionPart).settle(swerve.duplicate(true)), 1.5) == radar
		and on.call(swerve.duplicate(true), 0.5) == phones,
		"a look cut before the camera could get there is not taken (the control: as it was, it swerves to the phones)")
	# no turn away to the receiver and straight back between two typed blocks - but never a typed block passed over
	var exchange := [{"t0": 0.0, "t1": 10.0, "spot": term, "kind": "type"},
		{"t0": 10.5, "t1": 14.0, "spot": recv, "kind": "static"},
		{"t0": 14.5, "t1": 30.0, "spot": term, "kind": "type"}]
	var council := [{"t0": 0.0, "t1": 6.0, "spot": recv, "kind": "static"}, {"t0": 6.5, "t1": 10.0, "spot": term, "kind": "type"},
		{"t0": 10.5, "t1": 14.0, "spot": recv, "kind": "static"}]
	_ok(always.call((md.attention() as AttentionPart).settle(exchange.duplicate(true)), term, 0.0, 30.0)
		and on.call(exchange.duplicate(true), 12.0)
		== recv
		and on.call((md.attention() as AttentionPart).settle(council.duplicate(true)), 8.5) == term,
		"no turn away and straight back for a short look between two at the same thing, and never a typed block passed over (the control: as it was, to the receiver and back)")
	# the camera goes home as it would when home is next: nothing is stretched into it
	var to_home: Array = (md.attention() as AttentionPart).settle([{"t0": 0.0, "t1": 5.0, "spot": radar, "linger": 1.0},
		{"t0": 9.0, "t1": 15.0, "spot": home}])
	_ok(float(to_home[0]["t1"]) < maxf(5.0, LOOK_LEAST) + 0.01,
		"a look before the whole desk is not stretched into it, past being seen (%.1f)" % float(to_home[0]["t1"]))
	# the same thing looked at again, even a while later, is one look: held between (the control: two things that far apart are
	# not)
	var twice: Array = (md.attention() as AttentionPart).settle([{"t0": 0.0, "t1": 6.0, "spot": term, "kind": "session"},
		{"t0": 40.0, "t1": 50.0, "spot": term, "kind": "session"}])
	var apart: Array = (md.attention() as AttentionPart).settle([{"t0": 0.0, "t1": 6.0, "spot": term, "kind": "session"},
		{"t0": 40.0, "t1": 50.0, "spot": radar}])
	_ok(always.call(twice, term, 0.0, 50.0) and on.call(apart, 30.0) == home,
		"two looks at the same thing are bridged, held between them (the control: a look at something else that far off is not - home between)")
	(md.attention() as AttentionPart).looks = kept


## The Environment's ([Surroundings]): with none chosen the hollow is its own; moonlight lights it in the moon's colors with its
## lamp off, twice as bright doubles its exposure, shafts fall in the crack's place, pixies drift and the terminal shines at the
## share asked; candlelight burns candles out of the shot; and with none again the hollow is as it was (the control).
func _environment(md: Desk) -> void:
	md.dress(Surroundings.sanitize({}))
	var exposure := md.env.tonemap_exposure
	var own := md.env.ambient_light_color == AMBIENT and md.crack.visible and md.rays == null \
		and is_equal_approx(md.own_lights().lamp_share(), 1.0)
	var drifting := Surroundings.sanitize({"elements": [{"kind": "light", "preset": "moonlight", "brightness": 2.0},
		{"kind": "shafts", "count": 4, "inner": 0}, {"kind": "pixies"}], "lights": {"terminal": 0.5}})
	md.dress(drifting)
	var moon: Dictionary = Surroundings.LIGHTS["moonlight"]
	var term: PropRig = md.top.rigs.get("terminal")
	_ok(own and md.env.ambient_light_color.is_equal_approx(Color.html(String(moon["ambient"])))
		and is_zero_approx(md.own_lights().lamp_share())
		and is_equal_approx(md.env.tonemap_exposure, exposure * 2.0) and not md.crack.visible and md.rays != null
		and md.rays.get_child_count() == 4 and md.air != null and term != null
			and is_equal_approx(float(term.get("_light_scale")), 0.5)
		and not md.candles.visible,
		"the hollow is its own with no environment; moonlit, its ambient the moon's and its lamp off, twice as bright (%.2f of %.2f), four shafts for the crack, pixies, the terminal at half"
		% [md.env.tonemap_exposure, exposure])
	var homes: Array = []
	for pop: Variant in md.air.motes:
		for mo: Variant in (pop as Dictionary)["each"]:
			homes.append((mo as Dictionary)["home"])
	var apart := 0.0
	for a: Variant in homes:
		for b: Variant in homes:
			apart = maxf(apart, (a as Vector3).distance_to(b as Vector3))
	# the control: placed from a camera put nowhere yet, as it is before the first frame, every mote is in its region's middle
	var air := func(where: String) -> AABB: return FormatPart.as_box(Format.part_settings("dispatch", "environment")[where])
	var nowhere := Effects.build(Surroundings.effects_of(drifting, Color("#1c1f22")),
		{"regions": {"near": air.call("near"),
		"far": air.call("far"), "room": air.call("room")}, "camera": Transform3D.IDENTITY, "fov": 54.0,
			"aspect": 16.0 / 9.0}, 1)
	var piled := 0.0
	for pop: Variant in nowhere.motes:
		for mo: Variant in (pop as Dictionary)["each"]:
			piled = maxf(piled, ((mo as Dictionary)["home"] as Vector3).distance_to((air.call("near") as AABB).get_center()))
	nowhere.release()
	_ok(apart > 0.3 and piled < 0.01, "the motes are spread over the desk as the chair sees it (%.2f m apart at most) - the control, placed from a camera put nowhere yet, all in their region's middle (%.3f off it)" % [apart, piled])
	md.dress(Surroundings.sanitize({"elements": [{"kind": "light", "preset": "candlelight"}]}))
	_ok(md.candles.visible and md.candles.light_energy > 0.0 and is_zero_approx(md.own_lights().lamp_share()) and md.rays == null
		and md.air
		== null,
		"candlelit, candles burn out of the shot and the lamp is off")
	md.dress(Surroundings.sanitize({}))
	_ok(md.env.ambient_light_color == AMBIENT and md.crack.visible and md.rays == null and md.air == null
		and not md.candles.visible and is_equal_approx(md.env.tonemap_exposure, exposure)
			and is_equal_approx(float(term.get("_light_scale")), 1.0),
		"the control: with none again, the hollow as it was")


## A fade to black is a jump in the story's time: a later fade up with a time turns the cards from a minute before it, never from
## wherever the clock had run to (the control: just before the black it still reads the earlier night's time).
func _clock_skip(st: SubViewport, feed: ShowFeed) -> void:
	var body := ("---\ndesk:\n  phones: [VAN]\n---\n\n<!-- speaker: Control -->\n\n<!-- fade: from-black, 22:40 -->\n\nFirst.\n\n"
		+ "The night goes on and on, and nothing moves out there. ".repeat(12) + "\n\nSit on his lot until I tell you.\n\n"
		+ "<!-- fade: to-black -->\n\n<!-- hesitation: 1.5 -->\n\n<!-- fade: from-black, 00:06 -->\n\nThen.\n")
	var md: Desk = Desk.made()
	md.feed = feed
	md.format.mount(st)
	(md.script() as ScriptPart).load_note(body, {"seed": 3})
	(md.script() as ScriptPart).now = 0.0
	md.format.take_words(SteadyVoice.words(ScriptWalk.read(body, {}, {}, "dispatch"), 0.32))
	var up := -1
	var down := -1
	for i in (md.script() as ScriptPart).acts.size():
		var a: Dictionary = (md.script() as ScriptPart).acts[i]
		if String(a["kind"]) == "fade" and not bool(a["to"]):
			up = i
		elif String(a["kind"]) == "fade" and bool(a["to"]):
			down = i
	var turn := (md.script() as ScriptPart).t0[up] + float((md.script() as ScriptPart).acts[up]["secs"]) \
		/ (md.script() as ScriptPart).sp[up]
	var before := String(_clock_at(md, turn - 0.2).get("to", ""))
	var turning: Dictionary = _clock_at(md, turn + _clock_turn() * 0.5)
	var earlier := String(_clock_at(md, (md.script() as ScriptPart).t0[down] - 0.1).get("to", ""))
	_ok(before == "00:05" and String(turning.get("from", "")) == "00:05" and String(turning.get("to", "")) == "00:06"
		and earlier.begins_with("22:4"),
		"after the black the cards come up at 00:05 and turn to 00:06, never from where the clock had run to (%s, %s; the control, before the black, %s)"
		% [before, str(turning), earlier])
	# a live reading, its end not heard yet: the clock's turns are planned only a little past the last word heard, as the plan is
	# made again with every sentence (the control: the whole reading heard, with a long outro, plans its every minute)
	var all_words := SteadyVoice.words(ScriptWalk.read(body, {}, {}, "dispatch"), 0.32)
	md.feed.outro_hold = 1200.0
	(md.spine() as SpinePart).plan_after()
	var whole: Variant = (md.clock() as CountPart).counted.turns((md.clock() as CountPart).sets,
		(md.clock() as CountPart).until).size()
	md.format.take_words(all_words.slice(0, all_words.size() - 2))
	var live: Variant = (md.clock() as CountPart).counted.turns((md.clock() as CountPart).sets,
		(md.clock() as CountPart).until).size()
	md.feed.outro_hold = ShowFeed.OUTRO_DEFAULT
	_ok(live <= 2 + int(float(FormatPart.default_of("count", "ahead")) / 60.0) + 2 and whole > live + 5,
		"live, the clock's turns are planned only a little past the last word heard (%d; the control, the whole reading and a long outro, %d)" % [live, whole])
	md.format.queue_free()


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails.append(what)


## Whether [param k] is one of the small things the desk packs (its layout's `fit` rows).
static func _packed(k: String) -> bool:
	return (Layout.recipe(Desk.RECIPE)["fit"]["rows"] as Dictionary).has(k)

## Each control below is grown only until it has failed once (one desk is enough, and the desks are seeded). No root lies where
## a phone is laid open, on eight desks: the held phones' whole footprint, lids included (control: the strip
## round the bases leaves the lids out). No root goes through the printer's paper or its heap, anywhere along the line its tube is
## drawn on (control: the same roots grown knowing nothing of them go through). No root lying on the desk comes nearer what stands
## there - the chart taped to it too - than it is thick (control: grown knowing nothing of what stands there, into it); each
## reaches a moderate way across the top and goes over the near edge, down clear of the desk's front, or ends on the top. The
## chart lies a hair over the desk's top, never in its plane (control: its make seats its sheet on its own foot). The patch
## panel's cables end in a part of what they plug into or past the desk's edge, go over the roots on the desk (control: laid
## blind) and round what stands on it, through none of it (control: laid straight from socket to port); each plugs into a side of
## the part whose outline its end is in, neither its thing's front nor one the chair sees (controls: the side facing the panel, as
## ports once were, is one of them; the end set just inside that part's front reads as its front); where two cross on the desk one
## lies over the other, never through it, but where they bunch leaving the panel (control: pressed flat onto the desk, they meet).
func _roots_clear() -> void:
	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	var t := ImageTexture.create_from_image(img)
	var tex := {"tape": t, "chart": t, "spine": t, "dial": t, "GOOD": t, "BAD": t}
	var labels := PackedStringArray(["AISLE", "VAN", "COUGH", "LIGHTS"])
	var through := []
	var lid_out := 0
	var paper_through := []
	var paper_blind := 0
	var facing_least := 1.0
	var was_most := -1.0
	var chart_lift := INF
	var chart_seat := 0.0
	var loose_ends := []
	var cable_through := []
	var cable_blind := 0
	var cable_in_things := []
	var straight_in_things := 0
	var in_front := []
	var panel_front := 0
	var plugged_n := 0
	var front_read := 0
	var crossed := []
	var flat_crossed := 0
	var touching := []
	var touching_blind := 0
	var under := []
	var under_based := 0
	var reach_most := 0.0
	var over_edge := 0
	var on_top := 0
	var hang_wrong := []
	for sd in range(1, 9):
		var ds := LaidTop.new(Desk.RECIPE, sd)
		var node := ds.build(labels, tex)
		var held := ds.held_rect()
		var rr := Desk.roots(ds.feet(), ds.clear)
		rr.grow(sd)
		if _in_paper(rr, ds.clear):
			paper_through.append(sd)
		# (each control is grown only until it has shown its failure once: it needs one desk, and the desks are seeded)
		if paper_blind == 0:
			var blind := Desk.roots(ds.feet(), [])
			blind.grow(sd)
			if _in_paper(blind, ds.clear):
				paper_blind += 1
		# the patch panel's cables: each ends in a thing it plugs into or out of sight past the desk's edge, never loose on the
		# desk; draped over the roots lying there, none goes through one (the control: laid knowing nothing of the roots, they do)
		ds.lay_cables(rr.over("top"), rr.off_surfaces())
		for path: Variant in ds.cable_paths:
			var end: Vector3 = (path as PackedVector3Array)[(path as PackedVector3Array).size() - 1]
			var plugged := end.y < DESK_Y - 0.1
			for k: Variant in Desk.cables_rule()["to"]:
				for part: Variant in ds.on.parts.get(k, []):
					plugged = plugged or ((part as Dictionary)["box"] as AABB).grow(0.002).has_point(end)
			if not plugged:
				loose_ends.append(sd)
			var side := _plugged_side(ds, end)
			if not side.is_empty() and _faces_front(ds, side["k"], side["out"], side["mid"]):
				in_front.append("%s, desk %d" % [side["k"], sd])
			# (the control: the same end set just inside the front of the part it plugs into is read as its front)
			if not side.is_empty():
				var fs := _plugged_side(ds, _front_end(ds, side, end))
				plugged_n += 1
				front_read += int(not fs.is_empty() and _faces_front(ds, fs["k"], fs["out"], fs["mid"]))
		# one cable lies on another where they cross, never through it (the control: pressed flat onto the desk, they meet)
		if _cables_cross(ds, ds.cable_paths, false):
			crossed.append(sd)
		flat_crossed += int(_cables_cross(ds, ds.cable_paths, true))
		# (the control: of each thing's part on the desk, the side facing the panel most)
		var panel_at: Vector3 = ds.on.over(ds.on.at_of("patch"))
		for k: Variant in Desk.cables_rule()["to"]:
			var faced := _panel_side(ds, String(k), Vector2(panel_at.x, panel_at.z))
			if not faced.is_empty() and _faces_front(ds, String(k), faced["out"], faced["mid"]):
				panel_front += 1
		# laid round what stands on the desk: no cable lying on it goes through a thing standing there, short of its own port
		# (the control: laid straight from socket to port, as they once were, they do)
		if _cables_in_things(ds, ds.cable_paths, 0.03):
			cable_in_things.append(sd)
		var straight: Array = []
		for path: Variant in ds.cable_paths:
			var pp := path as PackedVector3Array
			var line := Wires.sagging(pp[0], pp[pp.size() - 1], 0.0, DESK_Y
				+ float(Desk.cables_rule()["radius"]), 22)
			for i in line.size():
				if line[i].z >= FAR:
					line[i].y = DESK_Y + float(Desk.cables_rule()["radius"])
			straight.append(line)
		straight_in_things += int(_cables_in_things(ds, straight, 0.03))
		if _cables_through(ds.cable_paths, rr.over("top")):
			cable_through.append(sd)
		ds.lay_cables([])
		cable_blind += int(_cables_through(ds.cable_paths, rr.over("top")))
		# the chart taped flat on the desk lies a hair over its top
		var chart := _foot(ds, "chart")
		if chart.has_area():
			var cf: MeshInstance3D = (ds.rigs["chart"] as PropRig).face("chart")
			var face_y := (_xf_in(cf, node) * cf.get_aabb()).position.y
			chart_lift = minf(chart_lift, face_y - DESK_Y)
			chart_seat = maxf(chart_seat, absf((_xf_in(cf, ds.rigs["chart"].node) * cf.get_aabb()).position.y))
		for path: Dictionary in rr.over("top"):
			var pts: PackedVector3Array = path["points"]
			var rad: PackedFloat32Array = path["radii"]
			for k in range(int(path["from"]), pts.size()):
				if held.grow(-rad[k] * 0.5).has_point(Vector2(pts[k].x, pts[k].z)):
					through.append(sd)
					break
			# past where it goes over the near edge it is off the top: out past the front, and down below it by its end
			var off := int(path.get("off", -1))
			if off >= 0:
				for k in range(off, pts.size()):
					if pts[k].z < NEAR:
						hang_wrong.append(sd)
						break
				if pts[pts.size() - 1].y > DESK_Y - float(_across()["hang"]["down"]["roll"][0]) + 0.01:
					hang_wrong.append(sd)
		# no root lying on the desk comes nearer what stands there, or where a phone is laid open, than it is thick (the control:
		# grown knowing nothing of what stands there, they lie in it)
		var stood: Array = ds.on.footprints(LaidTop.HEADROOM) + [held]
		if _roots_touch(rr, stood):
			touching.append(sd)
		if touching_blind == 0:
			var unseeing := Desk.roots([], ds.clear)
			unseeing.grow(sd)
			touching_blind += int(_roots_touch(unseeing, stood))
		# nothing rests on a root: none lies under a part held lower over it than its own top (the control: grown round each
		# thing's base alone, a body standing out past its base sits on one)
		if _roots_under(ds, rr):
			under.append(sd)
		if under_based == 0:
			var based := Desk.roots(_bases(ds) + [held], ds.clear)
			based.grow(sd)
			under_based += int(_roots_under(ds, based))
		for o: Variant in rr.crossings():
			reach_most = maxf(reach_most, float(o["reach"]))
			over_edge += int(bool(o["leaves"]))
			on_top += int(not bool(o["leaves"]))
		var lid := ds.laid_open(0) * Vector3(0, 0, -0.096 * 1.4)
		var h := ds.on.at_of("held")
		var strip := Rect2(Vector2(minf(h.x, h.x + ds.flip * float((Desk.recipe()["held"] as Dictionary)["step"]) * 2.0) - 0.05,
			h.y - 0.07),
			Vector2(float((Desk.recipe()["held"] as Dictionary)["step"]) * 2.0 + 0.1, 0.16))
		if held.has_point(Vector2(lid.x, lid.z)) and not strip.has_point(Vector2(lid.x, lid.z)):
			lid_out += 1
		# an open phone laid down faces the chair; the control, the turn it once had, faces it far less on the phones' side
		for k in int((Desk.recipe()["held"] as Dictionary)["slots"]):
			var xf := ds.laid_open(k)
			var to := Vector2(EYE.x - xf.origin.x, EYE.z - xf.origin.z).normalized()
			var front := Vector2(xf.basis.z.x, xf.basis.z.z).normalized()
			var was := Basis(Vector3.UP, deg_to_rad((-22.0 + float(k) * 13.0) * ds.flip)) * Vector3.BACK
			facing_least = minf(facing_least, front.dot(to))
			was_most = maxf(was_most, Vector2(was.x, was.z).normalized().dot(to))
		node.free()
	_ok(through.is_empty() and lid_out == 8,
		"no root lies where a phone is laid open, its lid with it (the control: the strip round the bases leaves the lid out on %d of 8; through on %s)" % [lid_out, str(through)])
	_ok(touching.is_empty() and touching_blind > 0,
		"no root lying on the desk comes nearer what stands there - the chart taped to it, where a phone is laid open - than it is thick (%s; the control: grown knowing nothing of what stands there, into it on %d of 8)"
		% [str(touching), touching_blind])
	_ok(under.is_empty() and under_based > 0,
		"nothing on the desk rests on a root lying there (%s; the control: grown round each thing's base alone, under one on %d of 8)"
		% [str(under), under_based])
	_ok(reach_most <= float(_across()["reach"][1]) * float(_across()["reach_over"]) * 1.2 and over_edge > 0 and on_top > 0
		and hang_wrong.is_empty(),
		"a root reaches a moderate way across the top (%.2f m at most), going over the near edge and down clear of the desk's front (%d) or ending on the top (%d) - wrong on %s"
		% [reach_most, over_edge, on_top, str(hang_wrong)])
	_ok(facing_least > 0.98 and was_most < 0.9,
		"an open phone laid on the desk faces the chair (the least %.3f; the control, the turn it once had, at most %.3f)"
			% [facing_least, was_most])
	_ok(paper_through.is_empty() and paper_blind > 0,
		"no root goes through the printer's paper or its heap (the control: grown knowing nothing of them, through on %d desk; with them, on %s)" % [paper_blind, str(paper_through)])
	_ok(loose_ends.is_empty() and cable_through.is_empty() and cable_blind > 0,
		"the patch panel's cables end in a part of what they plug into or past the desk's edge, never loose (%s), and go over the roots on the desk, through none (the control: laid knowing nothing of them, through on %d of 8; laid over them, on %s)"
		% [str(loose_ends), cable_blind, str(cable_through)])
	_ok(crossed.is_empty() and flat_crossed > 0,
		"one cable lies over another where they cross, through none on the desk (%s) - the control: pressed flat onto the desk, they meet on %d of 8"
		% [str(crossed), flat_crossed])
	_ok(in_front.is_empty() and panel_front > 0 and plugged_n > 0 and front_read == plugged_n,
		("each plugs in round the back of what it plugs into, never its front nor a side the chair sees (%s) - the controls: the side facing the panel is one of them %d times; " +
		"each end set just inside its part's front is read as its front, %d of %d")
		% [str(in_front), panel_front, front_read, plugged_n])
	_ok(cable_in_things.is_empty() and straight_in_things > 0,
		"they are laid round what stands on the desk, through none of it (%s) - the control: laid straight from socket to port, through it on %d of 8"
		% [str(cable_in_things), straight_in_things])
	_ok(chart_lift >= float(Layout.recipe(Desk.RECIPE)["fit"]["flat_lift"]) * 0.9 and chart_seat < 0.0002,
		"the chart lies %.2f mm over the desk's top, never in its plane (the control: its make seats its sheet on its own foot, %.2f mm up)"
		% [chart_lift * 1000.0, chart_seat * 1000.0])


## [param n]'s transform in [param top]'s space, walked up its parents: a set built out of any tree.
static func _xf_in(n: Node3D, top: Node3D) -> Transform3D:
	var xf := Transform3D()
	var at: Node = n
	while at != null and at != top:
		if at is Node3D:
			xf = (at as Node3D).transform * xf
		at = at.get_parent()
	return xf


## Whether any of [param paths] (cables) passes through a thing standing on the desk of [param ds] while it lies on the desk's top
## - inside a part's outline from above, between its foot and its top - short of the last [param spare] (m) of its way, where it
## plugs in.
static func _cables_in_things(ds: LaidTop, paths: Array, spare: float) -> bool:
	for path: Variant in paths:
		var pp := path as PackedVector3Array
		var end := pp[pp.size() - 1]
		for i in range(2, pp.size()):
			var p := pp[i]
			if p.z < FAR or p.y > DESK_Y + 0.02 or p.y < DESK_Y or p.distance_to(end) < spare:
				continue
			for k: Variant in ds.on.parts:
				if k == "patch":
					continue
				for part: Variant in ds.on.parts[k]:
					var pd: Dictionary = part
					# (under a part raised on its feet is no way through it)
					if float(pd["lo"]) > DESK_Y + 0.05 or p.y > float(pd["hi"]) or p.y \
						+ float(Desk.cables_rule()["radius"]) \
						< float(pd["lo"]) \
							or (pd["outline"] as PackedVector2Array).size() < 3:
						continue
					if Geo.has_point(pd["outline"], Vector2(p.x, p.z)):
						return true
	return false


## Whether any two of [param paths] (cables) on desk [param ds] come closer on the desk than they are thick - one through the
## other; with [param flat], each pressed flat onto the desk first. Where they leave the patch panel together (within 6 cm of it)
## and past the desk's back edge they bunch, as a bundle does, out of sight.
static func _cables_cross(ds: LaidTop, paths: Array, flat: bool) -> bool:
	var bundle: AABB = (ds.on.parts["patch"][0] as Dictionary)["box"]
	bundle = bundle.grow(0.06)
	var chunks: Array = []                # per cable: [[box, from, to]] of ten links each
	var ways: Array = []
	for path: Variant in paths:
		var pp := (path as PackedVector3Array).duplicate()
		if flat:
			for i in pp.size():
				pp[i].y = DESK_Y + float(Desk.cables_rule()["radius"])
		ways.append(pp)
		var mine: Array = []
		var i := 0
		while i < pp.size() - 1:
			var j := mini(i + 10, pp.size() - 1)
			var box := AABB(pp[i], Vector3.ZERO)
			for k in range(i, j + 1):
				box = box.expand(pp[k])
			if box.end.y >= DESK_Y - 0.01:
				mine.append([box.grow(float(Desk.cables_rule()["radius"])), i, j])
			i = j
		chunks.append(mine)
	var least := 2.0 * float(Desk.cables_rule()["radius"]) - 0.0008
	for a in ways.size():
		for b in range(a + 1, ways.size()):
			for ca: Variant in chunks[a]:
				for cb: Variant in chunks[b]:
					if not (ca[0] as AABB).intersects(cb[0]):
						continue
					var pa: PackedVector3Array = ways[a]
					var pb: PackedVector3Array = ways[b]
					for u in range(int(ca[1]), int(ca[2])):
						for v in range(int(cb[1]), int(cb[2])):
							var st := Rope._closest(pa[u], pa[u + 1], pb[v], pb[v + 1])
							var p := pa[u].lerp(pa[u + 1], st.x)
							if p.y < DESK_Y - 0.005 or p.z < FAR or bundle.has_point(p):
								continue
							if p.distance_to(pb[v].lerp(pb[v + 1], st.y)) < least:
								return true
	return false


## The side of a part a cable ending at [param end] is plugged into on desk [param ds]: `{k, out, mid, hull}` - the thing, the way
## the side of its part nearest the end faces (x, z), the middle of that part's outline and the outline; {} where it ends in none.
## The part is the one whose outline the end is in, the side nearest it of all of them: a part whose box takes in the end but
## whose outline does not (a round scope over its base) is not what it plugs into.
static func _plugged_side(ds: LaidTop, end: Vector3) -> Dictionary:
	var at := Vector2(end.x, end.z)
	var found := {}
	var found_key := Vector2(INF, INF)    # (0 the end is in the outline, else 1; how far the side is)
	for k: Variant in Desk.cables_rule()["to"]:
		for part: Variant in ds.on.parts.get(k, []):
			var pd: Dictionary = part
			if not (pd["box"] as AABB).grow(0.002).has_point(end) or (pd["outline"] as PackedVector2Array).size() < 3:
				continue
			var hull: PackedVector2Array = pd["outline"]
			var mid := Vector2.ZERO
			for q in hull:
				mid += q
			mid /= float(hull.size())
			var best := INF
			var out := Vector2.ZERO
			for i in hull.size():
				var a: Vector2 = hull[i]
				var b: Vector2 = hull[(i + 1) % hull.size()]
				if a.distance_to(b) < 0.001:
					continue
				var d := at.distance_to(Geometry2D.get_closest_point_to_segment(at, a, b))
				if d < best:
					best = d
					out = Vector2(b.y - a.y, a.x - b.x).normalized()
					if out.dot((a + b) * 0.5 - mid) < 0.0:
						out = -out
			var key := Vector2(0.0 if Geo.has_point(hull, at) else 1.0, best)
			if key.x < found_key.x or (key.x == found_key.x and key.y < found_key.y):
				found_key = key
				found = {"k": String(k), "out": out, "mid": mid, "hull": hull}
	return found


## Where a cable plugged in at [param end] would end just inside the front of the part [param side] reads it in ([method
## _plugged_side]) on desk [param ds]: from the part's middle out along the way its thing faces, within a millimeter of its
## outline, at the end's height.
static func _front_end(ds: LaidTop, side: Dictionary, end: Vector3) -> Vector3:
	var rig: PropRig = ds.rigs.get(side["k"])
	if rig == null:
		return end
	var z := rig.node.transform.basis.z
	var front := Vector2(z.x, z.z).normalized()
	var hull: PackedVector2Array = side["hull"]
	var at: Vector2 = side["mid"]
	while Geo.has_point(hull, at + front * 0.001):
		at += front * 0.001
	return Vector3(at.x, end.y, at.y)


## Of thing [param k]'s lowest part on desk [param ds], the side facing [param panel] most: `{out, mid}` ({} for none).
static func _panel_side(ds: LaidTop, k: String, panel: Vector2) -> Dictionary:
	var parts: Array = (ds.on.parts.get(k, []) as Array).filter(func(p: Dictionary) -> bool:
		return float(p["lo"]) >= DESK_Y - 0.02 and (p["outline"] as PackedVector2Array).size() >= 3)
	if parts.is_empty():
		return {}
	parts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["box"] as AABB).get_volume() > (b["box"] as AABB).get_volume())
	var hull: PackedVector2Array = parts[0]["outline"]
	var mid := Vector2.ZERO
	for q in hull:
		mid += q
	mid /= float(hull.size())
	var toward := (panel - mid).normalized()
	var best := -INF
	var out := Vector2.ZERO
	for i in hull.size():
		var a: Vector2 = hull[i]
		var b: Vector2 = hull[(i + 1) % hull.size()]
		if a.distance_to(b) < 0.001:
			continue
		var n := Vector2(b.y - a.y, a.x - b.x).normalized()
		if n.dot((a + b) * 0.5 - mid) < 0.0:
			n = -n
		if n.dot(toward) > best:
			best = n.dot(toward)
			out = n
	return {"out": out, "mid": mid}


## Whether a side facing [param out] (x, z) of thing [param k] on desk [param ds], whose part's middle is [param mid], is its
## front or faces the chair (the dispatch layout's `cables` row, its `port_front`).
static func _faces_front(ds: LaidTop, k: String, out: Vector2, mid: Vector2) -> bool:
	var rig: PropRig = ds.rigs.get(k)
	if rig == null:
		return false
	var z := rig.node.transform.basis.z
	var seen := (Vector2(EYE.x, EYE.z) - mid).normalized()
	var most := float(Desk.cables_rule()["ports"]["front"])
	return out.dot(Vector2(z.x, z.z).normalized()) > most + 0.01 or out.dot(seen) > most + 0.01


## Whether any of [param paths] (cables) passes inside a root of [param lying] on the desk's top - within its radius of its
## middle.
static func _cables_through(paths: Array, lying: Array) -> bool:
	for path: Variant in paths:
		for p in (path as PackedVector3Array):
			if (p as Vector3).z < FAR:
				continue
			for root_path: Variant in lying:
				var pts: PackedVector3Array = (root_path as Dictionary)["points"]
				var rad: PackedFloat32Array = (root_path as Dictionary)["radii"]
				for j in range(int((root_path as Dictionary).get("from", 0)), pts.size()):
					if (p as Vector3).distance_to(pts[j]) < rad[j]:
						return true
	return false


## Thing [param k]'s footprint on the desk of [param ds] (x, z): its parts' boxes, merged; empty where the desk has none.
static func _foot(ds: LaidTop, k: String) -> Rect2:
	var foot := Rect2()
	if not ds.on.at.has(k):
		return foot
	for part: Variant in ds.on.parts.get(k, []):
		var b: AABB = (part as Dictionary)["box"]
		var r := Rect2(b.position.x, b.position.z, b.size.x, b.size.z)
		foot = r if not foot.has_area() else foot.merge(r)
	return foot


## The roots' system that crosses the desk's top, as their row has it.
static func _across() -> Dictionary:
	for sys: Dictionary in (Desk.recipe()["roots"] as Dictionary)["systems"]:
		if String(sys["way"]) == "cross":
			return sys
	return {}


## Whether a root of [param rr] lying on the desk's top comes nearer one of [param stood] (Rect2s in x, z) than it is thick there.
static func _roots_touch(rr: Growth, stood: Array) -> bool:
	for path: Dictionary in rr.over("top"):
		var pts: PackedVector3Array = path["points"]
		var rad: PackedFloat32Array = path["radii"]
		var end := int(path.get("off", -1))
		for k in range(int(path["from"]), pts.size() if end < 0 else end):
			var p := Vector2(pts[k].x, pts[k].z)
			for f: Variant in stood:
				var rect: Rect2 = f
				var away := Vector2(maxf(maxf(rect.position.x - p.x, p.x - rect.end.x), 0.0),
					maxf(maxf(rect.position.y - p.y, p.y - rect.end.y), 0.0))
				if away.length() < rad[k] - 0.001:
					return true
	return false


## Whether a root of [param rr] lying on the desk's top lies under a part of a thing of [param ds] whose underside is below the
## root's own top there: the part would rest on it.
static func _roots_under(ds: LaidTop, rr: Growth) -> bool:
	for path: Dictionary in rr.over("top"):
		var pts: PackedVector3Array = path["points"]
		var rad: PackedFloat32Array = path["radii"]
		var end := int(path.get("off", -1))
		for i in range(int(path["from"]), pts.size() if end < 0 else end):
			for k: Variant in ds.on.bodies:
				for part: Variant in ds.on.parts[k]:
					var b: AABB = (part as Dictionary)["box"]
					if b.position.y > pts[i].y + rad[i] or b.end.y < pts[i].y:
						continue
					if pts[i].x > b.position.x and pts[i].x < b.end.x and pts[i].z > b.position.z and pts[i].z < b.end.z:
						return true
	return false


## Each thing's footprint of [param ds] from its parts standing on the desk's top alone (Rect2s in x, z), none held over it.
static func _bases(ds: LaidTop) -> Array:
	var out: Array = []
	for k: Variant in ds.on.bodies:
		var foot := Rect2()
		for part: Variant in ds.on.parts[k]:
			var b: AABB = (part as Dictionary)["box"]
			if b.position.y <= DESK_Y + 0.02:
				var r := Rect2(b.position.x, b.position.z, b.size.x, b.size.z)
				foot = r if not foot.has_area() else foot.merge(r)
		if foot.has_area():
			out.append(foot)
	return out


## Whether any root of [param rr] (off the desk's top or on it) has a point inside one of [param boxes].
static func _in_paper(rr: Growth, boxes: Array) -> bool:
	for path: Variant in rr.runs:
		# along the line its tube is drawn on (smoothed once, as the mesh is), every centimeter - not only at its points
		var pts: PackedVector3Array = (path as Dictionary)["points"]
		var n := pts.size()
		var drawn := PackedVector3Array()
		for i in n:
			drawn.append(pts[i] if i == 0 or i == n - 1 else (pts[i - 1] + pts[i] * 2.0 + pts[i + 1]) * 0.25)
		for i in n - 1:
			var steps := maxi(1, ceili(drawn[i].distance_to(drawn[i + 1]) / 0.01))
			for k in steps + 1:
				var q := drawn[i].lerp(drawn[i + 1], float(k) / float(steps))
				for b: Variant in boxes:
					if (b as AABB).grow(-0.002).has_point(q):
						return true
	return false


## A show's clock a test sets: its show time is [member t].
class TimedFeed extends ShowFeed:
	var t := 0.0

	func show_time() -> float:
		return t


## How long four of the clock's cards take to turn (data/counts/flip_clock.json).
static func _clock_turn() -> float:
	return Counted.new(Data.read("counts", "flip_clock")).whole()


## The desk's clock at [param t] as its cards say it: `{from, to, u}`, {} before a time is set.
static func _clock_at(md: Desk, t: float) -> Dictionary:
	var part := md.clock() as CountPart
	var now := part.shown_at(t)
	return {"from": part.counted.text(now.from), "to": part.counted.text(now.to), "u": now.u} if now != null else {}


## Where something called to cross the radar by act [param i] at [param called] is at [param t].
static func _crossing(md: Desk, i: int, called: float, t: float) -> Swept.Paint:
	var c := Swept.Crossing.new()
	c.i = i
	c.t = called
	return (md.radar() as SweepPart).swept.crossing_at(c, t)


## The live document of [param md]'s reading taken as a frame takes it.
func _document(md: Desk) -> void:
	md.format._take_document()
	(md.script() as ScriptPart).read_document()
