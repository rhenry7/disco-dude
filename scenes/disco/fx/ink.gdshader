// Draws black sheet-music art in the "ink" colour passed to the draw call, with crisp
// edges when scaled up. Staff lines are drawn lighter than the notes sitting on them,
// so dense music stays readable, and the music brightens in Disco Dude's light.
shader_type canvas_item;

#include "res://scenes/disco/fx/bloom.gdshaderinc"

/// Opacity of thin horizontal strokes (staff lines) compared with notes and stems.
uniform float line_opacity : hint_range(0.0, 1.0) = 0.5;
/// How strongly the music responds to light, compared with everything else.
uniform float reveal = 2.2;
/// Colours at the ending: the block, the faint music on it and the clear music.
uniform vec4 day_block : source_color = vec4(0.290, 0.180, 0.133, 1.0); // BROWN
uniform vec4 day_faint : source_color = vec4(0.337, 0.220, 0.165, 1.0); // BROWN_FAINT
uniform vec4 day_music : source_color = vec4(0.478, 0.337, 0.251, 1.0); // BROWN_NOTES

varying vec4 ink;
varying float bloom;

void vertex() {
	ink = COLOR;
}

void fragment() {
	float a = smoothstep(0.2, 0.6, texture(TEXTURE, UV).a);
	// Staff lines are the only strokes with nothing just above or below them.
	float dy = TEXTURE_PIXEL_SIZE.y * 2.6;
	float above = texture(TEXTURE, UV - vec2(0.0, dy)).a;
	float below = texture(TEXTURE, UV + vec2(0.0, dy)).a;
	float solid = smoothstep(0.15, 0.5, max(above, below));

	// Brightness says what this is: block (0.25), faint page (0.3), music (0.58), running line (1.0).
	vec3 day = day_block.rgb;
	day = mix(day, day_faint.rgb, step(0.28, ink.r));
	day = mix(day, day_music.rgb, step(0.45, ink.r));
	day = mix(day, DARK_GREEN, step(0.8, ink.r));
	bloom = bloom_at(SCREEN_UV / SCREEN_PIXEL_SIZE);
	COLOR = vec4(mix(ink.rgb, day * UNDARKEN, bloom), ink.a * a * mix(line_opacity, 1.0, solid));
}

void light() {
	// Music ink sits between the block (0.25) and the running line (1.0).
	float music = step(0.28, ink.r) * step(ink.r, 0.7);
	LIGHT = vec4(LIGHT_COLOR.rgb * COLOR.rgb * LIGHT_ENERGY * mix(1.0, reveal, music) * (1.0 - bloom), LIGHT_COLOR.a);
}
