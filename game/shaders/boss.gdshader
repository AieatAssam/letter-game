shader_type spatial;
render_mode unshaded, cull_disabled, alpha_to_coverage_and_one;
#include "common.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float life = 1.0;     // how much it sways and breathes
uniform float burst = 0.0;    // glass shards fly apart
uniform float flash = 0.0;
uniform float edge = 1.0;     // edges (hair, tentacles, wings) move more than the middle
uniform float flap = 0.0;
uniform float dim = 1.0;
varying float glow;
varying float lvl;
void vertex() {
	vec3 v = VERTEX;            // x -0.5..0.5, y 0..1
	vec2 c = COLOR.xy * 2.0 - 1.0;
	float s = max(abs(v.x) * 2.0, 0.0);
	float t = gtime;
	float e = s * s * edge;
	v.x += life * (0.012 * sin(t * 0.9 + v.y * 2.6) * v.y + 0.018 * e * sin(t * 1.7 + v.y * 6.0));
	v.y += life * (0.010 * sin(t * 1.6) * v.y + 0.022 * e * sin(t * 1.45 + v.x * 8.0 + v.y * 3.0));
	v.y += flap * s * s * sin(t * 3.4) * 0.13;
	v.x *= 1.0 - flap * 0.10 * (0.5 + 0.5 * sin(t * 3.4 + 0.6)) * s;
	if (burst > 0.0) {
		vec3 dir = vec3(c.x * 1.3, (c.y) * 1.1 + 0.25, COLOR.b * 1.5 - 0.2);
		float a = burst * (2.0 + COLOR.b * 7.0);
		vec2 ctr = vec2(COLOR.r - 0.5, COLOR.g);
		vec2 q = v.xy - ctr;
		q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * q;
		v.xy = ctr + q; v += dir * burst * 0.55;
	}
	glow = COLOR.b * burst;
	vec3 w = (MODEL_MATRIX * vec4(v, 1.0)).xyz;
	lvl = colour_a;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}
void fragment() {
	vec4 c = texture(tex, UV);
	vec3 col = mix(rob(c.rgb, lvl), c.rgb, 0.82);
	col = mix(col, vec3(1.0), clamp(flash + glow * .5, 0.0, 1.0));
	ALBEDO = col * dim; ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5; ALPHA_ANTIALIASING_EDGE = 0.4;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(tex, 0));
}
