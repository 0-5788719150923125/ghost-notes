extends Node

## document_publish_check - a card hands a playing show what changed through [LiveDocument], and the change is counted on the
## reading's subtitles ([member Subtitles.doc_version]), so a format works its document out again only where the count moved. It
## holds:
##
## - a document handed whole counts once; a part published counts once and lays its keys over the block, the block's other keys
##   kept; a block published where there is none is made, unless only a present one is asked for (then nothing changes, nothing
##   counts); a block replaced whole drops the keys it had;
## - the panel's [method ReadingPanel.publish_live] and [method ReadingPanel.publish_live_block] reach the same document;
## - a published part is the document's own copy: changing what was handed after changes nothing;
## - another holder at the same count (new subtitles, as a reading restarted hands them) reads as another document.
## Control: a key written straight into the document is not counted - why a card publishes and never writes.
##
##   tests/run_boot_probe.sh tests/show/document_publish_check.gd 60

var _fails: Array = []


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var subs := Subtitles.new()
	add_child(subs)
	var v0 := subs.doc_version
	subs.document = {"source": "words", "format": {"takes": {"1": 2}, "makes": {}}}
	_ok(subs.doc_version == v0 + 1, "a document handed whole counted %d times" % (subs.doc_version - v0))

	var v1 := subs.doc_version
	var part := {"makes": {"camera": {"kept": "a"}}}
	LiveDocument.publish(subs, "format", part)
	var block: Dictionary = subs.document["format"]
	_ok(subs.doc_version == v1 + 1, "a part published was not counted once")
	_ok(block.get("takes") == {"1": 2} and (block.get("makes") as Dictionary).has("camera"),
		"a part published lost the block's other keys or was not laid over it (%s)" % [block])
	(part["makes"] as Dictionary)["camera"] = {"kept": "b"}
	_ok(String(((subs.document["format"] as Dictionary)["makes"] as Dictionary)["camera"]["kept"]) == "a",
		"a published part changed with what was handed after")

	var v2 := subs.doc_version
	LiveDocument.publish(subs, "letter", {"seed": 3}, true)
	_ok(not subs.document.has("letter") and subs.doc_version == v2,
		"only a present block was asked for, yet one was made or counted")
	LiveDocument.publish(subs, "letter", {"seed": 3})
	_ok(int((subs.document["letter"] as Dictionary)["seed"]) == 3 and subs.doc_version == v2 + 1, "a missing block was not made")

	LiveDocument.publish_block(subs, "environment", {"elements": [{"kind": "fog"}]})
	LiveDocument.publish_block(subs, "environment", {"elements": []})
	_ok((subs.document["environment"] as Dictionary)["elements"] == [] and subs.doc_version == v2 + 3,
		"a block replaced whole kept what it had, or was not counted each time")

	# the panel reaches the same document
	var panel := ReadingPanel.new()
	panel.subtitles = subs
	var v3 := subs.doc_version
	panel.publish_live("format", {"levels": {"all": {"db": -6.0}}})
	panel.publish_live_block("environment", {"elements": [{"kind": "motes"}]})
	_ok(subs.doc_version == v3 + 2 and (subs.document["format"] as Dictionary).has("levels")
		and ((subs.document["environment"] as Dictionary)["elements"] as Array).size() == 1,
		"the panel's publish did not reach the playing show's document")
	panel.free()

	# control: written straight in, nothing is counted
	var v4 := subs.doc_version
	(subs.document["format"] as Dictionary)["places"] = {"camera": {"x": 1.0}}
	_ok(subs.doc_version == v4, "control: a key written straight into the document was counted")
	var plain := Node.new()
	var stamp := LiveDocument.version(subs)
	LiveDocument.publish(subs, "letter", {"seed": 4})
	_ok(stamp >= 0 and LiveDocument.version(subs) != stamp and LiveDocument.version(plain) == -1,
		"a holder's change not read as one, or one that does not count said it does")
	# another holder counting from where this one was (a reading restarted hands the show new subtitles) is another document
	var again := Subtitles.new()
	again.doc_version = subs.doc_version
	_ok(again.doc_version == subs.doc_version and LiveDocument.version(again) != LiveDocument.version(subs),
		"new subtitles with the same count read as the document already taken")
	again.free()
	plain.free()

	subs.queue_free()
	await get_tree().process_frame
	print("")
	if _fails.is_empty():
		print("document_publish_check: ALL OK")
		get_tree().quit(0)
		return
	for f: Variant in _fails:
		print("document_publish_check: FAIL - ", f)
	print("document_publish_check: %d FAILED" % _fails.size())
	get_tree().quit(1)


func _ok(cond: bool, msg: String) -> void:
	if not cond:
		_fails.append(msg)
