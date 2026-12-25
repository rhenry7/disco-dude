// Disco Dude mirrored in the glossy surface below him. Clipped to that surface,
// so the reflection never hangs out over a gap.
shader_type canvas_item;
render_mode unshaded;

uniform vec2 surface_min = vec2(0.0);
uniform vec2 surface_max = vec2(0.0);
uniform float strength = 0.8;
uniform float fade_length = 120.0;

varying vec2 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 inside = step(surface_min, world_pos) * step(world_pos, surface_max);
	float fade = clamp(1.0 - (world_pos.y - surface_min.y) / fade_length, 0.0, 1.0);
	float ripple = 0.85 + 0.15 * sin(world_pos.y * 0.7 + TIME * 5.0);
	COLOR = vec4(c.rgb * vec3(0.7, 0.9, 1.15), c.a * inside.x * inside.y * fade * fade * strength * ripple);
}
