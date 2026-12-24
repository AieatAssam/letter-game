shader_type spatial;
render_mode unshaded, cull_disabled, alpha_to_coverage_and_one;
#include "common.gdshaderinc"
// a row of toy-theatre waves: the strip rocks sideways and bobs, never scrolls past its seam
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float width_m = 14.0;
uniform float strip_m = 9.0;
uniform float lap = 0.0;      // where the foot of the strip is seen: a torn, foamy edge this many metres high
uniform float gap = 0.0;      // half width kept clear in the middle, for the path
varying float high; varying float wx; varying float dist; varying float lvl; varying float ph;
void vertex() {
	vec3 o = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	high = length(MODEL_MATRIX[1].xyz);
	ph = fract(sin(MODEL_MATRIX[1].y * 91.7) * 437.5) * 6.28318;
	w.y += sin(gtime * 1.5 + ph) * 0.07;
	wx = w.x; dist = -w.z; lvl = colour_level(w);
	w = bend_world(w);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}
void fragment() {
	vec2 uv = UV;
	uv.x = UV.x * width_m / strip_m + ph * 0.37 + sin(gtime * 0.75 + ph) * 0.045;
	// every other repeat is turned round, so the strip has no seam
	float m2 = 1.0 - abs(mod(uv.x, 2.0) - 1.0); uv.x = mix(0.012, 0.988, m2);
	vec4 c = texture(tex, uv);
	// torn ends
	float e = min(UV.x, 1.0 - UV.x) * width_m;
	float tear = e - 0.25 - 0.18 * sin(UV.y * 9.0 + ph) - 0.08 * sin(UV.y * 31.0);
	if (gap > 0.0) tear = min(tear, abs(wx) - gap - 0.2 * sin(UV.y * 11.0 + ph));
	float lip = 0.0;
	if (lap > 0.0) {
		float x = UV.x * width_m + 0.12 * sin(gtime * 0.9 + ph);
		float s = abs(sin(x * 1.9 + ph + 0.6 * sin(x * 0.7))) * 0.62 + abs(sin(x * 4.3 + ph * 2.0)) * 0.25 + 0.13 * sin(x * 13.0);
		float up = (1.0 - UV.y) * high - lap * (1.0 - s) * (0.85 + 0.15 * sin(gtime * 1.3 + x));
		tear = min(tear, up);
		lip = 1.0 - smoothstep(0.02, 0.055 + 0.03 * sin(x * 6.0), up);
	}
	c.rgb = mix(c.rgb, vec3(1.0, 0.985, 0.95), lip * 0.9);
	vec3 col = pencil(c.rgb, textureLod(tex, uv, 4.0).rgb, lvl);
	float f = smoothstep(fog_range.x, fog_range.y, dist);
	ALBEDO = mix(col, fog_col.rgb, f * 0.85);
	ALPHA = c.a * smoothstep(0.0, 0.05, tear);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALPHA_ANTIALIASING_EDGE = 0.4;
	ALPHA_TEXTURE_COORDINATE = uv * vec2(textureSize(tex, 0));
}
