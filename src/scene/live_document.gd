extends RefCounted
class_name LiveDocument

## LiveDocument - how a card hands a playing show what changed: the reading's live document changed only through here, each change
## counted on its holder's `doc_version`, so a format works its document out again only where the count moved ([method version]) -
## never by comparing the document itself each frame. A holder is any object with a `document` (a Dictionary) and a `doc_version`
## (an int): the reading's subtitles, or a test's stand-in.
##
## Test: tests/show/document_publish_check.gd.


## [param part]'s keys laid over [param holder]'s document block [param key] (made where it has none, unless [param
## only_present]), the change counted. A copy of [param part] goes in: changing it after changes nothing.
static func publish(holder: Object, key: String, part: Dictionary, only_present := false) -> void:
	var doc: Variant = holder.get("document") if holder != null else null
	if not (doc is Dictionary):
		return
	if not ((doc as Dictionary).get(key) is Dictionary):
		if only_present:
			return
		(doc as Dictionary)[key] = {}
	((doc as Dictionary)[key] as Dictionary).merge(part.duplicate(true), true)
	_count(holder)


## [param holder]'s document block [param key] replaced by [param block] whole, the change counted.
static func publish_block(holder: Object, key: String, block: Dictionary) -> void:
	var doc: Variant = holder.get("document") if holder != null else null
	if not (doc is Dictionary):
		return
	(doc as Dictionary)[key] = block.duplicate(true)
	_count(holder)


## [param holder]'s document as it stands, as a stamp: its holder and how many times its document has changed, so another holder
## (a reading restarted hands the show new subtitles, counting from 0 again) never reads as the same; -1 for a holder that does
## not count (a format then works it out each time).
static func version(holder: Object) -> int:
	var v: Variant = holder.get("doc_version") if holder != null and is_instance_valid(holder) else null
	if not (v is int):
		return -1
	return ((hash(holder.get_instance_id()) & 0xFFFFFFFF) << 31) | (int(v) & 0x7FFFFFFF)


static func _count(holder: Object) -> void:
	var v: Variant = holder.get("doc_version")
	if v is int:
		holder.set("doc_version", int(v) + 1)
