// The windows that are part of a building's own model (a part named `window` that shines), each a room of its own: most of them
// dark, a few lit, every one its own brightness and warmth, and some houses with nobody up at all ([CityLights] tells how many).
// Seen from too far off to tell one window from the next, a house is as bright as its rooms are on the whole. Include it after
// whole_hash.gdshaderinc.

// How many rooms are lit (0: not told, and every window shines as it was made), and how brightly, times a room's own light.
uniform vec2 copy_rooms = vec2(0.0);

// How many times as many rooms as the city's are lit in house `own`: none in some.
float home(float own) {
	return 2.86 * smoothstep(0.3, 1.0, lpick(17, own));
}

// The light of the room `which` of house `own`: a color, of which 1 is the window shining as it was made. Black: dark.
vec3 room_light(float own, float which) {
	uint salt = lhash(floatBitsToUint(own + 1.0) ^ lhash(floatBitsToUint(which + 2.0)));
	float on = step(lcell(1, 0, salt), copy_rooms.x * home(own));
	float bright = lcell(2, 0, salt);
	return mix(vec3(1.0, 0.82, 0.6), vec3(1.0, 0.56, 0.28), lcell(3, 0, salt)) * on * (0.1 + 0.6 * bright * bright) * copy_rooms.y;
}

// ...and of them all together, from afar.
vec3 rooms_light(float own) {
	return vec3(1.0, 0.69, 0.44) * min(copy_rooms.x * home(own), 1.0) * 0.3 * copy_rooms.y;
}
