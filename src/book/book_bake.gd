extends PrintBake
class_name BookBake

## BookBake - a book made ([PrintBake]): for each binding it comes in, its pages and then its cover, which is cut to how many
## pages there are - or, read on a screen, its cover and then the file it is in. A step is `WHAT:BINDING` ([constant ROWS]).
##
## Test: tests/book/book_card_check.gd.

## The steps by what they make.
const ROWS := {
	"pages:K": {"label": "Pages", "local": true, "again": true, "rules": "book",
		"blurb": "The K's pages, typeset: a PDF with its type inside it, as a printer asks for."},
	"cover:K": {"label": "Cover", "local": true, "again": true, "rules": "book",
		"blurb": "The K's cover, drawn from the design: a PDF of shapes for a printer, and a picture."},
	"file:K": {"label": "File", "local": true, "again": true, "rules": "book",
		"blurb": "The K as an EPUB: every chapter, a list of them and the cover, for any reader or store."},
}
## How many pixels across a picture of a printed cover is.
const PICTURE_PX := 3600
const PREVIEW_PX := 1100
## The book as last looked up, null before.
var book: Book = null
var _bindings := {}
var _picture: Image = null       # the picture the design has room for
var _picture_of := ""


func _reader(at: String, over: Dictionary) -> Callable:
	return _looked.bind(at, over)


func _took(got: Dictionary) -> void:
	book = got["book"]
	_bindings = got["bindings"]
	_picture = got["picture"]
	_picture_of = got["picture_of"]


func ready() -> bool:
	return book != null


static func _looked(at: String, over: Dictionary) -> Dictionary:
	var b := Book.read(at, over)
	var path := String(b.cover().get("picture", ""))
	var full := path if path.is_absolute_path() else NoteCopies.folder_of(at).path_join(path)
	var picture: Image = null
	if not path.is_empty() and FileAccess.file_exists(full):
		picture = Image.new()
		if picture.load(full) != OK:
			picture = null
	return {"book": b, "bindings": Binding.all(), "picture": picture,
		"picture_of": "%s %d" % [full, FileAccess.get_modified_time(full)] if picture != null else ""}


func _stamp(step: String) -> String:
	var binding := step.get_slice(":", 1)
	if not step.begins_with("cover:"):
		return book.stamp(binding) + (_stamp("cover:" + binding) if step.begins_with("file:") else "")
	var said := Binding.size_said(String(book.bound(binding, "sheet")))
	return "\u001f".join(PackedStringArray([JSON.stringify(design()), JSON.stringify(book.cover_words()), _picture_of,
		str(book.setting("trim")), str(book.setting("paper")), str(said), str(pages_of(binding)),
		JSON.stringify(_bindings.get(binding, {}))])).sha256_text()


## The bindings the book comes in, those left out of it apart ([param whole]: all there are).
func bindings(whole := false) -> PackedStringArray:
	var out := PackedStringArray()
	for k: String in _bindings:
		if whole or book == null or not bool(book.bound(k, "off")):
			out.append(k)
	return out


func binding(key: String) -> Dictionary:
	return _bindings.get(key, {})


func on_screen(key: String) -> bool:
	return binding(key).get("screen") is Array


## The cover's design as the note has it set.
func design() -> Dictionary:
	return book.design() if book != null else {}


## What binding [param key]'s cover would be drawn from now, as one word.
func cover_stamp(key: String) -> String:
	return _stamp("cover:" + key) if book != null else ""


## Every step there is, in the order they are made.
func steps() -> PackedStringArray:
	var out := PackedStringArray()
	for k in bindings():
		out.append_array(PackedStringArray(["cover:" + k, "file:" + k]) if on_screen(k)
			else PackedStringArray(["pages:" + k, "cover:" + k]))
	return out


## The steps [param step] is made from: a cover is cut to its pages, but where their number is set by hand; a file holds its
## cover.
func needs(step: String) -> PackedStringArray:
	var k := step.get_slice(":", 1)
	if step.begins_with("file:"):
		return PackedStringArray(["cover:" + k])
	if step.begins_with("cover:") and not on_screen(k) and int(book.bound(k, "pages")) == 0:
		return PackedStringArray(["pages:" + k])
	return PackedStringArray()


## How many pages [param key] has: as many as are set for it, else as were made; 0 where neither is so.
func pages_of(key: String) -> int:
	if book == null or on_screen(key):
		return 0
	var said := int(book.bound(key, "pages"))
	return said if said > 0 else pages_made(key)


## How many pages were made here for [param key], 0 for none.
func pages_made(key: String) -> int:
	return pages_in("pages:" + key)


