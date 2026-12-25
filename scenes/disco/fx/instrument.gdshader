// Instruments start greyscale. Colour spreads outward from the point Disco Dude
// touches (color_radius is animated by music_platform.gd), Pleasantville style.
shader_type canvas_item;

#include "res://scenes/disco/fx/bloom.gdshaderinc"

/// Lifts blacks so dark art stays visible while grey.
uniform float black_level : hint_range(0.0, 1.0) = 0.3;
uniform float white_level : hint_range(0.0, 1.0) = 1.0;
/// Brightens the revealed colour, to make up for the darkness over the level.
uniform float color_boost = 1.45;
uniform vec2 platform_size = vec2(432.0, 61.0);
uniform vec2 color_origin = vec2(0.0);
uniform float color_radius = 0.0;
uniform float edge_softness = 45.0;

varying float colored;
varying float bloom;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 offset = UV * platform_size - color_origin;
	float angle = atan(offset.y, offset.x);
	// Slightly uneven front, so it seeps in like ink and not as a perfect circle.
	float d = length(offset) + 9.0 * sin(angle * 5.0 + 1.0) + 6.0 * sin(angle * 9.0);
	colored = color_radius <= 0.0 ? 0.0 : 1.0 - smoothstep(color_radius - edge_softness, color_radius, d);

	bloom = bloom_at(SCREEN_UV / SCREEN_PIXEL_SIZE);
	colored = max(colored, bloom);

	vec3 grey = vec3(mix(black_level, white_level, dot(c.rgb, vec3(0.299, 0.587, 0.114))));
	COLOR = vec4(mix(grey, c.rgb * color_boost, colored), c.a);
}

void light() {
	// Hold back his blue glow on coloured parts, otherwise red turns to mauve.
	LIGHT = vec4(LIGHT_COLOR.rgb * COLOR.rgb * LIGHT_ENERGY * mix(1.0, 0.25, colored) * (1.0 - bloom), LIGHT_COLOR.a);
}
