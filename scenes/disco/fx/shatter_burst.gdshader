// The flash behind the shatter: a chunky-pixel burst in the colours of what broke, with a
// shock ring and a puff of glass dust that breaks up into dots.
// Look based on "Pixel Art Explosion Shader (2D)" by gennai (MIT), see CREDITS.txt.
shader_type canvas_item;
render_mode unshaded;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float size_px = 480.0;
uniform float pixel_size = 6.0;
uniform float seed = 0.0;

/// Brightest to darkest. Set by disco_shatter.gd from the palette of whoever is smashing.
uniform vec3 colors[5];

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float bayer2(vec2 p) {
	p = mod(p, 2.0);
	return p.x * 0.5 + p.y * 0.75 - p.x * p.y * 1.0;
}

float bayer4(vec2 p) {
	return bayer2(floor(p * 0.5)) * 0.25 + bayer2(p) + 0.06;
}

void fragment() {
	float t = floor(progress * 18.0) / 18.0; // steps like hand-drawn frames
	vec2 cell = floor(UV * size_px / pixel_size);
	vec2 c = cell + 0.5 - 0.5 * size_px / pixel_size;
	float r = length(c) / (0.5 * size_px / pixel_size);
	float a = atan(c.y, c.x);
	float dither = bayer4(cell);

	// Spiky rather than round, like a star of cracks.
	float spikes = 0.16 * sin(a * 7.0 + seed) + 0.12 * sin(a * 12.0 - seed * 2.0) + 0.06 * sin(a * 19.0);
	float grow = 1.0 - pow(1.0 - clamp(t * 2.0, 0.0, 1.0), 3.0);
	float radius = (0.14 + 0.5 * grow) * (1.0 + spikes);
	float heat = 1.0 - r / radius - clamp((t - 0.06) / 0.34, 0.0, 1.0) * 1.05 + (hash(cell + seed) - 0.5) * 0.3;

	vec4 col = vec4(0.0);
	float dust = (1.0 - r / (radius * 1.15)) * 1.6 * (1.0 - smoothstep(0.25, 0.75, t));
	if (t > 0.1 && dust > dither) {
		col = vec4(mix(colors[4], colors[3], step(0.5, hash(cell * 1.7 + seed))), 1.0);
	}
	if (heat > 0.5) {
		col = vec4(colors[0], 1.0);
	} else if (heat > 0.3) {
		col = vec4(colors[1], 1.0);
	} else if (heat > 0.15) {
		col = vec4(colors[2], 1.0);
	} else if (heat > 0.0) {
		col = vec4(colors[3], 1.0);
	}
	float ring_t = clamp(t / 0.45, 0.0, 1.0);
	float ring = 0.2 + 0.75 * (1.0 - (1.0 - ring_t) * (1.0 - ring_t));
	if (ring_t < 1.0 && abs(r - ring) < 0.02 && 1.0 - ring_t > dither * 0.9) {
		col = vec4(colors[1], 1.0);
	}
	COLOR = col;
}
