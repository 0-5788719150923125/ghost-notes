extends FacePlay
class_name Pinned

## Pinned - what a small screen shows over show time: the last picture an act pinned to it (a still by its key, a clip's frames),
## or the world itself live, until the next there, or dark after an `off` - waking as a picture lands and going down as it goes.
## Its glass shows the picture itself in place of a drawn face ([method on_glass]); one its row has `idle` snows with nothing on
## it, and any snows where its clip is not imported yet. The eye turns to a picture landing and a screen going dark by the
## definition's rows ([AttentionPart]).
##
## A script's pictures are read here too: one pinned to a screen of the walk's, by its thing's key, and one over the whole frame.
##
## Test: tests/world/dispatch_check.gd, tests/world/dispatch_script_unit.gd.

const SCHEMA := {"type": "record", "fields": {
	"play": {"type": "key", "required": true, "blurb": "Which play it is."},
	"label": {"type": "text", "required": true, "blurb": "What it is called."},
	"blurb": {"type": "text", "default": "", "blurb": "What it shows and does."},
	"idle": {"type": "fraction", "default": 0.0, "blurb": "How much it snows with nothing on it (0: it is dark)..."},
	"idle_bright": {"type": "number", "min": 0.0, "max": 10.0, "default": 1.0, "blurb": "...and how bright that is."},
	"snow": {"type": "fraction", "default": 0.0, "blurb": "How much snow is over a still..."},
	"clip_snow": {"type": "fraction", "default": 0.06, "blurb": "...and over a clip."},
	"missing": {"type": "fraction", "default": 0.85, "blurb": "How much it snows where its clip is not imported yet."},
	"bright": {"type": "number", "min": 0.0, "max": 10.0, "default": 0.0,
		"blurb": "How bright a picture on it is (0: as its glass is made)."},
	"wakes": {"type": "seconds", "default": 0.35, "blurb": "How long it takes to light..."},
	"sleeps": {"type": "seconds", "default": 0.5, "blurb": "...and to go dark."},
	"throws": {"type": "fraction", "default": 0.35, "blurb": "How much of a picture's light falls on the world."},
}}

enum Act { PICTURE, LIVE, OFF }

var _kinds := PackedByteArray()
var _at := PackedFloat64Array()
var _shows := PackedStringArray()      # what each picture act shows: its key, `clip:KEY` for a moving one
var _snow := 0.0
var _clip_snow := 0.0
var _idle := 0.0
var _idle_bright := 1.0
var _missing := 0.0
var _bright := 0.0
var _wakes := 1.0
var _sleeps := 1.0


func _init(of_row: Dictionary) -> void:
	row = of_row
	_snow = float(row["snow"])
	_clip_snow = float(row["clip_snow"])
	_idle = float(row["idle"])
	_idle_bright = float(row["idle_bright"])
	_missing = float(row["missing"])
	_bright = float(row["bright"])
	_wakes = float(row["wakes"])
	_sleeps = float(row["sleeps"])
	throws = float(row["throws"])


func takes(act: Dictionary) -> bool:
	return String(act.get("screen", "")) == key


## What a note keeps of it: how snowy it is over any picture (`snow`).
func kept(name: String, value: Variant) -> void:
	if name == "snow":
		_snow = float(value)
		_clip_snow = _snow


func take(given: Given) -> void:
	_kinds.clear()
	_shows.clear()
	_at = given.at
	for a in given.acts:
		var kind := String(a["kind"])
		_kinds.append(Act.LIVE if kind == "live" else (Act.OFF if kind == "off" else Act.PICTURE))
		_shows.append(("clip:" if a.has("clip") else "") + String(a["key"]) if kind == "picture" else "")


## What it shows at [param t]: `shows` a picture's key, `live` for the world itself, or a clip's frame as `picture`; `since` how
## long it has shown it (under 0: how long since it went dark; INF: never anything).
func shown(t: float) -> Told:
	var out := Told.new()
	for n in _at.size():
		if _at[n] > t:
			continue
		match _kinds[n]:
			Act.PICTURE:
				out.shows = _shows[n]
				out.since = t - _at[n]
			Act.LIVE:
				out.shows = "live"
				out.since = t - _at[n]
			Act.OFF:
				out.shows = ""
				out.since = _at[n] - t
	if out.shows.begins_with("clip:"):
		out.picture = clip_frame(out.shows.substr(5), out.since)
	return out


func pictured() -> bool:
	return true


