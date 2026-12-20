class_name Crowd

## Crowd - a distribution of voices: dozens of them drawn from a crowd's tiers with an episode's number, each its own - who speaks
## (a reader of the voice, a blend of two, a tone and a pace), where it is heard from (a fixed seat round the listener, how near,
## how loud, how much of a room is round it, and how it moves in and out and to the sides: the Member card's Near and Lean) and
## when it speaks ([Chorus]: how often, in turns of how many lines, through which activation). A whole block's worth of talk:
## most voices far off and quiet, a few near and distinct, and those seldom.
##
## A crowd is a file of `data/draws/` named `crowd_*` ([Draws]): its `gives` are its TIERS, drawn in order, each a voice or a list
## of them (`{"many": [least, most], "of": {...}}`), every field of [constant FIELDS] a value as [Draws] reads one - a roll in a
## sane range, one of several by weight, a formula. A field left out is its default; one out of range is held to it.
##
## AN EPISODE'S OWN CROWD is written with it (the step `crowd`, rules/table/crowd.md): which crowd it is and the lines its people
## say in passing, nothing of any weight - [method told] is what its writer is told of the crowds, [method landed] what is kept of
## the reply.
##
## Use: [method of] a crowd for a number; [method repertoires] shares a corpus's lines out among its voices; [method files] lists
## the crowds there are. Test: tests/audio/crowd_unit.gd.

## The files of `data/draws/` that are crowds begin so.
const PREFIX := "crowd_"
## The most voices one crowd has, and the most lines all of them say between them (each a take kept and heard).
const MOST := 64
const SAID_MOST := 240
## The most lines of a corpus any one voice of a crowd is given ([method shares]).
const MOST_EACH := 24
## How many lines an episode's crowd is written with at least, and the most kept of them.
const LINES_LEAST := 12
const LINES_MOST := 120
## Each field of a voice: its least, its most, what it is where left out, and what it is. `tone` is a tone's name (the Member
## card's), `act` one of [constant Chorus.ACTS]; the rest numbers, and `says` whole.
const FIELDS := {
	"reader": [0.0, 1.0, 0.5, "which of the voice's readers speaks, 0 the first to 1 the last"],
	"second": [0.0, 1.0, 0.5, "which reader is blended into it, 0 the first to 1 the last"],
	"blend": [0.0, 0.7, 0.0, "how much of the second reader is in the voice (0 none: the reader alone)"],
	"breath": [-1.0, 1.0, 0.0, "how breathy the voice is made (a blend's lane): -1 pressed, 1 airy"],
	"pace": [0.6, 1.5, 1.0, "how quickly it speaks, times its tone's own pace"],
	"seat": [-180.0, 180.0, 0.0, "where it is round the listener (degrees: 0 ahead, 90 the right, -90 the left, 180 behind)"],
	"presence": [0.02, 1.0, 0.6,
		"how near it is (the Member card's Presence: 1 right here, low far off - darker before quieter)"],
	"level": [-60.0, 0.0, -20.0, "how loud it is heard (dB)"],
	"near": [0.0, 1.0, 0.0, "how much it comes in close and backs off, a line at a time (the Member card's Near)"],
	"lean": [0.0, 1.0, 0.0, "how much it leans from side to side as it speaks (the Member card's Lean)"],
	"echo": [0.0, 1.0, 0.0, "a repeat off the walls round it (the Member card's Echo)"],
	"room": [0.0, 1.0, 0.2, "the space round it (the Member card's Room): a far voice heard through more of it"],
	"says": [1.0, 24.0, 4.0, "how many of the corpus's lines are its own to say"],
	"every": [1.0, 600.0, 12.0, "seconds between the moments it may begin to speak"],
	"burst": [1.0, 6.0, 1.5, "how many lines it says in a turn, on the whole"],
	"gap": [0.0, 6.0, 0.6, "seconds between the lines of a turn"],
	"sharp": [0.25, 24.0, 4.0, "how sudden its activation is"],
	"thresh": [-1.0, 1.0, 0.0, "how eager it must be to speak: higher speaks less"],
	"mood": [4.0, 1200.0, 60.0, "seconds over which its eagerness swings"],
}


## One voice of a crowd - a member of its distribution - every field held to its range ([constant FIELDS]).
class Member:
	extends RefCounted
	var tier := ""
	var tone := ""
	var act := "steady"
	var reader := 0.5
	var second := 0.5
	var blend := 0.0
	var breath := 0.0
	var pace := 1.0
	var seat := 0.0
	var presence := 0.6
	var level := -20.0
	var near := 0.0
	var lean := 0.0
	var echo := 0.0
	var room := 0.2
	var says := 4
	var every := 12.0
	var burst := 1.5
	var gap := 0.6
	var sharp := 4.0
	var thresh := 0.0
	var mood := 60.0

	## How it speaks, as [method Chorus.turns] reads it.
	func speaks() -> Dictionary:
		return {"act": act, "every": every, "burst": burst, "gap": gap, "sharp": sharp, "thresh": thresh, "mood": mood}

	func to_dict() -> Dictionary:
		var out := {"tier": tier, "tone": tone, "act": act}
		for k: String in FIELDS:
			out[k] = get(k)
		return out


