// The note art is black; draw it as a bright white pickup that ignores the darkness.
shader_type canvas_item;
render_mode unshaded;

#include "res://scenes/disco/fx/bloom.gdshaderinc"

uniform vec4 tint : source_color = vec4(0.95, 0.95, 0.94, 1.0);

void fragment() {
	COLOR = vec4(mix(tint.rgb, CORAL, bloom_at(SCREEN_UV / SCREEN_PIXEL_SIZE)), texture(TEXTURE, UV).a * tint.a);
}
