shader_type canvas_item;
// Indexed-color sprites: the red channel stores (palette slot x 4).
// `palette` is a 64x1 texture holding the real color for each slot.
// See tools/art/characters.py and scripts/systems/hero_look.gd.

uniform sampler2D palette : filter_nearest;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 0.0); // a > 0 tints the sprite (hit flash)
uniform vec4 light : source_color = vec4(1.0); // the light he stands in (the camp at night)

void fragment() {
	vec4 src = texture(TEXTURE, UV);
	if (src.a < 0.5) {
		discard;
	}
	int slot = int(round(src.r * 255.0 / 4.0));
	vec4 col = texelFetch(palette, ivec2(slot, 0), 0);
	COLOR = vec4(mix(col.rgb, flash_color.rgb, flash_color.a) * light.rgb, col.a * COLOR.a);
}
