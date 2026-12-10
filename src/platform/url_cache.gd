extends RefCounted
class_name UrlCache

## UrlCache - a file fetched from the web once and kept for good: a text a show reads from (a scripture, a statute book), asked
## for by its address and, where the address is a zip archive, the name of the file inside it. What asks names both every time;
## the first ask downloads it, every later one reads the copy under [constant DIR], whatever note or show asks.
##
## Use: [method want] wherever the file may be needed soon (it starts the fetch on a worker and returns at once; nothing happens
## where the file is kept already), [method has] and [method path_of] to read it, [method failed] for why a fetch did not land.
## [method fetch] is the fetch itself, for a caller already on a worker. A test never fetches ([method want] does nothing in one).
##
## Nothing of the note or its author goes with the request: the address, and nothing else.
##
## Test: tests/platform/url_cache_unit.gd (where a file is kept, an archive's member chosen).

## Where every fetched file is kept, each in a folder named by its address and member ([method key_of]).
const DIR := "user://cache/url"
## How long one fetch may take (seconds), and how many times an address may send it on to another.
const FETCH_MOST := 600.0
const HOPS_MOST := 5
## The largest file kept (bytes).
const SIZE_MOST := 256 * 1024 * 1024

static var _lock := Mutex.new()
## Each fetch under way or failed, by [method key_of]: "" under way, else why it failed.
static var _state := {}


## What [param url]'s file ([param member] of it, where it is an archive) is kept under.
static func key_of(url: String, member := "") -> String:
	return ("%s|%s" % [url.strip_edges(), member.strip_edges()]).sha256_text().left(16)


## Where [param url]'s file is kept ([param member]: the file of that name inside the archive it is), fetched or not.
static func path_of(url: String, member := "") -> String:
	var name := member.strip_edges().get_file() if not member.strip_edges().is_empty() \
		else url.strip_edges().get_slice("?", 0).get_file()
	name = name.validate_filename()
	return DIR.path_join(key_of(url, member)).path_join(name if not name.is_empty() else "file")


## Whether [param url]'s file is kept already.
static func has(url: String, member := "") -> bool:
	if url.strip_edges().is_empty():
		return false
	var path := path_of(url, member)
	_lock.lock()
	var kept := _kept.has(path)
	_lock.unlock()
	if not kept and FileAccess.file_exists(path):
		kept = true
		_lock.lock()
		_kept[path] = true
		_lock.unlock()
	return kept


static var _kept: Dictionary[String, bool] = {}      # the files seen kept: asked of the disk once


## Whether [param url]'s file is being fetched now.
static func fetching(url: String, member := "") -> bool:
	_lock.lock()
	var busy := _state.has(key_of(url, member)) and String(_state[key_of(url, member)]).is_empty()
	_lock.unlock()
	return busy


## Why [param url]'s last fetch did not land, "" where none failed.
static func failed(url: String, member := "") -> String:
	_lock.lock()
	var why := String(_state.get(key_of(url, member), ""))
	_lock.unlock()
	return why


## [param url]'s file fetched on a worker where it is not kept and no fetch of it is under way: returns at once. A fetch that
## failed is tried again at the next ask.
static func want(url: String, member := "") -> void:
	if url.strip_edges().is_empty() or has(url, member) or Files.is_probe_launch(OS.get_cmdline_args()):
		return
	var key := key_of(url, member)
	_lock.lock()
	var busy := _state.has(key) and String(_state[key]).is_empty()
	if not busy:
		_state[key] = ""
	_lock.unlock()
	if busy:
		return
	Workers.release(WorkerThreadPool.add_task(_fetch_away.bind(url, member, key), false, "fetch a file"))


## [method want]'s fetch, on its worker: kept, or why not said in the log and held for [method failed].
static func _fetch_away(url: String, member: String, key: String) -> void:
	var why := fetch(url, member)
	_lock.lock()
	if why.is_empty():
		_state.erase(key)
	else:
		_state[key] = why
	_lock.unlock()
	print(("ghost: fetched %s" % url) if why.is_empty() else ("ghost: %s was not fetched: %s" % [url, why]))


