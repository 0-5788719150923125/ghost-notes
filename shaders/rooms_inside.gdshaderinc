// THE ROOMS BEHIND A BUILDING'S OWN WINDOWS ([Insides], a row's `insides`): each pane of a part named `window` looks into a room as
// deep as it is told, worked out from the way it is looked into, so a pan past it slides the far wall behind the frame: papered walls, a
// floor, a lamp hung from the ceiling, and what stands there - a table, a chair by a lamp, shelves, a bed, a stove, plants, somebody at
// them where people are asked for - each drawn flat at its own depth; or a great hall, its walls pilasters and gilding, a sunburst on the
// far one, palms and sofas under a chandelier. EVERY ROOM HAS ITS WAYS OUT, into the house and never through the glass: a door in the
// far wall, and in the walls between one room and the next. Every room its own by its house's number and where it is in it. Seen from too far to tell
// them apart they are the light they give on the whole. Include it after whole_hash.gdshaderinc.

// How many rooms are lit (0: a row with no insides), how bright a lit one is, how many have somebody in, and whether they are halls; how wide, high and deep a room is (m, the world's).
uniform vec4 copy_insides = vec4(0.0);
uniform vec3 copy_room = vec3(0.01, 0.007, 0.01);

// Where the house stands (m, the world's), and which way its own level frame's x runs (w: radians). (One and no more: a shader has 32
// varyings at most, and prop.gdshader has the rest.)
varying flat vec4 room_from;

// ...of a house standing as `model` says.
vec4 rooms_from(mat4 model) {
	vec3 x = abs(normalize(model[0].xyz).y) < 0.6 ? model[0].xyz : model[2].xyz;
	return vec4(model[3].xyz, atan(x.z, x.x + 1e-9));
}

float r_box(vec2 p, vec2 c, vec2 half_size, float round_by) {
	vec2 q = abs(p - c) - half_size + round_by;
	return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - round_by;
}