## A voice of tier [param tier] from what was drawn for it ([param d]): each field held to its range, any it does not know said
## in [param notes].
static func voice_of(tier: String, d: Dictionary, notes := PackedStringArray()) -> Member:
	var v := Member.new()
	v.tier = tier
	for k: Variant in d:
		if not FIELDS.has(String(k)) and not String(k) in ["tone", "act"]:
			notes.append("%s: a voice has no field \"%s\" - left out" % [tier, String(k)])
	v.tone = String(d.get("tone", "")) if d.get("tone") is String else ""
	var act := String(d.get("act", "steady")) if d.get("act") is String else "steady"
	if not Chorus.ACTS.has(act):
		notes.append("%s: no activation \"%s\" (%s) - steady" % [tier, act, ", ".join(PackedStringArray(Chorus.ACTS.keys()))])
		act = "steady"
	v.act = act
	for k: String in FIELDS:
		var span: Array = FIELDS[k]
		var x: Variant = d.get(k)
		var n := float(span[2])
		if typeof(x) in [TYPE_INT, TYPE_FLOAT]:
			n = clampf(float(x), float(span[0]), float(span[1]))
		elif x != null:
			notes.append("%s: a voice's %s is no number - %s" % [tier, k, str(n)])
		v.set(k, roundi(n) if k == "says" else n)
	return v


## The voices tiers [param gives] (a crowd file's) draw with [param seed], salted [param salt]: each tier in order, by its own
## generator, so a tier changed moves no other. At most [constant MOST]; what had to change is said in [param notes].
static func voices(gives: Dictionary, salt: String, seed: int, notes := PackedStringArray()) -> Array[Member]:
	var out: Array[Member] = []
	for tier: Variant in gives:
		if String(tier).begins_with("//"):
			continue
		var got: Variant = Draws.drawn(gives[tier], Draws.rng(salt, seed, String(tier)))
		var list: Array = got if got is Array else [got]
		for d: Variant in list:
			if out.size() >= MOST:
				notes.append("more than %d voices - the rest left out" % MOST)
				return out
			if d is Dictionary:
				out.append(voice_of(String(tier), d, notes))
			elif d != null:
				notes.append("%s: a voice was not an object - left out" % String(tier))
	return out


## The voices crowd [param key] (a file of `data/draws/`) draws with [param seed]; none where there is no such crowd.
static func of(key: String, seed: int, notes := PackedStringArray()) -> Array[Member]:
	if not files().has(key):
		var none: Array[Member] = []
		return none
	var row := Data.read("draws", key, Draws.SCHEMA)
	return voices(row["gives"], String(row["salt"]), seed, notes)


## Every crowd there is: its key and its label.
static func files() -> Dictionary:
	var out := {}
	for key: String in Data.keys("draws"):
		if key.begins_with(PREFIX):
			out[key] = String(Data.read("draws", key, Draws.SCHEMA)["label"])
	return out


## Which of a corpus of [param lines] lines each of [param crowd]'s voices says, drawn with [param seed]: each its `says` of them
## (all where it says as many as there are), handed out from shuffled rounds so the lines go round the crowd evenly and every
## line is someone's once there are voices enough. All of them together held to [constant SAID_MOST], each voice's share
## shrunk alike, never below one. A corpus with more lines than its voices' `says` together gives the rest to the voices heard
## most ([method shares]), so a voice near enough to follow says more of them and repeats itself less.
static func repertoires(crowd: Array[Member], lines: int, seed: int) -> Array[PackedInt32Array]:
	var out: Array[PackedInt32Array] = []
	if lines <= 0:
		for v in crowd:
			out.append(PackedInt32Array())
		return out
	var says := shares(crowd, lines)
	var c := 0
	for vi in crowd.size():
		var n := says[vi]
		var mine := PackedInt32Array()
		var r := -1
		var order := PackedInt32Array()
		while mine.size() < n:
			if c / lines != r:
				r = c / lines
				order = Chorus.round_of(lines, hash([seed, "lines"]), r)
			var line := order[c % lines]
			c += 1
			if not mine.has(line):
				mine.append(line)
		out.append(mine)
	return out


