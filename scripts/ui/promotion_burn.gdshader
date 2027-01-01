shader_type canvas_item;
// The old rank's crest burning away from its foot up (PromotionScreen).

uniform float burnt = 0.0; // 0 to 1

void fragment() {
	vec2 cell = floor(UV / TEXTURE_PIXEL_SIZE);
	float when = (1.0 - UV.y) * 0.7 + fract(sin(dot(floor(cell / 2.0), vec2(12.99, 78.23))) * 437.585) * 0.2;
	float left = when - burnt;
	vec4 c = texture(TEXTURE, UV);
	if (left < 0.0 && burnt > 0.0) {
		discard;
	}
	if (burnt > 0.0) {
		c.a = c.a < 0.95 ? c.a * smoothstep(0.0, 0.3, left) : c.a; // its halo goes first
		c.rgb = left < 0.04 ? vec3(1.0, 0.85, 0.4) : left < 0.09 ? vec3(0.95, 0.4, 0.1) : mix(c.rgb * vec3(0.35, 0.22, 0.2), c.rgb, smoothstep(0.1, 0.35, left));
	}
	COLOR = vec4(c.rgb, c.a * COLOR.a);
}
