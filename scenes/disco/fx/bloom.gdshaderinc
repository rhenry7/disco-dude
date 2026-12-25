// The ending: colour spreads across the grey world from where the two of them meet.
// color_bloom.gd animates these on every material that includes this file.
uniform vec2 bloom_center = vec2(0.0); // screen pixels
uniform float bloom_radius = 0.0;

const vec3 CORAL = vec3(0.933, 0.376, 0.333);       // #EE6055
const vec3 EMERALD = vec3(0.376, 0.827, 0.580);     // #60D394
const vec3 LIGHT_GREEN = vec3(0.667, 0.965, 0.514); // #AAF683
const vec3 JASMINE = vec3(1.000, 0.851, 0.490);     // #FFD97D
const vec3 SALMON = vec3(1.000, 0.608, 0.522);      // #FF9B85
const vec3 SKY = vec3(0.408, 0.690, 0.671);         // #68B0AB
const vec3 BROWN = vec3(0.290, 0.180, 0.133);       // #4A2E22 ground
const vec3 BROWN_FAINT = vec3(0.337, 0.220, 0.165); // #56382A sheet music, layer behind
const vec3 BROWN_NOTES = vec3(0.478, 0.337, 0.251); // #7A5640 sheet music, clear layer
const vec3 DARK_GREEN = vec3(0.184, 0.365, 0.227);  // #2F5D3A running line
const vec3 PURPLE_DARK = vec3(0.110, 0.047, 0.180);  // #1C0C2E records, darkest parts
const vec3 PURPLE = vec3(0.420, 0.247, 0.627);       // #6B3FA0 records, lightest parts

// Cancels the level's CanvasModulate, so colours come out exactly as listed above.
const vec3 UNDARKEN = vec3(1.515, 1.515, 1.493);

// 0 = still grey, 1 = in colour. `px` is SCREEN_UV / SCREEN_PIXEL_SIZE.
float bloom_at(vec2 px) {
	if (bloom_radius <= 0.0) {
		return 0.0;
	}
	vec2 o = px - bloom_center;
	float a = atan(o.y, o.x);
	// Uneven front, matching the way colour soaks into the instruments.
	float d = length(o) + 24.0 * sin(a * 5.0 + 1.0) + 13.0 * sin(a * 11.0);
	return 1.0 - smoothstep(bloom_radius - 130.0, bloom_radius, d);
}