## How many lines each of [param crowd]'s voices is given of a corpus of [param lines]: its `says` (all where it says as many as
## there are), every share shrunk alike to hold them all to [constant SAID_MOST], never below one; and where the corpus has lines
## to spare, as many more of them as [constant SAID_MOST] allows handed to its voices by how loud each is (its level as a gain),
## each to at most [constant MOST_EACH] or the corpus's.
static func shares(crowd: Array[Member], lines: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	var want := 0
	for v in crowd:
		want += mini(v.says, lines)
	var scale := minf(1.0, float(SAID_MOST) / float(maxi(want, 1)))
	var total := 0
	for v in crowd:
		out.append(maxi(1, floori(float(mini(v.says, lines)) * scale)))
		total += out[out.size() - 1]
	var spare := mini(SAID_MOST, lines) - total
	if spare <= 0 or crowd.is_empty():
		return out
	var weight := 0.0
	for v in crowd:
		weight += db_to_linear(v.level)
	for i in crowd.size():
		var more := floori(float(spare) * db_to_linear(crowd[i].level) / maxf(weight, 0.000001))
		out[i] = mini(out[i] + more, mini(MOST_EACH, lines))
	return out


## The crowds there are as a writer is told them: a line each, its key, its label and what it is.
static func told() -> String:
	var out := PackedStringArray()
	for key: String in files():
		var row := Data.read("draws", key, Draws.SCHEMA)
		out.append("- `%s` %s: %s" % [key, String(row["label"]), String(row["blurb"])])
	return "\n".join(out)


## An episode's crowd as its writer's [param reply] gives it (`{crowd, lines}`): kept as `{crowd, lines}`, each line
## its words on one line, the empty and the repeated left out, at most [constant LINES_MOST] - or `{error}` (rules/table/crowd.md
## `wrong`) where its crowd is none there is or fewer than [constant LINES_LEAST] lines are left.
static func landed(reply: String) -> Dictionary:
	var got: Variant = WrittenJson.read(reply)
	if not got is Dictionary:
		return {"error": Rules.say("table/crowd.wrong", {"problems": "- the reply is no JSON object"})}
	var d: Dictionary = got
	var wrong := PackedStringArray()
	var crowd := String(d["crowd"]) if d.get("crowd") is String else ""
	if not files().has(crowd):
		wrong.append("- `crowd`: \"%s\" is no crowd (one of %s)" % [crowd, ", ".join(PackedStringArray(files().keys()))])
	var lines := PackedStringArray()
	var space := RegEx.create_from_string("\\s+")
	for x: Variant in d["lines"] if d.get("lines") is Array else []:
		var t := space.sub(String(x), " ", true).strip_edges() if x is String else ""
		if not t.is_empty() and not lines.has(t):
			lines.append(t)
	if lines.size() < LINES_LEAST:
		wrong.append("- `lines`: %d different lines; write at least %d" % [lines.size(), LINES_LEAST])
	if not wrong.is_empty():
		return {"error": Rules.say("table/crowd.wrong", {"problems": "\n".join(wrong)})}
	return {"crowd": crowd, "lines": Array(lines.slice(0, LINES_MOST))}


## Which crowd an episode is heard in: the one picked by hand ([param mix]'s `use`), else the one it wrote ([param kept], the
## step's `{crowd, lines}`), "" for none.
static func heard(kept: Dictionary, mix: Dictionary) -> String:
	var crowds := files()
	for named: String in [str(mix.get("use", "")), str(kept.get("crowd", ""))]:
		if crowds.has(named):
			return named
	return ""


## How crowd [param key] is sampled, as a person is shown it: a part a tier ([Used]), its voices, and what each voice's fields are
## drawn from ([constant FIELDS]). [param drawn] is how many voices each tier came to in the episode shown, where that is known.
static func used(key: String, drawn := {}) -> Array[Used]:
	var out: Array[Used] = []
	if not files().has(key):
		return out
	var gives: Dictionary = Data.read("draws", key, Draws.SCHEMA)["gives"]
	for t: Variant in gives:
		var tier := String(t)
		if tier.begins_with("//"):
			continue
		var said: Dictionary = gives[t] if gives[t] is Dictionary else {}
		var many: Array = said["many"] if said.get("many") is Array else [1, 1]
		var of: Dictionary = said["of"] if said.get("of") is Dictionary else said
		var span := Used.plain(many[0]) if is_equal_approx(float(many[0]), float(many[1])) \
			else "%s to %s" % [Used.plain(many[0]), Used.plain(many[1])]
		var line := "%s voice%s" % [span, "" if span == "1" else "s"]
		if drawn.has(tier):
			line = "%d voice%s drawn, of %s" % [int(drawn[tier]), "" if int(drawn[tier]) == 1 else "s", span]
		var part := Used.new(tier, tier.capitalize(), line, "One tier of the crowd: each of its voices is drawn anew from these.")
		part.say("tone", "Tone", Draws.said(of.get("tone", "")),
			"How each voice speaks: one of these, the likelier the higher its number.")
		part.say("act", "Speaks by", Draws.said(of.get("act", "steady")),
			"What decides when a voice speaks: one of these, the likelier the higher its number.")
		for f: String in FIELDS:
			var row: Array = FIELDS[f]
			var about := String(row[3])
			part.say(f, f.capitalize(), Draws.said(of.get(f, row[2])), about.left(1).to_upper() + about.substr(1) + ".")
		out.append(part)
	return out
