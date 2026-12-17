extends RefCounted
class_name Aura

## Aura - what comes off a small agent as it flies (data/auras/, [constant SCHEMA]): a few motes shed along its body, each living
## a while, drifting, rising or sinking and fading - embers, sparks, a mist. A new aura is a file. Pure: mote i of an agent is
## born every `life` seconds at its own phase, where the body was then ([method Routines.Flight.at] a little behind the head), so
## a render, a scrub and the live show see the same motes. [SmallAgentsPart] draws them (`aura.gdshader`).
##
## Test: tests/world/aura_unit.gd.

const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What it is called."},
	"blurb": {"type": "text", "default": "", "blurb": "What it looks like."},
	"count": {"type": "count", "min": 1, "max": 64, "default": 20, "blurb": "How many motes are about the agent at once."},
	"life": {"type": "number", "min": 0.1, "max": 10.0, "default": 1.5, "blurb": "How long a mote lasts (s)."},
	"size": {"type": "number", "min": 0.0005, "max": 0.1, "default": 0.005, "blurb": "How wide a mote is when shed (m)."},
	"grow": {"type": "number", "min": -1.0, "max": 5.0, "default": 0.0,
		"blurb": "How much wider it is by its end, a share of its size (below 0: it shrinks)."},
	"rise": {"type": "number", "min": -0.2, "max": 0.2, "default": 0.0,
		"blurb": "How fast it rises (m a second; below 0 it sinks)."},
	"spread": {"type": "number", "min": 0.0, "max": 0.3, "default": 0.01,
		"blurb": "How far it drifts from where it was shed over its life (m)."},
	"along": {"type": "vec2", "default": [0.0, 1.0], "blurb": "Where along the body motes are shed, 0 the head to 1 the tail."},
	"color": {"type": "color", "required": true, "blurb": "Its color."},
	"glow": {"type": "number", "min": 0.0, "max": 10.0, "default": 1.0, "blurb": "How bright it is."},
	"flicker": {"type": "number", "min": 0.0, "max": 60.0, "default": 0.0,
		"blurb": "How fast it flickers (a second; 0 steady)."}}}
## The aura of an agent that has none.
const NONE := "none"


## An aura as a frame reads it, built once from its file.
class Look:
	var count := 0
	var life := 1.0
	var size := 0.005
	var grow := 0.0
	var rise := 0.0
	var spread := 0.0
	var along := Vector2(0.0, 1.0)
	var color := Color.WHITE
	var flicker := 0.0


## The aura file [param key] names as a frame reads it; null for none or one data/auras/ has not.
static func of(key: String) -> Look:
	if key == NONE or key.is_empty() or not Data.keys("auras").has(key):
		return null
	var row := Data.read("auras", key)
	var l := Look.new()
	l.count = int(row["count"])
	l.life = float(row["life"])
	l.size = float(row["size"])
	l.grow = float(row["grow"])
	l.rise = float(row["rise"])
	l.spread = float(row["spread"])
	var a: Array = row["along"]
	l.along = Vector2(float(a[0]), float(a[1]))
	var c := Color.html(String(row["color"]))
	l.color = Color(c.r, c.g, c.b, 1.0) * float(row["glow"])
	l.flicker = float(row["flicker"])
	return l


## Mote [param i] of aura [param l] on flight [param f] at show time [param t], for an agent [param lag] seconds long from head to
## tail and numbered [param seed]: where it is, how wide, and how strong (0 where it is not about).
static func mote(l: Look, f: Routines.Flight, t: float, lag: float, seed: int, i: int) -> Vector4:
	var h := hash([seed, i])
	var u := float(h & 0xffff) / 65535.0
	var v := float((h >> 16) & 0xffff) / 65535.0
	var age := fposmod(t + u * l.life, l.life)
	var born := t - age
	var s := lerpf(l.along.x, l.along.y, v)
	if born - s * lag < f.begins() or born > f.gone:
		return Vector4.ZERO
	var k := age / l.life
	var at := f.at(born - s * lag)
	var way := Vector3(cos(u * TAU * 7.0), sin(v * TAU * 5.0) * 0.6, sin(u * TAU * 7.0)).normalized()
	at += way * l.spread * k + Vector3.UP * l.rise * age
	var strength := smoothstep(0.0, 0.12, k) * (1.0 - k)
	if l.flicker > 0.0:
		strength *= 0.6 + 0.4 * sin(t * l.flicker + u * 40.0)
	return Vector4(at.x, at.y, at.z, maxf(strength, 0.0) * (1.0 if l.size > 0.0 else 0.0)) if strength > 0.0 \
		else Vector4.ZERO


## How wide mote [param i] of aura [param l] is at show time [param t] for an agent numbered [param seed] (m).
static func width(l: Look, t: float, seed: int, i: int) -> float:
	var u := float(hash([seed, i]) & 0xffff) / 65535.0
	return l.size * maxf(1.0 + l.grow * fposmod(t + u * l.life, l.life) / l.life, 0.05)
