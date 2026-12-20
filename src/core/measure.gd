extends RefCounted
class_name Measure

## Measure - a true length in words and back (next/true_size.md). A length is stored in meters, whatever it is of - a cell, an
## apple, a galaxy - and shown in the unit that suits it ([constant UNITS]): `said(0.08)` is "8 cm", `said(2300.0)` "2.3 km",
## `said(1.2e22)` "1.27 million ly". `read` takes words back: "12 m", "2.3km", "8" in the unit handed.
##
## Lengths are compared by [method same], by ratio: the engine's `is_equal_approx` calls any two under 0.00001 equal, and a snap
## to a fixed step takes a small one to 0. Written to a file by [method number], every figure of it kept.
##
## A control travels over lengths by ratio, so a millimeter and a kilometer are both a short drag away ([method along], [method
## at]). Pure.
##
## Test: tests/core/measure_unit.gd.

## Every unit a length is shown in, smallest first: `m` how many meters it is, `from` the least length shown in it, `names` what
## it may be written as.
const UNITS: Array[Dictionary] = [
	{"unit": "nm", "m": 1.0e-9, "from": 0.0, "names": ["nm", "nanometer", "nanometers"]},
	{"unit": "µm", "m": 1.0e-6, "from": 1.0e-6, "names": ["µm", "μm", "um", "micron", "microns", "micrometer", "micrometers"]},
	{"unit": "mm", "m": 0.001, "from": 0.001, "names": ["mm", "millimeter", "millimeters"]},
	{"unit": "cm", "m": 0.01, "from": 0.01, "names": ["cm", "centimeter", "centimeters"]},
	{"unit": "m", "m": 1.0, "from": 1.0, "names": ["m", "meter", "meters"]},
	{"unit": "km", "m": 1000.0, "from": 1000.0, "names": ["km", "kilometer", "kilometers"]},
	{"unit": "AU", "m": 1.495978707e11, "from": 1.495978707e10, "names": ["au", "astronomical unit", "astronomical units"]},
	{"unit": "ly", "m": LIGHTYEAR, "from": 9.4607304725808e14,
		"names": ["ly", "lightyear", "lightyears", "light year", "light years"]},
]
const LIGHTYEAR := 9.4607304725808e15
## Words for a number too long to read, largest first.
const GREAT: Array[Array] = [[1.0e12, "trillion"], [1.0e9, "billion"], [1.0e6, "million"]]
## How many figures of a length are shown, and how many are kept in a file.
const FIGURES := 3
const KEPT := 15
## How near two lengths are to be the same one, a share of the larger.
const NEAR := 1.0e-9


## Length [param meters] as a person reads it: "8 cm", "-12.5 m", "1.27 million ly"; "0 m" for none.
static func said(meters: float, figures := FIGURES) -> String:
	var row := row_for(meters)
	return in_unit(meters, String(row["unit"]), figures)


## ...in unit [param unit] (one of [constant UNITS]'), whatever its size: what a control shows while it is dragged.
static func in_unit(meters: float, unit: String, figures := FIGURES) -> String:
	var n := rounded(meters / size_of(unit), figures)
	for g: Array in GREAT:
		if absf(n) >= float(g[0]):
			return "%s %s %s" % [words(rounded(n / float(g[0]), figures)), g[1], unit]
	return "%s %s" % [words(n), unit]


## A thing's size as it is kept (its sides in centimeters, [param text]) as a person is shown it: in the one unit that suits its
## largest side, "30 x 240 x 30 cm" as "0.3 x 2.4 x 0.3 m"; any other words as they are. [param unit] is what one of its
## centimeters truly is, in meters: at 1, "10 x 40 x 10 m".
static func sides(text: String, unit := 0.01) -> String:
	var each := text.trim_suffix(" cm").split(" x ")
	if not text.ends_with(" cm") or each.size() != 3 or not Array(each).all(func(s: String) -> bool: return s.is_valid_float()):
		return text
	return size(Vector3(each[0].to_float(), each[1].to_float(), each[2].to_float()), unit)


## Lengths [param lo] to [param hi] as a person reads them, the unit once where both are in it: "11 to 15 m"; one where they
## read the same.
static func span(lo: float, hi: float, figures := FIGURES) -> String:
	var a := said(lo, figures)
	var b := said(hi, figures)
	if a == b:
		return a
	var unit := String(row_for(hi)["unit"])
	return "%s to %s" % [a.trim_suffix(" " + unit), b]


