shader_type canvas_item;
// One part of a new rank's crest on its way into place (PromotionScreen): a black shape, or white with heat and cooling into its
// own colors, or drawn a little at a time.

uniform vec3 tones[5] : source_color; // the rank's own, brightest first
uniform vec2 grid = vec2(1.0); // frames across and down the sheet
uniform float heat = 0.0; // 0 to 1
uniform float dark = 0.0; // 1: only a black shape
uniform float shown = 1.0; // how much of it is drawn yet
uniform int sweep = 0; // which way it's drawn: 0 down, 1 round from the top, 2 from the middle out
uniform int side = 0; // -1: its left half only, 1: its right

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 at = (floor(fract(UV * grid) * 56.0) + 0.5) / 56.0 - 0.5;
	float path = sweep == 0 ? at.y + 0.5 : sweep == 1 ? fract(atan(at.x, -at.y) / TAU + 1.0) : abs(at.x) * 2.0;
	float head = shown - path; // the line that draws it glows
	float bright = max(c.r, max(c.g, c.b));
	float h = max(heat, shown < 1.0 ? 1.0 - smoothstep(0.0, 0.12, head) : 0.0);
	vec3 hot = mix(tones[2], tones[0], clamp(h * 1.6 - 0.9 + bright * 0.6, 0.0, 1.0));
	vec3 shape = bright > 0.75 ? tones[2] : bright > 0.4 ? tones[4] : tones[4] * 0.35;
	vec4 now = vec4(mix(c.rgb, hot, smoothstep(0.0, 0.6, h)), c.a);
	now = mix(now, vec4(shape, c.a < 0.95 ? 0.0 : 1.0), dark);
	COLOR = vec4(now.rgb, head < 0.0 || float(side) * at.x < 0.0 ? 0.0 : now.a * COLOR.a);
}
