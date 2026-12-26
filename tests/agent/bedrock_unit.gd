extends "res://tests/unit_ok_case.gd"

## bedrock_unit - Amazon Bedrock as a writer and a painter ([BedrockCatalog], [TextGen]'s and
## [ImageGen]'s `bedrock`): everything that can be held to a rule without calling a model (which bills),
## and the queue's steps the backends run on.
##
##   a unit of tests/agent/agent_units_check.gd (`-- --only=bedrock_unit`)
##
## - The catalog, from canned answers shaped like a real account's: chat models and text-to-image models
##   only (not embeddings, the reranker, speech, an upscaler that takes no prompt, provisioned-only
##   variants, a legacy or retired model). The route to each: the geographic profile over the global one,
##   the base id where the home region serves it on demand, else another region that does. A week per
##   region asked; no account number kept.
## - The region as the CLI reads it.
## - The writer: pictures as base64 JPEG (turned over when reversed), the request in a file and nothing
##   authored in argv, the region named; a model that takes no system prompt is sent it in the message and
##   one with a lower output limit is asked inside it, each once; the reply's text blocks, a cut-off reply
##   a failure, the CLI's complaint reported; a text-only model refuses pictures before anything starts.
## - Tools: a job's tools as Converse `toolSpec`s with the toolset's own words, then the report's and what is asked as it ends,
##   beside the system prompt (`report` and `suggest`, which every job is offered, last); a reply asking for tools is answered
##   inside the app, through the tool server's door (typed, counted, logged), and the turn and the answers go out again as the
##   conversation, with a cache point after the system prompt and the first message for Nova (after the tools and at the
##   conversation's very end for Claude; none for another model, nor without tools - the control); a picture inside a tool's
##   answer for Nova and Claude, after the answers and named for another model; a reply asking for tools is no reply; the loop
##   ends on a closed job or calls past the most; a model that takes no tools says so, and is asked in one reply once the catalog
##   knows it (the control: another model takes them). Nothing is called: the AWS CLI's place is taken by `true`.
## - The painter: the director is shown each reference by the name the request gives it and its reply is
##   reshaped (clipped, the ratio checked against what the image model takes, else read off the request);
##   the body per model family (a style model is handed the first reference, and with none the default
##   paints); the picture decoded into the target; a declined picture says why; an unknown family is refused.
## - The queue's steps: `advance` keeps a job running on a new pid until it returns 0, in [AgentJobs] and in [Illustrations]' own
##   pump; a job `away` (a tool answering inside the app) is waited for and asked again, and a job cancelled is marked `ended`.

## By path, not by class name: a new class is unknown to `--script` runs until the editor rescans.
const Catalog := preload("res://src/agent/bedrock_catalog.gd")
const ACCOUNT := "123456789012"


