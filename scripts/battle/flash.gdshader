shader_type canvas_item;
// Full-color sprites that flash with the hero (his weapon); see palette_swap.gdshader.

uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 0.0); // a > 0 tints the sprite (hit flash)

void fragment() {
	vec4 src = texture(TEXTURE, UV);
	if (src.a < 0.5) {
		discard;
	}
	COLOR = vec4(mix(src.rgb, flash_color.rgb, flash_color.a), COLOR.a);
}
