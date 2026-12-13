extends RefCounted
class_name GlyphRun

## GlyphRun - a word's letters drawn one by one, each where the word drawn whole would have it: its glyphs as the engine shapes
## them, kerning and fallback faces included ([method of]), so each may take a color or a place of its own. A word drawn now whole
## and now letter by letter would snap to the pixels differently and move by one: what may ever light a letter draws every word
## this one way.
##
## Test: tests/render/glyph_run_unit.gd.

## The most words kept shaped.
const KEPT := 20000

## One glyph of a word: the letter it begins at, where it stands from the word's baseline start, and its picture in its face.
class Glyph extends RefCounted:
	var start := 0
	var pos := Vector2.ZERO
	var index := 0
	var face := RID()

	## Drawn onto [param ci] at [param size] in [param col], the word's baseline starting at [param base]; by [param xf] instead,
	## where one is given.
	func draw(ci: CanvasItem, size: int, base: Vector2, col: Color, xf := Transform2D.IDENTITY) -> void:
		if xf == Transform2D.IDENTITY:
			GlyphRun._ts.font_draw_glyph(face, ci.get_canvas_item(), size, base + pos, index, col)
			return
		ci.draw_set_transform_matrix(xf)
		GlyphRun._ts.font_draw_glyph(face, ci.get_canvas_item(), size, Vector2.ZERO, index, col)
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)


static var _ts: TextServer = TextServerManager.get_primary_interface()
static var _kept := {}


## The glyphs of [param text] in [param font] at [param size], shaped once.
static func of(font: Font, text: String, size: int) -> Array[Glyph]:
	var key := "%d|%d|%s" % [font.get_instance_id(), size, text]
	if _kept.has(key):
		return _kept[key]
	var line := TextLine.new()
	line.add_string(text, font, size)
	var out: Array[Glyph] = []
	var x := 0.0
	for d: Dictionary in _ts.shaped_text_get_glyphs(line.get_rid()):
		for _again in maxi(1, int(d.get("repeat", 1))):
			if int(d.get("index", 0)) != 0 or not d.has("font_rid"):
				var g := Glyph.new()
				g.start = int(d.get("start", 0))
				g.pos = Vector2(x, 0.0) + (d.get("offset", Vector2.ZERO) as Vector2)
				g.index = int(d.get("index", 0))
				g.face = d.get("font_rid", RID())
				out.append(g)
			x += float(d.get("advance", 0.0))
	if _kept.size() > KEPT:
		_kept = {}
	_kept[key] = out
	return out
