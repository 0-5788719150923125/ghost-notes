extends FormatPart
class_name ScreensPart

## ScreensPart - what a world's little screens show over show time (next/formats_as_data.md): each the last picture a `picture`
## act pinned to it (`key`, a clip's where it names one), or the world itself live (`live`), until the next there, or dark after
## an `off`
## - waking as a picture lands and going down as it goes. The format asks what a screen shows and since when ([method shown_at])
## and lights its glass with it; the eye turns to a picture landing and a screen going dark ([method looks_for]).
##
## Test: tests/dispatch/dispatch_check.gd (the Dispatch desk's screens).

const FIELDS := {
	"unseen": {"label": "Not looked at", "type": "list", "default": ["tablet"],
		"blurb": "Screens the eye never turns to for what lands on them (one that is its own thing's to show)."},
	"landed": {"label": "Landed", "type": "num", "default": 3.5,
		"blurb": "How long the eye stays on a screen after a picture lands on it (seconds past its act)."},
	"dark": {"label": "Gone dark", "type": "num", "default": 1.0,
		"blurb": "How long the eye stays on a screen after it goes dark (seconds past its act)."},
}


## What screen [param key] shows at [param t]: `{shown, since}` - `shown` a picture's key (`clip:KEY` for a moving one), `live`,
## or "" for nothing; `since` how long it has shown it (negative: how long since it went dark; INF: never anything).
func shown_at(key: String, t: float) -> Dictionary:
	var plan := format.act_plan() if format != null else {}
	var acts: Array = plan.get("acts", [])
	var t0s: PackedFloat32Array = plan.get("t0", PackedFloat32Array())
	var shown := ""
	var since := INF
	for i in acts.size():
		var a: Dictionary = acts[i]
		if t0s[i] > t or t0s[i] == INF or String(a.get("screen", "")) != key:
			continue
		match String(a["kind"]):
			"picture":
				shown = ("clip:" if a.has("clip") else "") + String(a["key"])
				since = t - t0s[i]
			"live":
				shown = "live"
				since = t - t0s[i]
			"off":
				shown = ""
				since = -(t - t0s[i])
	return {"shown": shown, "since": since}


## The eye on a screen as a picture lands on it or it goes dark (unless `unwatched`, or a screen of `unseen`).
func looks_for(i: int, spot: Callable) -> Array:
	var plan := format.act_plan() if format != null else {}
	var acts: Array = plan.get("acts", [])
	var t0s: PackedFloat32Array = plan.get("t0", PackedFloat32Array())
	var sps: PackedFloat32Array = plan.get("sp", PackedFloat32Array())
	if i >= acts.size() or t0s[i] == INF:
		return []
	var a: Dictionary = acts[i]
	var kind := String(a["kind"])
	if not kind in ["off", "picture", "live"] or (setting("unseen") as Array).has(String(a["screen"])) \
			or bool(a.get("unwatched", false)):
		return []
	var e := t0s[i] + float(a["len"]) / sps[i]
	return [{"t0": t0s[i], "t1": e + float(setting("dark") if kind == "off" else setting("landed")),
		"spot": spot.call(String(a["screen"]), 0.0)}]
