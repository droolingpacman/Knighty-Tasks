shader_type canvas_item;
// The camp's light on one of its pieces: the hour's color over everything, and the fire's glow around it, in the
// scene's own pixels and dithered like the art. See scripts/ui/camp_scene.gd and tools/art/camp.py.

uniform vec3 tint = vec3(1.0); // the hour's light
uniform vec4 haze : source_color = vec4(0.0); // laid over what is far off, as thick as its alpha
uniform float glow = 0.0; // how much the fire adds, 0 by day
uniform vec2 fire = vec2(158.0, 248.0); // in the camp's pixels
uniform vec2 origin = vec2(0.0); // where the camp's (0, 0) is on the canvas
uniform float pixel = 3.0; // canvas pixels per art pixel

varying vec2 at;

float bayer(vec2 p) {
	ivec2 q = ivec2(mod(p, 4.0));
	int m[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(m[q.y * 4 + q.x]) + 0.5) / 16.0;
}

void vertex() {
	at = ((MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy - origin) / pixel;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	c.rgb = mix(c.rgb, haze.rgb, haze.a);
	vec2 p = floor(at);
	vec2 d = p - fire;
	float near = clamp(1.0 - length(d * vec2(1.0, d.y > 0.0 ? 1.5 : 0.9)) / 112.0, 0.0, 1.0) * 3.0;
	float warm = min(floor(near) + step(bayer(p), fract(near)), 3.0) / 3.0 * glow;
	float dark = 1.0 - 0.35 * clamp((p.y - 290.0) / 73.0, 0.0, 1.0); // the ground nearest us falls away from the light
	COLOR = vec4(min(c.rgb * (tint * dark + warm * vec3(0.86, 0.50, 0.10)), vec3(1.0)), c.a * COLOR.a);
}
