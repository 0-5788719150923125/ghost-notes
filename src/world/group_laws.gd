extends RefCounted
class_name GroupLaws

## GroupLaws - a law for each member of a group: ordered named terms ([Terms]), worked for every member at every moment of a move
## into tables once ([method baked], on a worker: contract 9), then posed by lookup ([method pose]), so a scrub and an export
## agree.
## A law is data (`data/laws/`, the kind `laws`, its shape [constant SCHEMA]); [method why_not] says why one is refused.
##
## Each member's terms are handed [constant HANDED]: `t` (seconds into the move), `d` (its length), `u` (`t / d`), `i` (the
## member, from 0), `many` (how many), `r1`..`r4` (the move's own draws, 0 to 1, from its seed), `m1`, `m2` (the member's own
## draws, from the seed and `i`), and each number the law `takes` (its default, or what the caller sets, held to its `range`).
## What is read back ([constant READ]): `to` (the slot the member ends in: a whole number, the same at every moment, the members'
## `to`s a reordering of 0 to `many - 1`), `mix` (0 its own rest, 1 slot `to`'s rest), `x`, `y`, `z` (meters, the group's own
## space: x right, y up, z toward the viewer) and `yaw`, `pitch`, `roll` (degrees). A name the law leaves out is 0 (`to`: `i`).
##
## A member's pose is its rest blended toward slot `to`'s rest by `mix`, then moved by `x`, `y`, `z` and turned about its own
## middle by `yaw`, `pitch`, `roll` - all in the group's space, as the rests are handed.
##
## Where no formula of `i` can say the members' order, a law names an `order` ([constant ORDERS]): a pure primitive that works
## the whole group from the move's seed once and hands each member its names (`to` among them) beside [constant HANDED]. An
## order's numbers are its row's `takes`, set by a law that takes a number of the same name.
##
## A law whose terms read `was_NAME` (a term's value a step before, [Terms]; at the first step its `starts` value, else 0) is
## stepped: worked once, a step a frame, every member each step. It may name a `settle` ([constant SETTLES]), worked on all the
## members after each step, whose names (a pile's `lies`, `tip`, `lean`) the next step's terms read. Members times steps times
## terms has a most ([constant STEPPED_MOST]): [method too_long] says how much shorter a move past it must be.
##
## Several laws one after another, in runs with rests between, are a [GroupLaws.Chain], a row of its own ([constant CHAIN]).
##
## Test: tests/world/group_laws_unit.gd.

## A law as data: what it is called and does, the numbers it takes, its terms in order, and the primitives it names.
const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What the move is called."},
	"blurb": {"type": "text", "required": true, "blurb": "What the move does, in a sentence a person reads."},
	"takes": {"type": "map", "blurb": "The numbers whoever uses the law may set, each read by its terms under its name.",
		"of": {"type": "record", "fields": {
			"label": {"type": "text", "required": true, "blurb": "What the number is called on a card."},
			"blurb": {"type": "text", "blurb": "What turning it does."},
			"type": {"type": "key", "required": true, "blurb": "Its type, of data/types.json: how a form draws it."},
			"default": {"type": "number", "required": true, "blurb": "Its value when nobody sets it."},
			"range": {"type": "vec2", "required": true, "blurb": "The least and most it may be set to."}}}},
	"terms": {"type": "list", "required": true,
		"blurb": "The terms, in order: each a name and a formula over the names handed and the terms before it.",
		"of": {"type": "record", "fields": {
			"name": {"type": "key", "required": true, "blurb": "The term's name."},
			"formula": {"type": "text", "required": true, "blurb": "Its formula ([Formula])."}}}},
	"order": {"type": "key", "default": "",
		"blurb": "A primitive that orders the members, where no formula of `i` can say their order (empty for none)."},
	"settle": {"type": "key", "default": "",
		"blurb": "A primitive worked on every member after each step of a stepped law (empty for none)."},
	"starts": {"type": "map", "of": {"type": "number"}, "blurb": "A stepped law's terms' values before its first step."}}}

## The names every member's terms are handed (beside what the law takes).
const HANDED := ["t", "d", "u", "i", "many", "r1", "r2", "r3", "r4", "m1", "m2"]
## What a law worked step by step may be at most: members times steps times terms.
const STEPPED_MOST := 6000000
## The primitives a stepped law may settle its members by, after each step: each a label and blurb, the names it reads of each
## member's terms (one a law leaves out is 0; `layer` left out is the member's own number), the names it hands back, and the
## numbers it takes (each its range and blurb: a law that uses it takes each number under the same name, inside the range;
## one it leaves out is its range's middle, no thing's measure). Each name read or handed is a row `{blurb}`.
const SETTLES := {
	"pile": {"label": "Pile",
		"blurb": "Flat things lying on the floor and on each other ([Pile]): from each member's place `x`, `z` and its `yaw`, \
how high it lies (`lies`, meters, its bottom's middle over the floor) and how it tips along its length and leans across \
its width (`tip`, `lean`, degrees), each laid over the members of a lower `layer`.",
		"reads": {"x": {"blurb": "Its place across (meters)."}, "z": {"blurb": "Its place toward the viewer (meters)."},
			"yaw": {"blurb": "How it is turned about up (degrees)."},
			"layer": {"blurb": "What it lies over: every member of a lower layer (its own number left out)."}},
		"hands": {"lies": {"blurb": "How high its bottom's middle lies over the floor (meters)."},
			"tip": {"blurb": "How it tips along its length (degrees)."},
			"lean": {"blurb": "How it leans across its width (degrees)."}},
		"takes": {"wide": {"range": [0.005, 0.5], "blurb": "How wide each member is (meters)."},
			"long": {"range": [0.005, 0.5], "blurb": "How long each member is (meters)."},
			"thick": {"range": [0.0001, 0.02], "blurb": "How thick each member is (meters)."}}}}
## Settles worked once before a stepped law's first step is recorded, so its first moment reads what lies under it; a test's
## control turns it off.
static var settle_first := true
## The orders a law may name: each a label and blurb, the names it hands every member (each a row `{blurb}`, `whole` where
## the value is one for the whole group) and the numbers it takes (each its range and blurb, as a settle's), worked by
## [method ordered].
const ORDERS := {
	"interleave": {"label": "Interleave",
		"blurb": "The group cut in two near its middle and the halves let go of from their bottoms into one, in clumps, as cards \
stick together: each member's next from either half as likely as the members it still holds, or from the half that just let \
go as often as they stick.",
		"hands": {"to": {"blurb": "The slot it lands in."}, "half": {"blurb": "0 in the lower half, 1 in the upper."},
			"nth": {"blurb": "How many of its clump land before it."},
			"at": {"blurb": "The share of the drop its clump falls at, 0 the first, 1 the last."},
			"cut": {"blurb": "How many the lower half holds.", "whole": true},
			"longest": {"blurb": "The most of a clump that land before its last.", "whole": true}},
		"takes": {"middle": {"range": [0.2, 0.8], "blurb": "Where the cut falls, as a share of the group."},
			"off": {"range": [0.0, 0.3], "blurb": "How far from the middle the cut may fall, as a share."},
			"spread": {"range": [0.0, 2.0],
				"blurb": "How widely the cut is drawn about the middle, times the group's square root."},
			"stick_least": {"range": [0.0, 0.95], "blurb": "The least chance the half that just let go goes on."},
			"stick_most": {"range": [0.0, 0.95], "blurb": "The most chance the half that just let go goes on."},
			"clump_most": {"range": [1.0, 20.0], "blurb": "The most that fall at once while both halves hold some."},
			"beat_least": {"range": [0.1, 4.0], "blurb": "The shortest gap between two clumps, in beats."},
			"beat_most": {"range": [0.1, 4.0], "blurb": "The longest gap between two clumps, in beats."}}}}
