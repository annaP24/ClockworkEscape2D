shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform float brightness : hint_range(0.5, 1.5, 0.01) = 1.0;
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;

void fragment() {
	vec4 source = textureLod(screen_texture, SCREEN_UV, 0.0);
	// Lift or lower midtones while keeping black and white fixed.
	float gain = exp2(2.0 * (brightness - 1.0));
	vec3 mapped = source.rgb * gain / (1.0 + source.rgb * (gain - 1.0));
	COLOR = vec4(mapped, source.a);
}
