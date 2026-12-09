extends FormatPart
class_name ScreensPart

## ScreensPart - what a world's little screens show over show time (next/formats_as_data.md): each the last picture a `picture`
## act pinned to it (`key`, a clip's where it names one), or the world itself live (`live`), until the next there, or dark after
## an `off`
## - waking as a picture lands and going down as it goes. The format asks what a screen shows and since when ([method shown_at])
## and lights its glass with it; the eye turns to a picture landing and a screen going dark ([method looks_for]).
##
## Test: tests/legacy/bespoke/dispatch_check.gd (the Dispatch desk's screens).

const FIELDS := {
	"unseen": {"label": "Not looked at", "type": "list", "of": {"type": "ref", "to": "roles"}, "default": ["tablet"],
		"blurb": "Screens the eye never turns to for what lands on them (one that is its own thing's to show)."},
	"landed": {"label": "Landed", "type": "seconds", "default": 3.5,
		"blurb": "How long the eye stays on a screen after a picture lands on it (seconds past its act)."},
	"dark": {"label": "Gone dark", "type": "seconds", "default": 1.0,
		"blurb": "How long the eye stays on a screen after it goes dark (seconds past its act)."},
}


## What screen [param key] shows at [param t]: `{shown, since}` - `shown` a picture's key (`clip:KEY` for a moving one), `live`,
## or "" for nothing; `since` how long it has shown it (negative: how long since it went dark; INF: never anything).
func shown_at(key: String, t: float) -> Dictionary:
	_shown(key, t)
	return {"shown": _on_shown, "since": _on_since}


## [method shown_at] into [member _on_shown] and [member _on_since], the acts as a frame reads them ([method _index]).
func _shown(key: String, t: float) -> void:
	var plan := format.held_plan() if format != null else Format.ActPlan.new()
	if _acts_changed(plan.acts):
		_index(plan.acts)
	var t0s := plan.t0
	var shown := ""
	var since := INF
	for i in _ix_n:
		if t0s[i] > t or t0s[i] == INF or _ix_screen[i] != key:
			continue
		match _ix_kind[i]:
			Act.PICTURE:
				shown = _ix_shown[i]
				since = t - t0s[i]
			Act.LIVE:
				shown = "live"
				since = t - t0s[i]
			Act.OFF:
				shown = ""
				since = -(t - t0s[i])
	_on_shown = shown
	_on_since = since


## The acts as a frame reads them ([method _index]): each one's kind, its screen, and what a picture shows (`clip:KEY` for a
## moving one).
enum Act { OTHER, PICTURE, LIVE, OFF }
var _ix_of: Variant = null
var _ix_n := 0
var _ix_kind := PackedByteArray()
var _ix_screen := PackedStringArray()
var _ix_shown := PackedStringArray()
var _on_shown := ""
var _on_since := INF


func _acts_changed(acts: Array) -> bool:
	return not is_same(acts, _ix_of) or acts.size() != _ix_n


func _index(acts: Array) -> void:
	_ix_of = acts
	_ix_n = acts.size()
	_ix_kind.resize(_ix_n)
	_ix_screen.resize(_ix_n)
	_ix_shown.resize(_ix_n)
	for i in _ix_n:
		var a: Dictionary = acts[i]
		var kind := Act.OTHER
		match String(a["kind"]):
			"picture": kind = Act.PICTURE
			"live": kind = Act.LIVE
			"off": kind = Act.OFF
		_ix_kind[i] = kind
		_ix_screen[i] = String(a.get("screen", ""))
		_ix_shown[i] = ("clip:" if a.has("clip") else "") + String(a["key"]) if kind == Act.PICTURE else ""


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


# --- in a script ([ScriptWalk]) -----------------------------------------------------------------------------------------------

## The blocks of a script this part answers ([ScriptWalk]).
const BLOCKS := {"image": "on_image", "video": "on_video"}
## The marks of a script this part answers ([ScriptWalk]).
const MARKS := {"off": "mark_off", "live": "mark_live", "/image": "mark_end_image"}
## The others: a screen going dark, a look, the switch thrown, a picture landing on a screen.
const OFF := 0.5
const PICTURE := 1.6
## Does a picture over the whole screen end at spoken word [param at] (its `/image` just before), so the next begins on
## it - a dissolve, the desk never seen between?
static func _ends_at(spans: Array, at: int) -> bool:
	return not spans.is_empty() and int((spans.back() as Dictionary)["to"]) == at
