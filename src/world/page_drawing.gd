class_name PageDrawing
extends RefCounted

## PageDrawing - how a book's pages are drawn and which page each target shows: what the page drawn ([BookPagePart], `the_page`)
## shares with the parts beside it - the session's seed, paper and ink, how much the lit words shine, and its four page targets,
## each given a page as the bound book's leaves first ask for it ([method picture_of]). The page drawn writes it; the bound book's
## leaves, a hand and a book's other parts read it.

var seed := 0
var paper := Color(0.95, 0.925, 0.87)
var ink := Color(0.11, 0.095, 0.085)
var glow := 0.2                          # how much the lit words shine of their own (`glow`)
var page_of := [-1, -1, -1, -1]          # each target -> the page it shows
var pictures: Array[Texture2D] = []      # each target's picture
var lit: Array[Texture2D] = []           # ...and its lit letters alone (none where a pen writes the pages)
var _laid: Object = null                 # the layout the targets were last given pages of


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
