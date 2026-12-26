// Keys of the piano run, drawn in code by piano_run.gd. Grey until stepped on, then bright. The drawn opacity says how much colour shows: 0.5 = grey, 1 = full colour.
shader_type canvas_item;

#include "res://scenes/disco/fx/bloom.gdshaderinc"

uniform float black_level : hint_range(0.0, 1.0) = 0.3;
/// How light the white keys are before he reaches them.
uniform float white_level : hint_range(0.0, 1.0) = 0.72;
uniform float color_boost = 1.52;

varying vec4 paint;
varying float colored;
varying float bloom;

void vertex() {
	paint = COLOR;
}

void fragment() {
	bloom = bloom_at(SCREEN_UV / SCREEN_PIXEL_SIZE);
	colored = max(clamp(paint.a * 2.0 - 1.0, 0.0, 1.0), bloom);
	vec3 grey = vec3(mix(black_level, white_level, dot(paint.rgb, vec3(0.299, 0.587, 0.114))));
	COLOR = vec4(mix(grey, paint.rgb * color_boost, colored), 1.0);
}

void light() {
	LIGHT = vec4(LIGHT_COLOR.rgb * COLOR.rgb * LIGHT_ENERGY * mix(1.0, 0.25, colored) * (1.0 - bloom), LIGHT_COLOR.a);
}