## Picture action [param pic] as its mark's parentheses tell it ([param told], [method ScriptWalk.pinned]): [constant
## ScriptWalk.UNWATCHED] kept on it; any other word warned of, [param mark] saying where.
static func _tell(pic: Dictionary, told: PackedStringArray, mark: String, warnings: PackedStringArray) -> Dictionary:
	for w in told:
		if String(w) == ScriptWalk.UNWATCHED:
			pic[ScriptWalk.UNWATCHED] = true
		else:
			warnings.append("%s, %s): a picture on a screen is told %s, or nothing" % [mark, w, ScriptWalk.UNWATCHED])
	return pic
## The screens a picture may be pinned to, each a thing on the desk ([DispatchSet]); a film plays on them or on the terminal.
const SCREENS := ["feed", "satellite", "tv"]


## The `image` block ([ScriptWalk]).
static func on_image(c: ScriptWalk, blk: Dictionary, _bi: int) -> void:
	var where := String(blk["where"])
	var prompt := String(blk["prompt"])
	if where == "full":
		for w: Variant in blk["told"]:
			c.warnings.append("image (full, %s): only a picture on a screen of the desk (%s) is told anything"
				% [w, ", ".join(PackedStringArray(SCREENS))])
		var blend := c.open_image >= 0
		if c.open_image >= 0:
			(c.spans[c.open_image] as Dictionary)["to"] = c.spoken.size()
		c.spans.append({"kind": "image", "key": Manuscript.image_key(prompt), "prompt": prompt,
			"from": c.spoken.size(), "to": -1, "blend": blend or _ends_at(c.spans, c.spoken.size()), "acts": c.actions.size(),
			"gap": c.gap, "in_gap": c.gap.size()})
		c.open_image = c.spans.size() - 1
	else:
		c.act(c.spoken.size(), _tell({"kind": "picture", "screen": where,
			"key": Manuscript.image_key(prompt), "prompt": prompt}, blk["told"], "image (%s" % where, c.warnings),
				PICTURE, PICTURE)

## The `video` block ([ScriptWalk]).
static func on_video(c: ScriptWalk, blk: Dictionary, _bi: int) -> void:
	var where := String(blk["where"])
	if not where in SCREENS:
		c.warnings.append("video (%s): a clip plays on a screen of the desk (%s)"
			% [where, ", ".join(PackedStringArray(SCREENS))])
		return
	var prompt := String(blk["prompt"])
	c.act(c.spoken.size(),
		_tell({"kind": "picture", "screen": where, "key": Manuscript.image_key(prompt),
		"prompt": prompt, "clip": String(blk["file"])}, blk["told"], "video (%s" % where, c.warnings), PICTURE, PICTURE)

## The `off` mark ([ScriptWalk]).
static func mark_off(c: ScriptWalk, _blk: Dictionary, _verb: String, arg: String, at: int) -> void:
	var screen := arg.strip_edges().to_lower()
	if not screen in SCREENS:
		c.warnings.append("off: %s is no screen" % screen)
		return
	c.act(at, {"kind": "off", "screen": screen}, OFF, OFF)

## The `live` mark ([ScriptWalk]).
static func mark_live(c: ScriptWalk, _blk: Dictionary, _verb: String, arg: String, at: int) -> void:
	var screen := arg.get_slice(",", 0).strip_edges().to_lower()
	if not screen in SCREENS and screen != "tablet":
		c.warnings.append("live: %s is no screen" % screen)
		return
	if screen == "tablet" and not c.of("tablet").get(&"tablet_up"):
		c.warnings.append("live: tablet with the tablet down")
	c.act(at, {"kind": "live", "screen": screen}, PICTURE, PICTURE)

## The `/image` mark ([ScriptWalk]).
static func mark_end_image(c: ScriptWalk, _blk: Dictionary, _verb: String, _arg: String, at: int) -> void:
	if c.open_image >= 0:
		(c.spans[c.open_image] as Dictionary)["to"] = at
		c.open_image = -1
		c.act(at, {"kind": "clear"}, FramePictures.FADE + 0.1, FramePictures.FADE + 0.1)


# --- their glass ([method stood]) -----------------------------------------------------------------------------------------------

var _glass := {}                # a screen's key -> its glass


## Each screen's glass ([constant SCREENS], each the face `screen` of the thing keyed so), as its make's face says ([Glass]).
func stood(on: Dictionary) -> void:
	_glass = {}
	for k: Variant in SCREENS:
		var m := Glass.bind(on, String(k), "screen", null)
		if m != null:
			_glass[String(k)] = m


## Screen [param key]'s glass (null where the set has no such screen). Public for a test.
func glass_of(key: String) -> ShaderMaterial:
	return _glass.get(key)


