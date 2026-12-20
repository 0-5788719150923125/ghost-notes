extends "res://tests/check_case.gd"

## audit_steps_check - the show audit before the export, as rows of the Pipeline card ([AuditSteps]). It holds:
##
## - an episode with no audit yet: its row says so, and Generate would run one (control: while an export is held back its row says
##   what for and Generate passes it by; with no take, it waits for the take);
## - an audit written: its row made, saying how many it found of which rule, and a row for each finding, worst first, each Found
##   (counted to look at) with a ▶ that goes a moment before it began (control: a clean audit has no finding rows and says clean);
## - stale once a file it was made from holds something else, and not where one is written again as it was (the control);
## - an audit that stopped short says where it stopped, and Generate runs it again;
## - the run's words are the export's render headless, nothing recorded: `--audit-run`, its findings file, frames counted, and its
##   spectrum baked from the take where none is kept (control: a kept one is handed, nothing baked).
##
##   godot --headless --path . --script tests/export/audit_steps_check.gd

const DIR := "user://audit_steps_check"
## Loaded as it runs: what it names (the Director) is up only once the test is (a `--script` compiles before the autoloads are).
var Steps: GDScript = null


## The episode it audits: a folder and a take.
class Feed extends EpisodeFeed:
	var dir := ""
	var wav := ""

	func folder() -> String:
		return dir

	func take() -> String:
		return wav


