shader_type canvas_item;

uniform vec4 shadow_color : source_color = vec4(0.165, 0.20, 0.275, 1.0);

void fragment() {
	float a = texture(TEXTURE, UV).a;
	COLOR = vec4(shadow_color.rgb, a * shadow_color.a * COLOR.a);
}
