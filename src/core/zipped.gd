extends RefCounted
class_name Zipped

## Zipped - files packed into one archive, some of them not compressed: what the engine's own [ZIPPacker] never leaves alone, and
## an EPUB's first file must be. The packing is the engine's gzip, whose stream is a zip's and whose end carries its check sum.
##
## Pure: a worker's.
##
## Test: tests/core/zipped_unit.gd.


## The archive holding [param files] (name -> bytes, in their order), those of [param plain] not compressed.
static func of(files: Dictionary, plain := PackedStringArray()) -> PackedByteArray:
	var out := PackedByteArray()
	var listed := PackedByteArray()
	for name: String in files:
		var bytes: PackedByteArray = files[name]
		# (an empty file is packed into nothing)
		var gz := bytes.compress(FileAccess.COMPRESSION_GZIP) if not bytes.is_empty() else PackedByteArray()
		var crc := gz.decode_u32(gz.size() - 8) if not gz.is_empty() else 0
		var stored := bytes.is_empty() or plain.has(name)
		var data := bytes if stored else gz.slice(10, gz.size() - 8)
		var called := name.to_utf8_buffer()
		# what a file's own head and its line in the list at the end both say: the version, a UTF-8 name, how it is packed, a day
		var says := PackedByteArray()
		says.resize(26)
		says.encode_u16(0, 20)
		says.encode_u16(2, 0x800)
		says.encode_u16(4, 0 if stored else 8)
		says.encode_u16(8, 0x21)
		says.encode_u32(10, crc)
		says.encode_u32(14, data.size())
		says.encode_u32(18, bytes.size())
		says.encode_u16(22, called.size())
		var at := out.size()
		out.append_array(PackedByteArray([0x50, 0x4b, 3, 4]))
		out.append_array(says)
		out.append_array(called)
		out.append_array(data)
		listed.append_array(PackedByteArray([0x50, 0x4b, 1, 2, 20, 0]))
		listed.append_array(says)
		var rest := PackedByteArray()
		rest.resize(14)
		rest.encode_u32(10, at)
		listed.append_array(rest)
		listed.append_array(called)
	var foot := PackedByteArray([0x50, 0x4b, 5, 6])
	foot.resize(22)
	foot.encode_u16(8, files.size())
	foot.encode_u16(10, files.size())
	foot.encode_u32(12, listed.size())
	foot.encode_u32(16, out.size())
	out.append_array(listed)
	out.append_array(foot)
	return out