## The names read back, in the order of a [GroupLaws.Tracks]' channels (`to` kept apart).
const READ := ["mix", "x", "y", "z", "yaw", "pitch", "roll"]
## Moments a second the tables hold: a law is worked at each.
const RATE := 60.0
## The longest a term's formula may be: [constant Terms.LONGEST].
const TERM_MOST := Terms.LONGEST
## The group sizes and seeds a law's `to` is checked on.
const CHECK_MANY := [2, 7, 52]
const CHECK_SEEDS := [1, 2, 3]

const LINK := {"type": "record", "fields": {
	"weight": {"type": "number", "min": 0.0, "max": 100.0, "required": true, "blurb": "How likely it is chosen."},
	"n": {"type": "pair", "min": 1.0, "max": 64.0, "default": [1, 1], "blurb": "How many one after another."},
	"secs": {"type": "pair", "min": 0.1, "max": 120.0, "required": true, "blurb": "How long each takes."},
	"gap": {"type": "pair", "min": 0.0, "max": 60.0, "default": [0.0, 0.0], "blurb": "Between two of a run (seconds)."},
	"once": {"type": "toggle", "default": false, "blurb": "At most once, and never first."},
	"spreads": {"type": "toggle", "default": false,
		"blurb": "They are laid out over the top and gathered ([constant CHAIN]'s `spread`)."}}}
## A chain of laws as a row: which, how likely and how long each, the rest after a run, how many lie the other way round, and how
## one that lays the whole group out keeps clear of what stands there ([GroupLaws.Chain]).
const CHAIN := {
	"salt": {"type": "text", "default": "mixes", "blurb": "What its numbers are drawn by, with the group's own."},
	"kinds": {"type": "map", "of": LINK, "default": {},
		"blurb": "The laws it is mixed by (data/laws/): none, and the group lies still."},
	"first": {"type": "seconds", "default": 0.15, "blurb": "When the first begins."},
	"rest": {"type": "record", "default": {}, "blurb": "After a run: mostly a few seconds, now and then long.", "fields": {
		"log": {"type": "pair", "min": -10.0, "max": 10.0, "default": [1.1, 0.55], "blurb": "Its logarithm's middle and spread."},
		"within": {"type": "pair", "min": 0.0, "max": 600.0, "default": [1.6, 18.0], "blurb": "Never outside these (seconds)."},
		"lingers": {"type": "fraction", "default": 0.15, "blurb": "How often it is long instead..."},
		"linger": {"type": "seconds", "default": 9.0, "blurb": "...this, at least."}}},
	"turned": {"type": "record", "default": {}, "blurb": "Some lie the other way round.", "fields": {
		"salt": {"type": "text", "default": "turned", "blurb": "What that is drawn by."},
		"share": {"type": "fraction", "default": 0.0, "blurb": "How many."}}},
	"spread": {"type": "record", "default": {}, "blurb": "One that lays them all out.", "fields": {
		"half": {"type": "pair", "min": 0.0, "max": 10.0, "default": [0.29, 0.15],
			"blurb": "Half its width and depth (meters)..."},
		"roomy": {"type": "number", "min": 1.0, "max": 10000.0, "default": 48.0,
			"blurb": "...for this many; more lie wider, about as thick."},
		"wide": {"type": "pair", "min": 0.0, "max": 10.0, "default": [0.08, 0.5],
			"blurb": "The least and most its half width comes to..."},
		"deep": {"type": "pair", "min": 0.0, "max": 10.0, "default": [0.05, 0.3], "blurb": "...and its half depth."},
		"clear": {"type": "meters", "default": 0.01, "blurb": "Kept between a member and what stands there."},
		"least": {"type": "seconds", "default": 9.0, "blurb": "With less room than this, it is not done at all."},
		"over": {"type": "seconds", "default": 0.25, "blurb": "It is done this long before the room ends..."},
		"spare": {"type": "seconds", "default": 2.0, "blurb": "...and this long before it is reckoned to."}}}}
## How far past the last moment asked a chain goes on, and the most links it holds.
const AHEAD := 30.0
const LEAST_AHEAD := 120.0
const LINKS_MOST := 400
## How many times a second what lies near is told where a group laid out is, how far a member is from its slot once it is out of
## it (meters), and how far it has gone back to one when it is in it again ([method Chain.laid_out]).
const LAID_HZ := 20.0
const LAID_OUT := 0.015
const LAID_IN := 0.95
## When a chain's tables are worked ([method Chain.plan]): as they are asked, on a worker of their own, or here.
enum Worked { LAZILY, AHEAD, NOW }


## A law's move worked into tables: for each member, its slot `to`, and for each read-back name a table about [constant RATE] a
## second, evenly over the move (empty for a name the law leaves out: 0 throughout).
class Tracks:
	var many := 0
	var secs := 0.0
	## How many moments each table holds, evenly over the move, the first at its start and the last at its end.
	var frames := 2
	var to := PackedInt32Array()
	## [constant READ]'s names in order, each a table a member ([] for a name the law leaves out).
	var chans: Array[Array] = []


## Why law [param law] is refused ("" where it is not): a term that does not compile, names a term after it, is named as a handed
## name, a function or a constant is, is named twice, or runs past [constant TERM_MOST] characters; more terms than
## [constant Terms.MOST]; an `order` or `settle` this engine does not know; `to`s that are no reordering of the members (worked
## for [constant CHECK_MANY] members and [constant CHECK_SEEDS] seeds, at its start and its end) or that change between them.
static func why_not(law: Dictionary) -> String:
	var order := String(law.get("order", ""))
	if not order.is_empty() and not ORDERS.has(order):
		return "there is no order \"%s\"" % order
	var settle := String(law.get("settle", ""))
	if not settle.is_empty() and not SETTLES.has(settle):
		return "there is nothing to settle by \"%s\"" % settle
	var why := _why_takes(law)
	if not why.is_empty():
		return why
	for term: Variant in law.get("terms", []):
		var text := String((term as Dictionary).get("formula", ""))
		if text.length() > TERM_MOST:
			return "the term \"%s\" runs past %d characters: part of it wants a name of its own" % [
				String((term as Dictionary).get("name", "")), TERM_MOST]
	var made := _compiled(law)
	if not bool(made["ok"]):
		return String(made["error"])
	var code: Array = made["code"]
	var takes := takes_of(law, {})
	for many: int in CHECK_MANY:
		for seed: int in CHECK_SEEDS:
			var first := PackedInt32Array()
			var ord := ordered(order, many, seed, takes)
			for t: float in [0.0, 1.0]:
				var seen := {}
				for i in many:
					var vars := _vars(many, 1.0, seed, i, takes, ord)
					vars["t"] = t
					vars["u"] = t
					Terms.work(code, vars)
					var to := float(vars.get("to", float(i)))
					if absf(to - roundf(to)) > 1e-4 or roundf(to) < 0.0 or roundf(to) >= float(many):
						return "member %d of %d goes to slot %s, which is not one of theirs" % [i, many, str(snappedf(to, 0.001))]
					var slot := int(roundf(to))
					if seen.has(slot):
						return "members %d and %d of %d both go to slot %d" % [int(seen[slot]), i, many, slot]
					seen[slot] = i
					if t == 0.0:
						first.append(slot)
					elif first[i] != slot:
						return "member %d of %d changes its slot during the move (%d, then %d)" % [i, many, first[i], slot]
	return ""


