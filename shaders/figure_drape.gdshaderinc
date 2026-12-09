// How a 3D figure's hanging cloth (a piece with `drape`, src/world/figure_build.gd) lies over its limbs: each vertex inside one
// of the limbs' capsules (`drape_a` to `drape_b`, `drape_r` round, the skeleton's own space, set as it is posed) is pushed out to
// its surface, so the cloth tents over an arm that moves into it rather than the arm coming through; its inside (a face
// toward the limb) only so far, staying within its outside - a garment's to the round less its thickness. Shared by the color
// pass
// and its ink, which must lie where the color does.
const int DRAPE_MOST = 4;
// How far out its inside (a face toward the limb) is pushed, a share of its outside's: the inside stays within.
const float DRAPE_INSIDE = 0.72;
// A garment's thickness (meters): its inside is pushed out to the limb's round less this, where it is set.
uniform float drape_thick = 0.0;
uniform int drape_n = 0;
uniform vec3 drape_a[DRAPE_MOST];
uniform vec3 drape_b[DRAPE_MOST];
uniform float drape_r[DRAPE_MOST];

void drape(inout vec3 v, inout vec3 n) {
	for (int i = 0; i < drape_n; i++) {
		vec3 ab = drape_b[i] - drape_a[i];
		float t = clamp(dot(v - drape_a[i], ab) / max(dot(ab, ab), 1e-6), 0.0, 1.0);
		vec3 c = drape_a[i] + ab * t;
		vec3 d = v - c;
		float l = length(d);
		if (l < drape_r[i] && l > 1e-5) {
			vec3 out_dir = d / l;
			if (dot(n, out_dir) >= 0.0) {
				v = c + out_dir * drape_r[i];
				n = normalize(mix(n, out_dir, 1.0 - l / drape_r[i]));
			} else {
				float inside = drape_thick > 0.0 ? max(drape_r[i] - drape_thick, 0.0) : drape_r[i] * DRAPE_INSIDE;
				if (l < inside) {
					v = c + out_dir * inside;
				}
			}
		}
	}
}
