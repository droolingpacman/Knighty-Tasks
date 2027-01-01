shader_type canvas_item;
render_mode blend_add;
// The light behind a new rank's crest (PromotionScreen): a glow in clean bands, as the crests' halos have, and slow rays.

uniform vec4 light : source_color = vec4(1.0);
uniform float power = 0.0; // 0 to 1
uniform float blades = 1.0; // how strong the rays are
uniform float turn = 0.0; // of the rays, in radians
uniform float pixel = 6.0; // canvas pixels per art pixel
uniform vec2 size = vec2(720.0);

void fragment() {
	vec2 p = floor((UV - 0.5) * size / pixel) + 0.5;
	float far = length(p);
	float a = atan(p.y, p.x) + turn;
	float wide = smoothstep(0.55, 0.75, cos(a * 8.0)); // eight blades, and eight thin ones turning the other way
	float thin = smoothstep(0.88, 0.96, cos((a - turn * 2.0) * 8.0 + 3.14));
	float rays = wide * clamp(1.0 - far / 58.0, 0.0, 1.0) + thin * clamp(1.0 - far / 46.0, 0.0, 1.0);
	float glow = pow(clamp(1.0 - far / 50.0, 0.0, 1.0), 1.5);
	COLOR = vec4(light.rgb, floor((glow * 0.5 + rays * blades * 0.42) * power * 26.0) / 26.0);
}
