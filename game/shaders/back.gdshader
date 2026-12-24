shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "common.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform float storm = 0.0;
void fragment() {
	vec3 c = texture(tex, UV).rgb;
	float w = smoothstep(60.0, 100.0, colour_wave);
	c = pencil(c, textureLod(tex, UV, 5.0).rgb, mix(colour_a, colour_b, w));
	c = mix(c, c * vec3(.62, .52, .74), storm);
	ALBEDO = c;
}