## The screens at [param t]: each the film playing on it (a film's `show_on`), else the last picture pinned to it (the format's
## `picture`, a clip's frame ([method clip_frame]), or the world live, its `live_view`), or dark after an `off`; the feed snowy
## with nothing on it (as snowy as the format's `feed_static`); each glass lit by the grid. Hands back how brightly each picture
## lights the world (`{key: {glow}}`).
func pose(t: float) -> Dictionary:
	var out := {}
	var glass_power := format.grid(t, false)
	var glass_rising := format.grid_rising(t)
	for k: Variant in _glass:
		var key := String(k)
		var m: ShaderMaterial = _glass[key]
		if bool(format.asked("show_on", [key, m, t], false)):
			out[key] = {"glow": 0.35 * float(format.asked("film_power", [key], 0.0))}
			continue
		_shown(key, t)
		var shown := _on_shown
		var since := _on_since
		var power := 1.0
		var tex: Texture2D = null
		var snowing := false
		if shown == "live":
			tex = format.asked("live_view", [], null)
		elif shown.begins_with("clip:"):
			tex = clip_frame(shown.substr(5), since)
			snowing = tex == null
		elif not shown.is_empty():
			tex = format.asked("picture", [shown], null)
		if since < 0.0:
			power = clampf(1.0 + since / 0.5, 0.0, 1.0)
		elif since < INF:
			power = clampf(since / 0.35, 0.0, 1.0)
		# which way its glass is going: the grid's, while the grid is not whole, else its own
		m.set_shader_parameter("rising", glass_rising if glass_power < 1.0 else (since >= 0.0 and since < 0.35))
		if snowing:
			# a clip not imported yet: the screen's static, never a still where a moving picture belongs
			m.set_shader_parameter("snow", 0.85)
			m.set_shader_parameter("has_face", false)
			m.set_shader_parameter("power", power * glass_power)
			m.set_shader_parameter("frame", floor(t * 24.0))
			out[key] = {"glow": (0.3 + 0.025 * sin(t * 17.0) * sin(t * 5.3)) * power}
			continue
		if key != "feed":
			m.set_shader_parameter("snow", 0.06 if tex != null and shown.begins_with("clip:") else 0.0)
			m.set_shader_parameter("frame", floor(t * 24.0))
		if key == "feed" and tex == null:
			m.set_shader_parameter("snow", 0.85)
			m.set_shader_parameter("has_face", false)
			m.set_shader_parameter("power", glass_power)
			m.set_shader_parameter("brightness", 0.5)
			m.set_shader_parameter("frame", floor(t * 24.0))
			out[key] = {"glow": 0.32 + 0.03 * sin(t * 17.0) * sin(t * 5.3)}
			continue
		if key == "feed":
			m.set_shader_parameter("snow", float(format.asked("feed_static", [], 0.12)))
			m.set_shader_parameter("brightness", 1.4)
			m.set_shader_parameter("frame", floor(t * 24.0))
		m.set_shader_parameter("has_face", tex != null)
		if tex != null:
			m.set_shader_parameter("face", tex)
		m.set_shader_parameter("power", (power if (tex != null or since < 0.0) else 0.0) * glass_power)
		out[key] = {"glow": 0.35 * power if tex != null else 0.0}
	return out

## What act [param a] turns the eye to (a spot's key), "" for one not its own: the screen a picture, the live view or an `off` is
## on, unless unwatched.
func look_key(a: Dictionary) -> String:
	if String(a["kind"]) in ["picture", "live", "off"]:
		return "" if bool(a.get(ScriptWalk.UNWATCHED, false)) else String(a.get("screen", ""))
	return ""


# --- the clips' frames ([method take_clips]) ------------------------------------------------------------------------------------

var _clips := {}                      # a clip's key -> its frames ([method Illustrations.clip_frame])
var _clip_tex := {}                   # ...and as a frame reads it ([Clip]), taken from these
var _clips_seen: Variant = null


## The clips the document names ([param clips]: key -> its frames), none shown yet.
func take_clips(clips: Dictionary) -> void:
	_clips = clips
	_clip_tex = {}


## Clip [param key]'s frame [param secs] into it, looping ([method Illustrations.clip_frame]); null until it is imported.
func clip_frame(key: String, secs: float) -> Texture2D:
	var clip: Clip = _clip_of(key)
	if clip == null or clip.frames <= 0:
		return null
	var i := posmod(int(floor(maxf(secs, 0.0) * clip.fps)), clip.frames)
	if clip.i == i:
		return clip.tex
	var img := Image.load_from_file(Illustrations.clip_frame(clip.row, i))
	if img == null or img.is_empty():
		return clip.tex
	var tex := clip.tex
	if tex != null and Vector2i(tex.get_size()) == img.get_size():
		tex.update(img)
	else:
		tex = ImageTexture.create_from_image(img)
	clip.i = i
	clip.tex = tex
	return tex