func _init() -> void:
	for check: Callable in [_catalog, _region, _writer, _writer_retries, _tools, _painter, _steps]:
		if not bool(check.call()):
			_ok(false, "a check stopped part way (script error?)")
	print("bedrock_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _scratch() -> String:
	var dir := ProjectSettings.globalize_path("user://bedrock_unit")
	DirAccess.make_dir_recursive_absolute(dir)
	return dir


func _picture(name: String) -> String:
	var img := Image.create(1200, 1800, false, Image.FORMAT_RGB8)
	img.fill(Color(0.9, 0.1, 0.1))
	img.fill_rect(Rect2i(0, 900, 1200, 900), Color(0.1, 0.1, 0.9))
	var path := _scratch().path_join(name)
	img.save_png(path)
	return path


# --- canned answers ------------------------------------------------------------------------------

func _model(id: String, name: String, provider: String, ins: Array, outs: Array, stream: bool,
		infer: Array, life := "ACTIVE") -> Dictionary:
	return {"modelId": id, "modelName": name, "providerName": provider, "inputModalities": ins,
		"outputModalities": outs, "responseStreamingSupported": stream,
		"inferenceTypesSupported": infer, "modelLifecycle": {"status": life}}


func _profile(id: String, status := "ACTIVE") -> Dictionary:
	return {"inferenceProfileId": id, "status": status, "type": "SYSTEM_DEFINED",
		"inferenceProfileArn": "arn:aws:bedrock:us-east-2:%s:inference-profile/%s" % [ACCOUNT, id]}


## us-east-2's models and profiles, us-west-2's models: [home_models, home_profiles, others].
func _docs() -> Array:
	var home := {"modelSummaries": [
		_model("amazon.nova-pro-v1:0", "Nova Pro", "Amazon", ["TEXT", "IMAGE", "VIDEO"], ["TEXT"], true, ["INFERENCE_PROFILE"]),
		_model("amazon.nova-2-lite-v1:0", "Nova 2 Lite", "Amazon", ["TEXT", "IMAGE", "VIDEO"], ["TEXT"], true,
			["INFERENCE_PROFILE"]),
		_model("amazon.titan-embed-text-v2:0", "Titan Text Embeddings V2", "Amazon", ["TEXT"], ["EMBEDDING"], false,
			["ON_DEMAND"]),
		_model("amazon.nova-lite-v1:0", "Nova Lite", "Amazon", ["TEXT", "IMAGE", "VIDEO"], ["TEXT"], true,
			["ON_DEMAND", "INFERENCE_PROFILE"]),
		_model("amazon.nova-micro-v1:0", "Nova Micro", "Amazon", ["TEXT"], ["TEXT"], true, ["INFERENCE_PROFILE"]),
		_model("amazon.nova-lite-v1:0:300k", "Nova Lite", "Amazon", ["TEXT", "IMAGE"], ["TEXT"], true, ["PROVISIONED"]),
		_model("amazon.rerank-v1:0", "Rerank 1.0", "Amazon", ["TEXT"], ["TEXT"], false, ["ON_DEMAND"]),
		_model("amazon.nova-2-sonic-v1:0", "Nova 2 Sonic", "Amazon", ["SPEECH"], ["SPEECH", "TEXT"], true, ["ON_DEMAND"]),
		_model("amazon.nova-old-v1:0", "Nova Old", "Amazon", ["TEXT"], ["TEXT"], true, ["ON_DEMAND"], "LEGACY"),
		_model("meta.llama3-3-70b-instruct-v1:0", "Llama 3.3 70B Instruct", "Meta", ["TEXT"], ["TEXT"], true,
			["INFERENCE_PROFILE"]),
		_model("stability.stable-image-style-guide-v1:0", "Stable Image Style Guide", "Stability AI", ["TEXT", "IMAGE"],
			["IMAGE"], false, ["INFERENCE_PROFILE"]),
		_model("stability.stable-fast-upscale-v1:0", "Stable Fast Upscale", "Stability AI", ["IMAGE"], ["IMAGE"], false,
			["INFERENCE_PROFILE"]),
	]}
	var profiles := {"inferenceProfileSummaries": [
		_profile("us.amazon.nova-premier-v1:0"),
		_profile("global.amazon.nova-2-lite-v1:0"),
		_profile("us.amazon.nova-2-lite-v1:0"),
		_profile("us.amazon.nova-pro-v1:0"),
		_profile("us.amazon.nova-micro-v1:0"),
		_profile("eu.amazon.nova-lite-v1:0", "INACTIVE"),
		_profile("us.meta.llama3-3-70b-instruct-v1:0"),
		_profile("us.stability.stable-image-style-guide-v1:0"),
		_profile("us.stability.stable-fast-upscale-v1:0"),
	]}
	var west := {"modelSummaries": [
		_model("amazon.nova-pro-v1:0", "Nova Pro", "Amazon", ["TEXT", "IMAGE"], ["TEXT"], true, ["INFERENCE_PROFILE"]),
		_model("stability.sd3-5-large-v1:0", "Stable Diffusion 3.5 Large", "Stability AI", ["TEXT", "IMAGE"], ["IMAGE"], false,
			["ON_DEMAND"]),
		_model("stability.stable-image-core-v1:1", "Stable Image Core", "Stability AI", ["TEXT"], ["IMAGE"], false,
			["ON_DEMAND"]),
		_model("stability.stable-image-ultra-v1:1", "Stable Image Ultra", "Stability AI", ["TEXT"], ["IMAGE"], false,
			["ON_DEMAND"]),
		_model("mistral.mistral-large-2407-v1:0", "Mistral Large (24.07)", "Mistral AI", ["TEXT"], ["TEXT"], true, ["ON_DEMAND"]),
		_model("luma.ray-v2:0", "Ray v2", "Luma AI", ["TEXT", "IMAGE"], ["VIDEO"], false, ["ON_DEMAND"]),
	]}
	return [home, profiles, {"us-west-2": west}]


## [param body] run with [param cat] as the saved catalog, kept in the test's own scratch: the author's is never written.
func _with_catalog(cat: Dictionary, body: Callable) -> void:
	var kept := Catalog.file
	Catalog.file = _scratch().path_join("catalog.json")
	Files.write_text(Catalog.file, JSON.stringify(cat))
	body.call()
	Catalog.file = kept


func _catalog() -> bool:
	print("the catalog")
	var d := _docs()
	var cat := Catalog.build(d[0], d[1], d[2], "us-east-2", 1000)
	var ids: Array = (cat["models"] as Array).map(func(m: Dictionary) -> String: return String(m["id"]))
	var want := ["amazon.nova-pro-v1:0", "amazon.nova-2-lite-v1:0", "amazon.nova-lite-v1:0", "amazon.nova-micro-v1:0",
		"meta.llama3-3-70b-instruct-v1:0", "stability.stable-image-style-guide-v1:0",
		"stability.sd3-5-large-v1:0", "stability.stable-image-core-v1:1", "stability.stable-image-ultra-v1:1",
		"mistral.mistral-large-2407-v1:0"]
	_ok(ids == want, "chat and text-to-image models, and nothing else: %s" % [ids])
	var e := func(id: String) -> Dictionary: return Catalog.entry(cat, id)
	_ok(String(e.call("amazon.nova-2-lite-v1:0")["route"]) == "us.amazon.nova-2-lite-v1:0",
		"the geographic profile beats the global one")
	_ok(String(e.call("amazon.nova-lite-v1:0")["route"]) == "amazon.nova-lite-v1:0"
		and String(e.call("amazon.nova-lite-v1:0")["region"]) == "us-east-2",
		"an inactive profile is no route: the home region's on-demand base id is")
	_ok(String(e.call("stability.stable-image-style-guide-v1:0")["route"]) == "us.stability.stable-image-style-guide-v1:0",
		"a painter reached through a profile from home")
	var sd: Dictionary = e.call("stability.sd3-5-large-v1:0")
	_ok(String(sd["region"]) == "us-west-2" and String(sd["route"]) == "stability.sd3-5-large-v1:0",
		"a painter home cannot reach is called in the region that serves it")
	_ok(String(e.call("amazon.nova-pro-v1:0")["region"]) == "us-east-2", "a model home reaches is not sent elsewhere")
	_ok(not bool(e.call("amazon.nova-micro-v1:0")["images"]) and bool(e.call("amazon.nova-pro-v1:0")["images"])
		and String(e.call("stability.stable-image-core-v1:1")["out"]) == "IMAGE", "what each reads and makes")
	_ok(String(cat["region"]) == "us-east-2" and not JSON.stringify(cat).contains(ACCOUNT),
		"the region comes from the profiles, and the account number is not kept")
	_ok(Catalog.entry(cat, "amazon.nova-premier-v1:0").is_empty(), "a retired model's lingering profile is no model")
	var only_global := Catalog.build(d[0], {"inferenceProfileSummaries": [_profile("global.amazon.nova-2-lite-v1:0")]},
		{}, "us-east-2", 1000)
	_ok(String(Catalog.entry(only_global, "amazon.nova-2-lite-v1:0")["route"]) == "global.amazon.nova-2-lite-v1:0",
		"the global profile when it is the only one")
	_ok(Catalog.lookups("us-west-2").size() == 3 and Catalog.lookups("eu-west-1").size() == 4,
		"the other regions are read, never the home region twice")
	var argv := Catalog.lookup_argv({"region": "us-west-2", "what": "models"})
	_ok(argv.slice(0, 2) == PackedStringArray(["bedrock", "list-foundation-models"]) and argv[argv.find("--region") + 1]
		== "us-west-2",
		"a lookup names its region")
	_ok(Catalog.lookup_argv({"region": "", "what": "profiles"}).find("--region") < 0,
		"an unknown home region is left to the CLI")
	# kept a week, for the region asked; listed Amazon first
	var now := int(Time.get_unix_time_from_system())
	var region := Catalog.region()
	for case: Variant in [[region, now, true, "this region, today"], ["xx-nowhere-1", now, false, "another region"],
			[region, now - 8 * 86400, false, "eight days old"]]:
		_with_catalog(Catalog.build(d[0], d[1], d[2], String(case[0]), int(case[1])), func() -> void:
			_ok(Catalog.fresh().is_empty() != bool(case[2]), "the saved catalog is %s: %s"
				% ["used" if bool(case[2]) else "not used", String(case[3])]))
	_with_catalog(cat, func() -> void:
		var text: Array = Catalog.models("TEXT").map(func(m: Dictionary) -> String: return String(m["provider"]))
		_ok(text.slice(0, 4) == ["Amazon", "Amazon", "Amazon", "Amazon"] and text.slice(4) == ["Meta", "Mistral AI"],
			"the writers on offer: Amazon's own first, then by provider: %s" % [text])
		var wl: Array = TextGen.Bedrock.models().map(func(m: Dictionary) -> String: return String(m["label"]))
		_ok(String(wl[0]).begins_with("Default (Amazon · Nova 2 Lite") and wl.has("Amazon · Nova Micro (text only)")
			and wl.has("Meta · Llama 3.3 70B Instruct (text only)"), "the writer picker: %s" % [wl])
		var pl: Array = ImageGen.Bedrock.models().map(func(m: Dictionary) -> String: return String(m["key"]))
		_ok(pl == ["", "stability.sd3-5-large-v1:0", "stability.stable-image-core-v1:1",
			"stability.stable-image-style-guide-v1:0", "stability.stable-image-ultra-v1:1"],
			"the painter picker: the default, then every family it can ask: %s" % [pl]))
	_ok(String((TextGen.Bedrock.models()[0] as Dictionary)["key"]) == ""
		and String((ImageGen.Bedrock.models()[0] as Dictionary)["key"]) == "",
		"both pickers open on the default")
	return true


func _region() -> bool:
	print("the region")
	var names := ["AWS_REGION", "AWS_DEFAULT_REGION", "AWS_CONFIG_FILE", "AWS_PROFILE", "AWS_DEFAULT_PROFILE"]
	var was := {}
	for n: Variant in names:
		was[n] = OS.get_environment(n)
		OS.unset_environment(n)
	var cfg := _scratch().path_join("config")
	Files.write_text(cfg, "[default]\nregion = eu-west-3\n\n[profile art]\noutput = json\nregion=ap-south-1\n")
	OS.set_environment("AWS_CONFIG_FILE", cfg)
	_ok(Catalog.region() == "eu-west-3", "the default profile's region (%s)" % Catalog.region())
	OS.set_environment("AWS_PROFILE", "art")
	_ok(Catalog.region() == "ap-south-1", "the active profile's region (%s)" % Catalog.region())
	OS.set_environment("AWS_DEFAULT_REGION", "us-west-2")
	_ok(Catalog.region() == "us-west-2", "AWS_DEFAULT_REGION over the config file")
	OS.set_environment("AWS_REGION", "ca-central-1")
	_ok(Catalog.region() == "ca-central-1", "AWS_REGION over everything")
	for n: Variant in names:
		if String(was[n]).is_empty():
			OS.unset_environment(n)
		else:
			OS.set_environment(n, String(was[n]))
	return true


func _writer() -> bool:
	print("the writer")
	var path := _picture("card.png")
	var m := TextGen.Bedrock.compose({"prompt": "Read it.", "images": [{"path": path, "label": "Card 1:", "flip": true}]})
	var content: Array = m["content"]
	_ok(content.size() == 3 and String((content[0] as Dictionary).get("text", "")) == "Card 1:"
		and (content[1] as Dictionary).has("image") and String((content[2] as Dictionary).get("text", "")) == "Read it.",
		"the label, the picture, then the prompt")
	var pic: Dictionary = (content[1] as Dictionary)["image"]
	var back := Image.new()
	_ok(String(pic["format"]) == "jpeg"
		and back.load_jpg_from_buffer(Marshalls.base64_to_raw(String((pic["source"] as Dictionary)["bytes"]))) == OK
		and maxi(back.get_width(), back.get_height()) == TextGen.PICTURE_EDGE,
		"the picture is a base64 JPEG at %d px on its long edge" % TextGen.PICTURE_EDGE)
	var top := back.get_pixel(back.get_width() / 2, 10)
	_ok(top.b > top.r, "a reversed card arrives upside down")
	_ok(String(m["shown"]).begins_with("[picture: Card 1 (turned over, as it lies) - card.png]"), "the record lists the picture")
	_ok(not String(TextGen.Bedrock.compose({"prompt": "x", "images": [{"path": path + ".missing"}]})["error"]).is_empty(),
		"an unreadable picture stops the run")
	# ...one looked at for its faults sent large by every writer: Bedrock's block, Claude's message, the picture Codex is handed
	var look := {"prompt": "Look.", "dir": _scratch(), "images": [{"path": path, "label": "Sheet:", "flip": false,
		"edge": TextGen.LOOK_EDGE}]}
	var by_bedrock := String(((((TextGen.Bedrock.compose(look)["content"] as Array)[1] as Dictionary)["image"] as Dictionary)
		["source"] as Dictionary)["bytes"])
	var said: Variant = JSON.parse_string(String(TextGen.Claude.compose(look)["input"]))
	var by_claude := String((((((said as Dictionary)["message"] as Dictionary)["content"] as Array)[1] as Dictionary)
		["source"] as Dictionary)["data"]) if said is Dictionary else ""
	var longest := PackedInt32Array()
	for b64: String in [by_bedrock, by_claude]:
		var im := Image.new()
		var read := im.load_jpg_from_buffer(Marshalls.base64_to_raw(b64)) == OK
		longest.append(maxi(im.get_width(), im.get_height()) if read else 0)
	var for_codex: Array = TextGen.Codex.compose(look)["pictures"]
	_ok(Array(longest) == [TextGen.LOOK_EDGE, TextGen.LOOK_EDGE] and not for_codex.is_empty()
		and int((for_codex[0] as Dictionary).get("edge", 0)) == TextGen.LOOK_EDGE,
		"a picture looked at for its faults goes at %d px on its long edge to every writer (control above: %d): %s"
		% [TextGen.LOOK_EDGE, TextGen.PICTURE_EDGE, longest])
	var req := TextGen.Bedrock.request("us.amazon.nova-pro-v1:0", "SYSTEM-SECRET", [{"text": "PROMPT-SECRET"}], 4096)
	_ok(String(req["modelId"]) == "us.amazon.nova-pro-v1:0" and String(((req["system"] as Array)[0] as Dictionary)["text"])
		== "SYSTEM-SECRET"
		and int((req["inferenceConfig"] as Dictionary)["maxTokens"]) == 4096, "the request: route, system block, output cap")
	_ok(not TextGen.Bedrock.request("m", "  ", []).has("system"), "an empty system prompt sends no system block")
	var argv := TextGen.Bedrock.argv("/tmp/job/input.jsonl", "us-west-2")
	_ok(argv.slice(0, 2) == PackedStringArray(["bedrock-runtime", "converse"])
		and argv[argv.find("--cli-input-json") + 1] == "file:///tmp/job/input.jsonl"
		and argv[argv.find("--cli-binary-format") + 1] == "base64" and argv[argv.find("--region") + 1] == "us-west-2"
		and argv.has("--no-cli-pager"), "the call: Converse, the request from its file, base64 named, the region")
	_ok(not " ".join(argv).contains("SECRET"), "nothing the author wrote is in argv")
	# the reply
	var gen := TextGen.Bedrock.new()
	var job := {"dir": _scratch(), "step": "converse", "tier": "best"}
	var p := TextGen.Backend.paths(job)
	Files.write_text(String(p["reply"]), JSON.stringify({"output": {"message": {"role": "assistant", "content": [
		{"reasoningContent": {"reasoningText": {"text": "thinking aloud"}}}, {"text": "The Tower. "}, {"text": "It falls."}]}},
		"stopReason": "end_turn", "usage": {"inputTokens": 12, "outputTokens": 5}}))
	_ok(gen.resolve(job) == "The Tower. It falls.", "the reply is its text blocks, joined, the thinking left out")
	Files.write_text(String(p["reply"]),
		JSON.stringify({"output": {"message": {"content": [{"text": "The Tow"}]}}, "stopReason": "max_tokens"}))
	_ok(gen.resolve(job).is_empty() and gen.failure(job).contains("cut off"), "a reply cut off at the limit is a failure: %s"
		% gen.failure(job))
	Files.remove(String(p["reply"]))
	Files.write_text(String(p["log"]),
		"\nAn error occurred (AccessDeniedException) when calling the Converse operation: no access\n")
	_ok(gen.failure(job).begins_with("An error occurred (AccessDeniedException)"), "the CLI's own complaint is reported")
	_ok(gen.resolve({"dir": _scratch(), "step": "lookup"}).is_empty(), "a job still looking its route up has no reply")
	var tjob := {"dir": _scratch(), "prompt": "x", "model": "amazon.nova-micro-v1:0",
		"images": [{"path": path, "label": "Card 1:"}]}
	_ok(gen.start(tjob) <= 0 and String(tjob.get("error", "")).contains("text only") and not tjob.has("step"),
		"a text-only model refuses a job with pictures, and starts nothing: %s" % tjob.get("error", ""))
	return true


func _writer_retries() -> bool:
	print("the writer's retries")
	var job := {"system": "Be brief.", "max_tokens": 10000}
	_ok(TextGen.Bedrock.retry_of(job, "An error occurred (ValidationException) when calling the Converse operation: This model doesn't support system messages.") == "fold",
		"a model that takes no system prompt is sent it in the message")
	_ok(TextGen.Bedrock.retry_of(dict_with(job, "fold", true), "This model doesn't support system messages.") == "",
		"...once")
	var folded := TextGen.Bedrock.request("m", "Be brief.", [{"text": "Hi"}], 10000, true)
	var blocks: Array = ((folded["messages"] as Array)[0] as Dictionary)["content"]
	_ok(not folded.has("system") and String((blocks[0] as Dictionary)["text"]) == "Be brief."
		and String((blocks[1] as Dictionary)["text"]) == "Hi",
		"folded: the system prompt leads the message")
	var refusal := "An error occurred (ValidationException) when calling the Converse operation: Malformed input request: #/max_tokens: 10000 is not less or equal to 4096, please reformat your input and try again."
	_ok(TextGen.Bedrock.retry_of(job, refusal) == "cap" and TextGen.Bedrock.output_cap(refusal, 10000) == 4096,
		"a lower output limit is read off the refusal (%d)" % TextGen.Bedrock.output_cap(refusal, 10000))
	_ok(TextGen.Bedrock.output_cap("The maximum tokens you requested exceeds the model limit of 8192 for a context of 128000",
		10000) == 8192,
		"the limit, not the context size")
	_ok(TextGen.Bedrock.output_cap(refusal, 4096) == 0, "...and asked inside it, never again")
	_ok(TextGen.Bedrock.retry_of(job, "An error occurred (ThrottlingException): Too many requests, wait 60 seconds") == "",
		"any other failure is not retried")
	return true


## The writer with `true` in the AWS CLI's place: a step spawns it, so nothing is called or billed.
class NoCall:
	extends TextGen.Bedrock

	func binary() -> String:
		return "true"


class Tools:
	extends RefCounted

	func instructions() -> String:
		return "TOOLS-SAY"

	func list_tools() -> Array:
		return [{"name": "echo", "description": "Say it back.", "inputSchema": {"type": "object",
				"properties": {"say": {"type": "string"}}}},
			{"name": "picture", "description": "", "inputSchema": {"type": "object", "properties": {}}}]

	func call_tool(name: String, args: Dictionary) -> Dictionary:
		if name == "echo":
			return {"text": "you said: %s" % String(args.get("say", ""))}
		var img := Image.create(32, 32, false, Image.FORMAT_RGB8)
		img.fill(Color(0.1, 0.8, 0.2))
		return {"text": "", "images": [img]}


func _tools() -> bool:
	print("tools")
	var dir := _scratch().path_join("loop")
	Files.remove_tree(dir)
	AgentJobs.allow_for_tool()
	var url := AgentTools.open(dir, Tools.new())
	var gen := NoCall.new()
	var job := {"dir": dir, "prompt": "PROMPT", "system": "SYSTEM", "tools_url": url, "tier": "best"}
	var started := gen.start(job)
	_ok(gen.takes_tools() and started > 0, "a job with tools starts: %s" % job.get("error", ""))
	# the stand-in CLI opens its step's output as it starts: a reply written before then would be emptied
	while Subprocess.alive(started):
		OS.delay_msec(5)
	var specs: Array = job.get("tools", [])
	_ok(specs.size() == 4 and String(((specs[0] as Dictionary)["toolSpec"] as Dictionary)["name"]) == "echo"
		and String(((specs[2] as Dictionary)["toolSpec"] as Dictionary)["name"]) == AgentTools.REPORT
		and String(((specs[3] as Dictionary)["toolSpec"] as Dictionary)["name"]) == AgentTools.SUGGEST
		and String(((specs[1] as Dictionary)["toolSpec"] as Dictionary)["description"]) == "picture"
		and (((specs[0] as Dictionary)["toolSpec"] as Dictionary)["inputSchema"]["json"]["properties"] as Dictionary).has("say"),
		"the tools as toolSpecs, a tool with no words named by its name")
	_ok(String(job["system"]).begins_with("SYSTEM") and String(job["system"]).contains("TOOLS-SAY")
		and String(job["system"]).ends_with(AgentToolset.shared("report.told") + "\n\n"
			+ AgentToolset.shared("suggest.told")),
		"the toolset's own words, then the report's and what is asked as it ends, follow the system prompt")
	# a reply asking for two tools
	job["catalog"] = {"models": [{"id": "amazon.nova-2-lite-v1:0", "route": "us.amazon.nova-2-lite-v1:0", "region": "us-east-2"}]}
	job["step"] = "converse"
	var asked := {"role": "assistant", "content": [{"text": "Let me look."},
		{"toolUse": {"toolUseId": "t1", "name": "echo", "input": {"say": 7.5}}},
		{"toolUse": {"toolUseId": "t2", "name": "picture", "input": {}}}]}
	var p := TextGen.Backend.paths(job)
	Files.write_text(String(p["reply"]), JSON.stringify({"output": {"message": asked}, "stopReason": "tool_use",
		"usage": {"inputTokens": 40, "outputTokens": 9}}))
	_ok(gen.resolve(job).is_empty(), "a reply asking for tools is no reply")
	var pid := gen.advance(job)
	var turns: Array = job.get("turns", [])
	_ok(pid > 0 and String(job["step"]) == "converse" and not bool(job.get("away", true)) and turns.size() == 2
		and turns[0] == asked, "the tools answered, the turn kept and the next call started (%d, %s)"
			% [pid, job.get("error", "")])
	var answers: Array = (turns[1] as Dictionary).get("content", []) if turns.size() == 2 else []
	var first: Dictionary = (answers[0] as Dictionary).get("toolResult", {}) if answers.size() >= 2 else {}
	var second: Dictionary = (answers[1] as Dictionary).get("toolResult", {}) if answers.size() >= 2 else {}
	_ok(String(first.get("toolUseId", "")) == "t1" and String((first["content"] as Array)[0]["text"]) == "you said: 7.5",
		"the first answer, its number typed to the text its tool declares: %s" % str(first))
	_ok(String(second.get("toolUseId", "")) == "t2" and (second["content"] as Array).size() == 1
		and ((second["content"] as Array)[0] as Dictionary).has("image") and answers.size() == 2,
		"Nova is shown the picture inside the tool's answer: %s" % str(second).left(120))
	var log := FileAccess.get_file_as_string(dir.path_join("tools.jsonl")).strip_edges().split("\n")
	_ok(log.size() == 2 and String(log[0]).contains("\"echo\"") and FileAccess.file_exists(dir.path_join("look_01.jpg"))
		and AgentTools.calls(url) == 2, "each call counted and kept in the job's folder, its picture too")
	var req: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(String(p["input"])))
	var msgs: Array = req.get("messages", [])
	var cache := TextGen.Bedrock.CACHE
	_ok(msgs.size() == 3 and (req["system"] as Array).back() == cache and ((msgs[0] as Dictionary)["content"] as Array).back()
		== cache and not (req["toolConfig"]["tools"] as Array).has(cache)
			and not JSON.stringify(msgs.slice(1)).contains("cachePoint"),
		"the conversation goes out whole, cached after the system prompt and the first message (Nova: not after tools)")
	var claude := TextGen.Bedrock.request("us.anthropic.claude-sonnet-4-v1:0", "S", [{"text": "P"}], 100, false, "", [], specs)
	var plain := TextGen.Bedrock.request("meta.llama4-maverick-17b-instruct-v1:0", "S", [{"text": "P"}], 100, false, "", [],
		specs)
	var none := TextGen.Bedrock.request("us.amazon.nova-2-lite-v1:0", "S", [{"text": "P"}], 100)
	var answered := TextGen.Bedrock.request("us.anthropic.claude-sonnet-4-v1:0", "S", [{"text": "P"}], 100, false, "", turns,
		specs)
	_ok((((answered["messages"] as Array)[2] as Dictionary)["content"] as Array).back() == cache,
		"Claude caches at the end of the conversation, a turn of tools' answers too")
	_ok((claude["toolConfig"]["tools"] as Array).back() == cache and not JSON.stringify(plain).contains("cachePoint")
		and plain.has("toolConfig") and not JSON.stringify(none).contains("cachePoint") and not none.has("toolConfig"),
		"Claude caches after the tools too; another model is sent none, nor a job without tools (the control)")
	var after: Array = []
	var shown := TextGen.Bedrock.tool_result("t3", {"content": [{"type": "text", "text": "a look"},
		{"type": "image", "data": "QUJD", "mimeType": "image/jpeg"}]}, false, after)
	var blocks: Array = shown["toolResult"]["content"]
	_ok(after.size() == 1 and blocks.size() == 2 and not JSON.stringify(blocks).contains("image")
		and String(blocks[1]["text"]) == AgentToolset.shared("pictures_after", {"count": 1, "one": true}),
		"a picture after the answers is named in the answer's words: %s" % str(blocks))
	var within := TextGen.Bedrock.tool_result("t5", {"content": [{"type": "image", "data": "QUJD", "mimeType": "image/jpeg"}]},
		true, after)
	_ok(after.size() == 1 and (within["toolResult"]["content"] as Array).size() == 1
		and (within["toolResult"]["content"][0] as Dictionary).has("image"),
			"the control: a picture inside the answer is not named")
	_ok(String(TextGen.Bedrock.tool_result("t4", {"content": [{"type": "text", "text": " "}]}, true, after)["toolResult"]
		["content"][0]["text"]) == AgentToolset.shared("said_nothing"),
			"a tool that said nothing is said so, never a blank block")
	# the loop's ends
	job["step"] = "converse"
	AgentTools._the._jobs[url.get_file()]["calls"] = AgentTools.MAX_CALLS + 1
	_ok(gen.tool_turn(job, {"output": {"message": asked}}) == 0 and String(job.get("error", "")).contains("past the"),
		"calls asked past the most a job may make end it: %s" % job.get("error", ""))
	job.erase("error")
	AgentTools.close(url)
	_ok(gen.tool_turn(job, {"output": {"message": asked}}) == 0 and String(job.get("error", "")).contains("no longer offers"),
		"a closed job's tools end it: %s" % job.get("error", ""))
	AgentJobs.allow_for_tool(false)        # read-only: the refusal marks nothing in the author's catalog
	var refused := {"dir": _scratch(), "step": "converse", "model": "amazon.nova-micro-v1:0"}
	Files.remove(String(TextGen.Backend.paths(refused)["reply"]))
	Files.write_text(String(TextGen.Backend.paths(refused)["log"]),
		"An error occurred (ValidationException) when calling the Converse operation: This model doesn't support tool use.\n")
	_ok(gen.failure(refused).contains("takes no tools"), "a model that takes no tools says so: %s" % gen.failure(refused))
	_with_catalog({"models": [{"id": "amazon.nova-micro-v1:0", "name": "Nova Micro", "provider": "Amazon", "out": "TEXT",
		"tools": false}]}, func() -> void:
		_ok(not gen.takes_tools("amazon.nova-micro-v1:0") and gen.takes_tools("amazon.nova-pro-v1:0") and gen.takes_tools(),
			"a model the catalog knows takes no tools is asked in one reply (the control: another, and the default, take them)"))
	return true


