// A small agent's wings beating: spread level in its mesh, each bent here in two lengths, the hand following the arm, drawn in and
// swept back as it rises, its free edge trailing the stroke. `beat` is how hard (0 to 1), `wide` how far its stroke goes.
uniform float effort = 0.5;        // how hard it beats: 0 gliding, 1 beating
uniform float clock = 0.0;
uniform float shoulder = 0.04;     // how far out its wings begin, and their wrist (lengths)
uniform float wrist = 0.3;

vec3 wing_bent(vec3 p, float phase, float beat, float wide, float raised, float droop) {
	float s = p.x < 0.0 ? -1.0 : 1.0;
	float x = abs(p.x);
	float far = max(x - wrist, 0.0);
	float rising = max(cos(phase), 0.0) * beat;
	float reach = max(wrist * 0.7, 0.05);
	float swept = rising * 0.6 * smoothstep(0.0, reach, far) + (1.0 - beat) * 0.12 * smoothstep(0.0, reach * 1.5, far);
	p.z -= far * sin(swept);
	far *= cos(swept);
	float arm = (min(x, wrist) - shoulder) * (1.0 - 0.14 * rising);
	float a1 = raised + 0.62 * wide * beat * sin(phase);
	float a2 = raised * 0.3 + 0.95 * wide * beat * sin(phase - 0.95) - droop * (1.0 - beat);
	vec3 o = vec3(s * (shoulder + arm * cos(a1) + far * cos(a2)), p.y + arm * sin(a1) + far * sin(a2), p.z);
	o.y += clamp(-p.z, 0.0, 0.5) * (-0.32 * wide * cos(phase - 0.5) * beat) * smoothstep(shoulder, wrist, x);
	return o;
}
