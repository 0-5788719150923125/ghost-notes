extends FormatPart
class_name StatesPart

## StatesPart - things in a world switched between named states by acts (next/bespoke.md): a lamp on and off, a switch thrown to a
## side, the grid taken down and brought back - each a row of its `states` setting, keyed by the act and the script mark that set
## it (`<!-- lamp: off -->`). A state's value eases from where it was to its word's value over `fade`, from a moment `at` into its
## act; it is fed to its role by name ([method feeds], what the prop's own parts do with it is the prop's data, [PropRig]), heard
## where its role stands as it changes ([method sounds]), and looked at for a beat ([method looks_for]). A row marked `grid` is
## the power the world runs on: what [method Format.grid] reads, every thing's power but its `battery`'s ([method pose]).
##
## Test: tests/world/states_unit.gd (the law and the marks); tests/legacy/bespoke/dispatch_check.gd (the Dispatch desk's lamp,
## switch and grid).

const FIELDS := {
	"states": {"label": "States", "type": "map", "default": {}, "of": STATE,
		"blurb": "Each state by the act and mark that set it -> its row ([constant STATE]): its role, the feed, the words it may be said in and each one's value, when and how it changes, what is heard and looked at."},
}

## A state's row: `values` (each word it may be said in -> its value, `*` any other word) or `from` (a field of its act its value
## is read from), one at least.
const STATE := {"type": "record", "fields": {
	"role": {"type": "ref", "to": "roles", "default": "",
		"blurb": "The thing it is fed to, heard from and looked at ([method Format.where]); the state's own key where empty."},
	"feed": {"type": "key", "default": "", "blurb": "The name its value is fed to its role by; nothing is fed where empty."},
	"values": {"type": "map", "of": {"type": "signed"}, "default": {}, "blurb": "Each word -> its value."},
	"from": {"type": "key", "default": "",
		"blurb": "A field of its act its value is read from (a bearing, a time), times `scale`; its word's value where empty."},
	"scale": {"type": "number", "default": 1.0, "blurb": "What `from`'s number is multiplied by."},
	"rest": {"type": "text", "default": "", "blurb": "The word it stands at before any act (the first of `values` where empty)."},
	"at": {"type": "seconds", "default": 0.0, "blurb": "How far into its act it changes (at speed 1)."},
	"fade": {"type": "seconds", "default": 0.1, "blurb": "How long it takes to change."},
	"ease": {"type": "choice", "options": ["linear", "out"], "default": "linear",
		"blurb": "How it changes: `linear`, or `out` (quick, then settling)."},
	"flicker": {"type": "hertz", "default": 0.0,
		"blurb": "Strobes this many times a second while it falls (a tube's picture collapsing); 0 none."},
	"sounds": {"type": "map", "of": {"type": "key"}, "default": {},
		"blurb": "Each word -> the sound heard as it changes to that word, `*` any other."},
	"spans": {"type": "map", "of": {"type": "key"}, "default": {},
		"blurb": "Each word -> what goes on heard while it stands at that word (until it changes)."},
	"look": {"type": "key", "default": "",
		"blurb": "The spot the eye turns to as it changes (its role's where empty; `home`, the whole view)."},
	"hold": {"type": "seconds", "default": 1.5, "blurb": "How long past its act the eye stays."},
	"pause": {"type": "seconds", "default": 1.0, "blurb": "The voice's rest at its mark."},
	"share": {"type": "key", "default": "",
		"blurb": "A question asked of the format whose answer scales its feed ([method Format.asked])."},
	"powered": {"type": "toggle", "default": false, "blurb": "Its feed scaled by the grid ([method Format.grid])."},
	"grid": {"type": "toggle", "default": false, "blurb": "The world's power: every thing's power, and what the grid is."},
	"battery": {"type": "list", "of": {"type": "ref", "to": "roles"}, "default": [],
		"blurb": "With `grid`: the roles that run on their own batteries."},
	"keeps": {"type": "toggle", "default": false,
		"blurb": "The thing it is acted on is in use, never taken off ([method works])."},
}}

enum Ease { LINEAR, OUT }

