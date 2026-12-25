// Strips colour from world art (instruments, records). Still receives the disco lights.
shader_type canvas_item;

#include "res://scenes/disco/fx/bloom.gdshaderinc"

/// Lifts blacks so dark art stays visible on the dark background.
uniform float black_level : hint_range(0.0, 1.0) = 0.22;
uniform float white_level : hint_range(0.0, 1.0) = 0.95;
uniform vec4 rim_color : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float rim_width = 2.5;

varying float bloom;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float l = mix(black_level, white_level, dot(c.rgb, vec3(0.299, 0.587, 0.114)));
	vec2 px = TEXTURE_PIXEL_SIZE * rim_width;
	float around = 0.0;
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.7853982;
		around = max(around, texture(TEXTURE, UV + vec2(cos(a), sin(a)) * px).a);
	}
	float rim = around * (1.0 - c.a) * rim_color.a;
	bloom = bloom_at(SCREEN_UV / SCREEN_PIXEL_SIZE);
	vec3 body = mix(vec3(l), mix(PURPLE_DARK, PURPLE, dot(c.rgb, vec3(0.299, 0.587, 0.114))) * UNDARKEN, bloom);
	COLOR = vec4(mix(mix(rim_color.rgb, CORAL, bloom), body, c.a), max(c.a, rim * (1.0 - bloom)));
}

void light() {
	LIGHT = vec4(LIGHT_COLOR.rgb * COLOR.rgb * LIGHT_ENERGY * (1.0 - bloom), LIGHT_COLOR.a);
}
