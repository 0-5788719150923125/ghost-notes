extends RefCounted
class_name Pipeline

## Pipeline - a show made in steps, as data: a file of `data/pipelines/`, which says what steps there are, when each is there,
## what each is made from and what its maker is told. [Episode] answers its steps and needs by one ([member Episode.pipeline]),
## [ShowProducer] makes them, and the card lists them by their rows ([MadeSteps]). One is written with no code beside it.
##
## `reads` names what its law is worked from. A READ is a map naming where a thing comes from:
##   {"of": step}         what that step made, as it lies on disk (a JSON file's value, else its text)
##   {"made": step}       1 where that step is made
##   {"file": step}       where that file is, for a gatherer that reads it itself; {"painting": step} where its picture is before it is cut
##   {"digest": step}     what that file holds, as a short text that changes with it; "" where it is not made
##   {"handed": name}     what whoever holds the episode hands ([method Episode.handed])
##   {"asks": name, "with": [...]}  a gatherer of [constant ASKS]: a pure function, handed each of `with` - a read, "k" (the one of
##                        an `each` it is asked for) or a plain value
##   {"name": name}       what a name before it stands for; with `in` (a read), what it stands for in that other episode
##   {"every": step}      each of a `:K` step's files that are made, by which one ({"files": step}: their paths, made or not)
##   {"all": {...}, "terms": [...]}  several of these, each by its name, and formulas over them
##   {"says": line, "told": {...}}   a line of rules/, its slots filled
##   {"rows": list, ...}  something of each row of a list (a read; a map's are its `key` and `value`): of those `from` to `most` whose
##                        `where` (a formula) is above 0, its `it` (a read), or the line it `says`, or its `told` as a map
##   {"it": read, "where": ...}  a read, where a formula is above 0
##   {"parts": [...]}     those of these that are something, one list of them all
##   {"row": path}        inside `rows`: what is at that path of its row, or of the one `by` further on (-1, the one before); with `run`, how many
##                        rows on end say the same there, from this one on (1) or up to it (-1)
## and then `field` (a path into it, its parts a "/" apart), `else` (where there is nothing there), `is` (1 where it is that,
## which may be a read; of a list, any of them), `text` (a line of text, whatever it was), `clip` (its first words, that many),
## `join` (a list, or a map's keys, as one text), `word` (the one of that place), `lines` (that in place of its line breaks),
## `trim` (that left off its end), `capital` (begun with one), `small` (in small letters), `whole` (a whole number, of a text
## too), `sum` (a list added up). INSIDE `all`, `says` AND `rows` each read of `told` is a name for those after it, then each of
## `terms`, a formula; both are the line's slots. A row is also told `n` (1 up) and `count`, how many rows there are. A step read
## by a name ending in `K` is that of the same `each`, so a name may say something of one card and not the next; `at` (a read) is
## which one it is of otherwise. As a number: a yes is 1, a list, a map or a text is how many it holds (a text of nothing but
## blanks, 0), nothing is 0.
##
## `terms` are further names, each a [Formula] over the names before it. WHICH STEPS THERE ARE IS ARITHMETIC, never a condition.
##
## `steps` are rows, in the order they are made, keyed by name, `K` the last word of one made once for each of something
## ([StepPlan]). Beside what a person and its record read (its `label`, `blurb`, `by`, `rules`, `again`, `shown`, `local`,
## `resumes`):
##   has      a formula: the step is there where it is above 0
##   each     how many there are of it (a formula), or a name whose list says which
##   beside   the row it goes with: each made right after that row's own, in place of after them all
##   needs the steps it is made from, each a name or {"step", "k", "where", "order"}: of a row with the same `each` its own one,
##            of any other all of them, or those `k` names (a formula over `k`, or a name whose value or list says which); `where`
##            a formula that must be above 0; `order` where it is only waited for, and not made from it; {"first": [...]} the
##            first of them there is. One the episode has not is passed over.
##   makes how it is made, a key of [constant ShowProducer.MAKERS]; told by `who`, `line` and `told`, shown by `shows`, and what
##   is kept of its
##            reply by `lands`
##   ways how else it is made ([method row]): a map of any of these each, the first whose formula `where` is above 0 laid over it
##   file the file it is kept in (`K` which one), and `with_files` what else is kept with it, by name; `first`, what of it is kept
##   as its agent
##            made it while a hand's version stands ([method Episode.first_of])
##   made_of the rows its record says it was made from, where that is more than it waits for; `under`, a fingerprint of the rules
##   it is made by with what its maker alone reads, by name: of an agent, `stands`, what is kept in place of asking it; of a
##   painter, the pictures it
##            paints beside (`refs`) and those drawn for it first (`guides`), what is written in the folder before (`writes`), and
##            the picture that `stands` in place of painting one ([method ShowProducer._make_painted]); `cut`, where it is cut off
##            its ground once painted
##   judges the painting it looks at: kept, or sent back to be painted again at most `rounds` times, its faults kept in the file
##   it `sends` key what a picture is painted from, where that is less than the steps it needs: painted again only where this has
##   changed
##            Of an agent too: what it `installs` first, its `timeout` in seconds, and what is kept as it `gives_up`, out of
##            tries. Of a program of ghost's (`host`): which, and the `spec` it is told. Of one that runs here (`run`): the
##            object. Of any: what it `opens` a run with ([method ShowProducer._opening]), and who it is made `from` where that is
##            not its own maker
##   edits what it says as a person edits it: how it `reads_as`, what is taken `back` of it, its `faults`, what its writer is
##   `told` ([method
##            ShowProducer.edited])
##   then     what is asked once it is made, a read each ([method ShowProducer._then])
##   changed, follows, came_to... how its row on a card shows it and a person changes it ([EpisodeRows], [EpisodesCard]); `card`
##   is how the
##            whole episode is shown there: what is listed and under what, where it is heard, what its agents are given of the
##            brief
## `files` are what is kept beside the steps; `listed` the step an episode is listed by; `checks` what is told of one that is
## wrong.
##
## `told` fills its rules' slots, a read each ([method told]); one named "*" is a map of slots, or a list of them. `context` is
## what every agent is told before its own: the line of `rules/` it is, and its slots.
##
## NOTHING IS TOLD WHAT IT DOES NOT NEED: [method problems] holds every read of a row's `told` and `shows` to the steps it needs,
## directly or through another, so a voice told of a thing before it is drawn fails in the file.
##
## Pure over the episode it is asked of, and worked out as asked: one question reads only the files it names. Any thread.
##
## Test: tests/note/pipeline_unit.gd.

const READ := {"of": {"type": "key", "blurb": "The step whose file it is."},
	"every": {"type": "key", "blurb": "The step whose files they are, all that are made: which one -> its file."},
	"files": {"type": "key", "blurb": "The step whose files' paths they are, made or not: which one -> its path."},
	"all": {"type": "map", "of": {"type": "data"}, "blurb": "Several, each by its name."},
	"says": {"type": "text", "blurb": "The line of rules/ it is."},
	"rows": {"type": "data", "blurb": "The list something is read of each row of."},
	"parts": {"type": "list", "of": {"type": "data"}, "blurb": "Several, those that are something."},
	"row": {"type": "text", "blurb": "Where in its row, a path; none for the whole."},
	"by": {"type": "whole", "default": 0, "blurb": "Of the row this many further on."},
	"run": {"type": "whole", "blurb": "How many rows on end say the same there: from this one on (1), or up to it (-1)."},
	"whole": {"type": "toggle", "blurb": "As a whole number, a text's too."},
	"it": {"type": "data", "blurb": "What is read of each row."},
	"told": {"type": "map", "of": {"type": "data"},
		"blurb": "The line's slots, a read each, every one a name for those after it."},
	"terms": {"type": "list", "of": {"type": "data"}, "blurb": "More of them, each a formula (`name`, `formula`)."},
	"where": {"type": "text", "blurb": "The formula it is there by."},
	"from": {"type": "data", "blurb": "The first row read, 1 up, a number or a read."},
		"most": {"type": "data", "blurb": "The last, a number or a read."},
	"text": {"type": "toggle", "blurb": "As a line of text, a whole number with no point."},
	"clip": {"type": "whole", "blurb": "Its first words, this many."},
	"word": {"type": "whole", "blurb": "Its word of this place, 1 up."},
	"lines": {"type": "text", "blurb": "This in place of each line break."},
	"trim": {"type": "text", "blurb": "Left off its end."}, "capital": {"type": "toggle", "blurb": "Its first letter a capital."},
		"small": {"type": "toggle", "blurb": "All in small letters."},
	"sum": {"type": "toggle", "blurb": "A list, added up."},
		"decimals": {"type": "whole", "blurb": "A number, to this many places."},
	"join": {"type": "text", "blurb": "A list, or a map's keys, as one text, this between them."},
	"made": {"type": "key", "blurb": "The step it is 1 for, once made."},
	"file": {"type": "key", "blurb": "The step whose file's path it is."},
	"painting": {"type": "key", "blurb": "The step whose picture's path it is, before it is cut."},
	"digest": {"type": "key", "blurb": "The step whose file's digest it is."},
	"at": {"type": "data", "blurb": "Which one of a `:K` step, a read; its own `each`'s without."},
	"handed": {"type": "key", "blurb": "What whoever holds the episode hands, by name."},
	"name": {"type": "key", "blurb": "A name before it."},
	"in": {"type": "data", "blurb": "The episode the name is asked of, a read; this one's without."},
	"asks": {"type": "key", "blurb": "A gatherer."},
		"with": {"type": "list", "of": {"type": "data"}, "blurb": "What it is handed."},
	"field": {"type": "text", "blurb": "Where in it, a path."},
		"is": {"type": "data", "blurb": "1 where it is this, or what this reads."},
	"else": {"type": "data", "blurb": "What stands where there is nothing."}}
