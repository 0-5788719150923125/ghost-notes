extends RefCounted
class_name ImageHeader

## ImageHeader - a picture file's size read from its header alone, never decoding it: PNG, JPEG and WebP. What lays pictures out
## asks it, so a layout of many pictures never waits for every one to be read ([BookPagesPart]).
##
## Test: tests/core/image_header_unit.gd.

## How far into a JPEG its frame header is looked for (bytes): past its metadata, which comes first.
const JPEG_REACH := 1 << 20


## The size of the picture in the file at [param path] (pixels), or zero where it cannot be read from its header.
static func size_of(path: String) -> Vector2i:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return Vector2i.ZERO
	f.big_endian = true
	var head := f.get_buffer(30)
	if head.size() < 24:
		return Vector2i.ZERO
	# PNG: the signature, then IHDR's width and height
	if head.slice(0, 8) == PackedByteArray([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]):
		return Vector2i(_u32(head, 16), _u32(head, 20))
	# WebP: RIFF....WEBP, then its chunk
	if head.slice(0, 4).get_string_from_ascii() == "RIFF" and head.slice(8, 12).get_string_from_ascii() == "WEBP" \
		and head.size() >= 30:
		match head.slice(12, 16).get_string_from_ascii():
			"VP8 ":
				return Vector2i(_u16le(head, 26) & 0x3FFF, _u16le(head, 28) & 0x3FFF)
			"VP8L":
				var b := head.slice(21, 25)
				var bits := b[0] | (b[1] << 8) | (b[2] << 16) | (b[3] << 24)
				return Vector2i((bits & 0x3FFF) + 1, ((bits >> 14) & 0x3FFF) + 1)
			"VP8X":
				return Vector2i((head[24] | (head[25] << 8) | (head[26] << 16)) + 1,
					(head[27] | (head[28] << 8) | (head[29] << 16)) + 1)
		return Vector2i.ZERO
	# JPEG: walk its segments to the first frame header (SOF0-15 but DHT, JPG and DAC)
	if head[0] == 0xFF and head[1] == 0xD8:
		f.seek(2)
		while f.get_position() + 9 < mini(f.get_length(), JPEG_REACH):
			if f.get_8() != 0xFF:
				return Vector2i.ZERO
			var marker := f.get_8()
			while marker == 0xFF:
				marker = f.get_8()
			if marker == 0xD8 or marker == 0x01 or (marker >= 0xD0 and marker <= 0xD7):
				continue
			var length := f.get_16()
			if marker >= 0xC0 and marker <= 0xCF and marker != 0xC4 and marker != 0xC8 and marker != 0xCC:
				f.get_8()
				var h := f.get_16()
				return Vector2i(f.get_16(), h)
			f.seek(f.get_position() + length - 2)
	return Vector2i.ZERO


static func _u32(b: PackedByteArray, at: int) -> int:
	return (b[at] << 24) | (b[at + 1] << 16) | (b[at + 2] << 8) | b[at + 3]


static func _u16le(b: PackedByteArray, at: int) -> int:
	return b[at] | (b[at + 1] << 8)
