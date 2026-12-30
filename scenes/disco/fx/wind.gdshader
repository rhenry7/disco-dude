// A wind instrument he can travel through (wind_instrument.gd). Grey until he does: colour
// follows him along the tubing. The art swells around him as he squeezes past.
shader_type canvas_item;

#include "res://scenes/disco/fx/bloom.gdshaderinc"

uniform sampler2D art : filter_linear, repeat_disable;
uniform vec2 art_size = vec2(100.0);
/// The way through, in art pixels.
uniform vec2 path[48];
/// How far along it the colour has come: 0 = none, over 1 = all of it.
uniform float reached = 0.0;
uniform bool backwards = false;
/// Where he is, in art pixels, how far the swelling spreads and how strong it is.
uniform vec2 him = vec2(-9999.0);
uniform float swell_size = 70.0;
uniform float swell = 0.0;
uniform float black_level : hint_range(0.0, 1.0) = 0.3;
uniform float white_level : hint_range(0.0, 1.0) = 1.0;
uniform float color_boost = 1.45;

varying float colored;
varying float bloom;

void fragment() {
	vec2 spot = UV * art_size;
	vec2 away = spot - him;
	spot = him + away * (1.0 - swell * exp(-dot(away, away) / (swell_size * swell_size)));
	vec4 c = texture(art, spot / art_size);
	if (spot.x < 0.0 || spot.y < 0.0 || spot.x > art_size.x || spot.y > art_size.y) {
		c.a = 0.0;
	}

	float closest = 1e12;
	float along = 0.0;
	for (int i = 0; i < 48; i++) {
		vec2 gap = path[i] - spot;
		float far = dot(gap, gap);
		if (far < closest) {
			closest = far;
			along = float(i) / 47.0;
		}
	}
	along = backwards ? 1.0 - along : along;
	colored = reached <= 0.0 ? 0.0 : 1.0 - smoothstep(reached - 0.05, reached, along);
	bloom = bloom_at(SCREEN_UV / SCREEN_PIXEL_SIZE);
	colored = max(colored, bloom);

	vec3 grey = vec3(mix(black_level, white_level, dot(c.rgb, vec3(0.299, 0.587, 0.114))));
	COLOR = vec4(mix(grey, c.rgb * color_boost, colored), c.a);
}

void light() {
	LIGHT = vec4(LIGHT_COLOR.rgb * COLOR.rgb * LIGHT_ENERGY * mix(1.0, 0.25, colored) * (1.0 - bloom), LIGHT_COLOR.a);
}
