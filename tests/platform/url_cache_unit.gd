extends "res://tests/unit_ok_case.gd"

## url_cache_unit - a file fetched once and kept ([UrlCache]): where it is kept and what is taken out of an archive. No fetch, and
## nothing written.
##
##   a unit of tests/platform/platform_units_check.gd (`-- --only=url_cache_unit`)
##
## - A file is kept under its address and member: the same place each time, another for another address or member, named as the
##   member (or the address's file) is; an address's query is no part of the name.
## - An archive made here (a stored file and a deflated one) lists its files and their sizes, and each is read out as it was put
##   in - by its name, by its name without its folder, or, none named, the largest; a member it has not is said (control: bytes
##   that are no archive are not taken for one).
## - A test never fetches: an address wanted is neither fetching nor failed.

func _initialize() -> void:
	print("url_cache_unit")
	var url := "https://texts.example/works/all.zip"
	_ok(UrlCache.path_of(url, "all.txt") == UrlCache.path_of(url, "all.txt")
		and UrlCache.path_of(url, "all.txt").begins_with(UrlCache.DIR)
		and UrlCache.path_of(url, "all.txt").get_file() == "all.txt",
			"a file is kept under its address and member, named as the member")
	_ok(UrlCache.path_of(url, "all.txt").get_base_dir() != UrlCache.path_of(url, "other.txt").get_base_dir()
		and UrlCache.path_of(url).get_base_dir() != UrlCache.path_of(url + "x").get_base_dir(),
			"another member or address, another place")
	_ok(UrlCache.path_of("https://texts.example/a/b.txt?x=1").get_file() == "b.txt", "an address's query is no part of the name")
	_ok(not UrlCache.has(url, "all.txt") and not UrlCache.has(""), "a file never fetched is not kept")

	var small := "a few words".to_utf8_buffer()
	var big := PackedStringArray()
	for i in 400:
		big.append("GEN 1:%d In the beginning, line %d" % [i + 1, i])
	var text := "\n".join(big).to_utf8_buffer()
	var archive := _zip({"about.htm": small, "texts/all.txt": text})
	_ok(UrlCache.is_archive(url, archive) and not UrlCache.is_archive(url, text),
		"an archive is known by its first bytes (control: a text is none)")
	var sizes := UrlCache.members(archive)
	_ok(sizes.size() == 2 and int(sizes["texts/all.txt"]) == text.size() and int(sizes["about.htm"]) == small.size(),
		"it lists its files and their sizes")
	_ok(archive.size() < text.size(), "(the larger is deflated: %d bytes of %d)" % [archive.size(), text.size()])
	_ok(UrlCache.member_of(archive, "texts/all.txt")[0] == text and UrlCache.member_of(archive, "about.htm")[0] == small,
		"each file is read out as it was put in")
	_ok(UrlCache.member_of(archive, "all.txt")[0] == text, "...by its name without its folder")
	_ok(UrlCache.member_of(archive)[0] == text, "...or, none named, the largest")
	var none := UrlCache.member_of(archive, "missing.txt")
	_ok((none[0] as PackedByteArray).is_empty() and String(none[1]).contains("missing.txt")
		and String(none[1]).contains("about.htm"),
		"a member it has not is said, with what it holds")
	_ok(String(UrlCache.member_of(text, "all.txt")[1]) != "", "control: bytes that are no archive give no file")
	_ok(String(UrlCache.bytes_of("ftp://texts.example/all.zip")[1]).contains("no web address"),
		"an address that is no web address is refused")

	UrlCache.want(url, "all.txt")
	_ok(not UrlCache.fetching(url, "all.txt") and UrlCache.failed(url, "all.txt").is_empty(), "a test never fetches")

	print("url_cache_unit: %s" % ("FAILED (%d)" % _fails if _fails > 0 else "ALL OK"))
	quit(1 if _fails > 0 else 0)


## A zip archive of [param files] (`{name: bytes}`), in memory: a file under 64 bytes stored, a larger one deflated.
func _zip(files: Dictionary) -> PackedByteArray:
	var out := PackedByteArray()
	var central := PackedByteArray()
	for name: String in files:
		var data: PackedByteArray = files[name]
		# (an archive holds a bare deflate stream: Godot's, without its two bytes of header and its four of check)
		var zl := data.compress(FileAccess.COMPRESSION_DEFLATE)
		var packed := zl.slice(2, zl.size() - 4) if data.size() >= 64 else data
		var how := 8 if data.size() >= 64 else 0
		var at := out.size()
		var head := PackedByteArray()
		head.resize(30)
		head.encode_u32(0, 0x04034B50)
		head.encode_u16(4, 20)
		head.encode_u16(8, how)
		head.encode_u32(14, _crc(data))
		head.encode_u32(18, packed.size())
		head.encode_u32(22, data.size())
		head.encode_u16(26, name.to_utf8_buffer().size())
		out.append_array(head)
		out.append_array(name.to_utf8_buffer())
		out.append_array(packed)
		var row := PackedByteArray()
		row.resize(46)
		row.encode_u32(0, 0x02014B50)
		row.encode_u16(6, 20)
		row.encode_u16(10, how)
		row.encode_u32(16, _crc(data))
		row.encode_u32(20, packed.size())
		row.encode_u32(24, data.size())
		row.encode_u16(28, name.to_utf8_buffer().size())
		row.encode_u32(42, at)
		central.append_array(row)
		central.append_array(name.to_utf8_buffer())
	var end := PackedByteArray()
	end.resize(22)
	end.encode_u32(0, 0x06054B50)
	end.encode_u16(8, files.size())
	end.encode_u16(10, files.size())
	end.encode_u32(12, central.size())
	end.encode_u32(16, out.size())
	out.append_array(central)
	out.append_array(end)
	return out


## The check an archive keeps of a file's bytes (CRC-32).
func _crc(data: PackedByteArray) -> int:
	var c := 0xFFFFFFFF
	for b in data:
		c ^= b
		for _k in 8:
			c = (c >> 1) ^ (0xEDB88320 if c & 1 else 0)
	return c ^ 0xFFFFFFFF