vec3 r_hue(float h, float s, float v) {
	vec3 k = clamp(abs(fract(vec3(h) + vec3(0.0, 0.6667, 0.3333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
	return v * mix(vec3(1.0), k, s);
}

// A door in a wall at `p` (m of life: 0 its middle and its foot), `wide` and `high`, of one leaf or two (`pair`), of `wood` in a frame of
// `rim`, a round light in each leaf with the lamp of what is behind it: its color and how much of it.
vec4 r_door(vec2 p, float wide, float high, bool pair, vec3 wood, vec3 rim, float px) {
	float e = max(px, 0.006);
	float leaf = r_box(p, vec2(0.0, high * 0.5), vec2(wide * 0.5, high * 0.5), 0.02);
	vec4 o = vec4(rim, 1.0 - smoothstep(-e, e, leaf - 0.11));
	o.rgb = mix(o.rgb, wood, 1.0 - smoothstep(-e, e, leaf));
	float half_leaf = pair ? wide * 0.25 : 0.0;
	vec2 q = vec2(pair ? abs(p.x) - half_leaf : p.x, p.y);
	float across = pair ? wide * 0.25 : wide * 0.5;
	// a panel below and a light above
	float panel = abs(r_box(q, vec2(0.0, high * 0.28), vec2(across * 0.66, high * 0.17), 0.02)) - 0.018;
	o.rgb = mix(o.rgb, wood * 0.45, 1.0 - smoothstep(-e, e, panel));
	float round_light = length(q - vec2(0.0, high * 0.71)) - across * 0.5;
	o.rgb = mix(o.rgb, rim * 1.1, 1.0 - smoothstep(-e, e, round_light - 0.04));
	o.rgb = mix(o.rgb, vec3(1.7, 1.15, 0.6), 1.0 - smoothstep(-e, e, round_light));
	o.rgb = pair && abs(p.x) < 0.02 ? wood * 0.3 : o.rgb;
	float knob = length(vec2(abs(q.x) - across * 0.78, p.y - high * 0.47)) - 0.045;
	o.rgb = mix(o.rgb, rim * 1.5, 1.0 - smoothstep(-e, e, knob));
	return o;
}

// Someone from the front at `p` (m, their feet at 0, life size), standing or sitting (`sits`), in color `c`: its color and how much of it.
vec4 r_person(vec2 p, float sits, vec3 c, vec3 skin, vec3 hair, float px) {
	float up = mix(0.0, -0.42, sits);
	float body = r_box(p, vec2(0.0, 1.12 + up), vec2(0.2, 0.34), 0.13);
	float legs = r_box(p, vec2(0.0, 0.42 + up * 0.5), vec2(0.15, 0.42 + up * 0.5), 0.06);
	float head = length((p - vec2(0.0, 1.6 + up)) * vec2(1.12, 1.0)) - 0.115;
	float mop = length((p - vec2(0.0, 1.64 + up)) * vec2(1.0, 1.05)) - 0.125;
	float arm = r_box(vec2(abs(p.x), p.y), vec2(0.23, 1.08 + up), vec2(0.055, 0.28), 0.05);
	vec4 o = vec4(0.0);
	float e = max(px, 0.004);
	o = mix(o, vec4(c * 0.45, 1.0), 1.0 - smoothstep(-e, e, legs));
	o = mix(o, vec4(c * 0.85, 1.0), 1.0 - smoothstep(-e, e, arm));
	o = mix(o, vec4(c, 1.0), 1.0 - smoothstep(-e, e, body));
	o = mix(o, vec4(hair, 1.0), 1.0 - smoothstep(-e, e, mop));
	o = mix(o, vec4(skin, 1.0), (1.0 - smoothstep(-e, e, head)) * smoothstep(1.67 + up, 1.64 + up, p.y));
	return o;
}

// What stands in room `salt` in a plane across it at `p` (m of life: 0 its middle and its floor), a room `wide` across, `near` the plane
// nearer the glass: its color and how much of it.
vec4 r_things(vec2 p, float wide, float near, uint salt, float t, float px) {
	float e = max(px, 0.004);
	float holds = floor(lcell(11, 0, salt) * 6.0);
	vec3 wood = mix(vec3(0.30, 0.15, 0.07), vec3(0.55, 0.33, 0.16), lcell(12, 0, salt));
	vec3 cloth_a = r_hue(lcell(13, 0, salt), 0.65, 0.75);
	vec3 cloth_b = r_hue(lcell(14, 0, salt), 0.6, 0.7);
	vec3 skin = mix(vec3(0.34, 0.19, 0.12), vec3(0.9, 0.68, 0.54), lcell(15, 0, salt));
	vec3 hair = mix(vec3(0.05, 0.035, 0.03), vec3(0.45, 0.24, 0.1), lcell(16, 0, salt) * lcell(16, 1, salt));
	float lean = 0.03 * sin(t * (0.5 + lcell(17, 0, salt)) + lcell(17, 1, salt) * 6.28);
	float side = lcell(18, 0, salt) < 0.5 ? -1.0 : 1.0;
	p.x *= side;
	float home = step(lcell(19, 0, salt) + 1e-4, copy_insides.z);
	vec4 o = vec4(0.0);
	if (near > 0.5) {
		// a table before them, a plant or a chair's back
		if (holds < 2.0) {
			float d = min(r_box(p, vec2(0.0, 0.74), vec2(0.72, 0.03), 0.01), r_box(vec2(abs(p.x), p.y), vec2(0.6, 0.37), vec2(0.035, 0.37), 0.01));
			o = mix(o, vec4(wood, 1.0), 1.0 - smoothstep(-e, e, d));
			float cup = min(r_box(p, vec2(-0.3, 0.81), vec2(0.05, 0.05), 0.02), r_box(p, vec2(0.34, 0.84), vec2(0.09, 0.08), 0.06));
			o = mix(o, vec4(cloth_b * 1.2, 1.0), 1.0 - smoothstep(-e, e, cup));
		} else if (holds < 4.0) {
			vec2 q = p - vec2(wide * 0.36, 0.0);
			float leaf = 1.0;
			for (int i = 0; i < 5; i++) {
				float a = (float(i) - 2.0) * 0.42 + lean;
				vec2 r = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a))) * (q - vec2(0.0, 0.42));
				leaf = min(leaf, (length((r - vec2(0.0, 0.42)) * vec2(4.2, 1.0)) - 0.42) * 0.3);
			}
			o = mix(o, vec4(0.12, 0.42, 0.2, 1.0), 1.0 - smoothstep(-e, e, leaf));
			o = mix(o, vec4(cloth_a, 1.0), 1.0 - smoothstep(-e, e, r_box(q, vec2(0.0, 0.22), vec2(0.17, 0.22), 0.05)));
		}
		return o;
	}
	if (holds < 2.0) {
		// two chairs at a table
		float backs = r_box(vec2(abs(p.x) - 0.6, p.y), vec2(0.0, 0.62), vec2(0.2, 0.42), 0.06);
		o = mix(o, vec4(wood * 0.8, 1.0), 1.0 - smoothstep(-e, e, backs));
		vec4 a = r_person(p - vec2(-0.52 + lean, 0.0), 1.0, cloth_a, skin, hair, px);
		vec4 b = r_person(p - vec2(0.52 - lean * 0.7, 0.0), holds, cloth_b, skin * 0.9, hair.zyx + 0.04, px);
		o = mix(o, vec4(a.rgb, 1.0), a.a * home);
		o = mix(o, vec4(b.rgb, 1.0), b.a * home);
	} else if (holds < 3.0) {
		// a chair by a tall lamp
		float chair = min(r_box(p, vec2(-0.5, 0.62), vec2(0.42, 0.55), 0.16), r_box(p, vec2(-0.5, 0.3), vec2(0.52, 0.3), 0.1));
		o = mix(o, vec4(cloth_b * 0.7, 1.0), 1.0 - smoothstep(-e, e, chair));
		vec4 a = r_person(p - vec2(-0.5 + lean * 0.4, 0.0), 1.0, cloth_a, skin, hair, px);
		o = mix(o, vec4(a.rgb, 1.0), a.a * home);
		float pole = r_box(p, vec2(0.45, 0.72), vec2(0.018, 0.72), 0.005);
		o = mix(o, vec4(wood * 0.6, 1.0), 1.0 - smoothstep(-e, e, pole));
		float shade = r_box(vec2(p.x - 0.45, p.y) / vec2(1.0 - (p.y - 1.5) * 0.9, 1.0), vec2(0.0, 1.52), vec2(0.2, 0.14), 0.02);
		o = mix(o, vec4(vec3(2.6, 1.9, 1.1), 1.0), 1.0 - smoothstep(-e, e, shade));
	} else if (holds < 4.0) {
		// shelves of books and jars
		if (r_box(p, vec2(0.35, 1.0), vec2(0.62, 1.0), 0.0) < 0.0) {
			vec2 c = vec2((p.x + 0.27) / 0.09, p.y / 0.4);
			vec2 f = fract(c);
			float tall = 0.45 + 0.4 * lcell(int(c.x), int(c.y), salt);
			vec3 book = r_hue(lcell(int(c.x) + 40, int(c.y), salt), 0.6, 0.65);
			o = vec4(f.y < 0.08 ? wood * 1.1 : (f.y < tall && f.x > 0.1 ? book : wood * 0.35), 1.0);
		}
		vec4 a = r_person(p - vec2(-0.55 + lean, 0.0), 0.0, cloth_a, skin, hair, px);
		o = mix(o, vec4(a.rgb, 1.0), a.a * home);
	} else if (holds < 5.0) {
		// a bed under a quilt
		float bed = r_box(p, vec2(0.0, 0.3), vec2(0.95, 0.3), 0.08);
		float squares = mod(floor(p.x / 0.16) + floor(p.y / 0.16), 2.0);
		o = mix(o, vec4(mix(cloth_a, cloth_b, squares), 1.0), 1.0 - smoothstep(-e, e, bed));
		o = mix(o, vec4(wood, 1.0), 1.0 - smoothstep(-e, e, r_box(p, vec2(-1.0, 0.55), vec2(0.05, 0.55), 0.02)));
		o = mix(o, vec4(vec3(0.92, 0.9, 0.84), 1.0), 1.0 - smoothstep(-e, e, r_box(p, vec2(-0.7, 0.66), vec2(0.24, 0.09), 0.08)));
	} else {
		// a stove and a worktop
		o = mix(o, vec4(cloth_b * 0.6, 1.0), 1.0 - smoothstep(-e, e, r_box(p, vec2(0.4, 0.45), vec2(0.75, 0.45), 0.02)));
		o = mix(o, vec4(0.75, 0.42, 0.2, 1.0), 1.0 - smoothstep(-e, e, r_box(p, vec2(0.6, 1.02), vec2(0.14, 0.11), 0.03)));
		o = mix(o, vec4(1.8, 0.7, 0.2, 1.0), 1.0 - smoothstep(-e, e, r_box(p, vec2(0.6, 0.45), vec2(0.18, 0.12), 0.02)));
		vec4 a = r_person(p - vec2(-0.1 + lean, 0.0), 0.0, cloth_a, skin, hair, px);
		o = mix(o, vec4(a.rgb, 1.0), a.a * home);
	}
	return o;
}

// How high a hall is in life (m), and how far apart its pilasters are.
const float HALL = 7.0;
const float BAY = 2.4;

// A hall's wall at `p` (m of life along it and up it), `wide` along, of `stone`; `far` the one across from the glass.
vec3 hall_wall(vec2 p, float wide, bool far, vec3 stone, uint salt) {
	vec3 gold = vec3(0.95, 0.66, 0.27);
	float x = p.x - wide * 0.5;
	float bay = (fract(x / BAY) - 0.5) * BAY;
	float vein = sin(p.x * 3.1 + 2.3 * sin(p.y * 1.7 + p.x) + float(salt & 15u)) * sin(p.y * 2.3 + 1.9 * sin(p.x * 1.3));
	vec3 c = stone * (0.92 + 0.14 * smoothstep(0.75, 1.0, vein));
	// a lamp on the wall in each bay, its light thrown up and down it
	float throws = exp(-bay * bay * 5.0) * exp(-abs(p.y - 3.4) * 0.75);
	c += (stone * 0.8 + gold * 0.35) * throws * 1.3;
	if (far) {
		// the sunburst: a fan of gold over the middle of it
		vec2 q = vec2(x, p.y - 2.3);
		float r = length(q);
		if (q.y > 0.0 && r < 3.1) {
			float ray = step(0.5, fract(atan(q.y, q.x) / 3.14159 * 8.5 + 0.25));
			c = mix(stone * 0.35, gold * (0.55 + 0.35 * r / 3.1), ray * step(0.85, r));
			c = r < 0.8 ? vec3(1.6, 1.15, 0.6) : c;
			c = abs(r - 3.0) < 0.07 || abs(r - 0.85) < 0.06 || abs(r - 2.1) < 0.04 ? gold * 1.15 : c;
		}
	}
	float post = 0.5 * BAY - abs(bay);
	if (post < 0.3) {
		c = mix(stone, vec3(0.9, 0.84, 0.7), 0.55) * (0.72 + 0.28 * cos(post * 62.0));
		c = p.y > 5.5 && p.y < 5.95 ? gold * (0.8 + 0.3 * step(0.5, fract(p.y * 9.0))) : c;
	}
	c = p.y < 0.9 ? stone * 0.22 : c;
	c = abs(p.y - 0.93) < 0.045 || abs(p.y - 6.05) < 0.06 || abs(p.y - 6.35) < 0.04 ? gold : c;
	return c;
}

// What stands in hall `salt` in a plane across it at `p` (m of life: 0 its middle and its floor), a hall `wide` across, `near` the plane
// nearer the glass: its color and how much of it.
vec4 hall_things(vec2 p, float wide, float near, uint salt, float px) {
	float e = max(px, 0.006);
	vec3 gold = vec3(0.95, 0.66, 0.27);
	vec3 plush = r_hue(lcell(33, 0, salt) < 0.5 ? 0.98 : 0.46, 0.75, 0.42);
	float holds = floor(lcell(31, 0, salt) * 3.0);
	vec4 o = vec4(0.0);
	if (near > 0.5) {
		// a palm in an urn to either side
		vec2 q = vec2(abs(p.x) - wide * 0.5 + 1.2, p.y);
		float leaf = 1.0;
		for (int i = 0; i < 7; i++) {
			float a = (float(i) - 3.0) * 0.44;
			vec2 r = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a))) * (q - vec2(0.0, 1.5));
			r.x += r.y * r.y * 0.16 * sign(a);
			leaf = min(leaf, (length((r - vec2(0.0, 0.85)) * vec2(6.5, 1.0)) - 0.85) * 0.2);
		}
		o = mix(o, vec4(0.10, 0.36, 0.17, 1.0), 1.0 - smoothstep(-e, e, leaf));
		o = mix(o, vec4(0.16, 0.11, 0.06, 1.0), 1.0 - smoothstep(-e, e, r_box(q, vec2(0.0, 1.2), vec2(0.05, 0.5), 0.02)));
		float urn = r_box(q / vec2(0.75 + 0.35 * q.y, 1.0), vec2(0.0, 0.42), vec2(0.4, 0.42), 0.08);
		o = mix(o, vec4(gold * (0.45 + 0.4 * smoothstep(-0.4, 0.3, q.x)), 1.0), 1.0 - smoothstep(-e, e, urn));
		if (holds < 1.0) {
			// a low table with a lamp between them
			float top = min(r_box(p, vec2(0.0, 0.52), vec2(0.8, 0.045), 0.02), r_box(p, vec2(0.0, 0.25), vec2(0.12, 0.25), 0.02));
			o = mix(o, vec4(0.09, 0.07, 0.06, 1.0), 1.0 - smoothstep(-e, e, top));
			o = mix(o, vec4(2.4, 1.7, 0.9, 1.0), 1.0 - smoothstep(-e, e, length((p - vec2(0.0, 0.86)) * vec2(1.0, 1.25)) - 0.2));
		}
		return o;
	}
	if (holds < 1.0) {
		// two sofas, their backs scalloped as shells
		vec2 q = vec2(abs(p.x) - 1.5, p.y);
		float back = min(r_box(q, vec2(0.0, 0.55), vec2(1.05, 0.5), 0.2), length((q - vec2(0.0, 0.95)) * vec2(0.75, 1.0)) - 0.55);
		o = mix(o, vec4(plush * (0.7 + 0.4 * cos(q.x * 16.0)), 1.0), 1.0 - smoothstep(-e, e, back));
		o = mix(o, vec4(plush * 1.25, 1.0), 1.0 - smoothstep(-e, e, r_box(q, vec2(0.0, 0.36), vec2(1.15, 0.2), 0.08)));
	} else if (holds < 2.0) {
		// a long bar, bottles lit from behind on its shelves
		float shelf = r_box(p, vec2(0.0, 2.1), vec2(2.5, 1.15), 0.3);
		if (shelf < 0.0) {
			vec2 c = vec2(p.x / 0.16, p.y / 0.55);
			vec2 f = fract(c);
			vec3 bottle = r_hue(lcell(int(c.x) + 60, int(c.y), salt), 0.75, 0.8);
			bool in_one = abs(f.x - 0.5) < (f.y < 0.55 ? 0.34 : 0.13) && f.y > 0.06 && f.y < 0.8;
			o = vec4(f.y < 0.06 ? gold : (in_one ? bottle * 1.2 : vec3(1.0, 0.7, 0.36) * 0.75), 1.0);
		}
		o = mix(o, vec4(gold, 1.0), 1.0 - smoothstep(-e, e, abs(shelf) - 0.05));
		float bar = r_box(p, vec2(0.0, 0.55), vec2(2.7, 0.55), 0.05);
		o = mix(o, vec4(vec3(0.2, 0.08, 0.05) * (0.8 + 0.5 * step(0.5, fract(p.x * 2.5))), 1.0), 1.0 - smoothstep(-e, e, bar));
		o = mix(o, vec4(gold * 1.1, 1.0), 1.0 - smoothstep(-e, e, r_box(p, vec2(0.0, 1.1), vec2(2.8, 0.05), 0.02)));
		o = mix(o, vec4(plush, 1.0), 1.0 - smoothstep(-e, e, r_box(vec2(mod(p.x + 0.45, 0.9) - 0.45, p.y), vec2(0.0, 0.76), vec2(0.17, 0.05), 0.03) + step(2.4, abs(p.x))));
	} else {
		// a stair climbing to a landing, its steps edged in gold
		vec2 q = vec2(abs(p.x), p.y);
		float up = q.x - 1.1;
		float step_at = floor(up / 0.3) * 0.17 + 0.17;
		bool flight = up > 0.0 && q.y < step_at + 1.2 && q.y < 3.0;
		if (flight || (q.y < 1.4 && q.x < 1.1)) {
			o = vec4(vec3(0.62, 0.56, 0.48) * (up > 0.0 ? 0.55 + 0.35 * step(q.y, step_at) : 0.8), 1.0);
			o.rgb = up > 0.0 && abs(q.y - step_at - 1.15) < 0.05 ? gold * 1.2 : o.rgb;
			o.rgb = up <= 0.0 && abs(fract(q.y / 0.17) - 0.5) > 0.36 ? gold * 0.8 : o.rgb;
			o.rgb = up <= 0.0 && q.x < 0.55 ? plush * (0.8 + 0.4 * step(0.4, fract(q.y / 0.17))) : o.rgb;
		}
	}
	return o;
}

