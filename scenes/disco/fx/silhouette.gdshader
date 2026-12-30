// Flat version of the skyline/cloud art: grey, then `day` colour at the ending.
// Buildings can also carry a faint print of the ground's sheet music.
shader_type canvas_item;

#include "res://scenes/disco/fx/bloom.gdshaderinc"

uniform vec4 tint : source_color = vec4(0.15, 0.15, 0.16, 1.0);
uniform vec4 day : source_color = vec4(1.0, 0.608, 0.522, 1.0);

/// How much lighter the sheet music is than the building. 0 = plain (clouds).
uniform float music_strength : hint_range(0.0, 1.0) = 0.0;
/// Size of the music, in skyline pixels per page pixel. The ground's is 1.8.
uniform vec2 music_scale = vec2(0.7);
/// One sheet of music right across, for art that isn't skyline.png (mountains).
uniform bool one_sheet = false;
uniform sampler2D music_page : filter_linear, repeat_disable;

// Left edge and roof height of each building in skyline.png. Each one starts its own
// piece of music just under its roof, so neighbours read as separate buildings.
const int BUILDINGS = 14;
const float LEFT[15] = {0.0, 223.0, 421.0, 644.0, 721.0, 958.0, 1188.0, 1452.0,
	1719.0, 1945.0, 2172.0, 2245.0, 2487.0, 2645.0, 2881.0};
const float ROOF[14] = {1.0, 328.0, 273.0, 440.0, 5.0, 333.0, 200.0, 205.0,
	328.0, 1.0, 304.0, 278.0, 333.0, 5.0};
// Bar lines on the page (Untitled_Artwork-3 9.png); music runs from the first to the last.
const float BARS[8] = {254.0, 385.0, 517.0, 650.0, 781.0, 914.0, 1060.0, 1192.0};
const float ROW_HEIGHT = 300.0;

varying float bloom;

float music_at(vec2 pos, bool flipped) {
	if (one_sheet) {
		vec2 at = pos / music_scale;
		float across = BARS[0] + mod(at.x + floor(at.y / ROW_HEIGHT) * 393.0, BARS[7] - BARS[0]);
		return textureLod(music_page, vec2(across, mod(at.y, ROW_HEIGHT)) / vec2(textureSize(music_page, 0)), 0.0).a;
	}
	int b = 0;
	for (int i = 1; i < BUILDINGS; i++) {
		b += pos.x >= LEFT[i] ? 1 : 0;
	}
	// Measured from the building's left side as seen on screen, so notes never read backwards.
	float across = (flipped ? LEFT[b + 1] - pos.x : pos.x - LEFT[b]) / music_scale.x;
	float down = (pos.y - ROOF[b]) / music_scale.y;
	if (down < 0.0) {
		return 0.0;
	}
	int row = int(down / ROW_HEIGHT);
	float start = BARS[(b * 2 + row * 3) % 7];
	float x = BARS[0] + mod(start - BARS[0] + across, BARS[7] - BARS[0]);
	return textureLod(music_page, vec2(x, mod(down, ROW_HEIGHT)) / vec2(textureSize(music_page, 0)), 0.0).a;
}

void fragment() {
	bloom = bloom_at(SCREEN_UV / SCREEN_PIXEL_SIZE);
	float ink = 0.0;
	if (music_strength > 0.0) {
		vec2 pos = UV / TEXTURE_PIXEL_SIZE;
		vec2 stride = vec2(dFdx(pos.x), dFdy(pos.y));
		// Averages four spots per pixel, so the thin lines don't flicker as they scroll.
		for (int i = 0; i < 4; i++) {
			vec2 nudge = vec2(float(i % 2), float(i / 2)) * 0.5 - 0.25;
			ink += 0.25 * music_at(pos + stride * nudge, stride.x < 0.0);
		}
		ink *= music_strength;
	}
	// The music is a slightly lighter shade of whatever colour the building is.
	vec3 night_color = tint.rgb * (1.0 + ink);
	vec3 day_color = mix(day.rgb, vec3(1.0), 0.6 * ink);
	COLOR = vec4(mix(night_color, day_color * UNDARKEN, bloom), texture(TEXTURE, UV).a * tint.a);
}

void light() {
	LIGHT = vec4(LIGHT_COLOR.rgb * COLOR.rgb * LIGHT_ENERGY * (1.0 - bloom), LIGHT_COLOR.a);
}
