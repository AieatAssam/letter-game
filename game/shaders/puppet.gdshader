shader_type spatial;
render_mode unshaded, cull_disabled, alpha_to_coverage_and_one;
#include "common.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float cloth = 0.0;      // 0 stiff card, 1 cape (hangs from the top), 2 ribbon (streams from the left), 3 tail (swings from the left)
uniform vec3 wind = vec3(0.0);  // metres at the free end: right, up, towards camera
uniform float flutter = 0.0;
uniform float rate = 7.0;
uniform float keep = 0.0;       // 1 = never loses its colour (cape, scarf)
uniform vec4 tint : source_color = vec4(1.0);
uniform float tint_amt = 0.0;
uniform float plait = 0.0;      // 1 = draw only the plait that hangs from the back of the head
instance uniform float flash = 0.0;
instance uniform float dim = 1.0;
varying float lvl;
varying float shade;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	shade = 0.0;
	if (cloth > 0.5) {
		float v = cloth < 1.5 ? UV.y : UV.x;
		float a = cloth < 1.5 ? UV.x - 0.5 : UV.y - 0.5;
		float k = pow(clamp((v - 0.12) / 0.88, 0.0, 1.0), 1.45);
		float t = gtime * rate;
		float w1 = sin(t - v * 5.2 + a * 1.6);
		float w2 = sin(t * 1.37 - v * 8.0 - a * 2.4 + 1.3);
		w += wind * k;
		vec3 up = vec3(0.0, 1.0, 0.0);
		vec3 rt = vec3(1.0, 0.0, 0.0);
		if (cloth < 1.5) {
			w += (rt * w1 * 0.55 + up * w2 * 0.35 + vec3(0.0, 0.0, 1.0) * w1 * 0.8) * flutter * k;
		} else if (cloth < 2.5) {
			w += (up * w1 + rt * w2 * 0.25) * flutter * k;
		} else {
			w += (up * w2 * 0.4 + rt * w1) * flutter * k;
		}
		shade = cos(t - v * 5.2 + a * 1.6) * 0.11 * k * step(0.001, flutter);
	}
	lvl = colour_level(w);
	w = bend_world(w);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}
void fragment() {
	vec4 c = texture(tex, UV);
	vec3 col = c.rgb;
	float l = dot(col, vec3(0.3, 0.59, 0.11));
	float cloth_mask = smoothstep(0.04, 0.22, (min(col.g, col.b) - col.r) / max(max(col.g, col.b), 0.004)); // the teal of the tunic, light or in shadow, never the leather belt
	col = mix(col, min(tint.rgb * (l * 7.5), vec3(1.0)), tint_amt * cloth_mask);
	col *= 1.0 + shade;
	col = mix(rob(col, mix(0.35, 1.0, lvl)), col, max(keep, 0.55));
	col = mix(col, vec3(1.0), flash);
	ALBEDO = col * dim;
	ALPHA = c.a;
	if (plait > 0.5 && (UV.y < 0.6 || abs(UV.x - 0.5) > mix(0.155, 0.105, smoothstep(0.62, 0.74, UV.y)) + step(0.76, UV.y))) ALPHA = 0.0;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALPHA_ANTIALIASING_EDGE = 0.4;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(tex, 0));
}