## Speed [param meters] a second as a person reads it.
static func speed(meters: float, figures := FIGURES) -> String:
	return said(meters, figures) + "/s"


## Three lengths as one size: width x height x depth, in the unit the largest is read in.
static func size(v: Vector3, meters := 1.0) -> String:
	var unit := String(row_for(maxf(absf(v.x), maxf(absf(v.y), absf(v.z))) * meters)["unit"])
	var each := PackedStringArray()
	for a in 3:
		each.append(words(rounded(float(v[a]) * meters / size_of(unit), FIGURES)))
	return "%s %s" % [" x ".join(each), unit]


## The row of [constant UNITS] length [param meters] is shown in: as it is once rounded, so 0.9999 m is "1 m".
static func row_for(meters: float) -> Dictionary:
	var a := absf(rounded(meters, FIGURES))
	if a == 0.0 or not is_finite(a):
		return UNITS[4]
	var out := UNITS[0]
	for u in UNITS:
		if a >= float(u["from"]) * (1.0 - NEAR):
			out = u
	return out


## How many meters unit [param unit] is; 1 and an error for one there is none of.
static func size_of(unit: String) -> float:
	for u in UNITS:
		if String(u["unit"]) == unit:
			return u["m"]
	push_error("ghost: Measure - no unit '%s'" % unit)
	return 1.0


## Words [param text] as a length in meters: a number and a unit, or a bare number in [param unit]. Null where it is none.
static func read(text: String, unit := "m") -> Variant:
	var t := text.strip_edges().to_lower()
	var i := 0
	while i < t.length() and (t[i] in "0123456789.,+-" or (t[i] == "e" and i + 1 < t.length() and t[i + 1] in "0123456789+-")):
		i += 1
	var n := t.substr(0, i).replace(",", "")
	if not n.is_valid_float():
		return null
	var rest := t.substr(i).strip_edges()
	var by := 1.0
	for g: Array in GREAT:
		if rest.begins_with(String(g[1])):
			by = g[0]
			rest = rest.trim_prefix(String(g[1])).strip_edges()
	if rest.is_empty():
		return n.to_float() * by * size_of(unit)
	for u in UNITS:
		if rest in (u["names"] as Array):
			return n.to_float() * by * float(u["m"])
	return null


## Whether lengths [param a] and [param b] are the same, by ratio.
static func same(a: float, b: float, near := NEAR) -> bool:
	return a == b or absf(a - b) <= maxf(absf(a), absf(b)) * near


## [param n] to [param figures] figures, whatever its size.
static func rounded(n: float, figures := KEPT) -> float:
	if n == 0.0 or not is_finite(n):
		return n
	var up := figures - 1 - floori(log(absf(n)) / log(10.0))
	if up > 30 or up < -22:
		# (past what a number's decimals can be written to: by its own power of ten)
		var by := pow(10.0, float(up))
		return roundf(n * by) / by if is_finite(by) and by > 0.0 else n
	return String.num(n, up).to_float() if up >= 0 else roundf(n / pow(10.0, float(-up))) * pow(10.0, float(-up))


## Number [param n] as a file or a formula holds it: every figure, no more zeros than it needs, never a power of ten in letters
## where it can be written out.
static func number(n: float) -> String:
	if n == roundf(n) and absf(n) < 1.0e15:
		return str(int(n))
	return JSON.stringify(n, "", true, true)


## Number [param n] as a person reads it, commas at its thousands.
static func words(n: float) -> String:
	if n == roundf(n) and absf(n) < 1.0e15:
		var s := str(absi(int(n)))
		var out := ""
		while s.length() > 3:
			out = "," + s.right(3) + out
			s = s.left(-3)
		return ("-" if n < 0.0 else "") + s + out
	return String.num(n, 6) if absf(n) >= 0.001 else JSON.stringify(n, "", true, true)


## Where length [param meters] is between [param least] (above 0) and [param most], 0 to 1 by ratio.
static func along(meters: float, least: float, most: float) -> float:
	return clampf(log(maxf(meters, least) / least) / log(most / least), 0.0, 1.0)


## ...and the length at [param share] of that way.
static func at(share: float, least: float, most: float) -> float:
	return least * exp(clampf(share, 0.0, 1.0) * log(most / least))