## [param url]'s file fetched and kept, waiting for it: a worker's call, never the app's thread's. "" once it is kept (at once
## where it was already), else why not.
static func fetch(url: String, member := "") -> String:
	if has(url, member):
		return ""
	var got := bytes_of(url.strip_edges())
	if not String(got[1]).is_empty():
		return String(got[1])
	var bytes: PackedByteArray = got[0]
	if is_archive(url, bytes):
		var inside := member_of(bytes, member.strip_edges())
		if not String(inside[1]).is_empty():
			return String(inside[1])
		bytes = inside[0]
	elif not member.strip_edges().is_empty():
		return "%s is no archive to take %s out of" % [url, member]
	if bytes.is_empty():
		return "%s is empty" % url
	return Files.write_bytes(path_of(url, member), bytes)


## Whether what [param url] gave ([param bytes]) is a zip archive: by its first bytes, whatever its name.
static func is_archive(_url: String, bytes: PackedByteArray) -> bool:
	return bytes.size() > 4 and bytes[0] == 0x50 and bytes[1] == 0x4B and bytes[2] == 0x03 and bytes[3] == 0x04


## File [param member] of zip archive [param archive] (its bytes): `[bytes, why not]`. With no member named, the archive's largest
## file. The archive is read from memory: nothing is written.
static func member_of(archive: PackedByteArray, member := "") -> Array:
	var sizes := members(archive)
	if sizes.is_empty():
		return [PackedByteArray(), "the archive could not be read"]
	var pick := member
	if pick.is_empty():
		for name: String in sizes:
			if pick.is_empty() or int(sizes[name]) > int(sizes[pick]):
				pick = name
	elif not sizes.has(pick):
		# (named without its folder: the one file of that name)
		for name: String in sizes:
			if name.get_file() == pick:
				pick = name
				break
	if not sizes.has(pick):
		return [PackedByteArray(), "the archive holds no %s (it holds %s)" % [member, ", ".join(PackedStringArray(sizes.keys()))]]
	if int(sizes[pick]) > SIZE_MOST:
		return [PackedByteArray(), "%s is larger than is kept" % pick]
	var out := _inflated(archive, pick)
	return [out, "" if not out.is_empty() else "%s could not be read out of the archive" % pick]


## Each file of zip archive [param archive] and its size unpacked (bytes), read off its central directory; {} where it has none.
static func members(archive: PackedByteArray) -> Dictionary:
	var out := {}
	var end := _end_record(archive)
	if end < 0:
		return out
	var count := archive.decode_u16(end + 10)
	var at := archive.decode_u32(end + 16)
	for _i in count:
		if at + 46 > archive.size() or archive.decode_u32(at) != 0x02014B50:
			break
		var name_n := archive.decode_u16(at + 28)
		var name := archive.slice(at + 46, at + 46 + name_n).get_string_from_utf8()
		if not name.ends_with("/"):
			out[name] = archive.decode_u32(at + 24)
		at += 46 + name_n + archive.decode_u16(at + 30) + archive.decode_u16(at + 32)
	return out


## Where zip archive [param archive]'s end record begins, -1 where it has none.
static func _end_record(archive: PackedByteArray) -> int:
	var i := archive.size() - 22
	var least := maxi(0, archive.size() - 22 - 65535)
	while i >= least:
		if archive.decode_u32(i) == 0x06054B50:
			return i
		i -= 1
	return -1