func on_glass(t: float, now: Told, picture: Texture2D, grid: float, rising: bool) -> OnGlass:
	var out := OnGlass.new()
	var power := 1.0
	if now.since < 0.0:
		power = clampf(1.0 + now.since / _sleeps, 0.0, 1.0)
	elif now.since < INF:
		power = clampf(now.since / _wakes, 0.0, 1.0)
	# which way its glass is going: the grid's, while the grid is not whole, else its own
	out.numbers = {"rising": rising if grid < 1.0 else (now.since >= 0.0 and now.since < _wakes), "frame": floorf(t * 24.0)}
	var clip := now.shows.begins_with("clip:")
	if picture == null and clip:
		# a clip not imported yet: the screen's static, never a still where a moving picture belongs
		out.numbers.merge({"snow": _missing, "has_face": false, "power": power * grid})
		out.glow = (0.3 + 0.025 * sin(t * 17.0) * sin(t * 5.3)) * power
		return out
	if picture == null and _idle > 0.0:
		out.numbers.merge({"snow": _idle, "has_face": false, "power": grid, "brightness": _idle_bright})
		out.glow = 0.32 + 0.03 * sin(t * 17.0) * sin(t * 5.3)
		return out
	out.numbers.merge({"snow": 0.0 if picture == null else (_clip_snow if clip else _snow), "has_face": picture != null,
		"power": (power if picture != null or now.since < 0.0 else 0.0) * grid})
	if _bright > 0.0:
		out.numbers.merge({"brightness": _bright})
	if picture != null:
		out.numbers.merge({"face": picture})
		out.glow = throws * power
	return out


# --- the clips' frames --------------------------------------------------------------------------------------------------------

## What the document gives beside the words ([ScriptPart]): each clip's frames (`clips`).
func given(told: Dictionary) -> void:
	take_clips(told["clips"] if told.get("clips") is Dictionary else {})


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


# --- in a script ([ScriptWalk]) -----------------------------------------------------------------------------------------------

## The screens a picture may be pinned to: each thing of the definition being walked that plays this, by its key.
static func screens_of(c: ScriptWalk) -> PackedStringArray:
	return keys_in(c, "pinned")


## The blocks of a script this play answers ([ScriptWalk]).
const BLOCKS := {"image": "on_image", "video": "on_video"}
## The marks of a script this play answers ([ScriptWalk]).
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
## The `image` block ([ScriptWalk]).
static func on_image(c: ScriptWalk, blk: Dictionary, _bi: int) -> void:
	var screens := screens_of(c)
	var where := String(blk["where"])
	var prompt := String(blk["prompt"])
	if not where in screens:
		for w: Variant in blk["told"]:
			c.warnings.append("image (full, %s): only a picture on a screen of the desk (%s) is told anything"
				% [w, ", ".join(screens)])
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
	var screens := screens_of(c)
	var where := String(blk["where"])
	if not where in screens:
		c.warnings.append("video (%s): a clip plays on a screen of the desk (%s)"
			% [where, ", ".join(screens)])
		return
	var prompt := String(blk["prompt"])
	c.act(c.spoken.size(),
		_tell({"kind": "picture", "screen": where, "key": Manuscript.image_key(prompt),
		"prompt": prompt, "clip": String(blk["file"])}, blk["told"], "video (%s" % where, c.warnings), PICTURE, PICTURE)

## The `off` mark ([ScriptWalk]).
static func mark_off(c: ScriptWalk, blk: Dictionary, _bi: int) -> void:
	var arg := String(blk["arg"])
	var at := c.spoken.size()
	var screen := arg.strip_edges().to_lower()
	if not screen in screens_of(c):
		c.warnings.append("off: %s is no screen" % screen)
		return
	c.act(at, {"kind": "off", "screen": screen}, OFF, OFF)

## The `live` mark ([ScriptWalk]).
static func mark_live(c: ScriptWalk, blk: Dictionary, _bi: int) -> void:
	var arg := String(blk["arg"])
	var at := c.spoken.size()
	var screen := arg.get_slice(",", 0).strip_edges().to_lower()
	if not screen in screens_of(c) and screen != "tablet":
		c.warnings.append("live: %s is no screen" % screen)
		return
	if screen == "tablet" and not c.of("tablet").get(&"tablet_up"):
		c.warnings.append("live: tablet with the tablet down")
	c.act(at, {"kind": "live", "screen": screen}, PICTURE, PICTURE)

## The `/image` mark ([ScriptWalk]).
static func mark_end_image(c: ScriptWalk, _blk: Dictionary, _bi: int) -> void:
	var at := c.spoken.size()
	if c.open_image >= 0:
		(c.spans[c.open_image] as Dictionary)["to"] = at
		c.open_image = -1
		c.act(at, {"kind": "clear"}, FramePictures.FADE + 0.1, FramePictures.FADE + 0.1)


## A moving picture: group 1 its screen and what it is told ([method ScriptWalk.pinned]), 2 the clip's file name, 3 its words.
const VIDEO := "^\\s*<!--\\s*video\\s*\\(\\s*([a-z]+(?:\\s*,\\s*[a-z]+)*)\\s*\\)\\s*:\\s*([^|]*?)\\s*\\|\\s*((?:(?!-->)[\\s\\S])*?)\\s*-->\\s*$"
## A picture: group 1 where (full, or a screen; none is full) and what it is told ([method ScriptWalk.pinned]), 2 its
## words.
const IMAGE := "^\\s*<!--\\s*image\\s*(?:\\(\\s*([a-z]+(?:\\s*,\\s*[a-z]+)*)\\s*\\))?\\s*:\\s*((?:(?!-->)[\\s\\S])*?)\\s*-->\\s*$"


## What line [param s] is, where it is one of this part's ([method ScriptGrammar.classify]): a clip on a screen, or a picture, on
## the screen it names or over the whole frame (`full`).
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
		return {"kind": "image", "where": where if not where.is_empty() else "full", "told": on["told"],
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