const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What is made."},
	"blurb": {"type": "text", "required": true, "blurb": "What its steps come to, in a sentence a person reads."},
	"reads": {"type": "map", "default": {}, "of": {"type": "record", "fields": READ}, "blurb": "What its law is worked from."},
	"terms": {"type": "list", "default": [], "blurb": "More names, each a formula over those before it.",
		"of": {"type": "record", "fields": {"name": {"type": "key", "required": true, "blurb": "Its name."},
			"formula": {"type": "text", "required": true, "blurb": "What it is."}}}},
	"context": {"type": "record", "fields": {"says": {"type": "text", "required": true, "blurb": "The line of rules/ it is."},
		"told": {"type": "map", "default": {}, "of": {"type": "data"}, "blurb": "What fills its slots, a read each."},
		"after": {"type": "list", "default": [], "blurb": "What every agent is told after its own.",
			"of": {"type": "record", "fields": {
			"says": {"type": "text", "required": true, "blurb": "The line of rules/ it is."},
			"told": {"type": "map", "default": {}, "of": {"type": "data"}, "blurb": "What fills its slots, a read each."},
			"where": {"type": "text", "blurb": "The formula it is told by."},
			"not": {"type": "text", "blurb": "The step that is not told it."}}}},
		"asked": {"type": "text", "blurb": "The line of rules/ a step asked again with a note is told it by."},
		"of": {"type": "list", "default": [], "of": {"type": "key"},
			"blurb": "The steps it is worked from, which a draft taken up again is held to."}},
		"blurb": "What every agent is told before its own, and after."},
	"listed": {"type": "key", "blurb": "The step an episode is listed by once it is made; the first without."},
	"files": {"type": "map", "default": {}, "blurb": "What is kept beside its steps, by name.",
		"of": {"type": "record", "fields": {
		"file": {"type": "text", "required": true, "blurb": "Its file."},
			"of": {"type": "key", "default": "", "blurb": "The step it is written with."}}}},
	"stands": {"type": "map", "default": {}, "of": {"type": "text"},
		"blurb": "Rules a step was made under, by fingerprint, and the later ones it stands as if made under."},
	"checks": {"type": "list", "default": [], "of": {"type": "key"},
		"blurb": "Names whose words say what is wrong with an episode."},
	"steps": {"type": "map", "required": true, "blurb": "Its steps, in the order they are made.",
		"of": {"type": "record", "fields": {
		"label": {"type": "text", "required": true, "blurb": "What it is called."},
		"file": {"type": "text", "blurb": "The file it is kept in, K which one."},
		"with_files": {"type": "map", "default": {}, "of": {"type": "text"}, "blurb": "What is kept with it, by name: its file."},
		"made_of": {"type": "list", "of": {"type": "key"},
			"blurb": "The rows its record says it was made from, where that is more than it waits for."},
		"under": {"type": "data", "blurb": "A fingerprint of the rules it is made under: made again where they have changed."},
		"first": {"type": "record", "blurb": "What of it is kept as its agent made it while a hand's stands.", "fields": {
			"file": {"type": "text", "required": true, "blurb": "Where."},
			"fields": {"type": "list", "required": true, "of": {"type": "key"}, "blurb": "Which of it."}}},
		"blurb": {"type": "text", "required": true, "blurb": "What it makes."},
		"shown": {"type": "text", "blurb": "What its row on the card is called, where that is not its label."},
		"by": {"type": "text", "blurb": "Who makes it, as its record names them; none where code makes it."},
		"local": {"type": "toggle", "default": false, "blurb": "Made here with no agent."},
		"rules": {"type": "text", "blurb": "The rules/ file its maker is told by."},
		"ways": {"type": "list", "default": [], "of": {"type": "data"},
			"blurb": "How else it is made: a map of its fields laid over it, the first whose `where` (a formula) is above 0."},
		"resumes": {"type": "toggle", "default": false,
			"blurb": "A draft of it goes on from where it stopped, with its `tools`."},
		"again": {"type": "toggle", "default": false, "blurb": "Has a redo of its own."},
		"optional": {"type": "toggle", "default": false, "blurb": "May stay missing once made."},
		"has": {"type": "text", "blurb": "A formula: there where it is above 0."},
		"each": {"type": "text", "blurb": "How many (a formula), or the name whose list says which."},
		"beside": {"type": "key", "blurb": "The row each of it is made right after."},
		"needs": {"type": "list", "default": [], "of": {"type": "data"}, "blurb": "What it is made from."},
		"makes": {"type": "key", "blurb": "How it is made."},
		"tier": {"type": "key", "blurb": "How good a writer it asks for."},
		"who": {"type": "text",
			"blurb": "The line of rules/ its agent is told it is, where that is not the pipeline's `context`."},
		"line": {"type": "data", "default": "prompt",
			"blurb": "The line of its `rules` it is asked by, or the read that says which of any."},
		"told": {"type": "map", "default": {}, "of": {"type": "data"}, "blurb": "What fills its rules' slots, a read each."},
		"adds": {"type": "list", "default": [], "of": {"type": "data"}, "blurb": "What it is told after its line, a read each."},
		"shows": {"type": "list", "default": [], "of": {"type": "data"}, "blurb": "The pictures it looks at."},
		"tools": {"type": "data", "blurb": "The read that makes the tools it works with ([AgentToolset])."},
		"must": {"type": "toggle", "default": false, "blurb": "Never made without them."},
		"lands": {"type": "data",
			"blurb": "The read that is kept of its reply (handed `reply`), or `{error}`: why it is refused."},
		"sees": {"type": "list", "default": [], "of": {"type": "key"},
			"blurb": "Steps it reads as they stand, and is no older for."},
		"knows": {"type": "toggle", "default": false, "blurb": "Told the pipeline's `context` too, after `who` it is."},
		"retries": {"type": "whole", "default": 1, "blurb": "How many more times it is tried once it fails."},
		"remakes": {"type": "list", "default": [], "of": {"type": "key"},
			"blurb": "Steps made again from it at once by what stands in their place."},
		"edits": {"type": "map", "default": {}, "of": {"type": "data"},
			"blurb": "What is asked of it as a person edits it, a read each."},
		"judges": {"type": "key", "blurb": "The painting it looks at, to be kept or sent back."},
		"rounds": {"type": "whole", "default": 2, "blurb": "How many times it may send it back."},
		"sends": {"type": "text",
			"blurb": "The file what was sent back of it is kept in, `K` which one; by its name where it says none."},
		"key": {"type": "data", "blurb": "The read of what it is painted from alone."},
		"then": {"type": "list", "default": [], "of": {"type": "data"}, "blurb": "What is asked once it is made, a read each."},
		"came_to": {"type": "data", "blurb": "The read of what it came to, in a few words on its row."},
		"holds": {"type": "data", "blurb": "The read of what it holds, its row's tip."},
		"comes": {"type": "text", "blurb": "What its row says while an optional one is not made."},
		"changed": {"type": "choice", "options": ["script", "words", "data", "picture"],
			"blurb": "How a person changes it: in the script's window, as words, as data, or with a picture of their own."},
		"rowed": {"type": "data", "blurb": "The read that is true where what it made is changed as rows."},
		"noted": {"type": "data", "blurb": "The read of what is wrong with it, said as it is changed."},
		"brings": {"type": "list", "default": [], "of": {"type": "key"},
			"blurb": "Steps made again with it: made from it and nothing else."},
		"follows": {"type": "list", "default": [], "of": {"type": "key"},
			"blurb": "Steps made again at once from a hand's change of it."},
		"worked_out": {"type": "list", "default": [], "of": {"type": "key"},
			"blurb": "Steps made again at once once its rows are changed."},
		"gathers": {"type": "toggle", "default": false,
			"blurb": "Only put together from others, so nothing of it is lost made again."},
		"replays": {"type": "record", "blurb": "Its row's play: another step made again of it alone.", "fields": {
			"step": {"type": "key", "required": true, "blurb": "Which step."},
			"file": {"type": "text", "required": true, "blurb": "The file it is there by."},
			"says": {"type": "text", "required": true, "blurb": "The line of rules/ that says what it does."},
			"told": {"type": "text", "required": true, "blurb": "What is said as it begins."}}},
		"pictured": {"type": "record", "blurb": "Where its picture stands among the episode's.", "fields": {
			"group": {"type": "text", "required": true, "blurb": "Its group."},
			"named": {"type": "data", "blurb": "The read of its name; its row's without."}}},
		"with": {"type": "map", "default": {}, "of": {"type": "data"}, "blurb": "What its maker alone reads."}}}},
	"card": {"type": "record", "blurb": "How a card shows its episodes.", "fields": {
		"rules": {"type": "text", "required": true, "blurb": "The rules/ file whose jobs say what each row's redo does."},
		"says": {"type": "data", "blurb": "The read of what is said of the brief (handed `brief_written`)."},
		"tip": {"type": "text", "blurb": "The line of rules/ that explains it."},
		"read_from": {"type": "list", "default": [], "of": {"type": "key"},
			"blurb": "The steps whose files say which steps there are."},
		"rows": {"type": "map", "default": {}, "of": {"type": "data"}, "blurb": "Rows beside its steps' own."},
		"lists": {"type": "list", "default": [], "of": {"type": "data"}, "blurb": "What is listed, in order: a step, or its `step`, `row`, `group`, `named` and `where`; or its `steps` once for `each`, with the group's `said`."},
		"calls": {"type": "list", "default": [], "of": {"type": "data"},
			"blurb": "What one of many is called among others: the first `it` whose `where` holds, handed `called`."},
		"pictures": {"type": "list", "default": [], "of": {"type": "key"},
			"blurb": "The rows whose pictures are the episode's own."},
		"passages": {"type": "list", "default": [], "of": {"type": "key"}, "blurb": "The rows that are its beats, in order."},
		"live": {"type": "map", "default": {}, "of": {"type": "data"},
			"blurb": "A step -> the names the playing show follows as it changes."},
		"cameras": {"type": "key", "blurb": "The name of the cameras its set is seen through."},
		"shots": {"type": "key", "blurb": "The name of the world written with the shots it is filmed by ([method Cuts.filmed])."},
		"used": {"type": "list", "default": [], "of": {"type": "data"},
			"blurb": "How an episode was made, as its entry shows it: the reads of its parts ([Used]), in order, handed `crowd_mix` and `own`."},
		"bed": {"type": "record", "blurb": "Where it is heard.",
			"fields": {"step": {"type": "key", "required": true, "blurb": "The step that says."},
			"asks": {"type": "key", "required": true, "blurb": "The gatherer that makes the place of it."},
			"else": {"type": "record", "blurb": "Where it is heard where that step has not been made or makes no place.",
				"fields": {"step": {"type": "key", "required": true, "blurb": "The step that says."},
				"asks": {"type": "key", "required": true, "blurb": "The gatherer that makes the place of it."}}}}},
		"paced": {"type": "record", "blurb": "The numbers it is paced by.",
			"fields": {"step": {"type": "key", "required": true, "blurb": "The step that uses them."},
			"asks": {"type": "key", "required": true, "blurb": "The gatherer of their rows."},
			"keeps": {"type": "key", "required": true, "blurb": "The gatherer that makes one safe."},
			"head": {"type": "data", "required": true, "blurb": "What they are called."}}},
		"set": {"type": "record", "blurb": "The set it is played on, as a person holds it.",
			"fields": {"step": {"type": "key", "required": true, "blurb": "The step that describes it."},
			"called": {"type": "text", "required": true, "blurb": "What it is called, after \"this episode's\"."},
			"places": {"type": "key", "required": true, "blurb": "The named places things stand in on it."},
			"palette": {"type": "data", "blurb": "The read of the colors what is in it may be tinted by."},
			"keeps": {"type": "text", "blurb": "The formula by which an episode keeps its own things on it; always without."},
			"listed": {"type": "text", "blurb": "The formula by which its file says what stands; always without."},
			"paint": {"type": "key", "blurb": "The step that paints its top."},
			"groups": {"type": "list", "default": [], "of": {"type": "data"},
				"blurb": "What `made` and `painted` stand under: each a `key`, `label` and `tip`."},
			"made": {"type": "list", "default": [], "of": {"type": "data"}, "blurb": "Things other steps model for it: a `key`, its `group`, the `steps`, the read of its `rows` (each `name`, `thing` and `materials`) and how it is made `again`."},
			"painted": {"type": "list", "default": [], "of": {"type": "data"}, "blurb": "Pictures painted for it: a `key`, its `group`, the `step`, the reads `named`, `tip` and `line` of one, and how it is made `again`."}}},
		"given": {"type": "map", "default": {}, "of": {"type": "data"},
			"blurb": "What is read of the brief for its agents (handed `brief_written`)."},
		"drawn_with": {"type": "map", "default": {}, "of": {"type": "data"},
			"blurb": "What its set is drawn with beside its `document`."}}}}}

