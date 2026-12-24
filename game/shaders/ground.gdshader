shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "common.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float tile = 6.0;
uniform vec3 gain = vec3(1.0);
uniform float half_width = 0.0; // >0 : torn paper strip with this half width
uniform float mist = 0.0;
uniform float lanes = 0.0;
uniform vec4 hz_l : source_color; uniform vec4 hz_m : source_color; uniform vec4 hz_r : source_color;
uniform vec3 sun_dir = vec3(0.0, -1.0, 0.0);
uniform vec3 shadow_col : source_color = vec3(0.62, 0.58, 0.70);
global uniform float travel;
varying vec3 wp;
varying float lvl;
float h1(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float n1(float x) { float i = floor(x); float f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(h1(i), h1(i + 1.0), f); }
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wp = w; wp.z -= travel;
	lvl = colour_level(w);
	w = bend_world(w);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	vec3 c = min(texture(tex, wp.xz / tile).rgb * gain, vec3(1.0)); vec3 soft = min(textureLod(tex, wp.xz / tile, 5.0).rgb * gain, vec3(1.0));
	float a = 1.0;
	float dist = -(wp.z + travel);
	if (half_width > 0.0) {
		float side = sign(wp.x);
		float z = wp.z + side * 37.0;
		float torn = (n1(z * 0.45) - 0.5) * 0.5 + (n1(z * 2.3) - 0.5) * 0.16 + (n1(z * 9.0) - 0.5) * 0.06;
		float e = half_width + torn - abs(wp.x);
		a = smoothstep(0.0, max(fwidth(e), 0.004), e);
		// thick white torn fibre along the edge
		float lip = 1.0 - smoothstep(0.04, 0.10 + 0.07 * n1(z * 5.0), e);
		c = mix(c, vec3(1.0, 0.985, 0.95), lip * 0.9);
		c *= 1.0 - 0.10 * (1.0 - smoothstep(0.10, 0.5, e)) * (1.0 - lip);
	}
	c = pencil(c, soft, lvl);
	if (lanes > 0.0) {
		float l = abs(abs(wp.x + 0.04 * sin(wp.z * 0.8)) - lanes * 0.5);
		float fw = max(fwidth(wp.x), 0.001);
		float crease = 1.0 - smoothstep(0.018, 0.018 + fw * 1.5 + 0.02, l);
		float hi = 1.0 - smoothstep(0.018, 0.018 + fw * 1.5 + 0.02, abs(l - 0.045));
		c = c * (1.0 - 0.17 * crease) + 0.05 * hi;
	}
	// the far end of the page melts into the painted distance
	vec3 hz = horizon(SCREEN_UV.x, hz_l.rgb, hz_m.rgb, hz_r.rgb); hz = pencil(hz, hz, lvl);
	ALBEDO = mix(c, hz, smoothstep(10.0, 44.0, dist) * (half_width > 0.0 ? 0.62 : 0.88));
	vec3 bank = mix(horizon(SCREEN_UV.x, hz_l.rgb, hz_m.rgb, hz_r.rgb), vec3(1.0, 0.985, 0.95), 0.28);   // and into the mist lying there
	ALBEDO = mix(ALBEDO, pencil(bank, bank, lvl), smoothstep(22.0, 42.0, dist) * mist);
	ALPHA = a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = 1.0;
	LIGHT_VERTEX += (VIEW_MATRIX * vec4(sun_dir * 0.35, 0.0)).xyz; // looks for shade from just under the page, so shadows meet the feet that cast them
	EMISSION = vec3(0.0);
}
void light() {
	DIFFUSE_LIGHT += mix(shadow_col, vec3(1.0), ATTENUATION) * LIGHT_COLOR / PI;
}
