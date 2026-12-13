// A HASH IN WHOLE NUMBERS: the same number from every compile of a shader, on every card and on the CPU. The card keeps several
// compiles of one shader and changes between them as it draws, and each may round `sin` its own way: `fract(sin(x) * 43758.5)`
// makes a last digit's rounding into another number, so a surface placed by it changes between two drawings of itself on a held
// picture - as if two surfaces fought for one depth. Both multipliers are under 2^31, so GDScript's 64-bit ints hold their
// products whole ([method Lights.noise]).
#ifndef WHOLE_HASH
#define WHOLE_HASH

uint lhash(uint x) {
	x ^= x >> 15u;
	x *= 739982445u;
	x ^= x >> 12u;
	x *= 695872825u;
	x ^= x >> 15u;
	return x;
}

// A number 0..1 for a cell of a lattice, on [param salt]
float lcell(int x, int y, uint salt) {
	return float(lhash(lhash(uint(x) ^ salt) ^ uint(y)) & 65535u) / 65535.0;
}

// ...for the [param k]th of a thing whose own number is [param own]: a uniform, or a varying passed `flat` (an interpolated one
// is another number at each pixel)
float lpick(int k, float own) {
	return lcell(k, 0, floatBitsToUint(own));
}

// Value noise on it
float lnoise(vec2 p, uint salt) {
	vec2 i = floor(p);
	vec2 f = p - i;
	vec2 u = f * f * (3.0 - 2.0 * f);
	int x = int(i.x);
	int y = int(i.y);
	return mix(mix(lcell(x, y, salt), lcell(x + 1, y, salt), u.x),
		mix(lcell(x, y + 1, salt), lcell(x + 1, y + 1, salt), u.x), u.y);
}

#endif