## Why what law [param law] takes is refused ("" where it is not): a number named as a handed name or as a name its order or
## settle hands, or one sharing a name with its order's or settle's own number whose range reaches past that number's.
static func _why_takes(law: Dictionary) -> String:
	var rows: Array[Dictionary] = []
	for of: Dictionary in [ORDERS, SETTLES]:
		var key := String(law.get("order" if of == ORDERS else "settle", ""))
		if of.has(key):
			rows.append(of[key])
	for k: Variant in (law.get("takes", {}) as Dictionary):
		var name := String(k)
		if HANDED.has(name):
			return "it takes \"%s\", a name every member is handed" % name
		for row: Dictionary in rows:
			if (row["hands"] as Dictionary).has(name):
				return "it takes \"%s\", a name %s hands" % [name, String(row["label"])]
			var own: Dictionary = (row["takes"] as Dictionary).get(name, {})
			if own.is_empty():
				continue
			var r: Array = ((law["takes"] as Dictionary)[k] as Dictionary).get("range", [-INF, INF])
			var o: Array = own["range"]
			if float(r[0]) < float(o[0]) or float(r[1]) > float(o[1]):
				return "it takes \"%s\" from %s to %s, past %s's own %s to %s" % [name, str(r[0]), str(r[1]),
					String(row["label"]), str(o[0]), str(o[1])]
	return ""


## Number [param k] of a primitive's [param takes] (its rows), [param given]'s where it sets it, else its range's middle, held
## to its range.
static func _taken(takes: Dictionary, k: String, given: Dictionary) -> float:
	var r: Array = (takes[k] as Dictionary)["range"]
	return clampf(float(given.get(k, (float(r[0]) + float(r[1])) * 0.5)), float(r[0]), float(r[1]))


## [method why_not] of [param law], worked once a process for each law met.
static func _why_kept(law: Dictionary) -> String:
	var key := hash(law)
	_lock.lock()
	var got: Variant = _refused.get(key)
	_lock.unlock()
	if got == null:
		got = why_not(law)
		_lock.lock()
		_refused[key] = got
		_lock.unlock()
	return String(got)


static var _refused := {}
static var _lock := Mutex.new()


## The numbers law [param law] takes, each [param given]'s value where it sets one, else its default, held to its `range`.
static func takes_of(law: Dictionary, given: Dictionary) -> Dictionary:
	return Terms.taken(law.get("takes", {}), given)


## Law [param law]'s move for [param many] members over [param d] seconds from seed [param seed], with the numbers [param takes]
## sets: its tables. A refused law ([method why_not]) gives every member at rest, with an error. Pure: call it on a worker.
static func baked(law: Dictionary, many: int, d: float, seed: int, takes: Dictionary = {}) -> Tracks:
	var out := Tracks.new()
	out.many = many
	out.secs = maxf(d, 0.0)
	out.frames = maxi(int(ceil(out.secs * RATE)) + 1, 2)
	out.to.resize(many)
	for i in many:
		out.to[i] = i
	for _k: String in READ:
		out.chans.append([])
	var why := _why_kept(law)
	if not why.is_empty():
		push_error("GroupLaws: %s: %s" % [String(law.get("label", "a law")), why])
		return out
	if many <= 0:
		return out
	# a member's terms that never read the moment (nor a term that does) are worked once for it, the rest at every moment, each
	# set as a script ([method Terms.fast]) over one row of numbers: the names handed, then every term
	var made := _compiled(law)
	var code: Array = made["code"]
	var named := {}
	var moving := {"t": true, "u": true}
	var once: Array = []
	var each: Array = []
	var k := 0
	for term: Variant in law.get("terms", []):
		var nm := String((term as Dictionary)["name"])
		named[nm] = true
		for read: String in Formula.names_in(String((term as Dictionary)["formula"])):
			if moving.has(read):
				moving[nm] = true
		(each if moving.has(nm) else once).append(code[k])
		k += 1
	var slots: PackedStringArray = made["names"]
	for term: Array in code:
		slots.append(String(term[0]))
	for term: Array in code:
		slots.append("was_" + String(term[0]))
	var given := takes_of(law, takes)
	var ord := ordered(String(law.get("order", "")), many, seed, given)
	if ord.has("to"):
		for i in many:
			out.to[i] = int(ord["to"][i])
	if bool(made["stepped"]) or not String(law.get("settle", "")).is_empty():
		var long := too_long(law, many, d)
		if not long.is_empty():
			push_error("GroupLaws: %s: %s" % [String(law.get("label", "a law")), long])
			return out
		_stepped(law, out, code, slots, given, ord, seed)
		return out
	var once_run := Terms.fast(once, slots)
	var each_run := Terms.fast(each, slots)
	var frames := out.frames
	var chans: Array[int] = []
	var reads := PackedInt32Array()
	for c in READ.size():
		if named.has(READ[c]):
			chans.append(c)
			reads.append(slots.find(READ[c]))
			var none: Array[PackedFloat32Array] = []
			out.chans[c] = none
	var at_t := slots.find("t")
	var at_u := slots.find("u")
	var at_to := slots.find("to") if named.has("to") else -1
	for i in many:
		var vars := _vars(many, out.secs, seed, i, given, ord)
		var row := PackedFloat64Array()
		row.resize(slots.size())
		for j in slots.size():
			row[j] = float(vars.get(slots[j], 0.0))
		row = once_run.call(&"run", row)
		# (a table filled here and put in after: a packed array taken out of an Array is a copy)
		var tables: Array[PackedFloat32Array] = []
		for _c: int in chans:
			var table := PackedFloat32Array()
			table.resize(frames)
			tables.append(table)
		for f in frames:
			var u := float(f) / float(frames - 1)
			row[at_t] = u * out.secs
			row[at_u] = u
			row = each_run.call(&"run", row)
			if f == 0 and at_to >= 0:
				out.to[i] = clampi(int(roundf(row[at_to])), 0, many - 1)
			for c in chans.size():
				tables[c][f] = row[reads[c]]
		for c in chans.size():
			(out.chans[chans[c]] as Array).append(tables[c])
	return out


## The longest law [param law] can be worked step by step for [param many] members (seconds).
static func most_secs(law: Dictionary, many: int) -> float:
	return maxf(float(STEPPED_MOST / maxi(many * (law.get("terms", []) as Array).size(), 1) - 1), 0.0) / RATE


