// The one way ink becomes visible (src/world/ink_picture.gd): a point of a page's ink picture shown once the pen's place on
// the page has passed it. `p` is the picture's texel - R the ink's coverage, G and B coverage times the point's share of its
// write and its write's number, A its ink's slot; `written` is how far the pen has got, in writes (K and the share of write K
// done); `sharp` how quickly a point comes in after the nib passes it (in writes). What it answers is the ink's alpha.
float ink_shown(vec4 p, float written, float sharp) {
	float key = (p.g + p.b) / max(p.r, 1e-5);
	return p.r * clamp((written - key) * sharp, 0.0, 1.0);
}

// The point's ink, a slot of the surface's inks (InkPicture.INKS).
int ink_slot(vec4 p) {
	return int(clamp(p.a + 0.5, 0.0, 7.0));
}
