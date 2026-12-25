// Flat version of the skyline/cloud art: grey, then `day` colour at the ending.
shader_type canvas_item;

#include "res://scenes/disco/fx/bloom.gdshaderinc"

uniform vec4 tint : source_color = vec4(0.15, 0.15, 0.16, 1.0);
uniform vec4 day : source_color = vec4(1.0, 0.608, 0.522, 1.0);

varying float bloom;

void fragment() {
	bloom = bloom_at(SCREEN_UV / SCREEN_PIXEL_SIZE);
	COLOR = vec4(mix(tint.rgb, day.rgb * UNDARKEN, bloom), texture(TEXTURE, UV).a * tint.a);
}

void light() {
	LIGHT = vec4(LIGHT_COLOR.rgb * COLOR.rgb * LIGHT_ENERGY * (1.0 - bloom), LIGHT_COLOR.a);
}
