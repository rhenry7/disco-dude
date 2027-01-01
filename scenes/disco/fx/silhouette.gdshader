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
/// For city_far.svg and city_near.svg: the art's greys shade the buildings (white = the full
/// colour, darker = further off), and each grey gets its own piece of music, so neighbours read
/// as separate buildings.
uniform bool city = false;
/// The colours the furthest buildings fade towards, before the ending and at it.
uniform vec4 tint_haze : source_color = vec4(0.05, 0.05, 0.055, 1.0);
uniform vec4 day_haze : source_color = vec4(1.0, 0.851, 0.72, 1.0);
/// For the mountains_*.svg art: how much each ridge fades on its way down, so the one in front
/// stands out against it. Their green says how far down a spot is.
uniform float mist : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D music_page : filter_linear, repeat_disable;

// Bar lines on the page (Untitled_Artwork-3 9.png); music runs from the first to the last.
const float BARS[8] = {254.0, 385.0, 517.0, 650.0, 781.0, 914.0, 1060.0, 1192.0};
const float ROW_HEIGHT = 300.0;

varying float bloom;

// `shift` slides the page along, in its own pixels.
float music_at(vec2 pos, vec2 shift) {
	vec2 at = pos / music_scale + shift;
	float across = BARS[0] + mod(at.x + floor(at.y / ROW_HEIGHT) * 393.0, BARS[7] - BARS[0]);
	return textureLod(music_page, vec2(across, mod(at.y, ROW_HEIGHT)) / vec2(textureSize(music_page, 0)), 0.0).a;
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
			vec2 spot = pos + stride * nudge;
			vec2 shift = vec2(0.0);
			if (city) {
				float grey = round(texelFetch(TEXTURE, ivec2(spot), 0).r * 255.0);
				shift = fract(grey * vec2(0.618, 0.414)) * vec2(BARS[7] - BARS[0], ROW_HEIGHT * 3.0);
			}
			ink += 0.25 * music_at(spot, shift);
		}
		ink *= music_strength;
	}
	// The music is a slightly lighter shade of whatever colour the building is.
	vec4 art = texture(TEXTURE, UV);
	float shade = city ? art.r : 1.0;
	vec3 night_color = mix(tint_haze.rgb, tint.rgb, shade) * (1.0 + ink);
	vec3 day_color = mix(mix(day_haze.rgb, day.rgb, shade), vec3(1.0), 0.6 * ink);
	night_color *= 1.0 - mist * art.g;
	day_color = mix(day_color, day_haze.rgb, mist * art.g);
	COLOR = vec4(mix(night_color, day_color * UNDARKEN, bloom), art.a * tint.a);
}

void light() {
	LIGHT = vec4(LIGHT_COLOR.rgb * COLOR.rgb * LIGHT_ENERGY * (1.0 - bloom), LIGHT_COLOR.a);
}
