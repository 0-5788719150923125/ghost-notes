extends RefCounted
class_name Clock

## Clock - how the app tells the time: m:ss, h:mm:ss past an hour, whole seconds. The transport's rail, every timeline's ruler and
## playhead ([TimelineView]), an episode's chapters and an agent's progress all say it this one way, and a time typed is read back
## the same way ([method parse]). Names no autoload, so a test run without the app reads it too.


## [param t] seconds as the clock says it (a negative time is 0:00).
static func text(t: float) -> String:
	var s := maxi(int(t), 0)
	if s >= 3600:
		return "%d:%02d:%02d" % [s / 3600, (s / 60) % 60, s % 60]
	return "%d:%02d" % [s / 60, s % 60]


## [param t] seconds as the clock says it, to a tenth: when a cut comes.
static func fine(t: float) -> String:
	var tenths := maxi(roundi(t * 10.0), 0)
	return "%s.%d" % [text(tenths / 10), tenths % 10]


## [param s] read as the clock says a time ("1:30", "1:02:03") or as seconds ("90", "12.5"): its seconds, -1 where it says no
## time.
static func parse(s: String) -> float:
	var parts := s.strip_edges().split(":")
	if parts.size() > 3:
		return -1.0
	var t := 0.0
	for p in parts:
		var q := p.strip_edges()
		if not q.is_valid_float() or float(q) < 0.0:
			return -1.0
		t = t * 60.0 + float(q)
	return t
