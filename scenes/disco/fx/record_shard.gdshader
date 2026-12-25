// Pieces of a smashed record, in the same dark purples the records turn at the ending.
shader_type canvas_item;
render_mode unshaded;

#include "res://scenes/disco/fx/bloom.gdshaderinc"

varying vec4 glint;

void vertex() {
	glint = COLOR;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	COLOR = vec4(mix(PURPLE_DARK, PURPLE, dot(c.rgb, vec3(0.299, 0.587, 0.114))) * glint.rgb, c.a * glint.a);
}
