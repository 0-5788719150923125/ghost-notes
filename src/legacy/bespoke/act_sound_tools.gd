extends AgentToolset
class_name ActSoundTools

## ActSoundTools - what the Refine of one of a show's sounds hears it by, beside the text's own tools ([TextTools]: its knobs,
## [SoundClasses], [ActTune]): LISTEN - the acts that call it made again with its knobs as they stand, the first [constant
## WINDOWS] windows of its calls made by the music host ([ContactSounds]) and told back as numbers, the whole sound's and each
## layer's (contact.py's `heard`, written beside each window). A sound is heard, never guessed: the writer listens before and
## after a change. What it reads of the tool is rules/sound/act_listen.yaml's.

const RULES := "sound/act_listen"
const TOOLS := {
	"listen": {"writes": "nothing", "by": "_listen"},
}
## How many of its calls' windows are heard (each [constant ContactSounds.WINDOW] s), how long a listen waits for them (s), and
## how often it looks (s).
const WINDOWS := 2
const WAIT := 240.0
const STEP := 0.25

## The text's own tools: read, edit, write.
var text: TextTools
## The sound as it stands: `func(windows: int) -> Dictionary` ([method WorldRows.sound_heard]).
var heard_now: Callable


func instructions() -> String:
	return text.instructions() + " " + say("instructions")


func _beside_tools() -> Object:
	return text


func _listen() -> Dictionary:
	var tree := Engine.get_main_loop() as SceneTree
	var waited := 0.0
	while tree != null and waited < WAIT:
		var st: Dictionary = heard_now.call(WINDOWS) if heard_now.is_valid() else {"state": "gone"}
		match String(st.get("state", "")):
			"made":
				return {"text": heard_text(st)}
			"failed":
				return {"error": reply("unmade", {"why": String(st.get("why", ""))})}
			"gone":
				return {"error": reply("closed")}
		await tree.create_timer(STEP).timeout
		waited += STEP
	return {"error": reply("slow")}


## What sound heard [param st] (`{heard: [each window's heard], windows: seconds in all}`) sounds like, in the rules' words: the
## whole sound's loudness and each layer's, its windows taken together (their power averaged, the loudest the loudest).
func heard_text(st: Dictionary) -> String:
	var secs := 0.0
	var power := 0.0
	var frames := 0
	var loudest := -120.0
	var by := {}                     # layer -> {p (power, seconds weighted), secs, loudest, bright (power weighted), lo, hi}
	for h: Variant in st.get("heard", []):
		var hd: Dictionary = h if h is Dictionary else {}
		var s := float(hd.get("seconds", 0.0))
		secs += s
		for fr: Variant in hd.get("frames", []):
			var p := (_power(float(fr[1])) + _power(float(fr[2]))) * 0.5
			power += p
			frames += 1
			loudest = maxf(loudest, _db(p))
		var layers: Dictionary = hd.get("layers", {})
		for k: Variant in layers:
			var l: Dictionary = layers[k]
			var p := _power(float(l.get("db", -120.0)))
			var b: Dictionary = by.get(k, {"p": 0.0, "secs": 0.0, "loudest": -120.0, "bright": 0.0, "lo": INF, "hi": 0.0})
			b["p"] = float(b["p"]) + p * s
			b["secs"] = float(b["secs"]) + s
			b["bright"] = float(b["bright"]) + float(l.get("brightness_hz", 0.0)) * p * s
			b["loudest"] = maxf(float(b["loudest"]), float(l.get("loudest_db", -120.0)))
			var band: Array = l.get("band_hz", [0, 0])
			b["lo"] = minf(float(b["lo"]), float(band[0]))
			b["hi"] = maxf(float(b["hi"]), float(band[1]))
			by[k] = b
	var top := -120.0
	for k: Variant in by:
		top = maxf(top, _db(float(by[k]["p"]) / maxf(float(by[k]["secs"]), 1e-9)))
	var told: Array = []
	for k: Variant in by:
		var b: Dictionary = by[k]
		var db := _db(float(b["p"]) / maxf(float(b["secs"]), 1e-9))
		told.append({"layer": k, "db": "%.0f" % db, "loudest": "%.0f" % float(b["loudest"]),
			"bright": "%d" % roundi(float(b["bright"]) / maxf(float(b["p"]), 1e-30)), "lo": "%d" % roundi(float(b["lo"])),
			"hi": "%d" % roundi(float(b["hi"])), "under": "%.0f" % (top - db)})
	return say("heard", {"seconds": "%.0f" % secs, "windows": "%.0f" % float(st.get("windows", secs)),
		"average": "%.0f" % _db(power / maxf(float(frames), 1.0)), "loudest": "%.0f" % loudest, "layers": told})


static func _power(db: float) -> float:
	return pow(10.0, db / 10.0)


static func _db(p: float) -> float:
	return 10.0 * log(maxf(p, 1e-12)) / log(10.0)
