// Value noise, its octaves and cells, in any space - shared by every modeled surface: the things
// on the table (prop_common.gdshaderinc) and the table itself (table_common.gdshaderinc).

float hash3(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.71, 0.113, 0.419));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

// The hash at a corner of the lattice. THE LATTICE IS COUNTED IN WHOLE NUMBERS: the hash turns on its input's last bit, and
// `floor(p) + 1.0` folded into its arithmetic may round otherwise than the next cell's own `floor(p)` - the two sides of a
// cell's face then disagree, and the noise is cracked along it by a line a pixel wide.
float corner(ivec3 c) {
	return hash3(vec3(c));
}

float vnoise(vec3 p) {
	ivec3 i = ivec3(floor(p));
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(corner(i), corner(i + ivec3(1, 0, 0)), f.x),
			mix(corner(i + ivec3(0, 1, 0)), corner(i + ivec3(1, 1, 0)), f.x), f.y),
		mix(mix(corner(i + ivec3(0, 0, 1)), corner(i + ivec3(1, 0, 1)), f.x),
			mix(corner(i + ivec3(0, 1, 1)), corner(i + ivec3(1, 1, 1)), f.x), f.y), f.z);
}

float fbm(vec3 p) {
	float s = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		s += a * vnoise(p);
		p = p * 2.07 + vec3(1.7, 9.2, 3.4);
		a *= 0.5;
	}
	return s / 0.9375;
}

// the nearest and second-nearest cell centers' distances, and a number of the nearest cell's own
vec3 cellsid(vec3 p) {
	ivec3 i = ivec3(floor(p));
	vec3 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	float id = 0.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			for (int z = -1; z <= 1; z++) {
				vec3 g = vec3(float(x), float(y), float(z));
				vec3 c = vec3(i + ivec3(x, y, z));
				vec3 o = vec3(hash3(c), hash3(c + 17.1), hash3(c + 33.7));
				float d = length(g + o - f);
				if (d < d1) {
					d2 = d1;
					d1 = d;
					id = hash3(c + 51.3);
				} else if (d < d2) {
					d2 = d;
				}
			}
		}
	}
	return vec3(d1, d2, id);
}

vec2 cells(vec3 p) {
	return cellsid(p).xy;
}