## A row of [constant ROW], compiled once ([method _take_settings]), and its changes found in the acts ([method took]).
class State:
	var key := ""
	var role := ""
	var feed := ""
	var values := {}
	var from := ""
	var scale := 1.0
	var rest := 0.0
	var at := 0.0
	var fade := 0.1
	var ease := Ease.LINEAR
	var flicker := 0.0
	var sounds := {}
	var spans := {}
	var look := ""
	var hold := 1.5
	var share := ""
	var powered := false
	var grid := false
	var battery := PackedStringArray()
	var acts := PackedInt32Array()       # its acts, in order
	var targets := PackedFloat32Array()  # ...each one's value
	var words := PackedStringArray()     # ...and the word it was said in

	## The value word [param w] stands for (`*`'s where it is not one of its own; NAN where neither).
	func value_of(w: String) -> float:
		for k: Variant in values:
			if String(k).to_lower() == w.to_lower():
				return float(values[k])
		return float(values["*"]) if values.has("*") else NAN

	## What [param by] says for word [param w] (`*`'s where it has none of its own), "" for nothing.
	func said_for(by: Dictionary, w: String) -> String:
		for k: Variant in by:
			if String(k).to_lower() == w.to_lower():
				return String(by[k])
		return String(by.get("*", ""))


var _states: Array[State] = []
var _by_kind := {}               # an act's kind -> its State
var _grid: State = null
var _taken := false


func settings_changed() -> void:
	_taken = false


## Each row compiled into a [State], its changes kept where the acts were already read.
func _take_settings() -> void:
	_taken = true
	_states.clear()
	_by_kind.clear()
	_grid = null
	var rows: Dictionary = setting("states")
	for k: Variant in rows:
		var s := compile(String(k), rows[k] as Dictionary)
		if s == null:
			continue
		_states.append(s)
		_by_kind[s.key] = s
		if s.grid:
			_grid = s
	_index()


## Row [param row] of state [param key] as a [State], its row's defaults under it ([constant STATE]); null (said) where it
## names neither values nor a field to read. A field the row has not is the definition's check's ([method Format.problems]).
static func compile(key: String, given: Dictionary) -> State:
	var row: Dictionary = Schema.filled(given, STATE)
	var values: Variant = row.get("values", {})
	var from := String(row.get("from", ""))
	if not (values is Dictionary) or ((values as Dictionary).is_empty() and from.is_empty()):
		push_error("StatesPart: state '%s' names no values" % key)
		return null
	var s := State.new()
	s.key = key
	s.role = String(row["role"]) if not String(row["role"]).is_empty() else key
	s.feed = String(row["feed"])
	s.values = values
	s.from = from
	s.scale = float(row["scale"])
	var rest := String(row["rest"])
	var first := String((values as Dictionary).keys()[0]) if not (values as Dictionary).is_empty() else ""
	s.rest = s.value_of(rest if not rest.is_empty() else first) if not (values as Dictionary).is_empty() else \
		(rest.to_float() if rest.is_valid_float() else 0.0)
	if is_nan(s.rest):
		s.rest = 0.0
	s.at = float(row["at"])
	s.fade = maxf(float(row["fade"]), 0.001)
	s.ease = Ease.OUT if String(row["ease"]) == "out" else Ease.LINEAR
	s.flicker = float(row["flicker"])
	s.sounds = row["sounds"]
	s.spans = row["spans"]
	s.look = String(row["look"])
	s.hold = float(row["hold"])
	s.share = String(row["share"])
	s.powered = bool(row["powered"])
	s.grid = bool(row["grid"])
	for r: Variant in row["battery"]:
		s.battery.append(String(r))
	return s


## The script read ([method Format.part_took]): which acts change each state.
func took(_parsed: Dictionary, _seed: int, _fresh: bool) -> void:
	if not _taken:
		_take_settings()
	else:
		_index()


func _index() -> void:
	index_acts(_by_kind, format.held_plan().acts if format != null else [])


## Each state of [param by_kind] (an act's kind -> its [State]) told which of [param acts] change it, and to what: its word's
## value, or the number in the act's field its row reads (`from`).
static func index_acts(by_kind: Dictionary, acts: Array) -> void:
	for k: Variant in by_kind:
		var st: State = by_kind[k]
		st.acts = PackedInt32Array()
		st.targets = PackedFloat32Array()
		st.words = PackedStringArray()
	for i in acts.size():
		var a: Dictionary = acts[i]
		var s: State = by_kind.get(String(a["kind"]))
		if s == null:
			continue
		var w := String(a.get("said", ""))
		var v := s.value_of(w) if s.from.is_empty() else _number(a.get(s.from), s.scale)
		if is_nan(v):
			continue
		s.acts.append(i)
		s.targets.append(v)
		s.words.append(w)