## Why law [param law] worked step by step for [param many] members over [param d] seconds is past [constant STEPPED_MOST], and
## how much shorter it must be; "" where it is not (or the law is not stepped).
static func too_long(law: Dictionary, many: int, d: float) -> String:
	var terms := (law.get("terms", []) as Array).size()
	var steps := maxi(int(ceil(maxf(d, 0.0) * RATE)) + 1, 2)
	if many * steps * terms <= STEPPED_MOST:
		return ""
	var room := most_secs(law, many)
	return "worked step by step it is %d members by %d steps by %d terms, past %d: it must be %.1f s shorter (%.1f s at most \
for %d members), or have fewer members or terms" % [many, steps, terms, STEPPED_MOST, maxf(d - room, 0.0), room, many]


## A stepped law [param law] ([param code] over [param slots]) worked into [param out]: a step a frame, every member each step,
## each term's last value handed as `was_NAME` (its `starts` value before the first), then its `settle` worked on them all. The
## terms that read nothing of a member ([method _group_terms]: the hands' places, the move's own phases) are worked once a step
## and handed to every member.
static func _stepped(law: Dictionary, out: Tracks, code: Array, slots: PackedStringArray, given: Dictionary, ord: Dictionary,
		seed: int) -> void:
	var many := out.many
	var frames := out.frames
	var run := Terms.fast(code, slots)
	var group := _group_terms(law, code)
	var group_code: Array = []
	var member_code: Array = []
	var shared := PackedInt32Array()
	for term: Array in code:
		if group.has(String(term[0])):
			group_code.append(term)
			shared.append(slots.find(String(term[0])))
			shared.append(slots.find("was_" + String(term[0])))
		else:
			member_code.append(term)
	var group_run := Terms.fast(group_code, slots, true)
	var member_run := Terms.fast(member_code, slots, true)
	var was := PackedInt32Array()
	var of := PackedInt32Array()
	for term: Array in code:
		was.append(slots.find("was_" + String(term[0])))
		of.append(slots.find(String(term[0])))
	var starts: Dictionary = law.get("starts", {})
	var rows: Array[PackedFloat64Array] = []
	for i in many:
		var vars := _vars(many, out.secs, seed, i, given, ord)
		for k: Variant in starts:
			vars[k] = float(starts[k])
		var row := PackedFloat64Array()
		row.resize(slots.size())
		for j in slots.size():
			row[j] = float(vars.get(slots[j], 0.0))
		rows.append(row)
	var chans: Array[int] = []
	var reads := PackedInt32Array()
	for c in READ.size():
		var at := slots.find(READ[c])
		if at >= slots.size() - code.size() * 2 and at < slots.size() - code.size():
			chans.append(c)
			reads.append(at)
	# (every table in one array, written in place: a packed array taken out of an Array to be written is a copy)
	var rec := PackedFloat32Array()
	rec.resize(chans.size() * many * frames)
	var at_t := slots.find("t")
	var at_u := slots.find("u")
	var at_to := slots.find("to")
	var named_to := at_to >= slots.size() - code.size() * 2
	var settle := String(law.get("settle", ""))
	if not settle.is_empty() and settle_first:
		rows = _settled_first(settle, rows, run, was, of, at_t, at_u, slots, given)
	# (a step's moment is its count times one step's length, so two moves a whole number of steps long step through the same
	# moments to the bit: a stepped law carries a moment's last bit into everything after it)
	var each := out.secs / float(frames - 1)
	for f in frames:
		var u := float(f) / float(frames - 1)
		var first := rows[0]
		first[at_t] = float(f) * each
		first[at_u] = u
		first = group_run.call(&"run", first)
		for i in many:
			var row := first if i == 0 else rows[i]
			if i > 0:
				for k in shared:
					row[k] = first[k]
				row[at_t] = first[at_t]
				row[at_u] = u
			row = member_run.call(&"run", row)
			rows[i] = row
			if f == 0 and named_to:
				out.to[i] = clampi(int(roundf(row[at_to])), 0, many - 1)
			for c in chans.size():
				rec[(c * many + i) * frames + f] = row[reads[c]]
		if not settle.is_empty():
			_settled(settle, rows, slots, given)
	for c in chans.size():
		var none: Array[PackedFloat32Array] = []
		out.chans[chans[c]] = none
		for i in many:
			var from := (c * many + i) * frames
			(out.chans[chans[c]] as Array).append(rec.slice(from, from + frames))


## The names of law [param law]'s terms ([param code]) that read nothing of a member: neither `i`, `m1`, `m2`, a name its order
## hands each member or its settle hands, nor a term (or a term's `was_`) that does.
static func _group_terms(law: Dictionary, code: Array) -> Dictionary:
	var own := {"i": true, "m1": true, "m2": true}
	var order: Dictionary = (ORDERS.get(String(law.get("order", "")), {"hands": {}}) as Dictionary)["hands"]
	for k: Variant in order:
		if not bool((order[k] as Dictionary).get("whole", false)):
			own[String(k)] = true
	for k: Variant in (SETTLES.get(String(law.get("settle", "")), {"hands": {}}) as Dictionary)["hands"]:
		own[String(k)] = true
	var grew := true
	while grew:
		grew = false
		for term: Array in code:
			var nm := String(term[0])
			if own.has(nm):
				continue
			for step: Array in term[1]:
				if int(step[0]) != Formula.VAR:
					continue
				var read := String(step[1])
				if own.has(read) or (read.begins_with("was_") and own.has(read.substr(4))):
					own[nm] = true
					grew = true
					break
	var out := {}
	for term: Array in code:
		if not own.has(String(term[0])):
			out[String(term[0])] = true
	return out


## [param rows] as they stand before a stepped law's first step, with what settle [param key] hands once the terms ([param run])
## have been worked on them a first time: so the first step's terms read what lies under each member, and every later step
## reads the settle of the step before.
static func _settled_first(key: String, rows: Array[PackedFloat64Array], run: Object, was: PackedInt32Array, of: PackedInt32Array,
		at_t: int, at_u: int, slots: PackedStringArray, given: Dictionary) -> Array[PackedFloat64Array]:
	var worked: Array[PackedFloat64Array] = []
	for i in rows.size():
		var row := rows[i].duplicate()
		for k in was.size():
			row[was[k]] = row[of[k]]
		row[at_t] = 0.0
		row[at_u] = 0.0
		worked.append(run.call(&"run", row))
	_settled(key, worked, slots, given)
	var kept: Array[PackedFloat64Array] = []
	for i in rows.size():
		var row := rows[i].duplicate()
		for h: Variant in ((SETTLES[key] as Dictionary)["hands"] as Dictionary):
			var at := slots.find(String(h))
			row[at] = worked[i][at]
		kept.append(row)
	return kept


