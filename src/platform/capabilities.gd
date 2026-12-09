extends RefCounted
class_name Capabilities

## Capabilities - what this platform can do, and what is ready now.
## One table, two questions per entry, each answered with a reason:
##
## - Possible here at all: decided by the platform (`Deps.platform()`, feature tags) and by `Provision.unsupported`
##   for what ghost downloads. A phone can start no program ghost fetches (Android 10 and later refuse to execute
##   a file from an app's own storage).
## - Ready now: asked again whenever the Setup panel rescans. What ghost installs itself (FFmpeg, its
##   Python environments) is ready wherever it is possible, built the first time a feature asks. What only the
##   user can install (an agent's command-line tool) is ready when it is there.
##
## A component declares the capabilities it needs ([Components]); "+" leaves out what is impossible here and
## grays what is not ready, with the reason. The table is also checked where programs start
## ([method Subprocess.start] and its siblings), so an undeclared need still cannot launch anything on a phone.
##
## Static and free of autoload names: [Subprocess] asks it, and gates run it under a bare `--script`.
## `Deps.platform_override` lets a test ask as another platform would ("android").

## The table. `label` reads in a sentence ("needs ..."); `where` says on what it is possible.
const TABLE := {
	"subprocess": {"label": "starting programs", "where": "desktop"},
	"ffmpeg": {"label": "FFmpeg", "where": "desktop", "dep": "ffmpeg"},
	"python:voice": {"label": "the voice environment", "where": "desktop", "dep": "voice_venv"},
	"python:download": {"label": "the download environment", "where": "desktop", "dep": "ytdlp_venv"},
	"python:capture": {"label": "the page-capture environment", "where": "desktop", "dep": "capture_venv"},
	"python:face": {"label": "the body and face-tracking environment", "where": "desktop", "dep": "face_venv"},
	"python:speech": {"label": "the speech-recognition environment", "where": "desktop", "dep": "speech_venv"},
	"python:voice_train": {"label": "the voice-training environment", "where": "desktop", "dep": "voice_train_venv"},
	"tex": {"label": "TeX", "where": "desktop", "dep": "tex"},
	"python:math": {"label": "the math environment", "where": "desktop", "dep": "math_venv"},
	"python:music": {"label": "the music environment", "where": "desktop", "dep": "music_venv"},
	"python:puppet": {"label": "the puppet environment", "where": "desktop", "dep": "puppet_venv"},
	"agent:writer": {"label": "an AI writer", "where": "desktop", "role": "writer"},
	"agent:painter": {"label": "an AI painter", "where": "desktop", "role": "painter"},
	"movie_export": {"label": "rendering a video", "where": "desktop"},
	"checkout": {"label": "running from the repository", "where": "checkout"},
	"forward_plus": {"label": "the desktop renderer", "where": "desktop"},
	# The show itself - a clock, a transport, a stage that plays: what a song or a voice feeds. A phone has none,
	# so a component that feeds the show asks for it.
	"stage": {"label": "the show (a stage that plays)", "where": "desktop"},
	"mic": {"label": "a microphone", "where": "desktop"},
}

## Who fills an agent role: the script whose `REGISTRY` lists that role's backends. Named by path and loaded
## when asked, since this file is under them ([TextGen] starts its agents through [Subprocess], which asks this
## file). `tests/note/components_check.gd` loads each and holds it to a registry.
const ROLES := {
	"writer": "res://src/agent/text_gen.gd",
	"painter": "res://src/agent/image_gen.gd",
}

## The agent registry behind [param role] - the same ones a note's "+" gates its components on.
static func registry(role: String) -> GDScript:
	return load(String(ROLES[role])) as GDScript


## The rows of [param role]'s registry of agents (its script's `REGISTRY`).
static func agents_of(role: String) -> Dictionary:
	return registry(role).get_script_constant_map().get("REGISTRY", {})


## Whether agent [param key] of [param role] is installed (its backend's `available`).
static func agent_installed(role: String, key: String) -> bool:
	return bool((registry(role).call(&"make", key) as Object).call(&"available"))


## Is this a desktop, where ghost may start programs? A phone, a tablet and a browser are not.
static func desktop() -> bool:
	return Deps.platform() in ["linux", "macos", "windows"]


## Why [param cap] is impossible on this platform, "" when it is possible. An unknown capability is
## impossible, and says so - a typo must not read as "works everywhere".
static func impossible(cap: String) -> String:
	if not TABLE.has(cap):
		return "'%s' is not a capability Ghost Notes knows" % cap
	var row: Dictionary = TABLE[cap]
	match String(row["where"]):
		"desktop":
			if not desktop():
				return "%s is not possible on %s" % [String(row["label"]).capitalize(), _platform_name()]
		"checkout":
			if not desktop() or not OS.has_feature("editor"):
				return "Only a copy of Ghost Notes run from its repository has this"
	if row.has("dep"):
		var why := Provision.unsupported(String(row["dep"]))
		if not why.is_empty():
			return "%s: %s" % [String(row["label"]).capitalize(), why]
	# The project's renderer, not the running one (a headless test renders with a dummy; a phone's override is
	# `mobile`)
	var method := String(ProjectSettings.get_setting("rendering/renderer/rendering_method", "forward_plus"))
	if cap == "forward_plus" and method != "forward_plus":
		return "This copy is set to draw with the %s renderer, not the desktop one" % method
	return ""