## The gatherers: each a pure static function by its name, [its script, the function]. One names what it gathers, reads only what
## it is handed, and is the only code a step keeps. One with no script is asked of whoever does it here ([Asking], by the second):
## null where nobody does.
const ASKS := {
	"used_plan": ["res://src/world/episode_used.gd", "planned"], "used_crowd": ["res://src/world/episode_used.gd", "crowd"],
	"used_world": ["res://src/world/episode_used.gd", "world"],
	"used_place": ["res://src/world/episode_used.gd", "place"], "used_air": ["res://src/world/episode_used.gd", "air"],
	"format_row": ["res://src/format/format.gd", "row_of"],
	"references_stood": ["res://src/note/references.gd", "stands_on"],
	"crowdless": ["res://src/note/episode_own.gd", "crowdless"],
	"deep": ["res://src/world/built_top.gd", "lies_deep"],
	"has_key": ["res://src/note/pipeline.gd", "has_key"],
	"inked": ["res://src/world/work_ink.gd", "items_of"],
	"palette_of": ["res://src/world/printed_face.gd", "palette_of"],
	"look_of": ["res://src/world/printed_face.gd", "look_of"], "look_by": ["res://src/world/printed_face.gd", "look_by"],
	"noun_of": ["res://src/world/printed_face.gd", "noun_of"], "canvas_told": ["res://src/agent/painted_told.gd", "canvas_told"],
	"picture_told": ["res://src/agent/set_told.gd", "picture_told"],
		"height_landed": ["res://src/world/built_top.gd", "height_landed"],
	"seen_from": ["res://src/world/room_part.gd", "seen_from"], "view_told": ["res://src/agent/set_told.gd", "view_told"],
	"face_bare": ["res://src/world/skins.gd", "face_bare"], "face_told": ["res://src/agent/painted_told.gd", "face_told"],
	"face_landed": ["res://src/world/skins.gd", "face_landed"], "layer_landed": ["res://src/world/skins.gd", "layer_landed"],
	"joined": ["res://src/format/script_edit.gd", "joined"], "taken_back": ["res://src/format/script_edit.gd", "taken_back"],
	"faults_in": ["res://src/format/script_edit.gd", "faults_in"],
	"gathered": ["res://src/world/played_kind.gd", "gathered"], "session": ["res://src/world/played_kind.gd", "session"],
	"read_as": ["res://src/format/script_edit.gd", "read_as"], "line_said": ["res://src/format/script_edit.gd", "line_said"],
	"bank_of": ["res://src/stage/pose_bank.gd", "folder_of"], "poses_wanted": ["res://src/world/pose_maker.gd", "wanted_of"],
	"poses_stand": ["res://src/world/pose_maker.gd", "standing"], "poses_begun": ["res://src/world/pose_maker.gd", "begun"],
	"poses_lacking": ["res://src/world/pose_maker.gd", "lacking"],
	"paint_spec": ["res://src/world/skins.gd", "paint_spec"], "paint_landed": ["res://src/world/skins.gd", "paint_landed"],
	"ink_spec": ["res://src/world/work_ink.gd", "spec_of"], "ink_landed": ["res://src/world/work_ink.gd", "landed"],
	"solver_needs": ["res://src/note/evidence.gd", "needs_of"], "can_run": ["res://src/note/evidence.gd", "can_run"],
	"problem_kept": ["res://src/note/evidence.gd", "problem_kept"], "begun_afresh": ["res://src/note/evidence.gd", "afresh"],
	"runs_kept": ["res://src/note/evidence.gd", "runs_of"], "noted": ["res://src/note/evidence.gd", "noted"],
	"lean_checked": ["res://src/note/evidence.gd", "checked"], "code_ran": ["res://src/note/evidence.gd", "ran"],
	"solve_kept": ["res://src/note/evidence.gd", "landed"], "solve_left": ["res://src/note/evidence.gd", "left"],
	"runs_told": ["res://src/note/evidence.gd", "runs_told"], "series_told": ["res://src/note/evidence.gd", "series_told"],
	"held_in": ["", "held_in"],
	"kit_kept": ["res://src/world/carried_kit.gd", "keep_read"],
		"things_kept": ["res://src/world/thing_library.gd", "keep_table"],
	"in_ink": ["res://src/world/episode_plan.gd", "ink_of"],
	"direction_taken": ["res://src/note/direction.gd", "taken"],
	"story_round": ["res://src/world/played_kind.gd", "story_round"],
	"stage_told": ["res://src/agent/painted_told.gd", "still_staging_told"],
		"stage_guide": ["res://src/world/still_staging.gd", "guide"],
	"pose_ask": ["res://src/agent/painted_told.gd", "cutout_words_ask"],
		"pose_close": ["res://src/world/cutout_words.gd", "close"],
	"pose_same": ["res://src/world/cutout_words.gd", "same"],
	"kit_said": ["res://src/agent/painted_told.gd", "carried_kit_said_of"],
	"reference_of": ["res://src/format/illustrations.gd", "reference_of"],
	"drawn_before": ["res://src/world/sticker_library.gd", "drawn_before"],
		"pose_before": ["res://src/world/sticker_library.gd", "pose_before"],
	"keep_set": ["res://src/world/sticker_library.gd", "keep_night_set"],
		"keep_drawn": ["res://src/world/sticker_library.gd", "keep_drawn"],
	"digest_of": ["res://src/world/sticker_library.gd", "digest_of"],
	"as_written": ["res://src/note/pipeline.gd", "as_written"], "ends": ["res://src/note/pipeline.gd", "ends"],
	"standing": ["res://src/note/pipeline.gd", "standing"],
	"events_before": ["res://src/note/episode.gd", "events_before"],
	"land_in": ["res://src/world/played_kind.gd", "land_in"],
	"filled": ["res://src/note/pipeline.gd", "filled"],
	"shown_in": ["res://src/format/format.gd", "shown_in"], "rules_print": ["res://src/format/format.gd", "rules_print"],
	"model_said": ["res://src/world/assembly_model.gd", "said"],
	"air_said": ["res://src/world/set_surroundings.gd", "air_said"],
		"elements_in": ["res://src/world/set_surroundings.gd", "elements_in"],
	"table_said": ["res://src/world/built_top.gd", "said_of"], "light_said": ["res://src/world/lights.gd", "said_of"],
	"table_spec": ["res://src/world/built_top.gd", "spec_told"], "table_words": ["res://src/world/built_top.gd", "describe"],
	"table_reworked": ["res://src/world/built_top.gd", "reworked"],
	"act_lengths": ["res://src/world/skins.gd", "act_lengths"], "acts_notes": ["res://src/world/motions.gd", "notes_on"],
	"timeline": ["res://src/world/episode_plan.gd", "timeline"],
		"line_faults": ["res://src/world/episode_plan.gd", "line_faults"],
	"chapters": ["res://src/format/marked_script.gd", "chapters_in"],
	"index_of": ["res://src/note/pipeline.gd", "index_of"],
	"trimmed": ["res://src/note/pipeline.gd", "trimmed"],
	"ornaments_listed": ["res://src/world/ornament_library.gd", "listing"],
	"person_in": ["res://src/core/data_path.gd", "named"],
	"played_said": ["res://src/agent/played_told.gd", "played_out_said"],
		"played_acted": ["res://src/world/played_out.gd", "acted"],
	"played_state": ["res://src/world/played_out.gd", "state"], "played_tally": ["res://src/agent/played_told.gd", "tally"],
	"played_heard": ["res://src/agent/played_told.gd", "heard"],
		"played_before": ["res://src/world/played_out.gd", "heard_before"],
	"played_sheet": ["res://src/agent/played_told.gd", "played_out_sheet"],
		"played_cast": ["res://src/agent/played_told.gd", "drawn"],
	"played_script": ["res://src/agent/played_told.gd", "played_out_script"],
		"played_kept": ["res://src/world/played_out.gd", "kept"],
	"spelled": ["res://src/note/pipeline.gd", "spelled"], "agents_answer": ["", "agents_answer"],
	"poses_kept": ["res://src/world/pose_maker.gd", "kit_poses"], "pose_unshown": ["res://src/world/pose_maker.gd", "unshown"],
	"poses_asked_most": ["res://src/world/pose_maker.gd", "asked_most"],
	"deliveries_off": ["res://src/voice/delivery_bank.gd", "set_aside_in"],
		"delivery_explained": ["res://src/agent/acts_told.gd", "explained"],
	"byline": ["res://src/world/episode_plan.gd", "byline"],
	"painted_design": ["res://src/world/skins.gd", "painted_design"],
	"painted_acts": ["res://src/world/skins.gd", "painted_acts"],
	"counted": ["res://src/note/pipeline.gd", "size_of"],
	"once": ["res://src/note/pipeline.gd", "once"], "step_of": ["res://src/note/step_plan.gd", "filled"],
	"acts_done": ["res://src/world/skins.gd", "acts_done"], "deliveries": ["res://src/voice/delivery_bank.gd", "listed"],
	"format_says": ["res://src/format/format.gd", "answer"],
	"shared_out": ["res://src/format/passage_text.gd", "shared_out"],
		"told_before": ["res://src/format/passage_text.gd", "told_before"],
	"other_voices": ["res://src/format/passage_text.gd", "other_voices"],
		"passage_kept": ["res://src/format/passage_text.gd", "landed"],
	"offered": ["res://src/note/pipeline.gd", "offered"], "worded": ["res://src/note/pipeline.gd", "worded"],
	"drawn_by": ["res://src/core/draws.gd", "of"],
	"prints": ["res://src/world/printed_face.gd", "offered"],
	"staged": ["res://src/world/dealt.gd", "staged_in"],
	"sent_back": ["res://src/note/pipeline.gd", "sent_back"],
	"zones_told": ["res://src/world/named_places.gd", "zones_told"],
		"seat_told": ["res://src/world/named_places.gd", "seat_told"],
	"holds_told": ["res://src/world/layout_placer.gd", "holds_told"], "round_told": ["res://src/world/sat_round.gd", "told"],
	"print_size": ["res://src/world/printed_face.gd", "size_told"], "kept_most": ["res://src/world/dealt.gd", "kept_most_of"],
	"air_language": ["res://src/world/effects.gd", "language"], "parts_most": ["res://src/world/props.gd", "parts_most"],
	"beat_seconds": ["res://src/world/episode_plan.gd", "beat_seconds"],
	"as_named": ["res://src/note/pipeline.gd", "as_named"], "keyed": ["res://src/note/pipeline.gd", "keyed"],
		"tallied": ["res://src/note/pipeline.gd", "tallied"],
	"first_word": ["res://src/core/data_path.gd", "first_word"], "not_shouted": ["res://src/core/data_path.gd", "not_shouted"],
	"minutes_in": ["res://src/world/episode_plan.gd", "minutes_in"],
		"minutes_held": ["res://src/world/episode_plan.gd", "minutes_held"],
			"printed_for": ["res://src/world/dealt.gd", "printed_for"],
	"series_of": ["res://src/world/printed_face.gd", "series_of"],
	"made_safe": ["res://src/core/described.gd", "landed"], "json_in": ["res://src/core/written_json.gd", "read"],
	"back_to": ["res://src/note/pipeline.gd", "back_to"],
	"nth": ["res://src/note/pipeline.gd", "nth"], "last": ["res://src/note/pipeline.gd", "last"],
	"some_of": ["res://src/core/draws.gd", "some_of"], "by_chance": ["res://src/core/draws.gd", "by_chance"],
	"look_safe": ["res://src/world/printed_face.gd", "look_safe"],
		"printing_of": ["res://src/world/printed_face.gd", "printing_of"],
	"writes": ["res://src/world/printed_face.gd", "writes"], "mixed_up": ["res://src/world/dealt.gd", "mixed_up"],
	"attached": ["res://src/note/pipeline.gd", "attached"],
	"references_kept": ["res://src/note/references.gd", "landed"],
	"object": ["res://src/note/pipeline.gd", "object"],
	"row_for": ["res://src/note/pipeline.gd", "row_for"], "distinct": ["res://src/note/pipeline.gd", "distinct"],
	"without": ["res://src/note/pipeline.gd", "without"],
	"pages_heard": ["res://src/agent/played_told.gd", "heard_over"],
		"pages_restaged": ["res://src/world/cutout_stills.gd", "restaged"],
	"pages_taken_up": ["res://src/world/cutout_stills.gd", "taken_up"],
		"page_facts": ["res://src/agent/painted_told.gd", "cutout_stills_facts"],
	"page_staged": ["res://src/world/cutout_stills.gd", "staged"],
		"page_unpainted": ["res://src/world/cutout_stills.gd", "unpainted"],
	"page_words": ["res://src/agent/painted_told.gd", "cutout_words_listed"],
		"page_stills": ["res://src/world/cutout_show.gd", "stills_of"],
	"pages_seen": ["res://src/world/cutout_show.gd", "seen"],
	"lacking": ["res://src/core/described.gd", "lacking"], "whole": ["res://src/core/described.gd", "whole"],
	"land_safe": ["res://src/world/played_kind.gd", "land_safe"],
	"land_said": ["res://src/world/played_kind.gd", "land_said"],
	"land_takes": ["res://src/world/played_kind.gd", "land_takes"],
	"land_plan": ["res://src/world/played_kind.gd", "land_plan"],
	"made_before": ["res://src/world/thing_library.gd", "made_before"],
	"rolled": ["res://src/world/roll_notation.gd", "rolled"],
	"things_settled": ["res://src/world/thing_library.gd", "settled"],
	"parts_in": ["res://src/world/thing_library.gd", "parts_in"],
	"library_found": ["res://src/world/thing_library.gd", "search"],
	"thing_views": ["res://src/world/prop_studio.gd", "viewed"],
	"thing_language": ["res://src/world/props.gd", "describe"],
	"substance_names": ["res://src/world/substances.gd", "names"],
	"by_name": ["res://src/note/pipeline.gd", "by_name"],
	"named_in": ["res://src/note/pipeline.gd", "named_in"],
	"skin_named": ["res://src/world/skins.gd", "skin_named"],
	"skin_names": ["res://src/agent/painted_told.gd", "skin_names"],
	"skins_tried": ["res://src/world/skins.gd", "tried"],
	"skin_looked": ["res://src/world/skins.gd", "looked"],
	"skins_handed": ["res://src/world/skins.gd", "handed"],
	"skins_of": ["res://src/world/skins.gd", "skins_of"],
	"skin_said": ["res://src/agent/painted_told.gd", "skins_told"],
	"skin_language": ["res://src/agent/painted_told.gd", "skins_language"],
	"palette_told": ["res://src/agent/painted_told.gd", "palette_told"],
	"skin_kept": ["res://src/world/skins.gd", "designs_kept"],
	"paint_bench": ["res://src/agent/painted_told.gd", "paint_layers_bench"],
		"canvas_brought": ["res://src/world/paint_layers.gd", "brought"],
	"canvas_region": ["res://src/agent/painted_told.gd", "region_told"],
		"canvas_seen": ["res://src/agent/painted_told.gd", "compared"],
	"given_to": ["", "given_to"],
	"draft_tools": ["", "draft_tools"], "looks_of": ["", "looks_of"],
	"can_see": ["res://src/world/prop_studio.gd", "can_see"], "can_stand": ["res://src/world/stood_aside.gd", "can_stand"],
	"set_tried": ["res://src/world/episode_plan.gd", "tried_for"], "tried_look": ["res://src/world/tried_aside.gd", "looked"],
	"acts_safe": ["res://src/world/motions.gd", "safe_told"], "acts_kept": ["res://src/world/motions.gd", "kept"],
	"acts_tried": ["res://src/world/written_work.gd", "tried"], "laws_told": ["res://src/agent/acts_told.gd", "describe_laws"],
	"parts_told": ["res://src/world/set_part.gd", "parts_told"],
	"assembly_told": ["res://src/agent/acts_told.gd", "assembly_language"],
		"burst_names": ["res://src/agent/set_told.gd", "burst_names"],
	"design_layers": ["res://src/world/layered_design.gd", "told"], "layers_put": ["res://src/world/layered_design.gd", "put"],
	"layers_saved": ["res://src/world/layered_design.gd", "kept"],
		"layers_stood": ["res://src/world/layered_design.gd", "stood_told"],
	"layers_waited": ["res://src/world/layered_design.gd", "waited"],
		"layer_repainted": ["res://src/world/layered_design.gd", "repainted"],
	"layer_scenes": ["res://src/world/layered_design.gd", "scenes_in"],
		"cover_told": ["res://src/world/layered_design.gd", "cover_told"],
	"cover_put": ["res://src/world/layered_design.gd", "cover_put"],
		"cover_set": ["res://src/world/layered_design.gd", "cover_set"],
	"cover_least": ["res://src/world/layered_design.gd", "cover_least"],
		"seen_once": ["res://src/world/stood_aside.gd", "seen_once"],
	"set_described": ["res://src/world/set_part.gd", "described"],
	"set_written": ["res://src/world/set_part.gd", "kept"], "with_model": ["res://src/agent/acts_told.gd", "assembly_with_model"],
	"assembly_written": ["res://src/agent/acts_told.gd", "assembly_told"],
		"stock_told": ["res://src/agent/acts_told.gd", "describe_stock"],
	"model_cut": ["res://src/world/work_assembly.gd", "cut_of"],
		"model_cut_told": ["res://src/agent/acts_told.gd", "cut_told"],
	"as_placed": ["res://src/agent/set_told.gd", "as_placed"], "unplaced": ["res://src/world/layout_placer.gd", "unplaced"],
	"numbered": ["res://src/agent/set_told.gd", "numbered"], "placing": ["res://src/world/layout_placer.gd", "placing"],
	"stood_told": ["res://src/agent/set_told.gd", "stood_told"],
		"places_told": ["res://src/agent/set_told.gd", "plan_told"],
	"things_told": ["res://src/agent/set_told.gd", "things_told"],
		"thing_wrong": ["res://src/agent/set_told.gd", "wrong_told"],
	"tally_told": ["res://src/agent/set_told.gd", "tally_told"],
		"materials_wrong": ["res://src/world/props.gd", "materials_wrong"],
	"things_seen": ["res://src/world/prop_studio.gd", "sheet"], "is_color": ["res://src/render/colors.gd", "is_color"],
	"top_told": ["res://src/agent/set_told.gd", "built_top_told"], "top_line": ["res://src/world/built_top.gd", "summary"],
	"light_told": ["res://src/agent/set_told.gd", "lights_told"], "light_line": ["res://src/agent/set_told.gd", "lights_line"],
	"light_moving": ["res://src/agent/set_told.gd", "moving_told"], "light_has": ["res://src/agent/set_told.gd", "has_part"],
	"light_language": ["res://src/agent/set_told.gd", "lights_language"],
		"sound_told": ["res://src/agent/set_told.gd", "soundscape_told"],
	"sound_language": ["res://src/agent/set_told.gd", "soundscape_language"],
		"ride_told": ["res://src/agent/set_told.gd", "rides_told"],
	"ride_language": ["res://src/agent/set_told.gd", "rides_language"],
		"air_told": ["res://src/agent/set_told.gd", "effects_told"],
	"air_line": ["res://src/agent/set_told.gd", "effects_line"], "air_wrong": ["res://src/world/effects.gd", "wrong"],
	"lent": ["res://src/world/thing_library.gd", "lent"], "props_found": ["res://src/world/thing_library.gd", "found"],
	"fixed_names": ["res://src/world/carried_props.gd", "names"],
		"fixed_unplaced": ["res://src/agent/set_told.gd", "unplaced"],
	"fixed_given": ["res://src/world/carried_props.gd", "given"],
		"fixed_has": ["res://src/agent/set_told.gd", "carried_props_holds"],
	"has_row": ["res://src/note/pipeline.gd", "has_row"], "has_one": ["res://src/note/pipeline.gd", "has_one"],
	"spot_told": ["res://src/agent/set_told.gd", "spot_told"], "called": ["res://src/note/pipeline.gd", "called"],
		"among": ["res://src/note/pipeline.gd", "among"],
	"laid_over": ["res://src/note/pipeline.gd", "laid_over"], "field_of": ["res://src/core/front_matter.gd", "field_of"],
	"within": ["res://src/note/pipeline.gd", "within"],
	"slug": ["res://src/core/manuscript.gd", "slug"], "mentions": ["res://src/note/pipeline.gd", "mentions"],
	"model_made": ["res://src/world/assembly_model.gd", "designed"],
		"model_plan": ["res://src/world/assembly_model.gd", "planned"],
	"model_report": ["res://src/world/assembly_model.gd", "report"], "model_upto": ["res://src/world/assembly_model.gd", "upto"],
	"model_most": ["res://src/agent/acts_told.gd", "assembly_model_most"],
		"model_language": ["res://src/agent/acts_told.gd", "assembly_model_language"],
	"model_bounds": ["res://src/world/assembly_model.gd", "bounds"], "model_kept": ["res://src/world/assembly_model.gd", "kept"],
	"model_views": ["res://src/world/assembly_meshes.gd", "views"],
	"sound_listened": ["res://src/world/contact_sounds.gd", "listened"],
	"acting_told": ["res://src/agent/acts_told.gd", "acting_told"], "acted": ["res://src/world/pose_maker.gd", "acted"],
	"kit_told": ["res://src/world/carried_kit.gd", "slots"],
	"kit_known": ["res://src/world/carried_kit.gd", "known"],
	"kit_read": ["res://src/world/carried_kit.gd", "landed"],
	"lined": ["res://src/note/pipeline.gd", "lined"],
	"references_standing": ["res://src/note/references.gd", "standing"],
	"references_text": ["res://src/note/references.gd", "standing_text"],
	"references_told": ["res://src/agent/painted_told.gd", "references_told"],
	"look_pictures": ["res://src/format/illustrations.gd", "shown"],
	"brief_of": ["res://src/world/episode_plan.gd", "brief"],
	"hand_in": ["res://src/world/episode_plan.gd", "hand_of"],
	"listed_in": ["res://src/world/episode_plan.gd", "listed_in"],
	"chosen_from": ["res://src/world/episode_plan.gd", "chosen_from"],
	"carried_in": ["res://src/world/carried_props.gd", "carried_in"],
	"places_kept": ["res://src/world/set_places.gd", "of_episode"],
	"cameras_of": ["res://src/motion/cameras.gd", "of"],
	"set_heard": ["res://src/world/soundscape.gd", "place_of"],
	"distribution_heard": ["res://src/world/sound_field.gd", "place_of"],
	"crowds_told": ["res://src/audio/crowd.gd", "told"],
	"crowd_kept": ["res://src/audio/crowd.gd", "landed"],
	"paced_by": ["res://src/world/work_tune.gd", "rows_for"],
	"paced_as": ["res://src/world/work_tune.gd", "kept"],
	"laid_by_plan": ["res://src/world/skins.gd", "laid_by_plan"],
	"angle_called": ["res://src/world/cutout_words.gd", "angle_label"],
	"pose_called": ["res://src/world/cutout_words.gd", "label"],
	"words_in": ["res://src/note/pipeline.gd", "words_in"],
	"members_told": ["res://src/world/prop_makes.gd", "members_told"],
	"creatures_count": ["res://src/world/creatures.gd", "count"],
	"creatures_told": ["res://src/world/creatures.gd", "told"],
	"creature_values": ["res://src/world/creatures.gd", "told_values"],
	"creatures_kept": ["res://src/world/creatures.gd", "landed"],
	"place_told": ["res://src/world/shared_place.gd", "told"],
	"made_here": ["res://src/world/set_makes.gd", "made_here"],
	"distributions_kept": ["res://src/world/distributed_part.gd", "distributions_kept"],
	"world_drawn": ["res://src/world/seeded_world.gd", "drawn"],
	"place_faults": ["res://src/world/distributed_part.gd", "place_faults"],
	"distribution_language": ["res://src/world/distributed_part.gd", "language"],
}
## The names a step's formulas know beside the pipeline's own: which of its `each` it is, where that is a number.
const K := "k"

