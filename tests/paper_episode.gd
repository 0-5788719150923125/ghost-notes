extends Episode
class_name PaperEpisode

## PaperEpisode - an episode held in memory for a test that asks what a step is told: what each step made ([member made_of]) and
## what the note hands ([member told]), by name; and no folder but the one `dir` hands it. One of neither is as it would be with
## nothing made.
##
## `PaperEpisode.of("table", {"plan": plan}, {"seed": 7}).asked("plan")` is the whole prompt.

var made_of := {}
var told := {}


static func of(pipeline_name: String, made: Dictionary, hands := {}) -> PaperEpisode:
	var ep := PaperEpisode.new()
	ep.pipeline = Pipeline.of(pipeline_name)
	ep.made_of = made
	ep.told = hands
	# (a name its pipeline works out for itself is known outright)
	for n: String in hands:
		if ep.pipeline._reads.has(n) and not JSON.stringify(ep.pipeline._reads[n]).contains('"handed":"%s"' % n):
			ep.known[n] = hands[n]
	ep.seed = int(hands.get("seed", 0))
	ep.dir = String(hands.get("dir", ""))
	return ep


## What the maker of [param step] (a painter, or who looks at a painting) is asked, the show drawn in [param look]: [param known]
## straight to its names, [param hands] handed, and [param made] beside the plan.
static func drawn_in(look: Dictionary, step: String, known := {}, hands := {}, made := {}) -> String:
	var ep := of("table", {"plan": {"look": look}}.merged(made, true),
		{"target": "/x.png", "title": "Show", "brief": "a brief"}.merged(hands, true))
	ep.known.merge(known, true)
	return ep.asked(step)


## ...the painter of [param card], its illustration [param art], the back beside it where [param has_back], and [param chain]
## before it.
static func card_drawn(look: Dictionary, card: Dictionary, art: String, has_back: bool, chain: int, faults: Array = []) -> String:
	return drawn_in(look, "image:card:1",
		{"drawn_k": card, "back_beside": ["back.png"] if has_back else [], "painted_alike": range(chain), "printing": ""},
		{"faults": faults}, {"design:1": {"art": art}})


## ...the painter of the back, [param turned] where it may come up either way, and text printed on it where [param printed].
static func back_drawn(look: Dictionary, turned := true, printed := false) -> String:
	return drawn_in(look, "image:back", {"turned_read": turned, "on_back": printed})


## What the set dresser of set [param seed] of [param plan] is asked, the cloth painted: its tools open, or in one reply ([param
## tools] off); [param known] straight to its names, [param hands] handed.
static func dressed(plan: Dictionary, seed: int, tools := true, known := {}, hands := {}) -> String:
	var ep := of("table", {"plan": plan},
		{"seed": seed, "title": "Show", "tools": DraftTools.of("set", "") if tools else null}.merged(hands, true))
	ep.known.merge({"cloth_seen": 1, "room_seen": 0, "byline": "", "nights": []}.merged(known, true), true)
	return ep.asked("table")


## The thing the set dresser is shown the format by, placed as one with [param tools] places it.
static func set_example(tools := false) -> String:
	return Rules.say("table/set_dresser.thing_example", {"tools": tools})


## The tools [param step] of [param ep] is worked with, as its row opens them in the step's own folder; [param keep] its run goes
## on.
static func tools_of(ep: Episode, step: String, keep := false) -> DraftTools:
	ep.given.merge({"episode": ep, "job": ep.job_dir(step), "keep": keep, "seed": ep.seed}, true)
	return ep.pipeline.told(ep, step, {"set": ep.pipeline.rows[step]["tools"]})["set"]


## The moves of a show planned as [param plan] with [param cards] drawn in it, in order ([Moves]): `[{kind, card, last, say}]`.
static func moves(plan: Dictionary, cards: Array) -> Array:
	return of("table", {"plan": plan, "draw": {"cards": cards}}).fact("moves_now")


## What the designer of [param card], printed in [param look], is asked: [param turned] where one may be read upside down, its
## words where [param text] says ("booklet", "back", "front"), the show's other episodes [param history] and those designed [param
## before] it (`{k, name, art}`).
static func designing(look: Dictionary, card: Dictionary, turned := false, history: Array = [], text := "booklet",
	before: Array = []) -> String:
	var ep := of("table", {"plan": {"look": look, "staging": {"text": text}}, "draw": {"cards": [card]}}, {"nights": history})
	ep.known.merge({"turned_read": turned, "designed_before": before}, true)
	return ep.asked("design:1")


## Whether the first drawn leaps out on its own in show [param seed] planned as [param plan].
static func leaps(seed: int, plan: Dictionary) -> bool:
	return of("table", {"plan": plan}, {"seed": seed}).says("jumps") > 0.0


## What a producer's plan [param raw] lands as (its `error` where it cannot), with [param hands] handed, and [param offers] to
## bring: dealt from [param deck].
static func planned(raw: Dictionary, hands := {}, offers: Array = [], deck: Array = []) -> Dictionary:
	var ep := of("table", {}, {"reply": JSON.stringify(raw), "seed": 1, "deck": deck}.merged(hands, true))
	ep.known.merge({"offers": offers, "diced": {}}, true)
	return ep.fact("plan_landed")


## What [param step] is asked.
func asked(step: String) -> String:
	told["step"] = step
	return pipeline.prompt(self, step)


func has(step: String) -> bool:
	return made_of.has(step)


func kept_value(step: String) -> Variant:
	return made_of.get(step)


func read_json(step: String) -> Variant:
	return DataPath.copy(made_of.get(step))


func read_text(step: String) -> String:
	return String(made_of.get(step, ""))


func handed(named: String) -> Variant:
	return told[named] if told.has(named) else super(named)


## What the reader of passage [param step] ("intro", "close", a card's or a beat's number, "work:K") is asked, by [param plan] and
## what is handed straight to its names: the passages [param said], those [param drawn] and how many there are, whether their
## paintings go with it, the [param history], the deck's [param names], the show's other [param voices], whether it may [param
## remark] on its picture and is read with the others ([param link]), what its painting [param misses], and the [param work] done
## while it is said.
static func passage(title: String, brief: String, plan: Dictionary, step: String, said: Array, drawn: Array, n: int,
	pictured := false,
		history: Array = [], names: Array = [], voices: Array = [], remark := true, link := false, misses: Array = [],
			work: Array = [],
		said_word := Manuscript.SAID_WORD) -> PaperEpisode:
	var ep := of("table", {"plan": plan},
		{"title": title, "brief": brief, "nights": history, "said_word": said_word, "voices": ["Host"] + voices,
		"deck": names.map(func(of_it: Variant) -> Dictionary: return {"name": of_it}), "step": "say:" + step})
	ep.known.merge({"so_far": said, "drawn_now": drawn, "beats": n, "cards_n": n, "pictured": 1 if pictured and remark else 0,
		"pictured_all": drawn if pictured else [], "remark": remark, "link_here": link, "misses": misses, "acts_now": work}, true)
	return ep


## What that passage is asked, and how many words: `[least, most]`.
func prompt_of() -> String:
	return asked(String(told["step"]))


func words() -> Array:
	var k: Variant = StepPlan.k_of(String(told["step"])) if String(told["step"]).get_slice(":", 1) not in ["intro", "close"] \
		else null
	return [int(fact("lo", k)), int(fact("hi", k))]