## Why [param cap] is not ready now, "" when it is. Impossible is never ready. What ghost installs
## itself is ready wherever it is possible (built when first asked for); an agent is ready when one
## of its role's command-line tools is installed.
static func not_ready(cap: String) -> String:
	var why := impossible(cap)
	if not why.is_empty():
		return why
	var row: Dictionary = TABLE[cap]
	if row.has("role"):
		var reg: GDScript = registry(String(row["role"]))
		for k: Variant in agents_of(String(row["role"])).keys():
			if agent_installed(String(row["role"]), String(k)):
				return ""
		return "No %s is installed - see the Setup panel (⚙)" % String(row["label"]).trim_prefix("an ")
	return ""


## The first reason any of [param caps] is impossible, "" when all are possible.
static func impossible_any(caps: Array) -> String:
	for c: Variant in caps:
		var why := impossible(String(c))
		if not why.is_empty():
			return why
	return ""


## The first reason any of [param caps] is not ready, "" when all are ready.
static func not_ready_any(caps: Array) -> String:
	for c: Variant in caps:
		var why := not_ready(String(c))
		if not why.is_empty():
			return why
	return ""


static func _platform_name() -> String:
	return {"android": "Android", "ios": "iOS", "web": "the web"}.get(Deps.platform(), Deps.platform())


# --- the agents: what a component can need that ghost cannot install for it ---------------------
#
# An AI agent in a role. The agent CLIs keep their own logins, so they stay the user's to install (see
# [constant Deps.TOOLS]). A role is a backend registry ([method registry]), filled when any one of its backends
# is installed; availability is the backend's own `available()`, the resolver its jobs launch through, so a
# component is never lit for an agent its jobs cannot find.

## What every test tells a person to do about a missing agent.
const INSTALL_HINT := ("Install one or several of them, then press rescan in the Setup panel. "
	+ "Click an agent's row there for the command that installs it.")


## The roles [param caps] ask for (each row's `role`: `agent:writer` -> "writer"), in order.
static func roles_of(caps: Array) -> Array:
	var out: Array = []
	for c: Variant in caps:
		var role := String((TABLE.get(String(c), {}) as Dictionary).get("role", ""))
		if not role.is_empty():
			out.append(role)
	return out


## The keys of [param role]'s agents this machine has, in registry order.
static func installed_agents(role: String) -> Array:
	var reg := registry(role)
	return agents_of(role).keys().filter(func(k: String) -> bool: return agent_installed(role, k))


## The roles in [param needs] that no installed agent fills.
static func missing_roles(needs: Array) -> Array:
	return needs.filter(func(r: String) -> bool: return installed_agents(r).is_empty())


## A gated component's tooltip. With nothing [param missing], which installed agents fill each role in
## [param needs]. Otherwise: what is not installed; for each unfilled role, every agent its registry supports; the
## agents that would fill all of them alone (a key names the same CLI in every registry); and what to do about
## it. Written as paragraphs: Boot re-flows every tooltip, folding a single newline, so only a blank line breaks.
static func agents_tooltip(needs: Array, missing: Array) -> String:
	var paras := PackedStringArray()
	if missing.is_empty():
		for role: Variant in needs:
			paras.append("%ss installed: %s." % [String(role).capitalize(),
				join_words(agent_labels(role, installed_agents(role)), "and")])
		return "\n\n".join(paras)
	paras.append("No AI %s is installed." % join_words(missing, "or"))
	for role: Variant in missing:
		paras.append("Supported %ss: %s." % [role,
			join_words(agent_labels(role, agents_of(String(role)).keys()), "and")])
	if missing.size() > 1:
		var every: Array = agents_of(String(missing[0])).keys()
		for role: Variant in missing.slice(1):
			var reg: Dictionary = agents_of(String(role))
			every = every.filter(func(k: String) -> bool: return reg.has(k))
		if not every.is_empty():
			paras.append("%s can do %s." % [join_words(agent_labels(missing[0], every), "or"),
				"both" if missing.size() == 2 else "all of them"])
	paras.append(INSTALL_HINT)
	return "\n\n".join(paras)


## Display labels for [param keys] of [param role]'s registry, each held together with no-break
## spaces so a tooltip's re-flow never splits an agent's name across two lines.
static func agent_labels(role: String, keys: Array) -> Array:
	var reg: Dictionary = agents_of(role)
	return keys.map(func(k: String) -> String: return Registry.label(reg, k).replace(" ", "\u00a0"))


## "a", "a and b", "a, b and c".
static func join_words(words: Array, conj: String) -> String:
	var w := PackedStringArray(words)
	if w.size() < 2:
		return "".join(w)
	return "%s %s %s" % [", ".join(w.slice(0, w.size() - 1)), conj, w[w.size() - 1]]

