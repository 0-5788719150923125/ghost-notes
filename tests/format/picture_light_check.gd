extends SceneTree

## Every format says how lit it has the picture as the show fades ([method Format.picture_light]), so the look laid over the
## finished frame fades with it ([method Filters.light]):
##   godot --headless --path . --script tests/format/picture_light_check.gd
##
## Each format that applies the whole-show fade itself is made from its definition, mounted and advanced at show time 0, where it
## must be black. The control: at the middle of a long show the same format is whole. One that leaves the fade to the Director is
## read off the scenes there, and is left out here; so is the Likeness, which with no actor made shows what is missing, unfaded.

class PinnedFeed extends ShowFeed:
	var t := 0.0

	func show_time() -> float:
		return t

	func show_length() -> float:
		return 600.0


var _fails: Array = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var own := 0
	for key: String in Format.REGISTRY:
		var made: Format = Format.make(key)
		if not made.owns_bookend() or key == "likeness":
			made.free()
			continue
		own += 1
		var feed := PinnedFeed.new()
		root.add_child(feed)
		var st := SubViewport.new()
		root.add_child(st)
		made.feed = feed
		made.mount(st)
		made.advance(AudioFeatures.new(), 1.0 / 60.0, 0.0)
		var first := made.picture_light()
		feed.t = 300.0
		made.advance(AudioFeatures.new(), 1.0 / 60.0, 1.0)
		var up := made.picture_light()
		print("  %-10s %.3f at the first frame, %.3f in the middle" % [key, first, up])
		if first > 0.001:
			_fails.append("%s says its picture is %.3f lit at the first frame" % [key, first])
		if up < 0.999:
			_fails.append("control: %s says its picture is %.3f lit in the middle" % [key, up])
		made.release()
		st.queue_free()
		feed.queue_free()
		await process_frame
	if own < 5:
		_fails.append("only %d formats have the fade themselves" % own)
	for f: Variant in _fails:
		printerr("FAIL: ", f)
	print("picture_light_check: %s" % ("ALL OK" if _fails.is_empty() else "%d FAILED" % _fails.size()))
	quit(0 if _fails.is_empty() else 1)
