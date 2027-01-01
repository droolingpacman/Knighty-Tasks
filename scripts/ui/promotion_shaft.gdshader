shader_type canvas_item;
render_mode blend_add;
// A shaft of light from above onto a new rank's crest (PromotionScreen), in clean steps.

uniform vec4 light : source_color = vec4(1.0);
uniform float power = 0.0; // 0 to 1
uniform float width = 16.0; // half of it at the top, in art pixels
uniform float pixel = 6.0; // canvas pixels per art pixel
uniform vec2 size = vec2(720.0);

void fragment() {
	vec2 cells = floor(size / pixel);
	vec2 p = floor(UV * cells) + 0.5;
	float x = abs(p.x - cells.x * 0.5) / (width * (1.0 + 0.5 * p.y / cells.y));
	float a = clamp(1.0 - x, 0.0, 1.0) * (1.0 - smoothstep(0.75, 1.0, p.y / cells.y));
	COLOR = vec4(light.rgb, ceil(a * 5.0) / 5.0 * 0.5 * power);
}
