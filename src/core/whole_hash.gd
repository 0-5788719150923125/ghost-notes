extends RefCounted
class_name WholeHash

## WholeHash - shaders/whole_hash.gdshaderinc's numbers on the CPU: the same number for a cell of a lattice here as a shader draws
## it there, so what is placed here falls where it is drawn there (a hedge on the line between two fields the ground is painted
## in). Whole numbers throughout, so one machine's is another's.
##
## Test: tests/geometry/tiles_unit.gd.


static func mixed(x: int) -> int:
	x = (x ^ (x >> 15)) & 0xFFFFFFFF
	x = (x * 739982445) & 0xFFFFFFFF
	x = x ^ (x >> 12)
	x = (x * 695872825) & 0xFFFFFFFF
	return x ^ (x >> 15)


## A number 0..1 for a cell of a lattice, on [param salt]: the shader's `lcell`.
static func cell(x: int, y: int, salt: int) -> float:
	return float(mixed(mixed((x & 0xFFFFFFFF) ^ salt) ^ (y & 0xFFFFFFFF)) & 65535) / 65535.0
