extends RefCounted
class_name LeafLine

## LeafLine - a leaf's paper as a book's leaf shader bends it ([constant BoundBookPart.LEAF_SHADER]), for every shader that has to
## keep to one side of a leaf: a pop-up book's pieces ([constant PopupPart.PIECE_SHADER]). One text, set into each shader.
##
## A leaf comes off the spine as its ROLL says ([BookSection]: `vec4(a0, a1, l1, l2)` - it leaves at a0 off its flat, turns to
## a1 over l1 of its length and back to flat over l2), starting a hair past the spine along its flat (`PAST_SPINE`). `roll_line`
## is its line in the leaf's own frame, by its paper's own length ([method BookSection.line], line for line); `off_roll` says how
## far a point stands off the paper, on its face's side or behind it.

const GLSL := """
// how far past the spine a leaf starts, along its flat (page widths)
const float PAST_SPINE = 0.006;
// how many halvings find where a point lies along a leaf's roll
const int ROLL_FINDS = 12;

// One arc of a leaf's line: on from `p` heading `th`, `ds` along a bend of curvature `c`, by its chord (a difference of sines
// over `c` loses its digits as `c` nears 0).
vec2 roll_arc(vec2 p, float th, float c, float ds) {
	float q = 0.5 * c * ds;
	return p + vec2(cos(th + q), sin(th + q)) * ds * (abs(q) < 1e-3 ? 1.0 - q * q / 6.0 : sin(q) / q);
}

// A leaf's paper s along it from the spine, in the leaf's own frame (along its flat, off it toward its face) from where it meets
// the spine: rolled as `roll` and bent away from its face by `crl` along all of it.
vec2 roll_line(float s, vec4 roll, float crl) {
	float c1 = (roll.y - roll.x) / max(roll.z, 1e-5) - crl;
	float c2 = -roll.y / max(roll.w, 1e-5) - crl;
	float s1 = min(s, roll.z);
	vec2 p = roll_arc(vec2(0.0), roll.x, c1, s1);
	float th = roll.x + c1 * s1;
	if (s > roll.z) {
		float s2 = min(s - roll.z, roll.w);
		p = roll_arc(p, th, c2, s2);
		th += c2 * s2;
		if (s > roll.z + roll.w) {
			p = roll_arc(p, th, -crl, s - roll.z - roll.w);
		}
	}
	return p;
}

// How far `at` stands off a leaf's paper, toward its face (+) or behind it (-). `at` is from where the leaf meets the spine; the
// leaf's flat lies along `dir`, its face toward `face`, rolled as `roll` and bent by `crl`. Short of the leaf's start, off its
// start's height.
float off_roll(vec2 at, vec2 dir, vec2 face, vec4 roll, float crl) {
	vec2 q = vec2(dot(at, dir) + PAST_SPINE, dot(at, face));
	float whole = roll.z + roll.w;
	vec2 end = roll_line(whole, roll, crl);
	if (q.x >= end.x) {
		return q.y - roll_line(whole + q.x - end.x, roll, crl).y;
	}
	float lo = 0.0;
	float hi = whole;
	for (int i = 0; i < ROLL_FINDS; i++) {
		float mid = 0.5 * (lo + hi);
		if (roll_line(mid, roll, crl).x < q.x) {
			lo = mid;
		} else {
			hi = mid;
		}
	}
	return q.y - roll_line(0.5 * (lo + hi), roll, crl).y;
}
"""
