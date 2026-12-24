shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "common.gdshaderinc"
instance uniform float strength = 0.34;
varying float lvl;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w = bend_world(w);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float a = smoothstep(1.0, 0.0, r) + 0.9 * smoothstep(0.80, 0.25, r);
	ALBEDO = vec3(0.25, 0.16, 0.20);
	ALPHA = a * strength * (1.0 - smoothstep(38.0, 48.0, -(MODEL_MATRIX * vec4(0.0,0.0,0.0,1.0)).z));
}
