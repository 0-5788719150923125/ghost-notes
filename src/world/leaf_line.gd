extends RefCounted
class_name LeafLine

## LeafLine - a leaf's paper as a book's leaf shader bends it ([constant BoundBookPart.LEAF_SHADER]), for every shader that has to
## keep to one side of a leaf: the leaves' own (a resting page under the one turning over it) and a pop-up book's pieces
## ([constant PopupPart.PIECE_SHADER]). One text, set into each shader.
##
## A leaf leaves the spine upright and rolls out flat over `CURL_INTO`, a quarter of an ellipse as tall as its block stands over
## the spine, starting a hair past the spine along its own way (`PAST_SPINE`). `leaf_line` is its center line in the leaf's own
## frame; `off_leaf` says how far a point stands off the paper, on its face's side or behind it, the roll included.

const GLSL := """
// how far from the spine the paper rolls into the binding (page widths), and how far past the spine a leaf starts, along its way
const float CURL_INTO = 0.12;
const float PAST_SPINE = 0.006;
// how many halvings find where a point lies across a leaf's roll
const int ROLL_FINDS = 10;

// A leaf's center line s from the spine in the leaf's own frame, (along it, off it toward its face): flat, bent away from its
// face by `crl` along its width, swelled toward it by `lft` off the spine.
vec2 leaf_line(float s, float crl, float lft) {
	vec2 p = abs(crl) < 1e-4 ? vec2(s, 0.0) : vec2(sin(crl * s), cos(crl * s) - 1.0) / crl;
	return p + vec2(sin(crl * s), cos(crl * s)) * (lft * (1.0 - exp(-s * 7.0)) - lft * 0.3 * s);
}

// How far `at` stands off a leaf's paper, toward its face (+) or behind it (-). `at` is (across, up) from where the leaf's flat
// meets the spine; the leaf lies along `dir`, its face toward `face`, bent by `crl` and swelled by `lft`, and its paper comes
// down by `dip` (across, up) at the spine: a quarter ellipse over CURL_INTO, as leaf_at rolls it. Short of the leaf's start, off
// its start's height; past the roll, off the line.
float off_leaf(vec2 at, vec2 dir, vec2 face, vec2 dip, float crl, float lft) {
	vec2 q = vec2(dot(at, dir), dot(at, face));
	vec2 d = vec2(dot(dip, dir), dot(dip, face));
	if (q.x >= CURL_INTO - PAST_SPINE) {
		return q.y - leaf_line(q.x + PAST_SPINE, crl, lft).y;
	}
	float lo = 0.0;
	float hi = 1.5707963;
	for (int i = 0; i < ROLL_FINDS; i++) {
		float u = 0.5 * (lo + hi);
		if (leaf_line(CURL_INTO * (1.0 - cos(u)), crl, lft).x - PAST_SPINE + d.x * (1.0 - sin(u)) < q.x) {
			lo = u;
		} else {
			hi = u;
		}
	}
	float found = 0.5 * (lo + hi);
	return q.y - leaf_line(CURL_INTO * (1.0 - cos(found)), crl, lft).y - d.y * (1.0 - sin(found));
}
"""