## [param v], a field of an act, as a state's number times [param scale]: NAN where it is none.
static func _number(v: Variant, scale: float) -> float:
	if v is float or v is int:
		return float(v) * scale
	if v is String and (v as String).is_valid_float():
		return (v as String).to_float() * scale
	return NAN


func _ready_states() -> void:
	if not _taken:
		_take_settings()


## When state [param s]'s [param n]th act changes it, at its placing now (INF until placed).
static func change_at(s: State, n: int, plan: Format.ActPlan) -> float:
	var i := s.acts[n]
	return plan.t0[i] + s.at / plan.sp[i] if i < plan.t0.size() and plan.t0[i] < INF else INF


## State [param s]'s value at [param t]: from its rest through each change gone by, each eased from where the last left it;
## strobing while it falls where it flickers and [param flicker] lets it.
static func value_in(s: State, t: float, plan: Format.ActPlan, flicker := true) -> float:
	var v := s.rest
	for n in s.acts.size():
		var at := change_at(s, n, plan)
		if at > t:
			continue
		var u := clampf((t - at) / s.fade, 0.0, 1.0)
		var from := v
		v = lerpf(from, s.targets[n], 1.0 - (1.0 - u) * (1.0 - u) if s.ease == Ease.OUT else u)
		if flicker and s.flicker > 0.0 and u < 1.0 and s.targets[n] < from:
			v *= 0.5 + 0.5 * float(fposmod((t - at) * s.flicker, 1.0) < 0.65)
	return v


## State [param key]'s value at [param t] (its rest where it has no such state).
func value_at(key: String, t: float) -> float:
	_ready_states()
	var s: State = _by_kind.get(key)
	return value_in(s, t, format.held_plan()) if s != null else 0.0


## How much power the world has at [param t] (0 to 1, whole where no state is the grid), [param flicker] off for a glass that
## takes it steady: what [method Format.grid] reads.
func power_at(t: float, flicker := true) -> float:
	_ready_states()
	return value_in(_grid, t, format.held_plan(), flicker) if _grid != null else 1.0


## Whether the grid is coming back at [param t]: the last of its changes gone by raises it and it is still rising.
func rising(t: float) -> bool:
	_ready_states()
	if _grid == null:
		return false
	var plan := format.held_plan()
	var up := false
	var was := _grid.rest
	for n in _grid.acts.size():
		var at := change_at(_grid, n, plan)
		if at > t:
			continue
		up = _grid.targets[n] > was and t - at < _grid.fade
		was = _grid.targets[n]
	return up


## What it feeds its things at [param t]: each state with a feed, by its name, on its role - scaled by its share and the grid
## where it says so.
func feeds(t: float) -> Dictionary:
	_ready_states()
	var plan := format.held_plan()
	var out := {}
	for s in _states:
		if s.feed.is_empty():
			continue
		var v := value_in(s, t, plan)
		if not s.share.is_empty():
			v *= float(format.asked(s.share, [], 1.0))
		if s.powered:
			v *= format.grid(t)
		var fed: Dictionary = out.get(s.role, {})
		fed[s.feed] = v
		out[s.role] = fed
	return out


## Each change heard where its role stands (its word's sound), and what goes on while it stands at a word (its span, until it
## changes again).
func sounds() -> Array:
	_ready_states()
	var plan := format.held_plan()
	var out: Array = []
	for s in _states:
		var where := format.where(s.role) if format != null else Vector3.ZERO
		for n in s.acts.size():
			var at := change_at(s, n, plan)
			if at == INF:
				continue
			var what := s.said_for(s.sounds, s.words[n])
			if not what.is_empty():
				out.append({"t": at, "what": what, "at": where})
			var span := s.said_for(s.spans, s.words[n])
			if not span.is_empty():
				var until := change_at(s, n + 1, plan) if n + 1 < s.acts.size() else INF
				out.append({"t": at, "t1": until if until < INF else at + 1e6, "kind": span})
	return out


