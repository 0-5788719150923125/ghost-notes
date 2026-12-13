class_name PageDrawing
extends RefCounted

## PageDrawing - how a book's pages are drawn and which page each target shows: what the page drawn ([BookPagePart], `the_page`)
## shares with the parts beside it - the session's seed, paper and ink, how much the lit words shine, and its four page targets,
## each given a page as the bound book's leaves first ask for it ([method picture_of]). The page drawn writes it; the bound book's
## leaves, a hand and a book's other parts read it, and a part beside it answers how a page is drawn in its place.

var seed := 0
var paper := Color(0.95, 0.925, 0.87)
var ink := Color(0.11, 0.095, 0.085)
var glow := 0.2                          # how much the lit words shine of their own (`glow`)
var page_of := [-1, -1, -1, -1]          # each target -> the page it shows
var pictures: Array[Texture2D] = []      # each target's picture
var lit: Array[Texture2D] = []           # ...and its lit letters alone (none where a pen writes the pages)
var _laid: Object = null                 # the layout the targets were last given pages of
## What a part beside the page drawn (a hand, clipped photos, a pop-up book) answers in its place, set in its [method
## FormatPart.took_parts]; the page drawn's own where none does ([BookPagePart]): a page drawn whole, its paper, what is laid on
## it after its pictures, a word's ink, where a glyph is drawn (identity: where it was typeset), what a word draws beyond its
## letters, a line under some words, the transparent margin round a page target past its outer edge, its top and its bottom
## (px: room for what hangs off a page), and the targets drawn again where what they show changed.
var draw_page: Callable                  # (ci: CanvasItem, page: int, read: int, lit: LitWords) -> void
var draw_paper: Callable                 # (ci: CanvasItem, pg: Dictionary) -> void
var draw_overlay := func(_ci: CanvasItem, _pg: Dictionary) -> void: pass
var ink_for: Callable = _ink             # (w: Dictionary) -> Color
var glyph_xform := func(_i: int, _k: int, _at: Vector2, _page: int) -> Transform2D: return Transform2D.IDENTITY
var decorate_word := func(_ci: CanvasItem, _i: int, _w: Dictionary, _ink_col: Color) -> void: pass
var underline: Callable                  # (ci: CanvasItem, at: Vector2, width: float, col: Color, salt: int) -> void
var page_pad := func() -> float: return 0.0
var page_pad_top: Callable = _pad        # () -> float
var page_pad_bottom: Callable = _pad     # () -> float
var refresh_pages: Callable              # () -> void


## The picture of page [param page], a target given to it where none shows it: one showing none of [param needed] (the pages the
## leaves show), else the first. The targets are given out afresh for each layout [param laid].
func picture_of(page: int, needed: Array, laid: Object) -> Texture2D:
	if laid != _laid:
		_laid = laid
		page_of.fill(-1)
	var s := page_of.find(page)
	if s < 0:
		s = 0
		for i in page_of.size():
			if not needed.has(int(page_of[i])):
				s = i
				break
		page_of[s] = page
	return pictures[s]


## The lit letters of [param page] alone, beside its picture ([method picture_of], asked first): none where a pen writes the
## pages.
func lit_of(page: int) -> Texture2D:
	var s := page_of.find(page)
	return lit[s] if s >= 0 and s < lit.size() else null


## A word's ink where no part answers: the one ink, in print.
func _ink(_w: Dictionary) -> Color:
	return ink


## The margin past a page target's top and bottom where no part answers: its outer edge's.
func _pad() -> float:
	return page_pad.call()