func _painter() -> bool:
	print("the painter")
	var back := _picture("back.png")
	var card := _picture("card1.png")
	var m := ImageGen.Bedrock.brief_content({"prompt": "THE FIRST ATTACHED IMAGE is the BACK.", "refs": [back, card]})
	var content: Array = m["content"]
	_ok(content.size() == 5 and String((content[0] as Dictionary)["text"]) == "Attached image 1:"
		and (content[1] as Dictionary).has("image")
		and String((content[2] as Dictionary)["text"]) == "Attached image 2:"
		and String((content[4] as Dictionary)["text"]).begins_with("THE REQUEST:\nTHE FIRST ATTACHED IMAGE"),
		"the director sees each reference by the name the request gives it, then the request")
	_ok(not String(ImageGen.Bedrock.brief_content({"prompt": "x", "refs": [back + ".missing"]})["error"]).is_empty(),
		"an unreadable reference stops the run")
	# the director's reply, reshaped
	var job := {"dir": _scratch(), "prompt": "FORMAT: PORTRAIT 2:3 (1024x1536). Paint it."}
	var paths := ImageGen.Bedrock.paths(job)
	var reply := func(text: String) -> void:
		Files.write_text(String(paths["brief"]),
			JSON.stringify({"output": {"message": {"content": [{"text": text}]}}, "stopReason": "end_turn"}))
	reply.call("```json\n{\"prompt\": \"%s\", \"negative_prompt\": \"text, borders\", \"aspect_ratio\": \"2:3\"}\n```"
		% "x".repeat(3000))
	var brief := ImageGen.Bedrock.read_brief(job)
	_ok(String(brief["aspect_ratio"]) == "2:3" and String(brief["prompt"]).length() == ImageGen.Bedrock.PROMPT_MAX
		and String(brief["negative_prompt"]) == "text, borders", "a fenced reply is read, the prompt clipped to %d"
			% ImageGen.Bedrock.PROMPT_MAX)
	reply.call("{\"prompt\": \"a tower\", \"aspect_ratio\": \"1024x1536\"}")
	_ok(String(ImageGen.Bedrock.read_brief(job)["aspect_ratio"]) == "2:3",
		"a ratio the model does not take is read off the request instead")
	reply.call("I cannot help with that.")
	_ok(ImageGen.Bedrock.read_brief(job).is_empty(), "a reply with no prompt is no brief")
	_ok(ImageGen.Bedrock.ratio_in("FORMAT: LANDSCAPE 3:2 (1536x1024)") == "3:2" and ImageGen.Bedrock.ratio_in("no format")
		== "1:1",
		"the request's ratio, else square")
	# the body per family
	var b := {"prompt": "a tower", "negative_prompt": "text", "aspect_ratio": "2:3"}
	var tb := ImageGen.Bedrock.body("text", b)
	_ok(String(tb["prompt"]) == "a tower" and String(tb["aspect_ratio"]) == "2:3" and String(tb["output_format"]) == "png"
		and String(tb["negative_prompt"]) == "text" and not tb.has("image"), "a text model is asked the prompt, the ratio, a PNG")
	var sb := ImageGen.Bedrock.body("style", b, back)
	var style := Image.new()
	_ok(sb.has("image") and style.load_png_from_buffer(Marshalls.base64_to_raw(String(sb["image"]))) == OK
		and float(sb["fidelity"]) == ImageGen.Bedrock.FIDELITY, "a style model is also handed the first reference")
	_ok(ImageGen.Bedrock.body("style", b, back + ".missing").is_empty(), "an unreadable style reference stops the run")
	_ok(ImageGen.Bedrock.schema_of("stability.stable-image-core-v1:1") == "text"
		and ImageGen.Bedrock.schema_of("stability.stable-image-style-guide-v1:0") == "style"
		and ImageGen.Bedrock.schema_of("stability.stable-fast-upscale-v1:0") == "", "the families it can ask, and one it cannot")
	var gen := ImageGen.Bedrock.new()
	var bad := {"dir": _scratch(), "prompt": "x", "model": "stability.stable-fast-upscale-v1:0"}
	_ok(gen.start(bad) <= 0 and String(bad.get("error", "")).contains("does not know how to ask") and not bad.has("step"),
		"a family it cannot ask is refused before anything starts")
	var argv := ImageGen.Bedrock.argv("stability.sd3-5-large-v1:0", "us-west-2", "/tmp/job/body.json", "/tmp/job/out.json")
	_ok(argv.slice(0, 2) == PackedStringArray(["bedrock-runtime", "invoke-model"]) and argv[argv.find("--model-id") + 1]
		== "stability.sd3-5-large-v1:0"
		and argv[argv.find("--body") + 1] == "fileb:///tmp/job/body.json" and argv[argv.find("--region") + 1] == "us-west-2"
		and argv[argv.size() - 1] == "/tmp/job/out.json", "the call: the body from its file, the region, the picture to its file")
	# the response
	var target := _scratch().path_join("painted.png")
	Files.remove(target)
	var pj := {"dir": _scratch(), "step": "paint", "target": target, "painter_model": "stability.stable-image-core-v1:1",
		"brief": b}
	var small := Image.create(64, 96, false, Image.FORMAT_RGB8)
	small.fill(Color(0.2, 0.6, 0.3))
	Files.write_text(String(ImageGen.Bedrock.paths(pj)["painted"]), JSON.stringify({"seeds": [7], "finish_reasons": [null],
		"images": [Marshalls.raw_to_base64(small.save_png_to_buffer())]}))
	var made := gen.resolve(pj)
	var landed := Image.new()
	_ok(made == target and landed.load(target) == OK and landed.get_width() == 64, "the picture is decoded into the target")
	Files.write_text(String(ImageGen.Bedrock.paths(pj)["painted"]), JSON.stringify({"finish_reasons": ["Filter reason: prompt"]}))
	_ok(gen.resolve(pj).is_empty() and gen.failure(pj).contains("declined: Filter reason: prompt"),
		"a declined picture says why: %s" % gen.failure(pj))
	return true