static var _held := {}
static var _held_lock := Mutex.new()

var key := ""
## What it makes, as a heading says it.
var label := ""
## Its rows, in the order they are made: step key -> row.
var rows := {}
## What every agent is told before its own: `{says, told}`; {} where nothing is.
var context := {}
var _reads := {}
var _terms := {}                 # name -> its formula
var _of_k := {}                  # the names that say something of one of an `each`
## The step an episode is listed by once it is made: the first row's without.
var listed := ""
## The names of what [method Episode.problems] tells of beside its steps, each a list of words.
var checks: Array = []
## How a card shows its episodes ([EpisodesCard], [EpisodeRows]): {} for a pipeline no card shows.
var card := {}
## A fingerprint of the rules a step is made under -> the later one it stands as if made under.
var stands := {}
var _files := {}                 # a row, or what comes with it or beside the steps -> its file
var _with := {}                  # what comes with a step or beside them -> that step, "" for none
var _looks := {}                 # a name -> the steps it looks into ([method _steps_named])
var _after := {}                 # a row -> the rows that go beside it


## Pipeline [param name] (`data/pipelines/`), read once.
static func of(name: String) -> Pipeline:
	_held_lock.lock()
	var p: Pipeline = _held.get(name)
	_held_lock.unlock()
	if p != null:
		return p
	p = Pipeline.new(Data.read("pipelines", name, SCHEMA), name)
	_held_lock.lock()
	if not _held.has(name):
		_held[name] = p
	p = _held[name]
	_held_lock.unlock()
	return p


