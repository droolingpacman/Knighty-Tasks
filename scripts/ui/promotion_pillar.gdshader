shader_type canvas_item;
// The pillar of fire a new rank's crest rises out of (PromotionScreen), in the crest's own pixels.

uniform vec3 tones[5] : source_color; // white heat to the last dark lick
uniform float height = 0.0; // 0 to 1: how far up the screen it reaches
uniform float width = 0.0; // half of it, in art pixels
uniform float clock = 0.0;
uniform float pixel = 6.0; // canvas pixels per art pixel
uniform vec2 size = vec2(720.0, 1280.0);

float hash(vec2 p) {
	return fract(sin(dot(mod(p, 289.0), vec2(127.1, 311.7))) * 437.585);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 cells = floor(size / pixel);
	vec2 p = floor(UV * cells) + 0.5;
	float x = abs(p.x - cells.x * 0.5);
	float up = 1.0 - p.y / cells.y;
	float lick = noise(vec2(p.x * 0.16, p.y * 0.07 + clock * 9.0)) * 0.65 + noise(vec2(p.x * 0.35 + 40.0, p.y * 0.16 + clock * 15.0)) * 0.35;
	float heat = 1.25 - x / max(width, 0.01) - lick * 0.85;
	heat -= smoothstep(height - 0.25, height, up + lick * 0.12) * 1.6; // its top tears into tongues
	vec3 color = heat > 0.62 ? tones[0] : heat > 0.42 ? tones[1] : heat > 0.22 ? tones[2] : heat > 0.08 ? tones[3] : tones[4];
	COLOR = vec4(color, heat > 0.0 ? 1.0 : 0.0);
}