## Settle [param key] ([constant SETTLES]) worked on every member's [param rows] (over [param slots]), its names written back;
## its numbers [param given]'s where they set them.
static func _settled(key: String, rows: Array[PackedFloat64Array], slots: PackedStringArray, given: Dictionary) -> void:
	var row_of: Dictionary = SETTLES[key]
	var nums: Dictionary = row_of["takes"]
	var many := rows.size()
	match key:
		"pile":
			var places := PackedVector2Array()
			var turns := PackedFloat32Array()
			var sizes := PackedVector2Array()
			var thick := PackedFloat32Array()
			var order := PackedFloat32Array()
			var ax := slots.find("x")
			var az := slots.find("z")
			var ay := slots.find("yaw")
			var al := slots.find("layer")
			var size := Vector2(_taken(nums, "wide", given), _taken(nums, "long", given))
			var th := _taken(nums, "thick", given)
			for i in many:
				var row := rows[i]
				places.append(Vector2(row[ax] if ax >= 0 else 0.0, row[az] if az >= 0 else 0.0))
				turns.append(deg_to_rad(row[ay]) if ay >= 0 else 0.0)
				sizes.append(size)
				thick.append(th)
				order.append(row[al] if al >= 0 else float(i))
			var got := Pile.settled(places, turns, sizes, thick, order)
			var lies: PackedFloat32Array = got["lies"]
			var tip: PackedFloat32Array = got["tip"]
			var lean: PackedFloat32Array = got["lean"]
			var at := PackedInt32Array([slots.find("lies"), slots.find("tip"), slots.find("lean")])
			for i in many:
				var row := rows[i]
				row[at[0]] = lies[i]
				row[at[1]] = tip[i]
				row[at[2]] = lean[i]
				rows[i] = row


## Member [param i]'s pose at [param t] seconds into the move [param tracks] holds, its rests [param rests] (one a slot, in the
## group's space): its rest blended toward slot `to`'s by `mix`, moved by `x`, `y`, `z` and turned about its middle.
static func pose(tracks: Tracks, i: int, t: float, rests: Array[Transform3D]) -> Transform3D:
	var own := rests[i]
	var to := tracks.to[i] if i < tracks.to.size() else i
	var f := clampf(t / tracks.secs, 0.0, 1.0) * float(tracks.frames - 1) if tracks.secs > 0.0 else float(tracks.frames - 1)
	var mix := _at(tracks.chans[0], i, f)
	var xf := own.interpolate_with(rests[to], mix) if mix != 0.0 else own
	xf.origin += Vector3(_at(tracks.chans[1], i, f), _at(tracks.chans[2], i, f), _at(tracks.chans[3], i, f))
	var turn := Vector3(deg_to_rad(_at(tracks.chans[5], i, f)), deg_to_rad(_at(tracks.chans[4], i, f)),
		deg_to_rad(_at(tracks.chans[6], i, f)))
	if turn != Vector3.ZERO:
		xf.basis = Basis.from_euler(turn) * xf.basis
	return xf


## Member [param i]'s value of a channel's tables [param per] at frame [param f] (between two, drawn straight): 0 for a name the
## law leaves out.
static func _at(per: Array, i: int, f: float) -> float:
	if per.is_empty():
		return 0.0
	var table: PackedFloat32Array = per[i]
	var a := mini(int(f), table.size() - 1)
	var b := mini(a + 1, table.size() - 1)
	return lerpf(table[a], table[b], f - float(a))


## Law [param law]'s terms compiled against the names handed and what it takes ([method Terms.compile]).
static func _compiled(law: Dictionary) -> Dictionary:
	var pairs: Array = []
	for term: Variant in law.get("terms", []):
		pairs.append([String((term as Dictionary).get("name", "")), String((term as Dictionary).get("formula", ""))])
	var names := PackedStringArray(HANDED)
	for k: Variant in (law.get("takes", {}) as Dictionary):
		if not names.has(String(k)):
			names.append(String(k))
	for k: Variant in (ORDERS.get(String(law.get("order", "")), {"hands": []}) as Dictionary)["hands"]:
		if not names.has(String(k)):
			names.append(String(k))
	for k: Variant in (SETTLES.get(String(law.get("settle", "")), {"hands": []}) as Dictionary)["hands"]:
		if not names.has(String(k)):
			names.append(String(k))
	var made := Terms.compile(pairs, names)
	made["names"] = names
	return made


## The names handed to member [param i] of [param many] for a move of [param d] seconds from seed [param seed], with [param given]
## (what the law takes) and [param ord] (its order's tables, [method ordered]), before the moment's `t` and `u`.
static func _vars(many: int, d: float, seed: int, i: int, given: Dictionary, ord: Dictionary) -> Dictionary:
	var vars := given.duplicate()
	for k: Variant in ord:
		var v: Variant = ord[k]
		vars[k] = float((v as PackedFloat32Array)[i]) if v is PackedFloat32Array else float(v)
	vars["d"] = d
	vars["i"] = float(i)
	vars["many"] = float(many)
	for k in 4:
		vars["r%d" % (k + 1)] = _draw([seed, "move", k])
	vars["m1"] = _draw([seed, "member", i, 1])
	vars["m2"] = _draw([seed, "member", i, 2])
	return vars


## A draw 0 to 1, the same wherever [param of] is the same.
static func _draw(of: Array) -> float:
	return float(hash(of) & 0xFFFFFF) / 16777216.0


## Order [param key]'s tables for [param many] members from seed [param seed] ([constant ORDERS]): each name it hands, a value a
## member (one value for a `whole` name); its numbers [param given]'s where it sets them, else the row's. {} for no order.
static func ordered(key: String, many: int, seed: int, given: Dictionary = {}) -> Dictionary:
	if not ORDERS.has(key):
		return {}
	var nums: Dictionary = (ORDERS[key] as Dictionary)["takes"]
	var take := func(k: String) -> float: return _taken(nums, k, given)
	match key:
		"interleave":
			return _interleave(many, seed, take)
	return {}


