shader_type canvas_item;
// The old rank's crest burning away (PromotionScreen).

uniform vec3 tones[5] : source_color; // of its glowing edge, and last of what it chars to
uniform int way = 0; // from its foot up, 1: from the top down, 2: from the middle out, 3: from the sides in
uniform float burnt = 0.0; // 0 to 1

void fragment() {
	vec2 cell = floor(UV / TEXTURE_PIXEL_SIZE);
	float side = abs(UV.x - 0.5) * 2.0;
	float path = way == 0 ? 1.0 - UV.y : way == 1 ? UV.y : way == 2 ? length(UV - 0.5) * 1.4 : 1.0 - side;
	float when = path * 0.7 + fract(sin(dot(floor(cell / 2.0), vec2(12.99, 78.23))) * 437.585) * 0.2;
	float left = when - burnt;
	vec4 c = texture(TEXTURE, UV);
	if (left < 0.0 && burnt > 0.0) {
		discard;
	}
	if (burnt > 0.0) {
		c.a = c.a < 0.95 ? c.a * smoothstep(0.0, 0.3, left) : c.a; // its halo goes first
		c.rgb = left < 0.04 ? tones[1] : left < 0.09 ? mix(tones[2], tones[3], 0.5) : mix(c.rgb * 0.15 + tones[4] * 0.5, c.rgb, smoothstep(0.1, 0.35, left));
	}
	COLOR = vec4(c.rgb, c.a * COLOR.a);
}
