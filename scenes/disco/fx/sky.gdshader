// Flat dark sky that turns teal (SKY) at the ending, a little paler towards the horizon.
shader_type canvas_item;
render_mode unshaded;

#include "res://scenes/disco/fx/bloom.gdshaderinc"

uniform vec4 night : source_color = vec4(0.063, 0.063, 0.071, 1.0);

void fragment() {
	vec3 day = mix(SKY, vec3(1.0), smoothstep(0.3, 0.85, UV.y) * 0.25);
	COLOR = vec4(mix(night.rgb, day, bloom_at(SCREEN_UV / SCREEN_PIXEL_SIZE)), 1.0);
}
