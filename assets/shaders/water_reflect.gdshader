shader_type canvas_item;

uniform float wave_speed : hint_range(0.5, 8.0) = 3.2;
uniform float wave_amp : hint_range(0.0, 0.06) = 0.018;
uniform float wave_freq : hint_range(4.0, 40.0) = 20.0;
uniform vec4 tint : source_color = vec4(0.68, 0.86, 1.0, 0.30);

void fragment() {
	vec2 uv = UV;
	uv.x += sin(uv.y * wave_freq + TIME * wave_speed) * wave_amp;
	vec4 tex = texture(TEXTURE, uv);
	COLOR = vec4(tex.rgb * tint.rgb, tex.a * tint.a * COLOR.a);
}
