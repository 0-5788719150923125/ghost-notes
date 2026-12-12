// What a law's terms call in a shader ([method Terms.glsl]), each as [method Formula._call] works it: a division by zero is
// 0, a root of a negative or a log of no more than 0 is 0. `terms_pw` of a negative base by a fraction is 0.
float terms_ov(float a, float b) { return b != 0.0 ? a / b : 0.0; }
float terms_md(float a, float b) { return b != 0.0 ? a - b * floor(a / b) : 0.0; }
float terms_cl(float x, float a, float b) { return clamp(x, min(a, b), max(a, b)); }
float terms_ea(float x) { float c = clamp(x, 0.0, 1.0); return c * c * c * (c * (c * 6.0 - 15.0) + 10.0); }
float terms_pp(float a, float b) { return b != 0.0 ? abs(fract((a - b) / (b * 2.0)) * b * 2.0 - b) : 0.0; }
float terms_fr(float x) { return x - floor(x); }
float terms_sq(float x) { return x >= 0.0 ? sqrt(x) : 0.0; }
float terms_lg(float x) { return x > 0.0 ? log(x) : 0.0; }
float terms_st(float e, float x) { return x >= e ? 1.0 : 0.0; }
float terms_rd(float x) { return sign(x) * floor(abs(x) + 0.5); }
float terms_ss(float a, float b, float x) {
	if (abs(a - b) < 1e-5) {
		return a <= b ? (x <= a ? 0.0 : 1.0) : (x <= b ? 1.0 : 0.0);
	}
	float c = clamp((x - a) / (b - a), 0.0, 1.0);
	return c * c * (3.0 - 2.0 * c);
}
float terms_pw(float a, float b) {
	if (a >= 0.0) {
		return a > 0.0 ? pow(a, b) : (b == 0.0 ? 1.0 : 0.0);
	}
	if (b != floor(b)) {
		return 0.0;
	}
	float m = pow(-a, b);
	return terms_md(b, 2.0) == 1.0 ? -m : m;
}