## The interleave of [param many] from [param seed], its numbers by [param take]: `to` (where each member lands), `half` (0 for
## the lower half, 1 the upper), `nth` (how many of its clump land before it), `at` (the share of the drop its clump falls at, 0
## the first, 1 the last), `cut` (how many the lower half holds) and `longest` (the most of a clump that land before its last).
static func _interleave(many: int, seed: int, take: Callable) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, "interleave"])
	var to := PackedFloat32Array()
	var half := PackedFloat32Array()
	var nth := PackedFloat32Array()
	var at := PackedFloat32Array()
	to.resize(many)
	half.resize(many)
	nth.resize(many)
	at.resize(many)
	if many < 2:
		for i in many:
			to[i] = float(i)
		return {"to": to, "half": half, "nth": nth, "at": at, "cut": float(many), "longest": 0.0}
	var middle := float(take.call("middle"))
	var off := float(take.call("off"))
	var lo := maxi(1, ceili(float(many) * (middle - off)))
	var hi := maxi(lo, mini(many - 1, floori(float(many) * (middle + off))))
	var cut := clampi(roundi(float(many) * middle + rng.randfn(0.0, sqrt(float(many)) * float(take.call("spread")))), lo, hi)
	var stick := rng.randf_range(float(take.call("stick_least")), float(take.call("stick_most")))
	var most := int(take.call("clump_most"))
	var next := PackedInt32Array([0, cut])     # the member each half lets go of next, its bottom one
	var side := -1
	var firsts := PackedInt32Array()           # per clump, the place its first member lands in
	var lands := PackedInt32Array()            # per place, how many of its clump landed before it
	lands.resize(many)
	for j in many:
		var held := PackedInt32Array([cut - next[0], many - next[1]])
		var go := 1 if held[0] == 0 else 0
		if held[0] > 0 and held[1] > 0:
			var share := float(held[0]) / float(held[0] + held[1])
			if side < 0:
				go = 0 if rng.randf() < share else 1
			elif j - firsts[firsts.size() - 1] >= most:
				go = 1 - side
			else:
				var mine := share if side == 0 else 1.0 - share
				go = side if rng.randf() < stick + (1.0 - stick) * mine else 1 - side
		if go != side:
			firsts.append(j)
			side = go
		to[next[go]] = float(j)
		half[next[go]] = float(go)
		next[go] += 1
		lands[j] = j - firsts[firsts.size() - 1]
	# each clump a beat after the one before, the beats jittered
	var beats := PackedFloat32Array([0.0])
	for c in range(1, firsts.size()):
		beats.append(beats[c - 1] + rng.randf_range(float(take.call("beat_least")), float(take.call("beat_most"))))
	var last := maxf(beats[beats.size() - 1], 0.0001)
	var share_at := PackedFloat32Array()
	share_at.resize(many)
	var longest := 0
	for c in firsts.size():
		var end := firsts[c + 1] if c + 1 < firsts.size() else many
		for j in range(firsts[c], end):
			share_at[j] = beats[c] / last if firsts.size() > 1 else 0.0
		longest = maxi(longest, end - firsts[c] - 1)
	for i in many:
		var j := int(to[i])
		nth[i] = float(lands[j])
		at[i] = share_at[j]
	return {"to": to, "half": half, "nth": nth, "at": at, "cut": float(cut), "longest": float(longest)}


# --- one law after another ------------------------------------------------------------------------

## One law of a chain at work on the group ([Handled.Move]: `t0` from the chain's start), and the rest after it.
class Link extends Handled.Move:
	var kind := ""
	var pause := 0.0
	var seed := 0
	var tracks: Tracks = null
	var after: Between = null             # the group once it is done...
	var after_room := -1.0                # ...in this room

	func _init(of_kind: String, from: float, secs: float, rest := 0.0, number := 0) -> void:
		kind = of_kind
		t0 = from
		dur = secs
		pause = rest
		seed = number


## The group between two links: which member of its start lies in each slot, and whether it has been turned about an odd number of
## times.
class Between extends RefCounted:
	var src := PackedInt32Array()
	var turn := PackedByteArray()