// The light that comes out of the room of house `own` seen at `wpos` (the world's) from `eye` through glass facing `faces`, at show
// time `t`.
vec3 inside_light(float own, vec3 wpos, vec3 eye, vec3 faces, float t) {
	vec3 room_side = vec3(cos(room_from.w), 0.0, sin(room_from.w));
	vec3 fwd = vec3(-room_side.z, 0.0, room_side.x);
	vec3 p = wpos - room_from.xyz;
	vec3 w = wpos - eye;
	vec3 room_at = vec3(dot(p, room_side), p.y, dot(p, fwd));
	vec3 room_way = vec3(dot(w, room_side), w.y, dot(w, fwd));
	vec2 n = vec2(dot(faces, room_side), dot(faces, fwd));
	bool by_x = abs(n.x) > abs(n.y);
	float sgn = by_x ? sign(n.x) : sign(n.y);
	vec2 on = vec2(by_x ? room_at.z * -sgn : room_at.x * sgn, room_at.y);
	vec3 d = normalize(vec3(by_x ? room_way.z * -sgn : room_way.x * sgn, room_way.y, max(-sgn * (by_x ? room_way.x : room_way.z), 1e-6)));
	vec2 cell = floor(on / copy_room.xy);
	vec2 at = on - cell * copy_room.xy;
	uint salt = lhash(floatBitsToUint(own + 1.0) ^ lhash(uint(int(cell.x) + 512) + 1021u * uint(int(cell.y) + 512) + (by_x ? 77u : 0u) + (sgn > 0.0 ? 131u : 0u)));
	vec3 lamp_hue = mix(vec3(1.0, 0.72, 0.42), vec3(1.0, 0.86, 0.66), lcell(1, 0, salt));
	float odd = lcell(2, 0, salt);
	lamp_hue = odd > 0.93 ? vec3(0.5, 0.9, 1.0) : (odd > 0.86 ? vec3(1.0, 0.5, 0.62) : lamp_hue);
	float lit = step(lcell(3, 0, salt), copy_insides.x);
	vec3 paper = r_hue(lcell(4, 0, salt), 0.35 + 0.4 * lcell(4, 1, salt), 0.35 + 0.4 * lcell(4, 2, salt));
	float level = lit * (0.6 + 0.7 * lcell(5, 0, salt)) * copy_insides.y;
	vec3 mean = mix(paper, vec3(0.8), 0.25) * lamp_hue * level * 0.5;
	float px = max(length(dFdx(on)), length(dFdy(on)));
	float told_apart = 1.0 - smoothstep(0.08, 0.3, px / copy_room.x);
	if (told_apart <= 0.0) {
		return mean;
	}
	// (life size: a room 2.8 m high, a hall [constant HALL])
	bool grand = copy_insides.w > 0.5;
	float life = (grand ? HALL : 2.8) / copy_room.y;
	float side = ((d.x > 0.0 ? copy_room.x : 0.0) - at.x) / (abs(d.x) < 1e-5 ? 1e-5 : d.x);
	float level_t = ((d.y > 0.0 ? copy_room.y : 0.0) - at.y) / (abs(d.y) < 1e-5 ? 1e-5 : d.y);
	float back = copy_room.z / d.z;
	float hit = min(back, min(side, level_t));
	vec3 q = vec3(at, 0.0) + d * hit;
	vec3 lamp = copy_room * vec3(0.35 + 0.3 * lcell(6, 0, salt), 0.78, 0.5);
	vec3 c;
	vec3 wood = mix(vec3(0.24, 0.12, 0.06), vec3(0.5, 0.3, 0.16), lcell(7, 0, salt));
	vec3 stone = vec3(0.0);
	if (grand) {
		float marble = lcell(30, 0, salt);
		stone = marble < 0.25 ? vec3(0.10, 0.30, 0.25) : (marble < 0.45 ? vec3(0.42, 0.11, 0.10) : (marble < 0.65 ? vec3(0.10, 0.17, 0.36) : (marble < 0.85 ? vec3(0.62, 0.52, 0.36) : vec3(0.32, 0.14, 0.30))));
		lamp = copy_room * vec3(0.5, 0.74, 0.5);
		vec3 m = q * life;
		if (hit == level_t) {
			vec2 tile = floor(m.xz / 1.2);
			vec2 rim = abs(fract(m.xz / 1.8) - 0.5);
			c = d.y > 0.0 ? mix(stone * 0.6, vec3(0.95, 0.66, 0.27), step(0.43, max(rim.x, rim.y)))
				: mix(vec3(0.05), vec3(0.78, 0.74, 0.66), mod(tile.x + tile.y, 2.0));
		} else {
			vec2 wall = vec2(hit == back ? m.x : m.z, m.y);
			float long = (hit == back ? copy_room.x : copy_room.z) * life;
			c = hall_wall(wall, long, hit == back, stone, salt);
			// double doors: to either side of the sunburst, and through to the hall next door
			float off = wall.x - long * 0.5;
			vec4 door = r_door(vec2(hit == back ? abs(off) - BAY : off, wall.y), 1.5, 2.6, true, vec3(0.34, 0.15, 0.07), vec3(0.95, 0.66, 0.27), px * life);
			c = mix(c, door.rgb, door.a);
		}
	} else if (hit == level_t) {
		c = d.y > 0.0 ? mix(paper, vec3(0.9, 0.86, 0.78), 0.8) : wood * (0.7 + 0.3 * step(0.12, fract(q.x * life * 4.0)));
		// a rug
		if (d.y < 0.0) {
			vec2 r = abs(q.xz / copy_room.xz - 0.5);
			c = max(r.x, r.y * 0.9) < 0.3 ? r_hue(lcell(8, 0, salt), 0.6, max(r.x, r.y * 0.9) > 0.26 ? 0.75 : 0.45) : c;
		}
	} else {
		float along = hit == back ? q.x : q.z;
		float stripe = lcell(9, 0, salt) > 0.5 ? 0.85 + 0.3 * step(0.5, fract(along * life * 3.0)) : 1.0;
		c = paper * stripe;
		// boards below, a rail over them
		c = q.y * life < 0.9 ? wood * (0.8 + 0.3 * step(0.08, fract(along * life * 5.0))) : c;
		// a door in the far wall, and one through to the next room
		float off = hit == back ? (q.x / copy_room.x - 0.2) * copy_room.x : q.z - copy_room.z * 0.62;
		vec4 door = r_door(vec2(off, q.y) * life, 0.86, 2.05, false, wood * 1.35, vec3(0.78, 0.56, 0.24), px * life);
		c = mix(c, door.rgb, door.a);
		if (hit == back) {
			// a picture
			vec2 f = abs(vec2(q.x / copy_room.x - 0.72, q.y / copy_room.y - 0.62)) * vec2(copy_room.x, copy_room.y) * life;
			if (f.x < 0.32 && f.y < 0.24) {
				c = f.x > 0.27 || f.y > 0.19 ? vec3(0.8, 0.6, 0.25) : r_hue(lcell(10, 0, salt), 0.5, 0.6 + 0.3 * step(0.0, q.y / copy_room.y - 0.62));
			}
		}
	}
	float near_lamp = length(q - lamp) * life;
	// (a chandelier fills its hall)
	float falls = grand ? 0.07 : 0.55;
	vec3 light = c * lamp_hue * (0.22 + 1.5 / (1.0 + falls * near_lamp * near_lamp));
	if (grand && hit == level_t && d.y < 0.0) {
		// its floor is polished: the chandelier stands in it
		vec3 up = vec3(d.x, -d.y, d.z);
		vec3 to = lamp - q;
		float along = max(dot(to, up), 0.0);
		light += lamp_hue * 0.5 * exp(-pow(length(to - up * along) * life, 2.0) * 1.6);
	}
	for (int k = 0; k < 2; k++) {
		// (what stands farther off first)
		float deep = copy_room.z * (k == 0 ? 0.66 : 0.34);
		float to = deep / d.z;
		if (to < hit) {
			vec3 s = vec3(at, 0.0) + d * to;
			vec2 on_it = vec2(s.x - copy_room.x * 0.5, s.y) * life;
			vec4 thing = grand ? hall_things(on_it, copy_room.x * life, float(k), salt, px * life) : r_things(on_it, copy_room.x * life, float(k), salt, t, px * life);
			float off = length(s - lamp) * life;
			light = mix(light, thing.rgb * lamp_hue * (0.2 + 1.35 / (1.0 + falls * off * off)), thing.a);
		}
	}
	// the lamp itself, and the haze round it
	vec3 to_lamp = lamp - vec3(at, 0.0);
	float before = dot(to_lamp, d);
	float miss = length(to_lamp - d * before) * life;
	if (grand) {
		// three rings of light, one under another, each a level hoop seen from wherever the glass is
		float lights = 0.0;
		for (int i = 0; i < 3; i++) {
			vec3 hoop = to_lamp + vec3(0.0, (0.2 - 0.42 * float(i)) / life, 0.0);
			float on_level = hoop.y / (abs(d.y) < 0.02 ? 0.02 * (d.y < 0.0 ? -1.0 : 1.0) : d.y);
			float off = abs(length((d * on_level - hoop).xz) * life - (1.15 - 0.36 * float(i)));
			lights += step(0.0, on_level) * step(on_level, hit) * (1.0 - smoothstep(0.05, 0.05 + max(0.05, px * life * 2.0), off));
		}
		light += lamp_hue * step(before, hit) * min(lights, 1.5) * 1.8 + lamp_hue * 0.1 / (0.5 + miss * miss);
		return mix(mean, light * level, told_apart) + vec3(0.004, 0.012, 0.02) * (1.0 - lit) * c * 4.0;
	}
	light += lamp_hue * (step(before, hit) * (1.0 - smoothstep(0.09, 0.13, miss)) * 2.2 + 0.05 / (0.25 + miss * miss));
	return mix(mean, light * level, told_apart) + vec3(0.004, 0.012, 0.02) * (1.0 - lit) * c * 4.0;
}
