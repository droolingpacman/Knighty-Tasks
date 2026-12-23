shader_type canvas_item;
// Hides what's still under the road of a monster coming up out of it (EnemySprite.enter).

uniform float road = 0.0; // the road's row in the sprite, in art pixels
varying float row;

void vertex() {
	row = VERTEX.y;
}

void fragment() {
	if (row > road) {
		COLOR.a = 0.0;
	}
}
