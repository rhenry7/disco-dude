// A record spinning like a saw blade. Everything below the surface it sits in is cut away.
shader_type canvas_item;

#include "res://scenes/disco/fx/bloom.gdshaderinc"

uniform float radius = 80.0; // to the tips of the teeth
uniform float turns_per_second = 1.8;
uniform float teeth = 14.0;

const float DISC = 0.86; // the record itself, as a share of the radius; the rest is teeth

varying vec2 at;
varying float bloom;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float a = TIME * turns_per_second * TAU;
	vec2 p = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a))) * at / radius;
	float r = length(p);
	float soft = 1.2 / radius;

	// Swept-back teeth, leaning the way it turns.
	float along = fract(atan(p.y, p.x) / TAU * teeth);
	float lean = turns_per_second < 0.0 ? 1.0 - along : along;
	float edge = mix(DISC, 1.0, lean);
	float shape = 1.0 - smoothstep(edge - soft, edge, r);

	// The shine and rings are gaps in the art, so whatever is see-through becomes bright.
	vec4 art = texture(TEXTURE, p / DISC * 0.5 + 0.5);
	float light = r > DISC - 0.03 ? 0.95 : mix(0.8, 0.14, art.a);
	light = r < 0.05 ? 0.1 : light;

	bloom = bloom_at(SCREEN_UV / SCREEN_PIXEL_SIZE);
	vec3 body = mix(vec3(light), mix(PURPLE_DARK, PURPLE, light) * UNDARKEN, bloom);
	COLOR = vec4(body, shape * step(at.y, 0.0));
}

void light() {
	LIGHT = vec4(LIGHT_COLOR.rgb * COLOR.rgb * LIGHT_ENERGY * (1.0 - bloom), LIGHT_COLOR.a);
}
