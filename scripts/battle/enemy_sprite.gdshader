shader_type canvas_item;
// An enemy as drawn (EnemySprite): one that stands breathes, and one coming up out of the road is hidden below it.

uniform float road = 10000.0; // rows under this one are still under the road, in art pixels
uniform float sink = 0.0; // rows above this one have sunk by a pixel, in art pixels of the frame
uniform float frame_height = 64.0;
varying float row;
varying vec4 tint;

void vertex() {
	row = VERTEX.y;
	tint = COLOR;
}

void fragment() {
	float in_frame = mod(UV.y / TEXTURE_PIXEL_SIZE.y, frame_height);
	if (in_frame < sink) {
		COLOR = in_frame < 1.0 ? vec4(0.0) : texture(TEXTURE, UV - vec2(0.0, TEXTURE_PIXEL_SIZE.y)) * tint;
	}
	if (row > road) {
		COLOR.a = 0.0;
	}
}
