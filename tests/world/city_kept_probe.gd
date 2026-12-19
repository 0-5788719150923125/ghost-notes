extends Node

## Not a test. A real episode's city built in one piece (on the app's thread: a worker's takes many times as long), then by stages
## with nothing kept and by stages opened from the disk, each on a worker as the app builds it, and all that each holds compared
## ([CityLines]): where a stage's key or its kept form misses something, the lines that differ are said. What is kept goes to a
## folder of its own under `--out`, emptied first.
##
##   GHOST_PROBE_GPU=1 tests/run_boot_probe.sh tests/world/city_kept_probe.gd 300 --dir=<an episode's folder> [--out=dist/city_kept/e] \
##       [--ways=plain,plain again,cold,warm] [--serve=<ms of each frame given to the workers>]

const CityLines := preload("res://tests/world/city_lines.gd")

var _wrong := 0


func _ready() -> void:
	_run.call_deferred()


func _arg(key: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + key + "="):
			return a.substr(key.length() + 3)
	return fallback


func _run() -> void:
	var dir := _arg("dir", "")
	var out := ProjectSettings.globalize_path("res://".path_join(_arg("out", "dist/city_kept/e")))
	Files.remove_tree(out)
	KeptStages.moved = out
	CityStages.code_said = "city_kept_probe"
	var own: Variant = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join("own.json")))
	var makes: Dictionary = ((own as Dictionary)["rows"] as Dictionary)["set.makes"]
	var lines := {}
	for way: String in _arg("ways", "plain,cold,warm").split(","):
		DistributedPart.staged = way in ["cold", "warm"]
		var got := {}
		var from := Time.get_ticks_msec()
		var make := func() -> void:
			got["city"] = DistributedPart.built(dir.path_join("distributions.json"), dir.path_join("plan.json"), makes, 368564)
		if DistributedPart.staged:
			var task := WorkerThreadPool.add_task(make)
			while not WorkerThreadPool.is_task_completed(task):
				Workers.serve(float(_arg("serve", "6")))
				await get_tree().process_frame
			WorkerThreadPool.wait_for_task_completion(task)
		else:
			make.call()
		var took := Time.get_ticks_msec() - from
		var city: Dictionary = got["city"]
		lines[way] = CityLines.of(city)
		print("city_kept_probe: %-12s %6.1f s, %d copies, through %s, %d lines, problems %s"
			% [way, took * 0.001, int(city["count"]),
			city.has("through"), (lines[way] as PackedStringArray).size(), city["problems"]])
		if city.get("graph") is KeptStages:
			var took_of: Dictionary = (city["graph"] as KeptStages).took
			var slow := took_of.keys()
			slow.sort_custom(func(a: String, b: String) -> bool: return int(took_of[a]) > int(took_of[b]))
			print("city_kept_probe: slowest stages (ms) %s" % ", ".join(slow.slice(0, 14).map(
				func(n: String) -> String: return "%s %d" % [n, took_of[n]])))
		if city.has("keeps"):
			var keep := WorkerThreadPool.add_task(city["keeps"] as Callable)
			while not WorkerThreadPool.is_task_completed(keep):
				await get_tree().process_frame
			WorkerThreadPool.wait_for_task_completion(keep)
		if way != "plain":
			var off := CityLines.differ(lines["plain"], lines[way], 8)
			_wrong += 0 if off.is_empty() else 1
			print("city_kept_probe: %s is %s"
				% [way, "the plain build's city" if off.is_empty() else "ANOTHER:\n   " + "\n   ".join(off)])
		for w: Variant in [city.get("through"), city]:
			if w is Dictionary:
				((w as Dictionary)["root"] as Node).free()
	print("city_kept_probe: %s" % ("ALL THE SAME" if _wrong == 0 else "%d DIFFER" % _wrong))
	get_tree().quit(1 if _wrong > 0 else 0)
