extends Episode
class_name ActorFolder

## Actor - one actor of the [Actors] library, as it lies on disk: `actor.json`
## (name, sources, videos, which are ticked, the chosen set and each set's still) and a folder per thing a step covers -
## each video's (`videos/<vid>/`), the actor's own (the folder itself) and each set's (`sets/<set>/`). Every step is files
## ([constant ActorSteps.REGISTRY]'s `outputs`); beside them, `steps.json` records what each was made from.
##
## An episode of a show made in steps ([Episode], what [ShowProducer] makes): its steps are the walk's over [ActorSteps]
## ([method steps]) - `<step>` for the actor's own, `<step>:<video>` and `<step>:<set>` for a video's and a set's ([method
## step_of], [method split]) - and each step's record is its stamp in its own folder's `steps.json` ([method record]). A step
## is made where [method state_of] says so, stale where it says "stale"; its landing stamps it ([method put_stamp]). What it
## keeps of a step made again is the one making before its ⟳ ([method drop], [method put_back]), never [Episode]'s versions.
##
## What a step was made from is a fingerprint ([method inputs_of]): the step, its version, the settings it reads, and the
## token of every output it read (a token is new each time a step is made). So a step made again makes everything made
## from it stale, a changed setting makes the steps that read it stale, and a video ticked or unticked makes the sets
## stale. A stale output is still used ([method state_of] says "stale", never "missing") until it is made again.
##
## A voice alone (`kind` "voice", the Voice training card): a person whose voice is all
## that is learned of them - its steps the voice's alone ([method ActorSteps.voice_chain]), a link fetched as its sound
## ([method sound_only]), and a folder's sound files listed beside its videos. An actor is the rest (no `kind`).

const FILE := "actor.json"
const STAMPS := "steps.json"
## Where what a step made before its last ⟳ is kept, under each scope's folder ([method drop]).
const VERSIONS := "versions"
const VIDEO_EXTS := ["mp4", "mkv", "webm", "mov", "m4v", "avi"]
## What a voice alone is also heard from: recordings with no picture.
const SOUND_EXTS := ["m4a", "mp3", "wav", "flac", "ogg", "opus", "aac"]

var id := ""
var data := {}
## What was read of the folders since the last [method forget] (a step landed): every step's state is asked for at once, and
## each reads the stamps of what it is made from.
var _cache := {}
## Files parsed, kept while they stand unchanged on disk (their time and size): the audit, stamps, stills and motion,
## asked for many times a refresh. A write through [method write_file] drops its own. Shared by every [ActorFolder]
## and read from a worker too, so it is touched under [member _kept_lock] alone, never while a file is read.
static var _kept := {}
static var _kept_lock := Mutex.new()
## How many times any actor's folder has changed ([method version]).
static var _version := 0


static func blank(name: String) -> Dictionary:
	return {"name": name, "sources": [], "videos": {}, "set": "", "stills": {}, "settings": {}}


static func open(actor_id: String) -> ActorFolder:
	if actor_id.is_empty():
		return null
	var a := ActorFolder.new()
	a.id = actor_id
	a.dir = ProjectSettings.globalize_path(Actors.root.path_join(actor_id))
	if not FileAccess.file_exists(a.dir.path_join(FILE)):
		return null
	a.reload()
	return a


## Read `actor.json` again.
func reload() -> void:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join(FILE)))
	data = blank("")
	if d is Dictionary:
		data.merge(d as Dictionary, true)
	for k: Variant in ["sources"]:
		if not (data[k] is Array):
			data[k] = []
	for k: Variant in ["videos", "settings", "stills"]:
		if not (data[k] is Dictionary):
			data[k] = {}


## Write `actor.json`, whole, through a temporary name. "" once written, else why not. Its videos stay in the order they
## were added.
func save() -> String:
	return write_file(dir.path_join(FILE), JSON.stringify(data, "\t", false))


## Write [param text] at [param path] whole ([method Files.write_text]): what was kept of it dropped, and the folders' [method
## version] moved on.
static func write_file(path: String, text: String) -> String:
	var err := Files.write_text(path, text)
	_kept_lock.lock()
	_kept.erase(path)
	_version += 1
	_kept_lock.unlock()
	return err


