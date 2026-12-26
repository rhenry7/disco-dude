// Colour and outline for Disco Dude and Daisy. Only the coloured tiles are tinted:
// they are found by saturation, so white gloves/shoes and black lines stay put.
// Unshaded, so the two of them keep full colour while the world stays dark.
shader_type canvas_item;
render_mode unshaded;

uniform vec4 rim_color : source_color = vec4(0.35, 0.7, 1.0, 0.45);
uniform float rim_width = 2.0;
/// Multiplied into the coloured tiles only.
uniform vec4 tile_tint = vec4(1.0);
/// Tiles more saturated than this are ignored (keeps Daisy's red bow red).
uniform float max_saturation = 2.0;

/// The ball inside the sprite, in sprite pixels. Nothing outside it is tinted.
uniform vec2 ball_center = vec2(0.0, -94.0);
uniform float ball_radius = 56.0;

varying vec2 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float hi = max(c.r, max(c.g, c.b));
	float sat = hi - min(c.r, min(c.g, c.b));
	float tile = smoothstep(0.05, 0.14, sat) * smoothstep(0.3, 0.6, hi) * (1.0 - step(max_saturation, sat)) * c.a;
	tile *= 1.0 - smoothstep(ball_radius - 4.0, ball_radius, distance(local_pos, ball_center));

	vec3 col = c.rgb * mix(vec3(1.0), tile_tint.rgb, tile);

	// Thin glowing rim, so black arms and outlines read against a dark background.
	vec2 px = TEXTURE_PIXEL_SIZE * rim_width;
	float around = 0.0;
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.7853982;
		around = max(around, texture(TEXTURE, UV + vec2(cos(a), sin(a)) * px).a);
	}
	float rim = around * (1.0 - c.a) * rim_color.a;
	COLOR = vec4(mix(rim_color.rgb, col, c.a), max(c.a, rim));
}