## A group mixed by one law after another, in runs of a kind at one tempo with a rest after each, as a row says ([constant
## CHAIN]): where each slot's member is ([method pose]) and which way round it lies ([method turns]), in the group's own space,
## moved by [member base].
##
## Pure, from its number and the group: a pose is the same whenever it is asked. The chain ([member links]) is made as far as it
## is asked ([method link_at]), in one order from one seeded stream, and again when what it is reckoned by changes ([method
## plan]).
##
## The members are alike: a link ends with slot i's in some other slot, and the next begins with it in slot i again. A kind that
## `spreads` lays them all out and gathers them: it keeps clear of what stands there ([member stands]), and one with less room
## than its length hurries through its end ([member room], [method _hurried]).
##
## Each link is worked into tables by all it is worked from ([method _from]): a chain made again keeps those of every link that is
## as it was. The worker that makes them ahead writes only into what it captured, and nobody waits for it.
class Chain extends RefCounted:
	var row := {}
	var seed := 0
	## Where each slot lies in the group's own space, the first the lowest; and where the group is.
	var rests: Array[Transform3D] = []
	var base := Vector3.ZERO
	## The numbers every law is handed (its `takes`), and how large a member is as it lies.
	var takes := {}
	var foot := Vector2.ZERO
	## What stands round it, and the point of that the group is laid out about (`() -> [middles: PackedVector2Array, radii:
	## PackedFloat32Array]`).
	var stands := Callable()
	var about := Vector2.ZERO
	var links: Array[Link] = []
	## How long it has from its start (INF: no end yet), and as that is reckoned while the chain is made.
	var room := INF
	var reckoned := INF
	## The law a kind goes by, where it is not its file in data/laws/.
	var laws := {}

	var _rng := RandomNumberGenerator.new()
	var _kept := {}
	var _guard := Mutex.new()
	var _alone := {}                          # "kind|seed|secs|n" -> one asked outside the chain
	var _out_key := ""
	var _out: Array = []
	var _began := PackedByteArray()
	var _began_key := ""
	var _began_of: Array[Link] = []

	func _init(of_row: Dictionary) -> void:
		row = of_row

	func many() -> int:
		return rests.size()

	# --- where each member is ---

	## Slot [param i]'s [param u] seconds into the chain.
	func pose(i: int, u: float) -> Transform3D:
		var m := link_at(u)
		return _based(rests[i]) if m == null else posed(i, u - m.t0, m)

	## Slot [param i]'s [param v] seconds into link [param m].
	func posed(i: int, v: float, m: Link) -> Transform3D:
		return _based(GroupLaws.pose(tracks(m), i, _hurried(v, m), rests))

	func _based(xf: Transform3D) -> Transform3D:
		xf.origin += base
		return xf

	## How long link [param m] goes on in the room there is: all of it, or - one that spreads, the room ending first - until just
	## before that; 0 where that is too little to be one.
	func lasts(m: Link) -> float:
		if not spreads(m.kind):
			return m.dur
		var of: Dictionary = row["spread"]
		var most := minf(m.dur, room - m.t0 - float(of["over"]))
		return most if most >= float(of["least"]) - float(of["over"]) else 0.0

	func spreads(kind: String) -> bool:
		var of: Dictionary = row["kinds"]
		return of.has(kind) and bool(of[kind]["spreads"])

	## Link [param m]'s own time [param v] seconds into it: one with less room than its length plays as it is until the last of
	## it, then goes through what is left in that, eased - one set of tables however much room there is.
	func _hurried(v: float, m: Link) -> float:
		var most := lasts(m)
		if most >= m.dur or most <= 0.0:
			return v
		return minf(v, most) + (m.dur - most) * smoothstep(maxf(most - float(row["spread"]["least"]), 0.0), most, v)

	## The link under way as the chain is stopped [param u] seconds in, null in a rest (one that spreads is over by then).
	func cut_off(u: float) -> Link:
		return null if u == INF or u <= 0.0 else link_at(u - 0.001)

	## One cut off is finished, not undone: slot [param i]'s once share [param f] of the stop after [param u] is gone, on through
	## the rest of link [param m], so much faster, to the slot it was taking its member to. (Eased back to where it began, one
	## carried down into a pile would rise through those above it.)
	func finished(i: int, f: float, u: float, m: Link) -> Transform3D:
		return posed(i, minf(lerpf(u - m.t0, m.dur, smoothstep(0.0, 1.0, clampf(f, 0.0, 1.0))), m.dur), m)

	# --- which way round ---

	# Every member lies its own way round; a link carries it from slot to slot and may turn it about; and the one that comes to
	# the last slot by the end lies as it is asked to - made so at the start, the one chosen back to it.

	## Where each slot goes in [param m], and which the link turns about: `{to, turned}`.
	func goes(m: Link) -> Dictionary:
		var of := tracks(m)
		var turned := PackedByteArray()
		turned.resize(many())
		var yaws: Array = of.chans[READ.find("yaw")]
		for i in yaws.size():
			turned[i] = posmod(roundi((yaws[i] as PackedFloat32Array)[-1] / 180.0), 2)
		return {"to": of.to, "turned": turned}

	## The group at the start of link [param idx], and so in the rest before it: kept on each link.
	func before(idx: int) -> Between:
		var n := mini(idx, links.size())
		var count := many()
		var state := Between.new()
		state.src.resize(count)
		state.turn.resize(count)
		for i in count:
			state.src[i] = i
		var from := 0
		for j in range(n, 0, -1):
			if links[j - 1].after_room == room:
				state = links[j - 1].after
				from = j
				break
		for j in range(from, n):
			var m := links[j]
			if lasts(m) > 0.0:
				var went := goes(m)
				var to: PackedInt32Array = went["to"]
				var turned: PackedByteArray = went["turned"]
				var next := Between.new()
				next.src.resize(count)
				next.turn.resize(count)
				for i in count:
					next.src[to[i]] = state.src[i]
					next.turn[to[i]] = state.turn[i] ^ turned[i]
				state = next
			m.after = state
			m.after_room = room
		return state

	## The first link not over [param u] seconds in: the one under way, or the next.
	func index_at(u: float) -> int:
		link_at(u)
		for i in links.size():
			if links[i].t0 + lasts(links[i]) > u:
				return i
		return links.size()

	## How each lies as the chain begins: the row's share of them turned about, and the one in the last slot by link [param until]
	## lying there turned or not as [param ends] says (1, 0; -1: as it falls).
	func _first_turned(until: int, ends: int) -> PackedByteArray:
		var key := "%d|%d|%s" % [until, ends, room]
		if key == _began_key and is_same(_began_of, links) and _began.size() == many():
			return _began
		var of: Dictionary = row["turned"]
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([seed, String(of["salt"])])
		var out := PackedByteArray()
		out.resize(many())
		for c in out.size():
			out[c] = 1 if rng.randf() < float(of["share"]) else 0
		if ends >= 0 and not out.is_empty():
			var st := before(until)
			var slot := out.size() - 1
			out[st.src[slot]] = ends ^ st.turn[slot]
		_began = out
		_began_key = key
		_began_of = links
		return out

	## The turn each slot's carries at link [param idx], on top of its pose (radians about its own vertical), where the one in the
	## last slot by link [param until] lies as [param ends] says.
	func turns(idx: int, until: int, ends: int) -> PackedFloat32Array:
		var out := PackedFloat32Array()
		out.resize(many())
		var f0 := _first_turned(until, ends)
		var st := before(idx)
		for i in out.size():
			out[i] = PI * float(f0[st.src[i]] ^ st.turn[i])
		return out

	# --- the chain ---

	## Made again from its start, past [param reckons], when it is reckoned to end (INF: never), its tables worked as [param when]
	## says, those of [param also] with them.
	func plan(reckons: float, when := Worked.LAZILY, also: Link = null) -> void:
		_rng.seed = hash([seed, String(row["salt"])])
		links = []
		reckoned = reckons
		if (row["kinds"] as Dictionary).is_empty():
			return
		link_at(maxf(LEAST_AHEAD, reckoned + AHEAD) if reckoned < INF else LEAST_AHEAD)
		var all: Array[Link] = links.duplicate()
		if also != null:
			all.append(also)
		match when:
			Worked.NOW:
				# (made anew: what an earlier one worked is let go)
				_guard.lock()
				_kept = {}
				_guard.unlock()
				for m in all:
					tracks(m)
			Worked.AHEAD:
				_work_ahead(all)

	## Every one of [param of] with no tables yet worked on a worker, in order, each kept as it is done; a frame that needs one
	## sooner works it itself ([method tracks]).
	func _work_ahead(of: Array[Link]) -> void:
		var jobs: Array = []
		var asked := {}
		_guard.lock()
		for m in of:
			var from := _from(m)
			asked[hash(from)] = true
			if not _kept.has(hash(from)):
				jobs.append(from)
		for key: int in _kept.keys():
			if not asked.has(key):
				_kept.erase(key)
		_guard.unlock()
		if jobs.is_empty():
			return
		# (it writes only into what it captured, never into this: the show may go meanwhile)
		var into := _kept
		var guard := _guard
		Workers.release(WorkerThreadPool.add_task(func() -> void:
			for from: Array in jobs:
				guard.lock()
				var had := into.has(hash(from))
				guard.unlock()
				if had:
					continue
				var got := GroupLaws.baked(from[0], from[1], from[2], from[3], from[4])
				guard.lock()
				into[hash(from)] = got
				guard.unlock(), false, "a group's laws"))

	## The link under way at [param u], null in a rest. A run is one kind at one tempo, never the kind of the run before where
	## there is another.
	func link_at(u: float) -> Link:
		var kinds: Dictionary = row["kinds"]
		if kinds.is_empty():
			return null
		while (links.is_empty() or links[-1].t0 + links[-1].dur + links[-1].pause < u) and links.size() <= LINKS_MOST:
			_run_on(kinds)
		for m in links:
			if u >= m.t0 and u < m.t0 + lasts(m):
				return m
		return null

	## One more run laid down after the last. (The draws keep their order: another order is another show.)
	func _run_on(kinds: Dictionary) -> void:
		var t0 := float(row["first"])
		var last := ""
		if not links.is_empty():
			t0 = links[-1].t0 + links[-1].dur + links[-1].pause
			last = links[-1].kind
		var pool: Array[String] = []
		var total := 0.0
		for k: String in kinds:
			var gone: bool = bool(kinds[k]["once"]) and (links.is_empty() or links.any(func(m: Link) -> bool: return m.kind == k))
			if (k == last and kinds.size() > 1) or gone:
				continue
			pool.append(k)
			total += float(kinds[k]["weight"])
		if pool.is_empty():
			pool.append(last if not last.is_empty() else String(kinds.keys()[0]))
			total = float(kinds[pool[0]]["weight"])
		var pick := _rng.randf() * total
		var kind := pool[0]
		for k in pool:
			pick -= float(kinds[k]["weight"])
			if pick <= 0.0:
				kind = k
				break
		var run: Dictionary = kinds[kind]
		var rest: Dictionary = row["rest"]
		var n := _rng.randi_range(int(run["n"][0]), int(run["n"][1]))
		var tempo := _rng.randf_range(float(run["secs"][0]), float(run["secs"][1]))
		for i in n:
			var gap := _rng.randf_range(float(run["gap"][0]), float(run["gap"][1]))
			if i == n - 1:
				gap = clampf(exp(_rng.randfn(float(rest["log"][0]), float(rest["log"][1]))), float(rest["within"][0]),
					float(rest["within"][1]))
				if _rng.randf() < float(rest["lingers"]):
					gap = _rng.randf_range(float(rest["linger"]), float(rest["within"][1]))
			var m := Link.new(kind, t0, tempo * _rng.randf_range(0.95, 1.05), gap, _rng.randi())
			if bool(run["spreads"]):
				m.dur = _spread_secs(kind, t0, m.dur)
			links.append(m)
			t0 += m.dur + gap

	## How long one that spreads, drawn [param secs] long from [param t0], is planned to be: over before the chain is reckoned to
	## end, and no longer than its law can be worked for so many.
	func _spread_secs(kind: String, t0: float, secs: float) -> float:
		var of: Dictionary = row["spread"]
		return minf(clampf(reckoned - t0 - float(of["spare"]), float(of["least"]), secs), GroupLaws.most_secs(law(kind), many()))

	# --- the tables ---

	## Law [param kind] done once for [param secs] with number [param number], outside the chain (its `t0` 0): the last asked is
	## kept.
	func one(kind: String, secs: float, number: int) -> Link:
		var key := "%s|%d|%.3f|%d" % [kind, number, secs, many()]
		if not _alone.has(key):
			_alone.clear()
			_alone[key] = Link.new(kind, 0.0, secs, 0.0, number)
		return _alone[key]

	## Link [param m]'s law worked for the group into tables: one worked before from the same is handed back.
	func tracks(m: Link) -> Tracks:
		if m.tracks == null:
			var from := _from(m)
			var key := hash(from)
			_guard.lock()
			var got: Tracks = _kept.get(key)
			_guard.unlock()
			if got == null:
				got = GroupLaws.baked(from[0], from[1], from[2], from[3], from[4])
				_guard.lock()
				_kept[key] = got
				_guard.unlock()
			m.tracks = got
		return m.tracks

	## All that link [param m]'s tables are worked from, as [method GroupLaws.baked] takes it.
	func _from(m: Link) -> Array:
		var given := takes.duplicate()
		if spreads(m.kind):
			var within := spread_room()
			given.merge({"wide": foot.x, "long": foot.y, "room_x": within.x, "room_z": within.y})
		return [law(m.kind), many(), m.dur, m.seed, given]

	func law(kind: String) -> Dictionary:
		return laws[kind] if laws.has(kind) else Data.read("laws", kind)

	## Half the width and depth one that spreads keeps their middles in, about [member about]: shrunk until nothing standing there
	## comes within reach of one.
	func spread_room() -> Vector2:
		var of: Dictionary = row["spread"]
		var r := Vector2(float(of["half"][0]), float(of["half"][1])) * sqrt(maxf(float(many()) / float(of["roomy"]), 1.0))
		var reach := foot.length() * 0.5 + float(of["clear"])
		var s := 1.0
		var round: Array = stands.call() if stands.is_valid() else [PackedVector2Array(), PackedFloat32Array()]
		var mids: PackedVector2Array = round[0]
		var radii: PackedFloat32Array = round[1]
		for i in mids.size():
			var c := mids[i] - about
			var th := c.angle()
			var edge := r.x * r.y / sqrt(pow(r.y * cos(th), 2.0) + pow(r.x * sin(th), 2.0))
			s = minf(s, maxf(c.length() - radii[i] - reach, 0.0) / edge)
		return Vector2(clampf(r.x * s, float(of["wide"][0]), float(of["wide"][1])), clampf(r.y * s, float(of["deep"][0]),
			float(of["deep"][1])))

	# --- laid out, as what lies there reads them ---

	## Where members are while they lie spread, for what lies there to be moved by: for each such link of a chain begun at [param
	## ts] and stopped at [param te], every 1/[constant LAID_HZ] seconds - `[{t, hz, many, frames, data, rest}]` ([method
	## Drifts.laid]): `data` five floats a member a frame, its middle (x, z, world - [param base_at] says where the group is at a
	## show time), its turn, 1 where it is out of its slot, and how high it lies; `rest` answers, for a frame, how high each one's
	## upper side is and how it slopes. [param base_key] names what [param base_at] depends on: made again only when that or the
	## chain changes.
	func laid_out(ts: float, te: float, base_at: Callable, base_key: String) -> Array:
		if ts >= INF:
			return []
		var those: Array[Link] = []
		var key: Array = [ts, te, base_key]
		for m in links:
			if not spreads(m.kind) or ts + m.t0 >= te or lasts(m) <= 0.0:
				continue
			those.append(m)
			key.append([m.t0, m.seed, lasts(m)])
		if str(key) != _out_key:
			_out_key = str(key)
			_out = those.map(func(m: Link) -> Dictionary: return _laid(m, ts + m.t0, base_at))
		return _out

	func _laid(m: Link, at: float, base_at: Callable) -> Dictionary:
		var of := tracks(m)
		var own_rests := rests
		var thick := float(takes.get("thick", 0.0))
		var under := float(takes.get("lift", 0.0))
		var n := of.many
		var frames := int(ceil(lasts(m) * LAID_HZ)) + 1
		var chan := func(name: String) -> Array: return of.chans[READ.find(name)]
		var mixes: Array = chan.call("mix")
		var xs: Array = chan.call("x")
		var ys: Array = chan.call("y")
		var zs: Array = chan.call("z")
		var yaws: Array = chan.call("yaw")
		# read off the tables member by member, each at its nearest moment
		var rows := PackedInt32Array()
		var bases := PackedVector3Array()
		for f in frames:
			var v := minf(float(f) / LAID_HZ, lasts(m))
			rows.append(clampi(roundi(_hurried(v, m) / of.secs * float(of.frames - 1)), 0, of.frames - 1))
			bases.append(base_at.call(at + v))
		var data := PackedFloat32Array()
		data.resize(frames * n * 5)
		for i in n:
			var mix: PackedFloat32Array = mixes[i]
			var x: PackedFloat32Array = xs[i]
			var y: PackedFloat32Array = ys[i]
			var z: PackedFloat32Array = zs[i]
			var yaw: PackedFloat32Array = yaws[i]
			var own := own_rests[i]
			var to := own_rests[of.to[i]]
			var turned := Vector2(own.basis.get_euler().y, to.basis.get_euler().y)
			var out := false
			for f in frames:
				var k := rows[f]
				var place := own.origin.lerp(to.origin, mix[k])
				var w := (f * n + i) * 5
				out = out or Vector2(x[k], z[k]).length() > LAID_OUT
				data[w] = bases[f].x + place.x + x[k]
				data[w + 1] = bases[f].z + place.z + z[k]
				data[w + 2] = lerp_angle(turned.x, turned.y, mix[k]) + deg_to_rad(yaw[k])
				data[w + 3] = 1.0 if out and mix[k] < LAID_IN else 0.0
				data[w + 4] = place.y + y[k]
		# how high each upper side is, asked as it is needed: most frames are never asked
		var rest := func(f: int) -> PackedFloat32Array:
			var v := float(rows[f]) / float(of.frames - 1) * of.secs
			var heights := PackedFloat32Array()
			heights.resize(n * 3)
			for i in n:
				var xf := GroupLaws.pose(of, i, v, own_rests)
				var up := xf.basis.y
				heights[i * 3] = xf.origin.y + thick * 0.5 - under
				heights[i * 3 + 1] = -up.x / up.y
				heights[i * 3 + 2] = -up.z / up.y
			return heights
		return {"t": at, "hz": LAID_HZ, "many": n, "frames": frames, "data": data, "rest": rest}
