extends RefCounted
class_name FramePictures

## FramePictures - pictures over the whole frame, as any format shows them (a letter's flashbacks, a dispatch night's passages):
## the plate they are drawn on over the world ([FramePictures.Plate]), how much of the screen they cover ([method cover_of]) and
## how each moves while it is up ([constant MOVES], [method moves_of]). When each is up is the format's to say ([PicturesPart] for
## one made from parts).
##
## Test: tests/legacy/bespoke/letter_check.gd (a letter's pictures), tests/legacy/bespoke/dispatch_check.gd.

## How long a picture over the frame takes to fade up or out (s).
const FADE := 2.5
## How a picture moves while it is up, each a row: how big it is at its start and at its end (a share over just covering
## the screen) and how far it drifts across what is left over of it (a share of that slack, at the least and the most).
## Each picture takes one by the seed, never the one the picture before it took, and drifts at least a quarter turn away
## from that one's way ([method moves_of]).
const MOVES := {
	"in": {"label": "Closer", "blurb": "Comes slowly closer, drifting a little across.",
		"grow": [1.04, 1.16], "drift": [0.4, 0.7]},
	"out": {"label": "Back", "blurb": "Starts close and slowly draws back, drifting a little across.",
		"grow": [1.16, 1.04], "drift": [0.4, 0.7]},
	"across": {"label": "Across", "blurb": "Held a little close and carried slowly across.",
		"grow": [1.15, 1.15], "drift": [0.8, 1.0]},
}

## One picture up now: how far in it is, how big (a share over just covering the screen) and how far it has drifted over its
## slack.
class Up extends RefCounted:
	var key := ""
	var tex: Texture2D
	var alpha := 1.0
	var grow := 1.0
	var drift := Vector2.ZERO

	## Whether it is drawn as [param other] is.
	func same(other: Up) -> bool:
		return tex == other.tex and alpha == other.alpha and grow == other.grow and drift == other.drift


## The plate the pictures are shown on, over the desk : each up, bottom first.
class Plate extends Node2D:
	var layers: Array[Up] = []

	func _draw() -> void:
		var view := get_viewport_rect().size
		var cover := FramePictures.cover_of(layers)
		if cover <= 0.0:
			return
		draw_rect(Rect2(Vector2.ZERO, view), Color(0.0, 0.0, 0.0, cover))
		for l in layers:
			var tex := l.tex
			var ts := tex.get_size()
			if ts.x <= 0.0 or ts.y <= 0.0:
				continue
			var size := ts * maxf(view.x / ts.x, view.y / ts.y) * l.grow
			var slack := size - view
			var at := -slack * 0.5 + slack * 0.5 * l.drift
			draw_texture_rect(tex, Rect2(at, size), false, Color(1.0, 1.0, 1.0, l.alpha))



## A flashback's look: the edges dimmed, the color a little warmer and quieter than the desk's. A canvas shader's COLOR
## comes in with the texture already in it, so the picture is never sampled again here (that would square every value).
static func plate_shader() -> Shader:
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
void fragment() {
	vec4 c = COLOR;
	vec2 q = SCREEN_UV - 0.5;
	float v = 1.0 - smoothstep(0.32, 0.78, length(q * vec2(1.0, 0.8)));
	float g = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	c.rgb = mix(vec3(g), c.rgb, 0.82) * vec3(1.03, 1.0, 0.95);
	c.rgb *= mix(0.62, 1.0, v);
	COLOR = c;
}
"""
	return sh



## How much of the screen [param layers] cover, one over another: 0 the desk, 1 none of it.
static func cover_of(layers: Array[Up]) -> float:
	var through := 1.0
	for l in layers:
		through *= 1.0 - clampf(l.alpha, 0.0, 1.0)
	return 1.0 - through



## Is spoken word [param si] read under a picture ([param spans]' images: `{kind, from, to}`, its words from `from` to before
## `to`)?
static func over(si: int, spans: Array) -> bool:
	for sp: Dictionary in spans:
		if String(sp["kind"]) == "image" and si >= int(sp["from"]) and si < int(sp["to"]):
			return true
	return false


## Each picture's move by [param spans]' index (`{}` for a span that is no picture): `{kind, grow, way, drift}` - a row of
## [constant MOVES] drawn from [param seed] and the picture's place in the letter, never the row the picture before it
## took, `grow` its start and end, `way` its drift's direction (at least a quarter turn from the one before), `drift` how
## far along it.
static func moves_of(spans: Array, seed: int) -> Array:
	var out: Array = []
	var last := ""
	var angle := INF
	var n := 0
	for sp: Dictionary in spans:
		if String(sp["kind"]) != "image":
			out.append({})
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(["letter-picture", seed, n])
		n += 1
		var kinds: Array = MOVES.keys().filter(func(k: String) -> bool: return k != last)
		var kind := String(kinds[rng.randi() % kinds.size()])
		var row: Dictionary = MOVES[kind]
		angle = rng.randf() * TAU if angle == INF else angle + rng.randf_range(PI * 0.5, PI * 1.5)
		var drift: Array = row["drift"]
		out.append({"kind": kind, "grow": Vector2(float(row["grow"][0]), float(row["grow"][1])),
			"way": Vector2.from_angle(angle), "drift": rng.randf_range(float(drift[0]), float(drift[1]))})
		last = kind
	return out