## A backend in steps, as a pump sees it: the pids are not this process's children, so each reads
## as ended at once and the next pump advances it.
class Away:
	extends ImageGen.Backend
	var asked := 0

	func advance(job: Dictionary) -> int:
		asked += 1
		job["away"] = asked == 1
		return 0

	func resolve(_job: Dictionary) -> String:
		return "back"


class Stepper:
	extends ImageGen.Backend
	var steps := 0

	func advance(job: Dictionary) -> int:
		steps += 1
		job["step"] = steps
		return 900000 + steps if steps < 3 else 0

	func resolve(job: Dictionary) -> String:
		return "after %d steps" % int(job.get("step", 0)) if String(job.get("kind", "")) == "text" else ""

	func failure(_job: Dictionary) -> String:
		return "no picture after %d steps" % steps


func _steps() -> bool:
	print("the queue's steps")
	AgentJobs.allow_for_tool(false)        # read-only: the pump lands jobs and starts none
	var s := Stepper.new()
	AgentJobs._running = {"j": {"id": "j", "kind": "text", "pid": 900000, "gen": s,
		"started": int(Time.get_unix_time_from_system()), "label": "stepper"}}
	AgentJobs.pump()
	_ok(AgentJobs.state("j") == "running" and int(AgentJobs._running["j"]["pid"]) == 900001,
		"a step that starts another keeps the job running, on the new pid")
	AgentJobs.pump()
	AgentJobs.pump()
	_ok(AgentJobs.state("j") == "done" and String(AgentJobs.result("j")["text"]) == "after 3 steps",
		"it lands once advance returns 0 (%s)" % AgentJobs.state("j"))
	AgentJobs.forget("j")
	# the book's illustrations run their own pump, and steps there too
	var t := Stepper.new()
	Illustrations._jobs = {"k": {"key": "k", "pid": 900000, "gen": t, "started": int(Time.get_unix_time_from_system())}}
	for i in 3:
		Illustrations._advance_jobs()
	_ok(t.steps == 3 and not Illustrations._jobs.has("k") and String(Illustrations._errors.get("k", ""))
		== "no picture after 3 steps",
		"the illustrations' pump runs a painter's steps, then lands it (%d steps)" % t.steps)
	Illustrations._errors.erase("k")
	# a step done inside the app
	var a := Away.new()
	AgentJobs._running = {"w": {"id": "w", "kind": "text", "pid": 900000, "gen": a,
		"started": int(Time.get_unix_time_from_system()), "label": "away"}}
	AgentJobs.pump()
	AgentJobs.pump()
	_ok(AgentJobs.state("w") == "running" and a.asked == 1, "a job away is waited for, not asked again (%d)" % a.asked)
	AgentJobs._running["w"]["away"] = false
	AgentJobs.pump()
	_ok(AgentJobs.state("w") == "done" and a.asked == 2, "...and asked again once back (%s)" % AgentJobs.state("w"))
	AgentJobs.forget("w")
	var held := {"id": "c", "kind": "text", "pid": 0, "gen": a, "away": true, "started": int(Time.get_unix_time_from_system())}
	AgentJobs._running = {"c": held}
	AgentJobs.cancel("c")
	_ok(bool(held.get("ended", false)), "a job cancelled while away is marked ended")
	AgentJobs.forget("c")
	return true


func dict_with(d: Dictionary, k: String, v: Variant) -> Dictionary:
	var out := d.duplicate()
	out[k] = v
	return out
