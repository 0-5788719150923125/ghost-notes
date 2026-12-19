// Stretches of a world with an hour and a weather of their own ([Climes]): how dark it is and how much snow lies over each place, in
// one small volume every material of the scene is handed. None handed: none, and no look taken.
#ifndef CLIMES
#define CLIMES

uniform sampler3D climes : filter_linear, repeat_disable, hint_default_black;
uniform vec3 climes_from = vec3(0.0);  // m
uniform vec3 climes_size = vec3(0.0);

// What is told of the place `w` (m, the world's): how dark it is, how much snow lies there all through, how much comes to lie there,
// and from what share of the show.
vec4 clime_told(vec3 w) {
	if (climes_size.x <= 0.0) {
		return vec4(0.0);
	}
	vec3 u = (w - climes_from) / climes_size;
	if (any(lessThan(u, vec3(0.0))) || any(greaterThan(u, vec3(1.0)))) {
		return vec4(0.0);
	}
	return textureLod(climes, u, 0.0);
}

// How dark it is at `w`, and how much snow lies there all through.
vec2 clime_at(vec3 w) {
	return clime_told(w).rg;
}

// What is left of the light where it is so dark: the moon's.
vec3 night_of(float dark) {
	return mix(vec3(1.0), vec3(0.2, 0.25, 0.38), dark);
}

#endif