## The eye on act [param i]'s state as it changes, and for its hold.
func looks_for(i: int, spot: Callable) -> Array:
	var plan := format.held_plan()
	if i >= plan.acts.size() or i >= plan.t0.size() or plan.t0[i] == INF:
		return []
	var a: Dictionary = plan.acts[i]
	var key := look_key(a)
	if key.is_empty():
		return []
	var s: State = _by_kind[String(a["kind"])]
	return [{"t0": plan.t0[i], "t1": plan.t0[i] + float(a["len"]) / plan.sp[i] + s.hold, "spot": spot.call(key, 0.0)}]


## What act [param a] turns the eye to (a spot's key), "" for one not a state's: its look, else its role.
func look_key(a: Dictionary) -> String:
	_ready_states()
	var s: State = _by_kind.get(String(a["kind"]))
	if s == null:
		return ""
	return s.look if not s.look.is_empty() else s.role


# --- the grid's things ([method stood]) -----------------------------------------------------------------------------------------

var _rigs := {}                 # every thing the set stood, by its key
var _cards: Array = []          # the cards the grid lights (a dial, a meter) and how bright at full power
var _card_glow := 0.0


func stood(on: Dictionary) -> void:
	_rigs = on.get("rigs", {})
	var made: Dictionary = on.get("generated", {})
	_cards = made.get("lit_cards", [])
	_card_glow = float(made.get("card_glow", 0.0))


## Everything on the grid at the power it has at [param t] ([method PropRig.set_power]): its lights and glowing parts, the cards
## it lights. What runs on its batteries stays lit, and a screen a film plays on at the film's (its `film_power`, [method
## Format.asked]).
func pose(t: float) -> void:
	_ready_states()
	if _grid == null:
		return
	var now := power_at(t)
	for k: Variant in _rigs:
		if String(k) in _grid.battery:
			continue
		(_rigs[k] as PropRig).set_power(maxf(now, float(format.asked("film_power", [String(k)], 0.0))))
	for card: Variant in _cards:
		if card != null and (card as MeshInstance3D).material_override is StandardMaterial3D:
			((card as MeshInstance3D).material_override as StandardMaterial3D).emission_energy_multiplier = _card_glow * now


## State [param key]'s row as format [param format_key]'s definition writes it ({} where it has none).
static func row_in(format_key: String, key: String) -> Dictionary:
	for p: Variant in (Format.REGISTRY.get(format_key, {}) as Dictionary).get("parts", []):
		if p is Dictionary and String((p as Dictionary).get("part", "")) == "states":
			var rows: Dictionary = ((p as Dictionary).get("settings", {}) as Dictionary).get("states", {})
			return rows.get(key, {})
	return {}


# --- in a script ([ScriptWalk]) -----------------------------------------------------------------------------------------------

## The marks its settings name ([method ScriptGrammar.marks_of]): one for each state, by its key.
static func marks_named(settings: Dictionary) -> Dictionary:
	var out := {}
	for k: Variant in settings.get("states", {}):
		out[String(k)] = "mark_state"
	return out


## A state's mark ([ScriptWalk]): its act, said in one of its words, the voice resting for it.
static func mark_state(c: ScriptWalk, blk: Dictionary, _bi: int) -> void:
	var verb := String(blk["verb"])
	var arg := String(blk["arg"])
	var at := c.spoken.size()
	var rows: Dictionary = (c.part_settings.get("states", {}) as Dictionary).get("states", {})
	var row: Dictionary = {}
	for k: Variant in rows:
		if String(k).replace(" ", "") == verb:
			row = rows[k]
			verb = String(k)
	var said := arg.strip_edges()
	var s := compile(verb, row)
	if s == null:
		return
	if is_nan(s.value_of(said)):
		c.warnings.append("%s: %s - one of %s" % [verb, said, ", ".join(PackedStringArray(s.values.keys()))])
		return
	var pause := float(row.get("pause", STATE["fields"]["pause"]["default"]))
	c.act(at, {"kind": verb, "said": said, "role": s.role, "keeps": bool(row.get("keeps", false))}, pause, pause)


## The spare things a read script [param parsed] works, which cannot be taken off ([method ScriptWalk.works_of]): each role a
## state that `keeps` is acted on.
static func works(_settings: Dictionary, parsed: Dictionary) -> Dictionary:
	var out := {}
	for a: Variant in parsed.get("actions", []):
		if bool((a as Dictionary).get("keeps", false)):
			out[String((a as Dictionary)["role"])] = true
	return out
