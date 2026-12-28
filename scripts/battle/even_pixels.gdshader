shader_type canvas_item;
// Draws every art pixel equally wide, whatever the screen. At 4.5 screen pixels to an art pixel, plain drawing makes some
// columns 4 wide and some 5, and which ones changes as the land slides by, so trunks seem to shift. Here the one screen
// pixel an edge falls in takes some of both sides, and the rest stay sharp.
// It blends by itself: a linear filter on the node would pass on to the fighters, its children, and blur them.

varying vec4 tint; // In fragment(), COLOR already holds the texture.

void vertex() {
	tint = COLOR;
}

vec2 inside(vec2 at, vec2 px) { // The middle of an art pixel, never one past the picture's edge.
	return clamp((at + 0.5) * px, px * 0.5, 1.0 - px * 0.5);
}

vec4 weighed(vec4 c) { // By its alpha, so clear pixels lend no color.
	return vec4(c.rgb * c.a, c.a);
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec2 at = UV / px;
	vec2 edge = floor(at + 0.5);
	vec2 past = clamp((at - edge) / max(fwidth(at), vec2(0.0001)) + 0.5, 0.0, 1.0); // How much of this screen pixel lies past the edge.
	vec4 above = mix(weighed(texture(TEXTURE, inside(edge - 1.0, px))), weighed(texture(TEXTURE, inside(edge + vec2(0.0, -1.0), px))), past.x);
	vec4 below = mix(weighed(texture(TEXTURE, inside(edge + vec2(-1.0, 0.0), px))), weighed(texture(TEXTURE, inside(edge, px))), past.x);
	vec4 c = mix(above, below, past.y);
	COLOR = vec4(c.rgb / max(c.a, 0.0001), c.a) * tint;
}
