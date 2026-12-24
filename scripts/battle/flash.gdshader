shader_type canvas_item;
// Full-color sprites that flash with the hero (his weapon); see palette_swap.gdshader.

uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 0.0); // a > 0 tints the sprite (hit flash)

uniform float heat = 0.0; // 0 to 1: how hot the metal glows (Cinderbrand)

void fragment() {
	vec4 src = texture(TEXTURE, UV);
	if (src.a < 0.5) {
		discard;
	}
	// Grey metal glows, orange and then nearly white; wood and gold keep most of their color.
	float bright = max(src.r, max(src.g, src.b));
	float color = bright - min(src.r, min(src.g, src.b));
	vec3 hot = mix(mix(vec3(0.45, 0.1, 0.05), vec3(1.0, 0.5, 0.08), heat),
		mix(vec3(0.95, 0.4, 0.1), vec3(1.0, 0.97, 0.78), heat), smoothstep(0.2, 0.75, bright));
	src.rgb = mix(src.rgb, hot, min(heat * 1.3, 1.0) * mix(1.0, 0.25, smoothstep(0.25, 0.5, color)));
	COLOR = vec4(mix(src.rgb, flash_color.rgb, flash_color.a), COLOR.a);
}