## How many times the actors' folders have changed: every write through [method write_file] (the data, every stamp) and every
## [method forget] moves it on, and nothing else does - what a card or a row redraws by, never the disk. Only Ghost Notes writes
## an actor's folder (a step's program writes its outputs; the step is stamped when it lands).
static func version() -> int:
	_kept_lock.lock()
	var v := _version
	_kept_lock.unlock()
	return v


static func json_at(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(path))


## [method json_at], kept while the file is unchanged ([member _kept]). What it returns is shared:
## never change it.
static func read_kept(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		_kept_lock.lock()
		_kept.erase(path)
		_kept_lock.unlock()
		return null
	var stamp := "%d|%d" % [FileAccess.get_modified_time(path), FileAccess.get_size(path)]
	_kept_lock.lock()
	var had: Array = _kept.get(path, [])
	_kept_lock.unlock()
	if had.size() == 2 and String(had[0]) == stamp:
		return had[1]
	var v: Variant = json_at(path)
	_kept_lock.lock()
	_kept[path] = [stamp, v]
	_kept_lock.unlock()
	return v


func name() -> String:
	return String(data.get("name", id))


func settings() -> Dictionary:
	return ActorSteps.settings_of(data.get("settings", {}))


## "actor", or "voice" for a voice alone.
func kind() -> String:
	return String(data.get("kind", "actor"))


## Is all that is learned of them their voice? Then a link is fetched as its sound alone (a playlist's pictures would be
## gigabytes nothing reads).
func sound_only() -> bool:
	return kind() == "voice"


## The files a folder of theirs is read for: videos, and for a voice alone sound files too.
func exts() -> Array:
	return VIDEO_EXTS + SOUND_EXTS if sound_only() else VIDEO_EXTS


# --- the videos ----------------------------------------------------------------------------------

## A folder video's id: its path and size, hashed - so the same file is the same video, and a file
## replaced by another of the same name is not.
static func vid_of_file(path: String, size: int) -> String:
	return "f-" + ("%s|%d" % [path, size]).sha1_text().substr(0, 10)


## A linked video's id: its id on the site.
static func vid_of_link(entry: String) -> String:
	var safe := ""
	for c in entry:
		safe += c if (c >= "a" and c <= "z") or (c >= "A" and c <= "Z") or (c >= "0" and c <= "9") or c == "-" or c == "_" \
			else "_"
	return "yt-" + safe


func videos() -> Dictionary:
	return data["videos"]


func video(vid: String) -> Dictionary:
	return (data["videos"] as Dictionary).get(vid, {})


## The ticked videos, in the order they were added - a linked one whether or not it is fetched yet - but a copy of
## another ([method copy_of]).
func ticked() -> Array:
	var copies := _copies()
	var out: Array = []
	for vid: Variant in data["videos"]:
		if bool((data["videos"][vid] as Dictionary).get("ticked", true)) and not copies.has(String(vid)):
			out.append(String(vid))
	return out


## The videos pinned for the head (a video's `head`): the ticked ones their head of splats learns from alone, when any
## is ([method head_videos]) - its ids, by id.
func pinned() -> Array:
	var out := ticked().filter(func(v: String) -> bool: return bool(video(v).get("head", false)))
	out.sort()
	return out


## A copy is not another video: one whose title ([method ActorSources.comparable]) and length, to a tenth of a second,
## are an earlier one's is a copy of it, left out of every step as if unticked - the earlier one's id, "" for none.
## Its length is known once probed.
func copy_of(vid: String) -> String:
	return String(_copies().get(vid, ""))


func _copies() -> Dictionary:
	var out := {}
	var first := {}
	for vid: Variant in data["videos"]:
		var v: Dictionary = data["videos"][vid]
		var dur := float(v.get("duration", 0.0))
		var title := ActorSources.comparable(String(v.get("title", "")))
		if dur <= 0.0 or title.is_empty():
			continue
		var key := "%s|%d" % [title, roundi(dur * 10.0)]
		if first.has(key):
			out[String(vid)] = first[key]
		else:
			first[key] = String(vid)
	return out


## Is [param vid] a linked video (fetched into `footage/`), rather than one read in its folder?
func is_link(vid: String) -> bool:
	return not String(video(vid).get("url", "")).is_empty()


## The video's file, "" while a linked one is not fetched.
func video_path(vid: String) -> String:
	var p := String(video(vid).get("path", ""))
	return p if not p.is_empty() and FileAccess.file_exists(p) else ""


func footage_dir() -> String:
	return dir.path_join("footage")


func video_dir(vid: String) -> String:
	return dir.path_join("videos").path_join(vid)


func set_dir(sid: String) -> String:
	return dir.path_join("sets").path_join(sid)


func sheets_dir() -> String:
	return dir.path_join("sheets")


# --- the sets ------------------------------------------------------------------------------------

## The sets as they stand: the audit's, once it has looked (it may split a set, and says each one's look), else the
## clustering's. Shared ([method read_kept]): never change them.
func sets() -> Array:
	var au: Variant = read_kept(dir.path_join("audit.json"))
	if au is Dictionary and (au as Dictionary).get("sets") is Array:
		return (au as Dictionary)["sets"]
	var st: Variant = read_kept(dir.path_join("sets.json"))
	if st is Dictionary and (st as Dictionary).get("sets") is Array:
		return (st as Dictionary)["sets"]
	return []


func set_of(sid: String) -> Dictionary:
	for s: Variant in sets():
		if String((s as Dictionary).get("id", "")) == sid:
			return s
	return {}


## The chosen set: the one picked on the card while it is still a set, else the steady one with the most usable
## minutes (a handheld one only where there is no other). "" before there are sets.
func chosen_set() -> String:
	var all := sets()
	var picked := String(data.get("set", ""))
	var best := ""
	var most := -INF
	for d: Dictionary in all:
		if String(d.get("id", "")) == picked:
			return picked
		var score := float(d.get("usable", 0.0)) - (1000.0 if bool(d.get("handheld", false)) else 0.0)
		if score > most:
			most = score
			best = String(d.get("id", ""))
	return best


# --- what a step covers, and what it made ----------------------------------------------------------

## Where a step's outputs for [param scope] are: a video's folder ("v:<vid>"), a set's ("s:<set>"),
## or the actor's own ("").
func scope_dir(scope: String) -> String:
	if scope.begins_with("v:"):
		return video_dir(scope.substr(2))
	if scope.begins_with("s:"):
		return set_dir(scope.substr(2))
	return dir


## What one run of [param step] covers, now: each ticked video, the actor, or the chosen set.
func scopes_of(step: String) -> Array:
	match ActorSteps.per(step):
		"video":
			return ticked().map(func(v: String) -> String: return "v:" + v)
		"set":
			var sid := chosen_set()
			return [] if sid.is_empty() else ["s:" + sid]
	return [""]


## The chosen set, as the steps made once for it take it: [] before there are sets.
func chosen_sets() -> Array:
	var sid := chosen_set()
	return [] if sid.is_empty() else [sid]


## The step [param step] makes over [param scope]: `<step>` for the actor's own, `<step>:<video>` or `<step>:<set>`.
static func step_of(step: String, scope: String) -> String:
	return step if scope.is_empty() else step + ":" + scope.substr(2)


## [param name] (a step as [method step_of] names it) as `[step, scope]`.
static func split(name: String) -> Array:
	var step := name.get_slice(":", 0)
	if step.length() == name.length():
		return [step, ""]
	var per := ActorSteps.per(step)
	return [step, ("v:" if per == "video" else "s:" if per == "set" else "") + name.substr(step.length() + 1)]


func _stamps(scope: String) -> Dictionary:
	var d: Variant = read_kept(scope_dir(scope).path_join(STAMPS))
	return (d as Dictionary).duplicate(true) if d is Dictionary else {}


## Forget what was read (a step's program wrote into the folder): the next question reads the folders again, and [method
## version] moves on.
func forget() -> void:
	_cache = {}
	_kept_lock.lock()
	_version += 1
	_kept_lock.unlock()


func stamp_of(step: String, scope: String) -> Dictionary:
	return _stamps(scope).get(step, {})


## [param step] is made for [param scope]: its stamp written with what it was made from, a new token
## and [param summary] - a few words for the card.
func put_stamp(step: String, scope: String, summary := "") -> String:
	if step == "stills" and scope.begins_with("s:"):
		forget_still(scope.substr(2))
	var all := _stamps(scope)
	all[step] = {"inputs": inputs_of(step, scope),
		"token": ("%d|%d|%s" % [Time.get_ticks_usec(), randi(), step]).sha1_text().substr(0, 12),
		"at": int(Time.get_unix_time_from_system()), "summary": summary}
	forget()
	return write_file(scope_dir(scope).path_join(STAMPS), JSON.stringify(all, "\t"))


## [param step]'s outputs for [param scope] thrown away, and its stamp: ⟳ makes it again, and
## what was made from it is stale once it is.
func drop(step: String, scope: String) -> void:
	# kept one back, never deleted: what the step made is moved - never copied, a model or
	# a video's frames are large - into `versions/<step>/`, its stamp beside it, over the one kept before ([method put_back])
	var back := scope_dir(scope).path_join(VERSIONS).path_join(step)
	var all := _stamps(scope)
	var moved := false
	for f: Variant in ActorSteps.outputs(step):
		var p := scope_dir(scope).path_join(String(f))
		if not (DirAccess.dir_exists_absolute(p) or FileAccess.file_exists(p)):
			continue
		if not moved:
			Files.remove_tree(back)
			DirAccess.make_dir_recursive_absolute(back)
			moved = true
		if DirAccess.rename_absolute(p, back.path_join(String(f).replace("/", "_"))) != OK:
			if DirAccess.dir_exists_absolute(p):
				Files.remove_tree(p)
			else:
				Files.remove(p)
	if moved:
		write_file(back.path_join(STAMPS), JSON.stringify({"stamp": all.get(step)}, "\t"))
	forget()
	if all.has(step):
		all.erase(step)
		write_file(scope_dir(scope).path_join(STAMPS), JSON.stringify(all, "\t"))


## Whether what [param step] made before its last ⟳ is kept for [param scope] ([method drop]).
func kept_back(step: String, scope: String) -> bool:
	return FileAccess.file_exists(scope_dir(scope).path_join(VERSIONS).path_join(step).path_join(STAMPS))


## Puts back what [param step] made before its last ⟳ for [param scope]: what stands now goes one back in its place (a
## swap), the stamp with it. "" done, else why not.
func put_back(step: String, scope: String) -> String:
	if not kept_back(step, scope):
		return "nothing %s made before is kept" % step
	var back := scope_dir(scope).path_join(VERSIONS).path_join(step)
	var aside := scope_dir(scope).path_join(VERSIONS).path_join(step + ".now")
	Files.remove_tree(aside)
	var kept: Variant = read_kept(back.path_join(STAMPS))
	var was_stamp: Variant = (kept as Dictionary).get("stamp") if kept is Dictionary else null
	var all := _stamps(scope)
	DirAccess.make_dir_recursive_absolute(aside)
	for f: Variant in ActorSteps.outputs(step):
		var name := String(f).replace("/", "_")
		var p := scope_dir(scope).path_join(String(f))
		if DirAccess.dir_exists_absolute(p) or FileAccess.file_exists(p):
			DirAccess.rename_absolute(p, aside.path_join(name))
		if DirAccess.dir_exists_absolute(back.path_join(name)) or FileAccess.file_exists(back.path_join(name)):
			DirAccess.make_dir_recursive_absolute(p.get_base_dir())
			if DirAccess.rename_absolute(back.path_join(name), p) != OK:
				return "could not put %s back" % String(f)
	write_file(aside.path_join(STAMPS), JSON.stringify({"stamp": all.get(step)}, "\t"))
	Files.remove_tree(back)
	DirAccess.rename_absolute(aside, back)
	if was_stamp != null:
		all[step] = was_stamp
	else:
		all.erase(step)
	write_file(scope_dir(scope).path_join(STAMPS), JSON.stringify(all, "\t"))
	forget()
	return ""


## Is [param step] moot for [param scope]? A folder video has nothing to fetch, one with no captions link
## no captions, and one with captions nothing to transcribe.
func moot(step: String, scope: String) -> bool:
	if not scope.begins_with("v:"):
		return false
	match step:
		"fetch":
			return not is_link(scope.substr(2))
		"captions":
			return String(video(scope.substr(2)).get("captions_url", "")).is_empty()
		"transcribe":
			return FileAccess.file_exists(String(video(scope.substr(2)).get("captions", "")))
		"head_frames":
			# a video with no usable shot of theirs in any set has no moments for their head - known once the sets are audited
			return not stamp_of("audit", "").is_empty() and head_shots(scope.substr(2)).is_empty()
	return false


## The head videos (hosts/avatar/head.py, "enough of each video"): the ticked videos with the most usable minutes of them
## facing the camera in the sets, at most [param most], most first - their ids; none before the audit. The pinned alone
## when any is ([method pinned]), so pinning narrows the head without unticking videos the voice and other steps use.
func head_videos(most: int) -> Array:
	var usable := {}
	for s: Variant in sets():
		for x: Dictionary in (s as Dictionary).get("shots", []):
			if not bool(x.get("unusable", false)):
				var v := String(x.get("vid", ""))
				usable[v] = float(usable.get(v, 0.0)) + float(x.get("usable", 0.0))
	var pins := pinned()
	var vids: Array = (pins if not pins.is_empty() else ticked()).filter(
		func(v: String) -> bool: return float(usable.get(v, 0.0)) > 0.0)
	vids.sort_custom(func(a: String, b: String) -> bool:
		return float(usable[a]) > float(usable[b]) or (float(usable[a]) == float(usable[b]) and a < b))
	return vids.slice(0, most)


## The shots of video [param vid] its moments are read from, for their head ([ActorBuilder], head_frames): the usable
## ones of the set it fills most (one camera placement, its room learned whole) - `[[start, end], ...]`; none when no
## set holds a usable shot of it (the audit not made yet, or nothing of theirs in it).
func head_shots(vid: String) -> Array:
	var best: Array = []
	var most := 0.0
	for s: Variant in sets():
		var mine: Array = []
		var usable := 0.0
		for x: Dictionary in (s as Dictionary).get("shots", []):
			if String(x.get("vid", "")) != vid or bool(x.get("unusable", false)):
				continue
			mine.append([float(x.get("start", 0.0)), float(x.get("end", 0.0))])
			usable += float(x.get("usable", 0.0))
		if usable > most:
			most = usable
			best = mine
	return best


## The token [param step] made [param scope] with: what a step made from it records. A folder
## video's fetch is the file itself - its path, size and time.
func token_of(step: String, scope: String) -> String:
	if (step == "captions" or step == "transcribe" or step == "head_frames") and moot(step, scope):
		return ""
	if moot(step, scope):
		var key := "file:" + scope
		if not _cache.has(key):
			var p := video_path(scope.substr(2))
			var f := FileAccess.open(p, FileAccess.READ) if not p.is_empty() else null
			# named by where it was first found: a file moved to another of their folders is the same video
			var named := String(video(scope.substr(2)).get("found_at", p))
			_cache[key] = "" if f == null else "file:%s|%d|%d" % [named, f.get_length(), FileAccess.get_modified_time(p)]
		return String(_cache[key])
	var st := stamp_of(step, scope)
	return String(st.get("token", "")) if outputs_made(step, scope) else ""


## Are [param step]'s outputs for [param scope] on disk?
func outputs_made(step: String, scope: String) -> bool:
	if step == "fetch":
		return not video_path(scope.substr(2)).is_empty() and not stamp_of(step, scope).is_empty()
	if step == "captions":
		return FileAccess.file_exists(String(video(scope.substr(2)).get("captions", ""))) \
			and not stamp_of(step, scope).is_empty()
	for f: Variant in ActorSteps.outputs(step):
		var p := scope_dir(scope).path_join(String(f))
		if not FileAccess.file_exists(p) and not DirAccess.dir_exists_absolute(p):
			return false
	return true


## What [param step] over [param scope] would be made from now, as a fingerprint: the step, its version, its settings,
## and the tokens of what it reads. A captions file found later is a new input to a video's words. What is read, never
## in what order: the videos a step reads go in by id.
func inputs_of(step: String, scope: String) -> String:
	var row: Dictionary = ActorSteps.REGISTRY.get(step, {})
	var parts: Array = [step, int(row.get("version", 1))]
	var s := settings()
	for k: Variant in row.get("settings", []):
		parts.append("%s=%s" % [k, str(s.get(k))])
	# ...each step it reads, in its row's order, and its videos by id
	var read := {}
	for n: Variant in needs(step_of(step, scope)):
		var at := split(String(n))
		(read.get_or_add(at[0], []) as Array).append(at[1])
	for need: Variant in read:
		var scopes: Array = read[need]
		scopes.sort()
		for sc: Variant in scopes:
			parts.append("%s@%s=%s" % [need, sc, token_of(String(need), String(sc))])
	if step == "words" and scope.begins_with("v:"):
		var cap := String(video(scope.substr(2)).get("captions", ""))
		parts.append("captions=%s|%d" % [cap, FileAccess.get_modified_time(cap) if FileAccess.file_exists(cap) else 0])
	if step == "audit" or ActorSteps.per(step) == "set":
		parts.append("set=" + scope)
	# a head learned from the videos pinned is stale once others are (none pinned: every video)
	if step == "head" and not pinned().is_empty():
		parts.append("pinned=" + ",".join(PackedStringArray(pinned())))
	# a body fitted to one still is stale once another is picked
	if step == "fit" and scope.begins_with("s:"):
		parts.append("still=%d" % still_of(scope.substr(2)))
	return JSON.stringify(parts).sha256_text().substr(0, 16)


## "made", "stale" or "missing" - and "made" for a moot step.
func state_of(step: String, scope: String) -> String:
	if moot(step, scope):
		return "made" if step == "captions" or not video_path(scope.substr(2)).is_empty() else "missing"
	if not outputs_made(step, scope):
		return "missing"
	var st := stamp_of(step, scope)
	if st.is_empty():
		return "missing"
	return "made" if String(st.get("inputs", "")) == inputs_of(step, scope) else "stale"


## A few words of what [param step] made for [param scope].
func summary_of(step: String, scope: String) -> String:
	return String(stamp_of(step, scope).get("summary", ""))


## Can set [param set_id] (the chosen one by default) be played by [param renderer] - every step it reads,
## made (stale or not)?
func playable(set_id := "", renderer := "2d") -> bool:
	var sid := set_id if not set_id.is_empty() else chosen_set()
	if sid.is_empty():
		return false
	for step: Variant in ActorSteps.plays(renderer):
		if state_of(String(step), "s:" + sid if ActorSteps.per(String(step)) == "set" else "") == "missing":
			return false
	return true


# --- the episode its steps make ([Episode]) --------------------------------------------------------

## Every step of the actor, in the order it is made: each row of [ActorSteps] in its order, the actor's own, or one for each
## ticked video or the chosen set ([StepPlan]).
func steps() -> Array:
	var out: Array = []
	for key: String in ActorSteps.ORDER:
		out.append_array(_steps_of(key))
	return out


## The steps [param step] reads ([method step_of]'s names): of each row it needs, that row's step for the same video or set
## where both are made once each of the same, every one of its steps where only it is, else the actor's own.
func needs(step: String) -> Array:
	var key := step.get_slice(":", 0)
	var each := String(Registry.field(ActorSteps.REGISTRY, key, "each", ""))
	var out: Array = []
	for need: String in ActorSteps.needs(key):
		var theirs := String(Registry.field(ActorSteps.REGISTRY, need, "each", ""))
		if theirs.is_empty():
			out.append(need)
		elif theirs == each:
			out.append(need + step.substr(key.length()))
		else:
			out.append_array(_steps_of(need))
	return out


## Row [param key]'s steps: the actor's one, or one for each ticked video or chosen set.
func _steps_of(key: String) -> Array:
	match String(Registry.field(ActorSteps.REGISTRY, key, "each", "")):
		"ticked":
			return StepPlan.each(key + ":K", ticked())
		"chosen_sets":
			return StepPlan.each(key + ":K", chosen_sets())
	return [key]


## [param step]'s first file: a linked video's fetched file, a video's captions, else its row's first output; "" for none.
func file_of(step: String) -> String:
	var all := files_of(step)
	return "" if all.is_empty() else String(all[0])


func files_of(step: String) -> Array:
	var at := split(step)
	match String(at[0]):
		"fetch":
			return [video_path(String(at[1]).substr(2))]
		"captions":
			return [String(video(String(at[1]).substr(2)).get("captions", ""))]
	return ActorSteps.outputs(String(at[0])).map(func(f: String) -> String: return scope_dir(String(at[1])).path_join(f))


## A step is made, stale or not, where [method state_of] says it is.
func has(step: String) -> bool:
	var at := split(step)
	return state_of(String(at[0]), String(at[1])) != "missing"


func stale(step: String) -> bool:
	var at := split(step)
	return state_of(String(at[0]), String(at[1])) == "stale"


## An actor's step is never kept back from Generate, nor made by hand.
func kept(_step: String) -> bool:
	return false


func by_hand(_step: String) -> bool:
	return false


## [param step]'s stamp ([method put_stamp]): what it was made from (`inputs`), its token, when, and a few words.
func record(step: String) -> Dictionary:
	var at := split(step)
	return stamp_of(String(at[0]), String(at[1]))


## What [param step] would be made from now: its fingerprint ([method inputs_of]).
func made_from(step: String) -> Dictionary:
	var at := split(step)
	return {"inputs": inputs_of(String(at[0]), String(at[1]))}


## [param step] made: stamped with [param by] for its words where its landing has not stamped it ([method put_stamp]) and its
## outputs are there. "" recorded, else why not.
func note_made(step: String, by: String, _from := {}) -> String:
	var at := split(step)
	var st := state_of(String(at[0]), String(at[1]))
	if st == "made":
		return ""
	if not outputs_made(String(at[0]), String(at[1])):
		return "its outputs are not there"
	return put_stamp(String(at[0]), String(at[1]), by)


## The stamps are the records already.
func adopt() -> String:
	return ""


## The folder [param step]'s writer's jobs are kept under ([ActorBuilder], one folder a job).
func job_dir(step: String) -> String:
	return dir.path_join("jobs").path_join(String(split(step)[0]))


func keep_version(_step: String, _move := false) -> String:
	return "an actor keeps a step's making before its last ⟳ (drop), never a version"


func restore(_step: String, _i: int) -> String:
	return "an actor puts back a step's making before its last ⟳ (put_back), never a version"


func _write_records(_all: Dictionary) -> String:
	return "an actor's steps are stamped in each folder's own steps.json (put_stamp)"


## THE STILLS of set [param sid] (`stills.json`, [method read_kept]: never change them): `[{file, thumb,
## points, light, ...}]`, the best first.
func stills_of(sid: String) -> Array:
	var d: Variant = read_kept(set_dir(sid).path_join("stills.json"))
	return (d as Dictionary).get("stills", []) if d is Dictionary else []


## Which of set [param sid]'s stills a likeness is drawn on: the one picked on the card while there is one, else the
## one most at rest ([method rest_of]), else the best.
func still_of(sid: String) -> int:
	var n := stills_of(sid).size()
	var picked: Variant = (data.get("stills", {}) as Dictionary).get(sid, null) if data.get("stills") is Dictionary else null
	if (picked is int or picked is float) and int(picked) >= 0 and int(picked) < n:
		return int(picked)
	var rest := rest_of(sid)
	return int(rest[0]) if not rest.is_empty() else 0


## The stills of set [param sid] that show them at rest, most at ease first (`rest.json`, the writer's answer) - every
## one a still the set has.
func rest_of(sid: String) -> Array:
	var d: Variant = read_kept(set_dir(sid).path_join("rest.json"))
	var n := stills_of(sid).size()
	var out: Array = []
	for k: Variant in ((d as Dictionary).get("rest", []) if d is Dictionary and (d as Dictionary).get("rest") is Array else []):
		if (k is int or k is float) and int(k) >= 0 and int(k) < n:
			out.append(int(k))
	return out


## Set [param sid]'s stills were made again ([method put_stamp]): what was picked of the last ones is no
## pick of these.
func forget_still(sid: String) -> void:
	if data.get("stills") is Dictionary and (data["stills"] as Dictionary).has(sid):
		(data["stills"] as Dictionary).erase(sid)
		save()


## Draw set [param sid]'s Likeness on its still [param k] - nothing is made again: the library is the
## set's, matched to each still's light as it is drawn.
func set_still(sid: String, k: int) -> void:
	if not (data.get("stills") is Dictionary):
		data["stills"] = {}
	(data["stills"] as Dictionary)[sid] = k
