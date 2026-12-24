shader_type spatial;
render_mode unshaded, cull_disabled, alpha_to_coverage_and_one;
#include "common.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float sway = 0.0;
uniform float popup_on = 1.0;
uniform float fog_amt = 1.0;
uniform float rob_amt = 1.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform float swing = 0.0;     // height in metres of the line it hangs from
uniform float foot = 0.0;      // empty margin under the drawing, so it stands on the ground and not above it
uniform float melt = 0.0;      // dissolves as it reaches the reader, so it never hides the hero
instance uniform float hit = 0.0;
varying float near;
varying float dist;
varying float lvl;
void vertex() {
	vec3 o = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX - vec3(0.0, foot, 0.0), 1.0)).xyz;
	near = o.z; float h = w.y - o.y;
	// pop-up book: cards lie flat far away and fold up as the reader turns towards them
	float t = clamp((-o.z - popup.y + fract(o.x * 7.31) * 8.0) / (popup.x - popup.y), 0.0, 1.0);
	float e = 1.0 - t;
	e = 1.0 + 1.9 * pow(e - 1.0, 3.0) + 0.9 * pow(e - 1.0, 2.0);
	float ang = (1.0 - e) * 1.5708 * popup_on;
	w.y = o.y + h * cos(ang);
	w.z -= h * sin(ang);
	if (swing > 0.0) { float top = swing - w.y; float an = 1.0 * smoothstep(-0.7, 1.6, o.z) + 0.05 * sin(gtime * 2.1 + o.z * .4 + o.x); w.y = swing - top * cos(an); w.z -= top * sin(an); }
	float ph = gtime * 1.6 + o.x * 0.7 + o.z * 0.35;
	w.x += sway * (sin(ph) + 0.4 * sin(ph * 2.3 + 1.0)) * h * h * 0.03;
	dist = -w.z;
	lvl = colour_level(w);
	w = bend_world(w);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}
void fragment() {
	if (melt > 0.0) {
		float k = smoothstep(0.3, 2.0, near);
		if (k > 0.0 && fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) < k) discard;
	}
	vec4 c = texture(tex, UV);
	vec3 col = c.rgb * tint.rgb;
	col = mix(col, pencil(col, textureLod(tex, UV, 4.0).rgb * tint.rgb, lvl), rob_amt);
	col = mix(col, vec3(1.0), hit);
	float f = smoothstep(fog_range.x, fog_range.y, dist) * fog_amt;
	ALBEDO = mix(col, fog_col.rgb, f * 0.85);
	ALPHA = c.a * tint.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALPHA_ANTIALIASING_EDGE = 0.4;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(tex, 0));
}
