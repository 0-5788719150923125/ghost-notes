class_name SceneRests

## SceneRests - a text whose scenes open at its picture marks, with the voice resting before each scene's first word: [param
## first] seconds at the first, [param later] at every one after it, for what the show does there (a page turned, a curtain, a set
## struck). Marks with no words between them open one scene, and a cover's opens none. Text in, text out.
##
## Test: tests/format/scene_rests_unit.gd.


## [param text] with the rests written in it (`<!-- hesitation: -->`, [Manuscript]), its front matter as it was. A rest sits on
## the word it comes before: a passage of nothing but a rest is no rest ([method ReadingPlan.passages]).
static func rested(text: String, first: float, later: float) -> String:
	var body := Manuscript.strip_frontmatter(text)
	var head := text.substr(0, text.length() - body.length())
	var cuts: Array = []
	var last := -1
	for m in Manuscript._rx(Manuscript.IMAGE).search_all(body):
		if m.get_string(2) == "cover":
			continue
		var at := m.get_start()
		if last >= 0 and Manuscript._rx(Manuscript.COMMENT).sub(body.substr(last, at - last), "", true).strip_edges().is_empty():
			continue                 # another picture of the same scene
		cuts.append([first_word(body, at), first if last < 0 else later])
		last = at
	if cuts.is_empty():
		cuts.append([first_word(body, 0), first])
	for i in range(cuts.size() - 1, -1, -1):
		var at := int(cuts[i][0])
		if at < 0:
			continue
		body = body.substr(0, at) + "<!-- hesitation: %s --> " % str(cuts[i][1]) + body.substr(at)
	return head + body


## Where the first word at or after [param from] in [param body] begins, past blank space, every mark and a heading's hashes; -1
## for none.
static func first_word(body: String, from: int) -> int:
	var i := from
	var comment := Manuscript._rx(Manuscript.COMMENT)
	while i < body.length():
		var ch := body[i]
		if ch == " " or ch == "\t" or ch == "\n" or ch == "\r":
			i += 1
			continue
		if body.substr(i, 4) == "<!--":
			var m := comment.search(body, i)
			if m == null or m.get_start() != i:
				return i
			i = m.get_end()
			continue
		if ch == "#":
			while i < body.length() and (body[i] == "#" or body[i] == " "):
				i += 1
			return i
		return i
	return -1