## The pipeline [param doc] says, named [param name]: what [method of] reads.
func _init(doc: Dictionary, name := "") -> void:
	key = name
	label = doc.get("label", "")
	rows = doc.get("steps", {})
	context = doc.get("context", {})
	_reads = doc.get("reads", {})
	for t: Dictionary in doc.get("terms", []):
		_terms[String(t["name"])] = String(t["formula"])
	# (a name may be read by one written before it, so until no more are found)
	var found := -1
	while found != _of_k.size():
		found = _of_k.size()
		for n: String in _reads:
			if not _of_k.has(n) and _says_k(_reads[n]):
				_of_k[n] = true
		for n: String in _terms:
			if not _of_k.has(n) and _says_k({"where": _terms[n]}):
				_of_k[n] = true
	listed = String(doc.get("listed", rows.keys()[0] if not rows.is_empty() else ""))
	checks = doc.get("checks", [])
	card = doc.get("card", {})
	stands = doc.get("stands", {})
	for n: String in doc.get("files", {}):
		_files[n] = String(doc["files"][n]["file"])
		_with[n] = String((doc["files"][n] as Dictionary).get("of", ""))
	for r: String in rows:
		var row: Dictionary = rows[r]
		var beside := String(row.get("beside", ""))
		if not beside.is_empty():
			_after[beside] = _after.get(beside, []) + [r]
		if row.has("file"):
			_files[r] = String(row["file"])
		for n: String in row.get("with_files", {}):
			_files[n] = String(row["with_files"][n])
			_with[n] = r


## The file [param named] is kept in, a step, what comes with one or what is kept beside them: "" for none.
func file_named(named: String) -> String:
	if _files.has(named):
		return String(_files[named])
	var r := StepPlan.row_of(named, _files)
	return String(_files[r]).replace("K", str(StepPlan.k_of(named))) if not r.is_empty() else ""


# Whether [param named] is kept beside the steps and comes with none of them.
func _loose(named: String) -> bool:
	return _with.has(named) and String(_with[named]).is_empty()


# Whether read [param v] says something of one of an `each`.
func _says_k(v: Variant) -> bool:
	if v is String:
		return v == K
	if v is Array:
		return (v as Array).any(_says_k)
	if not (v is Dictionary):
		return false
	var d: Dictionary = v
	if _of_k.has(String(d.get("name", ""))) or not d.has("at") and ["of", "made", "file", "painting", "digest"].any(func(f: String) -> bool: return String(d.get(f, "")).ends_with(":K")):
		return true
	for text: String in _formulas(d):
		for n in Formula.names_in(text):
			if n == K or _of_k.has(n):
				return true
	return _inner(d).any(_says_k)