func _begin(step: String) -> String:
	var key := step.get_slice(":", 1)
	match step.get_slice(":", 0):
		"pages":
			return _begin_tex(step, _source.bind(book, key, pages_of(key)))
		"cover":
			_make_cover(step)
		"file":
			_make_file(step)
	return ""


static func _source(b: Book, key: String, pages: int) -> Dictionary:
	var out := BookTex.fonts(b)
	out["pages.tex"] = BookTex.source(b, key, pages)
	return out


func _named_pages(step: String) -> String:
	return _named(step.get_slice(":", 1)) + "-pages.pdf"


## The sheet [param key]'s cover is drawn on, round [param pages] pages.
func sheet(key: String, pages: int) -> Binding.Wrap:
	return Binding.sheet(binding(key), String(book.setting("trim")), String(book.setting("paper")), pages,
		Binding.size_said(String(book.bound(key, "sheet"))))


## A picture of [param key]'s cover as the book stands, drawn on a worker (`await` it); null where there is nothing to draw. One
## whose pages are not made yet is drawn round [param guess].
func preview(key: String, guess := 200) -> Image:
	if book == null or not _bindings.has(key):
		return null
	var pages := pages_of(key)
	return await Workers.away(_drawn.bind(design(), sheet(key, pages if pages > 0 else guess), book.cover_words(), _picture),
		"book cover")


static func _drawn(d: Dictionary, on: Binding.Wrap, words: Dictionary, picture: Image) -> Image:
	return CoverArt.draw(d, on, words, picture).image(PREVIEW_PX)


func _make_cover(step: String) -> void:
	var key := step.get_slice(":", 1)
	var pages := pages_of(key)
	var wrong := Binding.pages_wrong(binding(key), pages)
	if wrong.is_empty() and not on_screen(key):
		wrong = Binding.size_wrong(binding(key), String(book.setting("trim")),
			Binding.size_said(String(book.bound(key, "sheet"))))
		if wrong.is_empty() and pages == 0:
			wrong = "Its pages are not made yet: the spine is as thick as they are."
	if not wrong.is_empty():
		_why[step] = wrong
		return
	var _me := self
	_doing[step] = "drawing the cover"
	var stamp := String(_stamps.get(step, ""))
	var name := _named(key) + "-cover"
	var dir := folder
	var on := sheet(key, pages)
	var why := String(await Workers.away(_cover_to.bind(design(), on, book.cover_words(), _picture, dir.path_join(name),
		book.title),
		"book cover made", "the cover could not be drawn"))
	var inches := on.size / PrintSheet.PT
	_ended(step, why, {"stamp": stamp, "file": name + (".pdf" if on.wraps else ".jpg"), "said": "%d × %d px" % [on.px,
		roundi(on.px * on.size.y / on.size.x)] if not on.wraps else "%s × %s in, a spine of %s in" % [String.num(inches.x, 3),
		String.num(inches.y, 3), String.num(on.spine.size.x / PrintSheet.PT, 3)]})


static func _cover_to(d: Dictionary, on: Binding.Wrap, words: Dictionary, picture: Image, path: String, title: String) -> String:
	var drawn := CoverArt.draw(d, on, words, picture)
	var img := drawn.image(on.px if on.px > 0 else PICTURE_PX)
	if img == null:
		return "the cover could not be drawn"
	var why := Files.save_image(img, path + ".jpg", 0.95)
	return why if not why.is_empty() or not on.wraps else Files.write_bytes(path + ".pdf", drawn.pdf(title))


func _make_file(step: String) -> void:
	var key := step.get_slice(":", 1)
	var _me := self
	_doing[step] = "putting the book together"
	var stamp := String(_stamps.get(step, ""))
	var name := _named(key) + ".epub"
	var dir := folder
	var why := String(await Workers.away(_file_to.bind(book, key, file_of("cover:" + key), dir.path_join(name)), "book file made",
		"the file could not be written"))
	_ended(step, why, {"stamp": stamp, "file": name, "said": "%s chapters" % str(book.sections(key).filter(
		func(s: Book.Section) -> bool: return s.chapter).size())})


static func _file_to(b: Book, key: String, cover: String, path: String) -> String:
	return BookEpub.write(path, BookEpub.files(b, key, FileAccess.get_file_as_bytes(cover) if FileAccess.file_exists(cover)
		else PackedByteArray(), Time.get_datetime_string_from_system(true) + "Z"))


# What the files of binding [param key] are called.
func _named(key: String) -> String:
	return "%s-%s" % [Manuscript.slug(book.title), key]
