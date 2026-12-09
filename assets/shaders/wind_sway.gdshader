shader_type canvas_item;

uniform float speed : hint_range(0.5, 6.0) = 1.65;
uniform float strength : hint_range(0.0, 4.0) = 1.15;
uniform float phase : hint_range(0.0, 6.2831) = 0.0;

void vertex() {
	float height_factor = clamp(1.0 - UV.y, 0.0, 1.0);
	float sway = sin(TIME * speed + phase) * strength * height_factor * height_factor;
	VERTEX.x += sway;
}