# The formulas of read [param d], and the reads inside it.
static func _formulas(d: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for t: Variant in d.get("terms", []):
		out.append(String((t as Dictionary)["formula"]))
	if d.has("where"):
		out.append(String(d["where"]))
	return out


static func _inner(d: Dictionary) -> Array:
	return [d.get("at"), d.get("in"), d.get("is") if d.get("is") is Dictionary else null] + (d.get("with", []) as Array) \
		+ (d.get("all", {}) as Dictionary).values() + (d.get("told", {}) as Dictionary).values() \
		+ (d.get("parts", []) as Array) \
			+ [d.get("most"), d.get("rows"), d.get("it"), d.get("else") if d.get("else") is Dictionary
			and not (d["else"] as Dictionary).is_empty() else null]


## Its rows as a card shows them, each with the `group` its `card` lists it under, what its maker alone reads (`with`) laid on it,
## and one made here with the jobs of the card's own `rules` ([MadeSteps]).
func grouped() -> Dictionary:
	var out := {}
	for r: String in rows:
		var whole := (rows[r] as Dictionary).merged((rows[r] as Dictionary).get("with", {}), true)
		var row := {"rules": card.get("rules", "")}
		for f: String in ["label", "blurb"] + MadeSteps.FIELDS:
			if whole.has(f) and str(whole[f]) not in ["", "false"]:
				row[f] = whole[f]
		out[r] = row
	for entry: Variant in card.get("lists", []):
		if entry is Dictionary and (entry as Dictionary).get("group") is String:
			for step: String in (entry as Dictionary).get("steps", [(entry as Dictionary).get("step", "")]):
				(out[step] as Dictionary)["group"] = entry["group"]
	return out


# --- which steps there are --------------------------------------------------------------------------

## The steps [param ep] is made in, in order.
func steps(ep: Episode) -> Array:
	var f := facts(ep)
	var out: Array = []
	for r: String in rows:
		if String((rows[r] as Dictionary).get("beside", "")).is_empty():
			_list(f, r, out)
	return out


func _list(f: Facts, r: String, out: Array) -> void:
	for k: Variant in f.members(r):
		var at := f.at(k)
		if at.has_row(r):
			out.append(r if k == null else StepPlan.filled(r, k))
		_beside(f, at, r, k, out)


# What is made right after the one [param k] of row [param r], and after each of those its own.
func _beside(f: Facts, at: Facts, r: String, k: Variant, out: Array) -> void:
	for b: String in _after.get(r, []):
		if not (rows[b] as Dictionary).has("each") or _index(f.members(b), k) >= 0:
			if at.has_row(b):
				out.append(b if k == null else StepPlan.filled(b, k))
		_beside(f, at, b, k, out)


## What [param step] of [param ep] is made from, in its row's order; [] for a step no row names.
func needs(ep: Episode, step: String) -> Array:
	var out: Array = []
	for e: Array in edges(ep, step):
		if not out.has(e[0]):
			out.append(e[0])
	return out


## Whether [param to] only waits for [param from], and is not made from it.
func order_only(from: String, to: String) -> bool:
	var mine := StepPlan.row_of(from, rows)
	for n: Variant in (rows.get(StepPlan.row_of(to, rows), {}) as Dictionary).get("needs", []):
		for one: Variant in (n as Dictionary)["first"] if n is Dictionary and (n as Dictionary).has("first") else [n]:
			if one is Dictionary and String((one as Dictionary)["step"]) == mine:
				return bool((one as Dictionary).get("order", false))
	return false


## Each step [param step] is made from or waits for: `[the step, whether only for order]`.
func edges(ep: Episode, step: String) -> Array:
	var r := StepPlan.row_of(step, rows)
	if r.is_empty():
		return []
	var f := facts(ep).at(StepPlan.k_of(step) if r != step else null)
	var out: Array = []
	for n: Variant in (rows[r] as Dictionary).get("needs", []):
		if n is Dictionary and (n as Dictionary).has("first"):
			for one: Variant in n["first"]:
				var got := _edge(f, r, one)
				if not got.is_empty():
					out.append_array(got)
					break
		else:
			out.append_array(_edge(f, r, n))
	return out


func _edge(f: Facts, r: String, n: Variant) -> Array:
	var d: Dictionary = n if n is Dictionary else {"step": n}
	if d.has("where") and f.number(String(d["where"])) <= 0.0:
		return []
	var of := String(d["step"])
	if not rows.has(of):
		return []
	var order := bool(d.get("order", false))
	if not of.ends_with(":K"):
		return [[of, order]] if f.has_row(of) else []
	var there := f.members(of)
	var which := there
	if d.has("k"):
		var k: Variant = f.told(String(d["k"]))
		which = k if k is Array else [k]
	elif _each_of(of) == _each_of(r):
		which = [f.k]
	var out: Array = []
	for k: Variant in which:
		var i := _index(there, k)
		if i >= 0 and f.at(there[i]).has_row(of):
			out.append([StepPlan.filled(of, there[i]), order])
	return out


## What row [param r] is made once each of: its own `each`, else that of the row it goes beside.
func _each_of(r: String) -> String:
	var row: Dictionary = rows[r]
	return String(row["each"]) if row.has("each") else _each_of(String(row["beside"])) if row.has("beside") else ""


# Whether row [param r] is made right after one of row [param by], each of them in its turn.
func _goes_with(r: String, by: String) -> bool:
	var beside := String((rows[r] as Dictionary).get("beside", ""))
	return beside == by or not beside.is_empty() and _goes_with(beside, by)


# Where [param k] stands in [param list], a whole number the same however it is written.
static func _index(list: Array, k: Variant) -> int:
	var want := _worded(k)
	for i in list.size():
		if _worded(list[i]) == want:
			return i
	return -1


static func _worded(k: Variant) -> String:
	return str(int(k)) if k is float and is_equal_approx(k, roundf(k)) else str(k)


# --- gatherers of any show ------------------------------------------------------------------------

## [param text] with no blanks round it, "" for none; and the same as a file's one line.
static func trimmed(text: Variant) -> String:
	return String(text).strip_edges() if text is String else ""


static func lined(text: Variant) -> String:
	return trimmed(text) + "\n"


## What a toolset handed in, a JSON object: [param reply] read, or `{error}`.
static func object(reply: String) -> Dictionary:
	var got: Variant = JSON.parse_string(reply)
	return got if got is Dictionary else {"error": "what was handed in is not an object"}


## Number [param k] of [param list], 1 up, or what a map has under it; null where there is none.
static func nth(list: Variant, k: Variant) -> Variant:
	if list is Dictionary:
		return (list as Dictionary).get(plain(k))
	k = int(counted(k))
	return (list as Array)[k - 1] if list is Array and k >= 1 and k <= (list as Array).size() else null


## What name [param named] lists in each of [param episodes], newest first, every one's whole, until there are [param most] or
## more.
static func back_to(episodes: Array, named: String, most: int) -> Array:
	var out: Array = []
	for ep: Episode in episodes:
		if out.size() >= most:
			break
		out.append_array(ep.fact(named) as Array)
	return out


## The last of [param list]; null for none.
static func last(list: Array) -> Variant:
	return list.back() if not list.is_empty() else null


## The picture at [param path] (file [param named] of that folder, where one is named), as an agent is shown it: labeled by line
## [param line] of rules/, its [param slots] filled, and [param large] where it is judged by its detail; null where there is none.
static func attached(path: String, line: String, named := "", slots := {}, large := false) -> Variant:
	var at := path if named.is_empty() else path.path_join(named)
	if not FileAccess.file_exists(at):
		return null
	var out := {"path": at, "label": Rules.say(line, slots), "flip": false}
	if large:
		out["edge"] = Asking.LOOK_EDGE
	return out


## The first of [param paths] with a file there; null for none.
static func standing(paths: Array) -> Variant:
	for path: Variant in paths:
		if path is String and FileAccess.file_exists(path as String):
			return path
	return null


## [param list] held to [param most] of it: the first, and the latest.
static func ends(list: Array, most: int) -> Array:
	return list if list.size() <= most else [list[0]] + list.slice(list.size() - (most - 1))


## [param v] (nothing, an empty map) as one text, the same whatever order it was written in, set in by [param indent].
static func as_written(v: Variant, indent := "") -> String:
	return JSON.stringify(v if v != null else {}, indent, true)


## A step asked again, told [param why] its last was handed back, by line [param line] of rules/; null where it was not.
static func sent_back(line: String, why: String) -> Variant:
	return Rules.say(line, {"why": why if why.ends_with(".") else why + "."}) if not why.is_empty() else null


## What of [param of] is something: a map of it without what is nothing.
static func filled(of: Dictionary) -> Dictionary:
	var out := {}
	for key: Variant in of:
		if of[key] != null:
			out[key] = of[key]
	return out


## The rows of [param list], of those alike at [param path] only the first (one with nothing there is like no other).
static func once(list: Array, path: String) -> Array:
	var seen := {}
	return list.filter(func(one: Variant) -> bool:
		var at: Variant = inside(one, path)
		var new := at == null or not seen.has(at)
		seen[at] = true
		return new)


## What is at [param path] of [param v], its parts a "/" apart (a list's by their place, from 0); null where nothing is.
static func inside(v: Variant, path: String) -> Variant:
	for part in path.split("/"):
		if v is PackedStringArray:
			v = Array(v)
		if v is Array:
			v = v[int(part)] if part.is_valid_int() and int(part) >= 0 and int(part) < (v as Array).size() else null
		else:
			v = (v as Dictionary).get(part) if v is Dictionary else null
	return v


## [param list]'s rows as a map: each one's [param field] under what its [param by] says.
static func by_name(list: Array, by: String, field: String) -> Dictionary:
	var out := {}
	for r: Dictionary in list:
		out[String(r.get(by, ""))] = r.get(field)
	return out


## The one of [param list] whose [param by] is [param named]; null for none.
static func named_in(list: Array, by: String, named: String) -> Variant:
	for r: Variant in list:
		if r is Dictionary and String((r as Dictionary).get(by, "")) == named:
			return r
	return null


## The one of [param list] any of whose [param fields] is what [param asked] says, however either is cased; null for none.
static func row_for(list: Variant, fields: Array, asked: Variant) -> Variant:
	var want := str(asked).strip_edges().to_lower()
	for r: Variant in list if list is Array and asked != null else []:
		if fields.any(func(f: String) -> bool: return str(DataPath.record(r).get(f, "")).to_lower() == want):
			return r
	return null


## Each of [param list] once, in order; one alone as a list of it.
static func distinct(list: Variant) -> Array:
	var out: Array = []
	for v: Variant in list if list is Array else [] if list == null else [list]:
		if not out.has(v):
			out.append(v)
	return out


## Map [param of] with nothing under [param key].
static func without(of: Dictionary, key: Variant) -> Dictionary:
	var out := of.duplicate()
	out.erase(key)
	return out


## Whether a row of [param list] is called [param named].
static func has_row(list: Variant, named: String) -> bool:
	return list is Array and named_in(list, "name", named) != null


## Whether [param list] has [param one], in any case.
static func has_one(list: Array, one: String) -> bool:
	return list.any(func(v: Variant) -> bool: return str(v).to_lower() == one.strip_edges().to_lower())


## [param one] as [param list] spells it, in any case; as it is, where it has none.
static func spelled(list: Array, one: String) -> String:
	for v: Variant in list:
		if str(v).to_lower() == one.strip_edges().to_lower():
			return str(v)
	return one.strip_edges()


## What [param now] gives; null for nothing to ask.
static func called(now: Variant) -> Variant:
	return (now as Callable).call() if now is Callable and (now as Callable).is_valid() else null


## Those of [param asked] that are in [param all], all of them where none is.
static func among(asked: Variant, all: Array) -> Array:
	var out := (asked as Array).filter(func(one: Variant) -> bool: return all.has(one)) if asked is Array else []
	return out if not out.is_empty() else all


## [param base] with [param over] laid over it, either as nothing where it is no map.
static func laid_over(base: Variant, over: Variant) -> Dictionary:
	return DataPath.record(base).merged(DataPath.record(over), true)


## [param one] of a list an agent wrote, as a map: itself, or a word alone as what is called that (`name`); null for nothing.
static func as_named(one: Variant) -> Variant:
	if one is Dictionary:
		return one
	var said := DataPath.text(one)
	return {"name": said} if not said.is_empty() else null


## [param list] with a `key` each no other has: its `name` as a key, numbered where one before it is called the same.
static func keyed(list: Array) -> Array:
	var had := {}
	var out: Array = []
	for one: Dictionary in list:
		var key := Manuscript.slug(DataPath.text(one.get("name")))
		var n := int(had.get(key, 0)) + 1
		had[key] = n
		out.append(one.merged({"key": key if n == 1 else "%s-%d" % [key, n]}, true))
	return out


## How many times [param list] says each thing it says, by it.
static func tallied(list: Array) -> Dictionary:
	var out := {}
	for one: Variant in list:
		out[one] = int(out.get(one, 0)) + 1
	return out


## [param v] kept between [param least] and [param most].
static func within(v: float, least: float, most: float) -> float:
	return clampf(v, least, most)


## Whether [param text] says [param what] anywhere.
static func mentions(text: String, what: String) -> bool:
	return text.contains(what)


## How many [param of] holds.
static func size_of(of: Variant) -> int:
	return int(counted(of))


## How many words [param text] holds.
static func words_in(text: String) -> int:
	return text.split(" ", false).size()


## What file [param named] of data/[param kind]/ has at [param path].
static func offered(kind: String, named: String, path: String) -> Variant:
	return inside(Data.read(kind, named), path)


## Each of registry [param of] by its key with its words (its `about`, or itself), by line [param line] of rules/.
static func worded(of: Dictionary, line: String) -> Array:
	return of.keys().map(func(key: Variant) -> String:
		return Rules.say(line, {"key": key, "about": (of[key] as Dictionary)["about"] if of[key] is Dictionary else of[key]}))


## Whether map [param of] has something under [param named].
static func has_key(of: Dictionary, named: Variant) -> bool:
	return of.has(_worded(named))


## Which of [param list] (1 up) number [param k] of [param from] means: the one whose [param field] is what its [param by] names,
## however either is cased; 0 for none.
static func index_of(list: Variant, field: String, from: Variant, by: String, k: int) -> int:
	if not (list is Array and from is Array) or k < 1 or k > (from as Array).size():
		return 0
	var want := str(DataPath.at(from, [k - 1, by], "")).to_lower()
	for i in (list as Array).size():
		if str(DataPath.at(list, [i, field], "")).to_lower() == want:
			return i + 1
	return 0


# --- what it reads ------------------------------------------------------------------------------------

## What is so of an episode, by the pipeline's names, for one of an `each` ([member k], null for none): worked out as it is
## asked, each once.
class Facts extends RefCounted:
	var pipeline: Pipeline
	var ep: Episode
	var k: Variant
	var _got := {}               # a name -> what it read
	var _all: Facts              # what holds for every one

	func _init(p: Pipeline, e: Episode, of_k: Variant = null, all: Facts = null) -> void:
		pipeline = p
		ep = e
		k = of_k
		_all = all

	## The same, for one [param of_k] of an `each`.
	func at(of_k: Variant) -> Facts:
		return self if of_k == null else Facts.new(pipeline, ep, of_k, _all if _all != null else self)

	## Whether row [param r] is there, of this one.
	func has_row(r: String) -> bool:
		var row: Dictionary = pipeline.rows[r]
		return not row.has("has") or number(String(row["has"])) > 0.0

	## Which there are of row [param r], as its `each` says; [null] for a row that is one step.
	func members(r: String) -> Array:
		var each := pipeline._each_of(r)
		if each.is_empty():
			return [null]
		var v: Variant = told(each)
		return v if v is Array else range(1, int(Pipeline.counted(v)) + 1)

	## What [param text] comes to: a name's value as it was read (a list, a text), else the formula's number.
	func told(text: String) -> Variant:
		return value(text) if pipeline._reads.has(text) else number(text)

	## Formula [param text] over the names, a number.
	func number(text: String) -> float:
		var code: Dictionary = Pipeline._compiled(text)
		var vars := {}
		for n: String in code["names"]:
			vars[n] = float(str(k)) if n == Pipeline.K else Pipeline.counted(value(n))
		return Formula.run(code["code"], vars)

	## What name [param n] stands for.
	func value(n: String) -> Variant:
		if _all != null and not pipeline._of_k.has(n):
			return _all.value(n)
		if ep.known.has(n):
			return ep.known[n]
		if not _got.has(n):
			_got[n] = Pipeline.plain(number(String(pipeline._terms[n]))) if pipeline._terms.has(n) else read(pipeline._reads[n])
		return _got[n]

	## What read [param r] reads ([constant Pipeline.READ]).
	func read(r: Dictionary) -> Variant:
		var v: Variant = null
		if r.has("made"):
			v = ep.has(_step(r, "made"))
		elif r.has("of"):
			v = ep.kept_value(_step(r, "of"))
		elif r.has("every"):
			v = {}
			for one: Variant in members(String(r["every"])):
				var step := StepPlan.filled(String(r["every"]), one)
				if ep.has(step):
					(v as Dictionary)[one] = ep.kept_value(step)
		elif r.has("files"):
			v = {}
			for one: Variant in members(String(r["files"])):
				(v as Dictionary)[one] = ep.file_of(StepPlan.filled(String(r["files"]), one))
		elif r.has("all"):
			v = Scope.new(self).told_all(r["all"], r.get("terms", []))
		elif r.has("rows"):
			v = _rows(r)
		elif r.has("says") or r.has("it"):
			v = Scope.new(self).line(r)
		elif r.has("parts"):
			v = []
			for p: Variant in r["parts"]:
				var got: Variant = handed_on(p)
				if got is Array or got is PackedStringArray:
					(v as Array).append_array(Array(got))
				elif got != null:
					(v as Array).append(got)
		elif r.has("row"):
			v = row_at(int(r.get("by", 0)))
			if not String(r["row"]).is_empty():
				v = Pipeline.inside(v, String(r["row"]))
			if r.has("run"):
				v = _run(String(r["row"]), v, signi(int(r["run"])))
		elif r.has("file"):
			v = ep.file_of(_step(r, "file"))
		elif r.has("painting"):
			v = ep.painted_of(_step(r, "painting"))
		elif r.has("digest"):
			v = ep.digest(_step(r, "digest")) if ep.has(_step(r, "digest")) else ""
		elif r.has("name"):
			var other: Variant = handed_on(r["in"]) if r.has("in") else null
			v = (other as Episode).fact(String(r["name"])) if other is Episode else value(String(r["name"]))
		elif r.has("handed"):
			v = ep.handed(String(r["handed"]))
		elif r.has("asks"):
			v = Pipeline.gathered(String(r["asks"]), (r.get("with", []) as Array).map(handed_on))
		if r.has("field"):
			v = Pipeline.inside(v, String(r["field"]))
		if v == null and r.has("else"):
			v = r["else"] if r["else"] is Dictionary and (r["else"] as Dictionary).is_empty() else handed_on(r["else"])
		if r.has("word"):
			var words := DataPath.text(v).split(" ", false)
			v = words[int(r["word"]) - 1] if int(r["word"]) <= words.size() else ""
		if r.has("is"):
			var any: Array = r["is"] if r["is"] is Array else [handed_on(r["is"])]
			return any.any(func(one: Variant) -> bool: return typeof(v) == typeof(one) and v == one)
		if bool(r.get("whole", false)):
			v = int(str(v))
		if bool(r.get("sum", false)):
			v = (v as Array).reduce(func(all: float, one: Variant) -> float: return all + Pipeline.counted(one), 0.0)
			v = Pipeline.plain(v)
		if r.has("decimals"):
			v = String.num(Pipeline.counted(v), int(r["decimals"])).pad_decimals(int(r["decimals"]))
		if r.has("join"):
			# (lines put together keep how they are set in)
			v = String(r["join"]).join(PackedStringArray((v as Array).filter(func(one: Variant) -> bool: return str(one) != "").map(str))) if r.has("parts") \
				else String(r["join"]).join(DataPath.strings((v as Dictionary).keys() if v is Dictionary else v))
		if r.has("clip"):
			v = DataPath.clip(DataPath.text(v), int(r["clip"]))
		elif bool(r.get("text", false)):
			v = DataPath.text(v)
		if r.has("lines"):
			v = DataPath.text(v).replace("\n", String(r["lines"]))
		if r.has("trim"):
			v = DataPath.text(v).trim_suffix(String(r["trim"]))
		if bool(r.get("small", false)):
			v = DataPath.text(v).to_lower()
		if bool(r.get("capital", false)):
			v = String(v).left(1).to_upper() + String(v).substr(1)
		return v

	## The row it is read inside of, [param by] further on; null outside any.
	func row_at(_by: int) -> Variant:
		return null

	# How many rows on end, going [param way] from this one, say [param said] at [param path].
	func _run(path: String, said: Variant, way: int) -> int:
		var n := 1
		while row_at(n * way) != null and DataPath.same(Pipeline.inside(row_at(n * way), path), said):
			n += 1
		return n

	# What read [param r] gives of each row of its list.
	func _rows(r: Dictionary) -> Array:
		var of: Variant = handed_on(r["rows"])
		var list: Array = of if of is Array else Array(of) if of is PackedStringArray else []
		if of is Dictionary:
			for key: Variant in of:
				list.append({"key": key, "value": of[key]})
		var out: Array = []
		for i in range(int(handed_on(r.get("from", 1))) - 1, mini(list.size(), int(handed_on(r.get("most", list.size()))))):
			var got: Variant = Scope.new(self, list, i).line(r)
			if got is Array:
				out.append_array(got as Array)
			elif got != null:
				out.append(got)
		return out

	## What [param v] is: a read, "k" or itself (a whole number with no point), and of a list each.
	func handed_on(v: Variant) -> Variant:
		if v is Dictionary:
			return read(v)
		if v is Array:
			return (v as Array).map(handed_on)
		return k if v is String and v == Pipeline.K else Pipeline.plain(v)

	# The step read [param r] names by [param field], of its own one or of the one `at` says.
	func _step(r: Dictionary, field: String) -> String:
		var s := String(r[field])
		return StepPlan.filled(s, handed_on(r["at"]) if r.has("at") else k) if s.ends_with(":K") else s


## What is named inside one read ([constant READ] `all`, `says`, `rows`), over everything named outside it; for `rows`, at one
## row.
class Scope extends Facts:
	var _over: Facts
	var _list: Array = []
	var _i := -1
	var _names := {}

	func _init(over: Facts, list: Array = [], i := -1) -> void:
		super(over.pipeline, over.ep, over.k)
		_over = over
		_list = list
		_i = i
		if i >= 0:
			_names = {"n": i + 1, "count": list.size()}

	func at(of_k: Variant) -> Facts:
		return _over.at(of_k)

	func value(n: String) -> Variant:
		return _names[n] if _names.has(n) else _over.value(n)

	func row_at(by: int) -> Variant:
		if _i < 0:
			return _over.row_at(by)
		return _list[_i + by] if _i + by >= 0 and _i + by < _list.size() else null

	## Each of [param reads] by its name, then each of [param terms], every one named for those after it.
	func told_all(reads: Dictionary, terms: Array) -> Dictionary:
		var out := {}
		for n: String in reads:
			out[n] = handed_on(reads[n])
			_names[n] = out[n]
		for t: Dictionary in terms:
			out[t["name"]] = Pipeline.plain(number(String(t["formula"])))
			_names[t["name"]] = out[t["name"]]
		return out

	## What read [param r] gives here: its `it`, the line it `says`, or its `told` - null where its `where` is not above 0.
	func line(r: Dictionary) -> Variant:
		var slots := told_all(r.get("told", {}), r.get("terms", []))
		if r.has("where") and number(String(r["where"])) <= 0.0:
			return null
		if r.has("it"):
			return handed_on(r["it"])
		return Rules.say(String(r["says"]), slots) if r.has("says") else slots


## What gatherer [param name] gives for [param with].
static func gathered(name: String, with: Array) -> Variant:
	var at: Array = ASKS[name]
	if String(at[0]).is_empty():
		return Asking.ask(String(at[1]), with)
	return (load(String(at[0])) as Script).callv(StringName(at[1]), with)


## [param v] as it is said: a whole number with no point.
static func plain(v: Variant) -> Variant:
	return int(v) if v is float and v == floorf(v) else v


## [param v] as a number: a yes 1, a list, a map or a text how many it holds (blanks alone, 0), nothing 0.
static func counted(v: Variant) -> float:
	match typeof(v):
		TYPE_BOOL, TYPE_INT, TYPE_FLOAT:
			return float(v)
		TYPE_STRING:
			return float(String(v).strip_edges().length())
		TYPE_ARRAY:
			return float((v as Array).size())
		TYPE_PACKED_STRING_ARRAY:
			return float((v as PackedStringArray).size())
		TYPE_DICTIONARY:
			return float((v as Dictionary).size())
	return 0.0


static var _codes := {}
static var _codes_lock := Mutex.new()


# Formula [param text] compiled once, with the names it reads.
static func _compiled(text: String) -> Dictionary:
	_codes_lock.lock()
	var c: Dictionary = _codes.get(text, {})
	_codes_lock.unlock()
	if c.is_empty():
		c = Formula.compile(text, Formula.names_in(text))
		c["names"] = Formula.names_in(text)
		if not bool(c["ok"]):
			push_error("Pipeline: \"%s\" - %s" % [text, c["error"]])
		_codes_lock.lock()
		_codes[text] = c
		_codes_lock.unlock()
	return c


## What is so of [param ep] by its names, read as it is asked ([Facts]): one for all that is asked in one [Glance].
func facts(ep: Episode) -> Facts:
	return Glance.once([self, ep, "facts"], func() -> Facts: return Facts.new(self, ep)) as Facts


## What name [param named] stands for in [param ep], for one [param k] of an `each`.
func fact(ep: Episode, named: String, k: Variant = null) -> Variant:
	return facts(ep).at(k).value(named)


## What each of [param rows_told] (slot -> a read, or a plain value) is for [param step] of [param ep]: the slots of a line of
## rules.
func told(ep: Episode, step: String, rows_told: Dictionary) -> Dictionary:
	var r := StepPlan.row_of(step, rows)
	var f := facts(ep).at(StepPlan.k_of(step) if r != step else null)
	var out := {}
	for slot: String in rows_told:
		if slot != "*":
			out[slot] = f.handed_on(rows_told[slot])
			continue
		for of: Variant in rows_told[slot] if rows_told[slot] is Array else [rows_told[slot]]:
			var v: Variant = f.handed_on(of)
			if v is Dictionary:
				out.merge(v as Dictionary, true)
	return out


## What [param step]'s agent of [param ep] is asked: its line, its slots filled, then each of its `adds`.
func prompt(ep: Episode, step: String) -> String:
	var r := row(ep, step)
	var line: Variant = r.get("line", "prompt")
	var says := "%s.%s" % [rules_of(ep, step), line] if line is String else String(told(ep, step, {"line": line})["line"])
	var out := PackedStringArray([Rules.say(says, told(ep, step, r.get("told", {})))])
	for more: Variant in gathered_from(ep, step, r.get("adds", [])):
		if not String(more).is_empty():
			out.append(String(more))
	return "\n\n".join(out)


## [param system], what [param step]'s agent is told it is, with what every agent of [param ep] is told after it ([member context]
## `after`).
func with_after(ep: Episode, system: String, step := "") -> String:
	var f := facts(ep)
	var out := system
	for row: Dictionary in context.get("after", []):
		if String(row.get("not", "")) == step and not step.is_empty() or row.has("where") and f.number(String(row["where"])) \
			<= 0.0:
			continue
		out += "\n\n" + Rules.say(String(row["says"]), told(ep, step, row.get("told", {})))
	return out


## The pictures [param step]'s agent is shown: each of its row's `shows`, a picture or a list of them, in order ([method
## gathered_from]).
func shown_to(ep: Episode, step: String) -> Array:
	return gathered_from(ep, step, row(ep, step).get("shows", []))


## What [param step] is painted from alone (its row's `key`), as a short text that changes with it; "" where its row says nothing
## of it.
func key_of(ep: Episode, step: String) -> String:
	var reads: Variant = said(step, "key")
	return "|".join(PackedStringArray(told(ep, step, {"key": reads})["key"])).sha256_text().left(16) if reads != null else ""


## Each read of [param list] for [param step], one after another: those that give a list, all of it; those that give nothing,
## nothing.
func gathered_from(ep: Episode, step: String, list: Array) -> Array:
	var r := StepPlan.row_of(step, rows)
	var f := facts(ep).at(StepPlan.k_of(step) if r != step else null)
	var out: Array = []
	for v: Variant in list:
		var got: Variant = f.handed_on(v)
		if got is Array:
			out.append_array(got as Array)
		elif got != null:
			out.append(got)
	return out


# --- what its rows say --------------------------------------------------------------------------------

## Whether [param named] is one of its names.
func knows(named: String) -> bool:
	return _reads.has(named) or _terms.has(named)


## Field [param field] of [param step]'s row, [param otherwise] where it has none.
func said(step: String, field: String, otherwise: Variant = null) -> Variant:
	return (rows.get(StepPlan.row_of(step, rows), {}) as Dictionary).get(field, otherwise)


## [param step]'s row as [param ep] has it made now: the first of its `ways` whose `where` is above 0 laid over it.
func row(ep: Episode, step: String) -> Dictionary:
	var r := StepPlan.row_of(step, rows)
	var out: Dictionary = rows.get(r, {})
	if (out.get("ways", []) as Array).is_empty():
		return out
	var f := facts(ep).at(StepPlan.k_of(step) if r != step else null)
	for way: Dictionary in out["ways"]:
		if f.number(String(way["where"])) > 0.0:
			return out.merged(way, true)
	return out


## The gatherer ([constant ASKS]) that hands the tools a draft of [param step] resumes with; "" where it does not resume.
func resumed_by(ep: Episode, step: String) -> String:
	var r := row(ep, step)
	var tools: Variant = r.get("tools")
	# (of two it may have, both are of one script)
	var asked := DataPath.record(tools if not tools is Dictionary or (tools as Dictionary).has("asks")
		else (tools as Dictionary).get("it"))
	return String(asked["asks"]) if bool(r.get("resumes", false)) and not asked.is_empty() else ""


## The `rules/` file [param step]'s maker is told by in [param ep] ("table/painter"); "" where its row names none.
func rules_of(ep: Episode, step: String) -> String:
	return String(row(ep, step).get("rules", ""))


## Who makes [param step], as its record names them: "agent" where its row names nobody.
func by_of(step: String) -> String:
	return String(said(step, "by", "agent"))


## Who makes each kind of step (a step's first word -> its rows' `by`), for what names a maker by the kind.
func makers() -> Dictionary:
	var out := {}
	for r: String in rows:
		if (rows[r] as Dictionary).has("by"):
			out[r.get_slice(":", 0)] = String(rows[r]["by"])
	return out


## What is wrong with it, beside its shape ([Schema]): a formula that does not compile or a name nobody gives; a step, a maker or
## a gatherer that is not there; a step made from one after it; a row told what it does not need; a kind of step made by two
## makers; a step made here told by an agent's rules or tools; a rules file or a tools script that is not there. [] for none.
func problems() -> PackedStringArray:
	var out := PackedStringArray()
	var names := {}
	for n: String in _reads:
		names[n] = true
		_read_wrong(_reads[n], "the read '%s'" % n, out)
	for n: String in _terms:
		_formula_wrong(String(_terms[n]), names, _of_k.has(n), "the term '%s'" % n, out)
		names[n] = true
	var bys := {}
	var order := rows.keys()
	for r: String in rows:
		var row: Dictionary = rows[r]
		var at := "the row '%s'" % r
		var many := r.ends_with(":K")
		if many != (row.has("each") or row.has("beside")):
			out.append("%s %s" % [at, "is made once each of nothing" if many else "is one step, and has an each"])
		for f: String in ["has", "each"]:
			if row.has(f):
				_formula_wrong(String(row[f]), names, f == "has" and many, "%s's %s" % [at, f], out)
		if row.has("beside") and not rows.has(row["beside"]):
			out.append("%s goes beside '%s', which no row is" % [at, row["beside"]])
		for n: Variant in row.get("needs", []):
			for one: Variant in (n as Dictionary)["first"] if n is Dictionary and (n as Dictionary).has("first") else [n]:
				var d: Dictionary = one if one is Dictionary else {"step": one}
				var of := String(d.get("step", ""))
				if not rows.has(of):
					out.append("%s needs '%s', which no row is" % [at, of])
				elif of == r and not d.has("k"):
					out.append("%s needs itself" % at)
				elif order.find(of) > order.find(r) and not row.has("beside") and not (d.has("k") and _goes_with(of, r)):
					out.append("%s needs '%s', which is made after it" % [at, of])
				for f: String in ["where", "k"]:
					if d.has(f):
						_formula_wrong(String(d[f]), names, many, "%s's need of '%s'" % [at, of], out)
		if row.has("by"):
			var kind := r.get_slice(":", 0)
			if bys.has(kind) and bys[kind] != row["by"]:
				out.append("%s is made by the %s, and another '%s' row by the %s" % [at, row["by"], kind, bys[kind]])
			bys[kind] = row["by"]
		if bool(row.get("local", false)) and (row.has("rules") or bool(row.get("resumes", false))):
			out.append("%s is made here with no agent, and names an agent's rules or tools" % at)
		_way_wrong(row, r, at, out)
		for way: Dictionary in row.get("ways", []):
			_formula_wrong(String(way.get("where", "")), names, many, "%s's way" % at, out)
			_way_wrong(way.merged({"sees": row.get("sees", [])}), r, at, out)
		for f: String in ["came_to", "holds", "rowed", "noted"]:
			if row.get(f) is Dictionary:
				_read_wrong(row[f], "%s's %s" % [at, f], out)
		for f: String in ["brings", "follows", "worked_out"]:
			for step: String in row.get(f, []):
				if not rows.has(step):
					out.append("%s %s '%s', which no row is" % [at, f, step])
	_card_wrong(out)
	return out


# What its `card` lists, reads and asks, held to what there is.
func _card_wrong(out: PackedStringArray) -> void:
	var more: Dictionary = card.get("rows", {})
	for entry: Variant in card.get("lists", []):
		var one: Dictionary = entry if entry is Dictionary else {"step": entry}
		for step: String in one.get("steps", [one.get("step", "")]):
			if not rows.has(step) and not more.has(step):
				out.append("the card lists '%s', which no row is" % step)
		if one.has("row") and not more.has(one["row"]):
			out.append("the card lists under '%s', which none of its rows is" % one["row"])
		for f: String in ["named", "group", "said"]:
			if one.get(f) is Dictionary:
				_read_wrong(one[f], "the card's list of '%s'" % one.get("step", one.get("each", "")), out)
		for f: String in ["where", "each"]:
			if one.has(f):
				_named_wrong(String(one[f]), {}, "the card's list", out)
	for part: String in ["given", "drawn_with"]:
		for named: String in card.get(part, {}):
			_read_wrong(card[part][named], "the card's %s '%s'" % [part, named], out)
	_set_wrong(card.get("set", {}), out)
	for part: String in ["bed", "paced"]:
		for f: String in ["asks", "keeps"]:
			if (card.get(part, {}) as Dictionary).has(f) and not ASKS.has(card[part][f]):
				out.append("the card's %s asks '%s', which no gatherer is" % [part, card[part][f]])


func _set_wrong(of: Dictionary, out: PackedStringArray) -> void:
	if of.is_empty():
		return
	var groups: Array = (of.get("groups", []) as Array).map(func(g: Dictionary) -> String: return String(g["key"]))
	for step: String in [of["step"]] + ([of["paint"]] if of.has("paint") else []):
		if not rows.has(step):
			out.append("the card's set is '%s', which no row is" % step)
	if of.has("palette"):
		_read_wrong(of["palette"], "the card's set's palette", out)
	for f: String in ["keeps", "listed"]:
		if of.has(f):
			_named_wrong(String(of[f]), {}, "the card's set", out)
	for list: String in ["made", "painted"]:
		for one: Dictionary in of.get(list, []):
			var at := "the card's set's '%s'" % one["key"]
			for step: String in one.get("steps", [one.get("step", "")]):
				if not rows.has(step):
					out.append("%s is made by '%s', which no row is" % [at, step])
			if not groups.has(one["group"]):
				out.append("%s stands under '%s', which none of its groups is" % [at, one["group"]])
			for f: String in ["rows", "named", "tip", "line"]:
				if one.get(f) is Dictionary:
					_read_wrong(one[f], at, out)


# Row [param r] as [param row] has it made (it, or one of its `ways`): its maker, its rules, and each thing it is told or shown,
# held to the steps it needs.
func _way_wrong(row: Dictionary, r: String, at: String, out: PackedStringArray) -> void:
	if row.has("makes") and not ShowProducer.MAKERS.has(row["makes"]):
		out.append("%s is made by '%s', which no maker is" % [at, row["makes"]])
	if row.has("judges") and not rows.has(row["judges"]):
		out.append("%s looks at '%s', which no row is" % [at, row["judges"]])
	if row.has("rules") and not Rules.is_there(String(row["rules"])):
		out.append("%s is told by rules/%s.md, which is not there" % [at, row["rules"]])
	var known := upstream(r)
	var reads: Array = (row.get("told", {}) as Dictionary).values() + (row.get("with", {}) as Dictionary).values() \
		+ (row.get("shows", []) as Array) + (row.get("adds", []) as Array)
	for v: Variant in (row.get("then", []) as Array) + (row.get("edits", {}) as Dictionary).values():
		if v is Dictionary:
			_read_wrong(v, at, out)
	for step: String in (row.get("sees", []) as Array) + (row.get("remakes", []) as Array):
		if not rows.has(step):
			out.append("%s looks at '%s', which no row is" % [at, step])
	for v: Variant in reads + [row.get("tools"), row.get("lands"), row.get("key")]:
		if v is Dictionary:
			_read_wrong(v, at, out)
		for step: String in _steps_read(v):
			if not known.has(step) and step != r and not (row.get("sees", []) as Array).has(step):
				out.append("%s is told of '%s', which it does not need" % [at, step])


## Every row [param r] is made from or waits for, directly or through another.
func upstream(r: String) -> Dictionary:
	var out := {}
	var todo: Array = [r]
	while not todo.is_empty():
		for n: Variant in (rows.get(todo.pop_back(), {}) as Dictionary).get("needs", []):
			for one: Variant in (n as Dictionary)["first"] if n is Dictionary and (n as Dictionary).has("first") else [n]:
				var of := String((one as Dictionary).get("step", "")) if one is Dictionary else String(one)
				if not out.has(of):
					out[of] = true
					todo.append(of)
	return out


# The steps read [param v] looks into, through the names it is handed; [param here], those the reads round it name.
func _steps_read(v: Variant, here := {}) -> PackedStringArray:
	var out := PackedStringArray()
	if v is Array:
		for e: Variant in v:
			out.append_array(_steps_read(e, here))
	if not (v is Dictionary):
		return out
	var d: Dictionary = v
	for f: String in ["of", "every", "files", "made", "file", "painting", "digest"]:
		if d.has(f) and not _loose(String(d[f])):
			out.append(String(_with.get(d[f], d[f])))
	var inside := here.duplicate()
	for n: Variant in (d.get("told", {}) as Dictionary).keys() + (d.get("all", {}) as Dictionary).keys() \
		+ (["n", "count"] if d.has("rows") else []):
		inside[n] = true
	for t: Dictionary in d.get("terms", []):
		inside[t["name"]] = true
	for e: Variant in _inner(d):
		out.append_array(_steps_read(e, inside))
	# (what another episode answers is none of this one's steps)
	var names := PackedStringArray([String(d.get("name", ""))] if not d.has("in") else [])
	for text: String in _formulas(d):
		names.append_array(Formula.names_in(text))
	for n in names:
		if not (inside if n != String(d.get("name", "")) else here).has(n) and (_reads.has(n) or _terms.has(n)):
			out.append_array(_steps_named(n))
	return out


# The steps name [param n] looks into, worked out once.
func _steps_named(n: String) -> PackedStringArray:
	if not _looks.has(n):
		_looks[n] = PackedStringArray()
		_looks[n] = _steps_read(_reads[n] if _reads.has(n) else {"where": _terms[n]})
	return _looks[n]


func _read_wrong(r: Dictionary, at: String, out: PackedStringArray, inside := {}) -> void:
	for f: String in ["of", "every", "files", "made", "file", "painting", "digest"]:
		if r.has(f) and not (rows.has(r[f]) or _files.has(r[f])):
			out.append("%s reads '%s', which no row is" % [at, r[f]])
	if r.has("asks"):
		if not ASKS.has(r["asks"]):
			out.append("%s asks '%s', which no gatherer is" % [at, r["asks"]])
		elif not String((ASKS[r["asks"]] as Array)[0]).is_empty():
			var to: Array = ASKS[r["asks"]]
			var found := false
			for m: Dictionary in (load(String(to[0])) as Script).get_script_method_list():
				if String(m["name"]) == String(to[1]):
					var most := (m["args"] as Array).size()
					var given := (r.get("with", []) as Array).size()
					found = given <= most and given >= most - (m["default_args"] as Array).size()
			if not found:
				out.append("%s asks '%s', which takes otherwise than it is handed" % [at, r["asks"]])
	elif not (r.has("of") or r.has("every") or r.has("made") or r.has("file") or r.has("painting") or r.has("digest")
		or r.has("handed") or r.has("name") or r.has("files") or r.has("all") or r.has("says") or r.has("it") or r.has("rows")
		or r.has("row")
			or r.has("parts")):
		out.append("%s reads nothing" % at)
	if r.has("says") and not Rules.has(String(r["says"])):
		out.append("%s says '%s', which no line of rules/ is" % [at, r["says"]])
	var here := inside.duplicate()
	for n: Variant in (r.get("told", {}) as Dictionary).keys() + (r.get("all", {}) as Dictionary).keys() \
		+ (["n", "count"] if r.has("rows") else []):
		here[n] = true
	for t: Dictionary in r.get("terms", []):
		_named_wrong(String(t["formula"]), here, at, out)
		here[t["name"]] = true
	if r.has("where"):
		_named_wrong(String(r["where"]), here, at, out)
	if r.has("name") and not (inside.has(r["name"]) or _reads.has(r["name"]) or _terms.has(r["name"])):
		out.append("%s reads the name '%s', which nothing gives" % [at, r["name"]])
	for w: Variant in _inner(r):
		if w is Dictionary:
			_read_wrong(w, at, out, here)


# A formula inside a read: every name it reads given there ([param inside]) or by the pipeline.
func _named_wrong(text: String, inside: Dictionary, at: String, out: PackedStringArray) -> void:
	var names := Formula.names_in(text)
	for n in names:
		if n != K and not (inside.has(n) or _reads.has(n) or _terms.has(n)):
			out.append("%s names '%s', which nothing gives" % [at, n])
	var c := Formula.compile(text, names)
	if not bool(c["ok"]):
		out.append("%s is no formula: %s" % [at, c["error"]])


func _formula_wrong(text: String, names: Dictionary, of_k: bool, at: String, out: PackedStringArray) -> void:
	for n in Formula.names_in(text):
		if n == K or _of_k.has(n):
			if not of_k:
				out.append("%s says something of one of many (%s)" % [at, n])
		elif not names.has(n):
			out.append("%s names '%s', which nothing gives" % [at, n])
	var c := Formula.compile(text, Formula.names_in(text))
	if not bool(c["ok"]):
		out.append("%s is no formula: %s" % [at, c["error"]])
