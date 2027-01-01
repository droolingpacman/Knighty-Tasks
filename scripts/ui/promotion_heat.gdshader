shader_type canvas_item;
// A new rank's crest coming out of the fire (PromotionScreen): a black shape in it, then white with heat, orange, then its own colors.

uniform float heat = 0.0; // 0 to 1
uniform float dark = 0.0; // 1: still a black shape against the fire

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float bright = max(c.r, max(c.g, c.b));
	vec3 hot = mix(vec3(1.0, 0.45, 0.1), vec3(1.0, 0.97, 0.8), clamp(heat * 1.6 - 0.9 + bright * 0.6, 0.0, 1.0));
	COLOR = vec4(mix(c.rgb, hot, smoothstep(0.0, 0.6, heat)), c.a);
	vec3 shape = bright > 0.75 ? vec3(1.0, 0.54, 0.14) : bright > 0.4 ? vec3(0.42, 0.1, 0.09) : vec3(0.14, 0.04, 0.06);
	COLOR = mix(COLOR, vec4(shape, c.a < 0.95 ? 0.0 : 1.0), dark);
}