## A clip as a frame reads it: its row ([method Illustrations.clip_frame]'s), how many frames and how fast, and the frame it shows
## (-1 none yet).
class Clip:
	var row := {}
	var frames := 0
	var fps := 12.0
	var i := -1
	var tex: ImageTexture = null


## Clip [param key] ([Clip]), taken the first time it is asked; null where the document names none.
func _clip_of(key: String) -> Clip:
	if not is_same(_clips, _clips_seen):
		_clips_seen = _clips
		_clip_tex = {}
	if _clip_tex.has(key):
		return _clip_tex[key]
	var row: Dictionary = _clips.get(key, {})
	var clip: Clip = null
	if not row.is_empty():
		clip = Clip.new()
		clip.row = row
		clip.frames = int(row.get("frames", 0))
		clip.fps = float(row.get("fps", 12))
	_clip_tex[key] = clip
	return clip


## A moving picture: group 1 its screen and what it is told ([method ScriptWalk.pinned]), 2 the clip's file name, 3 its words.
const VIDEO := "^\\s*<!--\\s*video\\s*\\(\\s*([a-z]+(?:\\s*,\\s*[a-z]+)*)\\s*\\)\\s*:\\s*([^|]*?)\\s*\\|\\s*((?:(?!-->)[\\s\\S])*?)\\s*-->\\s*$"
## A picture: group 1 where (full, feed, satellite, tv; none is full) and what it is told ([method ScriptWalk.pinned]), 2 its
## words.
const IMAGE := "^\\s*<!--\\s*image\\s*(?:\\(\\s*([a-z]+(?:\\s*,\\s*[a-z]+)*)\\s*\\))?\\s*:\\s*((?:(?!-->)[\\s\\S])*?)\\s*-->\\s*$"


## What line [param s] is, where it is one of this part's ([method ScriptGrammar.classify]): a clip on a screen, or a picture - on
## a screen ([constant SCREENS]) or over the whole frame (`full`).
static func classify(s: String) -> Dictionary:
	var vd := ScriptWalk.rx(VIDEO).search(s)
	if vd != null:
		var on := ScriptWalk.pinned(vd.get_string(1))
		return {"kind": "video", "where": on["where"], "told": on["told"], "file": vd.get_string(2).strip_edges(),
			"prompt": vd.get_string(3).strip_edges()}
	var im := ScriptWalk.rx(IMAGE).search(s)
	if im != null:
		var on := ScriptWalk.pinned(im.get_string(1))
		var where := String(on["where"])
		return {"kind": "image", "where": where if (where in SCREENS) else "full", "told": on["told"],
			"prompt": im.get_string(2).strip_edges()}
	return {}


## The walk done ([method ScriptWalk.read]): a picture over the frame still up runs to the last word.
static func walked(c: ScriptWalk) -> void:
	if c.open_image >= 0:
		(c.spans[c.open_image] as Dictionary)["to"] = c.spoken.size()


## The pictures of [param body] as the painter is handed them: every image mark pinned to the screen (painted wide;
## a desk's screen shows the middle of it), so the painting is found by its words whatever it was pinned to.
static func pictures_only(body: String) -> String:
	var src := Manuscript.strip_frontmatter(body)
	return ScriptWalk.rx("<!--\\s*image\\s*(?:\\([^)]*\\))?\\s*:").sub(src, "<!-- image (screen):", true)


## What a format with screens shows as pictures ([method Format.pictures_of], the note's Pictures card): every picture the script
## puts on a screen, over the frame or on a tablet's page, each painted as a whole screen's - a `live:` screen is the world
## itself, never painted - and each clip a screen plays (`clip`, its file's name: imported, never painted).
static func pictures_in(body: String) -> Array:
	var out := Manuscript.images(pictures_only(body))
	var seen := {}
	for m in ScriptWalk.rx("(?m)"
		+ VIDEO.trim_prefix("^").trim_suffix("$")).search_all(Manuscript.strip_frontmatter(body)):
		var prompt := m.get_string(3).strip_edges()
		var key := Manuscript.image_key(prompt)
		if not seen.has(key):
			seen[key] = true
			out.append({"kind": "image", "key": key, "prompt": prompt, "placement": "screen",
				"clip": m.get_string(2).strip_edges()})
	return out
