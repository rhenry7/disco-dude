// Sun-style halo around a disco ball: a brighter inner circle, a faint outer one, and
// very soft god rays that drift around the ring instead of shooting outward.
// Radii are fractions of this sprite's half-width.
shader_type canvas_item;
render_mode unshaded, blend_add;

#include "res://scenes/disco/fx/bloom.gdshaderinc"

uniform vec4 color : source_color = vec4(0.35, 0.68, 1.0, 1.0);
uniform float ball_radius : hint_range(0.0, 1.0) = 0.27;
uniform float inner_radius : hint_range(0.0, 1.0) = 0.46;
uniform float inner_strength = 0.42;
uniform float outer_strength = 0.16;
/// 0 = perfectly smooth glow, 1 = strong rays.
uniform float ray_amount : hint_range(0.0, 1.0) = 0.35;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	// Whole-number frequencies, so the rays join up with no seam.
	float rays = 0.5 + 0.2 * sin(a * 7.0 + TIME * 0.35) + 0.17 * sin(a * 12.0 - TIME * 0.5)
			+ 0.13 * sin(a * 19.0 + TIME * 0.27);
	float inner = 1.0 - smoothstep(ball_radius * 0.8, inner_radius, r);
	float outer = 1.0 - smoothstep(ball_radius, 1.0, r);
	float glow = inner * inner_strength + outer * outer * outer_strength;
	// No rays right at the ball's edge; they only shape the glow further out.
	glow *= mix(1.0, 0.4 + 1.2 * rays, ray_amount * smoothstep(ball_radius, inner_radius, r));
	glow *= 1.0 - bloom_at(SCREEN_UV / SCREEN_PIXEL_SIZE); // no glow needed in daylight
	COLOR = vec4(color.rgb * glow, 1.0);
}