var _blocked := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Steps = load("res://src/export/audit_steps.gd")
	var dir := ProjectSettings.globalize_path(DIR)
	DirAccess.make_dir_recursive_absolute(dir)
	var feed := Feed.new()
	feed.dir = dir
	var note := dir.path_join("note.md")
	Files.write_text(note, "# A note\n")
	Files.write_text(dir.path_join("plan.json"), "{}")
	var a: RefCounted = Steps.call("of", {"feed": func() -> EpisodeFeed: return feed, "note": func() -> String: return note,
		"blocked": func() -> String: return _blocked})
	# no take, then no audit yet, then held back
	var waits := _row(a, "audit")
	_ok(waits.state == "missing" and waits.said.contains("take") and not _section(a).missing(),
		"with no take, the audit waits for it (%s)" % waits.said)
	feed.wav = dir.path_join("take.wav")
	Files.write_text(feed.wav, "RIFF")
	Files.write_text(dir.path_join("take.json"), "{\"sig\": \"a\"}")
	var fresh := _row(a, "audit")
	_ok(fresh.state == "missing" and fresh.said.begins_with("Not run yet") and _section(a).missing(),
		"an episode with no audit: its row says so, and Generate would run one (%s)" % fresh.said)
	_blocked = "the studio's sounds are being made"
	var held := _row(a, "audit")
	_ok(held.said == "Waits for: the studio's sounds are being made" and not _section(a).missing(),
		"the control: while an export is held back, the row says what for and Generate passes it by (%s)" % held.said)
	_blocked = ""
	# an audit written, two found
	_write_audit(a, dir, true,
		[{"rule": "eye", "things": ["microphone"], "at": 167.0, "t0": 166.5, "t1": 167.2, "worst": 0.01, "say": ""},
		{"rule": "through", "things": ["brush", "fur"], "at": 139.0, "t0": 138.0, "t1": 140.0, "worst": 1.2, "say": "1.2 cm"}])
	Files.write_json(dir.path_join(Steps.get("OF")), a.call("made_from"))
	var made := _row(a, "audit")
	var rows := _section(a).rows()
	var first: PipelineRow = rows[1] if rows.size() > 1 else null
	_ok(made.state == "made" and made.said.begins_with("2 found over") and made.said.contains("Through")
		and made.said.contains("At the eye") and not _section(a).missing(),
		"an audit written: its row made, saying what it found (%s)" % made.said)
	_ok(rows.size() == 3 and first != null and first.label == "Through" and first.state == "found"
		and PipelineRow.tally(first.state) == "look" and first.go.contains("2:17") and first.make.is_valid(),
		"a row for each finding, worst first, Found and counted to look at, its ▶ going a moment before it began (%s: %s; %s)"
			% [first.label if first != null else "-", first.said if first != null else "-", first.go if first != null else "-"])
	# what moves nothing
	Files.write_text(dir.path_join("plan.json"), "{\"episode_title\": \"Another\"}")
	Files.write_text(note, "---\ntitle: Another\nghost:\n  look: {bloom: 0.4}\n---\n# A note\n")
	a.call("forget")
	_ok(_row(a, "audit").state == "made", "a title and a look changed leave it made: they move nothing")
	# stale, and the control: written again as it was
	Files.write_text(dir.path_join("plan.json"), "{}")
	a.call("forget")
	_ok(_row(a, "audit").state == "made", "the control: a file written again as it was leaves it made")
	Files.write_text(dir.path_join("plan.json"), "{\"acts\": 1}")
	a.call("forget")
	var stale := _row(a, "audit")
	_ok(stale.state == "stale" and stale.said.contains("the show has changed since") and _section(a).missing(),
		"stale once a file it was made from holds something else, and Generate runs it again (%s)" % stale.said)
	Files.write_json(dir.path_join(Steps.get("OF")), a.call("made_from"))
	# clean, and stopped short
	_write_audit(a, dir, true, [])
	var clean := _row(a, "audit")
	_ok(clean.said.begins_with("Clean over") and _section(a).rows().size() == 1,
		"the control: a clean audit says clean and has no finding rows (%s)" % clean.said)
	_write_audit(a, dir, false, [])
	var short := _row(a, "audit")
	_ok(short.said.contains("stopped at 2:00") and _section(a).missing(),
		"an audit that stopped short says where, and Generate runs it again (%s)" % short.said)
	# the run's words
	var args: PackedStringArray = Steps.call("args_of", "/s/take.wav", "", "/e/take.wav", "/s/show.cfg", "", "/e/audit.json")
	var joined := " ".join(args)
	_ok(args.has("--headless") and args.has("--audit-run") and args.has("--export") and not args.has("--write-movie")
		and joined.contains("--audit-file /e/audit.json") and joined.contains("--fixed-fps 60")
		and joined.contains("--use-bake --bake-from /e/take.wav") and joined.contains("--audio /s/take.wav")
		and not args.has("--bake-file"),
		"the run is the export's render headless, nothing recorded, its spectrum baked from the take (%s)" % joined)
	var kept: PackedStringArray = Steps.call("args_of", "/s/take.wav", "user://bake_1.spec", "/e/take.wav", "/s/show.cfg", "",
		"/e/audit.json")
	_ok(" ".join(kept).contains("--bake-file user://bake_1.spec") and not kept.has("--use-bake"),
		"the control: a kept spectrum is handed, nothing baked")
	var on: PackedStringArray = Steps.call("args_of", "/s/take.wav", "", "/e/take.wav", "/s/show.cfg", "", "/e/audit.json",
		"/s/before.json", 60.0)
	_ok(" ".join(on).contains("--audit-onto /s/before.json --audit-from 60.000 --from 35.000") and not args.has("--audit-onto"),
		"one that goes on from a kept audit is handed it, where, and begins before there (control: a whole run is not)")
	Files.remove_tree(DIR)
	print("audit_steps_check: %s (%d failure%s)" % ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	quit(1 if _fails > 0 else 0)


## [param a]'s section on the Pipeline card.
func _section(a: RefCounted) -> PipelineSection:
	return a.get("section") as PipelineSection


## [param a]'s row for [param step], as the Pipeline card would read it now.
func _row(a: RefCounted, step: String) -> PipelineRow:
	for r: Variant in _section(a).rows():
		if (r as PipelineRow).key == step:
			return r
	return PipelineRow.new()


## An audit as a run writes it, of a two-minute show, [param done] or stopped there, finding [param found]: read anew by [param
## a].
func _write_audit(a: RefCounted, dir: String, done: bool, found: Array) -> void:
	Files.write_json(dir.path_join(Steps.get("FILE")), {"audited": true, "frames": 3600, "from": 0.0, "to": 120.0,
		"length": 120.0 if done else 300.0, "done": done, "findings": found, "built": []})
	a.call("forget")