## File [param name] of zip archive [param archive] unpacked (stored or deflated), empty where it cannot be.
static func _inflated(archive: PackedByteArray, name: String) -> PackedByteArray:
	var end := _end_record(archive)
	var at := archive.decode_u32(end + 16)
	for _i in archive.decode_u16(end + 10):
		if at + 46 > archive.size() or archive.decode_u32(at) != 0x02014B50:
			break
		var name_n := archive.decode_u16(at + 28)
		if archive.slice(at + 46, at + 46 + name_n).get_string_from_utf8() == name:
			var how := archive.decode_u16(at + 10)
			var packed := archive.decode_u32(at + 20)
			var whole := archive.decode_u32(at + 24)
			var local := archive.decode_u32(at + 42)
			if local + 30 > archive.size():
				return PackedByteArray()
			var from := local + 30 + archive.decode_u16(local + 26) + archive.decode_u16(local + 28)
			var data := archive.slice(from, from + packed)
			if how == 0:
				return data
			if how != 8 or whole <= 0:
				return PackedByteArray()
			# (an archive's file is a bare deflate stream: read as a gzip stream, with the check and size its entry keeps)
			var gz := PackedByteArray([0x1F, 0x8B, 0x08, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xFF])
			gz.append_array(data)
			gz.append_array(archive.slice(at + 16, at + 20))
			gz.append_array(archive.slice(at + 24, at + 28))
			return gz.decompress(whole, FileAccess.COMPRESSION_GZIP)
		at += 46 + name_n + archive.decode_u16(at + 30) + archive.decode_u16(at + 32)
	return PackedByteArray()


## What [param url] answers a GET with, followed where it sends the request on: `[bytes, why not]`. Waits for it: a worker's call.
static func bytes_of(url: String, hops := HOPS_MOST) -> Array:
	var none := PackedByteArray()
	var parts := RegEx.create_from_string("^(https?)://([^/:?#]+)(?::(\\d+))?([^#]*)").search(url)
	if parts == null:
		return [none, "%s is no web address" % url]
	var secure := parts.get_string(1) == "https"
	var host := parts.get_string(2)
	var port := int(parts.get_string(3)) if not parts.get_string(3).is_empty() else (443 if secure else 80)
	var path := parts.get_string(4) if parts.get_string(4).begins_with("/") else "/" + parts.get_string(4)
	var http := HTTPClient.new()
	if http.connect_to_host(host, port, TLSOptions.client() if secure else null) != OK:
		return [none, "%s could not be reached" % host]
	var until := Time.get_ticks_msec() + int(FETCH_MOST * 1000.0)
	while http.get_status() == HTTPClient.STATUS_RESOLVING or http.get_status() == HTTPClient.STATUS_CONNECTING:
		http.poll()
		OS.delay_msec(10)
		if Time.get_ticks_msec() > until:
			return [none, "%s did not answer in time" % host]
	if http.get_status() != HTTPClient.STATUS_CONNECTED:
		return [none, "%s could not be reached" % host]
	if http.request(HTTPClient.METHOD_GET, path, PackedStringArray(["Accept: */*"])) != OK:
		return [none, "%s could not be asked" % host]
	while http.get_status() == HTTPClient.STATUS_REQUESTING:
		http.poll()
		OS.delay_msec(10)
		if Time.get_ticks_msec() > until:
			return [none, "%s did not answer in time" % host]
	if not http.has_response():
		return [none, "%s gave no answer" % host]
	var code := http.get_response_code()
	if code >= 300 and code < 400:
		var to := ""
		var heads := http.get_response_headers_as_dictionary()
		for k: String in heads:
			if k.to_lower() == "location":
				to = String(heads[k])
		if to.is_empty() or hops <= 0:
			return [none, "%s sent the request on too many times" % host]
		if to.begins_with("/"):
			to = "%s://%s%s%s" % [parts.get_string(1), host, (":" + parts.get_string(3)) if not parts.get_string(3).is_empty()
				else "", to]
		return bytes_of(to, hops - 1)
	if code != 200:
		return [none, "%s answered %d" % [host, code]]
	var out := PackedByteArray()
	while http.get_status() == HTTPClient.STATUS_BODY:
		http.poll()
		var chunk := http.read_response_body_chunk()
		if chunk.is_empty():
			OS.delay_msec(5)
		else:
			out.append_array(chunk)
		if out.size() > SIZE_MOST:
			return [none, "%s is larger than is kept" % url]
		if Time.get_ticks_msec() > until:
			return [none, "%s did not finish in time" % host]
	return [out, ""]
