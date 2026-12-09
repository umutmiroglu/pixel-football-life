shader_type canvas_item;

uniform sampler2D mask_pixel : hint_default_white, filter_nearest;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float smoothness : hint_range(0.0, 0.5) = 0.0;
uniform vec4 fill_color : source_color = vec4(0.02, 0.03, 0.06, 1.0);
uniform bool invert = false;

void fragment() {
	float m = texture(mask_pixel, UV).r;
	if (invert) {
		m = 1.0 - m;
	}
	float a;
	if (smoothness < 0.001) {
		a = step(m, progress * 1.004 - 0.002);
	} else {
		float p = progress * (1.0 + smoothness);
		a = 1.0 - smoothstep(p - smoothness, p, m);
	}
	COLOR = vec4(fill_color.rgb, fill_color.a * a);
}
